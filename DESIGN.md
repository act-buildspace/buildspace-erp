# Design system

Operate register, restrained colour. Light theme leads (workshop light); dark theme mirrors it.

## Colour (strategy: restrained, one accent)
Roles, not hues. Components use roles only (see `lib/app/theme/brand_colors.dart`).

| Role | Light | Dark |
| --- | --- | --- |
| Canvas | paper `#F6F4EF` | ink `#020816` |
| Surface | `#FFFFFF` | `#12151C` |
| Border | `#E6E3DC` | `#262A33` |
| Text | ink `#020816` | `#F2F0EA` |
| Text secondary | `#5A5F6B` (>= 4.5:1 on canvas) | `#A3A8B3` |
| Accent fill | amber `#F8B42D` with ink label (never white on amber) | same |
| Accent text/icon | amberDeep `#7A4E06` on light (contrast checked) | amber |

Status (always with label or icon): success green, warning amber, danger red, info slate. No status hue within 15 degrees of the accent hue except warning, which is a tint of amber and always carries a label.
One primary filled (amber) action per view. Everything else is outlined or text.

## Type
One family: Inter (bundled later; platform sans fallback until then). Weights 400, 500, 600 only.
Scale (size/line-height): Display 28/34, Title 20/26, Heading 16/22 (600), Body 14/20 (UI default, 16 on phone inputs), Label 13/18 (500), Caption 12/16. Letter-spacing 0 for body, -0.01em at 20 and above. Tabular figures on every count, price, and ledger column.

## Space and shape
4 px base: 4, 8, 12, 16, 24, 32, 48. Gap between groups is at least 2x the gap within a group. Radii: controls 8, cards and panels 12, sheets 16; inner radius = outer radius minus padding. Elevation is declared once: panels use a 1 px border and no shadow; menus and sheets use a soft shadow and no border. No nested cards.

## Layout (adaptive)
- Phone (<600): bottom navigation (up to 5, rest under More), single column, primary action in a thumb-reachable bottom bar, 16 px margins, safe areas respected.
- Tablet (600-1024): navigation rail, two columns where content allows.
- Desktop (>=1024): 232 px ink sidebar, content max width 1200, tables with sticky header, keyboard shortcuts for search and new.
Tables become lists on phone. Kanban is horizontal columns on desktop and a column picker with one column visible on phone.

## Components and states
Every interactive component has: default, hover (pointer only), focus (2 px amber ring, offset 2), pressed (scale 0.97, 100 ms), disabled (with reason text), loading (skeleton, not spinner, for content; inline progress for actions), error (what failed plus recovery), empty (one sentence plus the next action).
Inputs: visible label, helper text, error text below; hit area at least 44 px on phone, 40 px on desktop.
Destructive actions use undo (snackbar) where reversible, confirm dialog only where not.

## Motion
Press 100 ms ease-out; panel and sheet enter 200 ms ease-out (cubic-bezier 0.23, 1, 0.32, 1); exits are faster than enters. Transitions are interruptible. No animation for keyboard-triggered actions or on tab or list-filter changes. Reduced motion: fades only. Kanban drag uses the platform drag with a lifted shadow and a drop placeholder.

## Accessibility
Text contrast 4.5:1, large 3:1, controls boundary 3:1. Never colour alone. Semantic labels on all icon buttons. Focus order matches visual order. Text scales with system font size.

## Platform polish
Android: edge-to-edge with insets, system back honoured, status bar matches canvas. Windows: window min size 900x600, scroll bars themed, selectable text in data views, right-click and keyboard support on tables.

