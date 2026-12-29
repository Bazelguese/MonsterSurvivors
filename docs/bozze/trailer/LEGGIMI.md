# Il trailer (2026-12-29)

Da far vedere agli amici: 16:9, circa 77 secondi, tre frasi e il titolo. Il video non sta nel repository. Scaletta: `docs/superpowers/specs/2026-12-29-trailer-design.md`.

Tutto si gira in una **copia usa e getta** del progetto, mai qui:

- `trailer.gd` è il regista delle riprese in brughiera e nel Bosco (una ripresa per lancio, con la telecamera sua), `wilds.gd` quello della Costa dei fiori, `windows.gd` disegna solo i fotogrammi chiesti con `TRWIN` e spegne la musica del gioco. Nella copia vanno in `trailer/`, con due scene che hanno dentro `moor.tscn` e `wood.tscn` in un nodo `Main`, e una con `wilds.tscn` in un nodo `Wilds`.
- `riprese.txt`: i lanci (Movie Maker, 60 fotogrammi al secondo, 1920x1080; non più di tre insieme). Nella copia sono spente le scritte del lago, i nomi e "INVIO salta" delle scene.
- `musica.py`: la musica, fatta con gli strumenti del gioco, 140 bpm, una battuta = 1,714 secondi.
- `tagli.py`: quale ripresa va in quale battuta, le frasi, le bande nere. Per cambiare ritmo o ordine si cambia qui.
- `montaggio.py`: mette insieme tutto (`--foto` per guardarlo a fotogrammi).
