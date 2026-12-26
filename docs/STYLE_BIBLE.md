# Monster Survivors — Style bible dei mostri (bozza da approvare)

Dec 4, 2026 · @Davide

**Bozza di Claude, da approvare da Davide.** Niente di quello che c'è qui è deciso finché Davide non lo dice; le domande aperte sono in fondo (sezione 5).

Serve per il gate della fase 3: **gli 8 mostri, in tutti e 3 gli stadi (24 disegni), sembrano della stessa mano, anche in mezzo all'orda** (`DESIGN.md`, "Piano di sviluppo e playtest"). Qui ci sono:

1. le regole di stile comuni ai 24 disegni, ognuna da controllare guardando l'immagine;
2. dove gli sprite di oggi le rompono, linea per linea;
3. i 24 prompt per Midjourney e il metodo di lavoro;
4. come verifichiamo il gate;
5. le domande per Davide.

Cosa resta dove: aspetto e idea di ogni linea in `LINEE_EVOLUTIVE.md` (sezioni 1-8); nomi e tecniche in `MOSTRI.md`; ambientazione, lezioni delle prime prove e decisioni sugli sprite in `AMBIENTAZIONE.md`; la tabella delle regole visive in `DESIGN.md` ("Style bible e pipeline AI"), che questa bozza non cambia. Se Davide approva, si aggiorna anche quella tabella.

Le 8 linee a due elementi (`LINEE_EVOLUTIVE.md`, sezioni 9-16) non sono nel gate: le regole varranno anche per loro quando entreranno nel gioco.

---

## Da tenere a mente: cosa succede a uno sprite nel gioco

Le regole vengono da qui. Uno stesso disegno nel gioco fa tre lavori:

- **È il mostro della squadra.** Grande circa 90 px (stadio 1), 128 px (stadio 2) e 180 px (stadio 3) su uno schermo 1920×1080, sopra un terreno scuro, col contorno colorato degli alleati aggiunto dal gioco, il filtro HD-2D (sfocatura a modellino, bagliore, colori caldi) e la sua ombra a terra fatta dal gioco.
- **È il nemico dell'orda.** Lo stesso sprite passa nello shader della corruzione: diventa una **sagoma viola** con un velo che si muove e un bordo lilla. Di lui restano **solo la sagoma e gli occhi**, che il gioco colora di **rosso, sempre**, nei punti segnati a mano in `data/config/eyes.tres`. Se la sagoma non si riconosce o gli occhi non si vedono, il nemico è una macchia viola.
- **È l'élite che torna carino** col patto: dalla sagoma viola si deve riconoscere la creatura di prima.

E due cose della pipeline (`tools/sprite_pipeline.py`):

- Lo script ritaglia lo sfondo grigio chiaro e **adatta ogni creatura al quadrato di 256 px dal suo lato più lungo**, appoggiandola in basso. Una creatura molto larga (o con una coda altissima) nel gioco **sembra più piccola** delle altre.
- Lo script **cancella i pezzi staccati dal corpo** (scintille, gocce, semi) e può scambiare per sfondo le **parti chiare senza contorno** (è successo alla cresta del lemure 2, ai getti dello squalo 2, alla criniera del leone 3).

---

## 1. Regole di stile comuni

Ogni regola ha un controllo: si guarda l'immagine (o il foglio della sezione 4) e si risponde sì o no. Le soglie in numeri le ho ricavate dalla grandezza a schermo; quelle segnate *(misura)* si possono anche misurare con uno script.

### R1. Contorno

- **Colore:** quasi nero, lo stesso per tutti (il neutro `140c1c` o il blu notte `1b2030` di `art/palette.hex`). Va bene un nero appena tinto del colore della creatura; non va bene un marrone-rossiccio, un bordeaux o un grigio.
- **Continuo:** gira attorno a **tutta** la creatura, anche attorno a fiamme, scintille, acqua, vento, creste di pelo chiaro, ali. Niente parti "aperte" senza contorno.
- **Spessore uguale a schermo:** circa **2 px a 1080p per tutti i 24**. Siccome lo stadio 3 nel gioco si vede due volte più grande dello stadio 1, nello sprite da 256 px vuol dire circa **6 px allo stadio 1, 4-5 allo stadio 2, 3-4 allo stadio 3**. Nell'immagine di Midjourney basta che a occhio il contorno sembri uguale nel foglio "a grandezza di gioco" (sezione 4).
- **Linee interne** (fra testa e corpo, fra le zampe) scure e più sottili del contorno esterno, circa la metà.
- *(misura)* Almeno il 90% del bordo esterno è scuro.

### R2. Luce e ombre

- **Luce dall'alto a sinistra**, per tutti: le parti in alto a sinistra sono le più chiare, l'ombra sta a destra e in basso.
- **Tre toni per colore** (ombra, base, luce) **più un piccolo punto di luce** bianco sulle cose lucide (occhi, metallo, cristalli, acqua). Niente sfumature morbide.
- **Niente bagliori disegnati** (aloni, raggi, luci sfocate attorno a fiamme e scintille): il bagliore lo aggiunge il filtro HD-2D del gioco, e i lampi di luce li fanno gli effetti. Le parti che fanno luce (fiamme, scintille, la luce della tartaruga) sono **forme piene** coi loro tre toni, col contorno.
- **Niente ombra a terra**: la fa il gioco.

### R3. Colori

**La palette per elemento** (`art/palette.hex`; nei prompt i colori vanno a parole, Midjourney non legge i codici):

