D=/tmp/claude-0/s/199750628405/scratchpad/carte; cd /home/user/MonsterSurvivors
F(){ timeout 1200 xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --path . --write-movie $D/$1.avi --fixed-fps 30 --resolution 1920x1080 $D/film.tscn -- --tour --roll --fight=8 --code=$2 --place=$3 --seed=5 --levels=2 > $D/$1.log 2>&1; }
F fb LUNAAA 2 & F fc LUNAAA 0 & wait; grep -h "TAGLIO\|CARTA\|SCRIPT" $D/fc.log $D/fb.log | cut -c1-90
