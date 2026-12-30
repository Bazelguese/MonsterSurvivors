class_name SkySnakeTest
extends GroupElevenLineTest
## Il serpente delle correnti nella partita (l'undicesimo gruppo di docs/nuovo_sistema/): la perla che passa di mano, chi
## solleva, quando cade, Pearls Before Swine, Come Full Circle, le tre passive e come evolve.
## Scena: scenes/tests/test_sky_snake.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, perla, solleva, cade, spira, porci, giro, sa_di_te, al_volo, pioggia, mira, cresce, sella
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "perla", "solleva", "cade", "spira", "porci", "giro", "sa_di_te", "al_volo", "pioggia", "mira", "cresce", "sella"]
const MY_COUNT: int = 71
const FIRST: String = "signatures/pearls_before_swine"
const LAST: String = "signatures/come_full_circle"


func _file_name() -> String:
	return "serpente"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _pearl() -> SquadPearl.Pearl:
	return _squad._pearl.pearls.get(SELF)


# La perla è di holder, con questa carica.
func _give_pearl(holder: int, amount: float, before: int = -1) -> void:
	await _frames(1)
	_pearl().holder = holder
	_pearl().before = before
	_pearl().lying = Vector2.INF
	_hold(amount)
	await _frames(1)


# Il mostro usa una mossa che non colpisce nessuno di quelli della prova.
func _uses(monster: int) -> void:
	_squad._pearl.launched(monster, _file(HIT), Vector2.ZERO)


func _is_up(i: int) -> bool:
	return _horde._lift_left[i] > 0.0


# count nemici attorno ad at.
func _ring_of(at: Vector2, count: int, radius: float = 0.8) -> PackedInt32Array:
	var uids: PackedInt32Array = PackedInt32Array()
	for n: int in count:
		uids.append(_horde._uid[_place(at + Vector2.from_angle(TAU * n / count) * radius)])
	return uids


func _up(uids: PackedInt32Array) -> int:
	return Array(uids).filter(func(uid: int) -> bool: return _index(uid) >= 0 and _is_up(_index(uid))).size()


func _test_perla() -> void:
	await _stage(0)
	await _give_pearl(SELF, 0.0)
	_check(_squad.sights.pearls.has(SELF) and _squad.sights.pearls[SELF][0] == SELF, "all'inizio la perla è sua", _squad.sights.pearls)
	_uses(FERRET_HERE)
	await _frames(2)
	_check(_pearl().holder == FERRET_HERE and _held() == 1.0 and _done(&"PEARL_PASSED") == 1, "vola a chi usa una mossa, e si carica di uno", [_pearl().holder, _held()])
	_check(_squad.sights.pearls[SELF][0] == FERRET_HERE and _squad.sights.pearls[SELF][3] < 1.0, "e si vede volare", _squad.sights.pearls)
	_uses(FERRET_HERE)
	_check(_held() == 1.0, "allo stesso no", _held())
	_uses(JELLY_HERE)
	_check(_pearl().holder == JELLY_HERE and _held() == 2.0, "poi a un altro", _held())
	_uses(SELF)
	_check(_pearl().holder == SELF and _held() == 3.0 and _done(&"PEARL_FILLED") == 1, "tornando da lui la carica resta: allo stadio 1 tre, ed è piena", [_held(), _deeds])
	_uses(FERRET_HERE)
	_check(_held() == 3.0 and _done(&"PEARL_FILLED") == 1, "di più non si carica", _held())
	await _stage(2)
	await _give_pearl(SELF, 4.0)
	_uses(FERRET_HERE)
	_check(_held() == 5.0, "allo stadio 3 cinque", _held())
	await _stage(0)


