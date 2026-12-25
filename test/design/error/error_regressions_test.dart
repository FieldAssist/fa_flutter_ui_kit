import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fa_flutter_api_client/fa_flutter_api_client.dart';
import 'package:fa_flutter_ui_kit/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

const _strings = FaErrorStrings();

const _darkBand = FaErrorState(
  screenId: 'no_internet',
  tone: FaErrorTone.warning,
  placement: FaErrorPlacement.fullPage,
  title: 'No internet here',
);

void _statusBar(WidgetTester tester) {
  tester.view.padding = const FakeViewPadding(top: 24);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets(
      'FaErrorState: dark band page popped over a dark app bar → the app '
      'bar\'s light status bar icons stay', (tester) async {
    _statusBar(tester);
    await tester.pumpWidget(gtLikeHost(Scaffold(
      appBar: AppBar(systemOverlayStyle: SystemUiOverlayStyle.light),
    )));
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    unawaited(
      navigator.push(MaterialPageRoute<void>(builder: (_) => _darkBand)),
    );
    await tester.pumpAndSettle();

    navigator.pop();
    await tester.pumpAndSettle();

    expect(
      SystemChrome.latestStyle?.statusBarIconBrightness,
      Brightness.light,
    );
  });

  testWidgets(
      'FaErrorState: dark band below a SafeArea → status bar icons untouched',
      (tester) async {
    _statusBar(tester);
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
    await tester.pump();

    await tester.pumpWidget(
      gtLikeHost(const Scaffold(body: SafeArea(child: _darkBand))),
    );
    await tester.pump();

    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.dark);
  });

  for (final status in ['Forbidden', 'unauthorized', ' Bad Request ']) {
    test('faRepFacingMessage: 403 body is only "$status" → null', () {
      final options = RequestOptions(path: '/x');
      final error = UnauthorizedError(
        requestOptions: options,
        response: Response(
          requestOptions: options,
          statusCode: 403,
          data: {'message': status},
        ),
      );

      expect(faRepFacingMessage(error), isNull);
    });
  }

  for (final (name, screen) in <(String, Widget)>[
    ('mobile data off', const FaNoInternetScreen(error: null)),
    ('location', const FaLocationScreen(error: null)),
    ('login ended', const FaLoginEndedScreen()),
    (
      'phone settings',
      const FaPhoneSettingsScreen(
        isDeveloperMode: true,
        isAutoTimeZoneEnabled: true,
        isAutoTimeEnabled: true,
        isJailBroken: false,
        isRealDevice: true,
      ),
    ),
  ]) {
    testWidgets(
        '$name: Get help tapped later → report has the time the screen showed',
        (tester) async {
      FaErrorReport? report;
      await tester.pumpWidget(gtLikeHost(FaErrorHost(
        data: () => FaErrorHostData(
          isMobileDataOff: () async => true,
          createSupportCode: (r) async {
            report = r;
            return null;
          },
        ),
        child: screen,
      )));
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      final afterShown = DateTime.now();

      await tester.tap(find.bySemanticsIdentifier(FaErrorIds.link));
      await tester.pumpAndSettle();

      expect(report!.time.isBefore(afterShown), isTrue);
    });
  }

  testWidgets('FaStepList: light company colour → current number is dark',
      (tester) async {
    await tester.pumpWidget(gtLikeHost(
      const FaStepList(steps: [FaStep(text: 'Turn it on')], current: 0),
      primary: const Color(0xFFFFE082),
    ));
    final look = FaErrorLook.of(tester.element(find.byType(FaStepList)));

    expect(tester.widget<Text>(find.text('1')).style?.color, look.textPrimary);
  });

  testWidgets(
      'FaNoInternetScreen: back online 1 s after Try again → retries by itself '
      'once the quiet window ends', (tester) async {
    final online = StreamController<void>.broadcast();
    addTearDown(online.close);
    var retries = 0;
    await tester.pumpWidget(gtLikeHost(FaErrorHost(
      data: () => FaErrorHostData(onlineAgain: online.stream),
      child: FaNoInternetScreen(error: null, onRetry: () => retries++),
    )));

    await tester.tap(find.text(_strings.tryAgain));
    await tester.pump(const Duration(seconds: 1));
    online.add(null);
    await tester.pump(const Duration(milliseconds: 1900));
    expect(retries, 1);
    await tester.pump(const Duration(milliseconds: 200));

    expect(retries, 2);
  });
}
