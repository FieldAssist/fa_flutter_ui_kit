import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../fa_error_look.dart';

enum FaNodeState { ok, failed, waiting }

@immutable
class FaChainNode {
  const FaChainNode(this.label, this.stateLabel, this.state, this.icon);

  final String label;
  final String stateLabel;
  final FaNodeState state;
  final IconData icon;
}

/// Phone -> internet -> server style chain. Solid link after an ok node,
/// dotted otherwise. Order follows [Directionality].
class FaConnectionChain extends StatelessWidget {
  const FaConnectionChain({super.key, required this.nodes});

  final List<FaChainNode> nodes;

  static const _nodeWidth = 80.0;

  static TextStyle _stateStyle(FaErrorLook look, Color color) =>
      look.body.copyWith(color: color, fontSize: 11);

  /// The host's text scale, lowered only as far as the longest single word
  /// needs to fit a node, so no label breaks mid-word (large text, long
  /// translations). One scale for every label keeps them the same size.
  TextScaler _labelScaler(BuildContext context, FaErrorLook look) {
    final scaler = MediaQuery.textScalerOf(context);
    final base = DefaultTextStyle.of(context).style;
    final direction = Directionality.of(context);
    var widest = 0.0;
    for (final n in nodes) {
      for (final (text, style) in [
        (n.label, look.bodyStrong),
        (n.stateLabel, _stateStyle(look, look.textSecondary)),
      ]) {
        for (final word in text.split(RegExp(r'\s+'))) {
          final p = TextPainter(
            text: TextSpan(text: word, style: base.merge(style)),
            textDirection: direction,
            textScaler: scaler,
          )..layout();
          widest = math.max(widest, p.width);
          p.dispose();
        }
      }
    }
    // A 2 dp margin: glyph widths don't scale exactly linearly.
    const room = _nodeWidth - 2;
    if (widest <= room) return scaler;
    final fs = look.bodyStrong.fontSize!;
    return scaler.clamp(maxScaleFactor: scaler.scale(fs) / fs * room / widest);
  }

  @override
  Widget build(BuildContext context) {
    final look = FaErrorLook.of(context);
    final labels = _labelScaler(context, look);
    final children = <Widget>[];
    for (var i = 0; i < nodes.length; i++) {
      if (i > 0) {
        children.add(Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 23),
            child: nodes[i - 1].state == FaNodeState.ok
                ? SizedBox(
                    height: 2, child: ColoredBox(color: look.successSolid))
                : SizedBox(
                    height: 2,
                    child: CustomPaint(painter: _DotsPainter(look.border)),
                  ),
          ),
        ));
      }
      children.add(_Node(nodes[i], look, labels));
    }
    return Row(
        crossAxisAlignment: CrossAxisAlignment.start, children: children);
  }
}

class _Node extends StatelessWidget {
  const _Node(this.node, this.look, this.labels);

  final FaChainNode node;
  final FaErrorLook look;
  final TextScaler labels;

  @override
  Widget build(BuildContext context) {
    final color = switch (node.state) {
      FaNodeState.ok => look.successSolid,
      FaNodeState.failed => look.dangerSolid,
      FaNodeState.waiting => look.textSecondary,
    };
    final badge = switch (node.state) {
      FaNodeState.ok => Icons.check_rounded,
      FaNodeState.failed => Icons.close_rounded,
      FaNodeState.waiting => null,
    };
    return SizedBox(
      width: FaConnectionChain._nodeWidth,
      child: Column(
        children: [
          SizedBox(
            width: 52,
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: look.surface,
                    border: Border.all(
                        color: node.state == FaNodeState.waiting
                            ? look.border
                            : color,
                        width: 2),
                  ),
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(node.icon, size: 24, color: color),
                  ),
                ),
                if (badge != null)
                  PositionedDirectional(
                    end: 0,
                    top: 0,
                    child: DecoratedBox(
                      decoration:
                          BoxDecoration(shape: BoxShape.circle, color: color),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: Icon(badge, size: 12, color: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(node.label,
              style: look.bodyStrong,
              textAlign: TextAlign.center,
              textScaler: labels),
          const SizedBox(height: 2),
          Text(node.stateLabel,
              style: FaConnectionChain._stateStyle(look, color),
              textAlign: TextAlign.center,
              textScaler: labels),
        ],
      ),
    );
  }
}

class _DotsPainter extends CustomPainter {
  const _DotsPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    // Symmetric, so direction-agnostic.
    for (var x = 1.0; x < size.width; x += 6) {
      canvas.drawCircle(Offset(x, size.height / 2), 1, p);
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => old.color != color;
}
