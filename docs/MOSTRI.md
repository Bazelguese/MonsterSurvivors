# Monster Survivors — Schede dei mostri

Dec 2, 2026 · @Davide

Le **regole** di com'è fatto un mostro (niente HP, statistiche, livelli, tecniche, passive, evoluzione, elementi) sono in `DESIGN.md`, sezione "I mostri": decise con Davide il 2026-12-02, una domanda alla volta (il percorso è nel diario). Qui si compila la **scheda di ogni linea**, **una linea alla volta**. Aspetto e prompt delle linee restano in `LINEE_EVOLUTIVE.md`.

Le schede entrano nel gioco un passo alla volta col piano delle mosse (`PIANO_MOSSE.md`, approvato da Davide il 2026-12-04): dal passo M4 ogni mostro ha 4 posti per le mosse e le firme arrivano allo stadio della scheda.

## La scheda

| Voce | Cosa decidere |
| --- | --- |
| Nome | Uno per stadio (deciso da Davide il 2026-12-02): 3 nomi per linea |
| Elementi | Il primo (quello della linea) e, se c'è, il secondo e a che stadio arriva |
| Zona e movimento | Attorno, Campo o Perimetro, e come si muove dentro la zona; lo schema di movimento può cambiare con l'evoluzione, se ha senso col disegno |
| Attacco base | Com'è fatto; usa sempre il primo elemento |
| Meccanica | La cosa che ha solo quella linea: si vede sullo sprite, cambia giocando, dà una scelta al giocatore (`MOSSE.md`, sezione 8) |
| Stato | Quello del suo elemento, che lasciano le sue tecniche (`DESIGN.md`, Stati) |
| Firme | 2 mosse solo sue, che usano la meccanica, e quando si sbloccano |
| Parti del corpo | Quali ha, stadio per stadio: decidono le mosse del catalogo del corpo. Per un mostro con due elementi, l'elemento di ogni parte come si vede nel disegno (se non ne ha uno chiaro, il primo; `MOSSE.md`, Catalogo del corpo) |
| Mosse che può imparare | I gesti dei cataloghi (elemento e corpo) adatti a lui; le mosse precise e quando si imparano si decidono coi cataloghi |
| Passive | 2 per stadio, fra cui scegliere (6 in tutto) |
| Statistiche | I valori di partenza delle 6 statistiche, su una scala da 1 a 5 (3 = media); i numeri veri si ricavano quando il mostro entra nel gioco |
| Profilo di crescita | Quali statistiche crescono di più a ogni livello |
| Evoluzione | Il modo per passare allo stadio 2 e allo stadio 3 |

Regola per tutte le linee (Davide, 2026-12-02): **ogni tecnica nasce da quello che il mostro ha in quello stadio**. Le 2 tecniche iniziali vengono dallo stadio 1, la terza da quello che compare allo stadio 2, la quarta da quello che compare allo stadio 3: la tecnica nuova si vede sullo sprite.

**Le 8 linee hanno un elemento solo** (Davide, 2026-12-02): il secondo elemento è per gli altri 8 mostri che verranno aggiunti più avanti.

Tutti i numeri sono segnaposto.

## Le linee

Tutte e 8 le schede sono fatte (2026-12-03).

| Elemento | Linea | Nomi (stadi 1, 2, 3) | Zona | Ruolo |
| --- | --- | --- | --- | --- |
| Fuoco | Furetto mascherato | Scintillo, Mascardo, Fioretto | Campo | Duellista incendiario |
| Acqua | Medusa-ciclope | Gocciolo, Efirella, Ciclomeda | Attorno | Guardiana che paralizza |
| Terra | Talpa-geode | Ciottolo, Scavino, Drusore | Perimetro | Imboscata dal sottosuolo |
| Natura | Lumaca-felce | Germolo, Uncinella, Selvalla | Campo | Seminatrice di rovi |
| Aria | Colibrì-vortice | Piumetea, Spillino, Tifoclo | Perimetro | Cecchino |
| Fulmine | Lemure catta | Voltino, Ampero, Lampuro | Attorno | Batteria della squadra |
| Metallo | Tartaruga alligatore cyborg | Ferruga, Elmuga, Fortezzuga | Campo | Esca e morso |
| Corruzione | Tasso degli occhi | Demonasso, Tessonasso, Rampasso | Campo | La bestia che sbrana |

### Aperto su tutte le schede

- Molti nomi di tecniche sono provvisori. Le mosse di catalogo hanno i nomi in inglese di `MOSSE.md` (la tecnica Temporale del lemure ora è Thunderhead, nel catalogo del Fulmine).
- Tutti i numeri sono segnaposto.
- Codice nuovo che serve, raccolto dalle schede: danno nel tempo addosso al nemico (bruciatura, sanguinamento), stati "terrorizzato" e "indebolito", trappole e oggetti a terra (tagliole, sfere, mine, frammenti e altri oggetti da raccogliere), evocazioni, movimenti nuovi (spirale, sottoterra, fermo e scatto, seduto che segue a balzi), colpi che trapassano con danno che cala, batteria del lemure, livello ed esperienza per mostro, evoluzione, 4 tecniche e ruota a due livelli.
- Le reazioni della Corruzione (per ora nessuna).
- Arte: i ritocchi segnati in `LINEE_EVOLUTIVE.md`.
| Aria | Colibrì-vortice | Fatta: Piumetea, Spillino, Tifoclo |
| Fulmine | Lemure catta | Fatta: Voltino, Ampero, Lampuro |
| Metallo | Tartaruga alligatore cyborg | Fatta: Ferruga, Elmuga, Fortezzuga |
| Corruzione | Tasso degli occhi | Fatta: Demonasso, Tessonasso, Rampasso |

---

## 1. Fuoco — Furetto mascherato: Scintillo, Mascardo, Fioretto (riscritta col metodo delle mosse, 2026-12-03)

Aspetto: `LINEE_EVOLUTIVE.md`, sezione 1 (maschera di fuoco che si allarga: coda, poi pizzetto e mantello di fiamme; corpo sempre lungo; un bandito o un duellista). Metodo delle mosse: `MOSSE.md`.

