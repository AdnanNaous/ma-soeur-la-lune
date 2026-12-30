#!/usr/bin/env bash
# Real moving, continuously rendered paired software fixture. No Android export.
set -euo pipefail
: "${GODOT:?pinned Godot 4.6.3 required}"
out="${1:?output directory}";mkdir -p "$out";out="$(realpath "$out")"
point="${PACING_POINT:-900}"
case "$point" in 900|2300) ;; *) exit 2;; esac
for lane in reference candidate; do
  dir="$out/$lane";data="$dir/godot/app_userdata/Ma Sœur, la Lune"
  mkdir -p "$data";test ! -e "$data/settings.json"
  printf '%s\n' '{"cv":3,"quality":2,"fps":60,"auto":false,"cool":false,"language":"en"}' > "$data/settings.json"
  flags=();[[ "$lane" == reference ]] && flags+=(--mobile-pacing-reference)
  status=0
  XDG_DATA_HOME="$dir" LIBGL_ALWAYS_SOFTWARE=1 timeout --kill-after=15 1800 xvfb-run -a "$GODOT" --path project --rendering-method gl_compatibility --audio-driver Dummy --windowed --resolution 2048x838 --fixed-fps 60 -- --compact-atlas-preview-test --lite-tail-preview-test --second-stage-scene-proof --mobile-perf-test --mobile-frame-pacing-test --bot --seed=7 --frames=100 --at="$point" --do=frame-pacing "${flags[@]}" > "$dir/traversal.log" 2>&1 || status=$?
  test "$status" -eq 0
  grep -Eq 'FRAME_PACING_WALK' "$dir/traversal.log"
  if grep -E 'SCRIPT ERROR|Parse Error|missing art|compact atlas coordinate recovery|frame pacing .*failed|REPAIR a place that never came|REPAIR loading scene' "$dir/traversal.log"; then exit 1; fi
  test -s "$data/shots/frame-pacing.json"
  cp "$data/shots/frame-pacing.json" "$dir/evidence.json"
done
python3 -B source/test/compare_mobile_frame_pacing.py "$out/reference/evidence.json" "$out/candidate/evidence.json" "$out/comparison.json"
