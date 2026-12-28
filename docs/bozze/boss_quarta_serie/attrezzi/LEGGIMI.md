# Attrezzi della quarta serie (usa e getta)

Servono solo a rifare queste immagini: il gioco non li usa.

Vanno messi in una cartella di lavoro insieme a `kit.py`, `quiet.py`, `shoot.sh` di `docs/bozze/boss_nuovi/attrezzi/` e a `third.py`, `bake.sh`, `boss.gdshader.txt` (senza `.txt`) di `docs/bozze/boss_terza_serie/attrezzi/`. `wrong.py` aggiunge gli attrezzi per i corpi: busti con costole e vertebre (`Trunk`, `anatomy`, `fleshed`), squarci asciutti (`gash`), bocche (`maw`), capelli, tendini.

1. `python3 ponte.py calm q` = anteprima veloce; senza `q` sforna. `./bake.sh ponte_calm ponte_split ...` ne fa quattro alla volta (circa un minuto e mezzo l'una).
2. Foto: come in `docs/bozze/boss_nuovi/attrezzi/LEGGIMI.md`. `./shoot.sh $(python3 jobs.py ponte)`. Alla fine `_bozza/` si cancella.
3. `python3 tavola.py ponte insieme4` compone le tavole; i testi sono in `testi.py`.
