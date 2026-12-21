# Design assets

Sources, recipes, drafts and store art for Ticker's graphics. Nothing here is part
of the build. The rules are in `STANDARDS.md`, under "Design assets".

## Graphics

One row per shipped graphic.

| Graphic | Ships as | Source | Tool and version | How to regenerate |
|---|---|---|---|---|
| App icon | `Ticker Icon.png` in `Ticker/Assets.xcassets/AppIcon.appiconset/` and `Ticker Watch App/Assets.xcassets/AppIcon.appiconset/` (the same file in both) | `app-icon/ticker-icon.pxd` | Pixelmator Pro (version not recorded) | Open the `.pxd`, export a 1024×1024 PNG, and copy it over the PNG in both asset catalogs |

The icon is a flat PNG rather than an Icon Composer `AppIcon.icon`. That's a recorded
exception in `CLAUDE.md` until the icon is rebuilt.

## Decisions

Which exploration became each shipped graphic, newest first.

- 2026-03-12: the app icon was made as `Ticker Icon.pxd`, renamed `app-icon/ticker-icon.pxd`
  on 2026-12-20. No explorations were kept.

## Store and site art

None yet.

## Licensing

`LICENSE` doesn't cover this artwork (see its "Artwork" paragraph). The app icon is
original: its figure resembles the SF Symbols `figure.*` style but wasn't taken or traced
from a symbol. Details in `app-icon/notes.md`.
