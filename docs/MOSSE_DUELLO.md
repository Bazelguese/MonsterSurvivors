# Le mosse nel duello — progetto

*Scritto il 2026-12-21, **approvato da Davide il 2026-12-22** (tutto, scelta di chi agisce compresa) e **costruito lo stesso giorno, tutti gli 11 passi**. Piano di lavoro in `docs/superpowers/plans/2026-12-22-mosse-duello.md`. Dopo la costruzione le regole passano in `docs/DESIGN.md`, sezione "Il boss: duello a turni"; se i due documenti dicono cose diverse, vale il design.*

**Dal 2026-12-23 ogni mossa ha anche un intervento**, cioè quello che fa quando è il boss ad attaccare: tabelle in `docs/PIANO_INTERVENTI.md`, sezione 4. Le mosse che parlavano di parate sono già tradotte nelle tabelle qui sotto.

**Dal 2026-12-25 le mosse che chiudono non guardano più la condizione scritta nelle tabelle qui sotto** ("+60% se ha l'armatura rotta", "+11 per tacca"): prendono tutte lo stesso +60%, solo se un altro mostro ha lasciato il boss come lo vogliono (`docs/PIANO_CLASSI.md`, sezione 2; quale stato, in `tools/duel_openings.py`). Quello che le tabelle dicono che consumano lo consumano solo quando chiudono davvero. Unfurl e Blow a Fuse partono da 26 di danno invece di 10 e 12 (`closing_damage`). Fanno eccezione Ebb Tide e Wither. Le condizioni restano nei dati e valgono solo con l'interruttore `preparations` di `duel.tres` spento, come fanno le prove delle tabelle.

Le scelte sono segnate così:

- **[Davide]** = deciso da Davide in chat il 2026-12-21.
- **[Proposta]** = proposta di Claude, da correggere se non va. **Dove non c'è scritto niente è una proposta**, tabelle delle mosse comprese.

Tutti i numeri sono segnaposto e stanno nei file di dati.

## 1. Cosa vogliamo e perché

Ogni mossa funziona in due modi: uno nell'orda, uno nel duello col boss **[Davide]**. Il sistema deve essere **ricco e soddisfacente** in tutti e due, e nel duello deve sfruttare gli **stati** e le **meccaniche del gioco** **[Davide]**. Si fanno **tutte le 90 mosse** **[Davide]**.

Oggi l'orda è già ricca: ogni mossa ha forma, tempi ed effetti suoi. Nel duello invece le mosse sono ridotte a 6 famiglie, e 54 su 90 sono lo stesso "Colpo": 25 Focus, 30 di danno di partenza, lo stato del loro elemento. Scegliere una mossa o l'altra cambia poco.

**Il principio:** il duello racconta la stessa mossa con altre parole. Chi conosce Polveriera nell'orda (scoppia un attimo dopo, va piazzata in anticipo) deve riconoscerla nel duello (scoppia al giro dopo, va preparata).

## 2. Obiettivi, cose che non facciamo, cose da evitare

**Obiettivi**

- Due mosse qualsiasi dello stesso elemento danno due scelte diverse nel duello.
- Il piacere del duello è **preparare e poi incassare**: si mettono stati, si fanno crescere, e una mossa pesante li trasforma in un colpo enorme.
- I tre mostri si aiutano: quello che prepara uno, lo incassa un altro, anche di un altro elemento.
- La meccanica di ogni linea (ardore, batteria, fame...) conta anche nel duello, e le due firme la usano.
- Si capisce tutto prima di scegliere: la lista dice cosa fa la mossa **adesso**.

**Non facciamo (in questa versione)**

- **Non tocchiamo le mosse nell'orda**: comportamento e numeri restano quelli di oggi.
- Le passive, le alterazioni delle mosse e i potenziamenti di area, gittata, ricarica e durata continuano a non contare nel duello. Conta il potenziamento del danno, come oggi.
- Niente tasto a tempo quando si attacca (scartato da Davide il 2026-12-19).
- Niente disegni nuovi: ogni mossa usa quello che ha.
- Le mosse dei cataloghi che non sono ancora nel gioco (per esempio Hot Hop, Undertow, Parry) avranno la loro versione quando arriveranno. Fino ad allora una mossa senza versione usa la sua famiglia, come oggi.

**Da evitare (lo farebbero fallire anche se funziona)**

- Un boss che non gioca mai, perché stordito a ogni giro.
- Una mossa sola che vince il duello, ripetuta ogni turno.
- Righe di testo che non si capiscono al volo.

## 3. Le strade considerate

1. **Una versione da duello per ogni mossa, fatta di pezzi comuni.** La più ricca; costa 90 versioni da progettare e provare. **Scelta da Davide.** Riapre la decisione del 2026-12-19, quando gli effetti mossa per mossa erano stati scartati.
2. **Le famiglie di oggi, con varianti leggera, media e pesante.** Più veloce, ma molte mosse resterebbero simili.
3. **Due liste di mosse separate, una per l'orda e una per il duello.** Libera, ma si perde il legame fra partita e finale. Scartata da Claude.

## 4. Le regole comuni

### Costo e peso

