# Attrezzi della terza serie (usa e getta)

Servono solo a rifare queste immagini: il gioco non li usa.

Vanno messi in una cartella di lavoro insieme a `kit.py`, `quiet.py` e `shoot.sh` di `docs/bozze/boss_nuovi/attrezzi/`. `third.py` aggiunge materiali e attrezzi comuni (lino, lana, argento, lacca, ottone, luce morbida).

1. `python3 telo.py calm,order,split,down` (un file per boss; `q` in fondo = solo anteprima). `./bake.sh telo_calm ruota_split ...` ne sforna quattro alla volta; la più lenta è `ruota_split`, circa 4 minuti.
2. Foto: come spiegato in `docs/bozze/boss_nuovi/attrezzi/LEGGIMI.md`, ma con il `boss.gdshader` di questa cartella (qui `boss.gdshader.txt`) (ha anche la luce morbida). Poi `./shoot.sh $(python3 jobs.py telo)`, oppure solo alcune: `jobs.py telo:hero+split`. Alla fine `_bozza/` si cancella.
3. `python3 tavola.py telo insieme3` compone le tavole; i testi sono in `testi.py`.
