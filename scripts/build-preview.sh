#!/bin/sh
# Builds a self-contained copy of the site for a Paradev Page preview.
# Paradev pages block fetch(), so the 3D model is
# embedded as base64, and its textures are decoded through <img> instead of
# fetch-based ImageBitmap. Plain images load via <img> and need nothing.
# Usage: scripts/build-preview.sh <out-dir>
set -e
OUT="$1"
cd "$(dirname "$0")/.."
rm -rf "$OUT"
mkdir -p "$OUT/images"
cp index.html lamp.html "$OUT/"
cp -r vendor "$OUT/"
find images -maxdepth 1 \( -name "*.png" -o -name "*.jpg" \) -exec cp {} "$OUT/images/" \;

# Main page: gallery room model
{
  printf 'window.ROOM_GLB_B64="'
  base64 < models/room.glb | tr -d '\n'
  printf '";\nwindow.YETILAMP_OFF_B64="'
  base64 < models/yetilamp-off.glb | tr -d '\n'
  printf '";\nwindow.YETILAMP_ON_B64="'
  base64 < models/yetilamp-on.glb | tr -d '\n'
  printf '";\nwindow.createImageBitmap=undefined;\n'
} > "$OUT/room-data.js"
sed -i '' 's#<script type="importmap">#<script src="room-data.js"></script>\n<script type="importmap">#' "$OUT/index.html"
