# La bestia da sella: bozze usa e getta (2026-12-28)

Niente di questo è nel gioco. `tavola.jpg` è quello che Davide ha visto.

- `bestia.py <cartella tools> veltro:fuoco mole:terra bardatura:acqua ...`: fa corpo (già in posa) e tessuto. Corpi: veltro, mole, bardatura. Segni: fuoco, acqua, terra, natura, aria, fulmine, metallo, corruzione.
- `foto.patch`: le aggiunte a `scripts/ui/saddle_test.gd` con cui sono state fatte le foto nella brughiera (variabili `SPIKE_BEAST`, `SPIKE_DIR`) e i filmati (`SPIKE_FILM`).
- `disegno_girato.patch`: l'altra strada, girare il disegno di oggi verso dove si va (`SPIKE_MOST=50`, `SPIKE_BACK=25`). Restano da sistemare le ombre, che diventano una riga.
- `tavola.py`: monta la tavola.
