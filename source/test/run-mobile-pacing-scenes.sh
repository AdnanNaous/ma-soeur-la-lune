#!/usr/bin/env bash
# Actual scene reference/new scheduling comparison on the original post renderer.
# Same imported assets, same scripted positions and frozen three-draw proof.
set -euo pipefail
: "${GODOT:?pinned Godot required}"
out="${1:?comparison output directory}"
mkdir -p "$out";out="$(realpath "$out")"
points=("900" "2300" "4940" "5040" "12000:-484")
sizes=("2048x838" "2048x838" "1600x800" "1600x800" "1600x800")
deadline=$((SECONDS+3000))
for pass in reference candidate; do
  root="$out/$pass";mkdir -p "$root";test ! -e "$root/areas.log"
  for i in "${!points[@]}"; do
    remain=$((deadline-SECONDS));((remain>0));budget=$((remain<420?remain:420))
    dir="$root/chunk-$i"; data="$dir/godot/app_userdata/Ma Sœur, la Lune"
    mkdir -p "$data";test ! -e "$data/settings.json"
    printf '%s\n' '{"cv":3,"quality":2,"fps":60,"auto":false,"cool":false,"language":"en"}' > "$data/settings.json"
    flags=();[[ "$pass" == reference ]] && flags+=(--mobile-pacing-reference)
    status=0
    XDG_DATA_HOME="$dir" LIBGL_ALWAYS_SOFTWARE=1 timeout --kill-after=15 "$budget" xvfb-run -a "$GODOT" --path project --rendering-method gl_compatibility --audio-driver Dummy --windowed --resolution "${sizes[$i]}" --fixed-fps 60 -- --compact-atlas-preview-test --lite-tail-preview-test --second-stage-scene-proof --mobile-perf-test --mobile-frame-pacing-test --frame-pacing-visual-proof --bot --seed=7 --frames=8 --at="${points[$i]}" "${flags[@]}" > "$dir/areas.log" 2>&1 || status=$?
    cat "$dir/areas.log" >> "$root/areas.log"
    test "$status" -eq 0
    if grep -E 'SCRIPT ERROR|Parse Error|missing art|compact atlas coordinate recovery|SCENE_PROOF_FAIL|REPAIR a place that never came|REPAIR loading scene' "$dir/areas.log"; then exit 1; fi
  done
done
python3 -B source/test/compare_mobile_pacing_scenes.py "$out/reference" "$out/candidate" "$out/comparison.json"
