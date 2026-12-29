class_name CanyonChecksThings
## Controlli del passo K3a di docs/PIANO_CANYON.md, compito 7: trappole, esche, creature
## evocate, oggetti e fiori finiscono dove il domatore può andare, anche se il colpo o il
## nemico stava in mezzo all'acqua o dentro una roccia.
## Li lancia scripts/ui/canyon_game_test.gd, a partita cominciata: la partita sta ferma e i
## sistemi si fanno avanzare da qui.

## Quanti sono: li somma expected() di canyon_game_test.gd.
const CHECKS: int = 26
const PUFFBALL: TechniqueData = preload("res://data/moves/nature/puffball.tres")
const FAIRY_RING: TechniqueData = preload("res://data/moves/nature/fairy_ring.tres")
const HONEYPOT: TechniqueData = preload("res://data/moves/nature/honeypot.tres")
const BROODS: Array[TechniqueData] = [preload("res://data/moves/nature/sproutlings.tres"), preload("res://data/moves/corruption/shadow_brood.tres")]
const BLOOM: ReactionData = preload("res://data/reactions/fioritura.tres")
const STEP: float = 1.0 / 60.0
## Ogni quanto, lungo un ostacolo, si prende un posto non libero.
const PLACE_GAP: float = 4.0
## Chi lancia sta a tanto dal punto mirato.
const THROW: float = 5.0
## Una mossa di nessun mostro.
const NO_SLOT: int = 99
const TOUGH: float = 1.0e9
## Quanto è vicino alla trappola chi la calpesta.
const TREAD: float = 0.3
## La caccia: quanti secondi, in quanti posti, quante prede, a che distanza dal centro, e
## ogni quanto cambiano posto e nasce una creatura in più.
const HUNT_SECONDS: float = 10.0
const HUNT_PLACES: int = 8
const PREY: int = 4
const PREY_NEAR: float = 3.5
const PREY_FRAMES: int = 45
## Attorno a una roccia: a quanto dal suo orlo si parte, in quante direzioni, ogni quanto si cerca
## l'orlo, e per quanti secondi al massimo una creatura può stare ferma.
const WAYS: int = 16
const RUN_UP: float = 2.0
const RIM_STEP: float = 0.1
const STILL_SECONDS: float = 1.0
## Ferma: meno di questa parte di un passo.
const STILL_SHARE: float = 0.05
## Sull'altra riva: dove, lungo il torrente, a partire da un guado; e quanto lontano dai guadi
## perché nessuna creatura, nemmeno dal suo posto, ne abbia uno nella zona in cui cerca (di sbieco).
const FORD_ASIDE: Array[float] = [-8.0, -6.5, 6.5, 8.0]
const NO_FORD: float = 28.0
## Una caccia larga: tutte le prede di una prova ci stanno.
const WIDE: float = 40.0
## Quanto può scostarsi dal suo posto chi riposa (le altre la spingono).
const AT_REST: float = 0.35
## Le prede che non si raggiungono mentre si torna al proprio posto: quante, ogni quanto si prova un
## punto, e quanto oltre la zona in cui si cerca.
const LOST_PREY: int = 24
const LOST_GAP: float = 2.0
## Una folla rada: ogni preda in una casella sua, così ognuna va cercata a parte.
const CROWD_GAP: float = 1.6
const LOST_FROM: float = 3.0
## La vita di chi non fa in tempo a fare il giro (parte di quella che serve), e di chi fa in tempo
## (secondi in più).
const LIFE_SHORT: float = 0.85
const LIFE_MORE: float = 1.0
## Il domatore raccoglie da qui (quota del raggio con cui si raccoglie).
const PICK_FROM: float = 0.9
const LIMIT: int = 200


## L'orda vera, che in più conta le domande che scorrono tutti i nemici, e quante sono la prima di
## una scelta della preda (da vicino, senza una distanza minima, e larghe `first_reach`).
class Counter extends Horde:
	var real: Horde
	var first_reach: float = 0.0
	var asked: int = 0
	var choices: int = 0

	func nearest_enemy_position(point: Vector2, max_distance: float, min_distance: float = 0.0, avoid: TypeData = null, least_omens: bool = false,
			shot_from: Vector2 = Vector2.INF) -> Vector2:
		asked += 1
		choices += int(min_distance == 0.0 and max_distance == first_reach)
		return real.nearest_enemy_position(point, max_distance, min_distance, avoid, least_omens, shot_from)

	func hit_first_enemy(center: Vector2, radius: float, attack: AttackInfo) -> bool:
		return real.hit_first_enemy(center, radius, attack)


static func run(test: CanyonGameTest) -> void:
	RenderingServer.render_loop_enabled = false
	var modes: Dictionary[Node, Node.ProcessMode] = {}
	for node: Node in test.get_node(^"Main").get_children():
		modes[node] = node.process_mode
		node.process_mode = Node.PROCESS_MODE_DISABLED
	var shape: MapShape = test._terrain.shape
	var combat: CombatSystem = test.get_node(^"Main/CombatSystem")
	var summons: SummonSystem = test.get_node(^"Main/Summons")
	var pickups: Pickups = test.get_node(^"Main/Pickups")
	combat._traps.clear()
	combat._lures.clear()
	summons.clear()
	pickups.on_sim_speed_changed(1.0)
	while not pickups._nodes.is_empty():
		pickups._remove(0)
	while not pickups._flowers.is_empty():
		pickups._remove_flower(0)
	var places: PackedVector2Array = _blocked_places(shape)
	test._check("combattimento, evocazioni e oggetti hanno la mappa", combat.map_shape == shape
			and summons.map_shape == shape and pickups.map_shape == shape)
	_trap_check(test, combat, shape, places)
	_scattered_check(test, combat, shape, places)
	_born_traps_check(test, combat, shape, places)
	_lure_check(test, combat, shape, places)
	_hunt_checks(test, combat, summons, shape, places)
	_around_check(test, summons, shape)
	_ford_check(test, summons, shape)
	_wet_prey_check(test, summons, shape)
	_no_way_check(test, summons, shape)
	_rest_check(test, summons, shape)
	_moved_prey_check(test, summons, shape)
	_way_back_check(test, summons, shape)
	_long_way_checks(test, summons, shape)
	_questions_check(test, summons, shape)
	_searches_checks(test, summons, shape)
	_item_check(test, pickups, shape, places)
	_flower_check(test, pickups, shape, places)
	_no_map_check(test, combat, summons, pickups, places)
	test._horde._count = 0
	for node: Node in modes:
		node.process_mode = modes[node]
	RenderingServer.render_loop_enabled = true
	await test._frames(2)


