# Monster Survivors — Che cos'è un mostro (bozza)

Dec 2, 2026 · @Davide

Bozza di lavoro: qui si raccolgono, una domanda alla volta, le decisioni su com'è fatto un mostro della squadra. **Non è ancora nel design**: `DESIGN.md` non è stato toccato. Quando tutte le domande sono chiuse, le decisioni si riportano nel design insieme, e solo dopo si passa alle 8 linee evolutive, **una linea alla volta**.

## Il punto di partenza

Deciso da Davide il 2026-12-02:

- Le **8 linee evolutive** di `LINEE_EVOLUTIVE.md` **sostituiscono i 6 mostri del folklore** (Salamandra, Kitsune, Ondina, Driade, Kappa, Golem).
- L'**identità** di ogni linea è il suo **nome** e il suo **ruolo in battaglia**.
- Gli **elementi** (uno o due) si decidono **mostro per mostro**.
- I mostri **evolvono durante la run** (domanda 6).

## In breve: la scheda di un mostro

Quello che va deciso per ogni linea, quando le faremo una alla volta:

| Voce | Cosa decidere |
| --- | --- |
| Nome | Uno per la linea (o uno per stadio: da decidere) |
| Elementi | Il primo (quello della linea) e, se c'è, il secondo e a che stadio arriva |
| Zona e movimento | Attorno, Campo o Perimetro, e come si muove dentro la zona |
| Attacco base | Com'è fatto; usa sempre il primo elemento |
| Tecniche | 2 allo stadio 1, la terza allo stadio 2, la quarta allo stadio 3 |
| Passive | Quelle che si possono scegliere a ogni stadio |
| Statistiche | I valori di partenza delle 6 statistiche |
| Profilo di crescita | Quali statistiche crescono di più a ogni livello |
| Evoluzione | Il modo per passare allo stadio 2 e allo stadio 3 |

## Decisioni prese

### 1. Vita: niente HP

I mostri **non hanno HP** e non vanno KO: il danno lo prende solo il domatore, come oggi. Per ora; si può riaprire dopo.

### 2. Statistiche: sei, più i numeri delle abilità

Ogni mostro ha **6 statistiche**, che valgono per tutto quello che fa:

| Statistica | Cosa cambia |
| --- | --- |
| Potenza | Il danno dell'attacco base e delle tecniche |
| Velocità d'attacco | Ogni quanto parte l'attacco base |
| Ricarica | Ogni quanto tornano le tecniche |
| Area | La grandezza delle zone colpite |
| Portata | Fin dove arriva: gittata delle tecniche, distanza a cui l'attacco base cerca il nemico |
| Velocità di movimento | Quanto in fretta si sposta nella sua zona |

- Le abilità tengono i **loro numeri** (danno, ricarica, gittata, area, durata); le statistiche del mostro li moltiplicano.
- La **durata** degli effetti non è una statistica: è un numero di ogni abilità.
- Scartate: colpo critico (il "colpo forte" è già la debolezza), quantità di colpi o rimbalzi (vale solo per alcuni attacchi: è una carta della tecnica), durata a terra (è il bonus della classe Cacciatore), ricarica del Focus (il Focus è del domatore).
- Regola per aggiungerne altre: una statistica del mostro deve contare per **tutti** i mostri; se conta solo per alcuni, è una carta di una tecnica.

### 3. Livelli: misto

- **Il mostro ha un suo livello**, che sale con l'esperienza dei nemici che sconfigge:
  - colpo normale o tecnica: l'esperienza va al mostro che dà il colpo finale;
  - reazione: al mostro della tecnica che l'ha fatta scattare;
  - All-Out: divisa fra i tre mostri.
- **Quando un mostro sale di livello da solo** le sue statistiche crescono in automatico, senza fermare il gioco.
- **Ogni mostro ha un suo profilo di crescita**: per esempio uno cresce soprattutto in Velocità d'attacco, un altro in Area. È parte della sua identità. Numeri segnaposto.
- **Il livello del giocatore** resta com'è oggi: sale con tutte le uccisioni (ogni nemico conta due volte, per il mostro e per il giocatore) e a ogni livello si sceglie una carta.
- **Le carte** possono dare a un mostro:
  - +1 livello;
  - un po' di esperienza;
  - una statistica;
  - un potenziamento di una tecnica.

  Restano anche le carte delle reazioni e del domatore che ci sono già.
- Così si può scegliere di spingere il mostro che è già alto o di aiutare quelli rimasti indietro (per esempio chi sta Attorno, che sconfigge meno nemici).
- Risolve la contraddizione del patto di reclutamento ("il mostro arriva al livello 1"): ora il livello del mostro esiste.

### 4. Abilità attive: fino a 4, arrivano con l'evoluzione

