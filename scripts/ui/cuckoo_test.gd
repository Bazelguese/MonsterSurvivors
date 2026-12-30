class_name CuckooTest
extends GroupSixLineTest
## Il cuculo nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il sesto gruppo, e firme.md): la Boccata, l'inganno, Big Mouth, Empty Nest, le tre passive e come evolve.
## Scena: scenes/tests/test_cuckoo.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, boccata, inganno, bocca, nido, genitori, uovo, rapace, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "boccata", "inganno", "bocca", "nido", "genitori", "uovo", "rapace", "cresce"]
const MY_COUNT: int = 40
const FIRST: String = "signatures/big_mouth"
const LAST: String = "signatures/empty_nest"


func _file_name() -> String:
	return "cuculo"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _mate_moves() -> PackedStringArray:
	return [HIT]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _test_boccata() -> void:
	await _calm()
	var i: int = _place(_at(SELF) + Vector2(1.6, 0.0))
	await _base()
	_check(_horde._hp[i] < LIFE and _marked_by(i, "corruption"), "becca chi ha davanti e lascia il segno di Corruzione", _horde._hp[i])
	await _photo("boccata")
	await _clear()


func _test_inganno() -> void:
	await _calm()
	_squad.set_stage(SELF, 0)
	var from: Vector2 = _at(SELF)
	var near: Array[int] = []
	for k: int in 5:
		near.append(_place(from + Vector2.from_angle(TAU * k / 5.0) * 1.7))
	var far: int = _place(from + Vector2(6.0, 0.0))
	var elite: int = _elite(from + Vector2(0.0, -2.2))
	await _frames(4)
	var fooled: int = near.filter(func(i: int) -> bool: return _way(i) == HordeWiles.Way.FOOLED).size()
	_check(fooled == 3 and _way(far) == 0 and _way(elite) == 0, "allo stadio 1 ne inganna tre fra quelli vicini, mai un élite", [fooled, _way(far), _way(elite)])
	_check(_held() == 3.0 and _done(&"FOOLED") == 3, "e li conta", [_held(), _deeds])
	_check(_signs() == 3, "e su ognuno batte un cuore", _signs())
	_check(_game.get_node("Hud").shown_gauge(SELF).begins_with("Ingannati 3") and _wheel.tab_line(SELF).contains("ingannati 3/3"), "si legge nella scheda e nella lista del Focus", [_game.get_node("Hud").shown_gauge(SELF), _wheel.tab_line(SELF)])
	await _photo("inganno")
	var fed: int = near.filter(func(i: int) -> bool: return _way(i) == HordeWiles.Way.FOOLED)[0]
	_hit_with(fed, FERRET_HERE, 5.0)
	await _frames(2)
	_check(_way(fed) == HordeWiles.Way.FOOLED, "colpiti, continuano a imboccarlo")
	await _frames(245)
	_check(_way(fed) == 0, "dopo quattro secondi si svegliano", _way(fed))
	await _frames(60)
	_check(_way(fed) == 0, "e per un po' non ci ricascano", _way(fed))
	_squad.set_stage(SELF, 2)
	await _clear()
	await _calm()
	for k: int in 12:
		_place(_at(SELF) + Vector2.from_angle(TAU * k / 12.0) * 1.7)
	await _frames(4)
	_check(_held() == 8.0, "da grande ne inganna otto alla volta", _held())
	# Chi imbocca si ferma davvero: quello che cammina non va dal domatore.
	await _clear()
	_squad.set_stage(SELF, 0)


func _test_bocca() -> void:
	await _calm()
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	var all: Array[int] = []
	for k: int in 10:
		all.append(_place(from + Vector2.from_angle(TAU * k / 10.0) * 3.5))
	var elite: int = _elite(from + Vector2(0.0, -3.5))
	var far: int = _place(from + Vector2(9.0, 0.0))
	await _launch(SELF, FIRST, from, from)
	await _frames(3)
	_check(all.all(func(i: int) -> bool: return _way(i) == HordeWiles.Way.FOOLED and _has(i, Horde.STATUS_CORRUPTED)), "li inganna tutti, anche oltre il massimo, e li corrompe", all.map(func(i: int) -> Array: return [_way(i), _has(i, Horde.STATUS_CORRUPTED)]))
	_check(_horde._hp[all[0]] == LIFE, "senza ferirli", _horde._hp[all[0]])
	_check(_way(elite) == HordeWiles.Way.FOOLED and _way(far) == 0, "anche un élite; non chi è lontano", [_way(elite), _way(far)])
	_check(_held() == 11.0 and _done(&"FOOLED_LOUD") == 11, "e li conta tutti", [_held(), _deeds])
	await _photo("bocca")
	await _frames(140)
	_check(_way(elite) == 0 and _way(all[0]) == HordeWiles.Way.FOOLED, "l'élite si sveglia molto prima", [_way(elite), _way(all[0])])
	await _clear()


