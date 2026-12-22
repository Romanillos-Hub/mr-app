import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:romanillos/backend/api_client.dart';
import 'package:romanillos/comments/comments_section.dart';
import 'package:romanillos/location/location_widget.dart';

import 'support/api.dart';

typedef Handler = Future<http.Response> Function(http.Request);

/// A server with [comments] to read, that answers each send with [onSend].
Handler server({List<Object> comments = const [], Handler? onSend}) =>
    (request) async => request.method == 'POST'
        ? await onSend!(request)
        : answer(page(comments));

Future<void> show(WidgetTester tester, Handler handler) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: CommentsSection(
            videoId: videoId,
            api: ApiClient(httpClient: MockClient(handler)),
          ),
        ),
      ),
    ),
  );
}

final nameField = find.byKey(const Key('comment-name'));
final textField = find.byKey(const Key('comment-text'));

Future<void> write(
  WidgetTester tester, {
  String name = 'Ada',
  String text = 'Aquí lavaba mi abuela',
}) async {
  await tester.enterText(nameField, name);
  await tester.enterText(textField, text);
}

Future<void> press(WidgetTester tester, [String label = 'Enviar']) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pump();
}

String written(WidgetTester tester, Finder field) =>
    tester.widget<TextField>(field).controller!.text;

void expectKept(WidgetTester tester) {
  expect(written(tester, nameField), 'Ada');
  expect(written(tester, textField), 'Aquí lavaba mi abuela');
}

String sentId(http.Request request) =>
    (jsonDecode(utf8.decode(request.bodyBytes)) as Map)['data']['id'] as String;

http.Response created() => answer({'data': commentResource()}, status: 201);

const thanks = '¡Gracias! Lo publico en cuanto lo revise.';
const offline =
    'No he podido enviarlo. Revisa tu conexión y vuelve a intentarlo.';

