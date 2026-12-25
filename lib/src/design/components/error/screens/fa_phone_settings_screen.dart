import 'dart:async';

import 'package:app_settings/app_settings.dart';
import 'package:flutter/material.dart';

import '../blocks/fa_settings_demo.dart';
import '../blocks/fa_step_list.dart';
import '../fa_error_host.dart';
import '../fa_error_look.dart';
import '../fa_error_state.dart';
import '../fa_error_strings.dart';
import '../fa_help_sheet.dart';

/// The device checks, in the order their steps are listed.
enum _Check { developer, autoTimeZone, autoTime, rooted, emulator, store }

/// Screen 07: the phone settings that stop the app, as a step list.
///
/// Lists the checks failing when the screen first builds, plus any that
/// start failing later. A listed step stays listed, and is ticked once the
/// host rebuilds this widget with that check passing (GT re-checks on
/// resume). Install from Play Store stays locked unless the host's
/// `unsentWork` says nothing is waiting, and the screen never says
/// "uninstall".
class FaPhoneSettingsScreen extends StatefulWidget {
  const FaPhoneSettingsScreen({
    required this.isDeveloperMode,
    required this.isAutoTimeZoneEnabled,
    required this.isAutoTimeEnabled,
    required this.isJailBroken,
    required this.isRealDevice,
    this.isInstalledFromStore = true,
    super.key,
  });

  final bool isDeveloperMode;
  final bool isAutoTimeZoneEnabled;
  final bool isAutoTimeEnabled;
  final bool isJailBroken;
  final bool isRealDevice;
  final bool isInstalledFromStore;

  @override
  State<FaPhoneSettingsScreen> createState() => _FaPhoneSettingsScreenState();
}

class _FaPhoneSettingsScreenState extends State<FaPhoneSettingsScreen> {
  final _shownAt = DateTime.now();

  /// Every check seen failing since first build; listed for the screen's
  /// life. One that starts failing later is added, so the rep is never left
  /// with every step ticked while the app stays blocked.
  final Set<_Check> _listed = {};

  /// Null until the host answers, and for good when its check throws. Only
  /// read when [_Check.store] is listed.
  FaUnsentWork? _unsent;

  late final FaErrorReport _report = FaErrorReport(
    error: null,
    route: ModalRoute.of(context)?.settings.name,
    time: _shownAt,
  );
  late final Future<String?> _code =
      faSupportCode(FaErrorHost.of(context), _report);

  static List<_Check> _failing(FaPhoneSettingsScreen w) => [
        if (w.isDeveloperMode) _Check.developer,
        if (!w.isAutoTimeZoneEnabled) _Check.autoTimeZone,
        if (!w.isAutoTimeEnabled) _Check.autoTime,
        if (w.isJailBroken) _Check.rooted,
        if (!w.isRealDevice) _Check.emulator,
        if (!w.isInstalledFromStore) _Check.store,
      ];

  @override
  void initState() {
    super.initState();
    _list();
  }

  @override
  void didUpdateWidget(FaPhoneSettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _list();
  }

  void _list() {
    final failing = _failing(widget);
    if (failing.contains(_Check.store) && !_listed.contains(_Check.store)) {
      unawaited(_readUnsent(FaErrorHost.of(context).unsentWork));
    }
    _listed.addAll(failing);
  }

  /// No host check reads as nothing waiting. One that throws leaves the
  /// answer unknown, so Install stays locked: a reinstall can lose unsent
  /// entries.
  Future<void> _readUnsent(Future<FaUnsentWork> Function()? unsentWork) async {
    final FaUnsentWork work;
    try {
      work = await unsentWork?.call() ?? FaUnsentWork.none;
    } catch (_) {
      return;
    }
    if (mounted) setState(() => _unsent = work);
  }

  Future<void> _help() =>
      FaHelpSheet.show(context, report: _report, code: _code);

