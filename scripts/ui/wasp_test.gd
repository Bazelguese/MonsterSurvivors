class_name WaspTest
extends GroupTenLineTest
## La vespa nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il decimo gruppo, e firme.md): la stoccata, i fori e
## i colpi che ne escono, Lead by the Nose, Straight to the Point, le tre passive e come evolve.
## Scena: scenes/tests/test_wasp.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, stoccata, foro, elite, naso, dritto, sottopelle, ago, catena, mira, cresce, sella
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "stoccata", "foro", "elite", "naso", "dritto", "sottopelle", "ago", "catena", "mira", "cresce", "sella"]
const MY_COUNT: int = 46
const FIRST: String = "signatures/lead_by_the_nose"
const LAST: String = "signatures/straight_to_the_point"
const FLAME: String = "fire/flare"


func _file_name() -> String:
	return "vespa"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _mate_moves() -> PackedStringArray:
	return [HIT, FLAME]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _open(i: int) -> void:
	_horde._holes._open(i, SELF)


func _is_open(i: int) -> bool:
	return _horde._holes.is_open(i)


func _test_stoccata() -> void:
	await _calm()
	await _frames(3)
	var small: int = _place(_at(SELF) + Vector2(2.0, 0.0))
	var big: int = _elite(_at(SELF) + Vector2(5.0, 0.0))
	await _base()
	await _frames(20)
	await _photo("stoccata")
	_check(_lost(big) > 0.0 and _lost(small) == 0.0, "punge il più grosso, e solo lui", [_lost(big), _lost(small)])
	_check(_marked_by(big, "metal") and _horde._holes.pricks[big] == 1, "lascia il segno di Metallo e una puntura", _horde._holes.pricks[big])
	_check(_at(SELF).distance_to(_horde._pos[big]) > 1.5, "poi torna al suo posto", _at(SELF).distance_to(_horde._pos[big]))
	await _clear()
	await _calm()
	await _frames(3)
	var first: int = _place(_at(SELF) + Vector2(4.0, 0.0))
	await _base()
	await _frames(20)
	var other: int = _elite(_at(SELF) + Vector2(4.0, 2.0))
	await _base()
	await _frames(20)
	_check(_horde._holes.pricks[first] == 2 and _lost(other) == 0.0, "finché quello è in piedi non cambia bersaglio", [_horde._holes.pricks[first], _lost(other)])
	await _base()
	await _frames(20)
	_check(_is_open(first) and _held() == 1.0 and _done(&"HOLED") == 1, "alla terza puntura è forato", [_horde._holes.uses[first], _held()])
	var uid: int = _horde._uid[other]
	_kill(first)
	await _frames(2)
	await _base()
	await _frames(20)
	_check(_lost(_index(uid)) > 0.0, "se cade passa a un altro", _lost(_index(uid)))
	await _clear()


