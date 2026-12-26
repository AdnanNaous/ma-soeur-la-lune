#!/bin/bash
# The gates of the phone version, one line each: gate, result, number. OK and FAIL are measured; PENDING needs a real phone in a hand.
#   source/test/mobile.sh                 all gates that need no phone, here (an hour on one core)      quick: without the full playthroughs
#   source/test/mobile.sh --jobs          the same gates as a list for the build machines (look.yml, twenty at once), as JSON
#   source/test/mobile.sh --judge DIR     the table from the logs that came back
#   GODOT=/path/to/godot  OUT=/where/the/logs/go  SLOT="command that waits for a free machine"  APK=/path/to/the/built.apk  ONLY="again gauge" (only these parts)
# A build may only be published when no line says FAIL. What a phone measures comes from the game itself: Credits, seven taps on the name.
cd "$(dirname "$0")/../.." || exit 2
GATES='every shader parameter exists on both sides|params
the 3D rooms are there and look as rendered|rooms
inside: stairs, floors, hide and seek, unload, levels|inside
every control answers a finger|touch
many fingers, calls, pocket, vibration, no memory|phone
20:9 to 1.1:1, folded while playing|fold
notches, both hands, buttons and words in millimetres|reach
six picture levels, pictures that come and go and fail|levels stream
every line of text fits and can be read|words
45 moments x 9 disturbances|moments
the same at 5 and at 240 pictures a second|slow quickframes
damaged and old saves and settings|broken
every place and every state opens|loads trail
death at every edge, both fights disturbed|edges keeper
painted scenes skipped, first and last minutes|cuts
title, menu, sound, self repair|title sound medic'
Z="mill crypt under cistern wood chapel spirit keep castle roof cliff lake"
PLAY="played to the credits, skill 1|pilot-1-1 pilot-1-2
played to the credits, skill .8|pilot-.8-1 pilot-.8-2
played to the credits, skill .6|pilot-.6-1 pilot-.6-2
played to the credits, skill .45|pilot-.45-1 pilot-.45-2
played to the credits with fingers on the glass|fingers-.8-1
random hands in twelve places|$(for z in $Z; do for s in ${SEEDS:-1 2 3}; do printf 'hands-%s-%s ' $z $s; done; done)
the Keeper does not fall to cheap tricks|mash pogo corner
two hours of play: nothing piles up|leak"
[ "$1" = quick ] && PLAY=; G="$GATES${PLAY:+
$PLAY}"
MODE=run; DIR=
if [ "$1" = --jobs ]; then
	source/test/run.sh --jobs $(echo "$G" | cut -d'|' -f2) | python3 -c 'import sys,json; j=json.load(sys.stdin); j.append({"tag":"parts","cmd":"ONLY=\"again torn gauge\" source/test/mobile.sh","lim":2400}); print(json.dumps(j))'; exit 0
fi
[ "$1" = --judge ] && { MODE=judge; DIR=$2; }
export GODOT=${GODOT:-$(command -v godot || command -v godot4)}; [ $MODE = judge ] || [ -x "$GODOT" ] || { echo "no godot: GODOT=/path/to/godot $0"; exit 2; }
export OUT=${OUT:-$(mktemp -d)} SLOT; mkdir -p "$OUT"; T="$OUT/mobile.txt"; : > "$T"; : > "$OUT/mobile_fails.txt"
on() { [ -z "$ONLY" ] || [[ " $ONLY " == *" $1 "* ]]; }
bad=0; row() { printf '%-54s %-8s %s\n' "$1" "$2" "$3" | tee -a "$T"; [ "$2" = FAIL ] && bad=1; return 0; }
gate() {   # "name" suites...: the suites of run.sh, counted
	g=$1; shift; if [ $MODE = judge ]; then r=$(source/test/run.sh --judge "$DIR" "$@" 2>&1); else r=$(source/test/run.sh "$@" 2>&1); fi
	a=$(echo "$r" | grep -c '^OK'); b=$(echo "$r" | grep -c '^FAIL'); x="$a checks"; case $1 in pilot-*|fingers-*) x=$(echo "$r" | grep -o 'total [0-9.]* min, deaths [0-9]*' | tr '\n' ';' | sed 's/total //g; s/;/   /g');; esac
	if [ "$b" = 0 ] && [ "$a" -gt 0 ]; then row "$g" OK "$x"; else row "$g" FAIL "$b of $((a+b)): $(echo "$r" | grep -m1 '^FAIL' | cut -c6-110)"; echo "$r" | grep '^FAIL' >> "$OUT/mobile_fails.txt"; fi
}
game() { h=$1; shift; HOME=$h $SLOT timeout 600 "$GODOT" --headless --fixed-fps 60 --path project -- --fast "$@" 2>&1; }
echo "MOBILE GATES  $(date -u '+%Y-%m-%d %H:%M') UTC  commit $(git log -1 --format=%h 2>/dev/null || cat .commit 2>/dev/null)" | tee -a "$T"
row GATE RESULT NUMBER
on suites && while IFS='|' read -r g l; do gate "$g" $l < /dev/null; done <<< "$G"
if [ $MODE = judge ]; then      # these three need two real processes or a clock: they ran as one job
	p=$(find "$DIR" -name parts.log | head -1)
	if [ -s "$p" ]; then while read -r l; do echo "$l" | tee -a "$T"; [[ "$l" == *" FAIL "* ]] && { bad=1; echo "$l" >> "$OUT/mobile_fails.txt"; }; done < <(grep '^killed\|^the measuring' "$p"); else row "killed in the background, torn saves, measuring mode" FAIL "no log came back"; fi
