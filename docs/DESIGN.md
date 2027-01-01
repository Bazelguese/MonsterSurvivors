# Monster Survivors — Design del prototipo minimo

Dec 1, 2026 · @Davide

## Obiettivo del prototipo

Il prototipo deve rispondere a una sola domanda: **alternare il caos dell'orda e la pausa tattica del Focus è divertente per 10 minuti di fila?** Se la risposta è no, nessun contenuto aggiuntivo salva il progetto. Se è sì, il gioco ha il suo gancio.

Domande secondarie, nell'ordine:

1. I kit dei mostri si leggono a colpo d'occhio in mezzo a 200-300 nemici?
2. La composizione della squadra conta davvero contro ondate di tipi diversi?
3. La pipeline AI produce 6 mostri che sembrano della stessa mano?

**Fuori dal prototipo:** meta-progressione tra le run, storia e dialoghi, fusione, più di una mappa o bioma (la prima mappa in 3D, il canyon, è in lavorazione dal 2026-12-22: `docs/PIANO_MAPPE.md`), menu completi, audio oltre ai segnaposto. Tutti i numeri del documento sono valori di partenza da tarare giocando, non decisioni definitive.

Le evoluzioni sono entrate nel design il 2026-12-02 (vedi I mostri); in quale fase entrano nel gioco è ancora da decidere.

## Core loop

*Dal 2026-12-24 la partita è la brughiera (deciso da Davide: "Diventa la partita vera"). Il progetto intero è in `PIANO_ZONE.md`; l'arena da 10 minuti di prima resta come prova.*

Una run dura fino a 20 minuti in una mappa grande, la **brughiera**, e finisce con un boss. Si vince battendo il boss; si perde se il domatore arriva a 0 HP. A ogni partita ci sono cinque roccaforti nemiche, ognuna col suo esercito e il suo guardiano: si liberano nell'ordine che si vuole, e ognuna dà un premio, un cimelio e un patto. Con due libere la tana del boss si apre e **si sceglie quando entrarci**: prima si entra, più il boss è debole. Nella tana si affronta il gigante, poi parte un **duello a turni** in una schermata a parte (vedi Il boss: duello a turni). A 20:00 il gigante esce da solo e sbuca sotto il domatore.

- **Inizio:** il giocatore sceglie il primo mostro, con la sua passiva e le mosse d'inizio, e una classe di domatore. Gli altri mostri che la classe porta in campo (vedi All-Out Attack e classi) gli vengono **offerti**, tre alla volta. Nella partita si reclutano gli altri, fino a sei.
- **Il domatore** si muove e basta: non attacca, ha gli HP della run e gestisce Focus e level-up.
- **I 3 mostri** agiscono ognuno nella propria zona di combattimento (vedi Zone di combattimento), attaccano da soli con l'attacco base e lanciano le tecniche quando il giocatore lo decide, dal Focus.
- **I mostri hanno vita** (decisa da Davide il 2026-12-19; prima, dal 2026-12-02, non ne avevano): li colpiscono solo élite e boss, mai i nemici normali. Se sono KO tutti e tre, la partita è persa. Vedi I mostri, "Vita dei mostri".

**Scaletta della run:**

| Minuto | Cosa succede |
| --- | --- |
| 0-5 | La prima roccaforte, col suo guardiano da reclutare |
| 5, 10, 15 | Un evento a sorpresa per volta, diverso a ogni partita |
| Da due roccaforti libere | La tana è aperta: si entra quando si vuole |
| 10 e 15 | Cambia la luce: Ruggine, poi Notte |
| 20 | Il gigante sbuca dalla terra, poi il duello col boss |

**L'arena da 10 minuti** (dal titolo, in Modalità, o tasto V) serve per provare in fretta mostri e mosse: ondate a tipo dominante, un élite ai minuti 3, 5, 7 e 9, a 10:00 il duello. Dove questo documento parla di "minuto 10" parla di lei; nella brughiera il duello arriva dopo il gigante.

Il ritmo che il design cerca, a ogni scala di tempo: caos → apertura (un knockdown) → Focus → raffica di tecniche in coda → carica e lancio dell'All-Out Attack → di nuovo caos.

## Elementi, debolezze e reazioni

*Sezione riscritta il 2026-12-01 con Davide: sostituisce i 4 tipi in ciclo (Fuoco, Natura, Terra, Acqua). Nel codice dal passo 9 della fase 2 (2026-12-01): tabella in `data/types/chart.tres`, reazioni in `data/reactions/`.*

Otto elementi: **Fuoco, Acqua, Terra, Natura, Aria, Fulmine, Metallo, Corruzione.** Ogni mostro e ogni nemico ne ha uno o due. Gli elementi lavorano su due livelli, con compiti diversi:

- **Debolezze e resistenze** riguardano il nemico: *che elemento uso contro questo nemico?* La debolezza fa il knockdown.
- **Reazioni** riguardano i mostri della squadra tra loro: *in che ordine combino i miei elementi?* La reazione fa un effetto speciale. È il gioco delle combo nella coda del Focus.

**Colori** (nel prototipo e nella style bible): Fuoco rosso, Acqua blu, Terra ocra/marrone, Natura verde, Aria azzurrino (più chiaro del blu dell'Acqua), Fulmine giallo, Metallo grigio, Corruzione rosa. L'orda è viola. Con 8 elementi il colore da solo non basta: sopra i nemici c'è un'icona dell'elemento.

**La Corruzione** è un elemento come gli altri e possono averla anche i mostri alleati. Non è forte contro nessun elemento, quindi le sue tecniche non fanno mai knockdown: compensa col danno. **La sua particolarità** (decisa da Davide il 2026-12-02): un nemico **corrotto**, finché resta corrotto, **prende più danno da tutta la squadra ma fa anche più danno al domatore** (numeri segnaposto). Il corrotto è lo stato della Corruzione, che danno le tecniche e le passive; il segno della Corruzione è un segno come gli altri (Davide, 2026-12-04). È un'arma a doppio taglio: lo indebolisci, ma diventa più pericoloso. **Bersagli** (Davide, 2026-12-03): un mostro di Corruzione, con i suoi attacchi automatici, non torna a colpire un nemico già corrotto se ha altri bersagli disponibili: dopo averlo corrotto passa a un altro. Le tecniche le mira il giocatore e non cambiano. *Nel codice dal passo M34 delle mosse (2026-12-05): vale per gli attacchi base dei mostri che hanno la Corruzione come primo elemento (oggi il tasso); "già corrotto" vuol dire col segno o con lo stato della Corruzione.*

### Cosa sono gli elementi

*Deciso da Davide il 2026-12-03. Il contesto del gioco resta vago, ma gli elementi significano sempre la stessa cosa: da qui discendono stati, gesti delle mosse e debolezze.*

**Ogni elemento è un modo di attraversare il tempo restando sé stessi.** La Corruzione è il cambiamento sbagliato: quello che toglie la forma invece di trasformarla.

| Elemento | Il suo tempo | Come resta sé stesso | Ruolo delle sue mosse |
| --- | --- | --- | --- |
| Fulmine | L'istante | Non dando al tempo il tempo di cambiarlo | Ricariche brevi, danni ad area |
| Fuoco | La trasformazione | Diventando altro, ma con la sua volontà | Danno che continua, aree che restano, scatti |
| Natura | La crescita | Continuando a crescere, anche dalle ferite | Cose che si moltiplicano e durano, evocazioni |
| Acqua | Il flusso, la memoria | Ricordando la forma che aveva | Cura e protezione, controllo |
| Aria | Ciò che passa | Non fermandosi mai | Velocità, danni a bersaglio singolo |
| Terra | Ciò che resta | Sopportando, senza muoversi | Il campo: terreno, colpi dal basso, knockdown |
| Metallo | Ciò che è stato fissato, e che ferma | Restando come è stato forgiato | L'arma: colpi precisi su un punto o una linea, trappole |
| Corruzione | Ciò che non dovrebbe succedere | Non resta: è la perdita di forma | Danno alto, a doppio taglio (mai knockdown) |

Un mostro alleato di Corruzione è una creatura che usa la propria deformità invece di subirla. Niente Ghiaccio: il "fermare" è del Metallo.

### Stati

*Deciso da Davide il 2026-12-03. Gli stati li danno le **tecniche**, mai gli attacchi base (come le reazioni e il knockdown). Anche le **passive** possono dare stati, di qualsiasi tipo: sono eccezioni per definizione. Uno stato è diverso dal segno: un colpo di Fuoco lascia il segno di Fuoco e, se è una tecnica, la bruciatura.*

**Di tutti** (regole del gioco): il **segno** (vedi Reazioni) e **a terra** (vedi Debolezze e resistenze).

**Uno per elemento**, che solo le tecniche di quell'elemento danno:

| Elemento | Stato | Cosa fa (numeri segnaposto) |
| --- | --- | --- |
| Fuoco | Bruciatura che cresce | Danno nel tempo; ogni nuova tecnica di Fuoco sullo stesso nemico la rende più forte e più lunga |
| Acqua | Rallentato | Si muove più piano per qualche secondo |
| Terra | Sbilanciato | Il prossimo colpo di tecnica, di qualsiasi elemento, lo manda a terra anche senza debolezza |
| Natura | Indebolito | I suoi colpi al domatore fanno meno male |
| Aria | Confuso | Per qualche secondo colpisce chiunque abbia vicino, anche gli altri nemici |
| Fulmine | Carico | Il prossimo colpo che lo prende fa scattare una scarica ad area attorno a lui |
| Metallo | Armatura rotta | Prende più danno da tutti per qualche secondo |
| Corruzione | Corrotto | Prende più danno da tutta la squadra ma fa più danno al domatore (la particolarità della Corruzione, sopra) |

**Delle mosse di controllo**, di qualunque elemento: **stordito** (fermo e non attacca, per poco) e **terrorizzato** (scappa e non attacca).

Tolti: sanguinamento, indebolito come "prende più danno" (ora è l'armatura rotta del Metallo), bloccato. Lo slancio agli alleati (velocità di movimento e d'attacco) non è uno stato: è un gesto di potenziamento.

*Nel codice dal passo M19 delle mosse (2026-12-04): tutti e 8 gli stati, più stordito e terrorizzato; il sanguinamento non c'è più. Ogni mossa lascia lo stato del suo elemento (le mosse del corpo quello della parte), coi numeri dell'elemento (`data/types/`, `state_seconds` e `state_amount`) o coi suoi se è "forte di effetto"; le mosse di controllo (Transfix, Third Eye, Tangle) lasciano solo stordito o terrore. I numeri fissi (quanto cresce la bruciatura, la scarica del carico, quanto cerca il confuso) sono in `data/config/enemy_states.tres`. Scelte del codice, da confermare giocando: lo sbilanciato lo fa scattare solo il colpo di lancio di una tecnica (non gli scatti delle aree a terra, né i graffi o i cristalli dopo il primo) e non su una resistenza; sull'élite vale una tacca di Squilibrio; il confuso colpisce col suo danno il nemico più vicino (o il domatore, se è lui il più vicino), e sugli élite dura metà; la scarica del carico colpisce lui e chi gli sta attorno, senza elemento, e non fa scattare gli altri carichi; il corrotto e l'indebolito valgono anche per i colpi degli élite. Sui nemici gli stati si vedono come tessere quadrate sotto i piedi, del colore dell'elemento (lo sprite resta com'è, occhi rossi compresi).*

### Debolezze e resistenze

Ogni elemento ha 2 debolezze, scelte a mano perché sembrino ovvie (niente cicli). Le resistenze sono a specchio: se A è debole a B, B resiste ad A.

| Elemento | Debole a | Perché | Resiste a |
| --- | --- | --- | --- |
| Fuoco | Acqua, Terra | spegne, soffoca | Natura, Aria, Metallo |
| Acqua | Fulmine, Terra | folgora, fa da argine | Fuoco, Metallo |
| Terra | Natura, Aria | le radici spaccano, il vento erode | Fuoco, Fulmine, Acqua |
| Natura | Fuoco, Metallo | brucia, taglia | Terra, Corruzione |
| Aria | Fulmine, Fuoco | squarcia, consuma | Terra, Corruzione |
| Fulmine | Terra, Metallo | scarica a terra, parafulmine | Acqua, Aria |
| Metallo | Fuoco, Acqua | fonde, arrugginisce | Natura, Fulmine |
| Corruzione | Natura, Aria | la vita e l'aria pulita la scacciano | — |

*Cambiato da Davide il 2026-12-03: l'Acqua è debole alla Terra (l'argine ferma il flusso) invece che alla Natura; di conseguenza la Terra resiste all'Acqua e la Natura non più. Nel codice (`data/types/chart.tres`) dal passo M19 delle mosse (2026-12-04).*

Lettura: "il Fuoco è debole all'Acqua" vuol dire che una tecnica d'Acqua contro un nemico di Fuoco colpisce la debolezza; "il Fuoco resiste alla Natura" vuol dire che una tecnica di Natura contro un nemico di Fuoco fa metà danno. Più resistenze ha un elemento, più è dura la sua ondata. Dal 2026-12-19 (Davide) debolezze e resistenze valgono anche sui mostri, quando li colpiscono élite e boss (vedi I mostri, "Vita dei mostri").

- **Colpo sulla debolezza:** danno ×1,5.
- **Colpo su una resistenza:** danno ×0,5, mai knockdown.
- **Nemico con due elementi:** per l'elemento del colpo si guarda ciascuno dei due elementi del nemico: +1 se ne è la debolezza, −1 se ne è una resistenza. Somma positiva = debolezza, negativa = resistenza, zero = neutro. Un nemico non è mai debole a un suo elemento.
- **Knockdown dei nemici comuni:** una *tecnica* che colpisce la debolezza li manda a terra subito. Gli attacchi base non fanno mai knockdown, così il gesto resta del giocatore.
- **Knockdown degli élite:** hanno una barra di Squilibrio da 3 colpi di tecnica sulla debolezza.
- **Nemico a terra:** fermo per 2,5 s e prende +25% di danno. Ogni knockdown ricarica il Focus (vedi Sistema Focus).

### Reazioni

*Riscritte con Davide il 2026-12-03. Ogni elemento è un tempo (vedi Cosa sono gli elementi): **una reazione è quello che succede quando due tempi si incontrano**, qualcosa che nessuno dei due elementi sa fare da solo (non uno dei loro stati, non un loro gesto). **Tutte le 28 coppie reagiscono**, Corruzione compresa. Nel codice (`data/reactions/`, un file per reazione) **tutte e 28**, ognuna con la sua carta del level-up: dal passo M32 delle mosse (2026-12-05) le 7 che si fanno con gli stati e le aree che c'erano già (Incendio, Detonazione, Ruggine, Corrente, Folgorite, Polline, Sabbie mobili; le 12 reazioni di prima sono tolte); dal passo M33a le 7 che cambiano come i nemici si muovono o agiscono (Vapore, Fusione, Vetrificato, Radici, Tempesta di sabbia, Innesto, Corrente ascensionale); dal passo M33b le 7 che passano da altri sistemi (Vampata, Fioritura, Risacca, Filone, Rigoglio, Affilatura, Calamita); dal passo M34 le 7 della Corruzione (Mutazione, Oblio, Spolpato, Escrescenza, Ritorno, Fermo immagine, Proiettile vivo). Come le fa il codice: `docs/DIARIO.md`, voci dei passi M32, M33a, M33b e M34.*

- **Il segno.** Ogni colpo lascia sul nemico il segno del suo elemento: per 4 s se è un attacco base, per **8 s se è una mossa** (Davide, 2026-12-28), così una raffica prepara quella dopo. Un attacco base dello stesso elemento non accorcia il segno di una mossa. Un nemico porta un solo segno: un segno nuovo sostituisce il vecchio. I nemici non nascono con un segno.
- **La reazione.** Quando una **tecnica** colpisce un nemico segnato da un elemento diverso, e quella coppia ha una reazione, scatta la reazione e il segno si consuma.
- **Gli attacchi base** lasciano il segno ma non fanno mai reazioni.
- **Le reazioni si vedono prima** (2026-12-28). Nel Focus, scorrendo le mosse, sopra i nemici a portata compare il nome della reazione che la mossa farebbe e su quanti ("Vapore ×3"), con un segnetto su ognuno. Mirando contano solo quelli nell'area, e la carta della mira scrive quali sono.
- **L'ordine non conta:** Acqua poi Fulmine fa la stessa reazione di Fulmine poi Acqua.
- **Debolezza e reazione sono indipendenti:** lo stesso colpo può mandare a terra (debolezza) e fare una reazione.

**Le reazioni** (2026-12-03; numeri segnaposto, da rivedere giocando):

| Coppia | I due tempi | Reazione | Effetto |
| --- | --- | --- | --- |
| Fuoco + Natura | trasformazione + crescita | Incendio | Le fiamme saltano ai nemici vicini |
| Fuoco + Aria | trasformazione + ciò che passa | Vampata | L'area della tecnica si allarga |
| Fuoco + Acqua | trasformazione + memoria | Vapore | Una nube che resta: dentro, i nemici perdono di vista il domatore e vagano senza meta |
| Fuoco + Metallo | trasformazione + ciò che è fissato | Fusione | I nemici vicini restano saldati fra loro: un blocco unico, lento, che si muove insieme |
| Fuoco + Terra | trasformazione + ciò che resta | Vetrificato | Per qualche secondo il nemico è di vetro: se un colpo lo porta sotto una soglia piccola di vita (per esempio 10%), va in frantumi |
| Fuoco + Fulmine | trasformazione + istante | Detonazione | Tutta la bruciatura che ha addosso esplode in un colpo solo, subito, e prende anche i vicini |
| Acqua + Metallo | memoria + ciò che è fissato | Ruggine | Il nemico invecchia: gli stati che ha addosso durano il doppio |
| Acqua + Fulmine | memoria + istante | Corrente | A terra resta una pozza elettrica: chi la tocca prende la scossa e diventa carico |
| Acqua + Terra | memoria + ciò che resta | Sabbie mobili | Una zona dove i nemici affondano piano: chi resta dentro perde una parte della vita massima (per esempio 20%) |
| Acqua + Natura | memoria + crescita | Fioritura | Spuntano fiori a terra; il domatore che ci passa sopra raccoglie Focus |
| Acqua + Aria | memoria + ciò che passa | Risacca | La tecnica torna indietro: si ripete un attimo dopo nello stesso punto, gratis |
| Terra + Natura | ciò che resta + crescita | Radici | Il nemico diventa un albero per qualche secondo: non si muove, blocca il passaggio agli altri; quando torna libero ha perso una parte della vita massima |
| Terra + Aria | ciò che resta + ciò che passa | Tempesta di sabbia | Un vortice che si sposta da solo sul campo e trascina i nemici che incontra |
| Terra + Fulmine | ciò che resta + istante | Folgorite | Il fulmine si ferma nella terra e diventa un pilastro di vetro che per qualche secondo colpisce da solo i nemici vicini |
| Terra + Metallo | ciò che resta + ciò che è fissato | Filone | I nemici uccisi in quella zona danno il doppio dell'esperienza |
| Natura + Aria | crescita + ciò che passa | Polline | Una nube che si sparge col vento e mette il segno di Natura sui nemici attorno: prepara altre reazioni |
| Natura + Fulmine | crescita + istante | Rigoglio | Le aree, le trappole e le evocazioni della squadra lì vicino ricominciano da capo, con la durata piena |
| Natura + Metallo | crescita + ciò che è fissato | Innesto | Il nemico combatte per la squadra per qualche secondo |
| Aria + Metallo | ciò che passa + ciò che è fissato | Affilatura | Per qualche secondo le tecniche costano meno Focus |
| Fulmine + Metallo | istante + ciò che è fissato | Calamita | Il nemico diventa un magnete: i colpi dei mostri che gli passano vicino curvano su di lui |
| Fulmine + Aria | istante + ciò che passa | Corrente ascensionale | I nemici vengono sollevati in aria: sospesi non attaccano, poi ricadono a terra (knockdown) |

**Le reazioni della Corruzione** deformano il tempo dell'altro elemento e sono tutte **a doppio taglio**: aiutano, ma hanno un prezzo.

| Coppia | Il tempo deformato | Reazione | Effetto | Il prezzo |
| --- | --- | --- | --- | --- |
| Corruzione + Fuoco | una trasformazione sbagliata | Mutazione | Quando muore esplode e colpisce i vicini con una parte della loro vita massima | Prima di morire diventa più grande e più forte |
| Corruzione + Acqua | una memoria che si perde | Oblio | Perde una parte della vita massima per ogni stato e segno che ha addosso (per esempio 8% ciascuno) | Li perde tutti: la preparazione della squadra si consuma |
| Corruzione + Terra | ciò che resta, scarnificato | Spolpato | È fragile: ogni colpo gli toglie in più una parte della vita massima | Diventa velocissimo |
| Corruzione + Natura | una crescita che non si ferma | Escrescenza | Una zona di escrescenze che crescono e feriscono chi ci sta dentro | Ferisce anche il domatore, se ci passa |
| Corruzione + Aria | ciò che passa, al contrario | Ritorno | I nemici attorno tornano dov'erano qualche secondo prima, lontani dal domatore | Anche le tecniche usate in quei secondi tornano in ricarica |
| Corruzione + Fulmine | un istante che non finisce | Fermo immagine | I nemici nella zona si fermano del tutto | Per quei secondi non prendono danno |
| Corruzione + Metallo | un'arma che si rivolta | Proiettile vivo | Il nemico viene scagliato in linea e travolge tutti quelli che incontra | Se passa sul domatore, colpisce anche lui |

**Regole per gli effetti forti** (Davide, 2026-12-03): niente reazione che elimina un nemico in un colpo; se lo fa, è solo sotto una soglia piccola di vita (Vetrificato). Gli effetti forti tolgono una **percentuale della vita massima**. **Sugli élite** questi effetti sono indeboliti: soglie e percentuali più basse, e gli effetti che li fermano o li fanno combattere per la squadra durano meno (quanto, segnaposto).

### Elementi dei mostri

- Un mostro ha uno o due elementi. L'attacco base usa il primo; ogni tecnica ha uno solo degli elementi del mostro.
- Il primo elemento è quello della sua linea e non cambia mai. Il secondo può arrivare con l'evoluzione (vedi I mostri).
- Per le regole delle classi (vedi All-Out Attack e classi) conta l'elemento della tecnica, non quello del mostro.

## I mostri

*Sezione scritta il 2026-12-02 con Davide, una domanda alla volta (il percorso è nel diario). Nel codice: le 8 linee sono il roster dal passo 20 della fase 2 (2026-12-03), e il metodo delle mosse (firme, cataloghi, 4 posti, mosse a livello, da obiettivo e da carta, potenziamenti e alterazioni, le 8 meccaniche) c'è tutto dal piano delle mosse, passi M1-M35 (2026-12-04/05, `PIANO_MOSSE.md`). La scheda di ogni mostro si compila in `MOSTRI.md`, una linea alla volta.*

**Cosa fa un mostro.** Combatte da solo nella sua zona (vedi Zone di combattimento) con l'attacco base automatico. Le tecniche le lancia quando lo decide il giocatore, **solo dal Focus**: fuori dal Focus i mostri usano solo l'attacco base.

**Vita dei mostri** (decisa da Davide il 2026-12-19, una domanda alla volta; prende il posto della regola "niente HP" del 2026-12-02). I mostri hanno vita, Difesa e Difesa magica, ma **i nemici normali non li attaccano mai**: li colpiscono solo **élite e boss**. Tutto il sistema è nella sezione "Vita dei mostri" qui sotto. *Piano a passi in `DIARIO.md`, "Piano: la vita dei mostri": nel codice dai passi V1-V10 (2026-12-19/21), provato tutto insieme col passo V11 (2026-12-21).*

*Statistiche, livello e tecniche qui sotto stanno per cambiare: vedi "Mosse, statistiche e crescita: il sistema nuovo" (deciso il 2026-12-26).*

**Statistiche.** Nove, che valgono per tutto quello che il mostro fa (sei dal 2026-12-02, le ultime tre dal 2026-12-19):

| Statistica | Cosa cambia |
| --- | --- |
| Potenza | Il danno dell'attacco base e delle tecniche |
| Velocità d'attacco | Ogni quanto parte l'attacco base |
| Ricarica | Ogni quanto tornano le tecniche |
| Area | La grandezza delle zone colpite |
| Portata | Fin dove arriva: gittata delle tecniche, distanza a cui l'attacco base cerca il nemico |
| Velocità di movimento | Quanto in fretta si sposta nella sua zona |
| Vita | Quanti colpi di élite e boss regge prima di andare KO |
| Difesa | Quanto danno toglie ai colpi **fisici** |
| Difesa magica | Quanto danno toglie ai colpi **magici** |

Le abilità tengono i loro numeri (danno, ricarica, gittata, area, durata) e le statistiche li moltiplicano. Nelle schede i valori di partenza si scrivono su una scala da 1 a 5, dove 3 è la media; i numeri veri si ricavano quando il mostro entra nel gioco. La durata degli effetti è un numero di ogni abilità, non una statistica. Regola per aggiungere statistiche: devono contare per tutti i mostri; quello che conta solo per alcuni è una carta di una tecnica. Scartate: colpo critico (il colpo forte è già la debolezza), quantità di colpi, durata a terra (bonus del Cacciatore), ricarica del Focus.

**Livello del mostro.** Ogni mostro ha un livello suo, che sale con l'esperienza dei nemici che sconfigge:

- colpo normale o tecnica: l'esperienza va al mostro che dà il colpo finale;
- reazione: al mostro della tecnica che l'ha fatta scattare;
- All-Out: divisa fra i tre mostri.

Quando sale di livello le sue statistiche crescono da sole, senza fermare il gioco, secondo il suo **profilo di crescita** (ogni mostro cresce di più in statistiche diverse). Il livello del giocatore resta a parte (vedi Level-up), e con le carte il giocatore può far crescere anche i mostri: spingere chi è già alto o aiutare chi è rimasto indietro.

