# Error Screens v2 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace every kit-rendered error screen in GT with nine plain-language, theme-driven screens, plus the new Listen, support-code, unsent-work, auto-retry and mobile-data functions.

**Architecture:** The kit gets one frame (`FaErrorState`), a few building blocks, nine screens and one switch (`FaErrorView`). GT supplies its data and actions once through an inherited `FaErrorHost`. The legacy kit widgets keep their constructors and delegate to the new screens, so GT call sites don't change except at the mount points the spec names.

**Tech Stack:** Flutter 3.35.7 (`/Users/tusharf2k/StudioProjects/flutter/bin`, no fvm), Material 2 host theme, `app_settings` 6.1.1 (kit), `url_launcher`, `connectivity_plus` 6.x and `flutter_tts` (new) in GT, Kotlin `MethodChannel` (GT Android).

**Spec:** `docs/superpowers/specs/2026-12-17-error-screens-v2-design.md` (this repo). Reference frames: `docs/superpowers/specs/assets/2026-12-17-error-screens-v2-reference.jpg`.

**Repos:**
- Kit: `/Users/tusharf2k/StudioProjects/fa_flutter_ui_kit-error-redesign`, branch `feat/error-screen-redesign`. It holds uncommitted v1 work. `FaErrorState` and its test are reworked in place (never shipped). `assets/svg/error_location.svg` is kept and listed as unused.
- GT: a new worktree off `develop` (the main checkout sits on `feat/security-checks`, with uncommitted changes that are not this work).

## Global Constraints