else
	if on again; then ok=0; no=0; w=      # the phone throws the game away and it starts again: real processes
		for i in 0 1 2 3 4 5 6 7 8 9 10 11; do
			h="$OUT/home_again$i"; rm -rf "$h"; mkdir -p "$h"; game "$h" --test=again --step=die --moment=$i > "$OUT/again$i.log"
			r=$(game "$h" --test=again --step=live --moment=$i | tee -a "$OUT/again$i.log"); a=$(echo "$r" | grep -ac '^TEST OK'); b=$(echo "$r" | grep -ac '^TEST FAIL\|SCRIPT ERROR')
			if [ "$b" = 0 ] && [ "$a" -ge 4 ]; then ok=$((ok+1)); else no=$((no+1)); w="$w $i"; echo "$r" | grep -a '^TEST FAIL\|SCRIPT ERROR' >> "$OUT/mobile_fails.txt"; fi
		done
		[ $no = 0 ] && row "killed in the background, started again" OK "$ok of 12 moments" || row "killed in the background, started again" FAIL "moments$w: $(tail -1 "$OUT/mobile_fails.txt" | cut -c1-90)"
	fi
	if on torn; then ok=0; no=0; last=
		h="$OUT/home_torn"; rm -rf "$h"; mkdir -p "$h"
		for i in 1 2 3 4 5 6 7 8 9 10; do
			HOME=$h timeout -s KILL "$((6+i%3)).$((i*7%10))" "$GODOT" --headless --path project -- --fast --test=again --step=write > /dev/null 2>&1
			game "$h" --test=again --step=read > "$OUT/torn$i.log"; grep -aq '^TEST OK' "$OUT/torn$i.log" && ok=$((ok+1)) || no=$((no+1)); last=$(grep -ao 'number .*' "$OUT/torn$i.log")
		done
		[ $no = 0 ] && row "killed while the save is being written" OK "$ok of 10 whole, $last" || row "killed while the save is being written" FAIL "$no of 10 lost"
	fi
	if on gauge; then mkdir -p "$OUT/home_gauge"      # the measuring mode itself: it must work; without a screen its numbers say nothing about a phone
		HOME="$OUT/home_gauge" $SLOT timeout 900 "$GODOT" --headless --path project -- --measure --walk=2 > "$OUT/gauge.log" 2>&1
		if grep -aq '^pictures ' "$OUT/gauge.log" && ! grep -aq 'SCRIPT ERROR' "$OUT/gauge.log"; then row "the measuring mode writes its file" OK "$(grep -a '^ways ' "$OUT/gauge.log" | tr -s ' ' | cut -c1-60)"; else row "the measuring mode writes its file" FAIL "see gauge.log"; fi
	fi
fi
if on export; then
	row "vibration allowed, internet not asked for" "$(grep -q '^permissions/internet=false' project/export_presets.cfg && grep -q '^permissions/vibrate=true' project/export_presets.cfg && echo OK || echo FAIL)" "export_presets.cfg"
	x=$(grep -L '^path.astc=' project/set/*.webp.import | xargs -r -n1 basename | tr '\n' ' '); [ -z "$x" ] && row "every room picture is imported for the graphics chip" OK "" || row "every room picture is imported for the graphics chip" FAIL "$x"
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
fi
if [ -z "$ONLY" ]; then      # only a phone can answer these. The game measures the first seven by itself (Credits, seven taps on the name, Walk by itself)
	for g in "cold start to the title" "ways between places, median and longest" "median, p95, p99 of a picture, 30 minutes" "60 pictures a second on a capable phone" "30 pictures a second on a weaker phone" "peak memory over 30 minutes" "heat and slowing down over 30 minutes"; do row "$g" PENDING "needs a phone: measure.txt"; done
	for g in "touch feel, reach of both thumbs" "strength and rhythm of the vibration" "a real call, a real fold, a real notch" "sound through speaker and headphones"; do row "$g" PENDING "needs a hand"; done
	echo; [ $bad = 0 ] && echo "NO GATE FAILED. The PENDING lines still stand between this and a promise about phones." || { echo "GATES FAILED: no build may be published."; sort -u "$OUT/mobile_fails.txt" | head -60; }
fi
exit $bad
