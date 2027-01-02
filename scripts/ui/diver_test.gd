class_name DiverTest
extends GroupTenLineTest
## Il ragno palombaro nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il decimo gruppo, e firme.md): la campana, il
## retino, In over Your Head, Take the Plunge, le tre passive e come evolve.
## Scena: scenes/tests/test_diver.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, campana, retino, piena, strappo, elite, sposta, tuffo, aria, conduttore, casa, mira, cresce, sella
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "campana", "retino", "piena", "strappo", "elite", "sposta", "tuffo", "aria", "conduttore", "casa", "mira", "cresce", "sella"]
const MY_COUNT: int = 55
const FIRST: String = "signatures/in_over_your_head"
const LAST: String = "signatures/take_the_plunge"


func _file_name() -> String:
	return "ragno"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _mate_moves() -> PackedStringArray:
	return [HIT]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _bell() -> HordeBell.Bell:
	return _horde._bell.bells.get(SELF)


func _inside(i: int) -> bool:
	return _horde._bell.inside[i] == SELF


# La campana piantata in at, con dentro count nemici.
func _filled(at: Vector2, count: int) -> PackedInt32Array:
	var row: PackedInt32Array = PackedInt32Array()
	for n: int in count:
		row.append(_place(at + Vector2.from_angle(n * 2.4) * 1.2, LIFE, true))
	await _frames(2)
	_horde._bell.moved(SELF, at, 2.5)
	await _frames(20)
	return row


# Quanto è larga piena, allo stadio 1.
func _wide() -> float:
	return 1.6 * _squad._stat_multiplier(SELF, MonsterData.Stat.AREA)


func _test_campana() -> void:
	await _stage(0)
	_check(_bell() == null, "senza nemici non c'è campana")
	_squad._attack_timer[SELF] = 60.0
	for n: int in 5:
		_place(_tamer_at() + Vector2(7.0, n - 2.0))
	_place(_tamer_at() + Vector2(-6.0, 0.0))
	await _frames(4)
	_check(_bell() != null and _bell().at.distance_to(_tamer_at() + Vector2(5.0, 0.0)) < 0.1, "si pianta dalla parte dove ci sono più nemici", _bell().at if _bell() != null else Vector2.INF)
	_check(_near(_horde._bell.radius_of(SELF), _wide() * 0.7, 0.05), "da vuota è più stretta", _horde._bell.radius_of(SELF))
	_bell().at = _tamer_at() + Vector2(14.0, 0.0)
	await _frames(3)
	_check(_bell() == null, "se resti troppo lontano la disfa")
	await _frames(75)
	_check(_bell() != null and _bell().at.distance_to(_tamer_at()) < 6.0, "e la rifà")
	await _clear()


func _test_retino() -> void:
	await _stage(0)
	var near: int = _place(_tamer_at() + Vector2(3.0, 0.0), LIFE, true)
	var far: int = _place(_tamer_at() + Vector2(6.0, 0.0))
	await _frames(4)
	await _base()
	_check(_lost(near) > 0.0 and _lost(far) == 0.0, "pesca il più vicino a te", [_lost(near), _lost(far)])
	_check(_inside(near) and _held() == 1.0 and _done(&"BELLED") == 1, "e lo mette nella campana", _held())
	await _frames(20)
	await _photo("retino")
	_check(_horde._pos[near].distance_to(_bell().at) < _horde._bell.radius_of(SELF), "ce lo tira dentro", _horde._pos[near].distance_to(_bell().at))
	_check(_has(near, Horde.STATUS_STUN) and _marked_by(near, "water"), "sta fermo e bagnato")
	_horde._mark[near] = 0
	await _frames(3)
	_check(_marked_by(near, "water"), "il segno d'Acqua torna sempre")
	_horde._knock[near] = Vector2(6.0, 0.0)
	await _frames(10)
	_check(_horde._pos[near].distance_to(_bell().at) < _horde._bell.radius_of(SELF), "una spinta non lo porta via")
	var pinned: int = _place(_tamer_at() + Vector2(1.5, 0.0))
	_horde._pin_left[pinned] = 5.0
	await _base()
	_check(_lost(pinned) > 0.0 and not _inside(pinned), "chi è inchiodato resta dov'è")
	await _clear()


