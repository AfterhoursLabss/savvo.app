# Promo video

`savvo-promo-1080p.mp4`: a 40-second, 1920×1080 launch video for the X/Twitter thread, with an original
soundtrack and sound effects (H.264 + AAC stereo, about -16 LUFS).

## Storyboard

| Time | Scene | On screen |
| --- | --- | --- |
| 0–5 s | The problem | "₹20 chai." The usual form (amount, category, date) gets struck out. "For every chai? Nope." |
| 5–9.5 s | Reveal | The eye logo blinks, then *savvo · Get savvy with your money* "Not another expense tracker. One that tracks itself." |
| 9.5–16.5 s | How it works | A bank SMS arrives, a mint scan reads it, and amount, payee, category and date fly into the phone as a new row. |
| 16.5–21.5 s | Privacy | "No servers. No login. No bank access." "Your data never leaves your phone." |
| 21.5–27 s | Savvo noticed | The Heads up, Nice and Tip tiles from the app. |
| 27–31 s | Export | Excel and PDF reports. "For taxes, or splitting rent with roommates." |
| 31–34 s | Teaser | "One more thing." A locked, blurred card. "Coming soon." |
| 34–40 s | End card | Logo, tagline, github.com/AfterhoursLabss/savvo.app, "Star it on GitHub". |

## Sound

**Use a real track for the final cut.** Code-synthesised music can't reach a cinematic or Hans Zimmer
standard. Pick an epic trailer track that is licensed for commercial use, then run:

```sh
promo/video/mux.sh path/to/track.mp3              # auto-finds the drop and lands it on the logo (5 s)
promo/video/mux.sh path/to/track.mp3 --drop 62.4  # or say where the drop is in the track
```

`mux.sh` does the following:
- trims 40 s around the drop and fades it in and out
- masters the music to -14 LUFS
- lays Savvo's UI sounds on top (`audio/soundtrack.mjs --sfx-only`: SMS ding, pops, the "logged" chime,
  ticks)

The free sources below are good for this. Check each track's licence before posting.
- **Pixabay Music:** free for commercial use, no attribution needed. Search "epic cinematic trailer",
  "epic hybrid orchestral" or "trailer braam".
- **YouTube Audio Library:** filter by "Cinematic" or "Dramatic"; some tracks need a credit line.
- **Uppbeat:** the free tier needs a credit.

`promo/video/mux.sh` with no file falls back to the synthesised soundtrack in `audio/soundtrack.mjs`.

## Design

It uses the app's own design system: Poppins (from `promo/fonts`; the app itself has moved to Tenor Sans and Figtree), Mint `#A8E6CF`, Deep Mint `#17785A`,
Forest `#0F3D2E`, the pastel tiles, the eye logo, the glass cards, the money in/out arrows and the
Savvo noticed tile gradients.

## Edit and re-render

- `src/promo.html` is the whole video. Each frame is a pure function of `?t=<seconds>`.
- Open `src/promo.html?play` in Chrome to watch it in real time, or `?t=12.5` to see one frame.
- Copy and timings live in the `render()` function, one block per scene.
- Render with `promo/video/render.sh [fps=30] [jobs=8]`. It needs Google Chrome, Node and ffmpeg and takes
  about 9 minutes. It writes the silent video to `build/` and then runs `mux.sh`.
- To change only the sound, run `promo/video/mux.sh [track]`. It takes a few seconds, with no re-render.
  SFX times mirror the scene times in `src/promo.html`, so change both together.
