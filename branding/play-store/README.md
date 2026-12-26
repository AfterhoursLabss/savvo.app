# Google Play store images

Ready to upload. Every image is drawn around a real screen from the app, captured on Android emulators with
made-up sample data (`src/screens/`). Re-render everything with `./render.sh` (macOS, Google Chrome).

| Folder | Play Console field | Files | Size |
| --- | --- | --- | --- |
| `app-icon/` | App icon | 1 | 512 × 512 |
| `feature-graphic/` | Feature graphic | 1 | 1024 × 500 |
| `phone/` | Phone screenshots (2–8) | 8 | 1080 × 1920 (9:16) |
| `tablet-7in/` | 7-inch tablet screenshots | 4 | 1440 × 2560 (9:16) |
| `tablet-10in/` | 10-inch tablet screenshots | 4 | 1800 × 3200 (9:16) |
| `foldable/` | Foldable screenshots (3–8) | 4 | 1:1 unfolded, 4:3 unfolded, 10:16 outer, 4:3 unfolded |

Upload in file-name order; the first two phone shots matter most, since Play shows them before anyone scrolls.

To change a caption, edit `SHOTS` in `src/store.html` and run `./render.sh`. To change a screen, capture a new
PNG into `src/screens/` with the same name (status bar in demo mode: 9:41, full Wi-Fi, no notifications).

The recaps image uses real cards exported from the app (`src/screens/card-*.png`), cut above the strip with the store
link, to keep store badges and "get it" wording out of the listing's images.
