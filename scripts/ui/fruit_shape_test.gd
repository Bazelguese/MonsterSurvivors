class_name FruitShapeTest
extends FruitAttacksTest
## I frutti del passo F3a (docs/superpowers/plans/2026-12-28-frutti-f3-*.md): quanti colpi e come
## stanno, fantasmi e compagni, ritmo e misura, le cinque strade nuove.
## Scena: scenes/tests/test_fruit_shape.tscn. Dopo "--": --quit-at-end, --only=<gruppi>.
## Va lanciata con --headless --fixed-fps 60.

const SHAPE: PackedStringArray = ["quanti", "ospiti", "ritmo", "strade", "misti"]
const TALPA_SHOT: BaseShotData = preload("res://data/base_shots/talpa_geode.tres")


func _all_groups() -> PackedStringArray:
	return SHAPE


# I gradi e i passi di lato di ogni copia, in fila.
func _turns(names: Array) -> Array:
	return _recipe(names).arrange().map(func(copy: FruitRecipe.Copy) -> int: return roundi(rad_to_deg(copy.turn)))


func _sides(names: Array) -> Array:
	return _recipe(names).arrange().map(func(copy: FruitRecipe.Copy) -> float: return snappedf(copy.side + copy.aside, 0.01))


func _sorted(values: Array) -> Array:
	values.sort()
	return values


func _heading(one: Dictionary) -> int:
	return posmod(roundi(rad_to_deg((one.b - one.a).angle())), 360)


func _test_quanti() -> void:
	_same(_turns(["ventananas"])[0], 0, "Ventananas: quello vero sta in mezzo")
	_same(_sorted(_turns(["ventananas"])), [-20, 0, 20], "gli altri due a 20 gradi")
	_same(_sorted(_turns(["ventananas*"])), [-35, -18, 0, 18, 35], "matura: cinque in 70 gradi")
	_same(_sorted(_turns(["kumquattro"])), [0, 90, 180, 270], "Kumquattro: uno per lato")
	_same(_turns(["kumquattro*"]).size(), 8, "maturo: otto")
	_same(_sides(["doppianana"]), [-0.5, 0.5], "Doppianana: come prima, due di lato")
	_same(_sorted(_turns(["doppianana", "ventananas"])), [-20, -20, 0, 0, 20, 20], "con Ventananas: tre coppie")
	_same(_sorted(_sides(["ciliegemelle"])), [-0.9, 0.9], "Ciliegemelle: due, larghe")
	var tied: Array[FruitRecipe.Copy] = _recipe(["ciliegemelle", "doppianana"]).arrange()
	_check(tied.size() == 4 and range(4).all(func(k: int) -> bool: return tied[tied[k].tied_to].tied_to == k), "con Doppianana: due coppie, ognuna col suo picciolo", tied.map(func(copy: FruitRecipe.Copy) -> int: return copy.tied_to))
	var seen: Dictionary[int, bool] = {}
	for n: int in 500:
		seen[_recipe(["mirtilotto"]).arrange().size()] = true
	_same(_sorted(seen.keys()), [1, 2, 3, 4, 5], "Mirtilotto: da uno a cinque, e nient'altro")
	_grandchildren()
	_listen()
	await _spots()
	await _stems()
	await _waves()
	await _fan_beams()
	for monster: int in 3:
		_squad.empty_fruits(monster)
	await _clear_all()
	_squad.process_mode = Node.PROCESS_MODE_INHERIT


# Una copia non rifà quello che ha fatto lei, né chi l'ha fatta.
func _grandchildren() -> void:
	var pip: FruitRecipe = _recipe(["uvalanga", "ventananas", "pomodorosso"]).for_pip()
	_check(pip.pips == 0 and pip.arrange().size() == 1 and pip.states.size() == 1, "un acino è uno solo, non si divide, e brucia")
	var bloom: FruitRecipe = pip.for_pip(FruitRecipe.Maker.SEED)
	_check(bloom.spent.has(FruitRecipe.Maker.PIPS) and bloom.spent.has(FruitRecipe.Maker.SEED), "quello che nasce da un acino ricorda anche cosa ha fatto l'acino", bloom.spent)


# Sul posto il gesto gira attorno al mostro.
func _spots() -> void:
	await _attacks(FERRET, ["kumquattro"], 0.3)
	_same(_sorted(_areas.map(_heading)), [0, 90, 180, 270], "il furetto stocca in quattro versi")
	_same(_areas.map(func(one: Dictionary) -> float: return one.attack.elite_multiplier), [1.0, 0.35, 0.35, 0.35], "una sola è quella vera")
	_squad.replace_monster(FERRET, load("res://data/monsters/talpa_geode.tres"), 1, null)
	_listen()
	await _attacks(FERRET, ["ventananas"], 0.5, Vector2(4.0, 0.0))
	_same(_sorted(_areas.map(func(one: Dictionary) -> int: return roundi(rad_to_deg(one.b.angle())))), [-20, 0, 20], "la talpa fa uscire tre spuntoni a ventaglio")
	_check(_areas.all(func(one: Dictionary) -> bool: return _near(one.b.length(), 4.0, 0.01)), "alla stessa distanza", _areas.map(func(one: Dictionary) -> float: return one.b.length()))
	_squad.empty_fruits(FERRET)
	_squad.replace_monster(FERRET, load("res://data/monsters/furetto_mascherato.tres"), 1, null)
	_listen()


