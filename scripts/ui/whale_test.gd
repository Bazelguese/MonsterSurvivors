class_name WhaleTest
extends GroupElevenLineTest
## La megattera nella partita (l'undicesimo gruppo di docs/nuovo_sistema/): la marea che sale e scende, la pinnata, Turn
## the Tide, Swallow Whole, le tre passive e come evolve.
## Scena: scenes/tests/test_whale.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, marea, pinna, gira, bocca, relitti, spiaggiati, canzone, mira, cresce, sella
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "marea", "pinna", "gira", "bocca", "relitti", "spiaggiati", "canzone", "mira", "cresce", "sella"]
const MY_COUNT: int = 58
const FIRST: String = "signatures/turn_the_tide"
const LAST: String = "signatures/swallow_whole"
const PIT: String = "common/buca"


func _file_name() -> String:
	return "megattera"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _mate_moves() -> PackedStringArray:
	return [HIT, PIT]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


# La marea com'è adesso, e ferma lì: sale o scende, e non gira da sola.
func _set_tide(rising: bool) -> void:
	_squad._gauges._put(SELF, 1.0 if rising else 0.0)
	_squad._tide._left[SELF] = 999.0
	_horde._tides.dropped(SELF)


func _far(i: int) -> float:
	return _horde._pos[i].distance_to(_at(SELF))


func _test_marea() -> void:
	await _stage(0)
	_squad._tide._left[SELF] = 8.0
	_squad._gauges._put(SELF, 1.0)
	await _frames(2)
	var me: Vector2 = _at(SELF)
	var near: int = _place(me + Vector2(3.0, 0.0), LIFE, true)
	var off: int = _place(me + Vector2(13.0, 0.0), LIFE, true)
	var elite: int = _elite(me + Vector2(0.0, 4.0))
	_horde._pin_left[elite] = 0.0
	var from_tamer: float = _horde._pos[near].distance_to(_tamer_at())
	var stood: Vector2 = _horde._pos[elite]
	await _frames(60)
	await _photo("sale")
	_check(_horde._pos[near].distance_to(_tamer_at()) > from_tamer + 0.6, "salendo spinge piano i nemici lontano da te", _horde._pos[near].distance_to(_tamer_at()) - from_tamer)
	_check(_marked_by(near, "water"), "e li bagna")
	_check(not _marked_by(off, "water"), "chi è fuori dall'acqua no")
	_check(_marked_by(elite, "water") and _horde._pos[elite].distance_to(stood) < 0.05, "un élite si bagna ma non si sposta", _horde._pos[elite].distance_to(stood))
	_leave_mark(near, "fire")
	await _frames(5)
	_check(_marked_by(near, "fire"), "il segno di un compagno resta il suo")
	_squad._held[SELF] = 1
	_squad._tide._left[SELF] = 0.02
	await _frames(3)
	_check(not _squad._tide.is_rising(SELF) and _held() == 0.0 and _near(_squad._tide._left[SELF], 8.0, 0.1), "dopo otto secondi si gira", _squad._tide._left[SELF])
	var gap: float = _far(near)
	_stand(SELF, me)
	await _frames(60)
	await _photo("scende")
	_check(_far(near) < gap - 0.9, "scendendo li tira verso di lei", [gap, _far(near)])
	_check(_done(&"TIDES_TURNED") == 0, "con meno di cinque nemici dentro il giro non conta", _deeds)
	_stand(SELF, me)
	await _frames(240)
	_check(_far(near) < 1.6 and _far(near) > 0.6, "fino ad averli accanto", _far(near))
	_check(_done(&"HEAPED") == 1, "e li conta come ammucchiati, una volta a testa", _deeds)
	_squad._held[SELF] = 0
	await _clear()
	_check(_squad.sights.tides.has(SELF) and _near(_squad.sights.tides[SELF][1], 6.0 * _squad._stat_multiplier(SELF, MonsterData.Stat.AREA), 0.05), "allo stadio 1 arriva a sei passi", _squad.sights.tides)
	await _stage(2)
	_check(_near(_squad.sights.tides[SELF][1], 10.0 * _squad._stat_multiplier(SELF, MonsterData.Stat.AREA), 0.05), "allo stadio 3 a dieci", _squad.sights.tides)
	await _stage(0)


func _test_pinna() -> void:
	await _stage(0)
	for rising: bool in [true, false]:
		_set_tide(rising)
		_squad.monsters[SELF].gauge.push_speed = 0.0
		_squad.monsters[SELF].gauge.pull_speed = 0.0
		var near: int = _place(_at(SELF) + Vector2(3.0, 0.0), LIFE, true)
		var other: int = _place(_at(SELF) + Vector2(2.2, 2.2), LIFE, true)
		await _frames(4)
		var before: float = _horde._pos[near].x
		await _base()
		await _frames(10)
		_check(_lost(near) > 0.0 and _lost(other) > 0.0 and _marked_by(near, "water"), "batte largo, davanti a sé, e bagna", [_lost(near), _lost(other)])
		_check(_horde._pos[near].x > before + 0.4 if rising else _horde._pos[near].x < before - 0.4, "con la marea che sale li spinge via" if rising else "con quella che scende li tira", _horde._pos[near].x - before)
		await _clear()
	_squad.monsters[SELF].gauge.push_speed = 0.9
	_squad.monsters[SELF].gauge.pull_speed = 1.3


