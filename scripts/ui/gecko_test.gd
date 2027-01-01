class_name GeckoTest
extends GroupTwelveLineTest
## Il geco elettrostatico nella partita (il dodicesimo gruppo di docs/nuovo_sistema/): gli schiaffi col più e col meno, chi
## si scontra e chi si respinge, gli élite, High Five, Opposites Attract, le tre passive e come evolve.
## Scena: scenes/tests/test_gecko.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, schiaffo, scontro, uguali, elite, cinque, opposti, appiccicoso, coda, stesso_segno, mira,
##                   cresce, sella
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "schiaffo", "scontro", "uguali", "elite", "cinque", "opposti", "appiccicoso", "coda", "stesso_segno", "mira", "cresce", "sella"]
const MY_COUNT: int = 79
const FIRST: String = "signatures/high_five"
const LAST: String = "signatures/opposites_attract"


func _file_name() -> String:
	return "geco"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


# Il segno del nemico i: 1 più, -1 meno, 0 niente.
func _sign(i: int) -> int:
	return _horde._poles.poles[_horde._uid[i]].sign if _horde._poles.is_poled(i) else 0


# Il geco resta dov'è, invece di andare incontro all'orda.
func _stay() -> void:
	_squad._hold_position[SELF] = _at(SELF)
	_squad._held[SELF] = 1


# Un nemico in at, col segno, che si può muovere (held = no).
func _signed(at: Vector2, sign: int, big: bool = false, held: bool = false) -> int:
	var i: int = _elite(at) if big else _place(at, LIFE, not held)
	_horde._poles.mark(i, SELF, sign)
	return _horde._uid[i]


func _lost_of(uid: int) -> float:
	return _lost(_index(uid)) if _index(uid) >= 0 else INF


func _place_of(uid: int) -> Vector2:
	return _horde._pos[_index(uid)]


func _test_schiaffo() -> void:
	await _stage(0)
	_check(_squad.glimpses.hands.get(SELF, 0) == 1, "comincia col più", _squad.glimpses.hands)
	var near: int = _place(_at(SELF) + Vector2(1.2, 0.0))
	var other: int = _place(_at(SELF) + Vector2(0.0, 1.7))
	var far: int = _place(_at(SELF) + Vector2(0.0, -6.0))
	_stay()
	await _base()
	_check(_lost(near) > 0.0 and _lost(other) == 0.0 and _lost(far) == 0.0, "una manata sola, al più vicino", [_lost(near), _lost(other)])
	_check(_sign(near) == 1 and _marked_by(near, "lightning"), "lascia il più, e il segno di Fulmine", _sign(near))
	_check(_squad.glimpses.hands[SELF] == -1, "poi tocca all'altra mano", _squad.glimpses.hands)
	_check(_held() == 1.0, "e conta i segnati", _held())
	await _base()
	_check(_sign(other) == -1 and _lost(other) > 0.0, "la seconda va a chi non ha ancora il segno, ed è un meno", _sign(other))
	_check(_squad.glimpses.poles.size() == 2, "si vedono tutti e due", _squad.glimpses.poles)
	await _photo("segni")
	await _clear()
	_squad._held[SELF] = 0
	var one: int = _signed(_at(SELF) + Vector2(9.0, 0.0), 1, false, true)
	await _frames(470)
	_check(_sign(_index(one)) == 1, "il segno dura otto secondi", _sign(_index(one)))
	await _frames(20)
	_check(_sign(_index(one)) == 0 and _held() == 0.0, "poi sparisce", _held())
	await _clear()
	for n: int in 34:
		_signed(_at(SELF) + Vector2(8.0 + 4.0 * (n % 6), 4.0 * (n / 6.0)), 1)
	_check(_horde._poles.poles.size() == 30, "trenta alla volta, non di più", _horde._poles.poles.size())
	await _clear()