- Un mostro ha **al massimo 4 tecniche**.
- **2 all'inizio**, la **terza al passaggio allo stadio 2**, la **quarta al passaggio allo stadio 3**.
- La **coda del Focus resta di massimo 3 tecniche, una per mostro**: più tecniche vogliono dire più scelta su quale mettere in coda, non più cose in coda.
- **Le tecniche si lanciano solo dal Focus.** Fuori dal Focus i mostri usano solo l'attacco base: il lancio diretto coi tasti da 1 a 6 sparisce.
- **La ruota del Focus** (idea di Davide): si apre sui 3 mostri; scelto un mostro, mostra le sue tecniche (fino a 4). Il mostro si sceglie cliccandolo nella ruota, coi tasti 1, 2 e 3, oppure passando al mostro accanto con A e D (a Focus aperto il domatore sta fermo, quindi A e D sono liberi).
- Conseguenza da tenere d'occhio giocando: ogni tecnica costa Focus, quindi con la barra vuota non si lancia nessuna tecnica.

### 5. Passive: una alla volta, scelta a inizio run

- Un mostro ha **una sola passiva attiva** alla volta. È un effetto sempre attivo, che non si lancia e non è una delle 6 statistiche (per esempio: "la prima tecnica di ogni raffica fa +30% di danno").
- Ogni mostro ha **diverse passive possibili**, tutte sue (nessun altro mostro le ha). Il giocatore **ne sceglie una a inizio run**, insieme alla squadra: così lo stesso mostro si può giocare con build diverse.
- **All'evoluzione il giocatore sceglie di nuovo**, fra le passive del nuovo stadio: ogni stadio ha le sue passive, e si può cambiare build a metà run.
- Niente passive dalle carte di level-up: le carte restano livello, esperienza, statistiche e tecniche (più reazioni e domatore). I "4 tratti dalle carte" del design di oggi spariscono.
- Prende il posto del "tratto firma" di oggi.

- **Un mostro reclutato col patto** prende una passiva **a caso** fra quelle del suo stadio.

### 6. Evoluzione: un modo diverso per ogni mostro

- **Ogni mostro evolve in un modo suo**, che fa parte della sua identità. I modi possibili:
  - **livello**: al livello X del mostro;
  - **imprese in battaglia**: N knockdown, N reazioni, N nemici di un certo elemento sconfitti, una tecnica usata N volte;
  - **scelta del giocatore**: raggiunta la condizione, l'evoluzione la fa partire il giocatore quando vuole;
  - **qualcosa da raccogliere**: un oggetto lasciato dall'orda o da un élite.
- **In una run normale di 10 minuti tutti i mostri arrivano allo stadio 3** prima della fine. È l'obiettivo per tarare i numeri.
- **Cosa succede all'evoluzione:** il gioco si ferma un momento; cambiano sprite e grandezza (70%, 100%, 140%, segnaposto); arriva la tecnica nuova (terza allo stadio 2, quarta allo stadio 3); si sceglie di nuovo la passiva; le statistiche fanno un **salto** (per esempio +20%, segnaposto).
- **L'evoluzione può dare un secondo elemento** (vedi la domanda 7).

### 7. Elementi: uno o due, il secondo può arrivare evolvendo

- Un mostro ha **al massimo 2 elementi**. Il primo è quello della sua linea e non cambia mai.
- **Il secondo elemento arriva in un momento diverso per ogni mostro:** qualcuno ce l'ha già allo stadio 1, qualcuno lo prende allo stadio 2, qualcuno allo stadio 3 (e qualcuno può restare con uno solo).
- **L'attacco base resta sempre del primo elemento.** La tecnica che arriva con l'evoluzione che porta il secondo elemento è di quell'elemento; le altre tecniche non cambiano. Chi ha due elementi già allo stadio 1 ha una tecnica per elemento.
- Cambia la regola del 2026-12-01 "l'elemento non cambia evolvendo" (`LINEE_EVOLUTIVE.md`): ora il primo elemento resta, ma se ne può aggiungere un secondo.

## Domande ancora aperte, nell'ordine

- [ ] Arte: come si vede negli sprite un secondo elemento preso evolvendo (oggi ogni linea ha i colori di un elemento solo).

## Cosa andrà cambiato in `DESIGN.md` alla fine

Da riportare quando le domande sono chiuse e Davide dà l'ok:

- "Il roster": i 6 mostri del folklore lasciano il posto alle 8 linee.
- "Core loop": i mostri non hanno HP (resta così); niente più "3 dei 6 mostri".
- "Level-up": livello del mostro, esperienza per mostro, carte nuove, limite di 2 tecniche e 4 tratti (le passive non vengono più dalle carte).
- "Il roster" e "Core loop": il tratto firma diventa una passiva scelta a inizio run fra quelle del mostro.
- "Obiettivo del prototipo": le evoluzioni oggi sono "fuori dal prototipo".
- "Elementi dei mostri": il secondo elemento può arrivare con l'evoluzione.
- "Sistema Focus": la ruota a due livelli (prima il mostro, poi le sue tecniche), i tasti 1-3 e A/D in Focus, niente più lancio diretto fuori dal Focus coi tasti da 1 a 6.
- "Orda, élite e patto": il patto ("al livello 1 e senza tratti") ora ha un livello del mostro a cui riferirsi.
