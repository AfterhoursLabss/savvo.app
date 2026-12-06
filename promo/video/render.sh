#!/usr/bin/env bash
# Renders promo/video/src/promo.html to an MP4 with headless Chrome + ffmpeg,
# then adds the soundtrack (mux.sh).
# Every frame is promo.html?t=<seconds>; frames render in parallel.
# Usage: promo/video/render.sh [fps] [jobs]      (macOS; needs Chrome and ffmpeg)
set -euo pipefail
cd "$(dirname "$0")"
CHROME="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
FPS="${1:-30}"
JOBS="${2:-8}"
DURATION=40
PAGE="file://$PWD/src/promo.html"
FRAMES="$(mktemp -d)"
mkdir -p "$PWD/build"
OUT="$PWD/build/savvo-promo-silent.mp4"
trap 'rm -rf "$FRAMES"' EXIT

total=$((DURATION * FPS))
echo "Rendering $total frames at ${FPS} fps with $JOBS jobs…"
export CHROME PAGE FRAMES FPS
# One frame per call; kept in a helper because macOS xargs -I limits length.
seq 0 $((total - 1)) | xargs -P "$JOBS" -n 1 "$PWD/frame.sh"

missing=$(( total - $(ls "$FRAMES" | wc -l) ))
if [ "$missing" -ne 0 ]; then echo "error: $missing frames failed" >&2; exit 1; fi

echo "Encoding…"
ffmpeg -loglevel error -y -framerate "$FPS" -i "$FRAMES/f%05d.png" \
  -c:v libx264 -preset slow -crf 16 -pix_fmt yuv420p -movflags +faststart "$OUT"
echo "Silent video: $OUT"
"$PWD/mux.sh"