func _test_scontro() -> void:
	await _stage(0)
	var mid: Vector2 = _at(SELF) + Vector2(10.0, 0.0)
	var one: int = _signed(mid + Vector2(-1.9, 0.0), 1)
	var two: int = _signed(mid + Vector2(1.9, 0.0), -1)
	var beside: int = _horde._uid[_place(mid + Vector2(0.0, 0.9))]
	var away: int = _horde._uid[_place(mid + Vector2(0.0, 5.0))]
	await _frames(3)
	_check(_place_of(one).distance_to(_place_of(two)) < 3.7 and _squad.glimpses.poles[0][5].is_finite(), "il più e il meno si tirano", _place_of(one).distance_to(_place_of(two)))
	await _until(func() -> bool: return _sign(_index(one)) == 0, 120)
	await _photo("scontro")
	_check(_sign(_index(one)) == 0 and _sign(_index(two)) == 0, "si toccano, e scaricano")
	_check(_lost_of(one) > 0.0 and _near(_lost_of(one), _lost_of(two), 0.01), "ferisce tutti e due", [_lost_of(one), _lost_of(two)])
	_check(_lost_of(beside) > 0.0 and _lost_of(away) == 0.0, "e chi è lì accanto", [_lost_of(beside), _lost_of(away)])
	_check(_marked_by(_index(beside), "lightning"), "con il segno di Fulmine")
	_check(not _told(&"clashes").is_empty() and _done(&"PAIRS_CLASHED") == 1, "si vede, e conta una coppia", _told(&"clashes"))
	await _clear()
	one = _signed(mid + Vector2(-3.0, 0.0), 1)
	two = _signed(mid + Vector2(3.0, 0.0), -1)
	await _frames(20)
	_check(_sign(_index(one)) == 1 and _place_of(one).distance_to(_place_of(two)) > 5.5, "da più di cinque non si sentono", _place_of(one).distance_to(_place_of(two)))
	await _clear()
	one = _signed(mid + Vector2(-1.9, 0.0), 1)
	two = _signed(mid + Vector2(1.9, 0.0), -1)
	_horde._pin_left[_index(one)] = 30.0
	var from: Vector2 = _place_of(one)
	await _until(func() -> bool: return _sign(_index(one)) == 0, 120)
	_check(_place_of(one).distance_to(from) < 0.05 and _sign(_index(two)) == 0, "chi è inchiodato non si muove: è l'altro che arriva", _place_of(one).distance_to(from))
	await _clear()


func _test_uguali() -> void:
	await _stage(0)
	var mid: Vector2 = _at(SELF) + Vector2(10.0, 0.0)
	var one: int = _signed(mid + Vector2(-0.5, 0.0), 1)
	var two: int = _signed(mid + Vector2(0.5, 0.0), 1)
	await _frames(40)
	_check(_place_of(one).distance_to(_place_of(two)) > 1.8, "due più si respingono", _place_of(one).distance_to(_place_of(two)))
	_check(_sign(_index(one)) == 1 and _sign(_index(two)) == 1 and _lost_of(one) == 0.0, "e il segno resta", _sign(_index(one)))
	await _clear()


func _test_elite() -> void:
	await _stage(0)
	var mid: Vector2 = _at(SELF) + Vector2(10.0, 0.0)
	var big: int = _signed(mid, 1, true)
	var from: Vector2 = _place_of(big)
	var ones: Array[int] = []
	for n: int in 3:
		ones.append(_signed(mid + Vector2.from_angle(TAU * n / 3.0) * 4.0, -1))
	await _until(func() -> bool: return ones.all(func(uid: int) -> bool: return _sign(_index(uid)) == 0), 200)
	_check(ones.all(func(uid: int) -> bool: return _sign(_index(uid)) == 0) and _done(&"PAIRS_CLASHED") == 3, "volano tutti addosso a lui", _deeds)
	_check(_lost_of(big) > 0.0 and _sign(_index(big)) == 1, "si ferisce, e il segno non lo perde", [_lost_of(big), _sign(_index(big))])
	_check(_place_of(big).distance_to(from) < 0.6, "lui non si è mosso", _place_of(big).distance_to(from))
	await _clear()
	big = _signed(mid, 1, true)
	var second: int = _signed(mid + Vector2(3.5, 0.0), -1, true)
	await _frames(40)
	_check(_sign(_index(big)) == 1 and _sign(_index(second)) == -1 and _lost_of(big) == 0.0, "due élite non si tirano", _lost_of(big))
	await _clear()


