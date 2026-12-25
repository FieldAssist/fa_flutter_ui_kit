import 'package:flutter/material.dart';

import '../../../design/components/error/screens/fa_system_down_screen.dart';

class ServerErrorWidget extends StatelessWidget {
  ///A widget to show an error returned from server api
  ///
  ///Use only when you want to display unknown error like 500 etc
  ///
  /// Shows "Our system is down"; [message] goes to the help sheet's Details.
  const ServerErrorWidget(this.message, this.onTap);

  final String? message;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return FaSystemDownScreen(
      key: ValueKey(message),
      error: null,
      message: message,
      onRetry: onTap,
    );
  }
}
