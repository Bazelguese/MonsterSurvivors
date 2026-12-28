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

## Mappe singole o biomi uniti? (2026-12-28, aperto)

Davide, prima di svilupparne di nuove: *"vorrei pensare ad una mappa come brughiera e canyon assieme come potrebbe venire, cioè devo ancora decidere se fare mappe singole o unioni di biomi"*. La sua decisione del 22 dicembre (una mappa per tema, niente ambienti diversi nella stessa mappa) quindi **è riaperta**, finché non sceglie.

Tre modi di unirle, tutti sulla misura della brughiera (480 unità per lato; il campo del canyon di oggi è circa 140). Ogni tavola ha la pianta dall'alto e le viste dal punto in cui i due ambienti si toccano. Piante, posti e nomi sono proposte di Claude.

| | Com'è | Cosa ci si guadagna | Cosa ci si perde | Costo (stima) |
|---|---|---|---|---|
| **A** `unione_1_affiancate.jpg` | metà e metà, in piano | due paesaggi in una partita | è solo un cambio di colore: niente che nasca dall'unione, e il canyon senza profondità è terra rossa | basso-medio |
| **B** `unione_2_spaccatura.jpg` | il canyon è scavato nella brughiera: sopra erba, sotto roccia e torrente, sei discese | un posto che da soli i due non danno; le rampe sono strettoie dove passa l'orda; è il "verticale" chiesto il 24 dicembre | orlo e gradoni fermano tutti: va insegnato all'orda, agli eserciti e alla telecamera su una mappa grande | alto |
| **C** `unione_3_forre.jpg` | la brughiera di oggi, con due luoghi da conquistare che sono pezzi di canyon | varietà senza rifare la mappa | il canyon diventa una comparsa | medio |

**Cosa manca per farle davvero.** La brughiera oggi non ha ostacoli: chiunque cammina dappertutto. B e C ne hanno bisogno (nessuno deve attraversare un orlo). Gli attrezzi ci sono già nella partita di prova del canyon (passi K3a, K3b e K4a: ostacoli, telecamera sopra le rocce, orda che fa il giro), ma non sono mai stati provati su una mappa da 480 né con gli eserciti della brughiera. Le bozze mostrano solo l'aspetto, non dimostrano che lì si giochi bene.

**Parere di Claude:** non una regola per tutte. Mappe singole di norma, perché ognuna resta un posto che si riconosce e che si ha voglia di sbloccare; un'unione solo quando i due ambienti insieme fanno un posto nuovo, come B. Altre coppie che reggerebbero: vulcano e foresta bruciata, costa e grotta, neve e cratere.

## La mappa grande (2026-12-28): quella buona

Vista la prima pianta (`conquista.jpg`, sezione sotto), Davide: *"Tipo sì ma molto, molto più grande e interessante"*. La struttura è quindi approvata, la scala e il contenuto no: questa è la risposta, da giudicare.

- `mondo.jpg`: tutta la mappa come un plastico, coi nomi, e quattro luoghi da vicino. `mondo_pianta.jpg`: solo il plastico. Nel plastico case, torri e bandiere sono molto più grandi del vero, perché si leggano.

**Misure (proposta di Claude):** 2400 per 1800 unità, circa 19 volte la brughiera di oggi (480 per 480, il quadrato tratteggiato). In sella, lungo la strada: poco più di 2 minuti dal primo accampamento al passo, 4 minuti e mezzo fino alla rocca del boss; a piedi 9.

**Cosa la rende interessante (tutto proposta di Claude):**

| Dove | Luogo | L'idea |
|---|---|---|
| Prima brughiera | Cerchio di pietre, Torre caduta, Fonte calda, Torbiera, Quercia folgorata | i luoghi di oggi, vicini alla partenza: si impara qui |
| | Lago nero | un villaggio su palafitte: si combatte sulle passerelle, in sella non si entra |
| | Bosco morto | alberi fitti attorno a un ceppo gigante: si vede poco, l'orda spunta da vicino |
| | Villaggio vuoto | una terra di case intere e nessuno dentro: riconquistato, può tornare abitato |
| Canyon | Le guglie | un labirinto di colonne di roccia |
| | Ossario | le ossa di qualcosa di enorme, si passa fra le costole |
| | Grande arco, Cascata, Grotte | punti che si riconoscono da lontano; nelle grotte si entra |
| | **Il passo** | il guado, l'unico modo per andare dall'altra parte |
| Seconda brughiera | Mulino spezzato, Grande nido, Cresta di ferro | gli altri tre luoghi di oggi |
| | Campi abbandonati | grano alto: chi ci sta dentro non si vede |
| | Cratere | è caduta una pietra viva: nemici più forti, premio più grosso |
| | Bosco bruciato | terra nera, brucia ancora sotto |
| | Rocca del boss | su un'altura, si vede da mezza mappa: sai sempre dove devi arrivare |
| Nella gola | L'isola | un pilastro con un albero fiorito in mezzo al vuoto: la vedi dal primo minuto, non sai come arrivarci. È il segreto della mappa |

