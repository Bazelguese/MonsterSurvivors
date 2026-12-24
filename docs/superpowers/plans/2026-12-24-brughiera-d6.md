# Brughiera D6: la guerra fra corrotti

Progetto: `docs/PIANO_EVENTI.md`, atto terzo. Sesto pezzo della prova 3, chiesto da Davide il 2026-12-24 ("Sì procedi").

**Decisioni di Davide (2026-12-24, risposte a scelta):**
- Se si entra nella mischia mentre si combattono, smettono e attaccano tutti e due il domatore. Più si aspetta, meno se ne trovano.
- I due guardiani si vedono, in mezzo ai loro eserciti, che si azzuffano. Poi tornano a casa feriti, e lì si ritrovano con metà vita.

1. Evento `WAR` in `ZonesEvents`: scelta delle due roccaforti e del campo, marcia, battaglia, rottura, fine.
2. `ZonesWar`: bande `WARRIORS`, che si consumano a vicenda; alla fine tornano a casa.
3. `ZonesGuard`: stato `WARRING`, i due in mezzo, la vita che gli resta.
4. `ZonesHorde`: gli scontri (chi vola, chi cade), la zuffa dei guardiani, chi i mostri non mirano da soli.
5. Cartelli, mappa, telecamera, partita automatica, prove, foto, documenti.

**Scelte di Claude, da giudicare giocando** (numeri in `ZonesConfig`, `war_*`):
- Escono i tre quarti di due eserciti di almeno 200 nemici, col guardiano in casa; il resto rimane a difendere. Se non ce ne sono due così, l'evento non esce.
- 25 secondi di avviso, mentre marciano; un minuto di battaglia. Alla fine i due eserciti sono a metà e i guardiani a metà vita; se si rompe prima, in proporzione.
- Li si rompe andando a meno di 17 unità dal centro, o battendone 8 da lontano con le mosse. Finché si combattono i mostri non li mirano da soli, se no la guerra finiva appena si arrivava.
- Avvicinandosi la telecamera si allontana (il doppio), per far vedere la battaglia.
- Dopo la rottura ci sono 45 secondi per batterne 80, e l'evento è riuscito. Chi resta torna a casa.
- Se non ci si riesce, l'esercito col maggior numero di superstiti prende quelli dell'altro, e il suo guardiano guarisce; l'altro resta ferito.
- Un guardiano battuto lì in mezzo vale come nella Caccia: patto, e la sua roccaforte resta senza guardiano per 60 secondi.

**Da sapere:** se li si lascia stare i nemici in tutto restano quelli rimasti dopo la battaglia, cambiano solo di posto. Il prezzo è leggero.

**Misurato** (tre partite automatiche, mostri a livello 10 dall'inizio, evento ripetuto): riuscito 8 volte su 8, sempre entro 8 secondi di gioco dalla rottura (ne bastano così pochi perché arrivano tutti addosso insieme). È un'indicazione: sembra facile, e se lo è si alza `goal` (80) nell'elenco `EVENTS` di `tools/moor_data.py`.
