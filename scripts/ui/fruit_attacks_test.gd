class_name FruitAttacksTest
extends CommonMovesTest
## I frutti che cambiano l'attacco base, nell'orda (docs/superpowers/plans/2026-12-28-frutti-f1-*.md):
## i conti del colpo, i colpi che volano, furetto, medusa e colibrì coi loro frutti.
## Scena: scenes/tests/test_fruit_attacks.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo alcuni gruppi (vedi KINDS)
## Va lanciata con --headless --fixed-fps 60.

const Road := FruitData.Road
const KINDS: PackedStringArray = ["ricetta"]
const CONFIG: FruitConfig = preload("res://data/config/fruits.tres")
const FERRET_SHOT: BaseShotData = preload("res://data/base_shots/furetto_mascherato.tres")
const JELLY_SHOT: BaseShotData = preload("res://data/base_shots/medusa_ciclope.tres")
const BIRD_SHOT: BaseShotData = preload("res://data/base_shots/colibri_vortice.tres")


# I conti non hanno bisogno della partita.
func _enter_tree() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--only=ricetta":
			return
	super()


func _run() -> void:
	OS.add_logger(_errors)
	for group: String in KINDS:
		if _wants(group):
			print("— %s" % group)
			await call("_test_%s" % group)
	OS.remove_logger(_errors)
	_check(_errors.count == 0, "nessun errore di script", _errors.told())
	print("I frutti dell'attacco base: %s (%d controlli, %d sbagliati)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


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
