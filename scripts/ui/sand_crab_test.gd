class_name SandCrabTest
extends GroupElevenLineTest
## Il granchio scultore nella partita (l'undicesimo gruppo di docs/nuovo_sistema/): il castello, le palline, A Line in the
## Sand, Castles in the Air, le tre passive e come evolve.
## Scena: scenes/tests/test_sand_crab.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, castello, crolla, palline, elite, riga, lancio, materiale, recupero, ritratto, mira, cresce, sella
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "castello", "crolla", "palline", "elite", "riga", "lancio", "materiale", "recupero", "ritratto", "mira", "cresce", "sella"]
const MY_COUNT: int = 64
const FIRST: String = "signatures/a_line_in_the_sand"
const LAST: String = "signatures/castles_in_the_air"
const WATER_MOVE: String = "water/ripple"
const FIRE_MOVE: String = "fire/wildfire"


func _file_name() -> String:
	return "granchio"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _mate_moves() -> PackedStringArray:
	return [HIT, WATER_MOVE, FIRE_MOVE]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _castle() -> SquadCastle.Castle:
	return _squad._castle.castles.get(SELF)


func _walls() -> int:
	return _combat._barriers.filter(func(barrier: CombatSystem.Barrier) -> bool: return barrier.info.castle).size()


# Un castello alto floors in at, senza palline e senza che cresca da solo.
func _built(at: Vector2, floors: int) -> void:
	_squad._castle.reset(SELF)
	_squad._castle._tended[SELF] = true
	_squad._castle._raise(SELF, _squad.monsters[SELF].gauge, at)
	for n: int in floors - 1:
		_squad._castle.grow(SELF)
	_still()
	await _frames(3)


func _still() -> void:
	if _castle() != null:
		_castle().shot_in = 1.0e6
		_castle().grown = -1.0e6


# Un nemico che cammina davvero.
func _walker(at: Vector2, speed: float = 3.0) -> int:
	var i: int = _place(at, LIFE, true)
	_horde._speed[i] = speed
	return i


func _test_castello() -> void:
	await _stage(1)
	_squad._castle.reset(SELF)
	_place(_tamer_at() + Vector2(9.0, 0.0))
	await _frames(300)
	_check(_castle() == null and _walls() == 0, "nei primi secondi non c'è ancora niente")
	await _frames(70)
	await _photo("primo_piano")
	_check(_castle() != null and _squad._castle.floors(SELF) == 1 and _held() == 1.0, "dopo sei secondi fermi viene su il primo piano", _held())
	_check(_castle().at.distance_to(_tamer_at() + Vector2(2.4, 0.0)) < 0.3, "accanto a te, dalla parte dei nemici", _castle().at)
	_check(_walls() == 1 and _combat._count_things() == 1, "ed è un muro, che conta fra le cose della squadra", [_walls(), _combat._count_things()])
	await _frames(370)
	await _photo("secondo_piano")
	_check(_squad._castle.floors(SELF) == 2 and _done(&"FLOORS_BUILT") == 2 and _done(&"CASTLES_DONE") == 1, "un altro ogni sei secondi: allo stadio 2 sono due, ed è finito", _deeds)
	await _frames(380)
	_check(_squad._castle.floors(SELF) == 2, "di più non ne fa", _squad._castle.floors(SELF))
	_still()
	var at: Vector2 = _castle().at
	var i: int = _walker(at + Vector2(5.0, 0.0))
	await _frames(150)
	_check(_horde._pos[i].distance_to(at) >= 1.2 and _horde._pos[i].x > at.x, "i nemici ci sbattono contro", _horde._pos[i].distance_to(at))
	_check(_squad.sights.castles.has(SELF) and _squad.sights.castles[SELF][1] == 2, "e chi disegna sa quanti piani ha", _squad.sights.castles)
	await _clear()
	await _stage(0)


func _test_crolla() -> void:
	await _stage(2)
	var here: Vector2 = _tamer_at()
	await _built(here + Vector2(3.0, 0.0), 3)
	_check(_squad._castle.floors(SELF) == 3, "allo stadio 3 ha tre piani", _squad._castle.floors(SELF))
	for n: int in 12:
		_walker(_castle().at + Vector2.from_angle(-1.2 + n * 0.22) * 3.4)
	await _until(func() -> bool: return _squad._castle.floors(SELF) == 2, 400)
	_check(_squad._castle.floors(SELF) == 2, "dodici che ci sbattono ne buttano giù uno", [_squad._castle.floors(SELF), _horde._castles._bumps])
	await _clear()
	await _built(here + Vector2(9.0, 0.0), 2)
	await _frames(5)
	_check(_castle() == null and _walls() == 0 and _held() == 0.0, "se te ne vai oltre otto passi si sbriciola", [_held(), _walls()])
	await _built(here + Vector2(3.0, 0.0), 2)
	_wound(SELF, 5.0)
	await _frames(5)
	_check(_castle() == null and _walls() == 0, "e anche se il granchio cade", _walls())
	_health._revive(SELF, false)
	await _stage(0)
	await _clear()


