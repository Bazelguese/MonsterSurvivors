class_name CheetahTest
extends GroupSevenLineTest
## Il ghepardo nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il settimo gruppo, e firme.md): Falcata, il
## fiato, Hot Pursuit, Burnout, le tre passive e come evolve.
## Scena: scenes/tests/test_cheetah.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, corsa, fiato, caccia, cambio, sfinito, sgambetto, testimone, pranzo, mira, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "corsa", "fiato", "caccia", "cambio", "sfinito", "sgambetto", "testimone", "pranzo", "mira", "cresce"]
const MY_COUNT: int = 61
const FIRST: String = "signatures/hot_pursuit"
const LAST: String = "signatures/burnout"


func _file_name() -> String:
	return "ghepardo"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _mate_moves() -> PackedStringArray:
	return [HIT]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _calm() -> void:
	await super._calm()
	_hold(_squad._gauges.usual(SELF))


func _chasing() -> bool:
	return _squad._sprint.is_chasing(SELF)


func _panting() -> bool:
	return _squad._sprint.is_panting(SELF)


func _test_corsa() -> void:
	await _calm()
	var center: Vector2 = _tamer_at()
	var ring: Array[int] = []
	for k: int in 5:
		ring.append(_place(center + Vector2.from_angle(TAU * k / 5.0) * 4.5))
	_lets_base = true
	_squad._attack_timer[SELF] = 0.0
	var run: float = 0.0
	var before: Vector2 = _at(SELF)
	var far: float = 0.0
	for k: int in 240:
		await _frames(1)
		run += _at(SELF).distance_to(before)
		before = _at(SELF)
		far = maxf(far, before.distance_to(center))
	_lets_base = false
	var hurt: int = ring.filter(func(i: int) -> bool: return _lost(i) > 0.0).size()
	_check(run > 20.0, "non si ferma mai: in quattro secondi fa tanta strada", run)
	_check(hurt >= 3, "e ne morde tanti, uno dopo l'altro", hurt)
	_check(far < _squad._round_field + 1.5, "senza uscire dalla sua zona", [far, _squad._round_field])
	_check(ring.any(func(i: int) -> bool: return _marked_by(i, "fire")), "e lascia il segno di Fuoco")
	await _clear()


func _test_fiato() -> void:
	for stage: int in 3:
		_squad.set_stage(SELF, stage)
		await _frames(2)
		_check(_squad._gauges.usual(SELF) == [8.0, 11.0, 14.0][stage], "tanto fiato allo stadio %d" % (stage + 1), _squad._gauges.usual(SELF))
	_squad.set_stage(SELF, 0)
	await _calm()
	var foe: int = _place(_tamer_at() + Vector2(4.0, 0.0))
	await _frames(120)
	_check(absf(_held() - 6.0) < 0.3, "correndo dietro a qualcuno ne spende uno al secondo", _held())
	_hold(0.4)
	await _until(_panting, 60)
	var at: Vector2 = _at(SELF)
	_check(_panting() and _held() == 0.0 and _done(&"BREATHLESS") == 1, "finito, si ferma ad ansimare", [_panting(), _held(), _deeds])
	_check(_wheel.tab_line(SELF).contains("ansima"), "e si legge nella lista del Focus", _wheel.tab_line(SELF))
	_horde._pos[foe] = at + Vector2(0.8, 0.0)
	_squad._attack_timer[SELF] = 0.0
	_lets_base = true
	await _frames(60)
	_lets_base = false
	_check(_at(SELF).distance_to(at) < 0.05 and _lost(foe) == 0.0, "resta lì e non morde nemmeno chi ha accanto", [_at(SELF).distance_to(at), _lost(foe)])
	await _frames(150)
	_check(_panting(), "per quattro secondi")
	_check(_squad._bones[SELF]._panting and not _squad._bones[SELF].body.moods.is_empty(), "e intanto sta curvo", _squad._bones[SELF].body.moods)
	await _photo("affanno")
	await _frames(40)
	_check(not _panting() and _held() > 7.0, "poi riparte con tutto il fiato", _held())
	_check(not _squad._bones[SELF]._panting, "e il corpo si raddrizza")
	await _clear()
	await _calm()
	_hold(2.0)
	await _frames(60)
	_check(absf(_held() - 4.0) < 0.2, "senza nemici lo riprende due volte più in fretta", _held())


