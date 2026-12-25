import 'package:flutter/material.dart';

import '../../../design/components/error/fa_error_host.dart';
import '../../../design/components/error/fa_error_view.dart';

/// The error screen for [streamError], picked by `FaErrorView`.
class StreamErrorWidget extends StatelessWidget {
  const StreamErrorWidget(
    this.streamError,
    this.onTap, {
    this.userName,
    this.userErpId = '--',
    @Deprecated('Unused since error screens v2') this.currentTime = '--',
    this.currentAppVersion = '--',
  });

  final dynamic streamError;
  final VoidCallback? onTap;

  /// [userName], [userErpId] and [currentAppVersion] fill the help sheet's
  /// Details where the app's `FaErrorHost` supplies none.
  final String? userName;
  final String? userErpId;

  /// Details shows when the screen appeared instead.
  @Deprecated('Unused since error screens v2')
  final String? currentTime;
  final String? currentAppVersion;

  // The constructor's '--' defaults mean "not given".
  static String? _given(String? s) => s == '--' ? null : s;

  @override
  Widget build(BuildContext context) {
    return FaErrorHost(
      // FaErrorHost.of on this widget's context reads the app's host, above.
      data: () {
        final app = FaErrorHost.of(context);
        return app.copyWith(
          userName: app.userName ?? _given(userName),
          userId: app.userId ?? _given(userErpId),
          appVersion: app.appVersion ?? _given(currentAppVersion),
        );
      },
      child: FaErrorView(error: streamError, onRetry: onTap),
    );
  }
}
