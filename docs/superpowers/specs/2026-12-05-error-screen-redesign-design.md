> **Superseded 2026-12-17** by `2026-12-17-error-screens-v2-design.md`.

# Error screen redesign — design

## Intent

The kit's shared error screens still use the old Super Commander look:
hard-coded colours, black-on-navy buttons, and the same mascot for every
failure. This redesign moves them to MT 2.0 tokens and gives each kind of
failure its own illustration, so the screen shows at a glance what went wrong.
Every general (unclassified) failure shares a single illustration.

The location screen is the worked example. The other screens wait until it
has been reviewed.

## Goals / non-goals

- Goals:
  - Each shared kit error widget gets the MT 2.0 look (`context.faColors`,
    `context.faText`, `FaSpace`, `FaRadius`, `FaCard`, `FaButton`) and an
    illustration chosen for its exception.
  - Every existing behaviour, parameter and host stays as it is
    (`AppErrorPage`, `StreamErrorWidget`, `LocationInfoImpl`'s error route).
- Non-goals:
  - Empty states. `EmptyDataWidget` and `FaEmptyState` (the fox) are not
    errors.
  - GT's per-screen custom error UIs.
  - New error classes, and any change to how errors are classified.
- Anti-goals:
  - A mixed set of art styles.
  - Assets that need on-screen attribution.
  - Comparing errors by their message string.

## Illustration source

**unDraw** (undraw.co). Free for commercial use. No attribution needed, and
modification is allowed. The licence forbids redistributing the illustrations
as a pack and building a competing service; bundling them in an app is fine.

Every unDraw illustration is drawn by one artist, so the set looks consistent.
Each one has a single accent colour. We swap that colour for `currentColor`
and tint it at runtime with `SvgTheme(currentColor: context.faColors.brand)`,
so the art follows the company's primary colour. `flutter_svg` already ships
through `fa_flutter_core`, so no new dependency is needed.

Sources rejected:

| Source | Why not |
|---|---|
| Storyset | Free use requires visible credit. |
| LottieFiles | Licence terms vary file by file, and derivatives must carry the same terms (needs a legal read). Art style varies by author. |
| Open Doodles | CC0, but the sketch style clashes with MT 2.0. |

## Exception → illustration map

| Exception (type check, never message) | Widget | unDraw illustration | Kit asset |
|---|---|---|---|
| `LocationException` | `LocationErrorWidget` | Current location (`current-location_c8qn`) | `assets/svg/error_location.svg` |
| `NoInternetError` | `InternetNotAvailable`, `NoInternetWidget` | Connection lost | `assets/svg/error_no_internet.svg` |
| `ClientError`, `ServerError` | `ServerErrorWidget` | Server down | `assets/svg/error_server.svg` |
| `UnauthorizedError` | `UnknownErrorWidget(errorImage: forbidden)` | Access denied | `assets/svg/error_forbidden.svg` |
| everything else, including `AppErrorPage`'s non-location branch | `UnknownErrorWidget` | Fixing bugs (**one shared asset for all general errors**) | `assets/svg/error_general.svg` |

Only the location asset is in the repo so far. Each of the others will be
fetched when its screen is built.

Location sub-cases (off, denied, imprecise, timeout) all use the same
illustration for now. Today they all arrive as one
`LocationException(String)`, and telling them apart would mean comparing
message strings. Distinct art becomes possible once the typed exceptions in
kit PR #225 (`LocationSettingException.off/denied/imprecise`,
`LocationTimeoutException`) land on main.

## Shared visual rules (from the location example)

Direction chosen by the user: **one-tap fix** (C). The alternatives were a
live diagnostic checklist (A) and a brand-header hero with a stepper (B).

- Illustration centred on a brand-tinted halo, with a small danger-tone badge
  naming the failure (`location_off` for location). The art is tinted with
  `SvgTheme(currentColor: context.faColors.brand)` and excluded from
  semantics.
- Title is the error's own message (`screenTitle`). One line under it says
  why it matters (`body`, `textSecondary`).
- The message sits centred in the free space. Actions are pinned at the
  bottom: the fix as a full-width `filled` `FaButton`, then Retry (`outlined`;
  `filled` when it is the only action).
- Detailed help sits behind a "Having trouble?" link that opens an
  `FaBottomSheet`, not on the main screen.
- The body scrolls when large text or a short screen can't fit it all.
- `AppErrorPage` now passes `Theme.of(context)` to its own `MaterialApp`, so
  hosted screens get the company's tokens instead of the MT 2.0 fallback
  (which drew a blue-to-pink button gradient).

## Phases

1. **Location**: done. `LocationErrorWidget` composes `FaErrorState`.
2. **Shared shell**: done. `FaErrorState`
   (`lib/src/design/components/error/fa_error_state.dart`, exported from
   `design.dart`) takes an illustration, badge icon, title, message, optional
   details, actions (first filled, rest outlined) and an optional help link.
   It centres and pins in a bounded height, and stacks in an unbounded one.
3. One session per group, each touching only its own files: general
   (`UnknownErrorWidget`), forbidden, server (`ServerErrorWidget`), no
   internet (`InternetNotAvailable`, `NoInternetWidget`), untrusted device
   (`UntrustedDeviceWidget`). All asset paths are registered in `Svgs`.
4. Location sub-case art, after PR #225.

## Location example — what is kept

The error title is unchanged. Retry still calls `onRefreshTap`. The settings
action appears only when `hasSettingButton` is set; it opens location
settings when services are off, otherwise app settings, then calls
`onRefreshTap`. The four troubleshooting steps keep their wording and bold
spans, but now live in the tips sheet. The footer sentence is now the
subtitle. The `pop` parameter is kept, and the widget still roots in a
`Flexible` for its `Column` hosts.

Changed (my calls, for review):

- Super Commander art → unDraw "Current location" on a halo, with a
  location-off badge.
- "Super Commander needs location" is dropped. The footer sentence takes its
  place.
- "Open Settings" is renamed "Turn on location" and becomes the primary,
  full-width action. It ignores a second tap while the first is running.
- The steps move into a bottom sheet behind "Having trouble? See 4 tips".
- Retry loses its refresh icon.

## Verification

- Kit widget tests: settings action, Retry, no settings action without the
  flag, and the tips sheet.
  `flutter analyze` must be clean.
- On-device screenshots of the `StreamErrorWidget` and `AppErrorPage`
  location entries, using the error gallery harness. Taken on a narrow
  (360dp) screen and at 1.3× text scale.
