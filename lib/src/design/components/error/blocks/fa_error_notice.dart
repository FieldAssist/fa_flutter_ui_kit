import 'package:flutter/material.dart';

import '../fa_error_look.dart';

enum FaNoticeKind { success, warning }

/// A full-width tinted card: green confirmation or primary-colour
/// caution.
class FaErrorNotice extends StatelessWidget {
  const FaErrorNotice({
    super.key,
    required this.kind,
    required this.text,
    this.title,
    this.icon,
  });

  final FaNoticeKind kind;
  final String text;
  final String? title;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final look = FaErrorLook.of(context);
    final success = kind == FaNoticeKind.success;
    final ink = success ? look.textPrimary : look.onWarningBand;
    final leading = icon ?? (success ? Icons.check_rounded : null);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: success ? look.successTint : look.warningBand,
        borderRadius: BorderRadius.circular(12),
      ),
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (leading != null) ...[
                Icon(leading,
                    size: 20, color: success ? look.successSolid : ink),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title != null)
                      Text(title!, style: look.bodyStrong.copyWith(color: ink)),
                    Text(text, style: look.body.copyWith(color: ink)),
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
