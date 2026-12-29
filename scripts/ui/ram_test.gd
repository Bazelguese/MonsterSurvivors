class_name RamTest
extends NewLineTest
## Il montone nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il terzo gruppo, e
## firme.md): la Zuccata, la rabbia, quando parte da solo, Hothead, Hardheaded, le tre passive,
## Head-On, l'elemento che arriva allo stadio 3 e come evolve. Scena: scenes/tests/test_ram.tscn.
## Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, zuccata, sfogo, hothead, muro, stelle, basta, altra, corna, mira, elementi o cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const RAM_GROUPS: PackedStringArray = ["dati", "zuccata", "sfogo", "hothead", "muro", "stelle", "basta", "altra", "corna", "mira", "elementi", "cresce"]
const RAM_EXPECTED: int = 67
const HOTHEAD: String = "signatures/hothead"
const WALL: String = "signatures/hardheaded"
const HEAD_ON: String = "body/head_on"


func _file_name() -> String:
	return "agnello"


func _own_moves() -> PackedStringArray:
	return [HOTHEAD, WALL, HEAD_ON]


func _mate_moves() -> PackedStringArray:
	return [HIT]


func _groups() -> PackedStringArray:
	return RAM_GROUPS


func _expected() -> int:
	return RAM_EXPECTED


func _center() -> Vector2:
	return _squad._tamer_pos


# Il mostro è tornato al suo posto e fermo.
func _calm() -> void:
	_hold(0.0)
	_squad._stay_left[SELF] = 0.0
	await _frames(40)


# --- La zuccata e la rabbia ---

func _test_zuccata() -> void:
	await _calm()
	var home: Vector2 = _at(SELF)
	var side: Vector2 = (home - _center()).normalized()
	# Il bersaglio è il più vicino al domatore, non a lui.
	var near: int = _place(_center() - side * 2.0)
	var far: int = _place(home + side * 2.4)
	var closest: Array = [99.0]
	var watch: Callable = func() -> void: closest[0] = minf(closest[0], _at(SELF).distance_to(_horde._pos[near]))
	get_tree().process_frame.connect(watch)
	await _base()
	await _photo("zuccata")
	await _frames(40)
	get_tree().process_frame.disconnect(watch)
	_check(_horde._hp[near] < LIFE and _horde._hp[far] == LIFE, "va sul nemico più vicino al domatore", [_horde._hp[near], _horde._hp[far]])
	_check(_marked_by(near, "fire") and not _burning(near), "lascia il segno di Fuoco, non la bruciatura")
	_check(closest[0] < 1.2 and _at(SELF).distance_to(home) < 0.8, "corre fino a lui e torna al suo posto", [closest[0], _at(SELF).distance_to(home)])
	_check(absf(_held() - 1.0 / 3.0) < 0.01, "ogni zuccata è un terzo di rabbia", _held())
	for k: int in 2:
		await _base()
		await _frames(40)
	_check(absf(_held() - 1.0) < 0.01, "tre zuccate sono una rabbia", _held())
	_check(_game.get_node("Hud").shown_gauge(SELF).begins_with("Rabbia ") and _wheel.tab_line(SELF).contains("rabbia"), "si legge nella scheda e nella lista del Focus", [_game.get_node("Hud").shown_gauge(SELF), _wheel.tab_line(SELF)])
	await _clear()
	await _base()
	await _frames(10)
	_check(absf(_held() - 1.0) < 0.01, "a vuoto non si arrabbia", _held())
	await _calm()


# --- Quando parte da solo ---

