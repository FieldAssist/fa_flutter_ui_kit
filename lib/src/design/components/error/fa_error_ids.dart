/// Fixed `Semantics(identifier:)` values on the error screens, for UI tests.
abstract final class FaErrorIds {
  static const back = 'fa_error__back',
      listen = 'fa_error__listen',
      primary = 'fa_error__primary',
      secondary = 'fa_error__secondary',
      link = 'fa_error__help',
      callSupport = 'fa_error__call_support',
      whatsAppSupport = 'fa_error__whatsapp_support',
      callManager = 'fa_error__call_manager',
      details = 'fa_error__details',
      accountDetails = 'fa_error__account_details';

  /// The id of a whole screen. Use one of these names: `app_did_not_open`,
  /// `page_did_not_open`, `no_access`, `login_ended`, `system_down`,
  /// `no_internet`, `mobile_data_off`, `phone_settings`, `location`.
  static String screen(String name) => 'fa_error__${name}__screen';
}
