#!/usr/bin/env bash
set -euo pipefail
: "${GODOT:?pinned Godot}"
out="${1:?output}"; mkdir -p "$out";out="$(realpath "$out")"
# Same physical viewport dimensions as the owner's screenshots. Use two
# isolated opening-village checkpoints, real Mesa drawing and actual residency.
for point in 900 2300; do
  dir="$out/at-$point"; data="$dir/godot/app_userdata/Ma Sœur, la Lune"
  mkdir -p "$data"
  printf '%s\n' '{"cv":3,"quality":2,"fps":60,"auto":false,"cool":false,"language":"ar"}' > "$data/settings.json"
  XDG_DATA_HOME="$dir" LIBGL_ALWAYS_SOFTWARE=1 timeout --kill-after=15 360 xvfb-run -a -s "-screen 0 2200x1000x24" "$GODOT" --path project --rendering-method gl_compatibility --audio-driver Dummy --windowed --resolution 2048x838 --fixed-fps 60 -- --compact-atlas-preview-test --lite-tail-preview-test --mobile-perf-test --second-stage-scene-proof --bot --frames=8 --at="$point" > "$dir/areas.log" 2>&1
  if grep -E 'SCRIPT ERROR|Parse Error|missing art|SCENE_PROOF_FAIL|Lite texture manifest mismatch' "$dir/areas.log";then exit 1;fi
  grep -Eq "^SCENE_PROOF at_$point zone=village quality=2 room=ready stream=ready width=[0-9]+ height=[0-9]+ draws=[1-9][0-9]*$" "$dir/areas.log"
  python3 - "$dir" "$point" <<'PY'
import pathlib,re,sys
from PIL import Image,ImageStat
d=pathlib.Path(sys.argv[1]);p=sys.argv[2]
r=re.findall(r'^MOBILE_VILLAGE_RENDER at_'+p+r' world_height=(\d+) world_width=(\d+)$',(d/'areas.log').read_text(),re.M)
assert len(r)==1 and 500<=int(r[0][0])<=720 and int(r[0][1])>1000,r
files=list(d.rglob('at_'+p+'.png'));assert len(files)==1
x=Image.open(files[0]).convert('RGB'); assert x.width>=1280 and x.height>=700 and max(ImageStat.Stat(x).stddev)>2,(x.size,r)
print('MOBILE_ENTRY_REAL_FRAME',p,'world',r[0],'screen',x.size)
PY
done