func _test_sfogo() -> void:
	await _calm()
	var told: Array = []
	_squad.fuming_changed.connect(func(_m: int, text: String) -> void: told.append(text))
	var bursts: Array = [0]
	_squad.burst_out.connect(func(_m: int) -> void: bursts[0] += 1)
	var big: int = _place(_center() + Vector2(5.0, 0.0))
	_horde._hp[big] = LIFE * 3.0
	_squad._strongest_enemy = _horde._pos[big]
	_hold(5.0)
	await _frames(20)
	_check(told == ["sbuffa!"] and bursts[0] == 0, "a rabbia piena sbuffa, e aspetta", [told, bursts])
	await _photo("sbuffa")
	await _frames(100)
	_check(bursts[0] == 0, "l'avviso dura tre secondi", bursts)
	await _until(func() -> bool: return bursts[0] > 0, 120)
	_check(bursts[0] == 1 and _held() < 0.01 and told[-1] == "", "poi parte da solo, e spende tutta la rabbia", [bursts, _held(), told])
	var life: float = _horde._hp[big]
	await _until(func() -> bool: return _horde._hp[big] < life, 90)
	await _photo("sfogo")
	var alone: float = life - _horde._hp[big]
	_check(alone > 0.0 and _burning(big), "arriva sul più grosso e scoppia", alone)
	await _frames(120)
	_check(_at(SELF).distance_to(_horde._pos[big]) < 2.4, "e resta lì a fare a botte", _at(SELF).distance_to(_horde._pos[big]))
	life = _horde._hp[big]
	await _base()
	_check(_horde._hp[big] < life, "colpendo chi ha accanto", life - _horde._hp[big])
	await _frames(260)
	_check(_at(SELF).distance_to(_center()) < 3.2, "dopo cinque secondi torna dal domatore", _at(SELF).distance_to(_center()))
	await _clear()
	# Quanto fa la stessa carica, lanciata.
	await _calm()
	await _ready_again(SELF)
	_hold(5.0)
	big = _place(_center() + Vector2(5.0, 0.0))
	await _launch(SELF, HOTHEAD, _horde._pos[big], _horde._pos[big])
	await _until(func() -> bool: return _horde._hp[big] < LIFE, 90)
	_check(absf(alone / (LIFE - _horde._hp[big]) - 0.5) < 0.04, "da solo vale la metà di quando lo lanci tu", alone / (LIFE - _horde._hp[big]))
	await _frames(40)
	await _clear()
	await _calm()


# --- Hothead ---

func _test_hothead() -> void:
	var drops: PackedFloat32Array = []
	for held: float in [0.0, 4.9] as Array[float]:
		await _calm()
		await _ready_again(SELF)
		_hold(floorf(held + 0.5) if held > 0.0 else 0.0)
		var from: Vector2 = _at(SELF)
		var way: Vector2 = (from - _center()).normalized()
		var first: int = _place(from + way * 3.0)
		var behind: int = _place(from + way * 7.0)
		var beside: int = _place(from + way * 3.0 + way.orthogonal() * 2.45)
		await _launch(SELF, HOTHEAD, from + way * 7.5, from + way * 7.5)
		await _until(func() -> bool: return _horde._hp[first] < LIFE, 90)
		await _frames(4)
		await _photo("hothead_%d" % held)
		drops.append(LIFE - _horde._hp[first])
		_check(_horde._hp[behind] == LIFE and _at(SELF).distance_to(_horde._pos[first]) < 1.4, "si ferma sul primo che incontra", [_horde._hp[behind], _at(SELF).distance_to(_horde._pos[first])])
		_check((_horde._hp[beside] < LIFE) == (held > 0.0), "a rabbia piena lo scoppio è più largo" if held > 0.0 else "senza rabbia lo scoppio è piccolo", _horde._hp[beside])
		_check(_held() < 0.3 and _burning(first), "spende tutta la rabbia, e lascia la bruciatura", _held())
		await _frames(40)
		await _clear()
	_check(absf(drops[1] / drops[0] - 2.25) < 0.08, "a rabbia piena fa due volte e un quarto il danno", drops)
	await _calm()


# --- Hardheaded ---