# Il picciolo taglia chi sta in mezzo ai due.
func _stems() -> void:
	await _clear_all()
	var middle: int = _place(Vector2(4.0, 0.0))
	var out: int = _place(Vector2(4.0, 2.6))
	_fire(["ciliegemelle", "boomerancia"], TALPA_SHOT)
	await _until(func() -> bool: return _flying.active_count() == 0 or _first().road.now_leg == ShotRoad.Leg.HOME, 600)
	_check(_near(_lost(middle), 5.0, 0.01), "in volo: chi sta in mezzo è tagliato una volta, a metà danno", _lost(middle))
	_check(_lost(out) == 0.0, "chi sta fuori no", _lost(out))
	await _landed()
	_check(_near(_lost(middle), 30.0, 0.01), "tornando un'altra volta, e i due, che si stringono, lo prendono anche loro", _lost(middle))
	_check(_flying.stems().is_empty(), "finiti i colpi finisce anche il picciolo", _flying.stems().size())
	await _attacks(FERRET, ["ciliegemelle"], 0.3, Vector2(1.6, 0.0))
	_check(_areas.size() == 2 and _lost(0) > 0.0, "sul posto: due stoccate larghe, e in mezzo il picciolo prende", [_areas.size(), _lost(0)])


# Le onde nascono spostate; in volo restano spostate dal mostro.
func _waves() -> void:
	await _attacks(JELLY, ["kumquattro"], 0.3)
	_check(_areas.size() == 4 and _areas.all(func(one: Dictionary) -> bool: return _near(one.a.length(), 1.2, 0.01)), "la medusa: quattro onde, una per lato", _areas.map(func(one: Dictionary) -> Vector2: return one.a))
	await _clear_all()
	_fire(["kumquattro", "boomerancia"], JELLY_SHOT)
	await _steps(20)
	_check(_flying.active_count() == 4 and range(4).all(func(k: int) -> bool: return _near(_flying._shots[k].at.length(), 1.2, 0.02)), "e in volo lo stesso", range(_flying.active_count()).map(func(k: int) -> Vector2: return _flying._shots[k].at))
	await _landed()


func _fan_beams() -> void:
	await _attacks(FERRET, ["susinferno", "ventananas"], 0.3, Vector2(2.0, 0.0), false)
	var tips: Array = _flying.beams().lines(FERRET).map(func(line: PackedVector2Array) -> int: return roundi(rad_to_deg(line[-1].angle())))
	_same(_sorted(tips), [-20, 0, 20], "Susinferno: tre raggi a ventaglio")
	var tip: float = FERRET_SHOT.beam_length * _squad._stat_multiplier(FERRET, MonsterData.Stat.REACH)
	await _attacks(FERRET, ["susinferno", "ciliegemelle"], 0.6, Vector2(tip - 0.1, 0.0), false)
	_check(_flying.beams().lines(FERRET).size() == 2 and _lost(0) > 0.0, "con Ciliegemelle: due raggi, e il picciolo prende chi sta fra le punte", [_lost(0), _flying.beams().lines(FERRET).map(func(line: PackedVector2Array) -> Vector2: return line[-1]), _horde._pos[0], _horde._radius[0]])


# --- Fantasmi e compagni --------------------------------------------------------

func _test_ospiti() -> void:
	_listen()
	await _ghosts()
	await _mates()
	for monster: int in 3:
		_squad.empty_fruits(monster)
	await _clear_all()
	_squad.process_mode = Node.PROCESS_MODE_INHERIT


func _damages() -> Array:
	return _areas.map(func(one: Dictionary) -> float: return snappedf(one.attack.damage, 0.01))


# Il furetto attacca una volta in (0, 0) e poi sta altrove: il fantasma no.
func _once(names: Array, seconds: float) -> void:
	await _attacks(FERRET, names, 0.05)
	_squad._world_positions[FERRET] = Vector2(0.0, 8.0)
	for n: int in roundi(seconds * 60.0):
		_clock += 1.0 / 60.0
		_squad._fruits.advance(1.0 / 60.0)
		await get_tree().process_frame


