# Brughiera D5: l'ultimo schieramento

Progetto: `docs/PIANO_EVENTI.md`, atto terzo. Quinto pezzo della prova 3, chiesto da Davide il 2026-12-24 ("Comincia l'Ultimo schieramento").

**Decisioni di Davide (2026-12-24, risposte a scelta):**
- I guardiani restano, da soli: si entra nella roccaforte vuota e il guardiano esce subito, senza esercito attorno. Battuto lui è libera: premio, cimelio e patto come sempre.
- L'esercito di una roccaforte liberata mentre è davanti alla tana: metà si perde, metà scappa verso le roccaforti ancora in piedi e le rinforza, come nella Nebbia.

1. Evento `MUSTER` in `ZonesEvents`: chiamata, due minuti, quale roccaforte indicare, fine.
2. `ZonesWar`: bande `RANKS` (l'esercito alla tana) e `LEAVERS` (chi si vede uscire o tornare); chi è via lo dice `aways_changed`.
3. `ZonesGuard`: con l'esercito via, il guardiano esce appena si entra.
4. Cartelli, mappa, riquadro, partita automatica, prove, foto, documenti.

**Scelte di Claude, da giudicare giocando** (numeri in `ZonesConfig`, `muster_*`):
- Venti secondi di avviso, prima che escano: serve per avvicinarsi a una roccaforte.
- Un esercito va alla tana in 15 secondi, e in 15 torna a casa. Chi si vede uscire corre via e non fa più male; se lo si batte conta.
- Davanti alla tana gli eserciti stanno in cerchio, a file, ognuno dalla sua parte: circa 240 a schermo in tutto. Se ci si avvicina attaccano tutti insieme.
- La freccia porta alla roccaforte col guardiano più vicina; sulle altre si legge "vuota".
- Chi è in viaggio da prima (colonne, fuggiaschi) arriva lo stesso, e il suo numero si aggiunge.
- Se tutte le roccaforti sono libere, o nessun guardiano è in casa, l'evento non esce.
- Se si entra nella tana durante l'evento, quando il gigante si sveglia lo schieramento scappa.

**Misurato** (tre partite automatiche, mostri a livello 10 dall'inizio): nei due minuti cadono 2 o 3 roccaforti, in 9-64 secondi l'una e con pochissimi battuti. È il premio dell'evento, ma è forte: tre premi e tre cimeli. Nel gioco vero esce solo dopo i 15 minuti, quando di roccaforti in piedi ne restano meno. Sono pochi casi: è un'indicazione.
