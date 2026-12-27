#!/bin/bash
# monta: ogni fotogramma vale 1/30 di secondo
cd /tmp/claude-0/s/933996924014/scratchpad/bozza
one(){ o=$1; w=$2; shift 2; : > $o.txt; for p in "$@"; do ls $PWD/f_$p/*.png | sed "s/.*/file '&'\nduration 0.0333333/" >> $o.txt; done
 ffmpeg -v error -y -f concat -safe 0 -r 30 -i $o.txt -i $w -vf "eq=gamma=1.12,fps=30" -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 192k -shortest $o.mp4; ffprobe -v error -show_entries format=duration,size -of csv=p=0 $o.mp4; }
one lago_si si.wav a b c d e f & one lago_no no.wav n1 n2 & wait
