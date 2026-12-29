#!/usr/bin/env bash
# Source-only Godot integration, no game art, no network, isolated settings.
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
engine="${GODOT:-godot}"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/msll-i18n.XXXXXXXX")"
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/.cache" "$tmp/.data" "$tmp/.config" "$tmp/fonts"
cp -a "$repo/project/project.godot" "$repo/project/Main.tscn" "$repo/project/look.tscn" "$repo/project"/icon*.png "$repo/project/scripts" "$repo/project/shaders" "$repo/project/data" "$tmp/"
cp "$repo/project/fonts/"*.ttf "$tmp/fonts/"
cp "$repo/source/test/TestI18n.gd" "$tmp/"
# Only the disposable fixture receives these synthetic test messages.
printf '{"Settings":"الإعدادات","Progress: %%d / %%d":"التقدم: %%d / %%d"}\n' > "$tmp/data/ar_ui.json"
printf '{}\n' > "$tmp/data/ar_story.json"
printf '[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://TestI18n.gd" id="1"]\n[node name="I18nTest" type="Node"]\nscript = ExtResource("1")\n' > "$tmp/TestI18n.tscn"
export XDG_CACHE_HOME="$tmp/.cache" XDG_DATA_HOME="$tmp/.data" XDG_CONFIG_HOME="$tmp/.config"
"$engine" --headless --path "$tmp" --editor --import --quit > "$tmp/import.log" 2>&1 || { cat "$tmp/import.log"; exit 1; }
if grep -Eq 'SCRIPT ERROR:|Parse Error|Compile Error' "$tmp/import.log"; then cat "$tmp/import.log"; exit 1; fi
"$engine" --headless --path "$tmp" res://TestI18n.tscn -- --i18n-test 2>&1 | tee "$tmp/check.log"
grep -Eq '^I18N END: [1-9][0-9]* passed; 0 failed$' "$tmp/check.log"
if grep -Eq 'SCRIPT ERROR:|ERROR:' "$tmp/check.log"; then exit 1; fi
