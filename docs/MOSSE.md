# Monster Survivors — Il metodo delle mosse

Scritto il 2026-12-03 dopo le decisioni di Davide (il percorso è nel diario). Qui c'è il **metodo** con cui si progettano le mosse di tutti i mostri: le regole, il vocabolario comune, la scheda a campi fissi, i cataloghi. Le regole generali del mostro restano in `DESIGN.md` ("I mostri"), le schede delle linee in `MOSTRI.md`.

**Mossa** e **tecnica** sono la stessa cosa: quello che il mostro lancia quando il giocatore lo decide, dal Focus. L'**attacco base** (automatico) non è una mossa: resta uno per mostro, come nelle schede.

Il codice per ora non cambia: è un prototipo, e i file delle tecniche (`data/techniques/`) hanno già i campi fissi che servono. Le 8 schede di `MOSTRI.md` sono state fatte con la regola di prima (4 tecniche fisse, una per stadio): le loro firme sono decise (sezione 7), ma le schede vanno ancora riscritte con questo metodo.

**Ogni mossa ha anche una versione da duello** (Davide, 2026-12-21/22), per il boss: sono in `MOSSE_DUELLO.md`. Una mossa nuova va pensata in tutti e due i modi.

**Ogni mossa ha anche un carattere** per i colpi legati (Davide, 2026-12-22): sezione 10.

Dove c'è scritto **proposta** è una mia idea da rivedere con Davide, non una decisione.

---

## 1. Le decisioni

Tutte di Davide, il 2026-12-03.

| Tema | Deciso |
| --- | --- |
| Modello | **Misto.** Ogni linea ha **2 mosse firma**, solo sue; tutte le altre vengono dai **cataloghi**, condivisi fra i mostri |
| Quante linee | Il gioco finito avrà circa **50 linee evolutive complete**, a 3 stadi. Le mosse vanno pensate per reggere quel numero: con 50 linee, ogni elemento ne ha 6-12 |
| Mosse firma | Nascono da quello che il mostro ha sullo sprite. **Quando si sbloccano lo decide la scheda di ogni linea**: a volte una c'è già dallo stadio 1, a volte arrivano con gli stadi |
| In battaglia | **4 mosse** per mostro |
| Inizio run | Il giocatore sceglie **2 mosse** per mostro dal **gruppo d'inizio della linea**: 3-4 mosse dei cataloghi scritte nella scheda (Davide, 2026-12-03). Le firme già sbloccate ci sono da sole |
| Firme | **Fisse** (Davide, 2026-12-03): appena sbloccata, una firma prende uno dei 4 posti e non si toglie più. Così le evoluzioni e le meccaniche che passano da una firma funzionano sempre |
| Carte | Durante la run le carte **potenziano e personalizzano** le mosse che il mostro ha già |
| Mosse nuove | Si imparano **salendo di livello**, con **obiettivi secondari** o con **una carta** |
| Posti pieni | Se il mostro ha già 4 mosse, la nuova **sostituisce una mossa a scelta** (non una firma), oppure il giocatore **la rifiuta** |
| Cataloghi | **Dell'elemento** e **del corpo** (sezione 4) |

---

## 2. Il vocabolario

Ogni parola ha una definizione sola, e le schede usano solo queste. Se serve qualcosa di nuovo si aggiunge qui prima di usarlo in una scheda.

### Mira (dove colpisce)

| Mira | Cosa vuol dire | Nel codice |
| --- | --- | --- |
| **Linea** | Parte dal mostro e va verso il cursore | c'è (`LINE`) |
| **Cerchio a distanza** | Un cerchio dove punta il cursore, entro la gittata | c'è (`CIRCLE`) |
| **Cono** | Parte dal mostro, si apre verso il cursore | c'è (`CONE`) |
| **Attorno a sé** | Un cerchio centrato sul mostro; non si mira | oggi è un cerchio con gittata zero o `NO_AIM` |
| **Bersaglio** | Un solo nemico, quello più vicino al cursore | nuova (Heartpiercer del colibrì) |
| **Senza mira** | Non colpisce un'area: agisce sul mostro, sul domatore o sulla squadra (scudo, potenziamento) | c'è (`NO_AIM`) |

### Effetti (cosa fa)

| Effetto | Cosa vuol dire | Nel codice |
| --- | --- | --- |
| **Danno** | Danno a chi è nell'area | c'è |
| **Area che resta** | L'area resta a terra per qualche secondo e fa danno a chi ci sta dentro (fuoco a terra, rovi) | c'è (Colata, Rovi) |
| **Scatto** | Il mostro percorre la mira e colpisce chi incontra | c'è (Scatto di volpe) |
| **Salto** | Il mostro salta su un punto e colpisce all'arrivo | nuovo (Flèche) |
| **Respinta** | I nemici vengono spinti lontano | c'è (Marea) |
| **Risucchio** | I nemici vengono trascinati verso un punto | c'è (Maelstrom) |
| **Esca** | Qualcosa attira i nemici verso di sé | c'è (Inganno) |
| **Scudo** | Il domatore non prende danno per qualche secondo | c'è (Corteccia) |
| **Cura** | Il domatore recupera vita | c'è (Fonte termale) |
| **Potenziamento** | Per qualche secondo il mostro o la squadra attacca più in fretta, fa più danno, ricarica prima | c'è solo Inchino (carica dell'All-Out) |
| **Trappola** | Un oggetto a terra che scatta quando un nemico lo tocca | nuovo (Bear Trap) |
| **Catena** | Il colpo salta da un nemico ai vicini | c'è come attacco base (bolla dell'Ondina) |
| **Pioggia** | Per qualche secondo cadono colpi a caso in un'area | nuovo (Temporale, Diluvio) |
| **Trapasso** | Il colpo attraversa i nemici; può perdere danno a ogni nemico | in parte (lo Scatto trapassa) |
| **Barriera** | Un muro o un anello che ferma i nemici; ha una vita sua e una durata (vedi "Le barriere", sezione 4) | nuovo (Rampart, Standing Stones, Hedgehog) |

Una mossa ha **un effetto principale** e al massimo **uno stato** (sotto). Se ne servono di più, di solito sono due mosse.

### Stati (cosa resta addosso al nemico)

Decisi da Davide il 2026-12-03: sono in `DESIGN.md`, sezione Elementi, "Stati". In breve: li danno le **tecniche** (e le passive, di qualsiasi tipo), mai gli attacchi base.

| Famiglia | Stati |
| --- | --- |
| Di tutti (regole del gioco) | Segno, A terra |
| Uno per elemento | Fuoco: bruciatura che cresce · Acqua: rallentato · Terra: sbilanciato · Natura: indebolito (fa meno danno al domatore) · Aria: confuso · Fulmine: carico · Metallo: armatura rotta · Corruzione: corrotto |
| Delle mosse di controllo, di qualunque elemento | Stordito, terrorizzato |

Una mossa ha **un effetto principale** e al massimo **uno stato**: quello del suo elemento oppure, se è una mossa di controllo, stordito o terrorizzato.

---

## 3. La scheda della mossa

Ogni mossa, firma o di catalogo, si scrive con gli stessi campi, invece che a parole. Sono i campi che il codice ha già (`scripts/resources/technique_data.gd`), più quelli del metodo.

| Campo | Cosa scrivere |
| --- | --- |
| Nome | Il nome della mossa |
| Tipo | Firma (di quale linea), catalogo dell'elemento, catalogo del corpo |
| Elemento | Quello della mossa. Per il catalogo del corpo: quello della parte del corpo del mostro che la impara (sezione 4, Catalogo del corpo) |
| Parte del corpo | Solo per il catalogo del corpo (sezione 4) |
| Mira | Una del vocabolario |
| Effetto | Uno del vocabolario |
| Stato | Al massimo uno, con la durata |
| Danno · Gittata · Area · Ricarica · Durata | Su una scala da 1 a 5 (3 = media), come le statistiche dei mostri; i numeri veri si ricavano quando la mossa entra nel gioco. Le statistiche del mostro li moltiplicano (`DESIGN.md`) |
| Potenziamenti | Cosa possono cambiare le carte (sezione 5) |
| Carattere | Uno dei 12, per i colpi legati (sezione 10) |
| Note | Da dove nasce (per le firme: cosa si vede sullo sprite) |

Esempio, con una mossa che c'è già nel codice (i numeri sono quelli veri di `data/techniques/scatto_di_volpe.tres`, al posto della scala da 1 a 5):

| Campo | Scatto di volpe |
| --- | --- |
| Tipo | Catalogo dell'elemento (Fuoco), se si tiene così |
| Mira · Effetto · Stato | Linea · Scatto · nessuno |
| Danno · Gittata · Area · Ricarica · Durata | 16 · 10 unità · linea larga 1 unità · 6 s · — |
| Potenziamenti | per esempio più danno, più gittata, fuoco a terra lungo la linea (stato: danno nel tempo) |

---

## 4. I cataloghi

Due cataloghi (deciso). Una mossa di catalogo la possono imparare molti mostri; le mosse firma no.

### Catalogo dell'elemento

Le mosse di un elemento: le possono imparare i mostri che hanno quell'elemento, primo o secondo.

**Proposta:** ogni catalogo ha 8-10 mosse e **solo alcuni gesti** (deciso da Davide il 2026-12-03: non tutti gli elementi hanno tutti i gesti; quali, si decide dal significato dell'elemento). Il significato e il ruolo di ogni elemento sono in `DESIGN.md`, sezione Elementi, "Cosa sono gli elementi". **I gesti di ogni elemento** (decisi da Davide il 2026-12-03, dal significato degli elementi). I gesti sono 17: i 15 ricavati dalle mosse di oggi più **Evocazione** (qualcosa che resta sul campo e combatte da solo, dalla Natura) e **Barriera** (un muro che ferma i nemici, da Terra e Metallo). Ogni elemento ne ha 6-8; ogni gesto è in almeno due elementi.

| Gesto | Fuoco | Acqua | Terra | Natura | Aria | Fulmine | Metallo | Corruzione |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1. Colpo su un punto | ● |  | ● | ● |  | ● |  | ● |
| 2. Salto su un punto | ● |  | ● |  |  |  |  |  |
| 3. Scatto in linea | ● |  |  |  | ● | ● | ● |  |
| 4. Linea lunga | ● | ● | ● |  | ● | ● | ● |  |
| 5. Cono davanti | ● | ● |  | ● | ● |  |  | ● |
| 6. Onda attorno a sé |  | ● | ● | ● |  | ● | ● |  |
| 7. Colpo singolo forte |  |  |  |  | ● |  | ● | ● |
| 8. Area che resta | ● |  | ● | ● |  |  |  | ● |
| 9. Pioggia |  | ● | ● |  |  | ● |  |  |
| 10. Catena |  |  |  |  |  | ● |  | ● |
| 11. Risucchio |  | ● |  |  | ● |  |  |  |
| 12. Trappola |  |  |  | ● |  |  | ● |  |
| 13. Esca |  |  |  | ● |  |  |  | ● |
| 14. Protezione del domatore |  | ● |  |  |  |  | ● |  |
| 15. Potenziamento |  |  |  |  | ● | ● |  | ● |
| 16. Evocazione (nuovo) |  |  |  | ● |  |  |  | ● |
| 17. Barriera (nuovo) |  |  | ● |  |  |  | ● |  |

Note: il Potenziamento della Corruzione è *a costo* (più forza in cambio di un rischio); la Protezione del Metallo è una corazza; il Potenziamento dell'Aria è lo slancio (velocità di movimento e d'attacco), quello del Fulmine accorcia le ricariche.


### I cataloghi degli elementi

Si fanno un elemento alla volta (Davide, 2026-12-03). Ogni mossa lascia lo stato del suo elemento. I numeri si scrivono **leggera, media o pesante**; quelli veri si mettono quando la mossa entra nel gioco.

