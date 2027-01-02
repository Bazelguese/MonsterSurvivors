cd /home/user/MonsterSurvivors; P=/tmp/claude-0/s/199750628405/scratchpad/premi; V=$1
R(){ n=$1; shift; mkdir -p $P/$V$n; timeout 1500 xvfb-run -a -s "-screen 0 1600x900x24" tools/godot.sh --path . --fixed-fps 30 --resolution 1600x900 $P/film.tscn -- --tour --roll --frames=$P/$V$n "$@" > $P/$V$n.log 2>&1; echo "$V$n $?"; }
R 0 --kind=0 --place=2 --turn=60 --fight=7 & R 1 --kind=1 --place=4 --turn=300 --fight=5 & R 2 --kind=2 --place=3 --turn=0 --fight=7 & wait