- Kit code imports no GT code, BLoC, `locator` or `AppTexts`.
- The error screens set no `fontFamily`; text inherits the host theme (Poppins in GT). Sizes come from `FaErrorLook` (Task 1).
- Accent: `Theme.of(context).extension<FaColors>()?.brand ?? Theme.of(context).colorScheme.primary`.
- Filled button: `FaGradients.companyAction` when non-null, else the solid accent. Label and icon are white.
- Status colours come from `FaColors.status.of(FaTone.success | warning | danger)` (or `FaColors.fallback.status` when there is no extension). They are the same for every company.
- Header tone: `brand` (accent tint `FaColorRamp.fromSeed(accent).s50`) for 00, 01, 03, 03b and 04; `warning` (`status.of(FaTone.warning).tint`) for 05, 06, 07 and 08.
- Every public constructor and parameter of `StreamErrorWidget`, `DataStreamBuilder`, `AppErrorPage`, `UnknownErrorWidget`, `ServerErrorWidget`, `LocationErrorWidget`, `InternetNotAvailable`, `NoInternetWidget` and `UntrustedDeviceWidget` stays source-compatible. Unused parameters get `@Deprecated('Unused since error screens v2')`.
- Copy comes from `FaErrorStrings` (Task 2), with English defaults verbatim from Task 2. Placeholders are `{n}`, `{s}`, `{name}`, `{done}` and `{total}`, replaced with `replaceAll`. `**text**` marks bold inside step strings.
- GT strings: `kErr` + the `FaErrorStrings` field name with its first letter capitalised. Pattern: `String get kErrGetHelp => _tr("kErrGetHelp") ?? "Get help";`. Three fields reuse existing keys that are already translated in all 19 CSV columns: `tryAgain` → `kTryAgain`, `goBack` → `kGoBack`, `retry` → `kRetry`. Their English reads "Try Again" and "Go Back" (GT's existing casing).
- Fixed `Semantics(identifier:)` ids from `FaErrorIds` (Task 3).
- No commits or pushes without the user's OK. Each task ends at a green test run.
- After any `flutter test` or `pub get` in the kit, run `git checkout -- example/ && rm -rf test/design/failures`.
- To test GT against the local kit, add a temporary `pubspec_overrides.yaml` in GT. It copies GT's whole `dependency_overrides` block and adds `fa_flutter_ui_kit: path: <kit worktree>`. Back up `pubspec.lock` and restore it afterwards, then delete the overrides file.
- Known failing kit tests on `main`: `fa_scaffold_golden_test`, `image_file_utils_test`, 4 camera tests, flaky `data_stream_builder` "renders Retry button…". Nothing else may fail.
- GT mocks: run `dart run build_runner build --delete-conflicting-outputs` with no `--build-filter` (a filter deletes generated files outside it). Run it only in the GT worktree. Afterwards run `git checkout -- lib/config/env/env.g.dart`, since envied re-obfuscates that file on every run.

## Review Focus

1. **Long translated copy.** Tamil or Bengali strings at 1.5× text scale on a 360×640 screen: no overflow, the body scrolls, the buttons stay reachable. 1.5× is GT's cap (`app.dart` `_buildWidget` clamps the OS factor to 0.85–1.5), so it covers the spec's 1.3×. Test in Task 3.
2. **RTL (Arabic is one of GT's 17 locales).** The frame and the connection chain mirror, and the back arrow points the RTL way. No overflow. Test in Task 4.
3. **Connectivity flapping.** `onlineAgain` emits three times in 100 ms. The retry runs once, and doesn't run again while one is in flight. Test in Task 9.
4. **Screen leaves mid-countdown or mid-speech.** Timers are cancelled and speech stops. No `setState` after dispose, and `onRetry` is never called later. Tests in Tasks 5 and 3.
5. **Host callbacks that throw.** `unsentWork`, `isMobileDataOff` or `createSupportCode` throw. The screen still renders, with that part hidden. Tests in Tasks 6, 8 and 9.

## Execution order and sessions

| Phase | Tasks | Where | Depends on |
|---|---|---|---|
| 1 Kit foundation | 1–7 | one session, in order | – |
| 2 Screens (parallel) | 8 (00/01/03/04), 9 (05/06), 10 (07), 11 (08), 12 (03b) | one session each, all in the kit worktree itself (Tasks 1–7 are uncommitted, so a new worktree would not have them) | 1–7 |
| 3 Kit wiring | 13, 14 | one session | 8–12 |
| 4 GT services (parallel with phases 2–3) | 15, 16, 17, 18, 19 | one GT session | 2 (contract) |
| 5 GT wiring | 20, 21 | the GT session | 13, 15–19 |
| 6 Verify | 22 | the main session | all |

Each phase-2 session touches only its own `screens/<file>.dart` and test file. It commits nothing, switches no branch, and edits no file from Tasks 1–7. Two sessions' `flutter test` runs queue on Flutter's startup lock, which is expected.

---

## Part A: Kit

### Task 1: Theme plumbing (`companyAction`, `FaErrorLook`)

**Files:**
- Modify: `lib/src/design/tokens/fa_gradient_tokens.dart` (add field)
- Modify: `lib/src/design/theme/fa_theme.dart` (`extensions` passes it)
- Create: `lib/src/design/components/error/fa_error_look.dart`
- Modify: `test/design/test_helpers.dart` (add `gtLikeHost`, `loadPoppins`)
- Test: `test/design/error/fa_error_look_test.dart`

**Interfaces:**
- Produces:
  - `FaGradients.companyAction` (`LinearGradient?`), set by `FaGradients.fromSeed(seed, primaryAction:)` to `primaryAction`. It is null when `primaryAction` is null. `primaryAction` behaves exactly as today. `copyWith`, `lerp`, `==` and `hashCode` include the new field.
  - `enum FaErrorTone { brand, warning }`.
  - `class FaErrorLook` (immutable, built by `FaErrorLook.of(BuildContext)`), with fields:
    - `Color accent`, `Color brandTint`, `Color warningTint`, `Color warningSolid`;
    - `Color successTint`, `Color successSolid`, `Color dangerSolid`;
    - `Color surface`, `Color border`, `Color textPrimary`, `Color textSecondary`;
    - `Decoration filledFill` (gradient or solid accent, radius 12);
    - text styles with no `fontFamily`: `contextTitle` (12/w600), `contextSubtitle` (11/w400), `title` (22/w700, height 1.2), `reason` (14/w400), `body` (13/w400), `bodyStrong` (13/w600), `button` (15/w600), `link` (13/w600), `bigCode` (36/w700, letterSpacing 4).
  - `Color headerTint(FaErrorTone tone)`.
- Test helpers:
  - `Widget gtLikeHost(Widget child, {Color primary = const Color(0xFF072A72), LinearGradient? gradient, TextDirection direction = TextDirection.ltr, double textScale = 1})`. It uses `MyTheme(font: 'Poppins').lightTheme.copyWith(primaryColor: primary, colorScheme: …copyWith(primary: primary), extensions: FaTheme.extensions(seed: primary, primaryAction: gradient))`, then `Directionality` and `MediaQuery` text scaler.
  - `Future<void> loadPoppins()` loads `assets/fonts/poppins_{rg,bd}.ttf` as family `Poppins`.

- [x] **Step 1: Write the failing tests**

```dart
test('FaGradients.fromSeed: no primaryAction → companyAction null, primaryAction is the MT sweep', () {
  final g = FaGradients.fromSeed(const Color(0xFF072A72));

  expect(g.companyAction, isNull);
  expect(g.primaryAction.colors.length, 3);
});
test('FaGradients.fromSeed: company gradient → companyAction and primaryAction are it', () {
  const company = LinearGradient(colors: [Color(0xFFEE6C35), Color(0xFF072A72)]);

  final g = FaGradients.fromSeed(const Color(0xFF072A72), primaryAction: company);

  expect(g.companyAction, company);
  expect(g.primaryAction, company);
});
testWidgets('FaErrorLook: company gradient → filledFill is that gradient', ...);
// expect((look.filledFill as BoxDecoration).gradient, company)
testWidgets('FaErrorLook: no gradient → filledFill is solid accent', ...);
// expect((look.filledFill as BoxDecoration).color, const Color(0xFF072A72)); gradient isNull
testWidgets('FaErrorLook: host without FaTheme extensions → accent is colorScheme.primary', ...);
// MaterialApp(theme: ThemeData(colorScheme: ColorScheme.light(primary: Color(0xFFD84315)))) → look.accent == Color(0xFFD84315)
testWidgets('FaErrorLook: text styles carry no fontFamily', ...);
// for each style: expect(style.fontFamily, isNull)
```

- [x] **Step 2: Run them and see them fail**

Run: `flutter test test/design/error/fa_error_look_test.dart`
Expected: compile errors, because `companyAction` and `FaErrorLook` are undefined.

- [x] **Step 3: Implement the field, the `fa_theme.dart` pass-through and `FaErrorLook.of`**

`FaErrorLook.of` reads `Theme.of(context)`. It uses `extension<FaColors>()` and `extension<FaGradients>()` when present. Without them it uses `FaColors.fromSeed(colorScheme.primary)` and no `companyAction`.

- [x] **Step 4: Run the tests and confirm they pass, plus `flutter test test/design/fa_tokens_test.dart`**

Expected: all pass. The MT token tests are unchanged.

### Task 2: Host contract and strings

**Files:**
- Create: `lib/src/design/components/error/fa_error_host.dart`
- Create: `lib/src/design/components/error/fa_error_strings.dart`
- Modify: `lib/design.dart` (export both, plus `fa_error_look.dart`)
- Test: `test/design/error/fa_error_host_test.dart`

**Interfaces:**
- Produces:

```dart
class FaUnsentWork {
  const FaUnsentWork({this.entries = 0, this.otherWaiting = false});
  final int entries; final bool otherWaiting;
  bool get anything => entries > 0 || otherWaiting;
  static const none = FaUnsentWork();
}
abstract interface class FaSpeaker {
  Future<bool> canSpeak(String languageTag);
  Future<void> speak(String text, String languageTag);
  Future<void> stop();
}
class FaErrorReport {
  const FaErrorReport({required this.error, this.stackTrace, this.route, required this.time});
  final Object? error; final StackTrace? stackTrace; final String? route; final DateTime time;
}
class FaErrorHostData {
  const FaErrorHostData({
    this.strings = const FaErrorStrings(),
    this.userName, this.userId, this.appVersion, this.contextTitle, this.contextSubtitle,
    this.managerPhone, this.supportPhone, this.whatsAppSupportNumber,
    this.worksOffline = false,
    this.unsentWork, this.onlineAgain, this.isMobileDataOff,
    this.onCall, this.onWhatsApp, this.onLoginAgain, this.onOpenStore,
    this.speaker, this.createSupportCode,
  });
  // types: String? for the text fields; bool worksOffline;
  // Future<FaUnsentWork> Function()? unsentWork; Stream<void>? onlineAgain;
  // Future<bool> Function()? isMobileDataOff; void Function(String number)? onCall;
  // void Function(String number)? onWhatsApp; VoidCallback? onLoginAgain;
  // VoidCallback? onOpenStore; FaSpeaker? speaker;
  // Future<String?> Function(FaErrorReport report)? createSupportCode;
  FaErrorHostData copyWith({String? contextTitle, String? contextSubtitle, String? userName, String? userId, String? appVersion});
}
class FaErrorHost extends InheritedWidget {
  const FaErrorHost({required this.data, required super.child, super.key});
  final FaErrorHostData Function() data;   // called on every read, never cached
  static FaErrorHostData of(BuildContext context); // const FaErrorHostData() when absent.
  // Uses getInheritedWidgetOfExactType (no dependency), so screens can call it in initState.
  @override bool updateShouldNotify(FaErrorHost old) => old.data != data;
}
```

- Per-page context (spec §6): a page overrides the header context by wrapping its subtree in a second `FaErrorHost` whose `data` returns the parent's data `copyWith` a new `contextTitle` and `contextSubtitle`. No new API is needed, and no GT page uses this override this round.
- `FaErrorStrings`: a `const` class whose `String` fields all have the defaults below (constructor `{this.x = '…'}` for each), plus `String speechLanguage = 'en'`.

| Field | Default |
|---|---|
| getHelp | Get help |
| tryAgain | Try again |
| tryNow | Try now |
| goBack | Go back |
| loadAgain | Load again |
| listen | Listen |
| stopListening | Stop |
| keepTakingOrders | Keep taking orders |
| detailsForSupport | Details for support team |
| savedWorkSafe | Your saved entries are safe. |
| canStillTakeOrders | You can still take orders. They save on this phone. |
| reopensByItself | This page opens by itself when internet is back. |
| closeAndReopen | Close the app and open it again. |
| appDidNotOpenTitle | App did not open |
| appDidNotOpenReason | Today's shops and products did not load fully. |
| doNotUninstallTitle | Do not uninstall |
| entriesStillOnPhone | {n} entries are still on this phone. |
| someWorkStillOnPhone | Some of your work is still on this phone. |
| signalHint | Stand where the signal is good, then tap below. |
| pageDidNotOpenTitle | This page did not open |
| pageDidNotOpenReason | Try again. It mostly works. |
| noAccessTitle | You don't have access to this page |
| noAccessReason | Go back, or get help if you need this page. |
| loginEndedTitle | Please log in again |
| loginEndedReason | Your login has ended. This is normal. |
| useSameLogin | Use the same login |
| entriesSavedAfterLogin | {n} entries are saved. They go after you log in. |
| workSavedAfterLogin | Your work is saved. It goes after you log in. |
| doNotLoginAsOther | Do not log in as someone else on this phone. Your unsent entries will be deleted. |
| logInAs | Log in as {name} |
| systemDownTitle | Our system is down |
| systemDownReason | Your phone and internet are fine. |
| tryingAgainIn | Trying again in {s} seconds |
| chainPhone | Your phone |
| chainInternet | Internet |
| chainServer | FieldAssist |
| statusOk | OK |
| statusNotWorking | Not working |
| statusNotFound | Not found |
| statusWaiting | Waiting |
| noInternetTitle | No internet here |
| noInternetReason | Step outside or go near the road. |
| openInternetSettings | Open internet settings |
| mobileDataOffTitle | Mobile data is off |
| mobileDataOffReason | Turn it on to open this page. |
| mobileDataHint | Tap the button, then tap "Mobile data" |
| turnOnMobileData | Turn on mobile data |
| tileMobileData | Mobile data |
| tileWifi | Wi-Fi |
| phoneSettingsTitle | Fix {n} phone settings |
| phoneSettingsReason | Then your day can start. |
| stepsDone | {done} of {total} done |
| cannotFindIt | Cannot find it? Get help |
| stepDeveloperOptions | Turn off Developer options |
| openDeveloperOptions | Open developer options |
| demoDeveloperOptions | Developer options |
| demoOnMakeOff | On. Make it off. |
| stepAutoTimeZone | Turn on automatic time zone |
| demoAutoTimeZone | Automatic time zone |
| stepAutoTime | Turn on automatic time |
| demoAutoTime | Automatic date & time |
| openDateSettings | Open date & time settings |
| demoOffMakeOn | Off. Make it on. |
| stepRooted | This phone is rooted. It cannot be fixed here. |
| stepEmulator | This is not a real phone. Use your work phone. |
| stepNotFromStore | Install the app from Play Store |
| installFromStore | Install from Play Store |
| storeLockedEntries | {n} entries are still waiting. Get help before reinstalling. |
| storeLockedWork | Some of your work is still waiting. Get help before reinstalling. |
| locationFallbackTitle | Location is off |
| locationReason | Your location helps your manager review your work accurately. |
| turnOnLocation | Turn on location |
| retry | Retry |
| locationTip1 | Turn on \*\*Location Services\*\* in your device settings and set accuracy to \*\*High/Precise\*\*. |
| locationTip2 | Go to \*\*App Settings > Permissions\*\* and allow \*\*location access\*\* for this app. |
| locationTip3 | Test by opening \*\*Google Maps\*\* - if it shows your location, \*\*restart this app\*\*. |
| locationTip4 | If issues persist, \*\*restart your device\*\* and try again. |
| helpTitle | Get help |
| tellThemThisNumber | Tell them this number |
| codeHint | They will see your problem. No screenshot needed. |
| callSupport | Call support |
| whatsAppSupport | WhatsApp support |
| callMyManager | Call my manager |

- [x] **Step 1: Write the failing tests**

```dart
testWidgets('FaErrorHost.of: no host above → default data with English strings', (t) async {
  late FaErrorHostData d;
  await t.pumpWidget(Builder(builder: (c) { d = FaErrorHost.of(c); return const SizedBox(); }));
  expect(d.strings.getHelp, 'Get help');
  expect(d.unsentWork, isNull);
  expect(d.worksOffline, isFalse);
});
testWidgets('FaErrorHost.of: reads the data function on every call', (t) async {
  var name = 'Ravi';
  // host with data: () => FaErrorHostData(userName: name); read, then set name = 'Asha', read again
  // expect first read 'Ravi', second read 'Asha'
});
test('FaUnsentWork.anything: entries 0 and otherWaiting true → true', () {
  expect(const FaUnsentWork(otherWaiting: true).anything, isTrue);
});
```

- [x] **Step 2: Run `flutter test test/design/error/fa_error_host_test.dart`. Expected: compile errors.**
- [x] **Step 3: Implement both files and the exports.**
- [x] **Step 4: Run the tests. Expected: PASS.**

### Task 3: The frame (`FaErrorState` v2) and ids

**Files:**
- Rewrite: `lib/src/design/components/error/fa_error_state.dart` (v1 API replaced; it was never committed)
- Create: `lib/src/design/components/error/fa_error_ids.dart`
- Rewrite: `test/design/fa_error_state_test.dart` → move to `test/design/error/fa_error_state_test.dart`

**Interfaces:**
- Consumes: `FaErrorLook`, `FaErrorTone` (Task 1); `FaErrorHost`, `FaErrorStrings`, `FaSpeaker` (Task 2).
- Produces:

```dart
enum FaErrorPlacement { fullPage, embedded }
class FaErrorAction {
  const FaErrorAction(this.label, this.onTap, {this.icon, this.id});
  final String label; final FutureOr<void> Function() onTap; final IconData? icon; final String? id;
}
class FaErrorState extends StatefulWidget {
  const FaErrorState({
    required this.screenId, required this.tone, required this.title,
    this.reason, this.visual, this.notices = const [],
    this.primary, this.secondary, this.link,
    this.placement = FaErrorPlacement.embedded,
    this.contextTitle, this.contextSubtitle,
    this.speech = const [], super.key,
  });
  // String screenId; FaErrorTone tone; String title; String? reason (max 2 lines, ellipsis);
  // Widget? visual; List<Widget> notices; FaErrorAction? primary (filled), secondary (outlined), link (text + icon);
  // List<String> speech (what Listen reads, in order)
}
abstract final class FaErrorIds {
  static const back = 'fa_error__back', listen = 'fa_error__listen',
      primary = 'fa_error__primary', secondary = 'fa_error__secondary', link = 'fa_error__help',
      callSupport = 'fa_error__call_support', whatsAppSupport = 'fa_error__whatsapp_support',
      callManager = 'fa_error__call_manager', details = 'fa_error__details';
  static String screen(String name) => 'fa_error__${name}__screen';
}
```

- Layout rules from spec §5.2:
  - `fullPage`: the header shows a back arrow (only when `Navigator.canPop`, using `Icons.arrow_back` with `matchTextDirection: true`) and the context block, wrapped in a `Material` with `scaffoldBackgroundColor`. The context block shows `contextTitle`/`contextSubtitle` when they are passed, else the host's.
  - `embedded`: neither the back arrow nor the context block.
  - Bounded height: `CustomScrollView` + `SliverFillRemaining(hasScrollBody: false)`, with the actions pinned at the bottom.
  - Unbounded height or `maxHeight < 360`: a compact `Column(mainAxisSize: min)` with the title, reason and actions inline, and no visual.
  - Text column inset uses v1's `_textInset` math (max text width 300).
  - The Listen pill shows only when `host.speaker != null` and `canSpeak(strings.speechLanguage)` resolves to true. A tap toggles `speak(speech.join('. '), lang)` and `stop()`. `dispose` calls `stop()` when speaking.

- [x] **Step 1: Write the failing tests**

```dart
testWidgets('FaErrorState: embedded → no back arrow and no context block', ...);
// find.byIcon(Icons.arrow_back) findsNothing; find.text('Gandhi Nagar beat') findsNothing
testWidgets('FaErrorState: fullPage on a pushed route → back arrow and context shown', ...);
testWidgets('FaErrorState: unbounded height inside ListView → lays out without exceptions', ...);
// tester.takeException() isNull; visual findsNothing
testWidgets('FaErrorState: 360x640, textScale 1.5, triple-length strings → no overflow, primary reachable by scrolling', ...);
// Review Focus 1: tester.takeException() isNull; after ensureVisible(find.bySemanticsIdentifier(FaErrorIds.primary)) tap calls onTap once
testWidgets('FaErrorState: no speaker in host → no Listen pill', ...);
testWidgets('FaErrorState: speaker that canSpeak → tap speaks the joined speech once', ...);
// fake speaker records calls: expect(spoken, ['App did not open. Load again'])
testWidgets('FaErrorState: removed while speaking → stop called', ...);
// Review Focus 4
testWidgets('FaErrorState: filled button under company gradient → its DecoratedBox uses that gradient', ...);
testWidgets('FaErrorState: reason longer than two lines → maxLines 2 with ellipsis', ...);
```

- [x] **Step 2: Run `flutter test test/design/error/fa_error_state_test.dart`. Expected: FAIL.**
- [x] **Step 3: Implement `FaErrorState` and `FaErrorIds` with the buttons as private widgets in the same file (not `FaButton`, which forces Inter).**
- [x] **Step 4: Run the tests. Expected: PASS.**

### Task 4: Building blocks

**Files:**
- Create in `lib/src/design/components/error/blocks/`:
  - `fa_error_notice.dart`
  - `fa_connection_chain.dart`
  - `fa_step_list.dart`
  - `fa_settings_demo.dart`
  - `fa_page_loading_visual.dart`
  - `fa_account_card.dart`
- Test: `test/design/error/blocks_test.dart`

**Interfaces:**
- Consumes: `FaErrorLook`.
- Produces:
  - `enum FaNoticeKind { success, warning }`
  - `FaErrorNotice({required FaNoticeKind kind, required String text, String? title, IconData? icon})`
  - `enum FaNodeState { ok, failed, waiting }`
  - `FaConnectionChain({required List<FaChainNode> nodes})`, where `FaChainNode(label, stateLabel, FaNodeState state, IconData icon)`. Nodes are joined by a solid line after an `ok` node and a dotted line otherwise. Order follows `Directionality`.
  - `FaStep({required String text, bool done = false, Widget? demo, FaErrorAction? action})`. `text` may contain `**bold**`.
  - `FaStepList({required List<FaStep> steps, int? current})`: the `current` step is expanded with its `demo` in a bordered card; done steps show a tick.
  - `List<InlineSpan> faBoldSpans(String text, TextStyle normal, TextStyle bold)`: parses `**…**`. Unmatched markers are kept as literal text.
  - `FaToggleDemo({required String label, required String state, required bool on})`: a toggle row with a tapping-hand icon.
  - `FaQuickTilesDemo({required String mobileData, required String wifi})`.
  - `FaPageLoadingVisual()`.
  - `FaAccountCard({required String name, String? id})`: shows the initial of `name` in an accent circle.

- [x] **Step 1: Write the failing tests**

```dart
test('faBoldSpans: "Turn on **Location Services** now" → 3 spans, middle bold', ...);
test('faBoldSpans: "a **b" (unmatched) → one span "a **b"', ...);
testWidgets('FaConnectionChain: phone ok, internet failed, server waiting → labels and state labels in order', ...);
testWidgets('FaConnectionChain: RTL → first node is rightmost', ...);   // Review Focus 2
testWidgets('FaStepList: current 0 with demo → demo shown only for step 0; done step shows check icon', ...);
testWidgets('FaAccountCard: name "Ravi Kumar" → shows "R" and the name', ...);
```

- [x] **Step 2: Run `flutter test test/design/error/blocks_test.dart`. Expected: FAIL.**
- [x] **Step 3: Implement the six files (no image assets: icons and shapes only).**
- [x] **Step 4: Run the tests. Expected: PASS.**

### Task 5: Retry schedule and countdown

**Files:**
- Create: `lib/src/design/components/error/fa_retry_schedule.dart`
- Create: `lib/src/design/components/error/blocks/fa_retry_countdown.dart`
- Test: `test/design/error/fa_retry_schedule_test.dart`

**Interfaces:**
- Produces:
  - `class FaRetrySchedule { FaRetrySchedule({double Function()? nextDouble}); Duration? next(); }`
    - Base waits are 15 s, 30 s, 60 s, then 120 s repeating.
    - Each wait is multiplied by `0.8 + 0.4 * nextDouble()` (default `Random().nextDouble`).
    - `next()` returns null once the elapsed total plus the next wait would pass 600 s.
  - `FaRetryCountdown({required FutureOr<void> Function() onRetry, required String template, FaRetrySchedule? schedule})`
    - Shows `template.replaceAll('{s}', secondsLeft)` and ticks every second.
    - When it reaches 0, calls `onRetry` and starts the next wait.
    - When `next()` is null it shows nothing.
    - Cancels its timer in `dispose`.

- [x] **Step 1: Write the failing tests**

```dart
test('FaRetrySchedule: nextDouble 0.5 → 15,30,60,120,120,120,120 s then null', () {
  final s = FaRetrySchedule(nextDouble: () => 0.5);

  final waits = [for (Duration? d = s.next(); d != null; d = s.next()) d.inSeconds];

  expect(waits, [15, 30, 60, 120, 120, 120, 120]);
});
test('FaRetrySchedule: nextDouble 0.0 → first wait 12 s', ...);   // 15 × 0.8
test('FaRetrySchedule: nextDouble 1.0 → total of all waits ≤ 600 s', ...);
testWidgets('FaRetryCountdown: after 15 s → onRetry called once, text restarts at 30', ...);
testWidgets('FaRetryCountdown: removed at 10 s, pump 30 s → onRetry never called, no exception', ...); // Review Focus 4
```

- [x] **Step 2: Run `flutter test test/design/error/fa_retry_schedule_test.dart`. Expected: FAIL.**
- [x] **Step 3: Implement both.**
- [x] **Step 4: Run the tests. Expected: PASS.**

### Task 6: Get-help sheet

**Files:**
- Create: `lib/src/design/components/error/fa_help_sheet.dart`
- Test: `test/design/error/fa_help_sheet_test.dart`

**Interfaces:**
- Consumes: `FaErrorHost` (Task 2), `FaErrorIds` (Task 3), `FaBottomSheet` (existing).
- Produces:
  - `abstract final class FaHelpSheet { static Future<void> show(BuildContext context, {required FaErrorReport report, required Future<String?> code}); }`
  - The caller passes a memoised future, so reopening the sheet reuses the code.
  - `show` reads `FaErrorHost.of(context)` once, from the caller's context, and passes that data into the sheet. The sheet never looks the host up itself: a sheet route sits in the `Navigator`'s overlay, outside any host placed below the `Navigator` (a per-page override, or a host inside `home:`).
  - Code box: shown only when `code` resolves to a non-empty string, using the `bigCode` style.
  - Buttons:
    - Call support → `onCall(supportPhone)`, shown when both are non-null;
    - WhatsApp support → `onWhatsApp(whatsAppSupportNumber)`, likewise;
    - Call my manager → `onCall(managerPhone)`, likewise.
  - The details expander (`FaErrorIds.details`) lists `report.error.toString()`, `userName`, `userId`, `report.time` and `appVersion`.
- Also produces a helper used by screens: `Future<String?> faSupportCode(FaErrorHostData host, FaErrorReport report)`. It returns null when `createSupportCode` is null or throws.
- Screens build the report as `FaErrorReport(error: error, stackTrace: stackTrace, route: ModalRoute.of(context)?.settings.name, time: DateTime.now())`. The host's sink adds the user, company, version and device details (spec §7.2).

- [x] **Step 1: Write the failing tests**

```dart
testWidgets('FaHelpSheet: code resolves "4821" → shows 4821', ...);
testWidgets('FaHelpSheet: code null → no code box, Call support still shown', ...);
testWidgets('FaHelpSheet: no managerPhone → no Call my manager', ...);
testWidgets('FaHelpSheet: tap Call support → onCall("011-411-70666") once', ...);
testWidgets('FaHelpSheet: host wraps only the screen (inside home:) → sheet still shows Call support', ...);
test('faSupportCode: createSupportCode throws → null', ...);   // Review Focus 5
```

- [x] **Step 2: Run `flutter test test/design/error/fa_help_sheet_test.dart`. Expected: FAIL.**
- [x] **Step 3: Implement it.**
- [x] **Step 4: Run the tests. Expected: PASS.**

### Task 7: Error kinds and the message rule

**Files:**
- Create: `lib/src/design/components/error/fa_error_kind.dart`
- Test: `test/design/error/fa_error_kind_test.dart`

**Interfaces:**
- Consumes: `fa_flutter_api_client` error classes, `LocationException`.
- Produces:

```dart
enum FaErrorKind { appDidNotOpen, pageDidNotOpen, noAccess, loginEnded, systemDown, noInternet, phoneSettings, location }
FaErrorKind faErrorKindOf(Object? error, {bool appStart = false});
String? faRepFacingMessage(Object? error, {String? legacyMessage});
```

- `faErrorKindOf` (spec §3 and §5.4):
  - `appStart` true and the error is not a `LocationException`, `NoInternetError` or `UnstableInternetError` → `appDidNotOpen`;
  - `UnauthorizedError` → `noAccess`;
  - `ServerError` → `systemDown`;
  - `NoInternetError` or `UnstableInternetError` → `noInternet` (05 vs 06 is chosen at runtime in Task 9);
  - `LocationException` → `location`;
  - anything else (`ClientError`, `UnauthenticatedError`, `UnknownApiError`, `PreconditionFailedError`, `RequestCancelError`, `String`, null) → `pageDidNotOpen`. A 401 shows 01 only for the moment before GT's interceptor opens 03b.
- `faRepFacingMessage`:
  - a `String` error returns itself;
  - else `legacyMessage`;
  - else, for `ClientError` or `UnauthorizedError` whose `response?.data` is a `Map` holding a non-empty `String` under `'message'` or `'Message'`, that string;
  - else null.
  - The screen shows it in place of its reason (max 2 lines), with the full text in Details.
  - `'message'` / `'Message'` is the FA backend's field name as far as I know. Before relying on it, check one real 4xx body (for example a GT network log) and fix the key list if it differs.

- [x] **Step 1: Write the failing tests (one per row, in a `for` loop)**

```dart
for (final (name, error, appStart, kind) in [
  ('403', UnauthorizedError(requestOptions: RequestOptions()), false, FaErrorKind.noAccess),
  ('500', ServerError(requestOptions: RequestOptions()), false, FaErrorKind.systemDown),
  ('401', UnauthenticatedError(requestOptions: RequestOptions()), false, FaErrorKind.pageDidNotOpen),
  ('400', ClientError(requestOptions: RequestOptions()), false, FaErrorKind.pageDidNotOpen),
  ('no connection', NoInternetError(requestOptions: RequestOptions()), false, FaErrorKind.noInternet),
  ('connect timeout', UnstableInternetError(requestOptions: RequestOptions()), false, FaErrorKind.noInternet),
  ('string', 'No factory data', false, FaErrorKind.pageDidNotOpen),
  ('app start, string', 'boom', true, FaErrorKind.appDidNotOpen),
  ('app start, no internet', NoInternetError(requestOptions: RequestOptions()), true, FaErrorKind.noInternet),
  ('location', LocationException('off'), false, FaErrorKind.location),
]) {
  test('faErrorKindOf: $name → $kind', () => expect(faErrorKindOf(error, appStart: appStart), kind));
}
test('faRepFacingMessage: ClientError with {"message": "Beat locked"} body → "Beat locked"', ...);
test('faRepFacingMessage: ServerError with a message body → null', ...);
test('faRepFacingMessage: legacyMessage given, error is an exception → legacyMessage', ...);
```

Constructor shapes follow `fa_flutter_api_client` 0.x (`requestOptions:`, `response:`) and `LocationException`'s current constructor. Adjust the literal arguments, not the expectations.

- [x] **Step 2: Run `flutter test test/design/error/fa_error_kind_test.dart`. Expected: FAIL.**
- [x] **Step 3: Implement both functions.**
- [x] **Step 4: Run the tests. Expected: PASS.**

### Task 8: Screens 00, 01, 03, 04 (session A)

**Files:**
- Create in `lib/src/design/components/error/screens/`:
  - `fa_app_did_not_open_screen.dart`
  - `fa_page_did_not_open_screen.dart`
  - `fa_no_access_screen.dart`
  - `fa_system_down_screen.dart`
- Test: `test/design/error/screens_a_test.dart`

**Interfaces:**
- Consumes: Tasks 1–7.
- Produces four widgets sharing one constructor shape: `({required Object? error, StackTrace? stackTrace, VoidCallback? onRetry, VoidCallback? onBack, FaErrorPlacement placement = FaErrorPlacement.embedded, String? message, Key? key})`. `onBack` defaults to `Navigator.maybePop`.
- Shared behaviour (spec §5.2 action rules):
  - no `onRetry` → no retry action and no countdown;
  - the back action shows only when `Navigator.canPop`;
  - the "Get help" link opens `FaHelpSheet` with a code future memoised in `State`;
  - order wording, the saved-work notices and "Keep taking orders" (instead of "Go back") need `host.worksOffline`;
  - `speech` (Listen) = the title, the reason, then the text of each notice shown, in screen order;
  - a host callback that throws (`unsentWork`, `isMobileDataOff`) counts as "nothing"; catch it in the screen.
- **00**:
  - tone `brand`;
  - context: from the host (full page);
  - warning notice `doNotUninstallTitle` with `entriesStillOnPhone` (when `entries > 0`) or `someWorkStillOnPhone` (when only `otherWaiting`), using `Icons.phonelink_erase_rounded`. It is hidden when `unsentWork` is null, throws, or returns `none`.
  - hint `signalHint`;
  - primary `loadAgain` → `onRetry`. Without `onRetry`, show the `closeAndReopen` line instead.
- **01**: tone `brand`; visual `FaPageLoadingVisual`; success notice `savedWorkSafe`; primary `tryAgain`; secondary `goBack`.
- **03**: tone `brand`; title `noAccessTitle`; reason `message ?? noAccessReason`; primary `goBack`; no retry.
- **04**:
  - tone `brand`;
  - chain: phone ok, internet ok, server failed (`statusNotWorking`);
  - `FaRetryCountdown(template: tryingAgainIn)` when `onRetry` is set;
  - success notice `canStillTakeOrders`;
  - primary `keepTakingOrders` (or `goBack`) → `onBack`; secondary `tryNow` → `onRetry`.
  - `message` goes to Details only, never the reason line. Its only source is the legacy `ServerErrorWidget(message)`, which received a `toString()` dump.

- [x] **Step 1: Write the failing tests**

```dart
testWidgets('00: unsentWork entries 3 → shows "3 entries are still on this phone."', ...);
testWidgets('00: unsentWork otherWaiting only → shows "Some of your work is still on this phone."', ...);
testWidgets('00: unsentWork throws → no warning notice, no exception', ...);   // Review Focus 5
testWidgets('00: no onRetry → "Close the app and open it again." and no Load again', ...);
testWidgets('01: message "Beat locked" → reason text is "Beat locked"', ...);
testWidgets('01: worksOffline false → no "Your saved entries are safe."', ...);
testWidgets('03: tap Go back on a pushed route → route popped', ...);
testWidgets('04: onRetry set → countdown "Trying again in 15 seconds" shown; Try now calls onRetry once', ...);
testWidgets('04: worksOffline true → primary label "Keep taking orders"', ...);
```

- [x] **Step 2: Run `flutter test test/design/error/screens_a_test.dart`. Expected: FAIL.**
- [x] **Step 3: Implement the four screens.**
- [x] **Step 4: Run the tests. Expected: PASS.**

### Task 9: Screens 05 and 06 (session B)

**Files:**
- Create: `lib/src/design/components/error/screens/fa_no_internet_screen.dart`
- Test: `test/design/error/screens_b_test.dart`

**Interfaces:**
- Produces `FaNoInternetScreen` with the Task 8 constructor shape.
  - It resolves `host.isMobileDataOff?.call()`; errors count as false.
  - When true it shows 06; otherwise 05.
- **05**:
  - tone `warning`;
  - chain: phone ok, internet failed (`statusNotFound`), server waiting;
  - `reopensByItself`; success notice `canStillTakeOrders` (when `worksOffline`);
  - primary `keepTakingOrders` or `goBack` → `onBack`;
  - secondary `openInternetSettings` → `AppSettings.openAppSettingsPanel(AppSettingsPanelType.internetConnectivity)` on Android, `AppSettings.openAppSettings(type: AppSettingsType.wireless)` on iOS;
  - link `tryAgain` → `onRetry`.
- **06**:
  - tone `warning`;
  - `mobileDataHint`, then `FaQuickTilesDemo`, then `reopensByItself`;
  - primary `turnOnMobileData` → the internet panel; secondary `tryAgain`; link `getHelp`.
- Auto-reopen (both):
  - subscribe to `host.onlineAgain` when `onRetry` is set;
  - each event calls `onRetry`, except events within 3 s of the last call, which are dropped. The 3 s window is my call, not a business rule; `onRetry` is a `VoidCallback`, so the screen can't tell when a retry finishes;
  - cancel in `dispose`.

- [x] **Step 1: Write the failing tests**

```dart
testWidgets('FaNoInternetScreen: isMobileDataOff true → "Mobile data is off" title', ...);
testWidgets('FaNoInternetScreen: isMobileDataOff throws → "No internet here" title', ...);   // Review Focus 5
testWidgets('FaNoInternetScreen: onlineAgain emits 3 times in 100 ms → onRetry called once', ...);   // Review Focus 3
testWidgets('FaNoInternetScreen: no onRetry → no Try again and no subscription', ...);
```

- [x] **Step 2: Run `flutter test test/design/error/screens_b_test.dart`. Expected: FAIL.**
- [x] **Step 3: Implement it.**
- [x] **Step 4: Run the tests. Expected: PASS.**

### Task 10: Screen 07, phone settings (session C)

**Files:**
- Create: `lib/src/design/components/error/screens/fa_phone_settings_screen.dart`
- Test: `test/design/error/screens_c_test.dart`

**Interfaces:**
- Produces `FaPhoneSettingsScreen({required bool isDeveloperMode, required bool isAutoTimeZoneEnabled, required bool isAutoTimeEnabled, required bool isJailBroken, required bool isRealDevice, bool isInstalledFromStore = true, Key? key})` (`StatefulWidget`).
- Steps, in this order, include only the checks that were failing when first built:

| Check | Step text | Demo | Action |
|---|---|---|---|
| Developer mode | `stepDeveloperOptions` | `FaToggleDemo(label: demoDeveloperOptions, state: demoOnMakeOff, on: true)` | `openDeveloperOptions` → `AppSettings.openAppSettings(type: AppSettingsType.developer, asAnotherTask: true)` |
| Auto time zone off | `stepAutoTimeZone` | `FaToggleDemo(label: demoAutoTimeZone, state: demoOffMakeOn, on: false)` | `openDateSettings` → `AppSettingsType.date` |
| Auto time off | `stepAutoTime` | `FaToggleDemo(label: demoAutoTime, state: demoOffMakeOn, on: false)` | `openDateSettings` → `AppSettingsType.date` |
| Rooted | `stepRooted` | none | `getHelp` → help sheet |
| Emulator (`!isRealDevice`) | `stepEmulator` | none | `getHelp` → help sheet |
| Not from store | `stepNotFromStore` | none | `installFromStore` → `host.onOpenStore` once nothing is waiting; while `unsentWork().anything`, show `storeLockedEntries` or `storeLockedWork` with `getHelp` instead |

- "Done" means failing at first build and passing in the current widget flags (`didUpdateWidget`).
- Current step: the first one not done.
- Header: title `phoneSettingsTitle` with `{n}` set to the failing count at first build; context subtitle `stepsDone`.
- Primary: the current step's action. Link: `cannotFindIt` → help sheet.
- The screen is always `fullPage`, with no back arrow.

- [x] **Step 1: Write the failing tests**

```dart
testWidgets('07: developer mode + auto time off → title "Fix 2 phone settings", "0 of 2 done"', ...);
testWidgets('07: rebuilt with developer mode false → step 1 ticked, "1 of 2 done", primary is Open date & time settings', ...);
testWidgets('07: not from store, unsentWork entries 2 → "2 entries are still waiting. Get help before reinstalling." and no Install action', ...);
testWidgets('07: not from store, nothing waiting → Install from Play Store calls onOpenStore once', ...);
testWidgets('07: never shows the word "uninstall"', ...);   // find.textContaining('uninstall', findRichText: true) findsNothing
```

- [x] **Step 2: Run `flutter test test/design/error/screens_c_test.dart`. Expected: FAIL.**
- [x] **Step 3: Implement it.**
- [x] **Step 4: Run the tests. Expected: PASS.**

### Task 11: Screen 08, location (session D)

**Files:**
- Create: `lib/src/design/components/error/screens/fa_location_screen.dart`
- Test: `test/design/error/screens_d_test.dart`

**Interfaces:**
- Produces `FaLocationScreen` with the Task 8 constructor shape, plus `bool hasSettingButton = false`.
  - Tone `warning`.
  - Title, first non-empty of: `message` (the legacy `LocationErrorWidget(error:)` string); `(error as MyException?).message` (`LocationException` extends `MyException`, whose `message` is the text the kit's `location_info.dart` throws, e.g. "Oops! Location is turned off"); `locationFallbackTitle`. `FaErrorView` passes `message: null` for a `LocationException`, because `faRepFacingMessage` reads only Strings and 4xx bodies. Reason: `locationReason`.
  - Visual: `FaStepList` of `locationTip1`–`locationTip4` (none done; `current: null`).
  - Primary: `turnOnLocation` (only with `hasSettingButton`). It keeps today's behaviour: `isLocationServiceOn()` false → `Geolocator.openLocationSettings()`, else `openAppSettings()`, then `onRetry`. Copy it from the v1 `location_error.dart` `_openSettings`.
  - Secondary: `retry` → `onRetry`. Link: `getHelp`.
- The v1 test for "Turn on location" with `FakeGeolocatorPlatform` moves here unchanged, except for the widget under test.

- [x] **Step 1: Write the failing tests**

```dart
testWidgets('08: LOCATION_SERVICES_DISABLED → Turn on location opens location settings, then onRetry once', ...);
testWidgets('08: hasSettingButton false → no Turn on location', ...);
testWidgets('08: error LocationException("Please Allow Location Permission"), no message → that text is the title', ...);
testWidgets('08: tips render bold spans for "Location Services"', ...);
```

- [x] **Step 2: Run `flutter test test/design/error/screens_d_test.dart`. Expected: FAIL.**
- [x] **Step 3: Implement it.**
- [x] **Step 4: Run the tests. Expected: PASS.**

### Task 12: Screen 03b, login ended (with session A or alone)

**Files:**
- Create: `lib/src/design/components/error/screens/fa_login_ended_screen.dart`
- Test: `test/design/error/screens_e_test.dart`

**Interfaces:**
- Produces `FaLoginEndedScreen({Key? key})`, full page, tone `brand`:
  - context from the host. No literal app name: the white-label flavors use other names;
  - `useSameLogin` label above `FaAccountCard(name: userName, id: userId)`;
  - success notice `entriesSavedAfterLogin` or `workSavedAfterLogin` (from `unsentWork`; hidden when nothing is waiting);
  - warning notice `doNotLoginAsOther`;
  - primary `logInAs` with `{name}` = the first word of `userName` → `host.onLoginAgain`;
  - link `getHelp`.
  - Without `userName`, the primary reads `logInAs` with the name removed (`'Log in'`), and there is no account card.

- [x] **Step 1: Write the failing tests**

```dart
testWidgets('03b: userName "Ravi Kumar", entries 3 → "Log in as Ravi", "3 entries are saved. They go after you log in."', ...);
testWidgets('03b: tap Log in as Ravi → onLoginAgain once', ...);
testWidgets('03b: nothing waiting → no saved notice, warning still shown', ...);
```

- [x] **Step 2: Run `flutter test test/design/error/screens_e_test.dart`. Expected: FAIL.**
- [x] **Step 3: Implement it.**
- [x] **Step 4: Run the tests. Expected: PASS.**

### Task 13: The switch, and delegating the legacy widgets

**Files:**
- Create: `lib/src/design/components/error/fa_error_view.dart`
- Modify: `lib/src/modules/common/data_stream_builder/stream_error_widget.dart`
- Modify: `lib/src/app/app_error_page.dart` (new `bool isAppStart = false`)
- Modify: `lib/src/widgets/common/error/unknown_error.dart`, `server_error.dart`, `location_error.dart`
- Modify: `lib/src/widgets/common/internet_not_available.dart`, `no_internet_widget.dart`
- Modify: `lib/src/app/untrusted_device_widget.dart`
- Modify: `lib/design.dart` (export screens, `FaErrorView`, blocks)
- Test: `test/design/error/legacy_api_test.dart`; update existing tests under `test/widgets/common/error/` and `test/data_stream_builder_test.dart`

**Interfaces:**
- Produces:

```dart
class FaErrorView extends StatelessWidget {
  const FaErrorView({required this.error, this.stackTrace, this.onRetry, this.onBack,
    this.appStart = false, this.placement = FaErrorPlacement.embedded, this.legacyMessage, super.key});
}
```

  `build` switches on `faErrorKindOf(error, appStart:)` to the screens from Tasks 8, 9 and 11, passing `error`, `stackTrace`, `onRetry`, `onBack`, `placement` and `message: faRepFacingMessage(error, legacyMessage:)`. `phoneSettings` and `loginEnded` never come from the switch; their callers build them directly.
- Delegation (legacy constructors unchanged; unused params deprecated):

| Legacy widget | New target |
|---|---|
| `StreamErrorWidget(e, onTap, {userName, userErpId, currentTime, currentAppVersion})` | `FaErrorView(error: e, onRetry: onTap)`, wrapped in an `FaErrorHost` whose data is the parent's `copyWith(userName: parent.userName ?? userName, …)`. Those params now feed Details when the app supplies no host, replacing today's green debug text. |
| `AppErrorPage(e, {onRetryTap, hasSettingButton, isAppStart})` | Its own `MaterialApp(theme: Theme.of(context), builder: (_, child) => Directionality(textDirection: <outer direction>, child: child!))` around `FaErrorView(error: e, onRetry: onRetryTap, appStart: isAppStart, placement: fullPage)`. Read the outer direction with `Directionality.maybeOf(context) ?? TextDirection.ltr` before building; without the `builder` the nested app's English locale turns Arabic splash errors LTR. A `LocationException` → `FaLocationScreen(hasSettingButton: hasSettingButton, …)`. |
| `UnknownErrorWidget(onTap, {message, pop, …})` | `FaPageDidNotOpenScreen(error: null, onRetry: onTap, message: message)`. `pop` false hides Go back. Today `pop` true shows "GO BACK" (`Navigator.pop`) even when nothing can pop; now it also needs `canPop`. Deprecated: `errorImage`, `errorTitle`, `errorSubtitle`, `showErrorImage`, `showErrorTitle`, `showErrorSubtitle`, `padding`, `errorTitleStyle`, `errorSubtitleStyle`, `messageStyle`. |
| `ServerErrorWidget(message, onTap)` | `FaSystemDownScreen(error: null, message: message, onRetry: onTap)` |
| `LocationErrorWidget({error, onRefreshTap, hasSettingButton, pop})` | `FaLocationScreen(error: null, message: error, onRetry: onRefreshTap, hasSettingButton: hasSettingButton)`. `pop` is unused today (declared, never read), so it is deprecated. |
| `InternetNotAvailable(onTap)` | `FaNoInternetScreen(error: null, onRetry: onTap)` |
| `NoInternetWidget({onRetry})` | `FaNoInternetScreen(error: null, onRetry: onRetry, placement: fullPage)` |
| `UntrustedDeviceWidget(…)` | `FaPhoneSettingsScreen(…)` |

- Every target that sits in a `Column` or `Flex` today is wrapped in `Flexible` where it was before (v1 sessions' finding). The unbounded case is covered by the compact layout.
- During Task 3 the v1 `FaErrorState` moved verbatim to `lib/src/design/components/error/fa_error_state_v1.dart` (not exported), with its test at `test/design/fa_error_state_v1_test.dart`, so the uncommitted v1 `location_error.dart` kept compiling. Once `location_error.dart` delegates to `FaLocationScreen` here, both files are unused: list them in the Task 22 report with evidence, don't delete them.

- [x] **Step 1: Write the failing compile test**

```dart
// legacy_api_test.dart: one testWidgets per widget, built with today's parameters, e.g.
UnknownErrorWidget(() {}, message: 'x', pop: false, errorImage: 'a.png', errorTitle: 't',
  showErrorImage: false, errorTitleStyle: const TextStyle(), padding: EdgeInsets.zero);
AppErrorPage('x', onRetryTap: () {}, hasSettingButton: true);
UntrustedDeviceWidget(isDeveloperMode: true, isAutoTimeZoneEnabled: true, isAutoTimeEnabled: true,
  isJailBroken: false, isRealDevice: true, isInstalledFromStore: true);
// expect each pumps with tester.takeException() isNull
testWidgets('StreamErrorWidget: ServerError → "Our system is down"', ...);
testWidgets('AppErrorPage: isAppStart, String error → "App did not open"', ...);
testWidgets('AppErrorPage: default, String error → "This page did not open"', ...);
testWidgets('AppErrorPage: under an RTL Directionality → screen is RTL', ...);
```

- [x] **Step 2: Run `flutter test test/design/error/legacy_api_test.dart`. Expected: FAIL.**
- [x] **Step 3: Implement the delegation.**
- [x] **Step 4: Run `flutter test` (whole kit). Expected: only the known failures (Global Constraints).**
- [x] **Step 5: Run `flutter analyze`. Expected: no issues in `lib/` (deprecation infos inside the kit's own legacy files are suppressed with `// ignore: deprecated_member_use_from_same_package` at the delegation lines only).**

### Task 14: Goldens under three themes

**Files:**
- Create: `test/design/error/error_screens_golden_test.dart`, `test/design/error/goldens/*.png`

**Interfaces:**
- Consumes: `gtLikeHost`, `loadPoppins` (Task 1); all screens.

- [x] **Step 1: Write golden tests for the 9 screens × 3 themes (393×851)**
  - Themes:
    - `noConfig`: primary `0xFF072A72`, no gradient;
    - `coloursNoGradient`: primary `0xFFD84315`, gradient `[0xFFEE6C35 → 0xFFD84315]` (what GT's `getDefaultGradient` produces);
    - `withGradient`: primary `0xFF00796B`, gradient `[0xFF004D40, 0xFF26A69A, 0xFF80CBC4]`.
  - The host data has a fake speaker, entries 3, a manager and a support phone.
  - Plus 360×640 at 1.5× scale (GT's cap) for 00, 04 and 07, and RTL for 05.
- [x] **Step 2: Run `flutter test --update-goldens test/design/error/error_screens_golden_test.dart`, then open every PNG.** Check:
  - no navy or pink in the orange and teal sets;
  - Poppins glyphs are used;
  - the buttons are pinned.
- [x] **Step 3: Run `flutter test test/design/error/error_screens_golden_test.dart`. Expected: PASS.**

---

## Part B: GT (worktree off `develop`)

### Task 15: GT strings

**Files:**
- Modify: `lib/config/texts.dart` (one getter per `FaErrorStrings` field, named per Global Constraints, with the Task 2 default as the fallback; the three reused keys get no new getter; plus `kErrDayNotStarted` → "Day not started yet")
- Create: `lib/modules/common/error_screens/fa_error_strings_gt.dart`
- Create: `docs/error-screens-v2-new-keys.csv` (header `Key,en`, one row per new key with its English text, for whoever maintains the remote translation CSV)
- Test: `test/modules/common/error_screens/fa_error_strings_gt_test.dart`

**Interfaces:**
- Produces `FaErrorStrings buildFaErrorStrings()`. It maps every field to its `AppTexts().kErr…` getter (or the reused key). `speechLanguage` = `locator<LocalizationNotifier>().currentLocale?.languageCode` when `AppTexts().hasErrorTranslations` (a new getter: `_tr("kErrPageDidNotOpenTitle") != null`), else `'en'`.
- Translations: `AppTexts` reads the CSV that `LocalizationBloc.fetchLocalizationFile()` downloads, falling back to `assets/translations/*-fallback.csv`. The new keys exist in neither, so every new string shows English until the remote CSV gets them. The fallback CSVs are not edited: an empty cell already falls back to the getter's English.

- [ ] **Step 1: Write the failing test:** `'buildFaErrorStrings: no CSV loaded → every field equals FaErrorStrings() default, speechLanguage en'`. Compare field by field through a list of `(name, gt, kit)` tuples. The three reused keys are compared with GT's casing ("Try Again", "Go Back", "Retry").
- [ ] **Step 2: Run `flutter test test/modules/common/error_screens/fa_error_strings_gt_test.dart`. Expected: FAIL.**
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run it. Expected: PASS.**

### Task 16: Mobile-data check (Android)

**Files:**
- Modify: `android/app/src/main/kotlin/com/fieldassist/flutter/gt/fa_flutter_gt/MainActivity.kt`
- Create: `lib/modules/common/error_screens/mobile_data_check.dart`
- Test: `test/modules/common/error_screens/mobile_data_check_test.dart`

**Interfaces:**
- Produces:
  - `MethodChannel('com.fieldassist.gt/mobile_data')`, method `isMobileDataOff` → `Boolean`. It returns true only when the active network is not Wi-Fi (`ConnectivityManager.getNetworkCapabilities(activeNetwork)?.hasTransport(TRANSPORT_WIFI) != true`) and `Settings.Global.getInt(contentResolver, "mobile_data", 1) == 0`. No new permission.
  - Dart: `Future<bool> isMobileDataOff()` returns false on iOS, on a `PlatformException` and on a missing plugin.

- [ ] **Step 1: Write the failing tests** using `TestDefaultBinaryMessengerBinding` mock handlers:
  - `'isMobileDataOff: channel returns true → true'`;
  - `'isMobileDataOff: channel throws PlatformException → false'`.
- [ ] **Step 2: Run `flutter test test/modules/common/error_screens/mobile_data_check_test.dart`. Expected: FAIL.**
- [ ] **Step 3: Implement the Kotlin handler (in `configureFlutterEngine`) and the Dart wrapper.**
- [ ] **Step 4: Run the tests. Expected: PASS.** The device check is in Task 22.

### Task 17: Listen (text to speech)

**Files:**
- Modify: `pubspec.yaml` (`flutter pub add flutter_tts`; record the resolved version)
- Create: `lib/modules/common/error_screens/tts_speaker.dart`
- Test: `test/modules/common/error_screens/tts_speaker_test.dart`

**Interfaces:**
- Produces `class TtsSpeaker implements FaSpeaker { TtsSpeaker({FlutterTts? tts}); }`.
  - `canSpeak(tag)` → `await tts.isLanguageAvailable(tag) == true`; false on any error.
  - `speak` sets the language, then speaks. `stop` calls `tts.stop()`.

- [ ] **Step 1: Write the failing tests** with a Mockito `@GenerateNiceMocks([MockSpec<FlutterTts>()])`:
  - `'TtsSpeaker.canSpeak: isLanguageAvailable throws → false'`;
  - `'TtsSpeaker.speak: hi → setLanguage("hi") then speak(text)'` (use `verifyInOrder`).
- [ ] **Step 2: Generate mocks (Global Constraints: no filter, then restore `env.g.dart`), then run the test. Expected: FAIL.**
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run it. Expected: PASS.**

### Task 18: Unsent work and host data

**Files:**
- Modify: `lib/modules/common/services/pending_image_store.dart` (add `Future<bool> hasAny()`: the directory exists and has at least one file)
- Modify: `features/iris/lib/src/image_recognition/api/iris_sync.dart` and `iris_sync_impl.dart` (add `Future<bool> hasUnsyncedIrImages()`; the impl returns `IrSyncService.hasUnsyncedIrImages()`, which the package barrel `fa_flutter_iris.dart` does not export. The two test doubles extend `Fake`, so they need no change.)
- Create: `lib/modules/common/error_screens/unsent_work.dart`
- Create: `lib/modules/common/error_screens/fa_error_host_gt.dart`
- Modify: `lib/app/app.dart` (`_buildWidget`: wrap the returned tree in `FaErrorHost(data: buildFaErrorHostData, child: …)`)
- Test: `test/modules/common/error_screens/unsent_work_test.dart`

**Interfaces:**
- Consumes: Tasks 15–17.
- Produces:
  - `Future<FaUnsentWork> readUnsentWork({required EventSyncService events, required PendingImageStore images, required SelfieRepository selfies, required IrisSync iris, required DayStartDao dayStart, required int? dayStartedAt})`.
    - `entries` = `events.getUnSyncedEventsCount()`.
    - `otherWaiting` = `images.hasAny() || selfies.pendingSelfies.isNotEmpty || iris.hasUnsyncedIrImages() || locationWaiting`.
    - `locationWaiting` = `dayStartedAt != null && locationDumpsForCurrentSession(await dayStart.getLocationData(), sessionStartedAtMillis: dayStartedAt).isNotEmpty`. `DayStartDao.getLocationData()` holds the points `LocationSyncService` could not post; `locationDumpsForCurrentSession` (`lib/services/location_sync_service.dart`) is the same filter the sync uses, with the same `sessionRepository.dayStartedAt` that `ApplicationBloc` passes. Points from earlier days stay in that store and are never posted, so they don't count; with no day started, no points count. Otherwise a stale store would keep 07's Play Store step locked forever.
    - Each source that throws counts as not waiting, and the error is logged with `logger.e`.
  - `FaErrorHostData buildFaErrorHostData()` reads everything on each call:
    - `strings`: `buildFaErrorStrings()`.
    - From `UserRepository`: `userName`, `userId` = `userErpId`, `managerPhone` = `userManagerNumber`.
    - `supportPhone`: `CompanyConfigProvider.supportPhone ?? '011-411-70666'` (the default `customer_support_page.dart` uses).
    - `appVersion`: `locator<PackageInformation>().version` (fa_flutter_core, already registered in the injector; no new dependency).
    - `contextTitle`: `'${locator<ApplicationBloc>().getGreetText()}, $userName'` (`getGreetText` is an instance method). `contextSubtitle`: `SessionRepository.dayStartedAt == null ? kErrDayNotStarted : null`.
    - `worksOffline`: true. `whatsAppSupportNumber`: null (none in config).
    - `unsentWork`: `readUnsentWork` with `locator` instances.
    - `onlineAgain`: `Connectivity().onConnectivityChanged.where((r) => !r.contains(ConnectivityResult.none)).map((_) {})`.
    - `isMobileDataOff`: Task 16.
    - `onCall`: `launchUrl(Uri(scheme: 'tel', path: n))`. `onWhatsApp`: `launchUrl(Uri.parse('https://wa.me/${digitsOnly(n)}'), mode: LaunchMode.externalApplication)`.
    - `onLoginAgain`: `appRouter.pushAndPopUntil(LoginPageRoute(), predicate: (_) => false)`, the same routing as today's "Proceed". The login page resumes the last method itself; Task 19 adds `loginResumeRequested = true` before the routing call.
    - `onOpenStore`: `launchUrl(Uri.parse('https://play.google.com/store/apps/details?id=${locator<PackageInformation>().packageName}'), mode: externalApplication)`.
    - `speaker`: one top-level `final _speaker = TtsSpeaker();`, not a new one per call, since this function runs on every read. `createSupportCode`: null (storage deferred, spec §7.2).
    - Every `locator` read is guarded with `isRegistered`; a missing one leaves that field null.

- [ ] **Step 1: Write the failing tests** (Mockito mocks for `EventSyncService`, `PendingImageStore`, `SelfieRepository`, `IrisSync`, `DayStartDao`):
  - `'readUnsentWork: 3 events, nothing else → entries 3, otherWaiting false'`;
  - `'readUnsentWork: 0 events, pending selfie → anything true'`;
  - `'readUnsentWork: events throws → entries 0, others still read'`;
  - `'readUnsentWork: location point after dayStartedAt → otherWaiting true'`;
  - `'readUnsentWork: only a location point from before dayStartedAt → otherWaiting false'`;
  - `'readUnsentWork: location points, dayStartedAt null → otherWaiting false'`.
- [ ] **Step 2: Run `flutter test test/modules/common/error_screens/unsent_work_test.dart`. Expected: FAIL.**
- [ ] **Step 3: Implement the three files and the `app.dart` wrap.**
- [ ] **Step 4: Run the test and `flutter analyze lib/modules/common/error_screens lib/app`. Expected: PASS, no issues.**

### Task 19: Log in again as the same person (spec §7.4)

**Files:**
- Create: `lib/modules/login/models/last_login_method.dart`
- Modify: `lib/modules/login/repo/login_repository.dart`, `login_repository_impl.dart`
- Modify: `lib/modules/login/bloc/bloc.dart` (`verifyActivationCode` at :180, `verifyUserIdAndPassword` at :406, `loginByGoogle` at :483, `loginByMicrosoft` at :498)
- Modify: `lib/modules/login/widgets/tab_view/login_tab_view.dart` (initial `selectedTab`)
- Modify: `lib/modules/login/widgets/tab_view/default_tab_view.dart` (tab chips compare list index, see below)
- Modify: `lib/modules/login/widgets/phone_number_login_page.dart`, `email_id_login_page.dart`, `user_pass_login_page.dart` (prefill; the phone page also passes `method`)
- Modify: `lib/modules/login/page/base_login_page.dart:250-300` (the Google and Microsoft `onTap` closures become two state methods)
- Modify: `lib/modules/common/error_screens/fa_error_host_gt.dart` (`onLoginAgain` sets the resume flag)
- Test: `test/modules/login/bloc/login_bloc_test.dart` (existing file and mocks)

**Interfaces:**
- Produces:
  - `enum LastLoginMethod { email, phone, userIdPassword, activationCode, google, microsoft }`.
  - `LoginRepository`:
    - `LastLoginMethod? get lastLoginMethod`;
    - `void setLastLoginMethod(LastLoginMethod method)` (pref `GT_LAST_LOGIN_METHOD`, stored by `name`; an unknown name reads as null);
    - `({String value, LoginSelectorType type})? get lastLoginIdentifier`, which reads the two prefs `setLastLoginIdentifier` already writes.
  - `verifyActivationCode` gains `{LastLoginMethod? method = LastLoginMethod.activationCode}`; `null` records nothing. The email page passes `email`. The phone page passes `phone`, or `null` when `isForReverification`: its `_verifyCode` also runs the two-step check after a user ID + password login, which must not overwrite `userIdPassword`. `activation_code_login_page.dart` keeps the default.
  - On a successful `Result`, each of the four entry points calls `setLastLoginMethod` (when `method` is non-null). `verifyLoginViaToken` (deep link) records nothing.
  - `LoginBloc`:
    - `LastLoginMethod? get resumeMethod => sessionRepository.isSessionExpired ? loginRepository.lastLoginMethod : null`;
    - `String? get resumeIdentifier`: `lastLoginIdentifier?.value` when `resumeMethod` is `email`, `phone` or `userIdPassword`, else null. For phone this is the number without the dial code (`getActivationCodeFromPhone(phone)` saves it); the country picker keeps its default.
  - `bool loginResumeRequested = false;`, a top-level variable in `last_login_method.dart`. `onLoginAgain` (Task 18) sets it to true before routing; the login page reads it once and clears it.
- Login page behaviour while `resumeMethod != null` (only after a login expiry: the flag is cleared by a successful login or a kept-session wipe):
  - `email`, `phone`, `userIdPassword`: `LoginTabViewState.initState` sets `selectedTab = loginTabTypes.indexOf(<LoginWidgetType.email | phoneNumber | userIdAndPassword>)` when it is ≥ 0, before it creates `pageController`. The `PageView` is indexed by list position, not by `LoginWidgetType.pageIndex`. The matching page fills its text controller with `resumeIdentifier` in `initState`.
  - `activationCode`: there is no such tab (`loginTabTypes` never contains it). The page shows the code view by `bloc.loginViewSubject.add(LoginWidgetType.activationCode)`, as the bottom toggle does today. A code is single-use, so nothing is filled.
  - `google` / `microsoft`: only when `loginResumeRequested` is true, call the same state method the button uses, once, in a post-frame callback. A login page reached any other way (for example a cold start after the expiry) shows the buttons as today, so someone else on the phone is not met by an account picker.
- Pre-existing bug this depends on: `DefaultLoginTabView`'s chips set and compare `selectedTab` with `tab.pageIndex` (the enum number: phone 1, user ID 2), while `PageView.onPageChanged` stores the list index. On India's `[phoneNumber, userIdAndPassword]` list no chip is highlighted at first, and a swipe highlights the wrong one. A resumed User Id tab would show the Phone chip. Change its three `tab.pageIndex` uses to `loginTabTypes.indexOf(tab)`, as `GulfLoginTabView` already does with `asMap()`. `_pageController` in that class is created but never used: leave it, and list it as unused in the Task 22 report.

- [ ] **Step 1: Write the failing tests**

```dart
test('resumeMethod: session expired, last method google → google', ...);
test('resumeMethod: session not expired → null', ...);
test('resumeIdentifier: expired, last method activationCode → null', ...);
test('verifyUserIdAndPassword: success → setLastLoginMethod(userIdPassword) once', ...);
test('verifyActivationCode: method phone, success → setLastLoginMethod(phone) once', ...);
test('verifyActivationCode: failure → setLastLoginMethod never called', ...);
test('verifyActivationCode: method null (reverification) → setLastLoginMethod never called', ...);
testWidgets('DefaultLoginTabView: India list, resume userIdPassword → User Id page shown and User Id chip highlighted', ...);
```

- [ ] **Step 2: Generate mocks (Global Constraints), then run `flutter test test/modules/login/bloc/login_bloc_test.dart`. Expected: the new tests FAIL.**
- [ ] **Step 3: Implement the repo, bloc and page changes.**
- [ ] **Step 4: Run the test file and `flutter analyze lib/modules/login`. Expected: PASS, no issues.** The device check is in Task 22. One limit to name to the user: an account whose last login predates this change has no stored method, so the page opens on its default tab.

The `DefaultLoginTabView` widget test goes in `test/modules/login/widgets/tab_view/default_tab_view_test.dart`, with a Mockito `LoginBloc` mock returning `loginTabTypes` `[phoneNumber, userIdAndPassword]` and `resumeMethod` `userIdPassword`.

### Task 20: Mount points outside the app

**Files:**
- Modify: `lib/app/lifecycle_helper.dart` (the `UntrustedDeviceWidget(...)` branch in `build`)
- Modify: `lib/app/main_common.dart:126` (`runApp(AppErrorPage(e))`)
- Modify: `lib/modules/splash/splash_page.dart:103` (add `isAppStart: true`)

**Interfaces:**
- Consumes: `buildFaErrorHostData` (Task 18), `AppErrorPage.isAppStart` (Task 13).
- Untrusted screen: `FaErrorHost(data: buildFaErrorHostData, child: MaterialApp(debugShowCheckedModeBanner: false, theme: locator<AppThemeConfigProvider>().currentTheme, home: UntrustedDeviceWidget(...same args...)))`, replacing the bare `Directionality`. The host goes above the `MaterialApp` so the help sheet's route can reach it too (Task 6 also reads it from the caller). When `LifeCycleHelper` rebuilds with fresh flags, the new `home` reaches the screen through `NavigatorState.didUpdateWidget` → `changedExternalState`, and the screen's state (the first failing set) is kept.
- Start-up failure:

```dart
runApp(Theme(
  data: MyTheme(font: Fonts.poppinFont).lightTheme.copyWith(
    extensions: FaTheme.extensions(seed: AppColors.kPrimaryColor)),
  child: FaErrorHost(data: () => const FaErrorHostData(), child: AppErrorPage(e, isAppStart: true))))
```

  No `locator`, no `AppTexts`: setup may have failed.
- Spec §6, answered from the code: on a cold start the untrusted screen is English. `AppTexts` reads `CsvLocalizations.instance`, which the localization delegate inside `MyApp` fills, and `LifeCycleHelper` builds above `MyApp`. After `MyApp` has loaded once in that process, the instance stays filled, so re-checks on resume are translated. Task 22 reports this.
- Pre-existing, not changed here: after `runApp(AppErrorPage(e))` in the start-up `catch`, `main_common.dart` goes on to `runApp(LifeCycleHelper(...))`, which replaces the error page at once (or fails in the zone). So the start-up 00 is rarely seen. Task 22 reports this.

- [ ] **Step 1: Build the slmg flavor with the kit override (Global Constraints):** `flutter build apk --profile --flavor slmg -t lib/main_slmg.dart --target-platform android-arm64`. Expected: the build succeeds.
- [ ] **Step 2: Run `flutter analyze lib/app lib/modules/splash`. Expected: no issues.**

### Task 21: GT-owned error spots

**Files:**
- Modify: `lib/modules/common/unauthorized_page.dart` (body → `FaLoginEndedScreen()`; drop the local `_logout`, which moves into the host's `onLoginAgain` with identical routing)
- Modify: `lib/modules/base/flow_v2/flow_base_page.dart:99-185` (`buildErrorWidget` → `FaErrorView(error: error, stackTrace: stackTrace, onRetry: _retryPrepare, onBack: () => context.router.maybePop(), placement: FaErrorPlacement.fullPage)` inside the existing `Scaffold` + `SafeArea`)
- Modify: `lib/modules/common/widgets/no_internet_error_widget.dart` (body → `FaNoInternetScreen(error: null)`, compact, no actions)
- Test: `test/modules/base/flow_v2/flow_base_page_prepare_test.dart` (existing; its `_TestFlowPage` / `_TestFlowManager` harness drives `onPrepare`, so make `onPrepare` throw a `ServerError` once)

- [ ] **Step 1: Write the failing test:** `'BaseFlowPage.buildErrorWidget: ServerError → "Our system is down" and Try now calls prepare again'`.
- [ ] **Step 2: Run it. Expected: FAIL.**
- [ ] **Step 3: Implement the three edits.** The MT hosts' `Semantics(identifier: MtVisitFlowSemantics.visitFlowError …)` wrappers stay as they are.
- [ ] **Step 4: Run it, plus `flutter analyze lib/modules/common lib/modules/base`. Expected: PASS, no issues.**

### Task 22: Device verification and report

- [x] **Step 1: Rebuild a gallery harness** (scratchpad). It renders each kit screen inside GT's real theme for the three theme cases from Task 14, plus 07 mounted the Task 20 way. Install it on the Probe_API_36 emulator (uninstall the old gallery app first).
- [x] **Step 2: Screencap every screen,** plus 06 with mobile data really off: `adb shell svc data disable; adb shell svc wifi disable`. Restore both afterwards.
- [x] **Step 2b: Check "Log in as <name>" in the GT slmg build.** Log in with user ID + password, force a 401 (the debug build's session-expiry path), tap the button, and confirm the login page opens on the User Id tab with the ID filled in. *(Done 2026-12-18 on the GT prod-flavor debug build, as the user has no slmg user: the 401 showed 03b correctly and the activation-code resume passed. The user signed in by activation code both times and skipped the User Id and SSO resume checks. See `task-22-report.md`.)*
- [x] **Step 3: Build a contact sheet and send it to the user.** No sheet script exists in either repo: write a short Pillow script in the scratchpad (Pillow 11.3 is installed) that tiles the PNGs four across with a filename caption under each.
- [x] **Step 4: Ask the user before running `maestro/flows/splash/splash_boot_to_gate.yaml`** (device-run rule). With their OK, run it and expect `splash__error_page` to be found as before.
- [x] **Step 5: Report to the user:**
  - the results of the kit suite and GT analyze;
  - accounts whose last login predates Task 19 open on the default login tab;
  - the new translation keys in `docs/error-screens-v2-new-keys.csv`, which show English until the remote CSV has them (Task 15);
  - the untrusted screen is English on a cold start (Task 20);
  - pre-existing: the start-up error page is replaced right away by the next `runApp` (Task 20);
  - pre-existing bug fixed in passing: the wrong login tab chip highlighted on India and non-India lists (Task 19);
  - unused code with evidence: `error_location.svg`, `Images.forbidden`, `Images.noInternet`, `Constants.errorInternetError`, `DefaultLoginTabView._pageController`;
  - that the five v1 session worktrees are superseded.