func _ghosts() -> void:
	var seen: Array[int] = [0]
	var tall: Array[float] = [0.0]
	var watch: Callable = func(ghosts: Array[FruitGuests.Echo]) -> void:
		seen[0] = maxi(seen[0], ghosts.size())
		if not ghosts.is_empty():
			tall[0] = ghosts[0].texture.get_height() * ghosts[0].pixel_size
	_squad.ghosts_changed.connect(watch)
	await _once(["fantasmango"], 1.0)
	_check(_areas.size() == 2 and _areas[1].a == _areas[0].a and _areas[1].b == _areas[0].b and _damages()[0] == _damages()[1] and _near(_areas[1].at - _areas[0].at, 0.6, 0.05), "il fantasma ripete la stoccata dopo 0,6 secondi, da dove stava il mostro", _areas)
	_check(_areas.size() == 2 and _areas[0].attack.counts_struck and not _areas[1].attack.counts_struck and _near(_areas[1].attack.elite_multiplier, 0.35, 0.001), "ma non accende l'ardore, e agli élite fa un terzo", _areas.size())
	_check(seen[0] == 1, "la sagoma è una", seen)
	_check(_near(tall[0], _squad._sprite_size(FERRET), 0.02), "ed è alta quanto lui", [tall[0], _squad._sprite_size(FERRET)])
	await _once(["fantasmango*"], 1.6)
	_same(_areas.size(), 3, "maturo: due volte")
	await _once(["fantasmango", "boomerancia"], 1.0)
	_same(_volleys.size(), 2, "con una strada ripete il lancio")
	_check(_volleys.size() == 2 and _volleys[1].recipe.spent.has(FruitRecipe.Maker.GHOST) and _volleys[1].from == Vector2.ZERO, "e il lancio di un fantasma non ha un fantasma", _volleys.size())
	await _landed()
	await _once(["fantasmango", "susinferno"], 0.7)
	_check(_flying.beams().is_lit(FruitGuests.beam_key(FERRET, 0)) and _flying.beams().lines(FruitGuests.beam_key(FERRET, 0))[0][0].length() < 0.01, "col raggio ne tiene acceso uno suo, da dove stava")
	await _once(["fantasmango"], 0.3)
	_squad.empty_fruits(FERRET)
	await _wait_fruits(0.6)
	_same(_areas.size(), 1, "se il mostro se ne va, o gli si tolgono i frutti, i suoi fantasmi non colpiscono")
	_squad.ghosts_changed.disconnect(watch)


func _wait_fruits(seconds: float) -> void:
	for n: int in roundi(seconds * 60.0):
		_squad._fruits.advance(1.0 / 60.0)
		await get_tree().process_frame


func _mates() -> void:
	_squad.empty_fruits(JELLY)
	_squad.empty_fruits(BIRD)
	_squad.eat(BIRD, _fruit("pomodorosso"))
	_squad.eat(JELLY, _fruit("concedro"))
	await _attacks(FERRET, ["concedro"], 2.4, Vector2(1.2, 0.0), false)
	var callers: Array = _volleys.map(func(volley: FruitShots.Volley) -> int: return volley.attack.source)
	_check(callers.size() >= 2 and callers.size() <= _areas.size() and callers[0] == JELLY and callers[1] == BIRD, "Concedro: a ogni attacco un compagno diverso, a turno", callers)
	_check(_volleys.size() >= 2 and _volleys[0].shot == JELLY_SHOT and _volleys[1].shot == BIRD_SHOT and _volleys[1].attack.burn_damage_per_second > 0.0 and _volleys[0].from == Vector2.ZERO, "con la sua forma e i suoi frutti, da dov'è chi l'ha chiamato", _volleys.size())
	_check(_volleys.all(func(volley: FruitShots.Volley) -> bool: return volley.is_copy and volley.recipe.spent.has(FruitRecipe.Maker.MATE)), "chi è chiamato non chiama nessuno")
	var last: int = callers.size()
	var team: PackedInt32Array = _squad._team.duplicate()
	_squad._team = PackedInt32Array([FERRET, BIRD])
	await _attacks(FERRET, ["concedro"], 2.4, Vector2(1.2, 0.0), false)
	_check(_volleys.size() >= 2 and _volleys.all(func(volley: FruitShots.Volley) -> bool: return volley.attack.source == BIRD), "chi è in riserva non viene", last)
	_squad._team = PackedInt32Array([FERRET])
	await _attacks(FERRET, ["concedro"], 1.2, Vector2(1.2, 0.0), false)
	_check(_volleys.is_empty() and not _areas.is_empty(), "da solo attacca come sempre", _volleys.size())
	_squad._team = team


# --- Ritmo e misura -------------------------------------------------------------

func _sizes() -> Array:
	return _areas.map(func(one: Dictionary) -> float: return snappedf(one.size, 0.001))


