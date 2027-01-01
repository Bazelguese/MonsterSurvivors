class_name PufferTest
extends GroupFiveLineTest
## Il pesce palla nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il quinto gruppo, e
## firme.md): lo Schiocco, la paura, Puff Up, Hot Air, le tre passive e come evolve.
## Scena: scenes/tests/test_puffer.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, spine, paura, gonfio, aria, permaloso, boccone, scoppia, mira, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "spine", "paura", "gonfio", "aria", "permaloso", "boccone", "scoppia", "mira", "cresce"]
const MY_COUNT: int = 43
const PUFF: String = "signatures/puff_up"
const AIR: String = "signatures/hot_air"
const GUARD: String = "water/bubble_guard"


func _file_name() -> String:
	return "pescepalla"


func _own_moves() -> PackedStringArray:
	return [PUFF, AIR, GUARD]


func _mate_moves() -> PackedStringArray:
	return [HIT]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _test_spine() -> void:
	for held: int in [0, 5] as Array[int]:
		await _calm()
		_hold(held)
		var near: int = _place(_at(SELF) + Vector2(0.9, 0.0))
		var far: int = _place(_at(SELF))
		_horde._pos[far] += Vector2(_line.base_attack_range * _squad._stat_multiplier(SELF, MonsterData.Stat.AREA) + _horde._radius[far] + 0.35, 0.0)
		await _base()
		if held == 0:
			_check(_horde._hp[near] < LIFE and _marked_by(near, "water"), "punge chi ha attorno, col segno d'Acqua", _horde._hp[near])
		_check((_horde._hp[far] < LIFE) == (held == 5), "da gonfio le spine arrivano più lontano" if held == 5 else "da sgonfio no", _horde._hp[far])
		await _clear()


func _test_paura() -> void:
	await _calm()
	_squad.on_tamer_damaged(1.0)
	_check(_held() == 1.0, "si spaventa se colpiscono il domatore", _held())
	_squad.on_tamer_damaged(1.0)
	_check(_held() == 1.0, "al più una volta al secondo", _held())
	await _frames(62)
	_squad.on_tamer_damaged(1.0)
	_check(_held() == 2.0, "poi di nuovo", _held())
	var elite: int = _elite(_at(SELF) + Vector2(4.0, 0.0))
	await _frames(10)
	_squad.on_elite_attack_telegraphed(1, _horde._elite_id[elite], null, TechniqueData.Shape.CIRCLE, PackedVector2Array([_at(SELF)]), PackedVector2Array([_at(SELF)]), 1.0, 2.0)
	_check(_held() == 4.0, "due gradi se un élite vicino sta per colpire", _held())
	var small: float = _squad._sprite_size(SELF)
	await _frames(40)
	_check(_squad._fear.swell(SELF) > 1.3 and small > 0.0, "e cresce davvero", _squad._fear.swell(SELF))
	_check(_squad._fear.pace(SELF) < 0.6, "ma va più piano", _squad._fear.pace(SELF))
	await _photo("paura")
	_check(_game.get_node("Hud").shown_gauge(SELF).begins_with("Paura 4") and _wheel.tab_line(SELF).contains("paura"), "si legge nella scheda e nella lista del Focus", [_game.get_node("Hud").shown_gauge(SELF), _wheel.tab_line(SELF)])
	await _clear()
	await _frames(60 * 10 + 10)
	_check(_held() == 3.0, "dopo un po' che è tranquillo ne perde uno", _held())
	await _clear()


func _test_gonfio() -> void:
	var pushed: Array[float] = []
	for held: int in [0, 5] as Array[int]:
		await _calm()
		await _ready_again(SELF)
		_hold(held)
		var from: Vector2 = _at(SELF)
		var i: int = _place(from + Vector2(1.5, 0.0), LIFE, true)
		await _launch(SELF, PUFF, from, from)
		await _frames(30)
		pushed.append(_horde._pos[i].distance_to(from) - 1.5)
		_check(_held() == 5.0, "si gonfia al massimo", _held())
		if held == 0:
			_check(_has(i, Horde.STATUS_SLOW), "rallenta chi spinge via", _horde._status[i])
			await _photo("gonfio")
			await _frames(60 * 4)
			_check(_held() == 5.0, "e per sei secondi non si sgonfia", _held())
			await _frames(60 * 9)
			_check(_held() < 5.0, "poi sì", _held())
		await _clear()
	_check(pushed[0] > pushed[1] * 2.0, "più era sgonfio e più spinge", pushed)


