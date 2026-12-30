cd /home/user/MonsterSurvivors; rm -f /tmp/claude-0/s/199750628405/scratchpad/patto/fatto
R(){ timeout 1600 xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --path . --write-movie /tmp/claude-0/s/199750628405/scratchpad/patto/p$1.avi --fixed-fps 30 --resolution 1920x1080 /tmp/claude-0/s/199750628405/scratchpad/patto/film.tscn -- --tour --roll --half=$1 > /tmp/claude-0/s/199750628405/scratchpad/patto/p$1.log 2>&1; echo "p$1 $?" >> /tmp/claude-0/s/199750628405/scratchpad/patto/fatto; }
R 1 & R 2 & wait; echo tutto >> /tmp/claude-0/s/199750628405/scratchpad/patto/fatto