func _test_solleva() -> void:
	await _stage(0)
	var at: Vector2 = _at(JELLY_HERE) + Vector2(4.0, 0.0)
	await _give_pearl(SELF, 0.0)
	var uids: PackedInt32Array = _ring_of(at, 8)
	_mate_uses(JELLY_HERE, at)
	await _frames(3)
	_check(_up(uids) == 0 and _pearl().holder == JELLY_HERE, "la mossa che chiama la perla non solleva ancora", _up(uids))
	_mate_uses(JELLY_HERE, at)
	await _frames(3)
	await _photo("sollevati")
	_check(_up(uids) == 3, "quella dopo sì: tre per ogni carica", _up(uids))
	_check(_held() == 1.0, "e la carica resta", _held())
	var one: int = -1
	for uid: int in uids:
		if _is_up(_index(uid)):
			one = uid
	await _frames(20)
	_check(_horde.lift_of(_index(one)) > 1.0, "stanno per aria", _horde.lift_of(_index(one)))
	await _until(func() -> bool: return not _is_up(_index(one)), 90)
	await _frames(2)
	_check(_horde._state[_index(one)] == Horde.STATE_DOWNED, "dopo un secondo cadono", _horde._state[_index(one)])
	await _clear()
	await _give_pearl(JELLY_HERE, 3.0)
	uids = _ring_of(at, 12)
	_mate_uses(JELLY_HERE, at)
	await _frames(3)
	_check(_up(uids) == 9, "più è carica, più ne solleva", _up(uids))
	await _clear()
	await _give_pearl(JELLY_HERE, 3.0)
	var elite: int = _elite(at)
	_mate_uses(JELLY_HERE, at)
	await _frames(2)
	_check(not _is_up(elite) and _has(elite, Horde.STATUS_STUN) and _horde._stun_left[elite] < 0.7, "un élite non sale: resta fermo un attimo", _horde._stun_left[elite])
	await _clear()


# Una mossa di monster su at, coi numeri del suo lancio vero (senza muoverlo).
func _mate_uses(monster: int, at: Vector2) -> void:
	var move: TechniqueData = _file(HIT)
	_squad._lend_rider(monster, move, _at(monster))
	var blow: AttackInfo = AttackInfo.new(1.0, move.type, false)
	blow.source = monster
	blow.technique = move
	blow.can_react = true
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 1.6, blow)
	_squad._pearl.launched(monster, move, at)


func _test_cade() -> void:
	await _stage(0)
	await _give_pearl(FERRET_HERE, 3.0)
	_squad.on_monster_struck(JELLY_HERE, 5.0, null, true)
	_check(not _pearl().lying.is_finite(), "se colpiscono un altro la perla resta dov'è")
	_squad._offsets[FERRET_HERE] = Vector2(5.0, 0.0)
	_squad._world_positions[FERRET_HERE] = _tamer_at() + Vector2(5.0, 0.0)
	_squad.on_monster_struck(FERRET_HERE, 5.0, null, true)
	await _frames(1)
	_check(_pearl().lying.is_finite() and _held() == 1.0, "se un élite ferisce chi ce l'ha cade, e perde metà della carica", [_pearl().lying, _held()])
	_check(_squad.sights.pearls[SELF][0] == -1, "e si vede a terra", _squad.sights.pearls)
	_uses(JELLY_HERE)
	_check(_pearl().lying.is_finite() and _held() == 1.0, "da lì non la chiama nessuno")
	await _frames(5)
	_pearl().lying = _tamer_at() + Vector2(1.0, 0.0)
	await _frames(2)
	_check(not _pearl().lying.is_finite() and _pearl().holder == SELF and _held() == 1.0, "ci passi sopra, e torna da lui", _pearl().holder)
	await _give_pearl(FERRET_HERE, 2.0)
	_squad._offsets[FERRET_HERE] = Vector2(5.0, 0.0)
	_squad._world_positions[FERRET_HERE] = _tamer_at() + Vector2(5.0, 0.0)
	_wound(FERRET_HERE, 5.0)
	await _frames(3)
	_check(_pearl().lying.is_finite() and _held() == 1.0, "anche se chi ce l'ha va a terra", [_pearl().lying, _held()])
	_health._revive(FERRET_HERE, false)
	await _stage(0)
	await _clear()


func _test_spira() -> void:
	await _stage(0)
	var here: Vector2 = _tamer_at()
	var near: int = _place(here + Vector2(1.6, 0.0))
	var other: int = _place(here + Vector2(-1.8, 0.5))
	var far: int = _place(here + Vector2(5.0, 0.0))
	await _frames(3)
	await _base()
	_check(_lost(near) > 0.0 and _lost(other) > 0.0, "un giro stretto attorno a te, e prende tutti", [_lost(near), _lost(other)])
	_check(_lost(far) == 0.0 and _marked_by(near, "air"), "chi è lontano no; e lascia il segno di Aria", _lost(far))
	await _clear()