func _test_foro() -> void:
	await _calm()
	await _frames(3)
	var from: Vector2 = _at(FERRET_HERE)
	var i: int = _place(from + Vector2(4.0, 0.0))
	var behind: int = _place(from + Vector2(7.0, 0.3))
	var beside: int = _place(from + Vector2(4.0, 3.5))
	var before: int = _place(from + Vector2(1.5, 0.0))
	var too_far: int = _place(from + Vector2(13.0, 0.0))
	_open(i)
	_mate_hits(i, FERRET_HERE, FLAME, from)
	await _frames(3)
	await _photo("foro")
	_check(_near(_lost(behind) / _lost(i), 0.55, 0.02), "la mossa di un compagno esce dietro, con più di metà della forza", [_lost(behind), _lost(i)])
	_check(_has(behind, Horde.STATUS_BURN), "e coi suoi stati", _horde._status[behind])
	_check(_lost(beside) == 0.0 and _lost(before) == 0.0 and _lost(too_far) == 0.0, "non prende chi è di lato, davanti o troppo lontano", [_lost(beside), _lost(before), _lost(too_far)])
	_check(not _is_open(i) and _done(&"THROUGH_HOLES") == 1, "poi il foro si chiude", _deeds)
	var after: float = _lost(behind)
	_mate_hits(i, FERRET_HERE, FLAME, from)
	await _frames(3)
	_check(_lost(behind) <= after + 1.0, "e la seconda non esce più", _lost(behind) - after)
	_open(i)
	after = _lost(behind)
	_mate_hits(i, SELF, HIT, from)
	await _frames(3)
	_check(_is_open(i) and _lost(behind) <= after + 1.0, "le mosse della vespa non ci entrano")
	_mate_hits(i, FERRET_HERE, HIT, from + Vector2(8.0, 0.0))
	await _frames(3)
	_check(_lost(before) > 0.0, "chi lancia dall'altra parte la fa uscire dall'altra parte", _lost(before))
	await _clear()
	# Se il colpo lo batte, esce lo stesso.
	i = _place(from + Vector2(4.0, 0.0))
	behind = _place(from + Vector2(6.5, 0.0))
	_open(i)
	_horde._hp[i] = 1.0
	var uid: int = _horde._uid[behind]
	_mate_hits(i, FERRET_HERE, FLAME, from)
	await _frames(3)
	_check(_lost(_index(uid)) > 0.0, "esce anche se chi è forato cade", _lost(_index(uid)))
	await _clear()
	_check(_launch_is_seen(), "il lancio vero dice da dove parte")
	i = _place(_at(FERRET_HERE) + Vector2(3.0, 0.0))
	behind = _place(_at(FERRET_HERE) + Vector2(6.0, 0.0))
	_open(i)
	await _ready_again(FERRET_HERE)
	await _launch(FERRET_HERE, HIT, _horde._pos[i], _horde._pos[i])
	await _frames(25)
	_check(_lost(behind) > 0.0, "e la mossa lanciata dalla squadra ci passa", _lost(behind))
	await _clear()


func _launch_is_seen() -> bool:
	var rider: HordeRiders.Rider = HordeRiders.Rider.new()
	_squad._holes.rides(FERRET_HERE, rider, Vector2(1.0, 2.0))
	var mine: HordeRiders.Rider = HordeRiders.Rider.new()
	_squad._holes.rides(SELF, mine, Vector2(1.0, 2.0))
	return rider.from == Vector2(1.0, 2.0) and not mine.from.is_finite()


func _test_elite() -> void:
	await _calm()
	await _frames(3)
	var elite: int = _elite(_at(SELF) + Vector2(4.0, 0.0))
	for n: int in 5:
		_horde._holes._prick(elite, SELF, 1)
	_check(not _is_open(elite), "un élite ne vuole sei")
	_horde._holes._prick(elite, SELF, 1)
	_check(_horde._holes.uses[elite] == 3, "e il suo foro regge tre mosse", _horde._holes.uses[elite])
	_squad.set_stage(SELF, 2)
	await _frames(3)
	var other: int = _place(_at(SELF) + Vector2(3.0, 0.0))
	_horde._holes._prick(other, SELF, 1)
	_horde._holes._prick(other, SELF, 1)
	_check(_is_open(other) and _horde._holes.needles[SELF].elite_needs == 4, "allo stadio 3 ne bastano due, e quattro", _horde._holes.needles[SELF].elite_needs)
	_kill(elite)
	await _frames(2)
	_check(_done(&"HOLED_ELITES") == 1, "un élite battuto da forato conta", _deeds)
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_naso() -> void:
	await _calm()
	await _ready_again(SELF)
	await _frames(3)
	var i: int = _place(_at(SELF) + Vector2(5.0, 0.0), LIFE, true)
	_horde._speed[i] = 2.0
	var goal: Vector2 = _horde._pos[i] + Vector2(0.0, 7.0)
	var by_way: int = _place(_horde._pos[i] + Vector2(0.2, 3.0), LIFE, true)
	var stood: Vector2 = _horde._pos[by_way]
	await _launch(SELF, FIRST, _horde._pos[i], goal)
	await _frames(20)
	await _photo("naso")
	_check(_lost(i) > 0.0 and _is_open(i), "resta forato", [_lost(i), _is_open(i)])
	await _frames(200)
	_check(_horde._pos[i].distance_to(goal) < 1.2, "e va dove hai puntato", _horde._pos[i].distance_to(goal))
	_check(_horde._pos[by_way].distance_to(stood) > 0.4, "chi trova gli fa posto", _horde._pos[by_way].distance_to(stood))
	_check(_horde._wiles.ways[i] == HordeWiles.Way.LED and _horde._wiles.goals[i] == goal, "intanto non attacca")
	await _frames(200)
	_check(_horde._wiles.ways[i] != HordeWiles.Way.LED, "dopo sei secondi è libero")
	await _clear()
	await _ready_again(SELF)
	var elite: int = _elite(_at(SELF) + Vector2(5.0, 0.0))
	var at: Vector2 = _horde._pos[elite]
	await _launch(SELF, FIRST, at, at + Vector2(0.0, 6.0))
	await _frames(20)
	_check(_is_open(elite) and _has(elite, Horde.STATUS_STUN) and _horde._pos[elite].distance_to(at) < 0.2 and _near(_horde._stun_left[elite], 1.75, 0.3), "un élite resta lì, fermo due secondi e forato", [_horde._stun_left[elite], _horde._pos[elite] - at])
	await _clear()


