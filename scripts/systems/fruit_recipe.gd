class_name FruitRecipe
extends RefCounted
## Com'è il colpo di un mostro coi frutti che ha mangiato: solo conti, e l'unico posto in cui si
## fanno. Ogni frutto cambia una parte (quanti, com'è fatto, che strada fa, cosa succede quando
## tocca, che stato lascia, cosa resta, cos'è), e le parti si sommano.


## Un frutto mangiato.
class Eaten:
	var fruit: FruitData
	var ripe: bool = false

	func _init(p_fruit: FruitData = null, p_ripe: bool = false) -> void:
		fruit = p_fruit
		ripe = p_ripe

	func numbers() -> FruitNumbers:
		return fruit.numbers(ripe)


var shot: BaseShotData
var copies: int = 1
var size: float = 1.0
var pace: float = 1.0
var damage: float = 1.0
var interval: float = 1.0
## Quanto sono più lunghi i colpi sul posto, e più larghe le onde: la metà di quanto è più grosso.
var long: float = 1.0
## Le strade, nell'ordine in cui i frutti sono stati mangiati.
var roads: Array[ShotRoad.Step] = []
## Ne ha mangiata una due volte (il raggio non la rifà: si allarga).
var ripe_road: bool = false
var pips: int = 0
## Gli stati che lascia: [elemento, forza].
var states: Array[Array] = []
## Quanti attacchi sono partiti: con più stati il colore cambia a ogni attacco e a ogni copia.
var fired: int = 0
var nail_share: float = 0.0
var beam: bool = false
var beam_share: float = 0.0
var beam_reach: float = 1.0


static func make(eaten: Array[Eaten], p_shot: BaseShotData) -> FruitRecipe:
	var recipe: FruitRecipe = FruitRecipe.new()
	recipe.shot = p_shot
	for one: Eaten in eaten:
		var numbers: FruitNumbers = one.numbers()
		recipe.copies *= numbers.copies
		recipe.size *= numbers.size
		recipe.pace *= numbers.pace
		recipe.damage *= numbers.damage
		recipe.interval *= numbers.interval
		recipe.pips = maxi(recipe.pips, numbers.pips)
		recipe.nail_share = maxf(recipe.nail_share, numbers.nail_share)
		if one.fruit.road != FruitData.Road.NONE:
			recipe.roads.append(ShotRoad.Step.new(one.fruit.road, numbers.rounds))
			recipe.ripe_road = recipe.ripe_road or one.ripe
		if one.fruit.state != null:
			recipe._leave(one.fruit.state, numbers.state_power)
		if one.fruit.beam:
			recipe.beam = true
			recipe.beam_share = maxf(recipe.beam_share, numbers.beam_share)
			recipe.beam_reach = maxf(recipe.beam_reach, numbers.beam_reach)
	recipe.long = (1.0 + recipe.size) * 0.5
	return recipe


func _leave(element: TypeData, power: float) -> void:
	for state: Array in states:
		if state[0] == element:
			state[1] = maxf(state[1], power)
			return
	states.append([element, power])


## Se si stacca dal mostro e vola, invece di colpire sul posto.
func in_flight() -> bool:
	return shot.flies or not roads.is_empty()


## Quanto sta di lato il colpo k di count, in passi: il primo, quello vero, è il più al centro.
static func lane(k: int, count: int) -> float:
	var side: float = -1.0 if k % 2 == 0 else 1.0
	return side * (k / 2 + 0.5) if count % 2 == 0 else side * -((k + 1) / 2)


## La ricetta di un acino: tutto quello che ha il colpo, a metà misura, ma non si divide più.
func for_pip() -> FruitRecipe:
	var pip: FruitRecipe = FruitRecipe.new()
	pip.shot = shot
	pip.size = size * 0.5
	pip.long = long * 0.5
	pip.pace = pace
	pip.damage = damage
	pip.roads = roads
	pip.states = states
	pip.nail_share = nail_share
	return pip


## Di che elemento ha il colore il colpo numero k: quello dello stato che lascia (vuoto = il suo).
func tint(k: int) -> TypeData:
	return states[(fired + k) % states.size()][0] if not states.is_empty() else null
