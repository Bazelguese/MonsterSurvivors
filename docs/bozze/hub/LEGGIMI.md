# L'hub: tavole (2026-12-28)

**Dal 2026-12-28 si visita dal gioco** (prima schermata, P, poi H: `scenes/hub.tscn`); questa cartella resta il posto dove i modelli si sfornano, e `tools/hub_pack.gd` li porta in `art/hub/`. `tavola_1_fuori.jpg` è la cabina nella conca (seconda versione: la prima, fatta di scatole, a Davide sembrava "un modello voxel"), `tavola_2_dentro.jpg` il cortile dentro (seconda versione, 2026-12-28: Davide lo vuole "opprimente, quasi da incubo"). La cabina gli piace ("molto molto bello").

La cabina è un modello del forno, come domatore e boss: `sorgenti/cabin_model.py` (circa un minuto e mezzo) scrive modello e tessuto. Si costruisce e si dipinge dritta e poi si storce (`bent`), così i mattoni seguono il muro che cede. Circa 20.700 triangoli: per il gioco andrà alleggerita. La conca è in `sorgenti/hub.gd`.

**L'hub intero** (2026-12-28, `tavola_3_hub.jpg`): Davide non vuole mostri lì dentro, "al massimo npc simili al domatore", e ha chiesto di allargare il cortile. Al centro il pozzo, a ovest la via delle botteghe, a est i bagni. **Per ora è vuoto** (Davide, 2026-12-28: "non mettere ancora npc, vedrò poi"). Le persone di prova, fatte coi set del guardaroba, sono in `crowd()` di `hub.gd`, spente (`people`).

Sono diciotto modelli dello stesso forno: il cortile in `sorgenti/yard_model.py` (quattro muri, `fondo`, `aria`), le due ali in `sorgenti/wings_model.py` (quattro muri, pavimento e soffitto per ciascuna), circa 143.000 triangoli in tutto. La luce di finestre, porte, neon e lanterne è cotta in un secondo tessuto (`_luce.png`), perché il gioco regge poche luci insieme; vere, con le ombre, ce ne sono quattro. **I modelli non sono nel repository: si rifanno in circa sei minuti** coi comandi qui sotto. Cosa c'è in ogni vano di ogni muro lo dicono le tabelle `SPEC` (cortile) e `WALLS` (ali).

Dalla radice del progetto:

    python3 docs/bozze/hub/sorgenti/cabin_model.py . docs/bozze/hub/sorgenti/cab --preview
    for w in 0 1 2 3; do python3 docs/bozze/hub/sorgenti/yard_model.py . docs/bozze/hub/sorgenti/yard $w & done; wait
    for w in fondo aria; do python3 docs/bozze/hub/sorgenti/yard_model.py . docs/bozze/hub/sorgenti/yard $w & done; wait
    for w in vn vw vs ve vf va bn bw bs be bf ba; do echo $w; done | xargs -P 4 -I{} python3 docs/bozze/hub/sorgenti/wings_model.py . docs/bozze/hub/sorgenti/yard {}
    xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --fixed-fps 60 --path . --resolution 1920x1080 --script $PWD/docs/bozze/hub/sorgenti/hub.gd -- outside <cartella>/ giorno
    (notte al posto di giorno; un quarto argomento 1/2, 2/2 fa un pezzo del giro in video, a 1280x720. L'hub: `hub` al posto di outside, e al posto di giorno quali foto, per esempio intero,gioco_via,banco (i nomi sono in fondo a `hub()`); con un quarto argomento 1/4 … 4/4 la ripresa che lo attraversa)
    python3 docs/bozze/hub/sorgenti/tavole.py <cartella> .
