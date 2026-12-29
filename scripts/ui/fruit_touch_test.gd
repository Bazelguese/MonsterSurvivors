class_name FruitTouchTest
extends FruitAttacksTest
## I frutti del passo F3b (docs/superpowers/plans/2026-12-28-frutti-f3-*.md): cosa succede a chi
## viene colpito, nell'orda. Scena: scenes/tests/test_fruit_touch.tscn. Dopo "--": --quit-at-end,
## --only=<gruppi>. Va lanciata con --headless --fixed-fps 60.

const TOUCH: PackedStringArray = ["stati", "tocco", "resta"]
const State := TypeData.ElementState
## Frutto: lo stato che lascia.
const LEAVES: Dictionary[String, State] = {"pomodorosso": State.BURN, "languria": State.SLOW, "scivolanana": State.UNBALANCED, "fiacco_india": State.WEAKENED, "cacaos": State.CONFUSED, "albiscossa": State.CHARGED, "limalimone": State.ARMOR_BROKEN, "melamarcia": State.CORRUPTED}


func _all_groups() -> PackedStringArray:
	return TOUCH


# Un colpo del furetto che vola su un nemico in (3, 0), libero di muoversi.
func _hit(names: Array, hp: float = LIFE, shot: BaseShotData = FERRET_SHOT) -> int:
	await _clear_all()
	var i: int = _place(Vector2(3.0, 0.0), hp, true)
	_fire(names, shot)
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


func _all_at(places: Array) -> Array[int]:
	var made: Array[int] = []
	for place: Vector2 in places:
		made.append(_place(place, LIFE))
	return made


# --- Quello che succede subito ------------------------------------------------------

func _test_tocco() -> void:
	_squad.process_mode = Node.PROCESS_MODE_DISABLED
	_owner_at(Vector2.ZERO)
	await _pierces()
	await _blasts()
	await _bolts()
	await _flies()
	await _spills()
	await _recharges()
	await _copies()
	await _beams_too()
	await _clear_all()
	_squad.process_mode = Node.PROCESS_MODE_INHERIT


func _pierces() -> void:
	await _clear_all()
	var row: Array[int] = _all_at([Vector2(2, 0), Vector2(4, 0), Vector2(6, 0)])
	_fire(["trapera"], BIRD_SHOT)
	await _landed()
	_check(row.all(func(i: int) -> bool: return _near(_lost(i), 10.0, 0.01)), "Trapera: attraversa tutti", row.map(_lost))
	_check(_near(_recipe(["trapera"]).far, 1.3, 0.001) and _near(_recipe(["trapera*"]).far, 2.0, 0.001) and _recipe([]).far == 1.0, "e arriva più lontano: 1,3 e 2 volte")
	await _clear_all()
	_flying.map_shape = CANYON
	var spot: Vector2 = _beside_rock()
	var toward: Vector2 = CANYON.nearest_free(spot, false)
	_owner_at(toward)
	_fire(["trapera"], BIRD_SHOT, toward, (spot - toward).angle())
	var walked: float = 0.0
	while _flying.active_count() > 0:
		walked = maxf(walked, _first().travelled)
		await _steps(1)
	_check(walked > BIRD_SHOT.reach - 0.3, "e passa la roccia", walked)
	_owner_at(Vector2.ZERO)
	_flying.map_shape = null


func _blasts() -> void:
	await _clear_all()
	var hit: int = _place(Vector2(3, 0), LIFE)
	var near: int = _place(Vector2(3, 1.2), LIFE)
	var away: int = _place(Vector2(3, 3.5), LIFE)
	_fire(["melagranata", "pomodorosso"], BIRD_SHOT)
	await _landed()
	_check(_near(_horde._burn_dps[near], FIRE.state_amount, 0.01) and _horde._burn_dps[away] == 0.0, "Melagranata: chi sta entro 1,2 prende lo scoppio, e brucia se c'è Pomodorosso", [_horde._burn_dps[near], _horde._burn_dps[away]])
	await _clear_all()
	hit = _place(Vector2(3, 0), LIFE)
	near = _place(Vector2(3, 1.2), LIFE)
	away = _place(Vector2(3, 2.6), LIFE)
	_fire(["melagranata"], BIRD_SHOT)
	await _landed()
	_check(_near(_lost(near), 5.0, 0.01) and _near(_lost(hit), 15.0, 0.01), "a metà danno, anche chi è toccato", [_lost(hit), _lost(near)])
	_check(_lost(away) == 0.0, "uno scoppio non ne fa partire altri", _lost(away))
	await _clear_all()
	var row: Array[int] = _all_at(range(12).map(func(n: int) -> Vector2: return Vector2(1.0 + n * 0.5, 0)))
	_fire(["melagranata", "trapera"], BIRD_SHOT)
	var most: int = 0
	while _flying.active_count() > 0:
		if not _flying._shots.is_empty():
			most = maxi(most, _first().volley.blasts)
		await _steps(1)
	_check(most == CONFIG.bursts_most and row.size() == 12, "al massimo sei per attacco", most)


