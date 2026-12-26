# Bozza della regia del duello (usa e getta)

La scena del video mostrato a Davide il 2026-12-22 e approvata come direzione. Serve da riferimento per `docs/PIANO_REGIA_DUELLO.md`: **non è codice del gioco** (Godot salta questa cartella per il file `.gdignore`) e non va copiata così com'è, perché ha i numeri scritti dentro e una sequenza fissa.

- `scelta.jpg`, `taglio_chiude.jpg`, `colpo.jpg`, `turno_del_boss.jpg`: quattro momenti del video.
- `spike.gd`: posti, camera, pose e tempi. `hud.gd`: ventaglio, barre, taglio, anelli. I `.gdshader`: terreno, cielo, luce sulle figure.
- `fondali.py`: disegna pini, pietre ed erba. `montaggio_audio.py`: mette suoni e musica sul video.
- `tamer_*.png`: la sagoma provvisoria del domatore.

Per rigirarla: copiare il progetto in una cartella a parte, metterci questi file in `spike/`, lanciare lì `python3 fondali.py spike anteprima.png`, importare con Godot e aprire `spike/spike.tscn` con `-- --out=<cartella>` (salva un'immagine per fotogramma).
