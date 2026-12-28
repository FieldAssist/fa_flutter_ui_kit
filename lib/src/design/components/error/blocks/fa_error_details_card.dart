import 'package:flutter/material.dart';

import '../fa_error_ids.dart';
import '../fa_error_look.dart';

/// Who and what the error happened to (company, user, app version), so a
/// screenshot is enough for support.
class FaErrorDetailsCard extends StatelessWidget {
  const FaErrorDetailsCard({required this.details, super.key});

  /// Label and value, top to bottom.
  final List<(String, String)> details;

  @override
  Widget build(BuildContext context) {
    final look = FaErrorLook.of(context);
    return Semantics(
      container: true,
      identifier: FaErrorIds.accountDetails,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: look.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: look.border),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (label, value) in details)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 2, child: Text(label, style: look.body)),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 3,
                        child: Text(value, style: look.bodyStrong),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