func _test_palline() -> void:
	await _stage(2)
	var here: Vector2 = _tamer_at()
	await _built(here + Vector2(3.0, 0.0), 3)
	var near: int = _place(_castle().at + Vector2(3.0, 0.0))
	var beside: int = _place(_castle().at + Vector2(3.6, 0.0))
	await _frames(3)
	_castle().shot_in = 0.0
	await _frames(35)
	await _photo("pallina")
	var one: float = _lost(near)
	_check(one > 0.0 and _lost(beside) > 0.0, "dal castello parte una pallina, che prende anche chi è accanto", [one, _lost(beside)])
	_check(_marked_by(near, "earth"), "e lascia il segno di Terra")
	_castle().shot_in = 0.0
	await _frames(118)
	_check(_near(_lost(near) / one, 4.0, 0.6), "da ogni piano una ogni due secondi", _lost(near) / one)
	_still()
	await _frames(40)
	var before: float = _lost(near)
	await _base()
	await _frames(35)
	_check(_near((_lost(near) - before) / one, 2.0, 0.1), "l'attacco base è il doppio, sul più vicino al castello", (_lost(near) - before) / one)
	await _clear()
	_squad._castle.reset(SELF)
	near = _place(here + Vector2(-3.0, 0.0))
	await _frames(3)
	await _base()
	await _frames(35)
	_check(_lost(near) > 0.0, "senza castello, sul più vicino a te", _lost(near))
	await _clear()
	await _stage(0)


func _test_elite() -> void:
	await _stage(2)
	var attacks: EliteAttacks = _game.get_node(^"EliteAttacks")
	await _built(_tamer_at() + Vector2(3.0, 0.0), 3)
	var at: Vector2 = _castle().at
	var strike: Dictionary = {"shape": TechniqueData.Shape.CIRCLE, "a": PackedVector2Array([at + Vector2(2.6, 0.0)]), "b": PackedVector2Array([at + Vector2(2.6, 0.0)]), "size": 1.6}
	_check(attacks._castles.size() == 1 and attacks._touches(strike, attacks._castles[0][1], attacks._castles[0][2]), "il colpo di un élite che lo tocca lo sente", attacks._castles)
	strike["size"] = 1.0
	_check(not attacks._touches(strike, attacks._castles[0][1], attacks._castles[0][2]), "uno lontano no")
	attacks.castle_struck.emit(SELF)
	await _frames(3)
	_check(_squad._castle.floors(SELF) == 2, "e ne butta giù uno subito", _squad._castle.floors(SELF))
	await _clear()
	await _stage(0)


func _test_riga() -> void:
	await _stage(0)
	await _ready_again(SELF)
	var here: Vector2 = _tamer_at()
	var at: Vector2 = _at(SELF) + (here + Vector2(5.0, 0.0) - _at(SELF)).limit_length(10.0)
	await _launch(SELF, FIRST, at, at)
	await _frames(3)
	_check(_combat._sand_lines.size() == 1 and _combat._count_things() == 1, "la riga resta a terra, e conta fra le cose della squadra", _combat._count_things())
	var line: SandLine = _combat._sand_lines[0]
	_check(_near(line.a.distance_to(line.b), 9.0 * _squad._stat_multiplier(SELF, MonsterData.Stat.AREA), 0.2), "è lunga nove passi", line.a.distance_to(line.b))
	var across: Vector2 = line.a.direction_to(line.b).orthogonal()
	across = across if across.dot(at - here) > 0.0 else -across
	var walks: int = _walker(at + across * 1.2)
	var stays: int = _place(at + across * 1.2 + line.a.direction_to(line.b), LIFE, true)
	await _until(func() -> bool: return _has(walks, Horde.STATUS_UNBALANCED), 120)
	await _photo("riga")
	_check(_has(walks, Horde.STATUS_UNBALANCED) and _horde._state[walks] != Horde.STATE_DOWNED, "chi la passa perde l'equilibrio", _horde._status[walks])
	_check(not _has(stays, Horde.STATUS_UNBALANCED), "chi resta di là no")
	_horde._knock[stays] = -across * 3.0
	await _until(func() -> bool: return _horde._state[stays] == Horde.STATE_DOWNED, 60)
	await _photo("riga_spinto")
	_check(_horde._state[stays] == Horde.STATE_DOWNED, "chi ci viene spinto va a terra", _horde._state[stays])
	var elite: int = _elite(at + across * 1.4 - line.a.direction_to(line.b) * 2.0)
	_horde._pin_left[elite] = 0.0
	_horde._speed[elite] = 3.0
	await _until(func() -> bool: return _has(elite, Horde.STATUS_SLOW), 120)
	_check(_has(elite, Horde.STATUS_SLOW) and not _has(elite, Horde.STATUS_UNBALANCED) and _near(_horde._slow_factor[elite], 0.75, 0.01), "un élite che la passa rallenta, della metà", [_horde._status[elite], _horde._slow_factor[elite]])
	line.left = 0.02
	await _frames(3)
	_check(_combat._sand_lines.is_empty() and _horde._castles.lines.is_empty(), "dopo otto secondi sparisce")
	await _clear()


