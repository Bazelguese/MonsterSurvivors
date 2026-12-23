# I colpi legati: progetto

*2026-12-22. Idea nata con Davide; la demo gli è piaciuta ("Ok mi piace"). **Approvato da Davide il 2026-12-22.** Quello che ha deciso lui è segnato **(Davide)**; il resto è proposta di Claude. Tutti i numeri sono segnaposto.*

## 1. A cosa serve

Davide sente il Focus come un rallentamento inutile, che si potrebbe quasi sostituire con un automatismo. Vuole un motivo per mettersi lì a decidere i colpi: un vantaggio in più, come un moltiplicatore di combo, ma che non sia solo un numero più grande.

I colpi legati danno quel motivo: **l'ordine e la mira dei colpi cambiano quello che succede**. Le gemme fanno sì che ogni partita abbia combinazioni sue.

**È riuscito se** Davide, giocando partite normali, apre il Focus perché vuole provare una combinazione, e se la stessa coda in ordine diverso dà risultati diversi che si vedono.

**Non deve succedere:**
- che sia solo un aumento di danno;
- che servano ricette da imparare a memoria, o regole scritte per una mossa sola (Davide le ha scartate);
- che una raffica svuoti lo schermo da sola;
- che bisogni leggere molto durante la battaglia.

## 2. Le regole

### Il filo

1. Chi è preso da un colpo della raffica resta **legato** agli altri presi. Al massimo 20 nemici insieme.
2. Se il colpo dopo tocca **almeno un legato, arriva a tutti**: danno intero, debolezze, stati, spinte e reazioni compresi.
3. Se tocca solo nemici slegati, **la catena si spezza** e riparte da loro.
4. Se non colpisce nessuno (scudi, potenziamenti, trappole appena posate, creature, barriere, esche), non lega e non spezza.
5. **Se un legato muore, il suo filo passa al nemico slegato più vicino** (entro 6 passi). *Nella demo era un carattere, Eredità. Qui diventa una regola per tutti, perché i nemici deboli morivano al primo colpo e la catena si svuotava.*
6. Dopo l'ultimo colpo i fili restano 2 secondi, poi spariscono. Se intanto si riapre il Focus, si fermano ad aspettare e la nuova raffica continua la stessa catena.
7. **I colpi arrivano nell'ordine della coda.** Oggi una mossa lenta, come Powder Keg che scoppia dopo un secondo, può colpire dopo quelle messe in coda più tardi. Ora la mossa dopo aspetta che la precedente sia arrivata, al massimo un secondo.

Delle mosse che colpiscono più volte (fuoco a terra, piogge) solo il primo colpo corre lungo i fili; gli altri legano e basta. Trappole che scattano, creature e aghi non legano e non spezzano nemmeno dopo.

**Gli élite** si legano e prendono il danno. Un colpo arrivato lungo il filo però non riempie la loro barra dello Squilibrio: per metterli a terra bisogna colpirli davvero. Non si trascinano e non si inchiodano.

**Cadute lungo i fili.** Chi va a terra per un colpo arrivato lungo il filo ricarica Focus e All-Out come sempre, ma al massimo 25 Focus e 20 di carica per raffica. Senza questo limite un colpo solo su 20 nemici deboli riempirebbe la barra e il Focus non finirebbe mai.

### I caratteri

Ogni mossa ha **un carattere fisso**. Vale solo nel posto giusto della coda. Sono 12:

| Quando vale | Carattere | Cosa fa |
| --- | --- | --- |
| se è la prima | **Apripista** | è molto più grande, quindi lega più nemici |
| se è la prima | **Ancora** | inchioda i nemici presi per 3 secondi |
| se ne ha una dopo | **Spalla** | la mossa dopo è molto più grande |
| se è in mezzo | **Perno** | trascina tutti i legati verso il suo centro |
| se non è la prima | **Valanga** | più legati ci sono, più è grande |
| se non è la prima | **Linfa** | cura il domatore per ogni legato |
| se non è la prima | **Miccia** | se fa reagire un nemico, reagiscono tutti i legati |
| se è l'ultima | **Chiusura** | i fili restano 8 secondi, e un attacco base su un legato arriva a tutti |
| se è l'ultima | **Detonatore** | ogni legato scoppia e ferisce chi ha attorno, poi i fili finiscono |
| se è l'ultima | **Raccolto** | ogni nemico che muore ridà Focus |
| sempre | **Gancio** | anche se manca i legati, li prende tutti e non spezza |
| sempre | **Domino** | se uno va a terra, vanno a terra tutti i legati |

