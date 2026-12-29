# Il Coro, boss in 3D: progetto

**Ripreso il 2026-12-28** ("Parti dal Coro", Davide), dopo essere stato messo da parte il 27. Si è ricominciato dal corpo, C1, perché quello del 27 non reggeva da vicino: è rifatto (sezioni "Il corpo rifatto" e "Le braccia"), approvato lo stesso giorno ("Corpo ok, fai C2"). C2 è fatto; giudizio: "Tutto molto bello", con braccia e volto grande da rifare. Rifatti lo stesso giorno (sezione "Braccia e volti"), aspettano il suo giudizio; C3 non parte prima.

**Stato: approvato da Davide il 2026-12-27** ("Approvo, fai il corpo"). Prima aveva scelto l'ordine ("Prima il Coro", 2026-12-27). Aspetto e idee vengono da `docs/PROGETTO_GIOSTRA_E_CORO.md` e dal filmato `docs/bozze/giostra_e_coro/coro.mp4`, che ha visto. Il resto lo ha proposto Claude e lui l'ha approvato col documento.

## Perché
Davide vuole boss inquietanti senza che siano solo sangue. Di questo l'hanno convinto due cose: **le tante facce che fissano** e **la metà vita**. Se durante i lavori bisogna tagliare, quelle due non si toccano.

## Cosa deve riuscire
- Capisci chi sta per essere colpito **guardando dove guardano le maschere**, prima ancora di leggere la schermata.
- A metà vita il volto grande si riconosce subito, da ogni inquadratura del duello.
- Gli attacchi li fa il corpo. Niente disegni in pixel sopra i colpi da vicino, come hai deciso per L'ultimo domatore.
- Niente si attraversa: maschere, stoffa e mostri.

## Cosa non si fa
- Nessun numero nuovo: vita, danni, tempi e regola sono quelli di oggi della Sfinge.
- Niente sangue. Niente voci con parole.
- La Giostra non si comincia: viene dopo, con un progetto suo.