func _bolts() -> void:
	await _clear_all()
	var hit: int = _place(Vector2(3, 0), LIFE)
	var near: Array[int] = _all_at([Vector2(3, 1.5), Vector2(3, -1.6)])
	var third: int = _place(Vector2(3, 3), LIFE)
	var struck: Array[TypeData] = []
	var see: Callable = func(_links: PackedVector2Array, element: TypeData) -> void: struck.append(element)
	_horde.chain_struck.connect(see)
	_fire(["lamponembo"], BIRD_SHOT)
	await _landed()
	_check(near.all(func(i: int) -> bool: return _near(_lost(i), 4.0, 0.01)) and _lost(third) == 0.0 and _near(_lost(hit), 10.0, 0.01), "Lamponembo: i due più vicini, il 40%, mai chi ha appena preso", [_lost(hit), near.map(_lost), _lost(third)])
	_check(struck.size() == 1 and struck[0] == load("res://data/types/lightning.tres"), "e il fulmine è giallo", struck.size())
	_horde.chain_struck.disconnect(see)
	await _clear_all()
	hit = _place(Vector2(3, 0), LIFE)
	var other: int = _place(Vector2(3, 1.5), LIFE)
	_fire(["lamponembo", "languria"], BIRD_SHOT)
	await _landed()
	_check(_horde._has_element_state(other, State.SLOW), "e porta gli stati")


func _flies() -> void:
	await _clear_all()
	var i: int = _place(Vector2(3, 0), LIFE, true)
	var bumped: int = _place(Vector2(4.5, 0), LIFE)
	_horde._pin_left[bumped] = 100.0
	_fire(["coccolpo"], BIRD_SHOT)
	await _until(func() -> bool: return _lost(i) > 0.0)
	await _steps(60)
	_check(_near(_lost(bumped), 5.0, 0.01) and _near(_lost(i), 10.0, 0.01), "Coccolpo: chi viene urtato prende metà danno, una volta sola", [_lost(i), _lost(bumped)])
	await _clear_all()
	i = _place(Vector2(3, 0), LIFE, true)
	_fire(["coccolpo"], BIRD_SHOT)
	await _until(func() -> bool: return _lost(i) > 0.0)
	await _steps(60)
	_check(_near(_horde._pos[i].x, 3.0 + 3.0 * _horde._kind_knockback[_horde._type[i]], 0.1), "vola di 3", _horde._pos[i])
	await _clear_all()
	i = _place(Vector2(3, 0), LIFE)
	bumped = _place(Vector2(4.2, 0), LIFE)
	_fire(["coccolpo*"], BIRD_SHOT)
	await _landed()
	_check(_horde._pos[i].is_equal_approx(Vector2(3, 0)) and _lost(bumped) == 0.0, "un inchiodato non si muove", _horde._pos[i])


func _spills() -> void:
	await _clear_all()
	var weak: int = _place(Vector2(3, 0), 4.0)
	var next: int = _place(Vector2(4, 0), LIFE)
	var id: int = _horde._uid[next]
	_fire(["dominespola"], BIRD_SHOT)
	await _until(func() -> bool: return _horde._hp[weak] <= 0.0 or _horde._count == 1)
	await _landed()
	next = _horde._uid.find(id)
	_check(_near(_lost(next), 6.0, 0.01), "Dominespola: quello che avanza passa al vicino", _lost(next))
	await _clear_all()
	weak = _place(Vector2(3, 0), 4.0)
	var ids: Array = [Vector2(4, 0), Vector2(5, 0), Vector2(6, 0)].map(func(at: Vector2) -> int: return _horde._uid[_place(at, 4.0 if at.x < 6.0 else LIFE)])
	_fire(["dominespola*"], BIRD_SHOT)
	await _landed()
	_check(_horde._count == 1 and _near(_lost(_horde._uid.find(ids[2])), 4.0, 0.01), "maturo parte doppio, e va avanti finché ne resta", _horde._count)
	await _clear_all()
	for n: int in 9:
		_place(Vector2(2.0 + n, 0), 0.5)
	_fire(["dominespola"], BIRD_SHOT)
	await _landed()
	_check(_horde._count == 3, "al massimo cinque volte", _horde._count)
	await _clear_all()
	_place(Vector2(3, 0), 4.0)
	_place(Vector2(8.5, 0), LIFE)
	_fire(["dominespola"], BIRD_SHOT)
	await _landed()
	_check(_horde._count == 1 and _lost(0) == 0.0, "e non più lontano di 4", _lost(0))


