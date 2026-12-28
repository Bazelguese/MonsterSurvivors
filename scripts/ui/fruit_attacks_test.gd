class_name FruitAttacksTest
extends CommonMovesTest
## I frutti che cambiano l'attacco base, nell'orda (docs/superpowers/plans/2026-12-28-frutti-f1-*.md):
## i conti del colpo, i colpi che volano, furetto, medusa e colibrì coi loro frutti.
## Scena: scenes/tests/test_fruit_attacks.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo alcuni gruppi (vedi KINDS)
## Va lanciata con --headless --fixed-fps 60.

const Road := FruitData.Road
const KINDS: PackedStringArray = ["ricetta", "volo"]
const CONFIG: FruitConfig = preload("res://data/config/fruits.tres")
const FERRET_SHOT: BaseShotData = preload("res://data/base_shots/furetto_mascherato.tres")
const JELLY_SHOT: BaseShotData = preload("res://data/base_shots/medusa_ciclope.tres")
const BIRD_SHOT: BaseShotData = preload("res://data/base_shots/colibri_vortice.tres")
const FIRE: TypeData = preload("res://data/types/fire.tres")
const CANYON: MapShape = preload("res://data/maps/canyon_shape.tres")

var _flying: FruitShots


# I conti non hanno bisogno della partita.
func _enter_tree() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--only=ricetta":
			return
	super()


