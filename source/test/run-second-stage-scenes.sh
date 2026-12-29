#!/usr/bin/env bash
# Render all existing release-checkpoint areas on real Mesa GL, with isolated saves.
set -euo pipefail
: "${GODOT:?path to pinned Godot}"
out="${1:?evidence output directory}"
mkdir -p "$out"
test ! -e "$out/areas.log"
points="900,2300,4500,6300,7430,12000:-484,21000:-4,23300:-4,28040:-4,31300:-474,36200:-4,39120:-160,42700:-4,46600:-4,53200:-4,54950:-740,56300:-1466,61200:-4,70400:-4,78200:-4"
XDG_DATA_HOME="$out" LIBGL_ALWAYS_SOFTWARE=1 timeout 720 xvfb-run -a "$GODOT" --path project --rendering-method gl_compatibility --audio-driver Dummy --windowed --resolution 1280x720 --fixed-fps 60 -- --compact-atlas-preview-test --bot --frames=48 --at="$points" >"$out/areas.log" 2>&1
if grep -E "SCRIPT ERROR|Parse Error|missing art|compact atlas coordinate recovery" "$out/areas.log"; then exit 1; fi
test "$(grep -c '^SHOT ' "$out/areas.log")" -ge 20