# Dentro ogni ostacolo, e dentro il bordo: acqua (guadi a parte) e rocce.
static func _blocked_places(shape: MapShape) -> PackedVector2Array:
	var places := PackedVector2Array()
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind == MapObstacle.Kind.BORDER:
			continue
		var since: float = INF
		for i: int in obstacle.points.size() - 1:
			var middle: Vector2 = (obstacle.points[i] + obstacle.points[i + 1]) * 0.5
			since += obstacle.points[i].distance_to(obstacle.points[i + 1])
			if since >= PLACE_GAP and not shape.is_free(middle, false) and shape.nearest_inside(middle) == middle:
				places.append(middle)
				since = 0.0
	return places


static func _launch(combat: CombatSystem, move: TechniqueData, at: Vector2) -> void:
	combat.on_technique_launched(NO_SLOT, move, at + Vector2.DOWN * THROW, at, at)


# Nemici che non cadono, in quei punti.
static func _enemies_at(horde: Horde, points: PackedVector2Array) -> void:
	horde._count = 0
	horde.spawn(points.size())
	horde._grid.clear()
	for i: int in horde._count:
		horde._pos[i] = points[i]
		horde._hp[i] = TOUGH
		horde._cell[i] = horde._grid.cell_of(points[i])
		horde._grid.next[i] = horde._grid.head[horde._cell[i]]
		horde._grid.head[horde._cell[i]] = i


static func _not_free(shape: MapShape, points: PackedVector2Array) -> int:
	var count: int = 0
	for p: Vector2 in points:
		count += int(not shape.is_free(p, false))
	return count


static func _trap_points(combat: CombatSystem) -> PackedVector2Array:
	var points := PackedVector2Array()
	for trap: Array in combat._traps:
		points.append(trap[0])
	return points


static func _trap_check(test: CanyonGameTest, combat: CombatSystem, shape: MapShape, places: PackedVector2Array) -> void:
	var move: TechniqueData = PUFFBALL.duplicate()
	move.trap_count = 1
	var placed: Array[Vector2] = []
	var removed: Array[Vector2] = []
	var on_placed: Callable = func(at: Vector2, _radius: float, _seconds: float, _color: Color) -> void: placed.append(at)
	var on_removed: Callable = func(at: Vector2) -> void: removed.append(at)
	combat.trap_placed.connect(on_placed)
	combat.trap_removed.connect(on_removed)
	var free: int = 0
	var sprung: int = 0
	for p: Vector2 in places:
		placed.clear()
		removed.clear()
		_launch(combat, move, p)
		if placed.size() != 1:
			continue
		free += int(shape.is_free(placed[0], false) and placed[0] == shape.nearest_free(p, false))
		_enemies_at(test._horde, [placed[0]])
		combat._update_traps(STEP)
		sprung += int(removed == placed and combat._traps.is_empty())
	combat.trap_placed.disconnect(on_placed)
	combat.trap_removed.disconnect(on_removed)
	combat._traps.clear()
	test._check("una trappola mirata dentro un ostacolo si posa sul punto libero più vicino", not places.is_empty() and free == places.size(),
			"%d su %d" % [free, places.size()])
	test._check("e lì scatta e si toglie", not places.is_empty() and sprung == places.size(), "%d su %d" % [sprung, places.size()])


static func _scattered_check(test: CanyonGameTest, combat: CombatSystem, shape: MapShape, places: PackedVector2Array) -> void:
	var move: TechniqueData = PUFFBALL.duplicate()
	move.max_active = 0
	move.split_strikes = 3
	var raw: int = 0
	var wrong: int = 0
	var laid: int = 0
	var wanted: int = 0
	for p: Vector2 in places:
		var spots: PackedVector2Array = CombatSystem.trap_spots(move, p + Vector2.DOWN * THROW, p)
		raw += _not_free(shape, spots)
		wanted += spots.size()
		_launch(combat, move, p)
		laid += combat._traps.size()
		wrong += _not_free(shape, _trap_points(combat))
		combat._traps.clear()
	test._check("le trappole sparse attorno sono tutte libere", raw > 0 and laid == wanted and wrong == 0,
			"%d posate, %d dentro un ostacolo; senza la regola %d" % [laid, wrong, raw])