| Peso | Costo | Danno di partenza tipico | Regola |
| --- | --- | --- | --- |
| Attacco base | gratis | 10 | **Ridà 6 Focus.** Lascia il segno e carica la meccanica del mostro |
| Leggera | 15 | 5-20 | Si può usare sempre |
| Media | 25 | 15-30 | Si può usare sempre |
| Pesante | 40 | 40-55 | Dopo l'uso **riposa un giro**: nel tuo turno dopo non si può lanciare |

Il 6 Focus dell'attacco base è nuovo. Serve perché oggi nel duello il Focus è scarso e le mosse si usano poco; così l'attacco base diventa un modo di preparare. Le altre ricariche (inizio turno, parata, boss a terra) restano.

### Chi agisce lo scegli tu

Oggi i tre mostri agiscono sempre nell'ordine della squadra. Qui **scegli ogni volta chi agisce** fra quelli che non l'hanno ancora fatto; ognuno agisce una volta per giro, come oggi. **Cambia una regola già approvata**, e serve: senza, "lui prepara e l'altro incassa" funzionerebbe solo se i mostri sono per caso nell'ordine giusto, e mosse come Flash Step (prima azione) o Whiplash (ultima azione) dipenderebbero dalla squadra e non da te.

### Tre ruoli

Ogni mossa, nella lista, porta uno di questi segni:

- **Prepara**: mette uno stato, una trappola, una cosa che resta.
- **Spinge**: fa danno e usa quello che c'è, senza consumarlo.
- **Chiude**: è molto più forte se la preparazione c'è; spesso la consuma. Quando la sua condizione è vera la riga si accende e dice **"CHIUDE!"**.

### Gli stati

Gli stati restano quelli del gioco. Cambia che alcuni **crescono** e che le mosse li leggono.

| Stato | Nel duello | Che cosa cambia da oggi |
| --- | --- | --- |
| Bruciatura (Fuoco) | 6 danni per strato all'inizio del turno del boss, per 2 turni; ogni nuovo strato la fa ricominciare | Fino a **5** strati (oggi 3) |
| Rallentato (Acqua) | Nel suo prossimo turno il primo attacco fa il 15% in meno, e l'anello sul domatore si stringe più piano | Cambiato il 2026-12-23, con gli interventi |
| Sbilanciato (Terra) | La prossima mossa riempie lo Squilibrio anche senza debolezza | Come oggi |
| Indebolito (Natura) | I suoi colpi fanno il 60% del danno | Come oggi |
| Confuso (Aria) | Metà dei colpi del suo prossimo attacco li prende lui | Come oggi |
| Carico (Fulmine) | Ogni colpo della squadra consuma una carica e fa una scarica da 15. **Nello stesso giro ognuna è più forte di quella prima** (dal 2026-12-27): la seconda fa il doppio, la terza il triplo, fino a cinque volte. Il foglietto del boss dice quanto farà la prossima | Fino a **3** cariche (oggi una, da 20). I colpi di una raffica contano uno per uno |
| Armatura rotta (Metallo) | La squadra gli fa il 25% di danno in più | Come oggi |
| Corrotto (Corruzione) | Prende e fa il 30% di danno in più | Come oggi |
| Stordito, terrorizzato | Salta il suo prossimo attacco | Vale il limite degli attacchi persi, qui sotto |

- Dove non è detto altro, uno stato dura fino alla fine del giro dopo, come oggi.
- **Il tempo per incassare.** Rallentato, confuso e stordito fanno il loro effetto nel turno del boss, ma restano segnati su di lui fino alla fine del tuo turno dopo. Così anche il mostro che li ha messi può incassarli al giro seguente.
- Una mossa legge gli stati che c'erano **prima** di lei: non può incassare quello che mette lei stessa.
- Una mossa che **consuma** uno stato non lo rimette. Consumarlo prima del turno del boss vuol dire rinunciare al suo effetto: è una scelta.
- **"Un giro in più"** vuol dire: per bruciatura, indebolito, armatura rotta e corrotto, un giro; per rallentato e confuso, un altro turno o attacco del boss; per carico e sbilanciato, una carica o un uso. Mai per lo stordito, e una volta sola per ogni stato finché resta addosso.
- **"Stati diversi"** sono le righe di questa tabella: al massimo 9. Non contano segno, scoperto, all'amo ed effetti delle reazioni.
- La bruciatura e il frastornato lasciati dalle reazioni restano effetti a parte. Le mosse che leggono la bruciatura contano gli strati dello stato.

### Il boss gioca sempre

Il boss perde **al massimo un attacco per turno**, qualunque sia la causa (stordito, terrorizzato, Flytrap, Bear Trap), e **mai in due turni di fila**: il turno dopo è "in guardia". In guardia le trappole fanno danno ma non fermano l'attacco, e uno stordimento lo lascia solo rallentato. Quando va a terra è diverso: salta il turno come oggi, e la barra che si allunga evita che succeda sempre.

### I bonus si sommano

Le condizioni aperte a tutti (armatura rotta, corrotto, vulnerabile, scoperto, squadra potenziata, boss a terra) **si sommano** e insieme arrivano al massimo a **+100%**. Il bonus scritto nella mossa, la Potenza e la debolezza moltiplicano a parte. Oggi si moltiplica tutto, e con le mosse nuove un colpo solo potrebbe finire il duello.

### Le parole delle mosse

Sono i pezzi con cui sono fatte le 90 mosse. Ognuno traduce qualcosa che nell'orda riguarda lo spazio.

