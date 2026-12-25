#!/bin/bash
# build + sync + screenshots:  ./iter.sh SECS POINTS [extra args]
cd /home/claude/work; sh build.sh; python3 fixinfer.py | grep -v "^[0-9]* [0-9]*$"; ./dev.sh; rm -f shots/*; S=$1; P=$2; shift 2
timeout $S ./run.sh $((S-8)) -- --bot --at=$P "$@" > shot.log 2>&1; grep -E "ERROR|at: [a-z_A-Z]+ \(res" shot.log | grep -v "status < 0" | sort | uniq -c | sort -rn | head -14; ls shots
