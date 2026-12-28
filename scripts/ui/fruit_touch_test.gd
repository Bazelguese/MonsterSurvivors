class_name FruitTouchTest
extends FruitAttacksTest
## I frutti del passo F3b (docs/superpowers/plans/2026-12-28-frutti-f3-*.md): cosa succede a chi
## viene colpito, nell'orda. Scena: scenes/tests/test_fruit_touch.tscn. Dopo "--": --quit-at-end,
## --only=<gruppi>. Va lanciata con --headless --fixed-fps 60.

const TOUCH: PackedStringArray = ["stati"]
const State := TypeData.ElementState
## Frutto: lo stato che lascia.
const LEAVES: Dictionary[String, State] = {"pomodorosso": State.BURN, "languria": State.SLOW, "scivolanana": State.UNBALANCED, "fiacco_india": State.WEAKENED, "cacaos": State.CONFUSED, "albiscossa": State.CHARGED, "limalimone": State.ARMOR_BROKEN, "melamarcia": State.CORRUPTED}


func _all_groups() -> PackedStringArray:
	return TOUCH


# Un colpo del furetto che vola su un nemico in (3, 0), libero di muoversi.
func _hit(names: Array, hp: float = LIFE) -> int:
	await _clear_all()
	var i: int = _place(Vector2(3.0, 0.0), hp, true)
	_fire(names, FERRET_SHOT)
	await _until(func() -> bool: return _lost(i) > LIFE - hp, 300)
	return i


# Lo stesso colpo di nuovo, sullo stesso nemico rimesso al suo posto.
func _again(names: Array, i: int) -> void:
	_horde._pos[i] = Vector2(3.0, 0.0)
	_horde._knock[i] = Vector2.ZERO
	await _steps(1)
	_fire(names, FERRET_SHOT)
	var before: float = _lost(i)
	await _until(func() -> bool: return _lost(i) > before, 300)


func _forces(i: int, state: State) -> float:
	match state:
		State.BURN: return _horde._burn_dps[i]
		State.SLOW: return 1.0 - _horde._slow_factor[i]
		State.WEAKENED: return 1.0 - _horde._weaken_factor[i]
		State.ARMOR_BROKEN: return _horde._armor_bonus[i]
	return 0.0


func _seconds(i: int, state: State) -> float:
	match state:
		State.UNBALANCED: return _horde._unbalance_left[i]
		State.CONFUSED: return _horde._confuse_left[i]
		State.CHARGED: return _horde._charge_left[i]
		State.CORRUPTED: return _horde._corrupt_left[i]
	return 0.0


func _held(i: int) -> Array[bool]:
	return [_horde._status[i] & Horde.STATUS_CONFUSED != 0, _horde._terror_left[i] > 0.0, _horde._stun_left[i] > 0.0, _horde._pin_left[i] > 0.0]


func _test_stati() -> void:
	_squad.process_mode = Node.PROCESS_MODE_DISABLED
	_owner_at(Vector2.ZERO)
	for name: String in LEAVES:
		var state: State = LEAVES[name]
		var element: TypeData = _fruit(name).state
		var title: String = _fruit(name).display_name
		var i: int = await _hit([name])
		_check(element.element_state == state and _horde._has_element_state(i, state), "%s: chi è toccato ha lo stato di %s" % [title, element.display_name])
		var strong: float = _forces(i, state)
		var long: float = _seconds(i, state)
		_check(_near(strong, element.state_amount, 0.01) if strong > 0.0 else _near(long, element.state_seconds, 0.05), "%s: con la forza del suo elemento" % title, [strong, long])
		_check(_horde._state[i] != Horde.STATE_DOWNED and _horde._mark[i] == _horde._type_index[FIRE], "%s: nessuno cade, e il segno è quello del mostro" % title, _horde._mark[i])
		i = await _hit([name + "*"])
		_check(_near(_forces(i, state), strong * 2.0 if state == State.BURN else minf(strong * 2.0, 0.8), 0.01) and _near(_seconds(i, state), long * 2.0, 0.1), "%s maturo: il doppio" % title, [_forces(i, state), _seconds(i, state)])
		_check(CONFIG.ramps.row_of(_recipe([name]).tint(0).color) == CONFIG.ramps.types.find(element), "%s: e il colpo ha il suo colore" % title)
	await _slides()
	await _holds()
	await _pairs()
	await _clear_all()
	_squad.process_mode = Node.PROCESS_MODE_INHERIT