| Parola | Nell'orda è | Nel duello |
| --- | --- | --- |
| **Spinta** | Respingere i nemici | Riempie un colpo di Squilibrio in più, anche senza debolezza. Non vale se il boss resiste all'elemento |
| **Trapassa** | La linea che attraversa la fila | Ignora la resistenza del boss: il danno conta come neutro |
| **Resta** | Un'area a terra | Danno all'inizio dei prossimi turni del boss |
| **Trappola** | Un oggetto che scatta se lo toccano | Scatta nel turno del boss, quando attacca. Resta armata finché non scatta; se il boss è a terra, aspetta. In campo ce ne stanno al massimo **3** armate: con tre già messe le mosse trappola aspettano. Ogni attacco ne fa scattare una sola, la prima messa; Caltrops e Puffball invece agiscono sempre |
| **Creature** | Un'evocazione | Colpiscono da sole alla fine di ogni tuo turno |
| **Barriera** | Un muro con la sua vita | Protegge domatore e mostri: assorbe i colpi andati a segno finché ha vita, o fino alla fine del prossimo turno in cui il boss attacca (se è a terra o salta il turno, aspetta) |
| **Scoperto** | Il risucchio che raggruppa per gli altri | La prossima mossa di **un altro** mostro fa il 50% di danno in più. Non lo consumano Wither (toglie una parte fissa) né lo scoppio di Powder Keg (parte da solo) |
| **Provoca** | L'esca | Il prossimo attacco del boss va su un mostro scelto dalla mossa |
| **Salta da uno stato all'altro** | La catena | Un colpo per ogni stato diverso che il boss ha addosso, da 2 a 5 colpi |

Più colpi in una mossa: segno, reazione, stato e Squilibrio contano una volta sola, come oggi; le scariche del carico contano per ogni colpo. Un attacco perso non consuma le provocazioni e non conta come colpi tirati.

**"Cose che restano sul boss"** sono: ogni mossa che resta, ogni trappola armata, ogni gruppo di creature, e i rovi (tutti insieme valgono uno).

Le barriere si sommano agli scudi: prima lo scudo, poi la barriera.

I danni che arrivano dopo il lancio (resta, trappole, creature, scoppi) seguono debolezza, resistenza e Potenza del mostro, come oggi le mosse che restano. Non lasciano segni e non fanno reazioni, salvo dove è scritto.

Le mosse di **Corruzione non riempiono mai lo Squilibrio** e non consumano lo sbilanciato: nel design la Corruzione non manda mai a terra.

## 5. Le meccaniche delle linee

Ogni mostro ha nel duello un contatore da **0 a 5 tacche**, visibile accanto al suo nome. Entra con quello che aveva a fine partita, in proporzione. La medusa e la tartaruga non ne hanno uno: la medusa usa lo stadio, la tartaruga un segno sul boss.

| Linea | Come si carica | Cosa dà |
| --- | --- | --- |
| **Furetto — ardore** | +1 attacco base, +2 ogni mossa in cui scatta (Riposte, Blaze Trail). Se in un turno non lo alimenta, cala di 1 | +6% di danno alle sue mosse per tacca. Flèche lo consuma |
| **Medusa — crescita** | È il suo stadio, da 1 a 3 | Transfix e Maelstrom fanno di più a ogni stadio. Resta il salvataggio che c'è già |
| **Talpa — sotto e sopra** (dallo stadio 2) | Una voce in più nella lista, **"Scava"**: gratis, va sottoterra e prende +3. Finché è sotto il boss non può prenderla di mira. Esce con la sua azione dopo | L'attacco base e le firme spendono la carica: +20% di danno per tacca all'attacco base, di più le firme. Le mosse di catalogo la fanno uscire senza spenderla |
| **Lumaca — rovi** | +1 attacco base, +2 Bramble Patch; se ce n'è almeno uno, +1 da soli a ogni giro | 3 danni per tacca all'inizio di ogni turno del boss. Unfurl li strappa tutti |
| **Colibrì — battito** | +1 attacco base, +2 Needlestorm. Se in un turno non lo alimenta, cala di 1 | Da 3 tacche in su, dopo una mossa fa anche un attacco base gratis. Heartpiercer lo spende |
| **Lemure — batteria** | +1 attacco base, +2 Forked Lightning | A 5 tacche si svuota da sola e dà 15 Focus. Blow a Fuse la svuota prima, in un colpo |
| **Tartaruga — all'amo** | Bear Trap aggancia il boss fino alla fine del giro dopo | Finché è all'amo i suoi attacchi vanno sulla tartaruga; Clamp Down fa più del doppio |
| **Tasso — fame** | +1 a ogni giro, +2 Third Eye; Chomp la abbassa di 1 | +6% di danno alle sue mosse per tacca. A 5 lascia scoperto il domatore, che prende il 25% di danno in più. Ravage la sazia |

Gli attacchi base gratis (battito, Second Wind) caricano la meccanica del mostro ma non ridanno Focus; al massimo uno per azione.

## 6. Le 90 mosse

**L** = leggera (15), **M** = media (25), **P** = pesante (40). "Danno" è quello di partenza, prima di Potenza e debolezza. Salvo dove è scritto, ogni mossa che colpisce lascia lo stato del suo elemento.

### Fuoco: accumulare la bruciatura e farla scoppiare

