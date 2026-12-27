import 'package:flutter/widgets.dart';

import 'fa_error_strings.dart';

/// Work still on the phone that has not reached the server.
class FaUnsentWork {
  const FaUnsentWork({this.entries = 0, this.otherWaiting = false});

  final int entries;
  final bool otherWaiting;

  bool get anything => entries > 0 || otherWaiting;

  static const none = FaUnsentWork();
}

/// Reads text aloud. `canSpeak` is true only when the phone has a voice for
/// that BCP-47 tag; `stop` is safe to call when nothing is speaking.
abstract interface class FaSpeaker {
  Future<bool> canSpeak(String languageTag);

  /// Completes when the reading ends or is stopped.
  Future<void> speak(String text, String languageTag);
  Future<void> stop();
}

/// What went wrong, handed to [FaErrorHostData.createSupportCode].
class FaErrorReport {
  const FaErrorReport({
    required this.error,
    this.stackTrace,
    this.route,
    required this.time,
    this.message,
  });

  final Object? error;
  final StackTrace? stackTrace;
  final String? route;
  final DateTime time;

  /// The full message the rep was shown, listed in Details when it differs
  /// from the error line.
  final String? message;
}

/// Data and actions the host app supplies to the error screens.
class FaErrorHostData {
  const FaErrorHostData({
    this.strings = const FaErrorStrings(),
    this.userName,
    this.userId,
    this.appVersion,
    this.contextTitle,
    this.contextSubtitle,
    this.managerPhone,
    this.supportPhone,
    this.whatsAppSupportNumber,
    this.worksOffline = false,
    this.unsentWork,
    this.onlineAgain,
    this.isMobileDataOff,
    this.onCall,
    this.onWhatsApp,
    this.onLoginAgain,
    this.onOpenStore,
    this.speaker,
    this.createSupportCode,
    this.accountDetails = const [],
  });

  final FaErrorStrings strings;
  final String? userName;
  final String? userId;
  final String? appVersion;
  final String? contextTitle;
  final String? contextSubtitle;
  final String? managerPhone;
  final String? supportPhone;
  final String? whatsAppSupportNumber;
  final bool worksOffline;
  final Future<FaUnsentWork> Function()? unsentWork;
  final Stream<void>? onlineAgain;
  final Future<bool> Function()? isMobileDataOff;
  final void Function(String number)? onCall;
  final void Function(String number)? onWhatsApp;
  final VoidCallback? onLoginAgain;
  final VoidCallback? onOpenStore;
  final FaSpeaker? speaker;
  final Future<String?> Function(FaErrorReport report)? createSupportCode;

  /// Label and value pairs shown on the error screen itself, such as company,
  /// user and app version. Empty shows none.
  final List<(String, String)> accountDetails;

  FaErrorHostData copyWith({
    String? contextTitle,
    String? contextSubtitle,
    String? userName,
    String? userId,
    String? appVersion,
  }) =>
      FaErrorHostData(
        strings: strings,
        userName: userName ?? this.userName,
        userId: userId ?? this.userId,
        appVersion: appVersion ?? this.appVersion,
        contextTitle: contextTitle ?? this.contextTitle,
        contextSubtitle: contextSubtitle ?? this.contextSubtitle,
        managerPhone: managerPhone,
        supportPhone: supportPhone,
        whatsAppSupportNumber: whatsAppSupportNumber,
        worksOffline: worksOffline,
        unsentWork: unsentWork,
        onlineAgain: onlineAgain,
        isMobileDataOff: isMobileDataOff,
        onCall: onCall,
        onWhatsApp: onWhatsApp,
        onLoginAgain: onLoginAgain,
        onOpenStore: onOpenStore,
        speaker: speaker,
        createSupportCode: createSupportCode,
        accountDetails: accountDetails,
      );
}

/// Supplies [FaErrorHostData] to the error screens below it.
class FaErrorHost extends InheritedWidget {
  const FaErrorHost({required this.data, required super.child, super.key});

  /// Called on every read, never cached.
  final FaErrorHostData Function() data;

  /// No dependency is registered, so screens can call this in `initState`.
  /// A throwing [data] is reported and read as the defaults, so a host bug
  /// never takes down the error screen.
  static FaErrorHostData of(BuildContext context) {
    final host = context.getInheritedWidgetOfExactType<FaErrorHost>();
    if (host == null) return const FaErrorHostData();
    try {
      return host.data();
    } catch (e, s) {
      FlutterError.reportError(FlutterErrorDetails(
        exception: e,
        stack: s,
        library: 'fa_flutter_ui_kit',
      ));
      return const FaErrorHostData();
    }
  }

  @override
  bool updateShouldNotify(FaErrorHost old) => old.data != data;
}
