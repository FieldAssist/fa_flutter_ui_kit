import 'package:flutter/widgets.dart';

import 'fa_error_kind.dart';
import 'fa_error_state.dart';
import 'screens/fa_app_did_not_open_screen.dart';
import 'screens/fa_location_screen.dart';
import 'screens/fa_no_access_screen.dart';
import 'screens/fa_no_internet_screen.dart';
import 'screens/fa_page_did_not_open_screen.dart';
import 'screens/fa_system_down_screen.dart';

/// The error screen for [error], picked by [faErrorKindOf]. The phone
/// settings and login-ended screens never come from here: their callers
/// build them directly.
class FaErrorView extends StatelessWidget {
  const FaErrorView({
    required this.error,
    this.stackTrace,
    this.onRetry,
    this.onBack,
    this.appStart = false,
    this.placement = FaErrorPlacement.embedded,
    this.legacyMessage,
    super.key,
  });

  final Object? error;
  final StackTrace? stackTrace;
  final VoidCallback? onRetry;
  final VoidCallback? onBack;

  /// Shows "App did not open" for any error but location and no internet.
  final bool appStart;
  final FaErrorPlacement placement;

  /// A message string from a legacy caller, such as
  /// `UnknownErrorWidget(message:)`. See [faRepFacingMessage].
  final String? legacyMessage;

  @override
  Widget build(BuildContext context) {
    // The screens make their help report once per State, so a new error
    // needs a new State. By value, so a String error built again on each
    // rebuild (`snapshot.error.toString()`) keeps its State.
    final key = ValueKey<Object?>(error);
    final message = faRepFacingMessage(error, legacyMessage: legacyMessage);
    return switch (faErrorKindOf(error, appStart: appStart)) {
      FaErrorKind.appDidNotOpen => FaAppDidNotOpenScreen(
          key: key,
          error: error,
          stackTrace: stackTrace,
          onRetry: onRetry,
          onBack: onBack,
          placement: placement,
          message: message,
        ),
      FaErrorKind.noAccess => FaNoAccessScreen(
          key: key,
          error: error,
          stackTrace: stackTrace,
          onRetry: onRetry,
          onBack: onBack,
          placement: placement,
          message: message,
        ),
      FaErrorKind.systemDown => FaSystemDownScreen(
          key: key,
          error: error,
          stackTrace: stackTrace,
          onRetry: onRetry,
          onBack: onBack,
          placement: placement,
          message: message,
        ),
      FaErrorKind.noInternet => FaNoInternetScreen(
          key: key,
          error: error,
          stackTrace: stackTrace,
          onRetry: onRetry,
          onBack: onBack,
          placement: placement,
          message: message,
        ),
      FaErrorKind.location => FaLocationScreen(
          key: key,
          error: error,
          stackTrace: stackTrace,
          onRetry: onRetry,
          onBack: onBack,
          placement: placement,
          message: message,
        ),
      // faErrorKindOf never returns phoneSettings or loginEnded.
      FaErrorKind.pageDidNotOpen ||
      FaErrorKind.phoneSettings ||
      FaErrorKind.loginEnded =>
        FaPageDidNotOpenScreen(
          key: key,
          error: error,
          stackTrace: stackTrace,
          onRetry: onRetry,
          onBack: onBack,
          placement: placement,
          message: message,
        ),
    };
  }
}
