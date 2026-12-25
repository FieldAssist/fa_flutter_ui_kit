# Error screens v2: plain-language, theme-driven error screens

Status: approved by the user, 2026-12-17. Supersedes
`2026-12-05-error-screen-redesign-design.md` (the unDraw-illustration design)
and the five per-group branches built from it (`feat/error-general`,
`feat/error-forbidden`, `feat/error-server`, `feat/error-no-internet`,
`feat/error-untrusted`, all uncommitted).

Reference frames: `assets/2026-12-17-error-screens-v2-reference.jpg`
(00, 01, 02, 03, 03b, 04, 05, 06, 07).

## 1. Intent

Field reps hit these screens mid-day, often on a weak network, and many read
English slowly. Each screen must say, in one short line, what happened; say
that their saved work is safe; and offer the one action that fixes it. The
screens follow each company's own theme (colour, button fill, font), exactly
as the rest of the app does, because companies brand the app through the app
theme configuration.

## 2. Goals, non-goals, anti-goals

Goals
- One shared frame and a small set of building blocks in `fa_flutter_ui_kit`,
  used by nine screens: the eight reference screens plus location (08).
- Every error the kit renders in GT shows the new screens with no change at
  the call site: GT supplies its data and actions once, at the app root. GT's
  own error UIs in scope this round (user, 2026-12-17): the login-expired
  `UnauthorizedPage`, flow_v2's `buildErrorWidget` (`flow_base_page.dart`,
  visit and order flows) and `NoInternetErrorWidget`. The ~170 page-level
  `hasError` branches are a later round. The only other GT edits are at the
  mount points that sit outside the app's `MaterialApp` (§3 "Where the theme
  reaches each screen") and the app-start flag on splash (§5.4).
- The new functions in the references: Listen (read aloud), the support code,
  the unsent-entries count, login again as the same person, the
  auto-retry/auto-reopen behaviours and mobile-data detection. (The drafted
  message to the manager on 03 is dropped: user, 2026-12-17.)
- Every behaviour the current screens have is kept (retry, go back, open
  settings, the location tips, the untrusted-device checks and settings
  links).

Non-goals (this round)
- Where support reports are stored, and how support staff look a code up.
  The user will decide later (2026-12-17). The app builds the report and asks
  a host-supplied function for a code; until GT wires one, the code box is
  hidden (§7.2).
- Backend changes of any kind.
- Detecting "mobile data off" on iOS (the OS does not expose it): iOS shows 05.
- Dark theme (GT has none; `darkTheme` is commented out in `app.dart`).
- GT's new `SecurityCheckPage` (branch `feat/security-checks`). 07 replaces
  the kit's legacy `UntrustedDeviceWidget`; restyling the GT page is a
  separate decision.
- Deleting the unDraw assets, `FaErrorState`, `Images.forbidden`,
  `Images.noInternet` or `Constants.errorInternetError`: list them as unused
  with evidence; removal is the user's call.

Anti-goals (a failure even if it works)
- Any colour, gradient or font that ignores the company theme. A company
  with an orange primary must never see navy or indigo/pink.
- Kit code that imports GT, BLoC, `locator` or `AppTexts`.
- A support code shown to the rep that nobody can look up.
- English-only copy: GT ships 17 languages, so every string must be
  translatable from GT.
- Losing a behaviour the current screens have.

## 3. Constraints and facts the design rests on

Theme (GT `AppThemeConfigProviderImpl._buildTheme`)
- Per company, from `GET appTheme`, cached in prefs and loaded at DI time, so
  it is ready before the first frame and before the untrusted-device check:
  primary colour, secondary colour, an optional button gradient (up to 3
  stops), an optional background colour (read by a few screens directly, not
  in `ThemeData`).
