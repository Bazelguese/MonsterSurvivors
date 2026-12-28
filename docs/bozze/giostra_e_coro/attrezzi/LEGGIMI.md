# Attrezzi dei due filmati (usa e getta)

Servono solo a rifare i filmati della Giostra e del Coro. Il gioco non li usa, e Godot non guarda in questa cartella.

- `rig.py coro|maschere|giostra`: i pezzi con le ossa. Usa `kit.py`, `quiet.py`, `coro.py` e `giostra.py` di `docs/bozze/boss_nuovi/attrezzi/`.
- `times.py`: la velocità del giro nel tempo. La leggono sia l'immagine sia il suono.
- `anima.gd.txt`, `anima.tscn.txt`, `*.gdshader.txt`: la scena che recita il copione. Per usarla va copiata senza `.txt` in una cartella `_bozza/` del progetto, da cancellare dopo.
- `an.sh coro|giostra da a`: registra un pezzo (secondi). Ogni istante dipende solo dal tempo, quindi si registra a pezzi insieme.
- `suono.py`, `monta.py`: suono tutto sintetico, didascalie e montaggio.
- `momenti.py`, `foglio.py`: le tavole ferme e i fogli di controllo.

I percorsi dentro gli script sono quelli della sessione in cui sono nati.