# Quelle che nascono da una trappola scoppiata (verso l'ostacolo) e da un'area che finisce.
static func _born_traps_check(test: CanyonGameTest, combat: CombatSystem, shape: MapShape, places: PackedVector2Array) -> void:
	var puff: TechniqueData = PUFFBALL.duplicate()
	puff.trap_count = 1
	puff.trap_respawn = true
	var ring: TechniqueData = FAIRY_RING.duplicate()
	ring.duration = STEP
	for change: MoveAlterationChange in FAIRY_RING.alterations[0].changes:
		ring.set(change.property, change.amount)
	var raw: int = 0
	var wrong: int = 0
	var born: int = 0
	for p: Vector2 in places:
		_launch(combat, puff, p)
		var trap: Vector2 = combat._traps[-1][0]
		var land: Vector2 = p.direction_to(shape.nearest_free(p, false))
		_enemies_at(test._horde, [trap + land * TREAD])
		combat._update_traps(STEP)
		raw += int(not shape.is_free(trap - land * puff.burst_radius, false))
		born += combat._traps.size()
		wrong += _not_free(shape, _trap_points(combat))
		combat._traps.clear()
		test._horde._count = 0
		_launch(combat, ring, p)
		for i: int in LIMIT:
			if combat._traps.size() >= ring.finale_traps:
				break
			combat._update_living(STEP)
		born += combat._traps.size()
		wrong += _not_free(shape, _trap_points(combat))
		combat._traps.clear()
	test._check("le trappole nate da una trappola o da un'area sono libere", raw > 0 and wrong == 0
			and born == places.size() * (1 + ring.finale_traps), "%d nate, %d dentro un ostacolo; senza la regola almeno %d" % [born, wrong, raw])


static func _lure_check(test: CanyonGameTest, combat: CombatSystem, shape: MapShape, places: PackedVector2Array) -> void:
	var double: TechniqueData = HONEYPOT.duplicate()
	double.split_strikes = 2
	var told: Array[PackedVector2Array] = []
	var note: Callable = func(centers: PackedVector2Array, _radii: PackedFloat32Array) -> void: told.append(centers)
	combat.trap_lures_changed.connect(note)
	var lures: int = 0
	var wrong: int = 0
	for p: Vector2 in places:
		for move: TechniqueData in [HONEYPOT, double]:
			told.clear()
			_launch(combat, move, p)
			if not told.is_empty():
				lures += told[-1].size()
				wrong += _not_free(shape, told[-1])
			combat._lures.clear()
			combat._update_trap_lures()
	combat.trap_lures_changed.disconnect(note)
	test._check("le esche attirano verso un punto libero", lures == places.size() * 3 and wrong == 0,
			"%d esche, %d dentro un ostacolo" % [lures, wrong])


# Creature evocate dentro gli ostacoli, con le prede sparse attorno e in mezzo, che
# cambiano posto; ogni tanto ne nasce una dove è caduto un nemico, dentro l'ostacolo.
static func _hunt_checks(test: CanyonGameTest, combat: CombatSystem, summons: SummonSystem, shape: MapShape, places: PackedVector2Array) -> void:
	var births: Array[Vector2] = []
	var bites: Array[int] = [0]
	var on_born: Callable = func(at: Vector2, _radius: float, _color: Color) -> void: births.append(at)
	var on_bite: Callable = func(_form: TechniqueData.Shape, _a: Vector2, _b: Vector2, _size: float, _color: Color, _vfx: TechniqueData.Vfx, _sheet: VfxSheet) -> void: bites[0] += 1
	summons.summon_born.connect(on_born)
	summons.hit_area_shown.connect(on_bite)
	var called: int = 0
	var wrong: int = 0
	var crossed: int = 0
	var frames: int = 0
	var walked: float = 0.0
	for brood: TechniqueData in BROODS:
		var move: TechniqueData = brood.duplicate()
		move.duration = HUNT_SECONDS + 1.0
		for n: int in HUNT_PLACES:
			var center: Vector2 = places[n * places.size() / HUNT_PLACES]
			births.clear()
			_launch(combat, move, center)
			test._tamer.on_heal_requested(1.0)
			called += int(births.size() == move.summon_count)
			for frame: int in roundi(HUNT_SECONDS / STEP):
				if frame % PREY_FRAMES == 0:
					var prey := PackedVector2Array()
					for k: int in PREY:
						prey.append(center + Vector2.from_angle(TAU * k / PREY + frame) * PREY_NEAR * (k + 1) / PREY)
					_enemies_at(test._horde, prey)
					summons.on_enemies_defeated_by([-1], [move], [null], [0], [0], [center])
				var before: PackedVector2Array = summons._pos.duplicate()
				summons.step(STEP)
				frames += summons._pos.size()
				wrong += _not_free(shape, summons._pos)
				for i: int in mini(before.size(), summons._pos.size()):
					walked += before[i].distance_to(summons._pos[i])
					crossed += int(_crosses_water(shape, before[i], summons._pos[i]))
			wrong += _not_free(shape, births)
			summons.clear()
	summons.summon_born.disconnect(on_born)
	summons.hit_area_shown.disconnect(on_bite)
	test._horde._count = 0
	test._check("le creature evocate nascono e restano su punti liberi", called == BROODS.size() * HUNT_PLACES and frames > 0
			and wrong == 0 and walked > 0.0 and bites[0] > 0,
			"%d evocazioni, %d pose guardate, %d dentro un ostacolo; %.0f unità di strada, %d morsi" % [called, frames, wrong, walked, bites[0]])
	test._check("e non passano l'acqua fuori dai guadi", frames > 0 and crossed == 0, "%d volte" % crossed)


static func _crosses_water(shape: MapShape, from: Vector2, to: Vector2) -> bool:
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.WATER:
			continue
		for i: int in obstacle.points.size() - 1:
			var hit: Variant = Geometry2D.segment_intersects_segment(from, to, obstacle.points[i], obstacle.points[i + 1])
			if hit == null:
				continue
			var at_ford: bool = false
			for ford: Vector2 in shape.fords:
				at_ford = at_ford or ford.distance_to(hit) <= shape.ford_width * 0.5
			if not at_ford:
				return true
	return false


