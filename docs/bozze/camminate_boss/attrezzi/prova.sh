#!/bin/bash
# prova.sh nome uscita colonne istanti... : ricolora in fretta (se q), rifa' le forme e fotografa
cd "$(dirname "$0")"; n=$1; o=$2; c=$3; shift 3
if [ "$Q" ]; then python3 w_$n.py bake calm q & python3 w_$n.py bake split q & wait; fi
python3 w_$n.py "$@" && T=4 ./an.sh $n foto && python3 foglio.py $n $o $c "$@"
