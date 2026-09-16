# Veyra — Design System

Defined in `lib/theme/`. Material 3 (`useMaterial3: true`) throughout —
this isn't a custom design language, just a deliberate seed/palette/status
color choice on top of Material's generated color scheme.

## Color

- **Seed**: `AppTheme.seedColor` = `#2A4B7C`, a deep blue chosen to read as
  "vault/trustworthy" rather than a bright consumer-app color. Both light
  and dark `ColorScheme`s are generated from this one seed
  (`ColorScheme.fromSeed`), so the app follows system light/dark mode
  (`ThemeMode.system` in `main.dart`) without a second hand-picked palette.
- **Status color**: Material's generated scheme has no built-in "warning"
  tone, but Veyra needs one for "expiring soon" (`scheme.error` already
  covers "expired"). `AppTheme.warningColor` = `#B8860B` (a muted amber)
  fills that gap. `theme/status_colors.dart`'s `expiryStatusColor()` is the
  single place that maps `ExpiryStatus` → color — the document tile and the
  dashboard both call it instead of hardcoding colors, so they can't drift
  apart (see Phase 9 in CHANGELOG.md).

## Typography & spacing

No custom type scale — Material 3's default `TextTheme` (via
`Theme.of(context).textTheme`) is used everywhere rather than one-off
`TextStyle`s. Spacing uses plain `EdgeInsets`/`SizedBox` values (16/24 as
the common paddings) rather than a token system — the app is small enough
that a spacing-constants file would be indirection without payoff; revisit
if the screen count grows a lot.

## Layout conventions

- Every screen is its own `Scaffold` with an `AppBar`; `HomeShell` composes
  them behind a bottom `NavigationBar`, not a shared chrome widget.
- Empty states: icon (outline variant, `colorScheme.outline`) + title +
  one line of guidance, centered. See `_EmptyState`/`_EmptyDashboard`.
- Lists use `Card`-wrapped `ListTile`s for tappable rows with a
  leading/trailing icon or label (document tiles, backup actions).