*Riviste col passo N7 (2026-12-27). "Il segno" senza danno: lascia l'elemento sul boss, o fa scattare la reazione con quello che c'è già, ma non riempie lo Squilibrio. Tutte tranne Blaze Trail servono solo ad attaccare: nel turno del boss la voce resta nel menu, spenta.*

| Mossa | Peso | Ruolo | Nel duello |
| --- | --- | --- | --- |
| Flare | L | Spinge | Danno 20 e il segno, senza bruciatura. Se il boss brucia già, ridà 5 Focus |
| Hot Breath | L | Prepara | Danno 12 e uno strato |
| Fan the Flames | L | Prepara | Nessun danno: **raddoppia gli strati** (almeno uno in più). Se il boss non brucia non si può lanciare |
| Flame Lance | L | Spinge | Danno 18 e il segno. +50% se il boss ha l'armatura rotta. La resistenza conta (prima no) |
| Blaze Trail | M | Prepara | Al lancio solo il segno. La striscia fa 14 all'inizio dei prossimi 2 turni del boss. È l'unica del Fuoco che si usa anche in difesa |
| Lava Flow | M | Prepara | Al lancio solo il segno, poi resta 3 turni da 10. Finché c'è, la bruciatura non si spegne |
| Wildfire | P | Prepara | Al lancio solo il segno, poi resta 3 turni e si allarga: 10, 20, 30 |
| Powder Keg | P | Chiude | Al lancio niente. Finché è lì la bruciatura non si spegne. All'inizio del tuo turno dopo scoppia: danno 40, **consuma la bruciatura** e fa +11 per strato. Se il boss è a terra lo prende prima di rialzarsi. Vale come una mossa: segno, reazione, Squilibrio; se lo manda a terra, ci resta per tutto il tuo turno e salta il suo |

### Acqua: rallentare, curare, ridare ciò che si è perso

*Riviste col passo N7 (2026-12-27). Sea Spray, Bubble Guard ed Ebb Tide si usano anche in difesa; le altre solo per attaccare.*

| Mossa | Peso | Ruolo | Nel duello |
| --- | --- | --- | --- |
| Water Jet | L | Spinge | Danno 18 e il segno. +50% se il boss era già rallentato. La resistenza conta (prima no) |
| Sea Spray | L | Prepara | Nessun danno né segno: rallentato per 2 turni del boss |
| Ripple | L | Spinge | Danno 14 e un segno che vale per **due reazioni**, la seconda a metà (sui foglietti del boss: "segno: Acqua ×2") |
| Rogue Wave | M | Spinge | Danno 28 e spinta. Se il boss era già rallentato la spinta vale doppio |
| Downpour | M | Spinge | Due gocce da 8 adesso, e due all'inizio dei tuoi prossimi 2 turni |
| Bubble Guard | L | Prepara | Bolla su chi scegli: annulla il prossimo colpo |
| Hot Spring | M | Prepara | Cura tutti del 6% adesso e all'inizio dei tuoi prossimi 2 turni. Non rialza |
| Ebb Tide | P | Spinge | Il tempo torna indietro: domatore e mostri recuperano **tutta la vita persa nell'ultimo turno del boss**; chi è andato KO in quel turno si rialza con un quarto della vita e agisce dal giro dopo. Non chiude più |

### Terra: riempire lo Squilibrio e colpire chi è a terra

*Riviste col passo N7 (2026-12-27). Tremor e Rampart si usano anche in difesa; le altre solo per attaccare.*

| Mossa | Peso | Ruolo | Nel duello |
| --- | --- | --- | --- |
| Tremor | L | Prepara | Danno 8 e il boss è sbilanciato: la prossima mossa di un compagno gli fa fare un passo verso la caduta. In difesa: −40% |
| Boulder Toss | M | Chiude | Danno 28. Se il boss è a terra, +80% |
| Ground Pound | M | Spinge | Danno 20, +8 per ogni colpo già nella barra dello Squilibrio. Barra non consumata |
| Sinkhole | M | Prepara | Danno 15, poi resta 2 turni da 8. Se il boss cade finché c'è, a terra prende il 25% di danno in più |
| Crystal Shower | M | Prepara | 4 cristalli da 7 che restano conficcati. La prima volta che il boss va a terra scoppiano: 12 l'uno |
| Upheaval | P | Prepara | Danno 45. Lo sbilanciato vale per le prossime **3 mosse** invece di una |
| Rampart | L | Prepara | Barriera da 20. Un colpo la consuma **prima** degli scudi |

### Natura: cose che restano e crescono

*Riviste col passo N7 (2026-12-27). Spore Burst e Honeypot si usano anche in difesa; le altre solo per attaccare.*