func _test_nido() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	var fed: Array[int] = []
	for k: int in 3:
		fed.append(_place(from + Vector2(-0.6 + 0.6 * k, 1.6), LIFE, true))
	await _frames(4)
	_check(_held() == 3.0, "tre lo imboccano", _held())
	var wall: Array[int] = []
	for k: int in 9:
		wall.append(_place(from + Vector2(5.0, -4.0 + k)))
	await _launch(SELF, LAST, from, from + Vector2(9.0, 0.0))
	await _frames(2)
	_check(_horde._flings.flying() == 3 and _held() == 0.0, "volano via tutti e tre", [_horde._flings.flying(), _held()])
	await _frames(14)
	await _photo("nido")
	await _frames(60)
	_check(fed.all(func(i: int) -> bool: return _horde._pos[i].x > from.x + 5.0 and _horde._hp[i] < LIFE), "dalla parte scelta, e si fanno male", fed.map(func(i: int) -> Vector2: return _horde._pos[i]))
	var hurt: Array = wall.filter(func(i: int) -> bool: return _horde._hp[i] < LIFE)
	var down: Array = wall.filter(func(i: int) -> bool: return _horde._state[i] == Horde.STATE_DOWNED)
	_check(hurt.size() >= 3 and hurt.size() < 9 and down.size() >= 1 and down.size() <= 3, "chi incontrano viene ferito, e il primo di ognuno va a terra", [hurt.size(), down.size()])
	await _clear()
	# Senza ingannati: solo una ventata.
	await _calm()
	await _ready_again(SELF)
	from = _at(SELF)
	var pushed: int = _place(from + Vector2(4.5, 0.0), LIFE, true)
	await _launch(SELF, LAST, from, from + Vector2(9.0, 0.0))
	await _frames(40)
	_check(_horde._hp[pushed] == LIFE and _horde._pos[pushed].x > from.x + 5.5, "senza ingannati è solo una ventata che spinge", [_horde._hp[pushed], _horde._pos[pushed].x - from.x])
	await _clear()
	# Un élite ingannato non vola: prende un colpo più forte.
	await _calm()
	await _ready_again(SELF)
	from = _at(SELF)
	var elite: int = _elite(from + Vector2(-2.0, 0.0))
	await _launch(SELF, FIRST, from, from)
	await _frames(3)
	await _ready_again(SELF)
	var at: Vector2 = _horde._pos[elite]
	await _launch(SELF, LAST, from, from + Vector2(9.0, 0.0))
	await _frames(20)
	_check(_horde._hp[elite] < LIFE and _horde._pos[elite].distance_to(at) < 0.5, "un élite non vola, ma prende il colpo", [LIFE - _horde._hp[elite], _horde._pos[elite].distance_to(at)])
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_genitori() -> void:
	for on: bool in [true, false]:
		_give(SELF, "genitori_premurosi" if on else "")
		await _calm()
		var life: float = _health._life[SELF]
		var fed: Array[int] = []
		for k: int in 3:
			fed.append(_place(_at(SELF) + Vector2.from_angle(TAU * k / 3.0) * 1.6))
		await _frames(4)
		_health.on_monster_struck(SELF, 10.0, null, true)
		await _frames(2)
		if on:
			_check(_health._life[SELF] == life, "il colpo dell'élite non lo tocca", _health._life[SELF])
			_check(fed.all(func(i: int) -> bool: return _horde._hp[i] < LIFE and _way(i) == 0), "lo prendono loro, e si svegliano", fed.map(func(i: int) -> Array: return [_horde._hp[i], _way(i)]))
		else:
			_check(_health._life[SELF] < life, "senza la passiva lo prende lui", _health._life[SELF])
			_health._set_life(SELF, life)
		await _clear()


func _test_uovo() -> void:
	_give(SELF, "uovo_nel_nido")
	await _calm()
	var from: Vector2 = _at(SELF)
	var near: int = _place(from + Vector2(3.0, 0.0))
	_bench(true)
	await _frames(4)
	_check(_has_bait(HordeWiles.Bait.EGG) and _way(near) == HordeWiles.Way.BAITED, "in riserva lascia l'uovo, e chi è vicino lo cova", [_horde._wiles.lures.size(), _way(near)])
	await _photo("uovo")
	await _frames(60)
	_bench(false)
	await _frames(1)
	_check(_at(SELF).distance_to(from) < 0.6, "rientrando esce dall'uovo", _at(SELF).distance_to(from))
	await _frames(3)
	_check(not _has_bait(HordeWiles.Bait.EGG) and _fed_now() == 1, "e chi lo covava lo imbocca", _fed_now())
	await _clear()
	await _calm()
	near = _place(_at(SELF) + Vector2(3.0, 0.0))
	_bench(true)
	await _frames(60 * 8 + 10)
	_check(not _has_bait(HordeWiles.Bait.EGG) and _way(near) == 0, "dopo otto secondi l'uovo non c'è più", _horde._wiles.lures.size())
	_bench(false)
	_give(SELF, "")
	await _clear()


func _test_rapace() -> void:
	for on: bool in [true, false]:
		_give(SELF, "rapace_per_finta" if on else "")
		await _calm()
		var i: int = _place(_at(SELF) + Vector2(1.6, 0.0))
		await _frames(4)
		_check(_way(i) == HordeWiles.Way.FOOLED, "lo imbocca", _way(i))
		await _frames(243)
		_check(_has(i, Horde.STATUS_TERROR) == on, "finito l'inganno scappa terrorizzato" if on else "senza la passiva no", _horde._status[i])
		await _clear()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	_squad.set_stage(SELF, 0)
	await _calm()
	var before: int = evolution._progress[SELF]
	_place(_at(SELF) + Vector2(1.6, 0.0))
	await _frames(6)
	_check(evolution._progress[SELF] == before + 1, "ogni ingannato conta per crescere", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	await _clear()


# Quanti nemici vivi lo imboccano adesso. Non col numero di prima: se intanto ne sparisce uno, gli altri scalano.
func _fed_now() -> int:
	return range(_horde._count).filter(func(i: int) -> bool: return _horde._hp[i] > 0.0 and _way(i) == HordeWiles.Way.FOOLED).size()