func _test_lancio() -> void:
	await _stage(2)
	await _ready_again(SELF)
	var here: Vector2 = _tamer_at()
	var goal: Vector2 = _at(SELF) + Vector2(9.0, 0.0)
	_squad._castle.reset(SELF)
	var plain: int = _place(goal)
	await _launch(SELF, LAST, goal, goal)
	await _until(func() -> bool: return _lost(plain) > 0.0)
	var weak: float = _lost(plain)
	await _frames(5)
	_check(weak > 0.0 and _castle() == null, "senza castello tira solo un mucchio di sabbia", weak)
	await _clear()
	await _ready_again(SELF)
	await _built(here + Vector2(3.0, 0.0), 3)
	var under: int = _place(goal)
	var wide: int = _place(goal + Vector2(0.0, 2.9))
	await _launch(SELF, LAST, goal, goal)
	await _frames(12)
	await _photo("castello_in_volo")
	_check(_castle() == null and _walls() == 0 and _squad.sights.flying_castles.has(SELF) and _lost(under) == 0.0, "il castello si solleva e vola", _squad.sights.flying_castles)
	await _until(func() -> bool: return _lost(under) > 0.0)
	await _photo("castello_caduto")
	_check(_near(_lost(under) / weak, (1.0 + 0.45 * 3.0) / 0.6, 0.15), "più piani ha, più ferisce", _lost(under) / weak)
	_check(_lost(wide) > 0.0 and _has(under, Horde.STATUS_UNBALANCED), "e più è largo; chi è sotto perde l'equilibrio", _lost(wide))
	await _frames(5)
	_still()
	_check(_castle() != null and _castle().at.distance_to(goal) < 0.3 and _squad._castle.floors(SELF) == 1, "dove cade resta in piedi il primo piano", _held())
	_check(_done(&"CASTLES_THROWN") == 1, "e conta come un castello tirato", _deeds)
	await _frames(120)
	_check(_castle() != null, "anche se sei lontano ti aspetta un po'")
	_castle().waits = 0.05
	await _frames(8)
	_check((_castle() == null) == (goal.distance_to(here) > 8.0), "ma se non arrivi si sbriciola", goal.distance_to(here))
	await _clear()
	await _stage(0)


func _test_materiale() -> void:
	for on: bool in [true, false]:
		_give(SELF, "buon_materiale" if on else "")
		await _stage(1)
		await _built(_tamer_at() + Vector2(3.0, 0.0), 2)
		var at: Vector2 = _castle().at
		await _launch(JELLY_HERE, WATER_MOVE, _at(JELLY_HERE), _at(JELLY_HERE))
		_squad._castle.used(JELLY_HERE, _file(WATER_MOVE), at, at, at)
		await _frames(3)
		_check(_near(_horde._castles.works[SELF].bumps_each, 24.0 if on else 12.0, 0.1), "con l'acqua di un compagno ogni piano regge il doppio" if on else "senza la passiva no", _horde._castles.works[SELF].bumps_each)
		_squad._castle.used(FERRET_HERE, _file(FIRE_MOVE), at, at + Vector2(12.0, 0.0), at + Vector2(12.0, 0.0))
		await _frames(3)
		var i: int = _walker(at + Vector2(2.4, 0.0))
		await _frames(60)
		await _photo("vetro" if on else "vetro_no")
		_check((_lost(i) > 0.0) == on, "col fuoco diventa vetro, e chi ci sbatte si ferisce" if on else "e la sabbia resta sabbia", _lost(i))
		if on:
			_squad._castle.used(SELF, _file(WATER_MOVE), at, at, at)
			await _frames(2)
			_check(_castle().stuff == SquadCastle.Stuff.GLASS, "una mossa sua non lo cambia", _castle().stuff)
		await _clear()
	_give(SELF, "")
	await _stage(0)


