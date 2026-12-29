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


## Chi può generare altri colpi. Una copia non rifà quello che l'ha fatta, né quello che ha fatto
## chi l'ha fatta: se no due frutti così si rilancerebbero a vicenda per sempre.
enum Maker { COUNT, PIPS, GHOST, MATE, SEED }


## Dove sta un colpo fra le copie.
class Copy:
	## Quanto di lato, in passi, e a che posto parte (un'onda in più invece parte dopo).
	var side: float = 0.0
	var order: float = 0.0
	## Di lato per il picciolo: anche un'onda.
	var aside: float = 0.0
	## Quanto è girato, in radianti, e quanto di questo è il ventaglio; leans = sta in un ventaglio, o
	## uno per lato.
	var turn: float = 0.0
	var fanned: float = 0.0
	var leans: bool = false
	## A chi è legato (-1 = a nessuno).
	var tied_to: int = -1


## Un frutto che moltiplica i colpi.
class Spread:
	var layout: FruitData.Layout = FruitData.Layout.SIDE
	var count: int = 1
	var most: int = 0
	var fan: float = 0.0


var shot: BaseShotData
var copies: int = 1
var size: float = 1.0
var pace: float = 1.0
var damage: float = 1.0
var interval: float = 1.0
var spreads: Array[Spread] = []
var tie_share: float = 0.0
## Ritmo: quanto cresce aspettando; quanto accorcia l'attesa a ogni attacco, e fin dove; quanto cresce
## a ogni nemico toccato, fin dove, e quanti ne attraversa in più.
var wait_growth: float = 0.0
var rush_step: float = 0.0
var rush_least: float = 1.0
var touch_growth: float = 0.0
var touch_most: float = 1.0
var pierces: int = 0
## Nel duello: quante volte di fila si ripete lo stesso colpo (i colpetti).
var flurry: int = 1
var ghosts: int = 0
var mates: int = 0
## Cosa questo colpo non può più rifare (Maker).
var spent: Dictionary[int, bool] = {}
## Quanto sono più lunghi i colpi sul posto, e più larghe le onde: la metà di quanto è più grosso.
var long: float = 1.0
## Le strade, nell'ordine in cui i frutti sono stati mangiati.
var roads: Array[ShotRoad.Step] = []
## Ne ha mangiata una due volte (il raggio non la rifà: si allarga).
var ripe_road: bool = false
var pips: int = 0
## Gli stati che lascia: [elemento, forza].
var states: Array[Array] = []
## Come ferma chi tocca: [FruitData.Hold, secondi, colore]; e quanta strada gli fa fare.
var holds: Array[Array] = []
var shove: float = 0.0
var shove_share: float = 0.0
## Trapassa tutto, e quanto arriva più lontano.
var drills: bool = false
var far: float = 1.0
## Quello che succede quando tocca: scoppi, fulmini, semi, morsi, danno che passa, ricariche.
var blast_radius: float = 0.0
var blast_share: float = 0.0
var bolts: int = 0
var bolt_share: float = 0.0
var bolt_tint: TypeData
var seeds: int = 0
var bite_share: float = 0.0
var mouths: int = 0
var leech_share: float = 0.0
var leech_most: float = 0.0
var spills: int = 0
var spill_share: float = 1.0
var recharge: float = 0.0
var recharge_most: float = 0.0
## Il muretto dove finisce.
var wall_width: float = 0.0
var wall_seconds: float = 0.0
## Quanti attacchi sono partiti: con più stati il colore cambia a ogni attacco e a ogni copia.
var fired: int = 0
var nail_share: float = 0.0
var beam: bool = false
var beam_share: float = 0.0
var beam_reach: float = 1.0
## Cade dal cielo sul gruppo più fitto; ha la forma dell'attacco di un compagno (own_too: e anche il
## suo); quanti frutti a caso ci si aggiungono a ogni attacco.
var sky: bool = false
var mimics: bool = false
var own_too: bool = false
var draws: int = 0
## Ha preso la forma di un altro: vola.
var thrown: bool = false
## Nel duello, il colore della forma presa (nell'orda lo dice l'elemento del colpo).
var form_tint: TypeData


