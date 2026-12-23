# Il turno del boss: gli interventi, e una schermata più viva

*Progetto e piano a passi, 2026-12-23. **Aspetta l'ok di Davide: niente è ancora costruito.** Le richieste sono di Davide, la forma è la proposta di Claude che Davide ha chiesto di scrivere. I dettagli che lì non c'erano sono segnati **(scelta mia)**. Tutti i numeri sono segnaposto e staranno nei file di dati.*

**Una parola nuova.** In chat le abbiamo chiamate "reazioni", ma nel duello "REAZIONE" è già la scritta di Vapore, Fusione e le altre. Qui si chiamano **interventi (scelta mia)**.

## 1. A cosa serve

Parole di Davide (2026-12-23):

- "Non so se mi piace il qte": il boss "tende a far fuori per primo i mostri", e i tasti a tempo servono a "reazioni fornite da mosse (tipo difendi, assistiti con un altro colpo)";
- "vorrei che ci fosse un po' più di dinamicità nel layout del duello, lo vedo troppo fermo".

Oggi parare è uguale con qualunque squadra, e i mostri non rischiano: in 60 duelli di prova non ne è andato KO nessuno.

**È riuscito se**, nel turno del boss, ti chiedi "chi mando?" e non solo "quando premo?", e se due squadre diverse si difendono in modo diverso.

**Non deve succedere** che:

- il tasto a tempo sia obbligatorio per vincere;
- perso un mostro si perdano anche gli altri a valanga;
- il duello si allunghi troppo: oggi dura 5-9 giri e deve restare lì;
- il movimento della schermata renda più difficile leggere.

**Non cambia:** il tuo turno, le 90 mosse quando le lanci tu, Focus e costi, stati, Squilibrio, All-Out, come si vince e come si perde.

## 2. Il turno del boss, passo per passo