func _test_ritmo() -> void:
	_listen()
	await _attacks(FERRET, [], 5.0)
	var usual: int = _areas.size()
	var wide: float = _areas[0].size
	var hurt: float = _areas[0].attack.damage
	await _attacks(FERRET, ["dattilografo"], 5.0)
	var times: float = float(_areas.size()) / usual
	_check(times > 2.5 and times < 3.1 and _near(_areas[0].size, wide * 0.6, 0.01) and _near(times * _areas[0].attack.damage / hurt, 1.95, 0.15), "Dattilografo: quasi il triplo degli attacchi, più sottili, il doppio del danno a chi prendono", [times, _areas[0].size / wide, times * _areas[0].attack.damage / hurt])
	await _attacks(BIRD, ["dattilografo"], 3.0, Vector2(1.0, 0.0), false)
	var fast: int = _volleys.size()
	await _attacks(BIRD, ["doppianana"], 3.0, Vector2(1.0, 0.0), false)
	_check(float(fast) / _volleys.size() > 2.2, "anche chi fa raffiche", [fast, _volleys.size()])
	# Mangostanco: il primo parte carico, quelli dopo quanto hanno aspettato.
	await _attacks(FERRET, ["mangostanco"], 4.0)
	_check(_near(_areas[0].attack.damage, hurt * 2.5, 0.01) and _near(_areas[0].size, wide * 2.5, 0.01), "Mangostanco: il primo colpo è 2,5 volte", _areas[0].attack.damage / hurt)
	var gap: float = _areas[1].at - _areas[0].at
	_check(_near(_areas[1].attack.damage, hurt * (1.0 + 1.5 * gap / 3.0), hurt * 0.03), "il secondo quanto ha aspettato (%.2f s)" % gap, _areas[1].attack.damage / hurt)
	await _attacks(FERRET, ["mangostanco", "dattilografo"], 2.0)
	_check(_areas[-1].attack.damage < hurt * 0.7 * 1.5, "con Dattilografo: tanti e quasi mai carichi", _areas[-1].attack.damage / hurt)
	# Pompelmotore: sempre più svelto, poi si ferma.
	await _attacks(FERRET, ["pompelmotore"], 12.0)
	_check(_near((_areas[-1].at - _areas[-2].at) / (5.0 / usual), 0.45, 0.06) and _near(_squad._fruits.wait(FERRET), 0.45, 0.001), "Pompelmotore: l'attesa scende fino a 0,45", [_areas[-1].at - _areas[-2].at, _squad._fruits.wait(FERRET)])
	await _wait_fruits(3.0)
	_areas.clear()
	_squad._attack_timer[FERRET] = 0.0
	await _keep(FERRET, 0.1)
	_check(_near(_squad._fruits.wait(FERRET), 0.92, 0.001), "dopo una pausa ricomincia", _squad._fruits.wait(FERRET))
	await _greedy(hurt)
	for monster: int in 3:
		_squad.empty_fruits(monster)
	await _clear_all()
	_squad.process_mode = Node.PROCESS_MODE_INHERIT


func _greedy(hurt: float) -> void:
	await _clear_all()
	var row: Array[int] = _row([1.5, 2.5, 3.5, 4.5])
	_fire(["fragolosa"], FERRET_SHOT)
	await _landed()
	_check(range(4).all(func(k: int) -> bool: return _near(_lost(row[k]), 10.0 + 1.2 * k, 0.01)), "Fragolosa: ogni nemico toccato vale il 12% in più per quello dopo", row.map(_lost))
	await _clear_all()
	row = _row([1.5, 3.0, 4.5, 6.0])
	_fire(["fragolosa"], BIRD_SHOT)
	await _landed()
	_same(row.map(func(i: int) -> bool: return _lost(i) > 0.0), [true, true, true, false], "un ago ne attraversa due in più")
	await _attacks(FERRET, ["fragolosa"], 1.4)
	_check(_areas.size() >= 2 and _near(_areas[0].attack.damage, hurt, 0.01) and _near(_areas[1].attack.damage, hurt * 1.12, 0.01) and _areas[1].size > _areas[0].size, "sul posto cresce il colpo dopo, per quanti ne ha presi quello prima", _damages())


# --- Quello che ha trovato la revisione di F3a -------------------------------------

