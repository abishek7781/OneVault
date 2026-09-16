# Veyra — Design System

Defined in `lib/theme/`. Material 3 (`useMaterial3: true`) as the base,
with a glassmorphic visual layer (v2, 2026-09-17; explicit light/dark
toggle added 2026-09-17) on top: a gradient backdrop with frosted,
semi-transparent cards.

## Color

- **Seed**: `AppTheme.seedColor` = `#2A4B7C`, a deep blue chosen to read as
  "vault/trustworthy" rather than a bright consumer-app color. Both light
  and dark `ColorScheme`s are generated from this one seed
  (`ColorScheme.fromSeed`). This scheme is used for ordinary Material
  controls (buttons, dialogs, `Switch`) — see the glassmorphism note below
  for why the glass *background/cards* use a separate palette.
- **Status color**: Material's generated scheme has no built-in "warning"
  tone, but Veyra needs one for "expiring soon" (`scheme.error` already
  covers "expired"). `AppTheme.warningColor` = `#B8860B` (a muted amber)
  fills that gap. `theme/status_colors.dart`'s `expiryStatusColor()` is the
  single place that maps `ExpiryStatus` → color — the document tile and the
  dashboard both call it instead of hardcoding colors, so they can't drift
  apart (see Phase 9 in CHANGELOG.md).

## Glassmorphism