func _slides() -> void:
	var i: int = await _hit(["scivolanana"])
	await _steps(40)
	_check(_near(_horde._pos[i].x, 3.0 + 1.2 * _horde._kind_knockback[_horde._type[i]], 0.05) and absf(_horde._pos[i].y) < 0.05, "Scivolanana: scivola via di 1,2, nel verso del colpo", _horde._pos[i])
	await _clear_all()
	i = _place(Vector2(3.0, 0.0), LIFE)
	_fire(["scivolanana*"], FERRET_SHOT)
	await _landed()
	_check(_horde._pos[i].is_equal_approx(Vector2(3.0, 0.0)), "chi è inchiodato no", _horde._pos[i])
	await _clear_all()
	i = _place(Vector2(0.0, 2.0), LIFE, true)
	_fire(["scivolanana"], JELLY_SHOT)
	await _until(func() -> bool: return _lost(i) > 0.0)
	await _steps(30)
	_check(_horde._pos[i].y > 2.8 and absf(_horde._pos[i].x) < 0.05, "un'onda li spinge in fuori", _horde._pos[i])


func _holds() -> void:
	var made: Dictionary[String, int] = {"ribrezzo": 1, "nocciolo_duro": 2, "inchiodurian": 3}
	for name: String in made:
		var data: FruitData = _fruit(name)
		var i: int = await _hit([name])
		var lefts: Array = [0.0, _horde._terror_left[i], _horde._stun_left[i], _horde._pin_left[i]]
		_check(_held(i).count(true) == 1 and _near(lefts[made[name]], data.normal.hold_seconds, 0.05), "%s: %.1f secondi" % [data.display_name, data.normal.hold_seconds], lefts)
		_check(CONFIG.ramps.types[CONFIG.ramps.row_of(_recipe([name]).tint(0).color)] == data.tint, "%s: col suo colore" % data.display_name)
		await _steps(roundi(data.normal.hold_seconds * 60.0) + 5)
		_check(_held(i).count(true) == 0, "%s: poi passa" % data.display_name, _held(i))
		for other: String in ["ribrezzo", "nocciolo_duro", "inchiodurian", "cacaos"]:
			await _again([other], i)
			_check(_held(i).count(true) == 0, "e per sei secondi nessun frutto lo ferma di nuovo (%s dopo %s)" % [_fruit(other).display_name, data.display_name], _held(i))
		var stun: AttackInfo = AttackInfo.new(1.0, FIRE, false)
		stun.stun_seconds = 1.0
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, Vector2(3.0, 0.0), Vector2(3.0, 0.0), 2.0, stun)
		_check(_horde._stun_left[i] > 0.5, "una mossa invece sì", _horde._stun_left[i])
		await _steps(360)
		await _again([name], i)
		_check(_held(i).count(true) == 1, "dopo sei secondi anche il frutto", _held(i))
	# Con due che fermano se ne alterna uno per volta.
	var i: int = await _hit(["ribrezzo", "nocciolo_duro"])
	var first: Array[bool] = _held(i)
	await _steps(400)
	await _again(["ribrezzo", "nocciolo_duro"], i)
	_check(first.count(true) == 1 and _held(i).count(true) == 1 and first != _held(i), "con due frutti che fermano, uno per volta", [first, _held(i)])
	# Un élite: metà, e la stessa attesa.
	await _clear_all()
	i = _place(Vector2(3.0, 0.0), LIFE, true)
	_horde._elite_id[i] = 999
	_fire(["nocciolo_duro"], FERRET_SHOT)
	await _until(func() -> bool: return _lost(i) > 0.0)
	_check(_near(_horde._stun_left[i], 0.3, 0.03), "un élite: metà", _horde._stun_left[i])
	_horde._elite_id[i] = -1


func _pairs() -> void:
	var i: int = await _hit(["languria*", "cocomerone*"])
	_check(_horde._slow_factor[i] >= 0.2 - 0.001, "nessuno si ferma del tutto", _horde._slow_factor[i])
	i = await _hit(["languria", "limalimone"])
	_check(_horde._has_element_state(i, State.SLOW) and _horde._has_element_state(i, State.ARMOR_BROKEN), "due stati: tutti e due")
	var recipe: FruitRecipe = _recipe(["languria", "ribrezzo", "doppianana"])
	_check(recipe.tint(0) != recipe.tint(1) and recipe.tint(0) == recipe.tint(2), "e i colori si alternano, anche con chi ferma")
	var chomp: AttackInfo = AttackInfo.new(10.0, load("res://data/types/water.tres"), true)
	chomp.state_multiplier = 2.0
	i = await _hit(["languria"])
	var before: float = _lost(i)
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, Vector2(3.0, 0.0), Vector2(3.0, 0.0), 2.0, chomp)
	_check(_lost(i) - before > 15.0, "una mossa che vuole quello stato lo trova", _lost(i) - before)
	# Sul posto, e la scia della lumaca.
	_listen()
	await _attacks(FERRET, ["melamarcia"], 0.3)
	_check(_horde._has_element_state(0, State.CORRUPTED), "anche la stoccata sul posto")
	_squad.empty_fruits(FERRET)
