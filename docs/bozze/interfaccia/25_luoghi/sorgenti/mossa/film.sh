D=/tmp/claude-0/s/199750628405/scratchpad/mossa; cd /home/user/MonsterSurvivors
F(){ n=$1; shift; timeout 1500 xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --path . --write-movie $D/$n.avi --fixed-fps 30 --resolution 1920x1080 $D/film.tscn -- --tour --roll --deep=0.95 "$@" > $D/$n.log 2>&1; echo "$n $?" >> $D/fatto; }
F f1 "--jobs=furetto_mascherato:signatures/fleche:learn" & F f2 "--jobs=talpa_geode:earth/upheaval:swap:body/flurry:2" & F f3 "--jobs=medusa_ciclope:water/rogue_wave:learn" & wait; echo tutto >> $D/fatto