# La mossa di chi ha avuto il cinque, su at.
func _clapped(monster: int, at: Vector2, radius: float) -> void:
	var move: TechniqueData = _file(HIT)
	_squad._lend_rider(monster, move, _at(monster))
	var blow: AttackInfo = AttackInfo.new(1.0, move.type, false)
	blow.source = monster
	blow.technique = move
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, radius, blow)


func _test_cinque() -> void:
	await _stage(0)
	await _ready_again(SELF)
	var at: Vector2 = _at(FERRET_HERE) + Vector2(8.0, 0.0)
	await _launch(SELF, FIRST, _at(FERRET_HERE), _at(FERRET_HERE))
	await _frames(2)
	_check(_squad._poles.fives.has(FERRET_HERE) and _squad.glimpses.fives.has(FERRET_HERE) and not _told(&"claps").is_empty(), "batte il cinque al compagno scelto", _squad.glimpses.fives)
	_check(_squad._poles.hand(SELF) == -1, "e intanto cambia mano", _squad._poles.hand(SELF))
	var ones: PackedInt32Array = PackedInt32Array()
	for n: int in 5:
		ones.append(_horde._uid[_place(at + Vector2.from_angle(TAU * n / 5.0) * 1.3, LIFE, true)])
	_clapped(FERRET_HERE, at, 2.2)
	var plus: int = Array(ones).filter(func(uid: int) -> bool: return _sign(_index(uid)) == 1).size()
	var minus: int = Array(ones).filter(func(uid: int) -> bool: return _sign(_index(uid)) == -1).size()
	_check(plus + minus == 5 and absi(plus - minus) == 1, "segna tutti quelli che prende, metà e metà", [plus, minus])
	_check(not _squad._poles.fives.has(FERRET_HERE), "una mossa sola")
	await _photo("cinque")
	await _until(func() -> bool: return _done(&"PAIRS_CLASHED") == 2, 120)
	await _frames(25)
	_check(_done(&"PAIRS_CLASHED") == 2, "poi si scontrano a due a due", _deeds)
	var rest: Array = Array(ones).filter(func(uid: int) -> bool: return _index(uid) >= 0 and _sign(_index(uid)) != 0)
	_check(rest.size() == 1 and _squad._poles.hand(SELF) == -_sign(_index(rest[0])), "chi avanza aspetta, e il geco ha pronta la mano che manca", [rest.size(), _squad._poles.hand(SELF)])
	await _clear()
	_clapped(FERRET_HERE, at, 2.2)
	var lone: int = _place(at)
	_clapped(FERRET_HERE, at, 2.2)
	_check(_sign(lone) == 0, "la mossa dopo non segna più")
	await _clear()
	# Lontani fra loro: si trovano lo stesso.
	_squad._poles.launched(SELF, _given(FERRET_HERE))
	var one: int = _horde._uid[_place(at + Vector2(-4.5, 0.0), LIFE, true)]
	var two: int = _horde._uid[_place(at + Vector2(4.5, 0.0), LIFE, true)]
	_clapped(FERRET_HERE, at, 6.0)
	await _until(func() -> bool: return _sign(_index(one)) == 0, 180)
	_check(_sign(_index(one)) == 0 and _sign(_index(two)) == 0 and _done(&"PAIRS_CLASHED") > 0, "anche se sono lontani fra loro", _place_of(one).distance_to(_place_of(two)))
	await _clear()
	_squad._poles.launched(SELF, _given(FERRET_HERE))
	_wound(FERRET_HERE, 5.0)
	await _frames(3)
	_check(not _squad._poles.fives.has(FERRET_HERE), "se va a terra lo perde")
	_health._revive(FERRET_HERE, false)
	await _stage(0)