| Mossa | Peso | Ruolo | Nel duello |
| --- | --- | --- | --- |
| Spore Burst | L | Prepara | Danno 8. L'indebolito è più forte: i colpi del boss fanno il 40% del danno |
| Fairy Ring | L | Prepara | Nessun danno al lancio; resta 4 turni da 4 e ogni volta lo indebolisce di nuovo |
| Puffball | L | Prepara | 3 funghi: a ogni attacco il boss ne pesta uno, 8 danni, e quell'attacco fa il 20% in meno |
| Bramble Patch | M | Prepara | Danno 10, poi resta 3 turni da 10. Ogni altra mossa di Natura lo allunga di un turno, fino a 6 |
| Thorn Volley | M | Spinge | 5 spine da 6, **più una per ogni cosa che resta sul boss** (al massimo 9) |
| Flytrap | M | Prepara | Trappola: al prossimo attacco si chiude, 25 danni e quell'attacco è perso. Poi si riapre: al turno dopo ancora 15 danni, senza fermarlo |
| Honeypot | M | Prepara | Provoca: il prossimo attacco va su chi l'ha lanciata, che prende metà danno. Se resta in piedi, il miele cura la squadra e il domatore del 10% |
| Sproutlings | P | Prepara | 3 germogli per 3 turni, 6 danni l'uno. A ogni turno ne nasce un altro, fino a 5 |

### Aria: ritmo, colpi in più, confusione

*Riviste col passo N7 (2026-12-27). Slipstream e Second Wind si usano anche in difesa; le altre solo per attaccare.*

| Mossa | Peso | Ruolo | Nel duello |
| --- | --- | --- | --- |
| Wind Shear | L | Spinge | Danno 16. I tagli sono **due** se il boss ha almeno 2 stati diversi |
| Sirocco | L | Prepara | Danno 8. Il confuso vale per i prossimi **2 attacchi** |
| Slipstream | M | Prepara | Danno 24. Il prossimo mostro ad agire paga 10 Focus in meno |
| Headwind | M | Spinge | Danno 24 e spinta. Il prossimo attacco del boss perde l'ultimo colpo (mai l'unico) |
| Needlestorm | M | Spinge | 6 aghi da 5 |
| Dust Devil | M | Prepara | Danno 10, scoperto |
| Second Wind | M | Prepara | Per questo giro e il prossimo, ogni mostro che agisce dopo aggiunge alla sua mossa un attacco base gratis |
| Downdraft | P | Chiude | Danno 50. Se il boss era confuso, **consuma il confuso** e fa +70% |

### Fulmine: cariche, scariche, Focus

*Riviste col passo N7 (2026-12-27). Static Pulse e Quick Charge si usano anche in difesa; le altre solo per attaccare. A caricare il boss è solo Ball Lightning.*

| Mossa | Peso | Ruolo | Nel duello |
| --- | --- | --- | --- |
| Skybolt | L | Spinge | Danno 20. Se fa scattare una scarica, ridà 5 Focus |
| Ball Lightning | L | Prepara | Danno 5 e **tre cariche** |
| Static Pulse | L | Prepara | Danno 10. Nel prossimo turno del boss ogni tuo intervento gli dà una scossa da 12 |
| Flash Step | M | Spinge | Danno 26. +50% se è la **prima azione** del tuo turno |
| Forked Lightning | M | Chiude | Salta da uno stato all'altro: 10 a colpo |
| Thunderhead | P | Spinge | 3 fulmini da 10 adesso, e 3 all'inizio dei tuoi prossimi 2 turni. Ognuno può far scattare una scarica |
| Quick Charge | M | Prepara | Fino alla fine del giro dopo le mosse di tutta la squadra costano 8 in meno. Al lancio, chi riposa torna subito |
| Overclock | P | Prepara | La prossima mossa della squadra parte **due volte**; la seconda è gratis e vale metà (di più con tanta Affinità) |

### Metallo: rompere l'armatura, poi un colpo solo

*Riviste col passo N7 (2026-12-27). Bayonet Charge, Ironclad e Hedgehog si usano anche in difesa; le altre solo per attaccare. A rompere l'armatura del boss sono solo Can Opener e Caltrops.*

| Mossa | Peso | Ruolo | Nel duello |
| --- | --- | --- | --- |
| Can Opener | L | Prepara | Danno 8. Armatura rotta più forte (+50% invece di +25%), per 2 giri |
| Caltrops | L | Prepara | Trappola: nel prossimo turno del boss ogni colpo che tira gli costa 5 danni; al primo gli si rompe l'armatura |
| Bayonet Charge | M | Chiude | Danno 24, +10 per ogni intervento nell'ultimo turno del boss (al massimo 3) |
| Railshot | M | Chiude | Danno 26, trapassa. +60% se il boss aveva l'armatura rotta |
| Tripwire | M | Prepara | Trappola: al prossimo attacco 20 danni, più 10 per ogni colpo di quell'attacco |
| Ironclad | M | Prepara | Chi scegli prende metà danno per 2 turni del boss |
| Hedgehog | P | Prepara | Barriera da 25. Ogni colpo che assorbe costa al boss 10 danni |
| Coup de Grâce | P | Chiude | Danno 45. Se il boss ha meno di un quarto della vita, ×2,5 |

### Corruzione: tanto danno, e un prezzo

*Riviste col passo N7 (2026-12-27). Miasma, Shadow Brood e Bloodlust si usano anche in difesa; le altre solo per attaccare. A corrompere il boss è solo Miasma.*