func _test_muro() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	_hold(5.0)
	var way := Vector2.RIGHT
	await _launch(SELF, WALL, _center() + way * 5.0, _center() + way * 5.0)
	await _frames(40)
	var at: Vector2 = _at(SELF)
	_check((at - _center()).normalized().dot(way) > 0.97 and at.distance_to(_center()) < 2.6, "si pianta davanti al domatore, dalla parte mirata", at - _center())
	_check(_combat._barriers.size() == 1 and _horde._bar_count == 1, "ed è un muro", _horde._bar_count)
	await _photo("muro")
	_check(_squad._charges.is_wall(SELF) and not _squad._charges.is_fuming(SELF), "a rabbia piena, ma non parte")
	_hold(1.0)
	var pushed: Array[int] = []
	for k: int in 5:
		var i: int = _place(_center() + way * (4.0 + 0.1 * k) + way.orthogonal() * (0.5 * k - 1.0))
		_horde._speed[i] = 3.0
		_horde._pin_left[i] = 0.0
		pushed.append(i)
	await _frames(100)
	var beyond: Array = pushed.map(func(i: int) -> float: return (_horde._pos[i] - _center()).dot(way))
	_check(beyond.all(func(x: float) -> bool: return x > 1.8), "nessuno passa", beyond)
	_check(pushed.all(func(i: int) -> bool: return _horde._status[i] & Horde.STATUS_UNBALANCED != 0 and _horde._hp[i] == LIFE), "chi ci sbatte resta sbilanciato, senza danno", pushed.map(func(i: int) -> int: return _horde._status[i]))
	_check(absf(_held() - 2.0) < 0.05, "ogni cinque che ci sbattono è una rabbia, e contano una volta", _held())
	await _photo("muro_folla")
	await _until(func() -> bool: return not _squad._charges.is_wall(SELF), 240)
	await _frames(4)
	_check(_combat._barriers.is_empty(), "poi il muro finisce", _combat._barriers.size())
	await _clear()
	# Se parte per un'altra mossa, il muro se ne va con lui.
	await _ready_again(SELF)
	await _launch(SELF, WALL, _center() + way * 5.0, _center() + way * 5.0)
	await _frames(30)
	_place(_center() - way * 5.0)
	await _launch(SELF, HOTHEAD, _center() - way * 5.0, _center() - way * 5.0)
	await _frames(4)
	_check(_combat._barriers.is_empty() and not _squad._charges.is_wall(SELF), "se lo mandi altrove il muro finisce", _combat._barriers.size())
	await _frames(60)
	_squad.set_stage(SELF, 0)
	await _clear()
	await _calm()


# --- Le passive ---

func _test_stelle() -> void:
	for held: float in [2.0, 3.0] as Array[float]:
		for on: bool in [false, true]:
			if not on and held < 3.0:
				continue
			_give(SELF, "vede_le_stelle" if on else "")
			await _calm()
			await _ready_again(SELF)
			_hold(held)
			var i: int = _place(_center() + Vector2(4.0, 0.0))
			await _launch(SELF, HOTHEAD, _horde._pos[i], _horde._pos[i])
			await _until(func() -> bool: return _horde._hp[i] < LIFE, 90)
			await _frames(2)
			_check((_horde._status[i] & Horde.STATUS_CONFUSED != 0) == (on and held >= 3.0), "con tre di rabbia chi è vicino all'urto è confuso" if on and held >= 3.0 else ("con due no" if on else "senza la passiva no"), held)
			await _frames(30)
			await _clear()


func _test_basta() -> void:
	for on: bool in [false, true]:
		_give(SELF, "adesso_basta" if on else "")
		await _calm()
		for slot: int in _squad._techniques.size():
			_squad._cooldown_left[slot] = 9.0
		_health._knock_out(FERRET_HERE)
		await _frames(2)
		var own: Array = range(_squad._techniques.size()).filter(func(slot: int) -> bool: return _squad._technique_owner[slot] == SELF)
		var ready_now: bool = own.all(func(slot: int) -> bool: return _squad._cooldown_left[slot] <= 0.0)
		_check((_held() >= 5.0) == on and ready_now == on, "un compagno va a terra: rabbia piena, e tutto pronto" if on else "senza la passiva no", [_held(), ready_now])
		_hold(0.0)
		_health._revive(FERRET_HERE, false)
		await _frames(20)


