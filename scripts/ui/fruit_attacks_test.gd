class_name FruitAttacksTest
extends CommonMovesTest
## I frutti che cambiano l'attacco base, nell'orda (docs/superpowers/plans/2026-12-28-frutti-f1-*.md):
## i conti del colpo, i colpi che volano, furetto, medusa e colibrì coi loro frutti.
## Scena: scenes/tests/test_fruit_attacks.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo alcuni gruppi (vedi KINDS); "duello" (il pannello nel duello di prova), "tutte" (ogni combinazione, da dividere con
##                   --part=1/12 ... 12/12) e "peso" (quanto costa) si fanno solo chiedendole;
##                   "classifica" (quanto rende ogni frutto da solo, con --part=1/12 ... 12/12) anche
##   --crew=2 … 20   "tutte" e "peso" con altri tre mostri (vedi CREWS)
##   --squad=a,b,c   gli stessi, con tre mostri qualunque
##   --ranked=a,b,c  "classifica" su altri tre mostri
##   --of=a,b        "classifica" solo con questi frutti
## Va lanciata con --headless --fixed-fps 60.

const Road := FruitData.Road
const KINDS: PackedStringArray = ["ricetta", "volo", "mostri", "tocco", "raggio", "pannello", "duello", "tutte", "peso", "classifica"]
const CONFIG: FruitConfig = preload("res://data/config/fruits.tres")
const FERRET_SHOT: BaseShotData = preload("res://data/base_shots/furetto_mascherato.tres")
const JELLY_SHOT: BaseShotData = preload("res://data/base_shots/medusa_ciclope.tres")
const BIRD_SHOT: BaseShotData = preload("res://data/base_shots/colibri_vortice.tres")
const NEW_ONES: PackedStringArray = ["talpa_geode", "lumaca_felce", "lemure", "tartaruga_cyborg", "tasso_occhi"]
## Chi si prova in "tutte" e "peso": tre per volta. La talpa due volte: metà storia è sotto terra.
const CREWS: PackedStringArray = ["", "talpa_geode,lumaca_felce,lemure", "tartaruga_cyborg,tasso_occhi,talpa_geode",
	"falena,scarabeo,barracuda", "sfinge,squalo,lombrico", "coniglio,leone,falena",
	"agnello,scorpione,pipistrello", "axolotl,agnello,pipistrello",
	"cavalluccio,cervo,scoiattolo", "clamidosauro,elefante,pescepalla", "upupa,formica,cuculo", "martin,istrice,lucciola", "ghepardo,rana,gipeto",
	"bruco,grillo,canocchia", "casuario,diavolo,cactus", "calamaro,rana_pescatrice,chitone", "vespa,planaria,fregata", "ragno,megattera,granchio",
	"ratto_canguro,serpente,geco", "stella_canestro,calamaro,ratto_canguro"]
const FIRE: TypeData = preload("res://data/types/fire.tres")
const CANYON: MapShape = preload("res://data/maps/canyon_shape.tres")

var _flying: FruitShots
## Quello che è partito nell'ultima serie di attacchi (_attacks), col secondo in cui è partito.
var _areas: Array[Dictionary] = []
var _needles: Array[AttackInfo] = []
var _volleys: Array[FruitShots.Volley] = []
var _sounded: int = 0
var _listening: bool = false
var _clock: float = 0.0


# I conti e il duello di prova non hanno bisogno della partita.
func _enter_tree() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg in ["--only=ricetta", "--only=duello"]:
			return
	OS.add_logger(_errors)
	super()


func _run() -> void:
	if _game == null:
		OS.add_logger(_errors)
	else:
		await _start_game()
	for group: String in _all_groups():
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
	await SquadKeys.play(self, START_KEYS)
	await _frames(10)
	_game.get_node("RunSystem").process_mode = Node.PROCESS_MODE_DISABLED
	for name: String in ["MonsterLevels", "MovesSystem", "ProgressionSystem"]:
		_horde.enemies_defeated_by.disconnect(_game.get_node(name).on_enemies_defeated_by)
	_horde.enemies_defeated.disconnect(_game.get_node("ProgressionSystem").on_enemies_defeated)
	_health.set_process(false)
	await _clear()


func _all_groups() -> PackedStringArray:
	return KINDS


# "tutte" e "peso" sono lunghe: solo se le si chiede.
func _wants(group: String) -> bool:
	return (_only.is_empty() and not group in ["duello", "tutte", "peso", "classifica"]) or _only.split(",").has(group)


# --- I conti ------------------------------------------------------------------

func _test_ricetta() -> void:
	_check(CONFIG.fruits.size() >= 8 and CONFIG.fruits.all(func(fruit: FruitData) -> bool: return fruit.display_name != "" and fruit.horde_text != "" and fruit.duel_text != "" and fruit.normal != null and fruit.ripe != null), "ogni frutto coi suoi due effetti e i numeri da maturo", CONFIG.fruits.size())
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
	_cards()
	_roads()


# Le schede dei cinque del passo F2 (docs/superpowers/plans/2026-12-28-frutti-f2-*.md).
func _cards() -> void:
	for name: String in NEW_ONES:
		var data: MonsterData = load("res://data/monsters/%s.tres" % name)
		var shot: BaseShotData = data.base_shot
		_check(shot != null and shot.sheet != null and shot.beam_sheet != null and CONFIG.sheets.has(shot.sheet) and CONFIG.sheets.has(shot.beam_sheet), "%s ha la sua scheda, col disegno del colpo e del raggio" % data.display_name)
		if shot == null:
			continue
		var still: bool = _recipe([], shot).in_flight()
		_check(still == (name == "lemure") and _recipe(["boomerancia"], shot).in_flight(), "%s: %s, e una strada lo fa volare" % [data.display_name, "vola già di suo" if name == "lemure" else "di suo colpisce sul posto"], still)
		_check(shot.jumps == data.base_attack_bounces and (shot.jumps == 0 or shot.jump_range == data.base_attack_range), "%s: salta quanto dicono i suoi dati (%d)" % [data.display_name, data.base_attack_bounces], shot.jumps)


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
	_test_restart()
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


# Ricominciando la partita i colpi ancora in aria non restano in memoria.
func _test_restart() -> void:
	var other: FruitShots = (load("res://scenes/fruit_shots.tscn") as PackedScene).instantiate()
	add_child(other)
	var volley: FruitShots.Volley = FruitShots.Volley.new()
	volley.recipe = _recipe(["doppianana", "boomerancia"])
	volley.shot = FERRET_SHOT
	volley.attack = AttackInfo.new(10.0, FIRE, false)
	other.on_volley_fired(volley)
	var kept: WeakRef = weakref(volley.attack)
	volley = null
	var flew: int = other.active_count()
	remove_child(other)
	other.free()
	_check(flew == 2 and kept.get_ref() == null, "ricominciando non resta niente in volo", [flew, kept.get_ref()])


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


