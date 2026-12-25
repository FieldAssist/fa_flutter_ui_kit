import 'package:flutter/material.dart';

import '../blocks/fa_connection_chain.dart';
import '../blocks/fa_error_notice.dart';
import '../blocks/fa_retry_countdown.dart';
import '../fa_error_host.dart';
import '../fa_error_look.dart';
import '../fa_error_state.dart';
import '../fa_help_sheet.dart';

/// 04: the server failed (5xx). Retries on its own on a backoff while
/// [onRetry] is set.
class FaSystemDownScreen extends StatefulWidget {
  const FaSystemDownScreen({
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

  /// Null hides Try now and the countdown.
  final VoidCallback? onRetry;

  /// What Keep taking orders (or Go back) and the back arrow do; null pops
  /// the route. Both show only when the route can pop.
  final VoidCallback? onBack;
  final FaErrorPlacement placement;

  /// Listed in the help sheet's Details only, never on screen: its one
  /// source is the legacy `ServerErrorWidget(message)`, a `toString()` dump.
  final String? message;

  @override
  State<FaSystemDownScreen> createState() => _FaSystemDownScreenState();
}

class _FaSystemDownScreenState extends State<FaSystemDownScreen> {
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
    final offline = host.worksOffline;
    final onRetry = widget.onRetry;
    return FaErrorState(
      screenId: 'system_down',
      tone: FaErrorTone.brand,
      title: s.systemDownTitle,
      reason: s.systemDownReason,
      visual: FaConnectionChain(nodes: [
        FaChainNode(
            s.chainPhone, s.statusOk, FaNodeState.ok, Icons.smartphone_rounded),
        FaChainNode(s.chainInternet, s.statusOk, FaNodeState.ok,
            Icons.language_rounded),
        FaChainNode(s.chainServer, s.statusNotWorking, FaNodeState.failed,
            Icons.cloud_outlined),
      ]),
      // In notices, not visual: compact mode drops the visual, and the
      // countdown must survive it.
      notices: [
        if (onRetry != null)
          FaRetryCountdown(template: s.tryingAgainIn, onRetry: onRetry),
        if (offline)
          FaErrorNotice(kind: FaNoticeKind.success, text: s.canStillTakeOrders),
      ],
      primary: (ModalRoute.canPopOf(context) ?? false)
          ? FaErrorAction(
              offline ? s.keepTakingOrders : s.goBack,
              widget.onBack ?? () => Navigator.maybePop(context),
            )
          : null,
      secondary: onRetry == null ? null : FaErrorAction(s.tryNow, onRetry),
      link: FaErrorAction(
        s.getHelp,
        () => FaHelpSheet.show(context, report: _report, code: _code),
        icon: Icons.call_outlined,
      ),
      placement: widget.placement,
      // The countdown is left out: its text changes every second.
      speech: [
        s.systemDownTitle,
        s.systemDownReason,
        if (offline) s.canStillTakeOrders,
      ],
      onBack: widget.onBack,
    );
  }
}
