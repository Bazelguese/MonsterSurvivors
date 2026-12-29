# Frutti nel duello: le scelte fatte da Claude

*Costruendo `2026-12-28-frutti-duello-il-colpo-che-cambia-aspetto.md` queste cose il piano non le diceva, o le diceva in un modo che non funzionava. Ogni riga: cosa, perché, cosa costa se è sbagliata. Si cambiano tutte.*

## Le scelte

- (compito 1) L'anticipo del disegno non è un campo della scheda: sta già fra quelli di tutte le mosse (`sheet_leads`) — nessun costo.
- (compito 1) Un campo in più, `duel_beam_beats`: il raggio batte a scatti suoi — nessun costo.
- (compito 2) La grandezza del Cocomerone si vede a metà (1,5 volte, maturo 1,8): intera, normale e maturo finivano uguali sul massimo — un numero.
- (compito 2) I colpi possono stare più in alto o più in basso: due stoccate affiancate sembravano una, e quelle grandi passavano sopra la testa del boss — poco, per il resto è spento.
- (compito 2) Come sono i frutti di chi attacca lo dice il duello con un segnale suo (`base_look_told`) — nessun costo.
- (compito 3) Gli acini sono acini d'uva, del colore del colpo: spuntoni e anelli in miniatura sul petto del boss non si capivano — tre disegni.
- (compito 3) Pozza e chiodi restano a terra dove sono anche se il boss scatta in avanti; gli acini lo seguono — una riga.
- (compito 3) Un segnale in più, `fruit_struck`: dice quale cosa è scoppiata e di chi — nessun costo.
- (compito 4) Gli acini stanno attaccati a un osso del boss, detto dal suo corpo (`pips_bone`, `pips_up`): il Padrone ha la testa molto in avanti e finivano per aria — due righe per ogni corpo nuovo.

## Trovato dalla revisione e corretto

- Quando il Padrone si buttava addosso a qualcuno gli acini restavano indietro, per aria. Adesso gli stanno addosso, e una prova lo guarda per tutto ogni attacco.

## Piccolezze trovate dalla revisione, rimandate

- Mentre il boss tiene qualcuno in mano (la Presa), un acino può vedersi un attimo sopra un suo dito.
- Alcuni tempi del disegno (quanto ci mette a comparire una cosa) stanno nel codice e non nel file dei numeri.
- La prova del mostro che esce dal campo è fatta a tavolino, non con un cambio vero (la revisione l'ha provato davvero, e va).
- Un mostro nuovo col suo colpo non messo nell'elenco dei fogli darebbe un errore: oggi non succede con nessuno degli otto.
