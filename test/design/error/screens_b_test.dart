import 'dart:async';

import 'package:fa_flutter_ui_kit/design.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

const _strings = FaErrorStrings();

Widget _screen(FaErrorHostData host, {VoidCallback? onRetry}) => FaErrorHost(
      data: () => host,
      child: FaNoInternetScreen(
        error: 'offline',
        message: 'socket closed',
        onRetry: onRetry,
      ),
    );

Future<bool> _throwsNow() => throw StateError('no telephony');

Future<bool> _throwsLater() async => throw StateError('no telephony');

const _settingsChannel = MethodChannel('com.spencerccf.app_settings/methods');
const _panel = ('openSettingsPanel', {'type': 'internetConnectivity'});
const _wireless =
    ('openSettings', {'asAnotherTask': false, 'type': 'wireless'});

/// Records the app_settings calls made for the rest of the test.
List<MethodCall> _recordSettings(WidgetTester tester) {
  final messenger = tester.binding.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  messenger.setMockMethodCallHandler(_settingsChannel, (call) async {
    calls.add(call);
    return null;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(_settingsChannel, null));
  return calls;
}

/// Records compare maps by identity, so method and arguments go separately.
void _expectCalls(
  List<MethodCall> calls,
  List<(String, Map<String, Object>)> expected,
) {
  expect(calls.map((c) => c.method), expected.map((e) => e.$1));
  expect(calls.map((c) => c.arguments), expected.map((e) => e.$2));
}

/// Stands in for the Android version lookup for the rest of the test.
void _androidSdk(Future<int> Function() lookup) {
  FaNoInternetScreen.debugAndroidSdkInt = lookup;
  addTearDown(() => FaNoInternetScreen.debugAndroidSdkInt = null);
}

void main() {
  // Real file reads hang inside testWidgets' fake async zone.
  setUpAll(loadPoppins);

  testWidgets(
      'FaNoInternetScreen: isMobileDataOff true → "Mobile data is off" title',
      (tester) async {
    await tester.pumpWidget(gtLikeHost(
      _screen(FaErrorHostData(isMobileDataOff: () async => true)),
    ));
    await tester.pump();

    expect(find.text(_strings.mobileDataOffTitle), findsOneWidget);
    expect(find.text(_strings.turnOnMobileData), findsOneWidget);
    expect(
      find.bySemanticsIdentifier(FaErrorIds.screen('mobile_data_off')),
      findsOneWidget,
    );
  });

  testWidgets(
      'FaNoInternetScreen: isMobileDataOff throws → "No internet here" title',
      (tester) async {
    for (final check in [_throwsNow, _throwsLater]) {
      await tester.pumpWidget(gtLikeHost(
        _screen(FaErrorHostData(isMobileDataOff: check)),
      ));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text(_strings.noInternetTitle), findsOneWidget);
      expect(
        find.bySemanticsIdentifier(FaErrorIds.screen('no_internet')),
        findsOneWidget,
      );
      // Unmount, so the next check builds a fresh State.
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets(
      'FaNoInternetScreen: isMobileDataOff false → "No internet here" title',
      (tester) async {
    await tester.pumpWidget(gtLikeHost(
      _screen(FaErrorHostData(isMobileDataOff: () async => false)),
    ));
    await tester.pump();

    expect(find.text(_strings.noInternetTitle), findsOneWidget);
  });

  testWidgets(
      'FaNoInternetScreen: onlineAgain emits 3 times in 100 ms → onRetry called once',
      (tester) async {
    final online = StreamController<void>.broadcast();
    addTearDown(online.close);
    var retries = 0;
    await tester.pumpWidget(gtLikeHost(
      _screen(
        FaErrorHostData(onlineAgain: online.stream),
        onRetry: () => retries++,
      ),
    ));
    expect(find.text(_strings.reopensByItself), findsOneWidget);

    online.add(null);
    await tester.pump(const Duration(milliseconds: 50));
    online.add(null);
    await tester.pump(const Duration(milliseconds: 50));
    online.add(null);
    await tester.pump();
    expect(retries, 1);

    // The quiet window lasts 3 s from the retry.
    await tester.pump(const Duration(milliseconds: 2800));
    online.add(null);
    await tester.pump();
    expect(retries, 1);

    await tester.pump(const Duration(milliseconds: 200));
    online.add(null);
    await tester.pump();
    expect(retries, 2);
  });

  testWidgets(
      'FaNoInternetScreen: no onRetry → no Try again and no subscription',
      (tester) async {
    final online = StreamController<void>.broadcast();
    addTearDown(online.close);
    await tester.pumpWidget(gtLikeHost(
      _screen(FaErrorHostData(onlineAgain: online.stream)),
    ));

    expect(online.hasListener, isFalse);
    expect(find.text(_strings.tryAgain), findsNothing);
    expect(find.text(_strings.reopensByItself), findsNothing);
    expect(find.text(_strings.openInternetSettings), findsOneWidget);
  });

  testWidgets(
      'FaNoInternetScreen: Try again tapped → onRetry, and an onlineAgain '
      'event right after does not retry at once', (tester) async {
    final online = StreamController<void>.broadcast();
    addTearDown(online.close);
    var retries = 0;
    await tester.pumpWidget(gtLikeHost(
      _screen(
        FaErrorHostData(onlineAgain: online.stream),
        onRetry: () => retries++,
      ),
    ));

    await tester.tap(find.text(_strings.tryAgain));
    online.add(null);
    await tester.pump();

    expect(retries, 1);
  });

  testWidgets(
      'FaNoInternetScreen: onRetry but no onlineAgain → Try again, '
      'no reopen line', (tester) async {
    await tester.pumpWidget(gtLikeHost(
      _screen(const FaErrorHostData(), onRetry: () {}),
    ));

    expect(find.text(_strings.tryAgain), findsOneWidget);
    expect(find.text(_strings.reopensByItself), findsNothing);
  });

  testWidgets(
      'FaNoInternetScreen: onlineAgain already listened to → reported, '
      'screen shows with no reopen line', (tester) async {
    final online = StreamController<void>();
    addTearDown(online.close);
    online.stream.listen((_) {});
    await tester.pumpWidget(gtLikeHost(
      _screen(FaErrorHostData(onlineAgain: online.stream), onRetry: () {}),
    ));

    expect(tester.takeException(), isStateError);
    expect(find.text(_strings.noInternetTitle), findsOneWidget);
    expect(find.text(_strings.reopensByItself), findsNothing);
  });

  testWidgets(
      'FaNoInternetScreen: removed → onlineAgain subscription cancelled',
      (tester) async {
    final online = StreamController<void>.broadcast();
    addTearDown(online.close);
    var retries = 0;
    await tester.pumpWidget(gtLikeHost(
      _screen(
        FaErrorHostData(onlineAgain: online.stream),
        onRetry: () => retries++,
      ),
    ));
    expect(online.hasListener, isTrue);

    await tester.pumpWidget(const SizedBox());
    online.add(null);
    await tester.pump();

    expect(online.hasListener, isFalse);
    expect(retries, 0);
  });

  testWidgets(
      'FaNoInternetScreen: 05 swaps to 06 → the frame gets a fresh State',
      (tester) async {
    final off = Completer<bool>();
    await tester.pumpWidget(gtLikeHost(
      _screen(FaErrorHostData(isMobileDataOff: () => off.future)),
    ));
    expect(find.text(_strings.noInternetTitle), findsOneWidget);
    final before = tester.state(find.byType(FaErrorState));

    off.complete(true);
    await tester.pump();

    expect(find.text(_strings.mobileDataOffTitle), findsOneWidget);
    expect(tester.state(find.byType(FaErrorState)), isNot(same(before)));
  });

  testWidgets(
    'FaNoInternetScreen: settings buttons → internet panel on Android 10+ '
    '(sdk 29), wireless settings on iOS',
    (tester) async {
      final calls = _recordSettings(tester);
      _androidSdk(() async => 29);
      final expected =
          defaultTargetPlatform == TargetPlatform.iOS ? _wireless : _panel;

      await tester.pumpWidget(gtLikeHost(_screen(const FaErrorHostData())));
      await tester.tap(find.text(_strings.openInternetSettings));
      await tester.pump();

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(gtLikeHost(
        _screen(FaErrorHostData(isMobileDataOff: () async => true)),
      ));
      await tester.pump();
      await tester.tap(find.text(_strings.turnOnMobileData));
      await tester.pump();

      _expectCalls(calls, [expected, expected]);
    },
    variant: const TargetPlatformVariant(
      {TargetPlatform.android, TargetPlatform.iOS},
    ),
  );

  testWidgets(
    'FaNoInternetScreen: Android sdk 28 → wireless settings, '
    'version looked up once',
    (tester) async {
      final calls = _recordSettings(tester);
      var lookups = 0;
      _androidSdk(() async {
        lookups++;
        return 28;
      });

      await tester.pumpWidget(gtLikeHost(_screen(const FaErrorHostData())));
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text(_strings.openInternetSettings));
        await tester.pump();
      }

      _expectCalls(calls, [_wireless, _wireless]);
      expect(lookups, 1);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'FaNoInternetScreen: Android version lookup throws → wireless settings',
    (tester) async {
      final calls = _recordSettings(tester);
      _androidSdk(() => throw StateError('no device info'));

      await tester.pumpWidget(gtLikeHost(
        _screen(FaErrorHostData(isMobileDataOff: () async => true)),
      ));
      await tester.pump();
      await tester.tap(find.text(_strings.turnOnMobileData));
      await tester.pump();

      expect(tester.takeException(), isNull);
      _expectCalls(calls, [_wireless]);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
      'FaNoInternetScreen: 06 Get help opened twice → one support code, '
      'report carries error and message', (tester) async {
    final reports = <FaErrorReport>[];
    await tester.pumpWidget(gtLikeHost(
      _screen(FaErrorHostData(
        isMobileDataOff: () async => true,
        createSupportCode: (report) async {
          reports.add(report);
          return '4821';
        },
      )),
    ));
    await tester.pump();

    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text(_strings.getHelp));
      await tester.pumpAndSettle();
      expect(find.text('4821'), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
    }

    expect(reports, hasLength(1));
    expect(reports.single.error, 'offline');
    expect(reports.single.message, 'socket closed');
  });

  testWidgets(
      'FaNoInternetScreen: 05 on a pushed route, worksOffline → '
      'Keep taking orders pops; on the root route → no back action',
      (tester) async {
    const host = FaErrorHostData(worksOffline: true);
    await tester.pumpWidget(gtLikeHost(_screen(host)));
    expect(find.text(_strings.keepTakingOrders), findsNothing);
    expect(find.text(_strings.canStillTakeOrders), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(gtLikeHost(const SizedBox()));
    unawaited(tester.state<NavigatorState>(find.byType(Navigator)).push(
          MaterialPageRoute<void>(builder: (_) => _screen(host)),
        ));
    await tester.pumpAndSettle();

    await tester.tap(find.text(_strings.keepTakingOrders));
    await tester.pumpAndSettle();
    expect(find.byType(FaNoInternetScreen), findsNothing);
  });
}
