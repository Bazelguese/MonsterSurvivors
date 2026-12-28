class_name FruitShapeTest
extends FruitAttacksTest
## I frutti del passo F3a (docs/superpowers/plans/2026-12-28-frutti-f3-*.md): quanti colpi e come
## stanno, fantasmi e compagni, ritmo e misura, le cinque strade nuove.
## Scena: scenes/tests/test_fruit_shape.tscn. Dopo "--": --quit-at-end, --only=<gruppi>.
## Va lanciata con --headless --fixed-fps 60.

const SHAPE: PackedStringArray = ["quanti", "ospiti"]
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
	var watch: Callable = func(ghosts: Array[FruitGuests.Echo]) -> void: seen[0] = maxi(seen[0], ghosts.size())
	_squad.ghosts_changed.connect(watch)
	await _once(["fantasmango"], 1.0)
	_check(_areas.size() == 2 and _areas[1].a == _areas[0].a and _areas[1].b == _areas[0].b and _damages()[0] == _damages()[1] and _near(_areas[1].at - _areas[0].at, 0.6, 0.05), "il fantasma ripete la stoccata dopo 0,6 secondi, da dove stava il mostro", _areas)
	_check(_areas.size() == 2 and _areas[0].attack.counts_struck and not _areas[1].attack.counts_struck and _near(_areas[1].attack.elite_multiplier, 0.35, 0.001), "ma non accende l'ardore, e agli élite fa un terzo", _areas.size())
	_check(seen[0] == 1, "la sagoma è una", seen)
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
