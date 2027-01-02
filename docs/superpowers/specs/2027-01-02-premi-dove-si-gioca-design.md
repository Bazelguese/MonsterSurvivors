# I premi delle roccaforti, girati accanto alla loro luce 

Stato: **approvata da Davide il 2027-01-02 ("Sì, costruiscili") e costruita lo stesso giorno; aspetta il suo giudizio.** Foto 33-38 in
`docs/bozze/interfaccia/25_luoghi/`, sorgenti in `sorgenti/premi/`.

## L'idea (proposta di Claude)

Alla E la telecamera scende accanto alla colonna di luce. Il domatore si china e tende la mano, la squadra aspetta
dietro, al buio; chi si guarda viene avanti, davanti alla luce. **Dentro la luce si vede cosa darebbe il premio:**

- **Evoluzione:** com'è dopo, fatto di luce. Scelto, la luce gli entra addosso e parte la scena dell'evoluzione che
  c'è già.
- **Mosse scordate:** lui stesso, di luce, che fa le mosse che non ha. Scelto chi, le prova sul campo come nella mossa
  da imparare e nel patto (`MoveTrial`); poi la luce gli entra addosso.
- **Un posto in più:** "In campo" = un cerchio vuoto accanto alla luce, e ci entra il primo della riserva; "In riserva" =
  il cerchio è dietro, al buio, accanto a chi aspetta.

Scritte come nel patto: banda nera in alto, strappo nero in basso, una lama per scelta.

## Da decidere con Davide

- Cura, Due livelli e Focus +40 non hanno niente da scegliere. Proposta: restano immediati, senza fermare il gioco (costruito così; Davide non ha obiettato).

## Regole che restano

Niente cambia nei premi: stessi generi, stessi numeri, un premio non preso resta acceso. È solo da vedere. Il domatore
non si sposta fra una scelta e l'altra. Chi torna al suo posto passa dietro alla luce, mai davanti.

## Com'è costruito (2027-01-02)

- `PrizeFilm`, un pezzo di `CardScene` accanto a `MoveTrial` e `PactFilm` (base comune `FieldFilm`), numeri in
  `data/config/prize_film.tres`. Squadra attorno alla luce: `SquadCircle`. Luce, figura e cerchio: `PrizeLight`.
- La telecamera sceglie da sola il lato senza costruzioni né tronchi; si allontana per i mostri grandi, e la figura
  dentro la luce si rimpicciolisce se è troppo grande (i giganti di stadio 3).
- L'evoluzione comincia nello stesso posto e nello stesso fotogramma, senza il lampo della bozza.
- Chi ha i posti delle mosse pieni passa alla mossa da imparare restando lì; se rifiuta, la luce resta accesa.
- Provato con ogni linea a ogni stadio, in tutti i luoghi di più partite di brughiera e Bosco, in sella, con chi è a
  terra, con chi è in riserva (si vede grigio, col perché).
- I premi dei passaggi "Vai tu!" non hanno una luce: la schermata ha i raggi dietro.