func _test_recupero() -> void:
	for on: bool in [true, false]:
		_give(SELF, "materiale_di_recupero" if on else "")
		await _stage(2)
		await _built(_tamer_at() + Vector2(3.0, 0.0), 1)
		for n: int in 7:
			_kill(_place(_castle().at + Vector2(3.0, 0.4 * n - 1.2)))
		await _frames(3)
		_check(_squad._castle.floors(SELF) == 1, "sette caduti lì vicino non bastano" if on else "senza la passiva non cresce", _held())
		_kill(_place(_castle().at + Vector2(3.0, 0.0)))
		await _frames(3)
		_check(_squad._castle.floors(SELF) == (2 if on else 1), "all'ottavo viene su un piano" if on else "nemmeno all'ottavo", _held())
		await _clear()
	_give(SELF, "")
	await _stage(0)


func _test_ritratto() -> void:
	for on: bool in [true, false]:
		_give(SELF, "il_ritratto" if on else "")
		await _stage(1)
		await _built(_tamer_at() + Vector2(3.0, 0.0), 1)
		var elite: int = _elite(_castle().at + Vector2(8.0, 0.0))
		await _frames(3)
		_check(not _has(elite, Horde.STATUS_STUN), "finché non è finito, niente statua")
		_squad._castle.grow(SELF)
		await _frames(3)
		await _photo("statua" if on else "statua_no")
		_check(_has(elite, Horde.STATUS_STUN) == on and (not on or _near(_horde._stun_left[elite], 3.0, 0.15)), "finito, l'élite che lo vede si ferma tre secondi" if on else "senza la passiva no", _horde._stun_left[elite])
		if on:
			_horde._stun_left[elite] = 0.02
			await _frames(5)
			_check(not _has(elite, Horde.STATUS_STUN) and not _castle().statue, "una volta per castello")
		await _clear()
	_give(SELF, "")
	await _stage(0)


func _test_mira() -> void:
	await _stage(2)
	await _ready_again(SELF)
	var at: Vector2 = _at(SELF) + Vector2(6.0, 0.0)
	_squad._castle.reset(SELF)
	_check(_promise(LAST, at).note.contains("senza castello: vale il 60%") and _near(_promise(LAST, at).power, 0.6, 0.01), "la mira dice quanto vale senza castello", [_promise(LAST, at).note, _promise(LAST, at).power])
	await _built(_tamer_at() + Vector2(3.0, 0.0), 3)
	_check(_promise(LAST, at).note.contains("castello: 3 piani, colpo +135%") and _near(_promise(LAST, at).area, 1.75, 0.01), "e coi suoi piani", [_promise(LAST, at).note, _promise(LAST, at).area])
	_place(at + Vector2(0.0, 2.9))
	await _open_focus()
	await _settle_aim(SELF, LAST, at)
	_check(_says("castello: 3 piani") and _aim._enemy_count == 1, "la scheda lo scrive, e conta chi ci sta", [_aim.card_lines(), _aim._enemy_count])
	await _photo("mira")
	await _press(&"focus")
	await _frames(120)
	await _open_focus()
	await _settle_aim(SELF, FIRST, at)
	await _photo("mira_riga")
	await _press(&"focus")
	await _frames(120)
	await _clear()
	await _stage(0)


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	await _stage(0)
	_squad._castle.reset(SELF)
	await _frames(375)
	_check(evolution._progress[SELF] == 1, "ogni piano conta per crescere", evolution._progress[SELF])
	_still()
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	evolution._progress.fill(0)
	await _built(_tamer_at() + Vector2(3.0, 0.0), 2)
	await _frames(3)
	_check(evolution._progress[SELF] == 1, "e poi i castelli finiti", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_sella() -> void:
	await _stage(2)
	await _ride(SELF)
	await _built(_tamer_at() + Vector2(3.0, 0.0), 2)
	var near: int = _place(_castle().at + Vector2(3.0, 0.0))
	await _frames(4)
	await _base()
	await _frames(35)
	_check(_lost(near) > 0.0 and _castle() != null, "in sella il castello resta, e tira lo stesso", _lost(near))
	await _ride(-1)
	_swap(FERRET_HERE, SELF)
	await _frames(5)
	_check(_castle() == null and _walls() == 0, "se va in riserva il castello crolla")
	await _all_in()
	await _stage(0)
	await _clear()