func _test_gira() -> void:
	await _stage(0)
	await _ready_again(SELF)
	for rising: bool in [false, true]:
		_set_tide(rising)
		var me: Vector2 = _at(SELF)
		var row: PackedInt32Array = PackedInt32Array()
		for n: int in 6:
			row.append(_place(me + Vector2.from_angle(n * TAU / 6.0) * 4.0, LIFE, true))
		var elite: int = _elite(me + Vector2(3.0, 3.0))
		var stood: Vector2 = _horde._pos[elite]
		await _frames(3)
		await _launch(SELF, FIRST, me, me)
		await _frames(30)
		await _photo("raccoglie" if rising else "spinge")
		_check(_squad._tide.is_rising(SELF) != rising and _near(_squad._tide._left[SELF], 7.4, 0.7), "la marea si gira subito, e il tempo ricomincia", _squad._tide._left[SELF])
		if rising:
			_check(Array(row).all(func(i: int) -> bool: return _far(i) < 1.8), "se saliva li raccoglie tutti attorno a lei", Array(row).map(_far))
		else:
			_check(Array(row).all(func(i: int) -> bool: return _far(i) > 7.0), "se scendeva li spinge via tutti", Array(row).map(_far))
		_check(_lost(row[0]) > 0.0 and _has(elite, Horde.STATUS_SLOW) and _horde._pos[elite].distance_to(stood) < 0.05, "un élite rallenta, e non si sposta")
		_check(_done(&"TIDES_TURNED") == 1 + int(rising), "e con cinque nemici dentro conta come un giro", _deeds)
		await _clear()
		await _ready_again(SELF)


func _test_bocca() -> void:
	await _stage(2)
	await _ready_again(SELF)
	var plain: float = 0.0
	for rising: bool in [true, false]:
		_set_tide(rising)
		_squad.monsters[SELF].gauge.push_speed = 0.0
		_squad.monsters[SELF].gauge.pull_speed = 0.0
		var at: Vector2 = _at(SELF) + Vector2(7.0, 0.0)
		var ring: float = _live(SELF, LAST).radius * _squad._gauges.radius_factor(SELF, _live(SELF, LAST))
		var close: int = _place(at + Vector2(ring - 0.3, 0.0), LIFE, true)
		var wide: int = _place(at + Vector2(0.0, ring * 1.5), LIFE, true)
		var close_uid: int = _horde._uid[close]
		var wide_uid: int = _horde._uid[wide]
		_health._set_life(FERRET_HERE, _health.max_life_of(FERRET_HERE) * 0.5)
		_tamer.take_damage(_tamer.data.max_hp * 0.5)
		await _frames(3)
		var hp: int = _tamer.hp
		await _launch(SELF, LAST, at, at)
		await _frames(35)
		await _photo("anello")
		close = _index(close_uid)
		_check(_lost(close) == 0.0 and _horde._pos[close].distance_to(at) < ring * 0.75, "l'anello si stringe e raccoglie chi c'è dentro, prima del morso", _horde._pos[close].distance_to(at))
		await _until(func() -> bool: return _lost(_index(close_uid)) > 0.0)
		close = _index(close_uid)
		wide = _index(wide_uid)
		await _photo("morso")
		_check((_lost(wide) > 0.0) != rising, "con l'alta marea chi è più in là resta fuori" if rising else "con la bassa l'anello è più largo, e prende anche lui", _lost(wide))
		await _frames(4)
		if rising:
			plain = _lost(close)
			_check(_tamer.hp > hp and _share(FERRET_HERE) > 0.55, "e dopo il morso cura te e i mostri", [_tamer.hp - hp, _share(FERRET_HERE)])
		else:
			_check(_near(_lost(close) / plain, 1.08, 0.03), "più ne ha presi, più è forte", _lost(close) / plain)
			_check(_tamer.hp == hp and _share(FERRET_HERE) < 0.51, "ma non cura", [_tamer.hp - hp, _share(FERRET_HERE)])
		_tamer.on_heal_requested(1.0)
		_health.on_squad_healed()
		await _clear()
		await _ready_again(SELF)
	_squad.monsters[SELF].gauge.push_speed = 0.9
	_squad.monsters[SELF].gauge.pull_speed = 1.3
	await _stage(0)


func _test_relitti() -> void:
	for on: bool in [true, false]:
		_give(SELF, "relitti" if on else "")
		await _stage(0)
		_set_tide(false)
		await _frames(2)
		var at: Vector2 = _at(SELF) + Vector2(3.0, 0.0)
		await _launch(FERRET_HERE, PIT, at, at)
		await _until(func() -> bool: return _combat._traps.size() == 1)
		_squad._tide.turn(SELF)
		await _frames(70)
		var gone: float = (_combat._traps[0][0] as Vector2).distance_to(at)
		_check(_near(gone, 3.0, 0.2) if on else gone < 0.05, "la marea che sale porta via le cose a terra" if on else "senza la passiva restano dove sono", gone)
		if on:
			await _photo("relitti")
			_squad._tide.turn(SELF)
			await _frames(70)
			_check((_combat._traps[0][0] as Vector2).distance_to(at) < 0.3, "e scendendo le riporta", _combat._traps[0][0])
		await _clear()
	_give(SELF, "")


