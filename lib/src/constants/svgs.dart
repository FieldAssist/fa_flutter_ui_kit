class Svgs {
  Svgs._();

  static const _basePath = 'assets/svg';

  static const String checkSvg = '$_basePath/check.svg';
  static const String checkMarkRounded = '$_basePath/check_mark_rounded.svg';

  // Error-screen illustrations: unDraw art whose accent is `currentColor`.
  // See docs/superpowers/specs/2026-12-05-error-screen-redesign-design.md.
  static const String errorLocation = '$_basePath/error_location.svg';
  static const String errorGeneral = '$_basePath/error_general.svg';
  static const String errorForbidden = '$_basePath/error_forbidden.svg';
  static const String errorServer = '$_basePath/error_server.svg';
  static const String errorNoInternet = '$_basePath/error_no_internet.svg';
  static const String errorUntrustedDevice =
      '$_basePath/error_untrusted_device.svg';
}
