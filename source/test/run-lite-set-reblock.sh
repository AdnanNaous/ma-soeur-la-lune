#!/usr/bin/env bash
# Disposable Android Lite checkout after normal texture imports and existing gates.
set -euo pipefail
: "${GODOT:?pinned Godot}"
out="${1:?evidence directory}"
mkdir -p "$out";out="$(realpath "$out")"
timeout 300 "$GODOT" --headless --path project --script "$PWD/source/test/lite-set-native-proof.gd" -- --manifest="$out/native-before.json" > "$out/native-before.log" 2>&1
grep -q 'LITE_SET_NATIVE_MESH_CHECKS=7 FAILURES=0' "$out/native-before.log"
python3 -B source/test/reblock_lite_set_resources.py --project project --proof "$out/reblock-proof.json"
timeout 300 "$GODOT" --headless --path project --script "$PWD/source/test/lite-set-native-proof.gd" -- --manifest="$out/native-after.json" > "$out/native-after.log" 2>&1
grep -q 'LITE_SET_NATIVE_MESH_CHECKS=7 FAILURES=0' "$out/native-after.log"
if grep -E 'SCRIPT ERROR|Parse Error|Missing native mesh' "$out"/native-*.log; then exit 1;fi
python3 - "$out" <<'PY'
import json,pathlib,sys,statistics
p=pathlib.Path(sys.argv[1]);a=json.loads((p/'native-before.json').read_text());b=json.loads((p/'native-after.json').read_text())
assert set(a)==set(b) and len(a)==7
timings=[]
for n in a:
    old_samples=a[n].pop('read_usec_samples');new_samples=b[n].pop('read_usec_samples')
    assert len(old_samples)==len(new_samples)==3
    old=statistics.median(old_samples);new=statistics.median(new_samples)
    assert new<=max(old*1.35,old+15000), f'native load regression {n}: {old} -> {new} usec'
    assert a[n]==b[n], 'native geometry/dependency mismatch '+n
    timings.append({'name':n,'before_usec_median':old,'after_usec_median':new,'before_samples':old_samples,'after_samples':new_samples})
(p/'native-comparison.json').write_text(json.dumps({'exact_native_meshes':7,'timings':timings,'note':'host native cold load diagnostic only; actual scene and device gates remain'},indent=2)+'\n')
print('LITE_SET_NATIVE_EQUIVALENCE_CHECKS=7 FAILURES=0')
PY