# Una sola evocazione di `count` creature, tutte in `from`, che caccia larga attorno a lui.
static func _call(summons: SummonSystem, from: Vector2, count: int = 1, radius: float = WIDE) -> TechniqueData:
	var move: TechniqueData = BROODS[0].duplicate()
	move.summon_count = count
	move.duration = HUNT_SECONDS + 1.0
	summons.clear()
	summons.on_summon_requested(move, AttackInfo.new(), AttackInfo.SOURCE_NONE, from, from, radius)
	return move


# Una creatura sola in `from` e una preda in `prey`: per quanti secondi di fila è stata ferma al
# massimo prima di arrivarci, INF se non ci è arrivata.
static func _chase(test: CanyonGameTest, summons: SummonSystem, from: Vector2, prey: Vector2) -> float:
	var move: TechniqueData = _call(summons, from)
	_enemies_at(test._horde, [prey])
	var still: float = 0.0
	var most: float = 0.0
	for frame: int in roundi(HUNT_SECONDS / STEP):
		var before: Vector2 = summons._pos[0]
		summons.step(STEP)
		if summons._pos[0].distance_to(prey) <= move.hit_radius:
			return most
		still = still + STEP if before.distance_to(summons._pos[0]) < move.summon_speed * STEP * STILL_SHARE else 0.0
		most = maxf(most, still)
	return INF


# Il primo punto oltre l'orlo di una roccia andando da `inside` verso `way`, più RUN_UP; INF se lì
# non ci si può stare.
static func _past(shape: MapShape, inside: Vector2, way: Vector2) -> Vector2:
	var p: Vector2 = inside
	while not shape.is_free(p, false) and p.distance_to(inside) < WIDE:
		p += way * RIM_STEP
	p += way * RUN_UP
	return p if shape.is_free(p, false) else Vector2.INF


# Da dove a dove si va attorno alle rocce: una di qua e una di là, in tutte le direzioni, dal mezzo
# di ogni pezzo; solo dove la linea dritta è chiusa, e dentro la zona in cui si cerca la strada.
static func _around_pairs(summons: SummonSystem, shape: MapShape) -> Array[PackedVector2Array]:
	var pairs: Array[PackedVector2Array] = []
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.ROCK:
			continue
		for i: int in obstacle.points.size() - 1:
			for way: int in WAYS:
				var out := Vector2.from_angle(TAU * way / WAYS)
				var middle: Vector2 = (obstacle.points[i] + obstacle.points[i + 1]) * 0.5
				var from: Vector2 = _past(shape, middle, out)
				var prey: Vector2 = _past(shape, middle, -out)
				if from.is_finite() and prey.is_finite() and shape.reached(from, prey, false) != prey \
						and from.distance_to(prey) < summons.config.path_window * shape.route_cell():
					pairs.append(PackedVector2Array([from, prey]))
	return pairs


# Una preda dall'altra parte di una roccia, in tutte le direzioni: la creatura ci gira attorno,
# anche dietro il lato lungo di un masso o dentro la curva della parete.
static func _around_check(test: CanyonGameTest, summons: SummonSystem, shape: MapShape) -> void:
	var pairs: Array[PackedVector2Array] = _around_pairs(summons, shape)
	var arrived: int = 0
	var pinned: int = 0
	var most: float = 0.0
	for pair: PackedVector2Array in pairs:
		var still: float = _chase(test, summons, pair[0], pair[1])
		arrived += int(is_finite(still))
		pinned += int(still > STILL_SECONDS)
		most = maxf(most, still if is_finite(still) else 0.0)
	summons.clear()
	test._horde._count = 0
	test._check("le creature girano attorno a ogni roccia, senza restarci schiacciate", not pairs.is_empty() and arrived == pairs.size()
			and pinned == 0, "%d arrivate su %d, %d ferme o mai arrivate; chi è arrivata è stata ferma al più %.2f secondi" % [arrived, pairs.size(), pinned, most])


# Il verso della corrente nel punto del torrente più vicino a `p`.
static func _stream_way(shape: MapShape, p: Vector2) -> Vector2:
	var way := Vector2.ZERO
	var least: float = INF
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.WATER:
			continue
		for i: int in obstacle.points.size() - 1:
			var away: float = p.distance_to(Geometry2D.get_closest_point_to_segment(p, obstacle.points[i], obstacle.points[i + 1]))
			if away < least:
				least = away
				way = obstacle.points[i].direction_to(obstacle.points[i + 1])
	return way


# Un punto per riva, uno di fronte all'altro, oltre l'acqua attorno a `p`; vuoto se lì non si può.
static func _banks(shape: MapShape, p: Vector2) -> PackedVector2Array:
	var out: Vector2 = _stream_way(shape, p).orthogonal()
	var a: Vector2 = _past(shape, p, out)
	var b: Vector2 = _past(shape, p, -out)
	return PackedVector2Array([a, b]) if a.is_finite() and b.is_finite() and shape.reached(a, b, false) != b else PackedVector2Array()


# In mezzo al torrente, lontano dai guadi.
static func _far_waters(shape: MapShape) -> PackedVector2Array:
	var points := PackedVector2Array()
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.WATER:
			continue
		for i: int in obstacle.points.size() - 1:
			var p: Vector2 = (obstacle.points[i] + obstacle.points[i + 1]) * 0.5
			var near: float = INF
			for ford: Vector2 in shape.fords:
				near = minf(near, p.distance_to(ford))
			if near > NO_FORD and not _banks(shape, p).is_empty():
				points.append(p)
	return points


