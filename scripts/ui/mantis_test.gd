class_name MantisTest
extends GroupEightLineTest
## La canocchia nella partita (docs/nuovo_sistema/gli_altri_mostri.md, l'ottavo gruppo, e firme.md): il gancio, le
## bolle e i loro colori, Punch-Drunk, Burst Your Bubble, le tre passive e come evolve.
## Scena: scenes/tests/test_mantis.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, gancio, bolle, colori, suonato, tutte, colpo, bluff, due, mira, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "gancio", "bolle", "colori", "suonato", "tutte", "colpo", "bluff", "due", "mira", "cresce"]
const MY_COUNT: int = 44
const FIRST: String = "signatures/punch_drunk"
const LAST: String = "signatures/burst_your_bubble"
const FLAME: String = "fire/flare"


func _file_name() -> String:
	return "canocchia"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _bubbles(i: int) -> int:
	return _horde._bubbles.count_on(i)


func _plant(i: int, many: int) -> void:
	_horde._bubbles.plant(i, SELF, many)


func _test_gancio() -> void:
	await _calm()
	var near: int = _place(_at(SELF) + Vector2(1.2, 0.0))
	var other: int = _place(_at(SELF) + Vector2(1.4, 0.5))
	await _base()
	_check(_lost(near) > 0.0 and _lost(other) == 0.0, "un pugno a uno solo", [_lost(near), _lost(other)])
	_check(_marked_by(near, "water") and _bubbles(near) == 1, "lascia il segno d'Acqua e una bolla", _bubbles(near))
	for k: int in 4:
		await _base()
	_check(_bubbles(near) == 3, "al più tre per nemico", _bubbles(near))
	_check(_held() == 3.0, "e la riserva le conta", _held())
	await _photo("gancio")
	await _clear()
	_weightless()


func _test_bolle() -> void:
	await _calm()
	var foe: int = _place(_at(SELF) + Vector2(5.0, 0.0))
	var near: int = _place(_horde._pos[foe] + Vector2(0.9, 0.0))
	var far: int = _place(_horde._pos[foe] + Vector2(3.5, 0.0))
	_plant(foe, 2)
	await _frames(240)
	_check(_bubbles(foe) == 2 and _lost(foe) == 0.0, "dopo quattro secondi sono ancora lì", [_bubbles(foe), _lost(foe)])
	await _frames(90)
	_check(_bubbles(foe) == 0 and _lost(foe) > 0.0, "dopo cinque scoppiano", [_bubbles(foe), _lost(foe)])
	_check(_lost(near) > 0.0 and _marked_by(near, "water") and _lost(far) == 0.0, "e feriscono chi è accanto, col loro segno", [_lost(near), _lost(far)])
	_check(_done(&"BUBBLES_POPPED") == 2, "ognuna conta", _deeds)
	_plant(near, 1)
	var by: int = _place(_horde._pos[near] + Vector2(0.0, 0.9))
	var by_uid: int = _horde._uid[by]
	var lost: float = _lost(by)
	_kill(near)
	await _frames(3)
	_check(_lost(_index(by_uid)) > lost, "se il nemico cade, scoppia lì", _lost(_index(by_uid)) - lost)
	var elite: int = _elite(_at(SELF) + Vector2(0.0, 6.0))
	_plant(elite, 9)
	_check(_bubbles(elite) == 5, "un élite ne tiene cinque", _bubbles(elite))
	await _clear()