func _test_altra() -> void:
	_give(SELF, "una_tira_laltra")
	await _calm()
	await _ready_again(SELF)
	_hold(3.0)
	var hit: Array[int] = []
	for k: int in 4:
		hit.append(_place(_center() + Vector2(4.0 + 2.2 * (k % 2), -3.0 + 2.4 * k)))
	await _launch(SELF, HOTHEAD, _horde._pos[hit[0]], _horde._pos[hit[0]])
	await _until(func() -> bool: return _horde._hp[hit[0]] < LIFE, 90)
	var alone: float = (LIFE - _horde._hp[hit[0]]) / _squad._stat_multiplier(SELF, MonsterData.Stat.POWER)
	await _until(func() -> bool: return hit.filter(func(i: int) -> bool: return _horde._hp[i] < LIFE).size() >= 3, 240)
	await _photo("una_tira_laltra")
	await _frames(90)
	var struck: Array = hit.filter(func(i: int) -> bool: return _horde._hp[i] < LIFE)
	_check(struck.size() == 3, "con tre di rabbia, tre testate su nemici diversi", struck.size())
	_check(struck.all(func(i: int) -> bool: return _burning(i)), "e ognuna lascia la bruciatura")
	_check(absf(alone - 14.0) < 0.6, "una testata sola fa la metà", alone)
	await _clear()
	_give(SELF, "")
	await _calm()


# --- Head-On ---

func _test_corna() -> void:
	_squad.set_stage(SELF, 1)
	await _calm()
	var drops: PackedFloat32Array = []
	for charging: bool in [false, true]:
		await _ready_again(SELF)
		var i: int = _elite(_at(SELF) + Vector2(2.6, 0.0))
		var beside: int = _place(_horde._pos[i] + Vector2(0.6, 0.9))
		if charging:
			_horde._in_charge[_horde._elite_id[i]] = true
		await _launch(SELF, HEAD_ON, _horde._pos[i], _horde._pos[i])
		await _until(func() -> bool: return _horde._hp[i] < LIFE, 90)
		await _frames(3)
		await _photo("head_on_%d" % int(charging))
		drops.append(LIFE - _horde._hp[i])
		_check(_horde._hp[beside] == LIFE and not _burning(i), "prende uno solo, e non lascia stati", _horde._hp[beside])
		_horde._in_charge.clear()
		await _frames(30)
		await _clear()
	_check(absf(drops[1] / drops[0] - 2.0) < 0.05, "a un élite che sta caricando fa il doppio", drops)
	var life: float = _health._life[SELF]
	var clash: AttackInfo = AttackInfo.new(5.0, null, false)
	clash.source = SELF
	clash.charging_multiplier = 2.0
	clash.stops_attack = true
	clash.self_harm = 0.1
	var elite: int = _elite(_center() + Vector2(4.0, 0.0))
	_horde._in_charge[_horde._elite_id[elite]] = true
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[elite], _horde._pos[elite], 0.5, clash)
	await _frames(2)
	_check(_horde._status[elite] & Horde.STATUS_STUN != 0 and absf(life - _health._life[SELF] - _health._max_life[SELF] * 0.1) < 0.5, "alterata ferma l'attacco, e gli costa un decimo della vita", life - _health._life[SELF])
	_health.on_squad_healed()
	_squad.set_stage(SELF, 0)
	await _clear()
	await _calm()


# --- La mira ---

