#!/bin/bash
# go.sh "look opzioni" ... : ogni bozza in out/<look>
export BOZ=$(cd "$(dirname "$0")" && pwd); cd "$(git -C "$BOZ" rev-parse --show-toplevel)"
one(){ set -- $1; k=$1; shift; mkdir -p $BOZ/out/$k; timeout 115 xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --resolution 1920x1080 --fixed-fps 60 --path . --script $BOZ/run.gd -- --quit-at-end --look=${k%%_*} --shots=$BOZ/out/$k "$@" > $BOZ/out/$k/log 2>&1; echo "$k $?"; grep -aE "SHADER ERROR|SCRIPT ERROR|Parse Error|error\(" -A3 $BOZ/out/$k/log | head -12; }
export -f one; printf '%s\n' "$@" | xargs -P 4 -I{} bash -c 'one "{}"'