func _test_colori() -> void:
	await _calm()
	var foe: int = _place(_at(SELF) + Vector2(5.0, 0.0))
	_plant(foe, 1)
	_strike_with(foe, SELF, FLAME)
	_check((_horde._bubbles._sets[foe][0] as HordeBubbles.Bubble).element.element_state == TypeData.ElementState.SLOW, "una mossa sua non le colora")
	_strike_with(foe, FERRET_HERE, FLAME)
	_check((_horde._bubbles._sets[foe][0] as HordeBubbles.Bubble).element == _file(FLAME).type, "quella di un compagno sì")
	var near: int = _place(_horde._pos[foe] + Vector2(0.9, 0.0))
	await _photo("colori")
	(_horde._bubbles._sets[foe][0] as HordeBubbles.Bubble).left = 0.01
	await _frames(3)
	_check(_marked_by(near, "fire") and _done(&"BUBBLES_COLORED") == 1, "e scoppiando lascia il segno di quel colore", _deeds)
	await _clear()


func _test_suonato() -> void:
	await _calm()
	await _ready_again(SELF)
	var spot: Vector2 = _at(SELF) + Vector2(5.0, 0.0)
	var foe: int = _place(spot)
	var by: int = _place(spot + Vector2(0.4, 0.9))
	var uid: int = _horde._uid[foe]
	await _launch(SELF, FIRST, spot, spot)
	await _until(func() -> bool: return _bubbles(foe) > 0, 60)
	_check(_bubbles(foe) >= 2 and _lost(foe) > 0.0 and _has(foe, Horde.STATUS_SLOW), "un pugno solo: ferisce, rallenta e lascia tre bolle", [_bubbles(foe), _lost(foe)])
	_check(_lost(by) == 0.0, "a uno solo", _lost(by))
	_check(_horde._wiles.ways[foe] == HordeWiles.Way.REELING, "e barcolla")
	_horde._pos[by] = _horde._pos[_index(uid)] + Vector2(0.7, 0.0)
	await _frames(4)
	_check(_bubbles(by) == 1, "chi urta ne prende una anche lui, una volta sola", _bubbles(by))
	await _photo("suonato")
	await _frames(290)
	_check(_horde._wiles.ways[_index(uid)] != HordeWiles.Way.REELING, "dopo quattro secondi si riprende")
	await _clear()
	await _calm()
	await _ready_again(SELF)
	var elite: int = _elite(_at(SELF) + Vector2(5.0, 0.0))
	await _launch(SELF, FIRST, _horde._pos[elite], _horde._pos[elite])
	await _until(func() -> bool: return _bubbles(elite) > 0, 60)
	_check(_horde._wiles.ways[elite] != HordeWiles.Way.REELING and _bubbles(elite) == 3, "un élite non barcolla, ma le bolle le tiene", _bubbles(elite))
	await _clear()


func _test_tutte() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	_check(_squad._gauges.refusal(SELF, _squad._techniques[_slot(SELF, LAST)], _held()) != "", "senza bolle non parte")
	var one: int = _place(_at(SELF) + Vector2(5.0, 0.0))
	var three: int = _place(_at(SELF) + Vector2(-9.0, 0.0))
	var near: int = _place(_horde._pos[three] + Vector2(0.9, 0.0))
	var lone: int = _place(_at(SELF) + Vector2(0.0, 9.0))
	_plant(lone, 1)
	_plant(one, 1)
	_plant(three, 3)
	_strike_with(one, FERRET_HERE, FLAME)
	var before: float = _lost(one)
	await _frames(3)
	await _launch(SELF, LAST, _at(SELF), _at(SELF))
	await _photo("tutte")
	await _frames(3)
	var single: float = _lost(one) - before
	_check(single > 0.0 and _bubbles(one) == 0 and _bubbles(three) == 0, "scoppiano tutte, dovunque siano", [single, _bubbles(one), _bubbles(three)])
	_check(_marked_by(one, "fire") and _marked_by(near, "water"), "ognuna col suo colore")
	_check(absf(_lost(three) / _lost(lone) - 2.25) < 0.05, "sullo stesso nemico dalla seconda in poi vale metà (e un quarto in più perché la prima l'ha rallentato)", [_lost(three), _lost(lone)])
	_check(_done(&"BUBBLES_AT_ONCE") == 5, "e conta quante insieme", _deeds)
	await _clear()
	_squad.set_stage(SELF, 0)


