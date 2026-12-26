#!/bin/bash
# The gates of the phone version, one line each: gate, result, number. OK and FAIL are measured here; PENDING needs a real phone in a hand.
#   source/test/mobile.sh            all gates that need no phone (about half an hour on one core)
#   source/test/mobile.sh quick      without the full playthroughs
#   GODOT=/path/to/godot  OUT=/where/the/logs/go  SLOT="command that waits for a free machine"  APK=/path/to/the/built.apk
# A build may only be published when no line says FAIL. What a phone measures comes from the game itself: Credits, seven taps on the name.
cd "$(dirname "$0")/../.." || exit 2
GODOT=${GODOT:-$(command -v godot || command -v godot4)}; [ -x "$GODOT" ] || { echo "no godot: GODOT=/path/to/godot $0"; exit 2; }
export GODOT OUT=${OUT:-$(mktemp -d)} SLOT; mkdir -p "$OUT"; T="$OUT/mobile.txt"; : > "$T"
on() { [ -z "$ONLY" ] || [[ " $ONLY " == *" $1 "* ]]; }     # ONLY="again gauge": only these parts
bad=0; row() { printf '%-52s %-8s %s\n' "$1" "$2" "$3" | tee -a "$T"; [ "$2" = FAIL ] && bad=1; return 0; }
gate() { on suites || return 0   # gate "name" suites...: the suites of run.sh, counted
	n=$1; shift; r=$(source/test/run.sh "$@" 2>&1); a=$(echo "$r" | grep -c '^OK'); b=$(echo "$r" | grep -c '^FAIL')
	if [ "$b" = 0 ] && [ "$a" -gt 0 ]; then row "$n" OK "$a checks"; else row "$n" FAIL "$b of $((a+b)): $(echo "$r" | grep -m1 '^FAIL' | cut -c6-110)"; echo "$r" | grep '^FAIL' >> "$OUT/mobile_fails.txt"; fi
}
game() { h=$1; shift; HOME=$h $SLOT timeout 600 "$GODOT" --headless --fixed-fps 60 --path project -- --fast "$@" 2>&1; }
echo "MOBILE GATES  $(date -u '+%Y-%m-%d %H:%M') UTC  commit $(git log -1 --format=%h 2>/dev/null || cat .commit 2>/dev/null)  $(nproc) cores, no screen" | tee -a "$T"
row "GATE" "RESULT" "NUMBER"
# 1 ---- shaders and levels
if [ -f source/test/shader_params.py ]; then r=$(python3 source/test/shader_params.py 2>&1); c=$?; [ $c = 0 ] && row "every shader parameter exists on both sides" OK "$(echo "$r" | tail -1 | cut -c1-60)" || row "every shader parameter exists on both sides" FAIL "$(echo "$r" | tail -1 | cut -c1-90)"; fi
# 6 ---- behaviour
gate "every control answers a finger" touch
gate "many fingers, calls, pocket, vibration, no memory" phone
gate "20:9 to 1.1:1, folded while playing" fold
gate "42 moments x 9 disturbances" moments
gate "the same at 5 and at 240 pictures a second" slow quickframes
gate "damaged and old saves and settings" broken
gate "every place and every state opens" loads trail
gate "death at every edge, both fights disturbed" edges keeper
gate "painted scenes skipped, first and last minutes" cuts
gate "title, menu, sound" title sound medic
ls project/scripts/TestRooms.gd > /dev/null 2>&1 && gate "the 3D rooms: stairs, floors, unload, levels" rooms
if on words; then r=$(game "$OUT/home_words" --bot --frames=2 --at=900 --do=words | tee "$OUT/words.log"); a=$(echo "$r" | grep -ac '^WORDS ok'); b=$(echo "$r" | grep -ac '^WORDS FAIL')
if [ "$b" = 0 ] && [ "$a" -gt 0 ]; then row "every line of text fits and can be read" OK "$a lines"; else row "every line of text fits and can be read" FAIL "$b of $((a+b)) lines (words.log)"; fi; fi
# 6 ---- the phone kills the game, and it starts again: real processes
if on again; then ok=0; no=0; w=
for i in 0 1 2 3 4 5 6 7 8 9 10 11; do
	h="$OUT/home_again$i"; rm -rf "$h"; mkdir -p "$h"; game "$h" --test=again --step=die --moment=$i > "$OUT/again$i.log"
	r=$(game "$h" --test=again --step=live --moment=$i | tee -a "$OUT/again$i.log"); a=$(echo "$r" | grep -ac '^TEST OK'); b=$(echo "$r" | grep -ac '^TEST FAIL\|SCRIPT ERROR')
	if [ "$b" = 0 ] && [ "$a" -ge 4 ]; then ok=$((ok+1)); else no=$((no+1)); w="$w $i"; fi
