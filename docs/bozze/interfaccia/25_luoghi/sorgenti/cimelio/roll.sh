cd /home/user/MonsterSurvivors; S=/tmp/claude-0/s/199750628405/scratchpad
R(){ n=$1; shift; mkdir -p $S/cim/$n; find $S/cim/$n -name '*.jpg' -delete; timeout 1500 xvfb-run -a -s "-screen 0 1600x900x24" tools/godot.sh --path . --fixed-fps 30 --resolution 1600x900 $S/cim/film.tscn -- --tour --roll --frames=$S/cim/$n "$@" > $S/cim/$n.log 2>&1; echo "$n $? $(ls $S/cim/$n | wc -l)"; grep -aE "SCRIPT ERROR|errori" -A2 $S/cim/$n.log | head -4; }
R r0 --place=0 --turn=0 & R r1 --place=3 --turn=300 --relics=hourglass,mortar,banner --fight=5 & wait
R r2 --place=0 --turn=330 --kind=1 --relics=horn,glass,staff --fight=4
