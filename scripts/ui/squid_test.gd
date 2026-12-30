class_name SquidTest
extends GroupNineLineTest
## Il calamaro volante nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il nono gruppo, e firme.md): la
## Traversata, le scie, i vortici, Fly-by-Night, Perfect Storm, le tre passive e come evolve.
## Scena: scenes/tests/test_squid.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, traversata, scie, vento, vortice, notte, tempesta, poppa, nero, stormo, sella, mira, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "traversata", "scie", "vento", "vortice", "notte", "tempesta", "poppa", "nero", "stormo", "sella", "mira", "cresce"]
const MY_COUNT: int = 50
const FIRST: String = "signatures/fly_by_night"
const LAST: String = "signatures/perfect_storm"
const FLAME: String = "fire/flare"


func _file_name() -> String:
	return "calamaro"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _mate_moves() -> PackedStringArray:
	return [HIT, FLAME]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _wake(a: Vector2, b: Vector2) -> HordeWakes.Wake:
	_squad._wakes._leave_wake(SELF, a, b, 1000.0)
	return _horde._wakes.wakes.back()


func _test_traversata() -> void:
	await _calm()
	_stand(SELF, _tamer_at() + Vector2(5.0, 0.0))
	await _frames(2)
	var from: Vector2 = _at(SELF)
	var row: Array[int] = [_place(_tamer_at() + Vector2(2.5, 0.0)), _place(_tamer_at() + Vector2(-2.5, 0.0))]
	var aside: int = _place(_tamer_at() + Vector2(0.0, 5.0))
	_squad._densest_group = Vector2.INF
	await _base()
	await _photo("traversata")
	_check(_squad._wakes.is_flying(SELF) or _at(SELF).x < from.x - 1.0, "parte verso l'altro lato", _at(SELF) - from)
	await _until(func() -> bool: return not _squad._wakes.is_flying(SELF), 120)
	_check(_at(SELF).x < _tamer_at().x - 3.0, "e atterra dall'altra parte del domatore", _at(SELF) - _tamer_at())
	_check(row.all(func(i: int) -> bool: return _lost(i) > 0.0) and _lost(aside) == 0.0, "taglia chi trova, uno per uno", row.map(func(i: int) -> float: return _lost(i)))
	_check(absf(_lost(row[0]) - _lost(row[1])) < 0.01 and _marked_by(row[0], "air"), "una volta sola a testa, col segno di Aria", [_lost(row[0]), _lost(row[1])])
	_check(_horde._wakes.wakes.size() == 1 and _held() == 1.0, "e lascia una scia", [_horde._wakes.wakes.size(), _held()])
	var perch: Vector2 = _at(SELF)
	await _frames(30)
	_check(_at(SELF).distance_to(perch) < 0.3, "poi aspetta lì il prossimo volo", _at(SELF) - perch)
	await _clear()


func _test_scie() -> void:
	for stage: int in 3:
		_squad.set_stage(SELF, stage)
		await _calm()
		await _frames(3)
		for k: int in 6:
			_wake(_tamer_at() + Vector2(-4.0, k * 1.5 + 3.0), _tamer_at() + Vector2(4.0, k * 1.5 + 3.0))
		await _frames(2)
		_check(_horde._wakes.wakes.size() == stage + 2 and _held() == stage + 2.0, "quante scie tiene allo stadio %d" % (stage + 1), [_horde._wakes.wakes.size(), _held()])
	_squad.set_stage(SELF, 0)
	await _calm()
	var wake: HordeWakes.Wake = _wake(_tamer_at() + Vector2(-4.0, 3.0), _tamer_at() + Vector2(4.0, 3.0))
	wake.left = 0.05
	await _frames(6)
	_check(_horde._wakes.wakes.is_empty() and _held() == 0.0, "dopo un po' si spengono", _held())
	await _clear()


func _test_vento() -> void:
	await _calm()
	var carried: int = _place(_tamer_at() + Vector2(-2.0, 5.0), LIFE, true)
	_horde._speed[carried] = 0.0
	var elite: int = _elite(_tamer_at() + Vector2(1.0, 5.0))
	_horde._pin_left[elite] = 0.0
	var was: Vector2 = _horde._pos[carried]
	var stood: Vector2 = _horde._pos[elite]
	_wake(_tamer_at() + Vector2(-5.0, 5.0), _tamer_at() + Vector2(5.0, 5.0))
	await _frames(60)
	_check(_horde._pos[carried].x - was.x > 0.8, "chi è nella scia è spinto nel verso del vento", _horde._pos[carried] - was)
	_check(_horde._pos[elite].distance_to(stood) < 0.5, "gli élite no", _horde._pos[elite] - stood)
	_check(_lost(carried) == 0.0, "e la scia da sola non ferisce", _lost(carried))
	_stand(FERRET_HERE, _tamer_at() + Vector2(0.0, 5.0))
	await _frames(2)
	_check(absf(_squad._wakes.haste(FERRET_HERE) - 1.15) < 0.001 and _squad._wakes.haste(JELLY_HERE) == 1.0, "un compagno nel vento attacca il 15% più in fretta", _squad._wakes.haste(FERRET_HERE))
	await _photo("vento")
	await _clear()


