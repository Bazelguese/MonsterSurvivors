#!/bin/bash
cd /home/user/MonsterSurvivors; LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=${T:-1} timeout ${L:-580} xvfb-run -a -s "-screen 0 1280x720x24" tools/godot.sh --path . --fixed-fps 24 --resolution 1280x720 res://_bozza/passi.tscn -- "$@" 2>&1 | grep -E "SCRIPT ERROR|SHADER ERROR|Parse|passi.gd" | sort | uniq -c | head -12