func _given(mate: int) -> TechniqueData:
	var move: TechniqueData = _file(FIRST).duplicate()
	move.ally = mate
	return move


func _test_opposti() -> void:
	await _stage(2)
	await _ready_again(SELF)
	await _frames(2)
	_check(_squad._gauges.refusal(SELF, _file(LAST), 0.0) != "", "senza nessuno segnato non parte", _squad._gauges.refusal(SELF, _file(LAST), 0.0))
	var here: Vector2 = _tamer_at()
	var one: int = _signed(here + Vector2(-12.0, 4.0), 1)
	var two: int = _signed(here + Vector2(12.0, 4.0), -1)
	var three: int = _signed(here + Vector2(-11.0, 11.0), 1)
	var four: int = _signed(here + Vector2(-4.5, 11.0), -1)
	var left: int = _signed(here + Vector2(0.0, -6.0), 1)
	await _frames(1)
	await _launch(SELF, LAST, _at(SELF), _at(SELF))
	await _frames(2)
	var clap: float = _lost_of(one)
	_check(clap > 0.0 and _near(_lost_of(left), clap, 0.01), "un battito su tutti i segnati, dovunque siano", clap)
	await _photo("volano")
	_check(_squad.glimpses.poles.any(func(row: Array) -> bool: return row[6]), "e si vedono volare", _squad.glimpses.poles)
	var blow: AttackInfo = _horde._poles.poles[left].blow
	_check(blow != null and blow.damage > _horde._poles.geckos[SELF].damage * 1.3, "lo scontro è più forte", blow.damage if blow != null else 0.0)
	await _until(func() -> bool: return _done(&"PAIRS_CLASHED") == 2, 240)
	_check(_done(&"PAIRS_CLASHED") == 2 and _sign(_index(two)) == 0 and _sign(_index(four)) == 0, "a coppie col più vicino, anche da lontano", [_deeds, _sign(_index(three))])
	_check(_lost_of(two) > clap and _lost_of(one) == clap and _sign(_index(one)) == 0 and _place_of(one).distance_to(here) > 15.0, "chi resta senza è respinto lontano dal domatore", _place_of(one).distance_to(here))
	await _clear()
	await _ready_again(SELF)
	var big: int = _signed(here + Vector2(9.0, 0.0), 1, true)
	var ones: Array[int] = []
	for n: int in 4:
		ones.append(_signed(here + Vector2(-9.0 + 2.5 * n, 9.0), -1))
	var near: int = _signed(here + Vector2(-9.0, 11.5), 1)
	await _frames(1)
	await _launch(SELF, LAST, _at(SELF), _at(SELF))
	await _until(func() -> bool: return ones.all(func(uid: int) -> bool: return _index(uid) < 0 or _sign(_index(uid)) == 0), 300)
	_check(ones.all(func(uid: int) -> bool: return _place_of(uid).distance_to(_place_of(big)) < 3.5), "se un élite è segnato, tutti i meno vanno su di lui", ones.map(func(uid: int) -> float: return _place_of(uid).distance_to(_place_of(big))))
	_check(_sign(_index(big)) == 1 and _sign(_index(near)) == 0, "lui il segno lo tiene; l'altro più resta senza", _sign(_index(near)))
	await _clear()
	await _stage(0)