func _test_piena() -> void:
	await _stage(0)
	var at: Vector2 = _tamer_at() + Vector2(5.0, 0.0)
	var row: PackedInt32Array = await _filled(at, 8)
	var held: int = Array(row).filter(_inside).size()
	_check(held == 6 and _held() == 6.0, "allo stadio 1 ne tiene sei", [held, _held()])
	_check(_done(&"BELL_FILLED") == 1, "piena: conta una volta", _deeds)
	_check(_near(_horde._bell.radius_of(SELF), _wide(), 0.05), "piena è più larga", _horde._bell.radius_of(SELF))
	var out: int = _place(_tamer_at() + Vector2(0.0, 2.0))
	await _base()
	var hard: float = _lost(out)
	_check(hard > 0.0 and not _inside(out), "a campana piena il filo ferisce e basta", hard)
	_horde._bell.clear()
	await _clear()
	out = _place(_tamer_at() + Vector2(0.0, 2.0))
	await _frames(4)
	await _base()
	_check(_near(hard / _lost(out), 1.8, 0.05), "e ferisce di più", hard / _lost(out))
	await _clear()
	await _stage(2)
	row = await _filled(at, 18)
	_check(_held() == 16.0, "allo stadio 3 ne tiene sedici", _held())
	await _clear()
	await _stage(0)


func _test_strappo() -> void:
	await _stage(0)
	_squad._attack_timer[SELF] = 60.0
	var row: PackedInt32Array = await _filled(_tamer_at() + Vector2(5.0, 0.0), 3)
	_bell().left = 0.05
	await _frames(5)
	_check(_bell() == null and not _inside(row[0]), "dopo quindici secondi si strappa")
	_check(_has(row[0], Horde.STATUS_SLOW) and _held() == 0.0, "ed escono rallentati", _horde._status[row[0]])
	await _frames(20)
	_check(not _has(row[0], Horde.STATUS_STUN), "liberi")
	await _clear()
	row = await _filled(_tamer_at() + Vector2(5.0, 0.0), 2)
	_wound(SELF, 5.0)
	await _frames(3)
	_check(_bell() == null and not _inside(row[0]), "se il ragno cade la campana si strappa")
	_health._revive(SELF, false)
	await _clear()


func _test_elite() -> void:
	await _stage(0)
	var elite: int = _elite(_tamer_at() + Vector2(5.0, 0.0))
	await _frames(4)
	await _base()
	_check(_lost(elite) > 0.0 and not _inside(elite), "un élite non ci sta", _lost(elite))
	_horde._bell.moved(SELF, _horde._pos[elite], 2.0)
	await _frames(4)
	_check(not _inside(elite) and _has(elite, Horde.STATUS_SLOW) and not _has(elite, Horde.STATUS_STUN), "ma se la tocca rallenta", _horde._status[elite])
	await _clear()


func _test_sposta() -> void:
	await _stage(0)
	await _ready_again(SELF)
	_squad._attack_timer[SELF] = 60.0
	var inner: PackedInt32Array = await _filled(_tamer_at() + Vector2(5.0, 0.0), 2)
	_bell().left = 4.0
	var goal: Vector2 = _at(SELF).move_toward(_tamer_at() + Vector2(0.0, 5.0), 12.0)
	var there: PackedInt32Array = [_place(goal + Vector2(0.8, 0.0), LIFE, true), _place(goal + Vector2(-0.8, 0.0), LIFE, true)]
	var off: int = _place(goal + Vector2(5.0, 0.0), LIFE, true)
	await _launch(SELF, FIRST, goal, goal)
	await _frames(25)
	await _photo("sposta")
	_check(_bell().at.distance_to(goal) < 0.2 and _horde._pos[inner[0]].distance_to(goal) < 2.0 and _inside(inner[0]), "si sposta lì, con chi ha già dentro", [_bell().at, goal, _horde._pos[inner[0]]])
	_check(_inside(there[0]) and _inside(there[1]) and not _inside(off), "e chiude chi ci sta", _held())
	_check(_bell().left > 14.0, "il tempo ricomincia da capo", _bell().left)
	_check(_lost(there[0]) > 0.0, "e li ferisce un po'")
	await _clear()


func _test_tuffo() -> void:
	await _stage(2)
	await _ready_again(SELF)
	_squad._attack_timer[SELF] = 60.0
	var at: Vector2 = _tamer_at() + Vector2(4.0, 0.0)
	var alone: int = _place(at)
	_horde._bell._rest[SELF] = 9.0
	await _launch(SELF, LAST, at, at)
	await _frames(70)
	var plain: float = _lost(alone)
	_check(plain > 0.0, "senza campana si tuffa dove miri", plain)
	await _clear()
	await _ready_again(SELF)
	var row: PackedInt32Array = await _filled(at, 10)
	var near: int = _place(at + Vector2(3.6, 0.0), LIFE, true)
	var stood: Vector2 = _horde._pos[near]
	await _launch(SELF, LAST, _tamer_at() + Vector2(-6.0, 0.0), _tamer_at() + Vector2(-6.0, 0.0))
	await _until(func() -> bool: return _bell() == null)
	await _photo("tuffo")
	var hits: int = Array(row).filter(func(i: int) -> bool: return _lost(i) > 0.0).size()
	_check(hits == 10, "con la campana si tuffa lì, dovunque miri, su tutti quelli dentro", hits)
	_check(_near(_lost(row[0]) / plain, 1.8 / 0.6, 0.1), "più sono, più è forte", _lost(row[0]) / plain)
	await _frames(20)
	_check(_done(&"PLUNGED_AT_ONCE") >= 1 and not _inside(row[0]), "poi la campana si rompe", _deeds)
	_check(_horde._pos[near].x > stood.x + 1.0, "e l'onda spinge via chi le sta attorno", _horde._pos[near].x - stood.x)
	await _clear()
	await _stage(0)


