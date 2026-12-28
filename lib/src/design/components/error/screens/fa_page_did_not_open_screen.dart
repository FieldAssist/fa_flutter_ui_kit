import 'package:flutter/material.dart';

import '../blocks/fa_error_notice.dart';
import '../blocks/fa_page_loading_visual.dart';
import '../fa_error_host.dart';
import '../fa_error_look.dart';
import '../fa_error_state.dart';
import '../fa_help_sheet.dart';

/// 01: the page's data did not load (unknown errors, 4xx).
class FaPageDidNotOpenScreen extends StatefulWidget {
  const FaPageDidNotOpenScreen({
    required this.error,
    this.stackTrace,
    this.onRetry,
    this.onBack,
    this.placement = FaErrorPlacement.embedded,
    this.message,
    this.showGoBack = true,
    this.title,
    super.key,
  });

  final Object? error;
  final StackTrace? stackTrace;

  /// Null hides Try again.
  final VoidCallback? onRetry;

  /// What Go back and the back arrow do; null pops the route. Both show
  /// only when the route can pop.
  final VoidCallback? onBack;
  final FaErrorPlacement placement;

  /// A message for the rep: replaces the reason line, and is listed in
  /// the help sheet's Details.
  final String? message;

  /// False hides Go back even when the route can pop (the legacy
  /// `UnknownErrorWidget(pop: false)`).
  final bool showGoBack;

  /// Replaces the "This page did not open" title (the legacy
  /// `UnknownErrorWidget(errorTitle:)`). Null keeps it.
  final String? title;

  @override
  State<FaPageDidNotOpenScreen> createState() => _FaPageDidNotOpenScreenState();
}

class _FaPageDidNotOpenScreenState extends State<FaPageDidNotOpenScreen> {
  final _shownAt = DateTime.now();

  // One report and one code per screen shown, made on the first Get help.
  late final _report = FaErrorReport(
    error: widget.error,
    stackTrace: widget.stackTrace,
    route: ModalRoute.of(context)?.settings.name,
    time: _shownAt,
    message: widget.message,
  );
  late final _code = faSupportCode(FaErrorHost.of(context), _report);

  @override
  Widget build(BuildContext context) {
    final host = FaErrorHost.of(context);
    final s = host.strings;
    final title = widget.title ?? s.pageDidNotOpenTitle;
    final reason = widget.message ?? s.pageDidNotOpenReason;
    final onRetry = widget.onRetry;
    return FaErrorState(
      screenId: 'page_did_not_open',
      tone: FaErrorTone.brand,
      title: title,
      reason: reason,
      visual: const FaPageLoadingVisual(),
      notices: [
        if (host.worksOffline)
          FaErrorNotice(kind: FaNoticeKind.success, text: s.savedWorkSafe),
      ],
      primary: onRetry == null ? null : FaErrorAction(s.tryAgain, onRetry),
      secondary: widget.showGoBack && (ModalRoute.canPopOf(context) ?? false)
          ? FaErrorAction(
              s.goBack, widget.onBack ?? () => Navigator.maybePop(context))
          : null,
      link: FaErrorAction(
        s.getHelp,
        () => FaHelpSheet.show(context, report: _report, code: _code),
        icon: Icons.call_outlined,
      ),
      placement: widget.placement,
      speech: [
        title,
        reason,
        if (host.worksOffline) s.savedWorkSafe,
      ],
      onBack: widget.onBack,
    );
  }
}
