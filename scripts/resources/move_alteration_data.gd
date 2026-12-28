class_name MoveAlterationData
extends Resource
## Un'alterazione di una mossa (MOSSE.md, sezione 5, "I potenziamenti che
## alterano la mossa"; passo M10 del piano delle mosse): un potenziamento che
## cambia la mossa invece di farla solo più grande. Si prende una volta sola e
## conta come uno dei 3 tipi di potenziamento della mossa (risposta 3 di
## Davide), con lo stesso conto dei potenziamenti di numeri
## (MoveUpgradesConfig.can_take, volte massime 1).
##
## Ogni mossa di catalogo ne ha 3: le 2 del suo gesto (scritte una volta sola
## in data/config/move_alterations.tres, MoveAlterationsConfig) e 1 sua
## (TechniqueData.alterations, nel file della mossa). Le firme non ne hanno
## (risposta 4 di Davide).
##
## Come si fa: un elenco di numeri della mossa che cambiano (changes). Per le
## famiglie Scambio e Stato più forte i numeri cambiano sulla copia base della
## mossa appena si prende la carta (come i potenziamenti di numeri); per la
## Raffica solo al lancio, se la mossa è nella posizione giusta della raffica
## del Focus (burst). Forma, Finale e Scia chiedono codice nuovo (Parte F):
## anche loro cambiano numeri della mossa appena prese (per esempio
## split_strikes, follows_caster, finale_fire), e il combattimento li sa
## usare. Quelle dei gesti restano con in_game spento finché il codice non
## c'è per tutte le mosse del gesto: una mossa le accende per sé con
## TechniqueData.gesture_alterations_ready (dal passo M20, Fuoco e morso).

## Le sei famiglie (MOSSE.md). SHAPE: forma (cambia la mira). STRONGER_STATE:
## stato più forte. FINALE: alla fine succede qualcos'altro. TRAIL: scia.
## TRADE: scambio (dà una cosa e ne toglie un'altra). BURST: raffica.
enum Family { SHAPE, STRONGER_STATE, FINALE, TRAIL, TRADE, BURST }
## Raffica: quando vale. NONE: sempre (non è una Raffica). FIRST: se è la
## prima della raffica. LAST: se è l'ultima. PER_OTHER: per ogni altra tecnica
## della raffica (i numeri cambiano tante volte quante sono le altre).
## SAME_ELEMENT: se nella raffica c'è un'altra tecnica dello stesso elemento.
enum Burst { NONE, FIRST, LAST, PER_OTHER, SAME_ELEMENT }

## La chiave nel conto dei potenziamenti della mossa (non cambiarla dopo).
## Unica fra le alterazioni di una stessa mossa (gesto e sue).
@export var id: StringName = &""
@export var family: Family = Family.TRADE
## Il pezzo del titolo della carta, dopo il nome della mossa ("area doppia":
## "Flare: area doppia") e il nome breve nella lista del Focus.
@export var short_name: String = ""
## La frase intera, sulla carta. "{element}" diventa "di Fuoco", "d'Acqua"...
## (l'elemento della mossa in mano al mostro).
@export var text: String = ""
## Gesto (solo per le alterazioni del gesto, in data/config/move_alterations.tres):
## di quale gesto è. NONE per quelle di una mossa.
@export var gesture: TechniqueData.Gesture = TechniqueData.Gesture.NONE
## Se c'è nel gioco: spento = scritta ma non ancora fatta (la sua famiglia
## chiede codice che arriva più avanti): le carte non la propongono mai.
@export var in_game: bool = false
@export var burst: Burst = Burst.NONE
## I numeri della mossa che cambia.
@export var changes: Array[MoveAlterationChange] = []
## Il disegno che la mossa prende con questa alterazione, per quelle che le
## cambiano forma. Vuoto = resta il suo. Non cambia il gioco.
@export var sheet: VfxSheet


## Se cambia la mossa per sempre appena presa (Scambio, Stato più forte) e non
## solo al lancio (Raffica).
func is_permanent() -> bool:
	return burst == Burst.NONE


## Cambia i numeri della mossa move, times volte (vedi MoveAlterationChange).
func apply_to(move: TechniqueData, times: int = 1) -> void:
	for change: MoveAlterationChange in changes:
		if change != null:
			change.apply_to(move, times)
	if sheet != null:
		move.vfx_sheet = sheet


## I nomi dei numeri che cambia.
func properties() -> PackedStringArray:
	var list: PackedStringArray = PackedStringArray()
	for change: MoveAlterationChange in changes:
		if change != null and not list.has(String(change.property)):
			list.append(String(change.property))
	if sheet != null:
		list.append("vfx_sheet")
	return list


## Quante volte vale al lancio, nella raffica: first/last se è la prima o
## l'ultima, others quante altre tecniche ci sono, same_element se una di
## loro è dello stesso elemento. 0 = non vale (o non è una Raffica).
func burst_times(first: bool, last: bool, others: int, same_element: bool) -> int:
	match burst:
		Burst.FIRST:
			return 1 if first else 0
		Burst.LAST:
			return 1 if last else 0
		Burst.PER_OTHER:
			return maxi(others, 0)
		Burst.SAME_ELEMENT:
			return 1 if same_element else 0
	return 0


## La frase con l'elemento della mossa ("di Fuoco"; senza elemento resta
## "dello stesso elemento").
func sentence(element: TypeData) -> String:
	var of_element: String = "dello stesso elemento"
	if element != null and element.display_name != "":
		var name: String = element.display_name
		of_element = ("d'%s" % name) if "AEIOUaeiou".contains(name.left(1)) else ("di %s" % name)
	return text.replace("{element}", of_element)
