# Brughiera D1: il temporale, il Parafulmine, "Il temporale si ferma"

Progetto: `docs/PIANO_ZONE.md` (sezioni 2 e 3) e `docs/PIANO_EVENTI.md`. Primo pezzo della prova 3, chiesto da Davide il 2026-12-24 ("Comincia la prova 3").

**Decisioni di Davide (2026-12-24):** i nemici colpiti da un fulmine restano Carichi; il Parafulmine vale dappertutto, ma con un'attesa lunga e a caso, "una cosa sentita quasi per fortuna".

1. `ZonesDraw`: la strada del temporale (`storm_path`) dal codice, con un caso suo; `with_storm` per le prove.
2. `ZonesStorm`: dove sono le nuvole, i fulmini, l'esperienza doppia, il Parafulmine. Solo segnali.
3. `ZonesHorde.on_bolt_fallen`: in mezzo cade, attorno restano Carichi.
4. Evento `STORM` in `ZonesEvents`: le nuvole corrono su una roccaforte e ci restano.
5. `ZonesStormView`, `sky_light` di `moor.gdshaderinc`: ombra, pioggia, lampi. Mappa, radar, riquadro.
6. Cimelio `ROD`: `RelicData`, disegno, `DuelRelics`, scena del duello.
7. Prove, partite automatiche, foto, documenti.

**Scelte di Claude, da giudicare giocando** (numeri in `ZonesConfig`, gruppo "Temporale"):
- Le nuvole sono un cerchio largo 120 unità su una mappa di 480. La strada non è a caso del tutto: si tiene la prima che un giocatore che va di roccaforte in roccaforte incontra per 100-260 secondi in tutto. Con una strada qualunque una partita su quattro non lo vedeva mai. Comincia dal lato lontano dal domatore.
- Un fulmine ogni 4-8 secondi di gioco, solo quando il domatore è sotto le nuvole; uno su tre lo punta. Segnato 2,2 secondi prima. Al domatore fa 6, ai mostri niente.
- Al centro del cerchio i nemici cadono, attorno restano vivi e Carichi.
- L'esperienza doppia vale per chi sta sotto le nuvole, per domatore e squadra. Con la luna rossa non si somma: resta doppia.
- Lontano dal domatore il temporale non toglie niente agli eserciti.
- Parafulmine: un fulmine ogni 40-120 secondi, sul gruppo più fitto entro 12 unità, solo contro i nemici. Sotto le nuvole, tutti i fulmini colpiscono solo i nemici.
- Parafulmine nel duello: un fulmine ogni due giri, 80 di danno; se il boss non ha un segno, gli lascia quello del Fulmine.
- Evento: la roccaforte più vicina ancora in piedi, 90 secondi; l'esercito perde il 30% quando le nuvole arrivano.
