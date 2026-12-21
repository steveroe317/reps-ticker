# Design assets

Sources, recipes, drafts and store art for Ticker's graphics. Nothing here is part
of the build. The rules are in `STANDARDS.md`, under "Design assets".

## Graphics

One row per shipped graphic.

| Graphic | Ships as | Source | Tool and version | How to regenerate |
|---|---|---|---|---|
| App icon | `Ticker/AppIcon.icon`, used by both the iOS app and the watch app | The `.icon` itself. Its layers, `ticker-hexagon.svg` and `ticker-pushup.svg`, are exported from `app-icon/ticker-icon.pxd` | Icon Composer (Xcode 27.3); Pixelmator Pro 3.8 for the `.pxd` and SVG exports | Edit `Ticker/AppIcon.icon` in Icon Composer. To change a shape, edit the `.pxd`, export the layer as SVG, and replace the file in `Ticker/AppIcon.icon/Assets/` |

## Decisions

Which exploration became each shipped graphic, newest first.

- 2026-12-20: the app icon is draft d, rebuilt in Icon Composer from the `.pxd`'s shapes. It
  started as a copy of draft c (`app-icon/explorations/ticker-icon-c.icon`) with higher-contrast
  colors. It replaced the flat PNG icon made in 2024. The changes from c, and why the other
  drafts lost, are in `app-icon/notes.md`.

## Store and site art

None yet.

## Licensing

`LICENSE` doesn't cover this artwork (see its "Artwork" paragraph). The app icon is
original: its figure resembles the SF Symbols `figure.*` style but wasn't taken or traced
from a symbol. Details in `app-icon/notes.md`.
