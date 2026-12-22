import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:romanillos/backend/api_client.dart';

import 'support/api.dart';

ApiClient client(
  Future<http.Response> Function(http.Request) handler, {
  Duration timeout = const Duration(seconds: 5),
}) =>
    ApiClient(
      httpClient: MockClient(handler),
      baseUrl: 'https://api.example.org',
      timeout: timeout,
    );

Matcher fails(String code, {int? status}) => throwsA(
      isA<ApiException>()
          .having((e) => e.code, 'code', code)
          .having((e) => e.status, 'status', status),
    );

Future<void> send(ApiClient api) => api.sendComment(
      id: 'cmt_2HtQUwPKVvfDfZquL3oTVM',
      videoId: videoId,
      name: 'Iñaki',
      text: 'Qué bonito\nestá',
    );

void main() {
  test('reads a video', () async {
    final api = client((request) async {
      expect(request.method, 'GET');
      expect('${request.url}', 'https://api.example.org/api/videos');
      expect(request.headers['accept'], mediaType);
      return answer(page([videoResource(title: 'Peñón')]));
    });

    final video = (await api.videos()).single;

    expect(video.id, videoId);
    expect(video.title, 'Peñón');
    expect(video.description, 'El lavadero del pueblo.');
    expect(video.imageUrl, 'https://example.org/lavadero.jpg');
    expect(video.videoUrl, 'https://youtu.be/dQw4w9WgXcQ');
    expect(video.latitude, 41.25);
    expect(video.longitude, -2.0);
  });

  test('follows links.next until it is null', () async {
    const next = '/api/videos?page%5Bafter%5D=abc';
    final asked = <String>[];
    final api = client((request) async {
      asked.add('${request.url}');
      return asked.length == 1
          ? answer(page([videoResource(title: 'Uno')], next: next))
          : answer(page([videoResource(title: 'Dos')]));
    });

    final videos = await api.videos();

    expect(videos.map((v) => v.title), ['Uno', 'Dos']);
    expect(asked, [
      'https://api.example.org/api/videos',
      'https://api.example.org$next',
    ]);
  });

  test('stops at a next page already read', () async {
    var requests = 0;
    final api = client((_) async {
      requests++;
      return answer(page([], next: '/api/videos?page%5Bafter%5D=same'));
    });

    await expectLater(api.videos(), fails(ApiException.invalidResponse));
    expect(requests, 2);
  });

  test('stops when there is always another page', () async {
    var requests = 0;
    final api = client(
      (_) async => answer(page([], next: '/api/videos?n=${requests++}')),
    );

    await expectLater(api.videos(), fails(ApiException.invalidResponse));
    expect(requests, 100);
  });

  test('does not follow a next page elsewhere', () async {
    for (final next in [
      'https://evil.example/api/videos',
      '//evil.example/api/videos',
      '/other',
    ]) {
      final api = client((request) async {
        expect(request.url.host, 'api.example.org');
        return answer(page([], next: next));
      });
      await expectLater(
        api.videos(),
        fails(ApiException.invalidResponse, status: 200),
        reason: next,
      );
    }
  });

  test('a failed second page fails the list', () async {
    var requests = 0;
    final api = client(
      (_) async => requests++ == 0
          ? answer(page([videoResource()], next: '/api/videos?n=1'))
          : refusal(500, ['internal-error']),
    );

    await expectLater(api.videos(), fails('internal-error', status: 500));
  });

  test('asks for the comments of one video', () async {
    final api = client((request) async {
      expect(request.url.path, '/api/comments');
      expect(request.url.queryParameters, {'filter[video]': videoId});
      expect(request.headers.containsKey('authorization'), isFalse);
      return answer(page([commentResource()]));
    });

    final comment = (await api.comments(videoId)).single;

    expect(comment.name, 'Ada');
    expect(comment.text, 'Aquí lavaba mi abuela');
    expect(comment.videoId, videoId);
  });

  test('sends a comment as JSON:API, without a charset', () async {
    final api = client((request) async {
      expect(request.method, 'POST');
      expect('${request.url}', 'https://api.example.org/api/comments');
      expect(request.headers['content-type'], mediaType);
      expect(request.headers['accept'], mediaType);
      expect(jsonDecode(utf8.decode(request.bodyBytes)), {
        'data': {
          'type': 'comments',
          'id': 'cmt_2HtQUwPKVvfDfZquL3oTVM',
          'attributes': {'name': 'Iñaki', 'text': 'Qué bonito\nestá'},
          'relationships': {
            'video': {
              'data': {'type': 'videos', 'id': videoId},
            },
          },
        },
      });
      return answer({'data': commentResource()}, status: 201);
    });

    await send(api);
  });

  test('a refusal carries every slug', () async {
    final api = client(
      (_) async =>
          refusal(400, ['comment-name-required', 'comment-text-too-long']),
    );

    await expectLater(
      send(api),
      throwsA(
        isA<ApiException>()
            .having((e) => e.code, 'code', 'comment-name-required')
            .having((e) => e.codes, 'codes', [
          'comment-name-required',
          'comment-text-too-long',
        ]),
      ),
    );
  });

  test('each refusal of the contract keeps its slug', () async {
    for (final (status, code) in [
      (400, 'comment-video-unknown'),
      (403, 'read-only-member'),
      (409, 'comment-already-exists'),
      (413, 'request-too-large'),
      (415, 'unsupported-media-type'),
    ]) {
      final api = client((_) async => refusal(status, [code]));
      await expectLater(send(api), fails(code, status: status));
    }
  });

  test('429 says how long to wait', () async {
    Matcher waits(int seconds) => throwsA(
          isA<ApiException>()
              .having((e) => e.code, 'code', 'rate-limited')
              .having((e) => e.retryAfter, 'retryAfter',
                  Duration(seconds: seconds)),
        );

    await expectLater(
      send(
        client(
          (_) async =>
              refusal(429, ['rate-limited'], headers: {'retry-after': '37'}),
        ),
      ),
      waits(37),
    );
    // Without the header or a document, a minute.
    await expectLater(
      send(client((_) async => http.Response('slow down', 429))),
      waits(60),
    );
  });

  test('anything but a 201 is not a sent comment', () async {
    final api = client((_) async => http.Response('<html>Wi-Fi</html>', 200));

    await expectLater(
      send(api),
      fails(ApiException.invalidResponse, status: 200),
    );
  });

  test('an answer that is not JSON:API is an error', () async {
    for (final body in ['<html></html>', '[]', '{"videos":[]}']) {
      final api = client((_) async => http.Response(body, 200));
      await expectLater(
        api.videos(),
        fails(ApiException.invalidResponse, status: 200),
        reason: body,
      );
    }
    await expectLater(
      client((_) async => http.Response('Bad gateway', 502)).videos(),
      fails(ApiException.invalidResponse, status: 502),
    );
  });

  test('no connection and no answer in time are the same error', () async {
    await expectLater(
      client((_) async => throw http.ClientException('offline')).videos(),
      fails(ApiException.noConnection),
    );
    final silent = client(
      (_) => Completer<http.Response>().future,
      timeout: const Duration(milliseconds: 10),
    );
    await expectLater(silent.videos(), fails(ApiException.noConnection));
  });
}
