#!/usr/bin/env bash
# Adds sound to build/savvo-promo-silent.mp4 -> savvo-promo-1080p.mp4.
#
#   promo/video/mux.sh                         # synthesised soundtrack (fallback)
#   promo/video/mux.sh path/to/track.mp3       # a licensed music track
#   promo/video/mux.sh track.mp3 --drop 62.4   # align the track's 62.4 s to the logo
#
# With a track: finds its biggest drop (largest rise in loudness) and lines it up
# with the logo reveal at 5 s, unless --drop says where the drop is. Fades in and
# out, masters the music to -14 LUFS and lays Savvo's UI sounds (SMS ding, pops,
# chimes, ticks) quietly on top. render.sh calls this with no arguments.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
VIDEO=build/savvo-promo-silent.mp4
OUT=savvo-promo-1080p.mp4
LOGO_AT=5.0            # where the first drop should land in the video
LEN=40

TRACK="${1:-}"
DROP=""
if [ "${2:-}" = "--drop" ]; then DROP="${3:?--drop needs seconds}"; fi

if [ -z "$TRACK" ]; then
  node audio/soundtrack.mjs build/soundtrack.wav
  ffmpeg -loglevel error -y -i "$VIDEO" -i build/soundtrack.wav -map 0:v -map 1:a -c:v copy \
    -af "loudnorm=I=-14:TP=-1.0:LRA=11" -c:a aac -b:a 256k -ar 48000 -shortest -movflags +faststart "$OUT"
  echo "Done (synth soundtrack): $PWD/$OUT"
  exit 0
fi

[ -f "$TRACK" ] || { echo "No such file: $TRACK" >&2; exit 1; }

if [ -z "$DROP" ]; then
  # Momentary loudness every 100 ms -> biggest jump (next 1.5 s vs previous 3 s).
  DROP=$(ffmpeg -hide_banner -nostats -i "$TRACK" -af ebur128=metadata=1,ametadata=print:key=lavfi.r128.M -f null - 2>&1 \
    | python3 -c '
import sys, re
ts, ms = [], []
t = None
for line in sys.stdin:
    m = re.search(r"pts_time:([\d.]+)", line)
    if m: t = float(m.group(1)); continue
    m = re.search(r"lavfi.r128.M=(-?[\d.]+)", line)
    if m and t is not None: ts.append(t); ms.append(max(float(m.group(1)), -60.0))
if not ts: print("0"); sys.exit()
dur = ts[-1]; best, at = -1e9, 0.0
for i, t in enumerate(ts):
    if t < 6 or t > dur - 30: continue          # leave room for 35 s after the drop
    before = [m for tt, m in zip(ts, ms) if t - 3 <= tt < t]
    after = [m for tt, m in zip(ts, ms) if t <= tt < t + 1.5]
    if not before or not after: continue
    if min(before) < -40: continue   # music starting after silence is not a drop
    jump = sum(after) / len(after) - sum(before) / len(before)
    if jump > best: best, at = jump, t
print(f"{at:.2f}")
')
  echo "Detected drop at ${DROP}s in $(basename "$TRACK")"
fi

START=$(python3 -c "print(f'{max(0.0, $DROP - $LOGO_AT):.2f}')")
echo "Using the track from ${START}s (drop lands on the logo at ${LOGO_AT}s)"

node audio/soundtrack.mjs --sfx-only build/ui.wav
ffmpeg -loglevel error -y -i "$VIDEO" -ss "$START" -t "$LEN" -i "$TRACK" -i build/ui.wav \
  -filter_complex "
    [1:a]aresample=48000,aformat=channel_layouts=stereo,
         afade=t=in:st=0:d=0.6,afade=t=out:st=$((LEN - 3)):d=3,
         loudnorm=I=-14:TP=-1.5:LRA=11[m];
    [2:a]volume=0.55[s];
    [m][s]amix=inputs=2:normalize=0,alimiter=limit=0.89[a]" \
  -map 0:v -map "[a]" -c:v copy -c:a aac -b:a 256k -ar 48000 -shortest -movflags +faststart "$OUT"
echo "Done: $PWD/$OUT"