done
[ $no = 0 ] && row "killed in the background, started again" OK "$ok of 12 moments" || row "killed in the background, started again" FAIL "moments$w"; fi
if on torn; then ok=0; no=0
for i in 1 2 3 4 5 6 7 8 9 10; do
	h="$OUT/home_torn"; [ $i = 1 ] && rm -rf "$h"; mkdir -p "$h"
	HOME=$h timeout -s KILL "$((3+i%3)).$((i*7%10))" "$GODOT" --headless --path project -- --fast --test=again --step=write > /dev/null 2>&1
	game "$h" --test=again --step=read > "$OUT/torn$i.log"; grep -aq '^TEST OK' "$OUT/torn$i.log" && ok=$((ok+1)) || no=$((no+1))
done
[ $no = 0 ] && row "killed while the save is being written" OK "$ok of 10 whole" || row "killed while the save is being written" FAIL "$no of 10 lost"; fi
# 8 ---- played through
if [ "$1" != quick ] && on play; then
	for k in 1 .8 .6 .45; do r=$(source/test/run.sh pilot-$k-1 2>&1); f=$(echo "$r" | grep -c '^FAIL'); [ "$f" = 0 ] && row "played to the credits, skill $k" OK "$(echo "$r" | grep -m1 -o 'total [0-9.]* min, deaths [0-9]*')" || row "played to the credits, skill $k" FAIL "$(echo "$r" | grep -m1 '^FAIL' | cut -c6-100)"; done
	r=$(source/test/run.sh fingers-.8-1 2>&1); f=$(echo "$r" | grep -c '^FAIL'); [ "$f" = 0 ] && row "played to the credits with real fingers on the glass" OK "$(echo "$r" | grep -m1 -o 'total [0-9.]* min, deaths [0-9]*')" || row "played to the credits with real fingers on the glass" FAIL "$(echo "$r" | grep -m1 '^FAIL' | cut -c6-100)"
	gate "random hands in twelve places" $(for z in mill crypt under cistern wood chapel spirit keep castle roof cliff lake; do echo hands-$z-1; done)
	gate "the Keeper does not fall to cheap tricks" mash pogo corner
fi
# 8 ---- the measuring mode itself, on this machine and without a screen: it must work, the numbers say nothing about a phone
if on gauge; then mkdir -p "$OUT/home_gauge"; r=$(HOME="$OUT/home_gauge" $SLOT timeout 900 "$GODOT" --headless --path project -- --measure --walk=2 2>&1 | tee "$OUT/gauge.log")
if echo "$r" | grep -aq '^pictures '; then row "the measuring mode writes its file" OK "$(echo "$r" | grep -a '^ways ' | tr -s ' ' | cut -c1-60)"; else row "the measuring mode writes its file" FAIL "see gauge.log"; fi; fi
grep -q '^permissions/vibrate=true' project/export_presets.cfg && ! grep -A3 'name="Android"' project/export_presets.cfg | grep -q nothing && row "vibration allowed, internet not asked for" "$(grep -q '^permissions/internet=false' project/export_presets.cfg && echo OK || echo FAIL)" "export_presets.cfg"
x=$(python3 - <<'PY'
import re,fnmatch,os
s=open('project/export_presets.cfg').read(); bad=[]
for e in re.findall(r'exclude_filter="(.*?)"',s):
    pat=[p.strip() for p in e.split(',')]
    for f in os.listdir('project/scripts'):
        if f.endswith('.gd') and (f.startswith('Test') or f in ('Pilot.gd','Wrong.gd','Shots.gd')) and not any(fnmatch.fnmatch('scripts/'+f,p) for p in pat): bad.append(f)
print(' '.join(sorted(set(bad))))
PY
); [ -z "$x" ] && row "no test code in the build" OK "" || row "no test code in the build" FAIL "$x"
[ -n "$APK" ] && [ -f "$APK" ] && row "size of the APK" OK "$(($(stat -c %s "$APK")/1048576)) MB"
# ---- only a phone can answer these. The game measures them itself (Credits, seven taps on the name, Walk by itself 30 minutes)
P="needs a phone: measure.txt"
for g in "cold start to the title, 3 starts" "ways between places, median and longest" "median, p95, p99 of a picture, 30 minutes" "60 pictures a second on a capable phone" "30 pictures a second on a weaker phone" "peak memory over 30 minutes" "heat and slowing down over 30 minutes"; do row "$g" PENDING "$P"; done
for g in "touch feel, reach of both thumbs" "strength and rhythm of the vibration" "a real call, a real fold, a real notch" "sound through speaker and headphones"; do row "$g" PENDING "needs a hand"; done
echo; [ $bad = 0 ] && echo "NO GATE FAILED. The PENDING lines still stand between this and a promise about phones." || echo "GATES FAILED: no build may be published. Details: $OUT/mobile_fails.txt"
exit $bad
