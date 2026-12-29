#!/usr/bin/env bash
# Lightweight actual Godot control/physics checks, without downloading game art.
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
engine="${GODOT:-godot}"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/msll-control.XXXXXXXX")"
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/.cache" "$tmp/.data" "$tmp/.config"
cp -a "$repo/project/project.godot" "$repo/project/Main.tscn" "$repo/project/look.tscn" "$repo/project"/icon*.png "$repo/project/scripts" "$repo/project/shaders" "$repo/project/data" "$tmp/"
cp "$repo/source/test/ControlSafety.tscn" "$tmp/ControlSafety.tscn"
export XDG_CACHE_HOME="$tmp/.cache" XDG_DATA_HOME="$tmp/.data" XDG_CONFIG_HOME="$tmp/.config"
"$engine" --headless --path "$tmp" --editor --import --quit > "$tmp/import.log" 2>&1 || { cat "$tmp/import.log"; exit 1; }
if grep -Eq 'SCRIPT ERROR:|Parse Error|Compile Error' "$tmp/import.log"; then
	cat "$tmp/import.log"
	exit 1
fi
"$engine" --headless --path "$tmp" res://ControlSafety.tscn -- --control-safety 2>&1 | tee "$tmp/controls.log"
grep -Eq '^CONTROL END: [1-9][0-9]* passed; 0 failed$' "$tmp/controls.log"
if grep -Eq 'SCRIPT ERROR:|ERROR:' "$tmp/controls.log"; then
	exit 1
fi
