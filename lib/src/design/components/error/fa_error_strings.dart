/// Every user-visible string on the error screens, with English defaults.
/// Placeholders: {n} {s} {name} {done} {total}.
/// Each `{n}` string has a `...One` twin used when n is 1; see [count].
/// `**text**` marks bold inside step strings.
class FaErrorStrings {
  const FaErrorStrings({
    this.getHelp = 'Get help',
    this.tryAgain = 'Try again',
    this.tryNow = 'Try now',
    this.goBack = 'Go back',
    this.loadAgain = 'Load again',
    this.listen = 'Listen',
    this.stopListening = 'Stop',
    this.keepTakingOrders = 'Keep taking orders',
    this.detailsForSupport = 'Details for support team',
    this.savedWorkSafe = 'Your saved entries are safe.',
    this.canStillTakeOrders =
        'You can still take orders. They save on this phone.',
    this.reopensByItself = 'This page opens by itself when internet is back.',
    this.closeAndReopen = 'Close the app and open it again.',
    this.appDidNotOpenTitle = 'App did not open',
    this.appDidNotOpenReason =
        'Today\'s shops and products did not load fully.',
    this.doNotUninstallTitle = 'Do not uninstall',
    this.entriesStillOnPhone = '{n} entries are still on this phone.',
    this.entriesStillOnPhoneOne = '{n} entry is still on this phone.',
    this.someWorkStillOnPhone = 'Some of your work is still on this phone.',
    this.signalHint = 'Stand where the signal is good, then tap below.',
    this.pageDidNotOpenTitle = 'This page did not open',
    this.pageDidNotOpenReason = 'Try again. It mostly works.',
    this.noAccessTitle = 'You don\'t have access to this page',
    this.noAccessReason = 'Go back, or get help if you need this page.',
    this.loginEndedTitle = 'Please log in again',
    this.loginEndedReason = 'Your login has ended. This is normal.',
    this.useSameLogin = 'Use the same login',
    this.entriesSavedAfterLogin =
        '{n} entries are saved. They go after you log in.',
    this.entriesSavedAfterLoginOne =
        '{n} entry is saved. It goes after you log in.',
    this.workSavedAfterLogin = 'Your work is saved. It goes after you log in.',
    this.doNotLoginAsOther =
        'Do not log in as someone else on this phone. Your unsent entries will be deleted.',
    this.logInAs = 'Log in as {name}',
    this.logIn = 'Log in',
    this.systemDownTitle = 'Our system is down',
    this.systemDownReason = 'Your phone and internet are fine.',
    this.tryingAgainIn = 'Trying again in {s} seconds',
    this.chainPhone = 'Your phone',
    this.chainInternet = 'Internet',
    this.chainServer = 'FieldAssist',
    this.statusOk = 'OK',
    this.statusNotWorking = 'Not working',
    this.statusNotFound = 'Not found',
    this.statusWaiting = 'Waiting',
    this.noInternetTitle = 'No internet here',
    this.noInternetReason = 'Step outside or go near the road.',
    this.openInternetSettings = 'Open internet settings',
    this.mobileDataOffTitle = 'Mobile data is off',
    this.mobileDataOffReason = 'Turn it on to open this page.',
    this.mobileDataHint = 'Tap the button, then tap "Mobile data"',
    this.turnOnMobileData = 'Turn on mobile data',
    this.tileMobileData = 'Mobile data',
    this.tileWifi = 'Wi-Fi',
    this.phoneSettingsTitle = 'Fix {n} phone settings',
    this.phoneSettingsTitleOne = 'Fix {n} phone setting',
    this.phoneSettingsReason = 'Then your day can start.',
    this.stepsDone = '{done} of {total} done',
    this.cannotFindIt = 'Cannot find it? Get help',
    this.stepDeveloperOptions = 'Turn off Developer options',
    this.openDeveloperOptions = 'Open developer options',
    this.demoDeveloperOptions = 'Developer options',
    this.demoOnMakeOff = 'On. Make it off.',
    this.stepAutoTimeZone = 'Turn on automatic time zone',
    this.demoAutoTimeZone = 'Automatic time zone',
    this.stepAutoTime = 'Turn on automatic time',
    this.demoAutoTime = 'Automatic date & time',
    this.openDateSettings = 'Open date & time settings',
    this.demoOffMakeOn = 'Off. Make it on.',
    this.stepRooted = 'This phone is rooted. It cannot be fixed here.',
    this.stepEmulator = 'This is not a real phone. Use your work phone.',
    this.stepNotFromStore = 'Install the app from Play Store',
    this.installFromStore = 'Install from Play Store',
    this.storeLockedEntries =
        '{n} entries are still waiting. Get help before reinstalling.',
    this.storeLockedEntriesOne =
        '{n} entry is still waiting. Get help before reinstalling.',
    this.storeLockedWork =
        'Some of your work is still waiting. Get help before reinstalling.',
    this.locationFallbackTitle = 'Location is off',
    this.locationReason =
        'Your location helps your manager review your work accurately.',
    this.turnOnLocation = 'Turn on location',
    this.retry = 'Retry',
    this.locationTip1 =
        'Turn on **Location Services** in your device settings and set accuracy to **High/Precise**.',
    this.locationTip2 =
        'Go to **App Settings > Permissions** and allow **location access** for this app.',
    this.locationTip3 =
        'Test by opening **Google Maps** - if it shows your location, **restart this app**.',
    this.locationTip4 =
        'If issues persist, **restart your device** and try again.',
    this.helpTitle = 'Get help',
    this.tellThemThisNumber = 'Tell them this number',
    this.codeHint = 'They will see your problem. No screenshot needed.',
    this.callSupport = 'Call support',
    this.whatsAppSupport = 'WhatsApp support',
    this.callMyManager = 'Call my manager',
    this.speechLanguage = 'en',
  });

