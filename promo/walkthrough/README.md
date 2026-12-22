# Savvo walkthrough video

A 96-second, 1920×1080 tour of the app: on the left, what each step does; on the right, the real app in a phone.

| File | What it is |
| --- | --- |
| `savvo-walkthrough-1080p.mp4` | The video, with voice-over |
| `savvo-walkthrough.en.srt` | English subtitles (upload to YouTube with the video) |
| `script.tsv` | The voice-over, one line per scene |
| `scenes.json` | Scene lengths and which parts of each screen recording play in them |
| `clips/` | Screen recordings from the Android emulator (made-up sample data, dark mode) |
| `audio/` | One voice line per scene |
| `src/walkthrough.html` | The left side, captions and phone frame; a pure function of `?t=` (open with `?play` to preview) |
| `build.py` | Builds everything into the video |

## Rebuild

```sh
# Voice lines (macOS voice "Rishi"; swap in your own recordings with the same names to replace it)
while IFS=$'\t' read -r id line; do say -v Rishi -r 168 -o audio/$id.aiff "$line"; done < script.tsv
python3 build.py --jobs 10      # needs ffmpeg and Google Chrome
```

To use a different voice, put one file per scene in `audio/` named after the scene id (`intro.aiff`,
`setup.aiff`…; any format ffmpeg reads, renamed to `.aiff` or with the extension changed in `build.py`). If a line
gets longer, raise that scene's `dur` in `scenes.json`.
