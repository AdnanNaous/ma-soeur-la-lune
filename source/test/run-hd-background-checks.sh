#!/usr/bin/env bash
# Pure source-only checks; pass local pack path for real authored PNG tests.
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
engine="${GODOT:-godot}"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/msll-hd.XXXXXXXX")"
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/.cache" "$tmp/.data" "$tmp/.config"
printf 'config_version=5\n[application]\nconfig/name="HD pack tests"\n' > "$tmp/project.godot"
mkdir -p "$tmp/scripts"
cp "$repo/project/scripts/HDBackgroundPack.gd" "$repo/project/scripts/HDBackgroundDownload.gd" "$tmp/scripts/"
cp "$repo/source/test/TestHDBackgroundPack.gd" "$tmp/"
export XDG_CACHE_HOME="$tmp/.cache" XDG_DATA_HOME="$tmp/.data" XDG_CONFIG_HOME="$tmp/.config"
"$engine" --headless --path "$tmp" --script res://TestHDBackgroundPack.gd -- "$@" 2>&1 | tee "$tmp/check.log"
grep -Eq '^HD END: [1-9][0-9]* passed; 0 failed$' "$tmp/check.log"
if grep -Eq 'SCRIPT ERROR:|ERROR:' "$tmp/check.log"; then exit 1; fi