![La scelta dell'intervento](bozze/interventi_duello/intervento.jpg)

*Bozza disegnata sopra un fotogramma vero. I numeri sono d'esempio.*

1. **Il boss annuncia.** Si legge il nome dell'attacco e chi è il bersaglio. Sulla vita del bersaglio lampeggia quanta ne perderebbe.
2. **Scegli chi interviene e come.** Stessi tasti del tuo turno: **A / D** il mostro, **W / S + Invio** o **1-4** l'intervento. Il boss resta in carica e **aspetta: non c'è tempo che scade (scelta mia)**. "Nessuno" vuol dire incassare e tenere gli interventi per dopo.
3. **Un anello solo si stringe** sul mostro che interviene. **Spazio** quando si chiude.
4. **Arriva l'attacco intero**, coi suoi colpi e il suo ritmo, ma senza altri tasti.

**Le regole**

- Ogni mostro interviene **una volta per turno del boss**. Il boss attacca 2 volte (3 sotto metà vita): con 2 mostri in campo può restare un attacco scoperto.
- Può intervenire anche il mostro che è il bersaglio.
- Non può intervenire chi è KO o sottoterra.
- L'intervento **non costa Focus** e non mette a riposo la mossa **(scelta mia)**: quello che spendi è il mostro, per quel turno.
- Se nessuno può intervenire l'attacco parte subito, senza lista e senza anello.
- La schivata (Shift, D) sparisce: resta un tasto solo.

## 3. I quattro interventi

| Intervento | A tempo | Fuori tempo | Quando conviene |
| --- | --- | --- | --- |
| **Difendi** | Si mette davanti: il colpo lo prende lui, **ridotto del 60%**. +12 Focus | ridotto del 30% | Hai un mostro robusto e uno fragile |
| **Assisti** | Colpisce il boss (danno 20, come il contrattacco di oggi), gli riempie un colpo di Squilibrio e gli toglie il **35%** dell'attacco. +12 Focus | danno 10, attacco −17%, niente Squilibrio | Puoi permetterti il colpo e vuoi il boss a terra |
| **Devia** | Il bersaglio evita quasi tutto: **−80%**. Niente Focus | −40% | Il bersaglio è in pericolo |
| **Soccorri** | Scudo e cura al volo: il bersaglio **non può andare KO** con questo attacco, poi recupera il **25%** della vita. +12 Focus | non va KO, recupera il 12% | Il bersaglio sta per cadere |

- **Fuori tempo vale sempre la metà.** Non premere affatto conta come fuori tempo.
- Ognuno ha un prezzo: Devia protegge di più ma non dà niente, Difendi sposta il danno su un altro, Assisti ne lascia passare molto, Soccorri lo lascia arrivare tutto.
- **Assisti prende il posto del contrattacco.** Colpisce alla fine dell'attacco, lascia il segno del suo elemento e conta la debolezza. Se manda il boss a terra, gli attacchi che restano saltano, come oggi.
- La riduzione si applica prima; poi contano scudi, barriere e difese, come oggi.
- La medusa che si salva resta com'è.

### Da dove vengono

Ogni mossa che il mostro ha imparato gli dà **un** intervento. Due mosse dello stesso tipo ne danno uno solo. Tutte le 90 mosse ne danno uno, quindi ogni mostro può sempre intervenire. L'elenco è una proposta: è un campo nei dati, si cambia mossa per mossa.

| Intervento | Mosse |
| --- | --- |
| **Difendi** (17) | Lava Flow, Wildfire · Rogue Wave · Upheaval, Rampart · Bramble Patch, Honeypot, Sproutlings · Static Pulse · Ironclad, Hedgehog · Shadow Brood · Battering Ram, Grapple · Frond Fan (lumaca), Stormcatcher (lemure), Clamp Down (tartaruga) |
| **Devia** (25) | Flare, Blaze Trail · Sea Spray, Ripple · Tremor, Sinkhole · Spore Burst, Puffball · Sirocco, Slipstream, Headwind, Dust Devil · Flash Step · Caltrops, Tripwire · Miasma · Evil Eye, Wing Buffet, Tangle, Tail Sweep · Transfix e Maelstrom (medusa), Undermine (talpa), Wing Frenzy (colibrì), Third Eye (tasso) |
| **Soccorri** (8) | Bubble Guard, Hot Spring, Ebb Tide · Fairy Ring · Second Wind · Quick Charge, Overclock · Bloodlust |
| **Assisti** (40) | Tutte le altre: i colpi diretti |

Così la mossa che scegli durante la partita conta due volte: per quando la lanci e per come difende. La riga "Nel duello: ..." dirà anche quale intervento dà.

### Le mosse che oggi parlano di parate

| Mossa | Oggi | Diventa |
| --- | --- | --- |
| Sea Spray | +4 Focus a ogni parata | +8 a ogni intervento a tempo |
| Static Pulse | Scossa da 8 a ogni parata | Scossa da 16 a ogni intervento a tempo |
| Bayonet Charge | +8 per colpo parato, massimo 4 | +12 per intervento a tempo nell'ultimo turno del boss, massimo 3 |
| Honeypot | Cura tutti se nessun colpo va a segno | Cura tutti se su quell'attacco l'intervento è a tempo |
| Riposte | Il furetto risponde la prima volta che è colpito il domatore | La prima volta che è colpito **chiunque** della squadra |

Il resto vale come prima: rallentato e frastornato rendono l'anello più lento, Blight più veloce, Headwind toglie un colpo, le trappole scattano prima della scelta.

## 4. Chi colpisce il boss

- **Tre attacchi su quattro vanno sui mostri**, uno sul domatore (oggi è il contrario: due su tre sul domatore).
- **Il primo attacco del turno** va sul mostro che gli ha fatto più danno. **Gli altri** su quello messo peggio, anche se è lo stesso: il boss prova a finirlo.
- Chi provoca e chi lo tiene all'amo vengono prima, come oggi.
- **"Nel mirino" (scelta mia):** durante il tuo turno un occhio rosso sta sopra chi riceverà il primo attacco, e si sposta mentre giochi. Così sai chi curare o proteggere.
- **Sui mostri picchia 4 volte più forte.** Serve: con la forza di oggi, anche puntandoli sempre non ne cade nessuno.
- **Contro la valanga:** finché hai almeno un mostro a terra il boss fa **un attacco in meno** (mai meno di uno).

### Quanto è difficile: misurato

60 duelli per riga, squadre e mosse a caso, giocati da un bot in una copia usa e getta, con 3 mostri in campo. Le cinque mosse da tradurre (sezione 3) lì non erano ancora tradotte: al passo N1 la tabella si rifà.

| Come giochi | Vittorie | KO per duello |
| --- | --- | --- |
| **Oggi**, senza difenderti | 42% | 0 |
| **Oggi**, schivando metà dei colpi | 93% | 0 |
| **Nuovo**, senza mai intervenire | 42% | 1,2 |
| **Nuovo**, sempre fuori tempo | 88% | 0,8 |
| **Nuovo**, a tempo una volta su due | 100% | 0,2 |
| **Nuovo**, a tempo nove volte su dieci | 100% | 0 |

Cosa dice: il tasto a tempo **non è obbligatorio** (sbagliandolo sempre si vince quasi 9 volte su 10), ma scegliere chi mandare sì. La durata resta 5-9 giri. Chi gioca bene però vince sempre: se provandolo è troppo facile, si alza la forza del boss. Il bot sceglie quasi sempre l'intervento sensato, una persona no; e usa Soccorri pochissimo, quindi quel numero è il meno sicuro.

## 5. La schermata più viva

![La scelta, più viva](bozze/interventi_duello/scelta_viva.jpg)

1. **Il menu nasce dal mostro.** Esce da sotto i suoi piedi e cambia col mostro: non solo colore, anche **bordo**. Fuoco a fiamme, Acqua a onda, Terra a blocchi rotti, Natura a spine, Aria a tagli sottili, Fulmine a zigzag, Metallo ad angoli netti, Corruzione che cola. Cambiando mostro il vecchio menu rientra e quello nuovo scatta fuori.
2. **L'occhio "nel mirino"** sta sopra il bersaglio e batte più forte se è in pericolo.
3. **Il boss minaccia mentre scegli.** Ogni pochi secondi si sporge verso chi ha nel mirino, sbatte la zampa, ringhia.
4. **I mostri reagiscono.** Saltano di gioia su un CHIUDE! o una debolezza, si ritraggono quando il boss li punta, stanno curvi e col fiato corto sotto un terzo della vita. **Restano sempre al loro posto.**
5. **I riquadri scattano quando succede qualcosa.** La casella di chi è colpito trema, quella di chi agisce si alza, la barra del Focus dà un colpo quando si riempie, l'All-Out pulsa quando è pronto.

**I limiti:**

- niente si muove senza un motivo, tranne il respiro delle figure e la camera di adesso;
- le scritte non cambiano posto dentro la carta: si muove il bordo, non quello che leggi;
- mentre l'anello si stringe tutto il resto sta fermo, camera compresa;
- nessun disegno nuovo da fare: si piegano gli sprite che ci sono, i bordi li disegna il codice;
- ogni movimento ha la sua forza nei dati, fino a zero.

## 6. Come si vedono gli interventi

- **Difendi:** il mostro salta davanti al bersaglio, prende il colpo, torna al suo posto.
- **Assisti:** scatta contro il boss mentre attacca, colpi che si incrociano.
- **Devia:** un'onda del suo elemento sposta il colpo, che passa di lato.
- **Soccorri:** luce del suo elemento sul bersaglio, che resta in piedi.

A tempo: lampo, scritta grande, un attimo di fermo. Fuori tempo: lo stesso gesto, più piccolo e senza fermo. Il disegno è quello che la mossa ha già.

## 7. Le strade considerate

- **A. Un anello per attacco, e scegli chi interviene (proposta).** La squadra conta anche in difesa. Costo: una scelta in più 2-3 volte a giro.
- **B. Gli anelli di oggi, più gli interventi come premio.** Cambia poco, ma resta proprio il tasto a tempo che non ti convince, e più affollato.
- **C. Solo la scelta, senza tasto a tempo.** La più calma, ma nel turno del boss le mani restano ferme.

Per confrontare A e C dal vivo ci sarà **un tasto di debug che spegne il tempo**: gli interventi valgono allora sempre tre quarti dell'effetto **(scelta mia)**.

## 8. I passi

Un passo alla volta: dopo ognuno provi e mi dici se andare avanti.

| Passo | Cosa si fa | Cosa vedi |
| --- | --- | --- |
| **N1** | Le regole: bersagli, forza sui mostri, i quattro interventi, l'intervento di ogni mossa, le cinque mosse da tradurre | Quasi niente: prove automatiche e tabella dell'equilibrio rifatta |
| **N2** | La scelta, l'anello unico, l'occhio "nel mirino" | **Si gioca già così. È il punto in cui decidi se ti piace**, prima di spendere lavoro sulla scena |
| **N3** | Le quattro scene degli interventi | Difendi, Assisti, Devia, Soccorri animati |
| **N4** | Il menu che nasce dal mostro, gli otto bordi, i riquadri che scattano | La schermata viva |
| **N5** | Il boss che minaccia, gli umori dei mostri | La scena viva |
| **N6** | Prova generale con 2, 3 e 4 mostri, equilibrio, `DESIGN.md` | Tre partite intere fino al boss |

Se N2 non ti piace ci si ferma lì e si torna indietro: la difesa di oggi resta nel codice, dietro un interruttore, fino a N6.

## 9. Cosa cambia nel design

Con l'ok di Davide, `docs/DESIGN.md` ("Il boss: duello a turni") cambia in questi punti: il turno del boss, il contrattacco, le ricariche del Focus, la vita dei mostri nel duello. Va corretta anche la frase sulla "punta", superata dai mostri fermi.

Riapre due decisioni di Davide: il tasto a tempo per ogni colpo (2026-12-19) e "il KO sia raro ma possibile" (2026-12-21), che nel duello diventa più frequente per chi si difende male.

## 10. Per chi lo costruisce

- **Dati.** Campo `intervention` in `DuelMoveData` (enum); numeri dei quattro interventi, finestra, bersagli, forza sui mostri e attacco in meno in `data/config/duel.tres`. Nessun `if` sul nome di una mossa.
- **Codice.** `duel.gd` ha già quasi 2000 righe: gli interventi vanno in un file loro (`duel_interventions.gd`), come `duel_moves.gd` e `duel_states.gd`.
- **Ordine di un attacco:** trappole, bersaglio, annuncio, scelta, anello, colpi, Assisti e cura di Soccorri. L'anello si chiude sul primo colpo; gli altri seguono `hit_delays`.
- **I colpi restano uno per uno** dentro il sistema: servono a confuso, Caltrops, Tripwire, scudi e Headwind.
- **Difendi al posto del domatore** conta come un colpo su un mostro, forza ×4 compresa.
- **Regole che restano:** il duello funziona anche senza scena, camera ferma da `boss_attack_started` a `boss_attack_finished`, ogni informazione nuova va aggiunta a `test_duel_hud`, mai dare per scontato che i mostri siano 3.
- **Da aggiornare:** `test_duel_balance`, i due bot del duello, le frasi delle cinque mosse, `docs/MOSSE_DUELLO.md`.
