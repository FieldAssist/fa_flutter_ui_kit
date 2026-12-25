import 'package:flutter/material.dart';

import '../../tokens/fa_color_ramp.dart';
import '../../tokens/fa_color_tokens.dart';
import '../../tokens/fa_gradient_tokens.dart';
import '../../tokens/fa_status_ramp.dart';

/// Which tint the error header panel wears.
enum FaErrorTone { brand, warning }

/// Every colour, fill and text style the error screens use, resolved once
/// from the host theme. Text styles carry no `fontFamily`, so they inherit
/// the host's font.
@immutable
class FaErrorLook {
  const FaErrorLook({
    required this.accent,
    required this.brandTint,
    required this.warningTint,
    required this.warningSolid,
    required this.successTint,
    required this.successSolid,
    required this.dangerSolid,
    required this.surface,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.filledFill,
    required this.contextTitle,
    required this.contextSubtitle,
    required this.title,
    required this.reason,
    required this.body,
    required this.bodyStrong,
    required this.button,
    required this.link,
    required this.bigCode,
    required this.warningBand,
    required this.onWarningBand,
  });

  factory FaErrorLook.of(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<FaColors>() ??
        FaColors.fromSeed(theme.colorScheme.primary);
    final accent =
        theme.extension<FaColors>()?.brand ?? theme.colorScheme.primary;
    final company = theme.extension<FaGradients>()?.companyAction;
    final warning = colors.status.of(FaTone.warning);
    final success = colors.status.of(FaTone.success);

    TextStyle t(double size, FontWeight w, Color c,
            {double? height, double? letterSpacing}) =>
        TextStyle(
          fontSize: size,
          fontWeight: w,
          color: c,
          height: height,
          letterSpacing: letterSpacing,
        );

    return FaErrorLook(
      accent: accent,
      brandTint: FaColorRamp.fromSeed(accent).s50,
      warningTint: warning.tint,
      warningSolid: warning.solid,
      warningBand: accent,
      onWarningBand:
          ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
              ? colors.onBrand
              : colors.textPrimary,
      successTint: success.tint,
      successSolid: success.solid,
      dangerSolid: colors.status.of(FaTone.danger).solid,
      surface: colors.surface,
      border: colors.border,
      textPrimary: colors.textPrimary,
      textSecondary: colors.textSecondary,
      filledFill: BoxDecoration(
        color: company == null ? accent : null,
        gradient: company,
        borderRadius: BorderRadius.circular(12),
      ),
      contextTitle: t(12, FontWeight.w600, colors.textPrimary),
      contextSubtitle: t(11, FontWeight.w400, colors.textSecondary),
      title: t(22, FontWeight.w700, colors.textPrimary, height: 1.2),
      reason: t(14, FontWeight.w400, colors.textSecondary),
      body: t(13, FontWeight.w400, colors.textSecondary),
      bodyStrong: t(13, FontWeight.w600, colors.textPrimary),
      button: t(15, FontWeight.w600, const Color(0xFFFFFFFF)),
      link: t(13, FontWeight.w600, accent),
      bigCode: t(36, FontWeight.w700, accent, letterSpacing: 4),
    );
  }

  final Color accent;
  final Color brandTint;
  final Color warningTint;
  final Color warningSolid;

  /// The warning header band and warning notices: the host's primary colour
  /// ([accent]).
  final Color warningBand;

  /// Text and icons on [warningBand]: white, or [textPrimary] when the
  /// company's primary is too light for white.
  final Color onWarningBand;
  final Color successTint;
  final Color successSolid;
  final Color dangerSolid;
  final Color surface;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;

  /// Gradient (company) or solid accent, radius 12.
  final Decoration filledFill;

  final TextStyle contextTitle;
  final TextStyle contextSubtitle;
  final TextStyle title;
  final TextStyle reason;
  final TextStyle body;
  final TextStyle bodyStrong;
  final TextStyle button;
  final TextStyle link;
  final TextStyle bigCode;

  Color headerTint(FaErrorTone tone) => switch (tone) {
        FaErrorTone.brand => brandTint,
        FaErrorTone.warning => warningBand,
      };
}
