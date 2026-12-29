# Il Padrone: l'attacco speciale "A cuccia"

Tavola approvata da Davide il 2026-12-29 ("Costruisci lo speciale"; `docs/bozze/padrone_speciale/carezza_e_bocca.jpg`). Dove sta il domatore durante il giro l'ha scelto lui: **"Ti porta via"**. **Il nome "A cuccia" l'ha proposto Claude; giudizio di Davide su nome e scena, 2026-12-29: "Va bene".** Prende il posto di "Fauci dell'abisso", il morso in prestito da Rampasso.

## Cosa si vede

1. **Un turno prima.** Campo largo, il domatore da solo: lui arriva piano, a quattro zampe, fissandolo. Stacco alle spalle: la zampa si alza e gli si posa sulla testa. (Solo la prima volta c'è l'arrivo; poi si comincia dalla zampa.)
2. **Nero.** Quando torna la luce il domatore è dall'altra parte della radura, sotto la zampa, e la squadra è lontana.
3. **Il tuo giro** si gioca così: mosse, ordini e All-Out funzionano come sempre.
4. **Il suo turno.** Le dita stringono, il domatore si piega, la bocca gli si apre davanti. Si sceglie chi interviene guardando da dentro la gola.
5. **Il morso**, di fianco. Chi protegge si pianta fra i denti. Poi un nero, e sono tutti al loro posto.

La schermata sparisce durante la carezza e torna quando si sceglie.

## Le regole (non cambiano)

Sotto metà vita, poi ogni tre turni; solo sul domatore; metà della vita massima, al massimo dimezzata da un intervento; l'ultima salvezza vale. Se va a terra o si addormenta perde l'attacco, e il domatore è libero. Niente da premere a tempo.

## Come è costruito

- **Dato:** `data/bosses/attacks/cuccia.tres`, gesto `MAW` e `captures` acceso. Chi non lo sa fare (in piedi, o un altro corpo) gioca lo speciale di prima.
- **Movimenti:** `tools/padrone_caress.py` (`caress`, `hold`, `squeeze`, `ready_mawR`, `mawR`), solo a quattro zampe.
- **Regia:** `DuelCaptive` (`scripts/ui/duel_captive.gd`), un pezzo del regista. Numeri e inquadrature nel gruppo "Sotto la zampa" di `data/config/duel_stage.tres`, contati dal domatore col boss davanti.
- **Prova:** `scenes/tests/test_duel_captive.tscn`.

## Limiti che si sanno

Con cinque set del guardaroba un ornamento alto e sottile (corna, banderuola, candela) spunta fra le dita.
