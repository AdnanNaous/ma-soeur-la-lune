#!/usr/bin/env bash
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
engine="${GODOT:-godot}"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/msll-story-ar.XXXXXXXX")"
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/.cache" "$tmp/.data" "$tmp/.config" "$tmp/fonts"
cp -a "$repo/project/project.godot" "$repo/project/Main.tscn" "$repo/project/look.tscn" "$repo/project"/icon*.png "$repo/project/scripts" "$repo/project/shaders" "$repo/project/data" "$tmp/"
cp "$repo/project/fonts/"*.ttf "$tmp/fonts/"
export XDG_CACHE_HOME="$tmp/.cache" XDG_DATA_HOME="$tmp/.data" XDG_CONFIG_HOME="$tmp/.config"
"$engine" --headless --path "$tmp" --editor --import --quit > "$tmp/import.log" 2>&1
if grep -Eq 'SCRIPT ERROR:|Parse Error|Compile Error' "$tmp/import.log"; then cat "$tmp/import.log"; exit 1; fi
"$engine" --headless --path "$tmp" res://scripts/TestStoryArabic.tscn -- --control-safety 2>&1 | tee "$tmp/check.log"
grep -Eq '^STORY_ARABIC_GODOT_CHECKS=[1-9][0-9]* FAILURES=0$' "$tmp/check.log"
if grep -Eq 'SCRIPT ERROR:|ERROR:' "$tmp/check.log"; then exit 1; fi
