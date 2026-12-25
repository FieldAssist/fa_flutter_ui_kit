import 'package:fa_flutter_core/fa_flutter_core.dart'
    show Geolocator, MyException;
import 'package:flutter/material.dart';

import '../../../../core/location_info/location_info.dart'
    show isLocationServiceOn;
import '../blocks/fa_step_list.dart';
import '../fa_error_host.dart';
import '../fa_error_look.dart';
import '../fa_error_state.dart';
import '../fa_error_strings.dart';
import '../fa_help_sheet.dart';

/// 08: location is off or not allowed (`LocationException`). Four tips to
/// fix it and, with [hasSettingButton], a button that opens the right
/// settings page.
class FaLocationScreen extends StatefulWidget {
  const FaLocationScreen({
    required this.error,
    this.stackTrace,
    this.onRetry,
    this.onBack,
    this.placement = FaErrorPlacement.embedded,
    this.message,
    this.hasSettingButton = false,
    super.key,
  });

  /// A `MyException` (such as `LocationException`) gives the title when
  /// [message] is empty.
  final Object? error;
  final StackTrace? stackTrace;

  /// Null hides Retry. Turn on location calls it after opening settings.
  final VoidCallback? onRetry;

  /// What the back arrow does; null pops the route.
  final VoidCallback? onBack;
  final FaErrorPlacement placement;

  /// The legacy `LocationErrorWidget(error:)` string: the title when not
  /// blank, and listed in the help sheet's Details.
  final String? message;

  /// Shows Turn on location.
  final bool hasSettingButton;

  @override
  State<FaLocationScreen> createState() => _FaLocationScreenState();
}

class _FaLocationScreenState extends State<FaLocationScreen> {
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

  String _title(FaErrorStrings s) {
    final error = widget.error;
    for (final t in [widget.message, if (error is MyException) error.message]) {
      if (t != null && t.trim().isNotEmpty) return t;
    }
    return s.locationFallbackTitle;
  }

  /// From v1 `LocationErrorWidget._openSettings`, plus the mounted check.
  Future<void> _openSettings() async {
    final isServiceEnabled = await isLocationServiceOn();
    if (!isServiceEnabled) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
    if (mounted) widget.onRetry?.call();
  }

  @override
  Widget build(BuildContext context) {
    final s = FaErrorHost.of(context).strings;
    final title = _title(s);
    final tips = [
      s.locationTip1,
      s.locationTip2,
      s.locationTip3,
      s.locationTip4,
    ];
    final onRetry = widget.onRetry;
    final retry = onRetry == null ? null : FaErrorAction(s.retry, onRetry);
    // Retry is filled when it is the only button, as in v1.
    final settings = widget.hasSettingButton;
    return FaErrorState(
      screenId: 'location',
      tone: FaErrorTone.warning,
      title: title,
      reason: s.locationReason,
      visual: FaStepList(steps: [for (final t in tips) FaStep(text: t)]),
      primary:
          settings ? FaErrorAction(s.turnOnLocation, _openSettings) : retry,
      secondary: settings ? retry : null,
      link: FaErrorAction(
        s.getHelp,
        () => FaHelpSheet.show(context, report: _report, code: _code),
        icon: Icons.call_outlined,
      ),
      placement: widget.placement,
      speech: [
        title,
        s.locationReason,
        for (final t in tips) t.replaceAll('**', ''),
      ],
      onBack: widget.onBack,
    );
  }
}