func _test_porci() -> void:
	await _stage(0)
	await _ready_again(SELF)
	await _give_pearl(FERRET_HERE, 0.0)
	var at: Vector2 = _at(SELF) + Vector2(5.0, 0.0)
	var uids: PackedInt32Array = _ring_of(at, 12, 1.5)
	var elite: int = _elite(at + Vector2(0.0, 0.6))
	await _launch(SELF, FIRST, at, at)
	await _frames(4)
	_check(_up(uids) == 10, "ne tiene per aria dieci", _up(uids))
	_check(_has(elite, Horde.STATUS_SLOW) and not _is_up(elite), "un élite la guarda, e rallenta")
	_check(_held() == 2.0, "ogni cinque presi la perla si carica di uno", _held())
	_check(not _squad.sights.pearls.has(SELF) and not _squad.sights.pearl_tosses.is_empty(), "la perla è in mezzo a loro", _squad.sights.pearls)
	var one: int = -1
	for uid: int in uids:
		if _is_up(_index(uid)):
			one = uid
	var from: Vector2 = _horde._pos[_index(one)] - at
	await _frames(40)
	await _photo("in_tondo")
	_check(absf(from.angle_to(_horde._pos[_index(one)] - at)) > 0.6 and _near(from.length(), _horde._pos[_index(one)].distance_to(at), 0.2), "girano in tondo", from.angle_to(_horde._pos[_index(one)] - at))
	await _frames(110)
	_check(_up(uids) == 10, "per tre secondi", _up(uids))
	await _frames(60)
	_check(_up(uids) == 0 and _pearl().holder == FERRET_HERE and _squad.sights.pearls.has(SELF), "poi cadono, e lei torna da chi l'aveva", [_up(uids), _pearl().holder])
	await _clear()


# I tre mostri a triangolo attorno a dove sono; il mezzo.
func _spread() -> Vector2:
	var here: Vector2 = _tamer_at()
	var spots: PackedVector2Array = [here + Vector2(-5.0, 4.0), here + Vector2(5.0, 4.0), here + Vector2(0.0, -6.0)]
	for m: int in 3:
		_squad._held[m] = 1
		_squad._hold_position[m] = spots[m]
		_squad._offsets[m] = spots[m] - here
		_squad._world_positions[m] = spots[m]
	return here + Vector2(0.0, 0.7)


func _test_giro() -> void:
	await _stage(2)
	await _ready_again(SELF)
	await _give_pearl(FERRET_HERE, 2.0)
	var middle: Vector2 = _spread()
	await _frames(2)
	_check(_squad._pearl.ring_of(SELF).size() == 3 and _squad._pearl.ring_of(SELF)[0].distance_to(_at(SELF)) < 0.1, "il giro parte da lui e passa da ogni mostro", _squad._pearl.ring_of(SELF))
	var inside: int = _horde._uid[_place(middle)]
	var on_road: int = _horde._uid[_place(_at(SELF).lerp(_at(FERRET_HERE), 0.5) + Vector2(0.0, 0.5))]
	var outside: int = _horde._uid[_place(middle + Vector2(12.0, 0.0))]
	var elite: int = _horde._uid[_elite(middle + Vector2(1.5, 0.0))]
	_squad._held[SELF] = 0
	await _launch(SELF, LAST, _at(SELF), _at(SELF))
	_check(_held() == 0.0 and _pearl().holder == SELF, "spende tutta la carica, e la perla torna da lui", [_held(), _pearl().holder])
	await _until(func() -> bool: return _lost(_index(on_road)) > 0.0, 90)
	var one: float = _lost(_index(on_road))
	await _photo("giro")
	_check(_squad.sights.pearl_runs.has(SELF), "si vede correre", _squad.sights.pearl_runs)
	await _until(func() -> bool: return _is_up(_index(inside)), 300)
	await _photo("figura")
	_check(_near(_lost(_index(on_road)) / one, 3.0, 0.1), "un giro, più uno per carica: chi è sulla strada li prende tutti", _lost(_index(on_road)) / one)
	_check(_is_up(_index(inside)) and _lost(_index(inside)) == 0.0, "alla fine chi sta dentro la figura va su", _lost(_index(inside)))
	_check(not _is_up(_index(elite)) and _has(_index(elite), Horde.STATUS_STUN), "un élite resta fermo un attimo")
	await _until(func() -> bool: return _lost(_index(inside)) > 0.0, 120)
	await _frames(3)
	_check(_near(_lost(_index(inside)) / one, 2.0, 0.1) and _horde._state[_index(inside)] == Horde.STATE_DOWNED, "e viene sbattuto giù, forte il doppio", [_lost(_index(inside)) / one, _horde._state[_index(inside)]])
	_check(_lost(_index(elite)) > 0.0 and _lost(_index(outside)) == 0.0, "l'élite si ferisce; chi è fuori no", _lost(_index(outside)))
	_check(_horde._pearls.runs.is_empty() and not _squad.sights.pearl_runs.has(SELF), "e il giro è finito")
	await _clear()
	_squad._held.fill(0)
	_wound(JELLY_HERE, 5.0)
	await _frames(2)
	_check(_squad._pearl.ring_of(SELF).size() == 3 and _squad._pearl.ring_of(SELF).has(_tamer_at()), "con due mostri soli il terzo punto è il domatore", _squad._pearl.ring_of(SELF))
	_health._revive(JELLY_HERE, false)
	await _stage(0)
	await _clear()