| Elemento | Linea | Scuro · medio · chiaro | A parole, nei prompt |
| --- | --- | --- | --- |
| Fuoco | Furetto | `8f1d33` · `d93a2b` · `ff8a3d` | crimson red, fire red, orange (più il crema del pelo) |
| Acqua | Medusa | `1d3f8f` · `2f7de1` · `7cc4ff` | deep blue, clear blue, light blue |
| Terra | Talpa | `5a3a1e` · `a8712f` · `e0b464` | warm brown, ochre, pale ochre |
| Natura | Lumaca | `1e5a2a` · `3fa34d` · `9be36b` | dark green, leaf green, lime green |
| Aria | Colibrì | `4f8fa8` · `9fd8ef` · `e3f6ff` | pale sky blue and white |
| Fulmine | Lemure | `9a7a10` · `f2c81e` · `fff27a` | bright yellow (sul pelo grigio e bianco) |
| Metallo | Tartaruga | `3e4450` · `8a93a3` · `d3d9e3` | medium grey, light silver grey |
| Corruzione | Tasso | `8a1f5c` · `e0479a` · `ff9fd0` | hot pink, bubblegum pink (sul pelo grigio medio) |

- **Il colore dell'elemento si vede a colpo d'occhio a grandezza di gioco**: almeno una macchia grande, non solo puntini. Per le linee col corpo neutro (lemure grigio, tartaruga grigia, tasso grigio, colibrì quasi bianco) sta sul tratto che cresce, **già dallo stadio 1** (per esempio la scintilla sulla coda del lemure).
- **Colori pieni ma non fluo:** il colore principale vicino al tono medio della palette. Niente verde acido, niente giallo neon.
- **Mai viola o lilla** (è l'orda), nemmeno nelle ombre e nei riflessi: le ombre delle parti chiare sono beige, grigio caldo o del colore dell'elemento più scuro.
- **Mai rosa** fuori dal tasso (è la Corruzione).
- **Niente grandi macchie del colore di un altro elemento** (bocca rosso acceso, artigli gialli, corpo blu su una creatura di Terra). Piccole parti neutre vanno bene.
- **Mai occhi rossi sugli alleati:** gli occhi rossi sono il segno dei nemici.
- **Niente creature troppo scure:** al massimo **un terzo** della creatura (contorno escluso) è quasi nero, e il colore principale del corpo è un tono medio o chiaro. Su un terreno scuro un mostro nero si perde, anche col contorno colorato. *(misura)*

### R4. Proporzioni e "carineria" per stadio

Tutti e 24 sono carini: l'horror è solo dell'orda, e lo fa lo shader. Gli stadi crescono di grandezza nel gioco (70%, 100%, 140%) e cambiano proporzioni:

| | Stadio 1 — cucciolo | Stadio 2 — giovane | Stadio 3 — adulto |
| --- | --- | --- | --- |
| **Testa** | Circa metà dell'altezza | Circa un terzo | Un quarto o meno, su un corpo grosso |
| **Occhi** | Enormi: ognuno largo almeno **1/15** del lato lungo della creatura | Grandi: almeno **1/20** | Fieri ma **aperti**: almeno **1/28** |
| **Forme** | Tonde, paffute, zampe corte | Più lunghe e asciutte | Massicce, con i tratti di forza (artigli, corona, mantello) |
| **Espressione** | Curiosa, allegra | Attenta | Fiera, mai cattiva |
| **Cosa compare** | Il tratto fisso della linea | Il tratto dello stadio 2 | Il tratto dello stadio 3 |

Le soglie degli occhi danno lo stesso risultato a schermo, **almeno 6 px** di occhio a 1080p in tutti e tre gli stadi. Restano le regole già decise in `LINEE_EVOLUTIVE.md`: la postura cambia in una direzione sola, ogni stadio cambia la sagoma, niente pose addormentate.

### R5. Posa e inquadratura

- **Vista di tre quarti frontale, rivolta a sinistra** (`sprite_faces_right` spento nei dati). Così il gioco può specchiare tutti allo stesso modo, e la luce dall'alto a sinistra resta coerente. Unica eccezione ammessa: una creatura davvero simmetrica (l'efira, medusa stadio 2) può essere quasi di fronte, ma l'occhio guarda verso sinistra.
- **Ferma e pronta**: non in attacco, non addormentata, non di schiena. Tutto il corpo, niente tagliato dal bordo, con un po' di margine attorno.
- **A terra** chi cammina (i piedi sulla stessa linea, in basso), **sospesa** chi vola o fluttua.
- **Né troppo larga né troppo alta:** la creatura sta in un rettangolo da 0,75 a 1,6 volte più largo che alto, e il corpo (senza coda, becco, ali ed effetti) occupa almeno il 40% dell'altezza. Più è larga o alta, più nel gioco sembra piccola (vedi "Da tenere a mente"). *(misura)*

### R6. Sfondo pulito per la pipeline

- **Grigio chiaro piatto e uniforme**, senza terreno, sassolini, polvere, pozze, ombra, vignetta, cornice o testo.
- **Niente pezzi staccati dal corpo**: scintille, gocce, semi, foglie che volano vanno attaccate al corpo, oppure le fanno gli effetti del gioco. Lo script li cancella.
- **Le parti molto chiare** (piume bianche, creste, schiuma) sempre col contorno: altrimenti lo script le scambia per sfondo.

### R7. Dettaglio leggibile a 128 px

- **Una sola "grana" per tutti e 24.** Proposta: **pulita a grandi campiture**, come oggi gli stadi 1 di furetto, lumaca, colibrì e lemure (forme grandi, pochi colori, contorno spesso), non la pixel art fitta a ciocche e macchioline degli stadi 2 e 3 (domanda 1).
- **Nessun dettaglio sotto i 3 px a schermo**: nello sprite da 256 px, almeno 8 px allo stadio 1, 6 allo stadio 2, 4 allo stadio 3. Quello che si deve leggere (occhio, maschera, anello della coda, cristallo, bullone) è più grande.
- **Niente texture di rumore**: macchioline, puntini, pelo a ciocche sottili, retinature, graffi.
- **Al massimo tre tratti caratteristici per stadio**, quelli della tabella della linea in `LINEE_EVOLUTIVE.md`. Il resto è superficie semplice.

