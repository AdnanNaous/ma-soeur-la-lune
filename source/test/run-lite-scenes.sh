#!/usr/bin/env bash
# Actual old-phone-quality route plus targeted high-detail shadow/water checks.
set -euo pipefail
: "${GODOT:?pinned Godot}"
mode="${1:?low or high}"; out="${2:?output}"
if [[ "$mode" == low ]]; then
  quality=1
  chunks=("900,2300,4500,4940,5040" "6300,7430,12000:-484" "21000:-4,23300:-4" "28040:-4" "31300:-474" "36200:-4,39120:-160" "42700:-4,46600:-4" "53200:-4,54950:-740" "56300:-1466,61200:-4" "70400:-4,78200:-4")
  low=(--lite-proof-low)
  deadline=$((SECONDS+2400))
elif [[ "$mode" == high ]]; then
  quality=4
  chunks=("4940" "5040" "12000:-484" "36200:-4" "61200:-4")
  low=()
  deadline=$((SECONDS+1500))
else exit 2; fi
mkdir -p "$out";out="$(realpath "$out")"
test ! -e "$out/areas.log"
for i in "${!chunks[@]}"; do
  remaining=$((deadline-SECONDS));((remaining>0))
  budget=$((remaining<480?remaining:480))
  dir="$out/chunk-$i";data="$dir/godot/app_userdata/Ma Sœur, la Lune"
  mkdir -p "$data";test ! -e "$data/settings.json"
  printf '{"cv":3,"quality":%d,"fps":60,"auto":false,"cool":false,"language":"en"}\n' "$quality" > "$data/settings.json"
  status=0
  XDG_DATA_HOME="$dir" LIBGL_ALWAYS_SOFTWARE=1 timeout --kill-after=15 "$budget" xvfb-run -a "$GODOT" --path project --rendering-method gl_compatibility --audio-driver Dummy --windowed --resolution 640x360 --fixed-fps 60 -- --compact-atlas-preview-test --lite-tail-preview-test "${low[@]}" --second-stage-scene-proof --bot --frames=8 --at="${chunks[$i]}" > "$dir/areas.log" 2>&1 || status=$?
  printf 'CHUNK %s status=%s points=%s\n' "$i" "$status" "${chunks[$i]}" >> "$out/areas.log"
  cat "$dir/areas.log" >> "$out/areas.log"
  test "$status" -eq 0
  if grep -E "SCRIPT ERROR|Parse Error|missing art|Lite texture manifest mismatch|compact atlas coordinate recovery|SCENE_PROOF_FAIL|REPAIR a place that never came|REPAIR loading scene" "$dir/areas.log"; then exit 1; fi
done
python3 -B source/test/verify_lite_scenes.py "$mode" "$out"