func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	_give(SELF, "vede_le_stelle")
	await _calm()
	await _ready_again(SELF)
	_hold(4.0)
	await _frames(4)
	await _open_focus()
	var from: Vector2 = _at(SELF)
	var way: Vector2 = (from - _center()).normalized()
	var i: int = _place(from + way * 3.0)
	await _aim_at(SELF, HOTHEAD, from + way * 7.0)
	await _frames(20)
	var drawn: PackedVector2Array = _aim._drawn_points(_aim._chosen, _aim._aim_a, _aim._aim_b)
	_check(drawn[0].distance_to(_horde._pos[i]) < 1.1, "Hothead si mira addosso al primo sulla strada", drawn[0].distance_to(_horde._pos[i]))
	_check(_says("Adesso") and _says("confuso"), "dice quanto farebbe adesso, e la passiva", _aim.card_lines())
	await _photo("mira_hothead")
	await _aim_at(SELF, WALL, _center() + Vector2(0.0, 6.0))
	await _frames(20)
	drawn = _aim._drawn_points(_aim._chosen, _aim._aim_a, _aim._aim_b)
	_check(drawn[0].distance_to(_center() + Vector2(0.0, LaunchForecast.WALL_FROM_TAMER)) < 0.2, "Hardheaded si mira davanti al domatore", drawn[0] - _center())
	await _photo("mira_muro")
	_give(SELF, "una_tira_laltra")
	await _aim_at(SELF, HOTHEAD, from + way * 7.0)
	await _frames(20)
	_check(_says("4 testate"), "con Una tira l'altra dice quante testate", _aim.card_lines())
	_time._set_focus_active(false)
	await _frames(240)
	_give(SELF, "")
	_squad.set_stage(SELF, 0)
	await _clear()
	await _calm()


# --- Due elementi solo da adulto ---

func _test_elementi() -> void:
	for stage: int in 3:
		_squad.set_stage(SELF, stage)
		await _frames(10)
		var words: String = _line.element_words(stage)
		_check(_line.elements(stage).size() == (2 if stage == 2 else 1), "stadio %d: %s" % [stage + 1, words], words)
		var kind: EnemyData = _horde.enemy_types.filter(func(data: EnemyData) -> bool: return data.monster == _line)[stage]
		_check(kind.types.size() == (2 if stage == 2 else 1), "e così il corrotto di quello stadio", kind.types.size())
	_check(_line.element_words() == "Fuoco, poi Terra", "nei menu si legge che la Terra arriva dopo", _line.element_words())
	_squad.set_stage(SELF, 0)
	await _frames(10)


# --- Come evolve e come impara ---

func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	var moves: MovesSystem = _game.get_node("MovesSystem")
	await _calm()
	var before: int = evolution._progress[SELF]
	var filled: int = moves.goal_count(SELF, MoveEntry.Goal.GAUGE_FILLED)
	_hold(4.9)
	_squad._gauges.rise(SELF, 0.2)
	await _frames(3)
	_check(evolution._progress[SELF] == before + 1, "ogni volta che la rabbia si riempie conta per Falovello", evolution._progress[SELF])
	_check(moves.goal_count(SELF, MoveEntry.Goal.GAUGE_FILLED) == filled + 1, "e per imparare Powder Keg", moves.goal_count(SELF, MoveEntry.Goal.GAUGE_FILLED))
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	await _calm()
	before = evolution._progress[SELF]
	var spot: Vector2 = _center() + Vector2(3.0, 0.0)
	for held: float in [3.0, 5.0] as Array[float]:
		await _ready_again(SELF)
		_hold(held)
		await _launch(SELF, HOTHEAD, spot, spot)
		await _frames(60)
	_check(evolution._progress[SELF] == before + 1, "poi contano gli Hothead lanciati a rabbia piena", [before, evolution._progress[SELF]])
	evolution._stage[SELF] = 0
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	# Tremor vuole il livello 12 e la Terra.
	var tremor: Callable = func(stage: int) -> bool: return _line.level_move_entries(stage).any(func(entry: MoveEntry) -> bool: return entry.planned_name == "Tremor")
	_check(not tremor.call(2) and tremor.call(3), "Tremor si impara solo da Pomicorno")
	for stage: int in [1, 2]:
		_squad.set_stage(SELF, stage)
		await _frames(30)
		await _photo("stadio_%d" % (stage + 1))
		_check(_squad._stage[SELF] == stage, "diventa %s" % _line.name_at(stage), _squad._stage[SELF])
	_squad.set_stage(SELF, 0)
	await _calm()
	await _clear()