func _test_misti() -> void:
	_listen()
	# Più onde insieme: ognuna un po' più larga, mai più di quattro volte Doppianana.
	var widest: float = pow(CONFIG.wave_growth, CONFIG.wave_most)
	for names: Array in [["mirtilotto*"], ["doppianana", "mirtilotto"], ["kumquattro*", "mirtilotto*", "doppianana*"], ["ventananas*", "doppianana*"], ["doppianana*", "ventananas*"]]:
		var last: float = 0.0
		for n: int in 12:
			for copy: FruitRecipe.Copy in _recipe(names).arrange(0.9, CONFIG.wave_most):
				last = maxf(last, copy.order)
		_check(last > 0.9 and last <= CONFIG.wave_most + 0.001, "%s: l'ultima onda è larga al più %.1f volte" % [names, widest], last)
	# Tre frutti che ingrandiscono non fanno un colpo largo come lo schermo; il danno resta tutto.
	var huge: FruitRecipe = _recipe(["cocomerone*", "mangostanco*", "fragolosa*"]).tuned(1.0, 50.0, CONFIG.size_most)
	_check(_near(huge.size, CONFIG.size_most, 0.001) and huge.damage > 50.0, "tre frutti che ingrandiscono: al più %.0f volte" % CONFIG.size_most, [huge.size, huge.damage])
	await _clear_all()
	var many: Array[int] = _row(range(12).map(func(n: int) -> float: return 1.5 + n * 0.5))
	_fire(["cocomerone*", "fragolosa*"], FERRET_SHOT)
	var broad: float = 0.0
	while _flying.active_count() > 0:
		broad = maxf(broad, _first().radius)
		await get_tree().process_frame
	_check(broad > 0.0 and broad <= FERRET_SHOT.radius * CONFIG.size_most + 0.01, "e nemmeno crescendo in volo", [broad, many.size()])
	# Chi striscia e non ha nessuno a tiro non attacca: non chiama, non si stanca, si carica.
	_squad.replace_monster(BIRD, load("res://data/monsters/lumaca_felce.tres"), 1, null)
	_squad.replace_monster(JELLY, load("res://data/monsters/talpa_geode.tres"), 1, null)
	await _attacks(BIRD, ["concedro", "boomerancia"], 2.0, Vector2(8.0, 0.0), false)
	_check(_volleys.size() <= 1, "la lumaca non chiama i compagni dieci volte al secondo", _volleys.size())
	await _attacks(BIRD, ["pompelmotore", "boomerancia"], 3.0, Vector2(30.0, 0.0), false)
	_check(_squad._fruits._paces[BIRD].rush == 0, "né prende la rincorsa da sola", _squad._fruits._paces[BIRD].rush)
	await _attacks(BIRD, ["mangostanco", "boomerancia"], 3.2, Vector2(30.0, 0.0), false)
	_check(_squad._fruits._paces[BIRD].waited > 3.0, "e intanto si carica", _squad._fruits._paces[BIRD].waited)
	_squad.replace_monster(BIRD, load("res://data/monsters/tasso_occhi.tres"), 1, null)
	_squad.replace_monster(JELLY, load("res://data/monsters/medusa_ciclope.tres"), 1, null)
	# Il tetto ai colpi al secondo non toglie danno: ne fa di meno, più forti.
	var share: Array[float] = []
	for names: Array in [["kumquattro*"], ["kumquattro*", "dattilografo*"]]:
		await _attacks(BIRD, names, 6.0, Vector2(1.0, 0.0))
		share.append(_areas.reduce(func(sum: float, one: Dictionary) -> float: return sum + one.attack.damage, 0.0))
	_check(share[1] / share[0] > 1.2, "Dattilografo non fa mai fare meno danno", share[1] / share[0])
	# Chi esce dal campo porta via i colpi in guardia, e le onde in ritardo non passano a chi arriva.
	await _attacks(FERRET, ["avvocado"], 1.5, Vector2(30.0, 0.0), false)
	await _clear_all()
	_flying.on_volley_fired(_guard_volley())
	await _steps(30)
	_squad.on_field_changed(PackedInt32Array([JELLY, BIRD]), PackedInt32Array([FERRET]))
	await _steps(3)
	_check(_flying.active_count() == 0, "in riserva: i colpi in guardia finiscono", _flying.active_count())
	_squad.on_field_changed(PackedInt32Array([FERRET, JELLY, BIRD]), PackedInt32Array())
	await _attacks(JELLY, ["doppianana*"], 0.05, Vector2(1.0, 0.0), false)
	var waiting: int = _squad._fruits._late.size()
	_squad._fruits.forget(JELLY)
	_check(waiting > 0 and _squad._fruits._late.is_empty(), "col patto le onde in ritardo si perdono", [waiting, _squad._fruits._late.size()])
	for monster: int in 3:
		_squad.empty_fruits(monster)
	await _clear_all()
	_squad.process_mode = Node.PROCESS_MODE_INHERIT


# Un Avvocado del furetto, che aspetta attorno al domatore.
func _guard_volley() -> FruitShots.Volley:
	_squad.empty_fruits(FERRET)
	_squad.eat(FERRET, _fruit("avvocado"))
	var attack: AttackInfo = _squad._base_attack(FERRET, _squad.monsters[FERRET])
	return _squad._fruits._volley(FERRET, _squad._fruits.recipe(FERRET), attack, Vector2.ZERO, Vector2(2.0, 0.0))


# --- Le cinque strade ------------------------------------------------------------

const LEMUR_SHOT: BaseShotData = preload("res://data/base_shots/lemure.tres")
const NEW_ROADS: PackedStringArray = ["pesca_grossa", "trottoliva", "carambolata", "ananascosto", "avvocado"]