**Tolti dalla demo**, per avere meno nomi da ricordare:
- **Eredità**: è diventata la regola 5.
- **Solista**: premiava chi non fa combinazioni.
- **Guinzaglio**: si notava poco, e Ancora fa già da difesa.
- **Passamano**: troppo vicino a Miccia e alle reazioni.
- **Coro**: chiedeva tutti i mostri in campo, quindi cambiava troppo da una classe all'altra.

### Quale mossa ha quale carattere

Scelti uno per uno con tre criteri, controllati sui dati del gioco:
- il carattere non contraddice i potenziamenti della mossa (una mossa che può avere "se è la prima, dura il doppio" non ha un carattere da ultima);
- le quattro mosse fra cui ogni mostro sceglie all'inizio hanno quattro caratteri diversi;
- le mosse che non colpiscono hanno solo caratteri che funzionano lo stesso: Spalla, Chiusura, Perno e Linfa.

| Carattere | Mosse |
| --- | --- |
| **Apripista** (8) | Downpour, Flash Step, Frond Fan, Hot Breath, Miasma, Sirocco, Spore Burst, Wing Buffet |
| **Ancora** (7) | Bramble Patch, Caltrops, Crystal Shower, Evil Eye, Headwind, Thunderhead, Transfix |
| **Spalla** (12) | Bloodlust, Can Opener, Fan the Flames, Overclock, Puffball, Quick Charge, Rampart, Riposte, Sea Spray, Second Wind, Third Eye, Wing Frenzy |
| **Perno** (7) | Bear Trap, Dust Devil, Grapple, Hedgehog, Honeypot, Maelstrom, Sinkhole |
| **Valanga** (8) | Ball Lightning, Blaze Trail, Blight, Boulder Toss, Fairy Ring, Railshot, Ravage, Stormcatcher |
| **Linfa** (7) | Bubble Guard, Chomp, Flytrap, Hot Spring, Ironclad, Unfurl, Wither |
| **Miccia** (5) | Contagion, Flurry, Forked Lightning, Whiplash, Wildfire |
| **Chiusura** (9) | Ebb Tide, Eye Beam, Ground Pound, Heartpiercer, Lava Flow, Needlestorm, Shadow Brood, Sproutlings, Tripwire |
| **Detonatore** (6) | Blow a Fuse, Feather Dart, Grave Burst, Powder Keg, Skybolt, Upheaval |
| **Raccolto** (6) | Clamp Down, Coup de Grâce, Flare, Ripple, Static Pulse, Wind Shear |
| **Gancio** (8) | Battering Ram, Bayonet Charge, Flame Lance, Flèche, Slipstream, Thorn Volley, Undermine, Water Jet |
| **Domino** (7) | Downdraft, Fault Line, Rend, Rogue Wave, Tail Sweep, Tangle, Tremor |

### Quanto può crescere una mossa

Nella demo Apripista, Spalla e Valanga insieme potevano prendere quasi tutta l'orda. Ora **una mossa non diventa mai più di 2,2 volte la sua misura fuori dalla raffica**, contando insieme caratteri e potenziamenti "Raffica". La misura fuori dalla raffica comprende le carte già prese.

I potenziamenti "Raffica" che esistono già restano come sono: sono carte di una mossa sola e ora vanno nella stessa direzione del carattere.

## 3. Le gemme

Una gemma è un bonus che si mette su una mossa e dura tutta la partita. Ha sempre un prezzo.

- **Arrivano dalle carte del level-up (Davide).** La carta dice già mostro, mossa e gemma.
- **Una sola gemma per mossa.** Una nuova prende il posto della vecchia, e la carta lo mostra prima della scelta.
- **Non conta** fra i 3 tipi di potenziamento della mossa.
- **Non si sposta.** Se la mossa viene sostituita, la gemma si perde, come i potenziamenti. In riserva resta sulla mossa.
- Si può mettere anche sulle firme.