- No config: primary navy `#072A72`, secondary orange `#EE6C35`.
- Base: `MyTheme(font: Poppins).lightTheme`, Material 2. `primaryColor` and
  `colorScheme.primary/secondary` are the company colours. MT tokens ride on
  `ThemeData.extensions` (`FaTheme.extensions(seed: primary, primaryAction:
  appThemeGradient)`), so `faColors.brand` equals the company primary.
- Button fill GT already paints on its CTAs comes from `appThemeGradient`:
  the configured gradient when the company has one; a secondary→primary sweep
  (white→primary without a secondary) when it has colours but no gradient;
  null only when the company has no colour config at all, where GT paints
  solid primary. `FaGradients.fromSeed` instead falls back to MT 2.0's
  indigo-to-pink sweep, which is wrong for these screens.
- Font is Poppins for every company. `faText` is Inter (MT surfaces only).

Where the theme reaches each screen
- In-app (DataStreamBuilder, routes, sheets): under GT's `MaterialApp.router`,
  company theme present.
- `UntrustedDeviceWidget`: mounted by `LifeCycleHelper` above `MyApp` with
  only a `Directionality`; no theme, no `Navigator`, no `MaterialLocalizations`.
  The help sheet needs all three, so GT mounts it inside a small
  `MaterialApp` whose theme is `locator<AppThemeConfigProvider>().currentTheme`
  (the provider is initialised in the injector before `runApp`), and provides
  the host object (§6) there too.
- `runApp(AppErrorPage(e))` in `main_common.dart` (start-up failure): DI may
  be broken, so GT wraps it in GT's default theme (`MyTheme(font: Poppins)`
  plus `FaTheme.extensions(seed: AppColors.kPrimaryColor)`, built without
  `locator`), not the company's, and provides a host object holding only what
  needs no DI (strings with English fallback; no counts, no people).
  `AppErrorPage` already builds its own `MaterialApp`, which inherits that
  theme.
- Hosts without `FaTheme` extensions (other FA apps): derive the accent from
  `colorScheme.primary`, never from MT blue.

Errors (fa_flutter_api_client `ErrorInterceptor`)
- 401 → `UnauthenticatedError`; GT's handler calls
  `ApplicationBloc.expireSession` → `UnauthorizedPage` (GT route). Unsent data
  is kept; a different person logging in clears it (commit `b844867a1d`).
- 403 → `UnauthorizedError` (today the kit shows it as "Forbidden!").
- Other 4xx → `ClientError`; 5xx → `ServerError` (both show "server error"
  today); no connection → `NoInternetError`; connect timeout or a socket
  error on a response → `UnstableInternetError` (shown as unknown today);
  send/receive timeout → `UnknownApiError`, which stays on 01. 412 →
  `PreconditionFailedError`, cancel → `RequestCancelError`: both 01.
- `LocationException` (kit) → location screen.

GT data that exists today
- Unsent count: `EventSyncService.getUnSyncedEventsCount()` (completed events
  not yet synced; already shown as `AppTexts().kEntriesNotSynced(n)`).
- Manager: `UserRepository.userManager`, `userManagerNumber`.
- Support phone: `CompanyConfigProvider.supportPhone` (default
  `011-411-70666` in `customer_support_page.dart`). No WhatsApp support
  number exists in config.
- Login expiry (`_expireSession` → `UserRepository.clearData()`) clears only
  the logged-in flag and the token; name, ID and manager stay in prefs, so
  03b can show the account card and "Log in as <name>".
- Login: activation code, user ID + password, login via token, Google,
  Microsoft; no refresh token. So "Log in as Ravi" cannot be one tap for
  everyone (§7.4).
- Packages: GT has `url_launcher`, `connectivity_plus`,
  `android_intent_plus`, `freshchat_sdk`, `cloud_firestore`. The kit has
  `app_settings` but no `url_launcher` or `connectivity_plus`, so calls,
  messages and connectivity come from GT.
- No text-to-speech package in GT yet.

