# Le mappe in 3D — progetto

> **Avviso (2026-12-22, scritto da Claude): non costruire i passi M1-M7 come sono scritti qui.**
>
> - **M0, la vetrina, è fatto** e aspetta il giudizio di Davide.
> - Lo stesso giorno, in un'altra sessione, sono entrate nel gioco la **telecamera libera** (gira tutto attorno al domatore) e le **colline** (`PIANO_RILIEVO.md`). Le sezioni 3, 5 e 8 descrivono il gioco com'era prima: per esempio "l'altezza non esiste da nessuna parte" non è più vero, `shaders/terrain.gdshaderinc` esiste già ed è fatto in un altro modo, e il bordo sud che scende "per non coprire" valeva per una camera che guardava sempre a nord.
> - **I passi M1-M7 sono sospesi** finché Davide non decide come stanno insieme canyon, colline e telecamera libera. La questione è nel diario (`DIARIO.md`), voce "Mappe e colline: due lavori che si incontrano".

*Approvato da Davide il 2026-12-22. Si costruisce nei passi M0-M7.*

In questo documento ogni scelta è segnata così:

- **[Davide]** = deciso da Davide (in chat il 2026-12-22, oppure prima: in quel caso c'è la data).
- **[Proposta]** = proposta di Claude, da correggere se non va.

Tutti i numeri sono valori di partenza e stanno nei file di dati, mai negli script.

## 1. Cosa vogliamo e perché

Oggi si gioca su un pavimento piatto e vuoto di 200×200 unità, con una griglia segnaposto. Davide vuole che il campo diventi **un luogo vero in 3D**, con altezze e dislivelli, coerente con il suo ambiente naturale, e fatto con cura: *"non voglio lavori raffazzonati, voglio la perfezione"* **[Davide]**.

Il perché, per come l'ho capito **[Proposta]**: il gioco ha già mostri, effetti, suoni e interfaccia con un loro carattere; il pavimento a griglia è l'ultima cosa che lo fa sembrare un prototipo. E un luogo con una forma dà un motivo per muoversi in un modo invece che in un altro.

Scelte già prese da Davide il 2026-12-22:

- **I dislivelli contano poco**: pendii dolci che si salgono liberamente, più pochi ostacoli veri che nessuno attraversa. Non "solo da vedere", e non piani a più livelli con rampe e strettoie.
- **Un bioma solo per primo, finito del tutto**: il **canyon**. Gli altri solo dopo che questo convince.
- **Si parte adesso**, anche se la fase 3 è aperta (vedi i vincoli).
- **Nemici e regole della partita restano quelli di oggi.**

Scelte di prima che valgono qui:

- Ambienti naturali: palude, foresta, lago, canyon, altopiano ventoso, vulcano, brughiera col temporale, cratere di meteorite **[Davide, 2026-12-19, `docs/IDEE_MONDO.md`]**.
- Forma "senza esagerare": mappe per lo più aperte, con qualche elemento naturale che cambia il gioco; le poche strettoie premiano le tecniche a linea e a cono **[Davide, 2026-12-19]**.
- Sfondi cupi e semplici, che non competono con le creature; va bene che l'orda viola si confonda con lo sfondo, la squadra deve vedersi sempre **[Davide, 2026-12-01, `docs/AMBIENTAZIONE.md`]**.
- Atmosfera HD-2D alla Octopath Traveler **[Davide, 2026-12-03]**.

## 2. Obiettivi, cose che non facciamo, cose da evitare

**Obiettivi**

- Una mappa, il canyon, in cui si gioca una partita intera fino a 10:00 e al duello.
- Il terreno ha un'altezza vera: domatore, mostri, orda, ombre, effetti, proiettili, segni e scritte **stanno appoggiati al terreno** dovunque siano, senza galleggiare e senza sprofondare.
- Pochi ostacoli naturali che **nessuno attraversa a piedi**, e un **bordo naturale** al posto del muro invisibile di oggi.
- L'orda **gira attorno** agli ostacoli e non resta mai incastrata.
- Aggiungere il secondo bioma dovrà voler dire **una ricetta nuova e file di dati nuovi**, senza riscrivere i sistemi del gioco.

**Non facciamo (in questa versione)**

- Gli altri sette biomi.
- Zone di controllo, campagna, rifugio (`docs/IDEE_MONDO.md`): restano idee per dopo.
- Nemici o elementi diversi secondo il bioma: l'orda è quella di oggi.
- Mappe generate a caso a ogni partita: la mappa è **disegnata e sempre uguale**, perché solo così si può controllarla punto per punto **[Proposta]**.
- Pendii che cambiano la velocità, cadute, danni dal terreno, acqua che rallenta.
- Lo sfondo della schermata del duello col boss: resta com'è.
- Piani sovrapposti (ponti da passarci sotto, grotte): il terreno ha una sola altezza per punto.

**Da evitare (lo farebbero fallire anche se funziona)**

- **Qualcosa che nasconde il gioco.** Un mostro, il domatore o un nemico coperti da una roccia o da un albero senza che si capisca dove sono.
- **Qualcosa che galleggia o sprofonda.** Un'ombra staccata dai piedi, un effetto tagliato dal terreno, un proiettile che entra in una collina.
- **Nemici incastrati** dietro un ostacolo, o un'orda che arriva tutta in fila da un punto solo e toglie la pressione.
- **Uno sfondo che ruba la scena**: troppo chiaro, troppo colorato o troppo pieno di dettagli sotto i mostri e sotto gli effetti.
- **Rompere quello che c'è**: le circa 100 scene di prova e le partite automatiche devono continuare a passare.
- **Calo dei fotogrammi**: 300 nemici a schermo a 60 fps sul PC di Davide, come nel gate della fase 0.

## 3. Vincoli

- Le regole di `CLAUDE.md`: dati nei file `.tres`; il tempo del gioco non è il tempo del motore (acqua, polvere e vento della mappa **rallentano in Focus** come tutto il resto); l'orda non è fatta di nodi; sprite come quad rivolti alla camera, mai billboard; un sistema per file; scena di prova prima di collegare al gioco.
- `docs/DESIGN.md` oggi mette "più mappe o biomi" fra le cose **fuori dal prototipo** e dice "una run dura 10 minuti in un'unica arena". `CLAUDE.md` dice di non costruire cose di dopo la fase 3 finché è aperta. Davide ha deciso di partire adesso **[Davide]**: approvato questo progetto, la prima cosa da fare è scriverlo nel design e in `CLAUDE.md` come eccezione.
- **Tutta la logica del gioco oggi è piatta**: posizioni, distanze, aree dei colpi, gittate sono conti in due dimensioni. L'altezza non esiste da nessuna parte: viene scritta come zero, o come una piccola costante, in circa 70 punti del codice.
- I mostri della squadra hanno 12 modi di muoversi (stare accanto, girare in tondo, pattugliare il bordo dello schermo, andare verso l'orda, restare fermi in un punto...), ma la loro posizione è sempre calcolata **rispetto al domatore** e niente li ferma: oggi non esiste né un bordo né un ostacolo per loro. L'orda cammina **in linea retta** verso il domatore, e chi resta indietro non viene mai riportato vicino.
- Claude non può vedere il gioco su uno schermo vero né misurarne i fotogrammi: guarda immagini e video fatti su uno schermo virtuale. Il giudizio sull'aspetto e la misura dei 60 fps sono di Davide.

## 4. Le strade considerate

Davide parla di cosa vuole ottenere e lascia a Claude il come: queste scelte sono quindi **[Proposta]**. Sono due questioni.

### 4a. Come si fa una mappa

1. **Il "forno delle mappe": la mappa scritta come ricetta.** Come per effetti, suoni e musica: uno script (`tools/map_bake.py`) con una ricetta per mappa, che descrive a mano dove sta ogni cosa (qui la parete, qui il torrente, qui il guado) e scrive altezze, ostacoli, colori e oggetti. Vantaggi: ogni dettaglio è ripetibile e correggibile; Claude può sfornare, guardare e ritoccare quante volte serve; è lo stesso metodo del resto del progetto. Costo: la bellezza dipende da quanto è buona la ricetta, e le cose che vanno disegnate (piante, ossa) non le sa fare il codice.
2. **Un programma di scultura dentro Godot** (il plugin Terrain3D), con Davide che modella e dipinge a mano. Vantaggi: è lo strumento pensato per questo. Costi: il lavoro lo farebbe Davide; Claude non può né usare né vedere l'editor; è un programma in più da tenere allineato alla versione di Godot.
3. **Modelli 3D già fatti o comprati.** Veloce, ma lo stile non sarebbe quello dei mostri, e il progetto ha già scelto di non usare materiale preso da fuori (i suoni CC0 sono stati tolti il 2026-12-04).

**Scelta: la 1, il forno delle mappe [Proposta].**

### 4b. Come fa tutto a stare appoggiato a un terreno non piatto

1. **Riscrivere ogni sistema in tre dimensioni.** Ogni posizione diventa un punto con la sua altezza. Preciso, ma tocca tutto il gioco, cambia le distanze e quindi il bilanciamento, e costa conti in più per ognuno dei 2000 nemici possibili.
2. **La logica resta piatta, l'altezza si aggiunge solo all'ultimo passo, quando si disegna.** Il gioco continua a ragionare come oggi, su una pianta vista dall'alto; una sola fonte dice "quanto è alto il terreno in questo punto" e ogni cosa disegnata viene sollevata di quel tanto. Vantaggi: nessun numero del gioco cambia; il rischio è molto più basso; per l'orda il sollevamento lo fa la scheda video, senza conti in più. Costo: funziona bene solo se il terreno su cui si cammina è **dolce**; le pareti ripide vanno bene solo dove non si cammina. È esattamente quello che Davide ha chiesto.
3. **Terreno piatto dove si gioca, rilievi solo attorno.** Scartata: è l'opzione "solo da vedere" che Davide non ha scelto.

**Scelta: la 2 [Proposta].**

## 5. Com'è la mappa del canyon

### In una frase

Il fondo di un canyon al crepuscolo: un campo largo e quasi tutto aperto, che sale e scende piano, tagliato da un torrente con un guado, con una parete di roccia bassa e qualche gruppo di massi; a nord la grande parete del canyon, a sud il terreno che scende nel vuoto.

### Vista dall'alto (schema, non in scala)

```
                    NORD  (lontano dalla camera)
  ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓   grande parete
  ▓▓▓ . . . . . . . ≈≈≈ . . . . . . . . . . . . ▓▓▓▓▓▓   del canyon
  ▓▓ . . ●● . . . ≈≈≈ . . . . . . . ●●● . . . . . ▓▓▓
  ▓ . . . . . . ≈≈≈ . . . . . . . . . . . . . . . . ▓▓
  ▓ . . . . . ≈≈ guado ≈≈ . . . . . . . . . . . . . ▓
  ▓ . . . . . . . . . ≈≈≈≈ . . ███████ . . . . . . . ▓   ███ parete bassa
  ▓ . . . . . . . . . . . ≈≈≈ . . . . . . . . ● . . ▓   ●   massi
  ▓▓ . . ● . . . . . S . . . ≈≈≈ . . . . . . . . . ▓▓   ≈   torrente
  ▓▓ . . . . . . . . . . . . . ≈≈≈≈ guado ≈≈ . . . ▓▓   S   partenza
  ▓▓▓ . . . . . . ●● . . . . . . . . . ≈≈≈ . . . ▓▓▓
   ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░   orlo: il terreno
                    SUD  (verso la camera)             scende nel vuoto
```

Posizioni, numero e misure di ogni cosa sono **[Proposta]** e si decidono guardando la vetrina (sezione 7, passo M0).

### Le parti

- **Il campo.** Più raccolto di oggi: circa **140×140** unità invece di 200×200 (una ventina di schermate invece di quaranta), con un contorno irregolare, perché con un torrente, una parete e pochi massi sparsi su 200×200 non si vedrebbe quasi mai niente, e i guadi sarebbero a più di 15 secondi di cammino l'uno dall'altro **[Proposta]**. È un numero della ricetta: si giudica al passo M0 sulla pianta dall'alto, col riquadro di ciò che la camera inquadra disegnato sopra. Quasi tutto aperto. Il terreno sale e scende piano: su tutto ciò che si può calpestare la pendenza resta **sotto un limite** (valore di partenza: 10 gradi) e dentro una schermata il dislivello resta sotto le 2 unità circa. Il limite serve perché la strada 4b-2 regga senza difetti visibili.
- **Il torrente.** Attraversa il campo in diagonale. **Non si attraversa**, se non ai **due guadi**, dove l'acqua è bassa e si passa normalmente. È l'elemento che cambia di più il gioco: sull'altra riva l'orda deve passare dai guadi, che diventano le strettoie buone per linee e coni.
- **La parete bassa.** Un gradone di roccia lungo una ventina di unità e alto 2-2,5: ci si gira attorno.
- **I massi.** Quattro o cinque gruppi sparsi, larghi 2-4 unità.
- **Il bordo.** A nord, est e ovest la roccia del canyon che sale. A sud, verso la camera, il terreno **scende**: una parete alta da quel lato coprirebbe il gioco.
- **Le cose piccole.** Sassi, ciuffi secchi, crepe, ossa: solo decorazione, non fermano nessuno.

### Le regole degli ostacoli

- **Chi cammina non passa**: domatore, mostri della squadra, nemici, élite, creature evocate **[Davide, nel senso di "ostacoli veri che nessuno attraversa"]**.
- **Ciò che viene spinto si ferma**: un nemico spinto, tirato o scagliato contro un ostacolo si ferma lì, come oggi contro le barriere dei mostri **[Proposta]**.
- **Le rocce alte fermano solo i proiettili [Davide]**: i proiettili degli attacchi base si fermano contro parete, massi e bordo, con uno sbuffo, e passano sopra l'acqua. Le **tecniche ad area** (linee, coni, cerchi) e gli attacchi degli élite **non vengono fermati** e colpiscono come oggi, anche oltre la roccia.
- **Nessuno finisce mai dentro un ostacolo.** Un punto d'arrivo che cade su un ostacolo (lo scatto di un mostro, il salto di un élite, una trappola posata, un oggetto caduto) viene spostato sul punto libero più vicino, e l'anteprima della mira mostra già il punto corretto.
- **I mostri della squadra: una regola sola, uguale per tutti i loro modi di muoversi [Proposta].** Non stanno mai dentro un ostacolo e ci scivolano lungo il bordo; ma se il punto dove il loro comportamento li vuole (accanto al domatore, in mezzo all'orda, sul bordo dello schermo) resta lontano per più di un paio di secondi, **lo raggiungono con un salto**, anche oltre il torrente o la parete (l'arco del salto c'è già). Quindi gli ostacoli contano per il domatore e per l'orda, e poco per la squadra. Il perché: i mostri combattono da soli e il giocatore non li guida passo per passo; un mostro rimasto bloccato dietro il torrente sembrerebbe un difetto. Uno **scatto** lanciato dal giocatore (una tecnica) invece si ferma contro l'ostacolo che incontra, e l'anteprima lo mostra.
- **Chi vola o fluttua passa sopra l'acqua, ma gira attorno alle rocce [Davide]**: colibrì e medusa, e i nemici corrotti fatti con loro (nei dati hanno il campo "fluttua"), attraversano il torrente senza cercare il guado. Sono i nemici che arrivano addosso dall'altra riva. La talpa che viaggia sotto terra vale come chi cammina **[Proposta]**.
- **Da dove arriva l'orda.** Come oggi, da appena fuori schermo, ma solo da punti liberi da cui il domatore si raggiunge **senza un giro troppo lungo** (valore di partenza: non più di una volta e mezza la distanza in linea retta). Così vicino al bordo o al torrente l'orda arriva dai lati aperti e la pressione non cala.

### Si vede sempre tutto

- **Ciò che non ferma non nasconde, ciò che nasconde ferma.** Dentro il campo la decorazione è bassa (sotto il ginocchio di un mostro); tutto ciò che è alto abbastanza da coprire una creatura è un ostacolo, e gli ostacoli dentro il campo non superano le 2,5 unità.
- **Sagome attraverso la roccia.** Chi finisce comunque dietro un ostacolo si vede come sagoma: chiara per domatore e squadra, viola per i nemici **[Proposta]**.
- **Nel Focus e nella raffica** la camera si abbassa e gira: il mostro scelto e la sua mira non devono mai essere coperti. La camera resta sempre sopra il terreno; una roccia che finisce fra la camera e il soggetto si dirada.

### L'aspetto

- **Tono cupo [Davide, 2026-12-01]**: roccia a strati scura e poco satura, luce bassa, foschia nel fondo, niente cielo azzurro. Il terreno è sempre **più scuro e meno colorato** dei mostri e degli effetti che ci stanno sopra.
- **La luce viene da sinistra e da dietro**, cioè dalla parte da cui la presuppongono le ombre che i mostri fanno già a terra (verso destra e verso la camera; sullo schermo "ombra a destra e in basso", come nella style bible, R2) **[Proposta]**. Conseguenza voluta: le pareti rivolte alla camera, compresa la grande parete a nord, restano in penombra e fanno da fondo scuro, con una riga di luce sui bordi in alto; i mostri ci risaltano sopra. Una luce di riempimento evita che diventino macchie nere, e l'ombra della grande parete non deve coprire il campo.
- **Tre atmosfere da scegliere** guardandole, non a parole (passo M0): per esempio crepuscolo rosso spento, notte con la luna, cielo coperto prima del temporale.
- **Roccia e terreno li fa il forno**: forma, strati, sabbia, crepe, luci e ombre del rilievo. L'acqua del torrente è animata e rallenta in Focus.
- **Piante e oggetti li prova a disegnare Claude col codice [Davide]**: cose semplici (ciuffi secchi, sassi, rami, ossa), fatte dal forno, e le giudica Davide. Il rischio dichiarato è che sembrino più povere dei mostri che hanno accanto: per questo si mostrano già nella vetrina (passo M0), e se non convincono si torna a scegliere fra il canyon spoglio e i disegni fatti con Midjourney.

## 6. Come si giudica ("la perfezione", messa in controlli)

**Controlli automatici** (li lancia Claude, devono passare tutti)

1. **Appoggio**: in una prova che mette ogni tipo di cosa (domatore, mostri, nemici, élite, proiettili, effetti a terra e in piedi, ombre, barre, segni, oggetti) su pendii diversi, i piedi di ognuna stanno all'altezza del terreno entro una tolleranza piccola.
2. **Nessuno dentro**: durante una partita automatica intera, a ogni fotogramma nessun domatore, mostro, nemico, élite o creatura evocata sta su un punto vietato.
3. **Nessuno incastrato**: nemici fatti nascere dietro ogni ostacolo e sull'altra riva raggiungono il domatore entro un tempo massimo.
4. **Pressione**: sulla mappa, il numero di nemici a schermo nel tempo resta vicino a quello della partita sull'arena piatta, anche col domatore fermo contro il bordo o contro il torrente.
5. **Costo**: il tempo di calcolo dell'orda con 2000 nemici, con la mappa, resta vicino a quello di oggi (misurabile anche senza schermo).
6. **Niente di rotto**: tutte le scene di prova di oggi e le partite automatiche passano come prima, sull'arena piatta.
7. **Partita intera**: una partita automatica sulla mappa fino a 10:00 e al duello, senza errori.
8. **Sfondo sotto controllo**: misurate chiarezza e saturazione del terreno, sotto una soglia; la vetrina degli effetti guardata sopra il terreno vero, elemento per elemento.

**Giudizio di Davide** (non lo può dare Claude)

- L'aspetto, su immagini e video, **prima** che la mappa entri nel gioco (passo M0) e di nuovo alla fine.
- I 60 fps con 300 nemici sul suo PC, con la prova del gate rifatta sulla mappa.
- Com'è giocarci: gli ostacoli aiutano o danno fastidio, i guadi funzionano.

## 7. L'ordine dei lavori

Un passo alla volta, ognuno con la sua scena di prova, il suo commit e le istruzioni per provarlo. **Fino all'ultimo passo la partita vera (`scenes/main.tscn`) resta quella di oggi**: la mappa vive in scene sue.

- **M0 — La vetrina: solo da guardare.** Il forno delle mappe e una scena col solo canyon, senza gioco, vista con le distanze e le inclinazioni della camera della partita e del Focus com'erano allora (sempre verso nord), nelle tre atmosfere. Davide sceglie l'atmosfera e dice cosa non va in forme, colori e ostacoli. **Si rifà finché non convince**: è il passo in cui cambiare costa meno.
- **M1 — La mappa come dati.** Il file della mappa e le sue risposte (quanto è alto qui, è libero qui, dov'è il punto libero più vicino), con la loro prova. Nel gioco non cambia niente.
- **M2 — Tutto sta appoggiato.** Domatore, mostri, orda, ombre, effetti, proiettili, segni, mira col mouse, camera. Controllo 1.
- **M3 — Ostacoli e bordo per domatore, mostri, proiettili e punti d'arrivo.**
- **M4 — L'orda e gli ostacoli.** Scivolare, girare attorno, nascere nei punti giusti. Controlli 2, 3, 4, 5.
- **M5 — Élite, creature evocate, oggetti, movimenti speciali.**
- **M6 — Rifiniture.** Acqua, decorazione, sagome attraverso la roccia, camera che non entra nel terreno, radar con torrente e rocce, eventuali disegni di piante.
- **M7 — Prova generale e ingresso nel gioco.** Partita automatica intera sulla mappa, prova del gate, video per Davide. Solo con il suo sì il canyon prende il posto del pavimento a griglia in `scenes/main.tscn`. Documenti aggiornati.

Il piano a passi dettagliato di M0 è in `docs/superpowers/plans/2026-12-22-mappe-m0-vetrina.md`. M1-M7 avranno ognuno il loro piano dopo il giudizio di Davide sulla vetrina, perché può cambiare forme e misure.

## 8. Per chi costruisce

Scelte tecniche di Claude **[Proposta]**; dove non è detto, decide chi costruisce.

**Una fonte sola per il terreno, due lettori.**

- `MapData` (Resource, in `data/maps/`): contorno e misure, punto di partenza, immagine delle altezze, elenco degli ostacoli come **forme** (spezzate con uno spessore, cerchi; per ognuna: tipo roccia/acqua/bordo, altezza, se ferma i proiettili), griglia dei punti vietati ricavata dalle forme (celle da 1 unità, come la griglia dell'orda), numeri di pendenza massima e di nascita dei nemici. Offre funzioni di sola lettura: `height_at`, `is_blocked`, `push_out` (punto libero più vicino, dato un raggio), `slide` (muoversi da un punto a un altro scivolando sulle forme), `segment_hit`.
- È **un file di dati con funzioni di sola lettura**, come oggi `CameraConfig` (`sprite_basis`, `ground_point`) e `ArenaConfig`, che più sistemi ricevono come campo. Non è un sistema che gli altri interrogano: la regola 6 resta com'è **[Davide: la mappa si legge da un file di dati, non da un sistema Terreno]**.
- **Senza mappa tutto resta com'è oggi**: il campo `map` è facoltativo in ogni sistema (come il campo `radar` dell'orda). Le scene di prova continuano a usare `scenes/arena.tscn`.
- **Lettore 1, il codice**: i pochi nodi (domatore, mostri, oggetti, barre, segni), la camera, la mira col mouse e le proiezioni sullo schermo chiedono `height_at`. Il raggio del mouse si interseca col terreno vero, non col piano a quota zero.
- **Lettore 2, la scheda video**: le masse (orda, particelle, fogli degli effetti, proiettili, ombre) non ricevono l'altezza dal codice. Un'immagine delle altezze è un parametro globale degli shader e un solo file comune (`shaders/terrain.gdshaderinc`) solleva i vertici. Per l'orda nessun conto in più a ogni nemico.
- **Convenzione**: nei dati e nei segnali l'altezza resta "sopra il terreno", com'è oggi; la quota del terreno si aggiunge una volta sola, all'ultimo passo.

**Punti delicati trovati leggendo il codice.**

- `shaders/shadow_cast.gdshaderinc`, `shadow_point()`: usa la quota assoluta come "altezza sopra il terreno" e proietta su un piano orizzontale. Va calcolata prima del sollevamento.
- Il trucco di profondità `nearer` degli effetti in piedi (5 formule in 4 file) presume il piano orizzontale: da ricontrollare sui pendii.
- Le forme stese a terra (`scripts/ui/ground_shapes.gd`: cerchi a ventaglio, strisce di 2 triangoli) e i fogli piatti degli effetti non sono suddivisi: per seguire il terreno vanno suddivisi e sollevati vertice per vertice.
- `scripts/systems/volume_effects.gd`: pavimento delle cose che volano e rimbalzo a quota zero (circa 7 punti).
- `scripts/ui/elite_bars.gd`, `_turn_quads`: ricava i piedi dalla quota assoluta.
- `custom_aabb` dei MultiMesh: fissi in altezza, da allargare.
- Zone, inquadrature e contorno di nascita dei nemici usano il trapezio della camera su un piano: resta un piano, ma alla quota del domatore; il limite di dislivello per schermata serve a tenere l'errore dentro il margine di nascita (oggi il contorno è allargato di `spawn_margin * 2` = 4 unità, più fino a 6 di profondità).
- `scripts/ui/hd2d_filter.gd`: la pozza di luce si proietta da quota zero.
- `scripts/systems/squad.gd`: posizione dei mostri = domatore + scostamento, scritta una volta per fotogramma (circa riga 975). Lo scostamento non va toccato: si corregge la posizione nel mondo, partendo da quella del fotogramma prima.
- `scripts/ui/autoplay_test.gd`, `_walk`: va dritto verso la meta e non si accorge se è bloccato; gira attorno all'origine. Gli serve un modo di aggirare gli ostacoli e un tempo massimo per meta.

**L'orda.**

- Oggi: tre passate; movimento in linea retta; le barriere dei mostri fermano i nemici **senza farli scivolare** (`_barrier_resolve`). Gli ostacoli della mappa sono una cosa a parte: fanno scivolare.
- **Campo di direzioni** verso il domatore, calcolato su una finestra di celle attorno a lui, a intervalli e a rate su più fotogrammi. Le celle che **vedono il domatore in linea retta** continuano ad andare dritte come oggi: su un campo quasi tutto aperto il comportamento resta identico, e solo dietro un ostacolo si segue il campo.
- **Due classi di movimento**: chi cammina (acqua e roccia vietate) e chi fluttua (solo la roccia vietata). Servono quindi due griglie dei punti vietati e due campi di direzioni; quello di chi fluttua si calcola solo se in campo c'è almeno un nemico che fluttua.
- Per le altre mete (esche, trappole, gorghi, fuga, confusione): linea retta più scivolamento. Spinte, tiri e lanci: si fermano all'ostacolo.
- Punti d'arrivo decisi da fuori (salti e cariche degli élite), riavvolgimento, blocchi fusi: corretti col punto libero più vicino. Una carica o uno scatto il cui **percorso** attraversa un ostacolo si ferma al contatto.
- Nascita: punti del contorno liberi e con percorso entro il limite; un numero massimo di tentativi, poi il punto raggiungibile più vicino.
- Dentro il ciclo dei nemici niente chiamate di funzione per nemico più del necessario: letture dirette dagli array della griglia.

**Il forno e il disegno.**

- `tools/map_bake.py` con una ricetta per mappa; `--preview <cartella>` scrive la pianta dall'alto (altezze, zone vietate, percorsi) da guardare prima di aprire Godot. Uscite in `art/maps/<mappa>/` e `data/maps/`.
- Terreno a pezzi, per non disegnare quello che è fuori schermo; un solo materiale; roccia a strati secondo l'altezza, senza stiramenti sulle pareti ripide; luci e ombre del rilievo **cotte dal forno** (il sole non si muove), nessuna ombra calcolata in tempo reale.
- Massi e rocce come forme generate dal forno, sopra il terreno, per rompere l'aspetto "a lenzuolo".
- Piante e oggetti: fogli disegnati dal forno (come i fogli degli effetti), in piedi. Decorazione in MultiMesh. Le cose disegnate come sprite seguono `tilt_changed` e `turn_changed` con `CameraConfig.sprite_basis` (regola 4).
- Acqua, polvere, vento: animati con il tempo del gioco passato dal sistema Tempo, mai con il tempo del motore.
- Gli shader non si compilano senza schermo: dopo ogni modifica, lanciare la scena con `xvfb-run` e controllare che non compaia "SHADER ERROR".

**Rischio da tenere d'occhio: i nemici lasciati indietro.** Il domatore è più veloce dei nemici, e già oggi chi resta indietro lo insegue da lontano continuando a occupare un posto fra i 2000 possibili. Col torrente chi resta sull'altra riva deve fare il giro dal guado. In questa versione **non si aggiunge nessuna regola** per riportarli vicino (sarebbe una regola nuova del gioco). Se il controllo 4 (pressione) mostra che i nemici a schermo calano, ci si ferma e si porta la questione a Davide con i numeri.

**Lasciato a chi costruisce**: risoluzione dell'immagine delle altezze e dei pezzi di terreno; formato dei file; come si calcola e si aggiorna il campo di direzioni; come si disegnano le sagome attraverso la roccia; come il bot della partita automatica aggira gli ostacoli; ogni numero di partenza.

## 9. Decisioni di Davide del 2026-12-22

Prese in chat, dopo la rilettura del progetto:

1. **Attacchi e ostacoli**: le rocce alte fermano solo i proiettili; le tecniche ad area passano. (Scartate: niente ferma i colpi; la roccia ferma tutto.)
2. **Chi vola o fluttua**: passa sopra l'acqua, gira attorno alle rocce. (Scartate: tutti uguali; sopra tutto.)
3. **Piante e oggetti disegnati**: li prova Claude col codice e li giudica Davide. (Non scelte, per ora: disegni fatti con Midjourney; canyon di sola roccia, sabbia e acqua.)
4. **Architettura**: la mappa è un file di dati che ogni sistema riceve e legge. (Scartata: un sistema Terreno a cui fare domande.)

## 10. Proposte di Claude da controllare

Le scelte segnate **[Proposta]** che cambiano di più quello che si vede o si gioca:

- La mappa è disegnata e sempre uguale, non generata a caso (sezione 2).
- Il campo più raccolto, circa 140×140 invece di 200×200 (sezione 5).
- I mostri della squadra raggiungono il loro posto con un salto, anche oltre il torrente: gli ostacoli contano per il domatore e per l'orda, poco per la squadra (sezione 5).
- Chi è dietro una roccia si vede come sagoma (sezione 5).
- La luce da sinistra e da dietro, con le pareti rivolte alla camera in penombra (sezione 5).
- Nessuna regola nuova per i nemici lasciati indietro, finché i numeri non dicono che serve (sezione 8).
- Fino all'ultimo passo la partita vera resta quella di oggi (sezione 7).
