# Veyra — Design System

Defined in `lib/theme/`. Material 3 (`useMaterial3: true`) as the base,
with a glassmorphic visual layer (v2, 2026-09-17) on top: a fixed dark
gradient backdrop with frosted, semi-transparent cards.

## Color

- **Seed**: `AppTheme.seedColor` = `#2A4B7C`, a deep blue chosen to read as
  "vault/trustworthy" rather than a bright consumer-app color. Both light
  and dark `ColorScheme`s are generated from this one seed
  (`ColorScheme.fromSeed`), so the app follows system light/dark mode
  (`ThemeMode.system` in `main.dart`). This scheme is still used for
  ordinary Material controls (buttons, dialogs) — see the glassmorphism
  note below for why the *background* doesn't use it.
- **Status color**: Material's generated scheme has no built-in "warning"
  tone, but Veyra needs one for "expiring soon" (`scheme.error` already
  covers "expired"). `AppTheme.warningColor` = `#B8860B` (a muted amber)
  fills that gap. `theme/status_colors.dart`'s `expiryStatusColor()` is the
  single place that maps `ExpiryStatus` → color — the document tile and the
  dashboard both call it instead of hardcoding colors, so they can't drift
  apart (see Phase 9 in CHANGELOG.md).

## Glassmorphism

- `theme/app_background.dart` (`AppBackground`) — wraps a screen's Scaffold
  `body`. Paints `AppTheme.backgroundGradient`, a **fixed** dark navy→blue
  gradient, deliberately *not* derived from `ColorScheme`. Material 3 swaps
  which tone is light vs. dark between light/dark mode (`colorScheme.primary`
  is a *light* tone in dark mode), so a theme-derived background would make
  the white text on glass cards unreadable in some combination of screen
  position × system theme. Glassmorphic screens intentionally don't flip
  with system dark mode — the gradient is the same in both.
- `theme/glass_card.dart` (`GlassCard`) — the frosted card: `BackdropFilter`
  blur + a fixed low-opacity white fill/border (also not theme-derived, for
  the same contrast reason) + a black depth shadow on an *outer*, unclipped
  container (the inner `ClipRRect` would otherwise cut the shadow's blur
  off at the card edge). Wraps its child in a transparent `Material`
  positioned as the innermost layer so `ListTile`/ink-splash descendants
  have a Material to paint on without a colored box in between hiding them
  (Flutter warns about exactly this if you get the nesting order wrong).
- `theme/glass_input.dart` — shared `TextField`/`TextFormField` styling
  (white label/text, translucent underline) for use inside a `GlassCard`.
- Applied to: Dashboard, Documents list, document Add/Edit form, Backup,
  and the PIN lock screen. Standard system dialogs (delete confirmation,
  backup passphrase prompt, date picker) intentionally stay default
  Material styling — they're short-lived, system-chrome-adjacent, and
  restyling them added risk without much payoff.

## Depth / "3D"

No 3D rendering engine or model assets — see DECISIONS.md for why. Instead:
`theme/tap_depth.dart` (`TapDepth`) gives tappable glass cards (document
tiles, quick actions, backup actions) a subtle press-down scale (0.97, 120ms
ease-out) for tactile feedback, and `GlassCard`'s shadow gives every card a
sense of being lifted off the gradient backdrop.

## Typography & spacing

No custom type scale — Material 3's default `TextTheme` is still used for
ordinary Material widgets (buttons, dialogs). Glassmorphic screens use
explicit white/white-with-opacity `TextStyle`s instead, since they need
contrast against the fixed gradient rather than the theme's adaptive
on-surface colors. Spacing uses plain `EdgeInsets`/`SizedBox` values (16/24
as the common paddings) rather than a token system — the app is small
enough that a spacing-constants file would be indirection without payoff.

## Layout conventions

- Every screen is its own `Scaffold` with an `AppBar`; `HomeShell` composes
  them behind a bottom `NavigationBar`, not a shared chrome widget.
- Empty states: icon + title + one line of guidance, centered, inside a
  `GlassCard`. See `_EmptyState`/`_EmptyDashboard`.
- No fixed pixel widths/heights in the glassmorphic screens — `Expanded`,
  `Flexible`, `SafeArea`, and `SingleChildScrollView`/`ListView` throughout,
  so layouts adapt across phone sizes (the `GlassCard` PIN card has a
  `maxWidth: 400` cap so it doesn't stretch absurdly wide on tablets, but
  no minimum). Text sizing comes from explicit `TextStyle.fontSize`, which
  still respects the system's text-scale accessibility setting.