func _recharges() -> void:
	await _clear_all()
	var given: Array[Vector2] = []
	var see: Callable = func(monster: int, seconds: float) -> void: given.append(Vector2(monster, seconds))
	_flying.recharge_wanted.connect(see)
	_all_at(range(5).map(func(n: int) -> Vector2: return Vector2.from_angle(n * TAU / 5.0) * 1.5))
	var slot: int = _squad._technique_owner.find(0)
	var other: int = _squad._technique_owner.find(1)
	_squad._cooldown_left[slot] = 5.0
	_squad._cooldown_left[other] = 5.0
	_fire(["tamarapido"], JELLY_SHOT)
	await _landed()
	_check(_near(_squad._cooldown_left[slot], 4.25, 0.001) and _squad._cooldown_left[other] == 5.0, "Tamarapido: cinque toccati, 0,75 secondi in meno, solo alle mosse di quel mostro", [_squad._cooldown_left[slot], _squad._cooldown_left[other]])
	await _clear_all()
	given.clear()
	_all_at(range(12).map(func(n: int) -> Vector2: return Vector2.from_angle(n * TAU / 12.0) * 1.5))
	_fire(["tamarapido"], JELLY_SHOT)
	await _landed()
	_check(_near(given.reduce(func(sum: float, one: Vector2) -> float: return sum + one.y, 0.0), 1.0, 0.001), "al massimo un secondo ad attacco", given)
	# Chi lascia una scia: un pezzo via l'altro, fra i nemici, e il tetto resta quello.
	for ripe: bool in [false, true]:
		await _clear_all()
		given.clear()
		_all_at(range(40).map(func(n: int) -> Vector2: return Vector2(n * 0.4, 0.0)))
		for n: int in 20:
			_lay(["tamarapido*" if ripe else "tamarapido"], Vector2(n * 0.8, 0.0), Vector2(n * 0.8 + 0.8, 0.0))
			await _steps(9)
		var sum: float = given.reduce(func(total: float, one: Vector2) -> float: return total + one.y, 0.0)
		_check(sum > 1.0 and sum <= (8.05 if ripe else 4.05), "anche a chi non smette mai di colpire: in tre secondi al più tre volte il massimo, oltre al primo", sum)
	await _clear_all()
	await _steps(120)
	_flying.recharge_wanted.disconnect(see)
	_squad._cooldown_left[slot] = 0.0
	_squad._cooldown_left[other] = 0.0


# Un pezzo di scia che colpisce subito, come quelli della lumaca.
func _lay(names: Array, from: Vector2, to: Vector2) -> void:
	var volley: FruitShots.Volley = FruitShots.Volley.new()
	volley.shot = load("res://data/base_shots/lumaca_felce.tres")
	volley.recipe = _recipe(names, volley.shot)
	volley.attack = AttackInfo.new(1.0, FIRE, false)
	volley.attack.source = 0
	volley.mark(volley.attack, 0.0)
	_horde.on_area_damage_requested(TechniqueData.Shape.LINE, from, to, 1.0, volley.attack)
	volley.attack.trace.volley = null


# Agli élite una copia fa meno: una volta sola, anche se nasce da un'altra copia.
func _copies() -> void:
	await _clear_all()
	var made: Array[float] = []
	var see: Callable = func(_at: Vector2, _radius: float, _swell: float, hit: AttackInfo) -> void:
		if hit.trace != null and hit.elite_multiplier < 1.0:
			made.append(hit.elite_multiplier)
	_flying.shot_moved.connect(see)
	for name: String in ["melagranata", "uvalanga", "fichiodi", "semelone"]:
		await _clear_all()
		made.clear()
		_place(Vector2(3.0, 0.0))
		_fire([name], FERRET_SHOT, Vector2.ZERO, 0.0, true)
		await _steps(200)
		_check(not made.is_empty() and made.all(func(share: float) -> bool: return _near(share, _flying.config.copy_elite_share, 0.001)), "%s di un fantasma: agli élite la parte di una copia, non meno" % name, made.slice(0, 3))
	_flying.shot_moved.disconnect(see)


