# La crescita dei mostri nei 20 minuti

*2026-12-22. Chiesta da Davide. Completa `docs/PIANO_ZONE.md`, sezione 4. **Le quattro regole sono approvate da Davide il 2026-12-22** ("Sì, approvo la crescita"); i numeri sono segnaposto. Vale solo per la mappa delle zone: la partita di oggi non cambia. Niente è costruito.*

## 1. Cosa non va con le regole di oggi

Misurato il 2026-12-22 con la partita automatica: quattro squadre, 200 nemici sempre attorno, 3 minuti di gioco. Sono circa 4000 nemici, **quanti ne ha una partita intera della mappa nuova**.

1. **Si arriva in cima troppo presto.** Livelli fra 11 e 29, quando mosse nuove ed evoluzioni finiscono al 12.
2. **Chi resta indietro ci resta.** L'esperienza va a chi dà il colpo finale: chi è forte ne prende di più e diventa più forte. Lumaca 29, talpa 13, colibrì 11, nella stessa squadra. La lumaca prendeva circa l'80% di tutto.
3. **Le imprese scattano subito.** "100 nemici risucchiati" o "10 frammenti" erano pensati per 700-1000 nemici, non per 4000.

## 2. L'idea: si cresce liberando

Gli eserciti hanno un numero vero, quindi l'esperienza sulla mappa è **quasi fissa**. Il livello dipende da quante roccaforti si sono liberate, non da quanto si è veloci. Chi va piano non resta debole, chi va veloce guadagna tempo.

| Roccaforti libere | Minuto, circa | Livello dei mostri | Cosa arriva |
| --- | --- | --- | --- |
| 1 | 2:30 | 5-6 | Mossa del 3, **stadio 2** |
| 2 | 6:00 | 7-9 | Mossa del 6. La tana è aperta |
| 3 | 10:00 | 9-12 | Mossa del 9, i primi stadi 3 |
| 4 | 13:30 | 12-14 | Mossa del 12, **stadio 3** per quasi tutti |
| 5 | 17:00 | 14-16 | Solo statistiche |

Entrare presto dal boss resta un rischio vero: lui ha metà della vita, ma la squadra è ancora allo stadio 2.

*(I livelli vengono da un conto coi numeri di `PIANO_ZONE.md`; i minuti dipendono da quanti nemici si battono al secondo, che è l'ipotesi più incerta del progetto.)*

## 3. Le quattro regole

**1. L'esperienza è della squadra, con un premio a chi colpisce.** Di ogni nemico, metà è divisa fra tutti i mostri in campo e metà va a chi dà il colpo finale.
- La classe non cambia la velocità: con 2, 3 o 4 mostri si cresce uguale. Senza questa correzione chi prende il posto in più rallenterebbe tutti.
- La riserva prende la parte comune, come oggi (la metà di chi combatte).

**2. La rincorsa.** Chi è indietro di 3 livelli o più dal più alto prende esperienza doppia, finché non si riavvicina. Serve ai reclutati: uno preso col Patto puro (livello 1) a metà partita arriva a circa 11 per la fine.

**3. I livelli costano di più.** Il primo costa come oggi (15), poi ognuno 17 in più del precedente invece di 8.

**4. L'impresa anticipa, non salta.** Un'impresa fa evolvere fino a **3 livelli prima** del livello di riserva, non di più: furetto e talpa dal 9 invece che dal 12. Resta un modo per arrivare primi, non un regalo al minuto 3. Finché il livello manca, la scheda dice "impresa fatta, al livello 9".

Provate nel gioco le regole 1, 2 e 3, stesse squadre e tempo quasi uguale (la quarta non è ancora provata):

| Squadra | Oggi | Con le regole nuove |
| --- | --- | --- |
| Lemure, furetto, medusa | 20, 19, 17 | 15, 12, 13 |
| Lumaca, talpa, colibrì | **29, 13, 11** | **16, 14, 13** |
| Furetto, tartaruga, tasso | 23, 21, 11 | 12, 12, 10 |
| Lemure, medusa, talpa | 22, 18, 17 | 15, 13, 13 |

## 4. I premi che toccano la crescita

- **Evoluzione** (premio di una roccaforte): si sceglie un mostro e sale di stadio **subito**, a qualunque livello. Alla seconda roccaforte vuol dire uno stadio 3 circa 5 minuti prima. Se sono tutti allo stadio 3: +2 livelli a uno.
- **Mosse scordate:** una mossa rifiutata, sostituita o non ancora arrivata. Non cambia.
- **Due livelli a tutta la squadra**, carte "+1 livello" e "un po' di esperienza": restano. Col costo nuovo valgono di più verso la fine.
- **Temporale, Luna rossa, Filone aperto:** l'esperienza doppia vale per tutta la squadra.

Il **livello del giocatore** (le carte) non cambia: circa 19 in una partita, una scelta al minuto.

## 5. Cosa non facciamo

- **Niente di nuovo dopo il livello 12.** Fra carte, cimeli e premi arriva già qualcosa ogni minuto.
- **Niente nemici che crescono coi livelli del giocatore.** Una squadra più forte deve sentirlo. La difficoltà sale solo con le roccaforti.

## 6. Note per chi costruisce

- Tutto in `scripts/systems/monster_levels.gd` e `data/config/monster_levels.tres`, con campi nuovi spenti nella partita di oggi. La demo usa una copia dei dati.
- L'impresa col livello minimo sta in `EvolutionSystem`: oggi il livello di riserva è l'unico numero.
- **La medusa:** quando torna polipo le servono più livelli per ricrescere (`_needed_level`). Coi livelli più cari ricresce più piano: va misurata a parte.
- **Il lemure** evolve allo stadio 3 col primo All-Out dopo il livello 10: resta così.
- Il duello è stato bilanciato con squadre allo stadio 3 (`test_duel_balance.tscn`). Chi entra presto ci arriva allo stadio 2, contro un boss a metà vita: va rimisurato.
- La squadra automatica ha preso 200 nemici per volta e non può morire: un giocatore vero ne batte meno al secondo, ma sulla mappa nuova il totale è lo stesso.
- Il difetto 2 (chi resta indietro ci resta) c'è forse anche nella partita di oggi, che ha molti meno nemici. Non è misurato: si guarda solo se Davide lo nota giocando.