func _test_caccia() -> void:
	for full: bool in [true, false]:
		await _calm()
		await _ready_again(SELF)
		_hold(8.0 if full else 0.0)
		var from: Vector2 = _at(SELF)
		var prey: int = _place(from + Vector2(12.0, 0.0))
		var near: int = _place(from + Vector2(6.0, 0.0))
		var bites: Array[float] = []
		var count: Callable = func(_at_: Vector2, _attack: AttackInfo) -> void: bites.append(_horde._anim_time)
		_horde.chase_bitten.connect(count)
		await _launch(SELF, FIRST, _horde._pos[prey], _horde._pos[prey])
		if full:
			await _frames(45)
			await _photo("caccia")
			_check(_burning(prey), "lo morde e lo fa bruciare", _horde._status[prey])
		await _until(func() -> bool: return not _chasing(), 600)
		_horde.chase_bitten.disconnect(count)
		_check(bites.size() == (12 if full else 2), "dodici morsi col fiato pieno" if full else "due se è sfinito", bites.size())
		if full:
			_check(bites[2] - bites[1] > 0.35 and bites[11] - bites[10] < 0.16, "sempre più in fretta", [bites[2] - bites[1], bites[11] - bites[10]])
			_check(_lost(near) == 0.0 and _lost(prey) > 0.0, "non ferisce chi incontra", [_lost(near), _lost(prey)])
			_check(_held() == 0.0 and _panting() and _at(SELF).distance_to(_horde._pos[prey]) < 2.5, "alla fine è lì, senza fiato", [_held(), _panting(), _at(SELF).distance_to(_horde._pos[prey])])
		await _clear()


func _test_cambio() -> void:
	await _calm()
	await _ready_again(SELF)
	var spot: Vector2 = _at(SELF) + Vector2(9.0, 0.0)
	var weak: int = _place(spot, 1.0)
	var small: int = _place(spot + Vector2(1.5, 0.0))
	var big: int = _elite(spot + Vector2(0.0, 3.5))
	var far: int = _place(spot + Vector2(14.0, 0.0))
	var elite_uid: int = _horde._uid[big]
	await _launch(SELF, FIRST, spot, spot)
	await _until(func() -> bool: return not _chasing(), 600)
	big = _horde._uid.find(elite_uid)
	_check(_done(&"CHASE_KILLS") == 1, "la preda è caduta, e conta", _deeds)
	_check(_lost(big) > 0.0, "allora passa al più grosso lì vicino", _lost(big))
	var others: Array = range(_horde._count).filter(func(i: int) -> bool: return i != big)
	_check(others.all(func(i: int) -> bool: return _lost(i) == 0.0), "non al più vicino, né a chi è lontano", [weak, small, far])
	await _clear()
	await _calm()
	await _ready_again(SELF)
	_place(_at(SELF) + Vector2(9.0, 0.0), 1.0)
	var alone: Vector2 = _at(SELF) + Vector2(9.0, 0.0)
	await _launch(SELF, FIRST, alone, alone)
	await _until(func() -> bool: return not _chasing(), 300)
	_check(not _chasing() and _panting(), "se lì non c'è più nessuno si ferma", [_chasing(), _panting()])
	await _clear()