func _test_strade() -> void:
	_listen()
	_game.get_node(^"Tamer").process_mode = Node.PROCESS_MODE_DISABLED
	await _seeks()
	await _spirals()
	await _bounces()
	await _hides()
	await _guards()
	await _road_pairs()
	await _road_beams()
	_flying.on_tamer_position_changed(Vector3.ZERO)
	await _clear_all()
	_game.get_node(^"Tamer").process_mode = Node.PROCESS_MODE_INHERIT
	_squad.process_mode = Node.PROCESS_MODE_INHERIT


# Dov'è passato il primo colpo, un punto a fotogramma, finché ce n'è.
func _path(limit: int = 900) -> PackedVector2Array:
	var path: PackedVector2Array = PackedVector2Array()
	while _flying.active_count() > 0 and path.size() < limit:
		path.append(_first().at)
		await _steps(1)
	await _steps(2)
	return path


func _seeks() -> void:
	for shot: BaseShotData in [FERRET_SHOT, JELLY_SHOT, BIRD_SHOT, LEMUR_SHOT]:
		await _clear_all()
		var there: int = _place(Vector2.from_angle(deg_to_rad(60.0)) * 3.8)
		_fire([], shot)
		await _landed()
		var plain: float = _lost(there)
		_fire(["pesca_grossa"], shot)
		await _landed()
		_check(_lost(there) > plain and (plain == 0.0 or shot == JELLY_SHOT), "Pesca grossa: un nemico a 60 gradi è preso, senza no (%s)" % shot.resource_path.get_file(), [plain, _lost(there)])
	await _clear_all()
	_place(Vector2(1.5, 3.0))
	_fire(["pesca_grossa"], FERRET_SHOT)
	var most: float = 0.0
	var before: float = 0.0
	var asked: float = 0.0
	while _flying.active_count() > 0:
		if _first().asked > asked:
			var turned: float = absf(angle_difference(before, _first().direction.angle()))
			most = maxf(most, turned / ((_first().asked - asked) / FERRET_SHOT.speed))
			before = _first().direction.angle()
			asked = _first().asked
		await _steps(1)
	_check(most > deg_to_rad(180.0) and most <= deg_to_rad(361.0), "gira al più di 360 gradi al secondo", rad_to_deg(most))
	await _clear_all()
	_fire(["pesca_grossa"], FERRET_SHOT)
	var path: PackedVector2Array = await _path()
	_check(absf(path[-1].y) < 0.01 and path[-1].x > 6.0, "senza nemici va dritto fino in fondo", path[-1])


func _spirals() -> void:
	await _clear_all()
	_fire(["trottoliva"], FERRET_SHOT)
	await _steps(30)
	_owner_at(Vector2(1.0, 0.0))
	var turned: float = 0.0
	var before: float = 0.0
	var far: float = 0.0
	while _flying.active_count() > 0:
		var from: Vector2 = _first().at - _first().asked_home
		turned += absf(angle_difference(before, from.angle())) if far > 0.0 else 0.0
		before = from.angle()
		far = from.length()
		await _steps(1)
	_check(turned > TAU * 1.2 and turned < TAU * 2.0 and _near(far, 7.0, 0.2), "Trottoliva: due giri, e finisce alla portata, attorno a dov'è il mostro", [turned / TAU, far])
	_owner_at(Vector2.ZERO)


# Quante volte cambia verso.
func _corners(path: PackedVector2Array) -> int:
	var count: int = 0
	var before: Vector2 = Vector2.ZERO
	for k: int in range(1, path.size()):
		var step: Vector2 = path[k] - path[k - 1]
		if step.length() < 0.02:
			continue
		if before != Vector2.ZERO and absf(before.angle_to(step)) > 0.15:
			count += 1
		before = step
	return count


func _bounces() -> void:
	for shot: BaseShotData in [FERRET_SHOT, BIRD_SHOT]:
		await _clear_all()
		_flying.on_ground_view_changed(PackedVector2Array())
		for at: Vector2 in [Vector2(3, 0), Vector2(3, 3), Vector2(0, 3), Vector2(-3, 3), Vector2(-3, 0), Vector2(-3, -3)]:
			_place(at)
		_fire(["carambolata"], shot)
		await _landed()
		var hits: Array = range(6).map(_lost)
		_check(hits.filter(func(lost: float) -> bool: return lost > 0.0).size() >= 4 and _near(hits.reduce(func(sum: float, lost: float) -> float: return sum + lost), 50.0, 11.0), "Carambolata: quattro rimbalzi, da un nemico all'altro (%s)" % shot.resource_path.get_file(), hits)
	await _clear_all()
	_flying.on_ground_view_changed(PackedVector2Array([Vector2(-3, -2.5), Vector2(3, -2.5), Vector2(3, 2.5), Vector2(-3, 2.5)]))
	_fire(["carambolata"], FERRET_SHOT, Vector2.ZERO, 0.4)
	var path: PackedVector2Array = await _path()
	_check(_corners(path) == 4 and path[-1].length() < 9.0, "senza nemici rimbalza quattro volte sul bordo dello schermo", [_corners(path), path[-1]])
	_flying.on_ground_view_changed(PackedVector2Array())
	var spot: Vector2 = _beside_rock()
	var toward: Vector2 = CANYON.nearest_free(spot, false)
	_flying.map_shape = CANYON
	_owner_at(toward)
	_fire(["carambolata"], FERRET_SHOT, toward, (spot - toward).angle())
	path = await _path()
	_check(_corners(path) >= 1 and Array(path).all(func(at: Vector2) -> bool: return CANYON.shot_end(at, at + Vector2(0.01, 0.0)) != at) and path[-1].distance_to(toward) > 2.0, "e sulla roccia, senza entrarci", [_corners(path), toward, path[-1]])
	_flying.map_shape = null
	_owner_at(Vector2.ZERO)