- `theme/glass_theme.dart` (`GlassColors`, `glassColorsProvider`) — the
  single source of truth for glass screen colors: text, muted text,
  gradient, card fill/border, shadow. Two fixed sets, `GlassColors.dark`
  (near-black gradient, `#000000`→`#0A0D14`→`#13171F`, white text — genuinely
  dark, not the medium navy-blue the first pass used) and `GlassColors.light`
  (pastel blue, dark navy text). `glassColorsProvider` picks one from `isDarkModeProvider`
  (the user's explicit Settings → Dark mode toggle) — **not** from system
  theme. Material 3 swaps which tone counts as light vs. dark between
  light/dark mode (`colorScheme.primary` is a *light* tone in dark mode),
  so a `ColorScheme`-derived glass palette would make text unreadable in
  some combination of screen position × mode; a small number of fixed,
  hand-picked sets sidesteps that entirely. `MaterialApp.themeMode` is
  driven by the same `isDarkModeProvider`, so ordinary Material widgets and
  the glass layer always agree.
- `theme/app_background.dart` (`AppBackground`) — wraps a screen's Scaffold
  `body`, painting `GlassColors.gradient`. A `ConsumerWidget` so it repaints
  when the user flips the Settings toggle.
- `theme/glass_card.dart` (`GlassCard`) — the frosted card: `BackdropFilter`
  blur + `GlassColors.cardFill`/`cardBorder` + a depth shadow (`GlassColors.
  shadow`) on an *outer*, unclipped container (the inner `ClipRRect` would
  otherwise cut the shadow's blur off at the card edge). Wraps its child in
  a transparent `Material` positioned as the innermost layer so
  `ListTile`/ink-splash descendants have a Material to paint on without a
  colored box in between hiding them (Flutter warns about exactly this if
  you get the nesting order wrong). Optional `glowColor` swaps the neutral
  border/shadow for a colored one (used on dashboard stat cards, the
  greeting card, "Add document") for visual variety against the darker
  backdrop.
- `theme/glass_input.dart` — shared `TextField`/`TextFormField` styling
  (`glassInputDecoration(label, colors)`, `glassInputTextStyle(colors)`)
  for use inside a `GlassCard`; both take the current `GlassColors` so they
  adapt too.
- Applied to: Dashboard, Documents list, document Add/Edit form, Settings,
  Backup (reached from Settings). Standard system dialogs (delete
  confirmation, backup passphrase prompt, change-PIN/name dialogs, date
  picker) intentionally stay default Material styling — they're
  short-lived, system-chrome-adjacent, and restyling them added risk
  without much payoff, and they already track `isDarkModeProvider` via
  `MaterialApp.themeMode`.
- **Exception: the lock screen doesn't use `GlassCard` at all** — its dial
  pad and PIN dots float directly on `AppBackground`, deliberately
  different from every other screen. See "Lock screen" below and
  DECISIONS.md.

## Recurring components

- `theme/icon_badge.dart` (`IconBadge`) — the circular tinted-icon
  container used for the dashboard greeting, document tile leading icons,
  stat cards, settings rows, and empty states. One widget instead of
  re-writing the same `Container(shape: BoxShape.circle, ...)` at each
  call site.
- `theme/category_chip.dart` (`CategoryChip`) — the rounded-pill label used
  for a document's category (replaces plain trailing text on document
  tiles) for a bit more visual structure in list rows.
- Section headers use an "eyebrow" style: small icon + uppercase,
  letter-spaced label (dashboard's Expired/Expiring soon sections,
  Settings' Appearance/Data & Security/Help groupings) rather than a plain
  heading — a common pattern for separating a screen into scannable groups.

## Lock screen

`lib/features/lock/lock_screen.dart` is intentionally its own thing, not
another `GlassCard`-boxed form:

- **Dial pad** (`_DialPad`) — 0-9 as circular keys, backspace, and a
  circular submit (arrow) key that's dimmed until at least 4 digits are
  entered. No system keyboard involved in PIN entry at all.
- **PIN dots** (`_PinDots`) — an animated row that grows past a 4-dot
  baseline as digits are entered, filling with the accent color
  (`#818CF8`, indigo) rather than reusing `AppTheme.seedColor` or a status
  color — the lock screen gets its own accent, used consistently for the
  shield icon, submit key, and biometric link.
- **Setup flow** is a small state machine (`_SetupStage`: name → pin →
  confirmPin) reusing the same dial pad for both PIN entries — mismatch
  sends the user back to the `pin` stage with both fields cleared, rather
  than a separate confirm-field-next-to-PIN-field layout.

## Depth / "3D"

No 3D rendering engine or model assets — see DECISIONS.md for why. Instead:
`theme/tap_depth.dart` (`TapDepth`) gives tappable glass cards (document
tiles, quick actions, settings rows) a subtle press-down scale (0.97, 120ms
ease-out) for tactile feedback, and `GlassCard`'s shadow gives every card a
sense of being lifted off the gradient backdrop.

## Typography & spacing

No custom type scale — Material 3's default `TextTheme` is still used for
ordinary Material widgets (buttons, dialogs, `Switch`). Glassmorphic
screens use `TextStyle(color: colors.text)`/`colors.textMuted` instead,
since they need contrast against the current `GlassColors` set rather than
the theme's adaptive on-surface colors. Spacing uses plain
`EdgeInsets`/`SizedBox` values (16/24 as the common paddings) rather than a
token system — the app is small enough that a spacing-constants file would
be indirection without payoff.

## Layout conventions

- Every screen is its own `Scaffold` with an `AppBar`; `HomeShell` composes
  Dashboard/Documents/Settings behind a bottom `NavigationBar`, not a
  shared chrome widget. Backup is pushed from Settings, not a tab.
- Empty states: icon + title + one line of guidance, centered, inside a
  `GlassCard`. See `_EmptyState`/`_EmptyDashboard`.
- No fixed pixel widths/heights in the glassmorphic screens — `Expanded`,
  `Flexible`, `SafeArea`, and `SingleChildScrollView`/`ListView` throughout,
  so layouts adapt across phone sizes (the `GlassCard` PIN card has a
  `maxWidth: 400` cap so it doesn't stretch absurdly wide on tablets, but
  no minimum). Text sizing comes from explicit `TextStyle.fontSize`, which
  still respects the system's text-scale accessibility setting.
- Dashboard shows only document-related content (greeting, quick "Add
  document" action, stat cards, expired/expiring sections) — Backup and
  Settings are deliberately not surfaced there; they're reached from the
  Settings tab / the bell icon opens an in-app notifications sheet, not a
  settings shortcut. No app-name title in its `AppBar` either — the
  greeting card already serves that role, so a redundant "Veyra" heading
  above it was cut.