# Le corse di Straight to the Point, da dove a dove.
var _runs: Array[PackedVector2Array] = []


func _note_run(shape: TechniqueData.Shape, a: Vector2, b: Vector2, _size: float, attack: AttackInfo) -> void:
	if shape == TechniqueData.Shape.LINE and attack.source == SELF:
		_runs.append(PackedVector2Array([a, b]))


func _test_dritto() -> void:
	_combat.area_damage_requested.connect(_note_run)
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	await _frames(3)
	var from: Vector2 = _at(SELF)
	var fresh: int = _place(from + Vector2(3.0, 0.0), LIFE, true)
	var holed: int = _place(from + Vector2(5.0, 0.0), LIFE, true)
	_open(holed)
	_runs.clear()
	await _launch(SELF, LAST, from, from + Vector2(16.0, 0.0))
	await _frames(4)
	await _photo("dritto")
	_check(_near(_lost(holed) / _lost(fresh), 2.0, 0.05), "chi era già forato prende il doppio", [_lost(holed), _lost(fresh)])
	_check(_horde._state[holed] == Horde.STATE_DOWNED and _horde._state[fresh] != Horde.STATE_DOWNED, "e va a terra")
	_check(_is_open(fresh), "chi non lo era adesso lo è")
	await _frames(80)
	_check(_runs.size() == 1, "senza élite forati non torna", _runs)
	await _clear()
	await _calm()
	await _ready_again(SELF)
	await _frames(3)
	from = _at(SELF)
	var elite: int = _elite(from + Vector2(6.0, 0.0))
	fresh = _place(from + Vector2(3.0, 0.0), LIFE, true)
	_open(elite)
	_runs.clear()
	await _launch(SELF, LAST, from, from + Vector2(16.0, 0.0))
	await _frames(4)
	var once: float = _lost(fresh)
	await _frames(60)
	_check(_runs.size() == 2 and _runs[1] == PackedVector2Array([_runs[0][1], _runs[0][0]]) and _lost(fresh) > once * 2.9, "con un élite forato rifà la strada, e li trova tutti aperti", [_runs, _lost(fresh), once])
	_check(_at(SELF).distance_to(from) < 3.0, "e torna da dove era partita", _at(SELF).distance_to(from))
	await _frames(80)
	_check(_runs.size() == 2, "una volta sola", _runs)
	_combat.area_damage_requested.disconnect(_note_run)
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_sottopelle() -> void:
	for on: bool in [true, false]:
		_give(SELF, "sottopelle" if on else "")
		await _calm()
		await _frames(3)
		var i: int = _place(_at(SELF) + Vector2(4.0, 0.0))
		_open(i)
		_horde._apply_statuses(i, 0.3, 1.0, 0.0)
		await _frames(240)
		_check(_has(i, Horde.STATUS_SLOW) == on, "finché è forato gli stati non finiscono" if on else "senza la passiva finiscono", _horde._status[i])
		if on:
			_horde._holes._close(i)
			await _frames(70)
			_check(not _has(i, Horde.STATUS_SLOW), "chiuso il foro riprendono a passare")
		await _clear()
	_give(SELF, "")


