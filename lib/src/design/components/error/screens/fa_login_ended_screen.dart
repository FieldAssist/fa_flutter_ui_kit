import 'dart:async';

import 'package:flutter/material.dart';

import '../blocks/fa_account_card.dart';
import '../blocks/fa_error_notice.dart';
import '../fa_error_host.dart';
import '../fa_error_look.dart';
import '../fa_error_state.dart';
import '../fa_error_strings.dart';
import '../fa_help_sheet.dart';

/// Screen 03b: the login has ended (401). A full page that sends the rep back
/// to log in as the same person, and says what happens to unsent work.
///
/// Everything comes from [FaErrorHost]: name and ID for the account card,
/// `unsentWork` for the saved notice, `onLoginAgain` for the button.
class FaLoginEndedScreen extends StatefulWidget {
  const FaLoginEndedScreen({super.key});

  @override
  State<FaLoginEndedScreen> createState() => _FaLoginEndedScreenState();
}

class _FaLoginEndedScreenState extends State<FaLoginEndedScreen> {
  final _shownAt = DateTime.now();
  FaUnsentWork _unsent = FaUnsentWork.none;

  /// One report and one code per screen, so reopening help reuses the code.
  late final FaErrorReport _report = FaErrorReport(
    error: null,
    route: ModalRoute.of(context)?.settings.name,
    time: _shownAt,
  );
  late final Future<String?> _code =
      faSupportCode(FaErrorHost.of(context), _report);

  @override
  void initState() {
    super.initState();
    unawaited(_readUnsent());
  }

  /// A host whose `unsentWork` throws counts as nothing waiting.
  Future<void> _readUnsent() async {
    final read = FaErrorHost.of(context).unsentWork;
    if (read == null) return;
    try {
      final unsent = await read();
      if (mounted) setState(() => _unsent = unsent);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final host = FaErrorHost.of(context);
    final s = host.strings;
    final look = FaErrorLook.of(context);
    final name = host.userName?.trim() ?? '';
    final firstName = name.split(RegExp(r'\s+')).first;
    final saved = _unsent.entries > 0
        ? FaErrorStrings.count(
            s.entriesSavedAfterLogin,
            s.entriesSavedAfterLoginOne,
            _unsent.entries,
          )
        : _unsent.otherWaiting
            ? s.workSavedAfterLogin
            : null;
    final id = host.userId?.trim() ?? '';
    final onLoginAgain = host.onLoginAgain;

    return FaErrorState(
      screenId: 'login_ended',
      tone: FaErrorTone.brand,
      placement: FaErrorPlacement.fullPage,
      title: s.loginEndedTitle,
      reason: s.loginEndedReason,
      // The card is a notice, not the visual, so compact mode keeps it.
      notices: [
        if (name.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.useSameLogin, style: look.bodyStrong),
              const SizedBox(height: 8),
              FaAccountCard(name: name, id: id.isEmpty ? null : id),
            ],
          ),
        if (saved != null)
          FaErrorNotice(kind: FaNoticeKind.success, text: saved),
        FaErrorNotice(kind: FaNoticeKind.warning, text: s.doNotLoginAsOther),
      ],
      primary: onLoginAgain == null
          ? null
          : FaErrorAction(
              name.isEmpty
                  ? s.logIn
                  : s.logInAs.replaceAll('{name}', firstName),
              onLoginAgain,
            ),
      link: FaErrorAction(
        s.getHelp,
        () => FaHelpSheet.show(context, report: _report, code: _code),
        icon: Icons.call_outlined,
      ),
      speech: [
        s.loginEndedTitle,
        s.loginEndedReason,
        if (saved != null) saved,
        s.doNotLoginAsOther,
      ],
    );
  }
}
