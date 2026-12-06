#!/usr/bin/env bash
# Renders src/rebrand.html (10 s, 1920x1080) to savvo-rebrand-1080p.mp4 with
# headless Chrome + ffmpeg, frame by frame (reuses ../video/frame.sh).
# Usage: promo/rebrand/render.sh [fps] [jobs]      (macOS; needs Chrome and ffmpeg)
set -euo pipefail
cd "$(dirname "$0")"
CHROME="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
FPS="${1:-30}"
JOBS="${2:-8}"
DURATION=10
PAGE="file://$PWD/src/rebrand.html"
FRAMES="$(mktemp -d)"
trap 'rm -rf "$FRAMES"' EXIT

total=$((DURATION * FPS))
echo "Rendering $total frames at ${FPS} fps with $JOBS jobs…"
export CHROME PAGE FRAMES FPS
seq 0 $((total - 1)) | xargs -P "$JOBS" -n 1 "$PWD/../video/frame.sh"

missing=$(( total - $(ls "$FRAMES" | wc -l) ))
if [ "$missing" -ne 0 ]; then echo "error: $missing frames failed" >&2; exit 1; fi

ffmpeg -loglevel error -y -framerate "$FPS" -i "$FRAMES/f%05d.png" \
  -c:v libx264 -preset slow -crf 16 -pix_fmt yuv420p -movflags +faststart savvo-rebrand-1080p.mp4
echo "Video: $PWD/savvo-rebrand-1080p.mp4"