func _test_sfinito() -> void:
	_squad.set_stage(SELF, 2)
	var dealt: Array[float] = []
	var reach: Array[bool] = []
	for held: float in [14.0, 0.0] as Array[float]:
		await _calm()
		await _ready_again(SELF)
		_hold(held)
		if held == 0.0:
			_squad._sprint._run_out(SELF)
		var from: Vector2 = _at(SELF)
		var near: int = _place(from + Vector2(1.4, 0.0))
		var edge: int = _place(from + Vector2(0.0, 3.6))
		var counted: Array[int] = [0]
		var count: Callable = func(deed: StringName, many: int, source: int) -> void: counted[0] += many if deed == &"BURNED_OUT" and source == SELF else 0
		_horde.deed_done.connect(count)
		await _launch(SELF, LAST, from, from)
		await _frames(3)
		_horde.deed_done.disconnect(count)
		_check(counted[0] == (1 if held > 0.0 else 2), "ogni nemico preso conta per l'obiettivo", counted[0])
		if held == 0.0:
			await _photo("burnout")
		dealt.append(_lost(near))
		reach.append(_lost(edge) > 0.0)
		_check(_has(near, Horde.STATUS_CHARGED), "li lascia carichi", _horde._status[near])
		_check(not _panting() and absf(_held() - 14.0 * 0.8) < 0.3 or held > 0.0 and _held() > 13.0, "poi ha di nuovo quasi tutto il fiato", [_panting(), _held()])
		await _clear()
	_check(absf(dealt[1] / dealt[0] - 5.0) < 0.1, "da metà danno col fiato pieno a due volte e mezza da sfinito", dealt)
	_check(not reach[0] and reach[1], "e da sfinito l'area è più larga", reach)
	_squad.set_stage(SELF, 0)


func _test_sgambetto() -> void:
	for on: bool in [true, false]:
		_give(SELF, "sgambetto" if on else "")
		await _calm()
		var near: int = _place(_at(SELF) + Vector2(1.0, 0.0))
		_horde._lay_down(near)
		_horde._down_left[near] = 0.15
		await _frames(14)
		_check((_horde._state[near] == Horde.STATE_DOWNED) == on, "chi si rialza vicino a lui torna giù" if on else "senza la passiva no", _horde._state[near])
		if on:
			_horde._down_left[near] = 0.05
			await _frames(8)
			_check(_horde._state[near] != Horde.STATE_DOWNED, "una volta sola")
			var other: int = _place(_at(SELF) + Vector2(1.0, 0.0))
			_squad._sprint._run_out(SELF)
			_horde._lay_down(other)
			_horde._down_left[other] = 0.1
			await _frames(12)
			_check(_horde._state[other] != Horde.STATE_DOWNED, "senza fiato non lo fa")
			var far: int = _place(_at(SELF) + Vector2(8.0, 0.0))
			_squad._sprint._recover(SELF, 1.0)
			_squad._held[SELF] = 1
			_horde._lay_down(far)
			_horde._down_left[far] = 0.1
			await _frames(12)
			_check(_horde._state[far] != Horde.STATE_DOWNED, "né a chi è lontano")
			_squad._held[SELF] = 0
		await _clear()
	_give(SELF, "")


func _test_testimone() -> void:
	for on: bool in [true, false]:
		_give(SELF, "testimone" if on else "")
		_squad.on_field_changed(PackedInt32Array([0, 2]), PackedInt32Array([1]))
		_health.on_field_changed(PackedInt32Array([0, 2]), PackedInt32Array([1]))
		await _calm()
		_hold(6.0)
		_squad._add_boost(SELF, 0, MonsterData.Stat.POWER, 1.5, 7.0, 1.0, JELLY_HERE)
		_health.on_monster_shielded(SELF, 0.3, 9.0)
		var before: float = _squad._stat_multiplier(FERRET_HERE, MonsterData.Stat.POWER)
		var speed: float = _squad._stat_multiplier(FERRET_HERE, MonsterData.Stat.ATTACK_SPEED)
		_health.on_field_changed(PackedInt32Array([1, 2]), PackedInt32Array([0]))
		_squad.on_field_changed(PackedInt32Array([1, 2]), PackedInt32Array([0]))
		var got: Array = [_squad._stat_multiplier(FERRET_HERE, MonsterData.Stat.POWER) / before, _squad._stat_multiplier(FERRET_HERE, MonsterData.Stat.ATTACK_SPEED) / speed, _health.shield_of(FERRET_HERE)]
		_check((absf(got[0] - 1.5) < 0.01) == on, "il potenziamento passa a chi entra" if on else "senza la passiva si perde", got)
		_check((got[2] > 0.0) == on, "e così lo scudo" if on else "e lo scudo anche", got)
		_check((absf(got[1] - 1.5) < 0.01) == on, "chi entra attacca più in fretta" if on else "e nessuno va più in fretta", got)
		if on:
			var left: Array = _squad._boosts.filter(func(boost: Array) -> bool: return boost[0] == FERRET_HERE).map(func(boost: Array) -> float: return boost[4])
			_check(left.size() == 2 and left.has(7.0) and left.any(func(value: float) -> bool: return absf(value - 6.0) < 0.1), "per il tempo che mancava, e per il fiato che aveva", left)
		_squad._boosts.clear()
		_squad.on_field_changed(PackedInt32Array([0, 1, 2]), PackedInt32Array())
		_health.on_field_changed(PackedInt32Array([0, 1, 2]), PackedInt32Array())
		await _frames(4)
	_give(SELF, "")


