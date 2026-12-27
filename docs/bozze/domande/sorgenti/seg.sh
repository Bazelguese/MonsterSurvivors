#!/bin/bash
# seg.sh nome da a [--no]
D=/tmp/claude-0/s/933996924014/scratchpad/bozza; cd /home/user/MonsterSurvivors; mkdir -p $D/f_$1
timeout 1500 xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --path . --fixed-fps 24 --write-movie $D/f_$1/a.png --script $D/lake.gd -- --from=$2 --to=$3 $4 > $D/f_$1.log 2>&1
echo "$1 $(ls $D/f_$1/*.png | wc -l) fotogrammi, errori: $(grep -c 'SCRIPT ERROR\|SHADER ERROR' $D/f_$1.log)"
