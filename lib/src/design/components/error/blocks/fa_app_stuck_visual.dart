import 'package:flutter/material.dart';

import '../fa_error_look.dart';

/// A phone whose app stopped part-way through loading: "the app did not open".
class FaAppStuckVisual extends StatelessWidget {
  const FaAppStuckVisual({super.key});

  @override
  Widget build(BuildContext context) {
    final look = FaErrorLook.of(context);
    Widget bar(double w, double h, Color c) => DecoratedBox(
          decoration:
              BoxDecoration(color: c, borderRadius: BorderRadius.circular(4)),
          child: SizedBox(width: w, height: h),
        );
    final phone = DecoratedBox(
      decoration: BoxDecoration(
        color: look.surface,
        border: Border.all(color: look.accent, width: 2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: SizedBox(
        width: 92,
        height: 148,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            children: [
              bar(24, 4, look.border),
              const Spacer(),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: look.accent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(Icons.apps_rounded,
                      size: 26, color: look.onWarningBand),
                ),
              ),
              const SizedBox(height: 14),
              Stack(
                alignment: AlignmentDirectional.centerStart,
                children: [
                  bar(56, 6, look.border),
                  bar(34, 6, look.accent),
                ],
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: look.brandTint,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            heightFactor: 1,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                phone,
                PositionedDirectional(
                  end: -12,
                  bottom: 16,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: look.dangerSolid,
                      border: Border.all(color: look.brandTint, width: 3),
                    ),
                    child: const SizedBox(
                      width: 34,
                      height: 34,
                      child: Icon(Icons.priority_high_rounded,
                          size: 18, color: Colors.white),
                    ),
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
