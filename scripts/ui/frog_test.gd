class_name FrogTest
extends GroupSevenLineTest
## La rana che medita nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il settimo gruppo, e firme.md): il Tonfo,
## la calma, Deep Breath, Eye of the Storm, le tre passive e come evolve.
## Scena: scenes/tests/test_frog.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, tonfo, calma, respiro, ciclone, centro, sonno, acqua, correre, mira, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "tonfo", "calma", "respiro", "ciclone", "centro", "sonno", "acqua", "correre", "mira", "cresce"]
const MY_COUNT: int = 67
const FIRST: String = "signatures/deep_breath"
const LAST: String = "signatures/eye_of_the_storm"


func _file_name() -> String:
	return "rana"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _mate_moves() -> PackedStringArray:
	return [HIT, "fire/flare"]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _calm() -> void:
	await super._calm()
	_hold(0.0)


func _whole() -> void:
	_tamer.hp = _tamer.data.max_hp
	_tamer._shielded = false
	_tamer._pending_damage = 0.0


## Niente può ferire il domatore, così la calma resta quella che serve.
func _safe() -> void:
	_whole()
	_tamer._shielded = true
	_tamer._shield_share = 1.0
	_tamer._shield_amount = 0.0
	_tamer._shield_limited = false
	_tamer._shield_hits_left = 0


func _test_tonfo() -> void:
	for calm: float in [0.0, 5.0] as Array[float]:
		await _calm()
		_safe()
		_hold(calm)
		await _frames(150)
		var lift: float = _squad._calm.lift_of(SELF)
		var near: int = _place(_at(SELF) + Vector2(-1.6, 0.0), LIFE, true)
		var edge: int = _place(_at(SELF) + Vector2(0.0, 3.6), LIFE, true)
		var was: Vector2 = _horde._pos[near]
		var from: Vector2 = _at(SELF)
		await _base()
		if calm > 0.0:
			await _photo("tonfo")
		await _frames(10)
		if calm == 0.0:
			_check(_lost(near) > 0.0 and _lost(edge) == 0.0 and _marked_by(near, "water"), "colpisce chi ha attorno, e lascia il segno d'Acqua", [_lost(near), _lost(edge)])
			_check((_horde._pos[near] - was).dot((was - from).normalized()) > 0.6, "e lo spinge via di un passo", [was, _horde._pos[near], from])
			_check(lift < 0.05, "senza calma sta a terra", lift)
		else:
			_check(_lost(edge) > 0.0, "con la calma l'anello è più largo", _lost(edge))
			_check(lift > 0.35, "e lei sta più in alto", lift)
		await _clear()


func _test_calma() -> void:
	await _calm()
	_whole()
	await _frames(480)
	_check(_squad._calm.points(SELF) == 1, "un punto ogni otto secondi", _held())
	_hold(4.9)
	await _frames(120)
	_check(_held() == 5.0, "fino a cinque", _held())
	_tamer.take_damage(3.0)
	_check(_held() == 2.0, "se ti feriscono si dimezza: da cinque a due", _held())
	_tamer.take_damage(3.0)
	_check(_held() == 1.0, "poi a uno", _held())
	_hold(5.0)
	_tamer._shielded = true
	_tamer._shield_share = 1.0
	_tamer._shield_amount = 0.0
	_tamer.take_damage(3.0)
	_check(_held() == 5.0, "un colpo fermato dallo scudo non la tocca", _held())
	_whole()
	_tamer.on_life_cost_requested(0.05) if _tamer.has_method("on_life_cost_requested") else _tamer.pay_life(0.05)
	await _frames(2)
	_check(_held() == 5.0, "né la vita che spendi tu", _held())
	_check(_wheel.tab_line(SELF).contains("calma 5/5"), "si legge nella lista del Focus", _wheel.tab_line(SELF))
	_whole()


func _test_respiro() -> void:
	for calm: float in [2.0, 5.0] as Array[float]:
		await _calm()
		await _ready_again(SELF)
		_hold(calm)
		var slots: Array = range(_squad._techniques.size()).filter(func(k: int) -> bool: return _squad._technique_owner[k] == FERRET_HERE)
		_squad._cooldown_left[slots[0]] = 40.0
		_squad._cooldown_left[slots[1]] = 20.0
		var mine: int = range(_squad._techniques.size()).filter(func(k: int) -> bool: return _squad._technique_owner[k] == SELF and _squad._techniques[k].display_name == "Eye of the Storm")[0]
		_squad._cooldown_left[mine] = 20.0
		await _launch(SELF, FIRST, _at(SELF), _at(SELF))
		await _frames(60)
		var went: float = (20.0 - _squad._cooldown_left[slots[1]]) / (20.0 - _squad._cooldown_left[mine])
		_check(absf(went - 2.0) < 0.25, "le mosse dei compagni si ricaricano il doppio delle sue", went)
		_check((_squad._cooldown_left[slots[0]] == 0.0) == (calm == 5.0), "a calma piena la mossa che aspetta di più è subito pronta" if calm == 5.0 else "a calma bassa no", _squad._cooldown_left[slots[0]])
		_check(_held() >= calm - 0.01, "e la calma resta", _held())
		var left: Array = _squad._boosts.map(func(boost: Array) -> float: return boost[4])
		_check(left.size() == 2 and absf(left[0] - (4.0 + calm)) < 0.2, "cinque secondi, più uno per punto", left)
		if calm == 5.0:
			_check(_done(&"DEEP_CALM") == 1, "e conta per imparare Second Wind", _deeds)
		_squad._boosts.clear()


