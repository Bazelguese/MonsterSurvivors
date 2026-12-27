class_name DuelOrderData
extends Resource
## Un ordine che il domatore può dare nel suo turno del duello
## (docs/PIANO_ORDINI_DOMATORE.md, sezione 4). Un file .tres per ordine in
## data/duel_orders/: quelli di tutti sono elencati in data/config/duel.tres,
## quello di una classe sta nel campo duel_order della classe.

## Che regola segue. ALL_OUT: tutta la squadra colpisce, e non costa azioni.
## FOCUS: ridà amount Focus. RESCUE: rialza un mostro KO, che può agire.
## WEAK_NOTCHES: la prossima mossa sulla debolezza riempie amount tacche in più.
## LAST_BOOST: se agiscono tutti, l'ultima mossa fa amount danno in più (0.3 =
## +30%). SAME_ELEMENT: la prossima mossa prende l'elemento di quella appena
## fatta e fa amount danno in più; non scatta la reazione. SWAP: un mostro della riserva
## entra al posto di uno in campo (si offre solo se in riserva c'è qualcuno). PROTECT: si
## sceglie chi salverà la medusa pronta; non costa niente (si offre solo con la passiva
## Angelo custode).
enum Kind { ALL_OUT, FOCUS, RESCUE, WEAK_NOTCHES, LAST_BOOST, SAME_ELEMENT, SWAP, PROTECT }

@export var display_name: String = ""
@export var kind: Kind = Kind.FOCUS
## La frase della carta ({n} = amount in percento).
@export_multiline var text: String = ""
@export var amount: float = 0.0
## La mossa che lo usa non costa Focus.
@export var free_move: bool = false
## Chiede che agiscano tutti i mostri in piedi: contando le azioni non si offre
## (con 4 mostri e 3 azioni sarebbe impossibile).
@export var needs_everyone: bool = false
## Quante volte per duello (0 = sempre).
@export var uses_per_duel: int = 0
## La scritta vicino alla casella del domatore finché l'ordine è attivo.
## {element} = l'elemento che passa.
@export var active_text: String = ""
## Il suono di quando lo dà (vuoto = quello dell'annuncio).
@export var sound: SoundData