| Mossa | Peso | Ruolo | Nel duello |
| --- | --- | --- | --- |
| Miasma | L | Prepara | Danno 8. Il corrotto **non finisce più**, finché Grave Burst non lo consuma o Ravage non lo riporta alla durata normale. Prezzo: per tutto quel tempo il boss fa più danno |
| Contagion | M | Spinge | Salta da uno stato all'altro: 8 a colpo. Gli stati che ha addosso durano un giro in più |
| Blight | M | Prepara | Danno 12, poi resta 3 turni da 14. Prezzo: finché c'è, il primo attacco di ogni turno del boss fa il 15% in più |
| Bloodlust | M | Prepara | La squadra fa +50% di danno fino alla fine del giro dopo. Prezzo: il domatore prende il 30% in più |
| Shadow Brood | P | Prepara | 3 creature per 3 turni, 10 danni l'una. Prezzo: il 10% della vita massima del domatore (non può ucciderlo) |
| Wither | P | Chiude | Toglie il 6% della vita massima del boss, il 10% se era già corrotto. Non conta la Potenza |
| Grave Burst | P | Chiude | Danno 48. Se il boss era corrotto, **consuma il corrotto** e fa +70% |

### Corpo: prendono l'elemento del mostro

*Riviste col passo N7 (2026-12-27). In difesa si usano solo Wing Buffet, Tangle e Backlash; lo stato del suo elemento lo lascia solo Evil Eye.*

| Mossa | Peso | Ruolo | Nel duello |
| --- | --- | --- | --- |
| Whiplash (coda) | L | Chiude | Danno 16: colpisce con la punta. Vuole il boss **spiazzato** da un altro mostro |
| Flurry (artigli) | L | Spinge | 4 graffi da 5 |
| Evil Eye (occhi) | L | Prepara | Niente danno. Lascia lo stato del suo elemento, e tutti gli stati del boss durano un giro in più |
| Wing Buffet (ali) | L | Prepara | Niente danno: una spinta (un colpo di Squilibrio, una volta per giro) |
| Tangle (tentacoli) | L | Prepara | Niente danno: il prossimo attacco del boss fa **metà**. Non lascia lo stato |
| Chomp (morso) | M | Chiude | Danno 26. +60% se il boss aveva già lo stato di questo elemento |
| Latch On (Morso) | M | Prepara | Niente danno: gli resta attaccato. Nel turno del boss tutti i suoi attacchi fanno il **25% in meno**, ma chi lo tiene non può intervenire. Lascia il boss logorato |
| Feast (morso) | M | Spinge | Danno 24. Se il boss è a terra **+100%**, e chi sta peggio fra chi morde e il domatore recupera il 12% della vita. Non si usa in difesa |
| Rend (artigli) | M | Chiude | Danno 22 e riapre le ferite: bruciatura e mosse che restano fanno **subito** un turno di danno, senza accorciarsi |
| Tail Sweep (coda) | M | Spinge | 2 colpi da 13, uno all'andata e uno al ritorno |
| Feather Dart (ali) | M | Spinge | Danno 20, trapassa; la piuma torna all'inizio del tuo turno dopo e ne fa altri 14 |
| Eye Beam (occhi) | M | Chiude | Danno 18, trapassa. +7 per ogni stato diverso che il boss ha addosso |
| Battering Ram (guscio) | M | Spinge | Danno 26 e spinta. +30% se il mostro ha la vita sopra i tre quarti |
| Backlash (guscio) | M | Spinge | Uno scudo del 20% su un alleato, fino alla fine del turno del boss. All'inizio del tuo turno dopo restituisce quello che ha fermato: fino a **34** danni, in proporzione. È un colpo vero: segno e Squilibrio. **In difesa:** lo stesso scudo su chi è nel mirino, e il ritorno arriva subito alla fine dell'attacco |
| Grapple (tentacoli) | M | Prepara | Niente danno: scoperto e un colpo di Squilibrio. Provoca: il prossimo attacco va su chi l'ha lanciata |

### A due scheletri (2026-12-28)

*Nessuna si usa in difesa. La seconda metà chiede qualcosa: da sola è un colpo debole.*

| Mossa | Peso | Ruolo | Nel duello |
| --- | --- | --- | --- |
| Pass the Torch (Fuoco) | L | Spinge | Danno 15. La prossima mossa di un compagno che ferisce il boss lo fa anche bruciare |
| Whetstone (Metallo) | M | Spinge | Danno 14. Un compagno a scelta: alla sua prossima mossa la resistenza del boss non conta |
| Stampede (zampe) | M | Spinge | Danno 22. Se il boss è a terra **l'azione torna**, una volta sola per ogni caduta |
| Taproot (Natura) | M | Spinge | Danno 22. Chi sta peggio recupera il 5% per ogni cosa diversa in campo, al massimo il 15% |
| Bloodletting (Corruzione) | M | Spinge | Danno 22. Se il boss è corrotto smette di esserlo, e il domatore recupera il 15% |
| Live Wire (Fulmine) | L | Prepara | Danno 10. Per due giri, al primo attacco del suo turno il boss torna carico. Lascia il boss logorato |
| Flotsam (Acqua) | M | Spinge | Danno 22. Le trappole in campo scattano subito; di Puffball scatta un fungo solo |
| Hit and Run (zampe e ali) | L | Spinge | Danno 15, poi esce ed entra il compagno scelto, con una sola azione |

### Le firme

