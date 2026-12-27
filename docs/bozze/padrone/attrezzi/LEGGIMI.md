# Attrezzi della testa del Padrone (prova di qualità)

Il gioco non li usa ancora. Se Davide approva il livello, `sculpt_core.py` diventa un attrezzo vero in `tools/`.

**Il modo di scolpire.** Le bozze di prima erano tubi e palline infilati uno nell'altro. Qui un corpo è un elenco di forme morbide che si fondono in una pelle sola (`Clay`: `ball`, `tube`, `box`, scavi con `cut`, pieghe con `waves`, vene con `veins`; `rest` appoggia una cosa sulla superficie di un'altra). Da lì: superficie fine (`mesh`), pochi triangoli (`light`), foglio (`unwrap`), e per ogni pixel rilievo, ombra nelle pieghe e curvatura presi dalla superficie fine (`bake`).

- `testa.py calma` e `testa.py aperta`: la scultura, con una foto veloce (circa 35 secondi).
- `incastri.py`: conta i punti in cui un pezzo ne attraversa un altro. Deve dire `ok 0`.
- `cuoci.py calma [bestia lui veste]`: modello, foglio dipinto e rilievo in `out/`.
- `foto.sh posa giro altezza distanza inclinazione fov file.png + ...`: foto nella radura del duello. Vuole `busto.gd` e `busto.gdshader` (senza `.txt`) in una cartella `_bozza/` del progetto, con una scena `busto.tscn` che ha solo lo script; poi si cancella. `giro:0:168:168` al posto del file = il giro completo.
- Servono `numba`, `scikit-image`, `fast-simplification` e `xatlas` (`pip install`). I percorsi dentro gli script sono quelli della sessione in cui sono nati.

**La versione giusta è quella low-poly (dal 2026-12-27):** `basso.py calma|aperta` parte dalla stessa scultura ma ne tiene pochi piani netti, fa a parte denti e lacci, disegna il volto su una griglia ordinata e non usa il rilievo; scrive in `out/` i pezzi `calmab_*` e `apertab_*` (i nomi da dare a `foto.sh`). `incastri_basso.py` guarda il modello leggero col cappuccio alzato, `incastri.py` la scultura; tutti e due devono dire `ok 0`. `film_basso.py` monta il filmato. `cuoci.py` da solo fa la versione di prima, scartata: serve ancora perché `basso.py` ne usa la pittura. Nel tessuto l'alfa 230 vuol dire "qui non c'è niente" (i buchi della maschera).