**Tecniche (mosse).** Deciso da Davide il 2026-12-03, al posto della regola di prima (4 tecniche fisse, una per stadio): modello **misto**. Ogni linea ha **2 mosse firma**, solo sue, che nascono da quello che il mostro ha sullo sprite; la scheda della linea dice quando si sbloccano (a volte una c'è già dallo stadio 1, a volte arrivano con gli stadi). Tutte le altre mosse vengono da due **cataloghi** condivisi: quello dell'**elemento** e quello del **corpo** (le mosse di una parte del corpo, che prendono l'elemento del mostro). In battaglia un mostro porta **4 mosse**: a inizio run il giocatore ne sceglie almeno 2 (nel gioco, come nel piano delle mosse approvato il 2026-12-04: 2 del gruppo d'inizio, meno solo se le firme lasciano meno posti), poi ne impara altre salendo di livello, con obiettivi secondari o con una carta; con i posti pieni la nuova sostituisce una mossa a scelta oppure si rifiuta. Le carte potenziano e personalizzano le mosse che il mostro ha già. Il metodo (vocabolario, scheda della mossa a campi fissi, cataloghi) è in `MOSSE.md`.

**Passive.** Ogni mostro ne ha **una sola, dall'inizio alla fine della partita**, come le abilità di Pokémon: sempre accesa, non si lancia, non è una statistica e non cresce (deciso da Davide il 2026-12-27; prima erano 2 per stadio, 6 in tutto, e si sceglieva di nuovo a ogni evoluzione). Ogni linea ne ha tre possibili: due normali, fra cui chi parte sceglie e chi arriva col patto ne porta una a caso, e una **nascosta**, che si può avere solo dalla creatura rara della brughiera. Cambiano una regola del gioco, non un numero, e la stessa idea vale nell'orda e nel duello. Chi è a terra non ne ha, e cadere non è mai un vantaggio; in riserva lavorano solo quelle scritte per la riserva. La Meccanica della linea resta sempre, qualunque passiva si abbia. Le passive non vengono dalle carte. L'elenco è in `PIANO_PASSIVE.md` e nelle tabelle di `MOSTRI.md`; numeri e limiti sono segnaposto.

**Evoluzione.** Tre stadi, durante la run. Ogni mostro evolve in un modo suo, che fa parte della sua identità:

- livello: al livello X del mostro;
- imprese in battaglia: N knockdown, N reazioni, N nemici di un certo elemento sconfitti, una tecnica usata N volte;
- scelta del giocatore: raggiunta la condizione, l'evoluzione la fa partire il giocatore quando vuole;
- qualcosa da raccogliere: un oggetto lasciato dall'orda o da un élite.

Un'impresa può avere un **livello di riserva** (deciso da Davide il 2026-12-02): se il mostro non la compie, evolve comunque a quel livello, per esempio "colpo finale a un élite, oppure al livello 12". In una run normale di 10 minuti tutti i mostri arrivano allo stadio 3 prima della fine. All'evoluzione il gioco si ferma un momento: cambiano sprite e grandezza (70%, 100%, 140% di oggi, segnaposto), si sceglie la passiva, le statistiche fanno un salto e, se la scheda lo dice, si sblocca una mossa firma o una mossa nuova (dal 2026-12-03 la tecnica nuova non arriva più per forza a ogni evoluzione, vedi Tecniche) (per esempio +20%, segnaposto).

**Movimento.** Ogni mostro si muove da solo nella sua zona, con uno schema suo (vedi Zone di combattimento). Lo schema può cambiare con l'evoluzione, quando ha senso col disegno (deciso da Davide il 2026-12-02): per esempio la medusa saltella accanto al domatore da polipo e fa la guardia quando fluttua. La zona non cambia.

**Elementi.** Al massimo 2. Il primo è quello della linea e non cambia. Il secondo arriva in un momento diverso per ogni mostro: allo stadio 1, 2 o 3 (o mai). L'attacco base resta sempre del primo elemento. Dal 2026-12-03 (vedi Tecniche) un mostro può imparare le mosse del catalogo di ognuno dei suoi elementi: col secondo elemento si apre anche il suo catalogo. Le 8 linee del roster hanno un elemento solo (deciso da Davide il 2026-12-02): il secondo elemento è per gli altri 8 mostri che verranno aggiunti più avanti.

**La scheda di un mostro.** Per ogni linea si decidono: nome (uno per stadio, 3 per linea), elementi, zona e movimento, attacco base, mosse (le 2 firma e quando si sbloccano, le parti del corpo, la lista delle mosse dei cataloghi che può imparare e come; vedi `MOSSE.md`), tre passive (due normali e una nascosta), statistiche di partenza, profilo di crescita, modo di evolvere. Le schede sono in `MOSTRI.md`.

### Vita dei mostri

*Decisa da Davide il 2026-12-19, una domanda alla volta (il percorso è nel diario). Tutti i numeri sono segnaposto. Piano a passi in `DIARIO.md`, "Piano: la vita dei mostri".* *Nel codice dal passo V1 (2026-12-19) ci sono i dati: le tre statistiche in `MonsterData` (`life`, `defense`, `magic_defense`), i numeri in `data/config/monster_stats.tres` (vita per valore; difesa: dal 2026-12-21 alla League of Legends, prima 10% a punto con tetto 75%), l'etichetta `damage_class` delle mosse; la carta statistica le proporrà dal passo V5 (`life_stats_in_cards` in `progression.tres`). Prova: `scenes/tests/test_monster_life_data.tscn`. Dal passo V2 c'è il sistema `MonsterHealth` (`scripts/systems/monster_health.gd`, numeri in `data/config/monster_health.tres`), provato da solo in `scenes/tests/test_monster_health.tscn`. Dal passo V3 è in `scenes/main.tscn`: i colpi degli élite feriscono i mostri nell'area (`monster_struck` di `EliteAttacks`), la Squadra manda vita e difese (`monster_vitals_changed`), e la vita dei mostri si legge nel pannello di debug (F1); prova `scenes/tests/test_elite_monsters.tscn`. Dal passo V4 un attacco su tre (`monster_target_every` in `data/config/elite_attacks.tres`) va sul mostro che ha fatto più danno all'élite (l'orda lo conta col segnale `elite_damaged_by`), col segno sopra la testa (`TargetMarks`, `scripts/ui/target_marks.gd`). Dal passo V5 il KO vale nella partita: il mostro a terra resta dove è caduto, steso e spento (`knocked_out_lean_degrees` e `knocked_out_tint` in `data/config/squad.tres`), non attacca, nella lista del Focus è "a terra" e grigio, le sue tecniche in coda saltano senza ridare il Focus, non prende esperienza; tre KO chiudono la run come sconfitta ("Squadra a terra"); la carta statistica propone anche Vita e difese. Prova `scenes/tests/test_monster_ko.tscn`. Dal passo V6 la medusa pronta (stadio 3, in piedi) a 0 HP torna polipo con la vita piena invece di andare a terra (segnale `monster_saved_itself` di `MonsterHealth`, poi `self_saved` della Squadra, che fa ricrescere come `tamer_saved` ma non conta per Ebb Tide), e una medusa a terra non salva il domatore. Prova `scenes/tests/test_medusa_self_save.tscn`. Dal passo V7 la pozza di Hot Spring cura anche i mostri che ci stanno dentro, della stessa quota della loro vita massima (segnale `monster_heal_requested` del combattimento); prova in `scenes/tests/test_moves_water_eyes.tscn`. Dal passo V8 si vede e si sente: barretta sotto il mostro ferito e cerchio del rialzo per terra (`MonsterBars`, `scripts/ui/monster_bars.gd`, che segue la camera), vita e "A TERRA" nelle caselle dell'HUD (le tecniche dicono "a terra"), tre suoni dal forno (`monster_hurt`, `monster_down`, `monster_revived`). Dai passi V9 e V10 vale anche nel duello col boss (vedi "Il boss: duello a turni"). Col passo V11 la prova generale: la partita automatica (`scenes/tests/test_autoplay.tscn`) scrive colpi, KO e rialzi dei mostri, va a rialzare i mostri a terra e, con `--duel`, a 10:00 passa al duello vero, giocato da un bot coi tasti (`scripts/ui/duel_autoplay_bot.gd`).*

**Le statistiche.** Vita, Difesa e Difesa magica sono statistiche come le altre sei (tabella sopra): si scrivono da 1 a 5 nelle schede di `MOSTRI.md`, crescono col profilo di crescita e possono uscire nella carta "statistica" del level-up. **La difesa toglie una parte del danno, alla League of Legends** (deciso da Davide il 2026-12-21, dopo aver guardato come fanno League of Legends, Diablo 2, 3 e 4 e Path of Exile; prima era il 10% per punto, al massimo il 75%, come le resistenze di Diablo 2): ogni valore della scala vale 20 punti di difesa, che crescono coi livelli e le carte come le altre statistiche, e il danno si moltiplica per 100 / (100 + punti). Quindi 17% a 1, 38% a 3, 50% a 5; ogni punto rende un po' meno del precedente ma vale sempre la stessa vita in più (100 punti = si regge il doppio, 200 = il triplo), e non rende mai immuni, anche senza tetto. Numeri in `data/config/monster_stats.tres` (`defense_points_per_value`, `defense_half_points`). La Difesa vale contro i colpi fisici, la Difesa magica contro quelli magici.

**Fisico o magico.** Di regola le mosse del corpo (`data/moves/body/`) sono fisiche e quelle degli elementi magiche; ogni mossa ha nei dati un'etichetta che può cambiare la regola, mossa per mossa. Delle mosse degli élite sono fisiche Tail Sweep, Feather Dart e Battering Ram (del corpo) e, per etichetta, Flèche, Ravage, Heartpiercer e Undermine: 7 fisiche e 9 magiche, così le due difese contano più o meno uguale. Ogni attacco del boss ha la sua etichetta nel suo file.

**Chi colpisce i mostri.**
- **I nemici normali mai**, neanche quando sono confusi (il Confuso colpisce gli altri nemici o il domatore) o scagliati dal Proiettile vivo.
- **Élite e boss** sì, in due modi: colpiscono i mostri che si trovano nell'area dei loro attacchi; e **un attacco su tre** ha come bersaglio un mostro, quello che a quell'élite ha fatto più danno. Il mostro preso di mira ha un segno sopra la testa e **non schiva da solo**: lo difende il giocatore col Focus (stordendo l'élite, mandandolo a terra prima che colpisca).
- **Debolezze e resistenze valgono anche sui mostri**, con la tabella degli elementi: un colpo di Fuoco fa metà danno a un mostro d'Acqua e una volta e mezza (×1,5, come sui nemici) a uno di Natura.
- Un élite fa a un mostro lo stesso danno base che fa al domatore; poi contano difesa, debolezza o resistenza.

**KO nell'arena.** A 0 HP il mostro va KO: si rialza da solo dopo 10 s con metà della vita, o subito se il domatore gli sta vicino per 2 s. Mentre è a terra non attacca, nel Focus è grigio e non si può scegliere, e non prende esperienza. Se va KO con una tecnica in coda, la tecnica salta e **il Focus speso è perso**. **Se sono KO tutti e tre i mostri, la partita è persa.**

**Recupero.** Tutta la vita torna quando un mostro sale di livello o evolve; un mostro reclutato col patto arriva con la vita piena. Un po' alla volta torna anche quando nessuno lo colpisce, ma **mai mentre c'è un élite vivo in campo**: dopo 10 s senza colpi, l'1% della vita massima al secondo (deciso da Davide il 2026-12-21: il KO deve essere raro ma possibile, e con la rigenerazione di prima, 4% al secondo dopo 5 s, fra un colpo e l'altro i mostri tornavano sempre pieni). **Hot Spring** cura anche i mostri che stanno nella pozza; **Bubble Guard, Ironclad ed Ebb Tide** restano solo per il domatore.

**La medusa immortale.** Ciclomeda (stadio 3) che arriva a 0 HP non va KO: torna Gocciolo con la vita piena e ricresce, come quando salva il domatore. Allo stadio 3 e in piedi salva il domatore come prima. Ogni salvataggio, di sé stessa o del domatore, consuma il potere: per riaverlo deve tornare allo stadio 3. Prima dello stadio 3 va KO come gli altri, e da KO non salva nessuno.

**Dove si vede.** Una barretta sotto lo sprite, che compare solo quando il mostro è ferito, e un filo sotto il suo muso nell'HUD; il numero compare quando la vita è poca, o tenendo premuto Tab.

**Nel duello col boss** (vedi `PIANO_BOSS.md`): i mostri hanno vita anche lì, e il boss li attacca più spesso degli élite: tre attacchi su quattro. Li difendono gli **interventi** dei compagni, senza tasti a tempo (vedi Il boss: duello a turni, "Gli interventi"). **Un mostro KO resta KO** finché qualcuno non lo rialza, con un quarto della vita (chi può farlo: "Rialzare nel duello", più sotto). Se sono KO tutti quelli entrati nel duello (2, 3 o 4, secondo la classe), la partita è persa. Si entra nel duello con la vita che i mostri avevano a 10:00; chi a 10:00 è KO entra con un quarto della vita. Le mosse nel duello funzionano per famiglie, coi loro mattoncini (danno, danno nei turni dopo, stati degli elementi tradotti a turni, frastornare, cura e scudo su domatore o mostri, provocazione, potenziamento, rialzare un KO): le tabelle sono in `PIANO_BOSS.md`, sezione 6.

## Mosse, statistiche e crescita: il sistema nuovo

*Deciso da Davide il 25 e 26 dicembre 2026, una domanda alla volta. Entra nel gioco a passi (`PIANO_NUOVO_SISTEMA.md`): finché un passo non è fatto, per quella parte vale ancora la regola vecchia scritta in "I mostri", "Level-up" e nel duello. Le schede complete di mosse e mostri sono in `nuovo_sistema/`. Tutti i numeri sono segnaposto.*

### Com'è fatta una mossa

Sei pezzi: **elemento, su chi va, effetto, quanto dura, aggancio** (con cosa si combina), **costo e intervento**. Ogni mossa funziona in due posti, nell'orda e nel duello; solo alcune sono anche **interventi**, cioè si usano in difesa.

Sette **scheletri**: Colpo, Disturbo, Potenziamento, Cura, Difesa, Movimento, Campo. Una mossa ne ha uno, al massimo due. Le firme possono rompere le regole.

Quattro **gruppi**: 7 mosse **comuni** (tutti), 18 di **corpo** (chi ha la parte giusta), 62 di **elemento**, e 2 **firme** a testa. L'unicità di un mostro la danno le firme: le altre mosse si condividono.

### Le sette mosse comuni

*Nel gioco dal passo N6 (2026-12-27). Le impara qualunque mostro: due si possono scegliere già all'inizio, le altre escono dalle carte "mossa nuova" dal livello scritto qui. I numeri sono proposte di Claude da provare; le schede intere sono in `nuovo_sistema/mosse.md`.*

| Mossa | Da | Nell'orda | Nel duello |
| --- | --- | --- | --- |
| **Assalto** | inizio | Un colpo secco del suo elemento sul nemico più vicino a dove si mira: chi combatte da vicino gli corre addosso, chi combatte da lontano tira. Lascia il segno per la reazione, non lo stato | Costa poco, spinge. Lascia il segno, non lo stato |
| **Stuzzica** | inizio | Niente danno: tutti quelli nel cerchio prendono lo stato del suo elemento, più forte e più a lungo | Il boss prende lo stato e resta logorato. Niente Squilibrio |
| **Incoraggia** | 3 | Un compagno fa +40% di danno per 6 secondi. Non si somma | Boss distratto; la prossima mossa del compagno fa +40% |
| **Riparo** | 3 | Uno scudo sul domatore o su un mostro: 30% della vita, 8 secondi | Boss distratto; scudo del 25% fino alla fine del suo turno. È anche un intervento |
| **Spallata** | 3 | Avanza e spinge via chi ha davanti. Niente danno | Boss spiazzato; una tacca di Squilibrio anche senza debolezza, una volta per giro |
| **Lecca ferite** | 6 | Cura il 25% al domatore o a un mostro (anche sé stesso); se è a terra lo rialza | Boss distratto; cura il 25%, o rialza |
| **Buca** | 6 | Una trappola: chi ci passa e i suoi vicini restano fermi 2 secondi. Una per mostro | Boss spiazzato; il suo prossimo attacco fa −40%. Con Spallata ci cade subito, e perde una tacca in più |

Incoraggia, Riparo, Spallata, Lecca ferite e Buca non hanno elemento. Scudi, cure e aiuti si mirano: vanno all'alleato più vicino al mouse.

### Gli archetipi, e i pezzi aggiunti per loro

*Dieci modi di giocare trovati nelle mosse, approvati da Davide il 2026-12-27 ("Sì, archetipi ok"): schede in `nuovo_sistema/archetipi.md`. Lo stesso giorno ha approvato quattro pezzi che mancavano ("Sì, tutti e quattro"). Numeri segnaposto.*

- **Le scariche crescono (solo duello).** Nello stesso giro la seconda scarica fa il doppio, la terza il triplo, fino a cinque volte; al giro dopo si ricomincia. Serve a Mille colpi: conta mettere tanti colpi piccoli nello stesso giro.
- **Backlash** (guscio; Difesa e Colpo): uno scudo su un alleato che si ricorda i colpi e li restituisce in una volta. Un colpo fermato torna una volta sola, anche se gli scudi sono due. Si usa anche in difesa. La imparano tartaruga (livello 4) e talpa (stadio 2).
- **Feast** (morso; Colpo e Cura): un morso largo, il doppio su chi è a terra; mordendo chi è a terra recupera vita chi sta peggio fra chi morde e il domatore. La imparano tartaruga e tasso (livello 8).
- **Powder Keg nell'orda** si prende il fuoco dei nemici, come faceva già nel duello: chi brucia prende subito quello che gli restava, una volta e mezza, e si spegne.

### Le mosse a due scheletri

*Otto mosse nuove, approvate da Davide il 2026-12-28 ("Sì, costruiscile") e nel gioco dallo stesso giorno. Schede intere in `nuovo_sistema/mosse_a_due_scheletri.md`. Numeri segnaposto.*

Ognuna è un Colpo più un altro scheletro, e le due metà sono più deboli delle mosse pure. La seconda metà ha una condizione: da sola la mossa è un colpo debole, e rende con qualcosa che la squadra ha già preparato. Nessuna si usa in difesa.

| Mossa | Chi la impara | Nell'orda | Nel duello |
| --- | --- | --- | --- |
| **Pass the Torch** (Fuoco) | furetto, 5 | La prossima mossa di un altro mostro che ferisce fa anche bruciare | Lo stesso, sul boss |
| **Whetstone** (Metallo) | tartaruga, 5 | Il compagno più vicino per 8 secondi non sente le resistenze | Un compagno a scelta: alla sua prossima mossa la resistenza del boss non conta |
| **Stampede** (zampe) | talpa, stadio 2 | Ogni nemico a terra calpestato: squadra e domatore +3% più veloci (al massimo +30%) per 6 secondi | Col boss a terra l'azione spesa torna, una volta per caduta |
| **Taproot** (Natura) | lumaca, 5 | Ogni nemico sopra una cosa della squadra: +1% di vita a chi sta peggio (al massimo +8%) | +5% per ogni cosa diversa in campo (al massimo +15%) |
| **Bloodletting** (Corruzione) | tasso, 7 | Ogni corrotto smette di esserlo: +1,5% di vita al domatore (al massimo +12%) | Se il boss è corrotto smette di esserlo, e il domatore recupera il 15% |
| **Live Wire** (Fulmine) | lemure, 4 | Il filo resta 6 secondi: carica chi lo attraversa, una volta a testa | Per due giri, al primo attacco del suo turno il boss torna carico |
| **Flotsam** (Acqua) | medusa, 5 | L'onda porta con sé le cose della squadra, fino in fondo. Muri, vortici e creature evocate no | Le trappole in campo scattano subito |
| **Hit and Run** (zampe e ali) | colibrì, 5; furetto, 7; lemure, 8 | Colpisce, esce, e al suo posto entra un compagno dalla riserva senza pagare il Focus del cambio. Con due in riserva si sceglie con G mentre si mira | Attacco e cambio con una sola azione |

*Misurato: Stampede con lo Stratega fa vincere in 7 giri invece di 8 se il boss comincia a terra, come dopo la tana; se comincia in piedi non cambia quasi niente.*

*Letture di Claude, da confermare: Stuzzica e Spallata tengono i fili dei colpi legati anche se non fanno danno; la Buca no. Fino a N7 le altre sei comuni in difesa usano l'intervento di riserva, come ogni mossa che non ne ha uno suo.*

### Le mosse a due scheletri, seconda serie

*Approvate da Davide il 2026-12-28 ("Sì, parti dagli incastri", il progetto intero; "Si sente, vai avanti" sul pezzo) e nel gioco dallo stesso giorno. È l'ultimo dei quattro pezzi. Schede intere in `nuovo_sistema/mosse_miste_seconda_serie.md`. Numeri segnaposto.*

Una per elemento, ognuna attorno al suo stato. La regola si allarga: non serve più un Colpo, vanno bene due scheletri qualsiasi, sempre tutti e due più deboli dei puri. Cinque si usano anche in difesa.

| Mossa | Chi la impara | Nell'orda | Nel duello | In difesa |
| --- | --- | --- | --- | --- |
| **Backdraft** (Fuoco; Movimento e Disturbo) | furetto, 8 | Tira a sé chi ha attorno e lo fa bruciare; chi bruciava già accende chi tocca | Uno strato di bruciatura, due se bruciava; il prossimo attacco del boss va su chi la lancia. Logorato | Devia: -40% |
| **Flash Flood** (Acqua; Colpo e Campo) | medusa, 7 | Una pozza per 6 secondi: chi ci sta sopra ha sempre il segno dell'Acqua, anche dopo una reazione (fino a 3 volte a testa) | Il boss resta allagato fino alla fine del giro dopo: il segno torna, al massimo 3 volte. Poi riposa | no |
| **Mud Pack** (Terra; Cura e Difesa) | talpa, 10 | +10% di vita a chi si sceglie; per 8 secondi il primo colpo fa la metà e sbilancia chi l'ha dato e i vicini | +10%, il prossimo attacco -40%, e il boss resta sbilanciato. Spiazzato | Soccorre: -25%, +10% di vita, boss sbilanciato |
| **Nectar Theft** (Natura; Colpo e Potenziamento) | lumaca, 7 | Ogni indebolito: +10% alla prossima mossa di un compagno (al massimo +40%) | Se il boss è indebolito, +30% alla prossima mossa di un compagno. Il boss resta indebolito | no |
| **Crosswind** (Aria; Difesa e Disturbo) | colibrì, 7 | Per 5 secondi i primi 3 colpi non fanno niente, e chi li dà resta confuso | Il prossimo attacco fa la metà, e il boss resta confuso. Distratto | Devia: -45%, boss confuso |
| **Jump Start** (Fulmine; Cura e Potenziamento) | lemure, 7 | +8% di vita, e +3% per ogni nemico carico vicino, che torna normale (al massimo +15%); da 3 in su le mosse di chi è curato sono pronte 3 secondi prima | +10%, e +7% per ogni carica tolta al boss; con 3 chi è curato non riposa più | Soccorre: lo stesso, dopo il colpo |
| **Shrapnel** (Metallo; Colpo e Campo) | tartaruga, 7 | Da ogni armatura rotta cadono schegge (al massimo 5 mucchi) che pungono per 6 secondi | Con l'armatura rotta le schegge restano fino alla fine del giro dopo: pungono a ogni attacco | no |
| **Scapegoat** (Corruzione; Disturbo e Difesa) | tasso, 5 | Un nemico corrotto per 6 secondi: gli altri attaccano lui, e se cade restano fermi un secondo. Un élite si corrompe e basta | Il prossimo attacco va su un compagno, -40%; se resta in piedi il boss resta corrotto. Distratto | Difende: prende lui il colpo, -35%, boss corrotto |

**Le cinque sistemate.** Avevano solo un numero più grande in un certo caso; adesso quel caso fa succedere una cosa.

| Mossa | Nell'orda | Nel duello |
| --- | --- | --- |
| **Chomp** | Mangia lo stato: lo toglie, e per 6 secondi lo lasciano gli attacchi base di chi ha morso | Lo toglie, e chi morde prende due tacche (al tasso la fame sale di 2; se non mangia, scende di 1 come prima) |
| **Boulder Toss** | Se nel mezzo c'è uno sbilanciato il masso rotola sul nemico dopo | Se il boss è sbilanciato il masso resta lì: al prossimo attacco ci inciampa |
| **Coup de Grâce** | Un indebolito lo finisce sotto il 25% (élite: 8%) | Se il boss è indebolito chiude anche senza un compagno |
| **Battering Ram** | Un rallentato lo porta con sé fino in fondo | Se è rallentato, il suo prossimo attacco perde l'ultimo colpo |
| **Eye Beam** | Gli stati del primo della fila passano anche all'ultimo | Con due stati addosso li tiene un giro in più |

*Misurato (130 duelli a caso per riga, livello 12): con 2, 3 e 4 mostri si vince il 93, 92 e 89% difendendo a caso e il 98, 97 e 100% difendendo bene; prima di queste mosse 93, 88 e 90%, e 98, 98 e 99%. Niente da ritoccare.*

*Letture di Claude, da confermare: nel duello un attacco base di un altro elemento non lava via il segno di un boss allagato; la crosta di Mud Pack resta finché arriva un attacco; le schegge contano fra le trappole; il masso, quando il boss ci inciampa, lo fa tornare sbilanciato; Scapegoat e le protezioni lasciano il loro stato dopo che l'intervento ha fatto i suoi conti, così la carta dice il vero.*

### Gli incastri fra stati e mosse

*Approvati da Davide il 2026-12-28 ("Sì, parti dagli incastri") e nel gioco dallo stesso giorno. È il primo di quattro pezzi: dopo vengono, uno alla volta e col suo giudizio, le 28 reazioni nel duello, le difese che preparano e otto mosse miste nuove. Numeri segnaposto.*

Ogni stato rende più forte **un tipo di mossa**, con un effetto in più. Conta lo scheletro della mossa, non il suo elemento.

| Stato | Mossa | Nell'orda | Nel duello | In difesa |
| --- | --- | --- | --- | --- |
| Bruciatura | Movimento | Chi viene spostato accende quelli che tocca | Uno strato di bruciatura in più | Devia: uno strato in più |
| Rallentato | Campo | Chi è lento e sta su una cosa lasciata a terra non riesce a uscirne finché è lento | La cosa lasciata in campo resta un giro in più | Due trappole scattano nello stesso attacco |
| Sbilanciato | Colpo | Cade, e cadendo sbilancia chi ha vicino | Lo avvicina alla caduta | Assiste: lo avvicina alla caduta |
| Indebolito | Cura | Ogni indebolito vicino a chi si cura gli dà un po' di vita | Cura +50% | Soccorre: cura +50% |
| Confuso | Difesa | Se sbatte contro uno scudo o un muro va a terra da solo | Se una protezione ferma un suo colpo resta confuso per un attacco in più | Difende: lo stesso |
| Carico | Colpo | La scarica corre ai carichi vicini | Ogni scarica è più forte della precedente | Assiste: anche il colpo in difesa fa la scarica |
| Armatura rotta | Disturbo | Lo stato nuovo dura il doppio | Un giro in più | Se la difesa lascia uno stato, un giro in più |
| Corrotto | Potenziamento | Ogni corrotto battuto allunga i potenziamenti di mezzo secondo | Un giro in più | Se rende più forte un compagno, vale per due turni |

- Lo stato deve esserci **prima** della mossa. Resta anche dopo: si consumano solo sbilanciato e carico.
- Una mossa a due scheletri può fare due incastri.
- Sugli élite vale metà. Caduta e scarica a catena prendono al massimo sei nemici per volta.
- Nel duello ogni incastro vale una volta per giro, attacco e difesa insieme; sbilanciato e carico sempre, come prima.
- La carta scrive "Incastro: ..." prima della conferma, solo se lo stato c'è; quando scatta compare "INCASTRO: ...".
- Una mossa che usa già uno stato a modo suo tiene la sua regola.

*Scelte di Claude, da confermare:* un élite confuso contro uno scudo prende una tacca di Squilibrio ogni 2 secondi invece di cadere; un élite trattenuto cammina a metà velocità; chi è rallentato dalla stessa cosa che ha sotto i piedi non viene trattenuto; il fuoco che si sparge è quello base del Fuoco, più forte con l'Affinità; una trappola che si riapre in difesa vale metà e non ferma il colpo; allungando Bloodlust si allunga anche il suo prezzo.

*Limiti:* gli scudi dati ai mostri non fanno cadere chi è confuso; Thunderhead, Dust Devil, trappole, esche e creature evocate non trattengono chi è lento. In difesa solo Miasma lascia uno stato e solo Bloodlust rende più forte un compagno.

*Misurato:* nel duello, livello 12, interventi scelti a caso, 80 duelli: con gli incastri si vince il 98, 89 e 81% con 2, 3 e 4 mostri, senza il 93, 91 e 83%. Non cambia l'equilibrio: scattano circa una volta e mezza a duello quando nessuno li cerca, quasi sempre la bruciatura.

### Le dieci statistiche

Da 10 a 100, media 50, totale 500 per ogni mostro. Un punto sopra la media vale l'1% in più, uno sotto l'1% in meno. Crescendo si può superare 100.

| Statistica | Nell'orda | Nel duello, nel tuo turno | Nel turno del boss |
| --- | --- | --- | --- |
| Potenza | più danno | più danno | gli interventi che feriscono fanno più male |
| **Affinità** (nuova) | stati, cure, scudi e potenziamenti più forti | lo stesso | gli interventi che proteggono fermano di più |
| Velocità d'attacco | attacco base più frequente | più colpi base in fila, quindi più Focus | chi ha già agito perde meno forza |
| Ricarica | le mosse tornano prima | la mossa pesante riposa meno: poca = due giri, media = uno, tanta = si rifà subito ma più debole | uguale |
| Area | zone più larghe | le mosse sulla debolezza riempiono di più lo Squilibrio | un pezzo della protezione resta per l'attacco dopo |
| Portata | arriva più lontano | sfrutta meglio le aperture (a terra, armatura rotta, corrotto, preparato) | il boss lo punta meno |
| Velocità di movimento | si sposta in fretta | se agisce per primo, la sua mossa è più forte | il primo attacco contro di lui lo prende di striscio |
| Vita, Difesa, Difesa magica | reggono i colpi | uguale | uguale |

*Nel duello dal 2026-12-26 (passo N4). I numeri, tutti proposte di Claude da provare giocando; "un punto" è un punto sopra la media:*

- *Affinità: al massimo raddoppia. Uno scudo che annulla un colpo, oltre la media, assorbe anche un po' di vita.*
- *Velocità d'attacco: un colpo base in più ogni 35 punti, al massimo 4; ogni colpo in più fa il 35% del danno e ridà 3 Focus. Chi ha già agito aiuta al 50%, +0,3% a punto, mai oltre l'85%.*
- *Ricarica (al boss si arriva verso il livello 10, e lì un mostro medio ha circa 80): sotto 70 la mossa pesante riposa due giri, da 130 si rifà subito, ma la seconda di fila vale il 60%.*
- *Area: +0,7% di tacca a punto, al massimo 2 tacche per colpo. La barra del boss ha 2 tacche in più. Della protezione resta lo 0,4% a punto, al massimo metà.*
- *Portata: dalle aperture prende lo 0,7% in più a punto, al massimo il doppio; il danno che il boss gli mette in conto scende fino al 30%.*
- *Velocità di movimento: chi apre il giro fa +0,4% a punto, al massimo +75%; di striscio toglie lo 0,3% a punto, al massimo metà.*

*Le statistiche rendono più forte tutta la squadra, quindi il boss è stato alzato per tenere la durata di prima: 1,25 volte la vita, e colpisce i mostri 1,6 volte più forte. Nella brughiera quindi ha 2800 di vita all'inizio e 3750 alle 20:00. Provato con tre squadre vere prese da partite automatiche, contro i quattro boss: 11 casi su 12 come prima o meglio.*

**Affinità.** Alza la forza di quello che un mostro lascia, cura o protegge. Uno stato migliora in una cosa sola: Bruciatura, Rallentato, Indebolito, Carico, Armatura rotta e Corrotto diventano più forti; Sbilanciato, Confuso, Stordito e Terrorizzato durano di più. Una **reazione** cresce con la via di mezzo fra l'Affinità di chi ha lasciato il segno e di chi la fa scattare.

### Come cresce un mostro

- **Indole:** una statistica fissa per ogni mostro, +3 a ogni livello.
- **Allenamento:** ogni mossa allena una statistica. A ogni livello ognuna delle quattro mosse portate le dà +3; al massimo due mosse contano sulla stessa statistica; un posto vuoto allena l'indole. I punti presi restano.
- **Livello:** +1 a tutte e dieci.
- **Strada:** a ogni evoluzione +10 a tutte, e si sceglie una strada fra tre pescate da cinque, che dà +25 a due statistiche: Zanna (Potenza, Velocità di movimento), Artiglio (Velocità d'attacco, Vita), Occhio (Portata, Ricarica), Soffio (Area, Affinità), Guscio (Difesa, Difesa magica).

Niente colpo critico, niente "numero di colpi" come statistica, niente nemici che crescono coi livelli. Il danno è uguale per tutte le classi.

### Regole uguali per tutte le mosse

*Nel gioco dal passo N5 (2026-12-26) per le mosse che ci sono già; le sette comuni sono arrivate con N6; quelle riviste arrivano con N7, un elemento alla volta: fatti tutti gli otto elementi, le mosse di corpo, le firme e chi impara cosa (2026-12-27).*

1. Quello che cresce ha un massimo, scritto sulla carta.
2. La seconda volta vale metà (di più con tanta Affinità di chi la dà). Oggi vale per Overclock nel duello.
3. Il Focus torna una volta sola per lancio, e meno del costo. *Nel gioco: Flare, nell'orda e nel duello.*
4. Uno stato vale chiunque l'abbia messo.
5. Le protezioni non si sommano: conta la più forte. Quando finisce torna a contare l'altra, se dura ancora. *Scelta di Claude: rifare la stessa mossa rinnova lo scudo, non ne mette un secondo; un potenziamento più debole non toglie quello in corso.*

**Élite:** tutto quello che non è danno vale metà (cambia la regola del 2026-12-04, per cui uno stordimento valeva intero). Il danno resta intero. *In pratica:* spinti e tirati di metà strada (prima non si muovevano), stordito, terrore, confuso, sbilanciato, all'amo e inchiodato durano metà, rallentato e indebolito sono forti la metà. *Lettura di Claude:* bruciatura, carico, corrotto e armatura rotta restano interi, perché sono danno; vale per ogni élite, anche guardiani, creatura rara e Colosso; una reazione che ha già il suo numero per gli élite tiene quello.

**I quattro posti:** una firma resta sempre, l'altra si può togliere per una mossa qualsiasi. Quando arriva una firma nuova coi posti pieni può uscire anche la vecchia, oppure la nuova non entra ("Tieni queste"). Una firma tolta o non presa si può riavere dal premio della brughiera che ridà le mosse scordate. *Scelta di Claude: la medusa che torna polipo senza la firma del suo stadio 1 la riprende.*

**Due elementi:** Assalto e Stuzzica usano l'elemento che sceglie il giocatore, una volta sola. L'attacco base resta del primo.

**Rialzare nel duello:** solo con una cura data a un alleato scelto. Torna con un quarto della vita e in quel giro non agisce (con l'ordine Soccorri sì). Hot Spring e Full Bloom non rialzano. Ebb Tide rialza solo chi è caduto nell'ultimo turno del boss. *Nel duello oggi rialzano Lecca ferite (N6), Ebb Tide e Soccorri; Gill Tide arriva con N7. Letture di Claude: anche con Ebb Tide si torna con un quarto della vita e si agisce dal giro dopo; chi si è appena rialzato può comunque difendere nel turno del boss, a forza piena.*

## Il roster

Deciso da Davide il 2026-12-02: **il roster sono le 8 linee evolutive** di `LINEE_EVOLUTIVE.md`, una per elemento, al posto dei 6 mostri del folklore. Le linee si definiscono una alla volta (scheda in `MOSTRI.md`): tutte e 8 le schede sono fatte (2026-12-03). Le 8 linee a due elementi del secondo giro (`LINEE_EVOLUTIVE.md`, sezioni 9-16) arriveranno più avanti (Davide, 2026-12-03).

| Elemento | Linea |
| --- | --- |
| Fuoco | Furetto mascherato |
| Acqua | Medusa-ciclope |
| Terra | Talpa-geode |
| Natura | Lumaca-felce |
| Aria | Colibrì-vortice |
| Fulmine | Lemure catta |
| Metallo | Tartaruga alligatore cyborg |
| Corruzione | Tasso degli occhi |

### Gli altri 28 mostri

*Deciso da Davide il 2026-12-28 ("Prima gli altri mostri"). Entrano a gruppi: prima la falena da sola, poi scarabeo, barracuda e sfinge, poi un gruppo di quattro alla volta: il secondo è squalo, lombrico, coniglio e leone ("Sì, costruiscili"), il terzo montone, scorpione, pipistrello e axolotl ("Va bene", 2026-12-29), il quarto cavalluccio, cervo, scoiattolo volante e clamidosauro ("Va bene", 2026-12-29), il quinto elefante d'argilla, pesce palla, upupa e formica corazzata ("Sì", 2026-12-29), il sesto cuculo, martin pescatore, istrice e lucciola ("Sì fai tutto", 2026-12-30), il settimo e ultimo ghepardo, rana che medita, gipeto e bruco di ferro ("Sì", 2026-12-30): adesso ci sono tutti e 28, e i mostri sono 36. Le schede sono in `docs/nuovo_sistema/`.*

Regole che valgono per tutti:

- **Nella folla ci sono tutti** ("Sì devono esserci tuttii"): man mano che entrano, ogni mostro cammina fra i nemici, senza sorteggio. L'orda regge fino a 255 figure diverse (prima 31, poi 127).
- **Due elementi.** L'attacco base è sempre del primo. In difesa si sommano tutti e due, con le stesse regole dei nemici. Nelle roccaforti il mostro porta il primo.
- **Assalto e Stuzzica** prendono l'elemento di chi le usa: chi ne ha due sceglie quale, una volta, quando lo si prende in squadra (tasto J).
- **Nella scelta del mostro** se ne vedono otto alla volta; con A e D la fila scorre. I primi otto hanno anche il tasto col numero.
- **Il secondo elemento può arrivare evolvendo** (dal terzo gruppo): prima di allora ne hanno uno solo, anche in difesa.
- Due linee possono avere lo stesso primo elemento: due roccaforti della stessa partita non ce l'hanno mai uguale, e nemmeno gli élite vaganti.

**La falena (Lumarva, Crisalume, Nefalena; Corruzione e Fuoco; nel gioco dal 2026-12-28).** Combatte da lontano e quasi non ferisce da sola.

- **Occhiata**, l'attacco base: guarda il nemico che ha guardato di meno e gli lascia un **presagio**, un occhio rosa sopra la testa. Fino a 3 su un nemico, 5 su un élite; non scade. Anche Evil Eye, usata da lei, ne lascia uno.
- **Doomlight** (firma, dallo stadio 1): chiunque abbia un presagio prende fuoco, dovunque sia sul campo, uno strato di bruciatura per presagio. Da sola non fa danno.
- **Harbinger** (firma, stadio 3): apre le ali con due occhi enormi; per 4 secondi chi passa nel cono è corrotto e prende un presagio.
- **Nel duello** i presagi sono tacche, fino a 5: una per ogni attacco base e per ogni Evil Eye, tre con Harbinger. Doomlight le spende tutte se un compagno ha distratto il boss; se no accende uno strato solo e le tacche restano. Senza tacche non si può usare. Harbinger si usa anche in difesa: −45% e una tacca.
- **Passive:** Presagio contagioso (chi cade lo passa al più vicino che non ce l'ha), Lesto (le sue mosse che non feriscono occupano un posto in meno), Passaparola (nascosta: una reazione passa il presagio attorno).
- **Evoluzione:** 100 presagi messi, o livello 6; poi il primo élite che compare dal livello 10, o livello 12. Da bozzolo (stadio 2) non si può cavalcare.
- **Misurato nel duello** (2026-12-28): con un compagno robusto vince quanto gli altri (98-100% scegliendo bene, con 2, 3 e 4 mostri). Con due compagni fragili (furetto e lemure) il 45%, dove il colibrì fa 78% e il tasso 98%: è un mostro che ha bisogno di qualcuno che regga. Numeri segnaposto. Giudizio di Davide, 2026-12-28: "Si sente, vai avanti".

**Le riserve.** Scarabeo, barracuda e sfinge hanno una riserva loro (calore, anelli, sigilli) che si riempie giocando in un certo modo e che le loro firme spendono. Nel duello sono le tacche della linea.

**Lo scarabeo (Bracolo, Fornacio, Gigliofuso; Fuoco e Metallo; nel gioco dal 2026-12-28).** Corre dove brucia, si scalda, e poi sboccia.

- **Vampa**, l'attacco base: una vampata corta tutto attorno, sempre più larga col calore (il doppio a 10).
- **Calore**, da 0 a 10: sale di uno al secondo accanto a chi brucia, chiunque l'abbia acceso; lontano scende piano. Nel duello fino a 5 tacche: una per ogni giro in cui il boss brucia; ogni tacca rende più forte il suo attacco base.
- **Heatseeker** (firma, dallo stadio 1, Metallo): piomba su chi brucia di più entro 20, dovunque si miri, beve il fuoco di chi prende e si scalda di uno per ogni fuoco spento, poi resta lì qualche secondo. Se nessuno brucia non parte e non spende niente. Nel duello rompe l'armatura e, preparata, beve la bruciatura del boss (una tacca a strato, fino a 3); in difesa si prende il colpo (−45%).
- **Fire Lily** (firma, stadio 3, Fuoco): un fiore di fuoco attorno a lui. Spende tutto il calore: a pieno fa il triplo del danno ed è larga il doppio, e chi è preso comincia già a bruciare forte.
- **Passive:** Corazza rovente (da caldo scotta chi lo tocca), Ci penso io (si prende i colpi degli élite a cui resiste), Goloso (nascosta: toglie uno stato a chi colpisce e la mossa torna pronta).
- **Evoluzione:** calore pieno 5 volte, o livello 6; poi 150 nemici caduti mentre bruciano vicino a lui, o livello 12.

**Il barracuda (Bobinotto, Silurago, Rotaiodonte; Acqua e Fulmine; nel gioco dal 2026-12-28).** Sta fermo, carica gli anelli e spara dritto.

- **Dardo d'acqua**, l'attacco base: uno schizzo veloce sul più vicino, da lontano, che lascia il segno d'Acqua.
- **Anelli**, 2, 4 e 5 secondo lo stadio: se ne accende uno ogni 4 secondi stando fermo; finiti, si sposta dove ne prende di più in fila. Nel duello una tacca a giro, due se resta fermo.
- **Coil Shot** (firma, dallo stadio 1, Fulmine): spende un anello, trapassa tutta la fila e la lascia carica. In difesa −25% e un po' di danno.
- **Tide Cannon** (firma, stadio 3, Acqua): spende tutti gli anelli in una cannonata che si allarga e scoppia in fondo; ognuno aggiunge danno.
- **Passive:** Ultimo colpo (speso l'ultimo anello scatta altrove e parte un Coil Shot gratis), Risparmiatore (una raffica corta dà un posto in più alla prossima; nel duello un'azione avanzata si usa al giro dopo), Idea fissa (nascosta: una mossa sola, che non va mai in ricarica).
- **Evoluzione:** 150 nemici presi con Coil Shot, o livello 6; poi tutti gli anelli accesi 10 volte, o livello 12.

**La sfinge (Scolpino, Arenigma, Erosfinge; Terra e Aria; nel gioco dal 2026-12-28).** Sta vicino al domatore e gli chiede una cosa: se la squadra la fa, lo difende meglio.

- **Scheggia d'arenaria**, l'attacco base: sul nemico più vicino **al domatore**, non a lei.
- **L'enigma:** una richiesta ogni 25 secondi, con 15 secondi per farla (fermi nel Focus); nel duello una a ogni giro. Chiede solo cose che la squadra sa fare, mai la stessa due volte di fila. Fatto, dà un **sigillo**, al massimo 3; non fatto, non si perde niente.
- **Gatekeeper** (firma, dallo stadio 1, Terra): per 4 secondi chi entra nel cerchio attorno al domatore diventa di pietra per 2. I sigilli la fanno durare fino a due volte e mezza. Nel duello il domatore prende metà danno per un turno, più uno per sigillo; in difesa −40%, −80% spendendo un sigillo.
- **Khamsin** (firma, stadio 3, Aria): un vento di sabbia attorno al domatore, che lo segue, spinge via e confonde. Coi tre sigilli è largo il 60% in più e dura il doppio. Nel duello confonde il boss e lo avvicina alla caduta.
- **Passive:** Domanda doppia (due richieste insieme, una facile e una difficile da due sigilli), Braccio destro (risponde a chi colpisce il domatore), Curioso (nascosta: due reazioni diverse in una raffica danno un posto in più alla prossima).
- **Evoluzione:** 5 enigmi risolti, o livello 6; poi altri 10, o livello 12.

**Misurato nel duello** (2026-12-28, 3 mostri, livello 12, scegliendo bene): scarabeo con furetto e falena 85%, barracuda con tartaruga e talpa 100%, sfinge con medusa e lemure 98%, i tre insieme 98%. Numeri segnaposto. Giudizio di Davide, 2026-12-28: "Si sente, vai avanti".

**Lo squalo (Martellotto, Turbomaglio, Incudone; Acqua e Metallo; nel gioco dal 2026-12-28).** Prima l'Acqua per caricarsi, poi il Metallo per schiacciare.

- **Testata**, l'attacco base: un colpo di testa lento e forte sul più vicino. Lascia il segno di Metallo e non spende pressione.
- **Pressione**, da 0 a 5: una ogni 5 secondi (nel duello una a giro), più due a ogni sua mossa d'Acqua. Le mosse di Metallo ne spendono metà, +15% di danno per ognuna.
- **Pile Driver** (firma, dallo stadio 1, Metallo): spende tutta la pressione, +25% per ognuna.
- **Full Throttle** (firma, stadio 3, Acqua): +5 di pressione, fino a 10 per 8 secondi (nel duello fino alla fine del giro dopo); i getti spingono e rallentano chi sta dietro. In difesa porta via il bersaglio: −60%.
- **Passive:** Stesso tubo (anche l'Acqua dei compagni gli dà pressione), Testardo (la seconda mossa sullo stesso nemico gli toglie quella resistenza, per tutti), Sull'incudine (nascosta: a pressione piena il Metallo manda a terra chi è trattenuto).
- **Evoluzione:** 80 armature rotte, o livello 6; poi 10 Pile Driver a pressione piena, o livello 12.

**Il lombrico (Lombrillo, Vetrolombro, Folgoverme; Fulmine e Terra; nel gioco dal 2026-12-28).** Si carica coi passi del domatore e scarica quando lui si ferma: il contrario del barracuda.

- **Scossetta**, l'attacco base: una scintilla veloce sul più vicino a lui.
- **Anelli di vetro**, 2, 5 e 9 secondo lo stadio: uno ogni 2 secondi di corsa del domatore, il doppio della strada se è in sella. Nel duello fino a 5, uno a ogni attacco del boss.
- **Buried Bolt** (firma, dallo stadio 1, Fulmine): li spende tutti, un fulmine da sotto terra per ognuno, sui più vicini.
- **Glass Quake** (firma, stadio 3, Terra): più forte e più grande con ogni anello acceso, e non li spegne.
- **Bodyguard** (mossa di corpo, il primo che la sa fare): sta addosso al domatore e gli dimezza il danno. In difesa prende lui il colpo al posto di un altro.
- **Passive:** Sente tremare (si accende anche quando un nemico va a terra vicino o un compagno atterra), Mal comune (prende metà del colpo che farebbe cadere un compagno), Straordinari (nascosta: usa una mossa ancora in ricarica, poi ricominciano tutte).
- **Evoluzione:** 20 anelli accesi, o livello 6; poi 60 nemici lasciati carichi con Buried Bolt, o livello 12.

**Il coniglio (Corteccino, Ghignello, Ghignaspina; Natura e Corruzione; nel gioco dal 2026-12-28).** Difende il domatore, ma la sua maschera sorride sempre di più.

- **Spina**, l'attacco base: sul nemico più vicino al domatore.
- **Sorriso**, da 0 a 5 denti: uno ogni 6 secondi, ogni 3 se ci sono nemici vicino al domatore (nel duello uno a giro, due se il boss l'ha colpito). Ogni dente: +10% alle sue mosse di Corruzione, −6% a quelle di Natura.
- **Peekaboo** (firma, dallo stadio 1, Natura): salta fuori davanti al domatore e indebolisce chi ha attorno. Chiude il sorriso: più era largo, più prende largo (nel duello, più dura).
- **Last Laugh** (firma, stadio 3, Corruzione): il sorriso si apre del tutto e ci resta; per un po' la coda punge chi si avvicina al domatore. Nel duello punge il boss a ogni suo attacco, per due turni.
- **Passive:** Una faccia sola (fino a 2 denti tutte le sue mosse sono di Natura, da 3 di Corruzione), Contagioso (chi cade passa al più vicino lo stato messo da lui), Anch'io (nascosta: ripete gratis la mossa comune di un compagno, se l'ha anche lui).
- **Evoluzione:** 4 volte il sorriso al massimo, o livello 6; poi 100 nemici corrotti con almeno 3 denti, o livello 12.

**Il leone (Gemmaleo, Soffileo, Tarassaleone; Aria e Natura; nel gioco dal 2026-12-28).** Semina i nemici lontani, il prato si allarga da solo, poi morde.

- **Folata**, l'attacco base: un soffio sul più vicino a lui, da lontano. Non porta via semi.
- **Semi**, 4, 10 e 15 secondo lo stadio, uno nuovo ogni 2 secondi: ogni sua mossa d'Aria ne lascia uno su ogni nemico che colpisce. Dopo 4 secondi, o se il nemico cade, germoglia: ferisce un po' e lì spunta un **dente di leone**, che dopo 8 secondi soffia due semi sui vicini e sparisce. I fiori nati da quei semi non soffiano più; al massimo 20. Per le mosse che contano le cose sul campo tutto il prato vale come una. Il germoglio è di Natura, ma non lascia il segno e non fa reazione.
- **Nel duello** fino a 5 tacche, una a giro: una mossa d'Aria ne spende una e pianta un seme, che al giro dopo ferisce e lascia un fiore (al massimo 5).
- **Make a Wish** (firma, dallo stadio 2, Aria): soffia via tutti i semi, uno a testa, sui nemici più lontani dal domatore, che restano confusi. A criniera piena il domatore recupera il 10% della vita. Se apre la raffica ne partono la metà in più (il suo carattere è Apripista).
- **Lion's Tooth** (firma, stadio 3, Natura): ogni dente di leone sul campo morde chi ha attorno (al più 5 morsi a testa), indebolisce e sparisce. Senza fiori non parte. Nel duello un morso solo; se un compagno ha logorato il boss, mordono tutti.
- **Passive:** Basta un soffio (l'Aria di un compagno, o una mossa che sposta, fa soffiare subito i fiori che tocca), Entrata di scena (appena entra dalla riserva lancia gratis la prima delle sue mosse, come a criniera piena), Collezionista (nascosta: tre stati diversi mandano a terra, una volta per nemico).
- **Evoluzione:** 60 nemici seminati, o livello 6; poi 50 denti di leone, o livello 12.

*Misurato (2026-12-28, livello 12, boss di sempre, 60 duelli per caso, 3 mostri; duelli vinti intervenendo a caso / scegliendo bene, e giri in media scegliendo bene):*

| Squadra | Vinti | Giri |
|---|---|---|
| Lombrico, colibrì, talpa | 98 / 100% | 5,9 |
| Squalo, tartaruga, medusa | 92 / 100% | 6,7 |
| Coniglio, tasso, medusa | 97 / 98% | 7,3 |
| Leone, colibrì, tartaruga | 72 / 92% | 7,3 |
| I quattro insieme (Stratega, 40 duelli) | 83 / 95% | 7,5 |

Sono i numeri del primo gruppo (85-100%): non è stato toccato niente. Il leone è quello che perdona meno, perché i suoi compagni sono fragili e il suo danno arriva un giro dopo.

**Il montone (Batuffoco, Falovello, Pomicorno; Fuoco, e dallo stadio 3 anche Terra; nel gioco dal 2026-12-29).** Si arrabbia finché non parte da solo: va lanciato un attimo prima.

- **Zuccata**, l'attacco base: una carica corta sul nemico più vicino al domatore, poi torna al suo posto.
- **Rabbia**, da 0 a 5: una ogni 3 zuccate; con Hardheaded anche una ogni 5 nemici che gli sbattono contro. Nel duello una a ogni sua Zuccata e una a ogni attacco del boss che ferisce un compagno.
- **A rabbia piena parte da solo:** sbuffa per 3 secondi (è l'avviso), carica il nemico più grosso a metà forza e resta lì 5 secondi. Nel duello, se la rabbia è piena quando si passa al boss, carica gratis a metà forza (fa solo danno) e in quel turno non difende.
- **Hothead** (firma, dallo stadio 1, Fuoco): spende tutta la rabbia, +25% per ognuna e uno scoppio più largo.
- **Hardheaded** (firma, stadio 3, Terra): si pianta davanti al domatore ed è un muro. Finché dura non parte da solo.
- **Head-On** (mossa di corpo, dallo stadio 2): una testata a uno solo; il doppio a un élite che sta caricando un attacco. In difesa −25% e il boss si fa male.
- **Passive:** Vede le stelle (caricando con almeno 3 di rabbia, chi è vicino all'urto resta confuso), Adesso basta (un compagno a terra gli riempie la rabbia e gli ridà tutte le mosse; nel duello agisce due volte nel giro dopo), Una tira l'altra (nascosta: Hothead rimbalza, una testata per punto di rabbia, ognuna a metà forza).
- **Evoluzione:** rabbia piena 5 volte, o livello 6; poi 10 Hothead lanciati a rabbia piena, o livello 12.

**Lo scorpione (Sassorpio, Magnetorpio, Scavatorpio; Terra, e dallo stadio 2 anche Metallo; nel gioco dal 2026-12-29).** Raccoglie i pezzi di chi cade, diventa pesante e lento, poi scarica tutto.

- **Colpo di coda**, l'attacco base: forte e molto lento, sul più vicino a lui e su chi gli sta accanto.
- **Zavorra**, 4, 8 e 12 pezzi secondo lo stadio, si vedono addosso: uno ogni 3 nemici che cadono vicino a lui, 3 da un élite. Ogni pezzo: +4% di danno e 4% più lento. Nel duello fino a 5 tacche, una ogni volta che un compagno ferisce il boss con una mossa (l'attacco base no).
- **Ballast Drop** (firma, dallo stadio 1, Terra): li spende tutti, +12% a pezzo (+25% a tacca; il +4% non si somma). I pezzi restano a terra 8 secondi e per le mosse che contano le cose sul campo valgono una cosa sola.
- **Lodestone** (firma, dallo stadio 2, Metallo): tira a sé i nemici, rompe l'armatura e richiama i pezzi a terra, che feriscono chi trovano. Non spende la zavorra; finché tira lui resta piantato.
- **Passive:** Attaccaticcio (passando su una trappola della squadra se la porta addosso, fino a 3, e scattano sul primo che colpisce), Duro a cadere (con almeno metà zavorra il colpo che lo farebbe cadere gli stacca i pezzi e lo lascia in piedi), Attrazione (nascosta: a zavorra piena chi viene spinto lì vicino va verso di lui).
- **Evoluzione:** 60 pezzi raccolti, o livello 6; poi 150 nemici tirati con Lodestone, o livello 12.

**Il pipistrello (Pipiferro, Aquilaccio, Facciala; Metallo, e dallo stadio 3 anche Corruzione; nel gioco dal 2026-12-29).** Rapisce i nemici vicini al domatore e li usa come sassi.

- **Graffio**, l'attacco base: una picchiata veloce sul più vicino a lui.
- **Prede**, 1, 2 e 3 secondo lo stadio: ogni 4 secondi afferra il nemico più vicino al domatore e lo tiene 10 secondi, poi lo lascia cadere verso il bordo. Mai un élite. Nel duello sono schegge strappate al boss, fino a 5: una per colpo del Graffio e una ogni volta che difende.
- **Talon Drop** (firma, dallo stadio 1, Metallo): le lascia cadere dall'alto, +60% a preda (+25% a scheggia).
- **Grim Visage** (firma, stadio 3, Corruzione): le divora e terrorizza; ogni preda ridà 8 di Focus, ogni scheggia 6, mai più del costo.
- **Shriek** (mossa di corpo, dallo stadio 2): chi è vicino resta stordito un secondo e mezzo. Nel duello il boss perde un attacco, mai due turni di fila, e resta distratto.
- **Passive:** Merce avariata (le prede tengono i loro stati e Talon Drop li passa a chi sta sotto), Salta su! (porta via un compagno dal colpo di un élite, ogni 20 secondi; nel duello finché non ha agito tiene in volo il compagno messo peggio, che il boss non può puntare), Preda grossa (nascosta: afferra anche un élite a terra, per 5 secondi; vale tre prede).
- **Evoluzione:** 25 prede, o livello 6; poi 10 Talon Drop con tutte le prede che può tenere, o livello 12.

**L'axolotl (Rosetto, Branchiolo, Eternotl; Corruzione, e dallo stadio 2 anche Acqua; nel gioco dal 2026-12-29).** Si stacca pezzi di sé per combattere; più gliene mancano, più cura.

- **Risucchio**, l'attacco base: tira a sé di poco il nemico più vicino. +10% per ogni branchia che ha.
- **Branchie**, 6 (5 tacche nel duello): comincia con tutte, ne ricresce una ogni 8 secondi (nel duello una ogni due giri).
- **Spare Gill** (firma, dallo stadio 1, Corruzione): ne stacca una; il ciuffo vive 6 secondi e morde ogni secondo. Nel duello morde adesso e per altri due turni.
- **Gill Tide** (firma, dallo stadio 2, Acqua): cura tutti del 5% della vita più il 4% per ogni branchia che manca, poi ricrescono tutte.
- **Passive:** Trapianto (Spare Gill si può mirare su un compagno: per 10 secondi quello che colpisce resta corrotto; nel duello va alla prossima mossa di un compagno), Compagnone (la cura, lo scudo o il potenziamento che gli dà un compagno arriva intero anche a un altro), Come nuovo (nascosta: con Gill Tide ogni compagno ha di nuovo pronta la mossa che gli manca di più; nel duello nessuno deve più riposare).
- **Evoluzione:** 20 branchie staccate, o livello 6; poi 8 Gill Tide che curano il domatore, o livello 12.

*Misurato (2026-12-29, livello 12, boss di sempre, 60 duelli; duelli vinti intervenendo a caso / scegliendo bene, e giri in media scegliendo bene):*

| Squadra | Vinti | Giri |
|---|---|---|
| Montone, lombrico, medusa | 98 / 100% | 7,2 |
| Axolotl, talpa, tasso | 98 / 100% | 4,8 |
| Pipistrello, lombrico, medusa | 87 / 98% | 8,9 |
| Scorpione, tartaruga, medusa | 100 / 100% | 7,6 |
| Scorpione, tasso, lemure | 58 / 83% | 7,2 |
| Pipistrello, falena, tartaruga | 5 / 32% | 9,4 |
| I quattro insieme (Stratega) | 87 / 98% | 5,0 |

Coi compagni giusti sono i numeri dei primi due gruppi. Con tasso e lemure lo scorpione sta fra lo squalo (67 / 90%) e la tartaruga (18 / 57%) al suo posto: sono i compagni a essere fragili. Falena e tartaruga insieme fanno poco danno con chiunque (col colibrì 62 / 58%, col tasso 43 / 85%), ma il pipistrello è quello che ne soffre di più: numeri segnaposto, da riguardare quando si bilancia.

**Il cavalluccio (Galoppino, Frondimare, Algiardino; Acqua, e dallo stadio 2 anche Natura; nel gioco dal 2026-12-29).** Guarda due bersagli insieme: uno lo scegli tu, l'altro lo sceglie lui.

- **Due schizzi**, l'attacco base: due schizzi piccoli da lontano, su due nemici diversi (se ce n'è uno solo, tutti e due su di lui).
- **I due occhi**: il primo va dove punti; il secondo guarda l'élite più vicino o, se non c'è, il nemico più vicino al domatore. Lo dice un cerchietto sopra chi sta guardando. Niente tacche nel duello: ha sempre due bersagli.
- **Snout Shot** (firma, dallo stadio 1, Acqua): due getti in linea, uno per occhio; fradicio. Nel duello il secondo bagna la zampa: il prossimo attacco del boss fa il 20% in meno.
- **Drifting Garden** (firma, dallo stadio 2, Natura): due ciuffi di alghe, uno per occhio, che per 6 secondi trattengono e indeboliscono chi li attraversa.
- **Passive:** Un occhio di guardia (uno schizzo in faccia all'élite che sta per colpire: il colpo parte un secondo più tardi, una volta per attacco; nel duello può attaccare e poi difendere a forza piena), Rincaro (a chi ha già uno stato i Due schizzi mettono anche il rallentato), Occhi ubbidienti (nascosta: nel Focus il secondo bersaglio lo scegli tu, con un secondo clic; nel duello va sul boss, o ai piedi di un compagno o del domatore: il prossimo colpo su di lui fa un terzo in meno).
- **Evoluzione:** 200 volte due nemici diversi, o livello 6; poi 150 nemici indeboliti nel giardino, o livello 12.

**Il cervo (Muschietto, Cervolto, Ramofolgore; Natura, e dallo stadio 2 anche Fulmine; nel gioco dal 2026-12-29).** Le corna gli crescono da sole: più si aspetta, più il fulmine salta.

- **Ciuffo di muschio**, l'attacco base: da lontano, sul più vicino.
- **Corna**, 3, 5 e 8 punte secondo lo stadio, accese sulla testa: ne spunta una ogni 6 secondi. Nel duello fino a 5 tacche: una a giro, due con Velvet Rub, una quando difende.
- **Velvet Rub** (firma, dallo stadio 1, Natura): una nuvola di spore attorno a lui indebolisce, e spuntano due punte. È il 10% più larga per ogni punta, e non le spende.
- **Shedding Bolt** (firma, dallo stadio 2, Fulmine): spende tutte le punte, un salto l'una (nel duello +25% a tacca). Finiti i nemici il fulmine ripassa su quelli già presi: dalla seconda volta metà, e non fa scattare le cariche che ha appena messo lui.
- **Hoist** (mossa di corpo, dallo stadio 2): infila le corna sotto il nemico più grosso e lo lancia dove si vuole. Nessun danno; un élite fa due passi verso la caduta. Nel duello due passi, una volta per giro, e il boss resta spiazzato. In difesa no.
- **Passive:** Corna in regalo (le corna di Shedding Bolt restano a terra 8 secondi: la mossa del primo compagno lì vicino fa anche un salto di fulmine ogni due punte), Capobanda (l'All-Out della squadra diventa di Natura e lascia tutti indeboliti), Fischio d'inizio (nascosta: quando fa cadere un nemico, ogni compagno gli dà subito un attacco base, una volta per raffica).
- **Evoluzione:** corna piene 5 volte, o livello 6; poi 300 nemici toccati da Shedding Bolt, o livello 12.

**Lo scoiattolo volante (Scossetto, Planello, Cumulone; Fulmine, e dallo stadio 2 anche Aria; nel gioco dal 2026-12-29).** Si strofina contro i nemici, si carica e scatta tutto insieme.

- **Scintilla**, l'attacco base: velocissima e debole; a pelo pieno salta su altri tre.
- **Pelo**: si riempie sfiorando i nemici mentre corre (25; lo stesso conta di nuovo dopo 3 secondi) e non si svuota da solo. Nel duello fino a 5 tacche: una ogni volta che fa qualcosa, anche in difesa, due con Updraft Glide.
- **Hair Trigger** (firma, dallo stadio 1, Fulmine): un colpo a testa ai nemici più vicini a lui, da 5 a 25 secondo il pelo, e li carica. Spende tutto (+25% a tacca).
- **Updraft Glide** (firma, dallo stadio 2, Aria): plana sopra i nemici in linea retta e li confonde; ogni sorvolato vale come uno sfiorato.
- **Passive:** Strofina tutto (passando su una cosa della squadra il pelo si carica come con 5 nemici, e per 5 secondi chi la tocca resta carico, una volta per cosa), Grilletto facile (il suo attacco base fa reazione, una volta ogni 4 secondi; nel duello una a giro, e ridà Focus), Secondo tempo (nascosta: dopo l'All-Out le sue mosse sono pronte; nel duello, se aveva già agito, può agire ancora).
- **Evoluzione:** pelo pieno 10 volte, o livello 6; poi 300 nemici sorvolati, o livello 12.

**Il clamidosauro (Collarino, Sventolo, Solecorsa; Aria, e dallo stadio 3 anche Fuoco; nel gioco dal 2026-12-29).** Col collare chiuso corre lungo il bordo, col collare aperto si ferma e respinge tutti.

- **Soffio**, l'attacco base: corto e stretto; a collare aperto un cono tre volte più largo, che spinge.
- **Collare**: si apre da solo con 8 nemici vicini, per 5 secondi, poi per altri 6 non si riapre. Nel duello è una tacca sola: aperto, le sue mosse fanno il 40% in più ma non può difendere; si apre anche se il boss lo ferisce, e si chiude alla fine del suo giro dopo.
- **Frill Fright** (firma, dallo stadio 1, Aria): apre il collare per 8 secondi e terrorizza chi ha davanti. Nel duello il boss salta il prossimo attacco, mai due turni di fila.
- **Corona Dash** (firma, stadio 3, Fuoco): un anello di fuoco attorno al domatore per 6 secondi, vuoto in mezzo; col collare aperto è una volta e mezza più largo (nel duello brucia una volta e mezza, oltre al 40% del collare) e lo chiude. Nel duello è una trappola: il boss la attraversa a ogni attacco per due turni.
- **Passive:** Porta in giro (a collare aperto gli stati di chi viene spinto passano, per metà del tempo, a chi sta dietro; nel duello gli stati del boss ricominciano da capo, una volta l'uno), Risveglio brusco (chi si riprende da paura o stordimento resta sbilanciato: la prossima mossa lo stende), Camaleonte (nascosta: nella raffica la sua mossa prende l'elemento di quella prima).
- **Evoluzione:** 50 nemici spaventati con Frill Fright, o livello 6; poi 60 secondi a collare aperto con almeno 5 nemici davanti, o livello 12.

*Misurato (2026-12-29, livello 12, boss di sempre, 60 duelli; duelli vinti intervenendo a caso / scegliendo bene, e giri in media scegliendo bene; furetto, medusa e tartaruga nello stesso momento: 92 / 100%, 6,8 giri):*

| Squadra | Vinti | Giri |
|---|---|---|
| Clamidosauro, medusa, tartaruga | 100 / 100% | 8,2 |
| Cervo, colibrì, lombrico | 87 / 98% | 8,4 |
| Scoiattolo, colibrì, squalo | 88 / 83% | 6,4 |
| Cavalluccio, tartaruga, cervo | 90 / 93% | 9,6 |
| I quattro insieme (Stratega) | 98 / 98% | 8,5 |

Vincono quanto gli altri, in due o tre giri in più: tre di loro disturbano più di quanto colpiscano.

*Misurato (2026-12-30, stesse regole; furetto, medusa e tartaruga nello stesso momento: 87 / 100%, 7,0 giri):*

| Squadra | Vinti | Giri |
|---|---|---|
| Formica, pesce palla, colibrì | 98 / 100% | 6,2 |
| Pesce palla, formica, scarabeo | 97 / 100% | 7,4 |
| Upupa, furetto, elefante | 100 / 100% | 7,6 |
| Elefante, upupa, cavalluccio | 95 / 100% | 15,2 |
| I quattro insieme (Stratega) | 100 / 100% | 6,0 |

Vincono quanto gli altri. Due cose da guardare quando si bilancia: elefante, upupa e cavalluccio insieme non perdono quasi mai ma ci mettono il doppio dei giri, perché nessuno dei tre colpisce forte; e Crunch Time a odore pieno, con tutto preparato, una volta ha tolto quasi tutta la vita del boss (di solito fra un terzo e metà).

*Misurato (2026-12-30, sesto gruppo; furetto, medusa e tartaruga nello stesso momento: 93 / 100%, 7,0 giri; colibrì, lemure e furetto, una squadra fragile di prima: 57 / 80%, 5,5 giri):*

| Squadra | Vinti | Giri |
|---|---|---|
| Martin pescatore, medusa, lucciola | 72 / 95% | 7,8 |
| Cuculo, istrice, furetto | 67 / 88% | 5,6 |
| Istrice, cuculo, barracuda | 63 / 85% | 7,0 |
| Lucciola, istrice, medusa | 37 / 75% | 8,6 |
| Lucciola, martin pescatore, tartaruga | 25 / 50% | 5,7 |
| Lucciola, istrice, martin pescatore | 17 / 32% | 5,8 |
| I quattro insieme (Stratega) | 35 / 82% | 6,5 |

Più fragili del quinto gruppo. Lucciola e martin pescatore sono fra i tre mostri con meno vita e difese di tutti: insieme, senza qualcuno che cura o protegge, cadono prima di finire il boss, anche se fanno tanto danno. Con la medusa vincono quasi sempre. I numeri restano quelli delle schede: si guarda quando si bilancia.

*Misurato (2026-12-30, settimo gruppo; nello stesso momento furetto, medusa e tartaruga: 97 / 100%, 6,9 giri; colibrì, lemure e furetto: 45 / 67%, 6,0 giri):*

| Squadra | Vinti | Giri |
|---|---|---|
| Rana, bruco, medusa | 95 / 97% | 13,8 |
| Ghepardo, tartaruga, medusa | 85 / 98% | 10,4 |
| Bruco, ghepardo, rana | 73 / 83% | 13,3 |
| Ghepardo, rana, gipeto | 48 / 63% | 7,9 |
| Gipeto, ghepardo, elefante | 38 / 63% | 7,3 |
| I quattro insieme (Stratega) | 68 / 98% | 7,2 |

Con qualcuno che protegge o cura vincono quanto gli altri; le squadre tutte d'attacco cadono spesso, come colibrì, lemure e furetto. Rana e bruco insieme ci mettono il doppio dei giri: controllano molto e feriscono poco.

*Misurato (2026-12-30, ottavo gruppo, 40 duelli scegliendo bene; nello stesso momento il settimo gruppo: 85 / 100 / 100%, 18,0 / 7,2 / 6,4 giri con 2, 3 e 4 mostri):*

| Mostri dell'ottavo gruppo | Vinti | Giri | Vinti senza intervenire mai |
|---|---|---|---|
| 2 (Cacciatore) | 95% | 11,3 | 3% |
| 3 (Specialista) | 100% | 6,2 | 10% |
| 4 (Stratega) | 100% | circa 6 | 38% |

L'ultimo numero è alto per la testa finta del diavolo spinoso, che dimezza da sola il primo attacco di ogni turno: senza di lei scende al 3%, e negli altri gruppi sta fra 0 e 10%. I numeri restano quelli della proposta; se in quattro il duello è troppo facile, il primo da toccare è quello.

*Misurato (2026-12-30, nono gruppo, 60 duelli per casella, due mostri in riserva; fra parentesi l'ottavo gruppo nello stesso momento):*

| Mostri del nono gruppo | Senza intervenire mai | Intervenendo a caso | Scegliendo bene | Giri |
|---|---|---|---|---|
| 2 (Cacciatore) | 10% (3) | 98% (92) | 100% (95) | 9,9 (11,4) |
| 3 (Specialista) | 0% (32) | 97% (100) | 98% (100) | 8,4 (6,2) |
| 4 (Stratega) | 0% (45) | 92% (100) | 98% (100) | 7,5 (5,9) |

Vincono quanto gli altri, e chi non interviene mai perde. Ci mettono circa due giri più dell'ottavo gruppo, che è quello più forte.

*Misurato (2026-12-30, decimo gruppo, 60 duelli per casella; fra parentesi il nono gruppo nello stesso momento):*

| Mostri del decimo gruppo | Senza intervenire mai | Intervenendo a caso | Scegliendo bene | Giri |
|---|---|---|---|---|
| 2 (Cacciatore) | 2% (10) | 97% (100) | 100% (100) | 9,8 (10,0) |
| 3 (Specialista) | 0% (0) | 93% (97) | 98% (97) | 7,3 (8,3) |
| 4 (Stratega) | 0% (0) | 97% (97) | 100% (98) | 8,1 (7,5) |

Con tre mostri all'inizio si fermavano all'80% circa, perché vespa e fregata cadono presto: hanno avuto firme un po' più forti nel duello, e difese migliori.

*Misurato (2027-01-01, undicesimo gruppo, 40 duelli per casella; fra parentesi il decimo gruppo nello stesso momento):*

| Mostri dell'undicesimo gruppo | Senza intervenire mai | Intervenendo a caso | Scegliendo bene | Giri |
|---|---|---|---|---|
| 2 (Cacciatore) | 45% (0) | 100% (98) | 100% (100) | 7,1 (9,8) |
| 3 (Specialista) | 13% (0) | 100% (95) | 100% (98) | 8,3 (7,4) |
| 4 (Stratega) | 0% (0) | 100% (98) | 100% (100) | 7,2 (8,1) |

Il 45% con due mostri è alto, ma non viene da loro: tartaruga e furetto, nelle stesse condizioni, vincono il 67% delle volte. È il duello a due a essere più tenero per chi ha una buona riserva.

*Misurato (2027-01-01, dodicesimo gruppo, 60 duelli per casella; geco e stella, poi furetto e lemure per arrivare a tre e a quattro):*

| Squadra col geco e la stella | Senza intervenire mai | Intervenendo a caso | Scegliendo bene | Giri |
|---|---|---|---|---|
| 2 (Cacciatore) | 2% | 100% | 100% | 10,6 |
| 3 (Specialista) | 0% | 97% | 100% | 6,3 |
| 4 (Stratega) | 0% | 62% | 100% | 6,9 |

Col lemure al posto del furetto, in tre, si vince solo il 68-83% delle volte anche scegliendo bene: nessuno dei tre regge i colpi. Lasciato com'è. Opposites Attract rende molto meno di Bite Off More Than You Can Chew (colpo più grosso 352 contro 915): è il primo numero da guardare se giocando delude.

*La calma della rana (partita automatica, che si fa colpire più di un giocatore): con la medusa che protegge sta a zero per metà del tempo e al massimo per un quarto; senza chi protegge non arriva quasi mai al massimo; con 300 nemici addosso non sale. Numeri lasciati com'erano approvati (un punto ogni 8 secondi): se giocando è sempre a terra, il primo da toccare è quello.*

**L'elefante d'argilla (Impastino, Mastargilla, Elefonte; Terra, e allo stadio 3 anche Acqua; nel gioco dal 2026-12-29).** Si ricorda cosa hanno fatto i compagni e lo rifà a modo suo.

- **Palla di fango**, l'attacco base: lontana e lenta, cade a parabola su un gruppo.
- **Impronte**, 2, 3 e 5 secondo lo stadio, colorate sopra la testa: una per ogni mossa di un compagno, del suo elemento, nel punto dove ha colpito. Durano 12 secondi. Nel duello fino a 5 tacche: una per mossa di un compagno, una quando difende.
- **Clay Cast** (firma, dallo stadio 1, Terra): una lastra d'argilla passa a tutto un gruppo lo stato dell'ultima impronta (senza impronte sbilancia). Nessun danno, e l'impronta resta.
- **Memory Lane** (firma, stadio 3, Acqua): da ogni impronta sale un getto, nel punto dove si era colpito e grande uguale. Le spende tutte. Nel duello, preparata, un getto per tacca.
- **Passive:** Non dimentica (anche l'attacco di un élite che lo colpisce, o del boss, gli lascia un'impronta), Terracotta (una mossa di Fuoco di un compagno lo cuoce: niente impronte, ma il prossimo colpo d'élite è a vuoto; nel duello fa metà), Due manate (nascosta: Clay Cast lascia insieme gli stati delle ultime due impronte, e poi le cancella; nel duello due tacche in meno).
- **Evoluzione:** 20 impronte prese, o livello 6; poi 200 nemici presi da Clay Cast, o livello 12.

**Il pesce palla (Bollicino, Spinampa, Balardente; Acqua, e dallo stadio 2 anche Fuoco; nel gioco dal 2026-12-29).** Più ha paura più si gonfia, poi lascia andare tutto e rimbalza.

- **Aculei**, l'attacco base: tutto attorno a lui, più largo quanto più è gonfio.
- **Paura**, da 0 a 5: sale quando il domatore o un mostro viene ferito e, più piano, con un élite vicino. Gonfio occupa più posto e va più piano. Nel duello una tacca ogni volta che il boss ferisce qualcuno, due quando difende.
- **Puff Up** (firma, dallo stadio 1, Acqua): va subito al massimo, spinge via chi ha attorno e per 6 secondi resta grosso.
- **Hot Air** (firma, dallo stadio 2, Fuoco): si sgonfia e rimbalza da un nemico all'altro, 2 volte più 4 per grado (al massimo 22). Nel duello, preparata, un colpo per tacca, e la bruciatura cresce a ogni colpo.
- **Passive:** Permaloso (chi colpisce uno scudo dato da lui resta rallentato, anche se lo scudo è sul domatore), Boccone indigesto (se un élite lo colpisce da 3 gradi in su resta stordito e lui si sgonfia; nel duello il boss perde l'attacco dopo, mai due turni di fila), Fino a scoppiare (nascosta, dallo stadio 2: se è già al massimo e si spaventa ancora parte da solo un Hot Air gratis; nel duello una volta per turno del boss).
- **Evoluzione:** paura piena 8 volte, o livello 6; poi 200 rimbalzi, o livello 12.

**L'upupa (Upupilla, Upupira, Florupupa; Fuoco, e allo stadio 3 anche Natura; nel gioco dal 2026-12-29).** Chi muore bruciando lascia cenere: con quella ferisce o cura, si sceglie.

- **Favilla**, l'attacco base: una scintilla da mezza distanza che scoppia piano e prende anche chi è attaccato al bersaglio.
- **Cenere**: chi cade mentre brucia lascia un mucchietto a terra per 15 secondi, 5, 8 e 12 al massimo. Vale come una cosa sola fra quelle della squadra. Nel duello fino a 5 tacche: una per ogni mossa di Fuoco della squadra, e una a giro se il boss brucia.
- **Rekindle** (firma, dallo stadio 1, Fuoco): ogni mucchietto si riaccende e scoppia, dovunque sia. Nel duello, preparata, una fiammata per tacca.
- **Full Bloom** (firma, stadio 3, Natura): ogni mucchietto diventa un fiore che per 10 secondi cura chi ci passa (2% il domatore, 5% un mostro) e indebolisce chi ha attorno. Nel duello ogni tacca cura del 5% chi si sceglie, e il boss resta indebolito.
- **Pinpoint** (mossa di corpo, col becco): una beccata su un nemico solo che non sente le resistenze.
- **Passive:** Cenere negli occhi (il primo nemico che passa su un mucchietto resta confuso; nel duello, se si finisce il giro con 3 tacche, il boss comincia confuso e se ne va una), Sangue caldo (con l'All-Out carico la sua prima mossa di ogni raffica è gratis; nel duello sempre), Tutto fa cenere (nascosta: lascia cenere chi cade con qualunque stato, e Rekindle rimette quello stato; nel duello a ogni giro una tacca per stato diverso).
- **Evoluzione:** 60 mucchietti di cenere, o livello 6; poi 200 nemici presi da Rekindle, o livello 12.

**La formica corazzata (Mollica, Formaglia, Formidabile; Natura, e dallo stadio 2 anche Terra; nel gioco dal 2026-12-29).** Sceglie una preda e tutta la squadra ci va addosso.

- **Pinzata**, l'attacco base: un morso secco su un nemico solo, la preda.
- **Odore**, fino a 10: la preda è il nemico più grosso vicino a lei, con un segno sopra. I compagni la attaccano per prima; ogni loro colpo vale un punto. Se si cambia preda si ricomincia. Nel duello fino a 5 tacche: una per ogni colpo di un compagno, una quando difende.
- **Follow the Leader** (firma, dallo stadio 1, Natura): la preda la si sceglie noi, e per 6 secondi i compagni la attaccano una volta e mezza più svelti e l'odore vale doppio. Nel duello i compagni fanno il 25% in più fino a fine giro.
- **Crunch Time** (firma, stadio 3, Terra): va sulla preda e la stringe, +15% a punto (nel duello +25% a tacca). Spende tutto l'odore; se la preda cade, la prossima comincia da 3.
- **Passive:** Breccia (se colpisce una debolezza, la prossima mossa di un compagno su quel nemico vale come debole; nel duello una volta per giro), Nessuno resta indietro (trascina dal domatore il compagno a terra, ogni 30 secondi; nel duello, se resta ferma tutto il giro, rialza un compagno con un quarto della vita, una volta), Uno di noi (nascosta: con 5 di odore i nemici vicini alla preda la mordono; nel duello con 5 tacche il primo attacco del boss finisce su di lui, e poi si riparte da zero).
- **Evoluzione:** 15 prede abbattute, o livello 6; poi odore pieno 10 volte, o livello 12.

**Il cuculo (Boccucù, Scroccucù, Falcucù; Corruzione, e allo stadio 3 anche Aria; nel gioco dal 2026-12-30).** I nemici lo prendono per il loro pulcino e si fermano a imboccarlo; poi lui li butta fuori dal nido.

- **Boccata**, l'attacco base: chiude il becco di scatto su chi ha davanti, da vicino. Prende anche chi lo sta imboccando.
- **Inganno**: chi gli passa accanto si ferma e non attacca più nessuno, per 4 secondi; 3, 5 e 8 alla volta secondo lo stadio, con un cuore sopra la testa. Poi per 8 secondi quel nemico non ci ricasca. Gli élite no. Nel duello fino a 5 tacche: una ogni volta che il boss attacca qualcun altro, una quando difende.
- **Big Mouth** (firma, dallo stadio 1, Corruzione): inganna tutti quelli attorno, anche oltre il massimo e anche gli élite (un secondo e mezzo), e li lascia corrotti. Nessun danno. Nel duello prepara: il boss si china (spiazzato), resta corrotto, due tacche.
- **Empty Nest** (firma, stadio 3, Aria): una ventata. Ogni ingannato vola via e colpisce chi incontra; il primo che ognuno colpisce va a terra. Nel duello, preparata, un colpo per tacca.
- **Passive:** Genitori premurosi (con 3 ingannati, il colpo di un élite su di lui lo prendono loro; nel duello, con 3 tacche, il boss che colpisce lui fa metà danno e comincia il giro dopo spiazzato), L'uovo nel nido (in riserva lascia un uovo che i nemici covano 8 secondi, e se rientra prima esce lì; nel duello il prossimo attacco del boss va sull'uovo, mai due turni di fila), Rapace per finta (nascosta: finito l'inganno, il nemico scappa terrorizzato; nel duello, dopo una sua firma, il primo attacco del boss fa metà).
- **Evoluzione:** 60 nemici ingannati, o livello 6; poi 200 ingannati con Big Mouth, o livello 12.

**Il martin pescatore (Aghetto, Tuffardo, Specchiardo; Aria, e allo stadio 3 anche Metallo; nel gioco dal 2026-12-30).** Cerca il punto dove i nemici sono più fitti, e si tuffa lì.

- **Fiocinata**, l'attacco base: una punta d'aria che trapassa tutta la fila, da lontano e lenta. Mira il banco, non il più vicino.
- **Banco**: il punto più fitto attorno al domatore, almeno 5 nemici (un élite vale 5), segnato da un cerchio d'acqua. Si sposta solo se un altro mucchio è più grosso di un terzo. I suoi colpi lì dentro fanno il 3% in più per nemico, al massimo 60%. Nel duello è la **pazienza**, fino a 5 tacche: due per ogni giro in cui non agisce, una quando difende.
- **Deep Dive** (firma, dallo stadio 1, Aria): si tuffa in mezzo al banco, +5% per nemico fino al doppio, pieno per tutti. Senza banco non parte. Nel duello, preparata, spende la pazienza: +25% a tacca.
- **Hall of Mirrors** (firma, stadio 3, Metallo): specchi attorno al banco per 6 secondi, armatura rotta, i nemici si stringono verso il centro. Ogni mossa di un compagno lì dentro colpisce una seconda volta al 40%. Nel duello per due giri le mosse dei compagni rimbalzano al 30%.
- **Passive:** Acqua vera (se metà del banco ha il segno d'Acqua, Deep Dive torna subito pronto, una volta per raffica; nel duello tiene metà delle tacche), Contro il ramo (chi colpisce accanto a un muro o a una cosa della squadra va a terra; nel duello, con una cosa in campo, un passo di Squilibrio una volta per giro), Specchietto per le allodole (nascosta: ogni sua mossa lascia una piuma che attira i vicini per 5 secondi; nel duello ogni sua mossa lascia il boss distratto).
- **Evoluzione:** 80 nemici presi con Deep Dive, o livello 6; poi 10 Deep Dive in un banco da almeno 15, o livello 12.

**L'istrice (Arruffino, Spillone, Saettistrice; Metallo, e allo stadio 3 anche Fulmine; nel gioco dal 2026-12-30).** Pianta aculei nei nemici, e poi li usa per chiamare il fulmine.

- **Spillo**, l'attacco base: un aculeo dritto sul più vicino, da lontano. In un élite resta piantato, al massimo uno ogni 3 secondi.
- **Aculei**: uno a chi lo tocca (ogni 2 secondi), 5 per nemico e 10 per élite, finché sta in piedi. Una volta al secondo pungono i nemici attaccati a chi li porta: un decimo del suo attacco base l'uno. Nel duello fino a 5 tacche: una se il boss lo colpisce, una quando difende.
- **Pins and Needles** (firma, dallo stadio 1, Metallo): scuote la schiena e pianta due aculei a tutti quelli vicini (uno allo stadio 1), e rompe l'armatura. Nel duello prepara, due tacche.
- **Bolt from the Blue** (firma, stadio 3, Fulmine): una saetta su ogni nemico con aculei, dovunque sia, +20% per aculeo; chi ne ha di più prende il doppio. Poi gli aculei spariscono. La mira li unisce con una linea, da chi ne ha di più. Nel duello, preparata, una saetta per tacca.
- **Passive:** Contropiede (chi colpisce uno scudo dato da lui, o sbatte su Hedgehog, resta sbilanciato, una volta a testa; nel duello, se il suo intervento ferma un colpo, il boss parte spiazzato), Infilzati (chi ha aculei e viene spinto addosso a un altro: fermi tutti e due per 2 secondi; nel duello una tacca quando un compagno sposta il boss, una volta per giro), Attira fulmini (nascosta: una mossa di Fulmine di un compagno colpisce a metà anche chi ha più aculei, e ne consuma uno; nel duello una tacca, una saetta).
- **Evoluzione:** 60 aculei piantati, o livello 6; poi 20 nemici con 5 aculei, o livello 12.

**La lucciola (Lumicino, Lampetta, Malaluce; Fulmine, e allo stadio 3 anche Corruzione; nel gioco dal 2026-12-30).** Si accende e si spegne: con la luce acceca, col buio caccia.

- **Lampo**, l'attacco base: una scintilla sul più vicino, da mezza distanza. Accesa prende anche chi gli è attaccato.
- **Lampeggio**: 4 secondi accesa, 4 spenta, col tempo del gioco; la lanterna si accende e si spegne davvero. Nel duello un giro accesa e uno spenta, comincia accesa; non ha tacche.
- **Spotlight** (firma, dallo stadio 1, Fulmine): un lampo che abbaglia per 4 secondi (un élite 2): non attaccano e vagano piano. Restano carichi. Accesa, il cerchio è largo la metà in più. Nel duello prepara (distratto), e da accesa il boss nel suo turno fa il 25% in meno.
- **Lights Out** (firma, stadio 3, Corruzione): artigli sugli abbagliati, dovunque siano, e poi sui più vicini: 8 da accesa, 16 da spenta. Restano corrotti. Nel duello 3 colpi da accesa, 6 da spenta.
- **Passive:** Interruttore (ogni sua mossa rovescia la luce; nel duello, se agisce, il giro dopo la luce resta com'era), Luce amara (un élite che la colpisce accesa non mira più lei né chi le sta accanto per 10 secondi; nel duello il boss non la sceglie per due turni), Falsa luce (nascosta: spegnendosi lascia una luce finta che attira i vicini; nel duello, da spenta, il primo attacco del boss si perde, e il giro dopo resta spenta).
- **Evoluzione:** 60 nemici abbagliati con la luce accesa, o livello 6; poi 200 abbagliati, o livello 12.

Nel duello sono fatti per aprirsi a vicenda: cuculo e istrice l'uno per l'altro, l'istrice per la lucciola, la lucciola per il martin.

**Il ghepardo (Micciolo, Scattardo, Sciabolampo; Fuoco, e dallo stadio 2 anche Fulmine; nel gioco dal 2026-12-30).** Corre finché ha fiato, poi si ferma; e da sfinito esplode.

- **Falcata**, l'attacco base: non si ferma mai, morde il nemico più vicino passandogli accanto e corre già verso il prossimo.
- **Fiato**: 8, 11 e 14 secondi di corsa secondo lo stadio; finito, resta fermo ad ansimare 4 secondi senza attaccare (le mosse le può usare). Senza nemici lo riprende due volte più in fretta. La criniera è alta quando ne ha, bassa quando sta finendo. Nel duello 5 tacche: comincia piene, ne riprende 2 a ogni giro senza Hot Pursuit.
- **Hot Pursuit** (firma, dallo stadio 1, Fuoco): insegue una preda e la morde da 2 a 12 volte, sempre più in fretta. Spende tutto il fiato. Nel duello prepara (logorato), un morso per tacca.
- **Burnout** (firma, stadio 3, Fulmine): una scarica tutto attorno, più forte e più larga quanto più fiato manca (da metà danno a due volte e mezza); poi riparte con quasi tutto il fiato. Nel duello, preparata, una scossa per tacca che manca, e gliene ridà 4.
- **Passive:** Sgambetto (chi si rialza a tre passi da lui torna giù, una volta, se ha fiato; nel duello, quando il boss si rialza, la barra ha già una tacca di Squilibrio, e a lui ne costa una), Testimone (uscendo passa a chi entra potenziamenti e scudo, e lo fa attaccare più in fretta; nel duello con almeno 3 tacche il cambio non costa un'azione), Gli rubano il pranzo (nascosta: se la preda cade, il compagno più vicino corre a curarsi e ha pronta la mossa che aspetta da più tempo; nel duello, dopo Hot Pursuit, la prossima mossa di un compagno è senza Focus).
- **Evoluzione:** finisce il fiato 12 volte, o livello 6; poi 40 prede cadute con Hot Pursuit, o livello 12.

**La rana che medita (Girinello, Ranasana, Levirana; Acqua, e allo stadio 3 anche Aria; nel gioco dal 2026-12-30).** Più a lungo nessuno ferisce il domatore, più diventa forte e ricarica gli altri.

- **Tonfo**, l'attacco base: si solleva e si lascia cadere seduta; un anello d'acqua spinge via chi ha attorno. Più è calma, più è largo.
- **Calma**, da 0 a 5: un punto ogni 8 secondi in cui nessuno ferisce il domatore. Una ferita la dimezza. I colpi fermati da uno scudo e la vita spesa per una mossa non contano. La rana si alza da terra quanto è calma. Nel duello comincia con 2 e ne prende 2 a ogni turno del boss in cui il domatore non viene ferito.
- **Deep Breath** (firma, dallo stadio 1, Acqua): per 5 secondi, più uno per punto, le mosse dei compagni si ricaricano il doppio più in fretta; a 5 ognuno ha subito pronta quella che aspetta da più tempo. Nel duello prepara (distratto).
- **Eye of the Storm** (firma, stadio 3, Aria): un anello di vento gira attorno al domatore per 3 secondi, più uno per punto, sempre più largo. Dentro è fermo, sul bordo ferisce e trascina.
- **Passive:** Ninna nanna (con 3 di calma un nemico rallentato che le resta vicino 3 secondi si addormenta; nel duello, se il boss è rallentato e lei ha 5 tacche, perde un attacco, mai due turni di fila), Acqua cheta (con la calma al massimo una reazione col segno d'Acqua non lo consuma, una volta a testa), Lascia correre (nascosta: con la calma al massimo il primo colpo sul domatore non fa niente, e la calma va a zero; l'attacco speciale del boss lo dimezza soltanto).
- **Evoluzione:** calma al massimo 3 volte, o livello 6; poi 60 secondi in tutto alla calma massima, o livello 12.

**Il gipeto (Ossicino, Collarosso, Avvoltosso; Corruzione, e allo stadio 3 anche Terra; nel gioco dal 2026-12-30).** Si porta addosso un osso per ogni élite battuto, fino al boss.

- **Osso in testa**, l'attacco base: lascia cadere un osso dall'alto, e prende anche chi è attaccato al bersaglio. Mira l'élite, se ce n'è uno a portata.
- **Trofei**, fino a 5: il primo ce l'ha dall'inizio, poi uno per ogni élite che cade mentre è in campo (due se era corrotto da Bone to Pick). Durano tutta la partita e arrivano al duello, dove ne prende un altro ogni volta che il boss va a terra. Ognuno toglie il 5% ai colpi degli élite su di lui.
- **Bone to Pick** (firma, dallo stadio 1, Corruzione): una beccata su uno solo, +30% per trofeo, che lo lascia corrotto 10 secondi. Nel duello, preparata, un colpo per trofeo, e non li spende.
- **Bare Bones** (firma, stadio 3, Terra): presta le sue ossa; ognuna ferma un colpo intero, per 12 secondi. Due al domatore, le altre ai mostri più feriti; finché le hanno gli altri, lui è come se non ne avesse. Nel duello ogni osso dimezza un colpo.
- **Passive:** Panchinaro (dalla riserva entra subito, gratis, al posto di chi cade; ogni minuto, nel duello una volta), Ultimo a tavola (se la sua mossa è l'ultima della raffica cade un osso anche su ogni nemico a terra, al massimo 12; nel duello, se agisce per ultimo, Bone to Pick va bene con qualunque preparazione), Souvenir (nascosta: ogni trofeo tiene l'elemento dell'élite, e Bone to Pick usa quello a cui il bersaglio è più debole).
- **Evoluzione:** 2 trofei, o livello 6; poi 4 trofei, o livello 12.

**Il bruco di ferro (Brucotto, Corazzolo, Falceottero; Natura, e dallo stadio 2 anche Metallo; nel gioco dal 2026-12-30).** Chiude i nemici nei bozzoli, e poi ne fa uscire farfalle di metallo.

- **Filo di seta**, l'attacco base: un filo sul nemico più vicino, da mezza distanza, che gli resta attaccato 5 secondi.
- **Bozzoli**: con 4 fili (3 dallo stadio 2) il nemico resta chiuso 6 secondi, fermo e indebolito, al massimo 24 insieme. Spinto, rotola il doppio. Gli élite non si chiudono: rallentano 3 secondi. Nel duello fino a 5 fili attorno al boss, uno ogni volta che il bruco agisce o difende.
- **All Wrapped Up** (firma, dallo stadio 1, Natura): chiude subito tutti quelli nel cerchio. Nel duello prepara (spiazzato), due fili.
- **Cutting Edge** (firma, stadio 3, Metallo): apre tutti i bozzoli in campo; da ogni nemico che cade esce una farfalla che taglia chi ha vicino per 6 secondi. Nel duello, preparata, una farfalla per filo, che torna una volta nel giro dopo.
- **Passive:** Inciampo (chi sbatte contro un bozzolo resta sbilanciato; nel duello il boss che attacca con almeno 2 fili perde una tacca di Squilibrio, una volta per turno), A doppio filo (uno stato preso da un bozzolo passa ai bozzoli accanto; nel duello lo stato di un compagno costa un filo e dura un giro in più), Esce diverso (nascosta: chi entra dalla riserva ha la prima mossa senza resistenze, e rompe l'armatura).
- **Evoluzione:** 25 bozzoli chiusi con l'attacco base, o livello 6; poi 150 nemici chiusi con All Wrapped Up, o livello 12. Da crisalide (stadio 2) sta piantato e non si cavalca.

Nel duello il ghepardo logora il boss per il gipeto e per il bruco, la rana e il gipeto lo distraggono per il ghepardo, il bruco lo spiazza per la rana.

**Dopo i 28 ce ne sono altri 18** (disegnati dopo quel piano; Davide, 2026-12-30: "Sì poi fai i prossimi"): entrano anche loro quattro alla volta, le firme e le regole le propone Claude e lui le giudica giocando. L'ottavo gruppo è grillo lottatore, canocchia, casuario e diavolo spinoso: hanno **un elemento solo** per tutta la vita, e sono il secondo mostro puro di Fuoco, Acqua, Terra e Natura. Con loro i mostri sono 40.

**Il grillo lottatore (Zompino, Tenagrillo, Cantabrace; Fuoco; nel gioco dal 2026-12-30).** Sfida il più grosso, uno alla volta; più incontri vince di fila, più il suo canto è forte.

- **Zuccata**, l'attacco base: si spara addosso al rivale di testa e rimbalza indietro. Attacca solo lui.
- **La serie**, fino a 5 vittorie: il rivale è il nemico più grosso vicino; quando cade, chiunque lo finisca, l'incontro è vinto. Fra un incontro e l'altro passano almeno 5 secondi. Dopo 12 secondi (30 un élite, che vale 2 vittorie) l'incontro è perso e la serie scende di 2; se il grillo va a terra si azzera. Ogni vittoria lo fa attaccare più in fretta. Le fiamme sulle ginocchia crescono con lei. Nel duello 5 tacche: comincia con una, ne prende una quando il boss attacca lui e resta in piedi, e una quando il boss va a terra.
- **Ringside** (firma, dallo stadio 1): salta in un gruppo; il più grosso diventa il rivale e brucia, gli altri si mettono in cerchio e per 4 secondi guardano, al massimo 12: non attaccano e non avanzano. Gli élite non guardano. Nel duello prepara (distratto) e il primo attacco del turno dopo va su di lui, a metà danno.
- **Face the Music** (firma, stadio 3): un'onda di fuoco larga, +25% per vittoria; chi resta con poca vita scappa. La serie non si spende. Nel duello, preparata, un'onda in più per vittoria.
- **Passive:** Cambio! (chi entra al suo posto piomba sul rivale, e la prima mossa su di lui vale come una debolezza), Rissa (caduto il rivale, chi guardava resta confuso), Un volo e via (nascosta: la serie persa torna rientrando dalla riserva, o se un compagno lo porta via).
- **Evoluzione:** 8 incontri vinti, o livello 6; poi 2 volte a 5 vittorie di fila, o livello 12.

**La canocchia (Gancetto, Guantonda, Pavonda; Acqua; nel gioco dal 2026-12-30).** Ogni suo pugno colpisce due volte, e il secondo colpo prende il colore dei compagni.

- **Gancio**, l'attacco base: un pugno corto e velocissimo, che lascia una bolla.
- **Bolle**: fino a 3 per nemico, 5 per un élite, 40 in tutto. Scoppiano da sole dopo 5 secondi, o insieme al loro nemico quando cade. Nascono d'Acqua e prendono l'elemento dell'ultima mossa di un compagno che le tocca: scoppiando feriscono e segnano con quello, anche chi è accanto. Se lei va in riserva le bolle restano. Nel duello 5 tacche, che sono le bolle sul boss: una a ogni sua azione, una scoppia a fine giro.
- **Punch-Drunk** (firma, dallo stadio 1): un pugno su uno solo, che rallenta, prende 3 bolle e barcolla 4 secondi nella folla; chi urta prende una bolla. Nel duello prepara (logorato), 2 bolle.
- **Burst Your Bubble** (firma, stadio 3): scoppiano tutte quelle in campo; sullo stesso nemico, dalla seconda in poi, a metà. Nel duello, preparata, un colpo per bolla, ognuno col suo elemento.
- **Passive:** Colpo su colpo (se un élite la colpisce gli torna un pugno con la bolla), Bluff (sotto un terzo della vita spaventa chi ha vicino e gli élite non la mirano; una volta al minuto), Due colori (nascosta: una bolla con due elementi scoppiando fa la loro reazione).
- **Evoluzione:** 60 bolle scoppiate, o livello 6; poi 40 del colore di un compagno, o livello 12.

**Il casuario (Raspino, Calciosauro, Elmosauro; Terra; nel gioco dal 2026-12-30).** Dissotterra sassi e li prende a calci; restano sul campo, e li può calciare di nuovo.

- **Pedata**, l'attacco base: calcia il sasso più vicino verso il gruppo più fitto; senza sassi, un calcio a chi ha davanti.
- **Sassi**: 2, 4 e 6 secondo lo stadio, uno nuovo ogni 8 secondi; se ne nasce uno in più sparisce il più vecchio. Viaggiano 6 passi, o fino a un élite, un muro o una roccia. Fermi contano come cose della squadra sul campo. Anche la spinta di un compagno li manda via. Nel duello 5 tacche: una a fine giro, una quando il boss va a terra.
- **Break New Ground** (firma, dallo stadio 1): ara una linea; chi c'è sopra finisce di lato e resta sbilanciato, dietro restano 3 sassi. Nel duello prepara (spiazzato), 2 tacche.
- **No Stone Unturned** (firma, stadio 3): tutti i sassi in campo partono verso un punto; dal secondo in poi, sullo stesso nemico, a metà; chi è sbilanciato va a terra. Nel duello, preparata, un sasso per tacca.
- **Passive:** Assist (un sasso fermo vicino a un compagno parte con la sua prossima mossa e ne prende l'elemento), Di sponda (rimbalza su élite, muri e rocce), Lo senti nelle ossa (nascosta: quando un élite sta per attaccare i sassi saltano e sbilanciano).
- **Evoluzione:** 40 sassi calciati, o livello 6; poi 10 calci che prendono 6 nemici con un sasso solo, o livello 12.

**Il diavolo spinoso (Spinotto, Fiorfinto, Saguardo; Natura; nel gioco dal 2026-12-30).** Offre una testa finta: i morsi per il domatore li prende lei.

- **Spine**, l'attacco base: pochi aculei verso i nemici più vicini al domatore, al massimo tre.
- **La testa finta**: prende al posto del domatore, e dei mostri che ha accanto, 6, 9 e 12 morsi secondo lo stadio; il colpo di un élite ne vale 3. Chi morde si punge e resta indebolito. Finiti, ne ricresce uno ogni 3 secondi; una mossa d'Acqua di un compagno la fa tornare intera. Il fiore è aperto quando ne ha tanti. Nel duello 5 tacche, comincia piena: il primo attacco di ogni turno fa metà danno e costa 2 tacche, una torna a ogni giro.
- **Thorn in the Side** (firma, dallo stadio 1): una spina in un nemico: per 10 secondi si ferisce a ogni suo attacco; quando cade passa al più grosso vicino. Vale anche per gli élite. Nel duello prepara (logorato), 2 turni del boss.
- **Heads or Tails** (firma, stadio 3): il fiore attira i nemici per 2 secondi, poi cala la coda; più morsi mancano, più ferisce, fino al doppio; poi la testa torna intera. Nel duello due colpi.
- **Passive:** Beve con la pelle (beve il segno d'Acqua di chi ha vicino: un morso torna, il segno sparisce), Te la lascio qui (uscendo, la testa finta resta lì), Polline (nascosta: dove cade chi l'ha morsa spunta un cactus che punge e attira, al massimo 6).
- **Evoluzione:** 60 morsi, o livello 6; poi 15 colpi di élite, o livello 12.

Nel duello il casuario spiazza il boss per il grillo, il grillo lo distrae per la canocchia e per il diavolo, la canocchia e il diavolo lo logorano per il casuario.

Il nono gruppo è cactus, calamaro volante, rana pescatrice e chitone, anche loro con **un elemento solo** (Natura, Aria, Fulmine, Metallo). Con loro i mostri sono 44.

**Il cactus (Pungotto, Baliospino, Spinarca; Natura; nel gioco dal 2026-12-30).** Lancia i figli addosso ai nemici; poi li chiama, e loro tornano trascinandosi dietro chi hanno preso.

- **Va' da papà**, l'attacco base: un figlio sul nemico più grosso a portata che non ne ha ancora. Con la coda vuota mena con quella, da vicino.
- **Figli**: 1, 2 e 4 secondo lo stadio. Attaccati 6 secondi: rallentano (gli élite no) e pungono chi passa; poi tornano rotolando, e pungono chi trovano. Nel duello 5 tacche, i figli addosso al boss: ognuno toglie il 3% a tutti i suoi attacchi, uno torna a casa a ogni giro, anche se il cactus è fuori.
- **Family Ties** (firma, dallo stadio 1): tutti tornano subito, ognuno col suo nemico e chi trova per strada: un mucchio di indeboliti davanti al cactus. Quelli ancora sulla coda partono prima. Gli élite rallentano. Nel duello prepara (spiazzato), 2 figli, e per quel giro nessuno torna.
- **Chip off the Old Block** (firma, stadio 3): ogni figlio, dov'è, scoppia di spine, e anche il cactus; sullo stesso nemico dalla seconda in poi a metà. Nel duello, preparata, un colpo per figlio più il suo.
- **Passive:** Baby-sitter (un figlio in spalla al compagno con meno vita prende per lui il primo colpo di un élite, ogni 20 secondi), Mette radici (se chi lo porta cade, per 12 secondi spara spine da lì; conta come cosa in campo), Adottato (nascosta: uscendo lascia un figlio a chi entra, che tira una spina a ogni attacco base).
- **Evoluzione:** 40 figli attaccati, o livello 6; poi 60 nemici trascinati a casa, o livello 12.

**Il calamaro volante (Ventosino, Planamaro, Falcalamaro; Aria; nel gioco dal 2026-12-30).** Attraversa il campo da parte a parte e lascia scie di vento; dove due si incrociano nasce un vortice.

- **Traversata**, l'attacco base: vola da un lato all'altro del domatore e taglia chi trova; poi aspetta lì il prossimo volo. In sella taglia davanti a sé.
- **Scie**: 2, 3 e 4 secondo lo stadio, per 5 secondi. Spingono i nemici nel verso del vento (gli élite no) e i mostri della squadra lì dentro attaccano il 15% più in fretta. Il vortice tira e ferisce per 2 secondi. Nel duello 5 tacche: una quando agisce, una quando due compagni di elementi diversi agiscono di fila; una se ne va a ogni giro.
- **Fly-by-Night** (firma, dallo stadio 1): vola dove dici tu e lascia una scia nera, più larga, per 8 secondi: chi c'è dentro non vede; gli élite rallentano. Nel duello prepara (distratto), 2 tacche.
- **Perfect Storm** (firma, stadio 3): ogni scia ferisce chi ha dentro e ogni incrocio diventa un vortice grande; poi si spengono. Nel duello, preparata, un colpo per scia, e il primo vale doppio se hanno già agito due elementi.
- **Passive:** Vento in poppa (la mossa di un compagno lanciata da una scia arriva un terzo più lontano e spinge; nel duello 10 Focus in meno alla mossa subito dopo la sua), Sparisce nel nero (uscendo, o colpito da un élite, una nuvola che non fa vedere, ogni 20 secondi), In stormo (nascosta: parte con chi si sposta e lascia una scia accanto).
- **Evoluzione:** 40 traversate, o livello 6; poi 40 vortici nati da un incrocio, o livello 12.

**La rana pescatrice (Boccaluce, Doppiesca, Tagliolampo; Fulmine; nel gioco dal 2026-12-30).** Tende un filo elettrico fra sé e i compagni: chi sta in mezzo prende la scossa.

- **Scossa**, l'attacco base: la corrente corre in tutti i fili e prende anche il nemico più vicino a lei.
- **Fili**: 1, 2 e 4 secondo lo stadio, verso gli ultimi che hanno usato una mossa; se non c'è nessuno, verso il domatore. Oltre 10 passi si spezzano. Più la squadra sta larga, più prendono. Nel duello 5 tacche: una per ogni compagno che agisce dopo di lei nel giro, una quando il boss colpisce uno di loro.
- **Hook, Line and Sinker** (firma, dallo stadio 1): per 6 secondi il filo va anche al nemico scelto, che resta carico e guarda solo l'esca; se cade salta al più grosso vicino. Vale anche per gli élite, per metà del tempo. Nel duello prepara (distratto) e ogni compagno che poi lo colpisce fa scattare una scossa piccola, una a testa.
- **Bigger Fish to Fry** (firma, stadio 3): i fili si staccano, frustano verso il bersaglio e gli portano vicino chi trovano; poi il morso, +35% per filo. Se cade ne morde un altro, una volta. Nel duello, preparata, un colpo per filo; l'ultimo è più forte se il boss era carico.
- **Passive:** Presa di corrente (chi è al filo da 5 secondi ha la prossima mossa che lascia carico), Corto circuito (se un élite colpisce chi è al filo la scossa gli torna e parte da tutti i capi), Messa a terra (nascosta: il colpo di un élite si divide fra tutti quelli al filo; nel duello il primo attacco del turno, se va su un mostro solo, fra tutti quelli in piedi).
- **Evoluzione:** 150 nemici presi dal filo, o livello 6; poi 6 élite agganciati, o livello 12.

**Il chitone (Grattino, Raspalingua, Rullospina; Metallo; nel gioco dal 2026-12-30).** Gratta via le difese; chi resta nudo non resiste più a niente.

- **Leccata**, l'attacco base: corta, prende fino a tre nemici in fila.
- **Nudo**: dopo 3 leccate (2 allo stadio 3, 10 per un élite) il nemico perde per sempre le resistenze e prende il 15% in più. **Limatura**: una piastra coperta per ogni nemico messo a nudo (3 per un élite), al massimo 8; ognuna gli toglie il 3% dei colpi. A terra la perde tutta. Nel duello 5 tacche, le scaglie tolte al boss: ogni 2 smette di resistere a un elemento della squadra; non si perdono e non si spendono.
- **Scratch the Surface** (firma, dallo stadio 1): una leccata larga davanti a sé: 2 scaglie a tutti e armatura rotta. Nel duello prepara (logorato), 2 scaglie.
- **Get the Ball Rolling** (firma, stadio 3): rotola, poi rimbalza verso i nudi vicini, una volta più una per piastra coperta; i nudi vanno a terra; spende la limatura. Nel duello, preparata, un colpo in più per scaglia tolta, e restano tolte.
- **Passive:** Carta vetrata (chi lo tocca, o tocca il domatore vicino a lui, perde una scaglia ogni 2 secondi), Il suo posto (uscendo scava una conca che dimezza il danno a chi ci si ferma; rientrando ci torna rotolando), Mano di lima (nascosta: la mossa subito dopo la sua gratta una scaglia a tutti).
- **Evoluzione:** 60 nemici messi a nudo, o livello 6; poi piastre piene 3 volte, o livello 12.

Nel duello il cactus spiazza il boss per il calamaro e per la rana pescatrice, loro due lo distraggono per il chitone, il chitone lo logora per il cactus. Quello che hanno lasciato sul boss (figli, scie, scaglie) resta anche se escono.

Il decimo gruppo è vespa, planaria, fregata e ragno palombaro, anche loro con **un elemento solo** (Metallo, Corruzione, Fuoco, Acqua). Con loro i mostri sono 48.

**La vespa (Ronzago, Stoccalama, Lancialata; Metallo; nel gioco dal 2026-12-30).** Fora un nemico; il colpo di un compagno entra nel foro ed esce dall'altra parte.

- **Stoccata**, l'attacco base: punge il nemico più grosso a portata e non cambia bersaglio finché è in piedi.
- **Foro**: dopo 3 punture (6 per un élite; dallo stadio 3 ne bastano 2 e 4). La prossima mossa di un compagno che lo prende esce dietro, fino a 6 passi, con il 55% della forza e i suoi stati; "dietro" è rispetto a chi l'ha lanciata. Il foro si chiude dopo una mossa, quello di un élite dopo 3. Nel duello 5 tacche, la profondità: una a ogni azione; con almeno 3, la mossa di un compagno che ferisce toglie una tacca di Squilibrio in più e il foro cala di 2.
- **Lead by the Nose** (firma, dallo stadio 1): il nemico scelto resta forato e per 6 secondi cammina dove si è puntato, senza attaccare; un élite sta fermo 2 secondi. Nel duello prepara (distratto), 2 di profondità, e il primo attacco del turno dopo va sul mostro con più vita.
- **Straight to the Point** (firma, stadio 3): attraversa il campo e fora tutti; chi era già forato prende il doppio e va a terra; se fra questi c'è un élite rifà la strada, una volta. Nel duello, preparata, un colpo più uno ogni 2 di profondità; il foro resta.
- **Passive:** Sottopelle (gli stati di chi è forato non finiscono; nel duello con 3 di profondità durano un giro in più), Ago lasciato (uscendo, il foro che stava facendo non si chiude finché non rientra), A catena (nascosta: chi è colpito da una mossa uscita da un foro resta forato, al massimo 6).
- **Evoluzione:** 40 nemici forati, o livello 6; poi 80 nemici presi da una mossa uscita da un foro, o livello 12.

**La planaria (Lobina, Duepareri, Occhidra; Corruzione; nel gioco dal 2026-12-30).** Si divide in pezzi che combattono; ma la vita è una sola, e se la dividono.

- **Testata molle**, l'attacco base: da vicino, sul nemico più vicino.
- **Pezzi**: al massimo 1, 2 e 3 secondo lo stadio; se ne stacca uno quando un élite la ferisce o quando paga vita, non più di uno ogni 5 secondi. Attaccano a metà forza per 12 secondi, poi le tornano addosso con la vita che hanno. Se un élite ne abbatte uno, quella vita è persa finché qualcuno non la cura. Se cade lei, un pezzo prende il suo posto. Nel duello 5 tacche: una quando il boss la colpisce, una quando paga vita; se sta per cadere e ne ha almeno 3, le perde tutte e resta in piedi con un quarto della vita.
- **Joined at the Hip** (firma, dallo stadio 1): lega tre nemici per 8 secondi: metà del danno di uno va agli altri due, e gli stati passano a tutti. Costa vita. Nel duello prepara (logorato), e fino a fine turno un terzo di quello che il boss toglie ai mostri gli torna indietro.
- **Off with Her Head** (firma, stadio 3): paga un terzo della vita che ha e lancia tre teste, più forti quanta più vita ha pagato; da ognuna nasce un pezzo, oltre il massimo. Nel duello, preparata, tre colpi, e ha di nuovo tutte le tacche.
- **Passive:** Si ricordano tutto (scudi e potenziamenti dati a lei valgono anche per i pezzi), Quale sono io? (gli élite mirano prima i pezzi; nel duello il primo attacco del turno su di lei costa una tacca invece della vita), Innesto (nascosta: un compagno a terra si rialza con la vita di un pezzo, una volta al minuto; nel duello una volta sola, a fine turno, e lei perde altrettanto).
- **Evoluzione:** 12 pezzi staccati, o livello 6; poi 60 nemici caduti mentre erano legati, o livello 12.

**La fregata (Gonfiobecco, Corsarala, Goladifuoco; Fuoco; nel gioco dal 2026-12-30).** Ruba gli stati a chi cade, li tiene in gola e poi li sputa tutti insieme.

- **Picchiata**, l'attacco base: scende sul nemico che ha addosso più stati.
- **Sacca**: 2, 3 e 4 stati diversi secondo lo stadio, presi da chi cade entro 8 passi; piena, non prende più niente. Il fuoco è suo e non occupa posto. Nel duello 5 tacche: a ogni azione una per ogni stato del boss, al massimo 2, e una quando uno stato del boss finisce.
- **Daylight Robbery** (firma, dallo stadio 1): vola lungo la linea, copia gli stati di chi tocca, porta al domatore gli oggetti che trova e fa andare a vuoto il colpo di un élite che sta caricando, una volta ogni 20 secondi. Nel duello prepara (distratto), e il primo attacco del turno dopo fa la metà.
- **Cough It Up** (firma, stadio 3): un soffio che brucia e mette addosso tutti gli stati che aveva in gola, più forte per ognuno; la sacca si svuota. Nel duello, preparata, un colpo per tacca, e il boss riprende l'ultimo stato perso.
- **Passive:** Dorme in volo (ruba anche dalla riserva; nel duello una tacca per ogni giro in riserva), Trabocca (a sacca piena lo stato più vecchio cade come una brace sul nemico più grosso lì sotto), Passamano (nascosta: nella raffica prende anche lo stato della mossa prima della sua).
- **Evoluzione:** 40 stati rubati, o livello 6; poi 6 soffi che lasciano almeno 3 stati a 5 nemici, o livello 12.

**Il ragno palombaro (Tuffolino, Pescafondo, Velabisso; Acqua; nel gioco dal 2026-12-30).** Pesca i nemici uno a uno e li mette da parte in una campana d'acqua.

- **Retino**, l'attacco base: un filo sul nemico più vicino al domatore, che finisce nella campana.
- **Campana**: tiene 6, 10 e 16 nemici secondo lo stadio, fermi e col segno d'Acqua, per 15 secondi dal primo che entra; poi si strappa ed escono rallentati. Gli élite non ci stanno: chi la tocca rallenta. La pianta lui dove ci sono più nemici. Nel duello 5 tacche, quanto è chiusa: una a ogni sua azione, una quando un compagno lascia il segno d'Acqua; a 5 il boss perde un attacco (mai due turni di fila) e la campana si rompe.
- **In over Your Head** (firma, dallo stadio 1): sposta la campana dove si vuole con chi ha dentro e chiude anche chi sta lì; il tempo ricomincia. Nel duello prepara (spiazzato), 2 tacche.
- **Take the Plunge** (firma, stadio 3): si tuffa nella campana: più ne ha dentro, più è forte; poi si rompe e un'onda spinge via chi è attorno. Nel duello, preparata, un colpo più uno ogni 2 tacche.
- **Passive:** Aria buona (domatore e mostri ci possono stare dentro: il primo colpo di un élite lo prende lei), Buon conduttore (uno stato messo su uno dentro passa a tutti), Casa sua (nascosta: uscendo la campana resta, e il tempo è fermo finché non rientra).
- **Evoluzione:** 60 nemici nella campana, o livello 6; poi 10 campane riempite, o livello 12.

Nel duello il ragno spiazza il boss per la vespa, la vespa e la fregata lo distraggono per la planaria e per il ragno, la planaria lo logora per la fregata.

L'undicesimo gruppo è megattera, granchio scultore, ratto canguro e serpente delle correnti, anche loro con **un elemento solo** (Acqua, Terra, Terra, Aria). Con loro i mostri sono 52.

**La megattera (Ricciolona, Ondanza, Maremadre; Acqua; nel gioco dal 2027-01-01).** Porta la marea: quando sale allontana i nemici, quando scende li ammucchia.

- **Pinnata**, l'attacco base: larga, davanti a sé. Se la marea sale spinge, se scende tira.
- **Marea**: 8 secondi salendo, 8 scendendo, da sola, entro 6, 8 e 10 passi da lei secondo lo stadio. Salendo spinge piano e lascia il segno d'Acqua; scendendo tira verso di lei. Gli élite si bagnano ma non si spostano. Nel duello non ha tacche ma due stati, uno per giro: con l'alta il primo attacco del boss fa un quarto in meno, con la bassa la prima mossa pesante che lo colpisce toglie una tacca di Squilibrio in più.
- **Turn the Tide** (firma, dallo stadio 1): gira subito la marea con un'onda forte: se scendeva spinge via tutti, se saliva li ammucchia; gli élite rallentano. Nel duello prepara (spiazzato) e gira la marea.
- **Swallow Whole** (firma, stadio 3): un anello di bolle raccoglie chi c'è dentro, poi lei morde da sotto, più forte quanti più ne ha presi. Con la marea che scende l'anello è 1,7 volte più largo, con quella che sale cura il 6%. Nel duello due colpi; con la bassa tre, con l'alta cura tutti del 10%.
- **Passive:** Relitti (la marea sposta anche le cose lasciate a terra dalla squadra), Spiaggiati (finito di scendere, chi le è accanto va a terra), La canzone nuova (nascosta: uscendo, la marea continua attorno a chi è entrato).
- **Evoluzione:** la marea gira 25 volte con almeno 5 nemici, o livello 6; poi 250 nemici ammucchiati, o livello 12.

**Il granchio scultore (Sassotto, Carapietra, Falcimonte; Terra; nel gioco dal 2027-01-01).** Costruisce un castello di sabbia dove ci si ferma. Se ci si allontana, crolla.

- **Pallina**, l'attacco base: di sabbia, sul nemico più vicino al castello, o al domatore se non c'è.
- **Castello**: 1, 2 e 3 piani secondo lo stadio, uno ogni 6 secondi. È un muro: i nemici ci girano attorno. Ogni piano tira una pallina ogni 2 secondi; ogni 12 nemici che ci sbattono ne cade uno, e il colpo di un élite ne butta giù uno subito. Oltre 8 passi si sbriciola. Nel duello 5 tacche, i piani: uno a ogni azione, uno se in quel giro è rimasto fermo; ogni attacco sul domatore fa un quinto in meno e butta giù un piano.
- **A Line in the Sand** (firma, dallo stadio 1): una riga a terra per 8 secondi: chi la passa resta sbilanciato, chi ci viene spinto oltre va a terra; un élite rallenta. Nel duello prepara (logorato), e al primo attacco del turno dopo il boss si ferisce e perde una tacca di Squilibrio.
- **Castles in the Air** (firma, stadio 3): lancia il castello: più piani ha, più è largo e forte; resta in piedi il primo piano. Nel duello, preparata, un colpo per piano.
- **Passive:** Buon materiale (una mossa d'Acqua vicino: ogni piano regge il doppio; una di Fuoco: diventa vetro, e chi ci sbatte si ferisce), Materiale di recupero (un piano ogni 8 nemici caduti lì vicino), Il ritratto (nascosta: in cima al castello finito la statua dell'élite, che si ferma 3 secondi a guardarsi; nel duello con 5 piani il boss perde un attacco, una volta).
- **Evoluzione:** 15 piani, o livello 6; poi 10 castelli finiti, o livello 12.

**Il ratto canguro (Scattino, Mollacoscia, Saltaduna; Terra; nel gioco dal 2027-01-01).** Salta di testa in testa: finché ne trova una vicina non tocca terra, e picchia sempre più forte.

- **Testa per testa**, l'attacco base: il salto sulla testa più vicina.
- **Rimbalzi**: al massimo 6, 9 e 12 di fila secondo lo stadio, su teste entro 4 passi; ognuno fa il 10% in più. Atterrando, una sventagliata di sabbia larga quanto la fila è stata lunga; poi 2 secondi di fiato. Sugli élite può tornare, mai due volte di seguito. Nel duello 5 tacche: una a ogni azione, una se agisce subito dopo un compagno; se il boss lo ferisce le perde tutte.
- **Bite the Dust** (firma, dallo stadio 1): sabbia negli occhi: chi la prende non vede e non attacca per 3 secondi; un élite per 1, una volta ogni 15. In aria la fila continua, con 3 teste in più. Nel duello prepara (distratto), e il primo attacco del turno dopo fa il 20% in meno.
- **By Leaps and Bounds** (firma, stadio 3): un salto altissimo dove si vuole, fino a tre volte più forte a fila piena; i rimbalzi non si perdono. Nel duello, preparata, un colpo solo, +25% per tacca.
- **Passive:** Tamburo (quando un élite prepara un attacco i mostri nell'area saltano fuori, ogni 10 secondi), Anche sulle vostre (rimbalza anche sui compagni, che attaccano più in fretta per 4 secondi), Mai dove pensi (nascosta: in aria il colpo di un élite lo manca).
- **Evoluzione:** 150 teste, o livello 6; poi 12 file piene, o livello 12.

**Il serpente delle correnti (Perlino, Mantobra, Ciclodrago; Aria; nel gioco dal 2027-01-01).** La sua perla vola a chi usa una mossa, e la mossa dopo di quel mostro solleva in aria chi colpisce.

- **Spira**, l'attacco base: un giro stretto attorno al domatore.
- **Perla**: ogni passaggio a un mostro diverso la carica di uno, al massimo 3, 4 e 5 secondo lo stadio; più è carica, più nemici solleva (3 per carica, per un secondo). Gli élite restano un attimo fermi. Se un élite colpisce chi ce l'ha cade a terra e perde metà della carica: la raccoglie il domatore. Nel duello 5 tacche: una ogni volta che agisce un mostro diverso da quello prima; una in meno se il boss colpisce l'ultimo che ha agito.
- **Pearls Before Swine** (firma, dallo stadio 1): la perla tiene sospesi fino a 10 nemici per 3 secondi e si carica di uno ogni 5. Nel duello prepara (distratto), una tacca per ogni mostro che ha già agito.
- **Come Full Circle** (firma, stadio 3): la perla fa il giro di tutti i mostri, uno più uno per carica, ferendo chi trova; alla fine chi sta dentro la figura che disegnano viene sollevato e sbattuto giù. Nel duello, preparata, un colpo per carica.
- **Passive:** Sa di te (la mossa di chi ha la perla lascia anche il segno di chi l'aveva prima), Al volo (se chi ce l'ha esce o cade, va a chi entra, con tutta la carica), Pioggia (nascosta: a carica piena piove per 6 secondi, segno d'Acqua a tutti; poi riparte da zero).
- **Evoluzione:** 60 passaggi, o livello 6; poi 15 volte a carica piena, o livello 12.

Nel duello la megattera spiazza il boss per il granchio e per il serpente, il ratto e il serpente lo distraggono per la megattera, il granchio lo logora per il ratto.

Il dodicesimo gruppo, l'ultimo, è geco elettrostatico e stella canestro, con **un elemento solo** (Fulmine e Corruzione). Con loro i mostri sono 54: tutti quelli disegnati.

**Il geco elettrostatico (Manina, Palmotuono, Crestavolt; Fulmine; nel gioco dal 2027-01-01).** Una mano è più, l'altra è meno, e le usa una volta ciascuna. Chi ha il segno opposto si attira e si scontra.

- **Schiaffo**, l'attacco base: una manata al nemico più vicino, svelta, una mano per volta.
- **Più e meno**: chi prende uno schiaffo resta segnato per 8 secondi, al massimo 30 nemici alla volta. Due opposti entro 5 passi volano l'uno sull'altro e lo scontro ferisce loro e chi è accanto; due uguali vicini si respingono. Un élite non si sposta: sono gli altri che gli volano addosso. Nel duello 5 tacche, la carica: una a ogni azione, una quando un compagno colpisce il boss carico.
- **High Five** (firma, dallo stadio 1): batte il cinque a un compagno: la sua prossima mossa, entro 12 secondi, segna chi colpisce, metà più e metà meno, e si scontrano a due a due. Nel duello prepara (distratto), e il prossimo compagno che colpisce il boss lo lascia carico; in difesa un terzo di danno in meno, e il boss resta carico.
- **Opposites Attract** (firma, stadio 3): ogni nemico segnato, ovunque, vola sul più vicino di segno opposto, e lo scontro è più forte; chi resta solo è respinto. Con un élite segnato, tutti gli opposti vanno su di lui. Nel duello, preparata, un colpo per tacca.
- **Passive:** Appiccicoso (chi si scontra resta attaccato 3 secondi, e uno prende metà del danno dell'altro), Lascia la coda (il colpo di un élite che lo butterebbe a terra si prende la coda, e i nemici la inseguono; ogni 90 secondi, una volta per duello), Stesso segno (nascosta: il domatore ha il segno della sua ultima mano, e i nemici col suo stesso segno non riescono ad avvicinarsi).
- **Evoluzione:** 50 coppie, o livello 6; poi 10 volte 5 coppie insieme, o livello 12.

**La stella canestro (Sorrisella, Trericcioli, Boccanestro; Corruzione; nel gioco dal 2027-01-01).** Le sue bocche mangiano ognuna per conto suo e lasciano regali. Se non trovano nessuno, mordono la squadra.

- **Abbraccio**, l'attacco base: un braccio verso il nemico più vicino al bordo; danno basso ma continuo.
- **Bocche**: 1, 2 e 3 secondo lo stadio. Chi è preso sta fermo, corrotto, finché cade o per 6 secondi. Se cade nella presa, la prima bocca cura chi ha meno vita (4%), la seconda ridà 4 Focus, la terza toglie un secondo alla ricarica di un compagno. Dopo 8 secondi a digiuno una bocca morde il mostro più vicino, anche lei stessa: il 3% della vita, mai fino a terra. Gli élite li morde soltanto, e ogni 5 morsi dà il regalo. Nel duello 5 tacche, i bocconi: uno a ogni azione, uno quando il boss ferisce un mostro; a fine giro ne spende uno e lascia vita, poi Focus, poi uno scudo; senza bocconi morde un compagno (4%).
- **With Open Arms** (firma, dallo stadio 1): per 5 secondi una rete larga: chi ci entra resta preso, fino a 8; quando si chiude, un morso da ogni bocca. Nel duello prepara (logorato), boss corrotto e un boccone in più; in difesa quasi metà del danno in meno.
- **Bite Off More Than You Can Chew** (firma, stadio 3): tutte le bocche su un nemico solo, ogni morso più forte del 50%. Se cade, tutti i regali doppi; se no per 6 secondi restano piene e la fame corre. Nel duello tre morsi, +20% per boccone.
- **Passive:** Buongustaia (regalo doppio se chi cade nella presa aveva uno stato), Solo un morsetto (il compagno morso fa più danno per 6 secondi), La quarta bocca (nascosta: un élite che le arriva addosso prende un morso enorme e chi è attorno scappa, una volta al minuto; nel duello morde prima dell'attacco speciale, che è più debole).
- **Evoluzione:** 50 nemici mangiati, o livello 6; poi 80 regali, o livello 12.

Nel duello si aprono a vicenda: il geco distrae il boss per la stella, la stella lo logora per il geco.

**Chi ha le ali arriva alle sporgenze della brughiera** anche se di solito cammina (la sfinge dallo stadio 2).

### Il roster di prima (tolto dal gioco il 2026-12-03)

Sei mostri, uno per ogni coppia dei 4 tipi originali. Ognuno ha due tecniche manuali, una per tipo, con cooldown tra 6 e 12 s: azioni frequenti, non ultimate. Il primo tipo indicato è quello dell'attacco base. I nomi sono segnaposto presi dal folklore, scelti per non coincidere con quelli di Aethermancer.

*Il roster qui sotto era un segnaposto: è stato tolto dal gioco col passo 20 della fase 2 (2026-12-03) e resta qui come storia (i suoi nomi compaiono ancora come esempi nelle Zone e nel Sistema Focus). Il roster è quello scritto sopra: le 8 linee a un elemento. Le 8 linee a due elementi del secondo giro (`LINEE_EVOLUTIVE.md`, sezioni 9-16) arriveranno più avanti (deciso da Davide il 2026-12-03).*

| Mostro | Tipi | Ruolo | Attacco base (auto) | Tecniche (manuali) | Tratto firma |
| --- | --- | --- | --- | --- | --- |
| Salamandra | Fuoco / Terra | Danno ad area | Sputo di brace a cono corto, ogni 1,2 s | **Colata** (Fuoco): linea di fuoco che lascia terreno ardente per 4 s · **Eruzione** (Terra): esplosione dal suolo, danno ×2 sui nemici a terra | I knockdown che infligge ricaricano il doppio del Focus |
| Kitsune | Fuoco / Natura | Danno singolo | Fuoco fatuo che insegue il nemico con più HP | **Scatto di volpe** (Fuoco): trapassa una linea di nemici · **Inganno** (Natura): un'illusione attira i nemici per 3 s | La prima tecnica di ogni raffica in coda fa +30% di danno |
| Ondina | Acqua / Fuoco | Supporto | Bolla che rimbalza 2 volte | **Marea** (Acqua): onda ad arco che respinge i nemici · **Fonte termale** (Fuoco): cura il domatore del 15% degli HP e scotta i nemici attorno a lui | Ogni tecnica messa in coda dopo la sua ricarica 3 Focus |
| Driade | Natura / Acqua | Controllo | Radice sotto il nemico più vicino, rallenta del 30% | **Rovi** (Natura): area fissa che danneggia per 5 s · **Nebbia** (Acqua): cono che stordisce per 1,5 s e bagna | I nemici rallentati prendono +15% di danno dalle tecniche |
| Kappa | Acqua / Terra | Carica | Getto d'acqua in linea retta | **Gorgo** (Acqua): risucchia i nemici al centro per 2 s · **Inchino** (Terra): la tecnica successiva della squadra vale doppio per la carica dell'All-Out | L'All-Out si carica il 20% più in fretta |
| Golem | Terra / Natura | Difesa | Colpo a terra ad area attorno a sé, lento | **Frana** (Terra): pioggia di massi su un'area scelta · **Corteccia** (Natura): scudo al domatore per 3 s | Quando il domatore prende danno, contrattacca con un'onda d'urto (una volta ogni 8 s) |

**Le quattro squadre monotipo:**

| Tipo | Squadra | Zone coperte |
| --- | --- | --- |
| Fuoco | Salamandra, Kitsune, Ondina | Tutte e tre |
| Acqua | Ondina, Driade, Kappa | Tutte e tre |
| Natura | Kitsune, Driade, Golem | Nessuno in Campo |
| Terra | Salamandra, Kappa, Golem | Nessuno al Perimetro |

Anche il monotipo ha i suoi compromessi, ed è giusto così. Gli abbinamenti tra squadre miste restano voluti: Kappa raccoglie i nemici con Gorgo, poi Eruzione o Frana colpiscono l'area; Driade rallenta e Kitsune infila.

## Zone di combattimento

Ogni specie combatte in una zona fissa e al suo interno si muove da sola. Le zone seguono il domatore, perché la camera lo segue. Due mostri per zona, così con 3 slot scegliere la squadra significa anche scegliere quali zone coprire.

*Gli esempi di questa sezione (Kitsune, Golem e gli altri) sono del roster di prima. Le zone e i movimenti delle 8 linee nel gioco sono nelle schede di `MOSTRI.md`: Attorno la medusa e il lemure, Campo il furetto, la lumaca, la tartaruga e il tasso, Perimetro la talpa e il colibrì.*

**Le tre zone** — ogni mostro combatte nella sua zona, che segue il domatore. Dall'esterno verso l'interno:

- **Perimetro** (Kitsune, Driade): la fascia più esterna, dal lato da cui arriva l'orda.
- **Campo** (Salamandra, Kappa): tra il bordo e il domatore.
- **Attorno** (Golem, Ondina): un cerchio a ridosso del domatore.

- **Attorno:** un cerchio di 3 unità Godot attorno al domatore.
- **Campo:** l'anello tra Attorno e Perimetro, fino a 7,5 unità.
- **Perimetro:** un anello largo 3 unità; i mostri ne percorrono il centro, a 9 unità dal domatore.

*Le zone sono rotonde dal 2026-12-22 (approvato da Davide con la telecamera libera, passo C2 di `PIANO_RILIEVO.md`); prima avevano la forma dello schermo che guarda a nord. Così sono uguali da qualunque parte si guardi: circa quattro quinti del giro del Perimetro restano a schermo, il resto è alle spalle della telecamera. Numeri in `data/config/zones_round.tres`.*

| Mostro | Zona | Comportamento nella zona |
| --- | --- | --- |
| Golem | Attorno | Resta attaccato al domatore e si mette tra lui e il nemico più vicino |
| Ondina | Attorno | Orbita attorno al domatore |
| Salamandra | Campo | Attraversa il campo a zig-zag e la sua scia di Colata taglia l'orda |
| Kappa | Campo | Si lancia verso il gruppo più denso o verso l'élite |
| Kitsune | Perimetro | Scorre lungo il bordo verso il lato con più nemici |
| Driade | Perimetro | Si radica dove l'orda entra in campo e si ripianta ogni 10 s |

**Regole:**

- Le tecniche partono dalla posizione attuale del mostro e mirano verso il cursore.
- In Focus si può riposizionare un mostro per 15 Focus: si sposta il suo punto di ancoraggio, sempre dentro la sua zona.
- Con l'All-Out Attack tutta la squadra si raccoglie al centro per un istante, poi ognuno torna nella sua zona.
- I mostri di Campo e Perimetro attraversano i nemici senza collidere, così non restano bloccati nell'orda.

**Composizioni:** con tutte e 3 le zone coperte la squadra è bilanciata. Senza nessuno Attorno il domatore è scoperto ma l'orda viene ripulita lontano. Con tutti Attorno si ha una fortezza, ma l'orda si accumula. Nessuna è sbagliata: è una scelta.

**Leggibilità:** contorno colorato sugli alleati, indicatori al bordo per chi esce dallo schermo e, in Focus, linee sottili che collegano ogni mostro al domatore.

**Da verificare nel playtest:** il giocatore sa sempre dove sono i suoi mostri? I mostri di Perimetro sono utili o troppo lontani dall'azione? Un domatore senza nessuno Attorno sopravvive?

## Sistema Focus

Il tasto Focus (Spazio) apre e richiude il Focus: non va tenuto premuto. Finché è aperto il tempo scende al 10% (deciso da Davide il 2026-12-03, prima era il 15%), ma non si ferma mai. Aprire e chiudere è gratis: il Focus è una barra da 100 che si spende confermando le tecniche e si guadagna giocando bene.

**Consumo e ricarica (valori di partenza):**

| Evento | Focus |
| --- | --- |
| Ogni tecnica confermata in Focus | −25 (barra piena = 4 tecniche) |
| Ricarica passiva | +1 al secondo di gioco |
| Knockdown di un nemico comune | +5 |
| Knockdown di un élite | +25 |
| Carica dell'All-Out che arriva a 100 | +15 |
| All-Out Attack | +30 |

**Cosa si fa in Focus:**

Il modello è la mira di Persona 5 Strikers dentro il rallentamento di The Bureau.

1. Premi Focus (Spazio): il tempo scende al 10% (provato prima il 15%; il 10% è quello di The Bureau, scelto da Davide il 2026-12-03) e compare una ruota con le 6 tecniche dei 3 mostri. *Con il roster nuovo (2026-12-02) la ruota diventa a due livelli: si apre sui 3 mostri e, scelto un mostro, mostra le sue tecniche (fino a 4). Il mostro si sceglie cliccandolo nella ruota, coi tasti 1, 2 e 3, o passando al mostro accanto con A e D (a Focus aperto il domatore sta fermo).* Ripremendo Spazio senza aver scelto niente si esce senza spendere Focus. *Dal 2026-12-03 (Davide: la ruota era troppo ingombrante) al posto della ruota c'è una lista in stile Octopath, vedi "Il menu del Focus" qui sotto.*
2. Scegli una tecnica con il clic sinistro: compaiono la **gittata**, un cerchio tratteggiato centrato sul mostro da cui parte la tecnica, e l'**area**, piena, che segue il cursore. Se il cursore va oltre la gittata, l'area si ferma sul bordo in quella direzione. Coni e linee partono dal mostro e si orientano verso il cursore.
3. Conferma con il clic sinistro: la tecnica va in coda (massimo 3; 4 con la gemma Quarta corda, vedi "I colpi legati"), costa 25 Focus e **il mostro resta fermo dov'è finché non la lancia**. **Sequenze** (deciso da Davide il 2026-12-05; prima era una per mostro): lo stesso mostro può mettere in coda più tecniche, purché diverse; ognuna in più costa 10 Focus in più per ogni sua tecnica già in coda (25, poi 35, poi 45: segnaposto, `focus_cost_repeat` in `time.tres`); resta fermo finché non ha lanciato l'ultima. La lista mostra il costo di una tecnica in più ("pronta · 35"), così la gittata vista in Focus resta vera. La ruota si riapre per sceglierne un'altra. Il clic destro a tecnica scelta torna alla ruota; a ruota aperta toglie dalla coda l'ultima tecnica e restituisce il suo Focus.
4. Qui si può anche riposizionare un mostro dentro la sua zona, per 15 Focus.
5. All'uscita (di nuovo Spazio) le tecniche partono in sequenza, a 0,35 s di gioco l'una dall'altra (prima 0,25 s, poi 0,7 s con la raffica un colpo alla volta; 0,35 s deciso da Davide il 2026-12-04 perché la presentazione prendeva troppo tempo), nell'ordine della coda. Con il ralenti sul colpo, circa 0,6 s veri tra un colpo e l'altro.

*L'aspetto di lista, coda, mira, presentazione e raffica dal 2026-12-28 è lo smalto (sezione "Interfaccia: lo smalto"). Qui sotto valgono ancora regole, comandi, tempi e camera; riquadri, ornamenti e posti sullo schermo raccontano com'era prima.*

**Presentazione alla Persona** (deciso da Davide il 2026-12-03, perché il Focus era noioso da guardare). Lo stesso giorno Davide ha chiesto di tenere l'animo di Persona (il ritmo) ma con la veste di Octopath Traveler, più adatta a un gioco 2D/3D: luci, sfocatura, scintillii, ornamenti dorati.

- **Camera:** aprendo il Focus la camera si avvicina e si abbassa sul mostro scelto nella ruota (da 45° a 38°, da 18,5 a 11 unità), con il mostro a sinistra e la ruota sul lato destro dello schermo. Cambiando mostro la camera scivola sull'altro. Mentre si mira, la camera si allontana quanto basta per far vedere tutta la gittata. I passaggi vanno a tempo reale.
- **Il menu del Focus (2026-12-03):** al posto della ruota (600 pixel), una lista stretta (470 pixel), ferma a destra del punto in cui la camera mette il mostro. In alto le schede dei 3 mostri (numero, nome, stato, un rombo d'oro col numero d'ordine se hanno una tecnica in coda); sotto una riga per tecnica (tasto, rombo dell'elemento, nome, stato: pronta, secondi di ricarica, in coda, serve 25 Focus); in fondo elemento, costo e dati della tecnica evidenziata. Sotto la lista, la **striscia della coda**: tre caselle numerate con ritratto del mostro, tecnica e mostro, visibile anche mentre si mira. Comandi: il Focus si apre già sulle tecniche del primo mostro libero; A/D, 1-3 o il clic su una scheda cambiano mostro; W/S o la rotella scorrono le tecniche; Q, E, R, F scelgono subito la prima, seconda, terza e quarta tecnica; Invio o il clic sulla riga scelgono quella evidenziata; il clic destro dalla mira torna alla lista e sulla lista toglie l'ultima dalla coda. A Focus aperto R non fa ripartire la run. Confermata una tecnica, la lista passa da sola al prossimo mostro libero.
- **Il mostro in risalto (2026-12-03):** il mostro scelto ha un contorno luminoso del colore del suo elemento, che respira piano, e attorno a lui salgono le particelle del suo elemento: braci (Fuoco), bolle (Acqua), sassolini (Terra), foglie (Natura), refoli (Aria), scintille (Fulmine), lampi metallici (Metallo), fumi (Corruzione). Numeri in `data/config/focus_glow.tres` e `data/config/sparkles.tres`.
- **Pathos (2026-12-04, Davide: "la scena è debole, nei JRPG questi momenti sono molto più enfatizzati"):**
  - *Bande nere* cinematografiche dall'apertura del Focus fino al ritorno della camera classica; ALL-OUT, comandi e barra del Focus restano leggibili sopra le bande. Le caselle dei mostri in basso scivolano via (le stesse informazioni sono nella lista).
  - *Entrata nel Focus:* lampo, onda di luce che parte dal domatore, linee di velocità verso il centro, colori che virano freddi.
  - *Chiusura, tutti insieme (scelto da Davide il 2026-12-04 guardando tre video):* un solo cut-in di 1 s, con lo schermo diviso in fasce oblique, una per tecnica in coda, che entrano in un lampo una dopo l'altra alternando dall'alto e dal basso; in ognuna il mostro tra raggi del suo elemento, il nome della tecnica e chi la lancia; sopra, "ASSALTO ×N". *Prima:* annuncio "ASSALTO ×N" (0,7 s) e un cut-in di 0,9 s per tecnica, uno alla volta: Davide l'ha trovato troppo lungo. Restano nel codice, da scegliere con `style` in `focus_cut_in.tres`: uno alla volta, ritratti a lato durante la raffica senza pausa, gruppo corto più ritratti a lato.
  - *Colpi della raffica:* fotogramma d'impatto a due toni (nero e colore dell'elemento), scatto in avanti e scossa della camera (più forte coi nemici mandati a terra), scritte "DEBOLE!", "A TERRA ×N", "REAZIONE: …", "N colpiti".
  - *Colpo finale:* ralenti più lungo (0,8 s), zoom più stretto, lampo bianco, poi la camera torna con calma.
  - *Suoni:* entrata e uscita dal Focus, menu, conferma in coda, annuncio, cut-in, colpi, nemici a terra, reazioni, finale. Tutti fatti dal codice (`tools/sfx_bake.py`) e suonati dal sistema Suoni (`scripts/systems/sounds.gd`); quale suono per ogni momento in `data/config/sounds.tres`. *Deciso da Davide il 2026-12-04: restano solo i suoni del forno, tolti i CC0 scaricati e il secondo sistema audio.*
  - Numeri in `data/config/focus_cinema.tres`, `focus_cut_in.tres`, `camera.tres`, `time.tres`, `hd2d.tres`, `sounds.tres`.
- **Veste Elettrico (scelta da Davide il 2026-12-19, dopo tre giri di proposte in video: Sigillo, Costellazione, la loro fusione e tre versioni "urban"):** al posto degli ornamenti dorati alla Octopath, riquadri inclinati del colore dell'elemento (acceso) con la luce attorno ai bordi, foglietti bianchi per le descrizioni, scritte in corsivo veloce, stelle a quattro punte. L'idea è la **costellazione**: le tecniche sono stelle in orbita attorno al mostro scelto, ogni tecnica messa in coda lascia una stella numerata sul punto mirato, unita alla precedente da una linea, e nella raffica una cometa corre da una stella all'altra. La scena attorno si scurisce come prima (Davide: "non scuro" vale solo per i riquadri). Sue scelte: si tengono tutte le informazioni della lista e della mira; nella mira **solo il cerchio Elettrico**, senza il disegno vero della mossa a terra; all'entrata la banda con FOCUS insieme all'onda; lo stile andrà anche nel resto dell'interfaccia (passi U, dopo che avrà provato il Focus). Al posto del cut-in a fasce oblique, la presentazione con il titolo COSTELLAZIONE e una scheda per tecnica che entra di lato. Piano a passi in `DIARIO.md`, "Piano: la veste Elettrico".
- **Atmosfera HD-2D (sempre):** un filtro sullo schermo dà sfocatura a modellino in alto e in basso, bagliore sulle cose luminose, colori caldi e angoli scuri. In Focus si fa più forte: la scena si scurisce e perde colore attorno al mostro scelto, che resta in una pozza di luce calda con un pulviscolo luminoso che sale. Si spegne da `data/config/hd2d.tres`.
- **Anteprima:** area nel colore dell'elemento con bordo che respira e un alone morbido; per i cerchi, una linea tratteggiata dal mostro all'area; dentro l'area si ripete l'effetto vero della tecnica, mezzo trasparente; i nemici dentro lampeggiano, con una stella dorata sopra quelli che andrebbero a terra e un segno grigio sopra quelli che resistono; accanto al mostro un riquadro ornato (pannello blu notte, fili dorati, rombi) con nome, mostro, elemento, danno, ricarica e il conteggio. Anche la ruota ha la stessa veste.
- **Chiusura:** se in coda c'è qualcosa, il gioco si ferma e passano i cut-in, uno per tecnica in coda: si apre una fascia blu notte con fili dorati, il mostro in grande con un alone del suo elemento e raggi di luce dietro, scintille, il nome della tecnica tra due fili dorati (circa 0,5 s l'uno). Spazio o clic li saltano.
- **Raffica, un colpo alla volta (2026-12-04):** poi il tempo torna normale e le tecniche partono in catena, uno alla volta. La camera segue un colpo alla volta, come nella catena di Persona, con la regia "zoom e segui" (scelta da Davide il 2026-12-04 tra due video, perché il mostro e la sua mossa fossero protagonisti): prima di ogni colpo una **carica** di 0,45 s a gioco fermo, in primo piano basso sul mostro che sta per lanciare (30°, 7 unità, che si avvicinano ancora del 15%), acceso del suo contorno; poi la camera corre dal mostro lungo la mossa fino all'area e si allarga sul colpo. **Arriva prima che il colpo cada** (Davide, 2026-12-23: a volte restava sul mostro anche se la mossa era lontana): parte a gioco ancora fermo, e per un colpo lontano la carica dura fino a 0,3 s in più; per le mosse vicine niente. Se la mossa colpisce in ritardo (salti, scavi, scoppi a tempo) ralenti, scossa, lampo e scritte arrivano quando si abbatte, non al lancio. L'altra regia provata, "primo piano poi stacco" (tagli netti), resta nel codice (`burst_style` in `camera.tres`). **La camera gira** (deciso da Davide il 2026-12-04, solo nel Focus e nella raffica): nel Focus, scegliendo un mostro, la camera gira di qualche grado verso il lato in cui sta rispetto al domatore e resta così mentre si mira; nella raffica, durante la carica gira attorno al mostro (a un colpo da un lato, al colpo dopo dall'altro) e nel viaggio verso l'area torna in parte verso il centro. Gli sprite girano con lei (un disegno solo per mostro: lo si vede sempre dallo stesso lato), le ombre restano fisse nel mondo come sotto un sole vero, i tasti di movimento restano legati al mondo. Quanto gira: 20 gradi, sia nel Focus sia nella raffica (scelto da Davide il 2026-12-04 tra due video, 20 e 45 gradi; `focus_turn_degrees`, `burst_turn_degrees` in `camera.tres`). L'inquadratura sta tra le bande nere e, per le tecniche senza mira che non colpiscono (scudo, cura), è attorno al domatore e a chi le lancia; per le catene va dal mostro al primo nemico colpito. A ogni colpo il gioco va al ralenti (0,5 s al 30%: deciso da Davide il 2026-12-04, prima era un colpo fermo di 0,12 s al 5%) così si vede la tecnica; il resto della scena si scurisce attorno al mostro che lancia e alla sua area (deciso da Davide lo stesso giorno); chi lancia si accende del suo contorno e un lampo di luce segna dove colpisce. Dopo l'ultimo colpo la camera torna alla vista classica, con lo stesso passaggio di prima. Finché la raffica non è finita il Focus non si riapre. **Nessuna schermata si apre in mezzo** (Davide, 2026-12-23): carte del level-up, evoluzione e fine della partita (boss compreso) aspettano che Focus, raffica e All-Out siano finiti e la camera sia tornata, più mezzo secondo; i livelli presi intanto non si perdono. *Prima (2026-12-03) la camera si allargava per inquadrare tutte le aree insieme: Davide l'ha trovata poco chiara.*
- Numeri segnaposto in `data/config/camera.tres`, `focus_cut_in.tres`, `time.tres`, `hd2d.tres` e `sparkles.tres`.

**Forme e valori di partenza** (roster di prima, tolto dal gioco il 2026-12-03: le mosse di oggi e i loro numeri sono nei file di `data/moves/`; in unità Godot; riferimento: schermo largo circa 24 unità, da verificare con la camera):

| Tecnica | Mostro | Tipo | Forma | Dimensione | Gittata |
| --- | --- | --- | --- | --- | --- |
| Colata | Salamandra | Fuoco | Linea dal mostro | larghezza 1,5 | 8 |
| Eruzione | Salamandra | Terra | Cerchio a distanza | raggio 2,5 | 6 |
| Scatto di volpe | Kitsune | Fuoco | Linea, la Kitsune la percorre | larghezza 1 | 10 |
| Inganno | Kitsune | Natura | Cerchio a distanza | raggio 3 | 10 |
| Marea | Ondina | Acqua | Cono dal mostro | 120° | 5 |
| Fonte termale | Ondina | Fuoco | Senza mira, attorno al domatore | raggio 2 | — |
| Rovi | Driade | Natura | Cerchio a distanza | raggio 3 | 8 |
| Nebbia | Driade | Acqua | Cono dal mostro | 60° | 6 |
| Gorgo | Kappa | Acqua | Cerchio a distanza | raggio 3,5 | 7 |
| Inchino | Kappa | Terra | Senza mira | — | — |
| Frana | Golem | Terra | Cerchio a distanza | raggio 3 | 9 |
| Corteccia | Golem | Natura | Senza mira, sul domatore | — | — |

Raggio e gittata sono anche un asse di crescita: le carte di level-up possono allargarli per una singola tecnica.

**Anteprima:** il gioco evidenzia i nemici dentro ogni area, mette un'icona di debolezza sopra quelli colpibili e mostra un conteggio, per esempio "14 colpiti · 6 a terra · 3 reazioni", più quanta carica dell'All-Out porterà la raffica. È il dato che fa decidere in un secondo se l'area è nel punto giusto.

**Regole di contorno:**

- Durante il Focus il domatore non si muove, così il rallentamento non diventa una schivata gratis.
- Fuori dal Focus le tecniche si lanciano anche direttamente in tempo reale: un tasto per tecnica (da 1 a 6), mirate verso il cursore, senza passare dalla coda e senza spendere Focus. Il Focus regala tempo per mirare e per decidere l'ordine. *Deciso da Davide il 2026-12-02, con il roster nuovo: il lancio diretto sparisce, le tecniche si lanciano solo dal Focus e fuori dal Focus i mostri usano solo l'attacco base. Da tenere d'occhio giocando: con la barra vuota non si lancia nessuna tecnica.*
- Consumo e ricarica stanno in un'impostazione di difficoltà: più Focus rende il gioco tattico, meno lo rende puro action.

### I colpi legati

*Idea nata con Davide e progetto approvato da lui il 2026-12-22, dopo una demo che gli è piaciuta; nel gioco dal 2026-12-23. Serve a dare un motivo per fermarsi a decidere: **l'ordine e la mira dei colpi cambiano quello che succede**, invece di essere solo un numero più grande. I numeri sono segnaposto e stanno in `data/config/links.tres`, nei file dei caratteri (`data/characters/`) e in quelli delle gemme (`data/gems/`).*

**Il filo:**

1. Chi è preso da un colpo della raffica resta **legato** agli altri presi, con un filo dorato. Al massimo 20 nemici insieme.
2. Se il colpo dopo tocca **almeno un legato, arriva a tutti**: danno intero, debolezze, stati, spinte e reazioni compresi.
3. Se prende solo nemici slegati, **la catena si spezza** e ricomincia da loro.
4. Se non colpisce nessuno (scudi, potenziamenti, trappole appena posate, creature, barriere, esche) non lega e non spezza.
5. **Se un legato muore, il suo filo passa** al nemico slegato più vicino, entro 6 unità. Se muore un élite il filo si perde.
6. Dopo l'ultimo colpo i fili restano 2 secondi. Se intanto si riapre il Focus si fermano ad aspettare, e la nuova raffica continua la stessa catena.
7. **I colpi arrivano nell'ordine della coda:** se una mossa colpisce in ritardo (scoppi a tempo, salti, scavi) quella dopo la aspetta, al massimo 1 secondo. Aspetta anche che una mossa con Perno abbia finito di tirare, così trova i nemici già raccolti.

Delle mosse che colpiscono più volte (fuoco a terra, piogge) corre lungo i fili solo il primo colpo; gli altri legano e basta. Le trappole che scattano, le creature e gli aghi non legano e non spezzano. Attacchi base e All-Out non legano e non spezzano mai.

**Gli élite** si legano e prendono il danno, ma un colpo arrivato lungo il filo non riempie la loro barra dello Squilibrio: per metterli a terra bisogna colpirli davvero. Non si trascinano e non si inchiodano.

**I caratteri.** Ogni mossa ha **un carattere fisso**, che vale solo nel posto giusto della coda. Sono 12; quale mossa ha quale carattere è in `MOSSE.md`, sezione 10.

| Carattere | Quando vale | Cosa fa | Numeri |
| --- | --- | --- | --- |
| **Apripista** | se è la prima | è molto più grande, quindi lega più nemici | 1,6 volte |
| **Ancora** | se è la prima | inchioda i nemici presi | 3 secondi |
| **Spalla** | se ne ha una dopo | la mossa dopo è molto più grande | 1,6 volte |
| **Perno** | se è in mezzo | trascina tutti i legati verso il suo centro | fino a 6 unità |
| **Valanga** | se non è la prima | più legati ci sono, più è grande | +7% per legato |
| **Linfa** | se non è la prima | cura il domatore per ogni legato | 1% della vita a legato, al massimo 15% a mossa |
| **Miccia** | se non è la prima | se fa reagire un nemico, reagiscono tutti i legati | — |
| **Chiusura** | se è l'ultima | i fili restano di più, e un attacco base su un legato arriva a tutti | 8 secondi |
| **Detonatore** | se è l'ultima | ogni legato scoppia e ferisce chi ha attorno, poi i fili finiscono | 60% del danno, raggio 2,2 |
| **Raccolto** | se è l'ultima | ogni nemico che muore ridà Focus | 4 a nemico, al massimo 40 a mossa |
| **Gancio** | sempre | anche se manca i legati, li prende tutti e non spezza | — |
| **Domino** | sempre | se uno va a terra, vanno a terra tutti i legati | — |

Se una mossa esce dalla coda (il mostro va KO o si cambia con la riserva), i posti si ricontano su quelle rimaste.

Perno, Linfa e Chiusura agiscono sui nemici già legati anche con una mossa che di suo non colpisce (scudi, esche, potenziamenti): il centro di Perno è il punto mirato.

**I limiti:**

- Una mossa non diventa mai più di **2,2 volte** la sua misura fuori dalla raffica (carte comprese), contando insieme caratteri e potenziamenti "Raffica". Linee e coni si allungano della metà di quanto si allargano.
- Le cadute lungo i fili ricaricano Focus e All-Out come sempre, ma al massimo **25 Focus e 20 di carica per raffica**: senza, un colpo solo su 20 nemici deboli riempirebbe la barra. Quelle di Domino non ricaricano niente.

**Le gemme.** Una gemma è un bonus che si mette su una mossa, anche firma, e dura tutta la partita. Arriva dalle carte del level-up (scelto da Davide; vedi Level-up) e ha sempre un prezzo.

| Gemma | Cosa dà | Prezzo |
| --- | --- | --- |
| **Doppia natura** | un secondo carattere, scritto sulla carta | costa 10 Focus in più |
| **Specchio** | vale anche il carattere della mossa prima | costa 10 Focus in più |
| **Quarta corda** | con lei in coda ci stanno 4 mosse, e ripetere un mostro non costa di più | ricarica una volta e mezza più lunga |
| **Richiamo** | se è l'ultima, torna subito pronta | costa 10 Focus in più |
| **Testarda** | il suo carattere vale in qualunque posto | fa un quarto di danno in meno |
| **Staffetta** | la mossa dopo non costa Focus | questa fa metà danno |
| **Filo lungo** | lega anche i vicini di chi colpisce, entro 2,5 unità | ricarica una volta e mezza più lunga |
| **Nodo doppio** | i legati prendono due volte il colpo dopo | ricarica una volta e mezza più lunga |
| **Prestito** | non costa Focus | dopo di lei i fili si spezzano, anche se non colpisce nessuno |

- **Una sola per mossa:** una nuova prende il posto della vecchia. Non conta fra i 3 tipi di potenziamento.
- **Non si sposta.** Resta sulla mossa quando il mostro evolve o va in riserva; si perde se la mossa viene sostituita o se il mostro lascia la squadra. La schermata lo dice prima di scegliere.
- **"Non costa Focus" vuol dire zero,** anche a barra vuota: niente costo in più per lo stesso mostro né per la gemma.
- **Quarta corda** toglie il costo in più per lo stesso mostro solo alle mosse confermate dopo di lei.
- **Specchio** copia solo il carattere fisso della mossa prima, non quello aggiunto da Doppia natura; se è la prima della coda non fa niente.
- **Togliendo una mossa dalla coda** torna quello che si era pagato. Se si toglie Staffetta dopo che ha regalato la mossa seguente, torna solo quello che avanza. Se si toglie Quarta corda con quattro mosse in coda, le altre tre restano (deciso con Davide il 2026-12-22). Se il mostro va KO il Focus è perso, come sempre.

**Cosa si vede:**

- **Dove si sceglie una mossa** (squadra, mossa da imparare, carta "mossa nuova", evoluzione, patto): il suo carattere con la frase, ed eventualmente la gemma.
- **Nella lista del Focus:** carattere e gemma accanto a ogni mossa, e il costo vero, gemme comprese. La frase intera solo per la mossa scelta.
- **Nella coda:** il carattere con un pallino pieno se vale in quel posto, vuoto se no; e quanti nemici prende ("prende 7", "arriva a 14" o, in rosso, "si spezza"). **Il numero è una stima:** conta i nemici dove sono adesso, senza sapere chi morirà o si sposterà. Le mosse che non colpiscono subito non scrivono nessun numero.
- **Sul campo:** nel Focus la rete dei fili come sarebbe dopo la coda e la mossa che si sta mirando, e l'area grande quanto sarà davvero. Nella raffica i fili veri, una luce che ci corre sopra, "14 LEGATI" o "CATENA SPEZZATA", con un suono per ciascuno.

**Nel duello col boss** niente di questo vale: né fili, né caratteri, né gemme.

## All-Out Attack e classi

La **classe del domatore**, scelta a inizio run insieme alla squadra, decide quanti mostri vanno in campo, in cosa la squadra è più brava, e come si carica l'All-Out Attack.

**Regole uguali per tutte le classi:**

- La carica va da 0 a 100. A 100 compare il prompt, e l'All-Out si lancia quando si vuole: non scade.
- La squadra si raccoglie al centro e colpisce ogni nemico sullo schermo. Danno di partenza: somma degli attacchi base dei mostri in campo ×3, raddoppiato sui nemici a terra.
- Dopo l'All-Out la carica torna a 0.

**Le tre classi** (Davide, 2026-12-24 e 25; nella partita dal 2026-12-26, passo S4 di `PIANO_CLASSI.md`; numeri segnaposto, nei file di `data/classes/`). La stessa idea vale nell'orda e nel duello:

| Classe | In campo | In riserva | È brava a | Nell'orda |
| --- | --- | --- | --- | --- |
| Cacciatore | 2 | 2 | Mettere a terra | I mostri fanno +50% di danno a chi è a terra, e i nemici ci restano 3,5 s invece di 2,5 |
| Specialista | 3 | 2 | Dare il cambio | Chi ha saltato la raffica prima, o entra dalla riserva, fa +40% con la sua prima mossa |
| Stratega | 4 | 2 | Far lavorare i mostri insieme | L'ultima mossa della raffica fa +15% per ogni altro mostro che ha lanciato prima |

- **Cacciatore.** Vale per attacchi base e mosse, élite compresi; non per l'All-Out, che a terra fa già il doppio, né per le bruciature.
- **Specialista.** Il premio è uno per raffica: se rientrano in due è del primo che lancia. Non si accumula, e chi era a terra non rientra. Una raffica conta come saltata solo se aveva almeno due mosse.
- **Stratega.** Contano i mostri, non le mosse, e chi lancia l'ultima non conta sé stesso: con tre mostri diversi +30%.
- **Cosa si legge.** "RIENTRA +40%" sulla casella del mostro e sulla sua scheda nel Focus; nella coda la percentuale accanto alla mossa che la prende; nella presentazione della raffica il danno è già quello vero.
- Ogni mostro fa lo stesso danno con tutte le classi (Davide, 2026-12-24). La coda del Focus è di 3 tecniche per tutti.
- **Nel duello** (dal 2026-12-26, passo S5) valgono le stesse tre idee: vedi Il boss: duello a turni, "Le classi nel duello".

**Carica e All-Out per classe** *(provvisori: ogni classe avrà un All-Out suo, Davide, 2026-12-25)*:

| Classe | Come carica | Il suo All-Out |
| --- | --- | --- |
| Cacciatore | +4 per ogni knockdown, +20 per un élite a terra | Elimina subito i nemici a terra sotto il 30% degli HP |
| Specialista | +10 per ogni mossa | Quello normale |
| Stratega | +10 per ogni mossa di un mostro diverso dal precedente, +15 se tre mostri diversi lanciano entro 2 s | Ogni nemico viene colpito dal tipo a cui è debole, se la squadra ce l'ha |

**Aperto:** il nome dello Specialista (Davide: si può cambiare). La riserva: vedi Orda, élite e patto, "La riserva".

**Ciclo di combattimento** — i knockdown pagano il Focus, il Focus carica l'All-Out:

1. **Tecnica sulla debolezza**: danno ×1,5.
2. **Knockdown**: nemico a terra per 2,5 s.
3. **Focus ricaricato**: +5 per un nemico comune, +25 per un élite.
4. **Raffica in coda**: 3 tecniche, in ordine.
5. **Carica dell'All-Out**: con regole diverse per ogni classe. Poi si ricomincia dal punto 1.

I sistemi si alimentano a vicenda: le debolezze danno Focus, il Focus permette di scegliere l'ordine della raffica, e la classe decide quale ordine paga.

## Orda, élite e patto

L'orda è fatta delle stesse creature del roster in versione "corrotta", più 2 forme generiche da sciame. Deciso da Davide il 2026-12-02 (cambia la decisione del 2026-12-01 sugli sprite corrotti disegnati a parte): le versioni corrotte sono **gli sprite dei mostri passati in uno shader**, che li rende **viola** e corrotti; restano riconoscibili come la stessa creatura perché sono la stessa immagine. Non si generano immagini per i nemici: il lavoro sulle immagini va tutto sui mostri. **Lo shader copre le fattezze** (deciso da Davide il 2026-12-02): della creatura resta la sagoma, i dettagli (faccia, occhi, colori) sono coperti dalla corruzione.

**Solo viola e occhi rossi** (deciso da Davide il 2026-12-03, cambia la decisione del 2026-12-02 che lasciava "un dettaglio del colore dell'elemento"): sui nemici restano solo il viola (un velo uniforme che si muove piano dentro, senza mai scoprire il mostro, e un bordo che prende luce) e **gli occhi, SEMPRE rossi** in tutti gli stadi, anche élite e boss, senza opzioni per spegnerli. *Il boss fa eccezione per il viola (Davide, 2026-12-26): L'ultimo domatore ha i suoi colori, osso e stoffa, e viola è solo la massa che tiene nella gabbia; gli occhi, i suoi e quelli della massa, restano rossi e si spengono solo quando è sconfitto.* L'elemento di un nemico si riconosce dall'icona sopra di lui e dall'ondata. Lo shader è in `shaders/corruption.gdshaderinc`, i numeri in `data/config/corruption.tres`, gli occhi di ogni sprite in `data/config/eyes.tres`.

**Stadi nell'orda** (deciso da Davide il 2026-12-02, precisato il 2026-12-03): l'orda normale usa gli stadi 1 e 2 delle linee; andando avanti nella run cresce la parte di nemici di stadio 2 (un numero per tratto della scaletta, nei dati delle ondate). Lo stadio 3 resta per élite e boss. Gli sprite corrotti delle prime prove (furetto, medusa, talpa) sono usciti dal gioco il 2026-12-03.

- **Densità obiettivo:** 200-300 nemici a schermo nei picchi.
- **Ondate tipizzate:** dal minuto 2 c'è sempre un elemento dominante (uno degli 8), che cambia ogni 60 s. Il cambio è annunciato 5 s prima con un'icona, così il giocatore può prepararsi.
- **Élite (minuti 3, 5, 7, 9):** una creatura del roster più grande, con HP alti e la barra di Squilibrio. Attacchi telegrafati, da schivare.
  - Decisioni di Davide del 2026-12-03/04: l'élite è la creatura della linea dell'elemento dominante dell'ondata, allo **stadio 3**; al minuto 9 l'ondata è mista, quindi è una creatura a caso fra le 8. Usa contro il domatore **le tecniche della sua linea**, con l'area segnata a terra un attimo prima. Lo **Squilibrio** lo riempie solo il colpo di lancio di una tecnica sulla debolezza: non le aree che restano a terra, non i salti di una catena, non l'All-Out. *Dal 2026-12-26 le spinte lo muovono di metà strada (prima per niente).* Un élite a terra dà +25 Focus e, col Cacciatore, +20 All-Out **al posto** del +4 normale. Sconfitto, finché il patto non c'è, resta a terra 8 s, poi sparisce, e dà molta esperienza al mostro che l'ha finito e una ricarica del Focus.
  - Confermato da Davide il 2026-12-04 (scelte dei passi E3-E5): il Gorgo dell'élite fa solo danno, non tira il domatore; i colpi degli élite hanno il colore della Corruzione; dopo knockdown, stordimento o terrore l'élite aspetta un giro intero prima di riattaccare; l'élite si stordisce e si terrorizza come i comuni *(dal 2026-12-26 per metà del tempo)*; l'impresa del furetto vale con qualunque suo colpo finale (anche bruciatura o reazione); il ×2 del Colpo al cuore vale anche per le aree che la tecnica lascia a terra; un élite sconfitto vale l'esperienza di 40 nemici comuni per il mostro del colpo finale, +50 Focus, e per il giocatore come un comune.
  - *Le mosse degli élite (risposta 4 di Davide del 2026-12-04; nel codice dal passo M29 delle mosse, 2026-12-05):* ogni élite tiene le **2 tecniche di prima, col nome nuovo**, e coi numeri e le aree di allora: furetto Flèche e Tail Sweep, medusa Maelstrom e Downpour, talpa Undermine e Crystal Shower, lumaca Bramble Patch e Frond Fan, colibrì Feather Dart e Heartpiercer, lemure Skybolt e Thunderhead, tartaruga Battering Ram e Hedgehog, tasso Ravage e Grave Burst. Della mossa l'élite usa solo forma, gittata e area (e velocità e altezza di balzo e carica): non le meccaniche delle linee (ardore, battito, fame, rovi...), e Hedgehog per lui resta un colpo attorno a sé, non la barriera; il danno è il suo. Le usa a turno, ma salta quella che da dov'è non arriva fino al domatore (ci torna la volta dopo).
- **Élite e mostri (Davide, 2026-12-19):** un attacco su tre dell'élite ha come bersaglio un mostro (quello che gli ha fatto più danno) invece del domatore, e i suoi colpi feriscono anche i mostri che stanno nell'area. Vedi I mostri, "Vita dei mostri".
- **Boss (minuto 10):** L'ultimo domatore (vedi Il boss: duello a turni, "Chi è il boss"), con due elementi, quindi con più debolezze e più resistenze, che costringe a usare tutta la squadra. Non è più un élite nell'arena (deciso da Davide il 2026-12-19): a 10:00 l'orda sparisce e si combatte in un duello a turni. Vedi Il boss: duello a turni.

**Il patto di reclutamento:** un élite sconfitto resta a terra per 8 s. Se il domatore lo raggiunge e preme il tasto, si apre una scelta tra 3 offerte con un costo, per esempio:

- cedere il 20% degli HP massimi per il resto della run;
- rinunciare alla prossima scelta di level-up;
- accettarlo senza costo, ma al livello 1.

Il mostro reclutato prende a caso una delle due passive normali della sua linea, e la tiene per sempre (vedi I mostri).

*Le mosse del reclutato (risposta 5 di Davide del 2026-12-04, nel piano delle mosse; nel gioco dal passo M30, 2026-12-05):* arriva con le **firme del suo stadio 1** e **2 mosse del gruppo d'inizio scelte dal giocatore**, in una pagina in più della schermata del patto (dopo "chi lasci"); le mosse a livello già superate gli si propongono alle pause dopo, una per pausa; i suoi obiettivi delle mosse contano da quando entra in squadra.

Decisioni di Davide sul patto (2026-12-04): si apre premendo E vicino all'élite sconfitto (non in Focus, né con carte o evoluzioni a schermo; con più élite a terra vale il più vicino); il reclutato è della linea dell'élite e riparte dallo **stadio 1**, al livello del mostro che sostituisce (o al livello 1 col Patto puro), e se il livello basta evolve subito; le 3 offerte si pescano a caso da un elenco di 6 (Patto del sangue: HP massimi −20%, si può prendere più volte; della rinuncia: salti la prossima scelta di level-up; puro: gratis ma al livello 1; della mente: Focus massimo −20; del compagno: il mostro col livello più alto fra gli altri due perde 2 livelli, lo stadio resta; della furia: carica dell'All-Out a zero); si può reclutare una linea già in squadra. L'élite si purifica: il velo viola e **gli occhi rossi svaniscono** (unica eccezione alla regola degli occhi sempre rossi, perché in quel momento torna alleato), poi sparisce in una luce da cui esce il nuovo mostro.

**Mentre la scelta del patto è aperta il gioco è fermo**, come per le carte del level-up: si fermano l'orda, il domatore e anche gli 8 s dell'élite a terra. Se si rifiuta, l'élite resta a terra col tempo che gli restava (approvato da Davide nel piano del patto, passo P1; scritto qui su sua richiesta il 2026-12-04).

Se accetti e c'è posto in riserva, il mostro nuovo va lì e non lasci nessuno. A riserva piena scegli quale mostro lasciare, e quello lo perdi con tutta la sua build: è la decisione più pesante della run, ed è voluto che lo sia.

**La riserva** (approvata da Davide il 2026-12-21, nel gioco dai passi R3-R6 di `PIANO_RISERVA.md`). La domanda diventa "chi metto in campo adesso?". Numeri segnaposto.

- La riserva ha 2 posti e parte vuota. Il mostro del patto va lì, al livello più basso fra quelli in campo (al livello 1 col Patto puro). Se è piena si sceglie chi lasciare fra tutti, campo e riserva: il nuovo prende il suo posto e il suo livello. Il Patto del compagno toglie 2 livelli al mostro in campo col livello più alto, escluso quello che si lascia.
- Il cambio si fa nel Focus, con la voce "Cambia" o il tasto G (confermato da Davide il 2026-12-22): costa 25 Focus e ha una ricarica di 20 s di gioco, una sola per tutta la squadra. Le tecniche in coda di chi esce escono dalla coda e il loro Focus torna.
- In riserva un mostro tiene livello, stadio, mosse, carte, passiva e vita; non combatte, la sua passiva è spenta e non recupera vita, neanche salendo di livello (dal 2026-12-27 con due eccezioni, le passive scritte per la riserva: Fuori tiro recupera vita, Valigia pronta carica la batteria e le mosse). Quando un mostro in campo guadagna esperienza, ogni riserva riceve la metà della quota media (guadagno ÷ mostri in campo × 0,5). Evoluzioni e mosse da imparare aspettano che torni in campo; le sue imprese non avanzano. Le ricariche delle sue mosse sono ferme (tranne con Valigia pronta), e le carte del level-up escono solo per chi è in campo (confermato da Davide il 2026-12-22).
- Un mostro KO si può mandare in riserva, dove resta KO: il tempo del rialzo si ferma e riprende in campo. Si perde quando sono KO tutti quelli in campo, anche con una riserva sana.
- Al duello col boss entra chi è in campo a 10:00. Durante il duello il domatore può cambiare un mostro con la riserva, spendendo una delle 3 azioni (deciso da Davide il 2026-12-27; regole in "Il boss: duello a turni", "Il cambio con la riserva").

## Il boss: duello a turni

*Deciso da Davide il 2026-12-19: per il boss "qualcosa di diverso" dal resto della partita, a turni come in Persona (debolezze) e in Clair Obscur: Expedition 33 (turni in cui si interviene). Scelte sue: **a turni**; nel turno del boss ci si difende con un **tasto a tempo** (dal 2026-12-23 no: ci si difende con gli **interventi** dei mostri, e dal 2026-12-29 il tasto non c'è più nemmeno sul domatore); **boss da solo**; **schermata a parte**. Il resto di questa sezione è il progetto che ha approvato lo stesso giorno (`PIANO_BOSS.md`), costruito nei passi D1-D5 fra il 2026-12-19 e il 2026-12-21. Tutti i numeri sono segnaposto e stanno in `data/config/duel.tres`; il boss e i suoi attacchi in `data/bosses/`.*

**Quando.** A 10:00 nemici e orologio si fermano, compare l'annuncio e si apre il duello: squadra e domatore a sinistra, il boss, enorme, a destra. Dopo dieci minuti di orda il finale è un momento a sé, calmo e teso, in cui conta cosa si è costruito e non quanto si corre bene.

**Cosa passa dalla partita.** I mostri in campo col loro stadio (anche quelli presi con un patto); la loro Potenza (livello, stadio, carte statistica); le mosse imparate, fino a 4 a mostro, coi potenziamenti sul danno; la vita del domatore (si entra con almeno metà vita); il Focus; la carica dell'All-Out; il contatore della meccanica di ogni linea. Non passano, in questa versione: le regole di carica delle classi (vale la regola base dell'All-Out), le alterazioni delle mosse, le carte su reazioni, domatore e tempo. Passano anche la vita e le difese dei mostri e, dal 2026-12-27, la loro passiva.

**Il giro.** Prima il turno del giocatore, poi quello del boss.

- **Turno del giocatore.** **Il domatore ha 3 azioni a giro** (Davide, 2026-12-24; nel gioco dal 2026-12-25): far agire un mostro o dare un ordine ne costa una, l'All-Out niente. Le azioni avanzate si perdono, e il giro si chiude quando si vuole ("Passa al boss"). I mostri in campo (2, 3 o 4, secondo la classe) agiscono al massimo una volta a giro, uno alla volta, **e chi agisce lo sceglie il giocatore** (deciso da Davide il 2026-12-22; prima era l'ordine della squadra): così uno prepara e l'altro incassa. Per ognuno si sceglie l'attacco base (gratis, debole), una mossa (15, 25 o 40 Focus) o, se è carico, l'All-Out.
- **Turno del boss.** 2 attacchi (3 sotto metà vita), presi a giro sempre nello stesso ordine; ognuno è una serie di 1-4 colpi. Qualcuno ne prende più d'uno: vedi "Gli attacchi del boss". Il boss dice cosa fa e su chi, e aspetta: il giocatore sceglie **chi interviene e con quale mossa**, o di incassare. Poi l'attacco arriva, senza tasti da premere.

**Gli interventi.** *Progetto approvato da Davide il 2026-12-23 (`PIANO_INTERVENTI.md`, passi N1-N6; numeri segnaposto). Al posto di parata, schivata e contrattacco: "non voglio i qte sui mostri, al massimo raramente sul domatore".* Ogni mossa ha un secondo uso: nel turno del giocatore si lancia, nel turno del boss lo stesso mostro la usa per aiutare. Le 90 voci sono in `PIANO_INTERVENTI.md`, sezione 4.

| Etichetta | Vuol dire | Il suo prezzo |
| --- | --- | --- |
| Difende | Mette sé stesso, o un muro, fra il boss e il bersaglio | Spesso il danno lo prende lui |
| Assiste | Colpisce il boss mentre attacca, e il colpo si indebolisce | Protegge poco |
| Devia | Fa andare il colpo di lato | Protegge bene, rende poco |
| Soccorre | Lascia arrivare il colpo, ma tiene in piedi, cura o ricarica | Protegge pochissimo |

- Ogni mostro interviene **una volta per turno del boss**, anche se il bersaglio è lui; non può chi è KO o sottoterra.
- **La guardia** (Davide, 2026-12-24; nel gioco dal 2026-12-25): chi nel giro è rimasto fermo interviene a forza piena, chi ha già agito a **metà forza**. Si dimezzano danno tolto, danno fatto, cure e scudi; restano interi un KO evitato, i colpi persi, gli stati, il Focus e i prezzi. L'All-Out non toglie la guardia *(proposte di Claude)*. La carta lo dice, coi numeri già giusti.
- **Difese che preparano** (approvate da Davide il 2026-12-28 e nel gioco dallo stesso giorno; terzo dei quattro pezzi su stati, reazioni e difese):
  - **Un colpo dato in difesa fa reazione**, come una mossa del turno della squadra: così il segno lasciato per ultimo lo usa chi difende. Quello che dura "fino a fine giro" vale per tutto il turno dopo.
  - **Chi è rimasto fermo, difendendo, lascia il boss aperto** per tutto il turno dopo: Devia lo lascia spiazzato, Difende distratto, Assiste logorato, Soccorre niente. Chiude un altro mostro, come dopo una mossa che prepara, e chi ha difeso può ancora agire. Chi ha già agito difende a metà e non apre niente; chi va KO difendendo nemmeno.
  - Un foglietto sotto le voci dice prima di confermare quale reazione si farà e il prezzo, come resterà il boss e quale compagno può chiudere.
  - *Scelte di Claude, da confermare:* con Fermo immagine in difesa il boss perde un attacco nel turno dopo, e il prezzo è che il primo colpo della squadra non lo ferisce; Calamita fa tirare subito i mostri che hanno agito; Radici vale dal turno dopo; Corrente ascensionale conta come lo Squilibrio che le difese possono dare in quel turno.
  - *Misurato* (livello 12, 130 duelli per caso, con e senza): le vittorie cambiano al massimo di 5 punti; il duello si accorcia di mezzo giro con 2 e 3 mostri, di circa un giro con 4. Per questo non c'è il limite di una volta per turno.
- Un intervento riesce sempre, non costa Focus (ne ridà 6) e non mette a riposo la mossa. La carta dice prima come finirà: chi perde quanto, chi riceve lo scudo.
- Tutti insieme, gli interventi riempiono al massimo un colpo di Squilibrio per turno del boss.

**Chi colpisce il boss.** Un attacco ogni quattro va sul domatore, gli altri tre sui mostri: il primo del turno su quello che gli ha fatto più danno, gli altri su quello messo peggio. Chi provoca e chi lo tiene all'amo vengono prima. Durante il turno del giocatore un occhio rosso segna chi è **nel mirino**. Finché c'è un mostro a terra il boss fa un attacco in meno (mai meno di uno), perché un KO non se ne tiri dietro altri. **Sui mostri picchia più forte che sul domatore, e di più se sono tanti:** 1,7 volte con 2 mostri, 6 con 3, 12 con 4 *(numeri di Claude, dalle misure del 2026-12-26)*, perché in tanti si dividono i colpi e hanno più interventi.

**Gli attacchi del boss** (Davide, 2026-12-26). A ogni partita ha i quattro del set uscito, più due che ha sempre.

| Tipo | Chi colpisce | Chi interviene |
| --- | --- | --- |
| Schiaccia, si chiude, da lontano | Uno solo, quello nel mirino | Protegge lui |
| **Spazzata** (Risacca, Manrovescio, Artigliata, Finta, Frustata) | **Tutti**, mostri e domatore; ognuno prende una parte del danno, più piccola se sono tanti | **Protegge tutti**; scudi e cure valgono metà a testa |
| **Presa** (sempre) | Uno solo, anche il domatore: lo afferra, se lo porta al volto, lo guarda e lo schianta dov'era | Se ferma il colpo, la mano lo lascia |
| **Pugni a terra** (sempre) | Quattro pugni su bersagli sorteggiati, che si vedono prima di scegliere | Ferma **solo quelli su uno**: chi ne prende di più |

Mentre si sceglie, il boss tiene la posa del colpo che sta per fare, col braccio che poi colpisce, e quella mano si accende di rosso. **I colpi dati col corpo li fa il modello, mai un disegno in pixel** ("non voglio effetti pixelati così sugli attacchi fisici"): attorno ci sono solo schegge e polvere.

**Niente da premere a tempo, mai.** *Deciso da Davide il 2026-12-29: "abbiamo tolto i qte", "togli il tasto ovunque". Prima un anello si stringeva sul domatore in due casi, questi:*

- **Ultima salvezza**, una volta per duello: il colpo che lo ucciderebbe lo lascia con 1 di vita e il resto dell'attacco non gli fa niente. Scatta da sola, contro ogni attacco, anche quello speciale; la carta lo dice prima di scegliere. La medusa pronta viene prima.
- **L'attacco speciale del boss:** un colpo solo, enorme, da metà della vita massima del domatore. Arriva quando il boss scende sotto metà vita e poi ogni 3 suoi turni. Si vede un turno prima, e se il boss va a terra lo perde. Un intervento può al massimo dimezzarlo. Con la vena degli occhi spezzata fa circa un quarto in meno (confermato da Davide il 2026-12-29).

**Debolezze, Squilibrio, a terra.** Le regole degli élite. Il boss ha due elementi: debolezze e resistenze si sommano come in Debolezze e resistenze. Una mossa sulla debolezza riempie di un colpo la barra dello Squilibrio (5 colpi). A barra piena il boss va **a terra**: prende più danno, dà Focus e salta il suo turno; se cade nel proprio turno perde gli attacchi che restano e resta a terra per tutto il turno del giocatore dopo. Ogni volta che si rialza la barra si allunga di un colpo.

**Segni e reazioni.** Ogni colpo lascia il segno del suo elemento; una mossa di un altro elemento fa scattare la reazione della coppia, che consuma il segno. Una reazione è il suo nome, uno scoppio di danno e **un effetto suo, diverso per tutte e 28** (sezione "Le 28 reazioni nel duello", qui sotto).

#### Le 28 reazioni nel duello

*Approvate da Davide il 2026-12-28 e nel gioco dallo stesso giorno: secondo dei quattro pezzi su stati, reazioni e difese. Ognuna riprende quello che fa nell'orda. Prima lasciavano tre effetti in tutto. Numeri segnaposto.*

| Reazione | Segni | Cosa succede | Prezzo |
| --- | --- | --- | --- |
| Incendio | Fuoco + Natura | Prende fuoco quello che avete in campo: uno strato di bruciatura per ogni cosa, al massimo 3 |  |
| Vampata | Fuoco + Aria | Fino a fine giro ogni mossa che lo colpisce lascia uno strato di bruciatura |  |
| Vapore | Fuoco + Acqua | Il suo prossimo attacco non può prendere il domatore: va su un mostro, e se non c'è nessun altro va a vuoto |  |
| Fusione | Fuoco + Metallo | I suoi attacchi del prossimo turno diventano uno solo, più forte del 50% |  |
| Vetrificato | Fuoco + Terra | Per due giri, se cade a terra si crepa e perde il 5% della vita |  |
| Detonazione | Fuoco + Fulmine | Il fuoco che gli resta scoppia adesso, una volta e mezza, e si spegne |  |
| Ruggine | Acqua + Metallo | Tutti gli stati che ha durano un giro in più |  |
| Corrente | Acqua + Fulmine | Una pozza per due giri: a ogni suo attacco perde lo 0,7%. È una cosa in campo |  |
| Sabbie mobili | Acqua + Terra | Nel prossimo turno ogni attacco è più debole di quello prima, 15% in meno alla volta |  |
| Fioritura | Acqua + Natura | Un fiore: il prossimo mostro che agisce lo raccoglie, +15 Focus |  |
| Risacca | Acqua + Aria | La mossa torna a colpire, a metà, all'inizio del prossimo turno della squadra |  |
| Radici | Terra + Natura | Nel prossimo turno i suoi attacchi vanno tutti su chi l'ha fatta scattare |  |
| Tempesta di sabbia | Terra + Aria | Il suo prossimo attacco con più colpi ne sbaglia metà |  |
| Folgorite | Terra + Fulmine | Un pilastro per tre giri: a fine turno gli toglie l'1,2%. È una cosa in campo |  |
| Filone | Terra + Metallo | Chi l'ha fatta scattare riempie due tacche della sua meccanica |  |
| Polline | Natura + Aria | Il segno di Natura resta: la prossima mossa può fare subito un'altra reazione |  |
| Rigoglio | Natura + Fulmine | Tutto quello che avete in campo ricomincia da capo |  |
| Innesto | Natura + Metallo | A fine turno il boss si colpisce da solo, 2% della vita |  |
| Affilatura | Aria + Metallo | Fino a fine giro le mosse della squadra costano 8 Focus in meno |  |
| Calamita | Fulmine + Metallo | Ogni mostro che ha già agito gli tira un attacco base, gratis |  |
| Corrente ascensionale | Fulmine + Aria | Una tacca di Squilibrio, anche se non è debole |  |
| Mutazione | Corruzione + Fuoco | Dopo il suo prossimo attacco gli scoppia addosso, 5% della vita | quell'attacco è più forte del 30% |
| Oblio | Corruzione + Acqua | Perde l'1,4% per ogni stato che ha | li perde tutti |
| Spolpato | Corruzione + Terra | Per due giri ogni colpo gli toglie lo 0,4% in più | contro il suo primo attacco difende solo chi è rimasto fermo |
| Escrescenza | Corruzione + Natura | Cresce per tre giri: 1% a fine turno, ogni volta di più. È una cosa in campo | punge anche il domatore, 3% della sua vita |
| Ritorno | Corruzione + Aria | Riprende gli stati che ha perso in questo giro | chi l'ha fatta scattare riposa il giro dopo |
| Fermo immagine | Corruzione + Fulmine | Perde il prossimo attacco | fino a fine giro niente lo ferisce (stati, segni e Squilibrio valgono) |
| Proiettile vivo | Corruzione + Metallo | Viene scagliato contro quello che avete in campo: 1,4% per ogni cosa, al massimo 5 | ne rimbalza una sul domatore, 5% della sua vita |

- Le percentuali sono della vita massima del boss e crescono con l'Affinità di chi ha lasciato il segno e di chi lo usa.
- **Prima di confermare** un foglietto dice quale reazione si farà, cosa succede e il prezzo. Se adesso non servirebbe (non brucia, non ha stati) lo dice: allora c'è solo lo scoppio e il prezzo non si paga.
- La stessa reazione due volte nello stesso giro fa solo lo scoppio.
- Quelle di Corruzione hanno sempre un prezzo.
- L'attacco speciale del boss non lo cambia nessuna.

*Scelte di Claude, da confermare:* Radici attira su uno solo anche la spazzata e i pugni; Filone non serve a chi non ha tacche da riempire (medusa, tartaruga); la mossa che torna con Risacca non fa un'altra Risacca; Tempesta di sabbia aspetta il primo attacco con più colpi, di due ne sbaglia uno e di quattro due.

*Misurato:* livello 12, interventi scelti a caso: con 2, 3 e 4 mostri si vince tra l'87 e il 92% delle volte; con i tre effetti di prima il 97, 90 e 83%. Le classi sono più vicine fra loro. In un duello ne scattano 5 o 6.

**Le mosse: una versione da duello per ognuna.** *Deciso da Davide il 2026-12-21 e approvato il 2026-12-22; prende il posto delle sei famiglie. Le 90 tabelle, mossa per mossa, sono in `MOSSE_DUELLO.md`; i numeri nel gioco sono in `data/duel_moves/`.* Ogni mossa funziona in due modi: nell'orda usa lo spazio, nel duello racconta la stessa cosa con altre parole (Powder Keg scoppia un attimo dopo nell'orda, al giro dopo nel duello). Il piacere del duello è **preparare e poi incassare**: si mettono stati, si fanno crescere, e una mossa li trasforma in un colpo enorme.

| Peso | Costo | Regola |
| --- | --- | --- |
| Attacco base | gratis | Ridà 6 Focus, lascia il segno e carica la meccanica del mostro |
| Leggera | 15 Focus | Si può usare sempre |
| Media | 25 Focus | Si può usare sempre |
| Pesante | 40 Focus | Dopo l'uso riposa un giro |

Ogni mossa ha un ruolo, scritto nella lista: **prepara** (uno stato, una trappola, una cosa che resta), **spinge** (fa danno e usa quello che c'è senza consumarlo), **chiude** (molto più forte se un compagno ha preparato: quando è il momento la riga si accende e dice "CHIUDE!").

**Chi prepara non chiude** (Davide, 2026-12-24 e 25; nel gioco dal 2026-12-25). Una mossa che prepara lascia il boss, fino alla fine del giro, in uno di tre stati che non sono di un elemento: **spiazzato** (spinto, tirato, senza terra sotto), **distratto** (guarda altrove), **logorato** (consumato poco a poco). Una mossa che chiude ne vuole uno, e fa **+60%** solo se ce l'ha lasciato **un altro** mostro in quel giro. La preparazione vale anche se la mossa non tocca il boss, non si consuma e può aprire due chiusure. Il bonus moltiplica a parte e prende il posto delle condizioni che ogni chiusura aveva prima; quello che consumavano (tacche, stati, l'amo) lo consumano solo se la chiusura è preparata: se nessuno ha preparato fanno il danno normale e i rombi restano (Davide, 2026-12-25). Ebb Tide e Wither tengono la loro condizione, perché non fanno un danno che si possa moltiplicare. Powder Keg, che scoppia il giro dopo, tiene la preparazione di quando è stata posata. *Quale mossa lascia o vuole cosa è una tabella provvisoria di Claude, in `tools/duel_openings.py`: si rifà con le mosse.*

- **Stati.** Sono quelli del gioco. La bruciatura cresce fino a 5 strati, il carico fino a 3 cariche. Dove non è detto altro durano fino alla fine del giro dopo. Una mossa legge gli stati che c'erano prima di lei; se ne consuma uno non lo rimette.
- **Il boss gioca sempre.** Perde al massimo un attacco per turno, e mai in due turni di fila: il turno dopo è "in guardia" (le trappole fanno danno ma non lo fermano, uno stordimento lo rallenta soltanto). Andare a terra è a parte.
- **I bonus si sommano.** Armatura rotta, corrotto, vulnerabile, scoperto, squadra potenziata e boss a terra si sommano, fino a +100% in tutto. Il bonus della mossa, la Potenza e la debolezza moltiplicano a parte.
- **Le parole delle mosse.** Spinta (un colpo di Squilibrio in più), Trapassa (la resistenza non conta), Resta, Trappola (al massimo 3 armate insieme), Creature, Barriera (assorbe i colpi finché ha vita), Scoperto (+50% alla mossa di un altro), Provoca, Salta da uno stato all'altro (un colpo per ogni stato diverso, da 2 a 5).
- **La Corruzione** non riempie mai lo Squilibrio.

**Le meccaniche delle linee nel duello.** Ogni mostro ha un contatore da 0 a 5 tacche accanto al nome; entra con quello che aveva a fine partita, in proporzione. Ardore del furetto e fame del tasso: +6% di danno alle sue mosse per tacca (a 5 di fame il domatore prende il 25% di danno in più). Talpa: la voce **"Scava"**, gratis, la manda sottoterra, dove il boss non può prenderla di mira, e la carica. Lumaca: i rovi fanno danno a ogni turno del boss. Colibrì: da 3 tacche, dopo una mossa, un attacco base gratis. Lemure: a 5 tacche dà 15 Focus. La medusa usa il suo stadio; la tartaruga il boss "all'amo", che attacca solo lei.

**Focus e All-Out.** Il Focus è la moneta del duello: si ricarica un po' a ogni turno, con ogni attacco base, con ogni intervento e quando il boss va a terra. Le ricariche a secondi delle mosse non contano. L'All-Out si carica a ogni mossa; a carica piena lo lancia tutta la squadra, e vale il doppio sul boss a terra. **Non costa azioni, non conta come ordine e non chiude il giro**: dopo si sceglie ancora.

**Gli ordini del domatore.** *Progetto approvato da Davide il 2026-12-23 (`PIANO_ORDINI_DOMATORE.md`); numeri segnaposto, in `data/duel_orders/`.* Nel turno del giocatore il domatore si sceglie come un mostro e dà **al massimo un ordine per giro, che costa una delle 3 azioni** (dal 2026-12-25; prima era in più), quando vuole: prima, in mezzo o dopo. Un ordine che aspetta una mossa non si può dare con l'ultima azione: la carta dice perché.

| Ordine | Chi lo ha | Cosa fa |
| --- | --- | --- |
| All-Out | tutti | Serve la carica piena; attacca tutta la squadra. Gratis: non usa azioni né l'ordine del giro, e il giro continua |
| Concentrati | tutti | +20 Focus |
| Cambia | tutti, con qualcuno in riserva | Un mostro della riserva in piedi entra al posto di chi si vuole, anche di uno a terra; può agire subito, se resta un'azione. Niente Focus (paragrafo qui sotto) |
| Soccorri | tutti | Rialza un mostro a terra con un quarto della vita; può agire subito, se resta un'azione. Una volta per duello |
| Punta il debole | Cacciatore | In questo giro la prossima mossa sulla debolezza riempie una tacca di Squilibrio in più |
| Tutti insieme | Stratega | Se in questo giro agiscono tutti i mostri in piedi, l'ultima mossa fa +50%. **Per ora non c'è:** con 4 mostri e 3 azioni non ci sta; si rifà con gli ordini, e intanto lo Stratega ha solo quelli di tutti |
| Stesso elemento | Specialista | La prossima mossa non costa Focus, prende l'elemento di quella appena fatta e fa +20%; niente reazione |

**Il cambio con la riserva.** *Deciso da Davide il 2026-12-27: nel duello si può cambiare un mostro, e costa una delle tre azioni. Le altre regole sono di Claude, fatte vedere a lui nella wiki; nel gioco dal 2026-12-27 (`PIANO_CAMBIO_DUELLO.md`).*

- Un cambio per giro, perché è l'ordine di quel giro. Si può dare anche con l'ultima azione: chi entra allora non agisce, ma difende a forza piena.
- Chi entra può agire subito, anche se chi è uscito aveva già agito; finché non agisce difende a forza piena.
- Chi esce tiene vita e tacche, ferme; perde potenziamenti e scudo. Chi è a terra resta a terra: la riserva non rialza.
- Quello che ha lasciato resta: rovi, trappole, creature, stati, preparazioni di quel giro.
- Per lo Specialista chi entra "rientra" (la sua prima mossa fa di più); per lo Stratega conta fra i compagni.
- Si perde quando sono a terra tutti quelli in campo, anche con la riserva sana. Nel turno del boss non si cambia.
- **Il boss ne tiene conto:** per ogni mostro in piedi in riserva all'inizio del duello colpisce i mostri più forte, del 30% con 2 in campo, del 25% con 3 e del 5% con 4 (`reserve_hit_by_squad` di `duel.tres`). Così la difficoltà resta quella di prima: la tabella è più sotto.

Un ordine non è un attacco: non carica l'All-Out e non lascia segni. Gli ordini di classe valgono per le mosse che colpiscono subito, non per l'attacco base né per quelle che scoppiano il giro dopo; se nessuno li usa finiscono col turno. I bonus stanno nel tetto di +100%. Quando i mostri hanno finito e un ordine serve ancora, il turno non passa da solo. Nel turno del boss niente ordini. La telecamera parte da una vista generale e va addosso a chi si sceglie. **Quando si usa il domatore i mostri restano sempre in vista** (Davide, 2026-12-23): lui in primo piano, la squadra attorno, sia nella scelta sia nella scena dell'ordine.

**Le classi nel duello** *(Davide, 2026-12-24; nel gioco dal 2026-12-26, passo S5 di `PIANO_CLASSI.md`; numeri segnaposto, in `data/classes/`)*:

| Classe | Mostri | Nel duello |
| --- | --- | --- |
| Cacciatore | 2 | Col boss a terra i suoi mostri fanno +50% di danno, in più di quello che fanno tutti |
| Specialista | 3 | Un mostro rimasto fermo un round intero fa +40% in quello dopo; uno per round, il primo che agisce |
| Stratega | 4 | Una chiusura fa +120% per ogni compagno in più che ha preparato: +60% con uno, +180% con due |

- **Cacciatore.** Vale per attacchi base e mosse, non per l'All-Out. Sta fuori dal tetto di +100%. Una mossa che scoppia dopo guarda se il boss è a terra quando scoppia.
- **Specialista.** Vale per tutta l'azione del mostro, e si consuma anche con una mossa che non fa danno. Non si accumula, e un KO non è una pausa. Nella brughiera, con 4 mostri, uno resta sempre fermo e il premio arriva a ogni giro: va bene così (Davide, 2026-12-26).
- **Stratega.** La prima preparazione deve lasciare lo stato che la chiusura vuole; la seconda può essere una qualunque. Due preparazioni e una chiusura costano quasi tutto il Focus: è un colpo che si mette da parte per qualche giro.
- **Cosa si legge.** Sulla carta il danno già giusto e perché ("a terra: +50%", "rientra: +40%", "+180%: 2 preparazioni"); "RIENTRA +40%" sulla casella e accanto al nome; "A TERRA! +50%" sulla targa del boss; "rinforza ..." su chi può preparare ancora.

**Lo scheletro nuovo del duello (nel gioco i punti 1, 2 e 4)**. *Deciso da Davide il 2026-12-24, parlandone con Claude; piano a passi in `PIANO_CLASSI.md`. **I punti 1, 2 e 4 sono nel gioco dal 2026-12-25; per il 5 il codice segue ancora le regole descritte qui sopra.** Dove le due versioni non vanno d'accordo, quella da costruire è questa. Vale lo scheletro, non i contenuti: mosse e numeri di oggi sono provvisori.*

1. **I PA del domatore.** Il domatore ha 3 PA a round; far agire un mostro costa 1 PA. Ogni mostro agisce al massimo una volta a round (questo è già così). I mostri agiscono uno dopo l'altro dentro lo stesso round, come i turni di D&D, e il domatore li prepara attacco per attacco. **I PA sono 3 per tutte le classi, con qualsiasi numero di mostri** (Davide, 2026-12-24), e ogni mostro agisce una volta sola anche col Cacciatore, che ne ha 2: la sua terza azione può essere solo un ordine.
   - **Gli ordini usano gli stessi PA** (deciso da Davide il 2026-12-24): dare un ordine costa 1 PA, come far agire un mostro. Non sono più "in più rispetto alle azioni dei mostri": con 3 PA e 3 mostri, un ordine vuol dire che un mostro resta fermo. Perciò un ordine deve valere davvero un'azione.
   - **L'All-Out fa eccezione** (deciso da Davide il 2026-12-24: "è un attacco che tu carichi e poi ce l'hai, fine"): è il premio della barra piena, già pagato caricandola. Non costa PA, non toglie la reazione del domatore e si aggiunge al round: non fa più finire il turno, e i PA restano da spendere.
2. **Chi prepara non chiude.** Una chiusura prende il suo bonus solo se a preparare è stato un altro mostro. Chi chiude su una preparazione sua fa il danno normale, senza bonus. Non è una meccanica in più: è il principio "uno prepara e l'altro incassa" fatto valere davvero.
   - *Conseguenza per le mosse:* una mossa che prepara deve servire alle chiusure di qualunque compagno. Per questo le preparazioni lasciano il boss in uno di tre stati uguali per tutti (sopra, "Chi prepara non chiude"), e le condizioni che ogni chiusura aveva prima non danno più danno.
3. **Le reazioni restano come sono**, e fanno da ponte fra un round e l'altro: la reazione consuma il segno, e l'ultimo segno lasciato aspetta il round dopo. Esempio: Fuoco e Acqua reagiscono, Fulmine prepara l'attacco dopo. Gli effetti si possono rifare; la logica delle concatenazioni no.
4. **La guardia.** Nel turno del boss chi è rimasto fermo nel round interviene a forza piena, chi ha già agito a metà forza. Vale per tutti gli interventi, non solo per quelli che difendono. Gli interventi continuano a non costare Focus.
5. **La reazione del domatore.** Anche il domatore può reagire nel turno del boss, ma solo nei round in cui non ha dato ordini (l'All-Out non conta come ordine). È la stessa logica della guardia: chi resta fermo può rispondere.

*Provato* con duelli automatici in una copia del progetto (110-130 duelli per caso; le mosse di oggi, con la preparazione di un compagno che apre qualunque chiusura): si vince come con le stesse regole senza la numero 2, il 90% con 3 mostri e il 95% con 4. Con la guardia "secca" (chi ha agito non interviene per niente) più si sta fermi più si vince, e il duello diventa un'attesa: scartata. La reazione del domatore usata nelle prove era inventata: dimezzava un attacco per turno e riusciva sempre.

**Da decidere:**

- [ ] Cosa fa di preciso la reazione del domatore (senza niente da premere a tempo: Davide, 2026-12-29).
- [x] Se gli ordini usano gli stessi PA dei mostri o un'energia a parte: gli stessi PA (Davide, 2026-12-24). Nelle prove non era uscito un vincitore: è una scelta di design, perché un ordine deve costare una rinuncia.
- [ ] Quanto deve valere ogni ordine ora che costa un'azione, a partire da Concentrati.
- [ ] La guardia è il pezzo più debole: tenere fermo un mostro non rende mai chiaramente più che farlo agire. Provato e non aggiunto: chi fa la guardia prepara il round dopo. *Rimisurato il 2026-12-25 nel gioco vero: con 3 mostri, tenerne fermo uno a ogni round vale come farlo agire (98% e 98%); con 2 è molto peggio (65% contro 96%).*
- [x] Come cambiano i PA con le classi: non cambiano, sono 3 per tutte (Davide, 2026-12-24).
- [ ] Il domatore che sale di livello e impara passive legate ai suoi ordini (idea di Davide: Concentrati che cura anche i mostri).

**Quanto dura e quanto è difficile.** Il boss di prova ha 2000 di vita: si vince di solito in 5-7 giri con 3 o 4 mostri, in 8-9 con 2. Misurato con un finto giocatore che nel suo turno sceglie bene, 60-80 duelli per casella *(la prima tabella è del 2026-12-25, prima delle classi, quando il boss colpiva i mostri 2, 6 e 14 volte più forte del domatore con 2, 3 e 4 in campo; dal 2026-12-26 sono 1,7, 6 e 12)*:

| Squadra | Senza mai intervenire | Intervenendo a caso | Scegliendo bene |
| --- | --- | --- | --- |
| **2 mostri** (Cacciatore) | vince 23%, KO 1,7 | vince 92%, KO 0,8 | vince 99%, KO 0,7 |
| **3 mostri** (Specialista) | vince 18%, KO 3,6 | vince 77%, KO 2,4 | vince 98%, KO 1,3 |
| **4 mostri** (Stratega) | vince 15%, KO 4,7 | vince 77%, KO 3,3 | vince 100%, KO 1,8 |

*Contro i quattro boss, ognuno con la sua regola (2026-12-25, 60-80 duelli per casella; duelli vinti intervenendo a caso / scegliendo bene; boss a 2000 di vita, in piedi all'inizio):*

| Squadra | Rampasso | Lombrico | Squalo | Sfinge |
| --- | --- | --- | --- | --- |
| **2 mostri** | 92% / 99% | 72% / 86% | 78% / 96% | 87% / 90% |
| **3 mostri** | 77% / 98% | 68% / 93% | 80% / 96% | 77% / 96% |
| **4 mostri** | 77% / 100% | 72% / 83% | 68% / 97% | 82% / 98% |

*Con le regole delle classi (2026-12-26, 80-90 duelli per casella, scegliendo bene; duelli vinti e giri in media):*

| Squadra | Rampasso | Lombrico | Squalo | Sfinge |
| --- | --- | --- | --- | --- |
| **2 mostri** (Cacciatore) | 94%, 8,2 | 89%, 8,8 | 100%, 9,5 | 94%, 8,1 |
| **3 mostri** (Specialista) | 99%, 6,2 | 91%, 6,3 | 99%, 7,4 | 98%, 6,6 |
| **4 mostri** (Stratega) | 99%, 6,1 | 90%, 5,8 | 100%, 6,4 | 100%, 5,9 |

*Col corpo in 3D e i suoi attacchi nuovi: presa, pugni, spazzate su tutti (2026-12-27, con le classi, 60-300 duelli per casella; duelli vinti senza mai intervenire / intervenendo a caso / scegliendo bene). Mostri senza le dieci statistiche:*

| Squadra | Rampasso | Lombrico | Squalo | Sfinge |
| --- | --- | --- | --- | --- |
| **2 mostri** (Cacciatore) | 40 / 92 / 97% | 39 / 76 / 86% | 32 / 87 / 95% | 38 / 85 / 88% |
| **3 mostri** (Specialista) | 32 / 82 / 97% | 42 / 70 / 86% | 22 / 85 / 98% | 55 / 85 / 93% |
| **4 mostri** (Stratega) | 25 / 83 / 100% | 37 / 64 / 90% | 17 / 78 / 98% | 50 / 82 / 98% |

*Lombrico resta il più duro. Con gli attacchi nuovi lo era diventato di più, così la parte che prende chi non è il bersaglio quando è carico è scesa dal 35% al 20% (scelta di Claude).*

*Con la riserva e il cambio (2026-12-27, mostri veri di livello 12, corpo in 3D, 50-60 duelli per casella; duelli vinti senza mai intervenire / intervenendo a caso / scegliendo bene, e KO per duello scegliendo bene). Il finto giocatore cambia chi è a terra o sta per cadere:*

| Squadra | Riserva vuota | Due in riserva, boss com'era | Due in riserva, boss più forte (nel gioco) |
| --- | --- | --- | --- |
| **2 mostri** (Cacciatore) | 37 / 97 / 95%, KO 0,45 | 65 / 98 / 100%, KO 0,02 | 40 / 98 / 100%, KO 0,18 |
| **3 mostri** (Specialista) | 15 / 93 / 95%, KO 0,97 | 43 / 100 / 98%, KO 0,48 | 20 / 97 / 100%, KO 0,95 |
| **4 mostri** (Stratega) | 10 / - / 98%, KO 0,88 | 34 / - / 100%, KO 0,64 | 10 / 100 / 100%, KO 0,92 |

*Contro Lombrico, il più duro, scegliendo bene con due in riserva: 97%, 93% e 97%.*

*Con le dieci statistiche e il boss alzato, ma prima del corpo in 3D (2026-12-26, mostri veri di livello 12, 40 duelli per casella, scegliendo bene; duelli vinti e giri in media):*

| Squadra | Rampasso | Lombrico | Squalo | Sfinge |
| --- | --- | --- | --- | --- |
| **2 mostri** (Cacciatore) | 98%, 8,2 | 85%, 8,7 | 100%, 7,0 | 100%, 9,0 |
| **3 mostri** (Specialista) | 100%, 5,8 | 93%, 5,9 | 100%, 6,8 | 100%, 6,6 |
| **4 mostri** (Stratega) | 100%, 5,7 | 95%, 5,5 | 100%, 5,4 | 100%, 6,1 |

*Con le dieci statistiche e le mosse riviste (2026-12-27, dopo il passo N7; mostri al livello 12, 60 duelli per casella; duelli vinti senza mai intervenire / intervenendo a caso / scegliendo bene, poi i giri in media scegliendo bene). La forza del boss è quella messa al passo N4, nel gruppo "Le dieci statistiche" di `duel.tres`: con le mosse riviste non è servito toccarla:*

| Squadra | Rampasso | Lombrico | Squalo | Sfinge |
| --- | --- | --- | --- | --- |
| **2 mostri** (Cacciatore) | 42 / 90 / 95%, 8,8 | 40 / 83 / 85%, 8,4 | 43 / 87 / 97%, 10,9 | 38 / 87 / 85%, 9,8 |
| **3 mostri** (Specialista) | 13 / 88 / 100%, 6,0 | 25 / 80 / 87%, 7,2 | 20 / 80 / 100%, 6,9 | 40 / 77 / 92%, 6,8 |
| **4 mostri** (Stratega) | 7 / 80 / 100%, 5,8 | 18 / 77 / 92%, 6,2 | 8 / 82 / 100%, 6,5 | 40 / 80 / 95%, 6,5 |

*Nella brughiera la squadra arriva molto cresciuta e il duello finiva al 2° o 3° giro: lì il boss ha **2250 di vita all'inizio e 3000 alle 20:00** (scelta di Claude, da confermare; il rapporto è quello deciso da Davide, all'inizio il 75% di quella finale). Misurato con cinque squadre prese da partite automatiche: con 2 roccaforti 4-7 giri, con 5 roccaforti 3-4 giri e si vince quasi sempre. Rimisurato il 2026-12-25 col round nuovo, con tre squadre vere entrate a 2 roccaforti: 4-7 giri, e 11 casi su 12 vinti dal 90% in su. Rimisurato il 2026-12-26 con le classi, con sei squadre vere contro i quattro boss: 4-9 giri, e 23 casi su 24 vinti dal 90% in su. Rimisurato il 2026-12-27 con le mosse riviste, con tre squadre vere entrate a 3 roccaforti: 5-13 giri, e 10 casi su 12 vinti dal 95% in su (gli altri due 70% e 50%). Una squadra senza nessuna mossa superefficace sul boss perde spesso, se non usa bene gli interventi.*

"KO" è quante volte un mostro cade in media in un duello (chi viene rialzato può cadere di nuovo). Un mostro quasi pieno non cade quasi mai con un attacco solo, se qualcuno interviene. Si rimisura con `scenes/tests/test_duel_balance.tscn`.

**La regia.** *Progetto approvato da Davide il 2026-12-22 (`PIANO_REGIA_DUELLO.md`, passi G1-G6). Durate e misure sono segnaposto, in `data/config/duel_stage.tres` e `duel_hud.tres`.* Il duello è una scena, non un elenco di numeri: guardando un fotogramma si deve capire chi agisce, chi è il bersaglio e quanto è lontano il boss.

- **Il luogo.** Una radura di notte, con la luna dietro al boss. La squadra sta ad arco davanti al domatore, sempre a sinistra, e il boss lontano a destra, con terreno vuoto in mezzo. **Nessuno cambia mai posto** (Davide, 2026-12-23): chi ha la parola lo dicono il cerchio di luce sotto di lui, il filo che parte dal domatore e la camera. Fa eccezione chi interviene, che va davanti al compagno e poi torna.
- **La camera** si muove sempre mentre si sceglie e cambia inquadratura secondo chi agisce.
- **La schermata.** Le mosse sono un ventaglio accanto al mostro di turno: grande quella scelta, a strisce le altre. Le informazioni ci sono tutte, e niente copre gli occhi del boss.
- **Le mosse** si giocano con sei coreografie (assalto, salto, tiro, dal cielo, posa, sostegno). Numeri, barre e suoni arrivano all'impatto. Una mossa buona (debolezza, reazione, mossa che chiude) ha camera più vicina e un attimo di fermo.
- **I momenti forti** hanno una scena loro: entrata del boss, CHIUDE! e All-Out col taglio a tutto schermo, attacco speciale del boss, ultima salvezza, KO, medusa che salva, boss a terra, metà vita (il cielo diventa rosso e ci resta), vittoria e sconfitta.
- **Quanto durano, al massimo:** attacco base 0,9 s, mossa 1,3 s, mossa buona 1,8 s, CHIUDE! e All-Out 4 s, entrata 3 s. Invio salta l'entrata e, tenuto premuto, fa correre le scene tre volte più veloci.
- **Scena viva** (2026-12-23). Ogni intervento ha la sua scena. Mentre si sceglie il boss minaccia chi ha nel mirino; i mostri gioiscono, si ritraggono, sono stanchi quando hanno poca vita. Il menu nasce dal mostro, col bordo del suo elemento.
- **Lampi, scosse e rallentatore** si possono abbassare fino a zero nei dati, e non c'è mai più di un lampo a tutto schermo ogni mezzo secondo.

**Come finisce.** Boss a zero: vittoria. Domatore a zero: sconfitta. Nessun limite di tempo.

*Vita dei mostri nel duello (decisa da Davide il 2026-12-19; nel codice dai passi V9 e V10, 2026-12-21: vita, bersaglio e KO; stati degli elementi a turni, provocazione, cure e scudi su domatore o mostri a scelta, rialzo dei KO con le cure). Decisi da Davide il 2026-12-21: **la medusa salva sé stessa (e il domatore) anche nel duello**, come nella partita: allo stadio 3, in piedi, torna stadio 1 con la vita piena invece di andare KO, o lascia il domatore con metà della vita; il potere è consumato e nel duello non ricresce. Scelta di Claude da confermare: il confuso fa colpire sé stesso al boss nella metà dei colpi del suo attacco dopo arrotondata per eccesso (il primo, il terzo...), così vale anche per gli attacchi da un colpo solo.* Anche nel duello i mostri hanno vita e difese, e il boss punta soprattutto loro (vedi sopra, "Chi colpisce il boss"); un mostro KO resta KO finché una cura data a lui solo non lo rialza (dal 2026-12-26); tre KO = sconfitta. Le famiglie prendono i mattoncini decisi (stati degli elementi tradotti a turni, provocazione delle mosse esca, cura e scudo anche sui mostri, rialzo dei KO). Le regole sono in I mostri, "Vita dei mostri", e in `PIANO_BOSS.md` (parti segnate "(vita dei mostri)").

**Chi è il boss: L'ultimo domatore** (Davide, 2026-12-26: "qualcosa di più inquietante, nello stesso stile del domatore", "al posto di tutti"). Un corpo in 3D, enorme: un volto umano, quattro braccia lunghissime su cui cammina, due braccia piccole che tengono chiusa la gabbia delle sue costole. Dentro c'è una massa di buio viola piena di occhi rossi, uguale in ogni partita. È lo stesso nella brughiera, nell'arena e nel duello.

- **Cosa cambia a ogni partita.** Quattro set di elementi, attacchi e regola, che si chiamano ancora come le creature da cui vengono:

| Set | Elementi | Regola |
| --- | --- | --- |
| Rampasso | Corruzione e Fuoco | nessuna |
| Lombrico | Fulmine e Terra | **Si carica:** una carica a giro; a tre, il suo attacco prende tutti i mostri. A terra si scarica |
| Squalo | Metallo e Acqua | **Resta piantato:** dopo l'attacco speciale, il giro dopo ne fa uno in meno |
| Sfinge | Terra e Aria | **L'enigma:** se si comincia il giro con l'elemento che chiede, Squilibrio +1 |

  Nell'arena il set è sempre Rampasso. Potranno arrivare altri boss in 3D, ognuno col suo corpo e il suo nome ("potrebbero esserci anche altri boss, mica solo questo"). Il primo è Il Padrone, qui sotto: nella brughiera e nella notte nel Bosco esce lui al posto del set di Rampasso. Il secondo è Il Coro, al posto del set della Sfinge.
- **Le roccaforti lo svelano: "Lui resta un mistero".** Sulla mappa c'è una sagoma nera e "???". La prima roccaforte libera dice un elemento; la seconda chi è, l'altro elemento e a cosa è debole; la terza la regola e gli attacchi; con la quarta e la quinta comincia il duello con uno e poi due colpi di Squilibrio già presi. Quello che si è scoperto non si dimentica.
- **Nella tana** è ancora più grande. La tana aperta è vuota, con un lembo di sciarpa che esce dalla terra: entrati, una scena mostra lui che esce (Invio la salta; approvata da Davide il 2026-12-27, con la maschera che nella tana non si apre mai). Poi cammina e corre sulle quattro mani; la mano che cala resta piantata a terra, ed è lì che va colpita. Mano rossa: sta per colpire. Mano verde: è da colpire. A metà barra si infuria. Alle 20:00 sbuca da terra sotto il domatore, con una versione corta della stessa scena; le costruzioni lì attorno sprofondano mentre la terra trema. Quando cade, l'onda spazza via la sua orda, e dai suoi occhi che si riaccendono si passa al duello (scena approvata da Davide il 2026-12-27; Invio la salta).
- **A metà vita, nel duello,** la faccia gli si apre in due e resta così.
- **Quando perde: "Esce e svanisce".** Le braccia si spezzano una alla volta, la massa scivola fuori dalla gabbia e si disfa, gli occhi si spengono uno a uno, per ultimi quelli del volto. Resta il corpo vuoto.

**Il Padrone** (Corruzione e Fuoco, al posto di Rampasso nella brughiera; Davide, 2026-12-28). Una bestia che porta addosso la faccia, il cappotto e la sciarpa del suo padrone. All'inizio sta dritto e composto; a metà vita la faccia si strappa e va a quattro zampe. La sua regola è **Il buio**: un giro sì e uno no dal secondo, e sempre sotto metà vita, il primo attacco normale del turno arriva a luce spenta. Prima guarda tutti, e si ferma più a lungo su chi colpirà: scegli chi interviene e chi coprire. Il suo attacco speciale (Davide, 2026-12-29: "Costruisci lo speciale", "Ti porta via"): un turno prima posa la zampa sulla testa del domatore e se lo porta dalla sua parte della radura, lontano dalla squadra; ci resta per tutto il giro. Se il boss va a terra è libero; se no gli apre la bocca davanti e morde. Quando arriva e quanto toglie sono le regole di ogni attacco speciale. Ha cinque attacchi normali: il quinto (Davide, 2026-12-29: "Sì, aggiungilo come quinto attacco") è **Al guinzaglio**. Prende qualcuno per la sciarpa, tende la stoffa e lo tira a sé con tre strattoni; a un mostro mette al collo la sua. Chi si butta in mezzo tiene la stoffa.

**Il Coro** (Terra e Aria, al posto della Sfinge nella brughiera; Davide, 2026-12-29). Un corpo grosso di stoffa da cui escono tante braccia, e ogni mano regge una maschera: tutte calchi dello stesso volto, tutte ti fissano, una sempre in ritardo. A metà vita le inghiotte e diventa un volto solo, enorme, fatto di facce. Le voci sono una sola gola copiata: borbottano sempre e tacciono quando ti guardano. Numeri e regola sono quelli della Sfinge (**L'enigma**): la domanda la porta una faccia sola.

## Level-up

Il livello del giocatore sale con tutti i nemici sconfitti (ogni nemico conta due volte: per il giocatore e per il mostro che l'ha sconfitto, vedi I mostri). A ogni livello il gioco si ferma e propone 3 carte. Ogni carta indica *quale* mostro cresce e *come*, così due run con lo stesso mostro producono creature diverse (la logica di Aethermancer).

**Da dove vengono le carte:**

| Quota | Tipo di carta | Esempio |
| --- | --- | --- |
| 60% | Carta di un mostro: +1 livello, un po' di esperienza, una statistica o una tecnica (deciso da Davide il 2026-12-02). Le quote dentro il 60% (segnaposto; Davide, 2026-12-04, cambiate il 2026-12-22 per fare posto alle gemme): mossa nuova 15%, potenziamento di una mossa 25%, statistica 15%, +1 livello 15%, esperienza 10%, gemma 20% (`MOSSE.md`, sezione 5). Dal 2026-12-03 la carta di una tecnica può far imparare una mossa nuova o potenziare e personalizzare una mossa che il mostro ha già (vedi `MOSSE.md`) | Lava Flow: il fuoco resta a terra più a lungo (potenziamento di durata); +1 livello a un mostro |
| 25% | Potenziamento di una reazione, che appare solo se in squadra ci sono i suoi due elementi | Vapore: la nube dura il doppio e si allarga |
| 15% | Potenziamento del domatore | +20 Focus massimo, +10% velocità |

**La carta gemma** (Davide, 2026-12-22): dice già mostro, mossa e gemma, a sinistra quella di prima e a destra la nuova, col prezzo; cosa fanno le gemme è in Sistema Focus, "I colpi legati". Al primo level-up **una delle tre carte è sempre una gemma**, così le combinazioni cominciano presto. Non escono gemme inutili o gratis: una mossa che non colpisce non riceve Filo lungo, una che non fa danno non riceve Staffetta né Testarda, e Testarda non va su Gancio, Domino e Spalla, dove non cambierebbe niente. Doppia natura propone solo caratteri adatti alla mossa, mai quello che ha già.

*I 6 tratti di coppia dei 4 tipi originali (Vapore, Incendio, Magma, Crescita, Fango, Radici profonde) sono stati assorbiti dalle reazioni (vedi Elementi, debolezze e reazioni). Lo stato* bagnato *diventa il segno d'Acqua.*

**Limiti:** ogni mostro porta al massimo 4 mosse; dal 2026-12-03 non arrivano più solo con l'evoluzione ma anche col livello, con obiettivi secondari e con le carte (vedi I mostri, Tecniche). Le carte non danno passive: i "4 tratti dalle carte" sono stati tolti il 2026-12-02. Potenziamenti (Davide, 2026-12-04): al massimo 3 tipi per mossa, ognuno si può prendere più volte (fino a 3, segnaposto); nessun limite per mostro; una mossa sostituita perde i suoi potenziamenti (`MOSSE.md`, sezione 5). Il giocatore ha 2 rimescolate per run.

## Interfaccia: lo smalto

*Lo stile ufficiale dell'interfaccia (Davide, 2026-12-28: "Scrivilo in DESIGN"). Scelto da lui il 2026-12-27: quella di prima gli sembrava "tanto mobile/webgame"; ha bocciato una versione cupa ("non voglio che perda quella brillantezza, quella immediatezza") e una piatta, ha chiesto "una fusione tra persona e queen domain", e di tre dosi ha scelto "La 2, in equilibrio". Nel gioco dal 2026-12-28, in brughiera, arena e canyon. Progetto e passi in `docs/superpowers/specs/2026-12-27-interfaccia-smalto-design.md`, foto in `docs/bozze/interfaccia/`. Prende il posto della veste Elettrico e dello stile Manifesto dove qui sotto è scritto.*

**Com'è fatta:**

- **Pezzi scolpiti a pixel grossi:** cornice di ferro chiaro, dentro uno smalto del colore puro dell'elemento, a bande nette.
- **Pezzi storti e strappati**, in nero e bianco netti; i musi escono dal riquadro, su raggi del loro elemento.
- **Gemme** per ciò che si conta o si preme: tasti, posto nella coda, mosse in ricarica.
- **Un carattere solo**, Grenze nero corsivo, mai sotto i 24 punti. **Bianco** per leggere, **giallo** per ciò che conta, **rosso** per il pericolo.
- **Parole grandi di smalto solo nei momenti forti:** patto, evoluzione, All-Out. Intere: niente lettere ritagliate né iniziali su una tessera (Davide: "è troppo uguale a persona"; lo smalto l'ha scelto lui fra tre versioni).
- **Mai** bagliori, sfumature lisce, toni cupi nei pezzi, caselle tutte uguali.
- **Dietro, i luoghi veri del gioco** (Davide, 2026-12-28: "voglio delle schermate più dark in tal senso", "se abbiamo dei begli ambienti sfruttiamoli al meglio"). Al posto degli sfondi finti: fuori dalla partita la cabina e quello che le sta attorno, in partita il luogo dove si è. Cupo è il posto, accesi restano i pezzi da leggere e da premere. Taglio da cinema: inquadrature che cambiano con la scelta, telecamera che si muove senza stacchi, pochi pezzi sopra. Si fa una schermata alla volta; la prima è il guardaroba.

**Mentre si gioca lo schermo respira** (Davide, 2026-12-28: la prima versione: "molto bello ma forse troppo"). A riposo quasi niente, e mai un fondo nero dietro. Un pezzo cresce quando gli succede qualcosa, poi si ritira. Tenendo premuto **Tab** si legge tutto.

| Dove | Cosa |
| --- | --- |
| In alto a sinistra | Volto del domatore, vita e Focus come fili; sotto il Focus la barra gialla dell'All-Out; poi la riserva |
| In basso a sinistra | I musi della squadra col filo della vita; si caricano di luce quando l'All-Out è pronto |
| In alto al centro | Una cosa sola alla volta: luogo, evento, élite, attività, tana o gigante |
| In alto a destra | Radar e ora; sotto, quello che dura (temporale, quarto che cambia…) |
| A destra | Gli avvisi, come notifiche: si aprono, si richiudono in una linguetta e si tolgono (tasto N). Al massimo due aperti |
| A sinistra, a mezza altezza | Il pericolo: una lastra gialla che batte |
| In basso, sopra la squadra | Il tasto da premere adesso, uno alla volta |
| Bordo basso | Il filo giallo dell'esperienza |

**Nel Focus** restano solo le mosse (lame accanto al mostro), la coda, la mira, la costellazione e il domatore. **Nella raffica** si vede la scena, col nome del colpo e quanti ne ha presi.

**Quando si sceglie**, la scelta guardata si apre e dice tutto; le altre dicono il nome e il numero che cambia, sempre **prima e dopo**. **Mai due schermate con la stessa composizione** (Davide, 2026-12-26, bocciando i primi menu perché erano uguali): carte, mossa da imparare, patto, evoluzione, cimelio, premi, squadra offerta e conferma della tana hanno ognuna la sua.

**Cosa ha uno stile suo:**

- **I menu e le schermate "luogo"** (pausa, mappa, squadra, cimeli, prima schermata, fine della partita): ognuno è un posto vero, col suo disegno, fatto di stoffa e di scritte gotiche.
- **Il duello col boss:** resta in veste Elettrico; se cambiarlo si decide dopo.
- **Il guardaroba** (Davide, 2026-12-28): è la sartoria nella via delle botteghe, dietro la porta della cabina. Si arriva dal fondo della via; ogni lama ha la sua inquadratura (tutto, testa, mani, vestito) e dice da dove viene il pezzo, se sono mescolati; i set stanno in fila nella banda nera sotto, il nome è scritto grande.
- **Il titolo e i caricamenti** (approvati da Davide il 2026-12-28, "La brughiera, procedi"): il gioco si apre sul tramonto, con Parti (la brughiera), Modalità (tutte le altre partite e le prove, ognuna con una frase), Opzioni, Esci. Ogni passaggio ha la stessa schermata: uno dei mostri corre verso il sole, e quanto gli manca è quanto manca; sotto, un consiglio. Da ogni posto si torna al titolo. Ricominciare e passare dalla tana al duello restano immediati.

## Style bible e pipeline AI

La difesa contro l'etichetta "slop" è la coerenza: ogni immagine generata passa dalle stesse regole e dallo stesso post-processing automatico, così 30 mostri generati in momenti diversi sembrano della stessa mano.

**Regole visive:**

| Elemento | Regola |
| --- | --- |
| Dimensioni | Sprite dei mostri 256×256 px, lisci, come li genera Midjourney (deciso da Davide il 2026-12-01: prima erano 64×64 in pixel art). A 1920×1080 un mostro è alto circa 128 px sullo schermo; 256 bastano anche per i 4K. Élite e boss in proporzione (prima 96 e 160 px, quindi circa 384 e 640) |
| Colori | I colori originali delle immagini: gli sprite **non** si riportano più alla palette (deciso da Davide il 2026-12-01: cambiava i colori, il lilla in viola orda e il rosa in rosa Corruzione). La palette di `art/palette.hex` (3 toni per elemento, 3 per l'orda, 5 neutri) resta come riferimento dei colori degli elementi. La coerenza la tengono i prompt e `--sref` |
| Vista | 3/4 frontale, una sola direzione, specchiata destra/sinistra |
| Luce | Sempre dall'alto a sinistra |
| Contorno | Scuro e spesso, già nell'immagine (lo chiedono i prompt) |
| Alleati | Contorno colorato aggiunto via shader, per staccarli dall'orda |
| Pose | Idle (2-4 frame), lancio (1), colpito (1): il resto lo animano tween e shader |
| Effetti | Particelle e shader scritti in codice, non immagini generate |

**Pipeline per ogni mostro:**

1. **Concept (Midjourney):** si parte da una fonte precisa, mai da "mostro carino": una creatura del folklore o un animale reale, più il materiale del tipo (brace, corteccia, pietra, acqua) e un'anatomia descritta nel dettaglio. Si usa sempre la stessa immagine di riferimento di stile. La versione corrotta per l'orda non si genera: la fa uno shader (deciso da Davide il 2026-12-02). Prompt e lezioni delle prime prove sono in `AMBIENTAZIONE.md`.
2. **Pose (Astra o altro tool):** dal concept scelto si generano solo le 4-6 pose della tabella.
3. **Post-processing (script, scritto una volta):** lo script `tools/sprite_pipeline.py` (da `art/concept/` ad `art/sprites/`) toglie sfondo, ombre e pezzetti staccati e riduce l'immagine a 256 px in modo liscio, con i colori originali (deciso da Davide il 2026-12-02: lo script toglie solo lo sfondo, i colori si valutano a parte); le eccezioni del ritaglio per singole immagini sono in `tools/sprite_retouch.json`; crea un'anteprima su fondo scuro, anche alla grandezza che lo sprite ha sullo schermo, per il controllo line-up. Nel gioco gli sprite si disegnano lisci, con le mipmap, così rimpiccioliti non tremolano. (Fino al 2026-12-01 lo script riduceva a 64 px in pixel art e alla palette fissa: Davide l'ha tolto perché cancellava occhi e dettagli e cambiava i colori.)
4. **Controllo line-up:** ogni mostro nuovo si guarda affiancato a tutto il roster, in gioco e in mezzo all'orda. Se stona, si rigenera.
5. **Controllo somiglianze:** se un design ricorda un Pokémon esistente, si scarta.

**Steam:** la grafica dei mostri va dichiarata come contenuto AI "pre-generated". Il questionario Steamworks va ricontrollato prima della pubblicazione, perché le regole cambiano. Gli effetti in codice rientrano negli strumenti di sviluppo.

## Architettura Godot

Due scelte reggono tutto il resto: **i dati stanno fuori dal codice** e **il tempo del gioco non è il tempo del motore**. La prima permette di bilanciare senza toccare il codice e di far lavorare l'AI su file piccoli e separati. La seconda rende possibile il Focus.

**Le regole:**

- **Dati come Resource (.tres):** ogni mostro, tecnica, tratto, tipo e ondata è un file di dati. Per aggiungere un mostro si crea un file, non si scrive codice.
- **Un tempo di simulazione proprio:** un valore `sim_speed` (1,0 normale, 0,1 in Focus: deciso da Davide il 2026-12-03, prima era 0,15) moltiplica il delta di orda, proiettili, cooldown ed effetti. UI, cursore e anteprime girano a tempo reale. Non usare `Engine.time_scale`, che rallenterebbe anche l'interfaccia.
- **L'orda non è fatta di nodi:** i nemici sono array di dati (posizione, velocità, HP, tipo, stato) aggiornati in un unico ciclo, disegnati con un `MultiMeshInstance3D`. Le collisioni passano da una griglia spaziale, non dalla fisica. Obiettivo: 300 nemici a 60 fps su un PC medio.
- **Sprite rivolti alla camera:** gli sprite sono quad orientati verso la camera, che il giocatore gira col mouse (deciso da Davide il 2026-12-22; prima non ruotava in orizzontale). In Focus la camera si abbassa e gli sprite seguono la sua inclinazione (deciso da Davide il 2026-12-03). Niente billboard, quindi niente problemi noti di ombre e ordinamento.
- **Proiettili in un pool:** creati all'inizio e riutilizzati, mai istanziati e distrutti a ogni colpo.

**I sistemi:**

| Sistema | Cosa fa |
| --- | --- |
| Run | Orologio della run, scaletta delle ondate, vittoria e sconfitta |
| Tempo | Possiede `sim_speed` e la barra Focus |
| Domatore | Movimento, HP, input |
| Squadra | I 3 slot, attacchi base, cooldown, coda delle tecniche |
| Orda | Dati dei nemici, movimento, griglia, disegno MultiMesh |
| Combattimento | Danno, elementi, debolezze, reazioni, knockdown, classi, carica dell'All-Out |
| Progressione | XP, carte di level-up, patti |
| UI e debug | HUD, anteprime Focus, overlay con fps, numero nemici, carica dell'All-Out e Focus |

**Lavorare con l'AI senza perdere il controllo:**

1. Un file `CLAUDE.md` nel progetto, con queste regole e la mappa dei sistemi, che Claude Code legge da solo all'inizio di ogni sessione.
2. Un sistema per file; i sistemi si parlano tramite segnali, non leggendosi le variabili a vicenda.
3. Compiti piccoli: una funzione o un sistema alla volta, provato in una scena di test dedicata prima di unirlo.
4. Git fin dal primo giorno, con un commit per ogni compito che funziona. Se l'AI rompe qualcosa, si torna indietro.

## Piano di sviluppo e playtest

Quattro fasi, ognuna chiusa da un gate: finché il criterio non è soddisfatto non si va avanti. L'arte arriva solo nella fase 3, quando il gioco ha già dimostrato di essere divertente con le forme segnaposto. Nessuna data, perché i tempi dipendono da quanto rende il lavoro con l'AI.

**Piano del prototipo** — si passa alla fase successiva solo superando il suo gate:

| Fase | Contenuto | Gate |
| --- | --- | --- |
| 0 · Base tecnica | Domatore che si muove, 3 mostri nelle loro zone con attacco base, forme semplici. Orda in MultiMesh con griglia spaziale, overlay di debug. | 300 nemici a schermo a 60 fps |
| 1 · Il cuore: Focus | Ruota delle tecniche, mira con raggio e gittata, coda di 3, `sim_speed`. Ancora forme segnaposto, nessuna arte. | In 10 run il Focus si usa da solo ogni 15-30 s, senza restare sempre acceso |
| 2 · Squadra e tipi | Elementi con debolezze, resistenze e reazioni, knockdown, 3 classi con il loro All-Out, ondate tipizzate, level-up. I 6 mostri come forme colorate per elemento; poi (2026-12-03) le 8 linee nuove con livello, passive ed evoluzione. | Davide gioca qualche partita intera con le 8 linee nuove e decide lui se la fase è chiusa; non serve vincere fino a 10:00, perché i numeri sono segnaposto (alleggerito da Davide il 2026-12-03; prima: "vincono due squadre diverse, con classi diverse, con le 8 linee nuove", e ancora prima "una squadra monotipo e una mista") |
| 3 · Élite, patto e arte | Élite, patto di reclutamento, boss con due elementi (duello a turni). Pipeline AI completa sugli 8 mostri del roster, style bible applicata. | Gli 8 mostri, in tutti e 3 gli stadi (24 disegni), sembrano della stessa mano, anche in mezzo all'orda (deciso da Davide il 2026-12-03; prima: "i 6 mostri") |

Dopo la fase 3: decisione su pagina Steam e demo.

**Cosa registrare in ogni playtest** (scritto in automatico in un file di log a fine run):

- percentuale del tempo passata in Focus e numero di attivazioni al minuto;
- classe scelta e quante volte si è caricato l'All-Out;
- minuto e causa della sconfitta;
- squadra scelta, squadra finale e se ha vinto;
- carte di level-up scelte e scartate.

## Domande aperte

- [x] I mostri devono avere HP propri? Deciso il 2026-12-02: no, per ora. Cambiato il 2026-12-19: sì, ma li colpiscono solo élite e boss (vedi I mostri, "Vita dei mostri").
- [ ] Le tecniche restano frequenti (cooldown 6-12 s) o diventano colpi rari e pesanti?
- [ ] Quale strumento è "Astra", e cosa produce davvero (frame, coerenza tra pose, licenza)?
- [ ] Tastiera e mouse soltanto, o anche controller? Il mirino in Focus con il controller va progettato a parte.
- [ ] Ambientazione e nome del gioco.
- [ ] Quanti mostri al lancio, e quanta meta-progressione tra le run? *(2026-12-03: il gioco finito avrà circa 50 linee evolutive complete, Davide; al lancio e meta-progressione restano aperti.)*
- [ ] Le domande aperte del metodo delle mosse: sono in `MOSSE.md` (fra quali mosse si sceglie a inizio run, se le mosse firma occupano posti fissi, gli stati, i cataloghi). *Quelle del piano delle mosse hanno avuto risposta da Davide il 2026-12-04 (`PIANO_MOSSE.md`, "Risposte di Davide") e sono nel gioco; le scelte ancora da confermare sono in `PIANO_MOSSE.md`, "Da decidere con Davide".*
- [x] La particolarità della Corruzione: decisa il 2026-12-02 (vedi Elementi, debolezze e reazioni).
- [x] Le reazioni della Corruzione: sono 7, tutte a doppio taglio (decise il 2026-12-03, vedi Reazioni; nel codice dal passo M34 delle mosse).
- [x] Come ripensare la classe Specialista con gli 8 elementi: premia il cambio, non lo stesso elemento (Davide, 2026-12-24; vedi All-Out Attack e classi). *La domanda era:* Con mostri di un elemento solo e un posto per mostro nella coda del Focus, la sua serie dello stesso elemento è quasi impossibile: si ripensa dopo che le 8 linee sono nel gioco (Davide, 2026-12-03).
- [ ] Nomi ed effetti definitivi delle reazioni.
- [x] Come funzionano le evoluzioni nel gioco: decise il 2026-12-02 (vedi I mostri).
- [x] Il nuovo roster: per ora le 8 linee a un elemento, con le schede fatte in `MOSTRI.md` (2026-12-03); le 8 linee a due elementi del secondo giro arriveranno più avanti (Davide, 2026-12-03).
- [x] Quando entrano nel gioco il roster nuovo, i livelli dei mostri, l'evoluzione, le 4 tecniche e la ruota a due livelli: **prima del gate della fase 2**, che si gioca con le 8 linee nuove (Davide, 2026-12-03: all'inizio aveva deciso "dopo il gate, giocato con i 6 mostri di oggi", poi ha riscritto il gate; vedi la tabella del piano). Prima di scrivere codice, un piano a passi da approvare.
- [x] I gate della fase 3 parlano dei 6 mostri: con il roster nuovo diventano 8? Sì: gli 8 mostri in tutti e 3 gli stadi (Davide, 2026-12-03).
- [x] Le quote delle carte di un mostro: decise il 2026-12-04 (vedi Level-up e `MOSSE.md`, sezione 5).
- [ ] Come si vede negli sprite un secondo elemento preso evolvendo.
- [x] Roster da 8 o da 16 linee: per ora le 8 a un elemento, le altre 8 più avanti (Davide, 2026-12-03).
- [x] Com'è il boss: un duello a turni in una schermata a parte (Davide, 2026-12-19; vedi Il boss: duello a turni).
- [ ] Il duello col boss, da giudicare giocando: se gli interventi piacciono e se la difficoltà è giusta con 2, 3 e 4 mostri; gli abbinamenti reazione-effetto; cosa della partita deve ancora passare nel duello (regole delle classi, passive, alterazioni, carte); se dopo il duello si torna a una partita nuova con la stessa squadra o alla scelta della squadra; quale boss vero, al posto di quello di prova.
- [ ] Lo scheletro nuovo del duello (Davide, 2026-12-24): i punti aperti sono in Il boss: duello a turni, "Lo scheletro nuovo del duello".
- [ ] I colpi legati, da giudicare giocando: se si apre il Focus per provare una combinazione, e se la stessa coda in ordine diverso dà risultati diversi che si vedono; numeri, suoni e colori sono segnaposto.

## Decisioni prese durante lo sviluppo

Scelte fatte da Davide mentre il prototipo veniva costruito, che completano o correggono le sezioni sopra. Le modifiche al Sistema Focus sono già scritte al loro posto.

**Fase 0 (2026-12-01):**

- Con il tempo rallentato rallenta anche il domatore; a Focus aperto sta fermo.
- I nemici si spingono leggermente tra loro invece di sovrapporsi.
- Il Golem si mette tra il domatore e il nemico più vicino, ma non blocca fisicamente i nemici.
- A 0 HP compare "KO" e il tasto R fa ricominciare.
- Comportamenti nelle zone: il Golem sta a 1,5 unità dal domatore; la Salamandra attraversa il Campo da un lato all'altro cambiando altezza, senza entrare nell'Attorno; la Kitsune corre al centro della fascia del Perimetro e ricontrolla ogni secondo qual è il lato con più nemici.
- Aspetto segnaposto dei mostri: sfera del colore del primo tipo, anello del secondo, alone bianco a terra.

**Fase 1 (2026-12-01):**

- Focus a interruttore, costo di 25 Focus per tecnica confermata, coda che resta aperta: vedi Sistema Focus.
- Danno e ricarica delle prime sei tecniche (valori di partenza):

| Tecnica | Mostro | Danno | Ricarica |
| --- | --- | --- | --- |
| Colata | Salamandra | 8 al passaggio, poi 4 al secondo sul terreno ardente | 8 s |
| Eruzione | Salamandra | 14 | 10 s |
| Scatto di volpe | Kitsune | 16 | 6 s |
| Inganno | Kitsune | nessuno | 12 s |
| Frana | Golem | 12 | 9 s |
| Corteccia | Golem | nessuno | 12 s |

- Lo scudo di Corteccia blocca tutto il danno al domatore per 3 s.
- Run di prova della fase 1: 5 minuti, nemici tutti uguali che nascono da 1,5 a 6 al secondo, mai più di 300 vivi, senza boss.
- Nella fase 2 ogni mostro avrà il suo attacco base, come nella tabella del roster: nelle fasi 0 e 1 sparano tutti lo stesso proiettile.

**Fase 2 (2026-12-01):**

- I 4 tipi in ciclo diventano 8 elementi con debolezze scelte a mano, resistenze a specchio e reazioni: vedi Elementi, debolezze e reazioni. Nel codice arriva con un passo dedicato, prima delle classi (fatto: passo 9 della fase 2, 2026-12-01).
- I tratti di coppia sono assorbiti dalle reazioni; la quota del 25% delle carte di level-up potenzia le reazioni.
- Ambientazione e stile sono descritti in `AMBIENTAZIONE.md`.
- Eccezione al piano approvata da Davide: lo script di post-processing degli sprite e la proposta di palette sono stati anticipati dalla fase 3. Gli sprite sono nel gioco come segnaposto: Salamandra furetto, Kitsune furetto evoluto, Ondina medusa, Kappa medusa evoluta, Golem talpa, Driade talpa evoluta; gli sciami di Fuoco, Acqua e Terra usano le versioni corrotte di furetto, medusa e talpa. Gli altri nemici restano dischi colorati.

**Mostri (2026-12-02):**

- Definito che cos'è un mostro: niente HP (cambiato il 2026-12-19: vedi "Vita dei mostri"), 6 statistiche, livello ed esperienza per mostro con profilo di crescita, fino a 4 tecniche, passive scelte a inizio run e a ogni evoluzione, evoluzione in un modo diverso per ogni mostro, secondo elemento che può arrivare evolvendo. Vedi I mostri.
- Il roster diventa quello delle 8 linee evolutive; il tratto firma diventa una passiva; le tecniche si lanciano solo dal Focus, con una ruota a due livelli.

**Nemici e colpi (2026-12-02):**

- I nemici non fanno più danno continuo mentre toccano il domatore. Arrivati a toccarlo si fermano, aspettano un attimo e poi danno un colpo singolo ogni tot secondi. Se smettono di toccarlo, al prossimo arrivo aspettano di nuovo. Numeri segnaposto, per ogni nemico in `data/enemies/`: 2 di danno a colpo, un colpo al secondo, 0,4 secondi prima del primo (in media lo stesso danno di prima).
- Gli sprite hanno un solo disegno e li anima il codice: respiro da fermi, saltello in cammino, un gonfiarsi quando attaccano, un lampo quando vengono colpiti (bianco i nemici, rosso il domatore). Riferimento indicato da Davide: *Batomon Showdown*. Numeri in `data/config/sprite_anim.tres`.

**Mostri (2026-12-03):**

- I colpi che volano (gli aghi del colibrì, la scintilla che rimbalza del lemure, ogni colpo dei proiettili) sanno chi li ha sparati: il colpo finale dà l'esperienza a quel mostro, i colpi mettono gli stati della tecnica o dell'attacco e contano per le imprese dell'evoluzione, come tutti gli altri. Da qui la passiva Preda del colibrì funziona.
- Tasso, stadio 2: resta l'impresa dei 50 nemici terrorizzati, con un livello di riserva: se non ci arriva, evolve comunque al livello 6.
- Tagliola della tartaruga: il nemico preso resta inchiodato finché la tagliola lo tiene. Non si muove, e niente lo sposta: né la folla degli altri nemici, né le altre spinte dell'orda, né le spinte delle tecniche dei mostri.
**Focus alla Persona (2026-12-03):**

- Camera che si avvicina e si abbassa sul mostro scelto, anteprima più chiara, cut-in alla chiusura e raffica inquadrata: vedi Sistema Focus, "Presentazione alla Persona".
- La regola "camera fissa" diventa "la camera non ruota mai in orizzontale": in Focus si abbassa e gli sprite seguono la sua inclinazione.
- **Camera più in 3/4 (Davide, 2026-12-03):** la vista normale di gioco scende da 55° a 45°, scelta da lui su un confronto tra 55°, 45°, 38° e 30°. Le altre inclinazioni restano com'erano: 38° in Focus, 46° mentre si mira, 48° nella raffica.
- La ruota a due livelli (prima il mostro, poi la tecnica) è nel codice, sul lato destro dello schermo. Scelta una tecnica e confermata, la ruota torna ai mostri sul prossimo senza tecnica in coda. *Sostituita lo stesso giorno dalla lista in stile Octopath con la striscia della coda (vedi Sistema Focus, "Il menu del Focus"); scelte di Davide: lista, subito sulle tecniche, W/S e rotella, tasti Q E R F, striscia della coda. Invio conferma perché E è la seconda tecnica.*
- Il mostro scelto in Focus ha un contorno luminoso e le particelle del suo elemento (scelte di Davide tra quattro effetti proposti).
- Il tempo in Focus scende al 10% invece del 15%.
- **Pathos del Focus (Davide, 2026-12-04):** bande nere, entrata con onda e colori freddi, annuncio, cut-in teatrali, fotogramma d'impatto, scossa e zoom, scritte sui colpi, finale enfatizzato, caselle dei mostri via in Focus, suoni (fatti dal codice; dal 2026-12-04 solo quelli, vedi sopra): vedi "Pathos" nel Sistema Focus. Il ritorno dopo il finale è più calmo (`return_speed`), come chiesto con il finale enfatizzato.
- **Raffica un colpo alla volta (Davide, 2026-12-04):** la camera segue ogni colpo invece di inquadrarli tutti insieme; colpi a 0,7 s invece di 0,25 s; colpo fermo a ogni impatto; contorno su chi lancia. Il ritorno alla vista normale resta com'era. Numeri in `data/config/camera.tres` (`shot_hold_seconds`, `burst_hold_seconds`), `squad.tres` (`launch_interval`), `time.tres` (`hit_stop_seconds`, `hit_stop_speed`), `focus_glow.tres` (`launch_seconds`).
- Veste in stile Octopath Traveler: filtro HD-2D sempre attivo (più forte in Focus), scintillii, ornamenti dorati su ruota, riquadro e cut-in. Carattere di oggi, nessun carattere nuovo.
- **Veste Elettrico (Davide, 2026-12-19):** *(Dal 2026-12-28 resta solo nel duello: vedi Interfaccia: lo smalto.)* prende il posto della veste Octopath nel Focus (lista, mira, coda, presentazione, raffica); vedi Sistema Focus, "Veste Elettrico". Approvata da Davide dopo averla vista ("mi piace, vai avanti con le altre schermate"): lo stesso giorno è passata anche al resto dell'interfaccia (HUD, élite, carte del level-up, mossa da imparare, scelta della squadra, evoluzione, patto). Tolti gli stili di presentazione scartati (uno alla volta, a fasce oblique, ritratti a lato).
- Tolto dal codice il lancio diretto con i tasti 1-6, come già deciso il 2026-12-02; le caselle in basso non mostrano più i tasti.
- **Patto a gioco fermo (Davide, 2026-12-04):** mentre la scelta del patto è aperta il gioco è fermo, compreso il conto alla rovescia dell'élite a terra; rifiutando, l'élite resta a terra col tempo che gli restava. Vedi Orda, élite e patto.

**Boss (2026-12-19/21):**

- Il boss non è più un élite nell'arena: è un duello a turni in una schermata a parte, col boss da solo; nel suo turno ci si difende con un tasto a tempo (Davide, 2026-12-19; dal 2026-12-23 con gli interventi, vedi sotto; dal 2026-12-29 niente tasto, mai). Vedi Il boss: duello a turni.
- Il progetto del duello (`PIANO_BOSS.md`) approvato da Davide il 2026-12-19; costruito nei passi D1-D5. Scelte prese da Claude durante la costruzione, tutte segnaposto: due tasti in difesa (parata e schivata), un errore costa solo quel colpo, contrattacco, Squilibrio da 5 che si allunga, abbinamenti reazione-effetto, sei famiglie delle mosse, Focus come moneta, vita del boss di prova.
- **Ogni mossa funziona in due modi (Davide, 2026-12-21/22):** una versione per l'orda e una per il duello, per tutte le 90 mosse, che sfruttano gli stati e le meccaniche delle linee; nel duello si sceglie anche chi agisce. Vedi Il boss: duello a turni.
- **La regia del duello (Davide, 2026-12-22):** la camera del duello "mi sembra molto noiosa"; voleva più movimento, più pathos, un layout "un po' alla Persona 5 ma mantenendo lo stile del gioco", una distanza chiara fra squadra e boss e il domatore visibile. Progetto approvato in `PIANO_REGIA_DUELLO.md`, passi G1-G6. Regole e numeri del duello non cambiano. Vedi Il boss: duello a turni, "La regia". Il disegno del domatore è una sagoma provvisoria.
- **Il domatore agisce nel duello (Davide, 2026-12-23):** "vorrei che anche il domatore potesse fare qualcosa": un ordine per giro, uno diverso per ogni classe. Scelte di Claude da confermare: il turno passa da solo se nessun ordine serve; "Tutti insieme" a +50% e boss a 2000 di vita, dalle misure. "Stesso elemento" era debole: dal 2026-12-23 la mossa che lo usa non costa Focus (approvato da Davide).
- **Interventi al posto del tasto a tempo (Davide, 2026-12-23):** il boss "tende a far fuori per primo i mostri", e a difenderli sono le mosse dei compagni; "non voglio i qte sui mostri, al massimo raramente sul domatore per evitare di venir obliterato". Cambia tre decisioni di prima: un attacco su tre sui mostri (2026-12-19) diventa tre su quattro; il tasto a tempo per ogni colpo (2026-12-19) resta solo sul domatore, per l'ultima salvezza e l'attacco speciale; il KO "raro ma possibile" (2026-12-21) vale ancora nella partita, nel duello è più frequente per chi si difende male. Scelte di Claude da confermare: i numeri, l'attacco speciale, la forza del boss secondo quanti mostri ci sono (4, 7, 10). Vedi Il boss: duello a turni, "Gli interventi". *Dal 2026-12-29 il tasto è tolto anche sul domatore: "togli il tasto ovunque".*
- Dalla partita si arriva al duello con un cambio di scena; dopo il duello si riparte con una partita nuova e la stessa squadra.

**Mosse (2026-12-03):**

- Modello misto: 2 mosse firma per linea (nate dallo sprite, sblocco deciso linea per linea), tutte le altre dai cataloghi dell'elemento e del corpo. 4 mosse in battaglia; almeno 2 scelte a inizio run; le altre si imparano col livello, con obiettivi secondari o con una carta; con i posti pieni la nuova sostituisce una mossa a scelta o si rifiuta; le carte potenziano e personalizzano le mosse. Il gioco finito avrà circa 50 linee evolutive complete. Sostituisce la regola delle 4 tecniche fisse, una per stadio. Metodo in `MOSSE.md`; le 8 schede di `MOSTRI.md` sono da rileggere con questo metodo.
- Le firme delle 8 linee (2 per linea, con lo stadio in cui si sbloccano) e dove vanno le altre tecniche: `MOSSE.md`, sezione 7. Il lemure ha due firme nuove sulla coda-batteria, Scarica e Parafulmine (nomi provvisori).
- Nel codice le 8 linee sono entrate (2026-12-03) con le 4 tecniche fisse delle schede di prima. *Il metodo delle mosse è nel gioco dal piano delle mosse (`PIANO_MOSSE.md`, passi M1-M35, 2026-12-04/05): firme, cataloghi, mosse a livello, da obiettivo e da carta, potenziamenti e alterazioni, le 8 meccaniche, gli stati nuovi e le 28 reazioni.*
- Ogni linea ha una **meccanica** sua, che le due firme usano: furetto l'ardore, medusa la medusa immortale, talpa sotto e sopra, lumaca i rovi che crescono, colibrì il battito, lemure la batteria, tartaruga l'esca, tasso la fame. Vedi `MOSSE.md`, sezione 8.

**Elementi e stati (2026-12-03):**

- Reazioni riscritte: tutte le 28 coppie reagiscono, Corruzione compresa (a doppio taglio); una reazione è ciò che nessuno dei due elementi sa fare da solo; niente eliminazioni in un colpo, solo percentuali di vita massima e soglie piccole, indebolite sugli élite. Vedi Reazioni.
- Gli elementi hanno un significato: ogni elemento è un modo di attraversare il tempo restando sé stessi; ognuno ha il suo tempo e il suo ruolo. Vedi Elementi, "Cosa sono gli elementi".
- Stati ripensati da capo: uno per elemento, dati solo dalle tecniche; stordito e terrorizzato sono delle mosse di controllo; tolti sanguinamento e bloccato. Vedi Elementi, "Stati".
- Acqua debole a Fulmine e Terra (non più alla Natura). Niente Ghiaccio. Le reazioni sono riscritte (vedi sopra).
- **Vita dei mostri (Davide, 2026-12-19):** i mostri hanno Vita, Difesa e Difesa magica; li colpiscono solo élite e boss (nell'area dei loro attacchi e, un attacco su tre, scegliendo il mostro che ha fatto loro più danno), con debolezze e resistenze; KO di 10 s nell'arena (subito in piedi se il domatore gli sta vicino), KO fino a una cura nel duello; tre KO = partita persa; la medusa allo stadio 3 salva anche sé stessa. Prende il posto della regola "i mostri non hanno HP" del 2026-12-02. Vedi I mostri, "Vita dei mostri", e `PIANO_BOSS.md`.
- **Numeri della vita dei mostri (Davide, 2026-12-21):** dopo la prova generale (nessun KO in una partita intera) il KO deve essere **raro**: capita se un mostro fa da bersaglio a un élite a lungo. Difesa alla League of Legends (danno x100/(100 + punti), 20 punti per valore, niente tetto) al posto del 10% a punto col tetto del 75%; meno vita (40/55/70/90/110 per valore, prima 60/80/100/130/160); niente rigenerazione con un élite vivo in campo, e dopo, 1% al secondo dopo 10 s senza colpi (prima 4% dopo 5 s). Il duello resta com'è (i colpi del boss sui mostri non cambiano; vita e difese arrivano dalla partita, quindi un po' più basse anche lì).
- **Mostri per classe e riserva (Davide, 2026-12-21):** la classe decide quanti mostri si portano in campo (allora Stratega 3, Cacciatore 2, Specialista 4; dal 2026-12-26 Stratega 4 e Specialista 3); i mostri del patto vanno in una riserva di 2 posti e si scambiano nel Focus, invece di sostituire per sempre un mostro. Vedi All-Out Attack e classi, e Orda, élite e patto, "La riserva". Piano in `PIANO_RISERVA.md`. Mappa 3D e camera libera vengono dopo, da una scena di prova.
- **HUD a striscia e radar (Davide, 2026-12-21):** *(Sostituito il 2026-12-28 dallo smalto; Tab resta.)* "lo schermo basso è troppo occupato". Al posto delle tre caselle alte (un terzo dello schermo, sotto il domatore) c'è una **striscia bassa al centro**: per ogni mostro faccina, tasto e nome, livello con la percentuale, vita e meccanica della linea coi loro numeri, e un tassello per mossa (acceso = pronta, altrimenti i secondi che mancano). Sotto: vita del domatore, Focus ed esperienza della squadra, coi numeri. I dettagli (passiva, "Evolve: …", obiettivo della prossima mossa, nomi delle mosse, pallini dei potenziamenti) compaiono tenendo premuto **Tab**; in Focus e nella raffica la striscia va via come prima. In alto a sinistra una **minimappa a radar**: domatore al centro, nord in alto, l'orda a puntini, gli élite vivi (freccia sul bordo se lontani), gli élite a terra per il patto, il campo inquadrato dalla camera e il bordo dell'arena; sotto, quanti nemici e quanti élite. Non mostra i mostri né i frammenti (scelta di Davide). Scelte di Claude approvate col progetto: il tasto Tab, la vita del domatore nell'HUD, l'esperienza in giallo, la posizione del radar, il conteggio. Raggio e misure del radar sono segnaposto (`data/config/minimap.tres`).
- **Due spicchi negli angoli in basso (Davide, 2026-12-24):** "vorrei che ci fossero come due cerchi ai lati dello schermo, uno contenente hp domatore e focus disponibile, l'altro invece mostri di riserva". Scelte di Davide: domatore a destra e riserva a sinistra; al centro, sotto le caselle dei mostri, resta solo l'esperienza; a riserva vuota si vedono i due posti vuoti; forma dell'esempio "A" fra tre (quarti di cerchio con gli archi lungo il bordo; le altre erano le sfere intere e il ventaglio a fette). Proposte di Claude dette a Davide con gli esempi: nel Focus lo spicchio del domatore resta acceso e quello della riserva sparisce; la riserva mostra il ritratto e non il nome.
- **Schermo pulito nel Focus e nella raffica (Davide, 2026-12-26):** "durante focus e raffica molto hud rimane visibile, non va bene". **Nella raffica si vede solo la scena**: il nome della mossa e le scritte sui colpi (comprese le tacche appena fatte sul gigante). **Nel Focus** resta solo quello che serve per scegliere e mirare: lista delle mosse, costellazione, righe della mira e lo spicchio del domatore, che dice quanto Focus c'è da spendere (proposta di Claude, confermata da Davide lo stesso giorno: "Va bene"). Radar, orologio, All-Out, esperienza, caselle dei mostri, riserva, avvisi e cartelli della brughiera spariscono e tornano quando la telecamera è di nuovo classica. Scelte di Claude: la serie dello Specialista e il raddoppio dopo l'All-Out si leggono nel Focus solo quando ci sono; un annuncio arrivato mentre tutto è nascosto aspetta e si legge dopo; le barrette sopra élite e mostri feriti restano, perché stanno sul campo.
- **Schermate di scelta (Davide, 2026-12-22):** dopo l'HUD a striscia, le schermate in cui si sceglie (carte del level-up, mossa da imparare, presentazione della costellazione, evoluzione, patto, scelta della squadra) si rifanno con regole comuni: più numeri (ogni scelta dice il valore **prima → dopo**, non solo la percentuale), meno ingombro, più ordine (una scheda fatta sempre uguale, testo che non esce mai dal bordo), più spettacolo (fascia col titolo, schede che entrano una alla volta, quella scelta lampeggia). Le regole del gioco non cambiano. Fatte le **carte del level-up** (2026-12-22): fascia "LIVELLO N", carte più basse, la striscia dei mostri resta accesa sotto mentre si sceglie. Le altre schermate seguono, una alla volta, ognuna con un esempio approvato prima.
- **Stile "Manifesto" per le schermate di scelta (Davide, 2026-12-22):** *(Sostituito il 2026-12-28 dallo smalto.)* viste le schermate rifatte, "è la strada giusta però mi sembra ancora un po' povero": vuole disposizioni e forme nuove, "un aspetto più moderno e meno standard, più particolare, più stiloso", e più scena e creatura. Fra tre stili proposti (Tagli, Costellazione, Manifesto) ha scelto **Manifesto** ("per ora di restare per C"): metà schermo è un **poster** del colore della scelta in evidenza, tagliato in diagonale, con la creatura grande ritagliata come un adesivo, il suo nome e la frase intera; le scelte sono **fasce larghe a scalare** sulla destra, col tasto grande, il titolo e il foglietto bianco coi numeri "prima ▶ dopo"; passando col mouse su una fascia il poster mostra a chi va. Vale per tutte le schermate di scelta, anche quelle già rifatte. Caratteri, colori e regole del gioco non cambiano. Gli altri due stili restano come idee (gli sono piaciuti tutti).
- **Telecamera libera (Davide, 2026-12-22):** il mouse gira la telecamera tutto attorno al domatore e ne cambia di poco l'inclinazione (35-50°; dal 2026-12-26 20-70° in brughiera e arena, deciso da Davide, mentre il canyon resta a 35-50°; guardare più in basso o più dall'alto non cambia dove nascono i nemici né chi prende l'All-Out); WASD segue lo sguardo. Il cursore è nascosto mentre si gioca e torna nel Focus e nelle schermate in cui si sceglie. Focus e raffica tengono l'angolo in cui si stava guardando: la rotazione automatica di 20° è spenta. T passa a "gira solo col tasto destro", Esc libera il cursore. Il seguito (zone rotonde, colline dolci) è in `docs/PIANO_RILIEVO.md`. All'avvio gira **sempre** col mouse (scelto da Davide il 2026-12-22); T passa a "solo col tasto destro".
- **Colline (Davide, 2026-12-22: "Colline sì, le voglio", "Metti le colline"):** l'arena ha colline dolci, alte fino a 3 e mai più ripide di 30°, su una sola mappa disegnata a mano, con la partenza in una radura piatta. L'altezza si vede e basta: stessa velocità, stessi danni, stesse distanze, niente salto. Niente altopiani né pareti, così l'orda raggiunge sempre il domatore. La disposizione è una proposta di Claude, da ritoccare. Vedi `PIANO_RILIEVO.md`.
- **Colpi legati (Davide, 2026-12-22):** il Focus gli sembrava un rallentamento quasi inutile; voleva un motivo per mettersi lì a decidere i colpi, che non fosse solo un numero più grande. I nemici presi da un colpo della raffica restano legati e il colpo dopo arriva a tutti; ogni mossa ha un carattere che vale secondo il posto in coda; le gemme, prese dalle carte del level-up, cambiano le regole di una mossa. Scartate da lui le ricette da imparare a memoria e le regole per una mossa sola. Costruito in nove passi, nel gioco dal 2026-12-23. Scelte di Claude durante la costruzione: la mossa dopo aspetta che Perno abbia finito di tirare; Prestito spezza anche se non colpisce; il numero accanto alla coda è una stima. Vedi Sistema Focus, "I colpi legati", e Level-up.

**Mappe (2026-12-22):**

- *Nota di Claude (2026-12-22), non una decisione: questa voce e la voce "Colline" qui sopra sono state decise lo stesso giorno in due sessioni che non sapevano l'una dell'altra. Sugli ostacoli che nessuno attraversa dicono cose diverse (qui "pochi ostacoli veri", là "niente altopiani né pareti, così l'orda raggiunge sempre il domatore"): la questione è aperta e la decide Davide.*
- Il campo diventa un luogo vero in 3D, con altezze e dislivelli, coerente col suo ambiente e fatto con cura (Davide, 2026-12-22). Il progetto (`PIANO_MAPPE.md`) è approvato da Davide; si costruisce nei passi M0-M7.
- I dislivelli contano poco: pendii dolci che si salgono liberamente, più pochi ostacoli veri che nessuno attraversa (Davide, 2026-12-22).
- Un bioma solo per primo, finito del tutto: il **canyon**; gli altri solo dopo che questo convince. Si parte adesso, anche se la fase 3 è aperta. Nemici e regole della partita restano quelli di oggi (Davide, 2026-12-22).
- Le rocce alte fermano solo i proiettili; le tecniche ad area passano (Davide, 2026-12-22).
- Chi vola o fluttua passa sopra l'acqua, ma gira attorno alle rocce (Davide, 2026-12-22).
- Piante e oggetti li prova a disegnare Claude col codice, e li giudica Davide (Davide, 2026-12-22).
- La mappa è un file di dati che ogni sistema riceve e legge, non un sistema a cui fare domande (Davide, 2026-12-22).
- Proposte di Claude contenute nel progetto, da controllare e correggere se non vanno: mappa disegnata a mano e sempre uguale, non generata a caso; campo più raccolto, circa 140×140 invece di 200×200; i mostri della squadra raggiungono il loro posto con un salto, anche oltre il torrente (gli ostacoli contano per il domatore e per l'orda, poco per la squadra); chi è dietro una roccia si vede come sagoma; luce da sinistra e da dietro, con le pareti rivolte alla camera in penombra; nessuna regola nuova per i nemici lasciati indietro finché i numeri non dicono che serve; fino all'ultimo passo la partita vera resta quella di oggi.
- **La raffica da guardare (Davide, 2026-12-23):** durante Focus, raffica e All-Out non si apre nessuna schermata, e nella raffica la camera è già sul bersaglio quando il colpo cade; vedi Sistema Focus, "Raffica, un colpo alla volta". Approvata da Davide ("Unisci la raffica"). I tempi sono segnaposto, in `data/config/time.tres` e `camera.tres`.
- **Lo scheletro nuovo del duello (Davide, 2026-12-24):** 3 PA a round, gli stessi per mostri e ordini (l'All-Out non ne costa), chi prepara non chiude, reazioni come sono, guardia a metà forza per chi ha già agito, reazione del domatore se non ha dato ordini; vedi Il boss: duello a turni. Nel gioco dal 2026-12-25 le tre azioni, "chi prepara non chiude" e la guardia; la reazione del domatore no.
- **Il round e le tre classi (Davide, 2026-12-24, "Approvo il progetto"):** 3 azioni per tutte le classi, ogni mostro una volta sola a round. Cacciatore con 2 mostri (più danno a chi è a terra), Specialista con 3 (più danno a chi rientra), Stratega con 4 (colpo finale più forte se i compagni l'hanno preparato). Progetto, proposte di Claude e passi S1-S6 in `PIANO_CLASSI.md`. Nella partita e nel duello dal 2026-12-26.
- **Classi e posti (Davide, 2026-12-24):** via il danno per classe, in tutto il gioco; i bonus delle classi si ripensano più avanti. Nella brughiera ogni classe può trovare un posto in più, fino a 4 in campo e 6 in tutto; le tre creature offerte si cambiano una volta a partita. Lì chi porta 4 mostri parte con un posto solo in riserva (4+1), così anche lui ne ha uno da trovare (proposta di Claude, confermata da Davide: "Va bene un posto solo"); allora era lo Specialista, dal 2026-12-26 è lo Stratega.
- **Gli ostacoli della brughiera (Davide, 2026-12-22, "Sì, così reggono"; costruiti il 2026-12-24):** ogni roccaforte ha dentro un ostacolo della corruzione; lo rompe un mostro dell'elemento giusto, in campo o in riserva, e per tutta la battaglia l'arena cambia e i nemici normali hanno il 25% di vita in meno (confermato da Davide il 2026-12-24, viste le misure). Mai obbligatorio, e niente ingressi laterali. I quattro tipi: Rovi (Fuoco, Natura), Rupe (Terra, Metallo), Palude di miasmi (Acqua, Aria) e Pietra con l'occhio (Fulmine, Corruzione); ogni partita li ha tutti, più uno doppio. Regole e proposte di Claude in `docs/PIANO_OSTACOLI.md`.
- **La creatura rara della brughiera (Davide, 2026-12-24):** è un evento del primo atto; attraversa la mappa di corsa e va messa a terra prima che esca ("Metterla a terra"). Il premio è il patto con la passiva a scelta fra tutte quelle della sua linea; dal 2026-12-27 sono tre, ed è l'unico modo di avere quella nascosta (prima: "Una fra tutte e 6, resta"). Regole e proposte di Claude in `docs/superpowers/plans/2026-12-24-brughiera-d3.md`.
- **Il Colosso della brughiera (Davide, 2026-12-24):** è un evento del secondo atto, un élite enorme che marcia con 100 nemici verso una roccaforte libera. "Marcia e basta": non insegue il domatore, cammina e ogni tanto pesta a terra attorno a sé; mandarlo in Squilibrio lo ferma; la scorta invece attacca. Il premio è il patto, e la creatura "arriva allo stadio 3", con una passiva di quello stadio a scelta fra due. Se arriva, la roccaforte ricade con 300 nemici e lui ne è il guardiano, con la vita che gli è rimasta: per riprenderla bisogna "batterli e battere lui", e il patto si può ancora fare. Regole e proposte di Claude in `docs/superpowers/plans/2026-12-24-brughiera-d4.md`.
- **L'ultimo schieramento della brughiera (Davide, 2026-12-24):** è un evento del terzo atto; per due minuti tutti gli eserciti escono e si mettono davanti alla tana. I guardiani "restano, da soli": si entra nella roccaforte vuota, il guardiano esce subito senza esercito e battuto lui è libera, con premio, cimelio e patto come sempre. Dell'esercito di una roccaforte liberata così "metà si perde, metà scappa" e rinforza le altre, come nella Nebbia. Regole e proposte di Claude in `docs/superpowers/plans/2026-12-24-brughiera-d5.md`.
- **La guerra fra corrotti della brughiera (Davide, 2026-12-24):** è un evento del terzo atto; due roccaforti si attaccano a metà strada. Se il domatore entra nella mischia "ti attaccano tutti e due": smettono di combattersi e si girano contro di lui, e più si aspetta meno se ne trovano. I due guardiani stanno "in mezzo, si azzuffano": si vedono combattere, poi tornano a casa feriti e lì si ritrovano con la vita che gli è rimasta. Regole e proposte di Claude in `docs/superpowers/plans/2026-12-24-brughiera-d6.md`.
- **Il quarto che cambia della brughiera (Davide, 2026-12-24):** a ogni partita un quarto della mappa ha colori, piante e una regola diversi (Ginestra in fiore, Incendio, Allagato, Infestato). Nell'infestato raddoppia "il premio di ognuna" delle attività. L'incendio brucia "anche i mostri": è un'eccezione alla regola che li feriscono solo élite e boss, vale solo lì, e ci possono andare a terra. Cosa vuol dire "bagnati" nell'allagato l'ha lasciato decidere a Claude. Regole e proposte di Claude in `docs/superpowers/plans/2026-12-24-brughiera-d7.md`.
- **I passaggi "Vai tu!" della brughiera (Davide, 2026-12-24):** due per partita, in giro per la mappa. Un mostro adatto (piccolo, grosso, o che vola) va da solo e torna dopo 15 secondi con una cura, una carta o una mossa scordata. Se più mostri possono andare, parte prima chi è in riserva. Se ne è andato uno del campo e gli altri cadono tutti, torna di corsa: niente premio, il passaggio resta lì, la partita va avanti. Dettagli in `docs/PIANO_OSTACOLI.md`, sezioni 4 e 11.
- **La brughiera è la partita vera (Davide, 2026-12-24):** "Ho provato la brughiera e mi piace". Il gioco si apre lì; l'arena da 10 minuti resta come prova, dal tasto V. Per la musica del galoppo "al momento non mi interessa". Piano in `docs/PIANO_PARTITA_VERA.md`.
- **Tre boss nuovi (Davide, 2026-12-24):** oltre a Rampasso, **Lombrico** (Fulmine e Terra), **Squalo** (Metallo e Acqua) e **Sfinge** (Terra e Aria), ognuno con la creatura del terzo stadio della sua linea. A ogni partita se ne incontra uno. Progetto in `PIANO_BOSS_SORTEGGIO.md`, approvato da Davide il 2026-12-25 ("Approvo i boss"): sorteggio dal codice della partita, le roccaforti lo svelano, una regola a testa. Dal 2026-12-25 il sorteggio è nel gioco ("Sì, fai il sorteggio"): nella brughiera ne esce uno per partita, mai uno a cui né il primo mostro né i cinque guardiani siano superefficaci. Dallo stesso giorno ognuno ha la sua regola ("Sì, fai le regole"): il Lombrico si carica, lo Squalo resta piantato, la Sfinge fa l'enigma; Rampasso non ne ha. Dal 2026-12-26 i quattro restano nei numeri, ma a schermo il boss è uno solo: vedi la voce qui sotto.
- **Gli altari dei cimeli (Davide, 2026-12-26):** battuto un guardiano "si alza una sorta di altare", lì "appaiono le 3 scelte", e fatta la scelta "l'oggetto compare sopra l'altare". Non scade: si sceglie quando si vuole, prima di entrare nella tana. Regole in `docs/superpowers/specs/2026-12-26-cimeli-3d-altare-design.md`.
- **Mosse, statistiche e crescita rifatte dalla base (Davide, 2026-12-25/26):** sette scheletri di mosse, dieci statistiche da 10 a 100 con l'Affinità, crescita decisa dalle mosse che si portano. Piano approvato il 2026-12-26 ("Massì fai tutto"): `PIANO_NUOVO_SISTEMA.md`. Dopo vengono curva dei livelli, archetipi, passive e mosse con due scheletri.
- **Il boss in 3D (Davide, 2026-12-26):** "L'ultimo domatore" prende il posto di tutti e quattro ("Al posto di tutti"). Sue le scelte: la massa generica nella gabbia, il mistero fino alla seconda roccaforte, la fine "Esce e svanisce", la presa, la spazzata su tutti, i quattro pugni a caso, niente disegni in pixel sui colpi del corpo. Regole in Il boss: duello a turni, "Chi è il boss" e "Gli attacchi del boss"; progetto e passi B1-B6 in `docs/superpowers/specs/2026-12-26-boss-3d-design.md`. Proposte di Claude, da confermare: mano rossa e mano verde, il nome "Manata", e contro i pugni l'aiuto va a chi ne prende di più.
- **Le passive nuove (Davide, 2026-12-27):** "le vorrei come le abilità su Pokémon, qualcuna peculiare, qualcuna comune", che tocchino le meccaniche (entrare e uscire, stati, debolezze) e non solo numeri. Una sola per mostro per tutta la partita, tre possibili a testa: approvate con "Sì, costruiscile". Regole in I mostri, "Passive"; elenco e passi in `PIANO_PASSIVE.md`.
- **Il tono del gioco (Davide, 2026-12-27):** alla domanda se volesse un gioco horror o un gioco d'azione cupo con boss horror ha scelto "Cupo con boss horror". Non cambia quello che era già deciso su orda, mostri e sfondi (`AMBIENTAZIONE.md`). Proposte di Claude su cosa vuol dire, da confermare: i boss possono spingere sull'orrore quanto serve; i mostri della squadra restano carini, perché è il contrasto a far funzionare i boss; la brughiera è cupa ma leggibile e bella da attraversare, non deve fare paura; il domatore è serio e minaccioso, mai spaventoso; per la pagina Steam, quando sarà il momento, "Dark Fantasy" fra le prime etichette e "Horror" al massimo fra le ultime.
- **Gli incastri fra stati e mosse (Davide, 2026-12-28):** "è ora di occuparci di tutti quegli effetti secondari, degli stati, delle reazioni, degli interventi". Ogni stato rende più forte un tipo di mossa: otto coppie, nell'orda, nel duello e in difesa. Regole in Mosse, statistiche e crescita, "Gli incastri fra stati e mosse".
- **Le difese che preparano (Davide, 2026-12-28):** un colpo in difesa fa reazione, e chi è rimasto fermo, difendendo, lascia il boss aperto per il turno dopo. Regole in Il boss: duello a turni, sugli interventi.
- **Le mosse a due scheletri, seconda serie (Davide, 2026-12-28):** otto mosse nuove, una per elemento, e cinque di oggi che non erano altro che un numero. Regole in Mosse, statistiche e crescita, "Le mosse a due scheletri, seconda serie".
- **I segni a terra dei colpi in arrivo (Davide, 2026-12-28):** scelti fra sei proposte viste in partita. Boss nella tana: buio a puntini, brace che avanza e crepe che si aprono, col bordo a crepa sottile. Élite: solo il buio e la brace, col bordo che è una luce sfumata. Trappole dei luoghi e fulmini: "qualcosa di più sobrio", un velo leggero. Il bordo "deve essere chiaro ma non per forza così marcato". Rosso se colpisce il domatore, verde se no. Misure, tempi e danni non cambiano; mira nel Focus e duello restano com'erano.
- **Lo smalto è lo stile dell'interfaccia (Davide, 2026-12-28):** provato e approvato un passo alla volta (S1-S7). Cambia due decisioni di prima: il radar passa da sinistra a destra, e la striscia bassa al centro non c'è più. Sue le scelte: la dose "in equilibrio", lo schermo che respira, il radar più grande, l'All-Out come barra gialla sotto il Focus, gli avvisi come notifiche che si possono chiudere, le parole grandi di smalto. Vedi Interfaccia: lo smalto.
- **I frutti che cambiano l'attacco base (Davide, 2026-12-28):** "tipo le lacrime di Isaac": ogni frutto dà una proprietà all'attacco base che il mostro ha già, e le proprietà si sommano; nel duello ha un altro effetto. Sono un'altra famiglia rispetto ai frutti delle MT: li mangia chiunque, si trovano solo sugli alberi, un mostro ne tiene 2, 3 e 3 secondo lo stadio. Eccezione alla regola degli stati: un frutto può farli dare anche all'attacco base (Pomodorosso, bruciatura). Reazioni e knockdown restano solo alle mosse. Progetto in `docs/superpowers/specs/2026-12-28-frutti-attacco-base-design.md`; nel gioco non c'è ancora niente.
- **Il Padrone, il secondo boss in 3D (Davide, 2026-12-28):** "Scene ok, mettilo", poi "colpi ok unisci". Prende il posto di Rampasso nel sorteggio della brughiera; nell'arena resta L'ultimo domatore. "Deve solo far paura": non imita il domatore. Regole in Il boss: duello a turni, "Il Padrone".
- **Il Coro, il terzo boss in 3D (Davide, 2026-12-29):** alla domanda se le voci vanno bene e se metterlo nella brughiera, "Sì fai pure". Prende il posto della Sfinge nel sorteggio. Le scene della tana per ora restano così: "saranno da rifare in un secondo momento". Regole in Il boss: duello a turni, "Il Coro".
