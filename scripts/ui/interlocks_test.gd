class_name InterlocksTest
extends MixedMovesTest
## Gli incastri nell'orda (docs/DESIGN.md, "Gli incastri"): ognuno degli otto, con la mossa
## giusta e con una sbagliata, sugli élite, e scritto sulla carta della mira.
## Scena: scenes/tests/test_interlocks.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo fuoco, lento, caduta, debole, muro, scarica, fondo, raccolto o mira
##   --shots=<cartella> fotografa (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const LOCKS: InterlockConfig = preload("res://data/config/interlocks.tres")
const LOCK_GROUPS: PackedStringArray = ["dati", "fuoco", "lento", "caduta", "debole", "muro", "scarica", "fondo", "raccolto", "mira"]
const LOCK_EXPECTED: int = 54
const State := TypeData.ElementState
const PUSH: String = "common/spallata"
const HIT: String = "common/assalto"
const POKE: String = "common/stuzzica"
const CHEER: String = "common/incoraggia"
const LICK: String = "common/lecca_ferite"
const COVER: String = "common/riparo"
const MOVES: PackedStringArray = [PUSH, HIT, POKE, CHEER, LICK, COVER, "nature/fairy_ring", "fire/wildfire", "earth/rampart", "earth/ground_pound", "signatures/maelstrom", "body/tail_sweep", "metal/whetstone"]

## Gli incastri scattati, e i nemici caduti.
var _worked: Array = []


