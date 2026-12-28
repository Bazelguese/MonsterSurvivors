class_name InterlockData
extends Resource
## Un incastro: lo stato di chi si colpisce e il tipo della mossa (il suo scheletro) fanno
## succedere una cosa in più (docs/DESIGN.md, "Gli incastri"). Ce n'è uno per stato.

@export var state: TypeData.ElementState = TypeData.ElementState.NONE
## L'elemento dello stato: dà il colore.
@export var element: TypeData
@export var skeleton: TechniqueData.Skeleton = TechniqueData.Skeleton.STRIKE
## Quando scatta, sulla scena: "INCASTRO: caduta a catena".
@export var display_name: String = ""
## Le frasi sulla carta, dopo "Incastro: ": nell'orda, nel duello, in difesa. {n} è un numero.
@export var horde_text: String = ""
@export var duel_text: String = ""
@export var help_text: String = ""
## Nel duello, per quello che si usa invece di durare (trappole, potenziamenti a mossa).
@export var duel_other_text: String = ""
