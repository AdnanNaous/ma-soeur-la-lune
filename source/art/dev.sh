#!/bin/bash
# fast local copy: textures stay uncompressed here; ASTC compression happens in the release build
set -e
D=/home/claude/dev; mkdir -p $D; rsync -a --delete --exclude .godot --exclude '*.import' /home/claude/game/ $D/
sed -i '/^\[importer_defaults\]/,/^$/d; /import_etc2_astc/d; /import_s3tc_bptc/d' $D/project.godot
printf '\n[importer_defaults]\n\ntexture={\n"mipmaps/generate": true\n}\n' >> $D/project.godot
cd $D; /home/claude/kit/tools/godot --headless --path . --import > /home/claude/work/dev_imp.log 2>&1; grep -E "ERROR|Error" /home/claude/work/dev_imp.log | sort | uniq -c | head