  final String getHelp;
  final String tryAgain;
  final String tryNow;
  final String goBack;
  final String loadAgain;
  final String listen;
  final String stopListening;
  final String keepTakingOrders;
  final String detailsForSupport;
  final String savedWorkSafe;
  final String canStillTakeOrders;
  final String reopensByItself;
  final String closeAndReopen;
  final String appDidNotOpenTitle;
  final String appDidNotOpenReason;
  final String doNotUninstallTitle;
  final String entriesStillOnPhone;
  final String entriesStillOnPhoneOne;
  final String someWorkStillOnPhone;
  final String signalHint;
  final String pageDidNotOpenTitle;
  final String pageDidNotOpenReason;
  final String noAccessTitle;
  final String noAccessReason;
  final String loginEndedTitle;
  final String loginEndedReason;
  final String useSameLogin;
  final String entriesSavedAfterLogin;
  final String entriesSavedAfterLoginOne;
  final String workSavedAfterLogin;
  final String doNotLoginAsOther;
  final String logInAs;
  final String logIn;
  final String systemDownTitle;
  final String systemDownReason;
  final String tryingAgainIn;
  final String chainPhone;
  final String chainInternet;
  final String chainServer;
  final String statusOk;
  final String statusNotWorking;
  final String statusNotFound;
  final String statusWaiting;
  final String noInternetTitle;
  final String noInternetReason;
  final String openInternetSettings;
  final String mobileDataOffTitle;
  final String mobileDataOffReason;
  final String mobileDataHint;
  final String turnOnMobileData;
  final String tileMobileData;
  final String tileWifi;
  final String phoneSettingsTitle;
  final String phoneSettingsTitleOne;
  final String phoneSettingsReason;
  final String stepsDone;
  final String cannotFindIt;
  final String stepDeveloperOptions;
  final String openDeveloperOptions;
  final String demoDeveloperOptions;
  final String demoOnMakeOff;
  final String stepAutoTimeZone;
  final String demoAutoTimeZone;
  final String stepAutoTime;
  final String demoAutoTime;
  final String openDateSettings;
  final String demoOffMakeOn;
  final String stepRooted;
  final String stepEmulator;
  final String stepNotFromStore;
  final String installFromStore;
  final String storeLockedEntries;
  final String storeLockedEntriesOne;
  final String storeLockedWork;
  final String locationFallbackTitle;
  final String locationReason;
  final String turnOnLocation;
  final String retry;
  final String locationTip1;
  final String locationTip2;
  final String locationTip3;
  final String locationTip4;
  final String helpTitle;
  final String tellThemThisNumber;
  final String codeHint;
  final String callSupport;
  final String whatsAppSupport;
  final String callMyManager;

  /// BCP-47 tag the Listen button speaks in.
  final String speechLanguage;

  /// [many], or [one] when [n] is 1, with `{n}` filled in.
  static String count(String many, String one, int n) =>
      (n == 1 ? one : many).replaceAll('{n}', '$n');
}
