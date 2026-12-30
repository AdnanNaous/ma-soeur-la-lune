#!/usr/bin/env bash
# Fresh API29 emulator only. Build and sign tiny fixture APKs with the
# dedicated CI-only test key. No actual game APK downloads or modifications.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"; repo="$(cd "$here/../../.." && pwd)"
: "${ANDROID_SDK_ROOT:=${ANDROID_HOME:-}}" "${HELPER_KEYSTORE:?}" "${HELPER_KEY_ALIAS:?}" "${HELPER_STOREPASS:?}" "${HELPER_KEYPASS:?}"
test "$(adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1
test "$(adb shell getprop ro.build.version.sdk | tr -d '\r')" = 29
tools="$ANDROID_SDK_ROOT/build-tools/${BUILD_TOOLS_VERSION:-36.0.0}"
jar="$ANDROID_SDK_ROOT/platforms/android-36/android.jar"
work="$(mktemp -d)";trap 'rm -rf -- "$work"' EXIT
python3 - "$work" <<'PY'
from pathlib import Path
import random,sys
w=Path(sys.argv[1]); r=random.Random(29); payload=bytes(r.randrange(256) for _ in range(1024*1024))
for n in (1,2):
 p=w/str(n);(p/'assets').mkdir(parents=True)
 (p/'AndroidManifest.xml').write_text(f'''<manifest xmlns:android="http://schemas.android.com/apk/res/android"
 package="com.vc351.masoeurlalune.patchfixture" android:versionCode="{n}" android:versionName="{n}.0">
 <uses-sdk android:minSdkVersion="29" android:targetSdkVersion="29"/>
 <application android:hasCode="false" android:label="Moon patch fixture"/>
 </manifest>''')
 (p/'assets'/'shared.bin').write_bytes(payload)
 (p/'assets'/'changed.txt').write_text(f'fixture version {n}')
PY
for n in 1 2; do
 p="$work/$n"
 "$tools/aapt2" link -o "$p/unsigned.apk" --manifest "$p/AndroidManifest.xml" -I "$jar"
 (cd "$p" && zip -q -0 unsigned.apk assets/*)
 "$tools/zipalign" -p -f 4 "$p/unsigned.apk" "$p/aligned.apk"
 "$tools/apksigner" sign --ks "$HELPER_KEYSTORE" --ks-key-alias "$HELPER_KEY_ALIAS" \
     --ks-pass env:HELPER_STOREPASS --key-pass env:HELPER_KEYPASS --out "$work/$n.apk" "$p/aligned.apk"
 "$tools/apksigner" verify "$work/$n.apk"
done
python3 -B "$repo/source/release/apk_delta.py" build "$work/1.apk" "$work/2.apk" "$work/test.msld" > "$work/pins.json"
adb install "$work/1.apk"
# Small precomputed patch is passed directly as test-only data to avoid any
# shared storage or shell_data access; production helper never accepts pins.
export TEST_PATCH_BASE64="$(base64 -w0 "$work/test.msld")"
test "${#TEST_PATCH_BASE64}" -le 90000
python3 - "$work/pins.json" <<'PY'
import json,os,subprocess,sys
p=json.load(open(sys.argv[1]))
args=['adb','shell','am','instrument','-w']
for k,v in [('base_bytes',p['base_bytes']),('target_bytes',p['target_bytes']),('patch_bytes',p['patch_bytes']),
 ('base_hash',p['base_sha256']),('target_hash',p['target_sha256']),('patch_hash',p['patch_sha256']),('patch_b64',os.environ['TEST_PATCH_BASE64'])]:
 args.extend(['-e',k,str(v)])
args.append('com.vc351.masoeurlalune.patchhelper.test/com.vc351.masoeurlalune.patchhelper.Api29FixtureSmoke')
r=subprocess.run(args,text=True,capture_output=True)
print(r.stdout);print(r.stderr,file=sys.stderr)
assert r.returncode==0 and 'MOON_HELPER_API29_FIXTURE_CHECKS=10 FAILURES=0' in r.stdout
PY
