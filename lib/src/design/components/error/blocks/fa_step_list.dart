import 'package:flutter/material.dart';

import '../fa_error_look.dart';
import '../fa_error_state.dart';

/// One step. [action] is not rendered by [FaStepList]; screens use it as
/// their primary button.
@immutable
class FaStep {
  const FaStep({required this.text, this.done = false, this.demo, this.action});

  /// May contain `**bold**`.
  final String text;
  final bool done;
  final Widget? demo;
  final FaErrorAction? action;
}

/// Splits [text] on `**`; odd segments are bold. A trailing unmatched
/// marker stays literal. Empty segments are dropped.
List<InlineSpan> faBoldSpans(String text, TextStyle normal, TextStyle bold) {
  final parts = text.split('**');
  var matched = parts.length;
  if (parts.length.isEven) {
    // Unmatched marker: fold the tail back into the last normal segment.
    matched--;
    parts[matched - 1] += '**${parts.last}';
  }
  final spans = <InlineSpan>[];
  for (var i = 0; i < matched; i++) {
    if (parts[i].isNotEmpty) {
      spans.add(TextSpan(text: parts[i], style: i.isOdd ? bold : normal));
    }
  }
  return spans;
}

class FaStepList extends StatelessWidget {
  const FaStepList({super.key, required this.steps, this.current});

  final List<FaStep> steps;
  final int? current;

  @override
  Widget build(BuildContext context) {
    final look = FaErrorLook.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < steps.length; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 14),
            child: _Row(steps[i], i + 1, i == current, look),
          ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.step, this.number, this.isCurrent, this.look);

  final FaStep step;
  final int number;
  final bool isCurrent;
  final FaErrorLook look;

  @override
  Widget build(BuildContext context) {
    final filled = step.done || isCurrent;
    final fill = step.done ? look.successSolid : look.accent;
    // Grows with the host's text scale, so the number keeps its margin.
    final circle = MediaQuery.textScalerOf(context).scale(24);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? fill : null,
            border: filled ? null : Border.all(color: look.border, width: 1.5),
          ),
          child: SizedBox(
            width: circle,
            height: circle,
            child: Center(
              child: step.done
                  ? const Icon(Icons.check_rounded,
                      size: 16, color: Colors.white)
                  : Text('$number',
                      style: look.bodyStrong.copyWith(
                          fontSize: 12,
                          color: isCurrent
                              ? look.onWarningBand
                              : look.textSecondary)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text.rich(TextSpan(
                    children:
                        faBoldSpans(step.text, look.body, look.bodyStrong))),
              ),
              if (isCurrent && step.demo != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: look.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: look.border),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: Padding(
                          padding: const EdgeInsets.all(12), child: step.demo),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
