#!/bin/bash
# release APK: copies /home/claude/game, imports, exports, aligns/signs, verifies
set -e
P=/home/claude/pack; T=/home/claude/kit/tools; J=$(dirname $(dirname $(readlink -f $(which javac)))); unset JAVA_TOOL_OPTIONS _JAVA_OPTIONS
python3 - "$T/sdk" "$J" <<'PY'
import sys,re,os
f=os.path.expanduser('~/.config/godot/editor_settings-4.6.tres'); os.makedirs(os.path.dirname(f),exist_ok=True)
s=open(f).read() if os.path.exists(f) else '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n'
for k,v in(('export/android/android_sdk_path',sys.argv[1]),('export/android/java_sdk_path',sys.argv[2])):
    l=f'{k} = "{v}"'; s=re.sub(rf'^{re.escape(k)} = .*$',l,s,flags=re.M) if re.search(rf'^{re.escape(k)} = ',s,re.M) else s.rstrip()+'\n'+l+'\n'
open(f,'w').write(s)
PY
rm -rf $P/proj; cp -a /home/claude/game $P/proj
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$P/release.keystore GODOT_ANDROID_KEYSTORE_RELEASE_USER=masoeur GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=$(cat $P/ks.pw)
cd $P/proj; nice -n ${NICE:-10} $T/godot --headless --path . --import > $P/import.log 2>&1 || true
rm -f $P/raw.apk $P/MaSoeurLaLune.apk; nice -n ${NICE:-10} $T/godot --headless --path . --export-release "Android" $P/raw.apk > $P/export.log 2>&1 || { tail -30 $P/export.log; exit 1; }
if grep -qE "SCRIPT ERROR|Parse Error|Failed to load script" $P/export.log $P/import.log; then echo "SCRIPT ERRORS - build refused"; grep -hE -A1 "SCRIPT ERROR|Failed to load" $P/export.log $P/import.log | sort | uniq -c | head -20; [ -n "$FORCE" ] || exit 1; fi
[ -f $P/raw.apk ] || { echo "NO APK"; tail -30 $P/export.log; exit 1; }
B=$T/sdk/build-tools/35.0.1; [ -x $P/patch.sh ] && $P/patch.sh $P/raw.apk || true
$B/zipalign -f -P 16 4 $P/raw.apk $P/al.apk 2>/dev/null || $B/zipalign -f -p 4 $P/raw.apk $P/al.apk
$B/apksigner sign --ks $P/release.keystore --ks-key-alias masoeur --ks-pass file:$P/ks.pw --v1-signing-enabled true --v2-signing-enabled true --v3-signing-enabled true --out $P/MaSoeurLaLune.apk $P/al.apk; rm -f $P/al.apk $P/*.idsig
$B/apksigner verify $P/MaSoeurLaLune.apk && echo VERIFIED; $B/zipalign -c -p 4 $P/MaSoeurLaLune.apk && echo ALIGNED; ls -la $P/MaSoeurLaLune.apk; $B/aapt dump badging $P/MaSoeurLaLune.apk 2>/dev/null | grep -E "^package|sdkVersion|targetSdk|application-label:|permission|native-code|supports-screens|launchable"
