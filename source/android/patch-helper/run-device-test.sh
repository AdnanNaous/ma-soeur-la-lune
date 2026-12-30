#!/usr/bin/env bash
# Fresh disposable Android test emulator only. Never run on an owner's phone.
# Requires exact old Lite installed, helper and test APKs signed by same
# separate CI-only certificate; either public pinned patch or exact private fixture.
set -euo pipefail
ADB_BINARY="$(command -v adb)"
adb() { timeout 15s "$ADB_BINARY" "$@"; }
game=com.vc351.masoeurlalune
helper=com.vc351.masoeurlalune.patchhelper
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT
test "$(adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1
adb shell dumpsys package "$game" | tr -d '\r' > "$work/before"
grep -q 'versionCode=136 ' "$work/before"
grep -q 'versionName=4.2.0' "$work/before"
timeout 600s "$ADB_BINARY" shell am instrument -w -e retain true -e private_fixture "${PRIVATE_FIXTURE:-false}" "$helper.test/$helper.DeviceSmoke" | tee "$work/instrument"
grep -q 'MOON_HELPER_ANDROID_CHECKS=11 FAILURES=0' "$work/instrument"
# Real UI path: use emulator-only appops to emulate granting Android's "Allow
# from this source" permission, then still require the OS installation button.
adb shell cmd appops set "$helper" REQUEST_INSTALL_PACKAGES allow
adb shell am start -n "$helper/$helper.MainActivity"
tap_when_visible() {
  local text="$1" allowed="$2" loops="${3:-60}" xy
  for ((j=0;j<loops;j++)); do
    if adb shell uiautomator dump /data/local/tmp/moon-helper-ui.xml >/dev/null 2>&1 &&
       adb pull /data/local/tmp/moon-helper-ui.xml "$work/ui.xml" >/dev/null 2>&1; then
      xy="$(python3 - "$work/ui.xml" "$text" "$allowed" <<'PY'
import re,sys,xml.etree.ElementTree as E
p,label,allowed=sys.argv[1:]
for n in E.parse(p).iter("node"):
 if n.get("package") not in allowed.split(",") or n.get("text","").lower()!=label.lower() or n.get("enabled")!="true":continue
 b=re.fullmatch(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]",n.get("bounds",""))
 if b:
  a,c,d,e=map(int,b.groups()); print((a+d)//2,(c+e)//2);break
PY
)"
      if [[ -n "$xy" ]];then adb shell input tap $xy; return 0;fi
    fi
    sleep 2
  done
  return 1
}
tap_when_visible "Verify & download patch" "$helper"
tap_when_visible "Install verified update" "$helper"
# Android API29+ installer wording can vary by image. Require known package
# installer, and positive consent text, never a blind coordinate or intent.
if ! tap_when_visible "Update" "com.google.android.packageinstaller,com.android.packageinstaller" 10; then
  tap_when_visible "Install" "com.google.android.packageinstaller,com.android.packageinstaller" 10
fi
for i in $(seq 1 120); do
  adb shell dumpsys package "$game" | tr -d '\r' > "$work/after"
  if grep -q 'versionCode=138 ' "$work/after";then break;fi
  sleep 3
done
grep -q 'versionCode=138 ' "$work/after"
grep -q 'versionName=4.2.2' "$work/after"
# Same userId and firstInstallTime establish update-in-place, not uninstall.
for field in 'userId=' 'firstInstallTime='; do
  grep -m1 "$field" "$work/before" | sed 's/^ *//' > "$work/oldfield"
  grep -m1 "$field" "$work/after" | sed 's/^ *//' > "$work/newfield"
  cmp -s "$work/oldfield" "$work/newfield"
done
path="$(adb shell pm path "$game" | tr -d '\r' | sed -n 's/^package://p')"
[[ "$path" != *$'\n'* && "$path" == /data/app/*/base.apk ]]
hash="$(timeout 120s "$ADB_BINARY" shell sha256sum "$path" | tr -d '\r' | cut -d' ' -f1)"
test "$hash" = 3b89e5d77ea1dbb390996701b61e0f513d165db4a9fe02cf46f003a517fa3bbf
echo "MOON_HELPER_ANDROID_INSTALL=PASS exact target code138 and SHA; same UID and initial install time."