func _test_appiccicoso() -> void:
	for on: bool in [true, false]:
		_give(SELF, "appiccicoso" if on else "")
		await _stage(0)
		var mid: Vector2 = _at(SELF) + Vector2(10.0, 0.0)
		var one: int = _signed(mid + Vector2(-0.8, 0.0), 1)
		var two: int = _signed(mid + Vector2(0.8, 0.0), -1)
		await _until(func() -> bool: return _sign(_index(one)) == 0, 120)
		await _frames(3)
		_check(_has(_index(one), Horde.STATUS_STUN) == on and (_squad.glimpses.stuck_pairs.size() == 1) == on, "due che si scontrano restano attaccati e fermi" if on else "senza la passiva no", _squad.glimpses.stuck_pairs)
		var before: float = _lost_of(two)
		_horde._apply_damage(_index(one), 10.0, 0, false, 1.0, false)
		var given: float = _lost_of(one) - before
		await _frames(2)
		_check(_near(_lost_of(two) - before, given * (0.5 if on else 0.0), 0.05), "metà del danno di uno arriva all'altro" if on else "e il danno non passa", [_lost_of(two) - before, given])
		if on:
			await _photo("attaccati")
			await _frames(185)
			_check(_horde._poles.stuck.is_empty() and not _has(_index(one), Horde.STATUS_STUN), "per tre secondi", _horde._poles.stuck.size())
			await _clear()
			_signed(mid + Vector2(-1.5, 0.0), 1, true)
			_signed(mid + Vector2(1.0, 0.0), -1)
			await _until(func() -> bool: return not _horde._poles.stuck.is_empty(), 120)
			_check(not _horde._poles.stuck.is_empty() and _horde._poles.stuck[0].total < 2.0, "con un élite la metà del tempo", _horde._poles.stuck[0].total if not _horde._poles.stuck.is_empty() else 0.0)
		await _clear()
	_give(SELF, "")


func _test_coda() -> void:
	for on: bool in [true, false]:
		_give(SELF, "lascia_la_coda" if on else "")
		await _stage(0)
		var at: Vector2 = _at(SELF)
		_wound(SELF, 5.0)
		await _frames(3)
		_check(_squad._is_down(SELF) != on, "il colpo che lo butterebbe a terra prende la coda" if on else "senza la passiva va a terra")
		_check((_life(SELF) == 1.0) == on and (_squad.glimpses.tails.size() == 1) == on, "e lui non si fa niente" if on else "e niente coda", [_life(SELF), _squad.glimpses.tails])
		if on:
			_check(_combat._tails == 1 and _combat._count_things() >= 1, "la coda è una cosa sul campo", _combat._tails)
			var i: int = _place(at + Vector2(5.0, 0.0), LIFE, true)
			_horde._speed[i] = 2.0
			_squad._offsets[SELF] = Vector2(-6.0, 0.0)
			await _frames(60)
			await _photo("coda")
			_check(_horde._pos[i].distance_to(at) < 4.4, "e i nemici la inseguono", _horde._pos[i].distance_to(at))
			await _frames(190)
			_check(_squad.glimpses.tails.is_empty() and _combat._tails == 0, "dopo quattro secondi smette")
			_wound(SELF, 5.0)
			await _frames(3)
			_check(_squad._is_down(SELF), "la seconda volta no: ne ricresce una ogni 90 secondi", _squad._poles.tail_rest)
		_health._revive(SELF, false)
		await _clear()
	_give(SELF, "lascia_la_coda")
	await _stage(0)
	_wound(SELF, 0.3)
	_check(_squad._poles.tail_rest.is_empty() and _life(SELF) < 0.8, "un colpo che non lo manda a terra lo prende lui", _life(SELF))
	_give(SELF, "")
	await _stage(0)


func _test_stesso_segno() -> void:
	for on: bool in [true, false]:
		_give(SELF, "stesso_segno" if on else "")
		await _stage(0)
		_squad._poles.last[SELF] = 1
		await _frames(2)
		_check((_squad.glimpses.tamer_sign == 1) == on, "il domatore ha il segno dell'ultima mano" if on else "senza la passiva no", _squad.glimpses.tamer_sign)
		var same: int = _signed(_tamer_at() + Vector2(1.5, 0.0), 1)
		var other: int = _signed(_tamer_at() + Vector2(-5.0, -5.0), -1)
		await _frames(50)
		_check((_place_of(same).distance_to(_tamer_at()) > 2.8) == on, "chi ha lo stesso non gli sta vicino" if on else "e nessuno si scosta", _place_of(same).distance_to(_tamer_at()))
		if on:
			_horde._poles.mark(_index(other), SELF, -1)
			_horde._pos[_index(other)] = _tamer_at() + Vector2(0.0, 1.5)
			_horde._poles.poles.erase(same)
			await _frames(20)
			_check(_place_of(other).distance_to(_tamer_at()) < 2.0, "chi ha l'altro sì", _place_of(other).distance_to(_tamer_at()))
		await _clear()
	_give(SELF, "")
	await _stage(0)