func _run() -> void:
	OS.add_logger(_errors)
	_squad = _game.get_node("Squad")
	_horde = _game.get_node("Horde")
	_combat = _game.get_node("CombatSystem")
	_tamer = _game.get_node("Tamer")
	_health = _game.get_node("MonsterHealth")
	_aim = _game.get_node("AimPreview")
	_wheel = _game.get_node("TechniqueWheel")
	_time = _game.get_node("TimeSystem")
	_reserve = _game.get_node("Reserve")
	_squad.technique_launched.connect(func(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void: _launched.append([slot, technique, origin, a, b]))
	for system: Node in [_horde, _squad]:
		system.interlock_worked.connect(func(state: State, positions: PackedVector2Array) -> void: _worked.append([state, positions.size()]))
	await _frames(5)
	for code: Key in START_KEYS:
		await _key(code)
	await _frames(10)
	_game.get_node("RunSystem").process_mode = Node.PROCESS_MODE_DISABLED
	for name: String in ["MonsterLevels", "MovesSystem", "ProgressionSystem"]:
		_horde.enemies_defeated_by.disconnect(_game.get_node(name).on_enemies_defeated_by)
	_horde.enemies_defeated.disconnect(_game.get_node("ProgressionSystem").on_enemies_defeated)
	_health.set_process(false)
	for monster: int in 3:
		for name: String in MOVES:
			if not _squad._has_move(monster, _file(name)):
				_squad._add_technique(monster, _file(name))
	_squad.techniques_changed.emit(_squad._techniques, _squad._technique_owners(), _squad._technique_owner)
	await _clear()
	for group: String in LOCK_GROUPS:
		if _only.is_empty() or _only.split(",").has(group):
			print("— %s" % group)
			_worked.clear()
			await call("_test_%s" % group)
	OS.remove_logger(_errors)
	_check(_errors.count == 0, "nessun errore di script", _errors.told())
	if _only.is_empty() and _checks != LOCK_EXPECTED:
		_failed += 1
		print("[NO] controlli fatti: %d, attesi: %d" % [_checks, LOCK_EXPECTED])
	print("Incastri nell'orda: %s (%d controlli, %d sbagliati)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


# --- Attrezzi ---

func _has(i: int, bit: int) -> bool:
	return _horde._status[i] & bit != 0


func _give(i: int, bit: int, seconds: float = 30.0) -> void:
	_horde._status[i] |= bit
	_horde._set_state_left(i, bit, seconds)
	if bit == Horde.STATUS_BURN:
		_horde._burn_dps[i] = 1.0
	if bit == Horde.STATUS_CHARGED:
		_horde._charge_count[i] = 1
	if bit == Horde.STATUS_UNBALANCED:
		_horde._unbalance_falls[i] = 1
	if bit == Horde.STATUS_SLOW:
		_horde._slow_factor[i] = 0.6


func _down(i: int) -> bool:
	return _horde._state[i] == Horde.STATE_DOWNED


# Quanto dura ancora il potenziamento che una mossa ha dato alla medusa.
func _cheered() -> float:
	for boost: Array in _squad._boosts:
		if boost[0] == JELLY and (boost[1] as int) >= 0:
			return boost[4]
	return 0.0


# Quante volte è scattato l'incastro di uno stato, e su quanti nemici in tutto.
func _times(state: State) -> int:
	var total: int = 0
	for item: Array in _worked:
		if item[0] == state:
			total += item[1]
	return total


func _elite_at(at: Vector2) -> int:
	_horde.on_elite_requested(_horde.enemy_types.filter(func(data: EnemyData) -> bool: return data.elite)[0])
	var i: int = _horde._count - 1
	_horde._pos[i] = at
	_horde._speed[i] = 0.0
	_horde._hp[i] = LIFE
	return i


# Toglie l'élite: battuto resterebbe a terra ad aspettare il patto.
func _send_away(i: int) -> void:
	_horde._elite_id[i] = -1
	_horde._stagger[i] = 0
	await _clear()


# Colpisce senza elemento, per conto di una mossa.
func _hit_by(monster: int, name: String, at: Vector2, radius: float = 0.6, damage: float = 5.0) -> void:
	await _frames(2)  # chi è appena arrivato entra nella griglia
	var hit: AttackInfo = AttackInfo.new(damage, null, true)
	hit.can_react = true
	hit.leaves_mark = false
	hit.source = monster
	hit.technique = _live(monster, name)
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, radius, hit)
	await _frames(1)


# --- I dati ---

func _test_dati() -> void:
	var states: Array = LOCKS.list.map(func(lock: InterlockData) -> int: return lock.state)
	states.sort()
	_check(states == range(1, 9), "un incastro per ogni stato", states)
	var covered: int = 0
	for lock: InterlockData in LOCKS.list:
		covered |= lock.skeleton
		_check(lock.element.element_state == lock.state and not lock.display_name.is_empty() and not lock.horde_text.is_empty() and not lock.duel_text.is_empty() and not lock.help_text.is_empty(), "%s: elemento e frasi" % lock.display_name)
	_check(covered == 127, "ogni tipo di mossa ne ha almeno uno", covered)
	# Maiusc+F2: tutti gli stati a chi è vicino al domatore.
	var near: int = _place(_horde._tamer_pos + Vector2(4.0, 0.0))
	var far: int = _place(_horde._tamer_pos + Vector2(LOCKS.debug_radius + 6.0, 0.0))
	await _frames(2)
	var press: InputEventKey = InputEventKey.new()
	press.physical_keycode = KEY_F2
	press.shift_pressed = true
	press.pressed = true
	var before: int = _horde._count
	_horde._unhandled_input(press)
	var all: int = Horde.STATUS_BURN | Horde.STATUS_SLOW | Horde.STATUS_UNBALANCED | Horde.STATUS_WEAKENED | Horde.STATUS_CONFUSED | Horde.STATUS_CHARGED | Horde.STATUS_ARMOR_BROKEN | Horde.STATUS_CORRUPTED
	_check(_horde._status[near] & all == all and _horde._status[far] & all == 0 and _horde._count == before, "Maiusc+F2: tutti gli stati ai vicini, e nessun nemico in più")
	await _clear()


# --- Bruciatura e Movimento ---

func _test_fuoco() -> void:
	var at: Vector2 = _at(FERRET) + Vector2(2.5, 0.0)
	var i: int = _place(at, LIFE, true)
	var ahead: int = _place(at + Vector2(1.6, 0.0))
	var far: int = _place(at + Vector2(0.0, 4.0))
	_give(i, Horde.STATUS_BURN)
	await _launch(FERRET, PUSH, _at(FERRET), at)
	await _until(func() -> bool: return _has(ahead, Horde.STATUS_BURN), 90)
	await _photo("fuoco")
	_check(_has(ahead, Horde.STATUS_BURN) and not _has(far, Horde.STATUS_BURN), "chi brucia, spinto addosso a un altro, lo accende", [_horde._status[ahead], _horde._status[far], _horde._pos[i]])
	_check(_times(State.BURN) == 1, "e lo dice una volta", _worked)
	await _frames(40)
	_check(_horde._pos[i].distance_to(at) > 2.0 and _horde._pin_left[i] > 0.0, "l'Ancora di Spallata lo inchioda dopo la spinta, non prima", [_horde._pos[i].distance_to(at), _horde._pin_left[i]])
	await _clear()
	_worked.clear()
	i = _place(at, LIFE, true)
	ahead = _place(at + Vector2(1.6, 0.0))
	await _launch(FERRET, PUSH, _at(FERRET), at)
	await _frames(60)
	_check(not _has(ahead, Horde.STATUS_BURN) and _times(State.BURN) == 0, "chi non bruciava prima non accende nessuno", _worked)
	await _clear()
	i = _place(at, LIFE, true)
	ahead = _place(at + Vector2(1.6, 0.0))
	_give(i, Horde.STATUS_BURN)
	await _launch(FERRET, "body/tail_sweep", _at(FERRET), at)
	await _frames(60)
	_check(not _has(ahead, Horde.STATUS_BURN), "spinto da un Colpo no: ci vuole un Movimento", _horde._status[ahead])
	await _clear()
	# Un gorgo trascina, e chi brucia accende gli altri.
	at = _at(JELLY) + Vector2(5.0, 0.0)
	i = _place(at + Vector2(1.5, 0.0), LIFE, true)
	var others: PackedInt32Array = [_place(at + Vector2(-1.5, 0.0), LIFE, true), _place(at + Vector2(0.0, 1.5), LIFE, true)]
	_give(i, Horde.STATUS_BURN)
	await _launch(JELLY, "signatures/maelstrom", at, at)
	await _until(func() -> bool: return _has(others[0], Horde.STATUS_BURN) and _has(others[1], Horde.STATUS_BURN), 240)
	_check(_has(others[0], Horde.STATUS_BURN) and _has(others[1], Horde.STATUS_BURN), "anche trascinato in un gorgo", [_horde._status[others[0]], _horde._status[others[1]]])
	await _frames(150)  # il gorgo finisce
	await _clear()


# --- Rallentato e Campo ---

func _test_lento() -> void:
	var tamer: Vector2 = _tamer_at()
	var at: Vector2 = tamer + Vector2(7.0, 0.0)
	# In cammino verso il domatore, in mezzo al cerchio di funghi.
	var start: Vector2 = at + Vector2(0.5, 0.0)
	for case: Array in [["lento", true], ["svelto", false]]:
		var slow: bool = case[1]
		var i: int = _place(start, LIFE, true)
		_horde._speed[i] = 2.0
		if slow:
			_give(i, Horde.STATUS_SLOW)
		await _launch(FERRET, "fire/wildfire", at, at)
		var radius: float = _live(FERRET, "fire/wildfire").radius
		await _frames(200)
		var inside: bool = _horde._pos[i].distance_to(at) <= radius + 0.3
		if slow:
			await _photo("lento")
			_check(inside and _times(State.SLOW) >= 1, "chi è lento non esce dal fuoco a terra", [_horde._pos[i].distance_to(at), radius, _worked])
			_horde._slow_left[i] = 0.0
			await _frames(130)
			_check(_horde._pos[i].distance_to(at) > radius, "finito il rallentamento esce", _horde._pos[i].distance_to(at))
		else:
			_check(not inside, "chi non è lento esce", _horde._pos[i].distance_to(at))
		await _clear()
	# Il rallentamento della stessa area non conta.
	var j: int = _place(start, LIFE, true)
	_give(j, Horde.STATUS_SLOW)
	_worked.clear()
	_horde._locks._slowed_by[j] = _live(FERRET, "fire/wildfire")
	await _launch(FERRET, "fire/wildfire", at, at)
	await _frames(40)
	_check(_times(State.SLOW) == 0, "il lento che mette la stessa area non basta", _worked)
	await _clear()
	# Un élite rallenta e basta.
	var elite: int = _elite_at(start)
	_horde._speed[elite] = 2.0
	_give(elite, Horde.STATUS_SLOW)
	await _launch(FERRET, "fire/wildfire", at, at)
	await _frames(300)
	_check(_horde._pos[elite].distance_to(at) > _live(FERRET, "fire/wildfire").radius, "un élite ne esce lo stesso, a fatica", _horde._pos[elite].distance_to(at))
	await _send_away(elite)


# --- Sbilanciato e Colpo ---

func _test_caduta() -> void:
	var at: Vector2 = _at(FERRET) + Vector2(3.0, 0.0)
	var i: int = _place(at)
	var near: int = _place(at + Vector2(1.8, 0.0))
	var far: int = _place(at + Vector2(6.0, 0.0))
	_give(i, Horde.STATUS_UNBALANCED)
	await _hit_by(FERRET, HIT, at)
	await _photo("caduta")
	_check(_down(i) and not _down(near) and _has(near, Horde.STATUS_UNBALANCED) and not _has(far, Horde.STATUS_UNBALANCED), "chi cade sbilancia chi ha vicino, e solo lui", [_horde._state[i], _horde._status[near], _horde._status[far]])
	await _hit_by(FERRET, HIT, at + Vector2(1.8, 0.0))
	_check(_down(near), "il Colpo dopo fa cadere anche quello")
	await _clear()
	i = _place(at)
	near = _place(at + Vector2(1.8, 0.0))
	_give(i, Horde.STATUS_UNBALANCED)
	await _hit_by(FERRET, POKE, at)
	_check(_down(i) and not _has(near, Horde.STATUS_UNBALANCED), "una mossa che non è un Colpo lo fa cadere e basta", [_horde._state[i], _horde._status[near]])
	await _clear()
	_worked.clear()
	# Tutti insieme sotto lo stesso colpo: ne sbilancia sei al massimo.
	for k: int in 12:
		var spot: int = _place(at + Vector2.from_angle(TAU * k / 12.0) * 2.0)
		if k < 3:
			_give(spot, Horde.STATUS_UNBALANCED)
	await _hit_by(FERRET, HIT, at, 3.0)
	_check(_times(State.UNBALANCED) == LOCKS.domino_max, "al massimo sei per volta", _worked)
	await _clear()


# --- Indebolito e Cura ---

func _test_debole() -> void:
	_health._life[JELLY] = _health._max_life[JELLY] * 0.3
	var before: float = _health._life[JELLY]
	await _launch(FERRET, LICK, _at(JELLY), _at(JELLY))
	await _frames(5)
	var plain: float = _health._life[JELLY] - before
	await _ready_again(FERRET)
	_health._life[JELLY] = before
	for k: int in 3:
		_give(_place(_at(JELLY) + Vector2(2.0, k - 1.0)), Horde.STATUS_WEAKENED)
	_place(_at(JELLY) + Vector2(-2.0, 0.0))
	_give(_place(_at(JELLY) + Vector2(9.0, 0.0)), Horde.STATUS_WEAKENED)
	await _launch(FERRET, LICK, _at(JELLY), _at(JELLY))
	await _frames(5)
	var more: float = _health._life[JELLY] - before - plain
	var expected: float = 3.0 * LOCKS.drain_share * _live(FERRET, LICK).affinity * _health._max_life[JELLY]
	_check(_near(more, expected, expected * 0.1 + 0.6), "ogni indebolito lì vicino dà vita in più (%.1f su %.1f)" % [more, plain], [more, expected])
	_check(_times(State.WEAKENED) == 3, "contano solo gli indeboliti vicini", _worked)
	await _ready_again(FERRET)
	await _clear()
	_worked.clear()
	await _launch(FERRET, LICK, _at(JELLY), _at(JELLY))
	await _frames(5)
	_check(_times(State.WEAKENED) == 0, "senza indeboliti niente", _worked)
	_health.on_squad_healed()
	await _clear()


# --- Confuso e Difesa ---

func _test_muro() -> void:
	var tamer: Vector2 = _tamer_at()
	var at: Vector2 = tamer + Vector2(5.0, 0.0)
	await _launch(FERRET, "earth/rampart", at, at)
	await _frames(20)
	_check(_horde.barrier_ids().size() == 1, "il muro c'è", _horde.barrier_ids())
	var ids: PackedInt32Array = []
	for confused: bool in [true, false]:
		var i: int = _place(at + Vector2(2.0, 0.6 if confused else -0.6), LIFE, true)
		_horde._speed[i] = 2.0
		if confused:
			_give(i, Horde.STATUS_CONFUSED)
		ids.append(i)
	_horde._confuse_radius = 0.01  # va dal domatore, come se non avesse nessuno vicino
	await _until(func() -> bool: return _down(ids[0]), 200)
	await _photo("muro")
	_check(_down(ids[0]) and not _down(ids[1]), "il confuso ci sbatte e cade, l'altro no", [_horde._state[ids[0]], _horde._state[ids[1]], _horde._pos[ids[0]]])
	_check(_times(State.CONFUSED) == 1, "e lo dice una volta", _worked)
	await _clear()
	# Lo scudo del domatore.
	_worked.clear()
	await _launch(FERRET, COVER, tamer, tamer)
	await _frames(5)
	var near: int = _place(tamer + Vector2(1.6, 0.0), LIFE, true)
	_horde._speed[near] = 2.0
	_give(near, Horde.STATUS_CONFUSED)
	await _until(func() -> bool: return _down(near), 200)
	_check(_down(near), "e così se colpisce lo scudo del domatore", [_horde._state[near], _horde._locks.tamer_guarded, _horde._pos[near].distance_to(tamer)])
	await _clear()
	await _frames(300)
	near = _place(tamer + Vector2(1.6, 0.0), LIFE, true)
	_horde._speed[near] = 2.0
	_give(near, Horde.STATUS_CONFUSED)
	await _frames(100)
	_check(not _down(near) and not _horde._locks.tamer_guarded, "senza scudo no", [_horde._state[near], _horde._locks.tamer_guarded])
	await _clear()
	# Un élite: una tacca di Squilibrio, non di continuo.
	var elite: int = _elite_at(at)
	_horde._locks.bumped(elite)
	_horde._locks.bumped(elite)
	_check(not _down(elite) and _horde._stagger[elite] == 1, "un élite prende una tacca di Squilibrio", _horde._stagger[elite])
	_horde._confuse_radius = _horde.states_config.confused_search_radius
	await _send_away(elite)


# --- Carico e Colpo ---

func _test_scarica() -> void:
	var at: Vector2 = _at(FERRET) + Vector2(3.0, 0.0)
	var row: PackedInt32Array = []
	for k: int in 4:
		row.append(_place(at + Vector2(k * 2.2, 0.0)))
		_give(row[k], Horde.STATUS_CHARGED)
	await _hit_by(FERRET, HIT, at)
	await _photo("scarica")
	_check(row == PackedInt32Array([0, 1, 2, 3]) and not range(4).any(func(k: int) -> bool: return _has(row[k], Horde.STATUS_CHARGED)), "la scarica corre da un carico all'altro, fino all'ultimo", range(4).map(func(k: int) -> int: return _horde._status[row[k]]))
	_check(_times(State.CHARGED) == 3 and _horde._hp[row[3]] < LIFE, "ne fa scattare altri tre", [_worked, _horde._hp[row[3]]])
	await _clear()
	_worked.clear()
	row.clear()
	for k: int in 2:
		row.append(_place(at + Vector2(k * 1.5, 0.0)))
		_give(row[k], Horde.STATUS_CHARGED)
	await _hit_by(FERRET, POKE, at)
	_check(not _has(row[0], Horde.STATUS_CHARGED) and _has(row[1], Horde.STATUS_CHARGED), "con una mossa che non è un Colpo resta com'era", [_horde._status[row[0]], _horde._status[row[1]]])
	await _clear()
	_worked.clear()
	for k: int in 12:
		_give(_place(at + Vector2(k * 1.2, 0.0)), Horde.STATUS_CHARGED)
	await _hit_by(FERRET, HIT, at)
	_check(_times(State.CHARGED) == LOCKS.chain_max, "al massimo sei per volta", _worked)
	await _clear()


# --- Armatura rotta e Disturbo ---

func _test_fondo() -> void:
	var at: Vector2 = _at(JELLY) + Vector2(4.0, 0.0)
	var i: int = _place(at)
	var j: int = _place(at + Vector2(0.0, 1.4))
	_give(i, Horde.STATUS_ARMOR_BROKEN)
	await _launch(JELLY, POKE, at, at)
	await _until(func() -> bool: return _has(i, Horde.STATUS_SLOW) and _has(j, Horde.STATUS_SLOW))
	await _photo("fondo")
	await _frames(2)
	_check(_near(_horde._slow_left[i] / _horde._slow_left[j], LOCKS.deep_times, 0.05), "lo stato dura il doppio su chi ha l'armatura rotta (%.1f s e %.1f)" % [_horde._slow_left[i], _horde._slow_left[j]])
	_check(_times(State.ARMOR_BROKEN) == 1, "e lo dice", _worked)
	await _clear()
	var elite: int = _elite_at(at)
	j = _place(at + Vector2(0.0, 2.2))
	_give(elite, Horde.STATUS_ARMOR_BROKEN)
	await _ready_again(JELLY)
	await _launch(JELLY, POKE, at, at)
	await _until(func() -> bool: return _has(elite, Horde.STATUS_SLOW))
	_check(_near(_horde._slow_left[elite] / _horde._slow_left[j], 1.5, 0.06), "sugli élite una volta e mezza", [_horde._slow_left[elite], _horde._slow_left[j]])
	await _send_away(elite)


# --- Corrotto e Potenziamento ---

func _test_raccolto() -> void:
	var at: Vector2 = _at(FERRET) + Vector2(3.0, 0.0)
	await _launch(FERRET, CHEER, _at(JELLY), _at(JELLY))
	await _frames(30)
	for corrupted: bool in [false, true]:
		var i: int = _place(at, 1.0)
		if corrupted:
			_give(i, Horde.STATUS_CORRUPTED)
		var before: float = _cheered()
		await _hit_by(FERRET, HIT, at)
		await _until(func() -> bool: return _horde._count == 0, 30)
		var gained: float = _cheered() - before
		if corrupted:
			_check(gained > LOCKS.harvest_seconds - 0.2 and _times(State.CORRUPTED) == 1, "un corrotto battuto allunga il potenziamento di mezzo secondo", [gained, _worked, _squad._boosts, _squad._harvested])
		else:
			_check(gained < 0.0, "uno qualunque no", gained)
	for k: int in 20:
		_give(_place(at + Vector2(0.0, k * 0.1), 1.0), Horde.STATUS_CORRUPTED)
	var had: float = _cheered()
	await _hit_by(FERRET, HIT, at, 4.0)
	await _until(func() -> bool: return _horde._count == 0, 30)
	_check(_near(_cheered() - had, LOCKS.harvest_max - LOCKS.harvest_seconds, 0.3), "in tutto al massimo %d secondi" % int(LOCKS.harvest_max), _cheered() - had)
	await _clear()


# --- La carta della mira ---

func _said() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for line: Array in _aim.card_lines():
		if str(line[0]).begins_with("Incastro"):
			out.append(line[0])
	return out


func _test_mira() -> void:
	_health.on_squad_healed()
	var at: Vector2 = _at(FERRET) + Vector2(3.5, 0.0)
	var i: int = _place(at)
	await _open_focus()
	for case: Array in [[HIT, State.UNBALANCED, Horde.STATUS_UNBALANCED], [HIT, State.CHARGED, Horde.STATUS_CHARGED], [PUSH, State.BURN, Horde.STATUS_BURN], ["fire/wildfire", State.SLOW, Horde.STATUS_SLOW],
			[POKE, State.ARMOR_BROKEN, Horde.STATUS_ARMOR_BROKEN], [CHEER, State.CORRUPTED, Horde.STATUS_CORRUPTED], [COVER, State.CONFUSED, Horde.STATUS_CONFUSED], [LICK, State.WEAKENED, Horde.STATUS_WEAKENED]]:
		var name: String = case[0]
		var lock: InterlockData = LOCKS.of(case[1])
		var ally: bool = _live(FERRET, name).helps_ally()
		at = _at(FERRET) + Vector2(3.0, 0.0)
		_horde._pos[i] = _at(JELLY) + Vector2(1.5, 0.0) if name == LICK else at
		_horde._status[i] = 0
		await _aim_at(FERRET, name, _at(JELLY) if ally else at)
		await _frames(20)
		var empty: PackedStringArray = _said()
		_give(i, case[2])
		await _frames(20)
		await _photo("mira_%s" % name.get_file())
		_check(empty.is_empty() and _said() == PackedStringArray(["Incastro: " + lock.horde_text]), "%s: scrive “%s” solo se c'è lo stato" % [_live(FERRET, name).display_name, lock.horde_text], [empty, _said()])
		await _press(&"focus_cancel")
		await _frames(5)
	_time._set_focus_active(false)
	await _frames(60)
	await _clear()