static func _ford_check(test: CanyonGameTest, summons: SummonSystem, shape: MapShape) -> void:
	var tries: int = 0
	var bitten: int = 0
	var crossed: int = 0
	for ford: Vector2 in shape.fords:
		for aside: float in FORD_ASIDE:
			var banks: PackedVector2Array = _banks(shape, ford + _stream_way(shape, ford) * aside)
			for k: int in banks.size():
				tries += 1
				_call(summons, banks[k])
				_enemies_at(test._horde, [banks[1 - k]])
				for frame: int in roundi(HUNT_SECONDS / STEP):
					var before: Vector2 = summons._pos[0]
					summons.step(STEP)
					crossed += int(_crosses_water(shape, before, summons._pos[0]))
					if summons._groups[0].first_bite_done:
						bitten += 1
						break
	summons.clear()
	test._horde._count = 0
	test._check("la preda sull'altra riva, accanto a un guado, la raggiungono di lì", tries > 0 and bitten == tries and crossed == 0,
			"%d morse su %d, %d passate fuori dal guado" % [bitten, tries, crossed])
	# Il domatore è passato di là: chi lo segue fa lo stesso giro.
	tries = 0
	var followed: int = 0
	for ford: Vector2 in shape.fords:
		for aside: float in FORD_ASIDE:
			var banks: PackedVector2Array = _banks(shape, ford + _stream_way(shape, ford) * aside)
			for k: int in banks.size():
				tries += 1
				_call(summons, banks[k])
				summons._groups[0].home = banks[1 - k]
				for frame: int in roundi(HUNT_SECONDS / STEP):
					summons.step(STEP)
				followed += int(_worst_rest(summons, shape) <= MapShape.ON_LINE)
	summons.clear()
	test._check("chi segue il domatore passa dal guado anche senza prede", tries > 0 and followed == tries, "%d su %d" % [followed, tries])


# La preda più vicina fluttua sopra l'acqua, una più lontana sta a terra.
static func _wet_prey_check(test: CanyonGameTest, summons: SummonSystem, shape: MapShape) -> void:
	var tries: int = 0
	var good: int = 0
	for water: Vector2 in _far_waters(shape):
		for bank: Vector2 in _banks(shape, water):
			var land: Vector2 = shape.reached(bank, bank + water.direction_to(bank) * bank.distance_to(water) * 1.5, false)
			if bank.distance_to(land) <= bank.distance_to(water):
				continue
			tries += 1
			_call(summons, bank)
			_enemies_at(test._horde, [water, land])
			var bit := Vector2.INF
			for frame: int in roundi(HUNT_SECONDS / STEP):
				summons.step(STEP)
				if summons._groups[0].first_bite_done:
					bit = summons._pos[0]
					break
			good += int(bit.distance_to(land) <= BROODS[0].hit_radius)
	summons.clear()
	test._horde._count = 0
	test._check("se la più vicina fluttua sull'acqua mordono quella a terra", tries > 0 and good == tries, "%d su %d" % [good, tries])


# Una preda sola, di là dall'acqua e senza guadi vicini: si torna al proprio posto.
static func _no_way_check(test: CanyonGameTest, summons: SummonSystem, shape: MapShape) -> void:
	var tries: int = 0
	var away: int = 0
	for water: Vector2 in _far_waters(shape):
		var banks: PackedVector2Array = _banks(shape, water)
		for k: int in banks.size():
			tries += 1
			_call(summons, banks[k], BROODS[0].summon_count, BROODS[0].radius * 3.0)
			_enemies_at(test._horde, [banks[1 - k]])
			for frame: int in roundi(HUNT_SECONDS / STEP):
				summons.step(STEP)
				if frame * STEP > STILL_SECONDS and _worst_rest(summons, shape) > AT_REST:
					away += 1
					break
	summons.clear()
	test._horde._count = 0
	test._check("la preda che non si raggiunge la lasciano, e stanno al loro posto", tries > 0 and away == 0,
			"%d volte su %d ne manca una" % [away, tries])


# Quanto è lontana dal suo posto (il punto libero più vicino) la creatura che lo è di più.
static func _worst_rest(summons: SummonSystem, shape: MapShape) -> float:
	var worst: float = 0.0
	for i: int in summons._pos.size():
		worst = maxf(worst, summons._pos[i].distance_to(shape.nearest_free(summons._group[i].home + summons._spot[i], false)))
	return worst


# Un posto di riposo che cade nell'acqua o nella roccia: si parte dal centro della caccia e ci si
# va, anche se il punto libero più vicino è dall'altra parte.
static func _rest_check(test: CanyonGameTest, summons: SummonSystem, shape: MapShape) -> void:
	var tries: int = 0
	var there: int = 0
	var behind: int = 0
	test._horde._count = 0
	var pairs: Array[PackedVector2Array] = _around_pairs(summons, shape)
	for water: Vector2 in _far_waters(shape):
		pairs.append(PackedVector2Array([_banks(shape, water)[0], water]))
	for pair: PackedVector2Array in pairs:
		_call(summons, pair[0])
		var spot: Vector2 = pair[0].lerp(pair[1], 0.45)
		if shape.is_free(spot, false):
			continue
		tries += 1
		summons._spot[0] = spot - pair[0]
		var rest: Vector2 = shape.nearest_free(spot, false)
		behind += int(shape.reached(pair[0], rest, false) != rest)
		for frame: int in roundi(HUNT_SECONDS / STEP):
			summons.step(STEP)
		there += int(summons._pos[0].distance_to(rest) <= MapShape.ON_LINE)
	summons.clear()
	test._check("un posto di riposo dentro un ostacolo diventa il punto libero più vicino", tries > 0 and behind > 0 and there == tries,
			"%d su %d, %d dietro l'ostacolo" % [there, tries, behind])


