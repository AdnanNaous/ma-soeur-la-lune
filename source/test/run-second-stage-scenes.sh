#!/usr/bin/env bash
# Render all 20 existing release-checkpoint areas on real Mesa GL, with isolated saves.
# Chunk the worlds to bound software-renderer stalls without weakening actual capture requirements.
set -euo pipefail
chunks=(
  # First eight captures are measured at 11.6–37.8s per scene on CI.
  "900,2300,4500,6300,7430"
  "12000:-484,21000:-4,23300:-4"
  # Isolate the heavy house and next room; later, unmeasured points are pairs.
  "28040:-4"
  "31300:-474"
  "36200:-4,39120:-160"
  "42700:-4,46600:-4"
  "53200:-4,54950:-740"
  "56300:-1466,61200:-4"
  "70400:-4,78200:-4"
)
if [[ "${1:-}" == --print-plan ]]; then
  printf '%s\n' "${chunks[@]}"
  exit 0
fi
: "${GODOT:?path to pinned Godot}"
out="${1:?evidence output directory}"
mkdir -p "$out"
out="$(realpath "$out")"
test ! -e "$out/areas.log"
# The job retains its 120-minute cap. Bound each complete 20-point sweep
# to 35 minutes and each independent renderer process to at most 420s.
# Later pairs can spend up to 2*180s at proof time, leaving 60s for setup.
readonly CHUNK_MAX_SECONDS=420
readonly SWEEP_MAX_SECONDS=2100
sweep_deadline=$((SECONDS+SWEEP_MAX_SECONDS))
for i in "${!chunks[@]}"; do
  remaining=$((sweep_deadline-SECONDS))
  if (( remaining <= 0 )); then
    echo "SCENE_PROOF_FAIL sweep deadline exceeded" >> "$out/areas.log"
    exit 1
  fi
  budget=$(( remaining < CHUNK_MAX_SECONDS ? remaining : CHUNK_MAX_SECONDS ))
  dir="$out/chunk-$i"
  mkdir -p "$dir"
  # Pin Ultra only for this disposable visual fixture. Desktop autodetection may select Potato on Mesa.
  data_dir="$dir/godot/app_userdata/Ma Sœur, la Lune"
  mkdir -p "$data_dir"
  test ! -e "$data_dir/settings.json"
  printf '%s\n' '{"cv":3,"quality":4,"fps":60,"auto":false,"cool":false,"language":"en"}' > "$data_dir/settings.json"
  # Streaming/room readiness is still checked in Shots.gd after arriving and after the real draw.
  status=0
  XDG_DATA_HOME="$dir" LIBGL_ALWAYS_SOFTWARE=1 timeout --kill-after=15 "$budget" xvfb-run -a "$GODOT" --path project --rendering-method gl_compatibility --audio-driver Dummy --windowed --resolution 640x360 --fixed-fps 60 -- --compact-atlas-preview-test --second-stage-scene-proof --bot --frames=8 --at="${chunks[$i]}" >"$dir/areas.log" 2>&1 || status=$?
  printf 'CHUNK %s status=%s points=%s budget=%ss\n' "$i" "$status" "${chunks[$i]}" "$budget" >>"$out/areas.log"
  cat "$dir/areas.log" >>"$out/areas.log"
  test "$status" -eq 0
  if grep -E "SCRIPT ERROR|Parse Error|missing art|compact atlas coordinate recovery|SCENE_PROOF_FAIL|REPAIR a place that never came|REPAIR loading scene" "$dir/areas.log"; then exit 1; fi
done
python3 -B source/test/verify_second_stage_capture.py "$out"
