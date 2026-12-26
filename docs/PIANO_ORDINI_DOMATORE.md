# Il duello: gruppo, telecamera vicina e ordini del domatore

*Progetto e piano a passi, 2026-12-23. **Approvato da Davide lo stesso giorno** ("Approvo, parti da O1"), compreso l'ordine "Stesso elemento" dello Specialista. **Fatti O1, O2 e O3** (tutti il 2026-12-23): il piano è finito e aspetta il suo giudizio. Le richieste sono di Davide, la forma è la proposta di Claude; i dettagli che Davide non ha ancora visto sono segnati **(scelta mia)**. Tutti i numeri sono segnaposto e staranno nei file di dati.*

## 1. A cosa serve

Parole di Davide (2026-12-23):

- "volevo qualcosa più simile a Persona 5, cioè la telecamera deve andare vicino al mostro";
- "vorrei che anche il domatore potesse fare qualcosa, quindi magari la schermata rimane generica, poi a seconda di cosa si seleziona o su quali opzioni si va si muove anche la telecamera";
- "aggiusta però la posizione del gruppo, deve essere credibile e ben messa".

**È riuscito se** nella vista generale si capisce subito chi c'è e dove, se entrare su un mostro dà forza alla scelta, e se a ogni giro ti chiedi quale ordine dare.

**Non deve succedere** che la telecamera si muova così spesso da dare fastidio, che si perda un'informazione, o che ci sia un ordine sempre migliore degli altri.

**Non cambia:** le mosse, gli interventi, come si vince e come si perde. I mostri restano fermi ai loro posti.

## 2. Il gruppo

![Il gruppo con 2, 3 e 4 mostri](bozze/ordini_domatore/gruppo.jpg)

*Foto dal gioco coi posti nuovi. Il menu è provvisorio.*

Oggi i mostri sono in fila di sbieco, col domatore in mezzo e il primo mostro staccato; la telecamera è quasi a terra, quindi sembrano tutti su una riga. La regola nuova è una sola:

- **i mostri stanno ad arco davanti al domatore**, circa alla stessa distanza da lui, rivolti al boss;
- **il domatore è dietro di loro**, di spalle, un po' di lato perché non copra nessuno (nella foto la sciarpa tocca ancora il muso della tartaruga: si rifinisce al passo O1);
- la vista generale guarda **un po' più dall'alto**: si vede il terreno fra uno e l'altro, e la luna resta dietro al boss.

L'arco è lo stesso con 2, 3 e 4 mostri: si apre di più quando sono di più.

## 3. La telecamera

![La sequenza](bozze/ordini_domatore/sequenza.jpg)

**Nel tuo turno**

1. **Generale.** Si vedono tutti. **A / D** scorre chi può agire, domatore compreso, e la telecamera si sporge un po' verso di lui. A destra ci sono i nomi, con chi ha già agito in grigio.
2. **Invio: entra addosso** a chi hai scelto. Si vedono solo lui e il boss: gli altri spariscono in dissolvenza e tornano quando parte la mossa. **Col domatore no** (Davide, 2026-12-23: "vorrei che dalle schermate non sparissero proprio gli altri quando usi il domatore"): lui sta in primo piano e i mostri restano tutti in vista, nella scelta e nelle scene degli ordini.
3. **W / S** scorre le mosse. La telecamera si sposta **solo se cambia a chi serve la mossa**: resta su chi agisce se va sul boss, passa al compagno se è per lui, si allarga se è per tutti. Se il bersaglio si sceglie dopo ("su chi?"), segue la scelta.
4. **A / D da vicino** passa subito a un altro, con uno stacco veloce. **Esc** torna alla generale; dalla generale esce, come oggi **(scelta mia)**.
5. Dopo ogni azione si torna alla generale, col cursore sul prossimo che può agire: due volte Invio e si continua **(scelta mia)**.

**Nel turno del boss** non si passa dalla generale, per non spezzare il ritmo. La telecamera mostra chi è nel mirino, poi va addosso a chi può intervenire. Quando i colpi partono va su chi li prende e resta ferma, come adesso.

**Niente si perde.** Se chi è nel mirino non è inquadrato, l'occhio rosso si vede nella sua casella in basso. Vita, scudi e stati della squadra restano sempre nelle caselle.

**Cambiato costruendolo (O1, scelte di Claude).** Quando parte una mossa o un colpo tornano tutti, tranne chi starebbe davanti a chi agisce, davanti agli occhi del boss o sulla strada del colpo: senza, un compagno nascondeva la scena. Mentre scegli come intervenire Esc non fa niente: prima usciva dal duello. I posti nei dati sono un po' diversi da quelli della sezione 8.

## 4. Gli ordini del domatore

