#!/bin/bash
# All automatic tests of the game, without a window. One line for each test, OK or FAIL; the exit code is 1 when something failed.
#   source/test/run.sh                 everything a change can break in a quarter of an hour
#   source/test/run.sh loads moments   only these suites          source/test/run.sh long    pilots, random hands and two hours of play too
#   source/test/run.sh --jobs long     the same as a list of jobs for the build machines (look.yml, twenty at once), as JSON
#   source/test/run.sh --judge DIR long    reads the logs that came back from there and says OK or FAIL
#   after a change of the story: run pilot-.8-1, then copy OUT/home_pilot-.8-1/.../trail.jsonl to source/test/trail.jsonl (every state a save can have)
#   GODOT=/path/to/godot  JOBS=2  SEED=3  SLOT="nice"  FULL=1 (load every picture as a phone does, slower)   OUT=/where/the/logs/go
cd "$(dirname "$0")/../.." || exit 2
MODE=run; [ "$1" = --jobs ] && { MODE=jobs; shift; }; [ "$1" = --judge ] && { MODE=judge; DIR=$2; shift 2; }
GODOT=${GODOT:-$(command -v godot || command -v godot4)}; [ $MODE != run ] || [ -x "$GODOT" ] || { echo "no godot: GODOT=/path/to/godot $0"; exit 2; }
OUT=${OUT:-$(mktemp -d)}; mkdir -p "$OUT"; SEED=${SEED:-1}; JOBS=${JOBS:-1}
FAST=--fast; [ -n "$FULL" ] && FAST=
BASE="params rooms inside touch medic title levels stream sound loads broken cuts fold reach phone levels stream edges moments keeper slow quickframes trail"
PLAY="fingers-.8-1 pilot-1-1 pilot-.8-1 pilot-.6-1 pilot-.45-1 pilot-1-2 pilot-.8-2 pilot-.6-2 pilot-.45-2 mash pogo corner"
HANDS="$(for z in mill crypt under cistern wood chapel spirit keep castle roof cliff lake; do for s in 1 2 3 4 5; do echo hands-$z-$s; done; done)"
L=${*:-$BASE}; [ "$L" = long ] && L="$BASE $PLAY $HANDS leak"; [ "$L" = onlylong ] && L="$PLAY $HANDS leak"; [ "$L" = play ] && L=$PLAY; [ "$L" = hands ] && L=$HANDS
spec() {   # what a name means: fps, lim, a (arguments; a + stands for a space in --only)
	n=$1; fps=60; lim=1500; q=$FAST; a=()
	case $n in
		touch) a=(--bot --frames=4 --at=900 --do=touch);;
		medic) a=(--bot --frames=4 --at=900 --do=medic);;
		words) a=(--bot --frames=2 --at=900 --do=words);;
		slow) fps=5; a=(--test=moments --seed=$SEED --only=e+x+p);;       # five pictures a second
		quickframes) fps=240; a=(--test=moments --seed=$SEED --only=e+x+p);;
		pilot-*) lim=3000; IFS=- read -r _ k s <<< "$n"; q=; [ "$s" = 2 ] && fps=30; a=(--pilot --watch --trail --skill=$k --seed=$s);;
		fingers-*) lim=3000; IFS=- read -r _ k s <<< "$n"; q=; a=(--pilot --fingers --watch --skill=$k --seed=$s);;      # the whole game over the glass
		mash|pogo|corner) a=(--wrong=$n --watch --secs=400 --seed=$SEED);;
		hands-*) lim=2400; IFS=- read -r _ z s <<< "$n"; [ $((s%2)) = 1 ] && fps=30; a=(--wrong=monkey --watch --secs=400 --seed=$s --from=$z);;
		leak) lim=5000; a=(--test=leak --seed=$SEED);;
		*) a=(--test=$n --seed=$SEED);;
	esac
	[ -n "$q" ] && a=($q "${a[@]}")
}
judge() {   # NAME LOG EXITCODE: what the log means
	n=$1; f=$2; r=$3; spec "$n"
	[ -s "$f" ] || { echo "FAIL $n: no log came back"; return; }
	grep -a "^TEST \(OK\|FAIL\)" "$f" | sed 's/^TEST //'
	grep -a "^TOUCH \(OK\|FAIL\)" "$f" | sed "s/^TOUCH \(OK\|FAIL\) */\1 $n: /"
	grep -aq handle_crash "$f" && echo "FAIL $n: the engine crashed"
	[ "$r" = 124 ] && echo "FAIL $n: did not end in $lim s"
	case $n in
		pilot-*|fingers-*) if grep -aq "CREDITS" "$f"; then echo "OK   $n: $(grep -a CREDITS "$f" | cut -d' ' -f3- | cut -c1-120)"; else echo "FAIL $n: never saw the credits"; fi
			grep -a "STUCK" "$f" | sort -u -k4 | sed "s/^/FAIL $n: /" | cut -c1-160;;
		mash|pogo|corner) if grep -aq "KEEPER FELL" "$f"; then echo "FAIL $n: he falls to the cheap way"; elif grep -aq "WRONG.*END" "$f"; then echo "OK   $n: he stands"; else echo "FAIL $n: did not end"; fi;;
		hands-*) if ! grep -aq "WRONG.*END" "$f"; then echo "FAIL $n: did not end"; elif ! grep -aq "BROKEN" "$f"; then echo "OK   $n: $(grep -a "WRONG.*END" "$f" | cut -d: -f2- | cut -c1-120)"; fi;;
		words) a=$(grep -ac '^WORDS ok' "$f"); b=$(grep -ac '^WORDS FAIL' "$f"); [ "$b" = 0 ] && [ "$a" -gt 0 ] && echo "OK   words: $a lines fit" || { grep -a '^WORDS FAIL' "$f" | sed 's/^WORDS FAIL/FAIL words:/' | cut -c1-160; [ "$a" -gt 0 ] || echo "FAIL words: nothing measured"; };;
		touch|medic) grep -aq "^TOUCH OK" "$f" || echo "FAIL $n: nothing tested";;
		*) grep -aq "^TEST END" "$f" || echo "FAIL $n: did not end";;
	esac
	grep -a "BROKEN" "$f" | sed "s/^/FAIL $n: /" | cut -c1-200
	case $n in medic|broken) ;; *) grep -a "^REPAIR" "$f" | grep -v "save restored" | sort | uniq -c | sed "s/^/FAIL $n: /";; esac
	case $n in pilot-*|fingers-*|hands-*|mash|pogo|corner) grep -a "^WATCH SUM" "$f" | sed "s/^WATCH SUM/FAIL $n: picture:/";; esac
	grep -a -A1 "SCRIPT ERROR\|SHADER ERROR\|Parse Error\|missing art\|no audio\|no model" "$f" | grep -v "^--" | paste - - | sed 's/  */ /g' | sort | uniq -c | sed "s/^ */FAIL $n: x/" | cut -c1-260 | head -12
}
one() {
	n=$1; f="$OUT/$n.log"; spec "$n"
	if [ "$n" = params ]; then { { python3 source/test/shader_params.py && python3 source/test/levels.py; } > "$f" && echo "OK   params: every shader parameter exists" || sed 's/^/FAIL params: /' "$f"; } | tee "$f.res"; return; fi
	h="$OUT/home_$n"; rm -rf "$h"; mkdir -p "$h"
	for try in 1 2; do
		HOME=$h $SLOT timeout $lim "$GODOT" --headless --fixed-fps $fps --path project -- "${a[@]}" > "$f" 2>&1; r=$?
		# the engine's sound thread can fall over when a test runs a thousand pictures a second (freed bus details); once is not the game's fault
		grep -aq handle_crash "$f" && [ $try = 1 ] && { cp "$f" "$f.crash"; echo "NOTE $n: the engine crashed, tried again ($f.crash)"; continue; }
		break
	done
	judge "$n" "$f" $r > "$f.res"
	cat "$f.res"
}
case $MODE in
	jobs) for n in $L; do [ "$n" = params ] && continue; spec "$n"; printf '{"tag":"%s","args":"%s","fps":%d,"lim":%d}\n' "$n" "${a[*]}" $fps $lim; done | python3 -c 'import sys,json; print(json.dumps([json.loads(l) for l in sys.stdin]))'; exit 0;;
	judge) for n in $L; do if [ "$n" = params ]; then one params; else f=$(find "$DIR" -name "$n.log" 2>/dev/null | head -1); judge "$n" "$f" 0 | tee "$OUT/$n.log.res"; fi; done;;
	*) export -f one spec judge; export OUT GODOT SEED FAST SLOT
		if [ "$JOBS" -gt 1 ]; then echo "$L" | tr ' \n' '\n\n' | grep . | xargs -P "$JOBS" -I{} bash -c 'one {}'; else for n in $L; do one "$n"; done; fi;;
esac
T=$(for n in $L; do echo "$OUT/$n.log.res"; done); o=$(cat $T 2>/dev/null | grep -c "^OK"); b=$(cat $T 2>/dev/null | grep -c "^FAIL")
echo "---- $o OK, $b FAIL   logs: ${DIR:-$OUT}"
[ "$b" = 0 ]