func _run() -> void:
	OS.add_logger(_errors)
	if _game != null:
		await _start_game()
	for group: String in KINDS:
		if _wants(group):
			print("— %s" % group)
			await call("_test_%s" % group)
	OS.remove_logger(_errors)
	_check(_errors.count == 0, "nessun errore di script", _errors.told())
	print("I frutti dell'attacco base: %s (%d controlli, %d sbagliati)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


# La partita vera nell'arena, senza ondate: furetto, medusa e colibrì.
func _start_game() -> void:
	_squad = _game.get_node("Squad")
	_horde = _game.get_node("Horde")
	_combat = _game.get_node("CombatSystem")
	_tamer = _game.get_node("Tamer")
	_health = _game.get_node("MonsterHealth")
	_time = _game.get_node("TimeSystem")
	_flying = _game.get_node_or_null("FruitShots")
	await _frames(5)
	for code: Key in START_KEYS:
		await _key(code)
	await _frames(10)
	_game.get_node("RunSystem").process_mode = Node.PROCESS_MODE_DISABLED
	for name: String in ["MonsterLevels", "MovesSystem", "ProgressionSystem"]:
		_horde.enemies_defeated_by.disconnect(_game.get_node(name).on_enemies_defeated_by)
	_horde.enemies_defeated.disconnect(_game.get_node("ProgressionSystem").on_enemies_defeated)
	_health.set_process(false)
	await _clear()


func _wants(group: String) -> bool:
	return _only.is_empty() or _only.split(",").has(group)


# --- I conti ------------------------------------------------------------------

func _test_ricetta() -> void:
	_check(CONFIG.fruits.size() == 8 and CONFIG.fruits.all(func(fruit: FruitData) -> bool: return fruit.display_name != "" and fruit.horde_text != "" and fruit.duel_text != "" and fruit.normal != null and fruit.ripe != null), "otto frutti, ognuno coi suoi due effetti e i numeri da maturo", CONFIG.fruits.size())
	_same(_recipe([]).copies, 1, "senza frutti: un colpo")
	_check(not _recipe([]).in_flight() and not _recipe([], JELLY_SHOT).in_flight() and _recipe([], BIRD_SHOT).in_flight(), "senza frutti furetto e medusa colpiscono sul posto, il colibrì vola già")
	_same(_recipe(["doppianana"]).copies, 2, "Doppianana: due colpi")
	_same(_recipe(["doppianana*"]).copies, 4, "matura: quattro")
	var big: FruitRecipe = _recipe(["cocomerone"])
	_check(is_equal_approx(big.size, 2.0) and is_equal_approx(big.long, 1.5) and is_equal_approx(big.damage, 2.0) and is_equal_approx(big.pace, 0.55) and is_equal_approx(big.interval, 1.5), "Cocomerone: largo il doppio, lungo una volta e mezza, danno doppio, più lento", [big.size, big.long, big.damage, big.pace, big.interval])
	_check(_recipe(["boomerancia"]).in_flight(), "una strada lo fa volare")
	_same(_kinds(_recipe(["orbitangerino", "boomerancia"])), [Road.ORBIT, Road.BACK], "le strade nell'ordine mangiato")
	_same(_kinds(_recipe(["boomerancia", "orbitangerino"])), [Road.BACK, Road.ORBIT], "e nell'altro")
	var mixed: FruitRecipe = _recipe(["uvalanga", "pomodorosso", "doppianana", "boomerancia", "fichiodi", "cocomerone"])
	var pip: FruitRecipe = mixed.for_pip()
	_check(mixed.pips == 3 and pip.pips == 0 and pip.copies == 1 and not pip.beam, "un acino non si divide", [mixed.pips, pip.pips, pip.copies])
	_check(pip.states.size() == 1 and pip.roads.size() == 1 and pip.nail_share > 0.0 and is_equal_approx(pip.size, mixed.size * 0.5) and is_equal_approx(pip.long, mixed.long * 0.5), "ma brucia, torna e lascia chiodi, a metà misura", [pip.states, pip.roads.size(), pip.nail_share, pip.size, pip.long])
	_check(mixed.copies == 2 and mixed.states.size() == 1, "e il colpo da cui nasce resta com'era")
	var two: FruitRecipe = _recipe(["pomodorosso", "pomodorosso*"])
	_check(two.states.size() == 1 and two.states[0][0] == _fruit("pomodorosso").state and is_equal_approx(two.states[0][1], 2.0), "lo stesso stato due volte: resta il più forte", two.states)
	var ray: FruitRecipe = _recipe(["susinferno"])
	_check(ray.beam and is_equal_approx(ray.beam_share, 1.25), "Susinferno: un raggio", [ray.beam, ray.beam_share])
	_roads()


func _roads() -> void:
	var home: Vector2 = Vector2.ZERO
	_near2(_road([]).place(7.0, home), Vector2(7, 0), "dritto fino in fondo")
	_near2(_road(["BACK"]).place(_road(["BACK"]).length(), Vector2(0, 3)), Vector2(0, 3), "torna dov'è il mostro adesso")
	_check(_near(_road(["ORBIT"]).place(3.0, Vector2(5, 5)).distance_to(Vector2(5, 5)), 1.8, 0.01), "gira attorno a lui, a 1,8")
	_check(_road(["ORBIT", "BACK"]).length() > _road(["ORBIT"]).length() + 13.9, "prima il giro, poi va e torna")
	var after: ShotRoad = _road(["ORBIT", "BACK"])
	var ring: float = _road(["ORBIT"]).length()
	_check(after.place(ring, home).distance_to(after.place(ring + 0.1, home)) < 0.2, "dal giro parte senza salti", [after.place(ring, home), after.place(ring + 0.1, home)])
	_near2(after.place(after.length(), home), home, "e finisce da lui")
	var first: ShotRoad = _road(["BACK", "ORBIT"])
	_check(_near(first.place(first.length(), home).length(), 1.8, 0.01) and first.lap(first.length() - 0.01) == 3, "nell'altro ordine finisce girando", [first.place(first.length(), home), first.lap(first.length() - 0.01)])
	var cut: ShotRoad = _road(["BACK"])
	cut.place(2.0, home)
	_check(cut.lap(1.9) == 0 and cut.turn_back(2.0) and cut.lap(2.1) == 1 and cut.is_returning(2.1), "fermato a metà torna indietro da lì")
	_near2(cut.place(4.0, home), home, "e in due unità è di nuovo al mostro")
	_check(_near(cut.length(), 4.0, 0.01) and not _road([]).turn_back(2.0), "chi non sa tornare finisce lì", cut.length())
	_check(_near(_road(["BACK*"]).length(), 28.0, 0.01) and _road(["BACK*"]).lap(27.0) == 3, "matura: va e torna due volte", _road(["BACK*"]).length())
	var orbit: ShotRoad = _road(["ORBIT"])
	_check(orbit.lap(1.0) == 0 and orbit.lap(TAU * 1.8 + 0.1) == 1, "ogni giro conta da capo")
	var wave: ShotRoad = _road([], JELLY_SHOT)
	_check(_near(wave.swell(2.0), 2.0, 0.01) and _near(wave.swell(4.0), 4.0, 0.01) and wave.length() == 4.0, "medusa: l'onda cresce fino a 4 e basta", [wave.swell(2.0), wave.swell(4.0), wave.length()])
	_near2(wave.place(2.0, Vector2(1, 1)), Vector2(1, 1), "attorno a lei, dovunque sia")
	var tide: ShotRoad = _road(["BACK"], JELLY_SHOT)
	_check(_near(tide.swell(tide.length()), 0.0, 0.01) and _near(tide.swell(4.0), 4.0, 0.01), "con Boomerancia si richiude", [tide.swell(4.0), tide.swell(tide.length())])
	var rings: ShotRoad = _road(["ORBIT", "BACK"], JELLY_SHOT)
	_check(rings.swell(3.0) == 0.0 and rings.swell(TAU * 2.4 * 2.0 + 2.0) > 1.9, "gli anelli girano, poi si aprono", [rings.swell(3.0), rings.swell(TAU * 2.4 * 2.0 + 2.0)])


# --- I colpi che volano -------------------------------------------------------

# La Squadra è ferma: i colpi li fa partire la prova, dal punto (0, 0) verso est.
func _test_volo() -> void:
	if _flying == null:
		_check(false, "la partita ha i colpi che volano")
		return
	_squad.process_mode = Node.PROCESS_MODE_DISABLED
	_owner_at(Vector2.ZERO)
	# Una fila di cinque.
	var row: Array[int] = _row([2.0, 3.0, 4.0, 5.0, 6.0])
	_fire([], FERRET_SHOT)
	await _landed()
	_check(row.all(func(i: int) -> bool: return _near(_lost(i), 10.0, 0.01)), "una lama in mezzo a cinque nemici in fila li prende tutti, una volta a testa", row.map(_lost))
	await _clear_all()
	row = _row([2.0, 3.0, 4.0])
	_fire([], BIRD_SHOT)
	await _landed()
	_check(_lost(row[0]) > 0.0 and _lost(row[1]) == 0.0 and _lost(row[2]) == 0.0, "un ago si ferma sul primo", row.map(_lost))
	await _clear_all()
	row = _row([1.5, 4.0])
	_fire(["boomerancia"], BIRD_SHOT, Vector2(3.0, 0.0))
	_owner_at(Vector2.ZERO)
	await _landed()
	_check(_near(_lost(row[1]), 10.0, 0.01) and _near(_lost(row[0]), 10.0, 0.01), "con Boomerancia l'ago torna indietro da lì e trapassa gli altri fino al mostro", row.map(_lost))
	await _clear_all()
	# L'onda: chi le entra dentro dopo che è passata non è preso.
	var inside: int = _place(Vector2(2.0, 0.0))
	var late: int = _place(Vector2(40.0, 0.0))
	_fire([], JELLY_SHOT, Vector2.ZERO)
	await _until(func() -> bool: return _first().travelled > 3.0)
	_horde._pos[late] = Vector2(0.6, 0.6)
	await _landed()
	_check(_near(_lost(inside), 10.0, 0.01) and _lost(late) == 0.0, "un'onda prende chi tocca col bordo, non chi è già dentro il buco", [_lost(inside), _lost(late)])
	await _clear_all()
	var circled: int = _place(Vector2(1.8, 0.0))
	_fire(["orbitangerino"], FERRET_SHOT)
	await _landed()
	_check(_near(_lost(circled), 20.0, 0.01), "nell'orbita lo stesso nemico è preso una volta a giro", _lost(circled))
	await _clear_all()
	await _test_replaced()
	await _test_slow()
	await _test_full()
	await _test_rock()
	await _test_jump()
	await _clear_all()
	_squad.process_mode = Node.PROCESS_MODE_INHERIT


# Un nemico cade e un altro nasce al suo posto mentre il colpo gli passa sopra.
func _test_replaced() -> void:
	var first: int = _place(Vector2(3.0, 0.0), 5.0)
	_fire([], FERRET_SHOT)
	await _until(func() -> bool: return _horde._count == 0, 120)
	var born: int = _place(_first().at + Vector2(1.2, 0.0))
	_check(born == first, "un nemico cade e uno nasce al suo posto nell'elenco", [first, born])
	await _landed()
	_check(_near(_lost(born), 10.0, 0.01), "il nuovo è preso, una volta sola", _lost(born))
	await _clear_all()
	# Chi cambia posto nell'elenco non è preso due volte.
	var frail: int = _place(Vector2(2.0, 0.6), 5.0)
	var sturdy: int = _place(Vector2(2.0, 0.0))
	_fire([], FERRET_SHOT)
	await _landed()
	_check(_horde._count == 1 and _near(_lost(0), 10.0, 0.01), "chi prende il posto di uno caduto non è colpito due volte", [frail, sturdy, _horde._count, _lost(0)])
	await _clear_all()


func _test_slow() -> void:
	_fire([], FERRET_SHOT)
	await get_tree().process_frame
	_flying.on_sim_speed_changed(1.0)
	var from: float = _first().travelled
	await _steps(10)
	var fast: float = _first().travelled - from
	_flying.on_sim_speed_changed(0.1)
	from = _first().travelled
	await _steps(10)
	_check(_near(_first().travelled - from, fast * 0.1, 0.02), "nel Focus fa un decimo della strada", [fast, _first().travelled - from])
	_flying.on_sim_speed_changed(1.0)
	_flying.on_staged_changed(true)
	_check(not _flying.visible, "nelle scene del boss non si vede")
	_flying.on_staged_changed(false)
	_check(_flying.visible, "poi torna")
	await _clear_all()


func _test_full() -> void:
	var slow: BaseShotData = FERRET_SHOT.duplicate()
	slow.speed = 0.01
	while _flying.active_count() < CONFIG.pool_size:
		_fire(["doppianana*"], slow)
	var originals: int = _flying._shots.slice(0, _flying.active_count()).filter(func(one: FruitShots.Shot) -> bool: return not one.is_copy).size()
	_fire(["doppianana"], slow, Vector2(0.0, 5.0))
	var now: Array = _flying._shots.slice(0, _flying.active_count())
	_check(_flying.active_count() == CONFIG.pool_size and now.filter(func(one: FruitShots.Shot) -> bool: return not one.is_copy).size() == originals + 1, "a gruppo pieno la copia si perde, l'originale parte lo stesso", [_flying.active_count(), originals])
	await _clear_all()


func _test_rock() -> void:
	var spot: Vector2 = _beside_rock()
	var toward: Vector2 = CANYON.nearest_free(spot, false)
	_flying.map_shape = CANYON
	_owner_at(toward)
	_fire([], FERRET_SHOT, toward, (spot - toward).angle())
	var walked: float = 0.0
	while _flying.active_count() > 0 and walked < 60.0:
		walked = maxf(walked, _first().travelled)
		await _steps(1)
	_check(walked < FERRET_SHOT.reach - 0.5, "contro la roccia del canyon si ferma", [toward, spot, walked])
	_fire(["orbitangerino"], FERRET_SHOT, toward, (spot - toward).angle())
	walked = 0.0
	while _flying.active_count() > 0:
		walked = maxf(walked, _first().travelled)
		await _steps(1)
	_check(walked > TAU * FERRET_SHOT.orbit_radius * 2.0 - 0.5, "un'orbita la passa", walked)
	_flying.map_shape = null
	_owner_at(Vector2.ZERO)
	await _clear_all()


# Il mostro se ne va (riserva, patto): il colpo torna dov'era, non dove spunta il nuovo.
func _test_jump() -> void:
	_fire(["boomerancia"], FERRET_SHOT)
	await _steps(5)
	_owner_at(Vector2(0.4, 0.0))
	await _steps(1)
	_check(_first().home.is_equal_approx(Vector2(0.4, 0.0)), "torna dove va il mostro", _first().home)
	_owner_at(Vector2(30.0, 30.0))
	await _steps(5)
	_check(_first().home.is_equal_approx(Vector2(0.4, 0.0)), "se il mostro sparisce di colpo torna dov'era", _first().home)
	_owner_at(Vector2.ZERO)
	await _landed()


# Un punto dentro un masso, lontano dal bordo.
func _beside_rock() -> Vector2:
	for obstacle: MapObstacle in CANYON.obstacles:
		if obstacle.stops_shots and not obstacle.points.is_empty():
			var middle: Vector2 = Vector2.ZERO
			for point: Vector2 in obstacle.points:
				middle += point / obstacle.points.size()
			var gap: float = CANYON.nearest_free(middle, false).distance_to(middle)
			if gap > 1.5 and gap < 4.0:
				return middle
	return Vector2.ZERO


func _fire(names: Array, shot: BaseShotData, from: Vector2 = Vector2.ZERO, heading: float = 0.0) -> void:
	var volley: FruitShots.Volley = FruitShots.Volley.new()
	volley.recipe = _recipe(names, shot)
	volley.shot = shot
	volley.attack = AttackInfo.new(10.0, FIRE, false)
	volley.attack.source = 0
	volley.from = from
	volley.heading = heading
	volley.owner = 0
	_flying.on_volley_fired(volley)


func _owner_at(at: Vector2) -> void:
	_flying.on_monster_positions_changed(PackedVector2Array([at, at, at]))


func _first() -> FruitShots.Shot:
	return _flying._shots[0]


func _row(places: Array) -> Array[int]:
	var made: Array[int] = []
	for x: float in places:
		made.append(_place(Vector2(x, 0.0)))
	return made


func _lost(i: int) -> float:
	return LIFE - _horde._hp[i]


func _landed() -> void:
	await _until(func() -> bool: return _flying.active_count() == 0, 900)
	await _steps(3)


func _steps(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _clear_all() -> void:
	_flying.clear()
	await _clear()


# La ricetta coi frutti scritti per nome ("*" in fondo = maturo).
func _recipe(names: Array, shot: BaseShotData = FERRET_SHOT) -> FruitRecipe:
	var eaten: Array[FruitRecipe.Eaten] = []
	for name: String in names:
		eaten.append(FruitRecipe.Eaten.new(_fruit(name.trim_suffix("*")), name.ends_with("*")))
	return FruitRecipe.make(eaten, shot)


func _fruit(name: String) -> FruitData:
	return load("res://data/fruits/%s.tres" % name)


func _kinds(recipe: FruitRecipe) -> Array:
	return recipe.roads.map(func(step: ShotRoad.Step) -> int: return step.kind)


# La strada di chi parte da (0, 0) verso est.
func _road(names: Array, shot: BaseShotData = FERRET_SHOT) -> ShotRoad:
	var steps: Array[ShotRoad.Step] = []
	for name: String in names:
		var orbit: bool = name.begins_with("ORBIT")
		steps.append(ShotRoad.Step.new(Road.ORBIT if orbit else Road.BACK, (2 if orbit else 1) * (2 if name.ends_with("*") else 1)))
	return ShotRoad.make(steps, Vector2.ZERO, 0.0, shot, 0.0)


func _same(a: Variant, b: Variant, what: String) -> void:
	_check(a == b, what, "%s invece di %s" % [a, b])


func _near2(a: Vector2, b: Vector2, what: String) -> void:
	_check(a.distance_to(b) < 0.02, what, "%s invece di %s" % [a, b])
