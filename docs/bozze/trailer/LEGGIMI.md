# Il trailer (2026-12-29)

Da far vedere agli amici: 16:9, 79 secondi, tre frasi e il titolo. Il video non sta nel repository. Scaletta: `docs/superpowers/specs/2026-12-29-trailer-design.md`.

Tutto si gira in una **copia usa e getta** del progetto, mai qui:

- `trailer.gd` è il regista delle riprese in brughiera e nel Bosco (una ripresa per lancio, con la telecamera sua), `wilds.gd` quello della Costa dei fiori, `windows.gd` disegna solo i fotogrammi chiesti con `TRWIN` e spegne la musica del gioco. Nella copia vanno in `trailer/`, con due scene che hanno dentro `moor.tscn` e `wood.tscn` in un nodo `Main`, e una con `wilds.tscn` in un nodo `Wilds`.
- `riprese.txt`: i lanci (Movie Maker, 60 fotogrammi al secondo, 1920x1080; non più di tre insieme). Nella copia sono spente le scritte del lago, i nomi e "INVIO salta" delle scene.
- `musica.py`: la musica, fatta con gli strumenti del gioco, 140 bpm, una battuta = 1,714 secondi.
- `tagli.py`: quale ripresa va in quale battuta, le frasi, le bande nere. Per cambiare ritmo o ordine si cambia qui.
- `montaggio.py`: mette insieme tutto (`--foto` per guardarlo a fotogrammi).

## Il secondo: il trailer introduttivo (2026-12-29/30)

Per argomenti, a domande: la domanda su un'inquadratura da film, la risposta col gioco vero e la sua interfaccia. 2 minuti e 55. Scaletta: `docs/superpowers/specs/2026-12-29-trailer-introduttivo-design.md`.

- `riprese2.txt`: i lanci nuovi; alcune riprese vengono dal primo. In più servono `hub.gd` (conca, porta, cortile, via, bagni) e `hab.gd` (le tane di "Chi ti segue?"), ognuno in una scena sua nella copia. L'hub è lento da registrare: due o tre secondi a fotogramma.
- Per l'hub, solo nella copia, `follow` di `hub_camera.gd` prende posto, sguardo, lente e inclinazione da un `meta` di nome `led`, che gli dà `hub.gd`.
- `musica2.py` è la musica, `tagli2.py` l'elenco dei tagli. Si monta con `TAGLI=tagli2 python3 montaggio.py ...`.
- I colpi del gioco cadono sulla battuta: il fotogramma giusto è quello delle righe COLPO del log di ogni ripresa.

### Seconda stesura (2026-12-30)

Chiesta da Davide: più meccaniche, mosse, passive, mostri e varietà, un po' più svelto, e **niente che si ripete**. Dura 2 minuti e 59.

- 150 battiti al minuto, una battuta = 1,6 secondi (`BPM` in `tagli2.py`; `montaggio.py` lo legge da lì).
- `python3 tagli2.py` controlla che nessun tratto di ripresa compaia due volte e che non ci siano buchi. Il montaggio lo fa `montaggio.py`, come prima.
- `mostri.gd` gira la galleria: ogni mostro nel posto del suo elemento, che fa la sua mossa. `trailer.gd` ha in più: squadra e passive a scelta (`--team`, `--passives`), `moves` (una mossa da vicino), `places` (i luoghi), `elites`, `drag` e `save` (due passive).
- Più di quattro partite insieme non stanno nella memoria di una macchina da 16 GB: la quinta viene chiusa dal sistema.

### Terza stesura (2027-01-02)

Chiesta da Davide: la schermata di scelta nuova (lo schedario "Con chi parti?") e parti delle domande iniziali. Dura 3 minuti e 10.

- Le prime 19 battute sono nuove (`START` in `tagli2.py`): le domande sul lago con le loro scritte, la porta, il cortile, i vestiti, la conca, lo schedario. Il resto è la seconda stesura spostata di 7 battute, sia nei tagli (`LATER`) sia nella musica (`moved`).
- La galleria ha anche i quattro mostri dell'ottavo gruppo (ripresa `moD`), e i numeri sono quelli di oggi: 40 linee, 120 forme, 185 mosse, 120 passive.