func _test_aria() -> void:
	_squad.set_stage(SELF, 1)
	for held: int in [0, 3] as Array[int]:
		await _calm()
		await _ready_again(SELF)
		_hold(held)
		var from: Vector2 = _at(SELF)
		var many: Array[int] = []
		for k: int in 6:
			many.append(_place(from + Vector2(3.0 + 1.4 * k, 1.2 * (k % 2))))
		var hops: Array[Vector2] = []
		var hear: Callable = func(at: Vector2, _attack: AttackInfo) -> void: hops.append(at)
		_horde.balloon_bounced.connect(hear)
		await _launch(SELF, AIR, from, from + Vector2(8.0, 0.0))
		await _frames(10)
		_check(_squad._fear.is_flying(SELF), "vola via", _at(SELF))
		await _photo("aria_%d" % held)
		await _until(func() -> bool: return not _squad._fear.is_flying(SELF), 400)
		_horde.balloon_bounced.disconnect(hear)
		_check(hops.size() == 3 + 4 * held, "con %d di paura rimbalza %d volte" % [held, 2 + 4 * held], hops.size())
		_check(_held() == 0.0, "e si sgonfia del tutto", _held())
		if held == 3:
			_check(many.all(func(i: int) -> bool: return _horde._hp[i] < LIFE and _has(i, Horde.STATUS_BURN)), "li prende tutti e sei, e bruciano", many.map(func(i: int) -> float: return LIFE - _horde._hp[i]))
			_check(_squad._held[SELF] == 0 and _at(SELF).distance_to(hops[-1]) < 2.0, "poi torna da sé", _at(SELF).distance_to(hops[-1]))
		await _clear()
	_squad.set_stage(SELF, 0)


func _test_permaloso() -> void:
	for on: bool in [true, false]:
		_give(SELF, "permaloso" if on else "")
		await _calm()
		await _ready_again(SELF)
		await _launch(SELF, GUARD, _tamer_at(), _tamer_at())
		await _frames(4)
		var i: int = _place(_tamer_at() + Vector2(0.6, 0.0))
		await _frames(2)
		_tamer.take_damage(5.0)
		await _frames(4)
		_check(_has(i, Horde.STATUS_SLOW) == on, "chi colpisce la sua bolla resta rallentato" if on else "senza la passiva no", _horde._status[i])
		await _clear()
	_give(SELF, "")


func _test_boccone() -> void:
	_give(SELF, "boccone_indigesto")
	for held: int in [2, 3] as Array[int]:
		await _calm()
		_hold(held)
		var elite: int = _elite(_at(SELF) + Vector2(3.0, 0.0))
		await _frames(3)
		_squad._last_striker = _horde._elite_id[elite]
		_squad.on_monster_struck(SELF, 5.0, null, true)
		await _frames(2)
		_check((_horde._stun_left[elite] > 0.5) == (held == 3) and (_held() == 0.0) == (held == 3), "con %d di paura l'élite %s" % [held, "resta stordito e lui si sgonfia" if held == 3 else "non sente niente"], [_horde._stun_left[elite], _held()])
		await _clear()
	_give(SELF, "")


func _test_scoppia() -> void:
	_squad.set_stage(SELF, 1)
	for on: bool in [true, false]:
		_give(SELF, "fino_a_scoppiare" if on else "")
		await _calm()
		await _ready_again(SELF)
		_hold(5.0)
		var i: int = _place(_at(SELF) + Vector2(3.0, 0.0))
		_squad.on_tamer_damaged(1.0)
		await _frames(8)
		_check(_squad._fear.is_flying(SELF) == on, "gonfio al massimo e spaventato ancora: parte da solo" if on else "senza la passiva resta lì", _held())
		await _until(func() -> bool: return not _squad._fear.is_flying(SELF), 400)
		if on:
			_check(_horde._hp[i] < LIFE and _squad._cooldown_left[_slot(SELF, AIR)] <= 0.0 and _held() == 0.0, "colpisce, gratis e senza ricarica", [_horde._hp[i], _held()])
		await _clear()
	_give(SELF, "")
	_squad.set_stage(SELF, 0)


func _test_mira() -> void:
	_squad.set_stage(SELF, 1)
	await _calm()
	await _ready_again(SELF)
	_hold(1.0)
	var from: Vector2 = _at(SELF)
	for k: int in 5:
		_place(from + Vector2(2.5 + 1.2 * k, 0.0))
	await _open_focus()
	_hold(1.0)
	await _aim_at(SELF, AIR, from + Vector2(5.0, 0.0))
	await _frames(10)
	_check(_horde._aim_picked.size() == 5, "si accendono quelli che prenderà rimbalzando", _horde._aim_picked.size())
	_check(_says("6 rimbalzi"), "e dice quanti rimbalzi farà", _aim.card_lines())
	await _photo("mira_aria")
	await _press(&"focus")
	await _frames(240)
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	await _calm()
	var before: int = evolution._progress[SELF]
	_hold(4.5)
	_squad._gauges.rise(SELF, 1.0)
	await _frames(3)
	_check(evolution._progress[SELF] == before + 1, "ogni volta che è gonfio al massimo conta per crescere", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	await _clear()
