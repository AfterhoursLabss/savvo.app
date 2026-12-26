#!/usr/bin/env bash
# Renders every branding image from branding/src/*.html with headless Chrome.
# Usage: branding/render.sh [name…]    (macOS; needs Google Chrome installed)
#        With names ("logo-lockup logo-animated") only those are rendered.
set -euo pipefail
cd "$(dirname "$0")"
CHROME="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
SRC="file://$PWD/src"
OUT="$PWD/export"
mkdir -p "$OUT"
ONLY=" $* "
wanted() { [[ "$ONLY" == "  " || "$ONLY" == *" $1 "* ]]; }

shot() { # name width height page[?query]
  wanted "$1" || return 0
  "$CHROME" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 \
    --allow-file-access-from-files --default-background-color=00000000 --virtual-time-budget=6000 \
    --window-size="$2,$3" --screenshot="$OUT/$1.png" "$SRC/$4" >/dev/null 2>&1
  echo "  $1.png ($2x$3)"
}

echo "Rendering to branding/export/"
shot app-icon-1024            1024 1024 icon.html
shot app-icon-rounded-1024    1024 1024 'icon.html?rounded'
shot logo-lockup              1600 480  lockup.html
shot logo-lockup-dark         1600 480  'lockup.html?dark'
shot cover-1200x630           1200 630  'scene.html?w=1200&h=630'
shot github-social-1280x640   1280 640  'scene.html?w=1280&h=640'
shot poster-1080x1920         1080 1920 'scene.html?w=1080&h=1920'

# The same picture as the Play Store's, so there's only one feature graphic.
if wanted play-feature-1024x500; then
  cp play-store/feature-graphic/feature-graphic-1024x500.png "$OUT/play-feature-1024x500.png"
  echo "  play-feature-1024x500.png (1024x500)"
fi

# Animated logo GIFs: render frames of src/logo-anim.html, then encode with ffmpeg.
anim() { # name query
  wanted "$1" || return 0
  local frames; frames=$(mktemp -d)
  local n=60   # 60 frames over the 0..0.8 part of the timeline at 25 fps (~2.4 s)
  for i in $(seq 0 $((n - 1))); do
    local t; t=$(awk "BEGIN{printf \"%.4f\", $i / ($n - 1) * 0.8}")
    "$CHROME" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 \
      --virtual-time-budget=3000 --window-size=600,600 \
      --screenshot="$frames/f$(printf %03d "$i").png" "$SRC/logo-anim.html?t=$t$2" >/dev/null 2>&1
  done
  # Hold the last frame for ~1.2 s before looping.
  for i in $(seq $n $((n + 29))); do cp "$frames/f$(printf %03d $((n - 1))).png" "$frames/f$(printf %03d "$i").png"; done
  ffmpeg -loglevel error -y -framerate 25 -i "$frames/f%03d.png" \
    -vf "scale=480:-1:flags=lanczos,split[a][b];[a]palettegen=reserve_transparent=0[p];[b][p]paletteuse=dither=sierra2_4a" \
    -loop 0 "$OUT/$1.gif"
  rm -rf "$frames"
  echo "  $1.gif (480x480, animated)"
}
anim logo-animated ''
anim logo-animated-dark '&dark'
