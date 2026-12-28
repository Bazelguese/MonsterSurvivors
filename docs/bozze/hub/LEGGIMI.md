# L'hub: tavole (2026-12-28)

Bozza usa e getta, fuori dal gioco. `tavola_1_fuori.jpg` è la cabina nella conca (seconda versione: la prima, fatta di scatole, a Davide sembrava "un modello voxel"), `tavola_2_dentro.jpg` i due interni. Davide ha scelto **il cortile**; quello della tavola è ancora la bozza vecchia, va rifatto con la qualità della cabina.

La cabina è un modello del forno, come domatore e boss: `sorgenti/cabin_model.py` (circa un minuto e mezzo) scrive modello e tessuto. Si costruisce e si dipinge dritta e poi si storce (`bent`), così i mattoni seguono il muro che cede. Circa 20.700 triangoli: per il gioco andrà alleggerita. Conca e interni sono in `sorgenti/hub.gd`.

Dalla radice del progetto:

    python3 docs/bozze/hub/sorgenti/cabin_model.py . docs/bozze/hub/sorgenti/cab --preview
    xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --fixed-fps 60 --path . --resolution 1920x1080 --script $PWD/docs/bozze/hub/sorgenti/hub.gd -- outside <cartella>/ giorno
    (notte al posto di giorno; corridor o courtyard al posto di outside; un quarto argomento 1/2, 2/2 fa un pezzo del giro in video, a 1280x720)
    python3 docs/bozze/hub/sorgenti/tavole.py <cartella> .
