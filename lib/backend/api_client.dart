import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

export 'models.dart';

/// Override with `--dart-define=API_URL=...` to use a local server.
const _apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'https://api.romanillos.net',
);

const _mediaType = 'application/vnd.api+json';

/// More pages than any list here can have: a server that keeps giving a next
/// one is broken.
const _maxPages = 100;

/// A request that did not give what was asked.
class ApiException implements Exception {
  const ApiException(
    this.code, {
    this.status,
    this.codes = const [],
    this.retryAfter,
  });

  /// The server never answered: what it did with the request is unknown.
  static const noConnection = 'no-connection';

  /// The server answered something that is not what the contract says.
  static const invalidResponse = 'invalid-response';

  /// The API's slug (`errors[0].code`), or one of the two above.
  final String code;

  /// The HTTP status, when there was an answer.
  final int? status;

  /// Every slug of the answer: several when several attributes are wrong.
  final List<String> codes;

  /// How long to wait, after a 429.
  final Duration? retryAfter;

  @override
  String toString() => 'ApiException($code, status: $status)';
}

/// The part of the JSON:API server that the app uses, without an account.
class ApiClient {
  ApiClient({
    http.Client? httpClient,
    String baseUrl = _apiUrl,
    this.timeout = const Duration(seconds: 20),
  })  : _http = httpClient ?? http.Client(),
        _base = Uri.parse(baseUrl);

  final http.Client _http;
  final Uri _base;
  final Duration timeout;

  /// Every video, in the order the server gives them.
  Future<List<Video>> videos() =>
      _list(_base.resolve('/api/videos'), Video.fromResource);

  /// The approved comments of a video, oldest first.
  Future<List<Comment>> comments(String videoId) => _list(
        _base
            .resolve('/api/comments')
            .replace(queryParameters: {'filter[video]': videoId}),
        Comment.fromResource,
      );

  /// Sends a comment, which waits for review. [id] names it: sending it again
  /// after a lost answer is refused with `comment-already-exists`.
  Future<void> sendComment({
    required String id,
    required String videoId,
    required String name,
    required String text,
  }) async {
    final request = http.Request('POST', _base.resolve('/api/comments'))
      ..headers['content-type'] = _mediaType
      // Bytes, not `body`: a text body adds a charset to the content type,
      // which the server refuses.
      ..bodyBytes = utf8.encode(
        jsonEncode({
          'data': {
            'type': 'comments',
            'id': id,
            'attributes': {'name': name, 'text': text},
            'relationships': {
              'video': {
                'data': {'type': 'videos', 'id': videoId},
              },
            },
          },
        }),
      );
    final response = await _send(request);
    if (response.statusCode != 201) throw _error(response);
  }

  Future<List<T>> _list<T>(
    Uri first,
    T Function(Map<String, dynamic>) parse,
  ) async {
    final items = <T>[];
    final seen = <Uri>{};
    Uri? page = first;
    while (page != null) {
      if (!seen.add(page) || seen.length > _maxPages) {
        throw const ApiException(ApiException.invalidResponse);
      }
      final response = await _send(http.Request('GET', page));
      if (response.statusCode != 200) throw _error(response);
      try {
        final document = _document(response);
        for (final resource in document['data'] as List) {
          items.add(parse(resource as Map<String, dynamic>));
        }
        final links = document['links'] as Map<String, dynamic>;
        page = _nextPage(links['next'] as String?);
      } catch (_) {
        throw ApiException(
          ApiException.invalidResponse,
          status: response.statusCode,
        );
      }
    }
    return items;
  }

  /// `links.next` is a path on the same host: anything else is not followed.
  Uri? _nextPage(String? next) {
    if (next == null) return null;
    if (!next.startsWith('/api/')) {
      throw const FormatException('links.next is not a path of the API');
    }
    return _base.resolve(next);
  }

  Future<http.Response> _send(http.Request request) async {
    request.headers['accept'] = _mediaType;
    try {
      return await _http
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
    } on Exception {
      throw const ApiException(ApiException.noConnection);
    }
  }

  Map<String, dynamic> _document(http.Response response) =>
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;

  ApiException _error(http.Response response) {
    final status = response.statusCode;
    var codes = <String>[];
    try {
      codes = [
        for (final error in _document(response)['errors'] as List)
          (error as Map<String, dynamic>)['code'] as String,
      ];
    } catch (_) {
      // Something in between answered (a proxy, a CDN): only the status says.
    }
    final seconds = int.tryParse(response.headers['retry-after'] ?? '');
    return ApiException(
      codes.isNotEmpty
          ? codes.first
          : status == 429
              ? 'rate-limited'
              : ApiException.invalidResponse,
      status: status,
      codes: codes,
      retryAfter: status == 429 ? Duration(seconds: seconds ?? 60) : null,
    );
  }
}