static func make(eaten: Array[Eaten], p_shot: BaseShotData) -> FruitRecipe:
	var recipe: FruitRecipe = FruitRecipe.new()
	recipe.shot = p_shot
	for one: Eaten in eaten:
		var numbers: FruitNumbers = one.numbers()
		recipe._spread(one.fruit.layout, numbers)
		recipe.wait_growth += numbers.wait_growth
		recipe.rush_step = maxf(recipe.rush_step, numbers.rush_step)
		recipe.rush_least = minf(recipe.rush_least, numbers.rush_least)
		recipe.touch_growth = maxf(recipe.touch_growth, numbers.touch_growth)
		recipe.touch_most = maxf(recipe.touch_most, numbers.touch_most)
		recipe.pierces = maxi(recipe.pierces, numbers.pierces)
		recipe.size *= numbers.size
		recipe.pace *= numbers.pace
		recipe.damage *= numbers.damage
		recipe.interval *= numbers.interval
		recipe.pips = maxi(recipe.pips, numbers.pips)
		recipe.nail_share = maxf(recipe.nail_share, numbers.nail_share)
		if one.fruit.road != FruitData.Road.NONE:
			var step: ShotRoad.Step = ShotRoad.Step.new(one.fruit.road, numbers.rounds)
			step.turn = numbers.turn_speed
			step.reach = numbers.reach
			step.guards = numbers.guards
			recipe.roads.append(step)
			recipe.ripe_road = recipe.ripe_road or one.ripe
		if one.fruit.state != null:
			recipe._leave(one.fruit.state, numbers.state_power)
		if one.fruit.hold != FruitData.Hold.NONE:
			recipe.holds.append([one.fruit.hold, numbers.hold_seconds, one.fruit.tint])
		recipe._touch(one.fruit, numbers)
		if one.fruit.body == FruitData.Body.BEAM:
			recipe.beam = true
			recipe.beam_share = maxf(recipe.beam_share, numbers.beam_share)
			recipe.beam_reach = maxf(recipe.beam_reach, numbers.beam_reach)
		recipe.sky = recipe.sky or one.fruit.body == FruitData.Body.SKY
		recipe.mimics = recipe.mimics or one.fruit.body == FruitData.Body.MATE
		recipe.own_too = recipe.own_too or numbers.own_too
		recipe.draws = maxi(recipe.draws, numbers.draws)
	recipe.long = recipe._length()
	return recipe


# Cosa succede a chi tocca, e dove finisce.
func _touch(fruit: FruitData, numbers: FruitNumbers) -> void:
	shove += numbers.shove
	shove_share = maxf(shove_share, numbers.shove_share)
	if numbers.drills:
		drills = true
		far *= numbers.reach
	blast_radius = maxf(blast_radius, numbers.blast_radius)
	blast_share = maxf(blast_share, numbers.blast_share)
	if numbers.bolts > bolts:
		bolts = numbers.bolts
		bolt_share = numbers.bolt_share
		bolt_tint = fruit.tint
	seeds = maxi(seeds, numbers.seeds)
	bite_share = maxf(bite_share, numbers.bite_share)
	mouths = maxi(mouths, numbers.mouths)
	leech_share = maxf(leech_share, numbers.leech_share)
	leech_most = maxf(leech_most, numbers.leech_most)
	spills = maxi(spills, numbers.spills)
	spill_share = maxf(spill_share, numbers.spill_share)
	recharge = maxf(recharge, numbers.recharge)
	recharge_most = maxf(recharge_most, numbers.recharge_most)
	wall_width = maxf(wall_width, numbers.wall_width)
	wall_seconds = maxf(wall_seconds, numbers.wall_seconds)


# Quanto sono più lunghi i colpi sul posto: la metà di quanto sono più grossi, e di più se trapassano.
func _length() -> float:
	return (1.0 + size) * 0.5 * far


func _spread(layout: FruitData.Layout, numbers: FruitNumbers) -> void:
	tie_share = maxf(tie_share, numbers.tie_share)
	ghosts = maxi(ghosts, numbers.ghosts)
	mates = maxi(mates, numbers.mates)
	if numbers.copies <= 1 and numbers.copies_most <= 1:
		return
	copies *= numbers.copies
	var more: Spread = Spread.new()
	more.layout = layout
	more.count = numbers.copies
	more.most = numbers.copies_most
	more.fan = deg_to_rad(numbers.fan)
	spreads.append(more)


## Come stanno i colpi di questo attacco, il primo è quello vero: ogni frutto moltiplica quelli di
## prima. Chi è a caso si tira qui. order_most: il posto dell'ultima onda, al più.
func arrange(stem_lane: float = 0.9, order_most: float = 3.0) -> Array[Copy]:
	var all: Array[Copy] = [Copy.new()]
	# Quante onde diverse ci sono: chi si apre a ventaglio sta tutto nella stessa.
	var waves: int = 1
	for more: Spread in spreads:
		var count: int = randi_range(more.count, more.most) if more.most > 0 else more.count
		var before: Array[Copy] = all
		all = []
		for k: int in count:
			for base: Copy in before:
				var copy: Copy = Copy.new()
				copy.side = base.side
				copy.order = base.order
				copy.aside = base.aside
				copy.turn = base.turn
				copy.fanned = base.fanned
				copy.leans = base.leans
				copy.tied_to = base.tied_to + k * before.size() if base.tied_to >= 0 else -1
				match more.layout:
					FruitData.Layout.SIDE:
						copy.side += lane(k, count)
						copy.order += k * waves
					FruitData.Layout.FAN:
						var opened: float = lane(k, count) * more.fan / maxi(count - 1, 1)
						copy.turn += opened
						copy.fanned += opened
						copy.leans = true
					FruitData.Layout.AROUND:
						copy.turn += TAU * k / count
						copy.leans = true
					FruitData.Layout.TIED:
						copy.aside += stem_lane * (1.0 if k % 2 == 1 else -1.0)
						copy.tied_to = all.size() + (before.size() if k % 2 == 0 else -before.size())
				all.append(copy)
		if more.layout == FruitData.Layout.SIDE:
			waves *= count
	if waves - 1 > order_most:
		for copy: Copy in all:
			copy.order *= order_most / (waves - 1)
	return all