| Linea | Mossa | Peso | Ruolo | Nel duello |
| --- | --- | --- | --- | --- |
| Furetto | Riposte | L | Prepara | Danno 14, poi resta 2 turni da 5. +2 ardore. Nel prossimo turno del boss, la prima volta che qualcuno della squadra viene colpito il furetto risponde: 20 danni |
| Furetto | Flèche | P | Chiude | Danno 40, **+11 per tacca di ardore**, che si consuma. Lascia fiamme per 2 turni da 8 |
| Medusa | Transfix | M | Prepara | Stordisce, senza danno. Dallo stadio 2 lascia anche il rallentato; allo stadio 3 anche scoperto |
| Medusa | Maelstrom | M | Prepara | Danno 12 e scoperto; allo stadio 3 scoperto vale per le prossime 2 mosse |
| Talpa | Fault Line | M | Chiude | Danno 24, **+8 per tacca di carica**, che si spende |
| Talpa | Undermine | P | Chiude | Danno 40, **+7 per tacca di carica**, che si spende. Se il boss è a terra, un altro ×1,1 |
| Lumaca | Unfurl | M | Chiude | Danno 10, **+13 per rovo strappato**. Con almeno 3 rovi fa anche spinta |
| Lumaca | Frond Fan | M | Prepara | 5 foglie da 5; **+3 rovi** |
| Colibrì | Wing Frenzy | L | Prepara | Battito al massimo, e il prossimo Heartpiercer lo usa **senza spenderlo**. Nessun danno |
| Colibrì | Heartpiercer | P | Chiude | Danno 40, trapassa, **+10 per tacca di battito**, che si spende. +35% se il boss è confuso o stordito |
| Lemure | Blow a Fuse | M | Chiude | Danno 12, **+14 per tacca di batteria**, che si svuota. Con almeno 3 tacche lascia due cariche |
| Lemure | Stormcatcher | P | Prepara | 2 fulmini da 12 adesso e 2 all'inizio dei tuoi prossimi 2 turni; ogni gruppo dà +1 batteria |
| Tartaruga | Bear Trap | M | Prepara | Trappola: al prossimo attacco 20 danni, quell'attacco è perso, armatura rotta e boss **all'amo**. Se era già all'amo, danno doppio |
| Tartaruga | Clamp Down | P | Chiude | Danno 45. Se il boss è all'amo **×2,2**, e si sgancia |
| Tasso | Third Eye | L | Prepara | Terrorizza (salta un attacco), senza danno. +2 fame |
| Tasso | Ravage | P | Chiude | Danno 40, **+11 per tacca di fame**, che si azzera. Lascia un corrotto normale, anche al posto di quello di Miasma che non finisce |

### Comuni: le sa chiunque (passo N6, 2026-12-27)

Non sono fra le 90: con loro le mosse del gioco sono 97. Regole e numeri dell'orda in `DESIGN.md`, "Le sette mosse comuni".

| Mossa | Peso | Ruolo | Nel duello |
| --- | --- | --- | --- |
| Assalto | L | Spinge | Un colpo del suo elemento: lascia il segno, non lo stato |
| Stuzzica | L | Prepara (logorato) | Niente danno: lo stato del suo elemento, con uno strato, una carica o un giro in più. Niente Squilibrio |
| Incoraggia | M | Prepara (distratto) | La prossima mossa del compagno scelto fa +40% |
| Lecca ferite | M | Prepara (distratto) | Cura il 25% a chi si sceglie; se è a terra lo rialza |
| Riparo | L | Prepara (distratto) | Scudo del 25% a chi si sceglie, fino alla fine del turno del boss |
| Spallata | L | Prepara (spiazzato) | Una tacca di Squilibrio anche senza debolezza, una volta per giro |
| Buca | M | Prepara (spiazzato) | Il prossimo attacco del boss fa −40%. Se Spallata ce lo spinge, scatta subito e dà una tacca in più. Una per mostro |

### Tre esempi di giro

- **Da solo, in tre giri.** Il furetto usa Hot Breath (1 strato), al giro dopo Fan the Flames (2 strati), al terzo Powder Keg. All'inizio del quarto scoppia: 40 + 22. In tutto 70 Focus. Se un compagno fa bruciare il boss con una mossa sua, gli strati salgono prima.
- **Aiutarsi.** Il lemure lancia Ball Lightning (3 cariche), il colibrì Needlestorm: tre dei sei aghi fanno scattare una scarica. L'ordine lo hai scelto tu: prima il lemure, poi il colibrì.
- **Aspettare il boss.** La tartaruga mette Bear Trap; il boss attacca, resta all'amo e perde l'attacco; al giro dopo Clamp Down ×2,2 sull'armatura rotta. In quel turno il boss è in guardia, quindi un'altra tagliola lo ferirebbe senza fermarlo.

## 7. Cosa si vede

```
┌─ Scintillo ── ardore ◆◆◆◇◇ ──────────────────────────────────────────────┐
│ 1  Attacco base    ★ Fuoco   gratis   10   +6 Focus, +1 ardore            │
│ 2  Flare           ★ Fuoco     15     24   ridà 5 Focus: brucia già       │
│ 3  Fan the Flames  ★ Fuoco     15     --   bruciatura da 2 a 4            │
│ 4  Powder Keg      ★ Fuoco     40     --   riposa: torna al prossimo giro │
│ 5  Flèche          ★ Fuoco     40     86   CHIUDE! consuma 3 ardore       │
└───────────────────────────────────────────────────────────────────────────┘
```

