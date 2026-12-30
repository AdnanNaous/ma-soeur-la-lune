#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$here/../../.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT
# Generate a separate independently produced valid ZIP/APK-format delta using
# the project's canonical Python producer. No official APK is downloaded.
python3 - "$work" <<'PY'
from pathlib import Path
import sys,zipfile,random
p=Path(sys.argv[1])
r=random.Random(235)
payload=bytes(r.randrange(256) for _ in range(1024*1024))
for name,changed in [('base.apk',b'old'),('target.apk',b'new')]:
    with zipfile.ZipFile(p/name,'w',compression=zipfile.ZIP_STORED) as z:
        z.writestr('assets/unchanged',payload)
        z.writestr('assets/changed',changed)
PY
python3 -B "$repo/source/release/apk_delta.py" build "$work/base.apk" "$work/target.apk" "$work/fixture.msld" >/dev/null
mkdir -p "$work/classes"
pkg=com/vc351/masoeurlalune/patchhelper
javac -source 8 -target 8 -d "$work/classes" "$here/src/$pkg/Delta.java" "$here/src/$pkg/PatchDownload.java" "$here/test/$pkg/DeltaTest.java"
java -cp "$work/classes" com.vc351.masoeurlalune.patchhelper.DeltaTest "$work/base.apk" "$work/target.apk" "$work/fixture.msld"
