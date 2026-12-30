#!/usr/bin/env bash
set -euo pipefail
: "${GODOT:?pinned engine}"
out="${1:?evidence directory}"
mkdir -p "$out";out="$(realpath "$out")"
python3 -B source/test/audit_lite_unused_1k.py audit --project project --output "$out/static.json"
timeout 300 "$GODOT" --headless --path project --script "$PWD/source/test/lite-unused-1k-native.gd" -- --static="$out/static.json" --native="$out/native.json" > "$out/native.log" 2>&1
grep -Eq 'LITE_UNUSED_NATIVE_CHECKS=25 DEPENDENCIES=[0-9]+ MODELS=7 FAILURES=0' "$out/native.log"
if grep -E 'ERROR:|SCRIPT ERROR|Parse Error|native alternate|native model dependency|unresolved native' "$out/native.log"; then exit 1;fi
python3 -B source/test/audit_lite_unused_1k.py stage --project project --static "$out/static.json" --native "$out/native.json" --quarantine "$out/quarantine" --proof "$out/unused-proof.json"
# Actual Keep and full Lite scene proofs must execute after quarantine.