func _test_spiaggiati() -> void:
	for on: bool in [true, false]:
		_give(SELF, "spiaggiati" if on else "")
		await _stage(0)
		_set_tide(false)
		var near: int = _place(_at(SELF) + Vector2(1.5, 0.0))
		var off: int = _place(_at(SELF) + Vector2(5.0, 0.0))
		var elite: int = _elite(_at(SELF) + Vector2(0.0, 2.0))
		var before: int = _horde._stagger[elite]
		await _frames(3)
		_squad._tide.turn(SELF)
		await _frames(3)
		_check((_horde._state[near] == Horde.STATE_DOWNED) == on and _horde._state[off] != Horde.STATE_DOWNED, "quando finisce di scendere chi è accanto a lei va a terra" if on else "senza la passiva no", _horde._state[near])
		_check(_horde._stagger[elite] - before == int(on), "un élite perde una tacca di Squilibrio" if on else "e l'élite nemmeno", _horde._stagger[elite])
		if on:
			_horde._state[near] = Horde.STATE_NORMAL
			_squad._tide.turn(SELF)
			await _frames(3)
			_check(_horde._state[near] != Horde.STATE_DOWNED, "quando finisce di salire no")
		await _clear()
	_give(SELF, "")


func _test_canzone() -> void:
	for on: bool in [true, false]:
		_give(SELF, "la_canzone_nuova" if on else "")
		await _stage(0)
		_set_tide(true)
		await _frames(3)
		_swap(FERRET_HERE, SELF)
		await _frames(10)
		var near: int = _place(_at(FERRET_HERE) + Vector2(2.0, 0.0), LIFE, true)
		await _frames(10)
		_check(_marked_by(near, "water") == on and _horde._tides.tides.has(SELF) == on, "quando esce la marea continua attorno a chi è entrato" if on else "senza la passiva si ferma", _horde._tides.tides)
		if on:
			_squad._tide._left[SELF] = 0.02
			await _frames(3)
			_check(not _horde._tides.tides[SELF].rising, "e continua a girare")
		await _all_in()
		await _frames(60)
		if on:
			_check(_horde._tides.tides[SELF].at.distance_to(_at(SELF)) < 0.5, "quando torna, torna da lei")
		await _clear()
	_give(SELF, "")


func _test_mira() -> void:
	await _stage(2)
	await _ready_again(SELF)
	_set_tide(true)
	var at: Vector2 = _at(SELF) + Vector2(4.0, 0.0)
	_check(_promise(LAST, at).note.contains("poi cura il 6%") and _near(_promise(LAST, at).area, 1.0, 0.01), "la mira dice cosa farà con l'alta marea", _promise(LAST, at).note)
	_check(_promise(FIRST, at).note.contains("li raccoglie attorno a lei"), "e come si girerà", _promise(FIRST, at).note)
	_set_tide(false)
	_check(_promise(LAST, at).note.contains("più largo") and _near(_promise(LAST, at).area, 1.7, 0.01), "con la bassa l'anello è più largo", [_promise(LAST, at).note, _promise(LAST, at).area])
	_place(at + Vector2(0.0, 4.0))
	await _open_focus()
	await _settle_aim(SELF, LAST, at)
	_check(_says("l'anello è più largo") and _aim._enemy_count == 1, "la scheda lo scrive, e conta anche chi sta più in là", [_aim.card_lines(), _aim._enemy_count])
	await _photo("mira")
	await _press(&"focus")
	await _frames(120)
	await _clear()
	await _stage(0)


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	await _stage(0)
	_set_tide(true)
	for n: int in 6:
		_place(_at(SELF) + Vector2.from_angle(n * TAU / 6.0) * 4.5, LIFE, true)
	await _frames(4)
	_squad._tide.turn(SELF)
	await _frames(4)
	_check(evolution._progress[SELF] == 1, "ogni giro con cinque nemici dentro conta per crescere", evolution._progress[SELF])
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	evolution._progress.fill(0)
	await _frames(240)
	_check(evolution._progress[SELF] == 6, "e poi i nemici ammucchiati", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_sella() -> void:
	await _stage(1)
	_set_tide(true)
	await _ride(SELF)
	var near: int = _place(_at(SELF) + Vector2(3.0, 0.0), LIFE, true)
	await _frames(10)
	_check(_marked_by(near, "water") and _squad.sights.tides[SELF][0].distance_to(_at(SELF)) < 0.5, "in sella la marea viene con te", _squad.sights.tides)
	await _ride(-1)
	await _stage(0)
	_squad._tide.reset(SELF)
	_squad._gauges._put(SELF, 1.0)
	await _clear()
