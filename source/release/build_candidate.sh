#!/usr/bin/env bash
# Build the precise full app; sign with the new private key and verified lineage.
# No upload or public release action occurs here.
set -euo pipefail
umask 077
: "${KS:?}" "${NEW_PASS:?}" "${NEW_ALIAS:?}" "${EXPECTED_NEW_CERT:?}" "${PREVIOUS_CODE:?}" "${VER:?}" "${ANDROID_BUILD_CODE:?}" "${RUNNER_TEMP:?}" "${ANDROID_HOME:?}"
NEW_KEYSTORE="$RUNNER_TEMP/release-private.p12"
LINEAGE="$RUNNER_TEMP/reviewed-lineage.bin"
trap 'rm -f "$NEW_KEYSTORE"' EXIT
printf '%s' "$KS" | base64 -d > "$NEW_KEYSTORE"
unset KS
S="$ANDROID_HOME/build-tools/35.0.0"
test -x "$S/apksigner" && test -x "$S/aapt" && test -x "$S/zipalign"
export NEW_KEYSTORE NEW_ALIAS NEW_PASS EXPECTED_NEW_CERT LINEAGE
export APKSIGNER="$S/apksigner" AAPT="$S/aapt" ZIPALIGN="$S/zipalign"
export OLD_KEYSTORE="$PWD/source/ci-test.keystore" OLD_PASS=android OLD_ALIAS=androiddebugkey
export BUILD_CODE="$ANDROID_BUILD_CODE" VERSION="$VER" PREVIOUS_CODE
python3 -B source/release/test_migrated_signing.py
bash source/release/create_signing_lineage.sh "$LINEAGE"
mkdir -p out "$RUNNER_TEMP/signed-evidence"
GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$NEW_KEYSTORE" \
GODOT_ANDROID_KEYSTORE_RELEASE_USER="$NEW_ALIAS" \
GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$NEW_PASS" \
timeout 1800 "$RUNNER_TEMP/godot" --headless --path project --export-release Android "$PWD/out/export.apk" > "$RUNNER_TEMP/export.log" 2>&1
if grep -E 'SCRIPT ERROR|Parse Error|Failed to load script' "$RUNNER_TEMP/export.log"; then exit 1; fi
test -s out/export.apk
bash source/release/sign_migrated_release.sh out/export.apk out/MaSoeurLaLune.apk "$RUNNER_TEMP/signed-evidence"
rm -f out/export.apk "$NEW_KEYSTORE"
cp "$LINEAGE" "$RUNNER_TEMP/signed-evidence/signing-lineage.bin"
python3 -B source/test/check_launcher_icons.py --project project --apk out/MaSoeurLaLune.apk
