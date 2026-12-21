# LifeOS Design System

A calm, dark-first visual system designed so a user understands their day within 3 seconds.

## 1. Color Tokens (`lib/core/theme/app_colors.dart`)

| Token | Hex | Usage |
|---|---|---|
| `darkBackground` | `#0E0F13` | Screen canvas |
| `darkSurface` / `darkCard` | `#16181F` | Flat card & sheet surface (1px border, zero gradients/glow) |
| `darkCardElevated` | `#1E212B` | Raised inputs, nested containers |
| `darkBorder` | `#2A2E3A` | 1px hairline border |
| `darkTextPrimary` | `#F2F3F5` | Headings & primary body |
| `darkTextSecondary` | `#9AA0AE` | Captions, times, metadata |
| `darkTextTertiary` | `#6B7180` | Disabled, completed strikethrough |
| `primary` | `#7C8CFF` | Primary actions, active selections, progress ring stroke |
| `success` / `successMuted` | `#4ADE80` / 12% | Completion & positive trends |
| `warning` / `warningMuted` | `#FBBF24` / 12% | Caution / soft limits |
| `danger` / `dangerMuted` | `#F87171` / 12% | Destructive actions & urgent alerts |

### Muted Categories (`AppCategory`)
Used **only** as a 4px dot or 3px left accent edge—never as full card backgrounds:
- `Work` (`#7C8CFF`), `Health` (`#5EC29A`), `Learning` (`#E0A96D`), `Meals` (`#D98A6C`), `Sleep` (`#9B8CE8`), `Personal` (`#73B3D9`).

## 2. Typography (`lib/core/theme/app_typography.dart`)
Single family: **Plus Jakarta Sans**.
- `display`: `28 / 34`, semibold — screen titles & greeting
- `title`: `18 / 24`, semibold — card & section headers
- `body`: `15 / 22`, regular — row titles & copy
- `caption`: `12 / 16`, medium, secondary color — times, labels, metadata
- `tabular(style)`: applies `FontFeature.tabularFigures()` to all times and counts.

## 3. Spacing, Radii & Tap Targets (`lib/core/theme/app_tokens.dart`)
- **4px base grid**: `4, 8, 12, 16, 20, 24, 32`
- Screen horizontal padding: `20px` (`AppSpacing.screenHorizontal`)
- Gap between cards: `12px` (`AppSpacing.cardGap`)
- Card inner padding: `16px` (`AppSpacing.cardPadding`)
- Radii: `16px` cards (`AppRadius.card`), `12px` inner elements (`AppRadius.inner`), `999px` pills/chips (`AppRadius.pill`)
- Minimum tap target: `44px` (`AppSpacing.minTapTarget`)

## 4. Reusable Components (`lib/core/widgets/design_system.dart`)
- `AppCard`: flat surface, 1px hairline border, 16px radius, optional header & 3px left accent edge.
- `SectionHeader`: title + optional trailing action + 12px bottom gap.
- `ProgressRing`: `ProgressRing.header` (44px) and `ProgressRing.card` (56px), animated (respecting `disableAnimations`), tabular counts.
- `AppFilterChip` & `AppFilterChipRow`: fixed 36px height, pill radius, never truncates text, horizontal scroll with fade edge.
- `TimeBlockRow`: left tabular time, 4px category dot, title, single trailing widget.
- `AppEmptyState`: icon, one line of copy, one action button.
