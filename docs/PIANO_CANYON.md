# Il canyon nel gioco, con telecamera libera, colline e ostacoli veri — progetto

*Scritto il 2026-12-22. **Approvato da Davide il 2026-12-22** ("Approvo il progetto"), con le proposte della sezione 9 ai punti 1, 4 e 5 e il salto dei mostri. Si costruisce nei passi K1-K6; `docs/DESIGN.md` si aggiorna all'ultimo passo. Prende il posto dei passi M1-M7 di `docs/PIANO_MAPPE.md`, sospesi lo stesso giorno. Il passo M0 (la vetrina del canyon) è fatto e resta com'è.*

Ogni scelta è segnata così:

- **[Davide]** = deciso da Davide, con la data.
- **[Proposta]** = proposta di Claude, da correggere se non va.

I numeri sono valori di partenza e stanno nei file di dati o nella ricetta del forno, mai negli script.

## 1. Cosa vogliamo e perché

Il 2026-12-22 due lavori sono andati avanti senza sapere l'uno dell'altro: la vetrina del canyon, e la telecamera libera con le colline, che sono entrate nel gioco vero. Davide ha poi scelto: **"Ostacoli veri"** **[Davide, 2026-12-22]**. Quindi il canyon deve entrare nel gioco **sopra** quello che c'è già, cioè la telecamera che gira tutto attorno e il rilievo letto da tutti i sistemi, e deve portare torrente, parete e massi che nessuno attraversa a piedi.

Vale tutto ciò che Davide ha già deciso:

- Sulle mappe **[Davide, 2026-12-22]**: un luogo vero in 3D fatto con cura; pendii dolci che si salgono liberamente, più pochi ostacoli veri; il canyon per primo; nemici e regole della partita come oggi; le rocce alte fermano solo i proiettili, le tecniche ad area passano; chi vola o fluttua passa sopra l'acqua ma gira attorno alle rocce; piante e oggetti li prova Claude col codice; la mappa è un file di dati che i sistemi leggono.
- Su telecamera e colline **[Davide, 2026-12-22]**: il mouse gira la telecamera tutto attorno al domatore (inclinazione 35-50°); **l'altezza si vede e basta**: stessa velocità, stessi danni, stesse distanze; i conti del gioco restano in piano.
- Sfondi cupi, e la squadra si deve vedere sempre **[Davide, 2026-12-01]**.

**Una frase del design cambia.** Per le colline Davide aveva scelto "niente altopiani né pareti, così l'orda raggiunge sempre il domatore". Con gli ostacoli veri l'orda deve imparare a girarci attorno: è il pezzo che `docs/PIANO_RILIEVO.md` aveva lasciato fuori ("nemici che cercano la strada"), perché nella prova con gli altopiani 80 nemici su 300 restavano bloccati. Qui si fa, ed è la parte più rischiosa del progetto.

## 2. Obiettivi, cose che non facciamo, cose da evitare

**Obiettivi**

- Una partita intera nel canyon, fino a 10:00 e al duello, con la telecamera libera.
- Torrente (con due guadi), parete bassa e massi fermano chi cammina; il bordo è roccia, senza muri invisibili.
- L'orda gira attorno agli ostacoli e non resta mai incastrata; chi fluttua attraversa l'acqua.
- Da qualunque parte si guardi: niente copre il domatore, la camera non entra nella roccia, non si vede mai la fine del mondo.
- Le circa 100 scene di prova di oggi continuano a passare: senza la mappa tutto resta com'è.

**Non facciamo (in questa versione)**

- Altri biomi; zone di controllo, campagna, rifugio.
- Nemici o elementi diversi secondo la mappa.
- Una schermata per scegliere la mappa.
- Pendii o acqua che cambiano velocità o danni; salto; vantaggi dall'altezza.
- Cambiare la telecamera: resta quella approvata oggi.

**Da evitare (lo farebbero fallire anche se funziona)**

- Nemici incastrati, o un'orda che arriva tutta in fila da un guado e toglie la pressione.
- Il domatore, un mostro o un nemico coperti dalla roccia senza che si capisca dove sono.
- La camera che entra in una parete, o lo schermo pieno di pietre in primo piano.
- Qualcosa che galleggia o sprofonda.
- Meno di 60 fps con 300 nemici sul PC di Davide.
- Rompere telecamera, colline, zone rotonde, riserva o duello, che oggi funzionano.

## 3. Vincoli (il gioco com'è oggi)

- **Il rilievo c'è già.** `TerrainData` (`data/terrain/hills.tres`) è dato a 27 sistemi in `scenes/main.tscn` (26 fino al 2026-12-23, poi è arrivato `LinkView` dei colpi legati); chi disegna a terra gli chiede la quota, i nemici li alza la scheda video. Quasi tutto il vecchio passo M2 ("tutto sta appoggiato") è quindi già fatto.
- **Ma quel rilievo presume tre cose che il canyon non rispetta**: una mappa quadrata centrata nell'origine (il canyon è largo 300 e profondo 260, spostato verso nord), altezze mai sotto zero (il campo del canyon scende fino a circa -2, il fondo della gola a -22), e niente fuori dalla mappa.
- **I bordi sono un quadrato** di 200×200 per domatore e orda. I mostri della squadra non hanno nessun limite: la loro posizione è "domatore + scostamento".
- **L'orda cammina in linea retta** verso la sua meta. Le barriere dei mostri fermano i nemici senza farli scivolare.
- **La telecamera** sta a 18,5 dal domatore, inclinata fra 35° e 50°; nel Focus scende a 38° e 11; nella mira si allontana fino a 22 e nella raffica fino a 26 (la vista che arriva più lontano: circa 17 unità in orizzontale); nella rincorsa scende a 30° e arriva a circa 5 dal mostro. Resta sopra il terreno che ha sotto, ma **non sa niente delle rocce** e non guarda se qualcosa sta fra lei e il domatore. La mira oggi non ha limiti di mappa: si può mirare fino a 16 unità oltre il bordo, e la camera della raffica ci va dietro.
- **Le zone dei mostri sono cerchi** (3, 7,5 e 9 attorno al domatore): un posto può cadere dentro un ostacolo.
- Il radar non gira e disegna il bordo come quattro righe dritte. La partita automatica cammina in linea retta e non si accorge se è bloccata.
- **La vetrina del canyon** (M0) è stata pensata per una camera che guardava a nord: a sud si vede il vuoto, dietro una parete le pietre riempiono il basso dello schermo, lungo l'orlo sud il terreno finisce con un taglio.
- Claude non può misurare gli fps su una scheda video vera né vedere il movimento: li giudica Davide.

