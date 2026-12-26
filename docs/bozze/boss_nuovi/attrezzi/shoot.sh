#!/bin/bash
# shoot.sh lavoro lavoro ... : fotografa nella radura
cd /home/user/MonsterSurvivors; LIBGL_ALWAYS_SOFTWARE=1 timeout 170 xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --path . --fixed-fps 60 --resolution 1920x1080 res://_bozza/foto.tscn -- "$@" 2>&1 | grep -iE "error|script" | head -5
