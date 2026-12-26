# Brughiera D4: il Colosso

Progetto: `docs/PIANO_EVENTI.md`, atto secondo. Quarto pezzo della prova 3, chiesto da Davide il 2026-12-24 ("Unisci e fai il Colosso").

**Decisioni di Davide (2026-12-24, risposte a scelta):**
- Premio: col patto la creatura arriva già allo stadio 3, con la passiva di quello stadio a scelta fra due.
- Marcia e basta: non si gira a inseguire nessuno; cammina e ogni tanto pesta a terra. Lo Squilibrio lo ferma. I 100 della scorta attaccano.
- Se arriva, la roccaforte ricade con 300 nemici e lui resta là come guardiano, con la vita che gli si è lasciata. Si riprende battendo loro e poi lui, e il patto si può ancora fare.

1. Evento `COLOSSUS` in `ZonesEvents`: quale roccaforte, la strada, la marcia, vinto o perso.
2. `ZonesHorde`: chi va per la sua strada è un meccanismo solo per creatura rara e Colosso ("walker"); il Colosso non lo sposta la folla.
3. La roccaforte che ricade: `stronghold_seized` (eventi) e `stronghold_retaken` (guerra); il Colosso padrone in `ZonesGuard` (`_lords`).
4. `EvolutionSystem`, `EvolutionScreen`: il salto di due stadi in una schermata sola, con le firme di tutti e due.
5. Telecamera, riquadro, mappa, partita automatica, prove, foto, documenti.

**Scelte di Claude, da giudicare giocando** (numeri in `ZonesConfig`, `colossus_*`):
- Va alla roccaforte libera più vicina a te. Venti secondi di avviso, poi circa 90 di marcia: la strada si vede sulla mappa grande (M). Se può arriva dalla parte della tana.
- Cammina a 1,6 al secondo ed è alto 6, più del doppio di un guardiano. Ha 7 volte la vita di un élite; servono quattro colpi di un elemento a cui è debole per lo Squilibrio.
- Pesta ogni 6 secondi, se sei a tiro: un cerchio largo 7 che si vede 1,8 secondi prima, 20 danni, anche ai mostri che ci sono dentro.
- Da guardiano, oltre a pestare, usa anche le mosse della sua linea.
- Se cade per strada, la scorta scappa.
- Quando la roccaforte ricade: il premio già preso resta preso e quello non preso resta lì; l'ostacolo rotto resta rotto; la tana già aperta resta aperta; il cimelio di quel guardiano non si riprende una seconda volta.
- Vicino a lui la telecamera si allontana di una volta e mezza, se no non si vede intero.
- È di una linea che la squadra non ha. A terra aspetta 15 secondi, come la creatura del Raduno.

**Misurato** (partite automatiche che gli vanno subito incontro in sella): con mostri a livello 14 cade in 37-62 secondi di lotta, quattro volte su quattro; a livello 9 in 80-90 secondi, due partite su quattro, le altre due non avevano ancora finito quando la misura si è chiusa. Sono pochi casi: è un'indicazione.
