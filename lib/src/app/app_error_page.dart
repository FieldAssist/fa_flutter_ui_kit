import 'package:flutter/material.dart';

import '../core/location_info/location_exception.dart';
import '../design/components/error/fa_error_state.dart';
import '../design/components/error/fa_error_view.dart';
import '../design/components/error/screens/fa_location_screen.dart';

/// A full-page error screen in its own [MaterialApp], so it works before
/// the app's own (start-up failures) and as a pushed route.
class AppErrorPage extends StatelessWidget {
  const AppErrorPage(
    this.e, {
    this.onRetryTap,
    this.hasSettingButton = false,
    this.isAppStart = false,
  });

  final dynamic e;
  final VoidCallback? onRetryTap;

  /// For a [LocationException]: show "Turn on location".
  final bool hasSettingButton;

  /// The app-start screen: shows "App did not open" for any error but
  /// location and no internet.
  final bool isAppStart;

  @override
  Widget build(BuildContext context) {
    // The nested app's own (English) locale would make an Arabic screen LTR.
    final direction = Directionality.maybeOf(context) ?? TextDirection.ltr;
    final Object? error = e;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      // Keeps the host's theme, design tokens included, instead of Material's
      // default.
      theme: Theme.of(context),
      builder: (_, child) =>
          Directionality(textDirection: direction, child: child!),
      home: error is LocationException
          ? FaLocationScreen(
              key: ValueKey<Object?>(error),
              error: error,
              onRetry: onRetryTap,
              placement: FaErrorPlacement.fullPage,
              hasSettingButton: hasSettingButton,
            )
          : FaErrorView(
              error: error,
              onRetry: onRetryTap,
              appStart: isAppStart,
              placement: FaErrorPlacement.fullPage,
            ),
    );
  }
}
