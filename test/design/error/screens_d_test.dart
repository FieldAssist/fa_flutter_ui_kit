import 'dart:async';

import 'package:fa_flutter_core/fa_flutter_core.dart' show GeolocatorPlatform;
import 'package:fa_flutter_ui_kit/design.dart';
import 'package:fa_flutter_ui_kit/src/core/location_info/location_exception.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_geolocator_platform.dart';
import '../test_helpers.dart';

const _s = FaErrorStrings();

/// Also counts requests to open the app's settings page, which the shared
/// fake leaves unimplemented.
class _AppSettingsGeolocator extends FakeGeolocatorPlatform {
  _AppSettingsGeolocator(super.isLocationServiceEnabled);

  int openAppSettingsCalls = 0;

  @override
  Future<bool> openAppSettings() async {
    openAppSettingsCalls++;
    return true;
  }
}

/// The `Semantics` widget carrying [id], offstage included, so a pinned
/// action below the fold can be scrolled to.
Finder _byId(String id) => find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.identifier == id,
      skipOffstage: false,
    );

Future<void> _tapId(WidgetTester tester, String id) async {
  await tester.ensureVisible(_byId(id));
  await tester.pump();
  await tester.tap(find.bySemanticsIdentifier(id));
  await tester.pump();
}

void main() {
  late GeolocatorPlatform originalPlatform;

  setUp(() => originalPlatform = GeolocatorPlatform.instance);

  tearDown(() => GeolocatorPlatform.instance = originalPlatform);

  // Copied from test/widgets/common/error/location_error_test.dart; only the
  // widget under test differs.
  testWidgets(
      'Turn on location: plugin throws LOCATION_SERVICES_DISABLED '
      '→ opens location settings', (tester) async {
    final platform = FakeGeolocatorPlatform(
      () async => throw PlatformException(code: 'LOCATION_SERVICES_DISABLED'),
    );
    GeolocatorPlatform.instance = platform;
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              FaLocationScreen(
                error: null,
                message: 'Location is off',
                hasSettingButton: true,
              ),
            ],
          ),
        ),
      ),
    );

    await tester.ensureVisible(find.text('Turn on location'));
    await tester.pump();
    await tester.tap(find.text('Turn on location'));
    await tester.pump();

    expect(platform.openLocationSettingsCalls, 1);
  });

  testWidgets(
      '08: LOCATION_SERVICES_DISABLED → Turn on location opens location '
      'settings, then onRetry once', (tester) async {
    final platform = FakeGeolocatorPlatform(
      () async => throw PlatformException(code: 'LOCATION_SERVICES_DISABLED'),
    );
    GeolocatorPlatform.instance = platform;
    // How many times settings had opened when each retry ran.
    final settingsOpenedAtRetry = <int>[];
    await tester.pumpWidget(gtLikeHost(Scaffold(
      body: FaLocationScreen(
        error: const LocationException('Oops! Location is turned off'),
        hasSettingButton: true,
        onRetry: () =>
            settingsOpenedAtRetry.add(platform.openLocationSettingsCalls),
      ),
    )));

    await _tapId(tester, FaErrorIds.primary);

    expect(platform.openLocationSettingsCalls, 1);
    expect(settingsOpenedAtRetry, [1]);
  });

  testWidgets(
      '08: hasSettingButton false → no Turn on location, Retry is filled',
      (tester) async {
    var retries = 0;
    await tester.pumpWidget(gtLikeHost(Scaffold(
      body: FaLocationScreen(
        error: const LocationException('Oops! Location is turned off'),
        onRetry: () => retries++,
      ),
    )));

    expect(find.text(_s.turnOnLocation), findsNothing);
    expect(_byId(FaErrorIds.secondary), findsNothing);
    await _tapId(tester, FaErrorIds.primary);
    expect(retries, 1);
  });

  testWidgets(
      '08: location service on → Turn on location opens app settings, '
      'then onRetry once', (tester) async {
    final platform = _AppSettingsGeolocator(() async => true);
    GeolocatorPlatform.instance = platform;
    var retries = 0;
    await tester.pumpWidget(gtLikeHost(Scaffold(
      body: FaLocationScreen(
        error: null,
        hasSettingButton: true,
        onRetry: () => retries++,
      ),
    )));

    await _tapId(tester, FaErrorIds.primary);

    expect(platform.openAppSettingsCalls, 1);
    expect(platform.openLocationSettingsCalls, 0);
    expect(retries, 1);
  });

  testWidgets(
      '08: screen leaves while Turn on location runs → onRetry never called',
      (tester) async {
    final serviceCheck = Completer<bool>();
    final platform = FakeGeolocatorPlatform(() => serviceCheck.future);
    GeolocatorPlatform.instance = platform;
    var retries = 0;
    await tester.pumpWidget(gtLikeHost(Scaffold(
      body: FaLocationScreen(
        error: null,
        hasSettingButton: true,
        onRetry: () => retries++,
      ),
    )));

    await _tapId(tester, FaErrorIds.primary);
    await tester.pumpWidget(const SizedBox());
    serviceCheck.complete(false);
    await tester.pump();

    expect(platform.openLocationSettingsCalls, 1);
    expect(retries, 0);
  });

  testWidgets(
      '08: error LocationException("Please Allow Location Permission"), '
      'no message → that text is the title', (tester) async {
    await tester.pumpWidget(gtLikeHost(const Scaffold(
      body: FaLocationScreen(
        error: LocationException('Please Allow Location Permission'),
      ),
    )));

    expect(find.text('Please Allow Location Permission'), findsOneWidget);
    expect(find.text(_s.locationFallbackTitle), findsNothing);
    expect(find.text(_s.locationReason), findsOneWidget);
    expect(
      find.bySemanticsIdentifier(FaErrorIds.screen('location')),
      findsOneWidget,
    );
  });

  testWidgets('08: tips render bold spans for "Location Services"',
      (tester) async {
    await tester.pumpWidget(gtLikeHost(const Scaffold(
      body: FaLocationScreen(error: LocationException('Location is off')),
    )));

    final tip = find.byWidgetPredicate((w) =>
        w is RichText && w.text.toPlainText().contains('Location Services'));
    expect(tip, findsOneWidget);
    TextSpan? bold;
    tester.widget<RichText>(tip).text.visitChildren((span) {
      if (span is TextSpan && span.text == 'Location Services') bold = span;
      return true;
    });
    final look = FaErrorLook.of(tester.element(tip));
    expect(bold?.style, look.bodyStrong);
    // All four tips, markers stripped.
    expect(
      find.byWidgetPredicate((w) =>
          w is RichText &&
          w.text.toPlainText().contains('restart your device')),
      findsOneWidget,
    );
    expect(find.textContaining('**', findRichText: true), findsNothing);
  });

  testWidgets(
      '08: title falls back past a blank message and a non-MyException error',
      (tester) async {
    Future<void> pump(Object? error, {String? message}) =>
        tester.pumpWidget(gtLikeHost(Scaffold(
          body: FaLocationScreen(
            key: UniqueKey(),
            error: error,
            message: message,
          ),
        )));

    await pump(Exception('boom'));
    expect(tester.takeException(), isNull);
    expect(find.text(_s.locationFallbackTitle), findsOneWidget);

    await pump(const LocationException('From the exception'), message: '  ');
    expect(find.text('From the exception'), findsOneWidget);

    await pump(const LocationException('From the exception'),
        message: 'From the caller');
    expect(find.text('From the caller'), findsOneWidget);
  });

  testWidgets(
      '08: with Turn on location, Retry is outlined → onRetry once; '
      'no onRetry → no Retry', (tester) async {
    var retries = 0;
    await tester.pumpWidget(gtLikeHost(Scaffold(
      body: FaLocationScreen(
        error: null,
        hasSettingButton: true,
        onRetry: () => retries++,
      ),
    )));
    expect(find.text(_s.retry), findsOneWidget);
    await _tapId(tester, FaErrorIds.secondary);
    expect(retries, 1);

    await tester.pumpWidget(gtLikeHost(
      const Scaffold(body: FaLocationScreen(error: null)),
    ));
    expect(find.text(_s.retry), findsNothing);
  });

  testWidgets(
      '08: Get help twice → one support code, report carries error and message',
      (tester) async {
    final reports = <FaErrorReport>[];
    const error = LocationException('Location is off');
    await tester.pumpWidget(gtLikeHost(FaErrorHost(
      data: () => FaErrorHostData(createSupportCode: (r) async {
        reports.add(r);
        return '4821';
      }),
      child: const Scaffold(
        body: FaLocationScreen(error: error, message: 'Turn it on'),
      ),
    )));

    for (var i = 0; i < 2; i++) {
      await _tapId(tester, FaErrorIds.link);
      await tester.pumpAndSettle();
      expect(find.text('4821'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
    }

    expect(reports, hasLength(1));
    expect(reports.single.error, same(error));
    expect(reports.single.message, 'Turn it on');
  });
}