  @override
  Widget build(BuildContext context) {
    final host = FaErrorHost.of(context);
    final s = host.strings;
    final failingNow = _failing(widget);
    final steps = [
      for (final check in _Check.values)
        if (_listed.contains(check))
          _step(check, s, host, done: !failingNow.contains(check)),
    ];
    final current = steps.indexWhere((step) => !step.done);
    final step = current < 0 ? null : steps[current];
    final total = '${steps.length}';
    final left = steps.where((step) => !step.done).length;
    final title = FaErrorStrings.count(
      s.phoneSettingsTitle,
      s.phoneSettingsTitleOne,
      // All ticked shows only until the host lets the app through.
      left == 0 ? steps.length : left,
    );
    return FaErrorState(
      screenId: 'phone_settings',
      tone: FaErrorTone.warning,
      title: title,
      reason: s.phoneSettingsReason,
      contextSubtitle: s.stepsDone
          .replaceAll('{done}', '${steps.length - left}')
          .replaceAll('{total}', total),
      visual: FaStepList(steps: steps, current: current < 0 ? null : current),
      primary: step?.action,
      link: FaErrorAction(s.cannotFindIt, _help, icon: Icons.call_outlined),
      placement: FaErrorPlacement.fullPage,
      speech: [
        title,
        s.phoneSettingsReason,
        for (final st in steps)
          if (!st.done) st.text.replaceAll('**', ''),
      ],
    );
  }

  FaStep _step(
    _Check check,
    FaErrorStrings s,
    FaErrorHostData host, {
    required bool done,
  }) {
    final help = FaErrorAction(s.getHelp, _help);
    FaErrorAction settings(String label, AppSettingsType type) => FaErrorAction(
          label,
          () => AppSettings.openAppSettings(type: type, asAnotherTask: true),
        );
    return switch (check) {
      _Check.developer => FaStep(
          text: s.stepDeveloperOptions,
          done: done,
          demo: FaToggleDemo(
            label: s.demoDeveloperOptions,
            state: s.demoOnMakeOff,
            on: true,
          ),
          action: settings(s.openDeveloperOptions, AppSettingsType.developer),
        ),
      _Check.autoTimeZone => FaStep(
          text: s.stepAutoTimeZone,
          done: done,
          demo: FaToggleDemo(
            label: s.demoAutoTimeZone,
            state: s.demoOffMakeOn,
            on: false,
          ),
          action: settings(s.openDateSettings, AppSettingsType.date),
        ),
      _Check.autoTime => FaStep(
          text: s.stepAutoTime,
          done: done,
          demo: FaToggleDemo(
            label: s.demoAutoTime,
            state: s.demoOffMakeOn,
            on: false,
          ),
          action: settings(s.openDateSettings, AppSettingsType.date),
        ),
      _Check.rooted => FaStep(text: s.stepRooted, done: done, action: help),
      _Check.emulator => FaStep(text: s.stepEmulator, done: done, action: help),
      _Check.store => _storeStep(s, host, help, done: done),
    };
  }

  /// Install only once the host says nothing is waiting. Until it answers,
  /// when its check throws, while work waits, or with no store opener, the
  /// action is Get help.
  FaStep _storeStep(
    FaErrorStrings s,
    FaErrorHostData host,
    FaErrorAction help, {
    required bool done,
  }) {
    final unsent = _unsent;
    final openStore = host.onOpenStore;
    if (unsent != null && unsent.anything) {
      return FaStep(
        text: unsent.entries > 0
            ? FaErrorStrings.count(
                s.storeLockedEntries,
                s.storeLockedEntriesOne,
                unsent.entries,
              )
            : s.storeLockedWork,
        done: done,
        action: help,
      );
    }
    return FaStep(
      text: s.stepNotFromStore,
      done: done,
      action: unsent != null && openStore != null
          ? FaErrorAction(s.installFromStore, openStore)
          : help,
    );
  }
}
