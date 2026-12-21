# App icon notes

## Source

- Shipped: `Ticker/AppIcon.icon`, an Icon Composer file (Xcode 27.3) used by both the iOS app
  and the watch app, covering the square shape and the watchOS circle.
- Its two layers are SVGs exported from `ticker-icon.pxd` with Pixelmator Pro 3.8:
  `ticker-pushup.svg` (the figure) and `ticker-hexagon.svg`. Copies of both are at the top of
  this folder. `ticker-background.svg` and `ticker-icon.svg` are exports too, but the shipped
  icon doesn't use them: the background is a fill in Icon Composer.
- The `.pxd` was committed on 2024-09-14 (`8a5460d`) and updated on 2026-12-20 for the
  rebuild. Until 2026-12-20 the app shipped a flat 1024×1024 PNG exported from it.

## Provenance

The figure is original artwork. It was made from four rounded bars arranged to look like
a figure, in a style similar to the SF Symbols `figure.*` symbols, but it wasn't taken,
traced or adapted from any SF Symbol. Confirmed by the author on 2026-12-20.

This answers B4 in `docs/app-store-readiness.md` (2026-12-09), which asked whether the
figure was taken or traced from an SF Symbol and concluded "If it is original, nothing to
do." The SF Symbols license also covers glyphs confusingly similar to symbols, so keep the
figure visibly its own design (four bars, not a symbol's head-and-limbs shapes).

## Shipped design

`Ticker/AppIcon.icon` is draft d, chosen on 2026-12-20. Draft d started as a copy of draft c
(`explorations/ticker-icon-c.icon`) and changes only colors, opacity and translucency, for
contrast. The layers, their scale (0.85) and the shadows are the same as c's.

The table gives the shipped icon's (draft d's) settings, with c's value where d differs.
d stores every color as `srgb:`; c stored its Tinted whites as `extended-srgb:` (the same
color).

| Appearance | Part | Shipped (d) | Draft c, if different |
|---|---|---|---|
| Default | Background | Automatic gradient from `#3DD34E` | `#269739` |
| Default | Hexagon | `#1A6A9F` (from the SVG) | |
| Default | Figure | `#383A3E` (from the SVG) | |
| Dark | Background | System dark | |
| Dark | Hexagon | Automatic gradient from `#4F9BD9` | `#1A6A9F` |
| Dark | Figure | `#D9DCE1` | `#8D929C` |
| Dark | Translucency | Figure 0.05, hexagon 0.1 | Figure 0.15, hexagon 0.25 |
| Tinted | Hexagon | White, 85% opacity, translucency 0.2 | 55% opacity, translucency 0.45 |
| Tinted | Figure | White | |

Contrast (WCAG) of the shipped icon, with c's in brackets:

- Default, on the green: hexagon 3.0:1 (1.5:1), figure 5.8:1 (3.0:1).
- Dark, on near-black: hexagon 5.7:1 (2.9:1), figure 12.4:1 (5.5:1).

Both layers have glass off.

## Explorations

In `explorations/`, kept as finalists:

- `ticker-icon.icon` (with `ticker-icon.json`): first pass. The background was an SVG layer
  over a blue fill, so it ignored Dark mode and showed a blue ring in the watch circle.
- `ticker-icon-a.icon` (and the earlier `ticker-icon-option-a.json`): white figure and white
  glass hexagon. Strong in every appearance, but furthest from the icon's blue-and-gray
  palette. Colors stored as `extended-srgb:`.
- `ticker-icon-b.icon` (same as `ticker-icon-option-b.json`): dark green hexagon on light
  green. Good, but lost the blue hexagon. Colors stored as `extended-srgb:`.
- `ticker-icon-c.icon`: closest to the original. Lost to d only on contrast: its darker green
  gave the hexagon 1.5:1 in Default, and the dark blue and mid-gray were dim in Dark mode.
