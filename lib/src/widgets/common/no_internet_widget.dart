import 'package:flutter/material.dart';

import '../../design/components/error/fa_error_state.dart';
import '../../design/components/error/screens/fa_no_internet_screen.dart';

/// The full-page "No internet here" (or "Mobile data is off") screen.
class NoInternetWidget extends StatefulWidget {
  const NoInternetWidget({required this.onRetry});

  final VoidCallback onRetry;

  @override
  _NoInternetWidget createState() => _NoInternetWidget();
}

class _NoInternetWidget extends State<NoInternetWidget> {
  @override
  Widget build(BuildContext context) {
    return FaNoInternetScreen(
      error: null,
      onRetry: widget.onRetry,
      placement: FaErrorPlacement.fullPage,
    );
  }
}
