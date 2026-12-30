class_name PorcupineTest
extends GroupSixLineTest
## L'istrice nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il sesto gruppo, e firme.md): lo Spillo, gli aculei, Pins and Needles, Bolt from the Blue, le tre passive e come evolve.
## Scena: scenes/tests/test_porcupine.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, spillo, aculei, punture, pins, saetta, contropiede, infilzati, fulmini, mira, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "spillo", "aculei", "punture", "pins", "saetta", "contropiede", "infilzati", "fulmini", "mira", "cresce"]
const MY_COUNT: int = 44
const FIRST: String = "signatures/pins_and_needles"
const LAST: String = "signatures/bolt_from_the_blue"


func _file_name() -> String:
	return "istrice"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _mate_moves() -> PackedStringArray:
	return [HIT]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _quills_of(i: int) -> int:
	return _horde._quills.counts[i]


func _plant(i: int, many: int) -> void:
	_horde._quills.plant(i, SELF, many)


func _test_spillo() -> void:
	await _calm()
	var i: int = _place(_at(SELF) + Vector2(6.0, 0.0))
	await _base()
	await _frames(40)
	_check(_horde._hp[i] < LIFE and _marked_by(i, "metal") and _quills_of(i) == 0, "un aculeo dritto da lontano: ferisce e lascia il segno di Metallo", [_horde._hp[i], _quills_of(i)])
	await _clear()
	await _calm()
	var elite: int = _elite(_at(SELF) + Vector2(6.0, 0.0))
	await _base()
	await _frames(40)
	_check(_quills_of(elite) == 1, "in un élite resta piantato", _quills_of(elite))
	await _base()
	await _frames(20)
	_check(_quills_of(elite) == 1, "al massimo uno ogni tre secondi", _quills_of(elite))
	await _frames(130)
	await _base()
	await _frames(40)
	_check(_quills_of(elite) == 2, "poi un altro", _quills_of(elite))
	await _clear()
	_weightless()


func _test_aculei() -> void:
	await _calm()
	var near: int = _place(_at(SELF) + Vector2(1.1, 0.0))
	var far: int = _place(_at(SELF) + Vector2(4.0, 0.0))
	await _frames(4)
	_check(_quills_of(near) == 1 and _quills_of(far) == 0, "chi lo tocca si porta via un aculeo", [_quills_of(near), _quills_of(far)])
	await _frames(60)
	_check(_quills_of(near) == 1, "uno ogni due secondi", _quills_of(near))
	await _frames(70)
	_check(_quills_of(near) == 2 and _held() == 2.0, "poi un altro, e li conta", [_quills_of(near), _held()])
	_check(_signs() == 2, "e si vedono piantati", _signs())
	_check(_game.get_node("Hud").shown_gauge(SELF) == "Aculei 2" and _wheel.tab_line(SELF).contains("aculei 2"), "si legge nella scheda e nella lista del Focus", [_game.get_node("Hud").shown_gauge(SELF), _wheel.tab_line(SELF)])
	_plant(near, 9)
	var elite: int = _elite(_at(SELF) + Vector2(5.0, 3.0))
	_plant(elite, 14)
	await _frames(2)
	_check(_quills_of(near) == 5 and _quills_of(elite) == 10 and _held() == 15.0, "al più cinque, un élite dieci", [_quills_of(near), _quills_of(elite), _held()])
	_check(_done(&"PINCUSHIONS") == 2 and _done(&"QUILLS_PLANTED") == 15, "e contano per crescere", _deeds)
	await _photo("aculei")
	await _clear()
	await _frames(5)
	_check(_held() == 0.0, "caduti loro, non ce ne sono più", _held())


