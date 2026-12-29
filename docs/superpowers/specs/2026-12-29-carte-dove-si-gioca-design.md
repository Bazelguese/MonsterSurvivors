# Le carte del level-up girate dove si sta giocando

Davide, 2026-12-28: "vorrei che ti concentrassi per sostituire alcuni sfondi con gli elementi di gioco", "un taglio molto
più cinematografico, se abbiamo dei begli ambienti sfruttiamoli al meglio!". Il 2026-12-29 ha visto la bozza filmata e
ha detto "Mi piace molto". Foto della bozza: `docs/bozze/interfaccia/25_luoghi/20`, `21` e `22`.

## Cosa si vede

1. Al livello il mondo si ferma e si scurisce. Le carte entrano subito da destra; la telecamera intanto scende in mezzo
   all'orda, accanto a chi riceve la carta guardata. Non si aspetta: si può scegliere mentre lei è ancora in viaggio.
2. Guardando un'altra carta la telecamera va da un altro, senza stacchi. Carta di un mostro = lui. Reazione = i due
   mostri, il secondo arriva di corsa accanto al primo. Domatore = lui. Tutta la squadra = tutti.
3. Presa la carta: un lampo del suo colore, chi la riceve esulta (mezzo secondo, meno per chi sceglie subito), la
   telecamera torna su e il gioco riparte. Con più livelli insieme non torna su fra uno e l'altro.
4. A schermo restano due bande nere, il livello, il nome di chi si guarda e le lastre. Niente raggi né velo.

Vale in brughiera, notte nel Bosco, arena e canyon. Le carte dicono le stesse cose di prima, coi tasti di prima.

## Com'è fatto

- `CardScene` (`scripts/systems/card_scene.gd`): il regista. Riceve dalla schermata la carta guardata, chiede alla
  Squadra chi mostrare (`CardCast`), muove la telecamera, scurisce, apre l'erba. Solo segnali. Numeri in
  `data/config/card_scene.tres`. `plays` spento = le carte restano, senza la scena.
- `SquadCards` (`scripts/systems/squad_cards.gd`), un pezzo della Squadra: ricorda posti, versi e balzi, sistema le
  figure per la ripresa e alla fine rimette tutto com'era. **Le regole non si accorgono di niente.**
- `CardFrame` (`scripts/ui/card_frame.gd`): bande, livello, nome, lampo.
- Se il cavalcato riceve la carta, o la riceve il domatore in sella, si riprende la bestia col domatore sopra.

## Quando c'è qualcosa in mezzo

La telecamera sceglie il lato più libero vicino a dove si stava guardando. Tiene conto di colline, tronchi, rocce della
mappa e delle cose costruite, che chi le disegna dice col segnale `boxed`. Se nessun lato è libero sale. Se resta
comunque una pietra o un rovo davanti, si apre (`shaders/parted_way.gdshaderinc`), come fa l'erba. I compagni davanti
non si vedono e il domatore si fa da parte.

## Provato

`scenes/tests/test_card_scene.tscn`, nei quattro posti, con le tre classi e i tre stadi; più le prove che c'erano già.

## Aperto

- Il giudizio di Davide giocando, e gli fps sul suo PC.
- Suoni: sono quelli di prima.
- Dopo, uno alla volta: mossa da imparare, patto, premi, cimelio, evoluzione.
