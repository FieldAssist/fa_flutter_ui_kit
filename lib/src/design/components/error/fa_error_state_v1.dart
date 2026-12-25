import 'dart:async';
import 'dart:math' as math;

import 'package:fa_flutter_core/fa_flutter_core.dart' show SvgPicture, SvgTheme;
import 'package:flutter/material.dart';

import '../../theme/fa_theme_context.dart';
import '../../tokens/fa_spacing.dart';
import '../../tokens/fa_status_ramp.dart';
import '../buttons/fa_button.dart';

/// One labelled action on an [FaErrorState].
@immutable
class FaErrorAction {
  const FaErrorAction(this.label, this.onTap);

  final String label;
  final FutureOr<void> Function() onTap;
}

/// MT 2.0's full-screen error: an illustration on a brand halo with a badge
/// naming the failure, a title and message, full-width actions pinned to the
/// bottom, and an optional help link under them.
///
/// The first of [actions] is filled; the rest are outlined. In a bounded
/// height the message is centred and the actions pinned, scrolling when it
/// can't all fit; in an unbounded one (a list) it lays out top to bottom.
class FaErrorState extends StatelessWidget {
  const FaErrorState({
    required this.illustration,
    required this.illustrationAspect,
    required this.badgeIcon,
    required this.title,
    this.message,
    this.details,
    this.actions = const [],
    this.help,
    super.key,
  });

  /// A kit SVG whose accent is `currentColor`, which is drawn in the brand
  /// colour.
  final String illustration;

  /// The illustration's artboard width / height.
  final double illustrationAspect;

  final IconData badgeIcon;
  final String title;
  final String? message;

  /// Shown under the message, e.g. a list of the checks that failed.
  final Widget? details;

  final List<FaErrorAction> actions;

  /// A text link under the actions, e.g. one that opens troubleshooting tips.
  final FaErrorAction? help;

  static const double _artWidthFraction = 0.6;
  static const double _maxArtWidth = 240;
  static const double _haloFraction = 0.92;
  static const double _textMaxWidth = 300;
  static const double _badgeSize = 44;
  static const double _badgeBorder = 3;
  static const double _badgeIconSize = 22;
  static const double _linkIconSize = 18;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedHeight) {
          return _body(context, constraints, pinActions: false);
        }
        return CustomScrollView(
          // Hosts may already own the primary controller.
          primary: false,
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: _body(context, constraints, pinActions: true),
            ),
          ],
        );
      },
    );
  }

  Widget _body(
    BuildContext context,
    BoxConstraints constraints, {
    required bool pinActions,
  }) {
    final colors = context.faColors;
    final text = context.faText;
    final message = this.message;
    final details = this.details;
    final help = this.help;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        FaSpace.x16,
        FaSpace.x24,
        FaSpace.x16,
        FaSpace.x8,
      ),
      child: Column(
        mainAxisSize: pinActions ? MainAxisSize.max : MainAxisSize.min,
        children: [
          if (pinActions) const Spacer(),
          _hero(context),
          const SizedBox(height: FaSpace.x24),
          // Padding, not a max-width box: SliverFillRemaining sizes from
          // intrinsic height, and a ConstrainedBox lets the text be measured
          // at full width, undercounting it once it wraps narrower.
          Padding(
            padding: EdgeInsets.symmetric(horizontal: _textInset(constraints)),
            child: Column(
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: text.screenTitle.copyWith(color: colors.textPrimary),
                ),
                if (message != null) ...[
                  const SizedBox(height: FaSpace.x8),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: text.body.copyWith(color: colors.textSecondary),
                  ),
                ],
              ],
            ),
          ),
          if (details != null) ...[
            const SizedBox(height: FaSpace.x16),
            details,
          ],
          if (pinActions) const Spacer(),
          const SizedBox(height: FaSpace.x24),
          for (final (index, action) in actions.indexed) ...[
            if (index > 0) const SizedBox(height: FaSpace.x8),
            SizedBox(
              width: double.infinity,
              child: FaButton(
                label: action.label,
                variant: index == 0
                    ? FaButtonVariant.filled
                    : FaButtonVariant.outlined,
                onTap: action.onTap,
              ),
            ),
          ],
          if (help != null) ...[
            const SizedBox(height: FaSpace.x4),
            TextButton.icon(
              onPressed: help.onTap,
              icon: Icon(
                Icons.help_outline_rounded,
                size: _linkIconSize,
                color: colors.brand,
              ),
              label: Text(
                help.label,
                style: text.s14.w500.copyWith(color: colors.brand),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Centres the title and message in at most [_textMaxWidth].
  static double _textInset(BoxConstraints constraints) {
    if (!constraints.hasBoundedWidth) {
      return 0;
    }
    final free = constraints.maxWidth - 2 * FaSpace.x16 - _textMaxWidth;
    return math.max(0, free / 2);
  }

  Widget _hero(BuildContext context) {
    final colors = context.faColors;
    final danger = colors.status.of(FaTone.danger);
    final artWidth =
        (MediaQuery.sizeOf(context).shortestSide * _artWidthFraction)
            .clamp(0.0, _maxArtWidth);
    final artHeight = artWidth / illustrationAspect;
    final haloSize = artWidth * _haloFraction;
    return SizedBox(
      width: artWidth,
      height: artHeight,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: haloSize,
            height: haloSize,
            decoration: BoxDecoration(
              color: colors.status.of(FaTone.brand).tint,
              shape: BoxShape.circle,
            ),
          ),
          SvgPicture.asset(
            illustration,
            package: 'fa_flutter_ui_kit',
            width: artWidth,
            height: artHeight,
            theme: SvgTheme(currentColor: colors.brand),
            excludeFromSemantics: true,
          ),
          Positioned(
            top: 0,
            right: 0,
            child: Container(
              width: _badgeSize,
              height: _badgeSize,
              decoration: BoxDecoration(
                color: danger.tint,
                shape: BoxShape.circle,
                border: Border.all(color: colors.surface, width: _badgeBorder),
              ),
              child: Icon(
                badgeIcon,
                size: _badgeIconSize,
                color: danger.solid,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