**I nomi** (regola decisa da Davide il 2026-12-03, guardando Pokémon, Temtem, Coromon e Cassette Beasts): in **inglese**, perché il gioco uscirà soprattutto in inglese; al massimo due o tre parole, da capire al volo durante il Focus. Si fanno in uno di tre modi:

1. **Una parola che dice l'azione dell'elemento** (Flare, Wildfire): per le mosse semplici.
2. **Parola dell'elemento + forma del colpo** (Lava Flow, Flame Lance): la seconda parola dice il gesto.
3. **Un modo di dire con l'elemento dentro** (Powder Keg, Fan the Flames): per le mosse che hanno un trucco.

Niente nomi già usati da quei giochi. L'italiano accanto serve solo ai documenti, e non deve coincidere con il nome di una reazione. La regola vale anche per le **mosse firma** (Davide, 2026-12-04); i **nomi dei mostri** invece restano come sono.

#### Fuoco (approvato da Davide il 2026-12-03)

*Riviste col passo N7 (2026-12-27): a far bruciare i nemici sono solo Hot Breath e Fan the Flames (che fa crescere la bruciatura che c'è). Le altre lasciano il segno del Fuoco. Schede in `nuovo_sistema/mosse_di_fuoco.md`.*

| # | Nome | Italiano | Gesto | Cosa fa | Numeri | Da dove viene |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | **Flare** | Fiammata | Colpo su un punto | Una piccola esplosione dove si mira. Se chi la prende brucia già, ridà un po' di Focus | Leggera | nuova |
| 2 | **Powder Keg** | Polveriera | Colpo su un punto | Un'esplosione grande che scoppia un attimo dopo: va mirata dove i nemici saranno. Chi brucia prende subito il fuoco che gli restava, una volta e mezza, e si spegne (dal 2026-12-27, come faceva già nel duello) | Pesante | nuova |
| 3 | **Hot Hop** | Saltello rovente | Salto su un punto | Salta sul punto, colpisce all'arrivo e torna dov'era | Media | nuova; diversa da Flèche del furetto, che resta lì e consuma l'ardore |
| 4 | **Blaze Trail** | Scia ardente | Scatto in linea | Percorre la linea senza ferire e lascia una striscia di fuoco che brucia chi ci passa | Media | dalla scheda del furetto (Scatto fiammante); assorbe lo Scatto di volpe del codice |
| 5 | **Lava Flow** | Colata lavica | Linea lunga | Scorre piano in avanti e resta a terra; a chi ci sta sopra la bruciatura non si spegne | Media | dal codice (Colata) |
| 6 | **Flame Lance** | Lancia di fuoco | Linea lunga | Un getto che trapassa la fila: +15% di danno per ogni nemico già attraversato, al massimo +75% | Leggera | nuova |
| 7 | **Hot Breath** | Fiato rovente | Cono | Un soffio corto: poco danno, ma fa bruciare tutti | Leggera | nuova |
| 8 | **Fan the Flames** | Soffiare sul fuoco | Cono | Niente danno: a chi brucia già la bruciatura cresce di due passi | Leggera (forte di effetto) | nuova |
| 9 | **Wildfire** | Rogo | Area che resta | Un cerchio di fuoco che resta e si allarga ogni volta che un nemico ci cade dentro, al massimo del doppio | Pesante | nuova |

La **Fonte termale** del codice (cura il domatore e scotta chi gli sta attorno) passa al catalogo dell'**Acqua** (Davide, 2026-12-03): il Fuoco non protegge.

#### Acqua (approvato da Davide il 2026-12-03)

Il flusso e la memoria: cura, protezione e controllo. Ha più mosse di protezione degli altri elementi, perché è il suo ruolo.

*Riviste col passo N7 (2026-12-27): a rallentare è solo Sea Spray; le altre che colpiscono lasciano il segno dell'Acqua. Schede in `nuovo_sistema/mosse_di_acqua.md`.*

| # | Nome | Italiano | Gesto | Cosa fa | Numeri | Da dove viene |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | **Water Jet** | Getto d'acqua | Linea lunga | Un getto che trapassa la fila. +80% di danno a chi è rallentato, stordito o fermo in una trappola | Leggera | nuova |
| 2 | **Sea Spray** | Spruzzo di mare | Cono | Niente danno né segno: chi è nel cono resta quasi fermo per qualche secondo | Leggera (forte di effetto) | nuova |
| 3 | **Rogue Wave** | Onda anomala | Cono | Un'onda larga che porta tutti nello stesso punto, ammucchiati | Media | dal codice (la Marea dell'Ondina) |
| 4 | **Ripple** | Increspatura | Onda attorno a sé | Un anello d'acqua attorno al mostro: piccolo danno, e il segno vale per due reazioni (la seconda a metà) | Leggera | nuova |
| 5 | **Downpour** | Acquazzone | Pioggia | Una nuvola sta sopra un nemico e lo segue; se lui cade passa al più vicino. Bagna ognuno una volta sola | Media | dal codice (il Diluvio), senza la cura del domatore: un effetto principale per mossa |
| 6 | **Undertow** | Corrente di ritorno | Risucchio | Trascina verso il mostro i nemici attorno, per raggrupparli per gli altri | Media | nuova; diversa da Maelstrom della medusa, che li tira in un punto lontano. In italiano non "Risacca": è la reazione Acqua + Aria |
| 7 | **Bubble Guard** | Bolla protettiva | Protezione del domatore | Una bolla su chi si sceglie, domatore o mostro: per 3 secondi non prende danno | Leggera | dal codice (la Bolla sul domatore) |
| 8 | **Hot Spring** | Fonte termale | Protezione del domatore | Una pozza sotto il domatore: guariscono lui e i mostri che ci stanno dentro. Ai nemici non fa niente | Media | dal codice, spostata dal Fuoco |
| 9 | **Ebb Tide** | Riflusso | Protezione del domatore | Domatore e mostri recuperano la vita persa negli ultimi secondi; chi è appena andato a terra si rialza | Pesante | nuova: è la memoria dell'Acqua |

#### Terra (approvato da Davide il 2026-12-03)

Ciò che resta: il campo di battaglia, i colpi dal basso, i nemici a terra. Le firme della talpa restano fuori (Fault Line apre una crepa lungo una linea, Undermine esce sotto i nemici), quindi qui le mosse fanno altro. **Nessuna mossa manda a terra direttamente** (Davide: sarebbe troppo forte): lo fanno lo sbilanciato e le debolezze, come per tutti.

*Riviste col passo N7 (2026-12-27): a sbilanciare sono solo Tremor e Upheaval; le altre che colpiscono lasciano il segno della Terra. Schede in `nuovo_sistema/mosse_di_terra.md`.*

| # | Nome | Italiano | Gesto | Cosa fa | Numeri | Da dove viene |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | **Boulder Toss** | Lancio di macigno | Colpo su un punto | Un macigno lanciato dove si mira: chi sta proprio nel mezzo prende il triplo, chi è attorno il danno normale | Media | dal codice (Sasso lanciato) |
| 2 | **Upheaval** | Sollevamento | Colpo su un punto | Un pilastro di roccia spunta sotto il punto: lo sbilanciato che lascia fa cadere tre volte invece di una | Pesante | nuova |
| 3 | **Ground Pound** | Schianto | Salto su un punto | Il mostro salta e piomba giù: più lungo è il salto, più fa male (al massimo il doppio) | Media | nuova |
| 4 | **Rolling Stone** | Masso che rotola | Linea lunga | Un masso rotola lungo la linea e travolge chi incontra | Media | nuova |
| 5 | **Tremor** | Scossa | Onda attorno a sé | Il mostro batte a terra: poco danno, ma sbilancia tutti attorno | Leggera (forte di effetto) | nuova |
| 6 | **Sinkhole** | Voragine | Area che resta | Un cerchio dove il terreno cede: ferisce chi ci passa, e chi è a terra lì dentro ci resta finché non si richiude | Media | nuova |
| 7 | **Crystal Shower** | Pioggia di cristalli | Pioggia | Cristalli che cadono su un'area e restano conficcati, al massimo 4 per nemico: quando il nemico cade scoppiano tutti | Media | dal codice |
| 8 | **Rampart** | Bastione | Barriera | Un muro di roccia dove si mira: i nemici non passano e devono girarci attorno | Leggera | nuova |
| 9 | **Standing Stones** | Cerchio di pietre | Barriera | Un anello di pietre attorno al domatore: per qualche secondo i nemici restano fuori | Pesante | nuova |

#### Le barriere (decise da Davide il 2026-12-04)

Valgono per tutte le barriere: Rampart e Standing Stones (Terra), Hedgehog (Metallo).

- **Fermano solo i nemici.** Domatore, mostri e i loro colpi le attraversano.
- **Davanti a una barriera il nemico si ferma e la colpisce** finché non si rompe (Davide). Una barriera ha una **vita sua**, un numero della mossa; i colpi dei nemici la consumano come consumerebbero la vita del domatore. I nemici che non la trovano sulla strada proseguono dritti verso il domatore.
- **Dura a tempo, ma si rompe prima** se i nemici la colpiscono abbastanza (Davide). Durata e vita sono numeri della mossa che le carte possono far crescere.
- **Gli anelli restano dove nascono** (Davide): Standing Stones resta dove era il domatore, Hedgehog dove era il mostro. Chi li ha creati può uscirne, ma fuori non è più protetto. Un anello ha una vita sola: quando si rompe, sparisce tutto.
- **Élite e boss si comportano come l'orda** (Davide): si fermano e la colpiscono. Colpendo più forte, la rompono prima.
- Rampart si mette **di traverso** rispetto alla direzione della mira, come una T.
- Quando nasce un anello, i nemici già dentro vengono **spinti fuori**.
- Un nemico **spinto o trascinato** contro una barriera (Rogue Wave, Maelstrom...) si ferma lì e non la attraversa.
- **Hedgehog** ferisce chi lo colpisce: i nemici che lo attaccano prendono danno.

Nel codice dal passo M23 (2026-12-05): Rampart e Hedgehog. Le barriere le tiene il combattimento (vita e durata) e le passa all'orda come dati, che le usa come ostacoli nel suo ciclo; le disegna BarrierView. Standing Stones non è ancora scritta (non è in nessuna lista delle 8 linee). Fermano solo i corpi dei nemici: colpi, onde, anelli che si allargano e aree le attraversano; spinte, risucchi e ritiri si fermano contro.

#### Natura (approvato da Davide il 2026-12-03)

La crescita: cose che si moltiplicano e durano, evocazioni. Le firme della lumaca restano fuori (Unfurl strappa i rovi, Frond Fan spinge e fa crescere i rovi), e i rovi che crescono col tempo sono la sua meccanica: restano solo suoi. Lo **Slancio** del codice passa al catalogo dell'**Aria** (Davide, 2026-12-03): il potenziamento di velocità è dell'Aria, la Natura non ha quel gesto.

*Riviste col passo N7 (2026-12-27): a indebolire sono solo Spore Burst e Fairy Ring; le altre che colpiscono lasciano il segno della Natura. Schede in `nuovo_sistema/mosse_di_natura.md`.*

