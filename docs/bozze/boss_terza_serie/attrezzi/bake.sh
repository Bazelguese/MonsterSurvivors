#!/bin/bash
# bake.sh boss_posa ... : quattro alla volta, qualita' piena
cd "$(dirname "$0")"; printf "%s\n" "$@" | xargs -P 4 -I{} bash -c 'n={}; python3 ${n%_*}.py ${n##*_} >> bake.log 2>&1'
echo FINE >> bake.log
