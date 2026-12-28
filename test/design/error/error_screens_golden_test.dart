@Tags(['golden'])
library;

import 'dart:async';
import 'dart:io';

import 'package:fa_flutter_ui_kit/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

/// The nine error screens under three host themes, to prove the colours, the
/// company gradient on the filled button and the Poppins text all come from
/// the host, with no hard-coded navy.
///
/// Regenerate: `flutter test --update-goldens <this file>`, then open every
/// PNG (plan Task 14, Step 2).

class _Speaker implements FaSpeaker {
  @override
  Future<bool> canSpeak(String languageTag) async => true;

  @override
  Future<void> speak(String text, String languageTag) async {}

  @override
  Future<void> stop() async {}
}

typedef _Theme = ({String name, Color primary, LinearGradient? gradient});

const List<_Theme> _themes = [
  (name: 'no_config', primary: Color(0xFF072A72), gradient: null),
  // What GT's `getDefaultGradient` makes from company colours alone.
  (
    name: 'colours_no_gradient',
    primary: Color(0xFFD84315),
    gradient: LinearGradient(colors: [Color(0xFFEE6C35), Color(0xFFD84315)]),
  ),
  (
    name: 'with_gradient',
    primary: Color(0xFF00796B),
    gradient: LinearGradient(
      colors: [Color(0xFF004D40), Color(0xFF26A69A), Color(0xFF80CBC4)],
    ),
  ),
];

/// [pushed] screens sit on a second route, so Go back and the back arrow
/// show, as in the reference frames. 00, 03b and 07 are root pages in GT.
typedef _Screen = ({String key, bool pushed, Widget screen});

const _full = FaErrorPlacement.fullPage;

void _noop() {}

final List<_Screen> _screens = [
  (
    key: '00_app_did_not_open',
    pushed: false,
    screen: const FaAppDidNotOpenScreen(
        error: 'x', onRetry: _noop, placement: _full),
  ),
  (
    key: '01_page_did_not_open',
    pushed: true,
    screen: const FaPageDidNotOpenScreen(
        error: null, onRetry: _noop, placement: _full),
  ),
  (
    key: '03_no_access',
    pushed: true,
    screen: const FaNoAccessScreen(error: null, placement: _full),
  ),
  (
    key: '03b_login_ended',
    pushed: false,
    screen: const FaLoginEndedScreen(),
  ),
  (
    key: '04_system_down',
    pushed: true,
    screen:
        const FaSystemDownScreen(error: null, onRetry: _noop, placement: _full),
  ),
  (
    key: '05_no_internet',
    pushed: true,
    screen:
        const FaNoInternetScreen(error: null, onRetry: _noop, placement: _full),
  ),
  (
    key: '06_mobile_data_off',
    pushed: true,
    screen:
        const FaNoInternetScreen(error: null, onRetry: _noop, placement: _full),
  ),
  (
    key: '07_phone_settings',
    pushed: false,
    screen: const FaPhoneSettingsScreen(
      isDeveloperMode: true,
      isAutoTimeZoneEnabled: false,
      isAutoTimeEnabled: false,
      isJailBroken: false,
      isRealDevice: true,
    ),
  ),
  (
    key: '08_location',
    pushed: true,
    screen: const FaLocationScreen(
      error: null,
      onRetry: _noop,
      hasSettingButton: true,
      placement: _full,
    ),
  ),
];

_Screen _screen(String key) => _screens.firstWhere((s) => s.key == key);

FaErrorHostData _hostData({required bool mobileDataOff}) => FaErrorHostData(
      userName: 'Ravi Kumar',
      userId: '20418',
      appVersion: '7.4.0',
      contextTitle: "Today's shops",
      contextSubtitle: 'Gandhi Nagar beat',
      managerPhone: '+919800000001',
      supportPhone: '+911800000000',
      worksOffline: true,
      unsentWork: () async => const FaUnsentWork(entries: 3),
      onlineAgain: const Stream<void>.empty(),
      isMobileDataOff: mobileDataOff ? () async => true : null,
      onLoginAgain: _noop,
      speaker: _Speaker(),
    );

Future<void> _show(
  WidgetTester tester,
  _Screen s,
  _Theme t, {
  Size size = const Size(393, 851),
  double textScale = 1,
  TextDirection direction = TextDirection.ltr,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final data = _hostData(mobileDataOff: s.key == '06_mobile_data_off');
  final page = FaErrorHost(data: () => data, child: s.screen);
  await tester.pumpWidget(gtLikeHost(
    s.pushed ? const SizedBox() : page,
    primary: t.primary,
    gradient: t.gradient,
    direction: direction,
    textScale: textScale,
  ));
  if (s.pushed) {
    unawaited(tester.state<NavigatorState>(find.byType(Navigator)).push(
          PageRouteBuilder<void>(
            pageBuilder: (_, __, ___) => page,
            transitionDuration: Duration.zero,
          ),
        ));
  }
  // Settles the push, `unsentWork`, `isMobileDataOff` and `canSpeak`. 04's
  // countdown ticks once a second, after this has returned.
  await tester.pumpAndSettle();

  expect(find.text(const FaErrorStrings().listen), findsOneWidget);
  if (s.key == '04_system_down') {
    expect(find.text('Trying again in 15 seconds'), findsOneWidget);
  }
}

Future<void> _match(String name) => expectLater(
    find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));

/// The kit's pubspec has no `uses-material-design`, so tests draw icons as
/// boxes. The SDK ships the font next to `flutter_tester`
/// (`bin/cache/artifacts/engine/<host>/flutter_tester`).
Future<void> _loadMaterialIcons() async {
  final artifacts = File(Platform.resolvedExecutable).parent.parent.parent;
  final font =
      File('${artifacts.path}/material_fonts/MaterialIcons-Regular.otf');
  await (FontLoader('MaterialIcons')
        ..addFont(font.readAsBytes().then(ByteData.sublistView)))
      .load();
}

void main() {
  setUpAll(() async {
    // The DEBUG ribbon would cover the Listen pill.
    WidgetsApp.debugAllowBannerOverride = false;
    await loadPoppins();
    await _loadMaterialIcons();
  });

  // 0.5 → no spread: 04's first wait is exactly 15 s.
  setUp(() => FaRetryCountdown.debugResetCarryOver(
        FaRetrySchedule(nextDouble: () => 0.5),
      ));

  for (final s in _screens) {
    for (final t in _themes) {
      testWidgets('${s.key} under ${t.name}', (tester) async {
        await _show(tester, s, t);
        await _match('${s.key}_${t.name}');
      });
    }
  }

  for (final key in [
    '00_app_did_not_open',
    '04_system_down',
    '07_phone_settings',
  ]) {
    testWidgets('$key at 360×640, text scale 1.5', (tester) async {
      await _show(tester, _screen(key), _themes.first,
          size: const Size(360, 640), textScale: 1.5);
      await _match('${key}_360x640_1.5x');
    });
  }

  testWidgets('05_no_internet right to left', (tester) async {
    await _show(tester, _screen('05_no_internet'), _themes.first,
        direction: TextDirection.rtl);
    await _match('05_no_internet_rtl');
  });
}
