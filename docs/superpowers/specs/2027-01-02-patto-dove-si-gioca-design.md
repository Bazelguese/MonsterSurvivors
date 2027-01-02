# Il patto dove si gioca, con lo strappo (progetto)

Bozza filmata approvata da Davide: "Mi piaceva la divisione che c'era prima", "Strappo nella scena nuova", e il 2027-01-02
"Sì, costruisci il patto". Foto 27-32 e sorgenti della bozza in `docs/bozze/interfaccia/25_luoghi/`.

## Cosa si vede

1. **Il prezzo.** Alla E la telecamera scende accanto alla creatura. Dopo un attimo lo schermo si strappa: di qua lei è
   viola con gli occhi rossi, e c'è la folla; di là ha i suoi colori, il luogo diventa un fondale a raggi del suo elemento
   e c'è il domatore che tende la mano. Lo strappo passa appena oltre il suo occhio più grande e la segue. La luce ai piedi
   del domatore prende il colore di quello che cede. Sotto, lo strappo nero della mossa da imparare coi tre prezzi.
2. **È libera.** Scelto il prezzo lo strappo corre via, il viola si stacca, tornano i colori, compare il nome.
3. **La passiva** (solo la creatura rara): lei da vicino, tre lame.
4. **Chi lasci** (solo a riserva piena): si guarda con gli occhi della creatura. I mostri in fila, campo e riserva; quello
   guardato fa un passo avanti in luce. Scelto, si volta e se ne va nel buio.
5. **Le mosse d'inizio.** Le prova lei, sui nemici attorno, come nella mossa da imparare.

Tornando al prezzo lei torna corrotta e lo strappo ricompare: finché il patto non è stretto non è successo niente. Il primo
tasto premuto mentre le scritte non ci sono le fa solo comparire.

## Come è fatto

- `PactFilm` (`scripts/systems/pact_film.gd`) è un pezzo di `CardScene`, come `MoveTrial`: usa la sua telecamera, i suoi
  segnali e, per le mosse, `MoveTrial` stesso. Numeri in `data/config/pact_film.tres`.
- `PactScreen` dice cosa si guarda con un `PactLook` (`watched`); il regista risponde se lo gira (`pact_filmed_changed`) e
  quando si può leggere (`pact_ready_changed`).
- La creatura la muove sempre `EliteReturn` (`ReturnFigure`), i mostri in fila la Squadra (`SquadRow`, un pezzo di
  `SquadCards`), lo strappo sullo schermo e il fondale `PactTear`. I sei punti dello strappo arrivano uguali a schermo,
  fondale, creatura e orda.
- Il domatore a cavallo si vede in piedi, e la bestia si dissolve: lo stesso meccanismo di quando il suo mostro prova una mossa.
- Se non si può girare (scene di prova senza config, creatura che non c'è) la schermata è la stessa, e dietro ci sono i
  raggi, con lo strappo disegnato.
- È solo da vedere: posti, tempi e regole restano di `PactSystem`.
