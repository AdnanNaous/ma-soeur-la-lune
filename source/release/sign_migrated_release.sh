#!/usr/bin/env bash
# Use only after separately trusted lineage approval and new-key provisioning.
# This script signs and locally verifies; it never uploads or publishes.
set -euo pipefail
umask 077
: "${NEW_KEYSTORE:?}" "${NEW_ALIAS:?}" "${NEW_PASS:?}" "${EXPECTED_NEW_CERT:?}" "${LINEAGE:?}"
: "${APKSIGNER:?}" "${AAPT:?}" "${ZIPALIGN:?}" "${BUILD_CODE:?}" "${PREVIOUS_CODE:?}" "${VERSION:?}"
input="${1:?aligned candidate APK}"; output="${2:?verified output APK}"
evidence="${3:?private evidence folder}"
test -s "$input" && test -s "$LINEAGE" && test ! -e "$output"
mkdir -p "$evidence"
test ! -e "$evidence/verified.ok"
tmp="$(mktemp --suffix=.apk)"
trap 'rm -f "$tmp"' EXIT
"$ZIPALIGN" -c -p 4 "$input"
# Android minSdk29 accepts v3. Rotated key is active from API 28 onward.
"$APKSIGNER" sign --ks "$NEW_KEYSTORE" --ks-key-alias "$NEW_ALIAS" --ks-pass env:NEW_PASS \
 --lineage "$LINEAGE" --min-sdk-version 29 --rotation-min-sdk-version 28 \
 --v1-signing-enabled false --v2-signing-enabled false --v3-signing-enabled true --v4-signing-enabled false \
 --out "$tmp" "$input"
"$ZIPALIGN" -c -p 4 "$tmp"
"$APKSIGNER" verify --verbose --print-certs "$tmp" > "$evidence/verify-default.txt"
for api in 29 30 31 32 33 34 35 36; do
 "$APKSIGNER" verify --verbose --print-certs --min-sdk-version "$api" --max-sdk-version "$api" "$tmp" > "$evidence/verify-$api.txt"
done
"$APKSIGNER" lineage --in "$tmp" --print-certs -v > "$evidence/embedded-lineage.txt"
"$AAPT" dump badging "$tmp" > "$evidence/badging.txt"
python3 -B "$(dirname "$0")/check_migrated_signing.py" --expected-new "$EXPECTED_NEW_CERT" --previous-code "$PREVIOUS_CODE" --build-code "$BUILD_CODE" --version "$VERSION" --badging "$evidence/badging.txt" --evidence-dir "$evidence"
mv -- "$tmp" "$output"
sha256sum "$output" > "$evidence/apk-sha256.txt"
touch "$evidence/verified.ok"