| Voce | Deciso |
| --- | --- |
| Nome | **Scintillo** (stadio 1), **Mascardo** (stadio 2), **Fioretto** (stadio 3). Cercati il 2026-12-02: nessun mostro con questi nomi trovato (il più vicino è Scintilla, un mostro di Ni no Kuni II); la ricerca non è esaustiva |
| Elementi | **Solo Fuoco**, in tutti e tre gli stadi: niente secondo elemento (Davide, 2026-12-02) |
| Ruolo e zona | **Campo.** Duellista incendiario: entra nella mischia con scatti fiammanti, colpisce forte bersagli singoli o in fila e lascia fiamme dove passa (Davide, 2026-12-02) |
| Movimento | **Scatti verso il gruppo di nemici più fitto**: scatta, si ferma un attimo, riparte (il movimento che oggi ha il Kappa). Le fiamme dove passa vengono solo dalle tecniche, non dal movimento né dalla stoccata (Davide, 2026-12-02) |
| Attacco base | **Stoccata in avanti** che può colpire più nemici in fila (Davide, 2026-12-02) |
| Meccanica | **L'ardore** (Davide, 2026-12-03): una fiamma sulla maschera, che si vede crescere. Si accende con gli **scatti delle tecniche** e con le **stoccate che vanno a segno**; si spegne piano quando non lo fa. Più è accesa, più le sue tecniche fanno danno (fino a +X%, segnaposto) |
| Stato | Le sue **tecniche** lasciano la **bruciatura che cresce**, lo stato del Fuoco (`DESIGN.md`, Stati): danno nel tempo che si rafforza a ogni nuova tecnica di Fuoco. Gli attacchi base non lasciano stati |
| Firma 1 (stadio 1) | **Riposte** (era *Scatto in difesa del domatore*; Fuoco): senza mira; il furetto scatta vicino al domatore e, dove atterra, fa un attacco ad area attorno a sé e lascia quella zona in fiamme per qualche secondo. È uno scatto: **accende l'ardore** |
| Firma 2 (stadio 3) | **Flèche** (era *Balzo fiammante*; Fuoco, dal mantello di fiamme): si mira un punto; il furetto salta da dove si trova e ci piomba sopra, con un attacco ad area all'impatto che poi lascia fiamme a terra. **Consuma tutto l'ardore**: più era acceso, più il colpo è enorme |
| Parti del corpo | Stadio 1: muso (morso), zampe, coda. Dallo stadio 2 la coda è in fiamme. Allo stadio 3 il mantello, che non è una parte del catalogo |
| Mosse che può imparare | **Lista di apprendimento** (Davide, 2026-12-04; livelli e obiettivi segnaposto). Ha già Riposte dallo stadio 1: con le 2 mosse d'inizio gli resta un posto libero, finché allo stadio 3 Flèche ne prende uno. **Gruppo d'inizio** (se ne scelgono 2): **Blaze Trail** (scatto, Fuoco: accende l'ardore), **Flame Lance** (linea lunga, Fuoco: trapassa la fila come la stoccata), **Flare** (colpo su un punto, Fuoco), **Whiplash** (coda). **A livello:** 3 **Hot Breath** (cono, Fuoco) · 6 **Tail Sweep** (coda, in fiamme dallo stadio 2) · 9 **Lava Flow** (linea che resta, Fuoco) · 11 **Chomp** (morso: più danno su chi brucia). **Da obiettivo:** portare l'ardore al massimo 5 volte → **Powder Keg** · far crescere la bruciatura su un nemico 5 volte → **Fan the Flames** · 30 nemici morti mentre bruciano → **Wildfire**. **Fuori:** Hot Hop (il salto è Flèche), Snap (un morso ad arco non è da duellista), le mosse delle zampe |
| Passiva stadio 1 | **Duellista**: se la tecnica del furetto è la prima della raffica in coda nel Focus, fa +X danno (X segnaposto) |
| Passiva stadio 1 | **Passo ardente**: ogni volta che si sposta con una tecnica lascia una scia di fuoco lungo il percorso. Vale per tutte le sue tecniche che lo spostano (Riposte, Flèche, e Blaze Trail se la impara). Non fa più durare il doppio il fuoco delle tecniche: era lo stesso schema di Fiamma purificatrice (Davide, 2026-12-04). Non vale per gli scatti del movimento normale |
| Passiva stadio 2 | **Brace viva** (al posto di Impeto ardente, che si sovrapponeva all'ardore; Davide, 2026-12-03): l'ardore non si spegne più del tutto, resta sempre almeno a metà |
| Passiva stadio 2 | **Fiamma purificatrice**: la bruciatura non svanisce più: i nemici bruciano fino alla morte |
| Passiva stadio 3 | **Momento eroico**: se la tecnica del furetto è la terza della raffica in coda nel Focus, fa +X% di danno e +X% di area (X segnaposto). Lo specchio di Duellista |
| Passiva stadio 3 | **Punizione**: quando la bruciatura finisce su un nemico, o quando lui muore mentre brucia, prende danno pari al 10% della sua vita massima (5% se è un élite), e lo stesso danno arriva ai nemici attorno a lui |
| Statistiche (scala 1-5, 3 = media) | Potenza 3 · Velocità d'attacco 4 · Ricarica 3 · Area 3 · Portata 2 · Velocità di movimento 5 |
| Profilo di crescita | Cresce soprattutto in **Velocità d'attacco** e **Potenza**; le altre poco |
| Evoluzione | **Stadio 2:** al livello 5 del furetto. **Stadio 3:** dare il colpo finale a un élite, oppure comunque al livello 12 (riserva). Numeri segnaposto. Finché gli élite non sono nel gioco (fase 3) vale solo la riserva. **Evolve da solo** appena arriva alla condizione |

*Nel gioco, dal passo M4 delle mosse (2026-12-04), il furetto ha i 4 posti: le firme arrivano allo stadio della scheda e a inizio run il giocatore sceglie 2 mosse del gruppo d'inizio nella schermata di scelta della squadra (dal passo M5; già scelte le prime 2); dal passo M6 le mosse a livello che hanno già un file si propongono alla prima pausa dopo il livello (impara, sostituisci una mossa di catalogo o rifiuta) e una firma che arriva coi posti pieni sceglie chi lascia il posto; dal passo M7 si contano gli obiettivi delle mosse da obiettivo che il gioco sa già contare (il prossimo è scritto sotto il mostro nell'HUD) e, raggiunto l'obiettivo, la mossa si propone alla pausa dopo se ha già un file; dal passo M8 la carta "mossa nuova" del level-up propone una mossa del gruppo d'inizio non scelta o della lista a livello (anche di livello più alto, non quelle da obiettivo) che il mostro non ha, anche coi posti pieni (allora si sceglie chi lascia il posto); dal passo M9 la carta di potenziamento del level-up fa crescere un numero di una mossa che ha (danno, area, gittata, ricarica o durata: solo quelli che la mossa ha; al massimo 3 tipi per mossa, ognuno fino a 3 volte, anche sulle firme; persi se la mossa è sostituita; pallini nella lista del Focus e nell'HUD); dal passo M10 la stessa carta può proporre anche un'alterazione di una mossa di catalogo (per ora Scambio, Stato più forte e Raffica, quelle scritte in `MOSSE.md`; una volta sola, conta nei 3 tipi; mai sulle firme); il resto della scheda (meccanica, passive nuove, gli altri obiettivi e le mosse ancora da scrivere) entra coi passi successivi del piano (`PIANO_MOSSE.md`).*

*Dal passo M12 (2026-12-04) nel gioco c'è **l'ardore**: da 0 a 10, +3 a ogni scatto o balzo delle sue tecniche (Riposte, Blaze Trail; Flèche no, perché lo consuma), +0,5 a ogni stoccata a segno (una volta per stoccata, anche se trapassa più nemici); dopo 2 s senza crescere si spegne di 1 al secondo. Le sue tecniche fanno fino a +50% di danno a ardore pieno, in proporzione. **Flèche** lo consuma tutto: a ardore pieno danno x4 e area x1,6 (a metà, x2,5 e x1,3), poi l'ardore torna a zero. Si vede nell'HUD ("Ardore 7/10" con la barretta), sulla scheda del furetto nella lista del Focus ("ardore 7/10") e con un bagliore del colore del Fuoco sulla maschera dello sprite, più grande e più forte con più ardore. **Brace viva** ha preso il posto di Impeto ardente (l'ardore non scende mai sotto metà, nemmeno dopo Flèche); **Passo ardente** non fa più durare il doppio il fuoco. L'obiettivo "ardore al massimo 5 volte" (Powder Keg) si conta; "bruciatura che cresce 5 volte" (Fan the Flames) si contava già dal passo M7. Numeri segnaposto.*

*Dal passo M20 (2026-12-05) la lista del furetto è intera nel gioco: **Hot Breath** (livello 3: cono corto che brucia), **Lava Flow** (livello 9: linea di fuoco che resta a terra), e le tre da obiettivo **Powder Keg** (scoppia un secondo dopo dove si mira), **Fan the Flames** (quasi niente danno, la bruciatura cresce di due passi) e **Wildfire** (un cerchio di fuoco che resta e si allarga): raggiunto l'obiettivo, si propongono alla pausa dopo. Le carte di potenziamento propongono anche le alterazioni di Forma, Finale e Scia delle sue mosse di Fuoco, di Chomp e di Whiplash (per esempio Flare in tre colpi a triangolo, Flame Lance in tre linee a ventaglio o che si pianta e brucia in fondo, Hot Breath che diventa un cerchio attorno a lui o soffia per 2 secondi, Blaze Trail che all'arrivo accende tutta la scia, Chomp che prende anche un secondo nemico o si ricarica a metà se uccide, la punta di Whiplash che tira verso di lui). Numeri segnaposto.*

---

## 2. Acqua — Medusa-ciclope: Gocciolo, Efirella, Ciclomeda (riscritta col metodo delle mosse, 2026-12-03)

Aspetto: `LINEE_EVOLUTIVE.md`, sezione 2 (un occhio solo, grande, uguale nei tre stadi; stadio 1 polipo attaccato a terra su un piede a ventosa, stadio 2 efira a stella che fluttua piatta, stadio 3 medusa alta coi tentacoli d'acqua che scorre). Metodo delle mosse: `MOSSE.md`.

| Voce | Deciso |
| --- | --- |
| Nome | **Gocciolo** (stadio 1), **Efirella** (stadio 2), **Ciclomeda** (stadio 3). Cercati il 2026-12-02: nessun mostro con questi nomi trovato; la ricerca non è esaustiva |
| Elementi | **Solo Acqua**, in tutti e tre gli stadi: niente secondo elemento (Davide, 2026-12-02) |
| Ruolo e zona | **Attorno.** Guardiana che paralizza: sta vicino al domatore e punge e immobilizza chi si avvicina troppo. Controllo difensivo, poco danno (Davide, 2026-12-02) |
| Movimento | **Stadio 1:** resta accanto al domatore e lo segue saltellando sul piede a ventosa. **Stadi 2 e 3:** guardia, si mette fra il domatore e il nemico più vicino (Davide, 2026-12-02) |
| Attacco base | **Pulsazione**: la medusa pulsa e manda un'onda d'acqua tutto attorno a sé, che ferisce poco. **Solo danno**: non rallenta più, perché gli stati li danno solo le tecniche (Davide, 2026-12-03) |
| Meccanica | **La medusa immortale** (Davide, 2026-12-03; come la medusa vera che, ferita, torna polipo e ricresce). Quando il domatore sta per morire, la medusa torna polipo (stadio 1) e lo salva. Poi ricresce **rifacendo le sue condizioni di evoluzione, ma più in fretta** (quanto, segnaposto). Può salvarlo di nuovo **solo dopo essere tornata allo stadio 3** |
| Stato | Le sue **tecniche** lasciano il **rallentato**, lo stato dell'Acqua (`DESIGN.md`, Stati). Transfix stordisce: lo stordito è uno stato delle mosse di controllo, di qualunque elemento |
| Firma 1 (stadio 1) | **Transfix** (era *Sguardo paralizzante*; Acqua, dall'occhio): l'occhio si spalanca e stordisce i nemici in un cono davanti a lei. **Più è cresciuta, più è forte** (cono più grande e stordimento più lungo agli stadi 2 e 3; numeri segnaposto) |
| Firma 2 (stadio 2) | **Maelstrom** (era *Gorgo*; Acqua, dall'efira che nuota): nuota in cerchio e risucchia i nemici verso un punto per qualche secondo; prepara Transfix. **Più forte allo stadio 3.** Quando torna polipo lo perde, finché non torna allo stadio 2 |
| Parti del corpo | Occhio (tutti gli stadi); tentacoli (piccoli al polipo, d'acqua che scorre allo stadio 3) |
| Mosse che può imparare | **Lista di apprendimento** (Davide, 2026-12-04; livelli e obiettivi segnaposto). Ha Transfix dallo stadio 1: con le 2 mosse d'inizio le resta un posto libero, finché allo stadio 2 Maelstrom ne prende uno. **Quando torna polipo** il posto di Maelstrom resta vuoto finché non torna allo stadio 2, e le mosse di catalogo già imparate restano tutte. **Gruppo d'inizio** (se ne scelgono 2): **Bubble Guard** (protezione, Acqua), **Ripple** (onda attorno a sé, Acqua: rallenta chi si avvicina al domatore), **Sea Spray** (cono, Acqua: prepara Transfix), **Water Jet** (linea lunga, Acqua: l'unica che colpisce lontano). **A livello:** 3 **Evil Eye** (occhi: lo stato dura il doppio) · 6 **Hot Spring** (protezione, Acqua) · 9 **Rogue Wave** (cono, Acqua: spinge via dal domatore) · 12 **Eye Beam** (occhi: un po' di danno). **Da obiettivo:** rallentare 100 nemici → **Downpour** · tornare polipo per salvare il domatore → **Ebb Tide** (la memoria dell'Acqua, legata alla sua meccanica). **Fuori:** Undertow (il risucchio è Maelstrom), Tangle (stordire in cono è Transfix), Grapple (tirerebbe i nemici vicino al domatore) |
| Passiva stadio 1 | **Veleno urticante**: i nemici paralizzati (storditi) prendono +X% di danno da tutta la squadra (X segnaposto) |
| Passiva stadio 1 | **Occhio vigile**: più nemici ci sono vicino al domatore, più spesso pulsa (Velocità d'attacco della Pulsazione) |
| Passiva stadio 2 | **Fare materno**: quando il domatore prende danno, la medusa scatta verso il nemico che l'ha colpito e ferisce chi incontra lungo la strada. Al massimo una volta ogni X secondi (per esempio 6, segnaposto) |
| Passiva stadio 2 | **Gemmazione**: ogni X secondi (per esempio 8, segnaposto) lascia a terra una piccola sfera che pulsa e rallenta i nemici vicini; quando finisce scoppia e li paralizza, una volta sola. Serve codice nuovo |
| Passiva stadio 3 | **Ritorno veloce** (al posto di Acqua viva, che era uno schema comune; Davide, 2026-12-04): quando torna polipo per salvare il domatore, ricresce il doppio più in fretta (rifà le condizioni di evoluzione in metà del tempo; numeri segnaposto) |
| Passiva stadio 3 | **Abbraccio** (al posto di Padrona dell'acqua; Davide, 2026-12-03): quando torna polipo per salvare il domatore, per qualche secondo lo avvolge e nessun nemico può colpirlo (durata segnaposto) |
| Statistiche (scala 1-5, 3 = media) | Potenza 2 · Velocità d'attacco 3 · Ricarica 4 · Area 4 · Portata 3 · Velocità di movimento 2 |
| Profilo di crescita | Cresce soprattutto in **Area** e **Ricarica**; le altre poco |
| Evoluzione | **Stadio 2:** al livello 5 della medusa. **Stadio 3:** risucchiare N nemici con Maelstrom, oppure comunque al livello 10 (riserva). Numeri segnaposto. **Evolve da sola** appena arriva alla condizione |

*Nel gioco, dal passo M4 delle mosse (2026-12-04), la medusa ha i 4 posti: le firme arrivano allo stadio della scheda e a inizio run il giocatore sceglie 2 mosse del gruppo d'inizio nella schermata di scelta della squadra (dal passo M5; già scelte le prime 2); dal passo M6 le mosse a livello che hanno già un file si propongono alla prima pausa dopo il livello (impara, sostituisci una mossa di catalogo o rifiuta) e una firma che arriva coi posti pieni sceglie chi lascia il posto; dal passo M7 si contano gli obiettivi delle mosse da obiettivo che il gioco sa già contare (il prossimo è scritto sotto il mostro nell'HUD) e, raggiunto l'obiettivo, la mossa si propone alla pausa dopo se ha già un file; dal passo M8 la carta "mossa nuova" del level-up propone una mossa del gruppo d'inizio non scelta o della lista a livello (anche di livello più alto, non quelle da obiettivo) che il mostro non ha, anche coi posti pieni (allora si sceglie chi lascia il posto); dal passo M9 la carta di potenziamento del level-up fa crescere un numero di una mossa che ha (danno, area, gittata, ricarica o durata: solo quelli che la mossa ha; al massimo 3 tipi per mossa, ognuno fino a 3 volte, anche sulle firme; persi se la mossa è sostituita; pallini nella lista del Focus e nell'HUD); dal passo M10 la stessa carta può proporre anche un'alterazione di una mossa di catalogo (per ora Scambio, Stato più forte e Raffica, quelle scritte in `MOSSE.md`; una volta sola, conta nei 3 tipi; mai sulle firme); il resto della scheda (meccanica, passive nuove, gli altri obiettivi e le mosse ancora da scrivere) entra coi passi successivi del piano (`PIANO_MOSSE.md`).*

*Dal passo M18 (2026-12-05) nel gioco c'è **la medusa immortale**: allo stadio 3 (Ciclomeda) la medusa è pronta a salvare il domatore (lo dice l'HUD, "Pronta a salvare il domatore", e un bagliore azzurro che pulsa piano dietro lo sprite). Il colpo che ucciderebbe il domatore lo lascia invece con metà dei suoi HP massimi, e la medusa torna Gocciolo (stadio 1): perde Maelstrom (il posto resta libero, e le carte di Maelstrom se ne vanno con lei), tiene Transfix e tutte le mosse di catalogo con le loro carte, e tiene la passiva che aveva. Poi ricresce rifacendo le condizioni dell'evoluzione a metà: metà dei livelli che di solito separano uno stadio dal precedente, contati dal livello a cui è tornata (da Gocciolo a Efirella 2 livelli invece di 4; da Efirella a Ciclomeda 50 risucchiati con Maelstrom o 3 livelli), con le schermate dell'evoluzione e la scelta della passiva di ogni stadio come la prima volta; nell'HUD "Ricresce: Liv. 14" invece di "Evolve:". Maelstrom torna allo stadio 2. Può salvarlo di nuovo solo tornata allo stadio 3. **Ritorno veloce** (al posto di Acqua viva) la fa ricrescere il doppio più in fretta (un quarto delle condizioni); **Abbraccio** (al posto di Padrona dell'acqua) avvolge il domatore per 3 s dopo il salvataggio: nessun colpo lo tocca e si colora d'azzurro. **Transfix** è più forte con lo stadio (cono, gittata e stordimento x1,25 allo stadio 2 e x1,5 allo stadio 3), **Maelstrom** allo stadio 3 (raggio, durata e risucchio x1,4); tornata polipo, Transfix torna come allo stadio 1. L'obiettivo "tornare polipo per salvare il domatore" (Ebb Tide) si conta e, dal passo M21, Ebb Tide si propone alla pausa dopo. Numeri segnaposto.*

*Dal passo M21 (2026-12-05) la lista della medusa è intera nel gioco: **Evil Eye** (livello 3: uno sguardo su un nemico solo, il rallentato dura il doppio), **Hot Spring** (livello 6: una pozza dove è il domatore, per 6 s; finché lui ci sta dentro guarisce del 3% al secondo, e chi entra rallenta), **Rogue Wave** (livello 9: un'onda larga in cono che spinge lontano), **Eye Beam** (livello 12: un raggio sottile e lungo che trapassa la fila) ed **Ebb Tide** (dall'obiettivo "tornare polipo": il domatore recupera la vita persa negli ultimi 4 s). Le carte di potenziamento propongono anche le alterazioni di Forma, Finale e Scia delle sue mosse d'Acqua e degli occhi: Water Jet che gira e copre un arco, Sea Spray e Rogue Wave che diventano un cerchio attorno a lei, Ripple che parte dal domatore o che si ritira tirando i nemici al centro, Downpour che segue il domatore o diventa una striscia lunga, Evil Eye su un secondo nemico, Eye Beam a ventaglio, la pozza di Hot Spring che resta sotto il domatore, Ebb Tide che rallenta chi ha colpito il domatore, e per le tre protezioni (Bubble Guard, Hot Spring, Ebb Tide) "finita, lascia il rallentato ai vicini" e "dura il doppio, protegge metà"; Bubble Guard "para un colpo solo, ricarica a metà". Numeri segnaposto.*

---

## 3. Terra — Talpa-geode: Ciottolo, Scavino, Drusore (riscritta col metodo delle mosse, 2026-12-03)

Aspetto: `LINEE_EVOLUTIVE.md`, sezione 3 (testa e zampe di talpa, corpo di geode; stadio 1 talpa pelosa col suo geode, muso a punta e zampe rosa; stadio 2 geode sulla schiena come uno scudo, muso a trivella, artigli con le punte di pietra; stadio 3 tutta chiusa in un geode con la corona di cristalli, la trivella è tutta la faccia, pale di pietra, occhi aperti e agguerriti). Sempre bassa a terra: vive scavando. Metodo delle mosse: `MOSSE.md`.

| Voce | Deciso |
| --- | --- |
| Nome | **Ciottolo** (stadio 1), **Scavino** (stadio 2), **Drusore** (stadio 3, dalla "drusa", la crosta di cristalli dentro un geode). Cercati il 2026-12-02: nessun mostro con questi nomi trovato; la ricerca non è esaustiva |
| Elementi | **Solo Terra**, in tutti e tre gli stadi (Davide, 2026-12-02) |
| Ruolo e zona | **Perimetro.** Imboscata dal sottosuolo: scava lungo il bordo dove entra l'orda e spunta da sotto i nemici appena arrivano, con danno ad area dal basso (Davide, 2026-12-02) |
| Movimento | **Stadio 1:** cammina in superficie lungo il bordo, verso il lato con più nemici (il cucciolo non ha ancora la trivella). **Stadi 2 e 3:** stesso giro, ma **sottoterra**: si vede una striscia di terra smossa che avanza. Va sottoterra **solo per spostarsi** (Davide, 2026-12-03) |
| Attacco base | **Spuntone**: una punta di pietra spunta dal terreno sotto il nemico più vicino e colpisce lui e chi gli sta accanto. Dallo stadio 2 **lo Spuntone la fa uscire**: attacca da fuori, poi torna sotto per spostarsi (Davide, 2026-12-03) |
| Meccanica | **Sotto e sopra** (Davide, 2026-12-03), **dallo stadio 2**. Sottoterra si sposta e si carica; quando esce colpisce tanto più forte quanto più è rimasta sotto (la carica la spende il colpo dell'uscita: lo Spuntone o una firma) |
| Stato | Le sue **tecniche** lasciano lo **sbilanciato**, lo stato della Terra (`DESIGN.md`, Stati): il prossimo colpo di tecnica, di qualsiasi elemento, manda il nemico a terra anche senza debolezza |
| Firma 1 (stadio 1) | **Fault Line** (era *Colpo d'artigli*; Terra, dalle zampe enormi): si mira una direzione; gli artigli aprono una crepa nel terreno lungo una linea, che colpisce tutti quelli sopra. **Dallo stadio 2**, lanciato da sotto, la fa uscire e la crepa è più forte con la carica |
| Firma 2 (stadio 2) | **Undermine** (era *Trivella*; Terra, dal muso a trivella): si mira un punto; la talpa scava sottoterra fin lì e riemerge sotto i nemici con un colpo forte ad area, danno doppio ai nemici già a terra; **spende tutta la carica**; poi torna al Perimetro |
| Parti del corpo | Zampe e artigli (tutti gli stadi); muso (a punta allo stadio 1, a trivella dal 2); corpo e guscio (il geode, che la chiude tutta allo stadio 3); cristalli (la corona, allo stadio 3), che non sono una parte del catalogo (Davide, 2026-12-03) |
| Mosse che può imparare | **Lista di apprendimento** (Davide, 2026-12-04; livelli e obiettivi segnaposto). Ha Fault Line dallo stadio 1: con le 2 mosse d'inizio le resta un posto libero, finché allo stadio 2 Undermine ne prende uno. **Le mosse di catalogo**, lanciate da sottoterra, la fanno uscire ma **non spendono la carica**: la spendono solo lo Spuntone e le firme (Davide, 2026-12-04). **Gruppo d'inizio** (se ne scelgono 2): **Boulder Toss** (colpo su un punto, Terra), **Tremor** (onda attorno a sé, Terra), **Sinkhole** (area che resta, Terra: una trappola sul bordo), **Flurry** (artigli). **A livello:** 3 **Rend** (artigli) · 6 **Crystal Shower** (pioggia, Terra) · 9 **Battering Ram** (corpo e guscio: il geode) · 12 **Rampart** (barriera, Terra: un muro sul bordo). **Da obiettivo:** mandare a terra 50 nemici → **Upheaval** · uscire 10 volte con la carica piena → **Ground Pound**. **Fuori:** Rolling Stone (la linea è Fault Line), Standing Stones e Bodyguard (sta sul bordo, lontano dal domatore) |
| Passiva stadio 1 | **Spuntoni a grappolo**: ogni tre Spuntoni, il quarto spunta sotto tre nemici invece che sotto uno solo |
| Passiva stadio 1 | **Terreno franoso**: dove colpisce lo Spuntone resta terra smossa che rallenta i nemici per qualche secondo (durata segnaposto) |
| Passiva stadio 2 | **Riemersione** (adattata al 2026-12-03): ogni volta che esce dal terreno, lo Spuntone dell'uscita colpisce anche tutti i nemici attorno al punto d'uscita |
| Passiva stadio 2 | **Scavo rapido**: ogni nemico colpito da Undermine accorcia la ricarica delle sue tecniche (di quanto, segnaposto) |
| Passiva stadio 3 | **Occhi aperti**: lo Spuntone colpisce il nemico più forte (quello con più vita) nel suo raggio invece del più vicino, con +X% di danno sugli élite (X segnaposto) |
| Passiva stadio 3 | **Gallerie profonde** (al posto di Schegge, che potenziava la Pioggia di cristalli, ora di catalogo; Davide, 2026-12-03): sottoterra la carica cresce il doppio più in fretta, così anche spostamenti brevi danno uscite forti |
| Statistiche (scala 1-5, 3 = media) | Potenza 4 · Velocità d'attacco 3 · Ricarica 3 · Area 3 · Portata 4 · Velocità di movimento 3 |
| Profilo di crescita | Cresce soprattutto in **Potenza** e **Portata**; le altre poco |
| Evoluzione | **Stadio 2:** al livello 5. **Stadio 3:** raccogliere N frammenti di cristallo (per esempio 10), che ogni tanto lasciano i nemici di Terra sconfitti; oppure comunque al livello 12 (riserva). Numeri segnaposto. **Evolve da sola**. I frammenti li raccoglie il domatore passandoci sopra: serve codice nuovo, oggi nel gioco non ci sono oggetti da raccogliere |

*Le passive possono dare qualsiasi stato (Davide, 2026-12-03): il Terreno franoso continua a rallentare. Nel gioco, dal passo M4 delle mosse (2026-12-04), la talpa ha i 4 posti: le firme arrivano allo stadio della scheda e a inizio run il giocatore sceglie 2 mosse del gruppo d'inizio nella schermata di scelta della squadra (dal passo M5; già scelte le prime 2); dal passo M6 le mosse a livello che hanno già un file si propongono alla prima pausa dopo il livello (impara, sostituisci una mossa di catalogo o rifiuta) e una firma che arriva coi posti pieni sceglie chi lascia il posto; dal passo M7 si contano gli obiettivi delle mosse da obiettivo che il gioco sa già contare (il prossimo è scritto sotto il mostro nell'HUD) e, raggiunto l'obiettivo, la mossa si propone alla pausa dopo se ha già un file; dal passo M8 la carta "mossa nuova" del level-up propone una mossa del gruppo d'inizio non scelta o della lista a livello (anche di livello più alto, non quelle da obiettivo) che il mostro non ha, anche coi posti pieni (allora si sceglie chi lascia il posto); dal passo M9 la carta di potenziamento del level-up fa crescere un numero di una mossa che ha (danno, area, gittata, ricarica o durata: solo quelli che la mossa ha; al massimo 3 tipi per mossa, ognuno fino a 3 volte, anche sulle firme; persi se la mossa è sostituita; pallini nella lista del Focus e nell'HUD); dal passo M10 la stessa carta può proporre anche un'alterazione di una mossa di catalogo (per ora Scambio, Stato più forte e Raffica, quelle scritte in `MOSSE.md`; una volta sola, conta nei 3 tipi; mai sulle firme); il resto della scheda (meccanica, passive nuove, gli altri obiettivi e le mosse ancora da scrivere) entra coi passi successivi del piano (`PIANO_MOSSE.md`).*

*Dal passo M14 (2026-12-04) nel gioco c'è **sotto e sopra**: dallo stadio 2 la talpa ha la **carica sotto terra**, da 0 a 10, che cresce di 5 al secondo mentre si sposta sotto terra (non mentre scava con Undermine) e non cala da sola. La spende tutta il colpo dell'uscita: lo **Spuntone** (a carica piena danno x3 e raggio x1,5, in proporzione) e le firme **Fault Line** e **Undermine** (danno x2,5 a carica piena, in proporzione). Sotto terra **lo Spuntone la fa uscire**: spunta fuori dov'è, colpisce, resta ferma mezzo secondo e torna sotto per finire lo spostamento. Anche una tecnica lanciata da sotto la fa uscire; quelle di catalogo **non spendono** la carica. Si vede nell'HUD e nella lista del Focus ("Carica 7/10"), nel mucchio di terra sopra di lei sotto terra (più grande e più chiaro con più carica) e, fuori, in un bagliore color ambra dietro di lei finché non la spende. **Gallerie profonde** al posto di Schegge: sotto terra la carica cresce il doppio più in fretta. L'obiettivo "uscire 10 volte con la carica piena" si conta (ogni carica piena conta una volta sola, alla prima uscita; raggiunto l'obiettivo, dal passo M22 Ground Pound si propone alla pausa dopo). Numeri segnaposto.*

*Dal passo M22 (2026-12-05) la lista della talpa ha nel gioco anche le due mosse da obiettivo di Terra: **Upheaval** ("nemici mandati a terra": un pilastro stretto sotto il punto mirato, molto danno e uno sbilanciato che dura più del doppio di quello normale) e **Ground Pound** ("uscite con la carica piena": salta sul punto e piomba giù con un'onda d'urto all'atterraggio); raggiunto l'obiettivo, si propongono alla pausa dopo. Le carte di potenziamento propongono anche le alterazioni di Forma e Finale delle sue mosse di Terra e degli artigli: Boulder Toss e Upheaval in tre colpi a triangolo, Boulder Toss che rimbalza più avanti con metà danno, Upheaval col pilastro largo il doppio ma lo sbilanciato normale, Ground Pound che atterra con un anello che si allarga fino al doppio, Tremor che parte dal domatore, Sinkhole che segue la talpa o che quando si richiude colpisce chi è ancora dentro, Crystal Shower che segue il domatore o lascia i cristalli a terra come schegge, Rend che diventa un cerchio attorno a lei, Flurry che graffia anche un secondo nemico con metà danno o si ricarica a metà se uccide. Rampart è arrivato col passo M23 (vedi sotto). Numeri segnaposto.*

*Dal passo M23 (2026-12-05) c'è **Rampart** (livello 12): un muro di roccia dove si mira, di traverso alla mira (lungo 5, vita 80, 8 s). Spuntando colpisce e sbilancia chi è sotto, che esce spinto dalla sua parte; i nemici che lo trovano sulla strada si fermano e lo colpiscono finché si rompe (élite compresi), gli altri ci girano attorno; spinte e risucchi si fermano contro il muro. Le carte propongono le sue 3 alterazioni: il muro diventa un anello (Forma), scoppia quando i nemici lo rompono (Finale), lungo il doppio con metà vita (Scambio); la carta Durata fa crescere anche la vita. Numeri segnaposto.*

---

## 4. Natura — Lumaca-felce: Germolo, Uncinella, Selvalla (riscritta col metodo delle mosse, 2026-12-03)

Aspetto: `LINEE_EVOLUTIVE.md`, sezione 4 (al posto del guscio una felce viva che si srotola: spirale stretta, uncino, ventaglio di fronde; corpo a foglia con le venature, dalla lumaca di mare *Elysia chlorotica*; occhi grandi sulle antenne, che si allungano e mettono foglioline; dallo stadio 2 balze di foglia ondulate sui fianchi; sempre bassa e strisciante; stadio 3 "un piccolo bosco che cammina"). Metodo delle mosse: `MOSSE.md`.

| Voce | Deciso |
| --- | --- |
| Nome | **Germolo** (stadio 1), **Uncinella** (stadio 2), **Selvalla** (stadio 3). Cercati il 2026-12-02: nessun mostro con questi nomi trovato; la ricerca non è esaustiva |
| Elementi | **Solo Natura** (le 8 linee hanno un elemento solo) |
| Ruolo e zona | **Campo.** Seminatrice: si muove piano e rende il campo pericoloso per l'orda, con scie di rovi, mosse che spingono via i nemici e indebolimenti (Davide, 2026-12-02) |
| Movimento | **A spirale** dentro il Campo: gira attorno al domatore allargandosi e stringendosi, come la sua felce. **Lascia sempre una scia di rovi** dove passa, che resta qualche secondo (Davide, 2026-12-02). Serve codice nuovo per la spirale |
| Attacco base | **La scia di rovi**: i rovi che lascia muovendosi feriscono chi ci passa sopra; non ha un altro attacco (Davide, 2026-12-02). Per l'All-Out conta il danno dei rovi. Nel codice: il terreno ardente della Colata, lasciato dal movimento |
| Meccanica | **I rovi che crescono** (Davide, 2026-12-03): la scia di rovi è viva. Più resta a terra, più i rovi diventano grandi e fanno male (fino a un massimo; numeri segnaposto) |
| Stato | Le sue **tecniche** lasciano l'**indebolito**, lo stato della Natura (`DESIGN.md`, Stati): i colpi del nemico al domatore fanno meno male |
| Firma 1 (stadio 1) | **Unfurl** (era *Srotolata*; Natura, dalla felce a spirale): senza mira; la felce si srotola di colpo tutto attorno a lei e **strappa tutti i rovi attorno**: un'onda che colpisce e spinge via i nemici, tanto più forte quanto più i rovi strappati erano cresciuti (Davide, 2026-12-03) |
| Firma 2 (stadio 3) | **Frond Fan** (era *Ventaglio di foglie*; Natura, dalle fronde aperte): si mira un cono; lancia foglie davanti a sé. Ogni foglia spinge indietro il primo nemico che colpisce, poi va oltre e trapassa gli altri facendo sempre meno danno; **dove passa fa crescere i rovi**, già grandi (Davide, 2026-12-03) |
| Parti del corpo | Antenne (appendici, con gli occhi; mettono foglioline dallo stadio 2); corpo a foglia. La felce non è una parte del catalogo |
| Mosse che può imparare | **Lista di apprendimento** (Davide, 2026-12-04; livelli e obiettivi segnaposto). Ha Unfurl dallo stadio 1: con le 2 mosse d'inizio le resta un posto libero, finché allo stadio 3 Frond Fan ne prende uno. **I rovi di Bramble Patch**, quando la usa lei, crescono come la scia e Unfurl può strapparli (Davide, 2026-12-04). **Gruppo d'inizio** (se ne scelgono 2): **Bramble Patch** (area che resta, Natura: il Campo di rovi di prima), **Spore Burst** (cono, Natura: indebolisce molto), **Puffball** (trappola, Natura: semina funghi), **Tangle** (antenne: trattiene i nemici sui rovi). **A livello:** 3 **Fairy Ring** (area che resta, Natura) · 6 **Thorn Volley** (cono, Natura) · 9 **Honeypot** (esca, Natura: attira i nemici sui rovi) · 12 **Grapple** (antenne: tira un nemico sui rovi). **Da obiettivo:** far crescere i rovi al massimo 20 volte → **Flytrap** · 50 nemici morti sui suoi rovi → **Sproutlings**. **Fuori:** Bloom (l'onda attorno a sé è Unfurl) |
| Passiva stadio 1 | **Spine velenose**: chi passa sui suoi rovi resta **indebolito** per qualche secondo: i suoi colpi al domatore fanno meno male (durata segnaposto; adattata il 2026-12-03 al nuovo significato di indebolito) |
| Passiva stadio 1 | **Scia lunga**: i rovi della scia durano il doppio |
| Passiva stadio 2 | **Radici profonde** (adattata il 2026-12-03): i nemici sui suoi rovi che lei spinge restano bloccati sul posto per un attimo, invece di volare via |
| Passiva stadio 2 | **Fiori di spine** (al posto di Corsa verde, che potenziava lo Slancio, ora di catalogo; Davide, 2026-12-03): i rovi cresciuti al massimo mettono un fiore; il primo nemico che lo calpesta lo fa scoppiare in una pioggia di spine sui nemici vicini |
| Passiva stadio 3 | **Linfa vitale**: il domatore guarisce un poco per ogni nemico che muore sui suoi rovi (quanto, segnaposto) |
| Passiva stadio 3 | **Semi**: quando un nemico muore sui suoi rovi, lì nasce un piccolo cerchio di rovi |
| Statistiche (scala 1-5, 3 = media) | Potenza 2 · Velocità d'attacco 3 (per lei: quanto spesso pungono i rovi della scia) · Ricarica 3 · Area 5 · Portata 2 · Velocità di movimento 2 |
| Profilo di crescita | Cresce soprattutto in **Area** e **Potenza**; le altre poco |
| Evoluzione | **Stadio 2:** al livello 5. **Stadio 3:** al livello 12. Numeri segnaposto. **Evolve da sola** |

*Nel gioco, dal passo M4 delle mosse (2026-12-04), la lumaca ha i 4 posti: le firme arrivano allo stadio della scheda e a inizio run il giocatore sceglie 2 mosse del gruppo d'inizio nella schermata di scelta della squadra (dal passo M5; già scelte le prime 2); dal passo M6 le mosse a livello che hanno già un file si propongono alla prima pausa dopo il livello (impara, sostituisci una mossa di catalogo o rifiuta) e una firma che arriva coi posti pieni sceglie chi lascia il posto; dal passo M7 si contano gli obiettivi delle mosse da obiettivo che il gioco sa già contare (il prossimo è scritto sotto il mostro nell'HUD) e, raggiunto l'obiettivo, la mossa si propone alla pausa dopo se ha già un file; dal passo M8 la carta "mossa nuova" del level-up propone una mossa del gruppo d'inizio non scelta o della lista a livello (anche di livello più alto, non quelle da obiettivo) che il mostro non ha, anche coi posti pieni (allora si sceglie chi lascia il posto); dal passo M9 la carta di potenziamento del level-up fa crescere un numero di una mossa che ha (danno, area, gittata, ricarica o durata: solo quelli che la mossa ha; al massimo 3 tipi per mossa, ognuno fino a 3 volte, anche sulle firme; persi se la mossa è sostituita; pallini nella lista del Focus e nell'HUD); dal passo M10 la stessa carta può proporre anche un'alterazione di una mossa di catalogo (per ora Scambio, Stato più forte e Raffica, quelle scritte in `MOSSE.md`; una volta sola, conta nei 3 tipi; mai sulle firme); dal passo M16 c'è la meccanica: la scia, il Campo di rovi lanciato da lei e i rovi che nascono dal Frond Fan crescono in 2 gradini (al massimo dopo 2,4 s: punture x2,5, larghi x1,4; i ciuffi a terra si vedono crescere), Unfurl strappa i rovi attorno (danno fino a x3 e spinta fino a x1,5, secondo quanto erano cresciuti in media), Frond Fan porta al massimo i rovi che tocca e lungo ogni foglia ne fa nascere di già cresciuti, Fiori di spine prende il posto di Corsa verde, Radici profonde inchioda solo chi è sui suoi rovi (punto da loro da meno di 0,6 s; non più chi lei ha indebolito con un colpo qualunque) e l'obiettivo "rovi al massimo 20 volte" si conta (una volta per gruppo: un lancio o un tratto di scia); Flytrap non ha ancora un file; restano le mosse ancora da scrivere, coi passi successivi del piano (`PIANO_MOSSE.md`).*

---

## 5. Aria — Colibrì-vortice: Piumetea, Spillino, Tifoclo (riscritta col metodo delle mosse, 2026-12-03)

Aspetto: `LINEE_EVOLUTIVE.md`, sezione 5 (sempre in volo; le ali si moltiplicano, 2, 4, 6, fino a un anello di vento; il becco diventa un ago e poi una lancia più lunga del corpo, dal colibrì spadaccino; stadio 2 lungo e orizzontale coi nastri della coda; stadio 3 il corpo finisce in un piccolo vortice; azzurrino e bianco). Metodo delle mosse: `MOSSE.md`.

| Voce | Deciso |
| --- | --- |
| Nome | **Piumetea** (stadio 1), **Spillino** (stadio 2), **Tifoclo** (stadio 3). Cercati il 2026-12-02: nessun mostro con questi nomi trovato; la ricerca non è esaustiva |
| Elementi | **Solo Aria** (le 8 linee hanno un elemento solo) |
| Ruolo e zona | **Perimetro.** Cecchino: veloce, colpisce da lontano e con precisione, con colpi d'ago che trapassano; fatto per élite e nemici forti (Davide, 2026-12-02) |
| Movimento | **Fermo e scatto**: resta sospeso in volo in un punto del bordo, e ogni tanto scatta di colpo in un altro punto, sul lato con più nemici, come i colibrì veri (Davide, 2026-12-02). Nel codice: il "si pianta e si ripianta" della Driade, con uno spostamento veloce |
| Attacco base | **Raffica**: tre piccoli aghi d'aria rapidi verso il nemico più vicino (Davide, 2026-12-02). Nel codice: il colpo dritto di oggi, sparato tre volte di fila |
| Meccanica | **Il battito** (Davide, 2026-12-03): ogni ago a segno fa battere le ali più in fretta (si vede un alone attorno a lui). Più battito, più velocità di attacco e di movimento; se smette di colpire, cala (numeri segnaposto) |
| Stato | Le sue **tecniche** lasciano il **confuso**, lo stato dell'Aria (`DESIGN.md`, Stati): per qualche secondo il nemico colpisce chiunque abbia vicino, anche gli altri nemici |
| Firma 1 (stadio 1) | **Wing Frenzy** (era *Frenesia d'ali*; Aria, dalle ali che battono velocissime): senza mira; **porta il battito al massimo** (Davide, 2026-12-03) |
| Firma 2 (stadio 2) | **Heartpiercer** (era *Colpo al cuore*; Aria, dal becco-ago): si mira un nemico; un colpo d'ago su un solo bersaglio, con danno enorme, doppio sugli élite. **Spende tutto il battito**: più battito c'era, più danno fa. Serve anche per evolvere allo stadio 3 |
| Parti del corpo | Ali (2, 4, 6, fino all'anello di vento); becco (ago, poi lancia) |
| Mosse che può imparare | **Lista di apprendimento** (Davide, 2026-12-04; livelli e obiettivi segnaposto). Ha Wing Frenzy dallo stadio 1: con le 2 mosse d'inizio gli resta un posto libero, finché allo stadio 2 Heartpiercer ne prende uno. **Il battito** sale anche con gli aghi di **Needlestorm**, che spara davvero aghi; le altre mosse di catalogo non lo fanno salire (Davide, 2026-12-04). **Gruppo d'inizio** (se ne scelgono 2): **Wind Shear** (linea lunga, Aria: trapassa la fila), **Needlestorm** (colpo singolo, Aria: la Tempesta di aghi di prima), **Feather Dart** (ali: la Piuma tagliente di prima), **Slipstream** (scatto, Aria). **A livello:** 3 **Sirocco** (cono, Aria: confonde molto) · 6 **Wing Buffet** (ali: respinge chi si avvicina) · 9 **Headwind** (cono, Aria: tiene lontani i nemici) · 12 **Second Wind** (potenziamento, Aria). **Da obiettivo:** tenere il battito al massimo per 60 secondi in tutto → **Downdraft** · confondere 50 nemici → **Dust Devil**. **Fuori:** Fleetfoot (aiuta il domatore a scappare, non è da cecchino), le mosse del becco (il becco-ago è Heartpiercer) |
| Passiva stadio 1 | **Mira lontana**: i suoi colpi fanno più danno quanto più il bersaglio è lontano |
| Passiva stadio 1 | **Preda**: ogni volta che colpisce lo stesso nemico, i colpi successivi su di lui fanno un po' di più (quanto e fino a dove, segnaposto) |
| Passiva stadio 2 | **Vento in poppa** (nome provvisorio): +X% di velocità di movimento a sé e agli altri mostri alleati della sua stessa zona, il Perimetro (X segnaposto) |
| Passiva stadio 2 | **In formazione** (nome provvisorio): al massimo una volta ogni X secondi, quando un altro mostro alleato fa uno scatto, il colibrì scatta anche lui sullo stesso nemico e lo attacca con la Raffica, poi torna al suo punto sul bordo. Contano solo gli scatti delle tecniche (non Fare materno, che è una passiva, né lo Slancio della lumaca, che non è uno scatto verso qualcosa); se lo scatto non ha un nemico preciso, va sul nemico più vicino al punto d'arrivo dell'alleato |
| Passiva stadio 3 | **Turbine** (al posto di Occhio del ciclone, che allungava la Tempesta di aghi, ora di catalogo; Davide, 2026-12-03): al battito massimo, ogni Raffica spara un ago in più |
| Passiva stadio 3 | **Vento che resta**: il segno d'Aria che lascia sui nemici dura il doppio, per le reazioni della squadra |
| Statistiche (scala 1-5, 3 = media) | Potenza 3 · Velocità d'attacco 4 · Ricarica 3 · Area 2 · Portata 5 · Velocità di movimento 4 |
| Profilo di crescita | Cresce soprattutto in **Velocità d'attacco** e **Potenza** |
| Evoluzione | **Stadio 2:** al livello 5. **Stadio 3:** uccidere N nemici con Heartpiercer (per esempio 15), oppure comunque al livello 13 (riserva). Numeri segnaposto. **Evolve da solo** |

*Nel gioco, dal passo M4 delle mosse (2026-12-04), il colibrì ha i 4 posti: le firme arrivano allo stadio della scheda e a inizio run il giocatore sceglie 2 mosse del gruppo d'inizio nella schermata di scelta della squadra (dal passo M5; già scelte le prime 2); dal passo M6 le mosse a livello che hanno già un file si propongono alla prima pausa dopo il livello (impara, sostituisci una mossa di catalogo o rifiuta) e una firma che arriva coi posti pieni sceglie chi lascia il posto; dal passo M7 si contano gli obiettivi delle mosse da obiettivo che il gioco sa già contare (il prossimo è scritto sotto il mostro nell'HUD) e, raggiunto l'obiettivo, la mossa si propone alla pausa dopo se ha già un file; dal passo M8 la carta "mossa nuova" del level-up propone una mossa del gruppo d'inizio non scelta o della lista a livello (anche di livello più alto, non quelle da obiettivo) che il mostro non ha, anche coi posti pieni (allora si sceglie chi lascia il posto); dal passo M9 la carta di potenziamento del level-up fa crescere un numero di una mossa che ha (danno, area, gittata, ricarica o durata: solo quelli che la mossa ha; al massimo 3 tipi per mossa, ognuno fino a 3 volte, anche sulle firme; persi se la mossa è sostituita; pallini nella lista del Focus e nell'HUD); dal passo M10 la stessa carta può proporre anche un'alterazione di una mossa di catalogo (per ora Scambio, Stato più forte e Raffica, quelle scritte in `MOSSE.md`; una volta sola, conta nei 3 tipi; mai sulle firme); il resto della scheda (meccanica, passive nuove, gli altri obiettivi e le mosse ancora da scrivere) entra coi passi successivi del piano (`PIANO_MOSSE.md`).*

*Dal passo M13 (2026-12-04) nel gioco c'è **il battito**: va da 0 a 10; ogni ago della Raffica a segno lo fa salire di 0,5, e così ogni ago di **Needlestorm** (le altre mosse no); dopo 1,5 s senza aghi a segno cala di 2 al secondo. A battito pieno il colibrì attacca il 60% più in fretta e si muove il 50% più in fretta, in proporzione (gli scatti delle tecniche e di In formazione non cambiano). Si vede con un alone azzurro attorno a lui, che si accende, cresce e pulsa più in fretta con più battito, e nell'HUD e nella lista del Focus ("Battito 7/10"). **Wing Frenzy** lo porta al massimo (non è più un potenziamento a tempo e non colpisce); **Heartpiercer** lo spende tutto: danno x3 a battito pieno, in proporzione. **Turbine** al posto di Occhio del ciclone: al battito massimo ogni Raffica spara un ago in più. L'obiettivo "60 s in tutto col battito al massimo" si conta (Downdraft non ha ancora un file: arriva con M26). Numeri segnaposto.*

---

## 6. Fulmine — Lemure catta: Voltino, Ampero, Lampuro (riscritta col metodo delle mosse, 2026-12-03)

Aspetto: `LINEE_EVOLUTIVE.md`, sezione 6 (la coda ad anelli è una batteria che si accende di giallo stadio dopo stadio; stadio 1 palla di pelo seduta sulla coda, anelli spenti e una scintilla; stadio 2 a quattro zampe con la coda alzata, pelo ritto per l'elettricità statica, accesi gli anelli verso la punta; stadio 3 seduto dritto a braccia aperte come i lemuri che prendono il sole, coda come un'antenna tutta accesa con una palla di scintille: chiama il fulmine). Metodo delle mosse: `MOSSE.md`.

| Voce | Deciso |
| --- | --- |
| Nome | **Voltino** (stadio 1), **Ampero** (stadio 2), **Lampuro** (stadio 3). Cercati il 2026-12-02: nessun mostro con questi nomi trovato; la ricerca non è esaustiva |
| Elementi | **Solo Fulmine** (le 8 linee hanno un elemento solo) |
| Ruolo e zona | **Attorno.** Batteria della squadra: un misto di danno e potenziamenti agli alleati (Davide, 2026-12-02) |
| Movimento | **Stadi 1 e 2:** gira in tondo attorno al domatore. **Stadio 3:** si siede accanto al domatore a braccia aperte; quando il domatore si allontana lo raggiunge con un balzo e si risiede (Davide, 2026-12-02). Nel codice: l'orbita dell'Ondina; lo stadio 3 è nuovo |
| Attacco base | **Scintilla a catena con la batteria**: una scintilla colpisce il nemico più vicino e salta su altri due vicini; ogni colpo accende un po' la coda-batteria, e quando la batteria è piena (per esempio dopo 10 colpi) riempie un po' la barra del Focus (per esempio +10) e si svuota (numeri segnaposto; Davide, 2026-12-02). Nel codice: la bolla che rimbalza dell'Ondina, più il contatore della batteria (nuovo) |
| Meccanica | **La batteria**: la coda ad anelli si accende stadio dopo stadio e si carica con l'attacco base; piena, riempie un po' il Focus e si svuota (vedi l'attacco base). È il modello delle meccaniche di linea (`MOSSE.md`, sezione 8) |
| Stato | Le sue **tecniche** lasciano il **carico**, lo stato del Fulmine (`DESIGN.md`, Stati): il prossimo colpo che prende il nemico fa scattare una scarica ad area attorno a lui |
| Firma 1 (stadio 1) | **Blow a Fuse** (era *Scarica*; Fulmine, dalla scintilla in punta alla coda): svuota la batteria in un colpo solo; più è carica, più fa danno e più è grande l'area. Il giocatore sceglie se tenere la batteria per il Focus o scaricarla |
| Firma 2 (stadio 3) | **Stormcatcher** (era *Parafulmine*; Fulmine, dalla coda-antenna): per qualche secondo il lemure attira i fulmini su di sé; colpiscono i nemici attorno a lui e ogni colpo ricarica la batteria |
| Parti del corpo | Coda (la batteria, poi l'antenna); zampe |
| Mosse che può imparare | **Lista di apprendimento** (Davide, 2026-12-04; livelli e obiettivi segnaposto). Ha Blow a Fuse dallo stadio 1: con le 2 mosse d'inizio gli resta un posto libero, finché allo stadio 3 Stormcatcher ne prende uno. **La batteria** si carica anche coi colpi di **Forked Lightning**, che è la stessa scintilla a catena dell'attacco base; le altre mosse di catalogo non la caricano (Davide, 2026-12-04). **Gruppo d'inizio** (se ne scelgono 2): **Skybolt** (colpo su un punto, Fulmine: il Fulmine mirato di prima), **Forked Lightning** (catena, Fulmine: il Lampo a catena di prima), **Quick Charge** (potenziamento, Fulmine: la Scintilla a tutti di prima), **Static Pulse** (onda attorno a sé, Fulmine). **A livello:** 3 **Ball Lightning** (colpo su un punto, Fulmine: carica i nemici) · 6 **Whiplash** (coda) · 9 **Flash Step** (scatto, Fulmine) · 12 **Tail Sweep** (coda). **Da obiettivo:** caricare 50 nemici → **Thunderhead** · riempire la batteria 20 volte → **Overclock**. **Fuori:** le mosse delle zampe |
| Passiva stadio 1 | **Salto in più**: la scintilla dell'attacco base salta su un nemico in più |
| Passiva stadio 1 | **Voltaggio elevato**: con questa passiva la batteria piena dà il Focus ma resta piena; la prossima tecnica del lemure la svuota e fa +X% di danno, però la sua ricarica dura X% di più (X segnaposto) |
| Passiva stadio 2 | **Carica condivisa**: quando la batteria si svuota, gli altri mostri fanno +X% di danno per qualche secondo (numeri segnaposto) |
| Passiva stadio 2 | **Pelo statico**: i nemici vicino al lemure prendono una piccola scossa ogni secondo |
| Passiva stadio 3 | **Scarico continuo**: ogni X secondi scarica attorno a sé un cerchio di energia elettrica che fa danno e poi scompare (X segnaposto; Davide, 2026-12-02) |
| Passiva stadio 3 | **Occhio della tempesta** (legata alla batteria il 2026-12-03, perché il Temporale ora è di catalogo): quando la batteria è piena, gli altri mostri attaccano più in fretta, finché il lemure non la svuota |
| Statistiche (scala 1-5, 3 = media) | Potenza 3 · Velocità d'attacco 4 · Ricarica 4 · Area 3 · Portata 3 · Velocità di movimento 3 |
| Profilo di crescita | Cresce soprattutto in **Velocità d'attacco** e **Ricarica** |
| Evoluzione | **Stadio 2:** riempire la batteria N volte (per esempio 10), oppure comunque al livello 6 (riserva). **Stadio 3:** al primo All-Out Attack lanciato dopo il livello 10 (Davide, 2026-12-02): è il giocatore a scegliere il momento, lanciando l'All-Out. Numeri segnaposto |

*Nel gioco, dal passo M4 delle mosse (2026-12-04), il lemure ha i 4 posti: le firme arrivano allo stadio della scheda e a inizio run il giocatore sceglie 2 mosse del gruppo d'inizio nella schermata di scelta della squadra (dal passo M5; già scelte le prime 2); dal passo M6 le mosse a livello che hanno già un file si propongono alla prima pausa dopo il livello (impara, sostituisci una mossa di catalogo o rifiuta) e una firma che arriva coi posti pieni sceglie chi lascia il posto; dal passo M7 si contano gli obiettivi delle mosse da obiettivo che il gioco sa già contare (il prossimo è scritto sotto il mostro nell'HUD) e, raggiunto l'obiettivo, la mossa si propone alla pausa dopo se ha già un file; dal passo M8 la carta "mossa nuova" del level-up propone una mossa del gruppo d'inizio non scelta o della lista a livello (anche di livello più alto, non quelle da obiettivo) che il mostro non ha, anche coi posti pieni (allora si sceglie chi lascia il posto); dal passo M9 la carta di potenziamento del level-up fa crescere un numero di una mossa che ha (danno, area, gittata, ricarica o durata: solo quelli che la mossa ha; al massimo 3 tipi per mossa, ognuno fino a 3 volte, anche sulle firme; persi se la mossa è sostituita; pallini nella lista del Focus e nell'HUD); dal passo M10 la stessa carta può proporre anche un'alterazione di una mossa di catalogo (per ora Scambio, Stato più forte e Raffica, quelle scritte in `MOSSE.md`; una volta sola, conta nei 3 tipi; mai sulle firme); il resto della scheda (meccanica, passive nuove, gli altri obiettivi e le mosse ancora da scrivere) entra coi passi successivi del piano (`PIANO_MOSSE.md`).*

*Dal passo M11 (2026-12-04) nel gioco ci sono le due firme: **Blow a Fuse** dallo stadio 1 (svuota la batteria; con la batteria vuota è una piccola scarica attorno a lui, piena fa 3,5 volte il danno in un cerchio grande il doppio) e **Stormcatcher** allo stadio 3 (per 4 s 12 fulmini cadono sul lemure e da lì saltano sui nemici attorno a lui; ogni nemico preso carica la batteria di 1). **Forked Lightning** carica la batteria di 1 per ogni nemico della catena. **Occhio della tempesta** è legata alla batteria piena: con questa passiva la batteria piena dà il Focus e resta piena (come con Voltaggio elevato), e finché resta piena gli altri mostri attaccano più in fretta; la svuota solo Blow a Fuse. Numeri segnaposto.*

---

## 7. Metallo — Tartaruga alligatore cyborg: Ferruga, Elmuga, Fortezzuga (riscritta col metodo delle mosse, 2026-12-03)

Aspetto: `LINEE_EVOLUTIVE.md`, sezione 7 (una tartaruga alligatore che diventa macchina; sempre a terra a quattro zampe, cresce in peso e in metallo; stadio 1 tonda e piccola con un bullone, becco a uncino ed esca a verme sulla lingua; stadio 2 lunga e bassa, pinne d'acciaio alte, testa in un elmo con un solo occhio meccanico, coda lunga a segmenti; stadio 3 cupola enorme di punte, mascella a tagliola spalancata, esca-luce su un cavo, pistoni sulle zampe; luci bianche). La tartaruga alligatore vera attira i pesci muovendo l'esca sulla lingua a bocca aperta. Metodo delle mosse: `MOSSE.md`.

| Voce | Deciso |
| --- | --- |
| Nome | **Ferruga** (stadio 1), **Elmuga** (stadio 2), **Fortezzuga** (stadio 3). Cercati il 2026-12-02: nessun mostro con questi nomi trovato; la ricerca non è esaustiva |
| Elementi | **Solo Metallo** (le 8 linee hanno un elemento solo) |
| Ruolo e zona | **Campo.** L'esca e il morso: attira i nemici verso di sé con l'esca, togliendoli dal domatore, e li morde con la tagliola, con colpi lenti ma enormi (Davide, 2026-12-02) |
| Movimento | **Stadi 1 e 2:** cammina lentamente verso l'orda, senza attirare nessuno: negli stadi 1 e 2 l'esca arriva dalle tecniche. **Stadio 3, Luce esca:** cammina come prima, ma ogni tanto si ferma per X secondi e con l'esca-luce **attira davvero** i nemici vicini verso di sé; lo fa da sola, non è una tecnica (numeri segnaposto; Davide, 2026-12-02) |
| Attacco base | **Morso ad arco**: morde davanti a sé in un cono ampio ma corto, prendendo più nemici insieme (Davide, 2026-12-02). Nel codice: il cono della vecchia Salamandra, più largo e più corto |
| Meccanica | **L'esca** (Davide, 2026-12-03): attira i nemici verso di lei, lontano dal domatore; i nemici attirati sono **all'amo** (per qualche secondo; segnaposto). L'esca vera arriva **solo allo stadio 3**, con la Luce esca del movimento; agli stadi 1 e 2 un nemico è all'amo solo se l'ha presa una tagliola |
| Stato | Le sue **tecniche** lasciano l'**armatura rotta**, lo stato del Metallo (`DESIGN.md`, Stati): il nemico prende più danno da tutti per qualche secondo. Il sanguinamento è stato tolto |
| Firma 1 (stadio 1) | **Bear Trap** (era *Tagliola*; Metallo, dal becco a uncino): si mira un punto vicino a lei e una tagliola viene lanciata lì; resta X secondi se nessuno la calpesta. Il primo nemico che la calpesta resta inchiodato finché la tagliola lo tiene, prende l'armatura rotta ed è **all'amo**; scatta più forte su chi era già all'amo. Al massimo 3 tagliole a terra (numeri segnaposto) |
| Firma 2 (stadio 1) | **Clamp Down** (era *Azzannata*; Metallo, dal becco a uncino): un morso singolo enorme davanti a sé, con **danno enorme sui nemici all'amo** (al posto del danno doppio sui nemici a terra; 2026-12-03) |
| Parti del corpo | Morso (becco a uncino, poi la mascella a tagliola); corpo e guscio (guscio rivettato, poi la cupola di punte); zampe (coi pistoni allo stadio 3) |
| Mosse che può imparare | **Lista di apprendimento** (Davide, 2026-12-04; livelli e obiettivi segnaposto). Ha le due firme dallo stadio 1: con le 2 mosse d'inizio parte coi 4 posti pieni, e ogni mossa nuova ne sostituisce una. **All'amo** mettono solo Bear Trap e, dallo stadio 3, la Luce esca: le trappole di catalogo no (Davide, 2026-12-04). **Gruppo d'inizio** (se ne scelgono 2): **Battering Ram** (corpo e guscio: la Carica d'acciaio di prima), **Caltrops** (trappola, Metallo), **Hedgehog** (barriera, Metallo: il Dominio minerale di prima), **Can Opener** (colpo singolo, Metallo: prepara Clamp Down). **A livello:** 3 **Chomp** (morso: più danno su chi ha l'armatura rotta) · 6 **Ironclad** (protezione, Metallo: la corazza) · 9 **Bayonet Charge** (scatto, Metallo) · 12 **Railshot** (linea lunga, Metallo). **Da obiettivo:** 30 nemici presi dalle tagliole → **Tripwire** · 50 nemici all'amo morsi da Clamp Down → **Coup de Grâce**. **Fuori:** Snap (il morso ad arco è il suo attacco base), Parry e Bodyguard (sta verso l'orda, lontano dal domatore), le mosse delle zampe |
| Passiva stadio 1 | **Più tagliole**: può tenere 5 tagliole a terra invece di 3 |
| Passiva stadio 1 | **Guscio a punte**: i nemici che la toccano prendono danno |
| Passiva stadio 2 | **Esca nelle tagliole** (al posto di Carica e tagliola, che usava la Carica d'acciaio, ora di catalogo; Davide, 2026-12-03): ogni tagliola a terra attira un poco i nemici vicini, come una piccola esca |
| Passiva stadio 2 | **Tagliola ampia** (nome provvisorio): quando una tagliola scatta, afferra tutti i nemici in una zona attorno a sé, non uno solo (Davide, 2026-12-02; grandezza della zona segnaposto) |
| Passiva stadio 3 | **Panico** (tenuta il 2026-12-03: il terrore può arrivare da qualunque mossa di controllo): i nemici terrorizzati prendono più danno da tutta la squadra mentre scappano (quanto, segnaposto) |
| Passiva stadio 3 | **Pestone finale**: quando la Luce esca si spegne, batte i pistoni e stordisce per un attimo tutti i nemici attorno a sé |
| Statistiche (scala 1-5, 3 = media) | Potenza 5 · Velocità d'attacco 2 · Ricarica 3 · Area 3 · Portata 1 · Velocità di movimento 1 |
| Profilo di crescita | Cresce soprattutto in **Potenza** e **Area** |
| Evoluzione | **Stadio 2:** al livello 5. **Stadio 3:** al livello 12. Numeri segnaposto. **Evolve da sola** |

*Nel gioco, dal passo M4 delle mosse (2026-12-04), la tartaruga ha i 4 posti: le firme arrivano allo stadio della scheda e a inizio run il giocatore sceglie 2 mosse del gruppo d'inizio nella schermata di scelta della squadra (dal passo M5; già scelte le prime 2); dal passo M6 le mosse a livello che hanno già un file si propongono alla prima pausa dopo il livello (impara, sostituisci una mossa di catalogo o rifiuta) e una firma che arriva coi posti pieni sceglie chi lascia il posto; dal passo M7 si contano gli obiettivi delle mosse da obiettivo che il gioco sa già contare (il prossimo è scritto sotto il mostro nell'HUD) e, raggiunto l'obiettivo, la mossa si propone alla pausa dopo se ha già un file; dal passo M8 la carta "mossa nuova" del level-up propone una mossa del gruppo d'inizio non scelta o della lista a livello (anche di livello più alto, non quelle da obiettivo) che il mostro non ha, anche coi posti pieni (allora si sceglie chi lascia il posto); dal passo M9 la carta di potenziamento del level-up fa crescere un numero di una mossa che ha (danno, area, gittata, ricarica o durata: solo quelli che la mossa ha; al massimo 3 tipi per mossa, ognuno fino a 3 volte, anche sulle firme; persi se la mossa è sostituita; pallini nella lista del Focus e nell'HUD); dal passo M10 la stessa carta può proporre anche un'alterazione di una mossa di catalogo (per ora Scambio, Stato più forte e Raffica, quelle scritte in `MOSSE.md`; una volta sola, conta nei 3 tipi; mai sulle firme); il resto della scheda (meccanica, passive nuove, gli altri obiettivi e le mosse ancora da scrivere) entra coi passi successivi del piano (`PIANO_MOSSE.md`).*

*Dal passo M15 (2026-12-04) nel gioco c'è **all'amo**: un nemico preso da **Bear Trap** resta all'amo per 5 s (oltre a restare inchiodato e con l'armatura rotta; il sanguinamento non c'è più dal passo M19); dallo stadio 3 chi è tirato dalla **Luce esca** è all'amo finché la luce lo tira e per 4 s dopo. Le trappole di catalogo (Caltrops) non mettono all'amo. Su chi è all'amo **Bear Trap** scatta più forte (x2,5) e **Clamp Down** morde con danno enorme (x4; non fa più il doppio su chi è a terra). Si vede con una tessera tonda arancione sotto i piedi del nemico (le tessere quadrate sono gli stati degli elementi). **Esca nelle tagliole** ha preso il posto di Carica e tagliola: i nemici entro 3 da una sua tagliola camminano verso la tagliola invece che verso il domatore, e così ci finiscono dentro. L'obiettivo "50 nemici all'amo morsi da Clamp Down" (Coup de Grâce) si conta (Coup de Grâce non ha ancora un file). Numeri segnaposto.*

*Dal passo M23 (2026-12-05) **Hedgehog** è una barriera: un anello di spuntoni d'acciaio attorno alla tartaruga (raggio 2,5, vita 100, 6 s) che resta dove nasce; spuntando colpisce chi è dentro (danno e armatura rotta), che esce spinto fuori; chi arriva si ferma e lo colpisce, e a ogni colpo prende danno e armatura rotta. Non terrorizza più chi è vicino a chi muore. Alterazioni: scoppia quando i nemici lo rompono (Finale), ferisce il doppio con metà vita (Scambio), armatura rotta doppia (Stato più forte). Numeri segnaposto.*

---

## 8. Corruzione — Tasso degli occhi: Demonasso, Tessonasso, Rampasso (riscritta col metodo delle mosse, 2026-12-03)

Aspetto: `LINEE_EVOLUTIVE.md`, sezione 8 (un tasso col pelo grigio scuro e la striscia del muso rosa acceso, su cui si aprono occhi in più: stadio 1 cucciolo tondo con un occhio chiuso sulla fronte; stadio 2 tasso tozzo a quattro zampe, l'occhio aperto e altri sulle strisce della faccia, artigli da scavo; stadio 3 tasso grande in piedi sulle zampe dietro, bocca mostruosa spalancata, artigli enormi, tre occhi in più sulla faccia). Il tasso vero vive in tane che passano da una generazione all'altra. Metodo delle mosse: `MOSSE.md`.

| Voce | Deciso |
| --- | --- |
| Nome | **Demonasso** (stadio 1), **Tessonasso** (stadio 2), **Rampasso** (stadio 3). Cercati il 2026-12-03: nessun mostro con questi nomi trovato; la ricerca non è esaustiva |
| Elementi | **Solo Corruzione** (le 8 linee hanno un elemento solo) |
| Ruolo e zona | **Campo.** La bestia: entra nell'orda e sbrana, con artigli enormi e (allo stadio 3) la bocca mostruosa; tanto danno da vicino. Corrompe i nemici nella mischia: non fa knockdown, compensa col danno (Davide, 2026-12-02) |
| Movimento | **Zig-zag**: attraversa il Campo da un lato all'altro cambiando altezza (Davide, 2026-12-02). Nel codice: il movimento della vecchia Salamandra |
| Attacco base | **Graffi rapidi**: una raffica di graffi veloci sul nemico più vicino; ogni colpo lo corrompe (Davide, 2026-12-02). Nel codice: un colpo ravvicinato ripetuto (da fare) |
| Bersagli | Come ogni mostro di Corruzione (`DESIGN.md`, Elementi): con i graffi non torna su un nemico già corrotto se ne ha altri vicini, ma passa al prossimo (Davide, 2026-12-03). Anche la fame va verso i nemici non ancora corrotti (Davide, 2026-12-03) |
| Meccanica | **La fame** (Davide, 2026-12-03): sale col tempo (si vede) e cala quando sbrana. Più è affamato, più fa danno; ma da molto affamato **esce dalla sua zona e insegue i nemici non ancora corrotti, dovunque**, lasciando scoperto il domatore. È a doppio taglio, come tutto ciò che è Corruzione (numeri segnaposto) |
| Stato | Le sue **tecniche** lasciano il **corrotto**, lo stato della Corruzione (`DESIGN.md`, Stati): prende più danno dalla squadra ma fa più danno al domatore. I graffi dell'attacco base lasciano il segno della Corruzione, come ogni colpo |
| Firma 1 (stadio 1) | **Third Eye** (era *L'occhio si apre*; Corruzione, dall'occhio sulla fronte): l'occhio si spalanca per un attimo e i nemici in un cono davanti a lui diventano **terrorizzati** (scappano e non attaccano). Non fa danno. **Vede le prede: fa salire la fame di colpo** (Davide, 2026-12-03). Serve anche per evolvere allo stadio 2 |
| Firma 2 (stadio 2) | **Ravage** (era *Artigliata*; Corruzione, dagli artigli da scavo): un colpo d'artigli che squarcia il terreno davanti a sé in un'area e lascia il **corrotto** (al posto del sanguinamento). **Sazia la fame**: più fame aveva, più danno fa, poi la fame cala del tutto (Davide, 2026-12-03) |
| Parti del corpo | Occhi (uno chiuso sulla fronte allo stadio 1, poi altri sulle strisce); artigli e zampe; morso (la bocca mostruosa allo stadio 3) |
| Mosse che può imparare | **Lista di apprendimento** (Davide, 2026-12-04; livelli e obiettivi segnaposto). Ha Third Eye dallo stadio 1: con le 2 mosse d'inizio gli resta un posto libero, finché allo stadio 2 Ravage ne prende uno. **La fame** cala un po' anche coi morsi di **Chomp**; le altre mosse di catalogo non la fanno calare (Ravage la sazia del tutto; Davide, 2026-12-04). **Gruppo d'inizio** (se ne scelgono 2): **Grave Burst** (colpo su un punto, Corruzione: il Raggio dal sottosuolo di prima), **Miasma** (cono, Corruzione), **Rend** (artigli), **Chomp** (morso: il Morso sul corrotto di prima). **A livello:** 3 **Contagion** (catena, Corruzione) · 6 **Blight** (area che resta, Corruzione) · 9 **Evil Eye** (occhi: il corrotto dura il doppio) · 12 **Bloodlust** (potenziamento a costo, Corruzione). **Da obiettivo:** saziare la fame quando è al massimo 10 volte → **Wither** · corrompere 200 nemici → **Shadow Brood**. **Fuori:** Flurry (i graffi a raffica sono il suo attacco base), Snap (il suo morso forte è Chomp), False Idol (insegue, non attira), Eye Beam e Borrowed Time (per tenerlo sulla mischia) |
| Passiva stadio 1 | **Stomaco senza fondo** (al posto di Ghiottone, che era lo stesso schema di Brivido; Davide, 2026-12-04): la fame sale il doppio più in fretta. Più fame vuol dire più danno, ma esce prima dalla sua zona: a doppio taglio, come la Corruzione |
| Passiva stadio 1 | **Brivido**: i nemici terrorizzati prendono più danno dai suoi graffi mentre scappano |
| Passiva stadio 2 | **Divorare**: ogni nemico corrotto ucciso dal tasso gli dà graffi più veloci per qualche secondo; l'effetto si somma (numeri segnaposto) |
| Passiva stadio 2 | **Bava corrotta** (al posto di Sangue cattivo, che usava il sanguinamento, tolto; Davide, 2026-12-03): quando è molto affamato, i nemici che graffia restano corrotti il doppio del tempo |
| Passiva stadio 3 | **Morso mostruoso**: ogni quattro graffi, il quinto è un morso enorme che colpisce ad area davanti a lui |
| Passiva stadio 3 | **Occhi sulle strisce** (al posto di Ruggito, che era uno schema comune; Davide, 2026-12-04): quando usa Third Eye si aprono anche gli occhi sulle strisce, e il cono diventa un cerchio tutto attorno a lui |
| Statistiche (scala 1-5, 3 = media) | Potenza 4 · Velocità d'attacco 5 · Ricarica 3 · Area 2 · Portata 1 · Velocità di movimento 4 |
| Profilo di crescita | Cresce soprattutto in **Velocità d'attacco** e **Potenza** |
| Evoluzione | **Stadio 2:** terrorizzare N nemici con l'occhio (per esempio 50), oppure comunque al livello 6 (riserva; Davide, 2026-12-03). **Stadio 3:** uccidere N nemici corrotti (per esempio 150), oppure comunque al livello 12 (riserva). Numeri segnaposto. **Evolve da solo** |

*Nel gioco, dal passo M4 delle mosse (2026-12-04), il tasso ha i 4 posti: le firme arrivano allo stadio della scheda e a inizio run il giocatore sceglie 2 mosse del gruppo d'inizio nella schermata di scelta della squadra (dal passo M5; già scelte le prime 2); dal passo M6 le mosse a livello che hanno già un file si propongono alla prima pausa dopo il livello (impara, sostituisci una mossa di catalogo o rifiuta) e una firma che arriva coi posti pieni sceglie chi lascia il posto; dal passo M7 si contano gli obiettivi delle mosse da obiettivo che il gioco sa già contare (il prossimo è scritto sotto il mostro nell'HUD) e, raggiunto l'obiettivo, la mossa si propone alla pausa dopo se ha già un file; dal passo M8 la carta "mossa nuova" del level-up propone una mossa del gruppo d'inizio non scelta o della lista a livello (anche di livello più alto, non quelle da obiettivo) che il mostro non ha, anche coi posti pieni (allora si sceglie chi lascia il posto); dal passo M9 la carta di potenziamento del level-up fa crescere un numero di una mossa che ha (danno, area, gittata, ricarica o durata: solo quelli che la mossa ha; al massimo 3 tipi per mossa, ognuno fino a 3 volte, anche sulle firme; persi se la mossa è sostituita; pallini nella lista del Focus e nell'HUD); dal passo M10 la stessa carta può proporre anche un'alterazione di una mossa di catalogo (per ora Scambio, Stato più forte e Raffica, quelle scritte in `MOSSE.md`; una volta sola, conta nei 3 tipi; mai sulle firme); il resto della scheda (meccanica, passive nuove, gli altri obiettivi e le mosse ancora da scrivere) entra coi passi successivi del piano (`PIANO_MOSSE.md`).*

*Dal passo M17 (2026-12-05) nel gioco c'è **la fame**: va da 0 a 10, sale di 0,4 al secondo di gioco (Stomaco senza fondo: il doppio) e cala di 1 per ogni nemico che sbrana (ucciso dai suoi graffi o dal Morso mostruoso; non le uccisioni delle mosse). Fino a +50% di danno a fame piena, coi graffi e con le tecniche. Da 8 in su è molto affamato: esce dal Campo e insegue il nemico non corrotto (lo stato) più vicino, dovunque, il 30% più veloce, e si ferma a tiro dei graffi; se sono tutti corrotti torna nel Campo; smette quando la fame scende sotto 4. **Third Eye** la fa salire di 4, **Chomp** la cala di 3 per ogni morso, **Ravage** la sazia del tutto (danno fino a x3 a fame piena, poi zero; lascia il corrotto, non più il sanguinamento). **Bava corrotta** al posto di Sangue cattivo: molto affamato, i graffi lasciano il corrotto per 8 s (il doppio dei 4 s della Corruzione). **Occhi sulle strisce** al posto di Ruggito: Third Eye diventa un cerchio tutto attorno a lui, grande quanto la gittata del cono. L'obiettivo "saziare 10 volte al massimo" → Wither si conta (Wither non ha ancora un file). Si vede con "Fame 7/10" nell'HUD e nella lista del Focus, e con un bagliore rosa sugli occhi che cresce con la fame e pulsa mentre insegue. Numeri segnaposto.*

*Dal passo M21 (2026-12-05) **Evil Eye** (livello 9) è nel gioco: uno sguardo su un nemico solo, che in mano al tasso (occhi di Corruzione) lo lascia corrotto il doppio (8 s); come carte di potenziamento "anche un secondo nemico", "stato triplo, ricarica doppia" e "stato triplo da prima della raffica". Numeri segnaposto.*

*Dal passo M22 (2026-12-05) le carte di potenziamento propongono anche le alterazioni di **Rend** (artigli di Corruzione): la Forma del cono, che lo fa diventare un cerchio attorno al tasso, più corto. Numeri segnaposto.*

---

# Il secondo giro: i mostri con due elementi

Le 8 linee di `LINEE_EVOLUTIVE.md`, sezioni 9-16: disegni fatti il 2026-12-02, **due elementi fin dall'inizio** (il primo è quello dell'attacco base). Davide ha deciso il 2026-12-04 di scriverne le schede, una alla volta, col metodo delle mosse, partendo dalla falena. La falena l'ha decisa Davide voce per voce; le altre 7 (sezioni 10-16) le ha scritte Claude tutte insieme il 2026-12-04 come bozza, su richiesta di Davide, e **Davide le ha approvate** lo stesso giorno dopo averle lette (in fondo, "Il secondo giro: cosa resta aperto").

| Elementi | Linea | Nomi (stadi 1, 2, 3) | Zona | Ruolo |
| --- | --- | --- | --- | --- |
| Corruzione / Fuoco | Falena dell'uomo-falena | Lumarva, Crisalume, Nefalena | Perimetro | La sentinella del presagio |
| Fuoco / Metallo | Scarabeo cacciaincendi | Bracolo, Fornacio, Gigliofuso | Campo | Il cacciaincendi |
| Acqua / Fulmine | Barracuda-railgun | Bobinotto, Silurago, Rotaiodonte | Perimetro | Il cannone |
| Terra / Aria | Sfinge | Scolpino, Arenigma, Erosfinge | Attorno | La guardiana dell'enigma |
| Natura / Corruzione | Coniglio dalla maschera | Corteccino, Ghignello, Ghignaspina | Attorno | L'amico immaginario |
| Aria / Natura | Leone dente di leone | Gemmaleo, Soffileo, Tarassaleone | Perimetro | Il seminatore |
| Fulmine / Terra | Lombrico-folgorite | Lombrillo, Vetrolombro, Folgoverme | Attorno | Il verme dei passi |
| Metallo / Acqua | Squalo martello-incudine | Martellotto, Turbomaglio, Incudone | Campo | Il maglio |

Per loro le mosse del corpo prendono l'elemento della parte come si vede nel disegno (`MOSSE.md`, Catalogo del corpo), e possono imparare le mosse dei cataloghi di tutti e due gli elementi (`DESIGN.md`, I mostri).

## 9. Corruzione / Fuoco — Falena dell'uomo-falena (fatta, 2026-12-04)

Aspetto: `LINEE_EVOLUTIVE.md`, sezione 9 (stadio 1 bruco con una candela accesa sulla testa e due grandi occhi rosa; stadio 2 bozzolo chiuso e fermo, gli occhi che guardano da una crepa e una fiammella in cima come uno stoppino; stadio 3 umanoide alto con due enormi occhi rosa e grandi ali di fuoco, con un occhio finto su ognuna). Dalla leggenda del Mothman, che si diceva annunciasse le disgrazie.

| Voce | Deciso |
| --- | --- |
| Nome | **Lumarva** (stadio 1, da "lume" + "larva"), **Crisalume** (stadio 2, da "crisalide" + "lume"), **Nefalena** (stadio 3, da "nefasto" + "falena") (Davide, 2026-12-04). Cercati il 2026-12-04: nessun mostro con questi nomi trovato; il più vicino a Nefalena è Nephalem, la stirpe degli eroi di Diablo III (suono vicino, senso diverso: tenuto da Davide). La ricerca non è esaustiva: i wiki di Pokémon, Temtem, Coromon e Cassette Beasts da qui non si aprono |
| Elementi | **Corruzione** (primo: l'attacco base) e **Fuoco**, in tutti e tre gli stadi |
| Ruolo e zona | **Perimetro. La sentinella del presagio:** sta lontano, sul bordo dove entra l'orda, guarda e segna i nemici prima che arrivino (Davide, 2026-12-04) |
| Movimento | **Stadio 1:** striscia piano lungo il bordo, verso il lato con più nemici. **Stadio 2:** il bozzolo sta fermo, piantato dove l'orda entra; ogni tanto si ripianta in un altro punto del bordo. **Stadio 3:** vola lungo il bordo, veloce, planando (Davide, 2026-12-04) |
| Attacco base | **Occhiata:** gli occhi rosa si accendono e colpiscono a distanza il nemico più vicino a lei. Corruzione, poco danno, lascia solo il segno. Come ogni mostro di Corruzione non torna su un nemico già corrotto se ne ha altri (`DESIGN.md`, Elementi) (Davide, 2026-12-04) |
| Meccanica | **Il presagio** (Davide, 2026-12-04): l'Occhiata mette un **presagio** sui nemici, che si vede come un piccolo occhio rosa sopra di loro. Non è uno stato: è la meccanica della linea, come l'"all'amo" della tartaruga. Le firme lo **fanno avverare** (per esempio i nemici col presagio prendono fuoco tutti insieme). La scelta del giocatore: aspettare di segnarne tanti, o farlo avverare subito |
| Stato | Ogni tecnica lascia lo stato del suo elemento: il **corrotto** (Corruzione) o la **bruciatura che cresce** (Fuoco) |
| Firma 1 (stadio 1) | **Doomlight** (Fuoco, dalla candela sulla testa; Davide, 2026-12-04): senza mira; la fiammella si alza e **tutti i nemici col presagio prendono fuoco insieme**, dovunque siano. **Spende tutto il presagio** |
| Firma 2 (stadio 3) | **Harbinger** (Corruzione, dalle ali di fuoco con gli occhi finti; Davide, 2026-12-04): apre le ali e per qualche secondo **ogni nemico in un cono grande davanti a lei prende il presagio**, e intanto il corrotto. **Sparge il presagio senza spenderlo**. Diversa dai coni di Transfix (stordisce) e Third Eye (terrorizza): segna e basta. Allo stadio 2 (il bozzolo) non arriva nessuna firma |
| Parti del corpo | **Occhi** (tutti gli stadi; **Corruzione**: rosa che brillano); **ali** (stadio 3; **Fuoco**: ali di fuoco). La candela e le antenne non sono parti del catalogo; il corpo del bruco e il bozzolo restano fuori (le mosse di "Corpo e guscio" corrono e scattano, il bozzolo sta fermo) (Davide, 2026-12-04) |
| Mosse che può imparare | **Lista di apprendimento** (Davide, 2026-12-04; livelli e obiettivi segnaposto). Ha Doomlight dallo stadio 1: con le 2 mosse d'inizio le resta un posto libero, finché allo stadio 3 Harbinger ne prende uno. Sta al bordo: mosse che arrivano lontano. **Il presagio** lo mette anche **Evil Eye** (uno sguardo su un nemico solo, come l'Occhiata); le altre mosse di catalogo no. **Gruppo d'inizio** (se ne scelgono 2): **Flare** (colpo su un punto, Fuoco), **Lava Flow** (linea che resta, Fuoco: un muro di fuoco dove entra l'orda), **Contagion** (catena, Corruzione), **Evil Eye** (occhi, Corruzione). **A livello:** 3 **Grave Burst** (colpo su un punto, Corruzione) · 6 **Fan the Flames** (cono, Fuoco: fa crescere la bruciatura prima di Doomlight) · 9 **Flame Lance** (linea lunga, Fuoco) · 12 **Wing Buffet** (ali, Fuoco; solo con le ali, allo stadio 3). **Da obiettivo:** far avverare 100 presagi con Doomlight → **Wildfire** · far prendere fuoco a 20 nemici con un solo Doomlight → **Powder Keg** · corrompere 150 nemici → **Wither**. **Fuori:** Hot Hop e Blaze Trail (non salta né scatta), Hot Breath e Miasma (coni corti: dal bordo non arrivano), Blight, False Idol, Shadow Brood, Bloodlust e Borrowed Time (per tenerla su segnare e far bruciare), Eye Beam (il suo sguardo è l'Occhiata), Feather Dart (le ali sono di fuoco, non di piume) |
| Passiva stadio 1 | **Presagio contagioso** (Davide, 2026-12-04): quando muore un nemico col presagio, il presagio passa al nemico più vicino |
| Passiva stadio 1 | **Malaugurio** (Davide, 2026-12-04; schema "più danno ai nemici in uno stato", allargato al presagio, che non è uno stato): i nemici col presagio prendono più danno da tutta la squadra (quanto, segnaposto) |
| Passiva stadio 2 | **Veglia** (Davide, 2026-12-04): più a lungo il bozzolo resta nello stesso punto, più spesso parte l'Occhiata; quando si ripianta ricomincia da capo |
| Passiva stadio 2 | **Sentinella** (Davide, 2026-12-04; schema "ogni X secondi un effetto attorno a sé"): ogni X secondi tutti i nemici vicino a lei prendono il presagio |
| Passiva stadio 3 | **Profezia** (Davide, 2026-12-04): se un Doomlight dà fuoco ad almeno N nemici, si ricarica della metà |
| Passiva stadio 3 | **Occhi sulle ali** (Davide, 2026-12-04): l'Occhiata parte anche dagli occhi finti delle ali e colpisce 3 nemici diversi alla volta. Niente disegni nuovi (gli occhi finti sono nello sprite dello stadio 3), ma l'effetto dell'Occhiata deve partire da tre punti |
| Statistiche (scala 1-5, 3 = media) | Potenza 2 · Velocità d'attacco 4 · Ricarica 3 · Area 3 · Portata 5 · Velocità di movimento 2 (Davide, 2026-12-04). Il volo veloce dello stadio 3 arriva col salto di statistiche dell'evoluzione |
| Profilo di crescita | Cresce soprattutto in **Ricarica** e **Potenza**: le Occhiate partono già spesso, a crescere è Doomlight, che fa avverare il presagio (Davide, 2026-12-04) |
| Evoluzione | **Stadio 2** (diventa bozzolo): mettere il presagio a N nemici (per esempio 100), oppure comunque al livello 6 (riserva). **Stadio 3** (il bozzolo si apre): quando compare il primo élite dopo il livello 10, oppure comunque al livello 12 (riserva): come il Mothman, appare prima della disgrazia. Finché gli élite non sono nel gioco vale solo la riserva. Numeri segnaposto. **Evolve da sola** (Davide, 2026-12-04). Non usa i presagi fatti avverare con Doomlight: sono già gli obiettivi di Wildfire e Powder Keg |

## 10. Fuoco / Metallo — Scarabeo cacciaincendi (fatta, 2026-12-04)

> Scritta da Claude il 2026-12-04 come bozza, su richiesta di Davide; **approvata da Davide il 2026-12-04** dopo averla letta. I numeri sono segnaposto; i nomi (mostri e firme) sono da controllare contro gli altri giochi.

Aspetto: `LINEE_EVOLUTIVE.md`, sezione 10 (stadio 1 tondo, guscio d'acciaio scuro, due macchie arancio sui fianchi, i sensori del calore; stadio 2 alto sulle zampe, bordi della corazza roventi; stadio 3 elitre alzate di lato, ali di metallo arroventato, una fiamma a giglio sulla schiena). Lo scarabeo dei fuochi vero sente gli incendi da lontano e ci corre dentro. Il racconto: sente un incendio, ci corre dentro e si scalda, dopo l'incendio fiorisce.

| Voce | Deciso |
| --- | --- |
| Nome | **Bracolo** (stadio 1, da "brace"), **Fornacio** (stadio 2, da "fornace"), **Gigliofuso** (stadio 3, da "giglio" + "fuso", il metallo fuso). Cercati il 2026-12-04 con una ricerca sola per i tre nomi: niente trovato; da ricercare uno per uno, e la ricerca non arriva ai wiki di Pokémon, Temtem, Coromon e Cassette Beasts |
| Elementi | **Fuoco** (primo: l'attacco base) e **Metallo**, in tutti e tre gli stadi |
| Ruolo e zona | **Campo. Il cacciaincendi:** non sta in un punto, va dove bruciano i nemici. Diverso dal furetto (Fuoco, Campo), che si muove coi suoi scatti: lo scarabeo va dove i fuochi li ha accesi la squadra |
| Movimento | **Stadio 1:** cammina piano verso il nemico che brucia più vicino; se non brucia nessuno, va verso l'orda. **Stadio 2:** corre veloce verso il punto dove bruciano più nemici. **Stadio 3:** con le elitre aperte fa brevi voli da un fuoco all'altro |
| Attacco base | **Vampa:** la corazza butta fuori calore in un piccolo cerchio attorno a sé. Fuoco, danno medio, portata corta (sta dentro i fuochi) |
| Meccanica | **Il calore:** la corazza si scalda quando lo scarabeo sta vicino a nemici che bruciano, chiunque li abbia accesi; lontano dai fuochi si raffredda piano. Si vede sullo sprite: i sensori, poi i bordi della corazza, poi le giunture si accendono. **Più calore, più grande la Vampa.** Le firme lo riempiono o lo spendono. La scelta del giocatore: **dove accende i fuochi** (con qualunque mostro) decide dove va lo scarabeo; e se spendere il calore o tenerlo per una Vampa grande |
| Stato | Ogni tecnica lascia lo stato del suo elemento: la **bruciatura che cresce** (Fuoco) o l'**armatura rotta** (Metallo) |
| Firma 1 (stadio 1) | **Heatseeker** (*Cercacalore*; Metallo, dai sensori del calore): senza mira; lo scarabeo si lancia sul nemico che ha la bruciatura più grande, dovunque sia, e ci sbatte contro con la corazza d'acciaio: danno e **armatura rotta** a lui e a chi gli sta attorno. Poi **assorbe la bruciatura** dei nemici attorno (la toglie) e la trasforma in calore. La scelta: lasciar bruciare i nemici, o raccogliere il fuoco per lo scarabeo |
| Firma 2 (stadio 3) | **Fire Lily** (*Giglio di fuoco*; Fuoco, dalla fiamma a giglio sulla schiena): **spende tutto il calore**; il giglio sboccia e un'ondata di fuoco esce tutt'attorno: più calore, più grande e più forte. Ogni nemico colpito prende la **bruciatura** già cresciuta, come se bruciasse da tempo. Diversa da Wildfire (un cerchio che resta e si allarga): è un colpo solo, subito |
| Parti del corpo | **Corpo e guscio** (tutti gli stadi; **Metallo**: il guscio d'acciaio); **ali** (stadio 3; **Fuoco**: metallo arroventato). Le antenne e le zampe restano fuori (le zampe sono tante e sottili, non artigli); niente morso e niente coda |
| Mosse che può imparare | Ha Heatseeker dallo stadio 1: con le 2 mosse d'inizio gli resta un posto libero, finché allo stadio 3 Fire Lily ne prende uno. Sta dentro i fuochi: mosse corte e mosse che accendono. **Gruppo d'inizio** (se ne scelgono 2): **Hot Breath** (cono corto, Fuoco), **Blaze Trail** (scatto che lascia fuoco: si apre la strada), **Can Opener** (Metallo: prepara l'armatura rotta), **Battering Ram** (corpo e guscio, Metallo). **A livello:** 3 **Lava Flow** (linea che resta: un fuoco dove andare) · 6 **Fan the Flames** (fa crescere le bruciature: più da assorbire con Heatseeker) · 9 **Caltrops** (trappola, Metallo) · 12 **Wing Buffet** (ali, Fuoco; solo allo stadio 3). **Da obiettivo:** assorbire 100 bruciature con Heatseeker → **Wildfire** · rompere l'armatura a 150 nemici → **Coup de Grâce** · restare 60 secondi in tutto col calore al massimo → **Powder Keg**. **Fuori:** Flare, Flame Lance e Railshot (colpi da lontano: lui sta dentro), Hot Hop (salta e torna indietro: lui resta nel fuoco), Bayonet Charge (ha già due scatti), Tripwire (un filo teso fino al cursore: da lontano), Ironclad, Parry e Bodyguard (proteggere il domatore lo terrebbe lontano dai fuochi), Hedgehog (una barriera lo pianterebbe fermo), Feather Dart (ali di metallo, non di piume) |
| Passiva stadio 1 | **Sensori del calore:** il calore sale anche per i nemici che bruciano lontano da lui, a metà velocità |
| Passiva stadio 1 | **Corazza rovente** (schema "danno a chi sta vicino o tocca"): col calore sopra la metà, i nemici che lo toccano prendono la bruciatura |
| Passiva stadio 2 | **Tempra:** quando il calore arriva al massimo, la prossima mossa di Metallo fa il doppio di danno |
| Passiva stadio 2 | **Brace che restano** (schema "lo stato o il segno dura di più"): la bruciatura dei nemici attorno a lui dura di più |
| Passiva stadio 3 | **Dopo l'incendio:** ogni nemico che muore bruciando vicino a lui gli dà calore in più |
| Passiva stadio 3 | **Volo sulle braci:** dove atterra dopo un volo, i nemici attorno prendono la bruciatura |
| Statistiche (scala 1-5, 3 = media) | Potenza 3 · Velocità d'attacco 3 · Ricarica 3 · Area 4 · Portata 1 · Velocità di movimento 4 |
| Profilo di crescita | Cresce soprattutto in **Area** (la Vampa) e **Velocità di movimento** (arrivare ai fuochi) |
| Evoluzione | **Stadio 2** (ci corre dentro e si scalda): riempire il calore 5 volte, oppure comunque al livello 6 (riserva). **Stadio 3** (dopo l'incendio fiorisce): 150 nemici muoiono bruciando vicino a lui, oppure comunque al livello 12 (riserva). **Evolve da solo** |

Da sapere:

- Lo scarabeo era stato disegnato come "la reazione Arroventato fatta mostro"; dal 2026-12-03 Fuoco + Metallo fa **Fusione**, che non c'entra. Il metallo che si scalda resta l'idea del mostro.
- La tabella delle parti in `MOSSE.md` (Catalogo del corpo) metteva lo scarabeo fra chi ha la **coda**: negli sprite non c'è. Tolta qui e là (2026-12-04).
- Codice nuovo: il calore, il volo dello stadio 3, l'assorbire la bruciatura. Arte: le parti che si accendono col calore si possono fare con una luce sullo sprite (come i lampi di `sprite_shade.tres`), senza disegni nuovi.

## 11. Acqua / Fulmine — Barracuda-railgun (fatta, 2026-12-04)

> Scritta da Claude il 2026-12-04 come bozza, su richiesta di Davide; **approvata da Davide il 2026-12-04** dopo averla letta. I numeri sono segnaposto; i nomi (mostri e firme) sono da controllare contro gli altri giochi.

Aspetto: `LINEE_EVOLUTIVE.md`, sezione 11 (stadio 1 pesciolino paffuto con due anelli gialli; stadio 2 un siluro con una fila di anelli dalla testa alla coda; stadio 3 lunghissimo, le mascelle sono due rotaie con in mezzo una palla d'acqua carica). Il barracuda vero caccia stando fermo e poi scatta di colpo; gli anelli sono le bobine di un fucile di Gauss.

| Voce | Deciso |
| --- | --- |
| Nome | **Bobinotto** (stadio 1, da "bobina", paffuto), **Silurago** (stadio 2, da "siluro" + "ago"), **Rotaiodonte** (stadio 3, da "rotaia" + "-odonte", dente). Cercati il 2026-12-04 con una ricerca sola: niente trovato; da ricercare uno per uno |
| Elementi | **Acqua** (primo: l'attacco base) e **Fulmine**, in tutti e tre gli stadi |
| Ruolo e zona | **Perimetro. Il cannone:** sta fermo sul bordo, carica e spara attraverso tutto il campo colpi che trapassano la fila. Diverso dal colibrì (Aria, Perimetro), che colpisce con precisione un nemico solo: il barracuda prende in fila tanti nemici, con colpi lenti e grossi |
| Movimento | **Stadio 1:** nuota lungo il bordo a scatti brevi. **Stadi 2 e 3:** sta fermo sul bordo e mira; ogni tanto **scatta di colpo** in un altro punto del bordo, quello da cui prende in fila più nemici |
| Attacco base | **Dardo d'acqua:** un piccolo getto veloce sul nemico più vicino, da lontano. Acqua, poco danno |
| Meccanica | **Le bobine:** finché sta fermo, gli anelli si accendono uno alla volta (uno ogni qualche secondo); quando scatta in un altro punto si spengono tutti. Quanti anelli può avere lo dice il disegno: 2 allo stadio 1, una fila (per esempio 5) allo stadio 2, la fila con le rotaie (per esempio 7) allo stadio 3. Le firme spendono gli anelli. La scelta del giocatore: sparare subito con pochi anelli, o aspettare il colpo pieno rischiando che si sposti |
| Stato | Il **rallentato** (Acqua) o il **carico** (Fulmine), secondo l'elemento della tecnica |
| Firma 1 (stadio 1) | **Coil Shot** (*Colpo di bobina*; Fulmine, dagli anelli): mira a linea; **spende un anello** e spara un fulmine che trapassa tutta la fila e lascia il **carico**. Ricarica breve: senza anelli accesi non parte |
| Firma 2 (stadio 3) | **Tide Cannon** (*Cannone di marea*; Acqua, dalla palla d'acqua tra le rotaie): mira a linea; **spende tutti gli anelli** e spara la palla d'acqua attraverso tutto il campo; in fondo scoppia in un'area grande. Più anelli, più danno e più grande lo scoppio. Lascia il **rallentato**. La scelta: spendere gli anelli uno alla volta con Coil Shot, o tenerli per Tide Cannon |
| Parti del corpo | **Morso** (tutti gli stadi; **Acqua**, il primo elemento: i denti non hanno un elemento loro; allo stadio 3 le mascelle sono le rotaie). La pinna della coda non è la "coda" del catalogo (frustate e spazzate) |
| Mosse che può imparare | Ha Coil Shot dallo stadio 1: con le 2 mosse d'inizio gli resta un posto libero, finché allo stadio 3 Tide Cannon ne prende uno. Sta al bordo: mosse lunghe e mosse che arrivano lontano. **Gruppo d'inizio** (se ne scelgono 2): **Water Jet** (linea lunga, Acqua), **Skybolt** (colpo su un punto, Fulmine), **Ball Lightning** (Fulmine: carica tanti nemici), **Downpour** (pioggia, Acqua). **A livello:** 3 **Forked Lightning** (catena, Fulmine) · 6 **Flash Step** (scatto, Fulmine: il suo scatto di caccia) · 9 **Rogue Wave** (cono, Acqua) · 12 **Quick Charge** (potenziamento, Fulmine). **Da obiettivo:** un solo Coil Shot che trapassa 8 nemici → **Overclock** · 50 reazioni Corrente (Acqua + Fulmine) → **Undertow** (raggruppa i nemici per il colpo in fila) · caricare 200 nemici → **Thunderhead**. **Fuori:** Sea Spray, Ripple e Static Pulse (corti: dal bordo non arrivano), Bubble Guard, Hot Spring ed Ebb Tide (protezioni del domatore: lui è lontano), Snap e Chomp (morsi da vicino: sta sul bordo) |
| Passiva stadio 1 | **Bobine calde:** quando scatta in un altro punto, perde un anello solo invece di tutti |
| Passiva stadio 1 | **Acqua elettrica** (schema "più danno ai nemici in uno stato"): i nemici carichi prendono più danno da tutta la squadra |
| Passiva stadio 2 | **Mira lunga:** ogni anello acceso allunga la portata del Dardo d'acqua |
| Passiva stadio 2 | **Colpo in canna** (schema "ogni N colpi, uno più forte"): ogni 5 Dardi d'acqua, il sesto trapassa tutta la fila |
| Passiva stadio 3 | **Colpo pieno:** se Tide Cannon parte con tutti gli anelli accesi, metà si riaccendono subito |
| Passiva stadio 3 | **Scatto del predatore:** dopo ogni scatto in un altro punto, il primo Coil Shot non spende anelli |
| Statistiche (scala 1-5, 3 = media) | Potenza 4 · Velocità d'attacco 2 · Ricarica 3 · Area 2 · Portata 5 · Velocità di movimento 3 |
| Profilo di crescita | Cresce soprattutto in **Portata** e **Ricarica** |
| Evoluzione | **Stadio 2:** trapassare 150 nemici in tutto con Coil Shot, oppure comunque al livello 6 (riserva). **Stadio 3** (il colpo è carico): accendere tutti gli anelli 10 volte, oppure comunque al livello 12 (riserva). **Evolve da solo** |

Da sapere:

- Codice nuovo: gli anelli, lo scatto da un punto all'altro del bordo (scegliendo quello da cui prende più nemici in fila), lo scoppio in fondo alla linea di Tide Cannon. Il "fermo e scatto" è già fra il codice nuovo raccolto dalle schede.
- Arte: gli anelli che si accendono uno alla volta si possono fare con una luce sullo sprite, ma ogni anello va segnato a mano (come gli occhi in `eyes.tres`).
- Gli sprite lunghi degli stadi 2 e 3 vanno ingranditi un po' nel gioco (già scritto in `LINEE_EVOLUTIVE.md`).

## 12. Terra / Aria — Sfinge (fatta, 2026-12-04)

> Scritta da Claude il 2026-12-04 come bozza, su richiesta di Davide; **approvata da Davide il 2026-12-04** dopo averla letta. I numeri sono segnaposto; i nomi (mostri e firme) sono da controllare contro gli altri giochi.

Aspetto: `LINEE_EVOLUTIVE.md`, sezione 12 (stadio 1 un blocco di arenaria non finito con la testa da cucciolo di leone e gli occhi azzurrini; stadio 2 seduta nella posa della sfinge, copricapo a strisce, alette di piume; stadio 3 in piedi, ali enormi di vento, buchi scavati dal vento da cui esce sabbia). La sfinge della leggenda fa la guardia a una porta e pone un enigma a chi vuole passare.

| Voce | Deciso |
| --- | --- |
| Nome | **Scolpino** (stadio 1, da "scolpire": la statua appena cominciata), **Arenigma** (stadio 2, da "arenaria" + "enigma"), **Erosfinge** (stadio 3, da "erosione" + "sfinge"). Cercati il 2026-12-04 con una ricerca sola: niente trovato; da ricercare uno per uno |
| Elementi | **Terra** (primo: l'attacco base) e **Aria**, in tutti e tre gli stadi |
| Ruolo e zona | **Attorno. La guardiana dell'enigma:** sta col domatore e gli tiene lontani i nemici; in cambio chiede alla squadra di risolvere i suoi enigmi |
| Movimento | **Stadio 1:** il blocco scivola piano dietro al domatore, come spinto dal vento. **Stadio 2:** seduta accanto al domatore; quando lui si allontana, lo raggiunge con un balzo e si risiede. **Stadio 3:** vola in cerchio attorno al domatore |
| Attacco base | **Scheggia d'arenaria:** lancia una scheggia di pietra sul nemico più vicino **al domatore** (non a lei). Terra, danno medio |
| Meccanica | **L'enigma:** ogni tanto la sfinge pone un enigma: sopra di lei compare un'icona che chiede una cosa alla squadra, per esempio fare una reazione, mandare a terra un nemico, usare una tecnica di un certo elemento, eliminare N nemici in pochi secondi (elenco segnaposto). Se la squadra la fa prima che l'icona sparisca, l'enigma è risolto e la sfinge prende un **sigillo** (al massimo 3). Le firme spendono i sigilli. Se l'enigma scade non si perde niente. La scelta del giocatore: inseguire l'enigma (anche cambiando le tecniche che lancia) o fare il suo gioco |
| Stato | Lo **sbilanciato** (Terra) o il **confuso** (Aria), secondo l'elemento della tecnica |
| Firma 1 (stadio 1) | **Gatekeeper** (*Guardiano della soglia*; Terra, dallo sguardo della statua): per qualche secondo ogni nemico che arriva troppo vicino al domatore **diventa di pietra**: si ferma (**stordito**: è una mossa di controllo). **Spende i sigilli:** ognuno allunga la durata. Senza sigilli dura poco |
| Firma 2 (stadio 3) | **Khamsin** (il vento caldo del deserto egiziano; Aria, dalle ali di vento): **spende tutti i sigilli**; per qualche secondo attorno al domatore soffia un vento di sabbia che respinge i nemici e li **confonde**. Più sigilli, più grande e più lungo. Diverso dalla Tempesta di sabbia (Terra + Aria, un vortice che si sposta e trascina): Khamsin resta attorno al domatore e respinge |
| Parti del corpo | **Artigli e zampe** (tutti gli stadi; **Terra**: zampe di pietra); **coda** (tutti gli stadi; **Terra**, il primo elemento: il ciuffo non ha un elemento suo); **ali** (stadi 2 e 3; **Aria**: piume azzurrine, poi vento). Gli occhi azzurrini restano fuori: sono un colore, non uno sguardo |
| Mosse che può imparare | Ha Gatekeeper dallo stadio 1: con le 2 mosse d'inizio le resta un posto libero, finché allo stadio 3 Khamsin ne prende uno. Fa la guardia: barriere, onde e mosse che respingono. **Gruppo d'inizio** (se ne scelgono 2): **Rampart** (barriera, Terra), **Tremor** (onda attorno a sé, Terra), **Headwind** (cono che respinge, Aria), **Tail Sweep** (coda, Terra). **A livello:** 3 **Fleetfoot** (potenziamento del domatore, Aria) · 6 **Sinkhole** (area che resta, Terra) · 9 **Standing Stones** (barriera attorno al domatore, Terra) · 12 **Wing Buffet** (ali, Aria). **Da obiettivo:** spendere 30 sigilli → **Second Wind** · mandare a terra 50 nemici vicino al domatore → **Upheaval** · confondere 200 nemici → **Sirocco**. **Fuori:** Boulder Toss, Crystal Shower, Rolling Stone, Wind Shear, Needlestorm e Downdraft (colpi lontani: lei guarda il domatore), Ground Pound e Slipstream (salto e scatto: la porterebbero via), Dust Devil (raduna i nemici in un punto: lei li tiene lontani), Flurry e Rend (graffi da mischia: lei sta seduta), Whiplash (la coda ha già la sua mossa), Feather Dart (le piume dello stadio 2 diventano vento) |
| Passiva stadio 1 | **Pazienza di pietra:** ogni enigma resta di più prima di scadere |
| Passiva stadio 1 | **Fondamenta** (schema "lo stato o il segno dura di più"): lo sbilanciato che lascia dura di più |
| Passiva stadio 2 | **Risposta pronta:** risolto un enigma, il prossimo arriva subito |
| Passiva stadio 2 | **Guardia seduta:** finché è seduta, la Scheggia d'arenaria parte più spesso |
| Passiva stadio 3 | **Sabbia dai buchi** (schema "ogni X secondi un effetto attorno a sé"): ogni X secondi esce sabbia dai buchi del corpo e i nemici attorno a lei sono sbilanciati |
| Passiva stadio 3 | **Quarto sigillo:** può tenere 4 sigilli invece di 3 |
| Statistiche (scala 1-5, 3 = media) | Potenza 2 · Velocità d'attacco 3 · Ricarica 4 · Area 3 · Portata 3 · Velocità di movimento 2 |
| Profilo di crescita | Cresce soprattutto in **Area** e **Velocità d'attacco** |
| Evoluzione | **Stadio 2** (la statua si siede e guarda): risolvere 5 enigmi, oppure comunque al livello 6 (riserva). **Stadio 3** (il vento la porta): risolvere 15 enigmi in tutto, oppure comunque al livello 12 (riserva). **Evolve da sola** |

Da sapere:

- L'enigma è un sistema nuovo, ed è l'unico che chiede al giocatore di fare una cosa precisa entro un tempo: va provato giocando. Servono le icone degli enigmi e dei sigilli.
- Il nome Khamsin è un vento vero: è una parola, non un'invenzione; va controllato che nessuno dei quattro giochi la usi.


## 13. Natura / Corruzione — Coniglio dalla maschera (fatta, 2026-12-04)

> Scritta da Claude il 2026-12-04 come bozza, su richiesta di Davide; **approvata da Davide il 2026-12-04** dopo averla letta. I numeri sono segnaposto; i nomi (mostri e firme) sono da controllare contro gli altri giochi.

Aspetto: `LINEE_EVOLUTIVE.md`, sezione 13 (stadio 1 coniglietto tondo seduto con una mascherina di corteccia, occhi rosa dai buchi, artiglietti rosa; stadio 2 allampanato, in piedi, la maschera col sorriso storto inciso, rametti dalle orecchie; stadio 3 umanoide alto, il sorriso pieno di denti di legno, orecchie a rami con fiori, coda di scheletro col pungiglione da scorpione). L'atmosfera è quella del coniglio di *Donnie Darko*: l'amico che sta accanto al protagonista e che non si capisce se è buono.

| Voce | Deciso |
| --- | --- |
| Nome | **Corteccino** (stadio 1, da "corteccia"), **Ghignello** (stadio 2, da "ghigno"), **Ghignaspina** (stadio 3, da "ghigno" + "spina", il pungiglione). Cercati il 2026-12-04 con una ricerca sola: niente trovato; da ricercare uno per uno |
| Elementi | **Natura** (primo: l'attacco base) e **Corruzione**, in tutti e tre gli stadi |
| Ruolo e zona | **Attorno. L'amico immaginario:** sta sempre alle spalle del domatore e lo difende. Più la maschera sorride, più fa paura, anche alla squadra (a doppio taglio, come la Corruzione) |
| Movimento | **Stadio 1:** saltella dietro al domatore. **Stadio 2:** cammina in piedi alle spalle del domatore, sempre dietro di lui. **Stadio 3:** sparisce e riappare accanto al domatore, dalla parte da cui arrivano più nemici |
| Attacco base | **Spina:** dai germogli delle orecchie parte una spina verso il nemico più vicino al domatore. Natura, poco danno, veloce |
| Meccanica | **Il sorriso:** il sorriso della maschera si allarga da solo col tempo, più in fretta quando ci sono nemici vicino al domatore. **Più il sorriso è largo, più forti le sue mosse di Corruzione e più deboli quelle di Natura**: la maschera prende il posto del coniglio. Le firme lo fanno tornare a zero o lo portano al massimo. La scelta del giocatore: tenere il coniglio carino (Natura, indebolire) o lasciare che la maschera cresca (Corruzione, danno) |
| Stato | L'**indebolito** (Natura) o il **corrotto** (Corruzione), secondo l'elemento della tecnica |
| Firma 1 (stadio 1) | **Peekaboo** (*Cucù*; Natura, dalla maschera di corteccia): il coniglio alza la maschera e fa il suo musetto carino; tutti i nemici attorno al domatore sono **indeboliti**. **Riporta il sorriso a zero:** più il sorriso era largo, più grande è l'area |
| Firma 2 (stadio 3) | **Last Laugh** (*Ride bene chi ride ultimo*; Corruzione, dalla coda col pungiglione): porta subito il sorriso al massimo; per qualche secondo il pungiglione colpisce da solo ogni nemico che si avvicina al domatore e lo **corrompe**. Il prezzo: finiti i secondi il sorriso resta al massimo, e le mosse di Natura restano deboli finché Peekaboo non lo riporta giù |
| Parti del corpo | **Artigli e zampe** (tutti gli stadi; **Corruzione**: gli artigli rosa, come dice `MOSSE.md`); **coda** (stadio 3; **Corruzione**: la coda di scheletro col pungiglione). Gli occhi restano fuori (si vedono solo dai buchi della maschera); la maschera e le orecchie a rami non sono parti del catalogo |
| Mosse che può imparare | Ha Peekaboo dallo stadio 1: con le 2 mosse d'inizio gli resta un posto libero, finché allo stadio 3 Last Laugh ne prende uno. Sta col domatore: mosse attorno a lui, da vicino. **Gruppo d'inizio** (se ne scelgono 2): **Spore Burst** (cono, Natura: indebolisce), **Bloom** (onda attorno a sé, Natura), **Miasma** (cono, Corruzione: corrompe), **Flurry** (artigli, Corruzione). **A livello:** 3 **Puffball** (trappola, Natura) · 6 **Rend** (artigli, Corruzione) · 9 **Sproutlings** (evocazione, Natura: altri amici immaginari) · 12 **Tail Sweep** (coda, Corruzione; solo allo stadio 3). **Da obiettivo:** indebolire 200 nemici → **Fairy Ring** · restare 60 secondi in tutto col sorriso al massimo → **Shadow Brood** · eliminare 100 nemici vicino al domatore → **Bloodlust**. **Fuori:** Thorn Volley (ha già due coni), Bramble Patch (le aree a terra lontane: lui sta alle spalle del domatore), Flytrap, Honeypot e False Idol (trappole ed esche che attirano: lui difende restando vicino), Grave Burst, Wither e Contagion (colpi lontani o su uno solo), Blight (farebbe correre più in fretta i nemici vicino al domatore), Borrowed Time (il suo prezzo è già il sorriso), Whiplash (la coda ha già la sua mossa) |
| Passiva stadio 1 | **Amico fedele:** se il domatore sta fermo, il coniglio gli gira attorno e la Spina colpisce due nemici alla volta |
| Passiva stadio 1 | **Muschio morbido** (schema "più danno ai nemici in uno stato"): i nemici indeboliti prendono più danno da tutta la squadra |
| Passiva stadio 2 | **Sorriso storto:** il sorriso si allarga anche ogni volta che la squadra corrompe un nemico |
| Passiva stadio 2 | **Maschera sottile:** finché il sorriso è sotto la metà, il domatore prende un po' meno danno |
| Passiva stadio 3 | **Coda di scorpione** (schema "danno a chi sta vicino o tocca"): i nemici che toccano il domatore vengono punti dalla coda: danno e corrotto |
| Passiva stadio 3 | **Dietro di te:** quando riappare, i nemici attorno a lui sono terrorizzati |
| Statistiche (scala 1-5, 3 = media) | Potenza 3 · Velocità d'attacco 4 · Ricarica 3 · Area 2 · Portata 2 · Velocità di movimento 3 |
| Profilo di crescita | Cresce soprattutto in **Velocità d'attacco** e **Portata** |
| Evoluzione | **Stadio 2** (la maschera comincia a sorridere da sola): portare il sorriso al massimo per la prima volta, oppure comunque al livello 6 (riserva). **Stadio 3** (non si capisce più dove finisce la maschera): corrompere 100 nemici col sorriso sopra la metà, oppure comunque al livello 12 (riserva). **Evolve da solo** |

Da sapere:

- Il sorriso che si allarga non ha disegni: si può far vedere con la luce degli occhi e del sorriso inciso, più forte quanto più è largo, ma va segnato a mano dove sono (come gli occhi in `eyes.tres`).
- Codice nuovo: il sorriso, la sparizione e ricomparsa dello stadio 3, le mosse che cambiano forza con il sorriso.

## 14. Aria / Natura — Leone dente di leone (fatta, 2026-12-04)

> Scritta da Claude il 2026-12-04 come bozza, su richiesta di Davide; **approvata da Davide il 2026-12-04** dopo averla letta. I numeri sono segnaposto; i nomi (mostri e firme) sono da controllare contro gli altri giochi.

Aspetto: `LINEE_EVOLUTIVE.md`, sezione 14 (stadio 1 cucciolo seduto con la criniera a bocciolo verde chiuso; stadio 2 leone snello con la criniera a soffione bianco, qualche seme che vola via; stadio 3 leone che ruggisce, soffione enorme, decine di semi che girano nel vento). La vita vera del dente di leone: bocciolo, soffione, semi nel vento. Da fermo la criniera perde un seme ogni tanto; il lancio è un ruggito che soffia via la criniera, che poi ricresce.

| Voce | Deciso |
| --- | --- |
| Nome | **Gemmaleo** (stadio 1, da "gemma", il bocciolo), **Soffileo** (stadio 2, da "soffione"), **Tarassaleone** (stadio 3, da "tarassaco", il nome del dente di leone). Cercati il 2026-12-04 con una ricerca sola: niente trovato; da ricercare uno per uno |
| Elementi | **Aria** (primo: l'attacco base) e **Natura**, in tutti e tre gli stadi |
| Ruolo e zona | **Perimetro. Il seminatore:** sta sul bordo e il vento porta i suoi semi nel campo, dove mettono radici sui nemici e si spargono da soli |
| Movimento | **Stadio 1:** seduto sul bordo; si sposta di rado verso il lato con più nemici. **Stadio 2:** cammina lungo il bordo. **Stadio 3:** cammina lungo il bordo, coi semi che gli girano attorno |
| Attacco base | **Folata:** un soffio d'aria che colpisce a distanza il nemico più vicino. Aria, poco danno |
| Meccanica | **I semi:** la criniera tiene dei semi (pochi nel bocciolo, per esempio 3; 10 nel soffione; 20 allo stadio 3) e ricresce piano. **Le sue tecniche d'Aria portano via un seme per ogni nemico colpito**, finché ne ha: il seme si posa sul nemico (una piccola icona). Dopo qualche secondo, o quando il nemico muore, il seme **germoglia**: piccolo danno di Natura, e a terra spunta un **dente di leone** che resta qualche secondo e poi soffia i suoi semi sui nemici vicini, una volta sola. Così i semi si spargono da soli. La scelta del giocatore: soffiare via la criniera subito per far partire il prato, o tenerla piena per le firme |
| Stato | Il **confuso** (Aria) o l'**indebolito** (Natura), secondo l'elemento della tecnica |
| Firma 1 (stadio 2) | **Make a Wish** (*Esprimi un desiderio*; Aria, dal soffione): **soffia via tutta la criniera**; i semi volano su tutto il campo e ognuno si posa su un nemico diverso, i più lontani dal domatore per primi. Lascia il **confuso**. Allo stadio 1 (il bocciolo chiuso) non arriva nessuna firma |
| Firma 2 (stadio 3) | **Lion's Tooth** (*Dente di leone*; Natura, dal collare di foglie a denti): tutti i denti di leone sul campo mettono i denti e mordono i nemici attorno a loro: danno e **indebolito**; poi spariscono. Più prato c'è, più colpi. La scelta: raccogliere il prato adesso, o lasciarlo spargere ancora |
| Parti del corpo | **Artigli e zampe** (tutti gli stadi; **Natura**: foglie a denti sulle zampe); **coda** (tutti gli stadi; **Natura**: il ciuffo di foglie); **morso** (stadio 3; **Aria**, il primo elemento: la bocca che ruggisce non ha un elemento suo). La criniera non è una parte del catalogo: è la meccanica |
| Mosse che può imparare | Nessuna firma allo stadio 1: con le 2 mosse d'inizio ha 2 posti liberi; allo stadio 2 Make a Wish ne prende uno, allo stadio 3 Lion's Tooth un altro. Sta al bordo: mosse lunghe, coni che portano tanti semi, aree che restano. **Gruppo d'inizio** (se ne scelgono 2): **Wind Shear** (linea lunga, Aria), **Needlestorm** (colpo singolo a raffica, Aria), **Thorn Volley** (cono, Natura), **Puffball** (trappola, Natura). **A livello:** 3 **Bloom** (onda attorno a sé, Natura) · 6 **Sirocco** (cono, Aria: tanti nemici, tanti semi) · 9 **Fairy Ring** (area che resta, Natura) · 12 **Second Wind** (potenziamento, Aria). **Da obiettivo:** seminare 300 nemici → **Sproutlings** · 50 reazioni Polline (Natura + Aria) → **Bramble Patch** · 20 nemici seminati con un solo Make a Wish → **Downdraft**. **Fuori:** Slipstream e Fleetfoot (velocità: lui sta seduto o cammina piano), Headwind (respinge i nemici lontano dai semi), Dust Devil (raduna i nemici: i semi vogliono un campo largo), Spore Burst (cono corto: dal bordo non arriva), Flytrap e Honeypot (trappola ed esca da vicino), Flurry, Rend, Snap, Chomp, Whiplash e Tail Sweep (mosse del corpo da vicino: sta sul bordo) |
| Passiva stadio 1 | **Bocciolo pieno:** ogni nemico che elimina fa ricrescere un seme |
| Passiva stadio 1 | **Foglie dentate** (schema "lo stato o il segno dura di più"): l'indebolito che lascia dura di più |
| Passiva stadio 2 | **Semi leggeri:** i denti di leone sul campo soffiano i loro semi più lontano |
| Passiva stadio 2 | **Soffione pieno:** con la criniera piena, la Folata trapassa la fila |
| Passiva stadio 3 | **Prato:** la criniera ricresce più in fretta per ogni dente di leone sul campo |
| Passiva stadio 3 | **Ruggito nel vento** (schema "ogni N colpi, uno più forte"): ogni 8 Folate, la nona è un ruggito in cono che porta 3 semi senza spenderli |
| Statistiche (scala 1-5, 3 = media) | Potenza 2 · Velocità d'attacco 3 · Ricarica 3 · Area 4 · Portata 4 · Velocità di movimento 2 |
| Profilo di crescita | Cresce soprattutto in **Area** e **Portata** |
| Evoluzione | **Stadio 2** (fiorito e pronto): seminare 60 nemici, oppure comunque al livello 6 (riserva). **Stadio 3** (ruggisce e il vento porta i suoi semi ovunque): far germogliare 50 denti di leone, oppure comunque al livello 12 (riserva). **Evolve da solo** |

Da sapere:

- Il seme sui nemici è un'icona, come il presagio della falena: sono due icone diverse da disegnare. Il seme fa danno da solo, il presagio no.
- Codice nuovo: i semi, i denti di leone a terra che si spargono (con un massimo, per non riempire il campo), la criniera che si svuota e ricresce (si può fare con le particelle dei semi attorno allo sprite).

## 15. Fulmine / Terra — Lombrico-folgorite (fatta, 2026-12-04)

> Scritta da Claude il 2026-12-04 come bozza, su richiesta di Davide; **approvata da Davide il 2026-12-04** dopo averla letta. I numeri sono segnaposto; i nomi (mostri e firme) sono da controllare contro gli altri giochi.

Aspetto: `LINEE_EVOLUTIVE.md`, sezione 15 (stadio 1 lombrichetto arrotolato con una scintilla sulla testa; stadio 2 lungo, a S, alcuni anelli diventati tubi di vetro con fulmini dentro; stadio 3 ritto in piedi, quasi tutto di vetro, bocca tonda con dentini di pietra). In Florida i lombrichi escono dal terreno quando lo si fa vibrare, perché scambiano la vibrazione per una talpa; la folgorite è il tubo di vetro che il fulmine lascia nella sabbia.

| Voce | Deciso |
| --- | --- |
| Nome | **Lombrillo** (stadio 1), **Vetrolombro** (stadio 2, da "vetro" + "lombrico"), **Folgoverme** (stadio 3, da "folgore" + "verme"; non "Folgorite", che è una reazione). Cercati il 2026-12-04 con una ricerca sola: niente trovato; da ricercare uno per uno |
| Elementi | **Fulmine** (primo: l'attacco base) e **Terra**, in tutti e tre gli stadi |
| Ruolo e zona | **Attorno. Il verme dei passi:** segue il domatore e si carica con la vibrazione dei suoi passi; più il domatore cammina, più il lombrico è pronto a scaricare il fulmine attorno a lui |
| Movimento | **Stadio 1:** striscia dietro al domatore. **Stadio 2:** striscia in cerchio attorno al domatore, lungo e a S. **Stadio 3:** sta ritto accanto al domatore; quando lui si sposta, lo segue a scatti. Niente sottoterra: è della talpa |
| Attacco base | **Scossetta:** una scintilla sul nemico più vicino, a portata corta. Fulmine, poco danno, veloce |
| Meccanica | **Gli anelli di vetro:** **più il domatore cammina, più anelli si accendono** (la vibrazione dei passi; da fermo non se ne accendono). Gli anelli che può avere li dice il disegno: 2 allo stadio 1, 5 allo stadio 2, 9 allo stadio 3 (segnaposto). Le firme li usano. La scelta del giocatore: continuare a muoversi per caricarlo, o fermarsi a mirare nel Focus. Diverso dalla batteria del lemure, che si carica con l'attacco base |
| Stato | Il **carico** (Fulmine) o lo **sbilanciato** (Terra), secondo l'elemento della tecnica |
| Firma 1 (stadio 1) | **Buried Bolt** (*Fulmine sepolto*; Fulmine, dalla scintilla sulla testa): senza mira; il fulmine corre sottoterra ed esce sotto i nemici più vicini al domatore, **uno per ogni anello acceso**, che si spegne. Lascia il **carico** |
| Firma 2 (stadio 3) | **Glass Quake** (*Terremoto di vetro*; Terra, dal corpo ritto di vetro): il lombrico si lascia cadere a terra e il terreno attorno trema; più anelli accesi, più grande l'area e più forte il colpo, ma **non li spende**. Lascia lo **sbilanciato**. Diverso dalla Folgorite (Terra + Fulmine, un pilastro di vetro che colpisce da solo) |
| Parti del corpo | **Corpo e guscio** (tutti gli stadi; **Terra** agli stadi 1 e 2, gli anelli di terra; **Fulmine** allo stadio 3, quando è quasi tutto vetro coi fulmini dentro: le sue mosse cambiano elemento con il disegno, come vuole `MOSSE.md`); **morso** (stadio 3; **Terra**: i dentini di pietra) |
| Mosse che può imparare | Ha Buried Bolt dallo stadio 1: con le 2 mosse d'inizio gli resta un posto libero, finché allo stadio 3 Glass Quake ne prende uno. Sta col domatore: onde attorno a sé e protezioni. **Gruppo d'inizio** (se ne scelgono 2): **Static Pulse** (onda attorno a sé, Fulmine), **Tremor** (onda attorno a sé, Terra), **Ball Lightning** (colpo su un punto, Fulmine), **Bodyguard** (corpo e guscio). **A livello:** 3 **Forked Lightning** (catena, Fulmine) · 6 **Standing Stones** (barriera attorno al domatore, Terra) · 9 **Quick Charge** (potenziamento, Fulmine) · 12 **Chomp** (morso, Terra; solo allo stadio 3). **Da obiettivo:** 50 reazioni Folgorite (Fulmine + Terra) → **Thunderhead** · mandare a terra 50 nemici sbilanciati → **Upheaval** · scaricare tutti gli anelli in un solo Buried Bolt, 10 volte → **Overclock**. **Fuori:** Skybolt (colpo lontano: ha già Ball Lightning), Flash Step e Battering Ram (scatti: lo porterebbero via dal domatore), Ground Pound (salto), Boulder Toss, Rolling Stone e Crystal Shower (colpi lontani), Sinkhole (area lontana), Rampart (ha già Standing Stones), Snap (un morso basta) |
| Passiva stadio 1 | **Sente i passi:** gli anelli si accendono anche quando un nemico cade a terra vicino al domatore (la terra trema) |
| Passiva stadio 1 | **Terreno instabile** (schema "più danno ai nemici in uno stato"): i nemici sbilanciati prendono più danno da tutta la squadra |
| Passiva stadio 2 | **Scarica di difesa:** quando il domatore prende danno, un anello acceso si scarica da solo sul nemico che l'ha colpito |
| Passiva stadio 2 | **Giro largo:** più anelli accesi, più largo il suo giro attorno al domatore |
| Passiva stadio 3 | **Schegge di vetro:** Glass Quake lascia schegge a terra per qualche secondo; i nemici che ci passano prendono danno |
| Passiva stadio 3 | **Ronzio** (schema "ogni X secondi un effetto attorno a sé"): ogni X secondi una scarica attorno a sé carica i nemici vicini |
| Statistiche (scala 1-5, 3 = media) | Potenza 3 · Velocità d'attacco 3 · Ricarica 4 · Area 4 · Portata 1 · Velocità di movimento 2 |
| Profilo di crescita | Cresce soprattutto in **Ricarica** e **Area** (come la medusa) |
| Evoluzione | **Stadio 2** (il fulmine l'ha colpito): accendere 30 anelli in tutto, oppure comunque al livello 6 (riserva). **Stadio 3** (il fulmine fossile che cammina): caricare 100 nemici con Buried Bolt, oppure comunque al livello 12 (riserva). **Evolve da solo** |

Da sapere:

- Il lombrico era pensato attorno alla folgorite, che oggi è la reazione Terra + Fulmine: le sue firme non fanno pilastri di vetro, per non rifare la reazione (la regola delle alterazioni).
- Codice nuovo: gli anelli che si accendono con la strada fatta dal domatore, il fulmine che esce sotto i nemici. Arte: gli anelli accesi si possono fare con una luce sullo sprite, segnando a mano dove sono.

## 16. Metallo / Acqua — Squalo martello-incudine (fatta, 2026-12-04)

> Scritta da Claude il 2026-12-04 come bozza, su richiesta di Davide; **approvata da Davide il 2026-12-04** dopo averla letta. I numeri sono segnaposto; i nomi (mostri e firme) sono da controllare contro gli altri giochi.

Aspetto: `LINEE_EVOLUTIVE.md`, sezione 16 (stadio 1 squaletto paffuto con la testa a T corta e due sfiati dietro gli occhi; stadio 2 squalo robusto con la testa a martello d'acciaio e due turbine coi getti d'acqua; stadio 3 tutto di metallo, testa a incudine, due reattori che sparano acqua all'indietro). Lo squalo martello vero usa la testa per tenere schiacciata sul fondo la preda; il nostro piomba sui nemici come un maglio a reazione.

| Voce | Deciso |
| --- | --- |
| Nome | **Martellotto** (stadio 1, da "martello"), **Turbomaglio** (stadio 2, da "turbo" + "maglio"), **Incudone** (stadio 3, da "incudine"). Cercati il 2026-12-04 con una ricerca sola: niente trovato; da ricercare uno per uno |
| Elementi | **Metallo** (primo: l'attacco base) e **Acqua**, in tutti e tre gli stadi |
| Ruolo e zona | **Campo. Il maglio:** nuota dentro l'orda e ci piomba sopra con la testa, schiacciando i nemici a terra e rompendo le armature |
| Movimento | **Stadio 1:** nuota dentro l'orda a zig-zag, girando di scatto (come lo squalo martello vero). **Stadio 2:** gira sopra l'orda e ogni tanto piomba sul nemico più vicino. **Stadio 3:** come lo stadio 2, ma le picchiate sono più lunghe e vanno sul gruppo più grande |
| Attacco base | **Testata:** un colpo di testa sul nemico più vicino. Metallo, danno medio, portata corta |
| Meccanica | **La pressione:** i turbo dietro gli occhi si riempiono d'acqua sotto pressione, piano col tempo e di più **a ogni sua mossa d'Acqua**. **Ogni mossa di Metallo che lancia spende la pressione e colpisce più forte**, tanto più quanta ne c'era. Si vede: sfiati, turbine e reattori sbuffano sempre di più. La scelta del giocatore: in che ordine lanciare le mosse (prima l'Acqua per caricare, poi il Metallo per colpire), o colpire subito |
| Stato | L'**armatura rotta** (Metallo) o il **rallentato** (Acqua), secondo l'elemento della tecnica |
| Firma 1 (stadio 1) | **Pile Driver** (*Battipalo*; Metallo, dalla testa a T): mira su un punto; lo squalo piomba lì e batte la testa a terra: danno in un'area e **armatura rotta**. **Spende la pressione:** più ce n'era, più grande e più forte |
| Firma 2 (stadio 3) | **Full Throttle** (*A tutto gas*; Acqua, dai reattori): per qualche secondo i reattori sono al massimo: la pressione resta piena qualunque mossa di Metallo lanci, e i getti d'acqua dietro di lui **rallentano** i nemici che ci finiscono dentro |
| Parti del corpo | **Morso** (tutti gli stadi; **Metallo**, il primo elemento: la bocca non ha un elemento suo); **corpo e guscio** (tutti gli stadi; **Metallo**: il corpo rivettato, poi corazzato). La testa a martello non è una parte del catalogo: è la firma. I turbo sono la meccanica |
| Mosse che può imparare | Ha Pile Driver dallo stadio 1: con le 2 mosse d'inizio gli resta un posto libero, finché allo stadio 3 Full Throttle ne prende uno. Sta nell'orda: mosse d'Acqua che caricano, mosse di Metallo che spendono. **Gruppo d'inizio** (se ne scelgono 2): **Bayonet Charge** (scatto, Metallo), **Can Opener** (colpo singolo, Metallo), **Rogue Wave** (cono, Acqua: carica la pressione), **Chomp** (morso, Metallo). **A livello:** 3 **Sea Spray** (cono, Acqua) · 6 **Battering Ram** (corpo e guscio, Metallo) · 9 **Water Jet** (linea lunga, Acqua) · 12 **Downpour** (pioggia, Acqua). **Da obiettivo:** eliminare 100 nemici con l'armatura rotta → **Coup de Grâce** · 50 reazioni Ruggine (Metallo + Acqua) → **Undertow** · colpire 10 nemici con un solo Pile Driver → **Railshot**. **Fuori:** Caltrops e Tripwire (trappole: lui piomba, non aspetta), Ironclad, Parry, Bubble Guard, Hot Spring, Ebb Tide e Bodyguard (protezioni del domatore: lui sta nell'orda), Hedgehog (barriera: lo pianterebbe fermo), Ripple (ha già Rogue Wave), Snap (un morso basta) |
| Passiva stadio 1 | **Sfiati:** la pressione sale più in fretta mentre nuota dentro l'orda |
| Passiva stadio 1 | **Testa dura** (schema "più danno ai nemici in uno stato"): i nemici con l'armatura rotta prendono più danno da tutta la squadra |
| Passiva stadio 2 | **Virata:** dopo ogni picchiata, la prossima Testata parte subito |
| Passiva stadio 2 | **Getti lunghi** (schema "lo stato o il segno dura di più"): il rallentato che lascia dura di più |
| Passiva stadio 3 | **Incudine:** i nemici colpiti da un Pile Driver a pressione piena restano schiacciati a terra per un attimo (storditi) |
| Passiva stadio 3 | **Reattori accesi:** con la pressione piena si muove più veloce |
| Statistiche (scala 1-5, 3 = media) | Potenza 4 · Velocità d'attacco 2 · Ricarica 3 · Area 3 · Portata 2 · Velocità di movimento 4 |
| Profilo di crescita | Cresce soprattutto in **Potenza** e **Velocità di movimento** |
| Evoluzione | **Stadio 2** (la testa si fa martello): rompere l'armatura a 80 nemici, oppure comunque al livello 6 (riserva). **Stadio 3** (il maglio a reazione): 10 Pile Driver a pressione piena, oppure comunque al livello 12 (riserva). **Evolve da solo** |

Da sapere:

- "Pile Driver" è anche il nome di una mossa di lotta libera; va controllato che nessuno dei quattro giochi lo usi.
- Codice nuovo: la pressione, le picchiate dall'alto (lo squalo sale e scende: si può usare l'altezza che gli effetti a volume hanno già), le mosse di Metallo che cambiano forza con la pressione. Gli sprite lunghi vanno ingranditi un po' nel gioco (già scritto in `LINEE_EVOLUTIVE.md`).

## Il secondo giro: cosa resta aperto (2026-12-04)

Le schede 10-16 le ha scritte Claude tutte insieme su richiesta di Davide, e Davide le ha approvate il 2026-12-04. Le note scritte quando erano bozze, da tenere presenti:

- **Le meccaniche nuove**, una per linea: il calore (scarabeo), le bobine (barracuda), l'enigma (sfinge), il sorriso (coniglio), i semi (leone), gli anelli di vetro (lombrico), la pressione (squalo). Quattro si caricano e si spendono come la batteria del lemure (calore, bobine, anelli, pressione): restano diverse nel modo di caricarsi, coi fuochi della squadra, col tempo da fermo, coi passi del domatore, con le mosse d'Acqua.
- **Le zone:** con queste bozze il roster di 16 sarebbe Campo 6 (furetto, lumaca, tartaruga, tasso, scarabeo, squalo), Attorno 5 (medusa, lemure, sfinge, coniglio, lombrico), Perimetro 5 (talpa, colibrì, falena, barracuda, leone).
- **Le firme** (14 nomi nuovi in inglese) e i **21 nomi dei mostri**: cercati solo con una ricerca per linea, da ricercare uno per uno e da controllare nei wiki dei quattro giochi, che da qui non si aprono. Per ora non interessa a Davide (2026-12-04).
- **Due icone sui nemici** (il presagio della falena e il seme del leone) e le icone dell'enigma: da disegnare.
- **Il lombrico** usa la regola "la parte cambia elemento evolvendo": il corpo è di Terra, poi di Fulmine allo stadio 3.
- **La tabella delle parti** in `MOSSE.md` (Catalogo del corpo) è aggiornata con le linee del secondo giro (2026-12-04).
