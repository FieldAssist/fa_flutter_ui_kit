import 'package:dio/dio.dart' show DioException;
import 'package:flutter/material.dart';

import '../sheet/fa_bottom_sheet.dart';
import 'fa_error_buttons.dart';
import 'fa_error_host.dart';
import 'fa_error_ids.dart';
import 'fa_error_look.dart';
import 'fa_error_state.dart' show FaErrorAction;

/// The support code for [report], or null when the host has no code maker or
/// it throws. The host owns logging its own failures.
Future<String?> faSupportCode(
    FaErrorHostData host, FaErrorReport report) async {
  try {
    return await host.createSupportCode?.call(report);
  } catch (_) {
    return null;
  }
}

/// The "Get help" sheet. Pass a memoised [code] future so reopening reuses it.
abstract final class FaHelpSheet {
  static Future<void> show(
    BuildContext context, {
    required FaErrorReport report,
    required Future<String?> code,
  }) {
    // Read here: the sheet route sits above any host placed below the Navigator.
    final host = FaErrorHost.of(context);
    return FaBottomSheet.show<void>(
      context,
      builder: (_) => _HelpSheet(host: host, report: report, code: code),
    );
  }
}

class _HelpSheet extends StatelessWidget {
  const _HelpSheet({
    required this.host,
    required this.report,
    required this.code,
  });

  final FaErrorHostData host;
  final FaErrorReport report;
  final Future<String?> code;

  /// The error's `toString`, or its type when that throws (the api client's
  /// `ClientError.toString()` reads `response!`).
  static String _describe(Object error) {
    try {
      return error.toString();
    } catch (_) {
      return error.runtimeType.toString();
    }
  }

  /// The request that failed, so support can tell which one. Path only: a
  /// query can carry a password.
  static String? _requestPath(Object? error) {
    if (error is! DioException) return null;
    final path = error.requestOptions.uri.path;
    return path.isEmpty ? null : path;
  }

  @override
  Widget build(BuildContext context) {
    final look = FaErrorLook.of(context);
    final s = host.strings;

    Widget button(String? number, void Function(String)? cb, String label,
        IconData icon, FaErrorButtonKind kind, String id) {
      if (number == null || cb == null) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: FaErrorButton(
          FaErrorAction(label, () => cb(number), icon: icon),
          kind: kind,
          id: id,
        ),
      );
    }

    final error = report.error;
    final errorLine = error == null ? null : _describe(error);
    final message = report.message;
    final requestPath = _requestPath(error);
    final details = [
      if (errorLine != null) errorLine,
      if (requestPath != null) requestPath,
      if (message != null && message != errorLine) message,
      if (host.userName != null) host.userName!,
      if (host.userId != null) host.userId!,
      report.time.toIso8601String(),
      if (host.appVersion != null) host.appVersion!,
    ];

    return Material(
      color: look.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 20, end: 8),
              child: Row(children: [
                Expanded(
                  child: Text(s.helpTitle,
                      style: look.title.copyWith(fontSize: 18)),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ]),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FutureBuilder<String?>(
                      future: code,
                      builder: (_, snap) {
                        final c = snap.data;
                        if (c == null || c.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: look.brandTint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(children: [
                            Text(s.tellThemThisNumber,
                                style: look.body, textAlign: TextAlign.center),
                            Text(c,
                                style: look.bigCode,
                                textAlign: TextAlign.center),
                            Text(s.codeHint,
                                style: look.body, textAlign: TextAlign.center),
                          ]),
                        );
                      },
                    ),
                    button(
                        host.supportPhone,
                        host.onCall,
                        s.callSupport,
                        Icons.call,
                        FaErrorButtonKind.filled,
                        FaErrorIds.callSupport),
                    button(
                        host.whatsAppSupportNumber,
                        host.onWhatsApp,
                        s.whatsAppSupport,
                        Icons.chat_bubble_outline,
                        FaErrorButtonKind.outlined,
                        FaErrorIds.whatsAppSupport),
                    button(
                        host.managerPhone,
                        host.onCall,
                        s.callMyManager,
                        Icons.call,
                        FaErrorButtonKind.outlined,
                        FaErrorIds.callManager),
                    Semantics(
                      identifier: FaErrorIds.details,
                      child: ExpansionTile(
                        title:
                            Text(s.detailsForSupport, style: look.bodyStrong),
                        tilePadding: EdgeInsets.zero,
                        childrenPadding: EdgeInsets.zero,
                        expandedAlignment: Alignment.centerLeft,
                        children: [
                          for (final d in details)
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(d, style: look.body),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