### R8. Occhi chiari e ben visibili (per gli occhi rossi dei nemici)

- **Sempre aperti, tondi, sulla testa.** Niente occhi chiusi, a mezzaluna, a fessura, socchiusi, coperti da pelo, fiamme o maschera.
- **Con contrasto:** iride chiara o bianco dell'occhio, pupilla scura, punto di luce. Niente occhi neri su una faccia nera.
- Nella vista di tre quarti **l'occhio vicino si vede intero**; quello lontano può essere in parte nascosto.
- Grandezza: tabella di R4.
- Gli occhi in più (tasso) e l'occhio unico (medusa, tartaruga 2) seguono le stesse regole.

### R9. Sagoma riconoscibile (per la corruzione e per le ombre)

- **Riempita di un solo colore**, ogni disegno si distingue dagli altri 23: dalla sagoma si capisce la linea e lo stadio. È la "prova della sagoma" della sezione 4.
- **I tratti della linea sporgono dalla sagoma** (coda ad anelli, felce, trivella, becco, mantello, corona di cristalli, pinne), non stanno dentro il corpo dove lo shader li copre.
- **Niente parti a filo** (fili di vento, fiamme sottilissime, antenne a capello): lo shader sfoca il bordo e spariscono. Le parti sottili sono almeno grosse come un dito della creatura.

### R10. Cosa evitare (riassunto)

Testo, cornici, più creature, sfondi e terreno, ombra a terra, bagliori e aloni, sfocature e scie di movimento (anche le ali "sfocate" del colibrì: le ali sono forme piene), sfumature morbide, rumore e retinature, viola e lilla, rosa fuori dal tasso, colori di altri elementi, occhi chiusi o rossi, vista di profilo o di schiena, pose addormentate, pezzi staccati, sangue e ferite (li fanno gli effetti; Midjourney li vieta). Nei prompt mai nomi di giochi o di mostri esistenti (`LINEE_EVOLUTIVE.md`, regola 3 e somiglianze).

---

## 2. Analisi di oggi: dove gli sprite rompono le regole

Ho guardato i 24 sprite di `art/sprites/` uno per uno, affiancati su fondo scuro a 256 px e a grandezza di gioco, e li ho misurati con un piccolo script (non salvato nel progetto): quanta parte è quasi nera, com'è il bordo, larghezza e altezza, colori, e la grandezza degli occhi segnati in `data/config/eyes.tres`. I numeri sono indicativi.

### Il problema più grande: due "mani"

- **Stadi 1 puliti, stadi 2-3 fitti.** Gli stadi 1 di furetto, lumaca, colibrì e lemure (e in parte la medusa 1) sono disegnati a grandi campiture lisce, contorno spesso e pochi colori. Gli stadi 2 e 3 (e tutta la talpa) sono pixel art fitta: ciocche di pelo, riccioli di fiamma, macchioline. Affiancati, lo stadio 1 e lo stadio 3 della stessa linea sembrano di due serie diverse. È la cosa da sistemare per prima, ed è il motivo per cui propongo di rifarli tutti (domanda 4).
- **Il riferimento di stile non c'è mai stato.** Il link `--sref` del furetto evoluto non è mai stato annotato (`[LINK_STILE]`), quindi le 24 immagini sono uscite senza un riferimento comune. In più il furetto evoluto ha un contorno sottile rosso scuro, fiamme senza contorno e l'ombra a terra: rompe R1, R2 e R6 (domanda 2).
- **Tre linee troppo scure.** Tartaruga (55-67% della creatura quasi nera) e tasso (62-73%) sono i più scuri; lemure 1, talpa 3, colibrì 3 e medusa 3 stanno fra 34% e 40%. La soglia proposta è un terzo.
- **I colori non sono mai stati sistemati.** I ritocchi di colore annullati il 2026-12-02 "da valutare più avanti" (`LINEE_EVOLUTIVE.md`) sono quasi tutti violazioni di R3.

Il contorno, invece, **a schermo è già abbastanza uniforme**: gli stadi 1 hanno 5-8 px su 256, gli stadi 3 3-4 px, e siccome lo stadio 3 si vede due volte più grande, a schermo vengono tutti circa 2 px. Le eccezioni sono sotto.

### 1. Furetto mascherato (Fuoco)

- **Stadio 1:** il più vicino alle regole (pulito, contorno spesso, occhi chiari nella maschera). Lo stadio 2 e 3 però non gli somigliano nello stile.
- **Stadio 2:** il **ciuffo è di fuoco** invece che di pelo rosso scuro (decisione di Davide non rispettata); è lungo **1,6 volte l'altezza**, al limite di R5, quindi nel gioco sembra sottile; **ombre lilla sul pelo crema**; molto più dettaglio dello stadio 1.
- **Stadio 3:** **occhi socchiusi a fessura**, i più piccoli dei 24 (in `eyes.tres` la nota dice "occhi socchiusi e piccoli"): per gli occhi rossi servono aperti. **Fiamme del mantello, del ciuffo e della coda in gran parte senza contorno** (R1); tanti riccioli di fiamma piccoli (R7); ciuffo di fuoco; ombre grigio-azzurre sul pelo crema.

### 2. Medusa-ciclope (Acqua)