func _leave(element: TypeData, power: float) -> void:
	for state: Array in states:
		if state[0] == element:
			state[1] = maxf(state[1], power)
			return
	states.append([element, power])


## Mette sul colpo tutto quello che lascia addosso a chi tocca. by_time: quanto l'Affinità allunga gli
## stati che hanno solo una durata.
func dress(attack: AttackInfo, by_time: float) -> void:
	for state: Array in states:
		attack.lend_state(state[0], attack.affinity, state[1], by_time)
	for hold: Array in holds:
		attack.lend_hold(hold[0], hold[1])


## Quanto è cresciuto un colpo che ha toccato eaten nemici.
func grown(eaten: float) -> float:
	return minf(1.0 + touch_growth * eaten, touch_most)


## Quanto dura l'attesa dopo rush attacchi di fila, rispetto a sempre.
func rushed(rush: int) -> float:
	return maxf(pow(1.0 - rush_step, rush), rush_least)


## Com'è adesso, dopo aver aspettato una parte waited (0-1) della carica e aver toccato eaten nemici
## col colpo prima. size_most: quanto può ingrandirsi in tutto. Se non cambia niente è questa stessa.
func tuned(waited: float, eaten: float, size_most: float) -> FruitRecipe:
	var more: float = (1.0 + wait_growth * waited) * grown(eaten)
	if more == 1.0:
		return self
	var now: FruitRecipe = clone()
	now.size = minf(size * more, maxf(size_most, size))
	now.damage *= more
	now.long = now._length()
	return now


## Quanti colpi fa un attacco, al più.
func count() -> int:
	var product: int = 1
	for more: Spread in spreads:
		product *= maxi(more.count, more.most)
	return product


## La strada di questo tipo che ha mangiato, o null.
func road_of(kind: FruitData.Road) -> ShotRoad.Step:
	for step: ShotRoad.Step in roads:
		if step.kind == kind:
			return step
	return null


## Una copia tutta uguale.
func clone() -> FruitRecipe:
	var made: FruitRecipe = FruitRecipe.new()
	for property: Dictionary in get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			made.set(property.name, get(property.name))
	made.spent = spent.duplicate()
	return made


## Lo stesso colpo nella forma dell'attacco di un compagno.
func as_form(form: BaseShotData) -> FruitRecipe:
	var made: FruitRecipe = clone()
	made.shot = form
	made.thrown = true
	return made


## Se si stacca dal mostro e vola, invece di colpire sul posto.
func in_flight() -> bool:
	return shot.flies or sky or thrown or not roads.is_empty()


## Quanto sta di lato il colpo k di count, in passi: il primo, quello vero, è il più al centro.
static func lane(k: int, count: int) -> float:
	var side: float = -1.0 if k % 2 == 0 else 1.0
	return side * (k / 2 + 0.5) if count % 2 == 0 else side * -((k + 1) / 2)


## La ricetta di un colpo piccolo nato da questo (un acino): tutto quello che ha, a metà misura, uno
## solo, e senza quello che l'ha fatto (maker).
func for_pip(maker: Maker = Maker.PIPS) -> FruitRecipe:
	var pip: FruitRecipe = FruitRecipe.new()
	pip.spent = spent.duplicate()
	pip.spent[maker] = true
	pip.spent[Maker.COUNT] = true
	pip.pips = 0 if pip.spent.has(Maker.PIPS) else pips
	pip.shot = shot
	pip.size = size * 0.5
	pip.long = long * 0.5
	pip.pace = pace
	pip.damage = damage
	pip.roads = roads
	pip.states = states
	pip.holds = holds
	pip.shove = shove
	pip.shove_share = shove_share
	pip.drills = drills
	pip.far = far
	pip.blast_radius = blast_radius * 0.5
	pip.blast_share = blast_share
	pip.bolts = bolts
	pip.bolt_share = bolt_share
	pip.bolt_tint = bolt_tint
	pip.seeds = 0 if pip.spent.has(Maker.SEED) else seeds
	pip.bite_share = bite_share
	pip.mouths = mouths
	pip.leech_share = leech_share
	pip.leech_most = leech_most
	pip.spills = spills
	pip.spill_share = spill_share
	pip.wall_width = wall_width * 0.5
	pip.wall_seconds = wall_seconds
	pip.nail_share = nail_share
	pip.touch_growth = touch_growth
	pip.touch_most = touch_most
	pip.pierces = pierces
	return pip


## Di che elemento ha il colore il colpo numero k: a turno quelli di ciò che lascia (null = il suo).
func tint(k: int) -> TypeData:
	var count: int = states.size() + holds.size()
	if count == 0:
		return form_tint
	var n: int = (fired + k) % count
	return states[n][0] if n < states.size() else holds[n - states.size()][2]