func _test_mira() -> void:
	await _stage(2)
	await _ready_again(SELF)
	await _frames(2)
	var here: Vector2 = _tamer_at()
	for n: int in 3:
		_signed(here + Vector2(-16.0 + 12.0 * n, 9.0), 1, false, true)
	_signed(here + Vector2(-16.0, -9.0), -1, false, true)
	await _frames(2)
	_check(_promise(LAST, _at(SELF)).note.contains("1 scontro, 2 respinti"), "la mira dice quante coppie fa, e chi resta senza", _promise(LAST, _at(SELF)).note)
	_check(_promise(FIRST, _at(FERRET_HERE)).note.contains("lascia più e meno"), "e di chi è la mossa che segnerà", _promise(FIRST, _at(FERRET_HERE)).note)
	_squad._poles.launched(SELF, _given(FERRET_HERE))
	_check(_promise(HIT, here, FERRET_HERE).note.contains("metà più e metà meno"), "e sulla mossa del compagno", _promise(HIT, here, FERRET_HERE).note)
	await _open_focus()
	await _settle_aim(SELF, LAST, _at(SELF))
	_check(_aim._enemy_count == 4, "conta tutti i segnati", _aim._enemy_count)
	await _photo("mira")
	await _press(&"focus")
	await _frames(120)
	await _clear()
	await _stage(0)


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	await _stage(0)
	var mid: Vector2 = _at(SELF) + Vector2(10.0, 0.0)
	_signed(mid + Vector2(-0.7, 0.0), 1)
	_signed(mid + Vector2(0.7, 0.0), -1)
	await _frames(60)
	_check(evolution._progress[SELF] == 1, "ogni coppia conta per crescere", evolution._progress[SELF])
	await _clear()
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	evolution._progress.fill(0)
	_deeds.clear()
	for n: int in 6:
		_signed(mid + Vector2(-0.7, 7.0 * n - 15.0), 1)
		_signed(mid + Vector2(0.7, 7.0 * n - 15.0), -1)
	await _frames(150)
	_check(evolution._progress[SELF] == 1 and _done(&"BIG_CLASHES") == 1, "e poi le volte che se ne scontrano cinque insieme", [evolution._progress[SELF], _deeds])
	_check(_done(&"PAIRS_AT_ONCE") == 6, "e quante insieme, per Overclock", _deeds)
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_sella() -> void:
	await _stage(2)
	await _ride(SELF)
	var near: int = _place(_at(SELF) + Vector2(1.4, 0.0))
	await _frames(4)
	await _base()
	_check(_lost(near) > 0.0 and _sign(near) != 0, "in sella schiaffeggia lo stesso", [_lost(near), _sign(near)])
	await _ride(-1)
	_signed(_at(SELF) + Vector2(9.0, 0.0), 1)
	_swap(FERRET_HERE, SELF)
	await _frames(5)
	_check(_horde._poles.poles.size() > 0, "in riserva i segni che ha lasciato restano il loro tempo", _horde._poles.poles.size())
	await _all_in()
	_signed(_at(SELF) + Vector2(9.0, 0.0), 1)
	_squad._poles.reset(SELF)
	_horde._poles.advance(0.0)
	_check(_horde._poles.poles.is_empty(), "se lascia la squadra se ne vanno", _horde._poles.poles.size())
	await _stage(0)
	await _clear()


# Quello che è appena successo: chi lo disegna lo toglie dall'elenco, ma ricorda cosa ha mostrato.
func _told(what: StringName) -> Array:
	var shown: Array = _squad._glimpse_view.seen_of(what) if _squad._glimpse_view != null else []
	return shown + (_squad.glimpses.get(what) as Array)