Dalla gola partono tre rami che tagliano le brughiere: obbligano a fare il giro e danno a ogni pezzo una forma sua.

**Cosa costa, detto chiaro:** tutto il gioco di oggi (terreno, eserciti, mappa col libro, radar, giornata) è fatto e misurato su 480 per 480. Una mappa così va caricata a pezzi attorno al giocatore, e questo nel gioco non c'è: è un lavoro da provare prima di disegnare i luoghi veri. E in 20 minuti di partita non la si finisce: ha senso solo se quello che si libera resta, cioè insieme al progetto della conquista.

## Due brughiere, un solo passo: la prima pianta (2026-12-28)

La scelta di Davide fra mappe singole e unioni, per la prossima mappa: brughiera e canyon insieme. La prima lettura di Claude (il canyon come terza zona in mezzo, con sei discese) era sbagliata; la sua correzione: *"Le due brughiere devono essere grandi e soprattutto intendo che il canyon le spacca a metà ma che poi più avanti c'è proprio una porzione di canyon!, userei un punto lì come unico punto da cui si può andare da una brughiera all'altra, costringendo quindi ad esplorare anche quello"*.

- `conquista.jpg`: la pianta e quattro viste (la gola, da cui si vede l'altra brughiera senza poterci arrivare; il passo in fondo al canyon). `conquista_pianta.jpg`: solo la pianta.
- `partenza_strada.jpg`: la strada fuori dall'hub, con la scelta del falò (*"uno scenario chiuso [...] una strada ma che non viene percorsa fisicamente, una volta che ci si avvia si sceglie la zona dove spawnare (tipo falò di dark souls)"*). Davide non l'ha ancora giudicata; mostra tre fuochi accesi, mentre all'inizio ce ne sarà uno.
- `immagini/accampamento_*.jpg`: un accampamento sicuro. Anche questo da giudicare.

**Deciso da Davide:**
- due brughiere grandi, divise da un canyon che più avanti si apre in una zona di canyon vera;
- un punto solo per andare da una brughiera all'altra, dentro quella zona;
- dall'hub si esce su una strada che si vede ma non si cammina, e si sceglie in quale accampamento sicuro cominciare;
- all'inizio c'è un accampamento solo, gli altri si accendono arrivandoci e poi si può sempre partire da lì;
- durante la partita gli accampamenti servono per il viaggio da uno all'altro (non ha scelto riposo né cambio squadra);
- quello che si libera resta libero nella partita dopo.

**Proposte di Claude, da confermare:** la misura, 960 per 720 unità (tre volte la brughiera di oggi, che è 480 per 480: ogni brughiera nuova è un po' più grande di quella intera); gli otto luoghi che ci sono già, quattro per brughiera, più due nuovi nel canyon; il passo è un guado fra due guglie; la seconda brughiera è più secca, per riconoscerle a colpo d'occhio; i drappi ocra della sciarpa dicono dove si è al sicuro.

**Le distanze** (contate sulla pianta): dal primo accampamento a quello dell'altra brughiera, passando dal passo, circa 1240 unità, cioè più o meno 1 minuto e 45 in sella (12 unità al secondo) e 3 minuti e mezzo a piedi (6). Il viaggio fra i fuochi serve davvero.

**Da progettare prima di costruire:** oggi una partita dura 20 minuti, sorteggia tutto e finisce col boss. Se la mappa si riconquista in più partite vanno decise da capo durata, sconfitta, boss, cosa si sorteggia ancora. E una mappa così grande, con una gola che ferma tutti, non è mai stata provata con gli eserciti della brughiera.

## Rifare le tavole

    xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --fixed-fps 60 --path . --resolution 1920x1080 --script $PWD/docs/bozze/ambienti/sorgenti/mappe.gd -- <cartella>/ lago,palude
    python3 docs/bozze/ambienti/sorgenti/tavole.py <cartella>

I nomi sono lago, palude, foresta, vulcano, altopiano, cratere, neve, costa, grano, grotta. Le unioni: lo stesso comando con `unioni.gd` (nomi `fianco`, `orlo`, `fondo`, `forra`) e con `viaggio.gd` (`strada`, `campo`). La mappa delle due brughiere: `conquista.gd` (`gola`, `passo`) e `pianta_conquista.py`. La mappa grande: `plastico.gd` (il comando è scritto in cima) e `tavola_mondo.py`, poi `python3 docs/bozze/ambienti/sorgenti/piante_unioni.py <cartella>`. Usa gli attrezzi di `docs/bozze/hub/sorgenti/hub.gd`. Usa e getta: per il gioco si rifà coi forni.