# Chi arriva al suo posto non eredita i colpi che erano in volo.
func _strangers() -> void:
	await _clear_all()
	var got: Array = []
	var see: Callable = func(_monster: int, seconds: float) -> void: got.append(seconds)
	_flying.recharge_wanted.connect(see)
	var i: int = _place(Vector2(4.0, 0.0))
	_fire(["succhiamora", "tamarapido", "uvalanga"], FERRET_SHOT)
	await _steps(4)
	_squad.fruits_left.emit(0)
	await _until(func() -> bool: return _lost(i) > 0.0, 300)
	await _landed()
	_check(_lost(i) > 0.0 and got.is_empty() and _clings().is_empty(), "il mostro è andato via: i suoi colpi arrivano, ma non succhiano e non ricaricano per chi viene dopo", [_lost(i), got, _clings().size()])
	_flying.recharge_wanted.disconnect(see)


# Col raggio tutto questo succede ogni mezzo secondo, non a ogni scatto.
func _beams_too() -> void:
	_listen()
	var given: Array[float] = []
	var see: Callable = func(_monster: int, seconds: float) -> void: given.append(seconds)
	_flying.recharge_wanted.connect(see)
	await _attacks(FERRET, ["susinferno", "tamarapido"], 3.0, Vector2(1.6, 0.0), false)
	_check(given.size() >= 5 and given.size() <= 7, "col raggio: una volta ogni mezzo secondo", given.size())
	_flying.recharge_wanted.disconnect(see)
	await _attacks(FERRET, ["susinferno", "trapera"], 0.5, Vector2(1.6, 0.0), false)
	var far: Array = _flying.beams().lines(FERRET)
	var long: float = far[0][-1].length()
	await _attacks(FERRET, ["susinferno"], 0.5, Vector2(1.6, 0.0), false)
	_check(_near(long / _flying.beams().lines(FERRET)[0][-1].length(), 1.3, 0.05), "Trapera: anche il raggio è più lungo", long)
	_squad.empty_fruits(FERRET)
	_flying.beams().douse(FERRET)


# --- Quello che resta addosso e per terra -------------------------------------------

func _test_resta() -> void:
	_squad.process_mode = Node.PROCESS_MODE_DISABLED
	_owner_at(Vector2.ZERO)
	await _seeds()
	await _mouths()
	await _strangers()
	await _walls()
	await _clear_all()
	_squad.process_mode = Node.PROCESS_MODE_INHERIT


func _clings() -> Array[HordeFruits.Cling]:
	return _horde._fruits.clings()


func _seeds() -> void:
	await _clear_all()
	var bloomed: Array[Vector2] = []
	var see: Callable = func(_volley: RefCounted, place: Vector2, _bearer: int) -> void: bloomed.append(place)
	_horde.seed_bloomed.connect(see)
	var i: int = await _hit(["semelone"], LIFE, BIRD_SHOT)
	_check(_clings().size() == 1 and bloomed.is_empty(), "Semelone: un seme addosso", _clings().size())
	_fire(["semelone"], BIRD_SHOT)
	await _landed()
	_check(_clings().size() == 1, "uno solo per mostro", _clings().size())
	_horde._pos[i] = Vector2(3, 2)
	await _until(func() -> bool: return not bloomed.is_empty(), 130)
	await _steps(1)
	_check(bloomed.size() == 1 and bloomed[0].is_equal_approx(_horde._pos[i]) and _flying.active_count() == 4, "dopo due secondi si apre dov'è il nemico: quattro colpi", [bloomed, _flying.active_count()])
	await _landed()
	_check(_clings().is_empty(), "che non piantano altri semi", _clings().size())
	await _clear_all()
	bloomed.clear()
	i = await _hit(["semelone*"], LIFE, BIRD_SHOT)
	await _steps(20)
	_horde._hp[i] = 0.5
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 1.0, AttackInfo.new(5.0, FIRE, false))
	await _steps(3)
	_check(bloomed.size() == 1 and _flying.active_count() == 8, "se cade prima si apre lì, e maturo ne spara otto", [bloomed, _flying.active_count()])
	await _landed()
	bloomed.clear()
	await _clear_all()
	_place(Vector2(3, 0), 1.0)
	_fire(["semelone", "languria"], BIRD_SHOT)
	await _until(func() -> bool: return not bloomed.is_empty(), 300)
	await _steps(1)
	_check(_flying.active_count() == 4 and _first().attack.slow_fraction > 0.0, "si apre anche se il colpo lo fa cadere, e porta gli stati", _flying.active_count())
	await _landed()
	_horde.seed_bloomed.disconnect(see)


