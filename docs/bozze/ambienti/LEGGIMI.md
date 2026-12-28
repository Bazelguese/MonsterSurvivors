# Dieci mappe nuove: idee e prime bozze

2026-12-28. **Piacciono tutte e dieci a Davide** (stesso giorno: "mi piacciono tutti bravissimo, salvali"). Il suo sì è sull'aspetto e sull'idea delle dieci mappe: nomi, luoghi e regole del terreno restano proposte di Claude, da decidere quando si progetta ognuna. **Nel gioco non c'è ancora niente**, e da quale partire non è deciso.

Il primo tentativo era sbagliato: mostrava ambienti con dentro un oggetto fuori posto, come se fossero parti dell'hub. Davide: *"non dovevano essere elementi alternativi al cortile ma elementi simili a canyon e brughiera, luoghi della mappa di gioco"*. Quelle bozze sono state tolte.

Ogni voce è quindi **una mappa intera, come la brughiera**: i suoi luoghi da conquistare, i suoi sentieri, la sua luce, una regola del terreno. Vale quello che Davide ha già deciso (`docs/PIANO_ZONE.md`): una mappa per tema, grande, e niente ambienti diversi nella stessa mappa.

Tavole: `tavola_1.jpg` (1-5) e `tavola_2.jpg` (6-10); le venti immagini a piena grandezza sono in `immagini/` (`_gioco` e `_basso`). A sinistra la telecamera del gioco a 45 gradi, a destra da più in basso (20 gradi) e un po' più indietro di quanto si possa nel gioco, per far vedere il posto. Orda, squadra, domatore, stendardi e piante sono quelli veri.

| | Mappa | Elemento | Luoghi da conquistare (esempi) | Regola del terreno | Quanto costa farla |
|---|---|---|---|---|---|
| 1 | **Il lago** | Acqua | palafitte, isola del salice, canneto, diga | acqua bassa dappertutto: si passa, ma le fosse profonde no | medio |
| 2 | **La palude** | Acqua e Natura | albero cavo, mangrovie, sabbie mobili, stagno delle ninfee | i sentieri asciutti sono stretti, fuori si va piano | medio |
| 3 | **La foresta** | Natura | ceppo gigante, tronco caduto, cerchio dei funghi, radura | tronchi e ceppi fermano tutti: si combatte fra un ostacolo e l'altro | alto: tanti ostacoli |
| 4 | **Il vulcano** | Fuoco | canne di basalto, ponte sulla lava, bocca che erutta, campo di cenere | la lava scotta tutti: conviene spingerci l'orda | medio |
| 5 | **L'altopiano** | Aria | grande arco, pietre in equilibrio, ponte fra le rupi, corda degli stendardi | grandi pianori sopra le nuvole uniti da passaggi; il vento spinge | alto: ponti e bordi |
| 6 | **Il cratere** | Metallo | meteorite, campo di schegge, orlo del cratere, vena scoperta | ogni tanto il meteorite tira tutti verso di sé | basso: è una conca aperta |
| 7 | **La neve** | da decidere | ossa del mammut, lago ghiacciato, pineta, grotta di ghiaccio | sul ghiaccio si scivola, e se si rompe chi c'è sopra cade | medio |
| 8 | **La costa** | Acqua e Aria | relitto, pozze di marea, faraglioni, scogliera | la marea sale e scende e cambia quanto spazio c'è | alto: il bordo si muove |
| 9 | **I campi** | Terra e Natura | granaio, mulino, filari degli spaventapasseri, frutteto | il grano alto rallenta e nasconde; il fuoco lo brucia e apre la strada | medio: tantissime piante |
| 10 | **La grotta** | Terra | funghi giganti, lago sotterraneo, cristalli, colonne | è buio: si vede bene solo vicino ai funghi accesi | medio |

"Quanto costa" è una stima di Claude leggendo com'è fatto il gioco oggi, non una misura. Il Fulmine è la brughiera, la Terra ha già anche il canyon. Lago, palude, foresta, vulcano, altopiano e cratere erano già fra gli ambienti scelti da Davide (`docs/IDEE_MONDO.md`, sezione 4); neve, costa, campi e grotta li aggiunge Claude.

**Da controllare quando si farà davvero:** l'orda viola si stacca bene sui fondi chiari o freddi; in foresta e palude i mostri verdi (e il domatore scuro) si leggono meno.

## Rifare le tavole

    xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --fixed-fps 60 --path . --resolution 1920x1080 --script $PWD/docs/bozze/ambienti/sorgenti/mappe.gd -- <cartella>/ lago,palude
    python3 docs/bozze/ambienti/sorgenti/tavole.py <cartella>

I nomi sono lago, palude, foresta, vulcano, altopiano, cratere, neve, costa, grano, grotta. Usa gli attrezzi di `docs/bozze/hub/sorgenti/hub.gd`. Usa e getta: per il gioco si rifà coi forni.