- **Stadio 1:** **guarda a destra**, l'unico dei 24 (`sprite_faces_right` acceso solo qui); ombre azzurro-lavanda (R3). L'occhio, enorme, è perfetto per gli occhi rossi.
- **Stadio 2:** quasi di fronte (ammesso, è simmetrica); **bordi rosa** (il colore della Corruzione). È il più saturo e brillante della linea.
- **Stadio 3:** sembra di un'altra serie: **pixel grossi, contorno nero pieno**, **blu-grigio spento** (molto meno saturo degli stadi 1 e 2), un terzo quasi nero nelle ombre; i tentacoli sono normali, non d'acqua che scorre.

### 3. Talpa-geode (Terra)

- **Stadi 1 e 2: occhi chiusi** (una fessura scura; in `eyes.tres` "occhio chiuso" e "occhio non chiaro"). Era una scelta del 2026-12-01 per i 64 px, che non ci sono più; per gli occhi rossi dei nemici servono aperti (domanda 3).
- **Stadio 1:** pelo a spine ruvide, fitto di ciocche (sembra un riccio); **zampe e naso rosa acceso** (vicino alla Corruzione); il geode è grigio-viola scuro.
- **Stadio 2:** colore oliva **a macchioline** (R7); stessa posa e stessa corona dello stadio 3 (R4: la sagoma non cambia abbastanza).
- **Stadio 3:** **corpo blu con crepe rosse e arancio**: a schermo si legge Acqua o Fuoco, non Terra (R3); circa il 39% quasi nero.

### 4. Lumaca-felce (Natura)

- **Stadio 1:** vicino alle regole (pulito, occhi crema grandi).
- **Gli occhi cambiano colore a ogni stadio:** crema, arancio, rosso-rosa. Allo **stadio 3 sono rossi** (R3: mai occhi rossi sugli alleati) e in `eyes.tres` sono segnati come "bacche" sulle antenne: vanno fatti occhi veri, crema con la pupilla scura, in tutti e tre.
- **Stadio 3:** **verde acido**, il colore più saturo dei 24 (R3, niente fluo); fronde fitte con contorno sottile in alcuni punti; molto più dettaglio dello stadio 1.

### 5. Colibrì-vortice (Aria)

