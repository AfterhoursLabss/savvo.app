#!/usr/bin/env bash
# Renders the Google Play store images from src/store.html with headless Chrome, into one folder per
# Play Console section. Usage: branding/play-store/render.sh   (macOS; needs Google Chrome and sips)
set -euo pipefail
cd "$(dirname "$0")"
CHROME="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
PAGE="file://$PWD/src/store.html"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# Each picture gets its own browser profile, so four can be drawn at once.
shot() { # out width height id
  while [ "$(jobs -rp | wc -l)" -ge 4 ]; do sleep 0.1; done
  ( "$CHROME" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 \
      --allow-file-access-from-files --virtual-time-budget=3000 --user-data-dir="$TMP/$4" \
      --window-size="$2,$3" --screenshot="$PWD/$1" "$PAGE?id=$4" >/dev/null 2>&1
    echo "  $1 ($2x$3)" ) &
}

echo "Feature graphic"
shot feature-graphic/feature-graphic-1024x500.png 1024 500 feature

echo "App icon"
sips -z 512 512 ../export/app-icon-1024.png --out app-icon/app-icon-512.png >/dev/null
echo "  app-icon/app-icon-512.png (512x512)"

echo "Phone (9:16)"
shot phone/01-payments-logged.png      1080 1920 phone-1
shot phone/02-insights.png             1080 1920 phone-2
shot phone/03-noticed.png             1080 1920 phone-3
shot phone/04-recaps.png              1080 1920 phone-4
shot phone/05-activity.png             1080 1920 phone-5
shot phone/06-categories.png           1080 1920 phone-6
shot phone/07-privacy.png              1080 1920 phone-7
shot phone/08-dark-mode.png            1080 1920 phone-8

echo "7-inch tablet (9:16)"
shot tablet-7in/01-payments-logged.png 1440 2560 tablet-1
shot tablet-7in/02-insights.png        1440 2560 tablet-2
shot tablet-7in/03-activity.png        1440 2560 tablet-3
shot tablet-7in/04-recaps.png          1440 2560 tablet-4

echo "10-inch tablet (9:16)"
shot tablet-10in/01-payments-logged.png 1800 3200 tablet10-1
shot tablet-10in/02-insights.png        1800 3200 tablet10-2
shot tablet-10in/03-activity.png        1800 3200 tablet10-3
shot tablet-10in/04-recaps.png         1800 3200 tablet10-4

echo "Foldable"
shot foldable/01-unfolded-1x1.png      1800 1800 fold-1
shot foldable/02-unfolded-4x3.png      2400 1800 fold-2
shot foldable/03-outer-10x16.png       1200 1920 fold-3
shot foldable/04-unfolded-4x3.png      2400 1800 fold-4
wait
