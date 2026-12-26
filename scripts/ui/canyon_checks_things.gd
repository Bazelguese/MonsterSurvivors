class_name CanyonChecksThings
## Controlli del passo K3a di docs/PIANO_CANYON.md, compito 7: trappole, esche, creature
## evocate, oggetti e fiori finiscono dove il domatore può andare, anche se il colpo o il
## nemico stava in mezzo all'acqua o dentro una roccia.
## Li lancia scripts/ui/canyon_game_test.gd, a partita cominciata: la partita sta ferma e i
## sistemi si fanno avanzare da qui.

## Quanti sono: li somma EXPECTED_CHECKS di canyon_game_test.gd.
const CHECKS: int = 12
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
## Attorno a un masso: da che distanza si parte, e in quante direzioni.
const WAYS: int = 16
const RUN_UP: float = 2.0
## Il domatore raccoglie da qui (quota del raggio con cui si raccoglie).
const PICK_FROM: float = 0.9
const LIMIT: int = 200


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


# Una preda dall'altra parte di una roccia, in tutte le direzioni: la creatura ci scivola
# attorno. Non c'è una ricerca della strada: con la preda proprio dietro il lato lungo di un
# masso, o dietro una parete che curva, il passo può spingere dritto contro la pietra e la
# creatura resta lì, o ci mette quasi tutta la sua vita. Quei casi si contano a parte, e il numero si scrive.
static func _around_check(test: CanyonGameTest, summons: SummonSystem, shape: MapShape) -> void:
	var tries: int = 0
	var arrived: int = 0
	var behind: int = 0
	var pinned: int = 0
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.ROCK:
			continue
		var axis: Vector2 = obstacle.points[0].direction_to(obstacle.points[-1])
		var half: float = obstacle.points[0].distance_to(obstacle.points[-1]) * 0.5
		var middle: Vector2 = (obstacle.points[0] + obstacle.points[-1]) * 0.5
		var reach: float = obstacle.points[0].distance_to(middle) + obstacle.radius + shape.rock_room + RUN_UP
		for way: int in WAYS:
			var out := Vector2.from_angle(TAU * way / WAYS)
			var from: Vector2 = middle + out * reach
			var prey: Vector2 = middle - out * reach
			if not shape.is_free(from, false) or not shape.is_free(prey, false):
				continue
			var is_behind: bool = obstacle.points.size() > 2 or absf((prey - middle).dot(axis)) <= half + BROODS[0].hit_radius
			var got_there: bool = false
			var move: TechniqueData = BROODS[0].duplicate()
			move.summon_count = 1
			move.duration = HUNT_SECONDS + 1.0
			summons.on_summon_requested(move, AttackInfo.new(), AttackInfo.SOURCE_NONE, from, from, reach * 2.0 + 1.0)
			_enemies_at(test._horde, [prey])
			for frame: int in roundi(HUNT_SECONDS / STEP):
				summons.step(STEP)
				if summons._pos[0].distance_to(prey) <= move.hit_radius:
					got_there = true
					break
			if is_behind:
				behind += 1
				pinned += int(not got_there)
			else:
				tries += 1
				arrived += int(got_there)
			summons.clear()
	test._horde._count = 0
	test._check("le creature girano attorno a un masso", tries > 0 and arrived == tries,
			"%d su %d; proprio dietro il lato lungo o una parete curva ne restano ferme %d su %d" % [arrived, tries, pinned, behind])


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