func _test_punture() -> void:
	await _calm()
	var spot: Vector2 = _at(SELF) + Vector2(6.0, 0.0)
	var one: int = _place(spot)
	var two: int = _place(spot + Vector2(0.9, 0.0))
	var far: int = _place(spot + Vector2(5.0, 0.0))
	_plant(one, 4)
	await _frames(70)
	var first: float = LIFE - _horde._hp[two]
	_check(first > 0.0 and _horde._hp[one] == LIFE and _horde._hp[far] == LIFE, "punge chi gli è attaccato, non chi lo porta né chi è lontano", [first, _horde._hp[one], _horde._hp[far]])
	_check(absf(first - 4.0 * 0.1 * _squad._base_damage(SELF)) < 0.05 * first, "ogni aculeo fa un decimo del suo attacco base", [first, _squad._base_damage(SELF)])
	await _frames(60)
	_check(absf((LIFE - _horde._hp[two]) - first * 2.0) < 0.1 * first, "una volta al secondo", LIFE - _horde._hp[two])
	await _clear()


func _test_pins() -> void:
	for stage: int in [0, 1] as Array[int]:
		_squad.set_stage(SELF, stage)
		await _calm()
		await _ready_again(SELF)
		var from: Vector2 = _at(SELF)
		var i: int = _place(from + Vector2(2.6, 0.0))
		var far: int = _place(from + Vector2(7.0, 0.0))
		await _launch(SELF, FIRST, from, from)
		await _frames(4)
		_check(_quills_of(i) == stage + 1 and _quills_of(far) == 0, "pianta un aculeo, sono ancora morbidi" if stage == 0 else "da grande due", [_quills_of(i), _quills_of(far)])
		if stage == 1:
			_check(_horde._hp[i] < LIFE and _horde._armor_left[i] > 0.0, "ferisce e rompe l'armatura", [_horde._hp[i], _horde._armor_left[i]])
			await _photo("pins")
		await _clear()
	_squad.set_stage(SELF, 0)


func _test_saetta() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	_check(_squad._gauges.refusal(SELF, _live(SELF, LAST), 0.0) == "Serve almeno un aculeo", "senza aculei non parte", _squad._gauges.refusal(SELF, _live(SELF, LAST), 0.0))
	var from: Vector2 = _at(SELF)
	var most: int = _place(from + Vector2(5.0, 0.0))
	var some: int = _place(from + Vector2(-9.0, 4.0))
	var none: int = _place(from + Vector2(5.0, 6.0))
	var away: int = _place(from + Vector2(0.0, 18.0))
	_plant(most, 5)
	_plant(some, 2)
	_plant(away, 2)
	await _frames(4)
	await _launch(SELF, LAST, from, from)
	await _frames(3)
	await _photo("saetta")
	await _frames(10)
	var dealt: Array[float] = []
	for i: int in [most, some, away, none] as Array[int]:
		dealt.append(LIFE - _horde._hp[i])
	_check(dealt[1] > 0.0 and dealt[2] > 0.0 and dealt[3] == 0.0, "cade su tutti quelli che hanno un aculeo, anche lontanissimo, e su nessun altro", dealt)
	_check(absf(dealt[0] / dealt[1] - 2.0 * 2.0 / 1.4) < 0.05, "chi ne ha di più prende il doppio, e +20% per aculeo", dealt)
	_check(_horde._charge_left[some] > 0.0 or _has(some, Horde.STATUS_CHARGED), "e li lascia carichi")
	_check(_quills_of(most) == 0 and _held() == 0.0, "poi gli aculei non ci sono più", [_quills_of(most), _held()])
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_contropiede() -> void:
	for on: bool in [true, false]:
		_give(SELF, "contropiede" if on else "")
		await _calm()
		var i: int = _place(_tamer_at() + Vector2(0.8, 0.0))
		var shield: TechniqueData = _file("common/riparo").duplicate()
		var made: AttackInfo = AttackInfo.new(0.0, _squad.monsters[SELF].primary_type, false)
		made.source = SELF
		made.technique = shield
		_combat._raise_guard(shield, made)
		_horde._struck_tamer_at[i] = _horde._anim_time
		_combat.on_shield_absorbed(0.1)
		_check(_has(i, Horde.STATUS_UNBALANCED) == on, "chi colpisce il suo scudo perde l'equilibrio" if on else "senza la passiva no", _horde._status[i])
		if on:
			_horde._mixed.clear_state(i, HordeMixed.State.UNBALANCED)
			_horde._struck_tamer_at[i] = _horde._anim_time
			_combat.on_shield_absorbed(0.1)
			_check(not _has(i, Horde.STATUS_UNBALANCED), "una volta a testa", _horde._status[i])
		await _clear()
	_give(SELF, "")