void main() {
  group('reading', () {
    testWidgets('loading, then the comments of every page', (tester) async {
      final first = Completer<http.Response>();
      var requests = 0;
      await show(
        tester,
        (_) => requests++ == 0
            ? first.future
            : Future.value(
                answer(page([commentResource(id: 'cmt_2', name: 'Blas')])),
              ),
      );
      expect(
        find.bySemanticsLabel('Cargando los comentarios'),
        findsOneWidget,
      );

      first.complete(
        answer(page([commentResource()], next: '/api/comments?n=1')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ada'), findsOneWidget);
      expect(find.text('Aquí lavaba mi abuela'), findsNWidgets(2));
      expect(find.text('Blas'), findsOneWidget);
    });

    testWidgets('says that there are none yet', (tester) async {
      await show(tester, server());
      await tester.pumpAndSettle();

      expect(find.text('Todavía no hay comentarios.'), findsOneWidget);
    });

    testWidgets('a failure is said and can be tried again', (tester) async {
      var fail = true;
      await show(
        tester,
        (_) async => fail
            ? refusal(500, ['internal-error'])
            : answer(page([commentResource()])),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('No he podido cargar los comentarios.'),
        findsOneWidget,
      );

      fail = false;
      await press(tester, 'Reintentar');
      await tester.pumpAndSettle();

      expect(find.text('Ada'), findsOneWidget);
    });

    testWidgets('markup is shown as written', (tester) async {
      await show(
        tester,
        server(comments: [commentResource(text: '<b>no</b>\\n')]),
      );
      await tester.pumpAndSettle();

      expect(find.text('<b>no</b>\\n'), findsOneWidget);
    });
  });

  group('writing', () {
    testWidgets('sends what was written, says it waits and empties', (
      tester,
    ) async {
      Map<String, dynamic>? sent;
      await show(
        tester,
        server(
          onSend: (request) async {
            sent = jsonDecode(utf8.decode(request.bodyBytes));
            return created();
          },
        ),
      );
      await tester.pumpAndSettle();

      await write(tester, name: '  Ada  ');
      await press(tester);
      await tester.pumpAndSettle();

      expect(sent!['data']['attributes'], {
        'name': 'Ada',
        'text': 'Aquí lavaba mi abuela',
      });
      expect(find.text(thanks), findsOneWidget);
      expect(written(tester, textField), isEmpty);
      // The keyboard closes, so that the answer is seen.
      expect(tester.testTextInput.isVisible, isFalse);
      // It is not in the list: it waits for review.
      expect(find.text('Todavía no hay comentarios.'), findsOneWidget);
    });

    for (final (problem, name, text, error) in [
      ('no name', '  ', 'Hola', 'Escribe tu nombre.'),
      ('no text', 'Ada', '', 'Escribe el comentario.'),
      ('a long name', 'a' * 51, 'Hola', 'Te sobra 1 carácter.'),
      ('a long text', 'Ada', 'a' * 1002, 'Te sobran 2 caracteres.'),
    ]) {
      testWidgets('with $problem nothing is sent', (tester) async {
        await show(tester, server(onSend: (_) => fail('sent')));
        await write(tester, name: name, text: text);
        await press(tester);

        expect(find.text(error), findsOneWidget);
        expect(written(tester, nameField), name);
        expect(written(tester, textField), text);
      });
    }

    testWidgets('a character outside the BMP counts as one', (tester) async {
      var sends = 0;
      await show(
        tester,
        server(
          onSend: (_) async {
            sends++;
            return created();
          },
        ),
      );
      await write(tester, name: '🌻' * 50);
      await press(tester);
      await tester.pumpAndSettle();

      expect(sends, 1);
    });

    testWidgets('two taps send one comment', (tester) async {
      final response = Completer<http.Response>();
      var sends = 0;
      await show(
        tester,
        server(
          onSend: (_) {
            sends++;
            return response.future;
          },
        ),
      );
      await write(tester);
      await tester.ensureVisible(find.text('Enviar'));
      await tester.tap(find.text('Enviar'));
      await tester.tap(find.text('Enviar'));
      await tester.pump();

      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(find.text('Enviando…'), findsOneWidget);
      expect(button.onPressed, isNull);

      response.complete(created());
      await tester.pumpAndSettle();
      expect(sends, 1);
    });

    testWidgets('the errors of the server go to their fields', (tester) async {
      await show(
        tester,
        server(
          onSend: (_) async => refusal(400, [
            'comment-name-too-long',
            'comment-text-required',
          ]),
        ),
      );
      await write(tester);
      await press(tester);
      await tester.pumpAndSettle();

      expect(
        find.text('El nombre puede tener 50 caracteres como mucho.'),
        findsOneWidget,
      );
      expect(find.text('Escribe el comentario.'), findsOneWidget);
      expectKept(tester);
    });

    for (final (code, status, message) in [
      (
        'comment-video-unknown',
        400,
        'Este vídeo ya no está disponible, así que no puedo recibir tu '
            'comentario.',
      ),
      (
        'internal-error',
        500,
        'No he podido enviarlo. Inténtalo otra vez en un rato.',
      ),
    ]) {
      testWidgets('$code is said, keeping the text', (tester) async {
        await show(
          tester,
          server(onSend: (_) async => refusal(status, [code])),
        );
        await write(tester);
        await press(tester);
        await tester.pumpAndSettle();

        expect(find.text(message), findsOneWidget);
        expectKept(tester);
      });
    }

    testWidgets('after too many, waits as long as the server says', (
      tester,
    ) async {
      await show(
        tester,
        server(
          onSend: (_) async =>
              refusal(429, ['rate-limited'], headers: {'retry-after': '62'}),
        ),
      );
      await write(tester);
      await press(tester);
      await tester.pump();

      FilledButton button() => tester.widget(find.byType(FilledButton));
      expect(find.textContaining('Espera 1 min 2 s'), findsOneWidget);
      expect(button().onPressed, isNull);
      expectKept(tester);

      await tester.pump(const Duration(seconds: 3));
      expect(find.textContaining('Espera 59 s'), findsOneWidget);

      await tester.pump(const Duration(seconds: 59));
      expect(find.textContaining('Espera'), findsNothing);
      expect(button().onPressed, isNotNull);
    });

    testWidgets('after a lost answer, trying again creates no second one', (
      tester,
    ) async {
      final ids = <String>[];
      await show(
        tester,
        server(
          onSend: (request) async {
            ids.add(sentId(request));
            if (ids.length == 1) throw http.ClientException('offline');
            return refusal(409, ['comment-already-exists']);
          },
        ),
      );
      await write(tester);
      await press(tester);
      await tester.pumpAndSettle();
      expect(find.text(offline), findsOneWidget);
      expectKept(tester);

      await press(tester);
      await tester.pumpAndSettle();

      expect(ids[0], ids[1]);
      expect(find.text(thanks), findsOneWidget);
      expect(written(tester, textField), isEmpty);
    });

    testWidgets('a change after a lost answer is not taken as sent', (
      tester,
    ) async {
      final ids = <String>[];
      await show(
        tester,
        server(
          onSend: (request) async {
            ids.add(sentId(request));
            if (ids.length == 1) throw http.ClientException('offline');
            if (ids.length == 2) {
              return refusal(409, ['comment-already-exists']);
            }
            return created();
          },
        ),
      );
      await write(tester);
      await press(tester);
      await tester.pumpAndSettle();
      await tester.enterText(textField, 'Aquí lavaba mi bisabuela');
      await press(tester);
      await tester.pumpAndSettle();

      expect(find.textContaining('antes de este cambio'), findsOneWidget);
      expect(written(tester, textField), 'Aquí lavaba mi bisabuela');

      await press(tester);
      await tester.pumpAndSettle();

      expect(ids[2], isNot(ids[1]));
      expect(find.text(thanks), findsOneWidget);
    });

    testWidgets('each comment has its own id', (tester) async {
      final ids = <String>[];
      await show(
        tester,
        server(
          onSend: (request) async {
            ids.add(sentId(request));
            return created();
          },
        ),
      );
      for (var i = 0; i < 2; i++) {
        await write(tester);
        await press(tester);
        await tester.pumpAndSettle();
      }

      expect(ids.toSet(), hasLength(2));
    });
  });

  testWidgets('large text fits on a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await show(
      tester,
      server(
        comments: [commentResource(name: 'a' * 50, text: 'b' * 200)],
        onSend: (_) async => throw http.ClientException('offline'),
      ),
    );
    await tester.pumpAndSettle();
    await write(tester);
    await press(tester);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('the video page stays when the comments fail', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LocationWidget(
          // Not a YouTube address: the player needs a device.
          video: Video.fromResource({
            ...videoResource(),
            'attributes': {
              ...videoResource()['attributes']! as Map<String, Object?>,
              'videoUrl': 'https://example.org/video',
            },
          }),
          api: ApiClient(
            httpClient: MockClient(
              (_) async => throw http.ClientException('offline'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Lavadero'), findsNWidgets(2));
    expect(find.text('No he podido cargar los comentarios.'), findsOneWidget);
    expect(find.text('Enviar'), findsOneWidget);
  });
}