| # | Nome | Italiano | Gesto | Cosa fa | Numeri | Da dove viene |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | **Spore Burst** | Sbuffo di spore | Cono | Uno sbuffo di spore a cono: poco danno, e chi è preso resta molto indebolito | Leggera (forte di effetto) | nuova |
| 2 | **Thorn Volley** | Raffica di spine | Cono | Spine a ventaglio, ognuna sul primo nemico che trova. Una in più per ogni trappola, zona, muro o creatura della squadra, al massimo 6 | Media | nuova |
| 3 | **Bloom** | Sboccio | Onda attorno a sé | Un anello di petali si apre attorno al mostro e si allarga piano | Leggera | nuova; in italiano non "Fioritura": è la reazione Acqua + Natura |
| 4 | **Bramble Patch** | Roveto | Area che resta | Rovi attorno al mostro: ferisce solo chi ci si muove dentro, anche spinto, di più se fa tanta strada. Durano di più per ogni altra mossa di Natura usata intanto | Media | dal codice (Campo di rovi) |
| 5 | **Fairy Ring** | Cerchio delle fate | Area che resta | Un cerchio di funghi che resta a lungo: chi è dentro è indebolito, appena esce torna forte. Uno per mostro | Leggera | nuova |
| 6 | **Flytrap** | Pianta carnivora | Trappola | Una pianta carnivora: morde forte il primo che la tocca e lo tiene chiuso finché non si riapre | Media | nuova |
| 7 | **Puffball** | Vescia | Trappola | Tre funghi: chi ne pesta uno lo fa scoppiare, un po' di danno e il segno a chi è attorno | Leggera | nuova |
| 8 | **Honeypot** | Vaso di miele | Esca | Un fiore dolcissimo dove si mira: per qualche secondo attira i nemici vicini | Media | nuova |
| 9 | **Sproutlings** | Germogli | Evocazione | Tre germogli che combattono da soli per qualche secondo; ogni nemico che uccidono ne fa nascere un altro, fino a un massimo | Pesante | nuova |

#### Aria (approvato da Davide il 2026-12-03)

Ciò che passa: velocità, colpi su un nemico solo, potenziamenti di movimento e velocità d'attacco. Le firme del colibrì restano fuori (Wing Frenzy porta al massimo il suo battito, Heartpiercer è un colpo enorme su un solo nemico): qui i potenziamenti vanno alla squadra o al domatore, e i colpi singoli sono più leggeri.

*Riviste col passo N7 (2026-12-27): a confondere è solo Sirocco. Schede in `nuovo_sistema/mosse_di_aria.md`.*

| # | Nome | Italiano | Gesto | Cosa fa | Numeri | Da dove viene |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | **Slipstream** | Scia di vento | Scatto in linea | Il mostro sfreccia lungo la linea e ferisce chi attraversa; se passa sul domatore lo porta con sé fino in fondo, e intanto nessuno lo colpisce | Media | nuova |
| 2 | **Wind Shear** | Lama di vento | Linea lunga | Una lama d'aria sottile che trapassa tutta la fila: due tagli a chi ha due stati diversi | Leggera | nuova |
| 3 | **Sirocco** | Scirocco | Cono | Vento caldo e soffocante: poco danno, ma confonde a lungo. È l'unica d'Aria che confonde | Leggera (forte di effetto) | nuova |
| 4 | **Headwind** | Vento contrario | Cono | Un vento che resta qualche secondo: chi ci cammina contro è quasi fermo e si ferisce | Media | nuova |
| 5 | **Needlestorm** | Tempesta di aghi | Colpo singolo | Per qualche secondo aghi a raffica sul nemico più vicino al cursore; se cade passano a chi gli sta vicino, o al più vicino al domatore | Media | dal codice; prima colpiva a caso attorno al mostro, ma l'Aria non ha pioggia né onda (Davide, 2026-12-03) |
| 6 | **Downdraft** | Raffica discendente | Colpo singolo forte | Una colonna d'aria piomba su un solo nemico: tanto danno, quasi il doppio se è confuso, e la confusione finisce | Pesante | nuova |
| 7 | **Dust Devil** | Mulinello | Risucchio | Un mulinello dove si mira: risucchia i nemici e li ferisce, di più se dentro sono in tanti | Media | nuova |
| 8 | **Second Wind** | Secondo fiato | Potenziamento | Tutta la squadra si muove e attacca più in fretta per qualche secondo, e anche il domatore corre di più | Media | dal codice (lo Slancio, dalla Natura) |
| 9 | **Fleetfoot** | Piè veloce | Potenziamento | Il domatore corre più veloce per qualche secondo, per scappare | Leggera | nuova |

#### Fulmine (approvato da Davide il 2026-12-03)

L'istante: ricariche brevi, danni ad area. Il suo potenziamento accorcia le ricariche. Le firme del lemure restano fuori (Blow a Fuse svuota la batteria, Stormcatcher attira i fulmini su di lui). **Otto mosse** invece di nove: i suoi gesti sono più stretti (Davide, 2026-12-03).

*Riviste col passo N7 (2026-12-27): a caricare è solo Ball Lightning. Schede in `nuovo_sistema/mosse_di_fulmine.md`.*

| # | Nome | Italiano | Gesto | Cosa fa | Numeri | Da dove viene |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | **Skybolt** | Saetta | Colpo su un punto | Un fulmine dove si mira, con una ricarica molto breve; se prende chi è carico torna un po' di Focus | Leggera | dal codice (Fulmine mirato) |
| 2 | **Ball Lightning** | Fulmine globulare | Colpo su un punto | Una sfera che scoppia dove si mira: poco danno, ma carica tutti quelli nell'area, e ogni carico dà due scariche | Leggera (forte di effetto) | nuova |
| 3 | **Flash Step** | Passo di lampo | Scatto in linea | Il mostro diventa un lampo, riappare in fondo alla linea (anche oltre rocce e acqua) e colpisce tutto in mezzo; se apre la raffica fa molto più male | Media | nuova |
| 4 | **Static Pulse** | Impulso statico | Onda attorno a sé | Un anello di scariche attorno al mostro, che poi resta elettrico qualche secondo: chi gli passa vicinissimo prende la scossa | Leggera | nuova |
| 5 | **Forked Lightning** | Fulmine ramificato | Catena | Il colpo salta da un nemico ai vicini; i salti su chi ha già uno stato non si contano, fino a un massimo | Media | dal codice (Lampo a catena) |
| 6 | **Thunderhead** | Cumulonembo | Pioggia | Per qualche secondo cadono fulmini a caso attorno al mostro | Pesante | dal codice (il Temporale, rinominato) |
| 7 | **Quick Charge** | Ricarica rapida | Potenziamento | Per qualche secondo le tecniche della squadra si ricaricano più in fretta, tranne sé stessa | Media | dal codice (Scintilla a tutti), **solo le ricariche**: attaccare più in fretta è di Second Wind dell'Aria (Davide, 2026-12-03) |
| 8 | **Overclock** | Sovraccarico | Potenziamento | La prossima mossa della squadra parte due volte: la seconda è gratis e vale metà | Pesante | nuova |

#### Metallo (approvato da Davide il 2026-12-03)

Ciò che è fissato e che ferma: l'arma, colpi precisi su un punto o una linea, trappole. Le firme della tartaruga restano fuori (Bear Trap inchioda e mette all'amo, Clamp Down è il morso enorme); la Carica d'acciaio è nel catalogo del corpo. Le protezioni si distinguono da quelle dell'Acqua: Bubble Guard annulla tutto il danno per un attimo, Ironclad lo riduce per più tempo.

*Riviste col passo N7 (2026-12-27): a rompere l'armatura sono solo Can Opener e, finché ci si sta sopra, Caltrops. Schede in `nuovo_sistema/mosse_di_metallo.md`.*

| # | Nome | Italiano | Gesto | Cosa fa | Numeri | Da dove viene |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | **Bayonet Charge** | Carica alla baionetta | Scatto in linea | Il mostro scatta lungo la linea; si ferma sul primo élite che incontra e lo infilza, con molto più danno | Media | nuova |
| 2 | **Railshot** | Colpo di rotaia | Linea lunga | Un proiettile d'acciaio velocissimo che trapassa tutta la fila; più danno a chi ha l'armatura rotta | Media | nuova |
| 3 | **Coup de Grâce** | Colpo di grazia | Colpo singolo forte | Un colpo su un solo nemico; se ha poca vita, sotto una soglia piccola, lo finisce subito (la regola dei colpi che uccidono delle reazioni: soglia piccola, più debole sugli élite; Davide, 2026-12-03) | Pesante | nuova |
| 4 | **Can Opener** | Apriscatole | Colpo singolo | Poco danno, ma l'armatura rotta che lascia è forte e lunga | Leggera (forte di effetto) | nuova |
| 5 | **Caltrops** | Triboli | Trappola | Sparge triboli dove si mira: chi ci passa prende danno e, finché ci sta sopra, ha l'armatura rotta | Leggera | nuova |
| 6 | **Tripwire** | Filo d'inciampo | Trappola | Un filo teso dal mostro al cursore: il primo nemico che lo tocca lo fa scattare, e un attimo dopo escono le lame su tutto il filo | Media | nuova |
| 7 | **Ironclad** | Corazzato | Protezione del domatore | Chi scegli, domatore o mostro, prende meno danno per qualche secondo | Media | nuova |
| 8 | **Parry** | Parata | Protezione del domatore | Il domatore para il prossimo colpo e lo restituisce a chi l'ha dato | Leggera | nuova |
| 9 | **Hedgehog** | Riccio | Barriera | Un anello di spuntoni d'acciaio attorno al mostro: i nemici non passano, e chi li tocca prende danno | Pesante | dal codice (Dominio minerale), ora barriera: niente terrore quando uccide né sanguinamento (Davide, 2026-12-03). Il Panico della tartaruga funziona con qualunque mossa di controllo |

#### Corruzione (approvato da Davide il 2026-12-03)