func _test_vortice() -> void:
	await _calm()
	var middle: Vector2 = _tamer_at() + Vector2(0.0, 6.0)
	_wake(middle + Vector2(-4.0, 0.0), middle + Vector2(4.0, 0.0))
	_wake(middle + Vector2(4.0, 0.0), middle + Vector2(1.0, 5.0))
	await _frames(2)
	_check(_horde._wakes.whirls.is_empty(), "due scie che si toccano in cima non si incrociano")
	_horde._wakes.clear()
	_wake(middle + Vector2(-4.0, 0.0), middle + Vector2(4.0, 0.0))
	var near: int = _place(middle + Vector2(1.6, 1.2), LIFE, true)
	_horde._speed[near] = 0.0
	var elite: int = _elite(middle + Vector2(-1.5, -1.0))
	_horde._pin_left[elite] = 0.0
	_wake(middle + Vector2(0.0, -4.0), middle + Vector2(0.0, 4.0))
	_check(_horde._wakes.whirls.size() == 1 and _horde._wakes.whirls[0].at.distance_to(middle) < 0.1, "dove due scie si tagliano nasce un vortice", _horde._wakes.whirls.size())
	await _frames(20)
	await _photo("vortice")
	await _frames(40)
	_check(_horde._pos[near].distance_to(middle) < 1.0, "tira a sé chi ha vicino", _horde._pos[near].distance_to(middle))
	_check(_lost(near) > 0.0 and _lost(elite) > 0.0, "e ferisce, élite compresi", [_lost(near), _lost(elite)])
	_check(_done(&"WHIRLS_BORN") == 1, "conta come vortice nato", _deeds)
	await _until(func() -> bool: return _horde._wakes.whirls.is_empty(), 120)
	_check(_horde._wakes.whirls.is_empty(), "e finisce dopo due secondi")
	await _clear()


func _test_notte() -> void:
	await _calm()
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	var foe: int = _place(from + Vector2(5.0, 0.4))
	await _launch(SELF, FIRST, from, from + Vector2(10.0, 0.0))
	await _frames(50)
	_check(_at(SELF).x > from.x + 7.0, "vola dove dici tu", _at(SELF) - from)
	var dark: Array = _horde._wakes.wakes.filter(func(wake: HordeWakes.Wake) -> bool: return wake.dark)
	_check(dark.size() == 1 and dark[0].width > 1.0 and _held() == 1.0, "e lascia una scia nera, più larga", [dark.size(), _held()])
	await _frames(100)
	var late: int = _place(from + Vector2(4.0, 0.0))
	var elite: int = _elite(from + Vector2(7.0, 0.0))
	await _frames(10)
	_check(_way(late) == HordeWiles.Way.DAZZLED and _way(foe) == HordeWiles.Way.DAZZLED, "chi ci sta dentro non vede più", [_way(late), _way(foe)])
	_check(_way(elite) != HordeWiles.Way.DAZZLED and _has(elite, Horde.STATUS_SLOW), "gli élite vanno solo piano", _horde._status[elite])
	await _photo("notte")
	await _clear()


func _test_tempesta() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	await _frames(2)
	_check(_squad._gauges.refusal(SELF, _squad._techniques[_slot(SELF, LAST)], _held()) != "", "senza scie non parte")
	var middle: Vector2 = _tamer_at() + Vector2(0.0, 6.0)
	_wake(middle + Vector2(-5.0, 0.0), middle + Vector2(5.0, 0.0))
	_wake(middle + Vector2(0.0, -4.0), middle + Vector2(0.0, 5.0))
	_horde._wakes.whirls.clear()
	var one: int = _place(middle + Vector2(-4.5, 0.0))
	var out: int = _place(middle + Vector2(5.0, 4.0))
	var both: int = _place(middle)
	await _frames(3)
	await _launch(SELF, LAST, _at(SELF), _at(SELF))
	_check(_lost(one) > 0.0 and _lost(out) == 0.0, "ogni scia ferisce chi ha dentro", [_lost(one), _lost(out)])
	_check(_lost(both) >= _lost(one) * 1.5 - 0.1, "chi sta in due prende la metà in più", [_lost(both), _lost(one)])
	_check(_horde._wakes.whirls.size() == 1 and _horde._wakes.whirls[0].big, "l'incrocio diventa un vortice grande", _horde._wakes.whirls.size())
	await _frames(3)
	await _photo("tempesta")
	_check(_horde._wakes.wakes.is_empty() and _held() == 0.0, "e le scie si spengono", _held())
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_poppa() -> void:
	for on: bool in [true, false]:
		_give(SELF, "vento_in_poppa" if on else "")
		await _calm()
		await _ready_again(FERRET_HERE)
		var slot: int = _slot(FERRET_HERE, FLAME)
		var usual: float = _squad._techniques[slot].attack_range
		_stand(FERRET_HERE, _tamer_at() + Vector2(0.0, 4.0))
		_wake(_tamer_at() + Vector2(-5.0, 4.0), _tamer_at() + Vector2(5.0, 4.0))
		for k: int in 3:
			_stand(FERRET_HERE, _tamer_at() + Vector2(0.0, 4.0))
			await _frames(6)
		var now: float = _squad._techniques[slot].attack_range
		_check(absf(now / usual - (1.33 if on else 1.0)) < 0.01, "da dentro la scia arriva un terzo più lontano" if on else "senza la passiva no", [now, usual])
		var foe: int = _place(_at(FERRET_HERE) + Vector2(3.0, 3.0), LIFE, true)
		var rider: HordeRiders.Rider = HordeRiders.Rider.new()
		_squad._wakes.rides(FERRET_HERE, rider)
		_check((rider.wind.x > 0.5) == on, "e spinge nel verso del vento" if on else "né spinge", rider.wind)
		if on:
			_squad.rider_lent.emit(_file(FLAME), rider)
			_strike_with(foe, FERRET_HERE, FLAME)
			_check(_horde._knock[foe].x > 0.5, "chi la prende va via col vento", _horde._knock[foe])
		await _clear()
	_give(SELF, "")