# A metà del giro la preda passa dall'altra parte: la strada si rifà.
static func _moved_prey_check(test: CanyonGameTest, summons: SummonSystem, shape: MapShape) -> void:
	var tries: int = 0
	var arrived: int = 0
	var again: int = 0
	for pair: PackedVector2Array in _around_pairs(summons, shape):
		var move: TechniqueData = _call(summons, pair[0])
		_enemies_at(test._horde, [pair[1]])
		# Finché è a metà strada: da lì chi stava dove è partita non si vede più.
		var frame: int = 0
		while frame < roundi(HUNT_SECONDS / STEP) and shape.reached(summons._pos[0], pair[0], false) == pair[0]:
			summons.step(STEP)
			frame += 1
		var searched: int = summons._searches
		_enemies_at(test._horde, [pair[0]])
		tries += 1
		while frame < roundi(HUNT_SECONDS / STEP):
			summons.step(STEP)
			frame += 1
			if summons._pos[0].distance_to(pair[0]) <= move.hit_radius:
				arrived += 1
				break
		again += int(summons._searches > searched)
	summons.clear()
	test._horde._count = 0
	test._check("se la preda passa dall'altra parte la strada si rifà", tries > 0 and arrived == tries and again > 0,
			"%d arrivate su %d, %d strade rifatte" % [arrived, tries, again])


# Il posto di riposo è dietro una roccia, e attorno ci sono tante prede che non si raggiungono (fuori
# dalla zona in cui si cerca, e nemmeno in vista): si torna lo stesso, senza fermarsi sulla pietra.
# Girando può comparirne una in vista: allora va bene anche morderla.
static func _way_back_check(test: CanyonGameTest, summons: SummonSystem, shape: MapShape) -> void:
	var tries: int = 0
	var back: int = 0
	var bitten: int = 0
	var far: float = summons.config.path_window * shape.route_cell() + LOST_FROM
	for pair: PackedVector2Array in _around_pairs(summons, shape):
		var wall: Vector2 = shape.reached(pair[0], pair[1], false)
		var crowd := PackedVector2Array()
		var side: int = floori(WIDE / LOST_GAP)
		for y: int in range(-side, side + 1):
			for x: int in range(-side, side + 1):
				var p: Vector2 = pair[0] + Vector2(x, y) * LOST_GAP
				var away: float = p.distance_to(pair[0])
				if crowd.size() < LOST_PREY and away > far and p.distance_to(pair[1]) < WIDE and shape.is_free(p, false) \
						and shape.reached(pair[0], p, false) != p and shape.reached(wall, p, false) != p:
					crowd.append(p)
		if crowd.size() < LOST_PREY:
			continue
		tries += 1
		_call(summons, pair[0])
		summons._groups[0].home = pair[1]
		_enemies_at(test._horde, crowd)
		var still: float = 0.0
		for frame: int in roundi(HUNT_SECONDS / STEP):
			var before: Vector2 = summons._pos[0]
			summons.step(STEP)
			if summons._groups[0].first_bite_done:
				bitten += 1
				break
			# Da dove vede il suo posto il giro è fatto.
			if shape.reached(summons._pos[0], pair[1], false) == pair[1]:
				back += 1
				break
			still = still + STEP if before.distance_to(summons._pos[0]) < BROODS[0].summon_speed * STEP * STILL_SHARE else 0.0
			if still > STILL_SECONDS:
				break
	summons.clear()
	test._horde._count = 0
	test._check("con tante prede che non si raggiungono tornano al loro posto dietro una roccia", tries > 0 and back > 0 and back + bitten == tries,
			"%d tornate e %d a mordere una preda comparsa, su %d" % [back, bitten, tries])


# Una preda che si raggiunge solo con un giro: chi non vive abbastanza per farlo la lascia e resta
# al suo posto, chi vive abbastanza la morde; e così chi viveva poco e poi vive di più.
static func _long_way_checks(test: CanyonGameTest, summons: SummonSystem, shape: MapShape) -> void:
	var config: SummonsConfig = summons.config
	var tries: int = 0
	var left: int = 0
	var hunted: int = 0
	var renewed: int = 0
	for pair: PackedVector2Array in _around_pairs(summons, shape):
		var long: float = 0.0
		var at: Vector2 = pair[0]
		for point: Vector2 in ShortPath.find(shape, pair[0], pair[1], config.path_window, config.path_cells_most):
			long += at.distance_to(point)
			at = point
		var needed: float = long / BROODS[0].summon_speed
		tries += 1
		for life: int in 3:
			_call(summons, pair[0])
			var group: SummonSystem.SummonGroup = summons._groups[0]
			group.seconds_left = needed + LIFE_MORE if life == 1 else needed * LIFE_SHORT
			_enemies_at(test._horde, [pair[1]])
			var strayed: float = 0.0
			var grows_at: int = roundi(needed * LIFE_SHORT * 0.5 / STEP)
			for frame: int in roundi((HUNT_SECONDS * 2.0) / STEP):
				if life == 2 and frame == grows_at:
					# Un nemico finito, o il Rigoglio: può aspettare quanto dura il ricordo.
					group.seconds_left = needed + LIFE_MORE + config.path_keep_seconds
				summons.step(STEP)
				if summons._pos.is_empty() or group.first_bite_done:
					break
				strayed = maxf(strayed, summons._pos[0].distance_to(pair[0]))
			left += int(life == 0 and strayed <= AT_REST and not group.first_bite_done)
			hunted += int(life == 1 and group.first_bite_done)
			renewed += int(life == 2 and group.first_bite_done)
	summons.clear()
	test._horde._count = 0
	test._check("la preda per cui non basta la vita la lasciano, e restano al loro posto", tries > 0 and left == tries, "%d su %d" % [left, tries])
	test._check("quella per cui basta la mordono", tries > 0 and hunted == tries, "%d su %d" % [hunted, tries])
	test._check("e la mordono anche se la vita cresce dopo", tries > 0 and renewed == tries, "%d su %d" % [renewed, tries])