- **Stadio 1:** vicino alle regole; le ali sono "sfocate" (R10: vanno piene).
- **Stadio 2:** **largo 1,85 volte l'altezza**: nel gioco il corpo è minuscolo, sembra più piccolo dello stadio 1 (R5). **Due ali invece di quattro.** Contorno **marrone-rossiccio** invece che quasi nero (R1). Occhio piccolo.
- **Stadio 3:** **anello di vento lilla e viola** (il colore dell'orda); contorno bordeaux; **occhio piccolo** (fra i più piccoli dei 24); le linee del vento sono sottili, nella corruzione diventano una sagoma confusa (R9).

### 6. Lemure catta (Fulmine)

- **Stadio 1:** pulito, occhi ambra enormi (ottimi). **Niente giallo**: nulla dice Fulmine (R3). Gli anelli neri della coda lo rendono scuro al 40%: va bene, sono il disegno, ma il resto deve restare chiaro.
- **Stadio 2:** il più lontano dalle regole. **Il contorno manca su circa un terzo del bordo** (la cresta di pelo statico, che lo script riprende con un'eccezione); **pelo grigio-bluastro** che tira all'Acqua; corpo piccolo sotto una coda altissima (il corpo è una parte piccola del riquadro, R5); scintilla minuscola.
- **Stadio 3:** **vista di fronte** (R5); **faccia nera**, gli occhi ambra si perdono (R8); scintille gialle con **bagliore disegnato e senza contorno** (R2, R1); pixel più grossi degli altri due.

### 7. Tartaruga alligatore cyborg (Metallo)

- **Tutti e tre troppo scuri** (R3): 55-67% quasi nero, quasi nero anche il "metallo". Il Metallo nella palette è grigio medio e argento chiaro.
- **Stadio 1:** è **già cyborg** (occhio meccanico, guscio rivettato): il design vuole occhi veri e un bullone solo; così lo stadio 2 cambia poco. Bocca rossa.
- **Stadio 2:** artigli gialli (Fulmine). Per il resto la sagoma è buona.
- **Stadio 3:** **bocca rosso acceso** (Fuoco), **artigli gialli** (Fulmine), acciaio che tira all'azzurro-verde (circa 20%); **contorno sottile** (circa 2 px su 256, poco più di 1 px a schermo); occhi piccoli; la sfera bianca dell'esca non è segnata come occhio (nota in `eyes.tres`).

### 8. Tasso degli occhi (Corruzione)

- **I più scuri dei 24** (62-73% quasi nero): pelo quasi nero su terreno scuro (R3).
- **Stadio 1:** striscia rosa acceso giusta. **Occhi neri su testa scura**, senza bianco: non si capisce quali siano gli occhi (in `eyes.tres` "quattro anelli scuri, il più basso potrebbe essere il naso", R8).
- **Stadi 2 e 3:** **strisce rosse e occhi arancio**: colori del Fuoco, non il rosa della Corruzione (R3). Gli occhi arancio-rossi, poi, somigliano agli occhi dei nemici.
- **Stadio 3:** occhi in più piccoli (al limite di R4); per il resto la sagoma in piedi si legge bene.

### In breve

| Linea | Stadio 1 | Stadio 2 | Stadio 3 |
| --- | --- | --- | --- |
| Furetto | Quasi a posto | Ciuffo di fuoco, ombre lilla, molto lungo | Occhi a fessura, fiamme senza contorno |
| Medusa | Guarda a destra, ombre lavanda | Bordi rosa | Stile diverso, spento, contorno nero pieno |
| Talpa | Occhi chiusi, zampe rosa, pelo a spine | Occhi chiusi, macchioline, uguale al 3 | Blu e rosso invece di ocra |
| Lumaca | Quasi a posto | Occhi arancio | Occhi rossi, verde acido |
| Colibrì | Ali sfocate | Troppo largo, 2 ali, contorno marrone | Vento lilla, occhio piccolo |
| Lemure | Niente giallo | Contorno mancante, pelo bluastro | Di fronte, faccia nera, bagliore |
| Tartaruga | Troppo scura, già cyborg | Troppo scura, artigli gialli | Troppo scura, bocca rossa, artigli gialli |
| Tasso | Troppo scuro, occhi illeggibili | Troppo scuro, strisce rosse | Troppo scuro, strisce rosse, occhi piccoli |

---

## 3. Prompt per Midjourney

### La struttura

Tutti i 24 prompt sono fatti degli stessi pezzi, nello stesso ordine (la creatura sempre all'inizio, come dice la regola 2 di `LINEE_EVOLUTIVE.md`):

```text
[creatura: stadio, elemento, animale] , [tratti fissi della linea, coi suoi colori] , [dettagli dello stadio, al massimo 3] , [blocco dello stadio] , [blocco di stile comune] [parametri] --no [esclusioni comuni], [esclusioni della linea] --sref [LINK_STILE]
```

**Blocco dello stadio** (uguale per tutte le linee; per chi non ha zampe si toglie la parte delle zampe):

- Stadio 1: `cute baby proportions, oversized head, huge round open eyes with a white highlight, chubby rounded body, short stubby legs`
- Stadio 2: `young, medium-sized head, big round open eyes with a white highlight, alert, longer and stronger body`
- Stadio 3: `fully evolved, large powerful body, small head, fierce but clearly open eyes with a white highlight, proud stance`

**Blocco di stile comune** (uguale per tutti e 24):

```text
pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background
```

**Parametri** (quelli usati finora, `AMBIENTAZIONE.md` e `LINEE_EVOLUTIVE.md`): `--ar 1:1 --stylize 50`, riferimento di stile `--sref [LINK_STILE]`, **niente `--chaos`**, **personalizzazione (`--profile`) spenta**. Se le creature escono rigide, `--stylize 100`; se escono lontane dal prompt, `--stylize 25`.

**Esclusioni comuni:** `text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes`.

**`[LINK_STILE]`** è il link Midjourney dell'immagine di riferimento di stile. Oggi non c'è: vedi il metodo qui sotto e la domanda 2.

Rispetto ai prompt di `LINEE_EVOLUTIVE.md` cambiano: il blocco di stile (contorno uniforme attorno a tutto, ombre a 3 toni, forme pulite), il blocco dello stadio (occhi aperti e grandi in tutti), le esclusioni comuni (bagliori, sfocature, viola, occhi chiusi), e le correzioni della sezione 2 (colori, occhi, ali, ciuffo, metallo chiaro).

### Il metodo di lavoro consigliato

Le prime linee sono state fatte **una linea alla volta**, in giorni diversi e senza riferimento di stile: per questo gli stadi 1 sono simili fra loro e diversi dai loro stadi 3. Propongo di lavorare **per stadio**, non per linea:

1. **Giro di prova (fissare lo stile).** Si generano gli stadi 1 di tre linee molto diverse (lemure, tartaruga, tasso), coi prompt qui sotto, senza `--sref` oppure col furetto evoluto se si trova il link. Davide sceglie **l'immagine che rispetta meglio le regole**: diventa il nuovo riferimento di stile, e il suo link va in `[LINK_STILE]` (lo annoto io qui e in `AMBIENTAZIONE.md`).
2. **Tutti gli stadi 1**, con lo stesso `--sref`, nella stessa sessione, con gli stessi parametri. Facoltativo: lo stesso `--seed` (un numero qualsiasi, uguale per tutti e 8) aiuta a tenere la stessa mano. Davide sceglie un'immagine per linea; io la passo dallo script e preparo il foglio degli stadi 1 (sezione 4). Se uno stona, si rifà solo quello.
3. **Lo stadio 1 scelto diventa l'"ancora" della linea.** Gli stadi 2 si generano tutti insieme: Edit Model (o il piano B `--oref`, vedi `LINEE_EVOLUTIVE.md`, "Come tenere la stessa creatura") con lo **stadio 1 come immagine di riferimento** della creatura, più `--sref` per lo stile. **Eccezioni:** medusa e lumaca cambiano molto da uno stadio all'altro e si sono fatte bene **senza** riferimento della creatura, solo con `--sref` (lezione della talpa: i riferimenti vengono copiati).
4. **Gli stadi 3** come gli stadi 2, con stadio 1 e 2 come riferimenti. Se uno stadio 3 cambia troppo poco (successo alla talpa), si rigenera solo con `--sref`.
5. **Dopo ogni giro** passo le immagini dallo script e preparo i fogli; Davide controlla con la lista di R1-R10. I ritocchi piccoli si fanno con l'editor di Midjourney o con ChatGPT (con la frase iniziale dei ritocchi in `LINEE_EVOLUTIVE.md`), poi si ricontrolla che lo stile non sia cambiato.
6. **Quando cambia uno sprite** aggiorno io: `sprite_faces_right` nei dati (dovrebbe tornare spento ovunque), gli occhi in `data/config/eyes.tres` (vanno risegnati per ogni sprite nuovo, con `tools/eyes_check.py`), le eccezioni del ritaglio in `tools/sprite_retouch.json` (quelle vecchie non valgono più).

### I 24 prompt

#### 1. Furetto mascherato (Fuoco)

Stadio 1 — Scintillo

```text
baby fire ferret monster, long slim ferret body, dark red and cream fur with warm beige shading, a small mask of fire around its eyes, a normal furry tail, standing low on four paws, curious, cute baby proportions, oversized head, huge round open eyes with a white highlight, chubby rounded body, short stubby legs, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, yellow body, blue, pink, wings, flames on neck, flames on back, flaming tail --sref [LINK_STILE]
```

Stadio 2 — Mascardo

```text
young fire ferret monster, very long slim ferret body with only four legs, dark red and cream fur with warm beige shading, a mask of fire around its eyes, a wild messy tuft of dark red fur on its head, the back half of its tail on fire, flames drawn as solid outlined shapes, young, medium-sized head, big round open eyes with a white highlight, alert, longer and stronger body, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, yellow body, blue, pink, wings, flames on neck, flames on back, fire on head, six legs --sref [LINK_STILE]
```

Stadio 3 — Fioretto

```text
adult fire ferret monster, long ferret body, dark red and cream fur with warm beige shading, a blazing mask of fire around its eyes, a big tuft of dark red fur on its head, a small goatee of fire, a cape of flames from its shoulders, a fully flaming tail, flames drawn as solid outlined shapes, standing on four paws, fully evolved, large powerful body, small head, fierce but clearly open eyes with a white highlight, proud stance, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, yellow body, blue, pink, wings, fire on head, squinting eyes --sref [LINK_STILE]
```

#### 2. Medusa-ciclope (Acqua)

Stadio 1 — Gocciolo

```text
baby water jellyfish monster, a tiny polyp shaped like a little vase standing on a small sucker foot, a ring of short blue tentacles on top, one big round open eye with a dark blue pupil in the middle of its clear blue body, calm, cute baby proportions, huge round open eye with a white highlight, chubby rounded body, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, red, pink, lavender, flower, stem --sref [LINK_STILE]
```

Stadio 2 — Efirella

```text
young water jellyfish monster, floating in the air, a flat clear blue star-shaped disc with big rounded lobes and white rim highlights, one big round open eye with a dark blue pupil in the center of the disc, short thin tentacles under the disc, no legs, young, big round open eye with a white highlight, alert, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, red, pink, lavender, legs --sref [LINK_STILE]
```

Stadio 3 — Ciclomeda

```text
adult water jellyfish monster, floating in the air, a large clear blue dome, one big round open eye with a dark blue pupil inside the dome, long flowing tentacles made of streams of clear water with droplets attached, no legs, fully evolved, large powerful body, fierce but clearly open eye with a white highlight, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, red, pink, lavender, grey, legs, cape, crown, face --sref [LINK_STILE]
```

#### 3. Talpa-geode (Terra)

Gli occhi aperti negli stadi 1 e 2 sono una proposta (domanda 3).

Stadio 1 — Ciottolo

```text
baby earth mole monster, its round body is a closed ochre stone geode, soft smooth brown mole head with a pointed snout and a pale beige nose, two oversized pale beige digging paws, sitting on the ground, cute baby proportions, oversized head, huge round open eyes with a white highlight, chubby rounded body, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, drill, spikes, turtle shell, face on the rock, hole in the ground, pink, blue --sref [LINK_STILE]
```

Stadio 2 — Scavino

```text
young earth mole monster, on all fours low to the ground, smooth warm brown fur, a stone geode shield covering only its back with a crack showing a few pale ochre crystals, a drill-shaped stone snout, big claws with stone tips, young, medium-sized head, big round open eyes with a white highlight, alert, longer and stronger body, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, crystal crown, turtle shell, hole in the ground, spots, pink, blue --sref [LINK_STILE]
```

Stadio 3 — Drusore

```text
giant fully evolved earth monster, a massive round ochre and warm grey stone geode body, a huge crown of long pale ochre crystals bursting from its back, its whole face is a giant stone drill, two big open fierce eyes at the base of the drill, huge stone shovel claws of a mole, crouched low and wide, large powerful body, fierce but clearly open eyes with a white highlight, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, turtle shell, hole in the ground, fur, blue, red, orange cracks --sref [LINK_STILE]
```

#### 4. Lumaca-felce (Natura)

Stadio 1 — Germolo

```text
baby nature snail monster, small leaf-shaped leaf green body with leaf veins, big round cream white eyes with dark brown pupils on two short eyestalks, its shell is a tightly curled fern fiddlehead spiral, crawling, cute baby proportions, oversized head, huge round open eyes with a white highlight, chubby rounded body, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, legs, tree, flower, pink, red eyes, neon green --sref [LINK_STILE]
```

Stadio 2 — Uncinella

```text
young nature snail monster, longer leaf-shaped leaf green body with wavy leafy frills on both sides, big round cream white eyes with dark brown pupils on two long eyestalks with tiny leaves, a half unrolled fern frond rising from its back like a question mark, crawling, young, big round open eyes with a white highlight, alert, longer and stronger body, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, legs, tree, flower, pink, red eyes, orange eyes, berries, neon green --sref [LINK_STILE]
```

Stadio 3 — Selvalla

```text
adult nature snail monster, large leaf-shaped leaf green body with wide wavy leaf frills, big round cream white eyes with dark brown pupils on two very long eyestalks with small leaves, a big fan of unrolled fern fronds with curled tips rising from its back, crawling, fully evolved, large powerful body, fierce but clearly open eyes with a white highlight, proud stance, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, legs, tree, flower, pink, red eyes, berries, neon green --sref [LINK_STILE]
```

#### 5. Colibrì-vortice (Aria)

Stadio 1 — Piumetea

```text
baby air hummingbird monster, tiny round fluffy pale sky blue and white body, short beak, two small solid outlined wings, hovering in the air, cute baby proportions, oversized head, huge round open dark eyes with a white highlight, chubby rounded body, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, legs, cloud, green, red, pink, motion blur --sref [LINK_STILE]
```

Stadio 2 — Spillino

```text
young air hummingbird monster, compact pale sky blue and white body, a long needle beak as long as its body, four clearly visible solid wings raised high, two short tail streamers curling upward, hovering in the air, young, big round open dark eyes with a white highlight, alert, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, legs, cloud, green, red, pink, motion blur, two wings --sref [LINK_STILE]
```

Stadio 3 — Tifoclo

```text
adult air hummingbird monster, large pale sky blue and white body, a lance beak longer than its body, six wings forming a thick ring of pale sky blue wind around it, its lower body ends in a small thick whirlwind, hovering in the air, fully evolved, large powerful body, fierce but clearly open big dark eyes with a white highlight, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, legs, cloud, green, red, pink, motion blur, thin lines --sref [LINK_STILE]
```

#### 6. Lemure catta (Fulmine)

Stadio 1 — Voltino

```text
baby lightning ring-tailed lemur monster, curled up sitting on its own long tail with five thick black and white rings, light grey and white fur, a white face with black patches around its eyes, a small bright yellow spark attached to the tail tip, cute baby proportions, oversized head, huge round open amber eyes with a white highlight, chubby rounded body, short stubby legs, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, zigzag tail, yellow fur, red cheeks, blue fur --sref [LINK_STILE]
```

Stadio 2 — Ampero

```text
young lightning ring-tailed lemur monster, walking on all fours, light grey and white fur standing up with static, a white face with black patches around its eyes, a long tail with five thick rings raised high, the two rings near the tail tip bright yellow with a big yellow spark attached, young, medium-sized head, big round open amber eyes with a white highlight, alert, longer and stronger body, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, zigzag tail, yellow fur, red cheeks, blue fur, dark fur --sref [LINK_STILE]
```

Stadio 3 — Lampuro

```text
adult lightning ring-tailed lemur monster, sitting upright with arms spread wide and chest out, light grey and white fur, a white face with black patches around its eyes, a long tail standing straight up like an antenna with five bright yellow rings, a round ball of yellow sparks attached to the tail tip, fully evolved, large powerful body, small head, fierce but clearly open amber eyes with a white highlight, proud stance, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, zigzag tail, yellow fur, red cheeks, black face, front view --sref [LINK_STILE]
```

#### 7. Tartaruga alligatore cyborg (Metallo)

Stadio 1 — Ferruga

```text
baby metal alligator snapping turtle monster, small round medium grey turtle with a spiky ridged shell, hooked beak, only one shiny light silver bolt on its shell, mouth open with a small grey worm-shaped lure on its tongue, sitting, cute baby proportions, oversized head, huge round open natural eyes with a white highlight, chubby rounded body, short stubby legs, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, cannons, horn, robot eye, rivets, black body, red, blue, yellow, pink --sref [LINK_STILE]
```

Stadio 2 — Elmuga

```text
young cyborg alligator snapping turtle monster, long low body, medium grey skin, its head is inside a light silver steel helmet with one big round mechanical eye shining white, the shell ridges are now tall light silver steel fins, a long segmented steel tail, walking on all fours, young, alert, longer and stronger body, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, cannons, horn, black body, red, blue, yellow, pink --sref [LINK_STILE]
```

Stadio 3 — Fortezzuga

```text
adult cyborg alligator snapping turtle monster, a massive riveted light silver steel dome shell with three rows of huge spikes, a giant steel trap jaw wide open with a dark grey mouth, a small metal lure lamp hanging on a cable, thick steel pistons on its legs, two big round white mechanical eyes, standing on all fours, fully evolved, large powerful body, proud stance, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, cannons, horn, black body, red mouth, yellow claws, teal, blue, pink --sref [LINK_STILE]
```

#### 8. Tasso degli occhi (Corruzione)

Qui `closed eyes` non è fra le esclusioni dello stadio 1: il terzo occhio chiuso è il disegno. Gli occhi veri sono aperti.

Stadio 1 — Demonasso

```text
baby corruption badger monster, small chubby round badger cub, medium grey fur, a face with hot pink and dark grey stripes, a small closed third eye on its pink forehead stripe, short legs, cute but slightly unsettling, cute baby proportions, oversized head, two huge round open eyes with a light iris and a white highlight, chubby rounded body, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, black fur, red, orange, blue, white stripes --sref [LINK_STILE]
```

Stadio 2 — Tessonasso

```text
young corruption badger monster, stocky medium grey badger on all fours, hot pink stripes on its face, the third eye on its forehead wide open with a hot pink iris, two more small hot pink eyes on the face stripes, big digging claws, cute but unsettling, young, medium-sized head, big round open eyes with a white highlight, alert, longer and stronger body, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, black fur, red, orange, blue, white stripes, eyes on back --sref [LINK_STILE]
```

Stadio 3 — Rampasso

```text
adult corruption badger monster, big heavy badger standing upright on its hind legs, a huge monstrous mouth wide open with sharp teeth, a hot pink and dark grey striped face, a third hot pink eye open on its forehead and two more on the face stripes, huge front digging claws raised, grizzled medium grey fur, fully evolved, large powerful body, small head, fierce but clearly open eyes with a white highlight, proud stance, pixel art monster sprite, modern GBA-era creature design, clean bold shapes, thick even near-black outline around the whole creature, flat saturated colors, simple 3-tone cel shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --stylize 50 --no text, scenery, ground, multiple creatures, shadow, halo, blur, gradient, purple, lilac, sleeping, closed eyes, black fur, red, orange, blue, white stripes, eyes on back, four legs --sref [LINK_STILE]
```

**Cosa guardare nei risultati**, oltre a quello scritto per ogni linea in `LINEE_EVOLUTIVE.md`: la lista di R1-R10. Le domande più veloci: il contorno gira attorno a tutto? Gli occhi sono aperti e si vedono? C'è viola, lilla o il colore di un altro elemento? È troppo scuro? Guarda a sinistra di tre quarti?

---

## 4. Prova di coerenza: come verifichiamo il gate

Il gate lo giudica Davide guardando. Gli preparo cinque cose da guardare, più una lista di controllo. I fogli li fa uno script Python nuovo (per esempio `tools/style_sheet.py`, accanto a `sprite_pipeline.py`), che scrivo dopo l'ok a questa bozza.

### I fogli

1. **Foglio della linea, a grandezza di gioco** (c'è già: `art/sprites/_linee.png`): 8 righe, i tre stadi di ogni linea alla grandezza che hanno a schermo (90, 128, 180 px) su fondo scuro. Si guarda: i tre stadi sembrano la stessa creatura, cresciuta? Il contorno sembra uguale?
2. **Foglio per stadio** (nuovo): 3 righe (stadio 1, 2, 3), 8 colonne. È il foglio del gate: gli 8 mostri dello stesso stadio, uno accanto all'altro, sembrano disegnati dalla stessa persona lo stesso giorno?
3. **Foglio delle sagome** (nuovo): i 24 riempiti di viola, con gli occhi rossi nei punti di `eyes.tres`, come li vede il giocatore nell'orda. Si guarda: si riconosce ogni linea e ogni stadio dalla sola sagoma? Gli occhi sono al posto giusto e si vedono?
4. **Foglio in grigio** (nuovo): i 24 senza colore. Si guarda: hanno tutti più o meno la stessa luminosità? Nessuno è una macchia nera?
5. **In mezzo all'orda, nel gioco:**
   - `scenes/tests/test_corruption.tscn`: in alto la vetrina (ogni linea passata nello shader accanto allo sprite vero), in basso una folla che cammina verso i 3 mostri della squadra con la camera del gioco. Con `-- --zoom --stage=1,2,3` l'ingrandimento dei tre stadi.
   - Una partita vera (`scenes/main.tscn`) con tre squadre diverse, che insieme coprano tutte e 8 le linee, fotografata a metà run con l'orda piena e in Focus; e gli stadi 2 e 3 dopo le evoluzioni.

### Le misure automatiche

Lo stesso script può controllare le soglie segnate *(misura)* in R1-R10 e scrivere un elenco "cosa non va" per ogni disegno, come ho fatto a mano per la sezione 2: bordo scuro almeno al 90%; al massimo un terzo quasi nero; niente viola, lilla o rosa (tranne il tasso) sopra l'1%; niente grandi macchie del colore di un altro elemento; larghezza/altezza fra 0,75 e 1,6; occhi segnati in `eyes.tres` almeno grandi quanto la tabella di R4. Le misure aiutano, ma decide l'occhio di Davide.

### La lista di controllo, per ogni disegno

| # | Domanda | Regola |
| --- | --- | --- |
| 1 | Il contorno è quasi nero e gira attorno a tutto, effetti compresi? | R1 |
| 2 | La luce viene dall'alto a sinistra, con ombre a tre toni e niente bagliori? | R2 |
| 3 | Il colore dell'elemento si vede subito? Niente viola, lilla, rosa (fuori dal tasso), colori di altri elementi? | R3 |
| 4 | Non è troppo scuro (al massimo un terzo quasi nero)? | R3 |
| 5 | Le proporzioni sono quelle del suo stadio (testa, occhi, forme)? | R4 |
| 6 | È di tre quarti, verso sinistra, intero, né troppo largo né troppo alto? | R5 |
| 7 | Lo script l'ha ritagliato bene, senza pezzi persi o sfondo rimasto? | R6 |
| 8 | Ha la stessa grana degli altri, senza rumore né dettagli minuscoli? | R7 |
| 9 | Gli occhi sono aperti, chiari, grandi abbastanza? | R8 |
| 10 | La sagoma viola si riconosce, con gli occhi rossi al posto giusto? | R9 |

### La prova dell'intruso

Si mostra il foglio per stadio (o tutti e 24 mescolati) a qualcuno che non ha seguito il lavoro, e gli si chiede: "Uno di questi è stato disegnato da un'altra persona: quale?" Se non sa indicarne uno, o ne indica uno a caso, il gate è passato. Se ne indicano sempre lo stesso, quello va rifatto.

---

## 5. Domande aperte per Davide

1. **Che grana?** La proposta è quella **pulita a grandi campiture** degli stadi 1 di oggi (furetto, lumaca, colibrì, lemure), che a 128 px si legge meglio. L'alternativa è la pixel art fitta degli stadi 2 e 3. Quale ti piace di più?
2. **Il riferimento di stile (`--sref`):** il link del furetto evoluto non è mai stato annotato, e quell'immagine ha contorno sottile rosso, fiamme senza contorno e ombra a terra. Propongo di sceglierne uno nuovo dal giro di prova (metodo, passo 1). Va bene, o hai il link e preferisci tenerlo?
3. **Occhi aperti per tutti?** La talpa agli stadi 1 e 2 ha gli occhi chiusi per una scelta del 2026-12-01 (pensata per i 64 px, che non ci sono più), il furetto 3 li ha a fessura. Per gli occhi rossi dei nemici servono aperti. Li apriamo?
4. **Rifare tutti e 24 o solo quelli che rompono le regole?** La proposta è rifarli tutti, per stadio, con lo stesso `--sref`: è il modo più sicuro di avere "la stessa mano". Gli sprite di oggi restano come riferimento della forma.
5. **I colori:** i ritocchi di colore annullati il 2026-12-02 erano "da valutare più avanti". Con questa bozza si decidono: tartaruga e tasso più chiari, niente viola, lilla e rosa fuori posto, niente colori di altri elementi, niente occhi rossi sugli alleati (R3). Ti va bene?
