# F6, il bilanciamento dei frutti: il piano

*Chiesto da Davide il 2027-01-02 ("Sì, prepara il piano per bilanciare i frutti"). **Aspetta il suo sì: finora nessun numero del gioco è cambiato.***

**Scopo:** coi frutti il colpo deve restare spettacolare e falciare la folla, ma il Focus deve servire ancora. È la condizione scritta nel progetto: "fallisce se il Focus diventa inutile".

## Cosa dicono le misure

Otto partite automatiche nella brughiera vera (stesso codice, Specialista, 15 minuti di prova, cioè circa 6 di partita). Squadra A: furetto, medusa, colibrì. Squadra B: formica, leone, ragno. In tutte si lanciano più o meno le stesse mosse (75-99). Una partita per riga: i numeri si leggono a grandi linee.

| Frutti a ogni mostro | Battuti dalle mosse, A / B | Roccaforti libere in circa 6 minuti, A / B | Una roccaforte, dalla seconda in poi, A / B | Un guardiano, A / B |
| --- | --- | --- | --- | --- |
| nessuno | 17% / 42% | 3 / 3 | 92 s / 69 s | 27 s / 15 s |
| due acerbi (Doppianana, Boomerancia) | 6% / 5% | 4 / 4 | 59 s / 72 s | 13 s / 11 s |
| tre maturi (Doppianana, Boomerancia, Melagranata) | 3% / 4% | 5 / 4 | 51 s / 41 s | 11 s / 8 s |
| tre maturi che lasciano stati (Pomodorosso, Languria, più Cocomerone) | 15% / 23% | 3 / 3 | 73 s / 96 s | 15 s / 18 s |

1. **Il Focus sparisce già con due frutti acerbi**, non solo col pasto pieno.
2. **Non è colpa di tutti i frutti.** Quelli che danno più colpi, o li fanno attraversare la folla, uccidono tutto prima che la mossa arrivi. Quelli che lasciano uno stato fanno il contrario: le mosse restano importanti, e con la squadra A gli incastri al minuto passano da 1,8 a 5,3.
3. **Formica e leone non sono i più forti** (l'avevo detto a Davide, ed era sbagliato). Crescono di 30-70 volte perché da soli ne prendono uno, ma in nemici battuti al secondo restano sotto la metà classifica. Coi frutti più forti (Orbitangerino, Trottoliva, Fragolosa, Semelone) quasi tutti i mostri arrivano fra 20 e 30 al secondo.
4. **Guardiani:** cadono in metà tempo o meno.
5. **Gli élite anche senza frutti li battono quasi solo gli attacchi base** (80-94%), però il giocatore automatico mira al gruppo più fitto e non a loro: va corretto lo strumento prima di giudicare.
6. **Duello:** i frutti lo spostano fra -7% e +9%, quasi dentro il caso. Non c'è niente da fare.

*Le misure vecchie nella brughiera, e le prime otto di oggi, erano falsate da un difetto: dopo il primo patto la mira non passava (corretto, PR 268).*

## Le strade, e quella che consiglio

- **Più nemici quando la squadra ha mangiato.** Si sente potente, ma un colpo che attraversa tutti ne attraversa anche il doppio: le mosse resterebbero al 5%. E pesa sul PC.
- **Frutti più deboli e basta.** Funziona, ma toglie il gusto.
- **I frutti preparano, il Focus raccoglie (consigliata).** I colpi in più feriscono meno ma toccano e segnano tutti come oggi. Restano in piedi tanti nemici già segnati, pronti a reazioni e incastri: la mossa arriva e li fa saltare insieme. Usa regole che ci sono già.

## I passi

Uno alla volta; dopo B2 e B3 Davide prova e decide.

### B1. Lo strumento
- La partita automatica mangia **un frutto ogni tanto**, non tutti al primo secondo. Il ritmo è quello degli alberi del progetto: otto frutti in una partita.
- Col guardiano o un élite in campo, il Focus mira a lui.
- La riga FRUTTI dice anche reazioni al minuto, tempo per guardiano, e quanti nemici segnati muoiono prima di una mossa.
- Le stesse partite con tre codici diversi, perché una sola per riga è poca.

*File: `scripts/ui/fruit_tally.gd`, `autoplay_test.gd`, `scripts/zones_spike/zones_autoplay.gd`.*

### B2. Élite, guardiani e gigante
- Contro di loro l'attacco base fa **al massimo quanto farebbe a digiuno**, copie, misura e carica comprese. Stati e segni restano tutti.
- È la regola 13 del progetto ("i frutti falciano la folla, il Focus abbatte i grossi"), che oggi vale solo per le copie.
- **Va bene se** un guardiano dura almeno l'80% di quanto dura senza frutti.

### B3. La folla
- Ogni attacco fa danno pieno a tanti nemici quanti ne prende a digiuno; a tutti gli altri che tocca ne fa una parte (si parte provando la metà), ma lascia segno e stato interi.
- Così si sistemano da soli anche formica, leone e gli altri che di loro colpiscono uno solo, senza un'eccezione per mostro.
- **Va bene se**, coi frutti che arrivano un po' alla volta, le mosse fanno almeno il 15% dei battuti e una roccaforte cade comunque dal 20 al 35% prima che senza frutti. Se per arrivarci il colpo non si sente più forte, si torna indietro.
- Solo se dopo questo il campo resta vuoto, si fanno arrivare più nemici.

### B4. I frutti uno per uno
- Si rifà la classifica dei 45 su sei mostri diversi e si ritoccano solo gli estremi.
- **Troppo forti:** Orbitangerino, Trottoliva, Fragolosa, Semelone, Albiscossa.
- **Troppo deboli:** Ananascosto sui mostri dal colpo largo (fa meno della metà di nessun frutto), Tamarapido, Carambolata e il raggio sul calamaro.
- Quelli che fermano o proteggono (Corazzucca, Inchiodurian, Nocciolo duro, Ribrezzo) non si giudicano dal danno ma da quanti colpi risparmiano.

### B5. Le imprese e la prova generale
- Le imprese contate a colpi o a prede contano **solo il colpo vero**: oggi coi frutti Mollica evolve in un terzo del tempo.
- Partite intere con e senza frutti, in brughiera e in arena, col duello; combinazioni e peso come sempre.

## Cosa decide Davide

1. Se la strada "i frutti preparano, il Focus raccoglie" gli piace. Se no, si torna alle altre due.
2. I traguardi di B2 e B3: sono proposte di Claude.

## Cosa resta fuori

Gli alberi (F5), il numero di posti per mostro, il duello. I frutti si trovano con F5: dopo gli alberi i numeri si riguardano una volta con una partita vera di Davide.
