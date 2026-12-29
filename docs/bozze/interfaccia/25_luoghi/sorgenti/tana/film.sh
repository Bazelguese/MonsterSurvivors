cd /home/user/MonsterSurvivors; D=/tmp/claude-0/s/199750628405/scratchpad/tana
xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --path . --write-movie $D/${1:-film}.avi --fixed-fps 30 --resolution ${2:-1920x1080} $D/shoot.tscn -- --only=film --part=4 --shots=$D --roll $D/${3:-e}.txt > $D/${1:-film}.log 2>&1
