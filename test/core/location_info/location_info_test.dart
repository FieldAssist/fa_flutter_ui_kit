import 'dart:async';

import 'package:fa_flutter_core/fa_flutter_core.dart';
import 'package:fa_flutter_ui_kit/fa_flutter_ui_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_geolocator_platform.dart';

void main() {
  late GeolocatorPlatform originalPlatform;
  late LocationInfoImpl locationInfo;

  setUp(() {
    originalPlatform = GeolocatorPlatform.instance;
    locationInfo = LocationInfoImpl(navKey: null);
  });

  tearDown(() => GeolocatorPlatform.instance = originalPlatform);

  test(
      'isLocationEnabled: plugin throws LOCATION_SERVICES_DISABLED '
      '→ returns false', () async {
    GeolocatorPlatform.instance = FakeGeolocatorPlatform(
      () async => throw PlatformException(code: 'LOCATION_SERVICES_DISABLED'),
    );

    final isEnabled = await locationInfo.isLocationEnabled();

    expect(isEnabled, isFalse);
  });

  test('isLocationEnabled: any other PlatformException → rethrows', () async {
    GeolocatorPlatform.instance = FakeGeolocatorPlatform(
      () async => throw PlatformException(code: 'ACTIVITY_MISSING'),
    );

    // only the disabled-service code means "off"; other failures still surface
    await expectLater(
      locationInfo.isLocationEnabled(),
      throwsA(isA<PlatformException>()),
    );
  });

  test(
      'position stream: location service switched off '
      '→ error is handled, not left uncaught', () async {
    final positions = StreamController<Position>();
    GeolocatorPlatform.instance = FakeGeolocatorPlatform(
      () async => false,
      positionStream: positions.stream,
    );
    addTearDown(locationInfo.stopLocationFetchStream);
    final uncaught = <Object>[];

    await runZonedGuarded(() async {
      locationInfo.startLocationFetchStream();
      positions.addError(const LocationServiceDisabledException());
      await pumpEventQueue();
    }, (e, _) => uncaught.add(e));

    expect(uncaught, isEmpty);
  });

  testWidgets(
      'location-off page: Retry tapped again before the first tap closes it '
      '→ closes only that page', (tester) async {
    var isServiceOn = false;
    GeolocatorPlatform.instance =
        FakeGeolocatorPlatform(() async => isServiceOn);
    final navKey = GlobalKey<NavigatorState>();
    locationInfo = LocationInfoImpl(navKey: navKey);
    await tester.pumpWidget(
      MaterialApp(navigatorKey: navKey, home: const Text('home')),
    );
    locationInfo.startLocationServiceCheckTimer();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    final retry =
        tester.widget<AppErrorPage>(find.byType(AppErrorPage)).onRetryTap!;
    isServiceOn = true;

    // three taps start before the first one's location check returns
    retry();
    retry();
    retry();
    await tester.pumpAndSettle();
    // Retry restarts the 1 s check; stop it so the test can end
    locationInfo.locationCheckTimer?.cancel();

    // the queued taps must not pop the page under the location-off page
    expect(find.text('home'), findsOneWidget);
  });
}
