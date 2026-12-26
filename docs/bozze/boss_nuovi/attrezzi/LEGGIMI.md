# Attrezzi delle bozze (usa e getta)

Servono solo a rifare queste immagini: il gioco non li usa.

1. In una cartella di lavoro: `python3 appeso.py calm,order,split,down` (un file per boss; con `q` in fondo fa solo un'anteprima). `kit.py` ha gli attrezzi comuni e usa `tools/model_core.py`.
2. Per le foto si crea una cartella `_bozza/` nel progetto con `foto.gd` (qui `foto.gd.txt`), `foto.tscn` e `boss.gdshader`; in `foto.gd` si cambia `DIR` con la cartella di lavoro. Poi `./shoot.sh $(python3 jobs.py appeso)`. Alla fine `_bozza/` si cancella.
3. `python3 tavola.py appeso insieme` compone le tavole.

I sei senza sangue (`docs/bozze/boss_inquieti/`) usano gli stessi attrezzi più `quiet.py` (muschio, cera, porcellana, legno dipinto); la loro tavola d'insieme è `python3 tavola.py insieme2`.