- La riga della mossa dice cosa farebbe **adesso**, coi numeri già calcolati. Se il Focus non basta dice quanto ne manca ("mancano 8 Focus") e non si accende. Se la condizione non c'è, dice cosa serve ("più forte se è confuso").
- Prima di scegliere la mossa si passa da un mostro all'altro fra quelli che devono ancora agire.
- Sotto la barra del boss ci sono gli stati col loro numero ("bruciatura ×4", "carico ×3") e le cose in attesa ("Polveriera: scoppia al prossimo turno", "tagliola armata").
- Quando una mossa chiude, la scritta col danno è più grande e dice cosa ha consumato. Suoni e disegni sono quelli che ci sono già.
- **Nella partita**, dove si legge una mossa per sceglierla (inizio run, mossa nuova), compare anche la riga "Nel duello: ...", così si può costruire la squadra pensando al boss.

## 8. Equilibrio

*Dal 2026-12-23 la vita del boss è 2000 e ci si difende con gli interventi: le misure di oggi sono in `PIANO_INTERVENTI.md`, sezione 5; i conti qui sotto sono di prima.* Il duello deve durare **6-10 giri** con una squadra normale che para una parte dei colpi, e si deve poter vincere anche senza parare. Misurato il 2026-12-22 con `scenes/tests/test_duel_balance.tscn` (squadre e mosse a caso, stadio 3, Potenza 2): con 800 di vita durava 3-4 giri, quindi **la vita del boss è salita a 1500**. Parando metà dei colpi si vince quasi sempre in 5-6 giri; schivandone metà, senza parare mai, 84 volte su 100 in 7-9 giri; senza difendersi si perde circa una volta su due (quattro su cinque con Potenza 1,6). Il colpo più grosso visto in 250 duelli è una Flèche da un terzo della vita. Il bot sceglie bene le mosse: una persona ci metterà di solito qualche giro in più. Un colpo preparato al meglio non dovrebbe togliere più di un terzo della vita del boss: è un obiettivo da controllare coi conti, non un limite nel codice. Se una mossa lo passa, si abbassa lei. Dal 2026-12-22 lo controlla `test_duel_moves` (gruppo "Misura": boss vero a terra, tutti i bonus al massimo, stadio 3, Potenza 2): per starci sono scese Undermine, Flèche, Powder Keg, Heartpiercer e Ravage, che ora arrivano al 32-33%. Con una Potenza più alta di 2 si può ancora passare.

## 9. Per chi lo costruisce

- **Dati.** La versione da duello è una Resource collegata alla mossa (campo nuovo di `TechniqueData`), composta dai pezzi della sezione 4; nessun `if` sul nome di una mossa nel codice. Costi, riposo, limiti di stati e tacche stanno in `data/config/duel.tres`. I contatori delle linee sono dati del mostro.
- **Se la versione manca**, si usa la famiglia (`DuelConfig.family_of`), come oggi.
- **Codice.** `scripts/systems/duel.gd` ha già circa 1300 righe: calcolo delle mosse, stati e contatori vanno in file propri, lasciando lì turni e orologio.
- **Dalla partita.** Le tacche iniziali le raccoglie `DuelGate` dai segnali che la Squadra manda già (`ardor_changed`, `battery_changed`, `heartbeat_changed`, `burrow_charge_changed`, `hunger_changed`). I rovi non hanno un totale: la lumaca parte da 0.
- **Bersaglio.** Bubble Guard, Hot Spring e Ironclad usano la lista "su chi?" che c'è già. Barriere ed Ebb Tide valgono per tutti e non chiedono niente.
- **Inizio del tuo turno, nell'ordine:** scoppi in attesa, il boss si rialza, colpi che tornano o continuano, cure, poi la scelta. Il controllo "si rialza" vale solo per chi era già a terra prima degli scoppi.
- **Priorità dei bersagli del boss.** Provoca, poi all'amo, poi la regola "uno su tre". Se il bersaglio è KO o sottoterra si passa alla regola dopo.
- **Overclock.** Ripete la mossa intera, stati compresi; la seconda volta legge gli stati lasciati dalla prima.
- **Prove.** Le prove del duello che misurano i numeri delle famiglie restano valide sulla squadra di prova senza versioni nuove, o si aggiornano. Serve una prova che lanci tutte le 90 mosse e controlli: danno, stato, costo e testo della riga.
- **Lasciato a chi costruisce:** le parole esatte delle righe, l'ordine dei controlli, dove stanno gli scoppi in attesa a schermo.

## 10. Ordine di lavoro

Si fanno tutte, senza fermarsi dopo il Fuoco **[Davide]**. Ogni passo ha il suo commit e la sua prova.

1. **Le fondamenta:** dati, costi, riposo, Focus dell'attacco base, stati che crescono, righe della lista, contatori, scelta di chi agisce, limite degli attacchi persi, bonus che si sommano.
2. **Fuoco e furetto.**
3. **Acqua e medusa.**
4. **Terra e talpa.**
5. **Natura e lumaca.**
6. **Aria e colibrì.**
7. **Fulmine e lemure.**
8. **Metallo e tartaruga.**
9. **Corruzione e tasso.**
10. **Le 12 mosse del corpo.**
11. **La riga "Nel duello" nella partita, l'equilibrio col bot, i documenti** (`DESIGN.md`, `CLAUDE.md`, `MOSSE.md`, diario).