## 4. Le strade considerate

Davide ha lasciato a Claude il come: sono **[Proposta]**.

### 4a. Come fa un canyon a stare con una telecamera che gira tutto attorno

Il revisore del progetto ha fatto i conti coi numeri veri della camera, su tutto il bordo e in 36 direzioni. Il risultato cambia quello che si può promettere, e va detto prima delle strade:

- **Perché niente stia mai fra la camera e il domatore**, appena fuori dal punto in cui ci si ferma la roccia dev'essere **alta al ginocchio** (mezza unità per le prime quattro unità: lo impone la vista ravvicinata della rincorsa), poi può salire a gradoni (circa 3 a otto unità, 7 a quindici), e le grandi pareti possono cominciare solo a 16-17 unità.
- **A quella distanza le grandi pareti si vedono poco.** Con l'inclinazione normale il bordo alto dello schermo guarda già 25° verso il basso: stando al bordo e guardando fuori, una parete a 17 unità resta fuori dall'inquadratura. Il "canyon" lo farebbero i gradoni, non le pareti.
- **Le pietre che oggi chiudono il bordo** (alte da 0,7 a 2,9, attaccate al punto in cui ci si ferma) e **gli ostacoli dentro il campo** (parete bassa e massi, alti fino a 2,4) quella regola la rompono comunque: con la camera dall'altra parte coprono il domatore, e la camera ravvicinata può finirci contro.

Quindi un modo per **vedere attraverso** ciò che sta davanti serve in ogni caso, per la parete bassa e i massi. La domanda vera è quanto usarlo anche sul bordo.

1. **La conca bassa.** Bordo al ginocchio, gradoni, pareti lontane. Sul bordo non serve nessun trucco e la regola si controlla coi conti. Costo: il bordo "ferma" meno a vedersi, e le grandi pareti quasi spariscono dall'inquadratura.
2. **Roccia vicina, che si lascia guardare attraverso.** Il bordo resta roccia alta al petto e le pareti restano vicine; ciò che finisce fra la camera e la squadra si dirada o lascia vedere le sagome, con lo stesso modo usato per parete bassa e massi. È più "dentro un canyon". Costo: un trucco in più da tenere in piedi su terreno, rocce e oggetti, e con la camera dietro una parete si guarda attraverso un pezzo di mondo.
3. **La camera si ferma contro le pareti.** Scartata: cambia la telecamera che Davide ha appena approvato.

