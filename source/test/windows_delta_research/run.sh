#!/usr/bin/env bash
# Cloud/Linux measurement only, not a release builder. No asset writes.
set -euo pipefail
if [[ $# != 3 ]]; then echo 'Usage: run.sh OLD_ZIP NEW_EXPORT_DIR EMPTY_OUTPUT_DIR' >&2; exit 2; fi
here=$(cd "$(dirname "$0")" && pwd)
old=$(realpath "$1"); new=$(realpath "$2"); out=$(realpath -m "$3")
[[ -f "$old" && -d "$new" && ! -e "$out" ]]
mkdir "$out"
cc -O3 -shared -fPIC "$here/gear.c" -o "$out/cdc.so"
for name in measure_cdc measure_pck measure_followup; do
  python3 "$here/$name.py" "$old" "$new" "$out" | tee "$out/$name.log"
done