func _test_pranzo() -> void:
	for on: bool in [true, false]:
		_give(SELF, "gli_rubano_il_pranzo" if on else "")
		await _calm()
		await _ready_again(SELF)
		var spot: Vector2 = _at(SELF) + Vector2(8.0, 0.0)
		_place(spot, 1.0)
		_place(spot + Vector2(2.0, 0.0), 1.0)
		_stand(FERRET_HERE, spot + Vector2(0.0, 4.0))
		var slot: int = range(_squad._techniques.size()).filter(func(k: int) -> bool: return _squad._technique_owner[k] == FERRET_HERE)[0]
		_squad._cooldown_left[slot] = 30.0
		_health._life[FERRET_HERE] = _health._max_life[FERRET_HERE] * 0.5
		await _launch(SELF, FIRST, spot, spot)
		await _until(func() -> bool: return not _chasing(), 400)
		var life: float = _health._life[FERRET_HERE] / _health._max_life[FERRET_HERE]
		_check((absf(life - 0.6) < 0.005) == on, "il compagno più vicino mangia: +10%, una volta sola" if on else "senza la passiva no", life)
		_check((_squad._cooldown_left[slot] <= 0.0) == on, "e la sua mossa è di nuovo pronta" if on else "e la ricarica resta", _squad._cooldown_left[slot])
		await _clear()
	_give(SELF, "")


func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	_hold(14.0)
	var prey: int = _place(_tamer_at() + Vector2(5.0, 0.0))
	await _frames(3)
	_hold(14.0)
	await _open_focus()
	await _aim_at(SELF, FIRST, _horde._pos[prey])
	await _frames(50)
	# La telecamera si è fermata: adesso quel pixel è davvero sopra di lui.
	await _point_at(_horde._pos[prey])
	await _frames(10)
	_check(_aim._enemy_count == 1 and _says("12 morsi"), "la mira dice quanti morsi darà", _aim.card_lines())
	await _photo("mira_caccia")
	await _press(&"focus")
	await _frames(60)
	await _clear()
	await _calm()
	await _ready_again(SELF)
	_hold(1.0)
	_squad._sprint._run_out(SELF)
	_place(_at(SELF) + Vector2(1.5, 0.0))
	await _open_focus()
	await _aim_at(SELF, LAST, _at(SELF))
	await _frames(10)
	_check(_says("x2.5"), "e Burnout quanto vale adesso", _aim.card_lines())
	await _press(&"focus")
	await _frames(240)
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	_squad.set_stage(SELF, 0)
	await _calm()
	var before: int = evolution._progress[SELF]
	_squad._sprint._run_out(SELF)
	await _frames(2)
	_check(evolution._progress[SELF] == before + 1, "ogni volta che finisce il fiato conta per crescere", evolution._progress[SELF] - before)
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	await _clear()
