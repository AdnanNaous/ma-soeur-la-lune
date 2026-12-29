#!/usr/bin/env bash
# CI only. Inputs must be the verified official previous release and newly
# signed candidate. Does not upload or publish. No production signing keys.
set -euo pipefail
: "${AAPT:?}" "${APKSIGNER:?}" "${PREVIOUS_VERSION:?}" "${PREVIOUS_APK_SHA256:?}" "${TARGET_APK_SHA256:?}"
base="${1:?previous official APK}"; target="${2:?new official signed APK}"; out="${3:?artifact directory}"
[[ "$PREVIOUS_VERSION" =~ ^(0|[1-9][0-9]{0,5})\.(0|[1-9][0-9]{0,5})\.(0|[1-9][0-9]{0,5})$ ]]
[[ "$PREVIOUS_APK_SHA256" =~ ^[a-f0-9]{64}$ && "$TARGET_APK_SHA256" =~ ^[a-f0-9]{64}$ ]]
[[ "$(sha256sum "$base" | cut -d' ' -f1)" == "$PREVIOUS_APK_SHA256" ]]
[[ "$(sha256sum "$target" | cut -d' ' -f1)" == "$TARGET_APK_SHA256" ]]
"$APKSIGNER" verify "$base"
"$APKSIGNER" verify "$target"
TARGET_CODE="$("$AAPT" dump badging "$target" | python3 -c 'import re,sys; m=re.findall(r"^package: name=\x27com\.vc351\.masoeurlalune\x27 versionCode=\x27([1-9][0-9]{0,9})\x27",sys.stdin.read(),re.M); assert len(m)==1 and 0<int(m[0])<=2100000000; print(m[0])')"
mkdir -p "$out"
patch="$out/MaSoeurLaLune-from-$PREVIOUS_VERSION-vc$TARGET_CODE.msld"
meta="$out/MaSoeurLaLune-from-$PREVIOUS_VERSION-vc$TARGET_CODE.json"
scratch="$(mktemp -d)"
trap 'rm -rf -- "$scratch"' EXIT
# Delta is optional. A valid full signed APK remains available independently.
if ! python3 -B "$(dirname "$0")/apk_delta.py" build "$base" "$target" "$scratch/delta" > "$scratch/metadata.json"; then
  echo "No size-effective supported delta for this prior release."
  exit 0
fi
size="$(stat -c %s "$scratch/delta")"; full="$(stat -c %s "$target")"
if (( size*5 >= full*4 )); then
  echo "Delta is at least 80% of the full APK; not useful."
  exit 0
fi
python3 -B "$(dirname "$0")/apk_delta.py" apply "$base" "$scratch/delta" "$scratch/rebuilt.apk" --patch-sha "$(sha256sum "$scratch/delta" | cut -d' ' -f1)" --target-sha "$TARGET_APK_SHA256"
cmp -s "$scratch/rebuilt.apk" "$target"
"$APKSIGNER" verify "$scratch/rebuilt.apk"
test ! -e "$patch" && test ! -e "$meta"
mv "$scratch/delta" "$patch"
mv "$scratch/metadata.json" "$meta"
echo "Verified byte-exact delta (no upload): $size / $full bytes"

