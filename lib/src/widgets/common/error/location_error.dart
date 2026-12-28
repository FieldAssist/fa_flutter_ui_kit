import 'package:flutter/material.dart';

import '../../../design/components/error/screens/fa_location_screen.dart';

/// Location is unavailable: [error] as the title, the four tips, "Turn on
/// location" (with [hasSettingButton]) and Retry.
///
/// Returns a [Flexible], as before: place it in a [Column] or [Flex].
class LocationErrorWidget extends StatelessWidget {
  const LocationErrorWidget({
    required this.error,
    this.onRefreshTap,
    this.hasSettingButton = false,
    @Deprecated('Unused since error screens v2') this.pop = true,
    Key? key,
  }) : super(key: key);

  final String error;

  @Deprecated('Unused since error screens v2')
  final bool pop;
  final bool hasSettingButton;
  final VoidCallback? onRefreshTap;

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: FaLocationScreen(
        key: ValueKey(error),
        error: error,
        message: error,
        onRetry: onRefreshTap,
        hasSettingButton: hasSettingButton,
      ),
    );
  }
}
