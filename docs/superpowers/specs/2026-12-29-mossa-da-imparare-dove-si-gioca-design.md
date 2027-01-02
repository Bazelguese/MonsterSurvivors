# La mossa da imparare, provata dove si sta giocando

Davide, 2026-12-29: visto il filmato della bozza, "Sì, costruiscila". Foto della bozza:
`docs/bozze/interfaccia/25_luoghi/23` … `26`; sorgenti usa e getta in `sorgenti/mossa/`.

## Cosa si vede

1. Quando un mostro può imparare una mossa il mondo si ferma e si scurisce, la telecamera scende di lato a lui e **lui la
   fa**: il suo gesto, il disegno vero della mossa, i nemici attorno presi in pieno. La rifà ogni 2,7 secondi finché non
   si sceglie. È solo da vedere: i nemici lampeggiano, nessuno perde vita.
2. In basso uno strappo nero largo quanto lo schermo: la lama col nome e i numeri, cosa fa, le mosse che ha adesso, tre
   scelte (Impara, Sostituisci, Rifiuta).
3. "Quale mossa lascia il posto a …?": le mosse che ha in fila; quella guardata la prova (all'inizio ogni
   volta dal lato opposto; cambiato, vedi in fondo). Accanto danno e ricarica prima ▶ dopo, e cosa si perde.
4. Scelta la mossa: un lampo del suo colore. Se c'è un'altra mossa da decidere la telecamera va da quel mostro; se ci
   sono le carte va da chi riceve la carta. Non torna su in mezzo. Se no, il gioco riparte.

Vale in brughiera, Bosco, arena e canyon, e da ogni parte arrivi la mossa: carte, evoluzione (prima la mossa, poi la
scena di luce), patto, premi.

## I casi

- **Mosse per il domatore** (scudi, cure, protezioni): lui sta davanti al mostro, e il disegno è su di lui.
- **Mosse che spostano chi le fa** (scatti, salti): ci va, e torna con un balzo.
- **Chi è a terra** resta steso; il disegno si vede lo stesso.
- **Il cavalcato** esce dalla bestia e la prova lui, il domatore gli sta accanto; poi si risale.
- **Chi è in riserva** non è in campo: la schermata è la stessa, ma dietro ci sono i raggi del suo elemento e lui grande.
- Con un mostro solo guardato, i compagni sulla strada del colpo non si vedono.

## Com'è fatto

- `MoveTrial` (`scripts/systems/move_trial.gd`), un pezzo di `CardScene`: stessa telecamera, stessi segnali di scena.
  Sceglie da che parte lanciarla (più nemici presi, niente di solido davanti a lui né sulla strada), tiene i tempi della
  prova, dice chi lampeggia. Numeri in `data/config/move_trial.tres`. Vuoto (`trial_config`) = la schermata coi raggi.
- Il disegno è quello del fantasma della mira (`AimGhost`), a forza piena e più piano (`on_trial_changed`,
  `on_trial_drawn`). Quanto aspetta il lampo lo dice il disegno stesso (`light_delay` del suo effetto a volume).
- La Squadra sistema le figure in `SquadCards` (`start_trial`), l'orda dice chi c'è e fa lampeggiare chi le si dice.
- `LearnBoard` disegna le scritte, `LearnMoveScreen` tiene regole e tasti e dice con `move_watched` quale provare.

## Provato

`scenes/tests/test_move_trial.tscn` nei quattro posti, con le tre classi, i tre stadi e i 16 mostri; ogni mossa del gioco
(133), provata e guardata in foto. `test_learn_screen`: ogni mossa si legge tutta e niente si copre.

## Aperto

- Il giudizio di Davide giocando, e gli fps sul suo PC.
- Il suono della mossa si sente solo la prima volta che la prova.
- Dopo, uno alla volta: patto, premi, cimelio, evoluzione.

## Il domatore sta fermo (2027-01-02)

Davide, visto il patto: "il domatore mica si deve spostare durante la dimostrazione di una mossa o l'altra". Il suo posto
si decide una volta sola (nella mossa da imparare con la prima, nel patto è quello del prezzo) e resta quello: da una
mossa all'altra girano la telecamera e la direzione del colpo. Anche la telecamera non passa più ogni volta dal lato
opposto: resta dov'è finché non serve girare, perché così si capisce che nessuno si è mosso.