func _test_ciclone() -> void:
	_squad.set_stage(SELF, 2)
	for calm: float in [0.0, 5.0] as Array[float]:
		await _calm()
		_safe()
		await _ready_again(SELF)
		_hold(calm)
		var center: Vector2 = _tamer_at()
		var one: int = _place(center + Vector2(3.4, 0.0), LIFE, true)
		var out: int = _place(center + Vector2(8.5, 0.0), LIFE, true)
		var elite: int = _elite(center + Vector2(0.0, 3.4))
		_horde._pin_left[elite] = 0.0
		await _launch(SELF, LAST, _at(SELF), _at(SELF))
		await _frames(45)
		var turned: float = absf((_horde._pos[one] - center).angle())
		_check(turned > 0.6 and _horde._pos[one].distance_to(center) > _combat._wards[0].hole and _horde._pos[one].distance_to(center) < _combat._wards[0].radius, "chi è nell'anello viene trascinato in tondo", [turned, _horde._pos[one].distance_to(center)])
		_check(_lost(one) > 0.0 and _lost(out) == 0.0, "e si ferisce, chi è fuori no", [_lost(one), _lost(out)])
		_check(_horde._pos[elite].distance_to(center + Vector2(0.0, 3.4)) < 0.3 and _has(elite, Horde.STATUS_SLOW), "un élite non si sposta: rallenta", [_horde._pos[elite], _has(elite, Horde.STATUS_SLOW)])
		if calm == 5.0:
			await _photo("ciclone")
		await _frames(60)
		_check(not _combat._wards.is_empty(), "dura tre secondi")
		await _frames(90)
		_check(_combat._wards.is_empty() == (calm == 0.0), "poi finisce" if calm == 0.0 else "con cinque punti dura ancora", _combat._wards.size())
		if calm == 5.0:
			_check(_combat._wards[0].radius > 5.0, "ed è più largo", _combat._wards[0].radius)
			await _frames(300)
			_check(_combat._wards.is_empty(), "otto secondi in tutto")
			_check(_held() == 5.0, "e la calma non si spende", _held())
		await _clear()
	_squad.set_stage(SELF, 0)


func _test_centro() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	_safe()
	await _ready_again(SELF)
	_hold(3.0)
	var center: Vector2 = _tamer_at()
	var inside: int = _place(center + Vector2(1.0, 0.4), LIFE, true)
	_horde._speed[inside] = 1.5
	var coming: int = _place(center + Vector2(-6.5, 0.0), LIFE, true)
	_horde._speed[coming] = 2.5
	await _launch(SELF, LAST, _at(SELF), _at(SELF))
	var least: float = INF
	for k: int in 200:
		await _frames(1)
		if k > 30:
			least = minf(least, minf(_horde._pos[inside].distance_to(center), _horde._pos[coming].distance_to(center)))
	_check(least > 2.1, "chi era in mezzo finisce nell'anello, e nessuno entra", least)
	await _clear()
	_squad.set_stage(SELF, 0)


func _slow(i: int, seconds: float) -> void:
	_horde._apply_statuses(i, 0.4, seconds, 0.0)


# Il colpo di una mossa di un compagno, che può fare reazione.
func _react(i: int, source: int, element: String, launch: int) -> void:
	var blow: AttackInfo = AttackInfo.new(5.0, load("res://data/types/%s.tres" % element), false)
	blow.source = source
	blow.launch = launch
	blow.can_react = true
	blow.technique = _live(FERRET_HERE, HIT)
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 0.05, blow)