func _test_colpo() -> void:
	var attacks: EliteAttacks = _game.get_node("EliteAttacks")
	for on: bool in [true, false]:
		_give(SELF, "colpo_su_colpo" if on else "")
		await _calm()
		var elite: int = _elite(_at(SELF) + Vector2(6.0, 0.0))
		await _frames(4)
		_squad._last_striker = _horde._elite_id[elite]
		attacks.monster_struck.emit(SELF, 1.0, _file(FLAME).type, true)
		await _frames(2)
		_check((_bubbles(elite) == 1 and _lost(elite) > 0.0) == on, "se un élite la prende gli torna un pugno, con la bolla" if on else "senza la passiva no", [_bubbles(elite), _lost(elite)])
		await _clear()
	_give(SELF, "")


func _test_bluff() -> void:
	var attacks: EliteAttacks = _game.get_node("EliteAttacks")
	_give(SELF, "bluff")
	await _calm()
	var near: int = _place(_at(SELF) + Vector2(2.5, 0.0))
	_squad.on_monster_life_changed(SELF, 50.0, 100.0)
	_check(not attacks._bluffs.has(SELF), "a metà vita niente")
	_squad.on_monster_life_changed(SELF, 30.0, 100.0)
	await _frames(1)
	_check(_has(near, Horde.STATUS_TERROR), "sotto un terzo chi è vicino si spaventa", _horde._status[near])
	_check(attacks._bluffs.has(SELF) and not attacks._can_target(SELF), "e gli élite non la mirano")
	await _photo("bluff")
	await _frames(370)
	_check(attacks._can_target(SELF), "per sei secondi")
	_squad.on_monster_life_changed(SELF, 60.0, 100.0)
	_squad.on_monster_life_changed(SELF, 20.0, 100.0)
	await _frames(1)
	_check(not attacks._bluffs.has(SELF), "una volta al minuto")
	_squad.on_monster_life_changed(SELF, 100.0, 100.0)
	_give(SELF, "")
	await _clear()


func _test_due() -> void:
	for on: bool in [true, false]:
		_give(SELF, "due_colori" if on else "")
		await _calm()
		var foe: int = _place(_at(SELF) + Vector2(5.0, 0.0))
		_plant(foe, 1)
		_strike_with(foe, FERRET_HERE, FLAME)
		_horde._mark[foe] = 0
		var made: Array[int] = [0]
		var count: Callable = func(_r: ReactionData, _p: PackedVector2Array, _l: PackedVector2Array, _s: int) -> void: made[0] += 1
		_horde.reactions_triggered.connect(count)
		(_horde._bubbles._sets[foe][0] as HordeBubbles.Bubble).left = 0.01
		await _frames(3)
		_horde.reactions_triggered.disconnect(count)
		_check((made[0] > 0) == on, "Acqua e Fuoco nella stessa bolla: scoppiando reagisce da sola" if on else "senza la passiva no", made[0])
		await _clear()
	_give(SELF, "")


func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	var foe: int = _place(_at(SELF) + Vector2(4.0, 0.0))
	_plant(foe, 2)
	await _frames(3)
	await _open_focus()
	await _aim_at(SELF, LAST, _at(SELF))
	await _frames(12)
	_check(_says("2 bolle in campo") and _aim._enemy_count == 1, "la mira dice quante bolle ci sono e chi le ha", _aim.card_lines())
	await _photo("mira_tutte")
	await _press(&"focus")
	await _frames(120)
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	_squad.set_stage(SELF, 0)
	await _calm()
	var foe: int = _place(_at(SELF) + Vector2(5.0, 0.0))
	_plant(foe, 2)
	for bubble: HordeBubbles.Bubble in _horde._bubbles._sets[foe]:
		bubble.left = 0.01
	await _frames(3)
	_check(evolution._progress[SELF] == 2, "ogni bolla scoppiata conta per crescere", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	await _clear()