func _test_nero() -> void:
	for on: bool in [true, false]:
		_give(SELF, "sparisce_nel_nero" if on else "")
		await _calm()
		_squad._wakes._rest.clear()
		_stand(SELF, _tamer_at() + Vector2(3.0, 0.0))
		await _frames(2)
		var foe: int = _place(_at(SELF) + Vector2(1.5, 0.0))
		_swap(FERRET_HERE, SELF)
		await _frames(6)
		_check((_way(foe) == HordeWiles.Way.DAZZLED) == on, "uscendo lascia una nuvola nera: chi c'è dentro non vede" if on else "senza la passiva no", _way(foe))
		await _all_in()
		if on:
			_check(_squad._wakes._rest.get(SELF, 0.0) > 15.0, "una volta ogni venti secondi", _squad._wakes._rest)
		await _clear()
	_give(SELF, "")


func _test_stormo() -> void:
	for on: bool in [true, false]:
		_give(SELF, "in_stormo" if on else "")
		await _calm()
		var from: Vector2 = _tamer_at() + Vector2(0.0, 2.0)
		_stand(FERRET_HERE, from)
		_stand(SELF, from + Vector2(0.0, 3.0))
		await _frames(2)
		var dash: TechniqueData = TechniqueData.new()
		dash.effect = TechniqueData.Effect.DASH
		dash.shape = TechniqueData.Shape.LINE
		_squad._wakes.launched(FERRET_HERE, dash, _at(FERRET_HERE), _at(FERRET_HERE) + Vector2(7.0, 0.0))
		_check((_horde._wakes.wakes.size() == 1) == on, "parte con chi si sposta, e lascia una scia accanto" if on else "senza la passiva no", _horde._wakes.wakes.size())
		await _frames(40)
		if on:
			_check(_at(SELF).x > from.x + 4.0, "e ci va anche lui", _at(SELF) - from)
		await _clear()
	_give(SELF, "")


func _test_sella() -> void:
	await _calm()
	_squad.on_mounted_changed(SELF)
	var fights: bool = _squad._rider_fights
	_squad._rider_fights = true
	await _frames(10)
	var foe: int = _place(_tamer_at() + Vector2(3.0, 0.0))
	await _base()
	_check(_lost(foe) > 0.0 and _horde._wakes.wakes.size() == 1, "in sella taglia davanti a sé, e lascia la scia lo stesso", [_lost(foe), _horde._wakes.wakes.size()])
	_check(_at(SELF).distance_to(_tamer_at()) < 1.0, "senza portarsi via il domatore", _at(SELF).distance_to(_tamer_at()))
	_squad._rider_fights = fights
	_squad.on_mounted_changed(-1)
	await _clear()


func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	var middle: Vector2 = _tamer_at() + Vector2(0.0, 5.0)
	_wake(middle + Vector2(-5.0, 0.0), middle + Vector2(5.0, 0.0))
	_wake(middle + Vector2(0.0, -4.0), middle + Vector2(0.0, 5.0))
	await _frames(3)
	await _open_focus()
	await _aim_at(SELF, LAST, middle)
	await _frames(40)
	_check(_says("2 scie, 1 incrocio"), "la mira dice quante scie e quanti incroci", _aim.card_lines())
	await _photo("mira_tempesta")
	await _press(&"focus")
	await _frames(120)
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	_squad.set_stage(SELF, 0)
	await _calm()
	_stand(SELF, _tamer_at() + Vector2(5.0, 0.0))
	_place(_tamer_at() + Vector2(2.0, 0.0))
	await _base()
	await _frames(4)
	_check(evolution._progress[SELF] == 1, "ogni traversata conta per crescere", evolution._progress[SELF])
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	evolution._progress.fill(0)
	_horde._notes.count(&"WHIRLS_BORN", SELF, 1)
	await _frames(3)
	_check(evolution._progress[SELF] == 1, "e poi ogni vortice", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	_squad.set_stage(SELF, 0)
	await _clear()
