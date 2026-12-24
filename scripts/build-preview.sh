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
# There are two lamps (switched off and on), both thinned the same way.
TMP="$(mktemp -d)"
for state in off on; do
  npx -y @gltf-transform/cli@4.1.1 simplify --ratio 0.3 --error 0.01 "models/yetilamp-$state.glb" "$TMP/yetilamp-$state.glb" >/dev/null
done
# The studio behind the artist's wall: same model, just written without meshopt.
npx -y @gltf-transform/cli@4.1.1 simplify --ratio 1 --error 0 models/studio.glb "$TMP/studio.glb" >/dev/null
# The 3D printer in the studio: thinned to half, without meshopt.
npx -y @gltf-transform/cli@4.1.1 simplify --ratio 0.5 --error 0.001 models/printer.glb "$TMP/printer.glb" >/dev/null

# Main page: gallery room model
{
  printf 'window.ROOM_GLB_B64="'
  base64 < models/room.glb | tr -d '\n'
  printf '";\nwindow.YETILAMP_OFF_B64="'
  base64 < "$TMP/yetilamp-off.glb" | tr -d '\n'
  printf '";\nwindow.YETILAMP_ON_B64="'
  base64 < "$TMP/yetilamp-on.glb" | tr -d '\n'
  printf '";\nwindow.STUDIO_B64="'
  base64 < "$TMP/studio.glb" | tr -d '\n'
  printf '";\nwindow.PRINTER_B64="'
  base64 < "$TMP/printer.glb" | tr -d '\n'
  printf '";\nwindow.SKATE_B64="'
  base64 < models/skateboard.glb | tr -d '\n'
  printf '";\nwindow.SEWING_B64="'
  base64 < models/sewing-machine.glb | tr -d '\n'
  printf '";\nwindow.IMAC_B64="'
  base64 < models/imac.glb | tr -d '\n'
  printf '";\nwindow.createImageBitmap=undefined;\n'
} > "$OUT/room-data.js"
rm -rf "$TMP"
sed -i '' 's#<script type="importmap">#<script src="room-data.js"></script>\n<script type="importmap">#' "$OUT/index.html"
