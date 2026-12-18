import 'package:flutter/material.dart';

import '../../../constants/images.dart';
import '../../../design/components/error/fa_error_kind.dart';
import '../../../design/components/error/screens/fa_page_did_not_open_screen.dart';

/// "This page did not open", with [message] as its reason line. A custom
/// [errorTitle] replaces the title; a custom [errorSubtitle] leads the
/// reason line, before [message].
class UnknownErrorWidget extends StatelessWidget {
  const UnknownErrorWidget(
    this.onTap, {
    this.pop = true,
    this.message,
    @Deprecated('Unused since error screens v2')
    this.errorImage = Images.superCommander,
    this.errorTitle = _oldTitle,
    this.errorSubtitle = _oldSubtitle,
    @Deprecated('Unused since error screens v2') this.showErrorImage = true,
    this.showErrorTitle = true,
    this.showErrorSubtitle = true,
    @Deprecated('Unused since error screens v2') this.padding,
    @Deprecated('Unused since error screens v2') this.errorTitleStyle,
    @Deprecated('Unused since error screens v2') this.errorSubtitleStyle,
    @Deprecated('Unused since error screens v2') this.messageStyle,
  });

  final VoidCallback? onTap;

  /// False hides Go back. True shows it only when the route can pop.
  final bool pop;
  final String? message;
  @Deprecated('Unused since error screens v2')
  final String errorImage;

  /// Shown only when it differs from the old default and isn't blank.
  final String errorTitle;

  /// Shown only when it differs from the old default and isn't blank.
  final String errorSubtitle;
  @Deprecated('Unused since error screens v2')
  final bool showErrorImage;
  final bool showErrorTitle;
  final bool showErrorSubtitle;
  @Deprecated('Unused since error screens v2')
  final EdgeInsetsGeometry? padding;
  @Deprecated('Unused since error screens v2')
  final TextStyle? errorTitleStyle, errorSubtitleStyle, messageStyle;

  // The old defaults: callers that keep them see the v2 copy.
  static const _oldTitle = 'Something is wrong.';
  static const _oldSubtitle = 'Supercommander FA is fixing it';

  static String? _custom(bool show, String text, String old) =>
      show && text.trim().isNotEmpty && text != old ? text.trim() : null;

  @override
  Widget build(BuildContext context) {
    final title = _custom(showErrorTitle, errorTitle, _oldTitle);
    final subtitle = _custom(showErrorSubtitle, errorSubtitle, _oldSubtitle);
    // Blank text counts as no message, so no empty reason line.
    final text = faRepFacingMessage(null, legacyMessage: message);
    // Subtitle first, on one line with the message: DMS's subtitle names
    // the missing permission, and the reason is cut after two lines.
    final reason = subtitle == null || text == null
        ? subtitle ?? text
        : '${RegExp(r'[.!?:]$').hasMatch(subtitle) ? subtitle : '$subtitle.'}'
            ' $text';
    return FaPageDidNotOpenScreen(
      key: ValueKey((title, reason)),
      error: null,
      onRetry: onTap,
      message: reason,
      title: title,
      showGoBack: pop,
    );
  }
}
