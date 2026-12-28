class_name FruitShapeTest
extends FruitAttacksTest
## I frutti del passo F3a (docs/superpowers/plans/2026-12-28-frutti-f3-*.md): quanti colpi e come
## stanno, fantasmi e compagni, ritmo e misura, le cinque strade nuove.
## Scena: scenes/tests/test_fruit_shape.tscn. Dopo "--": --quit-at-end, --only=<gruppi>.
## Va lanciata con --headless --fixed-fps 60.

const SHAPE: PackedStringArray = ["quanti"]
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
