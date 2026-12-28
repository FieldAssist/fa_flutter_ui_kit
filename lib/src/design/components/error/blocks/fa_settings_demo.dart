import 'package:flutter/material.dart';

import '../fa_error_look.dart';

/// Drawn picture of a settings toggle row. Not interactive.
class FaToggleDemo extends StatelessWidget {
  const FaToggleDemo({
    super.key,
    required this.label,
    required this.state,
    required this.on,
  });

  final String label;
  final String state;
  final bool on;

  @override
  Widget build(BuildContext context) {
    final look = FaErrorLook.of(context);
    return IgnorePointer(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: look.bodyStrong),
                Text(state, style: look.body),
              ],
            ),
          ),
          ExcludeSemantics(
            child: SizedBox(
              width: 64,
              height: 48,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  PositionedDirectional(
                    start: 0,
                    top: 10,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: on ? look.successSolid : look.border,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const SizedBox(width: 52, height: 28),
                    ),
                  ),
                  PositionedDirectional(
                    start: on ? 26 : 2,
                    top: 12,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                          shape: BoxShape.circle, color: Colors.white),
                      child: SizedBox(width: 24, height: 24),
                    ),
                  ),
                  PositionedDirectional(
                    start: on ? 30 : 6,
                    top: 20,
                    child: Icon(Icons.touch_app,
                        size: 28, color: look.textPrimary),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Drawn picture of the mobile-data and Wi-Fi quick tiles. Not interactive.
class FaQuickTilesDemo extends StatelessWidget {
  const FaQuickTilesDemo(
      {super.key, required this.mobileData, required this.wifi});

  final String mobileData;
  final String wifi;

  @override
  Widget build(BuildContext context) {
    final look = FaErrorLook.of(context);
    Widget tile(
        String label, IconData icon, Color color, Color borderColor, Color fill,
        {bool hand = false}) {
      return Expanded(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: 1.5),
          ),
          child: SizedBox(
            height: 76,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                          child: Icon(icon, size: 22, color: color)),
                      const Spacer(),
                      Text(label,
                          style: look.bodyStrong.copyWith(fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                if (hand)
                  PositionedDirectional(
                    end: 10,
                    bottom: -6,
                    child: ExcludeSemantics(
                        child: Icon(Icons.touch_app,
                            size: 28, color: look.textPrimary)),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return IgnorePointer(
      child: Row(
        children: [
          tile(mobileData, Icons.swap_vert, look.accent, look.accent,
              look.brandTint,
              hand: true),
          const SizedBox(width: 12),
          tile(wifi, Icons.wifi, look.textSecondary, look.border, look.surface),
        ],
      ),
    );
  }
}
