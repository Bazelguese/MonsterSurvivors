# Monster Survivors — Schede dei mostri

Dec 2, 2026 · @Davide

Le **regole** di com'è fatto un mostro (niente HP, statistiche, livelli, tecniche, passive, evoluzione, elementi) sono in `DESIGN.md`, sezione "I mostri": decise con Davide il 2026-12-02, una domanda alla volta (il percorso è nel diario). Qui si compila la **scheda di ogni linea**, **una linea alla volta**. Aspetto e prompt delle linee restano in `LINEE_EVOLUTIVE.md`.

Nel codice non c'è ancora niente di questo. Entra nel gioco **dopo il gate della fase 2**, che si gioca con i 6 mostri di oggi (Davide, 2026-12-03), con un piano a passi da approvare.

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

*Nel gioco il furetto ha ancora le 4 tecniche fisse e la scheda di prima: questa versione entra nel codice quando il metodo delle mosse viene applicato.*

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

*Nel gioco la medusa ha ancora le 4 tecniche fisse e la scheda di prima: questa versione entra nel codice quando il metodo delle mosse viene applicato.*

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

*Le passive possono dare qualsiasi stato (Davide, 2026-12-03): il Terreno franoso continua a rallentare. Nel gioco la talpa ha ancora le 4 tecniche fisse e la scheda di prima: questa versione entra nel codice quando il metodo delle mosse viene applicato.*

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

*Nel gioco la lumaca ha ancora le 4 tecniche fisse e la scheda di prima: questa versione entra nel codice quando il metodo delle mosse viene applicato.*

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

*Nel gioco il colibrì ha ancora le 4 tecniche fisse e la scheda di prima: questa versione entra nel codice quando il metodo delle mosse viene applicato.*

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

*Nel gioco il lemure ha ancora le 4 tecniche fisse e la scheda di prima: questa versione entra nel codice quando il metodo delle mosse viene applicato.*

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

*Nel gioco la tartaruga ha ancora le 4 tecniche fisse e la scheda di prima: questa versione entra nel codice quando il metodo delle mosse viene applicato.*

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

*Nel gioco il tasso ha ancora le 4 tecniche fisse e la scheda di prima: questa versione entra nel codice quando il metodo delle mosse viene applicato.*

---

# Il secondo giro: i mostri con due elementi

Le 8 linee di `LINEE_EVOLUTIVE.md`, sezioni 9-16: disegni fatti il 2026-12-02, **due elementi fin dall'inizio** (il primo è quello dell'attacco base). Davide ha deciso il 2026-12-04 di scriverne le schede, una alla volta, col metodo delle mosse, partendo dalla falena.

| Elementi | Linea | Nomi (stadi 1, 2, 3) | Zona | Ruolo |
| --- | --- | --- | --- | --- |
| Corruzione / Fuoco | Falena dell'uomo-falena | Lumarva, Crisalume, Nefalena | Perimetro | La sentinella del presagio |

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