func _test_ago() -> void:
	for on: bool in [true, false]:
		_give(SELF, "ago_lasciato" if on else "")
		await _calm()
		await _frames(3)
		var i: int = _place(_at(SELF) + Vector2(4.0, 0.0))
		await _base()
		await _frames(20)
		_swap(FERRET_HERE, SELF)
		await _frames(4)
		_check(_is_open(i) == on, "uscendo lascia forato chi stava pungendo" if on else "senza la passiva no", _is_open(i))
		if on:
			_mate_hits(i, FERRET_HERE, HIT, _at(FERRET_HERE))
			await _frames(2)
			_mate_hits(i, JELLY_HERE, HIT, _at(FERRET_HERE))
			await _frames(2)
			_check(_is_open(i), "e il foro non si chiude")
			await _all_in()
			_mate_hits(i, FERRET_HERE, HIT, _at(FERRET_HERE))
			await _frames(2)
			_check(not _is_open(i), "finché lei non rientra")
		await _all_in()
		await _clear()
	_give(SELF, "")


func _test_catena() -> void:
	for on: bool in [true, false]:
		_give(SELF, "a_catena" if on else "")
		await _calm()
		await _frames(3)
		var from: Vector2 = _at(FERRET_HERE)
		var i: int = _place(from + Vector2(3.0, 0.0))
		var row: PackedInt32Array = PackedInt32Array()
		for n: int in 8:
			row.append(_place(from + Vector2(4.0 + n * 0.6, 0.0)))
		_open(i)
		_mate_hits(i, FERRET_HERE, HIT, from)
		await _frames(3)
		var open: int = Array(row).filter(func(k: int) -> bool: return _is_open(k)).size()
		_check(open == (6 if on else 0), "chi è preso all'uscita resta forato, al più sei" if on else "senza la passiva nessuno", open)
		await _clear()
	_give(SELF, "")


func _test_mira() -> void:
	await _calm()
	await _ready_again(SELF)
	await _ready_again(FERRET_HERE)
	await _frames(3)
	var foe: int = _place(_at(FERRET_HERE) + Vector2(3.0, 0.0))
	_open(foe)
	await _open_focus()
	await _settle_aim(FERRET_HERE, FLAME, _horde._pos[foe])
	_check(_says("1 forato: esce dall'altra parte"), "la mira dice chi è forato", _aim.card_lines())
	await _photo("mira_foro")
	await _press(&"focus")
	await _frames(120)
	await _open_focus()
	await _settle_aim(SELF, FIRST, _horde._pos[foe])
	_check(_says("Primo clic: chi menare per il naso"), "Lead by the Nose si mira due volte", _aim.card_lines())
	await _photo("mira_naso")
	await _press(&"focus")
	await _frames(120)
	await _clear()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	_squad.set_stage(SELF, 0)
	await _calm()
	await _frames(3)
	_open(_place(_at(SELF) + Vector2(5.0, 0.0)))
	await _frames(3)
	_check(evolution._progress[SELF] == 1, "ogni nemico forato conta per crescere", evolution._progress[SELF])
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	evolution._progress.fill(0)
	_horde._notes.count(&"THROUGH_HOLES", SELF, 4)
	await _frames(3)
	_check(evolution._progress[SELF] == 4, "e poi chi è preso da una mossa uscita da un foro", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_sella() -> void:
	_squad.set_stage(SELF, 1)
	await _calm()
	await _ride(SELF)
	var near: int = _place(_at(SELF) + Vector2(1.5, 0.0))
	var far: int = _elite(_at(SELF) + Vector2(6.0, 0.0))
	await _base()
	_check(_lost(near) > 0.0 and _lost(far) == 0.0, "in sella punge chi le è addosso", [_lost(near), _lost(far)])
	await _ride(-1)
	_squad.set_stage(SELF, 0)
	await _clear()