## Quando si incontra
Prende **il posto della Sfinge** (Terra e Aria, regola dell'enigma). Quindi nella brughiera esce quando il sorteggio dà la Sfinge; negli altri tre casi c'è L'ultimo domatore. L'arena non cambia.

**Il mistero nelle roccaforti.** Finché il boss era uno solo, la sagoma nera non svelava niente. Con due, la sagoma dice subito chi è. Proposta: fino alla seconda roccaforte si vede **una macchia nera uguale per tutti** con "???", poi il suo ritratto.

## I momenti

| Momento | Cosa si vede |
|---|---|
| Aspetta | Ondeggia piano. Le maschere scivolano sulla stoffa per restare dalla tua parte. |
| Sceglie il bersaglio | Si voltano tutte insieme verso di lui. **Una arriva dopo.** |
| Allarme | Il collo si allunga verso il bersaglio e resta sospeso, con le facce a un passo. |
| Mostra il colpo che farà | Dalle bocche e dal collo: abbassato, gonfio, di schiena, o con gli occhi che si accendono. |
| Colpito | Le maschere dalla parte del colpo sbattono e si girano di lato, poi tornano. |
| A terra | Cadono tutte nello stesso istante. La stoffa resta su un momento, vuota, poi si affloscia. |
| Si rialza | Si rimettono in fila di schiena, e si voltano. |
| Metà vita | La stoffa cade, ne escono altre, si schierano di schiena e si voltano: **il volto**. Resta fino alla fine. |
| Vinto | Smettono di guardarti una alla volta. Resta quella in ritardo. Si volta, e cadono tutte. |
| Nella tana | Lo stesso corpo, più grande. **Visto dall'alto, le facce sono girate in su: guardano te.** Pianta a terra "la testa". |

## I colpi

Numeri, elementi e ritmo sono quelli di oggi.

| Colpo | Prima era | Prende | Come lo fa |
|---|---|---|---|
| **Abbraccio** (terra, 12) | Artigliata | uno solo, danno pieno | Il collo gli passa dietro, le facce gli stanno attorno, poi stringe |
| **Canone** (aria, 4,5 x 3) | Raffica di sabbia | uno solo | Tre gruppi aprono la bocca uno dopo l'altro. Il colpo vola dal gruppo che canta |
| **Voltata** (aria, 12) | Manrovescio | **tutti**, col danno diviso | Si girano di schiena, risucchiano l'aria, si rigirano: la ventata |
| **Sguardo** (terra, 12) | Sguardo di pietra | uno solo | Silenzio. Gli occhi si accendono uno alla volta, poi tutti insieme |
| **La tua voce** (speciale, metà vita del domatore) | Tempesta del deserto | il domatore | Tutte le bocche aperte, nessun suono. Poi parla solo quella in ritardo |

- La Voltata prende tutti come le spazzate de L'ultimo domatore: stessa divisione del danno, già misurata. Oggi anche l'Artigliata è una spazzata; l'Abbraccio invece va su uno solo, perché abbraccia uno. **L'equilibrio con 2, 3 e 4 mostri va rimisurato** per questo.
- Dopo metà vita gli stessi colpi li fa il volto: la bocca grande canta il Canone aprendosi di più a ogni voce, e l'Abbraccio diventa un morso.
- **L'enigma:** una sola maschera ha il colore dell'elemento con cui cominciare il giro. Il foglietto che lo scrive resta.
- **Gli occhi del boss** per schermata e telecamera sono due: quelli della maschera in cima al collo, poi i due occhi grandi del volto.

## Come si costruisce (approcci)
1. **Un corpo di stoffa con le ossa, e le maschere tutte in un disegno solo. Proposto.** Ogni maschera è la stessa forma ripetuta, con posto, bocca, occhi e colore suoi. Muoverne cento costa quasi come muoverne una, e ognuna può guardare dove vuole: è quello che serve al volto.
2. *Ogni maschera attaccata a un osso del modello*, come le mani de L'ultimo domatore. Riusa il codice com'è, ma sono più di cento ossa, e le maschere non potrebbero scivolare sulla stoffa né cambiare posto a metà vita.
3. *Il volto grande come modello a parte*, scambiato a metà vita. Più facile, ma si vedrebbe lo scambio, e il volto non cambierebbe espressione voltando le maschere: si perderebbe la parte più forte.

## Com'è fatto
- **Forno** `tools/choir_model.py`, con gli attrezzi di `model_core.py` (non si cambiano): scrive in `art/choir/` stoffa, maschera e tessuti.
- **`ChoirModel`** (`scripts/systems/choir_model.gd`): il corpo. Va col tempo di chi lo usa, mai con quello del motore. Numeri in un file di dati.
- **Nel duello** è un `DuelBoss` suo, accanto a quello de L'ultimo domatore. Oggi la scelta del corpo è fra "sprite" e "L'ultimo domatore": diventa una cosa che dice il file del corpo (`BossBodyData`), senza un `if` sul nome. Lo stesso nella tana.
- **Peso.** Le maschere si rifanno molto più semplici: circa 80 triangoli invece di 320. In tutto circa **4.500 triangoli** nella prima metà e **10.000** col volto. Il tetto usato finora è 5.000: il volto lo supera, e serve il tuo ok dopo aver visto gli fps sul tuo PC. Se pesa, si tolgono maschere dal volto.

## Il corpo rifatto (2026-12-28)
Le prime maschere erano una forma sola, liscia e bianca: da vicino sembravano uova, e alcune galleggiavano. Cosa è cambiato, tutto proposta di Claude:
- **Sei calchi dello stesso volto umano**, con sei espressioni: calmo, piange, canta, ride, vecchio, rotto. Occhi e bocca sono buchi veri, col rosso in fondo; la bocca si apre muovendo labbra e mandibola.
- ~~Ognuna ha un cappuccio che nasce dalla stoffa del corpo.~~ Tolto lo stesso giorno: a Davide non piaceva. Al suo posto ci sono le braccia (sotto).
- **Il volto di metà vita è la loro stessa faccia, enorme.** Le maschere stanno sul rilievo di fronte, naso e zigomi, in luce o in ombra, dentro un cappuccio unico. Cambia espressione voltandone alcune e **spostandone** altre: gli angoli della bocca salgono, la mandibola scende.
- **Peso (con le braccia: 31 maschere e circa 18.700 triangoli col corpo, 161 e 15.000 col volto):** molto più di prima, sopra il tetto di 5.000 che ci eravamo dati. I conti a fotogramma restano sotto 2 millesimi di secondo qui; gli fps vanno visti sul PC di Davide. Se pesa, le maschere lontane possono usare la forma povera del volto (80 triangoli invece di 556, senza mano).

**Giudizio di Davide, 2026-12-28:** le facce "sono molto belle"; il tessuto che esce fuori dalle maschere non gli piace, e il corpo ancora non lo convince. Tre bozze da scegliere (`docs/bozze/coro/tre_corpi.jpg`): A il serpente più grosso, con le facce come teste avvolte; B le braccia che reggono ogni faccia da dentro la stoffa (consigliata da Claude); C una figura in piedi coperta di facce. **Ha scelto: "Le braccia, ma col corpo grosso del serpente".**

## Le braccia (2026-12-28)
- **Ogni faccia è retta da una mano** pallida, dalle unghie scure: quattro dita e il pollice girano sul bordo e poggiano sulla pelle. Il braccio, col suo gomito, esce da uno strappo della stoffa. Di chi siano quelle braccia non si vede mai. Due facce hanno la mano a destra, tre a sinistra, il vecchio da sopra la fronte (proposta di Claude, come tutto quello che segue).
- **Il corpo è quello della bozza A:** più grosso, con le pieghe modellate che si avvitano e i teli cuciti.
- **I gomiti si spostano da soli** per non passare in mezzo a un'altra faccia, piano, mentre le maschere girano per guardarti.
- **Dietro le maschere sono cave e nere.**
- **Nel volto grande le braccia non ci sono:** lì c'è il cappuccio unico, che non è cambiato.

## Rischi
- **La telecamera vicina.** Il volto è largo: potrebbe finire dietro al menu, o coprire un mostro. Si controlla con 2, 3 e 4 mostri.
- **Si perde la paura se è troppo veloce.** Nel filmato la metà vita dura 5 secondi; nel duello va tenuta corta. Se serve, si taglia il volo, non la voltata.

## Passi
Uno alla volta. Dopo ognuno guardi e decidi tu.

- **C1, il corpo.** Stoffa e maschere leggere, il volto fermo, vetrina dove girargli attorno, con le facce che ti seguono. *Rifatto il 2026-12-28 con le braccia e approvato.* Il gioco non cambia. **Può partire subito:** sono solo file nuovi, non si incrocia con l'altra chat.
- **C2, si muove.** Tutti i momenti e i colpi nella vetrina, con un video. *Fatto il 2026-12-28 e approvato ("Movimenti ok, fai C3").*
- **C3, nel duello.** Attesa, colpito, a terra, metà vita, fine, ritratto. *Fatto il 2026-12-28 nel duello di prova, da giudicare (sotto, "Nel duello").*
- **C4, attacca.** I colpi veri, l'allarme, lo speciale, l'enigma. Equilibrio rimisurato.
- **C5, nella tana**, e la macchia nera uguale per tutti nelle roccaforti.
- **C6, i suoni e la prova generale.** Partite automatiche intere col Coro.

## I movimenti (C2, 2026-12-28)

Tutti i momenti e i cinque colpi del progetto, col corpo e col volto. Quello che ho aggiunto o cambiato, da far giudicare a Davide:

- **Si srotola.** La stoffa è lunga sempre uguale: per arrivare lontano il collo tira via le spire, come un serpente.
- **Le mani restano.** Quando le facce cadono le mani restano fuori dalla stoffa e per un momento le cercano a vuoto; poi la stoffa si svuota e rientrano. Nel progetto cadevano solo le facce.
- **La cima è uno strappo aperto**, come una manica vuota, non più una punta chiusa: senza facce la punta sembrava un dito.
- **Nell'Abbraccio** qualche faccia resta all'esterno e guarda il resto della squadra mentre le altre stringono.
- **Il morso** del volto: il cappuccio si allunga come un telo teso e copre il bersaglio.
- I tempi dei colpi sono quelli dei movimenti; nel duello (C3) si stirano sui tempi della Sfinge.
- Non ci sono ancora onde, suoni ed effetti dei colpi da lontano (C4), né la tana (C5).

## Braccia e volti (C2, dopo il giudizio, 2026-12-28)

- **Le braccia** non spariscono più ("o facciamo che cadono come fossero braccia di legno tipo da burattino o che si ritraggono nella stoffa"). A terra e alla fine cadono: penzolano, si staccano, sbattono e restano sparse. A metà vita scivolano nella stoffa. Rialzandosi tornano su prima delle facce.
- **Il volto grande** ("non smorfia, ho detto grottesco", "devono mettere tensione, dare fastidio"). Dopo due giri di bozze (`docs/bozze/coro/volti_inquietanti.jpg`, `volti_secondo_giro.jpg`) Davide ne ha scelti quattro: **Fisso**; **Aperto** (1B, Fisso che si apre); **Sganciato** (1A); **Senza occhi** (6C).
- **Quando si vedono** (proposta di Claude, nei dati delle pose): a riposo è Fisso, e ogni tanto resta senza occhi. A metà vita nasce senza occhi, poi gli si accendono, poi si apre. Aperto nel morso, nel Canone e nella Voltata; Sganciato nella Voce, quando è colpito e alla fine; nello Sguardo è senza occhi finché non colpisce.
- **Il tema**, detto da Davide lo stesso giorno, è in `docs/TEMI_BOSS.md`. Idea di Claude da proporgli con C3, non decisa: il giudizio cade su chi ha più identità, cioè sul mostro che si è fatto più notare.

## Nel duello (C3, 2026-12-28)

Tasto B, poi Tab fino a "Il Coro". Numeri, attacchi e regola dell'enigma sono quelli della Sfinge, in prestito.

- **Il volto è a misura intera.** Avevo provato a rimpicciolirlo perché usciva dallo schermo; Davide: "non cambiare per forza la dimensione, si può adattare la telecamera". Adesso la telecamera si alza e si allarga quando c'è lui, e non finisce sotto la sua barra.
- **Metà vita:** rifatta lo stesso giorno (sotto). Dura circa 6 secondi, con un viaggio della camera suo.
- **Allarme:** il corpo si sposta poco, è il collo che si allunga fin sopra al mostro puntato.
- **Il ritratto** viene dal modello, non è un disegno.
- **Restano a C4:** onde ed effetti dei colpi da lontano, l'enigma detto dalle facce, lo speciale, l'equilibrio.
- **Idea di Claude, non decisa (in C4 non è stata usata, perché cambia una regola):** il giudizio cade sul mostro che ha fatto più danno, cioè su chi si è fatto più notare.

## Braccia e metà vita rifatte (2026-12-28, dopo il giudizio su C3)

Davide: "Il passaggio da una fase all'altra non è ancora animato bene e anche i modelli delle braccia sono troppo abbozzati". Le scelte qui sotto sono di Claude, da giudicare.

- **Cosa non andava nel passaggio:** le facce volavano mostrando il dietro nero, per due secondi c'era solo un ovale nero fermo, il cappuccio compariva dal nulla, e a ogni cambio di espressione mezza faccia diventava nera.
- **La storia nuova:** si bloccano e ti fissano tutte; le mani tirano le facce dentro la stoffa, dalla coda in su, e quello che ha ingoiato sale lungo il collo; in cima si apre una fessura e le mani, da dentro, spalancano il cappuccio mentre il corpo ci finisce dentro; dal buio affiorano le facce, agitate, ognuna per conto suo; di scatto ti guardano tutte insieme; si aprono gli occhi; si carica e urla. È il tema: i mille pensieri che diventano una voce sola che giudica.
- **Cosa non andava nelle braccia:** dita a salsicciotto senza nocche né unghie, braccia a tubo, polso staccato come in un manichino, il polsino un cono rigido.
- **Le braccia nuove** sono scolpite e poi ridotte a pochi piani (904 triangoli l'una, mano compresa): falangi, nocche, unghie sporche, tendini, l'osso del polso, l'ulna, il gomito a punta, vene e lividi disegnati, la stoffa strappata attorno. L'avambraccio si torce come quello vero. La presa è sotto l'occhio: gli sguardi restano liberi.
- **Tolto:** il pollice sulla guancia opposta. Con una mano vera non ci arriva; adesso spinge da dietro.
- **Quanto pesa:** col corpo intero ora sono circa 35.000 triangoli (il tetto della prova è salito da 20.000 a 36.000); i conti a fotogramma costano 3,5-3,7 millesimi su questa macchina senza scheda grafica. Gli fps sul PC di Davide non sono misurati.

## Il volto grande rifatto (2026-12-28)

Davide: "devi rifinire la seconda fase, è troppo abbozzata la qualità", "le maschere clippano, non si vedono bene". Una prima versione con 83 maschere grandi l'ha scartata: "era meglio tante, il problema è che si clippano ai bordi e tra loro". Le scelte qui sotto sono di Claude, da giudicare; i quattro volti scelti da lui restano gli stessi disegni.

- **Cosa non andava:** 203 maschere con la forma povera, senza occhi né bocca scolpiti, più fitte di quanto erano alte. In più il naso e le guance stavano molto avanti alle orbite e alle tempie: la telecamera del duello guarda dal basso e di lato, e da lì chi stava avanti copriva chi stava dietro.
- **Adesso:** 192 maschere, le stesse scolpite del corpo. Da 24 punti di vista misurati nel duello nessuna ne copre un'altra e il cappuccio non ne taglia nessuna, anche a bocca aperta.
- **Come:** le misure sono un filo più piccole, il rilievo è più basso (la luce resta quella di prima), e ogni faccia si scosta di pochissimo seguendo chi guarda, come fanno già sul corpo.
- **Luce:** più pelle in vista; la fronte resta in ombra e i denti chiari. Gli occhi rossi di ogni faccia si vedono; quelli grandi restano i più accesi.
- **Il cappuccio** è un filo più largo e meno spigoloso.
- **Quando morde** la telecamera sta un filo più larga e più alta: prima, nel momento del morso, i suoi occhi uscivano dallo schermo (`blow_torn` di `BossBodyData`).
- **L'urlo:** gli anelli rossi non gli coprono più il volto.
- **Quanto pesa:** circa 38.000 triangoli in tutto (prima circa 18.000), un solo disegno per espressione. Fps sul PC di Davide non misurati.

Giudizio di Davide: "Volto ok, fai C4".

## Gli attacchi (C4, 2026-12-28)

Quello che si vede lo ha approvato Davide nella tabella dei colpi; come è fatto sono scelte di Claude, da giudicare.

- **Cosa non andava:** Canone, Sguardo e speciale usavano la palla di luce di tutti i boss e un disegno in prestito (un tornado, delle stelle).
- **Canone:** ogni gruppo, quando apre la bocca, lascia andare l'eco delle proprie facce: urlano, con la pelle che resta indietro, e ti passano attraverso. Sono 4, poi 5, poi 6. Il volto grande le sputa dalla bocca: 4, 6, 8.
- **Sguardo:** un filo rosso per ogni faccia, uno alla volta, finché ti hanno tutte addosso; poi si accendono insieme e chi è guardato diventa pietra per un attimo e si crepa.
- **Voltata:** l'aria viene risucchiata nelle maschere cave, poi si rigirano e la buttano fuori addosso a tutta la squadra.
- **La tua voce:** il turno prima restano tutte a bocca aperta senza un suono. Poi tacciono, e ne parte una sola, quella in ritardo, che cresce fino a essere più alta del domatore.
- **L'enigma:** una faccia sola ha il colore dell'elemento, e muove le labbra. Il foglietto che lo scrive resta.
- **Il colpo fermato o deviato** si vede: le facce si disfano contro chi le ferma, o passano di fianco.
- **La camera** dei colpi si alza e si allarga perché le teste in cima ci stiano, ma solo quanto può senza correre e senza spingere in fondo chi prende il colpo (`blow_ample`): sul mostro più vicino al bordo una testa può ancora toccare la banda nera.
- **Suoni:** quelli degli altri boss fino a C6; poi i suoi ("Le voci", in fondo).
- **Corretto strada facendo:** passando dall'agguato al colpo la testa faceva uno scatto (fino a 1,6 unità in un fotogramma); adesso il collo raggiunge il bersaglio strada facendo.

**Equilibrio, rimisurato** (mostri veri di livello 12, 60 duelli per casella; duelli vinti senza mai intervenire / intervenendo a caso / scegliendo bene). È duro quanto la Sfinge: nessun numero è cambiato.

| Mostri | Il Coro | La Sfinge |
| --- | --- | --- |
| 1 | 33 / 53 / 47% | 35 / 45 / 43% |
| 2 | 53 / 92 / 98% | 47 / 93 / 95% |
| 3 | 37 / 88 / 98% | 40 / 75 / 95% |
| 4 | 43 / 92 / 100% | 50 / 97 / 100% |

Come provarlo: tasto B dal titolo (Modalità), poi Tab fino a "Il Coro".

Giudizio di Davide, 2026-12-29: "Sì" (C4 va bene, si passa a C5).

## Nella tana (C5, 2026-12-29)

Regole, danni, tempi e aree sono quelli di tutti: cambia come lo fa lui. Le scelte qui sotto sono di Claude, da giudicare.

- **Le facce guardano chi gioca.** La telecamera lo vede dall'alto, quindi sono girate in su. Una ogni tanto si distrae.
- **La testata:** la testa si alza sopra il punto segnato e ci si butta. Resta lì, stesa a terra: è "la testa" la parte da colpire. Il collo intanto si dimena.
- **La spazzata:** il collo falcia da un lato all'altro.
- **La mossa della linea:** si girano tutte di spalle, risucchiano l'aria e la soffiano a terra.
- **La rabbia:** il collo indietro, poi tutte a bocca aperta. Il volto grande qui non si vede mai.
- **Quando si sposta** striscia, con un'onda lungo il corpo.
- **È enorme e può coprire il domatore:** allora il corpo gli si apre attorno a quadretti, quanto basta per vederlo (`lair_window` di `BossBodyData`; gli altri boss non ce l'hanno).
- **La macchia:** finché non si sa chi c'è nella tana, nelle roccaforti si vede una macchia nera uguale per tutti i boss (`tools/boss_unknown.py`). Prima era la sagoma di quello vero, e chi li conosce lo riconosceva. Vale anche nella partita vera.

Giudizio di Davide su combattimento e tavole, 2026-12-29: "Sì mi piace".

## Le tre scene (C5, 2026-12-29)

L'idea che le lega: nessuno ti guarda, poi ti guardano tutti. Tavole: `docs/bozze/coro/tana/ingresso.jpg`, `caduta.jpg`, `venti.jpg`. Si cambiano in `tools/choir_scene.py`.

- **Ingresso (circa 30 secondi).** Un mucchio di gente di spalle, l'orda che guarda altrove. Se ne volta una; un attimo dopo, insieme, tutte, orda compresa. Contro la luna si vede che è una cosa sola. Tre stacchi coi loro occhi. Il collo gli gira attorno a bocche aperte, senza una voce. La testa sale sopra di lui e ci si butta; il domatore si tuffa. Il nome.
- **Caduta (circa 16 secondi).** Le mani mollano tutte, le facce piovono, la stoffa si affloscia e l'urto fa volare via l'orda. Il domatore ci cammina in mezzo. Una maschera a terra: dietro gli occhi non c'è niente. Stacco: si sono rialzate, senza un rumore. La telecamera finisce negli occhi di quella che sorride, e da lì riparte il duello, dove restano tutte rivolte a chi gioca finché il boss è a terra.
- **Le 20:00 (circa 15 secondi).** La luna si spegne un attimo, un'ombra si allarga ("Qualcuno è dietro di te: esci dal cerchio!"). Poi il domatore di fronte e l'inquadratura non si muove più: a ogni battito della luna, dietro di lui c'è qualcosa in più. Nessuno; un mucchio di spalle, e una che guarda; tutte; già sopra di lui. Alza la testa solo quando lo si vede coi loro occhi.

Scelte di Claude: i tempi; che si volti anche l'orda; che alle 20:00 arrivi col buio, come Il Padrone, invece che dalla terra (cerchio, tempo e danno sono quelli di tutti). I suoni sono in prestito dalle scene che ci sono già: i suoi arrivano con C6. Il volto grande non si vede mai: resta per metà vita.

Giudizio di Davide sul video, 2026-12-29: "Nel video non vedi che si bugga? Poi mi sembra una introduzione un po' nosense, comunque lascialo così, le cut scene saranno da rifare in un secondo momento". Quindi la regia resta com'è finché non la richiede. Il difetto era agli stacchi: per un fotogramma orda, mostri e maschere restavano in posa per la telecamera di prima (22 stacchi su 29). Corretto per tutti i boss.

## Le voci (C6, 2026-12-29)

Scelte di Claude, da giudicare ascoltando: qui non si possono sentire, si sono guardate forme d'onda, frequenze e forza.

- **È la stessa voce, copiata.** Le facce sono calchi di un volto solo, quindi anche la gola è una: cambia l'altezza, mai il timbro. Dietro ogni voce c'è un rimbombo di coccio, perché escono da maschere vuote.
- **Nessuna parola.** Solo vocali, fiato, e un borbottio a bocca chiusa che sembra parlare di te e non si capisce mai.
- **Una arriva sempre dopo**, 0,85 secondi, come la faccia in ritardo. Si sente nel verso, quando si voltano, quando lo si colpisce, nel nome.
- **Il silenzio è il giudizio.** Il borbottio c'è sempre; quando ti fissano, quando preparano l'attacco speciale, quando cadono, tace di colpo.
- **Gli attacchi.** L'Abbraccio: la stoffa, il colpo, le mani una sull'altra sempre più strette, un sospiro. Il Canone: tre entrate della stessa nota, più in alto ogni volta, una per colpo. La Voltata: prendono fiato di spalle, poi il fiato esce fischiando. Lo Sguardo: un filo di voce per ogni faccia che si accende, silenzio, e qualcosa si crepa. La tua voce: una sola, vicina, che cresce finché è più forte di te. L'enigma: una faccia sussurra finché non si risponde.
- **Metà vita.** Inghiotte le sue facce, la stoffa si strappa, un colpo secco (ti guardano tutte), l'urlo. Da lì ogni voce è più grave.
- **La fine.** Un accordo in cui a ogni respiro manca una voce. Resta quella in ritardo, da sola; poi cadono le maschere.
- **Nella tana:** striscia (stoffa bagnata e mani), la testata, il collo che falcia, il fiato, il verso a metà barra. Nelle tre scene suonano i suoi movimenti; vento, cuore e luna restano quelli di tutti.

Giudizio di Davide, 2026-12-29: "Sì fai pure" (voci approvate, e nella brughiera al posto della Sfinge).

## Nella brughiera (2026-12-29)

Il Coro sta nel sorteggio al posto della Sfinge, con gli stessi elementi, numeri e regola; l'elenco vale anche per la notte nel Bosco, dove è stato guardato (soglia, ingresso, battaglia, 20:00). Misurato scegliendo bene gli interventi, livello 12, 240 duelli per riga: vinti 87%, 96% e 100% con 2, 3 e 4 mostri; la Sfinge 88%, 87% e 97%. Con tre mostri è un po' più facile di lei e vicino al Padrone (93% su 60): numeri lasciati così.

Trovato provandolo lì: nelle carte del level-up la telecamera scende accanto alla squadra e lui, che è largo, copriva chi riceve la carta in 6 viste su 24 stando attaccati. Ora il regista delle carte sa dov'è il boss, e il corpo del Coro si apre a quadretti davanti a chi si guarda.