*(Dal 2026-12-25 vale il passo S1 di `PIANO_CLASSI.md`: un ordine costa una delle 3 azioni del giro, l'All-Out niente.)*

**Un ordine per giro, in più rispetto alle azioni dei mostri.** Si dà quando si vuole: prima, in mezzo o dopo.

| Ordine | Cosa fa | Numero di partenza |
| --- | --- | --- |
| **All-Out** | Quello di oggi: serve la carica piena, attacca tutta la squadra insieme e il turno finisce. **Q** resta la scorciatoia | come oggi |
| **Ordine di classe** | Cambia con la classe (tabella sotto) | |
| **Concentrati** | Il domatore recupera Focus | +20 Focus |
| **Soccorri** | Rialza un mostro KO a scelta, che può agire subito. **Una volta per duello** | un quarto della vita, come le cure |

- **L'All-Out usa l'ordine del giro (scelta mia):** se hai già dato un altro ordine, aspetta il giro dopo.
- **Quando i mostri hanno finito** e l'ordine non è stato dato, il turno non passa da solo: resta il cursore sul domatore, con la voce **"Passa al boss"** **(scelta mia)**. Se l'ordine è già dato, tocca al boss come oggi.
- Un ordine non è un attacco: non riempie la carica dell'All-Out, non lascia segni, non conta come azione di un mostro.
- Il domatore non dà ordini nel turno del boss.

**Gli ordini di classe.** Oggi nel duello le classi contano solo per quanti mostri portano. Qui torna il loro stile.

| Classe | Ordine | Cosa fa |
| --- | --- | --- |
| **Cacciatore** (2 mostri) | **Punta il debole** | In questo giro, il prossimo colpo su una debolezza riempie una tacca di Squilibrio in più |
| **Stratega** (3 mostri) | **Tutti insieme** | Se in questo giro agiscono tutti i mostri in piedi, l'ultima mossa fa +50% (era +30%: alzato al passo O3) |
| **Specialista** (4 mostri) | **Stesso elemento** | La prossima mossa non costa Focus (aggiunto il 2026-12-23), prende l'elemento di quella appena fatta e fa +20% |

*(Dal 2026-12-26 lo Specialista ha 3 mostri e lo Stratega 4, e un ordine costa una delle 3 azioni: "Tutti insieme" per ora non c'è. Gli ordini si rifanno più avanti, `PIANO_CLASSI.md`.)*

**Lo Specialista è diverso da come te l'avevo detto.** In chat avevo proposto "le mosse dello stesso elemento crescono una dopo l'altra". Guardando i dati non funziona: le otto linee hanno un elemento ciascuna e quasi tutte le loro mosse sono di quello, quindi quattro mostri diversi non farebbero mai una serie. È lo stesso problema che `DESIGN.md` segna già come aperto per la partita. Con "Stesso elemento" la serie la crea il domatore: se il primo ha colpito una debolezza, la colpisce anche il secondo. In cambio non scatta la reazione. Serve che qualcuno abbia già agito in quel giro.

**Come si legge.** La carta dell'ordine dice già cosa succederà: quanto Focus torna, chi si rialza e con quanta vita, quale mossa avrà il bonus. Le mosse che ne approfittano mostrano il danno già giusto. Finché l'ordine è attivo, una scritta sta vicino alla casella del domatore.

**Fuori da questo progetto:** "Cambia mostro" con la riserva (oggi al duello entra solo chi è in campo a 10:00: è una regola di Davide) e gli altri vantaggi delle classi.

## 5. L'equilibrio

Il boss è già debole contro le squadre cresciute, e gli ordini aiutano ancora la squadra. Al passo O3 si misura con tanti duelli automatici, con e senza ordini, per 2, 3 e 4 mostri. Se serve si alza la vita del boss, non si indeboliscono gli ordini **(scelta mia)**. Il duello deve restare fra 5 e 9 giri.

**Misurato al passo O3** (2026-12-23, 60 duelli a caso per riga, stadio 3, Potenza 2 per il moltiplicatore della classe, un finto giocatore che sceglie bene). La vita del boss è salita da 1500 a **2000**.

| Classe | Vinti | Giri (metà dei duelli) | Senza ordini |
| --- | --- | --- | --- |
| Cacciatore, 2 mostri | circa 8 su 10 | 5-7 | circa 5 su 10 |
| Stratega, 3 mostri | sempre | 5-7 | sempre |
| Specialista, 4 mostri | sempre | 5-7 | quasi sempre |

Ordine per ordine: "Tutti insieme" a +30% rendeva meno di Concentrati, a +50% fa pari. "Punta il debole" rende alternato a Concentrati. "Stesso elemento" era debole anche a +80%, perché con 4 mostri il Focus finisce presto e metà delle azioni sono attacchi base. **Risolto il 2026-12-23 con l'ok di Davide: la mossa che lo usa non costa Focus.** Ora si vince in 5,6-5,8 giri di media, contro 6 circa dando sempre Concentrati e 6,6 senza ordini; il finto giocatore lo usa ogni volta che lo dà.

**Le scene (O3, scelte di Claude).** Ogni ordine comincia col domatore da vicino che alza la mano, poi la camera va dove l'ordine agisce, 1-2 secondi in tutto. Concentrati: la luce gli si raccoglie addosso ed esplode. Soccorri: la camera si sporge su chi è a terra, che si rialza nella luce verde. Punta il debole: un mirino si chiude sul boss. Tutti insieme: i mostri saltano uno dopo l'altro nella luce d'oro. Stesso elemento: il colore di chi ha appena agito passa agli altri. L'All-Out tiene la sua. La mossa che usa l'ordine parte con un anello d'oro, e all'impatto si legge cosa ha guadagnato.

## 6. Le strade considerate

- **A. Generale, poi vicina, con un ordine in più a giro (proposta).** Unisce le due richieste. Costo: un Invio in più per azione.
- **B. Sempre vicina, senza generale.** Più veloce, ma non si vede mai dove sono tutti. Scartata da Davide.
- **C. Vicina coi compagni in vista.** Provata in foto: domatore e compagni finiscono addosso al boss o sotto al menu.
- **D. L'ordine al posto dell'azione di un mostro.** Più equilibrato, ma con 2 mostri il domatore non farebbe quasi mai niente.

## 7. I passi

Un passo alla volta: dopo ognuno provi e mi dici se andare avanti.

| Passo | Cosa si fa | Cosa vedi |
| --- | --- | --- |
| **O1** | Il gruppo ad arco, la vista generale, la telecamera addosso, nei due turni | **Si gioca già così.** Il domatore non si può ancora scegliere. *Fatto il 2026-12-23* |
| **O2** (fatto il 2026-12-23) | Gli ordini: regole, menu, carte | Il domatore agisce |
| **O3** (fatto il 2026-12-23) | Le scene degli ordini, l'equilibrio, `DESIGN.md` | Tutto animato e misurato |

Poi si riprendono gli interventi (`PIANO_INTERVENTI.md`) dal passo N3, che userà posti e telecamera di qui.

## 8. Per chi lo costruisce

- **Posti** (provati in foto, `data/config/duel_stage.tres`): domatore (-6.95, 2.62); due: (-3.6, 2.0), (-5.35, -0.45); tre: (-4.10, 4.23), (-4.42, 0.04), (-8.39, -1.30); quattro: (-3.22, 4.48), (-2.91, 1.05), (-5.02, -1.67), (-8.42, -2.22). Generale: guarda (-1.45, 1.58, 0.33), distanza 12.3, inclinazione 10.3, giro -31.2, campo 49.5. Vicina, scritta per il primo posto: (-3.12, 1.45, 4.84), 3.3, -7, -31.7, 48, rollio -4.
- **Il primo posto si sposta:** `front()`, `line()` e tutte le inquadrature e coreografie scritte per lui vanno riviste e guardate di nuovo (90 mosse, momenti forti, trappole, aree).
- **Chi sparisce:** solo nelle inquadrature vicine della scelta, sfumando dentro `DuelFigure`, ombra compresa. Tutti devono essere tornati prima che parta un'azione o un colpo.
- **Dove guarda la camera** mentre si scorre lo dice il duello, non la schermata: per ogni voce a chi serve (boss, un compagno, tutti), con un segnale. Così vale anche per una mossa nuova, senza elenchi di nomi.
- **Ordini:** un file loro (`duel_orders.gd`), come `duel_interventions.gd`: `duel.gd` è già lungo quasi 2600 righe. Ogni ordine è una Resource; quello di classe sta in un campo di `ClassData`. Nessun `if` sul nome di una classe.
- **La classe oggi non arriva al duello:** serve un campo in `DuelSetup`, riempito da `DuelGate`. Il duello di prova (tasto B) usa la classe scelta nella schermata della squadra; senza classe vale lo Stratega.
- **I bonus** di Stratega e Specialista si sommano agli altri "aperti a tutti", dentro il tetto di +100%. Stratega usa la regola che c'è già per l'ultima azione (`is_last_action`). La Corruzione continua a non riempire lo Squilibrio, anche con "Punta il debole".
- **Un effetto non usato finisce col turno del giocatore.**
- **Regole che restano:** il duello funziona anche senza scena; camera ferma da `boss_attack_started` a `boss_attack_finished`; occhi del boss sempre rossi e mai coperti; mai dare per scontato che i mostri siano 3; le informazioni nuove vanno in `test_duel_hud` e `test_duel_help`.
- **Da aggiornare:** `test_duel_sizes` (l'arco, chi copre chi, nella generale), `test_duel_camera`, i due bot del duello, `test_duel_balance`. Prova nuova per gli ordini.
