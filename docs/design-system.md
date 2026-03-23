# Design System

## Direction

The product uses a premium dark hospitality visual language:

- Deep layered backgrounds
- Warm amber accent
- Large rounded panels
- Serif-display headlines with clean sans body text
- Dense but readable information cards

## Tokens

Core tokens live in:

- `lib/src/theme/app_design_system.dart`

Primary groups:

- Brand: `primary`, `secondary`
- Surfaces: `scaffoldDark`, `surface`, `surfaceMuted`, `cardDark`
- Text: `textMuted`, `textSoft`
- Borders and overlays: `borderSoft`, `overlayStrong`, `overlayMedium`
- Shadows: `shadowSoft`, `shadowLight`, `shadowSubtle`

## Primitives

Reusable premium primitives live in:

- `lib/src/widgets/premium_ui.dart`

Key widgets:

- `PremiumScaffoldBackground`
- `PremiumPanel`
- `PremiumSectionHeader`
- `PremiumBadge`
- `PremiumToggleChip`

Motion primitives live in:

- `lib/src/widgets/premium_motion.dart`

Key widgets:

- `AnimatedReveal`
- `StaggeredRevealList`

## Usage Rules

- Use `PremiumScaffoldBackground` for primary premium screens.
- Use `PremiumPanel` instead of ad-hoc dark containers.
- New buttons and chips should prefer semantic tokens over raw colors.
- Avoid introducing new hard-coded hex colors unless they become tokens.
- Prefer localization keys for visible text.

## Screenshot Direction

Play Store screenshots should visually emphasize:

- Dark premium shell
- Warm accent CTAs
- Booking and map flows
- Clean card hierarchy
- High contrast section framing
