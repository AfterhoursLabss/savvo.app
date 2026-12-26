# Savvo branding

Source brand board: [Brand board](https://claude.ai/artifact/RZ7o5JQJSV5ZxG3q2wc3da).

![Cover](export/cover-1200x630.png)

## The mark

The rising tick: a coin cut by one line that dips and then climbs. It reads as a check mark (every payment
noticed and logged) and as a chart going up (your money under control). Mint top, Deep Mint bottom, with a
clear gap between them so it works on any background.

| File | Use |
| --- | --- |
| `logo/savvo-mark.svg` | Default: on white or light grey |
| `logo/savvo-mark-on-mint.svg` | On mint (the app icon): white top half |
| `logo/savvo-mark-dark.svg` | On Ink / dark backgrounds |
| `logo/savvo-mark-mono.svg` | One colour (`currentColor`, top at 40%): themed Android icon, stamps |
| `export/logo-lockup.png`, `export/logo-lockup-dark.png` | Mark + "savvo" wordmark + descriptor |

Wordmark: "savvo", lowercase, Tenor Sans, tracking −1% (the two v's never touch). Everything else is Figtree; both
fonts are read from `assets/fonts/`.

Descriptor: **UPI expense tracker**, set beside the wordmark after a thin Deep Mint rule (`.descriptor` in
`src/brand.css`), so the name always comes with what the app does. Store title: "Savvo: UPI Expense Tracker".

**Clear space:** keep at least a quarter of the coin's width free around the mark. **Minimum size:** 20 px tall.
**Don't:** recolour outside the palette, add gradients, stretch, or put pastel text on white.

## Palette

| Name | Hex | Role |
| --- | --- | --- |
| Mint | `#A8E6CF` | Brand fill, icon, highlights |
| Deep Mint | `#17785A` | Text, buttons, the mark |
| Forest | `#0F3D2E` | Headlines on mint |
| Ink | `#1C1C1E` | Text, dark icon |
| Peach / Lavender / Sky / Butter | `#FFD6BA` `#CDB4F6` `#BFE3FF` `#FFF1B8` | Category tiles, decoration |

## Exports (`export/`)

| File | Size | Where |
| --- | --- | --- |
| `app-icon-1024.png` | 1024² | App Store, Play Store listing icon (resize to 512²) |
| `app-icon-rounded-1024.png` | 1024² | Docs, website, social avatars |
| `cover-1200x630.png` | 1200×630 | README header, Open Graph / link previews. This, the GitHub preview and the poster are all `src/scene.html` |
| `github-social-1280x640.png` | 1280×640 | GitHub → Settings → Social preview |
| `play-feature-1024x500.png` | 1024×500 | Copy of `play-store/feature-graphic/`, kept here so every size is in one place |
| `poster-1080x1920.png` | 1080×1920 | Portrait poster: stories, launch posts, Play promo |
| `logo-animated.gif`, `logo-animated-dark.gif` | 480², looping | Animated logo (same motion as the in-app launch intro) |

## Regenerating

Everything in `export/` is rendered from the HTML in `src/` with headless Chrome:

```sh
branding/render.sh
```

Rendering takes about 2 minutes (the GIFs are 60 frames each, encoded with ffmpeg).
Edit `src/*.html` (shared styles in `src/brand.css`, the mark in `src/mark.js`), then re-run.
App icons in `android/` and `ios/` are generated from `export/app-icon-1024.png` (see `tool/make_icons.sh`).

## Google Play store images

The store listing images (feature graphic, 512 icon, phone, 7-inch tablet and foldable screenshots) live in
`play-store/`, one folder per Play Console field. See `play-store/README.md`.
