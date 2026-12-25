import 'package:flutter/material.dart';

import '../fa_error_look.dart';

/// A skeleton page with a badge over it. The default spinner arrow says "the
/// page did not load"; a lock says "the page is closed to you".
class FaPageLoadingVisual extends StatelessWidget {
  const FaPageLoadingVisual({this.icon = Icons.sync, super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final look = FaErrorLook.of(context);
    Widget bar(double w, double h) => DecoratedBox(
          decoration: BoxDecoration(
              color: look.border, borderRadius: BorderRadius.circular(4)),
          child: SizedBox(width: w, height: h),
        );
    Widget row() => Row(children: [
          DecoratedBox(
            decoration: BoxDecoration(
                color: look.border, borderRadius: BorderRadius.circular(8)),
            child: const SizedBox(width: 36, height: 36),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar(140, 8),
                const SizedBox(height: 8),
                bar(90, 8),
              ],
            ),
          ),
        ]);
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: look.brandTint,
          borderRadius: BorderRadius.circular(16),
        ),
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Column(
                  children: [
                    row(),
                    const SizedBox(height: 14),
                    row(),
                    const SizedBox(height: 14),
                    row(),
                  ],
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: look.surface,
                    border: Border.all(color: look.accent, width: 2),
                  ),
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: Icon(icon, size: 28, color: look.accent),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