Kit consumers and compatibility
- GT takes the kit from git `ref: main`, and other FA apps render the same
  widgets (`fa_flutter_manager_analytics`, `fa_flutter_mt`,
  `fa_flutter_trader_app`, `fa_flutter_online_dms`, `fa_flutter_flo`). Every
  public constructor and parameter of `StreamErrorWidget`,
  `DataStreamBuilder`, `AppErrorPage`, `UnknownErrorWidget`,
  `ServerErrorWidget`, `LocationErrorWidget`, `InternetNotAvailable`,
  `NoInternetWidget` and `UntrustedDeviceWidget` stays source-compatible.
  Parameters the new design no longer uses (`errorImage`, `showErrorImage`,
  `errorTitleStyle`, `errorSubtitleStyle`, `messageStyle`, ...) are accepted
  and marked `@Deprecated`, not removed. Those apps get the new look, with
  neutral copy (§5.4), the next time they update the kit.
- GT calls some of these directly with a `message` string built from
  `snapshot.error.toString()` (`target_vs_achievement_page.dart`,
  `target_vs_achievement_container.dart`, `camera_video_page.dart`), with a
  no-op retry (`jw_beat_select_page.dart`), and `NoInternetWidget(onRetry:)`
  (`distributor_order_summary.dart`).
- Maestro selects the splash error by GT's wrapper id `splash__error_page`,
  and the MT visit/activity hosts wrap `buildErrorWidget` in their own ids;
  those wrappers stay. No active flow selects the kit's error text. The
  kit's convention is optional identifier parameters (`CommonButtonV2`,
  `ProductBarcodeScannerPage`), but these screens appear without a call site
  that could pass one, so their buttons and links carry fixed, documented
  `Semantics(identifier:)` ids.

## 4. Approaches

1. Chosen (user, 2026-12-17): screens live in the kit; GT supplies its data
   and actions once at the app root through one inherited object (§6). Every
   existing error spot upgrades with no call-site change, and other FA apps
   can reuse the screens. Cost: that object becomes a kit API to keep stable.
2. Rejected: the kit ships only building blocks and GT builds the screens.
   More wording freedom for GT, but no reuse, and the kit's error switch
   would still need a hook for GT's screens.
3. Rejected: pass user/manager/count data at each call site. Every
   DataStreamBuilder in GT would change, and the next screen added would
   forget it.

## 5. The design

### 5.1 Theme rules (all screens)

- Accent: company primary (`faColors.brand` when the extension is present,
  else `colorScheme.primary`). Used for header tint, icons, links, step
  numbers, outlined-button border and text, and the account avatar.
- Header band tone: `brand` (a light tint of the primary, as in 00–04) when
  the fault is on our side; `warning` (solid primary, 05–07) when the rep must
  change something on the phone. Location (08) is `warning`. The references
  show amber; the primary, falling back to the app's default blue, replaced
  it (user, 2026-12-25). Text and status bar icons on it are white, or dark
  when the primary is too light for white.
- Filled button: exactly what GT's other CTAs paint, i.e. `appThemeGradient`
  when it is non-null, solid primary when it is null (§3). Needs the kit to
  know whether a gradient came from the host (e.g. a nullable
  `companyAction` on `FaGradients`, set only when the host passes one)
  without changing what MT surfaces paint. Label and icon on it are white,
  as on GT's CTAs.
- Status colours are fixed across companies because they carry meaning:
  success green (saved-work notices, OK nodes), danger red (failed nodes).
  From the kit's status tokens. Caution notices use the primary, like the
  warning header.
- Font: none set by the error screens; text inherits the host theme
  (Poppins in GT). Sizes and weights follow the kit's type grid.
- Surfaces: page background `scaffoldBackgroundColor`; cards white with the
  kit's border token.
- Works at 1.3× text scale and on a 360×640 screen: the body scrolls, the
  buttons stay pinned when there is room.

### 5.2 The frame

