#!/bin/bash
# A short film of the game being played by the test player, every picture drawn (software renderer, slow). For the build machines (look.yml, "cmd").
#   source/test/clip.sh now|COMMIT OUT.avi [pictures] [game arguments...]     30 pictures a second; the same seed plays the same way
cd "$(dirname "$0")/../.." || exit 2
W=$1; O=$2; N=${3:-900}; shift 3; A=("$@"); [ ${#A[@]} = 0 ] && A=(--pilot --fast --from=wood --skill=.9 --seed=4); P=project
if [ "$W" != now ]; then git fetch -q --depth=1 origin "$W" || exit 1; mkdir -p "$OUT/old"; git archive "$W" project | tar -x -C "$OUT/old"; P="$OUT/old/project"; mkdir -p "$P/.godot"; cp -r project/.godot/imported "$P/.godot/" 2>/dev/null; cp project/project.godot "$P/project.godot.new"; grep '^textures/vram' "$P/project.godot.new" > /dev/null && sed -i 's#^textures/vram_compression/import_s3tc_bptc=.*#textures/vram_compression/import_s3tc_bptc=true#; s#^textures/vram_compression/import_etc2_astc=.*#textures/vram_compression/import_etc2_astc=false#' "$P/project.godot"; for i in 1 2; do "$GODOT" --headless --path "$P" --import > /dev/null 2>&1; done; fi
U="$HOME/.local/share/godot/app_userdata/Ma Sœur, la Lune"; mkdir -p "$U"; echo '{"quality":3,"cv":3,"auto":false,"fps":60}' > "$U/settings.json"
xvfb-run -a -s "-screen 0 960x432x24" "$GODOT" --path "$P" --rendering-driver opengl3 --audio-driver Dummy --resolution 960x432 --fixed-fps 30 --write-movie "$O" --quit-after "$N" -- "${A[@]}" 2>&1 | grep -a "PILOT\|ERROR\|movie" | tail -40
ls -la "$O"
