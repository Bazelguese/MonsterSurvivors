#!/bin/bash
cd /home/user/MonsterSurvivors; mkdir -p /tmp/claude-0/s/012365472080/scratchpad/w/an
LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=${T:-2} timeout ${L:-580} xvfb-run -a -s "-screen 0 1280x720x24" tools/godot.sh --path . --fixed-fps 60 --resolution 1280x720 res://_bozza/anima.tscn -- "$@" 2>&1 | grep -E "SCRIPT ERROR|SHADER ERROR|Parse|maschere|anima.gd" | sort | uniq -c | head -12