func _test_sonno() -> void:
	for on: bool in [true, false]:
		_give(SELF, "ninna_nanna" if on else "")
		await _calm()
		_safe()
		_hold(3.2)
		var slow: int = _place(_at(SELF) + Vector2(2.0, 0.0), LIFE, true)
		var fast: int = _place(_at(SELF) + Vector2(-2.0, 0.0))
		_slow(slow, 30.0)
		await _frames(150)
		_check(not _has(slow, Horde.STATUS_STUN), "non subito")
		await _frames(45)
		_check(_has(slow, Horde.STATUS_STUN) == on, "chi è lento da tre secondi vicino a lei si addormenta" if on else "senza la passiva no", _horde._status[slow])
		if not on:
			await _clear()
			continue
		_check(not _has(fast, Horde.STATUS_STUN), "chi non è lento no")
		await _photo("sonno")
		await _base()
		_check(_has(slow, Horde.STATUS_STUN), "il suo Tonfo non lo sveglia")
		_hit_with(slow, FERRET_HERE, 10.0)
		await _frames(3)
		_check(not _has(slow, Horde.STATUS_STUN), "il colpo di un altro sì")
		await _frames(240)
		_check(not _has(slow, Horde.STATUS_STUN), "e non ci ricasca")
		await _clear()
		_hold(2.0)
		var other: int = _place(_at(SELF) + Vector2(2.0, 0.0))
		_slow(other, 30.0)
		await _frames(240)
		_check(not _has(other, Horde.STATUS_STUN), "con la calma sotto tre non succede", _held())
		await _clear()
	_give(SELF, "")


func _test_acqua() -> void:
	for on: bool in [true, false]:
		_give(SELF, "acqua_cheta" if on else "")
		await _calm()
		_safe()
		_hold(5.0)
		await _frames(3)
		var i: int = _place(_at(SELF) + Vector2(5.0, 0.0))
		_leave_mark(i, "water")
		_react(i, FERRET_HERE, "fire", 920001 + int(on))
		_check(_marked_by(i, "water") == on, "dopo la reazione il segno d'Acqua resta" if on else "senza la passiva se ne va", _horde._mark[i])
		if on:
			_react(i, JELLY_HERE, "lightning", 920005)
			_check(not _marked_by(i, "water"), "una volta sola a raffica", _horde._mark[i])
			_squad._calm.open_burst()
			await _frames(2)
			_leave_mark(i, "water")
			_react(i, FERRET_HERE, "fire", 920007)
			_check(_marked_by(i, "water"), "alla raffica dopo di nuovo", _horde._mark[i])
			_hold(4.0)
			_squad._calm.open_burst()
			await _frames(2)
			_leave_mark(i, "water")
			_react(i, FERRET_HERE, "fire", 920009)
			_check(not _marked_by(i, "water"), "solo con la calma al massimo", _horde._mark[i])
		await _clear()
	_give(SELF, "")


func _test_correre() -> void:
	for on: bool in [true, false]:
		_give(SELF, "lascia_correre" if on else "")
		await _calm()
		_whole()
		_hold(5.0)
		await _frames(3)
		var before: int = _tamer.hp
		_tamer.take_damage(8.0)
		_check((_tamer.hp == before) == on, "il primo colpo non fa niente" if on else "senza la passiva ferisce", [_tamer.hp, before])
		_check(_held() == (0.0 if on else 2.0), "e la calma va a zero" if on else "e la calma si dimezza", _held())
		_tamer.take_damage(8.0)
		_check(_tamer.hp < before, "il secondo ferisce", _tamer.hp)
		_whole()
	_give(SELF, "")


func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	_safe()
	await _ready_again(SELF)
	_hold(5.0)
	_place(_tamer_at() + Vector2(4.0, 0.0))
	_place(_tamer_at() + Vector2(12.0, 0.0))
	await _open_focus()
	await _aim_at(SELF, LAST, _at(SELF))
	await _frames(10)
	_check(_aim._enemy_count == 1, "la mira conta chi è nel cerchio", _aim._enemy_count)
	await _photo("mira_ciclone")
	await _press(&"focus")
	await _frames(60)
	await _calm()
	await _ready_again(SELF)
	_hold(5.0)
	await _open_focus()
	await _aim_at(SELF, FIRST, _at(SELF))
	await _frames(10)
	_check(_says("subito pronta"), "e dice cosa succede a calma piena", _aim.card_lines())
	await _press(&"focus")
	await _frames(240)
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	_squad.set_stage(SELF, 0)
	await _calm()
	_safe()
	var before: int = evolution._progress[SELF]
	_hold(4.99)
	await _frames(10)
	_check(evolution._progress[SELF] == before + 1, "arrivare alla calma massima conta per crescere", evolution._progress[SELF] - before)
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	_squad.set_stage(SELF, 1)
	_deeds.clear()
	await _frames(130)
	_check(_done(&"GAUGE_FULL_SECONDS") in [2, 3], "poi contano i secondi a calma piena", _deeds)
	_squad.set_stage(SELF, 0)
