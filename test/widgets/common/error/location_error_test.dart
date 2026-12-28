import 'package:fa_flutter_core/fa_flutter_core.dart';
import 'package:fa_flutter_ui_kit/src/widgets/common/error/location_error.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_geolocator_platform.dart';

void main() {
  late GeolocatorPlatform originalPlatform;

  setUp(() => originalPlatform = GeolocatorPlatform.instance);

  tearDown(() => GeolocatorPlatform.instance = originalPlatform);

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
              LocationErrorWidget(
                error: 'Location is off',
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

  testWidgets('Retry: tapped → calls onRefreshTap once', (tester) async {
    var refreshes = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              LocationErrorWidget(
                error: 'Location is off',
                onRefreshTap: () => refreshes++,
              ),
            ],
          ),
        ),
      ),
    );

    await tester.ensureVisible(find.text('Retry'));
    await tester.pump();
    await tester.tap(find.text('Retry'));
    await tester.pump();

    expect(refreshes, 1);
  });

  testWidgets('hasSettingButton: false → no Turn on location action',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [LocationErrorWidget(error: 'Location is off')],
          ),
        ),
      ),
    );

    expect(find.text('Turn on location'), findsNothing);
  });

  // v1 hid the tips behind a "See 4 tips" link; v2 lists them on the screen.
  testWidgets('tips: the troubleshooting steps are listed', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [LocationErrorWidget(error: 'Location is off')],
          ),
        ),
      ),
    );

    // the fourth step's bold span is on the screen
    expect(
      find.textContaining('restart your device', findRichText: true),
      findsOneWidget,
    );
  });
}