func _hides() -> void:
	await _clear_all()
	var near: int = _place(Vector2(0.6, 0.0))
	var far: int = _place(Vector2(-4.0, 3.0))
	var other: int = _place(Vector2(-4.0, -3.0))
	_horde._pos[near] = Vector2(40.0, 0.0)
	_fire(["ananascosto"], FERRET_SHOT)
	await _steps(1)
	_check(_first().road.is_hidden(), "Ananascosto: parte nascosto")
	_horde._pos[near] = Vector2(0.3, 0.0)
	await _steps(17)
	_check(_lost(near) == 0.0 and _first().road.is_hidden(), "e finché lo è non tocca", _lost(near))
	_horde._pos[near] = Vector2(40.0, 0.0)
	await _landed()
	_check((_lost(far) > 0.0) != (_lost(other) > 0.0), "poi è addosso a uno a portata", [_lost(far), _lost(other)])
	var alone: int = 0  # quante volte una delle due copie ha preso lo stesso nemico dell'altra
	for turn: int in 16:
		await _clear_all()
		far = _place(Vector2(-4.0, 3.0))
		other = _place(Vector2(-4.0, -3.0))
		_fire(["ananascosto", "doppianana"], FERRET_SHOT)
		await _landed()
		alone += int(_lost(far) <= 0.0 or _lost(other) <= 0.0)
	_check(alone == 0, "due copie, due nemici diversi, anche alle spalle (16 volte)", alone)
	await _clear_all()
	_fire(["ananascosto"], FERRET_SHOT)
	var path: PackedVector2Array = await _path()
	_check(path[-1].distance_to(Vector2(7.0, 0.0)) < 1.3, "senza nemici riappare alla portata", path[-1])
	await _clear_all()
	_row([3.0])
	_fire(["ananascosto*"], BIRD_SHOT)
	await _landed()
	_check(_near(_lost(0), 20.0, 0.01), "maturo: due volte, anche chi si ferma al primo", _lost(0))


func _guards() -> void:
	await _clear_all()
	var tamer: Vector2 = Vector2(3.0, 0.0)
	_flying.on_tamer_position_changed(Vector3(tamer.x, 0.0, tamer.y))
	for n: int in 11:
		_fire(["avvocado"], FERRET_SHOT)
		await _steps(6)
	await _steps(100)
	_check(_flying.active_count() == 8 and _all_shots(func(one: FruitShots.Shot) -> bool: return _near(one.at.distance_to(tamer), ShotRoad.GUARD_RADIUS, 0.05)), "Avvocado: otto attorno al domatore, non di più", [_flying.active_count(), _first().at])
	tamer = Vector2(3.0, 5.0)
	_flying.on_tamer_position_changed(Vector3(tamer.x, 0.0, tamer.y))
	await _steps(4)
	_check(_all_shots(func(one: FruitShots.Shot) -> bool: return _near(one.at.distance_to(tamer), ShotRoad.GUARD_RADIUS, 0.05)), "se lui corre lo seguono", _first().at)
	var foe: int = _place(tamer + Vector2(4.6, 0.0))
	await _steps(30)
	_check(_lost(foe) == 0.0 and _flying.active_count() == 8, "chi è più lontano di 4 non lo guardano", _lost(foe))
	_horde._pos[foe] = tamer + Vector2(3.6, 0.0)
	await _steps(40)
	_check(_lost(foe) > 0.0, "chi arriva a 4 se lo trovano addosso", _lost(foe))
	await _clear_all()
	_fire(["avvocado"], FERRET_SHOT)
	await _steps(460)
	_check(_flying.active_count() == 1, "aspettano otto secondi", _flying.active_count())
	await _steps(40)
	_check(_flying.active_count() == 0, "poi spariscono", _flying.active_count())
	_fire(["avvocado"], FERRET_SHOT)
	await _steps(60)
	_flying.on_fruits_left(0)
	await _steps(3)
	_check(_flying.active_count() == 0, "se il mostro lascia il campo finiscono lì", _flying.active_count())
	# Maturo scatta e poi torna: da dove è arrivato, non dal nulla.
	await _clear_all()
	_fire(["avvocado*"], FERRET_SHOT)
	await _steps(60)
	_flying._steer._dart(_first(), _first().at * 2.0 - tamer)
	await _steps(1)
	var lost: bool = false
	for n: int in 90:
		lost = lost or _flying.active_count() == 0 or not _first().at.is_finite()
		await _steps(1)
	_check(not lost and _near(_first().at.distance_to(tamer), ShotRoad.GUARD_RADIUS, 0.05), "maturo: dopo lo scatto torna in guardia", _first().at)
	_owner_at(Vector2.ZERO)


