import 'package:flutter/material.dart';

import '../../design/components/error/screens/fa_no_internet_screen.dart';

/// "No internet here", or "Mobile data is off" when the app's
/// `FaErrorHost` says so.
class InternetNotAvailable extends StatelessWidget {
  const InternetNotAvailable(this.onTap);

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return FaNoInternetScreen(error: null, onRetry: onTap);
  }
}
