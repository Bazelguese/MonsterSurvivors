#!/bin/bash
cd /home/user/MonsterSurvivors; LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=${T:-2} timeout 110 xvfb-run -a -s "-screen 0 1280x720x24" tools/godot.sh --path . --fixed-fps 24 --resolution 1280x720 res://_bozza/busto.tscn -- "$@" 2>&1 | grep -E "ERROR|Parse|busto.gd" | sort | uniq -c | head -12