func _test_aria() -> void:
	var attacks: EliteAttacks = _game.get_node(^"EliteAttacks")
	for on: bool in [true, false]:
		_give(SELF, "aria_buona" if on else "")
		await _stage(0)
		var row: PackedInt32Array = await _filled(_tamer_at(), 2)
		var broken: Dictionary[int, bool] = {}
		_check(attacks._bell_takes(_tamer_at(), broken) == on, "il colpo di un élite su chi è dentro lo prende la campana" if on else "senza la passiva no", attacks._shelters)
		if on:
			attacks.bell_struck.emit(SELF)
			await _frames(3)
			_check(_bell() == null and not _inside(row[0]), "e si rompe")
		await _clear()
	_give(SELF, "")


func _test_conduttore() -> void:
	for on: bool in [true, false]:
		_give(SELF, "buon_conduttore" if on else "")
		await _stage(0)
		var row: PackedInt32Array = await _filled(_tamer_at() + Vector2(5.0, 0.0), 3)
		var off: int = _place(_tamer_at() + Vector2(-5.0, 0.0))
		_dose(row[0], "lightning")
		await _frames(3)
		_check(_has(row[1], Horde.STATUS_CHARGED) == on and _has(row[2], Horde.STATUS_CHARGED) == on and not _has(off, Horde.STATUS_CHARGED), "uno stato passa a tutti quelli dentro" if on else "senza la passiva resta a lui", _horde._status[row[1]])
		await _clear()
	_give(SELF, "")


func _test_casa() -> void:
	for on: bool in [true, false]:
		_give(SELF, "casa_sua" if on else "")
		await _stage(0)
		var row: PackedInt32Array = await _filled(_tamer_at() + Vector2(5.0, 0.0), 3)
		_bell().left = 1.0
		_swap(FERRET_HERE, SELF)
		await _frames(90)
		_check((_bell() != null and _inside(row[0])) == on, "quando esce la campana resta, col tempo fermo" if on else "senza la passiva si strappa")
		await _all_in()
		if on:
			await _frames(100)
			_check(_bell() == null or not _inside(row[0]), "rientrato, il tempo riparte")
		await _clear()
	_give(SELF, "")


func _test_mira() -> void:
	await _stage(2)
	await _ready_again(SELF)
	_squad._attack_timer[SELF] = 60.0
	var at: Vector2 = _tamer_at() + Vector2(4.0, 0.0)
	await _filled(at, 9)
	await _open_focus()
	await _settle_aim(SELF, LAST, _tamer_at() + Vector2(-3.0, 0.0))
	_check(_says("campana: 9 dentro, colpo +72%"), "la mira dice quanti sono e quanto vale", _aim.card_lines())
	_check(_aim._enemy_count == 9, "e li conta", _aim._enemy_count)
	await _photo("mira_tuffo")
	await _press(&"focus")
	await _frames(120)
	await _open_focus()
	await _settle_aim(SELF, FIRST, at)
	_check(_says("posto per altri 7"), "In over Your Head dice quanto posto c'è", _aim.card_lines())
	await _press(&"focus")
	await _frames(120)
	await _clear()
	await _stage(0)


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	await _stage(0)
	_place(_tamer_at() + Vector2(3.0, 0.0), LIFE, true)
	await _frames(4)
	await _base()
	await _frames(3)
	_check(evolution._progress[SELF] == 1, "ogni nemico nella campana conta per crescere", evolution._progress[SELF])
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	evolution._progress.fill(0)
	_horde._notes.count(&"BELL_FILLED", SELF, 1)
	await _frames(3)
	_check(evolution._progress[SELF] == 1, "e poi le campane piene", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_sella() -> void:
	await _stage(1)
	await _ride(SELF)
	var near: int = _place(_at(SELF) + Vector2(3.0, 0.0), LIFE, true)
	await _frames(4)
	await _base()
	_check(_lost(near) > 0.0 and _inside(near), "in sella pesca lo stesso", _lost(near))
	await _ride(-1)
	await _stage(0)
	await _clear()
