import 'dart:async';

import 'package:app_settings/app_settings.dart';
import 'package:fa_flutter_core/fa_flutter_core.dart' show DeviceInfoPlugin;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../blocks/fa_connection_chain.dart';
import '../blocks/fa_error_notice.dart';
import '../blocks/fa_settings_demo.dart';
import '../fa_error_host.dart';
import '../fa_error_look.dart';
import '../fa_error_state.dart';
import '../fa_help_sheet.dart';

/// 05 "No internet here", or 06 "Mobile data is off" when the host's
/// [FaErrorHostData.isMobileDataOff] says so. With [onRetry] set, it retries
/// by itself when the host's [FaErrorHostData.onlineAgain] fires.
class FaNoInternetScreen extends StatefulWidget {
  const FaNoInternetScreen({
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

  /// Null hides Try again and turns off the automatic retry.
  final VoidCallback? onRetry;

  /// What "Keep taking orders" / "Go back" and the back arrow do; null pops
  /// the route.
  final VoidCallback? onBack;
  final FaErrorPlacement placement;

  /// Shown only under Details in the help sheet.
  final String? message;

  /// Replaces the Android SDK level lookup in tests.
  @visibleForTesting
  static Future<int> Function()? debugAndroidSdkInt;

  static Future<int> _androidSdkInt() async =>
      (await DeviceInfoPlugin().androidInfo).version.sdkInt;

  @override
  State<FaNoInternetScreen> createState() => _FaNoInternetScreenState();
}

class _FaNoInternetScreenState extends State<FaNoInternetScreen> {
  /// `onlineAgain` events this soon after a retry wait for the window to end,
  /// then retry once together, so a flapping connection doesn't retry again
  /// and again. Never dropped: the host may not send another. `onRetry` is a
  /// VoidCallback, so the screen can't tell when a retry ends; the window
  /// stands in for "in flight".
  static const _quiet = Duration(seconds: 3);

  bool _mobileDataOff = false;
  StreamSubscription<void>? _online;
  Timer? _quietTimer;
  bool _onlineWhileQuiet = false;

  final _shownAt = DateTime.now();

  /// One report and one code per screen, so reopening Get help reuses them.
  late final _report = FaErrorReport(
    error: widget.error,
    stackTrace: widget.stackTrace,
    route: ModalRoute.of(context)?.settings.name,
    time: _shownAt,
    message: widget.message,
  );
  late final _code = faSupportCode(FaErrorHost.of(context), _report);

  @override
  void initState() {
    super.initState();
    final host = FaErrorHost.of(context);
    if (host.isMobileDataOff case final check?) {
      // A check that throws reads as false: 05.
      Future.sync(check).then<void>(
        (off) {
          if (off && mounted) setState(() => _mobileDataOff = true);
        },
        onError: (Object _) {},
      );
    }
    if (widget.onRetry != null && host.onlineAgain != null) {
      try {
        _online = host.onlineAgain!.listen(
          (_) {
            if (_quietTimer?.isActive == true) {
              _onlineWhileQuiet = true;
            } else {
              _retry();
            }
          },
          onError: (Object _) {},
        );
      } catch (e, s) {
        // A single-subscription stream already listened to: reported, and
        // the screen shows without auto-retry.
        FlutterError.reportError(FlutterErrorDetails(
          exception: e,
          stack: s,
          library: 'fa_flutter_ui_kit',
        ));
      }
    }
  }

  @override
  void dispose() {
    unawaited(_online?.cancel());
    _quietTimer?.cancel();
    super.dispose();
  }

  /// Tapped or automatic, every retry starts the quiet window.
  void _retry() {
    _quietTimer?.cancel();
    _onlineWhileQuiet = false;
    _quietTimer = Timer(_quiet, () {
      if (_onlineWhileQuiet) _retry();
    });
    widget.onRetry?.call();
  }

  /// The internet panel exists from Android 10 (SDK 29); below that
  /// app_settings opens nothing. Looked up once, on the first tap. A failed
  /// lookup reads as false: the wireless page works on every version.
  late final Future<bool> _hasPanel = Future.sync(
    FaNoInternetScreen.debugAndroidSdkInt ?? FaNoInternetScreen._androidSdkInt,
  ).then((sdk) => sdk >= 29, onError: (Object _) => false);

  /// 05's "Open internet settings" and 06's "Turn on mobile data".
  Future<void> _openInternetSettings() async {
    if (defaultTargetPlatform != TargetPlatform.iOS && await _hasPanel) {
      return AppSettings.openAppSettingsPanel(
        AppSettingsPanelType.internetConnectivity,
      );
    }
    return AppSettings.openAppSettings(type: AppSettingsType.wireless);
  }

  Future<void> _help() =>
      FaHelpSheet.show(context, report: _report, code: _code);

  @override
  Widget build(BuildContext context) {
    final host = FaErrorHost.of(context);
    final s = host.strings;
    final look = FaErrorLook.of(context);
    final retry =
        widget.onRetry == null ? null : FaErrorAction(s.tryAgain, _retry);
    final reopens = _online != null;
    final reopenLine = Text(s.reopensByItself, style: look.body);
    Widget card(Widget child) => DecoratedBox(
          decoration: BoxDecoration(
            color: look.brandTint,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(padding: const EdgeInsets.all(12), child: child),
        );

    if (_mobileDataOff) {
      return FaErrorState(
        key: const ValueKey('mobile_data_off'),
        screenId: 'mobile_data_off',
        tone: FaErrorTone.warning,
        title: s.mobileDataOffTitle,
        reason: s.mobileDataOffReason,
        visual: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.mobileDataHint, style: look.bodyStrong),
            const SizedBox(height: 12),
            card(FaQuickTilesDemo(
                mobileData: s.tileMobileData, wifi: s.tileWifi)),
          ],
        ),
        notices: [if (reopens) reopenLine],
        primary: FaErrorAction(s.turnOnMobileData, _openInternetSettings),
        secondary: retry,
        link: FaErrorAction(s.getHelp, _help, icon: Icons.call_outlined),
        placement: widget.placement,
        speech: [
          s.mobileDataOffTitle,
          s.mobileDataOffReason,
          s.mobileDataHint,
          if (reopens) s.reopensByItself,
        ],
        onBack: widget.onBack,
      );
    }

    return FaErrorState(
      key: const ValueKey('no_internet'),
      screenId: 'no_internet',
      tone: FaErrorTone.warning,
      title: s.noInternetTitle,
      reason: s.noInternetReason,
      visual: card(FaConnectionChain(nodes: [
        FaChainNode(
            s.chainPhone, s.statusOk, FaNodeState.ok, Icons.smartphone_rounded),
        FaChainNode(s.chainInternet, s.statusNotFound, FaNodeState.failed,
            Icons.language_rounded),
        FaChainNode(s.chainServer, s.statusWaiting, FaNodeState.waiting,
            Icons.cloud_outlined),
      ])),
      notices: [
        if (reopens) reopenLine,
        if (host.worksOffline)
          FaErrorNotice(kind: FaNoticeKind.success, text: s.canStillTakeOrders),
      ],
      primary: Navigator.canPop(context)
          ? FaErrorAction(
              host.worksOffline ? s.keepTakingOrders : s.goBack,
              widget.onBack ?? () => Navigator.maybePop(context),
            )
          : null,
      secondary: FaErrorAction(s.openInternetSettings, _openInternetSettings),
      link: retry,
      placement: widget.placement,
      speech: [
        s.noInternetTitle,
        s.noInternetReason,
        if (reopens) s.reopensByItself,
        if (host.worksOffline) s.canStillTakeOrders,
      ],
      onBack: widget.onBack,
    );
  }
}
