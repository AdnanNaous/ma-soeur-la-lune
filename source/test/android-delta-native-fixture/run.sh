#!/usr/bin/env bash
# CI fixture only. No production secrets, no user device.
set -euo pipefail
: "${GODOT:?}" "${ANDROID_HOME:?}" "${RUNNER_TEMP:?}" "${JAVA_HOME:?}"
test "$(timeout -k 3s 10s adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1
expected_api="$(timeout -k 3s 10s adb shell getprop ro.build.version.sdk | tr -d '\r')"
[[ "$expected_api" == 29 || "$expected_api" == 35 ]]
s="$ANDROID_HOME/build-tools/35.0.0"
pkg=com.vc351.msll.updatefixture
base="$RUNNER_TEMP/native-fixture"
work="$RUNNER_TEMP/native-proof"
mkdir -p "$base" "$work"
cp source/test/android-delta-native-fixture/{project.godot,probe.tscn,probe.gd,export_presets.cfg} "$base/"
cp project/scripts/{AndroidApkIdentity.gd,ApkDelta.gd} "$base/"
key="$work/fixture.p12"; pass="fixture-key-only"
keytool -genkeypair -keystore "$key" -storetype PKCS12 -storepass "$pass" -keypass "$pass" -alias fixture -keyalg RSA -keysize 2048 -validity 30 -dname "CN=Disposable Android fixture"
cert=$(keytool -exportcert -keystore "$key" -storepass "$pass" -alias fixture | sha256sum | cut -d' ' -f1)
python3 - "$base/AndroidApkIdentity.gd" "$pkg" "$cert" <<'PY'
import pathlib,sys
p=pathlib.Path(sys.argv[1]); x=p.read_text()
assert 'com.vc351.masoeurlalune' in x and 'ffc8e9a9dce33fe1e95224a4111f8779f26cca06d69bf59c6e7debb957755204' in x
p.write_text(x.replace('com.vc351.masoeurlalune',sys.argv[2]).replace('ffc8e9a9dce33fe1e95224a4111f8779f26cca06d69bf59c6e7debb957755204',sys.argv[3]))
PY
mkdir -p "$HOME/.config/godot"
printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\nexport/android/android_sdk_path = "%s"\nexport/android/java_sdk_path = "%s"\n' "$ANDROID_HOME" "$JAVA_HOME" > "$HOME/.config/godot/editor_settings-4.6.tres"
build() {
    local ver="$1" code="$2" name="$3"
    sed -i "s/^config\/version=.*/config\/version=\"$ver\"/" "$base/project.godot"
    sed -i "s/^version\/name=.*/version\/name=\"$ver\"/;s/^version\/code=.*/version\/code=$code/" "$base/export_presets.cfg"
    "$GODOT" --headless --path "$base" --editor --import --quit > "$work/import-$name.log" 2>&1
    "$GODOT" --headless --path "$base" --export-debug Android "$work/$name-unsigned.apk" > "$work/export-$name.log" 2>&1
    if grep -Ei 'Parse Error|SCRIPT ERROR|Failed to load script' "$work/import-$name.log" "$work/export-$name.log";then exit 1;fi
    "$s/zipalign" -f -p 4 "$work/$name-unsigned.apk" "$work/$name-aligned.apk"
    "$s/apksigner" sign --ks "$key" --ks-key-alias fixture --ks-pass pass:"$pass" --key-pass pass:"$pass" --out "$work/$name.apk" "$work/$name-aligned.apk"
    "$s/apksigner" verify --print-certs "$work/$name.apk" | grep -q "$cert"
    "$s/aapt" dump badging "$work/$name.apk" | grep -F "package: name='$pkg' versionCode='$code' versionName='$ver'"
}
build 4.2.2 138 base
build 4.2.3 139 target
python3 -B source/release/apk_delta.py build "$work/base.apk" "$work/target.apk" "$work/delta-fixture.msld" > "$work/delta-fixture-pins.json"
cat "$work/delta-fixture-pins.json"
# Godot editor shuts down its ADB daemon on exit. Restart it and wait for the same disposable VM.
timeout -k 3s 15s adb start-server
timeout -k 3s 45s adb wait-for-device
test "$(timeout -k 3s 8s adb get-state)" = device
test "$(timeout -k 3s 10s adb shell getprop sys.boot_completed | tr -d '\r')" = 1
test "$(timeout -k 3s 10s adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1
test "$(timeout -k 3s 10s adb shell getprop ro.build.version.sdk | tr -d '\r')" = "$expected_api"
echo "FIXTURE_ADB_RECONNECTED API=$expected_api"
timeout -k 5s 90s adb install "$work/base.apk"
base_device_path="$(timeout -k 3s 10s adb shell pm path "$pkg" | tr -d '\r' | sed -n 's/^package://p')"
[[ "$base_device_path" == /data/app/*/base.apk ]]
echo "FIXTURE_ACTUAL_INSTALLED_BASE $base_device_path"
timeout -k 3s 20s adb shell sha256sum "$base_device_path" | tee "$work/base-device-sha.log" || true
adb logcat -c
adb shell monkey -p "$pkg" 1
wait_log() {
    local pat="$1"
    for i in $(seq 1 120); do
        if ! timeout -k 3s 15s adb logcat -d > "$work/device.log"; then
            timeout -k 3s 45s adb wait-for-device || return 1
            continue
        fi
        if grep -q 'DELTA_NATIVE_FAIL' "$work/device.log"; then grep 'DELTA_NATIVE_FAIL' "$work/device.log"; exit 1; fi
        if grep -q "$pat" "$work/device.log"; then return; fi
        sleep 2
    done
    grep 'DELTA_NATIVE_' "$work/device.log" || true
    echo "Missing native proof: $pat"; return 1
}
wait_log DELTA_NATIVE_BASE_READY
user_path=$(grep 'DELTA_NATIVE_USER_PATH ' "$work/device.log" | tail -1 | sed 's/.*DELTA_NATIVE_USER_PATH //' | tr -d '\r')
[[ "$user_path" == /data/user/0/$pkg/* || "$user_path" == /data/data/$pkg/* ]]
adb shell am force-stop "$pkg"
# The debug test package alone can access its own private fixture data.
adb shell run-as "$pkg" mkdir -p "$user_path"
for f in delta-fixture.msld delta-fixture-pins.json; do
    adb exec-in run-as "$pkg" sh -c "cat > '$user_path/$f'" < "$work/$f"
done
adb shell cmd appops set "$pkg" REQUEST_INSTALL_PACKAGES allow
adb shell monkey -p "$pkg" 1
wait_log DELTA_NATIVE_INSTALLER_OPENED
grep 'DELTA_NATIVE_BASE_HASH_OK' "$work/device.log"
grep 'DELTA_NATIVE_RECONSTRUCT_AND_CERT_OK' "$work/device.log"
# Require a visible positive OS installer button for this exact disposable fixture.
# Preserve each observed UI tree for evidence; never tap stale or blind coordinates.
timeout -k 3s 10s adb shell settings put global window_animation_scale 0
timeout -k 3s 10s adb shell settings put global transition_animation_scale 0
timeout -k 3s 10s adb shell settings put global animator_duration_scale 0
timeout -k 3s 10s adb shell svc power stayon true
consented=0
mkdir -p "$work/ui"
for i in $(seq 1 35); do
    timeout -k 3s 8s adb shell rm -f /data/local/tmp/delta-fixture.xml || true
    if timeout -k 3s 15s adb shell uiautomator dump /data/local/tmp/delta-fixture.xml >> "$work/ui-dump.log" 2>&1 && timeout -k 3s 8s adb pull /data/local/tmp/delta-fixture.xml "$work/ui/$i.xml" >> "$work/ui-dump.log" 2>&1; then
        timeout -k 3s 10s adb shell dumpsys window windows | grep -E 'mCurrentFocus|mFocusedApp' >> "$work/ui-focus.log" || true
        xy=$(python3 - "$work/ui/$i.xml" <<'PY'
import sys,re,xml.etree.ElementTree as E
try:r=E.parse(sys.argv[1])
except Exception:sys.exit()
nodes=list(r.iter("node"))
def coords(n):
    m=re.fullmatch(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]",n.get("bounds",""))
    if not m:return None
    a,b,c,d=map(int,m.groups())
    return ((a+c)//2,(b+d)//2) if c>a and d>b else None
# Observed on both API29 and API35: first-launch immersive education overlays
# the actual installer. Dismiss only this exact OS tutorial, not a warning.
if any(n.get("package")=="android" and n.get("resource-id")=="android:id/immersive_cling_title" and n.get("text")=="Viewing full screen" for n in nodes):
    for n in nodes:
        if n.get("package")=="android" and n.get("resource-id")=="android:id/ok" and n.get("text")=="Got it" and n.get("enabled")=="true":
            point=coords(n)
            if point: print("EDUCATION",*point);sys.exit()
    sys.exit()
installers=("com.google.android.packageinstaller","com.android.packageinstaller","com.android.permissioncontroller","com.google.android.permissioncontroller")
# This is a known, disposable signed test fixture; only an explicitly labeled
# positive installer action is eligible.
for n in nodes:
    label=(n.get("text","") or n.get("content-desc","")).strip().lower()
    if n.get("package") not in installers or n.get("enabled")!="true" or label not in ("update","install"):continue
    point=coords(n)
    if point:
        print("INSTALL",*point);break
PY
)
        if [[ -n "$xy" ]]; then
            read -r kind x y <<< "$xy"
            if [[ "$kind" == EDUCATION ]]; then
                echo "FIXTURE_IMMERSIVE_EDUCATION_DISMISSED iteration=$i"
                timeout -k 3s 10s adb shell input tap "$x" "$y"
            elif [[ "$kind" == INSTALL ]]; then
                echo "FIXTURE_VISIBLE_INSTALLER_CONSENT iteration=$i"
                timeout -k 3s 10s adb shell input tap "$x" "$y"
                consented=1
                break
            fi
        fi
    fi
    sleep 2
done
if [[ "$consented" != 1 ]]; then
    timeout -k 3s 15s adb exec-out screencap -p > "$work/ui/blocked.png" || true
    echo "No explicitly labeled positive installer action was observed"
    tail -n 20 "$work/ui-dump.log" || true
    tail -n 20 "$work/ui-focus.log" || true
    exit 1
fi
for i in $(seq 1 90); do
    timeout -k 3s 10s adb shell dumpsys package "$pkg" > "$work/installed.log"
    if grep -q 'versionCode=139 ' "$work/installed.log";then break;fi
    sleep 2
done
if ! grep 'versionCode=139 ' "$work/installed.log"; then
    timeout -k 3s 15s adb shell uiautomator dump /data/local/tmp/delta-fixture-final.xml >> "$work/ui-dump.log" 2>&1 || true
    timeout -k 3s 8s adb pull /data/local/tmp/delta-fixture-final.xml "$work/ui/final.xml" >> "$work/ui-dump.log" 2>&1 || true
    timeout -k 3s 15s adb exec-out screencap -p > "$work/ui/final.png" || true
    timeout -k 3s 10s adb shell dumpsys window windows | grep -E 'mCurrentFocus|mFocusedApp' >> "$work/ui-focus.log" || true
    exit 1
fi
adb shell am force-stop "$pkg"
adb logcat -c
adb shell monkey -p "$pkg" 1
wait_log DELTA_NATIVE_INSTALLED_SAVE_OK
echo "GODOT_NATIVE_DELTA_INSTALL_AND_SAVE=PASS API=$(adb shell getprop ro.build.version.sdk | tr -d '\r')"
