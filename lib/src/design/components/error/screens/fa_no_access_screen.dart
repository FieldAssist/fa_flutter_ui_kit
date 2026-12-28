import 'package:flutter/material.dart';

import '../blocks/fa_page_loading_visual.dart';
import '../fa_error_host.dart';
import '../fa_error_look.dart';
import '../fa_error_state.dart';
import '../fa_help_sheet.dart';

/// 03: the server refused this page (403). No retry: it would fail again.
class FaNoAccessScreen extends StatefulWidget {
  const FaNoAccessScreen({
    required this.error,
    this.stackTrace,
    this.onRetry,
    this.onBack,
    this.placement = FaErrorPlacement.embedded,
    this.message,
    super.key,
  });

  final Object? error;
  final StackTrace? stackTrace;

  /// Unused: kept so all screens share one constructor shape.
  final VoidCallback? onRetry;

  /// What Go back and the back arrow do; null pops the route. Both show
  /// only when the route can pop.
  final VoidCallback? onBack;
  final FaErrorPlacement placement;

  /// The readable reason from the 403 body: replaces the reason line, and
  /// is listed in the help sheet's Details.
  final String? message;

  @override
  State<FaNoAccessScreen> createState() => _FaNoAccessScreenState();
}

class _FaNoAccessScreenState extends State<FaNoAccessScreen> {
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
    final s = FaErrorHost.of(context).strings;
    final reason = widget.message ?? s.noAccessReason;
    return FaErrorState(
      screenId: 'no_access',
      tone: FaErrorTone.brand,
      title: s.noAccessTitle,
      reason: reason,
      visual: const FaPageLoadingVisual(icon: Icons.lock_outline_rounded),
      primary: (ModalRoute.canPopOf(context) ?? false)
          ? FaErrorAction(
              s.goBack, widget.onBack ?? () => Navigator.maybePop(context))
          : null,
      link: FaErrorAction(
        s.getHelp,
        () => FaHelpSheet.show(context, report: _report, code: _code),
        icon: Icons.call_outlined,
      ),
      placement: widget.placement,
      speech: [s.noAccessTitle, reason],
      onBack: widget.onBack,
    );
  }
}
