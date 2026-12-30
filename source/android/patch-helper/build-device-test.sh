#!/usr/bin/env bash
# Separate instrumentation APK, NEVER a user-facing helper release.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
: "${ANDROID_SDK_ROOT:=${ANDROID_HOME:-}}" "${HELPER_KEYSTORE:?}" "${HELPER_KEY_ALIAS:?}" "${HELPER_STOREPASS:?}" "${HELPER_KEYPASS:?}"
test -n "$ANDROID_SDK_ROOT"
sdk="$ANDROID_SDK_ROOT"; tools="$sdk/build-tools/${BUILD_TOOLS_VERSION:-36.0.0}"
jar="$sdk/platforms/android-36/android.jar"
out="$(cd "${1:?Existing output directory}" && pwd)"
work="$(mktemp -d)"; trap 'rm -rf -- "$work"' EXIT
mkdir "$work/classes" "$work/dex"
javac -source 8 -target 8 -classpath "$jar" -d "$work/classes" $(find "$here/src" -name '*.java' -print) $(find "$here/android-test" -name '*.java' -print)
jar cf "$work/classes.jar" -C "$work/classes" .
"$tools/d8" --min-api 29 --lib "$jar" --output "$work/dex" "$work/classes.jar"
"$tools/aapt2" link -o "$work/resources.apk" --manifest "$here/android-test/AndroidManifest.xml" -I "$jar"
(cd "$work/dex" && zip -q -0 "$work/resources.apk" classes*.dex)
"$tools/zipalign" -p -f 4 "$work/resources.apk" "$work/aligned.apk"
"$tools/apksigner" sign --ks "$HELPER_KEYSTORE" --ks-key-alias "$HELPER_KEY_ALIAS" \
  --ks-pass env:HELPER_STOREPASS --key-pass env:HELPER_KEYPASS --out "$out/MoonPatchHelper-device-test.apk" "$work/aligned.apk"
"$tools/apksigner" verify "$out/MoonPatchHelper-device-test.apk"
