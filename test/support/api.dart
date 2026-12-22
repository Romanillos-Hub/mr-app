import 'dart:convert';

import 'package:http/http.dart' as http;

const mediaType = 'application/vnd.api+json';

const videoId = 'vid_2HtQUwPKVvfDfZquL3oTVM';

/// A JSON:API answer, as bytes: the server names no charset.
http.Response answer(
  Object document, {
  int status = 200,
  Map<String, String> headers = const {},
}) =>
    http.Response.bytes(
      utf8.encode(jsonEncode(document)),
      status,
      headers: {'content-type': mediaType, ...headers},
    );

http.Response refusal(
  int status,
  List<String> codes, {
  Map<String, String> headers = const {},
}) =>
    answer(
      {
        'errors': [
          for (final code in codes)
            {'status': '$status', 'code': code, 'title': 'for developers'},
        ],
      },
      status: status,
      headers: headers,
    );

Map<String, Object?> page(List<Object> data, {String? next}) => {
      'data': data,
      'links': {'next': next},
    };

Map<String, Object> videoResource({
  String id = videoId,
  String title = 'Lavadero',
  String description = 'El lavadero del pueblo.',
}) =>
    {
      'type': 'videos',
      'id': id,
      'attributes': {
        'title': title,
        'description': description,
        'imageUrl': 'https://example.org/lavadero.jpg',
        'videoUrl': 'https://youtu.be/dQw4w9WgXcQ',
        'position': {'latitude': 41.25, 'longitude': -2},
        'downloadUrl': 'https://example.org/lavadero.mp4',
        'postUrl': 'https://example.org/lavadero',
        'qrCode': null,
        'videoLinks': <Object>[],
        'createdAt': '2026-12-01T10:00:00Z',
        'updatedAt': '2026-12-01T10:00:00Z',
      },
    };

Map<String, Object> commentResource({
  String id = 'cmt_2HtQUwPKVvfDfZquL3oTVM',
  String name = 'Ada',
  String text = 'Aquí lavaba mi abuela',
}) =>
    {
      'type': 'comments',
      'id': id,
      'attributes': {
        'name': name,
        'text': text,
        'state': 'approved',
        'createdAt': '2026-12-01T10:00:00Z',
        'updatedAt': '2026-12-01T10:00:00Z',
      },
      'relationships': {
        'video': {
          'data': {'type': 'videos', 'id': videoId},
        },
      },
    };