# Tante creature e tante prede di là dall'acqua, e una ricerca per fotogramma: chi aspetta il suo
# turno non chiede di nuovo a tutta l'orda. Una creatura sceglie quando è ora, e quando tocca a lei
# cercare: mai più di così.
static func _questions_check(test: CanyonGameTest, summons: SummonSystem, shape: MapShape) -> void:
	var counter := Counter.new()
	counter.real = test._horde
	summons.horde = counter
	var allowed: int = 0
	var most: int = 0
	var frames: int = 0
	var searched: int = summons._searches
	var count: int = BROODS[0].summon_max + BROODS[1].summon_count
	for water: Vector2 in _far_waters(shape):
		var banks: PackedVector2Array = _banks(shape, water)
		_call(summons, banks[0], count, BROODS[0].radius * 3.0)
		counter.first_reach = (BROODS[0].radius * 3.0 + summons.config.home_slack) * 2.0
		var crowd := PackedVector2Array()
		for k: int in LIMIT * PREY:
			var p: Vector2 = banks[1] + Vector2.from_angle(k * 2.4) * sqrt(k) * CROWD_GAP
			# Solo di là: chi è sulla riva delle creature lo morderebbero e basta.
			if crowd.size() < count * PREY and shape.is_free(p, false) and shape.reached(banks[1], p, false) == p \
					and shape.reached(banks[0], p, false) != p:
				crowd.append(p)
		_enemies_at(test._horde, crowd)
		allowed += count * (ceili(HUNT_SECONDS / summons.config.retarget_seconds) + 1)
		for frame: int in roundi(HUNT_SECONDS / STEP):
			var before: int = counter.asked
			summons.step(STEP)
			most = maxi(most, counter.asked - before)
			frames += 1
	summons.clear()
	summons.horde = test._horde
	test._horde._count = 0
	allowed += summons._searches - searched
	test._check("chi aspetta di cercare la strada non interroga l'orda a ogni fotogramma", counter.choices > 0 and counter.choices <= allowed,
			"%d scelte, al più %d; %.1f domande per fotogramma, al più %d" % [counter.choices, allowed, float(counter.asked) / frames, most])
	counter.free()


# Tante creature e tante prede di là dall'acqua: quante ricerche in un fotogramma, coi numeri veri e
# senza il limite per fotogramma (lì conta quello di ogni scelta: path_tries prede, più la ricerca a
# parte per tornare al suo posto). E in campo aperto, dove si va
# dritti, nessuna.
static func _searches_checks(test: CanyonGameTest, summons: SummonSystem, shape: MapShape) -> void:
	var config: SummonsConfig = summons.config
	var most: PackedInt32Array = []
	var over: PackedInt32Array = []
	var total: PackedInt32Array = []
	var longest: int = 0
	for free_for_all: bool in [false, true]:
		if free_for_all:
			summons.config = config.duplicate()
			summons.config.path_searches_per_step = LIMIT
		most.append(0)
		over.append(0)
		total.append(0)
		for water: Vector2 in _far_waters(shape):
			var banks: PackedVector2Array = _banks(shape, water)
			_call(summons, banks[0], BROODS[0].summon_max, BROODS[0].radius * 3.0)
			var crowd := PackedVector2Array()
			for k: int in BROODS[0].summon_max * PREY:
				crowd.append(shape.nearest_free(banks[1] + Vector2.from_angle(k * 2.4) * sqrt(k), false))
			_enemies_at(test._horde, crowd)
			for frame: int in roundi(HUNT_SECONDS / STEP):
				var before: int = summons._searches
				var choosing: int = 0
				for left: float in summons._retarget:
					choosing += int(left <= STEP)
				var began: int = Time.get_ticks_usec()
				summons.step(STEP)
				if not free_for_all:
					longest = maxi(longest, Time.get_ticks_usec() - began)
				var done: int = summons._searches - before
				total[-1] += done
				most[-1] = maxi(most[-1], done)
				over[-1] += int(done > (choosing * (config.path_tries + 1) if free_for_all else config.path_searches_per_step))
	summons.config = config
	test._check("una ricerca della strada per fotogramma al più, fra tutte", total[0] > 0 and over[0] == 0,
			"%d in tutto, al più %d in un fotogramma; il giro più lungo %.2f ms" % [total[0], most[0], longest / 1000.0])
	test._check("e per ogni scelta non più di path_tries prede, più il suo posto", total[1] > 0 and most[1] > 1 and over[1] == 0,
			"senza il limite di prima %d in tutto, al più %d in un fotogramma" % [total[1], most[1]])
	var open: int = summons._searches
	_call(summons, shape.start, BROODS[0].summon_max)
	var bites: Array[int] = [0]
	var on_bite: Callable = func(_form: TechniqueData.Shape, _a: Vector2, _b: Vector2, _size: float, _color: Color, _vfx: TechniqueData.Vfx, _sheet: VfxSheet) -> void: bites[0] += 1
	summons.hit_area_shown.connect(on_bite)
	for frame: int in roundi(HUNT_SECONDS / STEP):
		if frame % PREY_FRAMES == 0:
			_enemies_at(test._horde, [shape.start + Vector2.from_angle(frame) * PREY_NEAR])
		summons.step(STEP)
	summons.hit_area_shown.disconnect(on_bite)
	summons.clear()
	test._horde._count = 0
	test._check("e nessuna per chi ha la linea libera", bites[0] > 0 and summons._searches == open,
			"%d ricerche, %d morsi" % [summons._searches - open, bites[0]])


