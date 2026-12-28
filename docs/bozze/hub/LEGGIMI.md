# L'hub: tavole (2026-12-28)

Bozza usa e getta, fuori dal gioco. `tavola_1_fuori.jpg` è la cabina nella conca (seconda versione: la prima, fatta di scatole, a Davide sembrava "un modello voxel"), `tavola_2_dentro.jpg` il cortile dentro (seconda versione, 2026-12-28: Davide lo vuole "opprimente, quasi da incubo"). La cabina gli piace ("molto molto bello").

La cabina è un modello del forno, come domatore e boss: `sorgenti/cabin_model.py` (circa un minuto e mezzo) scrive modello e tessuto. Si costruisce e si dipinge dritta e poi si storce (`bent`), così i mattoni seguono il muro che cede. Circa 20.700 triangoli: per il gioco andrà alleggerita. La conca è in `sorgenti/hub.gd`.

Il cortile sono sei modelli dello stesso forno, `sorgenti/yard_model.py`: quattro muri, il fondo e ciò che sta per aria (cavi, reti, cappotti), circa 79.000 triangoli in tutto. La luce di finestre, porte e neon è cotta in un secondo tessuto (`_luce.png`), perché il gioco regge poche luci insieme; vere, con le ombre, sono solo lampione e fuoco. **I sei modelli non sono nel repository (28 MB): si rifanno in circa tre minuti** coi comandi qui sotto. La tabella `SPEC` dice cosa c'è in ogni vano di ogni muro.

Dalla radice del progetto:

    python3 docs/bozze/hub/sorgenti/cabin_model.py . docs/bozze/hub/sorgenti/cab --preview
    for w in 0 1 2 3 fondo aria; do python3 docs/bozze/hub/sorgenti/yard_model.py . docs/bozze/hub/sorgenti/yard $w & done; wait
    xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --fixed-fps 60 --path . --resolution 1920x1080 --script $PWD/docs/bozze/hub/sorgenti/hub.gd -- outside <cartella>/ giorno
    (notte al posto di giorno; un quarto argomento 1/2, 2/2 fa un pezzo del giro in video, a 1280x720. Il cortile: courtyard al posto di outside, e al posto di giorno quali foto: su,gioco,ovest,bagno,cella,cappotti; con 1/4 … 4/4 la ripresa che sale)
    python3 docs/bozze/hub/sorgenti/tavole.py <cartella> .