Ciò che non dovrebbe succedere: danno alto, a doppio taglio, mai knockdown. Le firme del tasso restano fuori (l'occhio terrorizza e fa salire la fame, Ravage la sazia). Ogni mossa paga un prezzo: quasi tutte solo col **corrotto**, che è già a doppio taglio; quattro hanno un prezzo in più (Davide, 2026-12-03).

*Riviste col passo N7 (2026-12-27): a corrompere è solo Miasma. Schede in `nuovo_sistema/mosse_di_corruzione.md`.*

| # | Nome | Italiano | Gesto | Cosa fa | Il prezzo | Numeri | Da dove viene |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | **Grave Burst** | Scoppio dalla fossa | Colpo su un punto | Un'esplosione esce dal terreno dove si mira; chi è corrotto prende molto più danno, e il corrotto finisce | nessuno | Pesante | dal codice (Raggio dal sottosuolo) |
| 2 | **Miasma** | Miasma | Cono | Poco danno, ma corrompe tutti quelli nel cono | il corrotto | Leggera (forte di effetto) | nuova |
| 3 | **Wither** | Avvizzimento | Colpo singolo forte | Un nemico solo perde una parte della sua vita massima, meno sugli élite; di più se è corrotto | nessuno | Pesante | nuova |
| 4 | **Blight** | Piaga | Area che resta | Un'area che fa tanto danno a chi ci sta dentro | i nemici dentro si muovono più in fretta | Media | nuova |
| 5 | **Contagion** | Contagio | Catena | Tocca un nemico e passa ai vicini tutti gli stati che ha addosso, a metà | nessuno | Media | nuova |
| 6 | **False Idol** | Falso idolo | Esca | Un idolo deforme dove si mira attira i nemici vicini; chi lo tocca diventa corrotto | il corrotto | Media | nuova |
| 7 | **Shadow Brood** | Covata | Evocazione | Una covata di piccole creature deformi che sbranano i nemici per qualche secondo; ogni nemico finito le fa restare un po' di più, fino a un massimo | costa un po' di vita al domatore | Pesante | nuova |
| 8 | **Bloodlust** | Sete di sangue | Potenziamento a costo | Per qualche secondo la squadra fa molto più danno | intanto il domatore prende più danno | Media | nuova |
| 9 | **Borrowed Time** | Tempo in prestito | Potenziamento a costo | La prossima tecnica della squadra non costa Focus ("prendi ora, paghi dopo": il tempo, come il significato degli elementi) | quella dopo costa il doppio | Media | nuova |

**Tutti gli 8 cataloghi degli elementi sono fatti** (71 mosse). Manca il catalogo del corpo.

### Catalogo del corpo

Le mosse legate a una parte del corpo: le può imparare chi ha quella parte (si vede sullo sprite), e **prendono l'elemento del mostro**. Così la regola "ogni mossa nasce dallo sprite" vale anche per il catalogo.

**Mostri con due elementi** (Davide, 2026-12-04): **decide la parte del corpo, dal disegno.** Se nello sprite la parte ha un elemento, le sue mosse prendono quello: le ali di fuoco della falena (Corruzione / Fuoco) fanno mosse di Fuoco, i suoi occhi rosa mosse di Corruzione; le ali della sfinge (Terra / Aria) sono d'Aria; gli artigli rosa del coniglio (Natura / Corruzione) sono di Corruzione. Se la parte non ha un elemento chiaro, le sue mosse prendono il **primo elemento**. La scheda del mostro scrive l'elemento accanto a ogni parte. **Se una parte cambia elemento evolvendo** (per esempio ali che si accendono di fuoco allo stadio 2), le sue mosse cambiano elemento insieme al disegno.

**Le parti**, ricavate dai 16 mostri disegnati. Per le linee del secondo giro la tabella dice l'elemento della parte e da che stadio c'è, come nelle loro schede (aggiornata il 2026-12-04, quando Davide ha approvato le schede 10-16; prima era una proposta fatta guardando i disegni):

| Parte | Chi ce l'ha, fra le 16 linee | Esempi di mossa |
| --- | --- | --- |
| Morso (fauci, becco) | furetto, tartaruga, tasso · barracuda (Acqua), squalo (Metallo), leone (stadio 3, Aria), lombrico (stadio 3, Terra) | morso singolo forte, morso ad arco |
| Artigli e zampe | talpa, tasso · sfinge (Terra), coniglio (Corruzione), leone (Natura) | graffio a raffica, crepa in linea |
| Coda | furetto, lemure · sfinge (Terra), coniglio (stadio 3, Corruzione), leone (Natura). Lo scarabeo non ce l'ha: negli sprite non c'è | frustata attorno a sé, colpo che respinge |
| Ali | colibrì · falena (stadio 3, Fuoco), sfinge (stadi 2 e 3, Aria), scarabeo (stadio 3, Fuoco) | raffica di vento in cono, scatto in volo |
| Occhi | medusa, tasso · falena (Corruzione) | sguardo in cono che lascia uno stato |
| Corpo e guscio | tartaruga, talpa · scarabeo (Metallo), squalo (Metallo), lombrico (Terra; Fulmine allo stadio 3, quando è quasi tutto vetro) | carica, scudo, pestone attorno a sé |
| Tentacoli e appendici | medusa, lumaca (antenne) | presa che risucchia, sferzata |

Le mosse del corpo lasciano lo **stato del loro elemento** (quello della parte; per un mostro a un elemento, il suo): un morso di Fuoco lascia la bruciatura, un morso di Metallo l'armatura rotta, un morso di Corruzione il corrotto. Così un morso di Fuoco e uno di Metallo sono davvero diversi.

#### Le mosse del corpo (approvate da Davide il 2026-12-03)

Due per parte, una leggera e una più forte. I nomi dicono la parte e il gesto, non l'elemento (lo prendono dalla parte del corpo del mostro). Il catalogo non ripete le firme che usano una parte: lo sguardo in cono è della medusa e del tasso, la crepa degli artigli della talpa, il morso enorme della tartaruga. **Mantello** (furetto), **felce** (lumaca) e **cristalli** (la corona della talpa allo stadio 3) non sono parti del catalogo (Davide, 2026-12-03).

*Riviste col passo N7 (2026-12-27): schede in `nuovo_sistema/mosse_di_corpo.md`. A lasciare lo stato del proprio elemento è solo Evil Eye; le altre lasciano il segno, e Wing Buffet, Tangle, Grapple ed Evil Eye non fanno danno.*

| Parte | Nome | Italiano | Gesto | Cosa fa | Numeri | Da dove viene |
| --- | --- | --- | --- | --- | --- | --- |
| Morso | **Snap** | Schiocco | Cono | Un morso ad arco, corto e ampio, con ricarica breve | Leggera | nuova |
| Morso | **Chomp** | Morso | Colpo singolo forte | Un morso forte sul nemico più vicino davanti; fa più danno se il nemico ha già lo stato della mossa (un morso di Fuoco su chi brucia; Davide, 2026-12-04) | Media | dal codice (Morso sul corrotto, reso valido per tutti gli elementi; Davide, 2026-12-03) |
| Morso | **Latch On** | Non mollare la presa | Colpo singolo forte | Salta addosso a un nemico e non lo molla: restano fermi tutti e due per 4 secondi (2 se è un élite) e intanto il mostro non attacca. Se il nemico cade, è subito libero. Niente danno né segno | Media | nuova del passo N7 (2026-12-27), al posto di Snap. Alterazione: **Stato più forte:** finché lo tiene, il nemico prende il 30% di danno in più |
| Morso | **Feast** | Banchetto | Cono | Un morso largo davanti a sé. Chi è a terra prende il doppio, e per ogni nemico a terra che morde recupera l'1,5% di vita (al massimo il 9%, cresce con l'Affinità) chi sta peggio fra chi morde e il domatore | Media | nuova (2026-12-27, "Sì, tutti e quattro" di Davide), per l'archetipo Tutti giù. Alterazione: **Scambio:** cura tutti e due, ma la metà |
| Artigli e zampe | **Flurry** | Raffica di graffi | Colpo singolo forte | Graffi a raffica sul nemico più vicino | Leggera | nuova |
| Artigli e zampe | **Rend** | Squarcio | Cono | Un'artigliata in un cono corto che riapre le ferite: chi brucia, o è dentro un'area che fa danno, prende subito 2 secondi di quel danno in più, senza accorciarlo | Media | nuova |
| Coda | **Whiplash** | Colpo di frusta | Linea lunga | Una frustata corta in linea: fa più danno con la punta | Leggera | nuova |
| Coda | **Tail Sweep** | Spazzata di coda | Onda attorno a sé | Due giri di coda attorno a sé, uno all'andata e uno al ritorno; niente spinta | Media | dal codice (Frustata di coda) |
| Ali | **Wing Buffet** | Colpo d'ali | Cono | Un battito d'ali in cono che spinge molto indietro; niente danno | Leggera | nuova |
| Ali | **Feather Dart** | Dardo di piuma | Linea lunga | Una piuma che trapassa, si pianta in fondo e dopo 2 secondi torna, riprendendo chi trova al 70% del danno | Media | dal codice (Piuma tagliente) |
| Occhi | **Evil Eye** | Malocchio | Colpo singolo forte | Uno sguardo su un nemico solo: lascia lo stato del suo elemento e raddoppia quanto durano tutti quelli che ha addosso, al massimo 12 secondi; niente danno | Leggera | nuova; niente coni, che sono delle firme di medusa e tasso (Davide, 2026-12-03) |
| Occhi | **Eye Beam** | Raggio dagli occhi | Linea lunga | Un raggio sottile in linea lunga: la resistenza dei nemici non conta | Media | nuova |
| Corpo e guscio | **Bodyguard** | Guardia del corpo | Protezione del domatore | Il mostro corre dal domatore e gli fa da scudo: per qualche secondo il domatore prende metà danno | Leggera | nuova |
| Corpo e guscio | **Battering Ram** | Ariete | Scatto in linea | Uno scatto in linea che colpisce chi incontra e lo spinge da parte | Media | dal codice (Carica d'acciaio) |
| Corpo e guscio | **Backlash** | Contraccolpo | Protezione | Uno scudo su un alleato, domatore compreso: il 20% della sua vita, 7 secondi. Si ricorda ogni colpo che ferma; quando si rompe, finisce o cade chi lo porta, scoppia e restituisce tutto a chi è vicino (danno pieno se si è consumato tutto). Se non ferma niente non succede niente | Media | nuova (2026-12-27, "Sì, tutti e quattro" di Davide), per l'archetipo Il muro che morde. Alterazione: **Scambio:** lo scudo è la metà, ma restituisce il doppio |
| Tentacoli e appendici | **Tangle** | Groviglio | Cono | I tentacoli si allungano in cono e trattengono tutti per 2 secondi (**stordito**); niente danno | Leggera | nuova |
| Tentacoli e appendici | **Grapple** | Presa | Risucchio | Afferra il nemico più vicino al cursore e lo trascina vicino al mostro; niente danno | Media | nuova |

Le linee del secondo giro (`LINEE_EVOLUTIVE.md`, sezioni 9-16) potranno portare parti nuove: si aggiungono qui quando arrivano.

### Le mosse a due scheletri (approvate da Davide il 2026-12-28)

Un Colpo più un altro scheletro, tutti e due più deboli. Schede in `nuovo_sistema/mosse_a_due_scheletri.md`; i dati li scrive `tools/mixed_moves.py`. Portano tre gesti nuovi nella tabella di sopra: Metallo attorno a sé (Whetstone), Natura su un punto (Taproot), Fulmine in linea lunga (Live Wire).

| Nome | Italiano | Elemento o parte | Gesto | Cosa fa | Alterazione propria |
| --- | --- | --- | --- | --- | --- |
| **Pass the Torch** | Passa la fiaccola | Fuoco | Colpo su un punto | La prossima mossa di un altro mostro che ferisce fa anche bruciare | Passa ai due compagni dopo, ma brucia la metà |
| **Whetstone** | Pietra per affilare | Metallo | Onda attorno a sé | Il compagno più vicino per 8 secondi non sente le resistenze | Affila chi la usa invece del compagno |
| **Stampede** | Carica della mandria | Zampe e zoccoli | Scatto in linea | Va e torna; ogni nemico a terra calpestato rende più veloci squadra e domatore | Solo i mostri, ma il doppio |
| **Taproot** | Radice profonda | Natura | Colpo su un punto | Ogni nemico sopra una cosa della squadra cura chi sta peggio | Cura solo il domatore, una volta e mezza |
| **Bloodletting** | Salasso | Corruzione | Cono davanti | Toglie il corrotto e cura il domatore | Cura il mostro ferito peggio |
| **Live Wire** | Filo scoperto | Fulmine | Linea lunga | Il filo resta a terra e carica chi lo attraversa | Un cerchio attorno al mostro |
| **Flotsam** | Relitti | Acqua | Linea lunga | Porta con sé le cose della squadra | Le riporta vicino al domatore |
| **Hit and Run** | Mordi e fuggi | Zampe e ali | Colpo singolo forte | Colpisce ed esce: entra un compagno dalla riserva | Chi entra colpisce il 40% più forte, ma il cambio si ricarica in una volta e mezza |

### Mosse firma

Due per linea, solo sue, nate da quello che il mostro ha sullo sprite e che il catalogo non copre (la tagliola della tartaruga, la batteria del lemure, la trivella della talpa). La scheda della linea dice quando si sbloccano. Una mossa firma è la cosa che il giocatore ricorda di quel mostro: non deve somigliare a una mossa di catalogo.

---

## 5. Come si imparano, si scelgono e si potenziano

- **Inizio run:** per ogni mostro il giocatore sceglie 2 mosse dal **gruppo d'inizio** della linea (3-4 mosse dei cataloghi, scritte nella scheda). Le firme già sbloccate ci sono da sole (Davide, 2026-12-03).
- **Firme fisse:** una firma, appena sbloccata, prende un posto e non si toglie più, né si sostituisce. Restano 2 posti per i cataloghi; prima che arrivi la seconda firma, i posti liberi sono 3 (Davide, 2026-12-03).
- **In battaglia:** 4 posti per mostro, quelli della ruota del Focus.
- **Mosse nuove**, in tre modi:
  - **livello**: ogni linea ha la sua lista, "al livello N può imparare questa mossa";
  - **obiettivi secondari**: come le imprese delle evoluzioni (N knockdown, N reazioni, N nemici di un elemento...); sono le mosse più forti o più strane della lista;
  - **una carta** del level-up: propone una mossa **della lista della linea** che il mostro non ha ancora, anche una di livello più alto (così la si anticipa); mai mosse fuori dalla lista (Davide, 2026-12-04).
- **Quando si sceglie:** la mossa imparata col livello o con un obiettivo non ferma il gioco: si propone **alla prossima pausa**, insieme alle carte del level-up del giocatore (Davide, 2026-12-04).
- **Posti pieni:** la mossa nuova sostituisce una mossa a scelta (mai una firma), oppure si rifiuta.
- **Quando arriva una firma e i posti sono pieni:** prende il posto di una mossa di catalogo a scelta del giocatore (Davide, 2026-12-03).
- **La tartaruga** ha le due firme allo stadio 1: con le 2 mosse d'inizio parte coi 4 posti pieni, e ogni mossa nuova ne sostituisce una. Va bene così (Davide, 2026-12-03).
- **Carte che potenziano** (la carta "tecnica" del level-up, `DESIGN.md`). **Proposta** di cosa possono cambiare, sempre su una mossa che il mostro ha:
  - un numero: più danno, più area, più gittata, ricarica più corta, durata più lunga;
  - uno stato in più, se la mossa non ne ha;
  - la forma: per esempio una linea che diventa tre linee a ventaglio, un cerchio che lascia l'area a terra.

  L'esempio che c'è già in `DESIGN.md` ("Colata lascia terreno ardente per 6 s invece di 4") è del primo tipo.
- **Quanti potenziamenti** (Davide, 2026-12-04): su ogni mossa al massimo **3 tipi** di potenziamento (per esempio più gittata, più danno, più area); **ogni tipo si può prendere più volte**, fino a **3 volte** (segnaposto, Davide 2026-12-04: si rivede giocando). Nessun limite per mostro. Prende il posto del vecchio "al massimo 4 carte per mostro", che veniva dai 4 tratti dalle carte, tolti il 2026-12-02. Lo **stato in più** e il **cambio di forma** si prendono **una volta sola** (non si possono sommare) e contano come uno dei 3 tipi (Davide, 2026-12-04).
- **Direzione** (Davide, 2026-12-04): servono **tanti potenziamenti che alterano la mossa** (come lo stato in più e il cambio di forma), non solo numeri più grandi.

### I potenziamenti che alterano la mossa (Davide, 2026-12-04)

Sei famiglie. La regola "un effetto principale e al massimo uno stato" (sezione 2) vale per la mossa di base: ogni alterazione può aggiungere un effetto in più.

| Famiglia | Cosa cambia | Esempi su mosse dei cataloghi |
| --- | --- | --- |
| **Forma** | Cambia la mira | Flame Lance diventa tre lance a ventaglio; Hot Breath diventa un cerchio attorno al mostro |
| **Stato più forte** (era "Stato in più": ogni mossa di catalogo lascia già lo stato del suo elemento; Davide, 2026-12-04) | Lo stato della mossa dura di più o cresce di più | Sea Spray: rallenta il doppio |
| **Finale** | Alla fine succede qualcos'altro | Boulder Toss si spacca in tre sassi; Rolling Stone, quando si ferma, lascia una voragine |
| **Scia** | Lascia qualcosa lungo il percorso | Slipstream lascia una scia di vento che confonde; Bayonet Charge lascia triboli |
| **Scambio** | Dà una cosa e ne toglie un'altra | Powder Keg molto più grande ma con ricarica doppia; Ripple con area metà ma danno doppio |
| **Raffica** | Cambia se la mossa è in una certa posizione della raffica del Focus | Flare, se è l'ultima della raffica, scoppia due volte. Vale per una mossa sola, quindi non duplica Duellista e Momento eroico del furetto, ma è da tenere d'occhio |

Regole:
- **Confine degli elementi:** un'alterazione usa solo i gesti e gli effetti dell'elemento della mossa (sezione 4), più le famiglie che vanno bene per tutti (forma, scambio, raffica). Una mossa di Fuoco può lasciare fuoco a terra, non risucchiare.
- **Niente alterazioni che rifanno una reazione:** per esempio niente "eco" (la mossa che si ripete da sola), che è la reazione Risacca (Acqua + Aria), e niente vortice che si sposta trascinando i nemici (Tempesta di sabbia).

#### Le alterazioni per gesto (Davide, 2026-12-04)

Ogni mossa ha **3 alterazioni**: le 2 del suo gesto (qui sotto, scritte una volta sola) e **1 sua**, scritta a mano nella riga del catalogo. Le carte propongono quelle 3, e la regola dei 3 tipi per mossa torna. Le alterazioni di un gesto vanno bene per tutti gli elementi che lo hanno: lasciano solo lo stato dell'elemento della mossa, o fanno danno. Le protezioni riguardano solo il domatore (i mostri non hanno vita).

**Raffica** (più presente, per legarla al Focus; Davide, 2026-12-04) ha quattro modi: la mossa è la **prima** della raffica, è l'**ultima**, cresce **per ogni altra tecnica** della raffica, o nella raffica c'è **un'altra tecnica dello stesso elemento**.

| Gesto | Alterazione 1 | Alterazione 2 |
| --- | --- | --- |
| 1. Colpo su un punto | **Forma:** tre colpi più piccoli a triangolo attorno al punto | **Raffica:** se nella raffica c'è un'altra tecnica dello stesso elemento, area doppia |
| 2. Salto su un punto | **Forma:** l'atterraggio diventa un anello che si allarga | **Scambio:** salta lontano il doppio, ricarica più lunga |
| 3. Scatto in linea | **Scia:** lascia lo stato dell'elemento lungo il percorso | **Raffica:** più danno per ogni altra tecnica della raffica |
| 4. Linea lunga | **Forma:** tre linee a ventaglio, più corte | **Raffica:** se è l'ultima della raffica, è larga il doppio |
| 5. Cono | **Forma:** diventa un cerchio attorno al mostro, più corto | **Raffica:** se è la prima della raffica, è lungo il doppio |
| 6. Onda attorno a sé | **Forma:** parte dal domatore invece che dal mostro | **Raffica:** se è l'ultima della raffica, l'anello è grande il doppio |
| 7. Colpo singolo forte | **Forma:** colpisce anche un secondo nemico, con metà danno | **Finale:** se uccide, la ricarica si dimezza |
| 8. Area che resta | **Forma:** segue il mostro che l'ha creata | **Scambio:** grande il doppio, dura metà |
| 9. Pioggia | **Forma:** segue il domatore | **Raffica:** se è la prima della raffica, dura il doppio |
| 10. Catena | **Forma:** al primo salto si divide in due catene | **Raffica:** un salto in più per ogni altra tecnica della raffica |
| 11. Risucchio | **Finale:** alla fine scoppia e ferisce chi sta al centro | **Scambio:** più forte e più breve |
| 12. Trappola | **Forma:** tre trappole più piccole invece di una | **Scambio:** scatta su tutti quelli vicini, non solo sul primo, ma con meno danno |
| 13. Esca | **Forma:** due esche più deboli in due punti | **Finale:** quando sparisce scoppia e lascia lo stato dell'elemento a chi ha attirato |
| 14. Protezione del domatore | **Finale:** quando finisce lascia lo stato dell'elemento ai nemici vicini | **Scambio:** dura il doppio, protegge metà |
| 15. Potenziamento | **Forma:** vale per tutta la squadra invece che per un mostro, ma dura metà (se vale già per tutti: dura il doppio) | **Raffica:** se è la prima della raffica, è più forte |
| 16. Evocazione | **Forma:** una creatura grande invece di tante piccole | **Finale:** quando una creatura sparisce, scoppia |
| 17. Barriera | **Forma:** il muro diventa un anello e l'anello un muro | **Finale:** quando si rompe scoppia e ferisce chi la colpiva |

**Sostituzione:** se una mossa fa già quello che dice un'alterazione del suo gesto (per esempio Standing Stones è già un anello), al suo posto prende un'altra alterazione sua, scritta nella riga del catalogo.

#### Le alterazioni proprie

Una per mossa (due se la sostituzione toglie un'alterazione del gesto). Si fanno un catalogo alla volta. Niente alterazioni che rifanno una reazione: per esempio le fiamme che saltano ai vicini sono Incendio, la bruciatura che esplode tutta insieme è Detonazione.

**Fuoco** (Davide, 2026-12-04)

| Mossa | Gesto | Alterazione propria |
| --- | --- | --- |
| Flare | Colpo su un punto | **Focus:** se finisce un nemico che brucia, il Focus che torna è il doppio |
| Powder Keg | Colpo su un punto | **Finale:** se un'altra mossa di Fuoco la colpisce prima del tempo, scoppia subito |
| Hot Hop | Salto su un punto | **Scia:** lascia fuoco a terra all'andata e al ritorno |
| Blaze Trail | Scatto in linea | Lascia già una scia: al posto della Scia del gesto ne ha due sue. **Scambio:** la scia dura il doppio, lo scatto è lungo metà. **Finale:** quando arriva, la scia si accende tutta insieme e colpisce chi ci sta sopra |
| Lava Flow | Linea lunga | **Forma:** dove finisce, la lava si raccoglie in una pozza larga |
| Flame Lance | Linea lunga | **Finale:** in fondo alla linea si pianta a terra e brucia lì |
| Hot Breath | Cono | **Scambio:** soffia per 2 secondi nella stessa direzione, ma ogni colpo fa meno danno |
| Fan the Flames | Cono | **Scambio:** la bruciatura cresce di tre passi invece di due, ma arriva più vicino |
| Wildfire | Area che resta | **Finale:** quando si spegne lascia braci, piccole fiamme sparse che durano ancora un po' |

**Acqua** (Davide, 2026-12-04). Niente pozze che restano (l'Acqua non ha "area che resta"), niente Focus al domatore (è Fioritura), niente nemici che tornano dov'erano (è Ritorno), niente danno restituito (è Parry del Metallo), e Downpour resta senza cura del domatore.

| Mossa | Gesto | Alterazione propria |
| --- | --- | --- |
| Water Jet | Linea lunga | **Forma:** mentre spara, il getto gira piano di lato e copre un arco |
| Sea Spray | Cono | **Stato più forte:** il rallentato dura il doppio |
| Rogue Wave | Cono | **Scambio:** li porta lontano il doppio, ma fa metà danno |
| Ripple | Onda attorno a sé | **Finale:** arrivato al bordo, l'anello si ritira verso il centro e tira un po' i nemici con sé |
| Downpour | Pioggia | **Forma:** due nuvole più piccole, su due nemici diversi |
| Undertow | Risucchio | **Stato più forte:** chi viene trascinato resta rallentato il doppio |
| Bubble Guard | Protezione | **Scambio:** la bolla para un colpo solo, ma si ricarica in metà tempo |
| Hot Spring | Protezione | **Forma:** la pozza segue il domatore, ma è più piccola |
| Ebb Tide | Protezione | **Finale ("Memoria"):** i nemici che hanno colpito il domatore in quei secondi restano rallentati |

Stato più forte sul rallentato si somma alla reazione Ruggine (Acqua + Metallo), che fa durare il doppio tutti gli stati: è voluto, sono due cose diverse.

**Terra** (Davide, 2026-12-04). Nessuna alterazione manda a terra direttamente; le crepe restano di Fault Line (talpa). Niente pilastro che colpisce da solo (Folgorite), nemici che affondano (Sabbie mobili), vortice che si sposta (Tempesta di sabbia), nemico che diventa un ostacolo (Radici).

| Mossa | Gesto | Alterazione propria |
| --- | --- | --- |
| Boulder Toss | Colpo su un punto | **Finale:** il macigno rimbalza una volta più avanti, nella direzione del lancio, con metà danno |
| Upheaval | Colpo su un punto | **Scambio:** pilastro largo il doppio, ma lo sbilanciato è quello normale: una caduta sola |
| Ground Pound | Salto su un punto | **Raffica:** se è l'ultima della raffica, piomba giù col doppio del danno |
| Rolling Stone | Linea lunga | **Finale:** quando si ferma, lascia una piccola voragine |
| Tremor | Onda attorno a sé | **Stato più forte:** lo sbilanciato dura il doppio |
| Sinkhole | Area che resta | **Finale:** quando si richiude, colpisce chi è ancora dentro |
| Crystal Shower | Pioggia | **Finale:** i cristalli restano a terra come schegge e feriscono chi ci passa |
| Rampart | Barriera | **Scambio:** muro lungo il doppio, ma con metà vita |
| Standing Stones | Barriera | È già un anello: al posto di "il muro diventa anello" ne ha due sue. **Forma:** l'anello si apre a ferro di cavallo verso la mira, e i nemici entrano solo da lì. **Scambio:** anello largo il doppio, pietre con metà vita |

**Natura** (Davide, 2026-12-04). I rovi che crescono col tempo restano della lumaca. Niente aree, trappole o evocazioni che ricominciano da capo (Rigoglio), nemici che combattono per la squadra (Innesto), nubi che spargono il segno (Polline), zone che crescono e feriscono (Escrescenza), fiori che danno Focus (Fioritura). Flytrap non ha "Stato più forte": lo stordito è delle mosse di controllo, e più lungo sarebbe troppo forte.

| Mossa | Gesto | Alterazione propria |
| --- | --- | --- |
| Spore Burst | Cono | **Stato più forte:** l'indebolito dura il doppio |
| Thorn Volley | Cono | **Raffica:** più spine per ogni altra tecnica della raffica |
| Bloom | Onda attorno a sé | **Finale:** quando l'anello è al massimo, i petali ricadono e indeboliscono chi è dentro |
| Bramble Patch | Area che resta | **Forma:** diventa un anello vuoto al centro, largo il doppio |
| Fairy Ring | Area che resta | **Finale:** quando sparisce lascia tre vesce, funghi che scoppiano in spore se calpestati |
| Flytrap | Trappola | **Forma:** ogni nemico che mangia la fa crescere, più grande e più forte, fino a un massimo |
| Puffball | Trappola | **Finale:** ogni fungo che scoppia ne fa nascere uno nuovo vicino, una volta sola |
| Honeypot | Esca | **Scambio:** attira da lontano il doppio, ma dura metà |
| Sproutlings | Evocazione | **Forma:** i germogli seguono il domatore e combattono attorno a lui, invece che dove nascono |

**Aria** (Davide, 2026-12-04). Le firme del colibrì restano sue. Niente lame che tornano indietro (Risacca), mulinelli che si spostano (Tempesta di sabbia), aree che si allargano (Vampata), nemici sollevati (Corrente ascensionale), tecniche che costano meno Focus (Affilatura), nemici che tornano dov'erano (Ritorno). Second Wind vale già per tutta la squadra: l'alterazione del gesto per lui è "dura il doppio".

| Mossa | Gesto | Alterazione propria |
| --- | --- | --- |
| Slipstream | Scatto in linea | **Finale:** dove arriva, una folata spinge via i nemici attorno |
| Wind Shear | Linea lunga | **Finale:** in fondo alla linea si apre una folata che confonde chi è attorno |
| Sirocco | Cono | **Stato più forte:** il confuso dura il doppio |
| Headwind | Cono | **Forma:** il primo soffio spinge i nemici di lato e li ammucchia |
| Needlestorm | Colpo singolo | **Scambio:** aghi il doppio più veloci, ma dura metà (per il colibrì il battito sale più in fretta, per meno tempo) |
| Downdraft | Colpo singolo forte | **Scambio:** colpisce un attimo dopo, ma col doppio del danno |
| Dust Devil | Risucchio | **Stato più forte:** chi gira nel mulinello ne esce confuso |
| Second Wind | Potenziamento | **Scambio:** più forte, ma dura metà |
| Fleetfoot | Potenziamento | **Scia:** il domatore lascia una scia di vento che confonde chi lo insegue |

**Fulmine** (Davide, 2026-12-04). Le firme del lemure restano sue. Niente bruciatura che esplode (Detonazione), pozze elettriche (Corrente), pilastri che colpiscono da soli (Folgorite), nemici sollevati (Corrente ascensionale) o fermi del tutto (Fermo immagine), tecniche che costano meno Focus (Affilatura). Thunderhead sceglie solo dove cadono i suoi fulmini: non è Calamita, che attira i colpi di tutta la squadra.

| Mossa | Gesto | Alterazione propria |
| --- | --- | --- |
| Skybolt | Colpo su un punto | **Finale:** se colpisce un nemico carico, Skybolt si ricarica subito |
| Ball Lightning | Colpo su un punto | **Scambio:** area doppia, ma niente danno: carica e basta |
| Flash Step | Scatto in linea | **Finale:** dove riappare scarica un piccolo anello attorno a sé |
| Static Pulse | Onda attorno a sé | **Stato più forte:** oltre a ferire, lascia il carico |
| Forked Lightning | Catena | **Forma:** salta al nemico più lontano entro la portata invece che al più vicino (per il lemure la batteria si carica come prima) |
| Thunderhead | Pioggia | **Forma:** i fulmini cadono sui nemici carichi invece che a caso |
| Quick Charge | Potenziamento | **Forma:** vale per un mostro solo, ma il doppio |
| Overclock | Potenziamento | **Scambio:** partono due volte le prossime due mosse, ma Overclock ha ricarica doppia |

**Metallo** (Davide, 2026-12-04). Le firme della tartaruga restano sue; Coup de Grâce finisce solo sotto la soglia piccola; gli anelli restano dove nascono (le barriere). Niente nemici saldati (Fusione), scagliati (Proiettile vivo), colpi che curvano (Calamita), tecniche che costano meno Focus (Affilatura).

| Mossa | Gesto | Alterazione propria |
| --- | --- | --- |
| Bayonet Charge | Scatto in linea | **Scia:** lascia triboli lungo il percorso (sostituisce la Scia del gesto). **Finale:** dove si ferma rompe l'armatura a tutti quelli attorno |
| Railshot | Linea lunga | **Stato più forte:** lascia l'armatura rotta, e per il doppio del tempo |
| Coup de Grâce | Colpo singolo forte | **Forma:** colpisce il nemico con meno vita vicino al cursore, invece del più vicino |
| Can Opener | Colpo singolo | **Scambio:** armatura rotta forte il doppio, ma dura metà |
| Caltrops | Trappola | **Forma:** i triboli si spargono in una linea dal mostro al cursore |
| Tripwire | Trappola | **Forma:** due fili incrociati a X |
| Ironclad | Protezione | **Scambio:** riduce di più il danno, ma il domatore è più lento finché dura |
| Parry | Protezione | **Forma:** restituisce il colpo a tutti i nemici attorno al domatore, con metà danno |
| Hedgehog | Barriera | È già un anello: al posto di "il muro diventa anello" ne ha due sue. **Scambio:** ferisce il doppio chi lo tocca, ma ha metà vita. **Stato più forte:** chi lo tocca ha anche l'armatura rotta |

**Corruzione** (Davide, 2026-12-04). Come le sue mosse, molte alterazioni hanno un prezzo. Niente nemici che esplodono morendo (Mutazione), che perdono vita per ogni stato (Oblio), colpi che tolgono vita in più (Spolpato), zone che crescono (Escrescenza), nemici che tornano dov'erano (Ritorno) o fermi del tutto (Fermo immagine), nemici scagliati (Proiettile vivo).

| Mossa | Gesto | Alterazione propria | Il prezzo |
| --- | --- | --- | --- |
| Grave Burst | Colpo su un punto | **Scambio:** danno doppio | chi sopravvive si muove più in fretta |
| Miasma | Cono | **Stato più forte:** il corrotto dura il doppio | il corrotto stesso |
| Wither | Colpo singolo forte | **Scambio:** toglie il doppio della vita massima (sempre meno sugli élite) | costa un po' di vita al domatore |
| Blight | Area che resta | **Scambio:** i nemici dentro non corrono più (toglie il prezzo di base) | il danno è metà |
| Contagion | Catena | **Finale:** ogni volta che salta, il nemico da cui parte prende un colpo | — |
| False Idol | Esca | **Stato più forte:** chi lo tocca resta corrotto il doppio | il corrotto stesso |
| Shadow Brood | Evocazione | **Scambio:** il doppio delle creature | costa il doppio di vita al domatore |
| Bloodlust | Potenziamento | **Finale:** quando finisce, il domatore recupera un po' di vita per ogni nemico ucciso intanto | il prezzo di base resta |
| Borrowed Time | Potenziamento | **Scambio:** le prossime due tecniche non costano Focus | quella dopo costa il triplo |

**Corpo** (Davide, 2026-12-04). Ogni mossa del corpo ha ora un gesto (scritto nel catalogo del corpo, sezione 4), così le alterazioni per gesto valgono anche per lei. Dove un'alterazione del gesto non ha senso per la parte, la mossa ne ha una sua al suo posto. Tangle non ha uno stordimento più lungo (come Flytrap); Grapple non lancia i nemici contro gli altri (Proiettile vivo); Battering Ram non va verso il domatore (lo fa Bodyguard).

| Mossa | Gesto | Alterazione propria |
| --- | --- | --- |
| Snap | Cono | **Finale:** se morde tre nemici o più, la ricarica si dimezza |
| Chomp | Colpo singolo forte | **Forma:** morde il nemico vicino al cursore che ha lo stato più forte, invece del più vicino |
| Flurry | Colpo singolo forte | **Raffica:** un graffio in più per ogni altra tecnica della raffica |
| Rend | Cono | **Stato più forte:** gli stati che i nemici hanno già ripartono da capo |
| Whiplash | Linea lunga | Al posto delle tre linee a ventaglio (una coda sola): **Scambio:** lunga il doppio, ma colpisce solo con la punta. Sua: **Finale:** la punta tira il nemico verso il mostro |
| Tail Sweep | Onda attorno a sé | Al posto di "parte dal domatore": **Stato più forte:** lascia lo stato del suo elemento. Sua: **Scambio:** il secondo giro è più largo, danno un po' minore |
| Wing Buffet | Cono | **Scambio:** spinge il doppio, ma il ventaglio è largo la metà |
| Feather Dart | Linea lunga | **Scambio:** larga il doppio, ma torna dopo il doppio del tempo |
| Evil Eye | Colpo singolo forte | Al posto di "se uccide, ricarica a metà": **Raffica:** se è la prima della raffica, gli stati durano il triplo. Sua: **Scambio:** gli stati durano il triplo, ma ricarica doppia |
| Eye Beam | Linea lunga | **Scambio:** non trapassa, ma fa il triplo del danno sul primo nemico |
| Bodyguard | Protezione del domatore | **Raffica:** se è la prima della raffica, il domatore prende un terzo del danno invece di metà |
| Battering Ram | Scatto in linea | **Scambio:** scatto lungo metà, ma spinge il doppio |
| Tangle | Cono | **Scambio:** cono largo il doppio, stordimento a metà |
| Grapple | Risucchio | **Scambio:** afferra due nemici, ma li trascina meno. Al posto dello scoppio finale: **Raffica:** un nemico afferrato in più per ogni altra tecnica della raffica |
- **Una mossa sostituita perde i suoi potenziamenti** (Davide, 2026-12-04): non passano alla mossa nuova. Sostituire una mossa potenziata è una scelta che pesa.

### Le quote delle carte di un mostro (Davide, 2026-12-04; con le gemme dal 2026-12-22)

Le carte di un mostro sono il 60% delle carte del level-up (`DESIGN.md`, Level-up). Dentro quel 60% (numeri segnaposto):

| Genere | Quota |
| --- | --- |
| Mossa nuova (una della lista della linea che il mostro non ha) | 15% |
| Potenziamento di una mossa che ha | 25% |
| Statistica | 15% |
| +1 livello | 15% |
| Esperienza | 10% |
| Gemma su una mossa che ha (`DESIGN.md`, "I colpi legati") | 20% |

La mossa nuova ha una quota bassa perché le mosse arrivano già col livello e con gli obiettivi: la carta serve ad anticiparne una. Esce solo se nella lista resta una mossa che il mostro non ha; **esce anche coi 4 posti pieni**: prenderla vuol dire sostituire una mossa di catalogo (altrimenti la tartaruga, che parte coi posti pieni, non la vedrebbe mai).

---

## 6. Cosa deve dire la scheda di una linea

Al posto delle "4 tecniche, una per stadio", la scheda in `MOSTRI.md` dirà:

- **le 2 mosse firma**, scritte coi campi della sezione 3, e quando si sbloccano;
- **le parti del corpo** del mostro, stadio per stadio (decidono il catalogo del corpo);
- **la lista di apprendimento**: quali mosse dei cataloghi può imparare e come (a che livello, con quale obiettivo).

---

## 7. Le firme delle 8 linee

Decise da Davide il 2026-12-03, rivedendo una per una le 32 tecniche delle schede di `MOSTRI.md`. Le tecniche che non sono firme vanno nei cataloghi. Le schede di `MOSTRI.md` non sono ancora state riscritte.

**Nomi in inglese** (approvati da Davide il 2026-12-04, con la regola dei cataloghi). Prima si chiamavano: Riposte = Scatto in difesa del domatore, Flèche = Balzo fiammante, Transfix = Sguardo paralizzante, Maelstrom = Gorgo, Fault Line = Colpo d'artigli, Undermine = Trivella, Unfurl = Srotolata, Frond Fan = Ventaglio di foglie, Wing Frenzy = Frenesia d'ali, Heartpiercer = Colpo al cuore, Blow a Fuse = Scarica, Stormcatcher = Parafulmine, Bear Trap = Tagliola, Clamp Down = Azzannata, Third Eye = L'occhio si apre, Ravage = Artigliata. Nel codice i nomi inglesi ci sono dal passo M2 del piano delle mosse (2026-12-04): i file sono in `data/moves/` (firme in `signatures/`, catalogo di ogni elemento nella sua cartella, catalogo del corpo in `body/`). Le due firme nuove del lemure, Blow a Fuse e Stormcatcher, ci sono dal passo M11.

| Linea | Firma 1 | Firma 2 | Ai cataloghi |
| --- | --- | --- | --- |
| Furetto (Fuoco) | **Riposte**, stadio 1 | **Flèche**, stadio 3 | Scatto fiammante → Fuoco · Frustata di coda → corpo (coda) |
| Medusa (Acqua) | **Transfix**, stadio 1 | **Maelstrom**, stadio 2 | Bolla sul domatore, Diluvio → Acqua |
| Talpa-geode (Terra) | **Fault Line**, stadio 1 | **Undermine**, stadio 2 | Sasso lanciato, Pioggia di cristalli → Terra |
| Lumaca-felce (Natura) | **Unfurl**, stadio 1 | **Frond Fan**, stadio 3 | Campo di rovi → Natura · Slancio → Aria (Davide, 2026-12-03) |
| Colibrì-vortice (Aria) | **Wing Frenzy**, stadio 1 | **Heartpiercer**, stadio 2 | Piuma tagliente → corpo (ali) · Tempesta di aghi → Aria |
| Lemure (Fulmine) | **Blow a Fuse** (nuova), stadio 1 | **Stormcatcher** (nuova), stadio 3 | Fulmine mirato, Lampo a catena, Scintilla a tutti, Temporale → Fulmine |
| Tartaruga cyborg (Metallo) | **Bear Trap**, stadio 1 | **Clamp Down**, stadio 1 | Carica d'acciaio → corpo (corpo e guscio) · Dominio minerale → Metallo |
| Tasso degli occhi (Corruzione) | **Third Eye**, stadio 1 | **Ravage**, stadio 2 | Morso sul corrotto → corpo (morso) · Raggio dal sottosuolo → Corruzione |

Le due firme nuove del lemure usano la sua coda-batteria (che l'attacco base carica e che, piena, riempie un po' il Focus):

- **Blow a Fuse** (stadio 1, dalla scintilla in punta alla coda): svuota la batteria in un colpo solo; più è carica, più fa danno e più è grande l'area. Il giocatore sceglie se tenere la batteria per il Focus o scaricarla.
- **Stormcatcher** (stadio 3, dalla coda-antenna): per qualche secondo il lemure attira i fulmini su di sé; colpiscono i nemici attorno a lui e ogni colpo ricarica la batteria.

**Riviste col passo N7** (2026-12-27; schede in `nuovo_sistema/firme.md`; numeri segnaposto). Quello che cambia:

| Firma | Cosa fa in più |
|---|---|
| Riposte | Danno x2,5 se il domatore è stato colpito negli ultimi 2 secondi; la mira lo dice |
| Fault Line, Undermine | La crepa resta a terra 6 secondi: se intanto la talpa riemerge con Undermine si riapre, al 50% del danno |
| Wing Frenzy | Per 4 secondi il battito resta al massimo: non cala, e Heartpiercer lo usa senza spenderlo |
| Ravage | Se davanti c'è un nemico terrorizzato gli salta addosso, fin dove arriva Third Eye (6 unità), e colpisce lì |
| Unfurl | Mentre si mira si accendono i rovi che strapperebbe, e il foglietto dice quanti sono |
| Clamp Down | Mentre si mira, sopra chi è all'amo compare "x4" |
| Third Eye | La mira avvisa se la fame che dà lo farebbe uscire dalla sua zona |

Le firme che spendono una riserva (Flèche, Fault Line, Undermine, Unfurl, Heartpiercer, Blow a Fuse, Ravage) scrivono nella mira **quanto danno farebbero adesso** ("Adesso: 86 danni (x2,7)"), e l'area disegnata è quella vera. Transfix, Maelstrom, Frond Fan, Stormcatcher e Bear Trap restano com'erano.

**Evoluzioni legate a una mossa:** la medusa (Maelstrom), il colibrì (Heartpiercer) e il tasso (Third Eye) evolvono usando una loro mossa; tutte e tre sono rimaste firme, così l'evoluzione funziona sempre.

**Da sistemare quando si riscrivono le schede:**

- Passive legate a una mossa che ora è di catalogo, quindi funzionano solo se il mostro la impara: **Schegge** della talpa (Pioggia di cristalli), **Corsa verde** della lumaca (Slancio), **Occhio del ciclone** del colibrì (Tempesta di aghi), **Occhio della tempesta** del lemure (Temporale; si può legare a Stormcatcher), **Carica e tagliola** e **Panico** della tartaruga (Carica d'acciaio; i nemici terrorizzati del Dominio minerale). Si tengono così, si legano a una firma o si cambiano.
- Il **Temporale** è stato rinominato: nel catalogo del Fulmine è **Thunderhead** (Davide, 2026-12-03).
- **Clamp Down** (tartaruga) e **Ravage** (tasso) sono firme, e anche **Fault Line** della talpa: il "morso" e gli "artigli" del catalogo del corpo dovranno essere mosse diverse da queste.
- Sono tutte di catalogo, e quindi non più esclusive, mosse che prima erano di un solo mostro: per esempio il Temporale può impararlo ogni mostro di Fulmine.

---

## 8. La meccanica di ogni linea

Decise da Davide il 2026-12-03. La **meccanica** è una cosa che ha solo quella linea: si vede sullo sprite, si carica o cambia giocando, e dà una scelta al giocatore. Il modello è la batteria del lemure. Le due firme della linea la usano e le passive ci costruiscono sopra.

| Linea | Meccanica | Come funziona | Le firme |
| --- | --- | --- | --- |
| Furetto (Fuoco) | **L'ardore** | Ogni scatto accende la fiamma sulla maschera; da fermo si spegne piano. Più è accesa, più le sue tecniche sono forti | Flèche la consuma tutta per un colpo enorme; Riposte, essendo uno scatto, la ricarica |
| Medusa (Acqua) | **La medusa immortale** | Quando il domatore sta per morire, la medusa torna polipo (stadio 1) e lo salva; poi ricresce durante la run | Transfix e Maelstrom sono più forti quanto più è cresciuta |
| Talpa-geode (Terra) | **Sotto e sopra** | È sempre o sottoterra o fuori. Sotto non attacca, si sposta e si carica; quando esce colpisce tanto più forte quanto più è rimasta sotto | Le firme scelgono quando uscire (Undermine esce sotto i nemici) |
| Lumaca-felce (Natura) | **I rovi che crescono** | La scia di rovi è viva: più resta a terra, più i rovi diventano grandi e fanno male | Le firme fanno crescere di colpo tutti i rovi del campo, o li raccolgono per un colpo solo |
| Colibrì-vortice (Aria) | **Il battito** | Ogni ago a segno fa battere le ali più in fretta: più battito, più velocità di attacco e di movimento; se smette di colpire, cala | Wing Frenzy lo porta al massimo, Heartpiercer lo spende tutto |
| Lemure (Fulmine) | **La batteria** | La coda ad anelli si carica con l'attacco base; piena, riempie un po' il Focus | Blow a Fuse la svuota in un colpo; Stormcatcher la ricarica attirando i fulmini |
| Tartaruga cyborg (Metallo) | **L'esca** | L'esca attira i nemici verso di lei, lontano dal domatore; i nemici attirati sono "all'amo" | Bear Trap scatta più forte sui nemici all'amo, Clamp Down li morde con danno enorme |
| Tasso degli occhi (Corruzione) | **La fame** | Una fame che sale col tempo e cala quando sbrana. Più è affamato, più fa danno; ma da molto affamato esce dalla sua zona e insegue i nemici non ancora corrotti, dovunque, lasciando scoperto il domatore (doppio taglio) | Da definire come Third Eye e Ravage usano la fame |

**Dettagli decisi riscrivendo le schede** (2026-12-03, in `MOSTRI.md`): la medusa ricresce rifacendo le condizioni di evoluzione più in fretta e salva di nuovo solo dallo stadio 3; la talpa scava dallo stadio 2 e va sotto solo per spostarsi; Frond Fan della lumaca fa crescere i rovi e Unfurl li strappa; l'occhio del tasso fa salire la fame e Ravage la sazia.

---

## 9. Le passive: gli schemi che si ripetono

Le passive restano tutte del loro mostro (`DESIGN.md`), ma alcune ripetono lo stesso schema cambiando solo lo stato o i numeri. Con circa 50 linee a 6 passive (circa 300 passive), senza un limite i mostri finirebbero per somigliarsi.

**Regola** (Davide, 2026-12-04): **al massimo due passive per linea** possono seguire uno degli schemi qui sotto; le altre nascono da ciò che il mostro ha di suo (la meccanica, le firme, il movimento: per esempio Abbraccio della medusa, Gallerie profonde della talpa). Lo stesso schema non si usa due volte nella stessa linea.

| Schema | Esempi nelle schede |
| --- | --- |
| Più danno ai nemici in uno stato | Veleno urticante (medusa), Panico (tartaruga), Brivido (tasso) |
| Lo stato o il segno dura di più | Vento che resta (colibrì), Scia lunga (lumaca), Fiamma purificatrice (furetto) |
| Il domatore guarisce per ogni nemico... | Linfa vitale (lumaca) |
| Ogni N colpi, uno più forte | Spuntoni a grappolo (talpa), Morso mostruoso (tasso) |
| Ogni X secondi un effetto attorno a sé | Scarico continuo (lemure), Gemmazione (medusa) |
| Danno a chi sta vicino o tocca | Pelo statico (lemure), Guscio a punte (tartaruga) |

**Sistemate il 2026-12-04** (Davide) le tre linee che andavano oltre la regola: la **medusa** cambia Acqua viva con **Ritorno veloce**; il **tasso** cambia Ghiottone con **Stomaco senza fondo** e Ruggito con **Occhi sulle strisce**; il **furetto** toglie a Passo ardente la parte "il fuoco dura il doppio". Dettagli nelle schede di `MOSTRI.md`.

---

## 10. Il carattere di ogni mossa

Dal 2026-12-23 ogni mossa ha anche un **carattere fisso**, che dice cosa fa ai colpi legati secondo il posto in coda (progetto approvato da Davide il 2026-12-22). Le regole dei fili, i numeri dei caratteri e le gemme sono in `DESIGN.md`, Sistema Focus, "I colpi legati"; qui c'è solo quale mossa ha quale carattere. **Una mossa nuova deve averne uno** (campo `character` del suo file).

Come si sceglie:

- non deve contraddire i potenziamenti della mossa: una che può avere "se è la prima, dura il doppio" non prende un carattere da ultima;
- le mosse fra cui un mostro sceglie all'inizio hanno caratteri diversi fra loro;
- una mossa che non colpisce può avere solo Spalla, Chiusura, Perno o Linfa, che funzionano lo stesso.

| Carattere | Quando vale | Mosse |
| --- | --- | --- |
| **Apripista** (9) | se è la prima | Downpour, Flash Step, Frond Fan, Hot Breath, Miasma, Sirocco, Spore Burst, Stuzzica, Wing Buffet |
| **Ancora** (9) | se è la prima | Bramble Patch, Caltrops, Crystal Shower, Evil Eye, Headwind, Latch On, Spallata, Thunderhead, Transfix |
| **Spalla** (20) | se ne ha una dopo | Backdraft, Backlash, Bloodlust, Can Opener, Fan the Flames, Flash Flood, Incoraggia, Nectar Theft, Overclock, Pass the Torch, Puffball, Quick Charge, Rampart, Riparo, Riposte, Sea Spray, Second Wind, Third Eye, Whetstone, Wing Frenzy |
| **Perno** (11) | se è in mezzo | Bear Trap, Buca, Crosswind, Dust Devil, Grapple, Hedgehog, Honeypot, Live Wire, Maelstrom, Scapegoat, Sinkhole |
| **Valanga** (10) | se non è la prima | Ball Lightning, Blaze Trail, Blight, Boulder Toss, Fairy Ring, Railshot, Ravage, Shrapnel, Stampede, Stormcatcher |
| **Linfa** (11) | se non è la prima | Bubble Guard, Chomp, Flytrap, Hot Spring, Ironclad, Jump Start, Lecca ferite, Mud Pack, Taproot, Unfurl, Wither |
| **Miccia** (5) | se non è la prima | Contagion, Flurry, Forked Lightning, Whiplash, Wildfire |
| **Chiusura** (10) | se è l'ultima | Ebb Tide, Eye Beam, Ground Pound, Heartpiercer, Hit and Run, Lava Flow, Needlestorm, Shadow Brood, Sproutlings, Tripwire |
| **Detonatore** (6) | se è l'ultima | Blow a Fuse, Feather Dart, Grave Burst, Powder Keg, Skybolt, Upheaval |
| **Raccolto** (8) | se è l'ultima | Bloodletting, Clamp Down, Coup de Grâce, Feast, Flare, Ripple, Static Pulse, Wind Shear |
| **Gancio** (9) | sempre | Battering Ram, Bayonet Charge, Flame Lance, Flotsam, Flèche, Slipstream, Thorn Volley, Undermine, Water Jet |
| **Domino** (8) | sempre | Assalto, Downdraft, Fault Line, Rend, Rogue Wave, Tail Sweep, Tangle, Tremor |

La stessa cosa mossa per mossa, un catalogo alla volta:

| Catalogo | Mosse e carattere |
| --- | --- |
| Fuoco | Blaze Trail: Valanga · Fan the Flames: Spalla · Flame Lance: Gancio · Flare: Raccolto · Hot Breath: Apripista · Lava Flow: Chiusura · Powder Keg: Detonatore · Wildfire: Miccia |
| Acqua | Bubble Guard: Linfa · Downpour: Apripista · Ebb Tide: Chiusura · Hot Spring: Linfa · Ripple: Raccolto · Rogue Wave: Domino · Sea Spray: Spalla · Water Jet: Gancio |
| Terra | Boulder Toss: Valanga · Crystal Shower: Ancora · Ground Pound: Chiusura · Rampart: Spalla · Sinkhole: Perno · Tremor: Domino · Upheaval: Detonatore |
| Natura | Bramble Patch: Ancora · Fairy Ring: Valanga · Flytrap: Linfa · Honeypot: Perno · Puffball: Spalla · Spore Burst: Apripista · Sproutlings: Chiusura · Thorn Volley: Gancio |
| Aria | Downdraft: Domino · Dust Devil: Perno · Headwind: Ancora · Needlestorm: Chiusura · Second Wind: Spalla · Sirocco: Apripista · Slipstream: Gancio · Wind Shear: Raccolto |
| Fulmine | Ball Lightning: Valanga · Flash Step: Apripista · Forked Lightning: Miccia · Overclock: Spalla · Quick Charge: Spalla · Skybolt: Detonatore · Static Pulse: Raccolto · Thunderhead: Ancora |
| Metallo | Bayonet Charge: Gancio · Caltrops: Ancora · Can Opener: Spalla · Coup de Grâce: Raccolto · Hedgehog: Perno · Ironclad: Linfa · Railshot: Valanga · Tripwire: Chiusura |
| Corruzione | Blight: Valanga · Bloodlust: Spalla · Contagion: Miccia · Grave Burst: Detonatore · Miasma: Apripista · Shadow Brood: Chiusura · Wither: Linfa |
| Corpo | Backlash: Spalla · Battering Ram: Gancio · Chomp: Linfa · Evil Eye: Ancora · Eye Beam: Chiusura · Feast: Raccolto · Feather Dart: Detonatore · Flurry: Miccia · Grapple: Perno · Rend: Domino · Tail Sweep: Domino · Tangle: Domino · Whiplash: Miccia · Wing Buffet: Apripista |
| Due scheletri | Backdraft: Spalla · Bloodletting: Raccolto · Crosswind: Perno · Flash Flood: Spalla · Flotsam: Gancio · Hit and Run: Chiusura · Jump Start: Linfa · Live Wire: Perno · Mud Pack: Linfa · Nectar Theft: Spalla · Pass the Torch: Spalla · Scapegoat: Perno · Shrapnel: Valanga · Stampede: Valanga · Taproot: Linfa · Whetstone: Spalla |
| Comuni (N6) | Assalto: Domino · Buca: Perno · Incoraggia: Spalla · Lecca ferite: Linfa · Riparo: Spalla · Spallata: Ancora · Stuzzica: Apripista |
| Firme | Bear Trap: Perno · Blow a Fuse: Detonatore · Clamp Down: Raccolto · Fault Line: Domino · Flèche: Gancio · Frond Fan: Apripista · Heartpiercer: Chiusura · Maelstrom: Perno · Ravage: Valanga · Riposte: Spalla · Stormcatcher: Valanga · Third Eye: Spalla · Transfix: Ancora · Undermine: Gancio · Unfurl: Linfa · Wing Frenzy: Spalla |

---

## Domande aperte

- [x] Le 2 mosse di inizio run: dal gruppo d'inizio della linea (3-4 mosse, nella scheda) (2026-12-03).
- [x] Le firme sono fisse: occupano il loro posto appena sbloccate (2026-12-03).
- [x] Un mostro con due elementi: le mosse del corpo prendono l'elemento della parte nel disegno, altrimenti il primo; cambiano se la parte cambia evolvendo (sezione 4, Catalogo del corpo; 2026-12-04).
- [x] Quante mosse per catalogo: 8-9 per elemento, 2 per parte del corpo; 7 parti (2026-12-03).
- [x] Gli stati: decisi (`DESIGN.md`, Elementi, "Stati").
- [x] Il significato degli elementi: deciso (`DESIGN.md`, Elementi). Il tocco sulle mosse del corpo è lo stato dell'elemento.
- [x] Quali gesti ha ogni elemento: decisi (sezione 4).
- [x] Le reazioni: riscritte, tutte le 28 coppie (`DESIGN.md`, Reazioni).
- [x] Gli schemi delle passive: al massimo due per linea (sezione 9; 2026-12-04).
- [x] Sistemate le passive di medusa, tasso e furetto, che andavano oltre la regola degli schemi (sezione 9; 2026-12-04).
- [x] Le quote delle carte di un mostro: mossa nuova 15%, potenziamento 25%, statistica 15%, +1 livello 15%, esperienza 10%, gemma 20% (cambiate il 2026-12-22 per le gemme); al massimo 3 tipi di potenziamento per mossa, ognuno più volte (sezione 5; 2026-12-04).
- [x] Quante volte si prende uno stesso tipo di potenziamento numerico su una mossa: 3, segnaposto (sezione 5; 2026-12-04).
- [x] I potenziamenti che alterano la mossa: sei famiglie, col confine degli elementi e niente reazioni rifatte (sezione 5; 2026-12-04).
- [x] Chi decide quali alterazioni ha ogni mossa: 2 per gesto (scritte, sezione 5) e 1 propria per mossa (2026-12-04).
- [x] Le alterazioni proprie delle mosse: tutti i 9 cataloghi, 8 elementi e corpo (sezione 5; 2026-12-04).
- [x] Le firme delle 8 linee: decise (sezione 7).
- [x] La meccanica di ogni linea: decisa (sezione 8).
- [x] Ordine (Davide, 2026-12-03): prima si riscrivono le 8 schede segnando i gesti che ogni mostro può imparare; **i cataloghi (le mosse precise e quando si imparano) si fanno alla fine**.
- [x] Le 8 schede di `MOSTRI.md` riscritte con questo metodo, e passive sistemate (2026-12-03).
- [x] Catalogo del Fuoco: approvato (sezione 4), con i nomi.
- [x] Regola dei nomi delle mosse: decisa (sezione 4).
- [x] Catalogo dell'Acqua: approvato (sezione 4).
- [x] Catalogo della Terra: approvato (sezione 4).
- [x] Catalogo della Natura: approvato (sezione 4).
- [x] Catalogo dell'Aria: approvato (sezione 4).
- [x] Catalogo del Fulmine: approvato (sezione 4).
- [x] Catalogo del Metallo: approvato (sezione 4).
- [x] Catalogo della Corruzione: approvato (sezione 4). Tutti gli 8 cataloghi degli elementi sono fatti.
- [x] Catalogo del corpo: approvato (sezione 4), 14 mosse su 7 parti.
- [ ] Controllare che i nomi inglesi delle mosse non siano già usati da Pokémon, Temtem, Coromon o Cassette Beasts: il controllo del 2026-12-03 è fatto solo con le ricerche, perché la rete della sessione bloccava i loro wiki.
- [x] Le barriere: decise (sezione 4, "Le barriere"; 2026-12-04).
- [x] I nomi dei mostri restano come sono (Scintillo, Gocciolo...), anche nel gioco in inglese: non si adattano (Davide, 2026-12-04).
- [x] Le mosse firma si chiamano in inglese, con la stessa regola dei cataloghi (Davide, 2026-12-04).
- [x] I nomi inglesi delle 16 firme (sezione 7; 2026-12-04).
- [x] Le liste di apprendimento delle 8 linee (gruppo d'inizio, mosse a livello, mosse da obiettivo), nelle schede di `MOSTRI.md` (2026-12-04). Regola emersa linea per linea: fra le mosse di catalogo, tocca la meccanica della linea solo quella che fa davvero la stessa cosa dell'attacco base o della firma (Needlestorm per il battito, Forked Lightning per la batteria, Chomp per la fame); le altre no.
