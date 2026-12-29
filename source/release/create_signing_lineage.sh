#!/usr/bin/env bash
# Intentional one-time migration ONLY; run in an owner-controlled secure job.
# Inputs: OLD_KEYSTORE, OLD_ALIAS, OLD_PASS, NEW_KEYSTORE, NEW_ALIAS,
# NEW_PASS, EXPECTED_NEW_CERT, APKSIGNER. No plaintext keys/passwords in outputs.
set -euo pipefail
umask 077
: "${OLD_KEYSTORE:?}" "${OLD_ALIAS:?}" "${OLD_PASS:?}" "${NEW_KEYSTORE:?}" "${NEW_ALIAS:?}" "${NEW_PASS:?}" "${EXPECTED_NEW_CERT:?}" "${APKSIGNER:?}"
out="${1:?lineage output path}"
test ! -e "$out"
old_expected=58802bb54b645ccada669ef966c14e669c0d5fc34b38b84e2bb1bc4471af1f81
new_expected="$(printf '%s' "$EXPECTED_NEW_CERT" | tr -d ':[:space:]' | tr '[:upper:]' '[:lower:]')"
[[ "$new_expected" =~ ^[a-f0-9]{64}$ && "$new_expected" != "$old_expected" ]]
old_actual="$(keytool -exportcert -keystore "$OLD_KEYSTORE" -alias "$OLD_ALIAS" -storepass:env OLD_PASS | sha256sum | cut -d' ' -f1)"
new_actual="$(keytool -exportcert -keystore "$NEW_KEYSTORE" -alias "$NEW_ALIAS" -storepass:env NEW_PASS | sha256sum | cut -d' ' -f1)"
[[ "$old_actual" == "$old_expected" && "$new_actual" == "$new_expected" ]]
"$APKSIGNER" rotate --out "$out" \
 --old-signer --ks "$OLD_KEYSTORE" --ks-key-alias "$OLD_ALIAS" --ks-pass env:OLD_PASS \
 --set-installed-data true --set-shared-uid false --set-permission false --set-rollback false --set-auth false \
 --new-signer --ks "$NEW_KEYSTORE" --ks-key-alias "$NEW_ALIAS" --ks-pass env:NEW_PASS --set-rollback false
"$APKSIGNER" lineage --in "$out" --print-certs -v
