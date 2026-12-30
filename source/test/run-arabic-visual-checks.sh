#!/usr/bin/env bash
set -euo pipefail
repo="$(cd "$(dirname "$0")/../.." && pwd)"
engine="${GODOT:-godot}"
dest="${1:?output folder}"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/fonts" "$tmp/tex" "$tmp/.data" "$tmp/.config" "$tmp/.cache" "$dest"
cp -a "$repo/project/project.godot" "$repo/project/Main.tscn" "$repo/project/look.tscn" "$repo/project"/icon*.png "$repo/project/scripts" "$repo/project/shaders" "$repo/project/data" "$tmp/"
cp "$repo/project/fonts/"*.ttf "$tmp/fonts/"
for f in "$repo/project/tex"/po_watchman*.png "$repo/project/tex/noise.png" "$repo/project/tex/gobo.png"; do [[ ! -f "$f" ]] || cp "$f" "$tmp/tex/"; done
cp "$repo/source/test/TestArabicVisual.gd" "$tmp/"
printf '[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://TestArabicVisual.gd" id="1"]\n[node name="ArabicVisual" type="Node"]\nscript = ExtResource("1")\n' > "$tmp/TestArabicVisual.tscn"
export XDG_CACHE_HOME="$tmp/.cache" XDG_DATA_HOME="$tmp/.data" XDG_CONFIG_HOME="$tmp/.config"
"$engine" --headless --path "$tmp" --editor --import --quit > "$dest/import.log" 2>&1
if grep -E 'SCRIPT ERROR:|Parse Error|Compile Error' "$dest/import.log"; then exit 1; fi
for size in 1280x720 1536x648; do
  mkdir -p "$dest/$size"
  LIBGL_ALWAYS_SOFTWARE=1 timeout 120 xvfb-run -a -s "-screen 0 1920x1080x24" "$engine" --path "$tmp" --rendering-method gl_compatibility --audio-driver Dummy --resolution "$size" res://TestArabicVisual.tscn -- --control-safety --out="$dest/$size" > "$dest/$size/run.log" 2>&1
  grep -Eq 'ARABIC_VISUAL_CONTROLS_CHECKS=[0-9]+ FAILURES=0' "$dest/$size/run.log"
  if grep -Eq 'SCRIPT ERROR:|Parse Error|Compile Error' "$dest/$size/run.log"; then exit 1; fi
  [[ "$(find "$dest/$size" -maxdepth 1 -name '*.png' | wc -l)" == 6 ]]
done
