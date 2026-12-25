# play.sh SECS FROM [args]  (own save folder, so several can run side by side)
cd /home/claude/dev; export XDG_DATA_HOME=/tmp/pl_$2; rm -rf $XDG_DATA_HOME; timeout $1 /home/claude/kit/tools/godot --headless --path . -- --bot --play --from=$2 "${@:3}" > /home/claude/work/play_$2.log 2>&1
grep -E "PLAY|SCRIPT|ERROR|at: [a-zA-Z_]+ \(res" /home/claude/work/play_$2.log | awk '!s[$0]++' | head -60