# Un punto libero da cui il domatore arriva a prendere ciò che sta in `at`.
static func _stand_near(shape: MapShape, at: Vector2, reach: float) -> Vector2:
	for way: int in WAYS:
		var p: Vector2 = at + Vector2.from_angle(TAU * way / WAYS) * reach
		if shape.is_free(p, false):
			return p
	return Vector2.INF


static func _tamer_at(pickups: Pickups, at: Vector2) -> void:
	pickups.on_tamer_position_changed(Vector3(at.x, 0.0, at.y))


static func _item_check(test: CanyonGameTest, pickups: Pickups, shape: MapShape, places: PackedVector2Array) -> void:
	var told: Array[PackedVector2Array] = []
	var taken: Array[int] = [0]
	var on_items: Callable = func(positions: PackedVector2Array, _owners: PackedInt32Array) -> void: told.append(positions.duplicate())
	var on_taken: Callable = func(_monster: int) -> void: taken[0] += 1
	pickups.items_changed.connect(on_items)
	pickups.item_collected.connect(on_taken)
	var free: int = 0
	for p: Vector2 in places:
		told.clear()
		_tamer_at(pickups, Vector2.ONE * TOUGH)
		pickups.on_item_drop_requested(p, -1, Color.WHITE)
		if told.is_empty() or told[-1].size() != 1:
			continue
		var at: Vector2 = told[-1][0]
		free += int(shape.is_free(at, false) and test._flat(pickups._nodes[0].position) == at)
		_tamer_at(pickups, _stand_near(shape, at, pickups.config.pickup_radius * PICK_FROM))
		pickups._process(STEP)
		while not pickups._nodes.is_empty():
			pickups._remove(0)
	pickups.items_changed.disconnect(on_items)
	pickups.item_collected.disconnect(on_taken)
	test._check("un oggetto caduto dentro un ostacolo si posa libero e si raccoglie", free == places.size() and taken[0] == places.size(),
			"%d liberi e %d raccolti su %d" % [free, taken[0], places.size()])


static func _flower_check(test: CanyonGameTest, pickups: Pickups, shape: MapShape, places: PackedVector2Array) -> void:
	var taken: Array[int] = [0]
	var note: Callable = func(_amount: float) -> void: taken[0] += 1
	pickups.focus_flower_collected.connect(note)
	var grown: int = 0
	var wrong: int = 0
	for p: Vector2 in places:
		_tamer_at(pickups, Vector2.ONE * TOUGH)
		pickups.on_reactions_triggered(BLOOM, [p], [], -1)
		var flowers: PackedVector2Array = pickups.flower_positions()
		grown += flowers.size()
		wrong += _not_free(shape, flowers)
		for at: Vector2 in flowers:
			_tamer_at(pickups, _stand_near(shape, at, pickups.config.pickup_radius * PICK_FROM))
			pickups._process(STEP)
		while not pickups._flowers.is_empty():
			pickups._remove_flower(0)
	pickups.focus_flower_collected.disconnect(note)
	test._check("i fiori nati dentro un ostacolo stanno liberi e si raccolgono", grown == places.size() * BLOOM.flower_count
			and wrong == 0 and taken[0] == grown, "%d fiori, %d dentro un ostacolo, %d raccolti" % [grown, wrong, taken[0]])


# Senza mappa ogni cosa sta dove stava.
static func _no_map_check(test: CanyonGameTest, combat: CombatSystem, summons: SummonSystem, pickups: Pickups, places: PackedVector2Array) -> void:
	var shape: MapShape = combat.map_shape
	combat.map_shape = null
	summons.map_shape = null
	pickups.map_shape = null
	var move: TechniqueData = PUFFBALL.duplicate()
	move.max_active = 0
	var brood: TechniqueData = BROODS[0]
	var wrong := PackedStringArray()
	for p: Vector2 in places:
		_launch(combat, move, p)
		if _trap_points(combat) != CombatSystem.trap_spots(move, p + Vector2.DOWN * THROW, p):
			wrong.append("trappole in %s" % p)
		combat._traps.clear()
		_launch(combat, HONEYPOT, p)
		if combat._lures.size() != 1 or combat._lures[0][0] != p:
			wrong.append("esca in %s" % p)
		combat._lures.clear()
		_launch(combat, brood, p)
		for k: int in brood.summon_count:
			var spot: Vector2 = Vector2.from_angle(TAU * k / brood.summon_count) * brood.radius * summons.config.spawn_spread
			if summons._pos.size() != brood.summon_count or summons._pos[k] != p + spot:
				wrong.append("creatura %d in %s" % [k, p])
		# E camminano dritte, dentro l'ostacolo: la preda in mezzo.
		_enemies_at(test._horde, [p])
		for i: int in LIMIT:
			summons.step(STEP)
		if summons._pos[0].distance_to(p) > brood.hit_radius:
			wrong.append("caccia in %s" % p)
		summons.clear()
		pickups.on_item_drop_requested(p, -1, Color.WHITE)
		if pickups._positions[-1] != p:
			wrong.append("oggetto in %s" % p)
		pickups._remove(0)
		pickups.on_reactions_triggered(BLOOM, [p], [], -1)
		if pickups.flower_positions()[0] != p:
			wrong.append("fiore in %s" % p)
		while not pickups._flowers.is_empty():
			pickups._remove_flower(0)
	combat._update_trap_lures()
	combat.map_shape = shape
	summons.map_shape = shape
	pickups.map_shape = shape
	test._check("senza mappa ogni cosa sta dove stava", not places.is_empty() and wrong.is_empty(),
			"%d posti; diversi: %s" % [places.size(), ", ".join(wrong)])