Top to bottom, as in the references:
1. Header band (tone per §5.1): optional back arrow (when the route can pop);
   a context block (title + subtitle, e.g. "Today's shops / Gandhi Nagar
   beat", "Good morning, Ravi / Day not started yet"); a Listen pill on the
   right (only when Listen is available, §7.1); the screen title; one-line
   reason.
2. Body: one working visual (§5.3) and optional notices.
3. Actions pinned at the bottom: one filled, up to one outlined, then a text
   link with an icon (usually "Get help").

Full page vs embedded
- Full page (`AppErrorPage`, `UnauthorizedPage`, `NoInternetWidget`, the
  untrusted-device screen, flow_v2's error page): the whole frame, including
  the back arrow and the context block.
- Embedded (inside a host page that has its own app bar, e.g. any
  DataStreamBuilder): no back arrow and no context block, because the host's
  app bar already says where the rep is. The header band keeps the title,
  reason and Listen pill.
- Small or unbounded height (a dashboard card, a `ListView`, the call-prep
  card that shows `NoInternetErrorWidget`): a compact block with the title,
  reason and the actions inline, no pinned area, no visual larger than the
  space. It must lay out without errors in unbounded height (v1's
  `FaErrorState` test case).

Action rules
- No retry callback (or a host that passes none): no Try again / Try now /
  Load again, no countdown, no auto-reopen.
- "Go back" and "Keep taking orders" only when the route can pop.
- 00 at start-up with no retry callback (the start-up `runApp` case): a line
  "Close the app and open it again" in place of Load again.

### 5.3 Building blocks (kit, theme-driven, no assets)

- Notice card: success (tick) and warning (primary, optional leading icon such
  as the "do not uninstall" icon).
- Connection chain: three nodes (Your phone, Internet, FieldAssist), each
  OK / failed / waiting, joined by solid or dotted links, label + status
  under each.
- Step list: numbered steps, done ones ticked, the current one expanded in a
  card holding a demo; a "0 of 3 done" count for the header subtitle. On 07,
  "done" means failing when the screen first showed and passing now
  (`LifeCycleHelper` already re-checks on resume via `checkIfProceed` and
  rebuilds the widget with fresh flags, so the widget keeps the first set in
  state).
- Settings demos, drawn in Flutter: a toggle row with a tapping hand (07),
  quick-settings tiles with a tapping hand (06).
- Page-loading visual for 01 (skeleton rows with a refresh badge), and for 03
  with a lock badge. Stuck-phone visual for 00 (user approved both,
  2026-12-25).
- Account card (avatar initial, name, ID; 03b). (No message-draft bubble: 03
  dropped it.)
- Retry countdown line ("Trying again in 17 seconds").
- Get-help sheet (02): code box (only when a code exists), Call support,
  WhatsApp support, Call my manager (each shown only when its number exists),
  and a "Details for support team" expander with the raw error, user, time
  and app version (replaces today's green debug text in
  `StreamErrorWidget`).

### 5.4 The nine screens

| Ref | Shown for | Tone | Visual and notices | Actions | Automatic |
|---|---|---|---|---|---|
| 00 App did not open | Start-up / splash failure (`AppErrorPage` on splash; start-up `runApp`) | brand | Stuck-phone visual; warning notice "Do not uninstall: N entries are still on this phone" (shown while anything is waiting, §5.4 "Unsent work"); hint line | Load again; Get help | – |
| 01 Page did not open | Unknown errors and `ClientError` in DataStreamBuilder / StreamErrorWidget | brand | Page-loading visual; success notice "Your saved entries are safe" | Try again; Go back (when it can pop); Get help | – |
| 02 Get help | Sheet opened from any "Get help" | – | §5.3 | Call support, WhatsApp support, Call my manager | Creates the report and code when opened |
| 03 No access | `UnauthorizedError` (403) | brand | Locked-page visual; title "You don't have access to this page"; reason from the 403 body when readable (§5.4 "Picking the screen"), else generic. No drafted message: 403 has several causes on GT's APIs (user, 2026-12-17) | Go back; Get help | – |
| 03b Login ended | GT `UnauthorizedPage` (401) | brand | Account card; success notice "N entries are saved. They go after you log in."; warning "Do not log in as someone else on this phone. Your unsent entries will be deleted." | Log in as <name>; Get help | – |
| 04 System down | `ServerError` (5xx) | brand | Chain: phone OK, internet OK, FieldAssist failed; retry countdown; success notice "You can still take orders. They save on this phone." | Keep taking orders (go back); Try now; Get help | Retries on a backoff (§7.6) |
| 05 No internet | `NoInternetError`, `UnstableInternetError`, iOS always, Android when mobile data is on or on Wi-Fi | warning | Chain: phone OK, internet not found, FieldAssist waiting; "This page opens by itself when internet is back"; success notice | Keep taking orders; Open internet settings; Try again | Retries when connectivity returns |
| 06 Mobile data off | Same errors, Android, no Wi-Fi and the mobile-data setting off | warning | Quick-tiles demo, "Tap the button, then tap Mobile data"; reopen line | Turn on mobile data (Android internet panel); Try again; Get help | Retries when connectivity returns |
| 07 Phone settings | Kit `UntrustedDeviceWidget` | warning | Step list over the failed checks only; current step expanded with the toggle demo; subtitle "0 of N done". Rooted/emulator: a step with no phone fix, only Get help. Not from Play Store: "Install from Play Store", locked until nothing is waiting to be sent (§5.4 "Unsent work"); never "uninstall" while work is unsent (user, 2026-12-17). While locked, the step says how many entries are waiting and its action is Get help: this screen blocks the app before Splash registers the foreground sync, so the lock may not clear on its own (see §9) | Open <current setting> (or Get help / Install from Play Store for those steps); "Cannot find it? Get help" | Re-checks when the app resumes |
| 08 Location | `LocationException` | warning | Step list made from today's four location tips | Turn on location (location settings when off, else app settings, then retry, as today); Retry; Get help | – |

Copy in the table is the reference copy with "orders" changed to "entries"
where it comes from the unsent count, because that count covers every kind of
entry, not only orders (decision by Claude, see §9).

GT-owned spots in scope
- flow_v2 `buildErrorWidget` (`flow_base_page.dart`): today a full page with
  hard-coded `AppColors.kPrimaryColor`, a wifi icon for every error, "Try
  again" (`_retryPrepare`) and "Go back" (`maybePop`). It becomes the kit's
  full-page screen chosen by the same switch, keeping both actions; the MT
  hosts' `Semantics` wrappers stay.
- `NoInternetErrorWidget` (call-prep card): becomes the compact 05 with no
  actions (it has no retry today).
- `UnauthorizedPage`: becomes 03b; its "Proceed" (`pushAndPopUntil
  LoginPageRoute`) becomes "Log in as <name>" (§7.4).

Picking the screen
- `StreamErrorWidget` and `AppErrorPage` both choose by error type with the
  same rules (table above). `AppErrorPage` shows 00 only when the host marks
  it as the app-start screen (new flag; GT sets it at `splash_page.dart` and
  the start-up `runApp`); otherwise it falls through the same switch. Splash
  passes the error object, so a splash no-internet shows 05 and a splash
  `LocationException` shows 08. The three lead pages pass
  `snapshot.error.toString()`, so they show 01; no call-site change.
- The error's own message is kept, decided by type, never by matching text.
  A `String` error object (host-written and translated, e.g.
  `kNoFactoryData`, `kAppUpdateFailed`, but also the `toString()` dumps the
  three lead pages pass to `AppErrorPage`), the legacy `message:` string
  callers pass to `UnknownErrorWidget`, and the message field of a 4xx/403
  JSON body (builder confirms the field name the FA backend uses) replace
  the screen's fixed reason line, capped at three lines, with the full text
  under "Details for support team". Today these messages are shown in full,
  so nothing visible is lost and a dump cannot flood the screen.
- Exception objects show the fixed copy; their text goes only into Details.
- A body that is only an HTTP status phrase ("Forbidden") counts as no message.

Offline and order wording
- "Keep taking orders", "You can still take orders…" and the saved-work
  notices are shown only when the host says the app works offline (GT does).
  With no host object (other FA apps: manager analytics, MT, trader, DMS,
  flo), the button reads "Go back" and those notices are hidden.

Unsent work
- The "Do not uninstall" warning (00) and the 03b notices show when anything
  is waiting to be sent: completed events, pending outlet images
  (`PendingImageStore`), selfies, IR images and location points (the stores
  `expireSession` keeps). The number shown is the events count ("N entries");
  when only other items are waiting, the copy has no number ("Some of your
  work is still on this phone"). GT has no combined check today; the plan
  builds one.

## 6. What GT supplies (the kit contract)

One inherited object, provided in GT's `MaterialApp.router` `builder`, and
also at the two mount points outside it (`LifeCycleHelper`'s untrusted
screen, the start-up `runApp`; §3), plus an optional per-page override for
the context line. Values are read when a screen builds, not captured at app
start, because the user changes on login, logout and session expiry. Shape is
left to the builder; it must carry:

- Who: user name, user ID shown on the account card, greeting/day-status
  line for screens with no page context.
- Page context (optional, per page): title + subtitle for the header. Pages
  that don't set it get the greeting line.
- Unsent work: the events count (async) and whether anything at all is
  waiting (events, pending outlet images, selfies, IR images, location
  points; §5.4 "Unsent work").
- Offline: whether the app keeps working offline (GT: yes), which turns on
  the order/offline wording.
- People: manager name and phone; support phone; WhatsApp support number
  (none in config today, so hidden).
- Actions: call a number, open WhatsApp, open the
  Android internet panel / settings pages, open login for the same person,
  speak text (Listen), create a support report and return a code (null =
  hide the code box).
- Signals: "internet is back" stream; "mobile data is off" check (Android).
- Strings: every user-visible string, with English defaults in the kit and
  GT's `AppTexts` values passed in (new keys in `lib/config/texts.dart`,
  pattern `_tr("kFoo") ?? "English"`). Above the app (untrusted screen) the
  builder confirms the CSV translations are loaded by then; the English
  fallback covers it if not.

With no object provided (other apps, tests), every screen still renders: the
optional parts (Listen, code, counts, manager actions, order/offline wording)
are hidden.

## 7. New functions

7.1 Listen. GT adds a text-to-speech package (new dependency) and speaks the
header title, reason, notices and steps in the language of the text on
screen (a key with no translation yet shows English, so it is read with an
English voice). The pill is hidden when the phone has no voice for that
language. Tapping again stops; leaving the screen stops.

7.2 Support code. When the help sheet opens, GT builds a report (error type
and message, stack, screen/route, user and company IDs, app version, device,
time) and passes it to a replaceable sink that returns a short code. One
report per error shown: reopening the sheet reuses the code. Storage
is undecided (Foundry, Firestore or an FA backend API); until a sink is
wired, no code is shown and the rest of the sheet works.

7.3 Unsent work. The number is `EventSyncService.getUnSyncedEventsCount()`;
the "anything waiting" check adds `PendingImageStore`, selfies, IR images and
location points (GT has no combined check today). Notices with a number hide
it when the count is 0 and fall back to the no-number copy when other items
are waiting; they disappear only when nothing is waiting.

7.4 Log in as <name>. Opens GT's login for the same person: for
Google/Microsoft the same account picker; for user ID + password the ID filled
in; for activation code the code step (a new code is needed). GT already
stores the last login identifier and its type (phone, email or user ID); the
builder checks whether that is enough to pick the method or adds the method.
(`LoginSelectorType` is phone/email/user ID, which is the identifier, not the
sign-in method.) A different person logging in still clears the kept data
(existing behaviour), which the warning notice states.

7.5 Mobile data off. Android only: read the phone's mobile-data setting
through a small platform call in GT, with no new permission; on Wi-Fi or when
unknown, show 05.

7.6 Auto-reopen and auto-retry. 05/06 call the screen's retry when GT's
connectivity stream reports a connection. 04 retries on its own (user,
2026-12-17): after 15 s, then 30 s, then 60 s, then every 2 minutes, each
wait with a small random spread so reps don't retry in step; it stops after
10 minutes, and only "Try now" remains. The countdown shows the current wait.

## 8. Open questions for the user

- Deferred by the user: support-report storage and lookup (§7.2).
- Answered 2026-12-17: 403 has several causes (03 drops the drafted
  message); 07 non-toggle checks get "Get help" and a locked Play Store
  reinstall; 04 backoff 15/30/60 s then 2 min, stop at 10 min; scope adds
  flow_v2's error widget and `NoInternetErrorWidget`.

## 9. Decisions made by Claude (check these)

- "orders" → "entries" wherever the unsent count is used.
- `ClientError` (4xx) moves from "system down" to "page did not open"; only
  5xx says the system is down.
- "Keep taking orders" goes back to the previous screen.
- Location joins the amber group with a step list.
- The unDraw illustrations are dropped; the references use working visuals.
- 07 covers only the kit's legacy untrusted-device widget.
- The green debug text in `StreamErrorWidget` moves into "Details for support
  team".
- Button fill matches GT's `appThemeGradient` exactly (sweep included), solid
  primary only when it is null.
- `AppErrorPage` switches by error type; 00 only on the app-start screen.
- Rep-facing error messages (String errors, readable 4xx/403 bodies) stay on
  screen as the reason line.
- "Do not uninstall" uses a combined unsent check, not the events count alone.
- Offline/order wording is host-enabled; other FA apps get neutral copy.
- WhatsApp support stays hidden until company config carries a WhatsApp
  number (none does today).
- Embedded screens drop the back arrow and context block; small or unbounded
  spaces get a compact block.
- No retry callback hides every retry action and automatic retry.
- 07's locked Play Store step offers Get help, not a dead end. Letting the
  blocked screen send the waiting work itself would mean an untrusted install
  talks to the server; that needs the user's OK, so it is not in this round.
- String errors and the legacy `UnknownErrorWidget(message:)` text replace
  the reason line, capped at three lines (one rule for both, because a String
  error can be a host message or a `toString()` dump).
- Other FA apps get the new look when they next update the kit; constructors
  stay source-compatible.

## 10. Left to the builder

- Widget names, file layout, and the exact shape of the GT contract (§6).
- How `FaGradients` marks a company gradient, without changing MT surfaces.
- Which text-to-speech package, and the platform-call details for 7.5.
- Splitting work into sessions: kit frame and blocks first (everything
  depends on it), then GT services, then one session per screen group.

## 11. Verification

- Widget test per screen for each action and each hidden-when-missing part.
- Golden per screen under three themes: no company config (solid primary
  button); company colours with no gradient (secondary→primary sweep);
  company colours with a gradient.
- 1.3× text scale and 360×640 goldens for the longest screens; embedded,
  compact and unbounded-height cases lay out without overflow.
- Every existing public constructor still compiles (a test file that calls
  each one with today's parameters).
- The splash Maestro flow (`splash_boot_to_gate.yaml`) still finds
  `splash__error_page`.
- Device screenshots of all nine screens in GT (slmg flavor gallery build),
  including 07 mounted above the app, and 06 with mobile data really off.
- `flutter analyze` clean in kit and GT; full kit suite shows only the known
  pre-existing failures.
