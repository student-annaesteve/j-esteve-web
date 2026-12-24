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

# The Yeti Lamp is meshopt-compressed, and meshopt needs WebAssembly, which the
# Paradev page CSP blocks. For the preview, write an uncompressed copy with the
# fur thinned to 30% so it stays a reasonable size.
TMP="$(mktemp -d)"; LAMP="$TMP/yetilamp.glb"
npx -y @gltf-transform/cli@4.1.1 simplify --ratio 0.3 --error 0.01 models/yetilamp.glb "$LAMP" >/dev/null
# The studio behind the artist's wall: same model, just written without meshopt.
STUDIO="$TMP/studio.glb"
npx -y @gltf-transform/cli@4.1.1 simplify --ratio 1 --error 0 models/studio.glb "$STUDIO" >/dev/null

# Main page: gallery room model
{
  printf 'window.ROOM_GLB_B64="'
  base64 < models/room.glb | tr -d '\n'
  printf '";\nwindow.YETILAMP_B64="'
  base64 < "$LAMP" | tr -d '\n'
  printf '";\nwindow.STUDIO_B64="'
  base64 < "$STUDIO" | tr -d '\n'
  printf '";\nwindow.createImageBitmap=undefined;\n'
} > "$OUT/room-data.js"
rm -rf "$TMP"
sed -i '' 's#<script type="importmap">#<script src="room-data.js"></script>\n<script type="importmap">#' "$OUT/index.html"
