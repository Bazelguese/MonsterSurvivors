# L'hub: tavole (2026-12-28)

Bozza usa e getta, fuori dal gioco. `tavola_1_fuori.jpg` è la conca con la cabina, `tavola_2_dentro.jpg` i due modi di fare l'interno.

Le foto le fa il motore del gioco con domatore, mostri e alberi veri; conca, cabina e interni sono costruiti in `sorgenti/hub.gd`. Per rifarle, dalla radice del progetto:

    xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --path . --resolution 1920x1080 --script $PWD/docs/bozze/hub/sorgenti/hub.gd -- outside <cartella>/
    (al posto di outside: corridor, courtyard)
    python3 docs/bozze/hub/sorgenti/tavole.py <cartella> .
