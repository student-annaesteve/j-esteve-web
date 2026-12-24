#!/bin/sh
# Builds a self-contained copy of the site for a Paradev Page preview.
# Paradev pages block fetch(), so the 3D model and the HDR panorama are
# embedded as base64, and textures are decoded through <img> instead of
# fetch-based ImageBitmap.
# Usage: scripts/build-preview.sh <out-dir>
set -e
OUT="$1"
cd "$(dirname "$0")/.."
rm -rf "$OUT"
mkdir -p "$OUT/images"
cp index.html lamp.html "$OUT/"
cp -r vendor "$OUT/"
cp images/*.png "$OUT/images/"

# Main page: gallery room model
{
  printf 'window.ROOM_GLB_B64="'
  base64 < models/room.glb | tr -d '\n'
  printf '";\nwindow.createImageBitmap=undefined;\n'
} > "$OUT/room-data.js"
sed -i '' 's#<script type="importmap">#<script src="room-data.js"></script>\n<script type="importmap">#' "$OUT/index.html"

# Lamp page: snowy forest panorama
{
  printf 'window.PANORAMA_HDR_B64="'
  base64 < images/snowy-forest.hdr | tr -d '\n'
  printf '";\n'
} > "$OUT/panorama-data.js"
sed -i '' 's#<script type="importmap">#<script src="panorama-data.js"></script>\n<script type="importmap">#' "$OUT/lamp.html"
