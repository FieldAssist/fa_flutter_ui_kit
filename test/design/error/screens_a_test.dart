import 'dart:async';

import 'package:fa_flutter_ui_kit/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

const _s = FaErrorStrings();

class _FakeSpeaker implements FaSpeaker {
  final spoken = <String>[];

  @override
  Future<bool> canSpeak(String languageTag) async => true;

  @override
  Future<void> speak(String text, String languageTag) async => spoken.add(text);

  @override
  Future<void> stop() async {}
}

Widget _hosted(Widget screen,
        [FaErrorHostData data = const FaErrorHostData()]) =>
    FaErrorHost(data: () => data, child: screen);

/// Shows [page] on a second route, so `Navigator.canPop` is true.
Future<void> _push(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(gtLikeHost(const SizedBox()));
  unawaited(
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(MaterialPageRoute<void>(builder: (_) => page)),
  );
  await tester.pumpAndSettle();
}

Finder _id(String id) => find.bySemanticsIdentifier(id);

Finder _labelOf(String id, String label) =>
    find.descendant(of: _id(id), matching: find.text(label));

void main() {
  setUpAll(loadPoppins);

  setUp(() => FaRetryCountdown.debugResetCarryOver(
        // 0.5 → no spread: the first wait is exactly 15 s.
        FaRetrySchedule(nextDouble: () => 0.5),
      ));

  group('00 app did not open', () {
    Future<void> pump00(
      WidgetTester tester,
      Future<FaUnsentWork> Function()? unsentWork, {
      VoidCallback? onRetry,
    }) async {
      await tester.pumpWidget(gtLikeHost(_hosted(
        FaAppDidNotOpenScreen(error: 'x', onRetry: onRetry ?? () {}),
        FaErrorHostData(unsentWork: unsentWork),
      )));
      await tester.pumpAndSettle();
    }

    testWidgets(
        'unsentWork entries 3 → shows "3 entries are still on this phone."',
        (tester) async {
      await pump00(tester, () async => const FaUnsentWork(entries: 3));
      expect(find.text(_s.doNotUninstallTitle), findsOneWidget);
      expect(find.text('3 entries are still on this phone.'), findsOneWidget);
      expect(find.byIcon(Icons.phonelink_erase_rounded), findsOneWidget);
    });

    testWidgets(
        'unsentWork entries 1 → shows the singular "1 entry is still on this '
        'phone."', (tester) async {
      await pump00(tester, () async => const FaUnsentWork(entries: 1));
      expect(find.text('1 entry is still on this phone.'), findsOneWidget);
    });

    testWidgets(
        'unsentWork otherWaiting only → shows "Some of your work is still on this phone."',
        (tester) async {
      await pump00(tester, () async => const FaUnsentWork(otherWaiting: true));
      expect(find.text('Some of your work is still on this phone.'),
          findsOneWidget);
    });

    testWidgets('unsentWork none → no warning notice', (tester) async {
      await pump00(tester, () async => FaUnsentWork.none);
      expect(find.text(_s.doNotUninstallTitle), findsNothing);
    });

    testWidgets('unsentWork throws → no warning notice, no exception',
        (tester) async {
      await pump00(tester, () => throw StateError('db closed'));
      expect(tester.takeException(), isNull);
      expect(find.text(_s.doNotUninstallTitle), findsNothing);
      expect(find.text(_s.appDidNotOpenTitle), findsOneWidget);
    });

    testWidgets('unsentWork future fails → no warning notice, no exception',
        (tester) async {
      await pump00(tester, () async => throw StateError('db closed'));
      expect(tester.takeException(), isNull);
      expect(find.text(_s.doNotUninstallTitle), findsNothing);
      expect(find.text(_s.appDidNotOpenTitle), findsOneWidget);
    });

    testWidgets(
        'no onRetry → "Close the app and open it again." and no Load again',
        (tester) async {
      await tester.pumpWidget(gtLikeHost(_hosted(
        const FaAppDidNotOpenScreen(error: 'x'),
      )));
      await tester.pumpAndSettle();
      expect(find.text('Close the app and open it again.'), findsOneWidget);
      expect(find.text(_s.loadAgain), findsNothing);
      expect(find.text(_s.signalHint), findsNothing);
    });

    testWidgets('onRetry → Load again calls it, signal hint shown',
        (tester) async {
      var calls = 0;
      await pump00(tester, null, onRetry: () => calls++);
      expect(find.text(_s.signalHint), findsOneWidget);
      await tester.tap(_labelOf(FaErrorIds.primary, _s.loadAgain));
      await tester.pumpAndSettle();
      expect(calls, 1);
    });

    testWidgets('Listen reads title, reason, then the shown notices in order',
        (tester) async {
      final speaker = _FakeSpeaker();
      await tester.pumpWidget(gtLikeHost(_hosted(
        FaAppDidNotOpenScreen(error: 'x', onRetry: () {}),
        FaErrorHostData(
          speaker: speaker,
          unsentWork: () async => const FaUnsentWork(entries: 3),
        ),
      )));
      await tester.pumpAndSettle();
      await tester.tap(_id(FaErrorIds.listen));
      await tester.pumpAndSettle();
      expect(
          speaker.spoken.single,
          [
            _s.appDidNotOpenTitle,
            _s.appDidNotOpenReason,
            _s.doNotUninstallTitle,
            '3 entries are still on this phone.',
            _s.signalHint,
          ].join('. '));
    });

    testWidgets('Get help: code made once, however many times it opens',
        (tester) async {
      var made = 0;
      FaErrorReport? got;
      await tester.pumpWidget(gtLikeHost(_hosted(
        FaAppDidNotOpenScreen(error: 'boom', onRetry: () {}),
        FaErrorHostData(createSupportCode: (r) async {
          made++;
          got = r;
          return '4821';
        }),
      )));
      await tester.pumpAndSettle();
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      final beforeTap = DateTime.now();
      for (var i = 0; i < 2; i++) {
        await tester.tap(_id(FaErrorIds.link));
        await tester.pumpAndSettle();
        expect(find.text('4821'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();
      }
      expect(made, 1);
      expect(got!.error, 'boom');
      expect(got!.time.isBefore(beforeTap), isTrue,
          reason: 'time is when the screen showed');
    });
  });

  group('01 page did not open', () {
    testWidgets('message "Beat locked" → reason text is "Beat locked"',
        (tester) async {
      await tester.pumpWidget(gtLikeHost(_hosted(
        FaPageDidNotOpenScreen(
            error: null, message: 'Beat locked', onRetry: () {}),
      )));
      await tester.pumpAndSettle();
      expect(find.text('Beat locked'), findsOneWidget);
      expect(find.text(_s.pageDidNotOpenReason), findsNothing);
      expect(find.byType(FaPageLoadingVisual), findsOneWidget);
    });

    testWidgets('worksOffline false → no "Your saved entries are safe."',
        (tester) async {
      Widget screen(bool offline) => gtLikeHost(_hosted(
            FaPageDidNotOpenScreen(error: null, onRetry: () {}),
            FaErrorHostData(worksOffline: offline),
          ));
      await tester.pumpWidget(screen(true));
      await tester.pumpAndSettle();
      expect(find.text('Your saved entries are safe.'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(screen(false));
      await tester.pumpAndSettle();
      expect(find.text('Your saved entries are safe.'), findsNothing);
    });

    testWidgets('Try again → onRetry; Go back only when the route can pop',
        (tester) async {
      var calls = 0;
      final screen = _hosted(
        FaPageDidNotOpenScreen(error: null, onRetry: () => calls++),
      );
      await tester.pumpWidget(gtLikeHost(screen));
      await tester.pumpAndSettle();
      expect(find.text(_s.goBack), findsNothing);
      await tester.tap(_labelOf(FaErrorIds.primary, _s.tryAgain));
      await tester.pumpAndSettle();
      expect(calls, 1);

      await _push(tester, screen);
      expect(_labelOf(FaErrorIds.secondary, _s.goBack), findsOneWidget);
    });

    testWidgets('showGoBack false → no Go back on a pushed route',
        (tester) async {
      await _push(
        tester,
        _hosted(const FaPageDidNotOpenScreen(error: null, showGoBack: false)),
      );
      expect(find.text(_s.goBack), findsNothing);
    });

    testWidgets('no onRetry → no Try again', (tester) async {
      await tester.pumpWidget(gtLikeHost(_hosted(
        const FaPageDidNotOpenScreen(error: null),
      )));
      await tester.pumpAndSettle();
      expect(find.text(_s.tryAgain), findsNothing);
    });
  });

  group('03 no access', () {
    testWidgets('tap Go back on a pushed route → route popped', (tester) async {
      await _push(tester, _hosted(const FaNoAccessScreen(error: null)));
      expect(find.text(_s.noAccessTitle), findsOneWidget);
      expect(find.text(_s.noAccessReason), findsOneWidget);
      await tester.tap(_labelOf(FaErrorIds.primary, _s.goBack));
      await tester.pumpAndSettle();
      expect(find.text(_s.noAccessTitle), findsNothing);
    });

    testWidgets('onBack given → Go back calls it instead of popping',
        (tester) async {
      var backs = 0;
      await _push(
        tester,
        _hosted(FaNoAccessScreen(error: null, onBack: () => backs++)),
      );
      await tester.tap(_labelOf(FaErrorIds.primary, _s.goBack));
      await tester.pumpAndSettle();
      expect(backs, 1);
      expect(find.text(_s.noAccessTitle), findsOneWidget);
    });

    testWidgets(
        'message replaces the reason; root route has no Go back; onRetry ignored',
        (tester) async {
      await tester.pumpWidget(gtLikeHost(_hosted(
        FaNoAccessScreen(
            error: null, message: 'Beat not assigned', onRetry: () {}),
      )));
      await tester.pumpAndSettle();
      expect(find.text('Beat not assigned'), findsOneWidget);
      expect(find.text(_s.goBack), findsNothing);
      expect(find.text(_s.tryAgain), findsNothing);
    });
  });

  testWidgets('root route: opening Get help does not show Go back',
      (tester) async {
    await tester.pumpWidget(gtLikeHost(_hosted(
      FaPageDidNotOpenScreen(error: null, onRetry: () {}),
    )));
    await tester.pumpAndSettle();
    await tester.tap(_id(FaErrorIds.link));
    await tester.pumpAndSettle();
    expect(find.text(_s.detailsForSupport), findsOneWidget);
    expect(find.text(_s.goBack), findsNothing);
  });

  group('04 system down', () {
    testWidgets(
        'onRetry set → countdown "Trying again in 15 seconds" shown; Try now calls onRetry once',
        (tester) async {
      var calls = 0;
      await tester.pumpWidget(gtLikeHost(_hosted(
        FaSystemDownScreen(error: null, onRetry: () => calls++),
      )));
      await tester.pump();
      expect(find.text('Trying again in 15 seconds'), findsOneWidget);
      await tester.tap(_labelOf(FaErrorIds.secondary, _s.tryNow));
      await tester.pump();
      expect(calls, 1);
      expect(find.text(_s.statusNotWorking), findsOneWidget);
      // Root route: nothing to go back to.
      expect(_id(FaErrorIds.primary), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('screen leaves mid-countdown → onRetry never called later',
        (tester) async {
      var calls = 0;
      await tester.pumpWidget(gtLikeHost(_hosted(
        FaSystemDownScreen(error: null, onRetry: () => calls++),
      )));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 20));
      expect(calls, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('compact (unbounded height) → countdown kept, chain dropped',
        (tester) async {
      await tester.pumpWidget(gtLikeHost(_hosted(
        ListView(children: [FaSystemDownScreen(error: null, onRetry: () {})]),
      )));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Trying again in 15 seconds'), findsOneWidget);
      expect(find.byType(FaConnectionChain), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('no onRetry → no countdown, no Try now', (tester) async {
      await tester.pumpWidget(gtLikeHost(_hosted(
        const FaSystemDownScreen(error: null),
      )));
      await tester.pump();
      expect(find.byType(FaRetryCountdown), findsNothing);
      expect(find.text(_s.tryNow), findsNothing);
    });

    testWidgets('worksOffline true → primary label "Keep taking orders"',
        (tester) async {
      var backs = 0;
      await _push(
        tester,
        _hosted(
          FaSystemDownScreen(error: null, onBack: () => backs++),
          const FaErrorHostData(worksOffline: true),
        ),
      );
      expect(find.text(_s.canStillTakeOrders), findsOneWidget);
      await tester.tap(_labelOf(FaErrorIds.primary, _s.keepTakingOrders));
      await tester.pumpAndSettle();
      expect(backs, 1);
    });

    testWidgets('worksOffline false → primary "Go back", no offline notice',
        (tester) async {
      await _push(tester, _hosted(const FaSystemDownScreen(error: null)));
      expect(_labelOf(FaErrorIds.primary, _s.goBack), findsOneWidget);
      expect(find.text(_s.canStillTakeOrders), findsNothing);
    });

    testWidgets('message goes to Details only, never the reason line',
        (tester) async {
      const dump = 'DioException [bad response]: status 503';
      await tester.pumpWidget(gtLikeHost(_hosted(
        const FaSystemDownScreen(error: null, message: dump),
      )));
      await tester.pumpAndSettle();
      expect(find.text(dump), findsNothing);
      expect(find.text(_s.systemDownReason), findsOneWidget);
      await tester.tap(_id(FaErrorIds.link));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_s.detailsForSupport));
      await tester.pumpAndSettle();
      expect(find.text(dump), findsOneWidget);
    });
  });
}