func _test_infilzati() -> void:
	for on: bool in [true, false]:
		_give(SELF, "infilzati" if on else "")
		await _calm()
		var spot: Vector2 = _at(SELF) + Vector2(6.0, 0.0)
		var one: int = _place(spot, LIFE, true)
		var two: int = _place(spot + Vector2(1.8, 0.0), LIFE, true)
		_plant(one, 2)
		var push: AttackInfo = AttackInfo.new(1.0, null, false)
		push.source = FERRET_HERE
		push.leaves_mark = false
		push.knockback = 4.0
		_horde.on_area_damage_requested(TechniqueData.Shape.LINE, spot + Vector2(-0.6, 0.0), spot + Vector2(0.2, 0.0), 0.1, push)
		await _frames(3)
		_check((_has(one, Horde.STATUS_STUN) and _has(two, Horde.STATUS_STUN)) == on, "spinto addosso a un altro: fermi tutti e due" if on else "senza la passiva no", [_horde._status[one], _horde._status[two]])
		if on:
			await _photo("infilzati")
			await _frames(110)
			_check(_has(one, Horde.STATUS_STUN), "per due secondi")
		await _clear()
	_give(SELF, "")


func _test_fulmini() -> void:
	for on: bool in [true, false]:
		_give(SELF, "attira_fulmini" if on else "")
		await _calm()
		var spot: Vector2 = _at(SELF) + Vector2(6.0, 0.0)
		var hit: int = _place(spot)
		var most: int = _place(spot + Vector2(0.0, 7.0))
		_plant(most, 3)
		_hit_with(hit, FERRET_HERE, 10.0, "lightning", 910001 + int(on))
		var share: float = (LIFE - _horde._hp[most]) / maxf(LIFE - _horde._hp[hit], 0.01)
		_check((_quills_of(most) == 2 and absf(share - 0.5) < 0.26) == on, "il fulmine di un compagno colpisce a metà anche chi ha più aculei, e ne usa uno" if on else "senza la passiva no", [_quills_of(most), share])
		if on:
			_hit_with(hit, FERRET_HERE, 10.0, "fire", 910005)
			_hit_with(hit, SELF, 10.0, "lightning", 910006)
			_check(_quills_of(most) == 2, "un altro elemento, o una sua mossa, no", _quills_of(most))
		await _clear()
	_give(SELF, "")


func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	for k: int in 4:
		_plant(_place(_tamer_at() + Vector2(3.0 + k, -2.0 + k)), k)
	await _frames(4)
	await _open_focus()
	await _aim_at(SELF, LAST, _at(SELF))
	await _frames(10)
	_check(_aim._enemy_count == 3 and _aim.why_not() == "", "la mira segna solo chi ha aculei", [_aim._enemy_count, _aim.why_not()])
	_check(_aim._quilled.size() == 3 and _aim._quilled[0].distance_to(_tamer_at() + Vector2(6.0, 1.0)) < 1.5, "e una linea li unisce, a partire da chi ne ha di più", _aim._quilled)
	await _photo("mira_saetta")
	await _press(&"focus")
	await _frames(240)
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	_squad.set_stage(SELF, 0)
	await _calm()
	var before: int = evolution._progress[SELF]
	_plant(_place(_at(SELF) + Vector2(6.0, 0.0)), 3)
	await _frames(4)
	_check(evolution._progress[SELF] == before + 3, "ogni aculeo piantato conta per crescere", evolution._progress[SELF] - before)
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	await _clear()
