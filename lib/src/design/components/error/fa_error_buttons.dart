import 'package:flutter/material.dart';

import '../buttons/fa_tap_guard.dart';
import 'fa_error_look.dart';
import 'fa_error_state.dart' show FaErrorAction;

enum FaErrorButtonKind { filled, outlined, link }

/// A full-width error-screen action. Kit-internal: the frame and the help
/// sheet use it. Not `FaButton`, which forces Inter; this inherits the host
/// font. Taps are dropped while the previous `onTap` future is running.
class FaErrorButton extends StatefulWidget {
  const FaErrorButton(
    this.action, {
    required this.kind,
    required this.id,
    super.key,
  });

  final FaErrorAction action;
  final FaErrorButtonKind kind;

  /// The `Semantics` identifier used when [FaErrorAction.id] is null.
  final String id;

  @override
  State<FaErrorButton> createState() => _FaErrorButtonState();
}

class _FaErrorButtonState extends State<FaErrorButton> with FaTapGuard {
  static const _radius = BorderRadius.all(Radius.circular(12));

  @override
  Widget build(BuildContext context) {
    final look = FaErrorLook.of(context);
    final action = widget.action;
    final icon = action.icon;
    final style = switch (widget.kind) {
      FaErrorButtonKind.filled => look.button,
      FaErrorButtonKind.outlined => look.button.copyWith(color: look.accent),
      FaErrorButtonKind.link => look.link,
    };
    final decoration = switch (widget.kind) {
      FaErrorButtonKind.filled => look.filledFill,
      FaErrorButtonKind.outlined => BoxDecoration(
          border: Border.all(color: look.accent),
          borderRadius: _radius,
        ),
      FaErrorButtonKind.link => null,
    };
    // Its own Material, above the fill, so the splash shows on a gradient.
    Widget button = Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: _radius,
        onTap: () => guardTap(action.onTap),
        child: ConstrainedBox(
          // A minimum, so a long label at a large text scale wraps instead
          // of overflowing.
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: style.color),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    action.label,
                    style: style,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (decoration != null) {
      button = DecoratedBox(decoration: decoration, child: button);
    }
    return Semantics(
      container: true,
      button: true,
      identifier: action.id ?? widget.id,
      child: button,
    );
  }
}
