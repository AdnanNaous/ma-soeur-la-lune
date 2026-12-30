#!/usr/bin/env bash
set -euo pipefail
repo="$(cd "$(dirname "$0")/../.." && pwd)"
engine="${GODOT:-godot}"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/project/scripts" "$tmp/project/data" "$tmp/xdg"
export XDG_DATA_HOME="$tmp/xdg"
python3 -B "$repo/source/test/test_apk_delta.py"
python3 -B "$repo/source/test/test_apk_delta.py" --fixture "$tmp/project"
cp "$repo/project/scripts/"{I18n,AndroidApkIdentity,TestAndroidApkIdentity,ApkDelta,TestApkDelta,UpdateCheck,TestUpdateCheck,TestEditionUpdates,TestApkDeltaMetadata,AndroidDeltaDownload,TestAndroidDeltaDownload}.gd "$tmp/project/scripts"
cp "$repo/project/data/ar_ui.json" "$tmp/project/data/"
cat > "$tmp/project/project.godot" <<'EOF'
config_version=5
[application]
config/name="APK delta proof"
[rendering]
renderer/rendering_method="gl_compatibility"
EOF
"$engine" --headless --path "$tmp/project" --editor --import --quit > "$tmp/import.log" 2>&1
if grep -E 'SCRIPT ERROR|Parse Error|Compile Error|Failed to load script' "$tmp/import.log"; then exit 1; fi
for test in TestApkDelta TestApkDeltaMetadata TestAndroidDeltaDownload TestAndroidApkIdentity TestUpdateCheck TestEditionUpdates; do
  "$engine" --headless --path "$tmp/project" --script "res://scripts/$test.gd" 2>&1 | tee "$tmp/$test.log"
  grep -E 'APK_DELTA(_METADATA|_BRIDGE|_IDENTITY)?_CHECKS=[0-9]+ FAILURES=0|EDITION_UPDATE_CHECKS=[0-9]+ FAILURES=0|UPDATE_CHECK_TEST checks=[0-9]+ failures=0' "$tmp/$test.log"
  if grep -E 'SCRIPT ERROR:|ERROR:' "$tmp/$test.log"; then exit 1; fi
done

