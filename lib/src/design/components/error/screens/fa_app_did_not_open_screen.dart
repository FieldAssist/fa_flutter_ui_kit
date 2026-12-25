import 'package:flutter/material.dart';

import '../blocks/fa_app_stuck_visual.dart';
import '../blocks/fa_error_notice.dart';
import '../fa_error_host.dart';
import '../fa_error_look.dart';
import '../fa_error_state.dart';
import '../fa_error_strings.dart';
import '../fa_help_sheet.dart';

/// 00: the app failed at start-up. Warns not to uninstall while work is
/// still on the phone.
class FaAppDidNotOpenScreen extends StatefulWidget {
  const FaAppDidNotOpenScreen({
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

  /// Null replaces Load again with "Close the app and open it again".
  final VoidCallback? onRetry;

  /// What the back arrow does; null pops the route.
  final VoidCallback? onBack;
  final FaErrorPlacement placement;

  /// A message for the rep: replaces the reason line, and is listed in
  /// the help sheet's Details.
  final String? message;

  @override
  State<FaAppDidNotOpenScreen> createState() => _FaAppDidNotOpenScreenState();
}

class _FaAppDidNotOpenScreenState extends State<FaAppDidNotOpenScreen> {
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

  var _unsent = FaUnsentWork.none;

  @override
  void initState() {
    super.initState();
    final unsentWork = FaErrorHost.of(context).unsentWork;
    if (unsentWork == null) return;
    // A host that throws, at once or later, counts as nothing waiting.
    Future.sync(unsentWork).then<void>(
      (work) {
        if (mounted) setState(() => _unsent = work);
      },
      onError: (Object _) {},
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = FaErrorHost.of(context).strings;
    final reason = widget.message ?? s.appDidNotOpenReason;
    final onRetry = widget.onRetry;
    final waiting = _unsent.entries > 0
        ? FaErrorStrings.count(
            s.entriesStillOnPhone,
            s.entriesStillOnPhoneOne,
            _unsent.entries,
          )
        : _unsent.otherWaiting
            ? s.someWorkStillOnPhone
            : null;
    // "Tap below" means Load again, so without it the line says what to do.
    final hint = onRetry == null ? s.closeAndReopen : s.signalHint;
    return FaErrorState(
      screenId: 'app_did_not_open',
      tone: FaErrorTone.brand,
      title: s.appDidNotOpenTitle,
      reason: reason,
      visual: const FaAppStuckVisual(),
      notices: [
        if (waiting != null)
          FaErrorNotice(
            kind: FaNoticeKind.warning,
            title: s.doNotUninstallTitle,
            text: waiting,
            icon: Icons.phonelink_erase_rounded,
          ),
        Text(hint, style: FaErrorLook.of(context).body),
      ],
      primary: onRetry == null
          ? null
          : FaErrorAction(s.loadAgain, onRetry, icon: Icons.refresh_rounded),
      link: FaErrorAction(
        s.getHelp,
        () => FaHelpSheet.show(context, report: _report, code: _code),
        icon: Icons.call_outlined,
      ),
      placement: widget.placement,
      speech: [
        s.appDidNotOpenTitle,
        reason,
        if (waiting != null) ...[s.doNotUninstallTitle, waiting],
        hint,
      ],
      onBack: widget.onBack,
    );
  }
}
