#!/usr/bin/env bash
# Build one-time, exact-pinned 4.2.0 Lite -> 4.2.2 Lite patch helper.
# Uses Android's SDK platform/tools only, with separate optional helper signing.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
: "${ANDROID_SDK_ROOT:=${ANDROID_HOME:-}}"
test -n "$ANDROID_SDK_ROOT"
sdk="$ANDROID_SDK_ROOT"
buildtools="${BUILD_TOOLS_VERSION:-36.0.0}"
tools="$sdk/build-tools/$buildtools"
jar="$sdk/platforms/android-36/android.jar"
out="${1:?Output directory}"
mkdir -p "$out"
out="$(cd "$out" && pwd)"
scratch="$(mktemp -d)"
trap 'rm -rf -- "$scratch"' EXIT
test -f "$jar"
mkdir -p "$scratch/classes" "$scratch/dex"
javac -source 8 -target 8 -classpath "$jar" -d "$scratch/classes" $(find "$here/src" -name '*.java' -print)
jar cf "$scratch/classes.jar" -C "$scratch/classes" .
"$tools/d8" --min-api 29 --lib "$jar" --output "$scratch/dex" "$scratch/classes.jar"
"$tools/aapt2" link -o "$scratch/resources.apk" --manifest "$here/AndroidManifest.xml" -I "$jar"
(cd "$scratch/dex" && zip -q -0 "$scratch/resources.apk" classes*.dex)
"$tools/zipalign" -p -f 4 "$scratch/resources.apk" "$out/MoonPatchHelper-unsigned.apk"
# Production caller should use a dedicated app-specific key, NEVER game release
# signing key. A CI-generated throwaway test key is allowed solely for private
# device verification. Keystore/password are never put in sources or arguments.
if [[ -n "${HELPER_KEYSTORE:-}" ]]; then
  : "${HELPER_KEY_ALIAS:?}" "${HELPER_STOREPASS:?}" "${HELPER_KEYPASS:?}"
  "$tools/apksigner" sign --ks "$HELPER_KEYSTORE" --ks-key-alias "$HELPER_KEY_ALIAS" \
      --ks-pass env:HELPER_STOREPASS --key-pass env:HELPER_KEYPASS \
      --out "$out/MoonPatchHelper.apk" "$out/MoonPatchHelper-unsigned.apk"
  "$tools/apksigner" verify --print-certs "$out/MoonPatchHelper.apk"
  "$tools/aapt2" dump badging "$out/MoonPatchHelper.apk"
  wc -c "$out/MoonPatchHelper.apk"; sha256sum "$out/MoonPatchHelper.apk"
fi
