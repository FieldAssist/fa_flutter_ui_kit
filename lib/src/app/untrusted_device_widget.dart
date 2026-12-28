import 'package:flutter/material.dart';

import '../design/components/error/screens/fa_phone_settings_screen.dart';

/// "Fix N phone settings": one step per failing check. Apps mount it above
/// their own [MaterialApp]; without a [Navigator] above, it brings its own,
/// so Get help can open.
class UntrustedDeviceWidget extends StatelessWidget {
  final bool isDeveloperMode;
  final bool isAutoTimeZoneEnabled;
  final bool isAutoTimeEnabled;
  final bool isJailBroken;
  final bool isRealDevice;
  final bool isInstalledFromStore;

  const UntrustedDeviceWidget({
    Key? key,
    required this.isDeveloperMode,
    required this.isAutoTimeZoneEnabled,
    required this.isAutoTimeEnabled,
    required this.isJailBroken,
    required this.isRealDevice,
    this.isInstalledFromStore = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // No key: the screen keeps the first set of failing checks in its State
    // while the app rebuilds this widget with fresh flags on resume.
    final screen = FaPhoneSettingsScreen(
      isDeveloperMode: isDeveloperMode,
      isAutoTimeZoneEnabled: isAutoTimeZoneEnabled,
      isAutoTimeEnabled: isAutoTimeEnabled,
      isJailBroken: isJailBroken,
      isRealDevice: isRealDevice,
      isInstalledFromStore: isInstalledFromStore,
    );
    if (Navigator.maybeOf(context) != null) return screen;
    // The same shell as AppErrorPage: the outer theme and text direction.
    final direction = Directionality.maybeOf(context) ?? TextDirection.ltr;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: Theme.of(context),
      builder: (_, child) =>
          Directionality(textDirection: direction, child: child!),
      home: screen,
    );
  }
}