| Gemma | Cosa dà | Prezzo |
| --- | --- | --- |
| **Doppia natura** | un secondo carattere, scritto sulla carta | costa 10 Focus in più |
| **Specchio** | vale anche il carattere della mossa prima | costa 10 Focus in più |
| **Quarta corda** | con lei in coda ci stanno 4 mosse, e ripetere un mostro non costa di più | ricarica una volta e mezza più lunga |
| **Richiamo** | se è l'ultima, torna subito pronta | costa 10 Focus in più |
| **Testarda** | il suo carattere vale in qualunque posto | fa un quarto di danno in meno |
| **Staffetta** | la mossa dopo non costa Focus | questa fa metà danno |
| **Filo lungo** | lega anche i vicini di chi colpisce | ricarica una volta e mezza più lunga |
| **Nodo doppio** | i legati prendono due volte il colpo dopo | ricarica una volta e mezza più lunga |
| **Prestito** | non costa Focus | dopo di lei i fili si spezzano |

Rispetto alla demo cambiano tre prezzi. Testarda e Richiamo non ne avevano uno vero. Quarta corda costava 15 Focus in più, ma quattro mosse costano già tutta la barra (100): con la demo non si notava perché il Focus era sempre pieno, nel gioco sarebbe stata quasi inutilizzabile.

**Non escono gemme inutili o gratis.** Una mossa che non colpisce non riceve Filo lungo; una che non fa danno non riceve Staffetta né Testarda. Testarda non va su Gancio, Domino e Spalla, dove non cambierebbe niente. Doppia natura propone solo caratteri adatti alla mossa, mai quello che ha già.

### Quanto spesso escono

Per fare posto cambiano le quote dentro le carte di un mostro. Le carte delle reazioni (25%) e del domatore (15%) restano uguali.

| Carta di un mostro | Oggi | Con le gemme |
| --- | --- | --- |
| Mossa nuova | 15% | 15% |
| Potenziamento di una mossa | 30% | 25% |
| Statistica | 25% | 15% |
| +1 livello | 15% | 15% |
| Esperienza | 15% | 10% |
| **Gemma** | – | **20%** |

In più, **al primo level-up una delle tre carte è sempre una gemma**, così le combinazioni cominciano presto. In una partita da 10 minuti (circa 14 level-up nelle prove automatiche) vuol dire vedere una gemma circa una volta ogni tre livelli.

## 4. Cosa si vede

