#!/bin/bash
# The same places before and after, for the eye: pictures of an old commit and of the files as they are now, side by side.
#   source/test/pair.sh COMMIT OUT.png ["900,2300,21000:-4"]     GODOT=/path/to/godot  SLOT=...  WORK=/a/folder/that/may/stay (the old commit is imported once: slow)
# Software rendering (xvfb) is enough, one to three seconds a picture. LEVEL=3 is High, RES=1100x495 a phone held sideways.
cd "$(dirname "$0")/../.." || exit 2
C=${1:?commit}; O=${2:?picture}; P=${3:-"900,2300,4300,6300,7430,9900,12000:-484,21000:-4,23300:-4,27900:-4,28040:-474,31000:-4,34400:-4,42700:-4,46600:-4,52600:-4,56300:-1466,61900:-4,70300:-4,78400:-4"}
GODOT=${GODOT:-$(command -v godot)}; WORK=${WORK:-$(mktemp -d)}; RES=${RES:-1100x495}; LEVEL=${LEVEL:-3}
B="$WORK/$C"; if [ ! -d "$B/project" ]; then mkdir -p "$B"; git archive "$C" project | tar -x -C "$B"; [ -d "${DG:-project/.godot}" ] && cp -rL "${DG:-project/.godot}" "$B/project/.godot"; $SLOT "$GODOT" --headless --path "$B/project" --import > "$B/import.log" 2>&1; fi
shoot() {   # project folder
	h="$WORK/home_$1"; u="$h/.local/share/godot/app_userdata/Ma Sœur, la Lune"; rm -rf "$h"; mkdir -p "$u"; echo "{\"quality\":$LEVEL,\"cv\":3,\"auto\":false}" > "$u/settings.json"
	HOME=$h $SLOT timeout 3000 xvfb-run -a -s "-screen 0 ${RES}x24" "$GODOT" --fixed-fps 60 --path "$2" --rendering-driver opengl3 --audio-driver Dummy --resolution "$RES" -- --bot --fast "--at=$P" --frames=8 > "$WORK/shoot_$1.log" 2>&1
	rm -rf "$WORK/pic_$1"; mkdir -p "$WORK/pic_$1"; cp "$u"/shots/*.png "$WORK/pic_$1/" 2>/dev/null; ls "$WORK/pic_$1" | wc -l
}
[ -n "$(ls "$WORK/pic_before_$C" 2>/dev/null)" ] || shoot "before_$C" "$B/project"
[ "$ONLY" = before ] && exit 0
shoot after project
${PY:-python3} - "$WORK/pic_before_$C" "$WORK/pic_after" "$O" <<'PY'
import cv2,sys,os,numpy as np
a,b,o=sys.argv[1:4]; R=[]
for n in sorted(set(os.listdir(a))&set(os.listdir(b))):
    x,y=cv2.imread(a+'/'+n),cv2.imread(b+'/'+n)
    if x is None or y is None or x.shape!=y.shape: continue
    d=float(np.abs(x.astype(int)-y).mean())
    r=np.concatenate([x,np.zeros((x.shape[0],8,3),np.uint8),y],1); cv2.putText(r,'%s   before | after   difference %.1f'%(n[:-4],d),(12,26),0,.7,(230,230,230),1,cv2.LINE_AA); R.append(r); print('%-24s %5.1f'%(n[:-4],d))
if R: cv2.imwrite(o,np.concatenate(R,0)); print(o,len(R))
PY
