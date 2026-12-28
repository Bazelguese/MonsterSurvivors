#!/bin/bash
# tutto.sh nome fotogrammi : tutte le forme, poi quattro registratori insieme, poi il filmato
cd "$(dirname "$0")"; n=$1; N=$2; python3 w_$n.py
for k in 0 1 2 3; do ./an.sh $n $((N*k/4)) $((N*(k+1)/4)) & done; wait; python3 monta.py $n; echo "$n fatto: $(ls out/an/${n}_* | wc -l) immagini"