func _test_sa_di_te() -> void:
	for on: bool in [true, false]:
		_give(SELF, "sa_di_te" if on else "")
		await _stage(0)
		var at: Vector2 = _at(FERRET_HERE) + Vector2(4.0, 0.0)
		await _give_pearl(FERRET_HERE, 1.0, JELLY_HERE)
		var i: int = _place(at)
		var reactions: Array[int] = []
		var listen: Callable = func(_a: Variant = null, _b: Variant = null, _c: Variant = null, _d: Variant = null, _e: Variant = null) -> void: reactions.append(1)
		_horde.reactions_triggered.connect(listen)
		var move: TechniqueData = _file("fire/wildfire")
		_squad._lend_rider(FERRET_HERE, move, _at(FERRET_HERE))
		var blow: AttackInfo = AttackInfo.new(1.0, move.type, false)
		blow.source = FERRET_HERE
		blow.technique = move
		blow.can_react = true
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 0.4, blow)
		_horde.reactions_triggered.disconnect(listen)
		_check((reactions.size() > 0) == on, "la mossa di fuoco trova il segno d'Acqua di chi l'aveva prima, e reagisce" if on else "senza la passiva no", [reactions.size(), _horde._mark[i]])
		await _clear()
	_give(SELF, "")


func _test_al_volo() -> void:
	for on: bool in [true, false]:
		_give(SELF, "al_volo" if on else "")
		await _stage(0)
		await _give_pearl(FERRET_HERE, 3.0)
		_squad._offsets[FERRET_HERE] = Vector2(5.0, 0.0)
		_squad._world_positions[FERRET_HERE] = _tamer_at() + Vector2(5.0, 0.0)
		var i: int = _place(_at(FERRET_HERE) + Vector2(1.5, 0.0), LIFE, true)
		var from: Vector2 = _horde._pos[i]
		_wound(FERRET_HERE, 5.0)
		await _frames(20)
		_check((_held() == 3.0 and _pearl().holder in [SELF, JELLY_HERE]) == on, "se chi ce l'ha cade la prende il più vicino, con tutta la carica" if on else "senza la passiva cade", [_held(), _pearl().holder])
		_check((_horde._pos[i].distance_to(from) > 1.0) == on, "e il vento spinge via chi era lì" if on else "e niente vento", _horde._pos[i].distance_to(from))
		_health._revive(FERRET_HERE, false)
		await _clear()
	_give(SELF, "al_volo")
	await _stage(0)
	_swap(SELF, FERRET_HERE)
	await _frames(3)
	_health.on_field_changed(PackedInt32Array([SELF, JELLY_HERE]), PackedInt32Array([FERRET_HERE]))
	_squad.on_field_changed(PackedInt32Array([SELF, JELLY_HERE]), PackedInt32Array([FERRET_HERE]))
	await _give_pearl(JELLY_HERE, 2.0)
	_health.on_field_changed(PackedInt32Array([SELF, FERRET_HERE]), PackedInt32Array([JELLY_HERE]))
	_squad.on_field_changed(PackedInt32Array([SELF, FERRET_HERE]), PackedInt32Array([JELLY_HERE]))
	await _until(func() -> bool: return _pearl().holder == FERRET_HERE, 90)
	_check(_pearl().holder == FERRET_HERE and _held() == 2.0, "se chi ce l'ha esce, va a chi entra", [_pearl().holder, _held(), _pearl().lying])
	_give(SELF, "")
	await _all_in()
	await _stage(0)


