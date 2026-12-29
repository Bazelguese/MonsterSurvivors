# Attrezzi delle tre bozze del Cercatore (usa e getta)

Il gioco non li usa. `corpo.py` scolpisce i tre corpi (`a` le mani nella pancia, `b` il volto sotto la pelle, `c` il cappio) con `tools/sculpt_core.py`; `cuoci.py a b c` li riduce a 6800 triangoli e dipinge il foglio (con `bozza` in fondo è più svelto). I percorsi dentro sono quelli della sessione in cui sono nati.

Per le foto: la scena `foto.gd.txt` di `docs/bozze/boss_nuovi/attrezzi/`, con lo shader `padrone_model` e i numeri di `data/config/padrone_model.tres`.

**La bozza buona è quella della prima tavola, riscolpita (2026-12-29):** `primo.py` (`p` = prima di metà vita, `q` = dopo; usa gli attrezzi di `corpo.py`) e `cuoci2.py p q` (circa 7300 e 7600 triangoli, foglio 1024 e 1088; la testa si gonfia prima di ridurre i triangoli, così gliene restano di più). Le foto sono in `../corpo.jpg`.
