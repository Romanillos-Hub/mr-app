import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:romanillos/backend/api_client.dart';
import 'package:romanillos/main.dart';

import 'support/api.dart';

ApiClient client(Future<http.Response> Function(http.Request) handler) =>
    ApiClient(httpClient: MockClient(handler));

void main() {
  testWidgets('shows that the videos are loading, then all of them', (
    tester,
  ) async {
    final first = Completer<http.Response>();
    final videos = [
      for (var i = 0; i < 31; i++)
        videoResource(id: 'vid_$i', title: 'Vídeo $i'),
    ];
    var requests = 0;
    await tester.pumpWidget(
      MyApp(
        api: client(
          (_) => requests++ == 0
              ? first.future
              : Future.value(answer(page([videos.last]))),
        ),
      ),
    );

    expect(find.bySemanticsLabel('Cargando los vídeos'), findsOneWidget);

    first.complete(
      answer(page(videos.sublist(0, 30), next: '/api/videos?n=1')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Vídeo 0'), findsOneWidget);
    expect(find.text('Vídeo 30'), findsOneWidget);
  });

  testWidgets('says that there are no videos', (tester) async {
    await tester.pumpWidget(
      MyApp(api: client((_) async => answer(page([])))),
    );
    await tester.pumpAndSettle();

    expect(find.text('Todavía no hay vídeos.'), findsOneWidget);
  });

  for (final (problem, handler) in [
    (
      'no connection',
      (http.Request _) async => throw http.ClientException('offline'),
    ),
    (
      'a server error',
      (http.Request _) async => refusal(500, ['internal-error']),
    ),
  ]) {
    testWidgets('with $problem, says so and tries again', (tester) async {
      var fail = true;
      await tester.pumpWidget(
        MyApp(
          api: client(
            (request) => fail
                ? handler(request)
                : Future.value(answer(page([
                    videoResource(),
                  ]))),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No he podido cargar los vídeos.'), findsOneWidget);

      fail = false;
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(find.text('Lavadero'), findsOneWidget);
    });
  }

  testWidgets('large text fits on a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await tester.pumpWidget(
      MyApp(
        api: client(
          (_) async => answer(
            page([
              videoResource(title: 'La fuente vieja y el lavadero del pueblo'),
            ]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
