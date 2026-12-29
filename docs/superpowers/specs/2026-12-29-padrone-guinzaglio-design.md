# Il Padrone: "Al guinzaglio", attacco normale

**Stato: costruito; giudizio di Davide, 2026-12-29: "Va bene".** Tavola chiesta da lui il 2026-12-29 ("Prepara la tavola del guinzaglio"): `docs/bozze/padrone_speciale/guinzaglio_normale.jpg`. Poi: "Sì, aggiungilo come quinto attacco". Prende il posto dell'idea 3 di `2026-12-28-padrone-attacco-speciale-idee.md`, che aveva ancora il tasto a tempo.

## Cosa si vede

1. **La prende.** Si china in silenzio: due dita sulla coda della sciarpa.
2. **Chi lo ferma?** La camera è sul suo pugno e guarda lungo la stoffa tesa, fino a chi è preso. Il mondo è quasi fermo, si sceglie con calma.
3. **Tre strattoni.** Ogni volta il corpo va indietro con tutto il peso, e chi è preso si avvicina. Dopo il terzo è lì sotto.
4. **A quattro zampe** la stoffa è fra i denti e la testa scrolla.
5. **Al buio** si vede solo la sciarpa che si tende verso due occhi rossi. Compare dopo la scelta, quindi non svela prima chi è il bersaglio.

## Le regole

- **È il quinto attacco** (Davide, 2026-12-29). **I Morsi a raffica restano** ("Mi piacciono i morsi sono da cane").
- **Numeri dei Morsi:** tre colpi da 5, stesso bersaglio. Nessun tasto; le difese sono quelle di sempre, senza eccezioni.
- **Chi si butta in mezzo tiene la stoffa:** chi è preso resta dov'è, gli strattoni li prende lui.
- **Se il bersaglio è un mostro**, che la sciarpa non ce l'ha, il Padrone gli mette al collo la sua.
- **Difficoltà rimisurata** (livello 12, chi interviene a caso, 300 duelli per riga). Prima e dopo:

| Mostri | Duelli vinti | Giri | Mostri a terra per duello |
|---|---|---|---|
| 2 | 82% → 81% | 10,0 → 10,5 | 0,71 → 0,72 |
| 3 | 79% → 79% | 7,2 → 7,3 | 1,58 → 1,73 |
| 4 | 78% → 79% | 6,6 → 6,4 | 2,52 → 2,49 |

  Sono differenze che possono essere caso: nessun numero è stato ritoccato.

## Come è costruito

- Gesto `LEASH` di `BossAttackData`; attacco in `data/bosses/attacks/guinzaglio.tres`. Un corpo che non lo sa fare (`leashes()` di `BossModel`) gioca lo stesso attacco come una mascella che si chiude.
- La scena è `DuelLeash` (`scripts/ui/duel_leash.gd`), un pezzo del regista; la stoffa `LeashCloth`; numeri nel gruppo "Al guinzaglio" di `duel_stage_config.gd`, inquadrature in `duel_stage.tres`.
- Movimenti del Padrone in `tools/padrone_leash.py`: la prende, resta fermo con la stoffa tesa, tre strattoni; in piedi con la mano, a quattro zampe coi denti.
- Il collo di ogni mostro, stadio per stadio, è in `data/config/necks.tres` (`python3 tools/necks.py`).
- Si allontana e torna a casa solo mentre lo schermo è nero.
- Chi indebolisce il colpo senza fermarlo accorcia lo strattone (`leash_weaker`); la camera segue quanto si è mosso davvero chi è preso.

## Giudizio di Davide

"Va bene" (2026-12-29), visto il video. Gli erano stati chiesti insieme la scena, il nome "Al guinzaglio" e la sciarpa attorno al corpo di chi non ha un vero collo (medusa, lumache, lombrico, squali).