func _all_shots(what: Callable) -> bool:
	return range(_flying.active_count()).all(func(k: int) -> bool: return what.call(_flying._shots[k]))


# Due strade insieme: si fanno tutte e due, nell'ordine, senza salti (chi sparisce salta apposta).
func _road_pairs() -> void:
	var roads: PackedStringArray = NEW_ROADS.duplicate()
	roads.append_array(["boomerancia", "orbitangerino"])
	var wrong: Array = []
	var pairs: int = 0
	_flying.on_tamer_position_changed(Vector3(0.0, 0.0, 2.0))
	Engine.max_fps = 0
	for shot: BaseShotData in [FERRET_SHOT, JELLY_SHOT, BIRD_SHOT, LEMUR_SHOT]:
		for a: String in roads:
			for b: String in roads:
				if a == b or not (a in NEW_ROADS or b in NEW_ROADS):
					continue
				pairs += 1
				await _clear_all()
				_row([3.0, 4.0])
				_fire([a, b], shot)
				var legs: Array[int] = []
				var before: Vector2 = Vector2.ZERO
				var jumped: float = 0.0
				var frames: int = 0
				while _flying.active_count() > 0 and frames < 1500:
					var one: FruitShots.Shot = _first()
					# Mille fotogrammi per ognuna sarebbero minuti: la prova spinge avanti i colpi da sé.
					_flying._process(1.0 / 60.0)
					if _flying.active_count() == 0:
						break
					if one.asked > 0.0:
						if legs.is_empty() or legs[-1] != one.road.now_leg:
							legs.append(one.road.now_leg)
						elif not one.road.piece().appears:
							jumped = maxf(jumped, one.at.distance_to(before))
					before = one.at
					frames += 1
				if frames >= 1500 or jumped > 1.6 or legs.size() < 2 and shot != LEMUR_SHOT and shot != BIRD_SHOT:
					wrong.append([shot.resource_path.get_file(), a, b, frames, jumped, legs])
	_check(wrong.is_empty(), "%d coppie di strade: finiscono, senza salti, e si fanno tutte e due" % pairs, wrong)
	_flying.on_tamer_position_changed(Vector3.ZERO)


func _road_beams() -> void:
	var tip: float = FERRET_SHOT.beam_length
	await _beam(["pesca_grossa"], [Vector2(3, 0), Vector2(4.5, 1.5)])
	_check(_lost(0) > 0.0 and _lost(1) > 0.0, "Susinferno e Pesca grossa: il raggio curva da un nemico all'altro", [_lost(0), _lost(1)])
	await _beam(["trottoliva"], [Vector2(0.0, 2.4)])
	var line: PackedVector2Array = _flying.beams().lines(FERRET)[0]
	_check(_near(line[-1].length(), tip, tip * 0.5) and line.size() > 20, "Trottoliva: una spirale accesa", [line[-1], line.size()])
	await _beam(["trottoliva"], [Vector2(1.5, 0.0)])
	_check(_lost(0) > 0.0, "e prende anche chi è solo e vicino", _lost(0))
	await _beam(["carambolata"], [Vector2(3, 0), Vector2(3, 3)])
	_check(_lost(0) > 0.0 and _lost(1) > 0.0, "Carambolata: si spezza e rimbalza", [_lost(0), _lost(1)])
	await _beam(["ananascosto"], [Vector2(3, 0), Vector2(3.0 + tip - 0.5, 0)])
	line = _flying.beams().lines(FERRET)[0]
	_check(line[0].distance_to(Vector2(3, 0)) < 0.1 and _lost(1) > 0.0, "Ananascosto: comincia addosso al nemico", [line[0], _lost(1)])
	_flying.on_tamer_position_changed(Vector3(0.0, 0.0, 2.0))
	await _beam(["avvocado"], [Vector2(3, 0)])
	line = _flying.beams().lines(FERRET)[0]
	_check(line[0].distance_to(Vector2(0, 2)) < 0.1 and _lost(0) > 0.0, "Avvocado: parte dal domatore, verso chi gli è vicino", [line[0], line[-1], _lost(0)])
	_flying.on_tamer_position_changed(Vector3.ZERO)
	for monster: int in 3:
		_squad.empty_fruits(monster)


func _beam(names: Array, places: Array) -> void:
	names.push_front("susinferno")
	await _attacks(FERRET, names, 0.02, places[0], false)
	for at: Vector2 in places.slice(1):
		_place(at)
	await _keep(FERRET, 0.9)