func _fire(names: Array, shot: BaseShotData, from: Vector2 = Vector2.ZERO, heading: float = 0.0, ghost: bool = false) -> void:
	var volley: FruitShots.Volley = FruitShots.Volley.new()
	volley.recipe = _recipe(names, shot)
	volley.shot = shot
	volley.attack = AttackInfo.new(10.0, FIRE, false)
	volley.attack.source = 0
	volley.recipe.dress(volley.attack, 1.0)
	volley.from = from
	volley.heading = heading
	volley.owner = 0
	if ghost:
		volley = _squad._fruits._guests.ghostly(volley)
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


# --- Furetto, medusa e colibrì ------------------------------------------------

# Si segna quello che parte e si ferma la Squadra, coi mostri in (0, 0).
func _listen() -> void:
	_squad.process_mode = Node.PROCESS_MODE_DISABLED
	for monster: int in 3:
		_squad._world_positions[monster] = Vector2.ZERO
	_owner_at(Vector2.ZERO)
	if _listening:
		return
	_listening = true
	_squad.base_area_attack_fired.connect(func(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
		_areas.append({"shape": shape, "a": a, "b": b, "size": size, "attack": attack, "at": _clock}))
	_squad.base_attack_fired.connect(func(_from: Vector2, _toward: Vector2, attack: AttackInfo, _homing: bool, _far: float, _bounces: int, _bounce: float) -> void: _needles.append(attack))
	_squad.volley_fired.connect(func(volley: FruitShots.Volley) -> void: _volleys.append(volley))
	_squad.fruit_attack_fired.connect(func(_attack: AttackInfo) -> void: _sounded += 1)


func _test_mostri() -> void:
	_listen()
	var speed: float = _squad._stat_multiplier(FERRET, MonsterData.Stat.ATTACK_SPEED)
	var area: float = _squad._stat_multiplier(FERRET, MonsterData.Stat.AREA)
	var reach: float = _squad._stat_multiplier(FERRET, MonsterData.Stat.REACH)
	var broad: float = _squad._stat_multiplier(JELLY, MonsterData.Stat.AREA)
	# Senza frutti: quello di sempre.
	var hurt: float = _squad._base_damage(FERRET)
	await _attacks(FERRET, [], 0.5)
	_check(_areas.size() == 1 and _areas[0].shape == TechniqueData.Shape.LINE and _near(_areas[0].b.length(), 2.5 * reach, 0.01) and _near(_areas[0].size, 0.7 * area, 0.01) and _near(_areas[0].attack.damage, hurt, 0.01) and _areas[0].attack.trace == null and _volleys.is_empty() and _sounded == 0, "furetto senza frutti: la stoccata di oggi", _areas)
	await _attacks(JELLY, [], 0.5)
	_check(_areas.size() == 1 and _areas[0].shape == TechniqueData.Shape.CIRCLE and _near(_areas[0].size, 2.5 * broad, 0.01) and _areas[0].attack.trace == null and _volleys.is_empty(), "medusa senza frutti: l'onda di oggi", _areas)
	await _attacks(BIRD, [], 0.5)
	_check(_needles.size() == 3 and _volleys.is_empty() and _areas.is_empty(), "colibrì senza frutti: i tre aghi di oggi", [_needles.size(), _volleys.size()])
	# Doppianana.
	await _attacks(FERRET, ["doppianana"], 0.5)
	_check(_areas.size() == 2 and _near(_areas[0].a.distance_to(_areas[1].a), 0.8, 0.01) and _near(_areas[0].a.x, 0.0, 0.01) and _sounded == 1, "furetto con Doppianana: due stoccate affiancate, un suono solo", [_areas.size(), _sounded])
	await _attacks(FERRET, ["doppianana*"], 0.5)
	var lanes: Array = _areas.map(func(one: Dictionary) -> float: return absf(one.a.y))
	_check(lanes.size() == 4 and _near(lanes[0], 0.4, 0.01) and _near(lanes[1], 0.4, 0.01) and _near(lanes[3], 1.2, 0.01), "matura: quattro, e quella vera è fra le due in mezzo", lanes)
	_check(_areas.size() == 4 and _areas[0].attack.elite_multiplier == 1.0 and _areas.slice(1).all(func(one: Dictionary) -> bool: return is_equal_approx(one.attack.elite_multiplier, 0.35) and not one.attack.counts_struck), "le copie agli élite fanno 0,35, quella vera tutto", _areas.map(func(one: Dictionary) -> float: return one.attack.elite_multiplier))
	await _attacks(JELLY, ["doppianana"], 0.6)
	_check(_areas.size() == 2 and _near(_areas[1].size / _areas[0].size, 1.35, 0.01) and _near(_areas[1].at - _areas[0].at, 0.18, 0.02), "medusa con Doppianana: due onde, la seconda dopo e più larga", _areas)
	await _attacks(BIRD, ["doppianana"], 0.6)
	_check(_volleys.size() == 3 and _volleys.all(func(volley: FruitShots.Volley) -> bool: return volley.recipe.copies == 2) and _needles.is_empty(), "colibrì con Doppianana: tre coppie di aghi", _volleys.size())
	# Cocomerone.
	await _attacks(FERRET, ["cocomerone"], 2.0)
	_check(_areas.size() >= 2 and _near(_areas[0].size, 1.4 * area, 0.01) and _near(_areas[0].b.length(), 3.75 * reach, 0.01) and _near(_areas[0].attack.damage, hurt * 2.0, 0.01) and _near(_areas[1].at - _areas[0].at, 1.35 / speed, 0.04), "furetto con Cocomerone: larga 1,4, lunga 3,75, danno doppio, ogni 1,35 secondi", _areas)
	await _attacks(JELLY, ["cocomerone"], 0.5)
	_check(_areas.size() == 1 and _near(_areas[0].size, 3.75 * broad, 0.01), "medusa: un'onda larga 3,75", _areas)
	# Le strade.
	for monster: int in 3:
		for road: String in ["boomerancia", "orbitangerino"]:
			# Appena dentro la portata del suo colpo, molto oltre quella di oggi.
			var far: float = _squad.monsters[monster].base_shot.reach * _squad._stat_multiplier(monster, MonsterData.Stat.AREA if monster == JELLY else MonsterData.Stat.REACH) - 0.2
			await _attacks(monster, [road], 0.5, Vector2(far, 0.0))
			var due: int = 3 if monster == BIRD else 1
			_check(_volleys.size() == due and _areas.is_empty() and _needles.is_empty() and _sounded == due, "%s con %s: vola, e parte anche a %.1f unità" % [_squad.monsters[monster].display_name, road, far], [_volleys.size(), _areas.size(), _needles.size(), _sounded])
	# Pomodorosso.
	for monster: int in 3:
		await _attacks(monster, ["pomodorosso"], 0.7, Vector2(1.8, 0.0))
		var burn: float = FIRE.state_amount * _squad._stat_multiplier(monster, MonsterData.Stat.AFFINITY)
		_check(_horde._status[0] & Horde.STATUS_BURN != 0 and _near(_horde._burn_dps[0], burn, 0.05), "%s con Pomodorosso: chi è colpito brucia" % _squad.monsters[monster].display_name, [_horde._burn_dps[0], burn])
	await _test_meters()
	await _test_appetite()
	_squad.process_mode = Node.PROCESS_MODE_INHERIT
	await _test_leaving()


# Ardore e battito salgono una volta per attacco, non per copia.
func _test_meters() -> void:
	for names: Array in [["doppianana*"], ["doppianana*", "boomerancia"], ["orbitangerino"]]:
		_squad._ardor[FERRET] = 0.0
		await _attacks(FERRET, names, 0.6, Vector2(1.8, 0.0))
		_check(_near(_squad._ardor[FERRET], 0.5, 0.01), "l'ardore sale di 0,5 ad attacco (%s)" % ", ".join(names), _squad._ardor[FERRET])
	for names: Array in [["doppianana*"], ["boomerancia"]]:
		_squad._heartbeat[BIRD] = 0.0
		await _attacks(BIRD, names, 0.4, Vector2(1.5, 0.0))
		_check(_near(_squad._heartbeat[BIRD], 1.5, 0.01), "il battito sale di 0,5 ad ago (%s)" % ", ".join(names), _squad._heartbeat[BIRD])


func _test_appetite() -> void:
	var told: Array[int] = [0]
	_squad.fruits_changed.connect(func(_fruits: Array) -> void: told[0] += 1)
	_squad.empty_fruits(FERRET)
	_squad.set_stage(FERRET, 0)
	_check(_squad.eat(FERRET, _fruit("doppianana")) and _squad.eat(FERRET, _fruit("pomodorosso")) and not _squad.eat(FERRET, _fruit("cocomerone")), "al primo stadio due frutti, il terzo no")
	_squad.set_stage(FERRET, 2)
	_check(_squad.eat(FERRET, _fruit("cocomerone")) and not _squad.eat(FERRET, _fruit("fichiodi")), "cresciuto ne tiene tre")
	_squad.set_stage(FERRET, 0)
	var small: FruitRecipe = _squad._fruits.recipe(FERRET)
	_squad.set_stage(FERRET, 1)
	_check(is_equal_approx(small.size, 1.0) and small.copies == 2 and is_equal_approx(_squad._fruits.recipe(FERRET).size, 2.0), "se torna piccolo il terzo dorme, poi si risveglia", [small.size, _squad._fruits.recipe(FERRET).size])
	_check(_squad.eat(FERRET, _fruit("doppianana")) and _squad._fruits.recipe(FERRET).copies == 4 and not _squad.eat(FERRET, _fruit("doppianana")), "lo stesso due volte è maturo, la terza lo rifiuta")
	_check(told[0] >= 5, "e ogni volta lo dice", told[0])
	_squad.empty_fruits(FERRET)
	_check(_squad._fruits.recipe(FERRET) == null, "a digiuno torna quello di sempre")
	_squad.set_stage(FERRET, 0)


# Chi cade, va in riserva o se ne va coi colpi in aria: nessun errore, e i colpi finiscono.
func _test_leaving() -> void:
	for monster: int in 3:
		_squad.empty_fruits(monster)
		_squad.eat(monster, _fruit("doppianana"))
		_squad.eat(monster, _fruit("boomerancia"))
	var foe: int = _place(_at(JELLY) + Vector2(2.0, 0.0))
	_squad._attack_timer[JELLY] = 0.0
	await _steps(4)
	_check(_flying.active_count() == 2, "nella partita vera la medusa manda le sue due onde", [_flying.active_count(), _lost(foe)])
	_squad.on_monster_knocked_out(JELLY)
	await _landed()
	_check(_flying.active_count() == 0, "se cade i colpi in aria finiscono")
	_squad.on_monster_revived(JELLY, false)
	_squad.on_field_changed(PackedInt32Array([FERRET, BIRD]), PackedInt32Array([JELLY]))
	await _frames(5)
	_squad.on_field_changed(PackedInt32Array([FERRET, JELLY, BIRD]), PackedInt32Array())
	await _frames(5)
	_check(_squad._fruits.recipe(JELLY).copies == 2, "dalla riserva torna coi suoi frutti")
	_squad.replace_monster(JELLY, _squad.monsters[JELLY], 1, null)
	_check(_squad._fruits.recipe(JELLY) == null, "chi arriva col patto è a digiuno")
	await _clear_all()


# --- Acini, chiodi e raggio ---------------------------------------------------

func _test_tocco() -> void:
	_listen()
	# In volo.
	var row: Array[int] = _row([2.0, 3.0])
	var seen: Array[int] = [0]
	_fire(["uvalanga"], FERRET_SHOT)
	await _until(func() -> bool:
		seen[0] = maxi(seen[0], _flying.active_count())
		return _flying.active_count() == 0, 900)
	_check(seen[0] == 4, "un colpo si divide una volta sola, in tre", seen[0])
	_check(_near(_lost(row[0]), 10.0, 0.01), "un acino non riprende subito il nemico da cui nasce", row.map(_lost))
	await _clear_all()
	_place(Vector2(2.0, 0.0))
	_place(Vector2(3.5, 0.0))
	_fire(["uvalanga", "boomerancia", "pomodorosso", "fichiodi"], FERRET_SHOT)
	await _until(func() -> bool: return _flying.active_count() == 4)
	var pips: Array = _flying._shots.slice(0, 4).filter(func(one: FruitShots.Shot) -> bool: return one.is_copy)
	_check(pips.size() == 3 and pips.all(func(one: FruitShots.Shot) -> bool: return one.volley.recipe.pips == 0 and one.road._pieces.size() == 2 and one.attack.burn_damage_per_second > 0.0 and is_equal_approx(one.attack.elite_multiplier, 0.35)), "gli acini non si dividono; tornano, bruciano, e agli élite fanno 0,35", pips.size())
	await _until(func() -> bool: return _flying.active_count() == 0, 900)
	_check(_flying.nails().count() == 4, "e lasciano chiodi: uno dove finisce ogni colpo", _flying.nails().count())
	await _clear_all()
	# Sul posto.
	await _attacks(FERRET, ["uvalanga"], 0.1, Vector2(1.5, 0.0), false)
	_check(_flying.active_count() == 3 and _areas.size() == 1, "anche una stoccata sul posto si divide", [_flying.active_count(), _areas.size()])
	await _attacks(JELLY, ["uvalanga"], 0.1, Vector2(1.5, 0.0), false)
	var far: Array = _flying._shots.slice(0, _flying.active_count()).map(func(one: FruitShots.Shot) -> float: return one.at.distance_to(Vector2(1.5, 0.0)))
	_check(far.size() == 3 and far.all(func(one: float) -> bool: return _near(one, 0.9, 0.01)), "medusa: tre onde piccole attorno al punto toccato", far)
	await _attacks(FERRET, ["fichiodi"], 0.1, Vector2(1.5, 0.0))
	_check(_flying.nails().count() == 1 and _near(_flying.nails().at(0).x, _areas[0].b.x, 0.01), "sul posto il chiodo resta in punta alla stoccata", _flying.nails().count())
	await _attacks(JELLY, ["fichiodi"], 0.1, Vector2(1.5, 0.0))
	_check(_flying.nails().count() == 3 and _near(_flying.nails().at(1).length(), _areas[0].size, 0.01), "medusa: tre sul bordo dell'onda", _flying.nails().count())
	await _clear_all()
	# Il colore dice cosa ha mangiato.
	var effects: AttackEffects = _game.get_node("AttackEffects")
	await _attacks(JELLY, [], 0.1, Vector2(1.5, 0.0))
	_check(effects.color_of(_areas[0].attack) == _squad.monsters[JELLY].primary_type.color, "senza frutti l'onda ha il colore della medusa")
	await _attacks(JELLY, ["pomodorosso", "doppianana"], 0.5, Vector2(1.5, 0.0))
	_check(_areas.size() == 2 and _areas.all(func(area: Dictionary) -> bool: return effects.color_of(area.attack) == FIRE.color), "Pomodorosso: le sue onde sono di fuoco", _areas.size())
	await _clear_all()
	_fire(["pomodorosso", "doppianana"], JELLY_SHOT)
	_check(_flying._shots.slice(0, 2).all(func(one: FruitShots.Shot) -> bool: return one.row == CONFIG.ramps.row_of(FIRE.color)), "e così quelle che volano")
	await _clear_all()
	# Quanto punge.
	_fire(["fichiodi"], FERRET_SHOT)
	await _landed()
	var on_it: int = _place(_flying.nails().at(0))
	await _until(func() -> bool: return _flying.nails().count() == 0, 400)
	_check(_near(_lost(on_it), 10.0 * 0.3 * 8.0, 3.1), "un chiodo punge ogni mezzo secondo per quattro secondi", _lost(on_it))
	await _clear_all()
	for n: int in CONFIG.nails_max + 1:
		_fire(["fichiodi"], FERRET_SHOT, Vector2(0.0, n * 0.1))
	await _landed()
	_check(_flying.nails().count() == CONFIG.nails_max and not range(_flying.nails().count()).any(func(k: int) -> bool: return is_zero_approx(_flying.nails().at(k).y)), "al sessantunesimo il primo sparisce", _flying.nails().count())
	await _clear_all()
	_squad.process_mode = Node.PROCESS_MODE_INHERIT


# I pezzi di un raggio si toccano: niente buchi fra uno e l'altro. Il pezzo disegnato è lungo
# un'unità, il resto del foglio è vuoto.
func _test_ribbon() -> void:
	for sheet: VfxSheet in [FERRET_SHOT.beam_sheet, (load("res://data/base_shots/lemure.tres") as BaseShotData).beam_sheet]:
		var view: FruitShots.View = _flying._views[sheet]
		view.count = 0
		_flying.draw_ribbon(sheet, PackedVector2Array([Vector2.ZERO, Vector2(0.6, 0.0), Vector2(1.2, 0.0)]), 0.6, 0)
		var x: Vector3 = Vector3(view.buffer[0], view.buffer[4], view.buffer[8])
		var drawn: float = x.length() * sheet.pixels_per_unit / sheet.frame_size.x
		_check(view.count == 2 and _near(drawn, 0.6, 0.01), "i pezzi del raggio si toccano", [view.count, drawn])
		view.count = 0


func _test_raggio() -> void:
	_test_ribbon()
	_listen()
	var beams: FruitBeams = _flying.beams()
	for monster: int in 3:
		var name: String = _squad.monsters[monster].display_name
		# Medusa: sei onde, e tre passaggi del raggio (uno ogni tre secondi).
		var seconds: float = 8.5 if monster == JELLY else 9.1
		await _attacks(monster, [], seconds, Vector2(1.6, 0.0))
		var usual: float = _lost(0) / seconds
		_squad._heartbeat[BIRD] = 0.0
		await _attacks(monster, ["susinferno"], seconds, Vector2(1.6, 0.0), false)
		_check(beams.is_lit(monster) and _areas.is_empty() and _needles.is_empty() and _volleys.is_empty(), "%s con Susinferno: un raggio al posto dei colpi" % name, [beams.is_lit(monster), _areas.size()])
		_check(_near(_lost(0) / seconds / usual, 1.25, 0.16), "%s: nello stesso tempo fa 1,25 volte il danno di sempre" % name, _lost(0) / seconds / usual)
		await _attacks(monster, ["susinferno"], 0.6, Vector2(30.0, 0.0), false)
		_check(not beams.is_lit(monster), "%s: senza nemici a tiro è spento" % name)
	await _attacks(FERRET, ["susinferno", "orbitangerino"], 0.4, Vector2(1.8, 0.0), false)
	var line: PackedVector2Array = beams.lines(FERRET)[0]
	_check(Array(line).all(func(p: Vector2) -> bool: return _near(p.length(), 1.8, 0.01)) and line[0].distance_to(line[-1]) < 0.1, "con Orbitangerino è un cerchio attorno al mostro", line)
	await _attacks(FERRET, ["susinferno", "boomerancia"], 0.4, Vector2(3.0, 0.0), false)
	line = beams.lines(FERRET)[0]
	_check(line[0].distance_to(line[-1]) < 0.1 and line[line.size() / 2].length() > 3.5, "con Boomerancia finisce dove comincia", line)
	_squad._ardor[FERRET] = 0.0
	await _attacks(FERRET, ["susinferno", "boomerancia"], 0.3, Vector2(1.6, 0.0), false)
	var hit: float = _lost(0)
	_squad._ardor[FERRET] = 0.0
	await _attacks(FERRET, ["susinferno"], 0.3, Vector2(1.6, 0.0), false)
	_check(_near(hit, _lost(0), 0.01), "dove si incrocia prende lo stesso una volta a scatto", [hit, _lost(0)])
	await _attacks(FERRET, ["susinferno", "doppianana"], 0.4, Vector2(3.0, 0.0), false)
	var pair: Array = beams.lines(FERRET)
	_check(pair.size() == 2 and pair[0][3].distance_to(pair[1][3]) > FERRET_SHOT.beam_width, "con Doppianana sono due, affiancati", pair.size())
	_squad._ardor[FERRET] = 0.0
	await _attacks(FERRET, ["doppianana"], 3.0, Vector2(1.6, 0.0))
	var stabs: float = _squad._ardor[FERRET]
	_squad._ardor[FERRET] = 0.0
	await _attacks(FERRET, ["susinferno", "doppianana"], 3.0, Vector2(1.6, 0.0), false)
	_check(_near(_squad._ardor[FERRET], stabs, 0.51), "l'ardore col raggio sale come con le stoccate", [_squad._ardor[FERRET], stabs])
	# Quello della medusa gira, e tocca un nemico solo una volta ogni tre secondi.
	_squad.empty_fruits(JELLY)
	var most: Array[int] = [0]
	for place: float in [0.5, 2.5, 4.5] as Array[float]:
		await _attacks(JELLY, ["susinferno", "uvalanga"], 0.0, Vector2.from_angle(place) * 1.6, false)
		var split: bool = false
		for n: int in 20:
			await _keep(JELLY, 0.17)
			split = split or _flying.active_count() > 0
		most[0] += 1 if split else 0
	_check(most[0] == 3, "medusa: il suo raggio si divide ogni volta che tocca qualcuno", most[0])
	# Mangiato a raggio acceso.
	_squad.empty_fruits(FERRET)
	_squad.eat(FERRET, _fruit("susinferno"))
	await _keep(FERRET, 0.5)
	_squad.eat(FERRET, _fruit("doppianana"))
	await _keep(FERRET, 0.5)
	_check(beams.lines(FERRET).size() == 2, "un frutto mangiato a raggio acceso vale da subito", beams.lines(FERRET).size())
	_squad.on_monster_knocked_out(FERRET)
	_squad._fruits.advance(1.0 / 60.0)
	_check(not beams.is_lit(FERRET), "se cade il raggio si spegne subito")
	_squad.on_monster_revived(FERRET, false)
	_grown(1)
	await _attacks(FERRET, ["susinferno", "uvalanga", "fichiodi"], 1.2, Vector2(1.6, 0.0), false)
	_check(_flying.active_count() >= 3 and _flying.nails().count() >= 1, "il raggio si divide e lascia chiodi in punta", [_flying.active_count(), _flying.nails().count()])
	_squad.empty_fruits(FERRET)
	_squad._fruits.advance(1.0 / 60.0)
	_check(not beams.is_lit(FERRET), "a digiuno il raggio finisce")
	_grown(0)
	await _clear_all()
	_squad.process_mode = Node.PROCESS_MODE_INHERIT


# Il pannello F5, coi tasti veri.
func _test_pannello() -> void:
	var panel: FruitPanel = _game.get_node("FruitPanel")
	var board: Control = panel.get_node("Board")
	var out: AllOutSystem = _game.get_node("AllOutSystem")
	for monster: int in 3:
		_squad.empty_fruits(monster)
	_check(not board.visible and not panel.is_open(), "parte nascosto")
	await _key(KEY_1)
	_check(_squad._fruits.recipe(FERRET) == null, "chiuso, 1 non dà niente")
	await _key(KEY_F5)
	var before: float = _game_clock()
	await _frames(5)
	_check(board.visible and _game_clock() > before, "F5 lo apre, e il gioco va avanti")
	await _key(KEY_1)
	_check(_squad._fruits.recipe(FERRET).copies == 2 and _squad._fruits.recipe(JELLY) == null, "1 dà la Doppianana al primo", panel.said())
	await _key(KEY_1)
	_check(_squad._fruits.recipe(FERRET).copies == 4 and panel.said().contains("maturo"), "di nuovo 1: è matura", panel.said())
	await _key(KEY_1)
	_check(panel.said().contains("già"), "la terza no, e dice perché", panel.said())
	await _key(KEY_E)
	await _key(KEY_Q)
	await _key(KEY_Q)
	await _key(KEY_1)
	_check(_squad._fruits.recipe(JELLY).roads.size() == 1, "E passa al secondo, Q volta pagina: alla terza 1 è Boomerancia", panel.said())
	await _key(KEY_8)
	_check(_squad._fruits._eaten[JELLY].size() == 1, "un tasto senza frutto non fa niente", _squad._fruits._eaten[JELLY].size())
	await _key(KEY_Q)
	await _key(KEY_5)
	await _key(KEY_Q)
	await _key(KEY_1)
	_check(_squad._fruits.recipe(JELLY).pips == 3 and _squad._fruits.recipe(JELLY).states.is_empty() and panel.said() == FruitPanel.FULL, "a posti pieni lo dice", panel.said())
	for n: int in panel.page_count() - 4:
		await _key(KEY_Q)
	_check(panel.shown()[0] == _fruit("doppianana"), "dopo l'ultima pagina torna la prima", panel.shown()[0].display_name)
	var pages: Dictionary[int, int] = {}
	for fruit: FruitData in CONFIG.fruits:
		pages[fruit.page] = pages.get(fruit.page, 0) + 1
	_check(pages.size() == panel.page_count() and pages.values().max() <= 9 and pages.size() <= FruitPanel.PAGES.size(), "ogni frutto sta in una pagina, al più nove per pagina", pages)
	var widest: float = 0.0
	for fruit: FruitData in CONFIG.fruits:
		var over: float = maxf(ElectricUi.body_font().get_string_size(fruit.horde_text, 0, -1, FruitPanel.TEXT).x - (FruitPanel.PLAY_COLUMN - 268.0), ElectricUi.body_font().get_string_size(fruit.duel_text, 0, -1, FruitPanel.TEXT).x - (FruitPanel.DUEL_COLUMN - 268.0))
		if over > 0.0:
			print("troppo lunga di %d: %s" % [over, fruit.display_name])
		widest = maxf(widest, over)
	_check(widest <= 0.0, "le frasi stanno nella loro colonna", widest)
	# Le foto: solo quelle della pagina aperta, e chi non ha il modello resta col nome e basta.
	_check(panel.photos().size() == panel.shown().size() and panel.photos()[0] == _fruit("doppianana").photo() and panel.photos()[0] != null, "accanto al nome c'è la foto", panel.photos())
	_check(range(panel.shown().size()).all(func(k: int) -> bool: return (panel.photos()[k] == null) == (panel.shown()[k].look == &"")), "chi non ha ancora il modello ha solo il nome")
	await _key(KEY_F5)
	_check(panel.photos().is_empty(), "chiuso, le foto si lasciano andare")
	await _key(KEY_F5)
	await _photo("pannello")
	_health.set_process(true)
	out.charge = out.config.charge_max
	_place(_at(JELLY) + Vector2(3.0, 0.0))
	await _key(KEY_Q)
	_check(out.charge >= out.config.charge_max, "Q non lancia l'All-Out")
	out.charge = 0.0
	_health.set_process(false)
	await _key(KEY_X)
	_check(_squad._fruits.recipe(JELLY) == null, "X lo svuota")
	var newcomer: MonsterData = _squad.monsters[JELLY].duplicate()
	newcomer.base_shot = null
	panel.on_monster_replaced(JELLY, newcomer, 1, null)
	await _key(KEY_1)
	_check(panel.said() == FruitPanel.NOT_YET, "chi non ha la scheda del suo colpo non mangia, e lo dice", panel.said())
	panel.on_monster_replaced(JELLY, _squad.monsters[JELLY], 1, null)
	await _open_focus()
	_check(not board.visible, "nel Focus sparisce")
	await _key(KEY_1)
	_check(_squad._fruits.recipe(JELLY) == null, "e i tasti sono del Focus")
	await _press(&"focus")
	await _until(func() -> bool: return board.visible, 300)
	_check(board.visible, "chiuso il Focus torna")
	await _key(KEY_F5)
	_check(not board.visible, "F5 lo chiude")
	_squad.empty_fruits(FERRET)
	await _clear_all()


# Nel duello di prova (tasto B): gli stessi tasti, e il frutto vale dal colpo dopo.
func _test_duello() -> void:
	# Si disegna solo per la foto (vuole --fixed-fps).
	RenderingServer.render_loop_enabled = false
	var scene: Node = (load("res://scenes/tests/test_boss_duel.tscn") as PackedScene).instantiate()
	add_child(scene)
	var duel: DuelSystem = scene.find_child("DuelSystem", true, false)
	var hud: DuelHud = scene.find_child("DuelHud", true, false)
	var panel: FruitPanel = scene.get("_panel")
	for n: int in 1500:
		if duel._state == DuelSystem._State.CHOOSING and not hud.state.damages.is_empty():
			break
		await get_tree().process_frame
	await _steps(30)
	while duel._setup.fighters[panel._who].monster.base_shot == null and panel._who < duel._setup.fighters.size() - 1:
		panel._who += 1
	var who: int = panel._who
	var able: bool = duel._setup.fighters[who].monster.base_shot != null
	var usual: int = duel._choice_damage(duel._setup.fighters[who], 0) if who == duel._actor else 0
	await _key(KEY_1)
	_check(duel._state == DuelSystem._State.CHOOSING and duel._setup.fighters[who].fruits.is_empty(), "chiuso, 1 resta del menu")
	await _key(KEY_ESCAPE)
	await _key(KEY_F5)
	_check(panel.get_node("Board").visible, "F5 lo apre anche nel duello")
	await _key(KEY_1)
	_check(able and duel._setup.fighters[who].fruits.size() == 1, "1 dà la Doppianana a %s" % duel._setup.fighters[who].monster.display_name, panel.said())
	duel._actor = who
	_check(duel._choice_damage(duel._setup.fighters[who], 0) > usual, "e il colpo dopo fa già di più", [usual, duel._choice_damage(duel._setup.fighters[who], 0)])
	if not _shots.is_empty():
		RenderingServer.render_loop_enabled = true
		await _steps(5)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/pannello_duello.jpg" % _shots, 0.88)
		RenderingServer.render_loop_enabled = false
	await _key(KEY_X)
	_check(duel._setup.fighters[who].fruits.is_empty(), "X lo svuota")
	# Dopo un cambio il pannello parla di chi è entrato, e chi esce si tiene il suo.
	await _key(KEY_1)
	var leaver: DuelFighter = duel._setup.fighters[who]
	var comer: DuelFighter = duel._setup.reserve[0]
	duel._bench.swap(who, 0)
	duel.fighter_swapped.emit(who, duel._setup.fighters[who], duel._setup.fighters[who].stage)
	await _steps(2)
	_check(panel._monsters[who] == comer.monster and panel._who == who and panel._of(who).is_empty(), "dopo un cambio il pannello mostra chi è entrato", panel._monsters[who].display_name)
	await _key(KEY_1)
	_check(comer.fruits.size() == (1 if comer.monster.base_shot != null else 0) and leaver.fruits.size() == 1, "e il frutto va a lui, se può mangiarlo", [comer.fruits.size(), leaver.fruits.size(), panel.said()])
	scene.queue_free()
	await _steps(5)


# Un orologio che va solo se il gioco va.
func _game_clock() -> float:
	return _flying._anim_time


# Ogni gruppo da uno a tre frutti, normali e maturi, sui tre mostri in mezzo alla folla.
# Niente esperienza né obiettivi: un'evoluzione o una mossa nuova fermerebbero il gioco a metà.
func _nothing_stops() -> void:
	for system: String in ["MovesSystem", "MonsterLevels", "EvolutionSystem", "TimeSystem"]:
		_cut_links_to(_game.get_node(system))


func _test_tutte() -> void:
	_listen()
	var part: PackedStringArray = "1/1".split("/")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--part="):
			part = arg.trim_prefix("--part=").split("/")
	_grown(1)
	_nothing_stops()
	var groups: Array[Array] = _groups()
	var bad: Array[String] = []
	var most: int = 0
	var worst: Array = []
	var lost: Array[String] = []
	for g: int in groups.size():
		if g % int(part[1]) != int(part[0]) - 1:
			continue
		for ripe: String in ["", "*"]:
			var names: Array = groups[g].map(func(name: String) -> String: return name + ripe)
			_crowd(60)
			for monster: int in 3:
				_squad.empty_fruits(monster)
				for name: String in names:
					for n: int in 2 if ripe != "" else 1:
						_squad.eat(monster, _fruit(name.trim_suffix("*")))
				_squad._attack_timer[monster] = 0.0
				_squad._hits_left[monster] = 0
			_flying.clear()
			var before: Array = Array(_horde._hp.slice(0, _horde._count))
			var drawn: PackedInt32Array = [0, 0, 0]
			var hurt: int = 0
			# Un secondo e mezzo; chi è grosso, lento e prima sta in guardia (Cocomerone e Avvocado) ci mette di più.
			for n: int in 180:
				hurt = range(before.size()).filter(func(i: int) -> bool: return _horde._hp[i] < before[i]).size() if n >= 90 else 0
				if hurt > 0:
					break
				var seen: PackedVector2Array = PackedVector2Array()
				for monster: int in 3:
					seen.append(_turn(monster, _stroll(monster, n)))
				_squad._fruits.advance(1.0 / 60.0)
				_flying.on_monster_positions_changed(seen)
				await get_tree().process_frame
				drawn[0] = maxi(drawn[0], _flying._views.values().reduce(func(sum: int, view: FruitShots.View) -> int: return sum + view.count, 0))
				if lost.size() < 6 and _flying._shots.slice(0, _flying.active_count()).any(func(one: FruitShots.Shot) -> bool: return not one.at.is_finite()):
					lost.append("+".join(names))
				if _flying.active_count() > most:
					most = _flying.active_count()
					worst = names
			hurt = range(before.size()).filter(func(i: int) -> bool: return _horde._hp[i] < before[i]).size()
			# (Dalla Macedonia può uscire uno che non fa volare niente.)
			var flies: bool = names.any(func(name: String) -> bool: return _fruit(name.trim_suffix("*")).normal.draws == 0 and _fruit(name.trim_suffix("*")).normal.wall_width == 0.0 and not _fruit(name.trim_suffix("*")).part in [FruitData.Part.COUNT, FruitData.Part.BUILD, FruitData.Part.TOUCH, FruitData.Part.STATE])
			if hurt == 0 or (drawn[0] == 0 and flies):
				bad.append("%s: colpiti %d, disegnati %d" % [names, hurt, drawn[0]])
			if _flying._sim_speed == 0.0:
				bad.append("%s: il gioco si è fermato" % [names])
				break
			if _errors.count > 0:
				bad.append("%s: %s" % [names, _errors.told()])
				break
	for monster: int in 3:
		_squad.empty_fruits(monster)
	_squad._fruits.advance(1.0 / 60.0)
	var left: int = 0
	while _flying.active_count() > 0 and left < 2400:
		left += 1
		_owner_at(Vector2.ZERO)
		await get_tree().process_frame
	_check(lost.is_empty(), "nessun colpo si perde per strada", lost)
	print("PEGGIORE %d %s" % [most, "+".join(worst)])
	_check(bad.is_empty(), "ogni combinazione colpisce qualcuno e si vede (al più %d colpi in volo)" % most, bad.slice(0, 6))
	_check(left < 2400, "finiti gli attacchi il gruppo si svuota", "" if _flying.active_count() == 0 else [_first().travelled, _first().length, _first().asked, _first().speed, _first().is_over])
	await _clear_all()
	_squad.process_mode = Node.PROCESS_MODE_INHERIT


# Da qui in poi system non sente più niente.
func _cut_links_to(system: Node) -> void:
	for link: Dictionary in system.get_incoming_connections():
		(link["signal"] as Signal).disconnect(link["callable"])


# Chi lascia una scia deve camminare: in tondo. Gli altri stanno fermi.
func _stroll(monster: int, n: int) -> Vector2:
	return Vector2.from_angle(n * 0.05) * 1.3 if _squad.monsters[monster].base_attack_kind == MonsterData.BaseAttack.TRAIL else Vector2.ZERO


# I tre che si provano, tutti allo stadio che tiene tre frutti.
func _grown(stage: int) -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--crew=") or arg.begins_with("--squad="):
			var crew: PackedStringArray = CREWS[int(arg.trim_prefix("--crew=")) - 1].split(",", false) if arg.begins_with("--crew=") else arg.trim_prefix("--squad=").split(",")
			for monster: int in crew.size():
				_squad.replace_monster(monster, load("res://data/monsters/%s.tres" % crew[monster]), 1, null)
			_listen()
	for monster: int in 3:
		_squad._arriving[monster] = 0
		_squad.set_stage(monster, stage)
		_squad._world_positions[monster] = Vector2.ZERO


## Lasciano uno stato e basta: nelle terne vale per tutti il Pomodorosso.
const ONLY_STATES: PackedStringArray = ["languria", "fiacco_india", "albiscossa", "limalimone", "melamarcia"]


# Uno, tutte le coppie, e una terna su sei (--seed=1..3 dice quali).
func _groups() -> Array[Array]:
	var seed_of: int = 1
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			seed_of = int(arg.trim_prefix("--seed="))
	var names: Array = CONFIG.fruits.map(func(fruit: FruitData) -> String: return fruit.resource_path.get_file().get_basename())
	var made: Array[Array] = []
	for a: int in names.size():
		made.append([names[a]])
		for b: int in range(a + 1, names.size()):
			made.append([names[a], names[b]])
			for c: int in range(b + 1, names.size()):
				if (a + b + c) % 6 == seed_of % 6 and not [names[a], names[b], names[c]].any(func(name: String) -> bool: return ONLY_STATES.has(name)):
					made.append([names[a], names[b], names[c]])
	# Le due strade valgono nell'ordine in cui si mangiano.
	for group: Array in made.duplicate():
		if group.has("boomerancia") and group.has("orbitangerino"):
			var other: Array = group.duplicate()
			other.reverse()
			made.append(other)
	return made


# La folla: count nemici sparsi attorno ai mostri, sempre negli stessi posti.
func _crowd(count: int) -> void:
	while _horde._count < count:
		var n: int = _horde._count
		_place(Vector2.from_angle(n * 2.4) * (1.2 + 0.35 * sqrt(n) * 1.8), LIFE * 10.0)


# Quanto costa: la partita con 300 nemici, prima senza frutti e poi coi peggiori.
func _test_peso() -> void:
	_listen()
	_grown(1)
	var sets: Array = [[], ["doppianana*", "uvalanga*", "boomerancia*"], ["susinferno*", "doppianana*", "uvalanga*"], ["doppianana*", "uvalanga*", "fichiodi*"],
		["kumquattro*", "dattilografo*", "uvalanga*"], ["kumquattro*", "pompelmotore*", "uvalanga*"], ["kumquattro*", "trottoliva*", "fantasmango*"], ["pesca_grossa*", "kumquattro*", "uvalanga*"], ["susinferno*", "kumquattro*", "trottoliva*"], ["susinferno*", "kumquattro*", "pesca_grossa*"],
		["melagranata*", "lamponembo*", "kumquattro*"], ["semelone*", "lamponembo*", "melagranata*"], ["succhiamora*", "uvalanga*", "corazzucca*"], ["susinferno*", "lamponembo*", "semelone*"],
		["melontano*", "kumquattro*", "uvalanga*"], ["melontano*", "susinferno*", "kumquattro*"], ["camamelonte*", "kumquattro*", "fantasmango*"], ["camamelonte*", "melontano*", "uvalanga*"], ["macedonia*", "kumquattro*", "uvalanga*"]]
	# --half=0|1: solo le prime cinque, o le altre.
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--half="):
			sets = [[]] + (sets.slice(1, 5) if arg.ends_with("0") else sets.slice(5))
		# --meal=a*+b*: solo quello.
		if arg.begins_with("--meal="):
			sets = [[], Array(arg.trim_prefix("--meal=").split("+"))]
	var plain: float = 0.0
	for names: Array in sets:
		_crowd(300)  # tutta intera ogni volta: chi viene prima la sfoltisce
		for monster: int in 3:
			_squad.empty_fruits(monster)
			for name: String in names:
				for n: int in 2:
					_squad.eat(monster, _fruit(name.trim_suffix("*")))
			_squad._attack_timer[monster] = 0.0
		_flying.clear()
		var spent: float = 0.0
		var most: int = 0
		for n: int in 600:
			_owner_at(Vector2.ZERO)
			var from: int = Time.get_ticks_usec()
			for monster: int in 3:
				_turn(monster, _stroll(monster, n))
			_squad._fruits.advance(1.0 / 60.0)
			_flying._process(1.0 / 60.0)
			spent += Time.get_ticks_usec() - from
			most = maxi(most, _flying.active_count())
			_flying.set_process(false)
			if n % 4 == 0:
				await get_tree().process_frame
		spent /= 600.0 * 1000.0
		if names.is_empty():
			plain = spent
		print("PESO %s: %.2f ms a fotogramma, al più %d colpi" % [", ".join(names) if not names.is_empty() else "senza frutti", spent, most])
		if not names.is_empty():
			_check(spent - plain < 3.0, "costa meno di 3 ms (%.2f)" % (spent - plain), names)
	_flying.set_process(true)
	for monster: int in 3:
		_squad.empty_fruits(monster)
	await _clear_all()
	_squad.process_mode = Node.PROCESS_MODE_INHERIT


## La classifica: chi attacca, quanti nemici, con quanta vita e per quanti secondi.
var _ranked: PackedStringArray = ["furetto_mascherato", "tartaruga_cyborg", "colibri_vortice"]
const RANK_CROWD: int = 150
const RANK_LIFE: float = 22.0
const RANK_SECONDS: float = 20.0
## Chi rende meno di così, rispetto a nessun frutto, peggiora l'attacco. Chi trattiene i nemici ne
## lascia arrivare meno a portata: è quello che deve fare.
const RANK_LEAST: float = 0.9
const RANK_LEAST_HOLDS: float = 0.6


# Quanto rende ogni frutto da solo: la stessa folla che arriva, un mostro solo che attacca.
func _test_classifica() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--ranked="):
			_ranked = arg.trim_prefix("--ranked=").split(",")
	for monster: int in 3:
		if _squad.monsters[monster] != load("res://data/monsters/%s.tres" % _ranked[monster]):
			_squad.replace_monster(monster, load("res://data/monsters/%s.tres" % _ranked[monster]), 1, null)
	_listen()
	_grown(1)
	_nothing_stops()
	var beaten: Array[int] = [0]
	_horde.enemies_defeated_by.connect(func(sources: PackedInt32Array, _a: Array[TechniqueData], _b: Array[EnemyData], _c: PackedByteArray, _d: PackedByteArray, _e: PackedVector2Array) -> void: beaten[0] += sources.size())
	var cases: Array[Array] = []
	var wanted: PackedStringArray = []
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--of="):
			wanted = arg.trim_prefix("--of=").split(",")
	for monster: int in 3:
		for fruit: FruitData in CONFIG.fruits:
			if not wanted.is_empty() and not wanted.has(fruit.resource_path.get_file().get_basename()):
				continue
			for ripe: String in ["", "*"]:
				cases.append([monster, fruit.resource_path.get_file().get_basename() + ripe])
	var part: PackedStringArray = ["1", "1"]
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--part="):
			part = arg.trim_prefix("--part=").split("/")
	var plain: Dictionary[int, float] = {}
	for k: int in range(part[0].to_int() - 1, cases.size(), part[1].to_int()):
		var monster: int = cases[k][0]
		if not plain.has(monster):
			plain[monster] = (await _yield(monster, "", beaten)).x
		var made: Vector2 = await _yield(monster, cases[k][1], beaten)
		print("RESA %s %s %.2f %.1f" % [_ranked[monster], cases[k][1], made.x / plain[monster], made.y])
		var fruit: FruitData = _fruit((cases[k][1] as String).trim_suffix("*"))
		# Chi rallenta (lo stato dell'Acqua) fa lo stesso.
		var holds: bool = fruit.hold != FruitData.Hold.NONE or fruit.normal.wall_width > 0.0 or (fruit.state != null and fruit.state.resource_path.ends_with("water.tres"))
		_check(made.x >= plain[monster] * (RANK_LEAST_HOLDS if holds else RANK_LEAST), "%s con %s non peggiora" % [_ranked[monster], cases[k][1]], made.x / plain[monster])
	await _clear_all()


# Danno vero e nemici battuti al secondo.
func _yield(monster: int, name: String, beaten: Array[int]) -> Vector2:
	seed(11)
	_flying.clear()
	await _clear()
	for other: int in 3:
		_squad.empty_fruits(other)
		_squad._attack_timer[other] = 0.0
	for n: int in (0 if name.is_empty() else (2 if name.ends_with("*") else 1)):
		_squad.eat(monster, _fruit(name.trim_suffix("*")))
	while _horde._count < RANK_CROWD:
		_come(4.0, 16.0)
	beaten[0] = 0
	for n: int in roundi(RANK_SECONDS * 60.0):
		_tamer.on_heal_requested(1.0)
		_owner_at(_turn(monster, _stroll(monster, n)))
		_squad._fruits.advance(1.0 / 60.0)
		while _horde._count < RANK_CROWD:
			_come(12.0, 16.0)
		await get_tree().process_frame
	var hurt: float = beaten[0] * RANK_LIFE
	for i: int in _horde._count:
		hurt += RANK_LIFE - maxf(_horde._hp[i], 0.0)
	return Vector2(hurt, beaten[0]) / RANK_SECONDS


func _come(from: float, to: float) -> void:
	var at: Vector2 = Vector2.from_angle(randf() * TAU) * randf_range(from, to)
	_horde.spawn(1, 0)
	var i: int = _horde._count - 1
	_horde._pos[i] = at
	_horde._hp[i] = RANK_LIFE


# Il mostro, fermo in (0, 0) coi frutti names, attacca per tanti secondi chi sta in at; poi si
# aspetta che i colpi finiscano. L'orda resta com'è finita, per guardarla.
# wait falso: si guarda subito, coi colpi ancora in aria.
func _attacks(monster: int, names: Array, seconds: float, at: Vector2 = Vector2(1.0, 0.0), wait: bool = true) -> void:
	await _clear_all()
	_squad.empty_fruits(monster)
	for name: String in names:
		for n: int in 2 if name.ends_with("*") else 1:
			_squad.eat(monster, _fruit(name.trim_suffix("*")))
	_place(at)
	await _steps(2)
	_areas.clear()
	_needles.clear()
	_volleys.clear()
	_sounded = 0
	_squad._hits_left[monster] = 0
	_squad._arriving[monster] = 0  # appena cambiato è ancora in arrivo, e chi salta starebbe fermo
	_squad._attack_timer[monster] = 0.0
	_squad._lobs.clear()
	_squad._charges.reset(monster)
	_squad._fruits._held.clear()
	_squad._ardor[FERRET] = 0.0
	_squad._heartbeat[BIRD] = 0.0
	await _keep(monster, seconds)
	while wait and _flying.active_count() > 0:
		await get_tree().process_frame
	if wait:
		await _steps(2)


# Tanti secondi di attacchi base del solo mostro monster.
func _keep(monster: int, seconds: float) -> void:
	for n: int in roundi(seconds * 60.0):
		_clock = n / 60.0
		var seen: Vector2 = _turn(monster, Vector2.ZERO)
		_squad._fruits.advance(1.0 / 60.0)
		_owner_at(seen)
		await get_tree().process_frame


# La Squadra è ferma: qui va avanti il pezzo di chi ne ha uno (figli, scie, sassi, buchi…), e chi
# attraversa o salta si vede dove lo porta il suo.
func _piece_turn(monster: int, place: Vector2, delta: float) -> Vector2:
	const Base := MonsterData.BaseAttack
	var kind: MonsterData.BaseAttack = _squad.monsters[monster].base_attack_kind
	var pieces: Dictionary[int, Object] = {Base.HEADER: _squad._streak, Base.JAB: _squad._bubbles, Base.KICK: _squad._stones, Base.SPINES: _squad._decoy,
		Base.CHILD: _squad._kids, Base.CROSSING: _squad._wakes, Base.WIRE: _squad._wires, Base.STAB: _squad._holes, Base.STOOP: _squad._pouch, Base.NET: _squad._bell,
		Base.PELLET: _squad._castle, Base.HOP: _squad._hopper, Base.SLAP: _squad._poles, Base.HUG: _squad._mouths}
	if pieces.has(kind):
		pieces[kind].advance(delta)
	if kind == Base.CROSSING:
		place = _squad._tamer_pos + _squad._wakes.fly(monster, _squad.monsters[monster], delta)
		_squad._offsets[monster] = place - _squad._tamer_pos
	elif _squad._hopper.is_up(monster):
		place = _squad._hopper.place_of(monster)
	return place


# Un fotogramma del mostro monster, il cui posto è place: risponde dove si vede. Chi corre addosso ai
# nemici (montone, pipistrello) va e torna da lì.
func _turn(monster: int, place: Vector2, delta: float = 1.0 / 60.0) -> Vector2:
	place = _piece_turn(monster, place, delta)
	_squad._charges.rest(monster)
	var seen: Vector2 = _squad._charges.shown(monster, place, delta)
	_squad._world_positions[monster] = seen
	_squad._update_base_attack(monster, _squad.monsters[monster], seen, delta)
	_squad._lobs.advance(delta)
	return seen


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