**Scelta: la 2, roccia vicina, con le sagome [Davide, 2026-12-22].** Davide ha scelto guardando le prove del passo K1a (bordo est da dentro e da fuori, viste ravvicinate, ostacoli dentro il campo): "Roccia vicina e sagome". Dalle prove è venuto fuori anche che, con la roccia vicina, all'inclinazione più bassa la camera finiva dentro la parete: le grandi pareti vanno quindi arretrate quanto basta perché l'occhio resti sempre fuori dalla roccia (regola della sezione 5), mentre il bordo dove ci si ferma resta roccia alta. La roccia che si dirada (l'altro modo di vedere attraverso, migliore da vicino) non si fa adesso: resta un'aggiunta possibile per Focus e rincorsa, se le sagome da vicino non convincono **[Proposta]**.

### 4b. Come si porta il canyon dentro il gioco

1. **Il canyon diventa una forma del rilievo che c'è.** `TerrainData` impara a prendere le sue altezze anche da una mappa del forno (non solo da un elenco di colline), su un rettangolo qualsiasi e con altezze anche sotto zero. I sistemi che oggi leggono il rilievo (26 quando è stato scritto, 27 con `LinkView`) non cambiano. Il disegno del terreno lo fa `MapTerrain` al posto del pavimento a griglia.
2. **Due sistemi di rilievo affiancati** (quello delle colline e quello della vetrina). Scartata: due modi di fare la stessa cosa, e ogni sistema andrebbe toccato due volte.
3. **Solo la veste del canyon sulle colline di oggi.** Scartata: niente torrente e niente pareti, cioè niente di ciò che Davide ha chiesto.

**Scelta: la 1 [Proposta].**

### 4c. Come gira l'orda attorno agli ostacoli

1. **Campo di direzioni**: una griglia che, cella per cella, dice da che parte andare per raggiungere il domatore; si ricalcola a intervalli attorno a lui. Chi vede il domatore in linea retta va dritto come oggi; solo chi ha un ostacolo davanti segue la griglia. Ne servono due: una per chi cammina, una per chi fluttua (che ignora l'acqua). Costo: il pezzo più delicato, con 2000 nemici possibili.
2. **Solo scivolare lungo gli ostacoli.** Scartata: dietro la parete o sull'altra riva i nemici si ammucchierebbero.

**Scelta: la 1 [Proposta].**

## 5. Com'è il canyon nel gioco

### La forma, ridisegnata per la camera che gira

- **Il campo** resta quello della vetrina: circa 144×142, contorno irregolare, pendii dolci (sotto i 10°), torrente in diagonale con due guadi, parete bassa, cinque gruppi di massi. Le colline di oggi arrivano a 30°: qui si resta più dolci **[Proposta]**.
- **Appena fuori dal bordo**: roccia alta dove ci si ferma, come nella vetrina, e pareti vicine ma arretrate quanto serve alla camera **[Davide, 2026-12-22]**. La regola, controllata dal forno coi numeri veri della camera: *da ogni punto in cui il domatore può stare, in ogni direzione e in ogni vista (normale, Focus, mira, raffica, rincorsa), l'occhio della camera sta sopra terreno e rocce con un margine.* Ciò che resta fra l'occhio e la squadra si guarda attraverso con le sagome. **[Com'è controllata, dal passo K1b]** Il forno prova 30 viste. Le 28 alte ci riescono da sole. Le 2 più basse (la rincorsa, coi suoi due passi più vicini) ci riescono solo se la camera del gioco si alza sopra il "tetto", cioè terreno e rocce: era il compito del passo K3b (prima la camera del gioco si alzava solo sopra il terreno). Per quelle due il forno chiede un'altra cosa: che al bordo la roccia sotto l'occhio non superi di 2,5 il terreno guardato, così la camera non si alza più che accanto a un masso. Lo stesso vale per "il mondo chiuso": alcuni occhi sono alzati "come farà il gioco". **[Fatto, passo K3b, 2026-12-24]** La camera del gioco ora lo fa: sta sopra il "pavimento dell'occhio", il tetto con una falda dolce attorno. Il forno prova 93 viste per schermo, 91 alte e 2 basse; accanto al bordo le 2 basse si alzano al massimo di 1,58.
- **Più indietro: le grandi pareti**, tutto attorno, anche oltre la gola a sud. Chiudono la vista: la camera guarda sempre almeno 10° verso il basso, quindi se il terreno arriva abbastanza lontano da nessun punto si vede la fine del mondo, e non serve disegnare un cielo.
- **La mira si ferma al bordo**: il punto mirato non può uscire dal campo, e la camera della raffica non lo segue oltre **[Proposta]**. Oggi si può mirare fino a 16 unità fuori, dove non c'è niente da colpire, e la camera finirebbe dentro le pareti.
- **A sud** resta la cascata e il salto nella gola, ma con un **orlo di roccia** dove ci si ferma (oggi ci si ferma davanti al vuoto) e la parete di fronte.
- **La luce** resta quella di oggi (da nord-ovest). Con la camera che gira, le pareti si vedranno ora in ombra ora in luce: i limiti di chiarezza del terreno vanno fatti valere in tutte le direzioni.
- **Atmosfera, quanto scuro, oggetti disegnati dal codice**: li decide Davide guardando la vetrina (sezione 9).

### Le regole degli ostacoli

- **Chi cammina non passa** da torrente (fuori dai guadi), parete, massi e bordo: domatore, mostri, nemici, élite, creature evocate **[Davide]**.
- **Chi fluttua passa sopra l'acqua, ma gira attorno alle rocce** **[Davide]**: oggi colibrì e medusa, e i nemici corrotti fatti con loro.
- **Le rocce alte fermano i proiettili**, che passano sopra l'acqua; tecniche ad area e attacchi degli élite non vengono fermati **[Davide]**.
- **Ciò che viene spinto, tirato o scagliato si ferma contro l'ostacolo** **[Proposta]**.
- **Nessuno finisce mai dentro un ostacolo**: un punto d'arrivo che ci cade (scatto, salto di un élite, trappola, oggetto, creatura evocata) si sposta sul punto libero più vicino, e l'anteprima della mira lo mostra già lì **[Proposta]**.
- **I mostri della squadra**: non stanno mai dentro un ostacolo e ci scivolano attorno; se il posto che spetta loro nel cerchio resta lontano per più di un paio di secondi, lo raggiungono **con un salto**, anche oltre il torrente. Gli ostacoli contano per il domatore e per l'orda, poco per la squadra **[Proposta]**. Uno scatto lanciato dal giocatore invece si ferma contro l'ostacolo.
- **Da dove arriva l'orda**: come oggi da appena fuori schermo, ma solo da punti liberi da cui il domatore si raggiunge senza un giro troppo lungo (non più di una volta e mezza la linea retta) **[Proposta]**.
- **I nemici rimasti indietro** sull'altra riva: nessuna regola nuova per riportarli vicino; se le misure mostrano che la pressione cala, se ne parla con Davide coi numeri **[Proposta]**.

### Si vede sempre tutto

- Dentro il campo niente è più alto di 2,5 e la decorazione è bassa (0,4).
- **Vedere attraverso la roccia: le sagome [Davide, 2026-12-22]**: chi finisce dietro il bordo, la parete bassa o un masso si vede come sagoma, chiara per domatore e squadra, viola per i nemici. Con la camera inclinata a 35°, una roccia alta 2,5 nasconde circa 3,5 unità di terreno dietro di sé; nella rincorsa circa 4.
- La camera del gioco impara a non entrare nelle rocce: resta sopra il "tetto" fatto da terreno e pietre, non solo sopra il terreno. **[Fatto, passo K3b; Davide, 2026-12-23 e 2026-12-24]** Vicino a una roccia la camera si alza e continua a guardare lo stesso punto: il mostro resta dov'era sullo schermo (i piedi si spostano al più di 17 pixel) e la vista si inclina di più, fino a circa 45° nella rincorsa. Prima qui si proponeva che il mostro scendesse nello schermo; l'alternativa scartata era abbassare parete e massi a circa 1 unità.

## 6. Come si giudica

**Controlli automatici** (devono passare tutti)

1. **Camera libera**: la regola della sezione 5, coi numeri della camera letti dai file di dati, su tutto il bordo e in almeno otto direzioni: l'occhio sempre sopra terreno e rocce; e, secondo la strada scelta, linea libera fino al domatore oppure domatore sempre visibile attraverso ciò che la interrompe.
2. **Niente vuoto**: da tutto il bordo, in otto direzioni, in tutte le viste, anche su schermi larghi e stretti.
3. **Appoggio**: tutto ciò che il gioco disegna sta sul terreno del canyon (la prova delle colline, rifatta qui).
4. **Nessuno dentro**: per una partita automatica intera, a ogni fotogramma nessun domatore, mostro, nemico, élite o creatura evocata sta su un punto vietato.
5. **Nessuno incastrato**: nemici fatti nascere dietro ogni ostacolo e sull'altra riva raggiungono il domatore entro un tempo massimo; chi fluttua attraversa l'acqua.
6. **Pressione**: i nemici a schermo nel tempo restano vicini a quelli della partita di oggi, anche col domatore fermo contro il bordo o contro il torrente.
7. **Costo**: il tempo di calcolo dell'orda con 2000 nemici resta vicino a quello di oggi.
8. **Niente di rotto**: tutte le scene di prova di oggi e la partita automatica sulle colline passano come prima.
9. **Partita intera** nel canyon fino al duello, senza errori.
10. I controlli della vetrina che ci sono già (forme, guadi, bordo chiuso, acqua col tempo del gioco, oggetti), con quelli sull'immagine estesi a tutte le direzioni.

**Giudizio di Davide**

- L'aspetto, dopo il ridisegno e alla fine.
- Gli fps sul suo PC: prima nella vetrina, poi nella partita con 300 nemici.
- Com'è giocarci: guadi, parete, massi, la telecamera vicino al bordo.

## 7. L'ordine dei lavori

Un passo alla volta, ognuno con la sua prova, il suo commit e le istruzioni per provarlo. Come per le colline, si costruisce in **una scena a parte con la partita intera** (`scenes/tests/test_canyon_game.tscn`) e si entra in `scenes/main.tscn` solo all'ultimo passo, col sì di Davide.

- **K1 — Il canyon ridisegnato per la camera che gira.** Solo forno e vetrina, in due tempi.
  - **K1a (fatto il 2026-12-22: Davide ha scelto roccia vicina e sagome), da guardare e poi buttare:** lo stesso tratto di bordo fatto nei due modi della sezione 4a (conca bassa; roccia vicina che si lascia guardare attraverso), più la parete bassa vista da dietro, nelle viste vere della camera. **Davide sceglie**, e dà il giudizio sulla vetrina (atmosfera, quanto scuro, oggetti, fps).
  - **K1b (fatto il 2026-12-23; Davide l'ha guardato lo stesso giorno e gli va bene):** tutto il contorno ridisegnato nel modo scelto, pareti che chiudono tutto attorno, orlo a sud; le sagome delle figure coperte, nella vetrina (tasto B); i controlli sull'immagine in tutte le direzioni. Il file della mappa diviso in "forma" (altezze, tetto, bordo, ostacoli, guadi), "aspetto" (materiali, oggetti, atmosfere) e "limiti" (i numeri dei controlli). Com'è venuto, coi numeri e con ciò che non convince, sta in `docs/DIARIO.md` alle voci "Canyon, K1b".
- **K2 — Il canyon come rilievo del gioco.** `TerrainData` prende le altezze dalla forma della mappa; il terreno del canyon al posto della griglia nella scena di prova; il quadrato dei bordi sostituito dal contorno del canyon per domatore e orda; la mira fermata al bordo; radar col contorno vero. Ancora nessun ostacolo interno. Controlli 3 e 8. **Fatto il 2026-12-23** (piano approvato da Davide lo stesso giorno, "Approvo il piano K2"); **il suo giudizio giocando manca ancora**. Si apre dal gioco: tasto N nella schermata della squadra. Anche i mostri restano dentro il bordo. Com'è venuto sta in `docs/DIARIO.md` alle voci "Canyon, K2"; le scelte fatte da Claude in `docs/superpowers/plans/2026-12-23-canyon-k2-scelte-di-claude.md`.
- **K3 — Ostacoli per chi non è l'orda, e vederci attraverso.** Domatore, mostri (scivolare e salto), proiettili, punti d'arrivo e mira, creature evocate, oggetti; la camera sopra le rocce e il modo scelto per vedere attraverso, per domatore e squadra. Parte del controllo 4. **[Davide, 2026-12-23, con le domande a scelta]** Si fa in **due parti**, ognuna da provare: **K3a** gli ostacoli (domatore, mostri, proiettili, mira, punti d'arrivo, evocati, oggetti, e l'indice del contorno), **K3b** la telecamera sopra le rocce e le sagome. Nello stesso giorno ha deciso: **una mira che non può colpire nessuno si rifiuta** (suono di rifiuto, il Focus non si spende; vale sul bordo e contro la roccia); **vicino a una roccia la telecamera si alza** e parete e massi restano alti come sono (la domanda 5 della sezione 9); **i mostri scivolano attorno all'ostacolo e, se il loro posto resta lontano un paio di secondi, saltano**, anche oltre il torrente. Piano di K3a: `docs/superpowers/plans/2026-12-23-canyon-k3a-ostacoli.md`, **approvato da Davide il 2026-12-23 ("Approvo il piano K3a")** insieme alle sette proposte di Claude che contiene. **K3a è fatto il 2026-12-24; il giudizio di Davide giocando manca ancora** (tasto N nella schermata della squadra). **Com'è venuto:** domatore, mostri, creature evocate, scatti e proiettili si fermano contro torrente, parete bassa e massi, e chi cammina ci scivola lungo; ai guadi si passa (larghi 5,5 contando i margini); i mostri rimasti lontani dal loro posto per 2 secondi lo raggiungono con un salto; salti, scavi, Riposte, trappole, esche, evocazioni, oggetti e fiori finiscono sul punto libero più vicino; la mira mostra il punto vero d'arrivo e una linea o un cono lunghi zero non si confermano. La regola dei punti di una mossa sta in un posto solo (`LaunchForecast.kept`). I numeri (1,0 dalle rocce, 0,3 dall'acqua, 2 secondi, 3 unità) sono di partenza. Prove, misure e cose aperte in `docs/DIARIO.md` alle voci "Canyon, K3a"; le scelte di Claude, quelle da decidere e come provarla in `docs/superpowers/plans/2026-12-23-canyon-k3a-scelte-di-claude.md`. Il piano di K3b è stato scritto e approvato lo stesso giorno (qui sotto).
  - **K3b, [Davide, 2026-12-24, con le domande a scelta]:** dopo aver provato K3a ha scelto di fare **prima K3b e poi K4**. Quando la telecamera si alza **lo sguardo resta sul mostro** (prima questo documento diceva che il mostro sarebbe sceso nello schermo fino a circa 13°: non più); **lo scatto col mouse si toglie** e il contorno non si tocca (chiude la prima delle due proposte uscite da K1b); **sagome solo per domatore e mostri**; il **Focus riaperto subito dopo una raffica** si sistema qui. Il piano è `docs/superpowers/plans/2026-12-24-canyon-k3b-telecamera-sagome.md`, **approvato da lui lo stesso giorno ("Approvo il piano K3b") con le sue sette proposte**. **K3b è fatto il 2026-12-24; il giudizio di Davide giocando manca ancora** (tasto N). **Com'è venuto:** la telecamera della partita non entra più nella roccia, sale e scende senza gradini, e non guarda oltre il bordo nella mira e nella raffica; domatore e mostri coperti da terreno o rocce si vedono come sagoma chiara, e chi sta davanti alla pietra non si tinge; su tutte le mappe il mouse, mentre la camera torna da raffica, Focus o mira, non la porta più oltre la vista a cui torna, né in basso né in alto (**[Davide, 2026-12-24]**, sul verso opposto dello scatto: "Togli anche quello"); il Focus riaperto subito va sul mostro scelto. Il contorno non è cambiato: ogni immagine di prima è uscita identica dal forno. **Non misurato:** quanto costano le sagome sulla scheda di Davide. Prove, misure e cose aperte in `docs/DIARIO.md` alla voce "Canyon, K3b"; le scelte di Claude, quelle da decidere e come provarla in `docs/superpowers/plans/2026-12-24-canyon-k3b-scelte-di-claude.md`.
- **K4 — L'orda e gli ostacoli.** Scivolare, campo di direzioni per chi cammina e per chi fluttua, nascita nei punti giusti, élite; i nemici visibili dietro la roccia. Controlli 4, 5, 6, 7. **Davide gioca nella scena di prova** (con camera e sagome già a posto).
  - **K4, [Davide, 2026-12-25, con le domande a scelta]:** si fa in **due parti**, ognuna da provare: **K4a** l'orda e gli ostacoli (fermarsi, girare attorno, nascite, élite, e tre pulizie lasciate da K3b), **K4b** le sagome viola dei nemici, i mostri che scelgono **un bersaglio che possono colpire**, le **creature evocate che aggirano gli ostacoli**, il radar. Un élite battuto sopra l'acqua **finisce sulla riva** (anche un nemico che fluttua steso a terra sull'acqua). Piano di K4a: `docs/superpowers/plans/2026-12-25-canyon-k4a-orda-ostacoli.md`, **approvato da Davide il 2026-12-25 ("Approvo il piano K4a") con le sue nove proposte**. Dalla lettura del codice fatta per il piano: il campo di direzioni si cerca a fette in una finestra attorno al domatore, senza thread; e il trattino chiaro sull'élite (K3b) **non sparisce da solo** con K4, contrariamente a quanto scritto: si decide in K4b.
  - **K4a è fatto il 2026-12-26; il giudizio di Davide giocando manca ancora** (tasto N). **Com'è venuto:** i nemici si fermano contro torrente, parete, massi e bordo, e fanno il giro passando dai guadi; chi fluttua passa sull'acqua; nascono da punti liberi, fuori schermo e con un giro di al più una volta e mezza la linea retta (se dopo 12 tentativi non ne esce uno, si tiene il migliore visto, anche col giro più lungo: 12 su 12.420); l'élite di fuoco salta sopra la pietra, quello di metallo ci si ferma contro, e l'area a terra dice già l'arrivo vero; chi cade sull'acqua scivola a riva. Senza mappa l'orda fa gli stessi conti di prima, cifra per cifra. Come funziona sta in `CLAUDE.md`, "La partita nel canyon"; le scelte fatte da Claude, le misure e come provarlo in `docs/superpowers/plans/2026-12-25-canyon-k4a-scelte-di-claude.md`. **I controlli 4, 5 e 7 sono passati** (il 5, nessuno incastrato, solo se chi arriva dal domatore cade: se non cade nessuno la fila al guado si ferma, come fa anche in campo aperto; il 7 con 2000 nemici nella prova breve; se il domatore resta fermo un minuto con 1000 o 2000 nemici si forma un mucchio in un angolo e il costo sale: aperto); **il 6 no contro il torrente**: fermi lì, lontano dai guadi, a schermo ce ne sono due terzi di quelli delle colline, e la regola non è stata toccata: decide lui.
  - **Resta a K4b:** le sagome viola dei nemici dietro le rocce; i mostri che scelgono un bersaglio che possono colpire; le creature evocate che girano attorno agli ostacoli; il radar con torrente e rocce; il trattino chiaro sull'élite. Da guardare lì anche il cartello "SCONFITTO", che con la telecamera girata non sta sopra il corpo (succede in tutto il gioco, non solo nel canyon).
  - **K4b, [Davide, 2026-12-28, con le domande a scelta]:** tutto in una consegna sola; sagome viola con gli occhi rossi; se nessun nemico è colpibile il mostro spara lo stesso al più vicino; sì al punto di partenza del colpo aggiunto in fondo a `nearest_enemy_position`. Piano: `docs/superpowers/plans/2026-12-28-canyon-k4b-orda-sagome.md` (dieci compiti; **approvato da Davide il 2026-12-28, "Approvo il piano K4b", con le nove proposte di Claude**). Primo compito dopo gli attrezzi di misura: il mucchio di nemici contro i muri.
- **K5 — La partita automatica nel canyon.** Aggira gli ostacoli, tiene conto della camera, ha un tempo massimo per meta; prova generale fino al duello.
- **K6 — Ingresso nel gioco.** Fps di Davide con 300 nemici, video. Col suo sì il canyon entra in `scenes/main.tscn`. `docs/DESIGN.md` e `CLAUDE.md` aggiornati: la voce "Colline" e la voce "Mappe" messe d'accordo.

Il piano dettagliato di ogni passo si scrive quando ci si arriva, perché il giudizio di Davide a K1 e a K4 può cambiare i passi dopo.

**Una mappa molto più grande, dopo il canyon.** Tre cose distinte:

- **[Davide, 2026-12-23]** I passi K2-K6 devono tener conto di una mappa di 480 unità per lato, "ma anche di più forse": "l'idea è di avere una vasta mappa stile musou". Davide ha deciso questo e nient'altro.
- **[Davide, 2026-12-24]** La mappa grande futura si sviluppa **anche in verticale**: "le colline volevo che fossero integrate nello scenario […] volevo che la mappa […] si sviluppasse in verticale". Alle domande a scelta ha risposto: vale per **la mappa grande futura** (il canyon di prova resta com'è, quasi piatto dentro il campo); il tipo è **tutti e due**, cioè rilievi alti che si salgono da ogni lato **e** qualche terrazza o altopiano con le sue rampe e i bordi che non si passano; si fa **dopo K3a**, con un progetto a parte da fargli approvare. Per la mappa grande questo cambia la sua frase del 2026-12-22 ("non piani a più livelli con rampe e strettoie"), che resta vera per il canyon. Da qui, lettura di Claude e non decisione sua: il bordo di una terrazza è un ostacolo come gli altri per chi cammina, quindi K4 (l'orda che trova la strada) e K3b (la telecamera sopra il tetto) vanno progettati sapendo che dovranno reggere pareti più alte e più livelli. `docs/DESIGN.md` non è stato toccato: la riga da scriverci gli si propone col progetto del rilievo.
- **Dall'altro progetto** (ramo `claude/dazzling-cray-ekd6aj`, documento `docs/PIANO_ZONE.md` di quel ramo, che nel suo insieme aspetta ancora l'ok di Davide). Quel documento, nel suo elenco "Deciso da Davide", riporta "una mappa per tema, grande" e "le roccaforti stanno nella brughiera grande; il canyon resta una mappa a sé". Che la brughiera si costruisca dopo il canyon e coi suoi attrezzi è il piano di quel progetto, non una decisione registrata.
- **[Proposta di Claude]**, da approvare insieme al piano dei passi K2-K6: niente, da K2 in poi, dà per scontata la misura del canyon (300×260, campo di circa 144×142). Quindi il terreno si deve poter disegnare a pezzi; rilievo, ostacoli e campo di direzioni dell'orda devono crescere con la mappa; e i controlli non devono costare in proporzione alla sua area. Per K2 Davide l'ha approvata insieme al piano (2026-12-23): nel codice del gioco non c'è nessun numero del canyon.
- **[Trovato in K2, fatto in K3a il 2026-12-24]** Le domande esatte sul bordo (`MapShape.walked`, `nearest_inside` e `clipped`) guardavano ogni volta tutto il contorno: sul canyon sono 238 punti, circa 33 microsecondi a domanda per un punto oltre la linea. Il costo cresceva con la lunghezza del contorno, quindi **prima di una mappa da 480 unità o più serviva un indice del contorno** (guardare solo i pezzi vicini al punto). **Ora c'è, dentro `MapShape`, e serve anche gli ostacoli:** `walked` costa 4,8 microsecondi invece di 27-31, e 7,7 con un contorno di 3057 punti (misure del compito 1). **Lo usano**, senza che il loro codice sia cambiato per questo, il passo esatto e la nascita dell'orda, domatore, squadra (`_inside`), proiettili, cose posate, creature evocate e mira, perché passano tutti dalle domande della mappa. **Non lo usa il radar**: `Minimap._arena_near` chiama `nearest_on`, che riceve una linea qualunque e la guarda tutta, e `Minimap.shown_border` rifà tutti i trattini; va fatto prima della mappa da 480. L'elenco di partenza, dalla revisione finale di K2, di chi guardava il contorno intero: il passo esatto dell'orda (`horde.gd`, terza passata) e la nascita dei nemici (`_kept_inside`); `Tamer._process`, a ogni fotogramma in cui il domatore si muove (da fermo no: senza tasti premuti esce prima); `Squad._inside`, per ogni mostro in campo a ogni fotogramma; `Minimap._arena_near` a ogni passo del domatore e `Minimap.shown_border`, che vicino al bordo rifà tutti i trattini del contorno a ogni ridisegno; `MapShape.clipped` nella mira, a ogni fotogramma mentre si mira.
- **[Trovato unendo il ramo principale a K2, 2026-12-23; la (1) è fatta in K3a, la (3) in K3b, la (2) no]** Tre cose nate dall'incontro coi colpi legati e con la camera nuova della raffica, scritte senza sapere del bordo. (1) Linee e coni cresciuti perché legati si allungano dopo che la mira è stata fermata (`AimPreview._drawn_end`, `Squad._launch`, l'anteprima dell'orda in `horde_links.gd`): disegno e colpo potevano passare il bordo (ora si tagliano dopo l'allungo, con `LaunchForecast.kept`). (2) La previsione dei nemici tirati (`_rehearse_travel` in `horde_links.gd`) li muove in linea retta senza il bordo: a una rientranza può contare diverso dal vero. (3) La camera della raffica ora inquadra il centro dei punti del colpo (bordi del cono, pezzi della linea, fine cresciuta), che può cadere oltre la linea su cui ci si ferma; il forno invece mette il punto guardato sulla linea (`tools/map_view_checks.py`). Inclinazione e distanza sono ancora quelle coperte dal forno (i suoi controlli passano); **in K3b** la camera del gioco riporta quel punto sulla linea (`_held` in `camera_rig.gd`), come faceva già il forno.

## 8. Per chi costruisce

Scelte tecniche di Claude **[Proposta]**; dove non è detto, decide chi costruisce.

**Dati.**

- `MapData` di oggi si divide in `MapShape` (rettangolo, cella, immagine delle altezze, campo, partenza, ostacoli, guadi, griglie dei punti vietati per chi cammina e per chi fluttua) e `MapLook` (materiali, rocce, oggetti, atmosfere, limiti dei controlli). **[Com'è venuto, passo K1b]** I file sono tre: i limiti dei controlli stanno in un file loro, `MapLimits`; la griglia di dove si può stare è arrivata col passo K2 (`walk_image`: per ora dice solo "oltre il bordo"; roccia e acqua hanno già il loro numero riservato, ma a K3a non sono servite). Le domande stanno in `MapShape`, di sola lettura. **[Com'è venuto, passo K2]** Quelle del solo bordo: `stop_line`, `bounds`, `nearest_inside`, `walked`, `clipped` sulla linea esatta, `is_outside` e `slid` sulla griglia. Quelle del progetto, con gli ostacoli, arrivano con K3. **[Com'è venuto, passo K3a]** Hanno altri nomi e niente raggio (i margini stanno nella forma, `rock_room` e `water_room`): `is_free(p, floats)`, `nearest_free(p, floats)`, `stepped(from, to, floats)`, `reached(from, to, floats)`, `shot_end(from, to)`, con conti esatti sulle forme degli ostacoli; la griglia non serve.
- **[Fatto, passo K2]** `TerrainData` riceve un campo facoltativo con la forma di una mappa: se c'è, la tabella delle altezze viene da lì, sullo stesso passo di 0,5, così terreno disegnato e quote coincidono. Generalizzati in K2: il rettangolo al posto del quadrato centrato; le altezze sotto zero in `seen` (prima si fermava al piano y = 0), in `shaders/enemy_disc.gdshader` (prima alzava solo se la quota era > 0) e nelle scatole di disegno dei MultiMesh (prima: orda da y = -1, altri ±10). Con `hills.tres` dà esattamente i numeri di prima (controllato da `test_terrain_shape`).
- I sistemi che devono sapere degli ostacoli ricevono la forma in un campo facoltativo `map_shape`: vuoto = nessun ostacolo e bordo quadrato, come oggi. È la stessa regola del campo `terrain` (un dato condiviso, non un sistema a cui fare domande): la regola 6 di `CLAUDE.md` resta com'è **[Davide, 2026-12-22: la mappa è un file di dati]**.

**Punti delicati trovati leggendo il codice di oggi.** (Numeri di riga rimessi in pari il 2026-12-23, alla fine del passo K2, prima di unire il ramo principale: dopo l'unione sono scivolati di qualche decina di righe in `horde.gd`, `squad.gd`, `aim_preview.gd`, `camera_rig.gd` e `autoplay_test.gd`. Valgono i nomi delle funzioni; i numeri vanno rimessi in pari scrivendo il piano di K3.)

- Bordo quadrato, **fatto nel passo K2**: con `map_shape` vale il contorno della mappa, senza vale ancora il quadrato. `scripts/systems/tamer.gd:137-144`; `scripts/systems/horde.gd:995` (nascita), `:3257-3264` (terza passata), `:4712` (riavvolgimento), tutti con `_kept_inside` (`:914`) o `MapShape.walked`; `scripts/ui/minimap.gd:197-216, :257-267`. La griglia spaziale dell'orda ora si costruisce sul rettangolo del campo (`horde.gd:904`).
- Squadra: la posizione nel mondo si scrive in `scripts/systems/squad.gd:1015-1026`, ma quattro strade la scavalcano (a terra `:917-923`, raduno dell'All-Out `:934-944`, `_enter_field` `:1878-1888`, `_arrive` `:1996-2011`). Dal passo K2 il bordo passa da `_inside` (`:1124`). Lo scostamento rispetto al domatore non va toccato: si corregge la posizione nel mondo.
- Orda: meta scelta in `horde.gd:2874-2926`, cammino dritto `:3054-3059`; altri spostamenti (spinta, tiro, confusione, terrore, nebbia, élite, blocchi fusi, riavvolgimento) scrivono la posizione ognuno per conto suo. Il campo "fluttua" per tipo c'è già (`_kind_floats`, oggi usato solo per l'altezza delle barre). Le barriere dei mostri restano come sono (fermano senza far scivolare): gli ostacoli della mappa sono un meccanismo a parte.
- Nascita: il contorno viene da `ground_view_changed`, calcolato su un piano e girato con lo sguardo (`CameraRig._emit_ground_view`); margine 2×2 più profondità 0-6.
- Camera, **fatto nel passo K3b**: `CameraRig._apply` tiene l'occhio sopra il pavimento dell'occhio della mappa più `ground_margin` (1,5), `_least_rise` dice quanto serve, `_follow_rise` lo rende dolce e `_fitting_punch` accorcia lo scatto dei colpi accanto a una roccia perché non la faccia saltare in su (dal passo K4a si decide quando il colpo si abbatte e poi può solo calare, `_ease_punch`); il tremolio usa una parte di quel margine, mai tutto; senza mappa tiene l'occhio sopra il terreno, come prima. La vista più bassa è la rincorsa (30°, distanza fino a circa 4,8 col colpo di camera).
- Proiettili: passi di 0,4 in `scripts/systems/projectiles.gd:88-126`; il controllo dell'ostacolo va lì, prima di quello sui nemici.
- Mira: `TerrainData.seen` è chiamata solo da `aim_preview.gd:634` e `minimap.gd:284` (e dalle prove).
- Partita automatica (`scripts/ui/autoplay_test.gd:1322-1354`): cammina dritta su assi del mondo, gira attorno all'origine, non compensa la camera girata, non ha un tempo massimo per meta.
- La prova delle colline (`scripts/ui/hills_game_test.gd`) pretende che il terreno sia grande quanto l'arena e che il pavimento sia fatto di piani: nel canyon serve una prova sua, e quella delle colline deve continuare a passare.
- Dalla revisione finale di M0, da fare prima della prossima sfornata: l'orlo della cascata cercato solo fuori dal campo; la larghezza dei guadi misurata più fine; le misure sulle immagini fuori da `map_view_test.gd`; il controllo del manifesto che non passi a vuoto.

- I conti del revisore sul bordo (quote sopra il terreno, per distanza dal punto in cui ci si ferma, perché la linea dall'occhio al domatore resti libera con 1,5 di margine): circa 0,5 fino a 4 unità, 1,2 a 5, 1,7 a 6, poi circa 0,6 × distanza − 1,5; grandi pareti da 16-17. Sono conti sulla colonna centrale dello schermo e su terreno piatto: il forno li rifà sul canyon vero.

**Due proposte uscite da K1b, chiuse in K3b (2026-12-24).**

- **Lo scatto col mouse. [Davide, 2026-12-24: si toglie, in basso e in alto, e il contorno non si tocca. Fatto.]** Com'era: subito dopo la raffica, e tornando dal Focus o dalla mira, chi muove il mouse di colpo abbassa la camera per un attimo sotto ogni vista normale, con la distanza ancora lunga (`scripts/systems/camera_rig.gd`, la riga `_tilt += _look_tilt - before`). Per lo scatto dopo la raffica il forno arretra le grandi pareti di circa 3 unità (l'occhio più lontano arriva a 24,9 da chi è inquadrato invece che a 21,9); quello al ritorno dal Focus e dalla mira il forno non lo conta. La camera potrebbe fermare quel passaggio (non scendere sotto l'inclinazione della vista a cui sta tornando): le pareti potrebbero allora avvicinarsi di quelle 3 unità. **Com'è ora:** la camera si ferma alla vista a cui sta tornando. Le pareti restano dove sono: il forno tiene la vista vecchia solo per dare forma al contorno approvato (`contour_views` in `tools/map_view.py`), mentre i controlli guardano dalle viste vere (`game_views`).
- **Le sagome nel gioco: il segno lo lascia la mappa, non le figure. [Superata: in K3b si è scelta un'altra strada, approvata da Davide col piano.]** Nella vetrina ogni figura lascia un segno dove si vede (lo stencil) e la sagoma passa dove il segno manca: portato nel gioco così com'è, ogni shader che disegna una figura andrebbe toccato. Al contrario, possono lasciare il segno terreno, rocce e oggetti della mappa, e la sagoma comparire solo sopra quel segno: nessuno shader delle figure di oggi cambia, e all'orda basta una seconda passata del suo MultiMesh, come già fa per le ombre (`enemy_shadow`). Provato da un revisore solo su una scena giocattolo: va riprovato sul canyon vero prima di sceglierlo. **Com'è ora:** nessun segno. La sagoma è una seconda passata del corpo che legge la profondità di ciò che è già disegnato e la tabella del tetto, e compare solo dove davanti alla figura c'è la mappa. Gli shader delle altre figure, della mappa e degli oggetti non cambiano; per l'orda (K4) resta buona l'idea di una seconda passata del suo MultiMesh.

**Lasciato a chi costruisce**: la formula esatta della regola della camera; come si calcola e ogni quanto si aggiorna il campo di direzioni; come la partita automatica aggira gli ostacoli; ogni numero di partenza.

## 9. Cosa serve da Davide

1. **Il canyon prende il posto delle colline** nel gioco, all'ultimo passo e col tuo sì, tenendo il file delle colline per tornare indietro con una riga? Oppure le vuoi tutte e due? **[Proposta: prende il posto]**
2. **Il giudizio sulla vetrina** (`scenes/tests/test_map_view.tscn`): quale atmosfera; quanto scuro (com'era, com'è ora, o ancora più scuro anche sulla sabbia); gli oggetti disegnati dal codice (tenerli, rifarli con Midjourney, toglierli); gli **fps** che leggi in alto. Servono dentro il passo K1.
3. **Il bordo**: non te lo chiedo a parole. Al passo K1a vedi le due prove (bordo al ginocchio con le pareti lontane, oppure roccia vicina che si lascia guardare attraverso) e scegli. **[Davide, 2026-12-22: "Roccia vicina e sagome".]** Dopo il passo K1b restano da giudicare il contorno com'è venuto, le sagome e i punti elencati nel diario alla voce "Canyon, K1b" ("Aperto" e "Cosa non convince ancora").
4. **Mirare oltre il bordo**: va bene che la mira si fermi al bordo del campo? **[Proposta: sì]**
5. **La camera ravvicinata vicino a una roccia**: va bene che si alzi un po', col mostro più in basso nello schermo, invece di abbassare parete e massi a 1 unità? **[Proposta: sì]** **[Davide, 2026-12-23: "Si alza un po'".]**