func _test_pioggia() -> void:
	for on: bool in [true, false]:
		_give(SELF, "pioggia" if on else "")
		await _stage(0)
		await _give_pearl(SELF, 2.0)
		var i: int = _place(_tamer_at() + Vector2(4.0, 0.0))
		var far: int = _place(_tamer_at() + Vector2(60.0, 0.0))
		_uses(FERRET_HERE)
		await _frames(10)
		_check(_marked_by(i, "water") == on, "a carica piena piove: chi si vede ha il segno d'Acqua" if on else "senza la passiva no", _horde._mark[i])
		_check(_held() == (0.0 if on else 3.0), "e la carica riparte da zero" if on else "e la carica resta", _held())
		if on:
			_check(_horde._mark[far] == 0 and _squad.sights.rains.has(SELF), "chi non si vede no", _horde._mark[far])
			_horde._mark[i] = 0
			await _frames(20)
			_check(_marked_by(i, "water"), "chi lo perde lo riprende")
			await _frames(350)
			_horde._mark[i] = 0
			await _frames(20)
			_check(_horde._mark[i] == 0 and _squad.sights.rains.is_empty(), "dopo sei secondi smette", _squad.sights.rains)
		await _clear()
	_give(SELF, "")
	await _stage(0)


func _test_mira() -> void:
	await _stage(2)
	await _ready_again(SELF)
	await _give_pearl(FERRET_HERE, 2.0)
	var middle: Vector2 = _spread()
	await _frames(2)
	_check(_promise(LAST, _at(SELF)).note.contains("la perla fa 3 giri"), "la mira dice quanti giri fa", _promise(LAST, _at(SELF)).note)
	_check(_promise(HIT, middle, JELLY_HERE).note.contains("la perla vola qui: carica 3"), "e che la perla vola da chi usa la mossa", _promise(HIT, middle, JELLY_HERE).note)
	await _give_pearl(JELLY_HERE, 2.0)
	_check(_promise(HIT, middle, JELLY_HERE).note.contains("solleva i primi 6"), "se ce l'ha già, quanti ne solleva", _promise(HIT, middle, JELLY_HERE).note)
	_place(middle)
	_place(middle + Vector2(1.0, 0.5))
	_place(middle + Vector2(12.0, 0.0))
	await _open_focus()
	_spread()
	await _settle_aim(SELF, LAST, _at(SELF))
	_check(_aim._enemy_count == 2, "e conta chi sta dentro la figura", _aim._enemy_count)
	await _photo("mira")
	await _press(&"focus")
	_squad._held.fill(0)
	await _frames(120)
	await _clear()
	await _stage(0)


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	await _stage(0)
	await _give_pearl(SELF, 0.0)
	_uses(FERRET_HERE)
	_uses(JELLY_HERE)
	_check(evolution._progress[SELF] == 2, "ogni passaggio conta per crescere", evolution._progress[SELF])
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	evolution._progress.fill(0)
	await _give_pearl(SELF, 3.0)
	_uses(FERRET_HERE)
	_check(evolution._progress[SELF] == 1, "e poi le volte che è piena", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_sella() -> void:
	await _stage(2)
	await _ride(SELF)
	var near: int = _place(_tamer_at() + Vector2(1.6, 0.0))
	await _frames(4)
	await _base()
	_check(_lost(near) > 0.0, "in sella la Spira gira lo stesso", _lost(near))
	await _ride(-1)
	await _give_pearl(FERRET_HERE, 4.0)
	_swap(FERRET_HERE, SELF)
	await _frames(5)
	_check(_pearl().holder == SELF and _held() == 4.0 and not _squad.sights.pearls.has(SELF), "se va in riserva se la porta via, carica com'era", [_pearl().holder, _held()])
	_uses(FERRET_HERE)
	_check(_held() == 4.0, "e di là non la chiama nessuno", _held())
	await _all_in()
	await _stage(0)
	await _clear()