func _mouths() -> void:
	var drained: Array = []
	var see: Callable = func(monster: int, amount: float, most: float) -> void: drained.append([monster, amount, most])
	_horde.fruit_drained.connect(see)
	var i: int = await _hit(["succhiamora"], LIFE, BIRD_SHOT)
	_check(_clings().size() == 1 and _clings()[0].kind == HordeFruits.MOUTH, "Succhiamora: resta attaccato")
	await _steps(130)
	_check(drained.size() == 4 and _near(_lost(i), 22.0, 0.01) and _clings().is_empty(), "quattro morsi del 30% in due secondi, poi si stacca", [drained.size(), _lost(i)])
	_check(drained.all(func(one: Array) -> bool: return one[0] == 0 and _near(one[1], 0.3, 0.001) and one[2] == 0.02), "e il 10% torna al mostro", drained)
	await _clear_all()
	_all_at(range(8).map(func(n: int) -> Vector2: return Vector2.from_angle(n * TAU / 8.0) * 1.5))
	_fire(["succhiamora"], JELLY_SHOT)
	await _landed()
	_check(_clings().size() == 3, "al massimo tre bocche per colpo", _clings().size())
	_horde.on_fruits_left(0)
	_check(_clings().is_empty(), "un mostro che esce dal campo non succhia più")
	_horde.fruit_drained.disconnect(see)
	# Quanta ne torna davvero.
	var health: MonsterHealth = _game.get_node("MonsterHealth")
	health.process_mode = Node.PROCESS_MODE_DISABLED
	var fed: Array[float] = []
	var sip: Callable = func(share: float) -> void: fed.append(share)
	health.tamer_fed.connect(sip)
	var full: float = health._max_life[0]
	health.advance(1.0)
	health._life[0] = full * 0.5
	for n: int in 20:
		health.on_fruit_drained(0, full * 0.005, 0.02)
	_check(_near(health._life[0] / full, 0.52, 0.0001) and fed.is_empty(), "al massimo il 2% della sua vita al secondo", health._life[0] / full)
	health.advance(1.0)
	health._life[0] = full
	for n: int in 20:
		health.on_fruit_drained(0, full * 0.005, 0.02)
	_check(_near(fed.reduce(func(a: float, b: float) -> float: return a + b, 0.0), 0.02, 0.0001), "a vita piena beve il domatore, con lo stesso tetto", fed)
	health.advance(1.0)
	health._down[0] = 1
	health._life[0] = 0.0
	health.on_fruit_drained(0, full, 0.02)
	_check(health._life[0] == 0.0 and health._down[0] == 1, "chi è a terra non si rialza")
	health._down[0] = 0
	health._life[0] = full
	health.tamer_fed.disconnect(sip)
	health.process_mode = Node.PROCESS_MODE_INHERIT


func _wall_at(at: Vector2, width: float) -> BarrierInfo:
	var info: BarrierInfo = BarrierInfo.new()
	info.center = at
	info.direction = Vector2.DOWN
	info.half_length = width * 0.5
	info.thickness = CONFIG.wall_thickness
	info.source = 0
	info.life = INF
	info.seconds = 60.0
	return info


func _walls() -> void:
	await _clear_all()
	var combat: CombatSystem = _game.get_node("CombatSystem")
	_place(Vector2(3, 0), LIFE)
	_fire(["corazzucca", "fichiodi"], BIRD_SHOT)
	await _until(func() -> bool: return not combat._barriers.is_empty(), 300)
	_check(combat._barriers.size() == 1 and _flying.nails().count() == 1, "Corazzucca: un muretto dove finisce, e con Fichiodi anche il chiodo", [combat._barriers.size(), _flying.nails().count()])
	var info: BarrierInfo = combat._barriers[0].info
	_check(absf(info.direction.x) < 0.001 and _near(info.half_length, 0.6, 0.001) and absf(info.center.x - 3.0) < 1.0, "di traverso al colpo, largo 1,2", info.center)
	_check(combat._count_things() == 0, "non conta fra le cose in campo", combat._count_things())
	await _steps(130)
	_check(combat._barriers.is_empty(), "dopo due secondi cade", combat._barriers.size())
	await _clear_all()
	var i: int = _place(Vector2(6, 0), LIFE, true)
	combat.on_fruit_wall(_wall_at(Vector2(4, 0), 1.8), 3)
	await _steps(240)
	_check(_horde._pos[i].x > 4.0 and not combat._barriers.is_empty(), "l'orda si ferma lì, e non lo rompe", _horde._pos[i])
	for n: int in 4:
		combat.on_fruit_wall(_wall_at(Vector2(8, n), 1.2), 3)
	_check(combat._barriers.size() == 3 and combat._barriers.all(func(one: CombatSystem.Barrier) -> bool: return one.info.center.x == 8.0), "al quarto sparisce il primo", combat._barriers.size())
	combat._barriers.clear()
	combat._emit_barriers()
