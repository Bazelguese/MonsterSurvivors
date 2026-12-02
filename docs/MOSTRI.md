# Monster Survivors — Che cos'è un mostro (bozza)

Dec 2, 2026 · @Davide

Bozza di lavoro: qui si raccolgono, una domanda alla volta, le decisioni su com'è fatto un mostro della squadra. **Non è ancora nel design**: `DESIGN.md` non è stato toccato. Quando tutte le domande sono chiuse, le decisioni si riportano nel design insieme, e solo dopo si passa alle 8 linee evolutive, **una linea alla volta**.

## Il punto di partenza

Deciso da Davide il 2026-12-02:

- Le **8 linee evolutive** di `LINEE_EVOLUTIVE.md` **sostituiscono i 6 mostri del folklore** (Salamandra, Kitsune, Ondina, Driade, Kappa, Golem).
- L'**identità** di ogni linea è il suo **nome** e il suo **ruolo in battaglia**.
- Gli **elementi** (uno o due) si decidono **mostro per mostro**.
- I mostri **evolvono durante la run**. Quando e come è ancora da decidere (domanda 6).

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

### 4. Abilità attive: più di 2

Deciso: un mostro può avere **più di 2 tecniche** (per esempio una terza che arriva con l'evoluzione).

Ancora da chiarire:

- Quante al massimo?
- Quando si sbloccano (subito, a un livello, con l'evoluzione)?
- I comandi: oggi la ruota del Focus mostra 6 tecniche (2 per 3 mostri) e fuori dal Focus si lanciano coi tasti da 1 a 6. Con 3 tecniche a mostro diventano 9 nella ruota e tasti da 1 a 9.
- La coda del Focus resta di massimo 3 tecniche, una per mostro?

## Domande ancora aperte, nell'ordine

- [ ] 4. Il seguito delle abilità attive (sopra).
- [ ] 5. Passive: quante, cosa sono, come si ottengono. Oggi c'è 1 tratto firma più al massimo 4 "tratti" dalle carte, ma i tratti delle carte nel codice non esistono: le carte alzano solo un numero di una tecnica.
- [ ] 6. Evoluzione: quando (a un livello? con una carta?), come, cosa cambia oltre a sprite e grandezza. Idea da tenere: l'evoluzione potenzia o trasforma una tecnica.
- [ ] 7. Elementi: uno o due, e come si legano alle tecniche.

## Cosa andrà cambiato in `DESIGN.md` alla fine

Da riportare quando le domande sono chiuse e Davide dà l'ok:

- "Il roster": i 6 mostri del folklore lasciano il posto alle 8 linee.
- "Core loop": i mostri non hanno HP (resta così); niente più "3 dei 6 mostri".
- "Level-up": livello del mostro, esperienza per mostro, carte nuove, limite di 2 tecniche e 4 tratti.
- "Obiettivo del prototipo": le evoluzioni oggi sono "fuori dal prototipo".
- "Sistema Focus": la ruota da 6 tecniche e i tasti da 1 a 6, se le tecniche diventano più di 2.
- "Orda, élite e patto": il patto ("al livello 1 e senza tratti") ora ha un livello del mostro a cui riferirsi.