- **Dove si sceglie una mossa** (squadra, mossa da imparare, carta "mossa nuova", firma dell'evoluzione, patto): il carattere con la sua frase, per esempio "Detonatore · se è l'ultima, ogni legato scoppia". Se la mossa ha una gemma, si legge anche quella.
- **Nella lista del Focus:** nome del carattere e gemma accanto alla mossa; la frase intera solo per la mossa scelta. Il costo scritto è quello vero, gemme comprese.
- **Accanto alla coda:** per ogni mossa il carattere **acceso se vale in quel posto, spento se no**, e quanti nemici prende. Se la catena si spezzerebbe, è scritto in rosso. Il numero è una stima: conta i nemici dove sono adesso, senza prevedere chi morirà o si sposterà.

```
 1  Sirocco        Apripista  ●   prende 7
 2  Dust Devil     Perno      ●   arriva a 11
 3  Feather Dart   Detonatore ●   arriva a 12
```

- **Sul campo, nel Focus:** i fili come sarebbero dopo la coda e la mossa che si sta mirando.
- **Nella raffica:** i fili veri, il colpo che corre lungo i fili e "12 LEGATI".
- **Suoni:** uno quando il colpo corre lungo i fili e uno quando la catena si spezza, fatti dal codice come gli altri.
- **La carta della gemma** è una fascia come le altre: a sinistra la gemma di prima, a destra la nuova col prezzo.

Non si aggiungono pannelli fissi allo schermo. I fili seguono le colline e la telecamera.

## 5. Cosa resta fuori

- **Il duello col boss** resta com'è: caratteri e gemme lì non valgono. La carta della gemma lo dice.
- Attacchi base e All-Out non legano e non spezzano mai. Con Chiusura gli attacchi base corrono lungo i fili che ci sono.
- Niente gemme dagli élite o dal patto, niente spostamento delle gemme, niente gemme che restano fra una partita e l'altra.
- Il bilanciamento fine si fa dopo che Davide ha giocato.

## 6. Le strade considerate

**Da dove arrivano le gemme**
- **Carte del level-up: scelta da Davide.** La squadra si costruisce poco a poco e le combinazioni cominciano presto; tolgono un po' di spazio alle altre carte.
- Élite sconfitti: ogni gemma sarebbe un evento, ma sarebbero poche, tardi, e l'élite offre già il patto.

**Come costruirlo**
- **Rifarlo dentro i sistemi del gioco: scelta di Claude.** La demo serve da modello per le regole, ma il codice si riscrive pulito, coi dati in file a parte e le sue prove.
- Accendere la demo nella partita normale: più veloce, ma si appoggia a pezzi interni dell'orda e della squadra e si romperebbe alla prima modifica.

**La demo** resta nella schermata della squadra finché il sistema vero non è nel gioco, poi si toglie.

## 7. Per chi costruisce

**Vincoli** (da `CLAUDE.md`): dati in `.tres`, orda ad array, un sistema per file, comunicazione a segnali, niente `Engine.time_scale`. I mostri in campo sono 2, 3 o 4. I disegni a terra passano da `TerrainData.ground`. Le schermate usano `ChoiceFacts` e `ChoiceRibbon`. Le funzioni di domanda dell'orda non si aumentano senza chiedere a Davide: l'anteprima dei fili viaggia con segnali, come il conteggio della mira che c'è già.

**Dati nuovi:** una risorsa per carattere e una per gemma, un campo carattere in ogni mossa, un file coi numeri dei colpi legati, un genere di carta "gemma" con la sua quota. Sotto ogni mossa della tabella c'è un solo file in `data/moves/`.

**Comportamenti da rispettare**
- La coda è quella vera al momento del lancio: se una mossa esce (KO, cambio con la riserva) i caratteri si ricontano sulle mosse rimaste.
- Il costo si scala alla conferma, già con le gemme. Se una mossa si toglie dalla coda o il suo mostro esce col cambio, torna quello che si era pagato. **Se il mostro va KO il Focus è perso**, come oggi (regola di Davide).
- "Non costa Focus" (Staffetta sulla mossa dopo, Prestito su sé) vuol dire zero: comprende il costo in più per lo stesso mostro e quello della gemma. Si può confermare anche a barra vuota. Staffetta vale per la mossa confermata subito dopo; se poi si toglie Staffetta, torna il suo costo meno quello che ha fatto risparmiare, mai sotto zero.
- Quarta corda porta la coda a 4 solo finché è in coda; due non fanno 5. Toglie il costo per lo stesso mostro alle mosse confermate dopo di lei. Se esce con quattro mosse in coda, le altre tre restano (corretto con Davide il 2026-12-22).
- L'attesa fra una mossa e l'altra (regola 7) è in tempo di gioco. Vale solo per le mosse che colpiscono in ritardo (scoppi a tempo, salti, scavi); le altre partono col ritmo di oggi. Valanga conta i legati quando parte.
- Specchio copia il carattere della mossa prima come se valesse in quel posto. Se la mossa prima ha Doppia natura, copia solo il suo carattere fisso. Da prima della coda non fa niente.
- Nodo doppio: il colpo dopo arriva una seconda volta a chi era già legato, senza legare di nuovo.
- Perno, Linfa e Chiusura funzionano anche con le mosse che non colpiscono: agiscono sui legati che ci sono al lancio, e il centro è il punto mirato.
- Miccia dà ai legati lontani il segno che aveva il nemico che ha reagito.
- Il filo che passa per la regola 5 non va mai a chi è già stato preso dallo stesso colpo. La morte di un élite non passa il filo.
- Gli scoppi del Detonatore non legano. Le cadute di Domino non ricaricano niente; quelle lungo i fili contano per obiettivi e meccaniche come le altre.
- Limiti: Linfa cura al massimo il 15% della vita a mossa, Raccolto ridà al massimo 40 Focus a mossa.
- Il tetto di 2,2 vale su raggio e larghezza; linee e coni si allungano della metà di quanto si allargano.
- I numeri di partenza che non sono scritti qui sono quelli della demo (`data/config/linked_shots.tres`).

**Lasciato a chi costruisce:** nomi e divisione dei file, colori e movimento dei fili, dove mettere le scritte senza coprire altro, i due suoni.

**Prove:** una scena per le regole, una per il Focus, una per le gemme e le carte; la partita automatica fino a 10:00 senza errori; il conteggio dell'anteprima uguale a quello che succede davvero con nemici fermi che non muoiono, senza Perno e senza mosse che colpiscono a caso; una prova con 300 nemici. Gli fps sul PC di Davide li può dire solo lui.

**Documenti:** dopo l'approvazione le regole vanno in `docs/DESIGN.md` (Sistema Focus e Level-up), i caratteri in `docs/MOSSE.md` e il lavoro nel diario. Da allora una mossa nuova deve avere anche il suo carattere.
