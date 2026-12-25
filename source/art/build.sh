#!/bin/bash
# project/scripts/*.gd is the only copy of the game code: edit it there.
# This checks it: rescans classes, repairs `:=` where Godot cannot infer a type, prints any parse error.
#   source/art/build.sh /path/to/godot
cd "$(dirname "$0")/../.." || exit 1
GD=${1:-godot}
"$GD" --headless --path project --import > /dev/null 2>&1
python3 source/art/fixinfer.py "$GD"
