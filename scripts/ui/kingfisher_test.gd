class_name KingfisherTest
extends GroupSixLineTest
## Il martin pescatore nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il sesto gruppo, e firme.md): la Fiocinata, il banco, Deep Dive, Hall of Mirrors, le tre passive e come evolve.
## Scena: scenes/tests/test_kingfisher.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, fiocinata, banco, tuffo, specchi, acqua, ramo, specchietto, mira, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "fiocinata", "banco", "tuffo", "specchi", "acqua", "ramo", "specchietto", "mira", "cresce"]
const MY_COUNT: int = 44
const FIRST: String = "signatures/deep_dive"
const LAST: String = "signatures/hall_of_mirrors"


func _file_name() -> String:
	return "martin"


func _own_moves() -> PackedStringArray:
	return [FIRST, LAST]


func _mate_moves() -> PackedStringArray:
	return [HIT]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


## Un banco di many nemici attorno ad at.
func _shoal_of(at: Vector2, many: int, spread: float = 1.2, free: bool = false) -> Array[int]:
	var out: Array[int] = []
	for k: int in many:
		out.append(_place(at + Vector2.from_angle(TAU * k / many) * spread * (0.4 + 0.6 * (k % 3) / 2.0), LIFE, free))
	return out


func _test_fiocinata() -> void:
	await _calm()
	var from: Vector2 = _at(SELF)
	var row: Array[int] = [_place(from + Vector2(3.0, 0.0)), _place(from + Vector2(6.0, 0.0)), _place(from + Vector2(9.0, 0.0))]
	await _base()
	_check(row.all(func(i: int) -> bool: return _horde._hp[i] < LIFE and _marked_by(i, "air")), "trapassa tutta la fila e lascia il segno d'Aria", row.map(func(i: int) -> float: return _horde._hp[i]))
	await _photo("fiocinata")
	await _clear()
	await _calm()
	from = _at(SELF)
	var near: int = _place(from + Vector2(0.0, 2.5))
	var bank: Array[int] = _shoal_of(from + Vector2(6.0, 0.0), 8)
	await _frames(25)
	await _base()
	_check(_horde._hp[near] == LIFE and bank.any(func(i: int) -> bool: return _horde._hp[i] < LIFE), "col banco a tiro mira lì, non al più vicino", [_horde._hp[near], bank.map(func(i: int) -> float: return _horde._hp[i])])
	await _clear()


func _test_banco() -> void:
	await _calm()
	_squad.set_stage(SELF, 0)
	var middle: Vector2 = _tamer_at() + Vector2(6.0, 0.0)
	_shoal_of(middle, 4)
	await _frames(25)
	_check(_held() == 0.0 and not _squad._shoal.at_of(SELF).is_finite(), "quattro nemici non sono un banco", _held())
	_place(middle)
	_place(middle + Vector2(0.3, 0.3))
	await _frames(25)
	_check(_held() == 6.0 and _squad._shoal.at_of(SELF).distance_to(middle) < 0.6, "sei sì, e il centro è in mezzo a loro", [_held(), _squad._shoal.at_of(SELF) - middle])
	_check(_squad._wile_view != null and _squad._wile_view._banks.has(SELF) and _squad._wile_view._banks[SELF].at.is_finite(), "e lo segna un cerchio d'acqua")
	_check(_game.get_node("Hud").shown_gauge(SELF).begins_with("Banco 6") and _wheel.tab_line(SELF).contains("banco 6"), "si legge nella scheda e nella lista del Focus", [_game.get_node("Hud").shown_gauge(SELF), _wheel.tab_line(SELF)])
	await _photo("banco")
	var other: Vector2 = _tamer_at() + Vector2(-6.0, 0.0)
	_shoal_of(other, 7)
	await _frames(25)
	_check(_squad._shoal.at_of(SELF).distance_to(middle) < 0.6, "un mucchio poco più grosso non lo sposta", _squad._shoal.at_of(SELF))
	_shoal_of(other + Vector2(0.2, 0.0), 3)
	await _frames(25)
	_check(_squad._shoal.at_of(SELF).distance_to(other) < 0.8 and _held() == 10.0, "uno più grosso di un terzo sì", [_squad._shoal.at_of(SELF), _held()])
	_elite(other)
	await _frames(25)
	_check(_held() == 15.0, "un élite conta per cinque", _held())
	await _clear()
	await _calm()
	var bank: Array[int] = _shoal_of(middle, 10)
	var alone: int = _place(_tamer_at() + Vector2(-6.0, 0.0))
	await _frames(25)
	_hit_with(bank[0], SELF, 10.0)
	_hit_with(alone, SELF, 10.0)
	_hit_with(bank[1], FERRET_HERE, 10.0)
	var dealt: Array[float] = [LIFE - _horde._hp[bank[0]], LIFE - _horde._hp[alone], LIFE - _horde._hp[bank[1]]]
	_check(absf(dealt[0] / dealt[1] - 1.3) < 0.02 and absf(dealt[2] / dealt[1] - 1.0) < 0.02, "nel banco di dieci i suoi colpi fanno il 30% in più, quelli dei compagni no", dealt)
	await _clear()
	_squad.set_stage(SELF, 2)
	await _calm()
	_shoal_of(middle, 24, 2.4)
	await _frames(25)
	_check(_squad._shoal.radius_of(SELF) == 3.0 and _held() == 24.0, "da grande il banco è più largo, e conta anche oltre il massimo", [_squad._shoal.radius_of(SELF), _held()])
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_tuffo() -> void:
	_squad.set_stage(SELF, 0)
	await _calm()
	await _ready_again(SELF)
	await _frames(25)
	_check(_squad._gauges.refusal(SELF, _live(SELF, FIRST), 0.0) == "Nessun banco", "senza banco non parte", _squad._gauges.refusal(SELF, _live(SELF, FIRST), 0.0))
	var dealt: Array[float] = []
	for many: int in [5, 15] as Array[int]:
		await _calm()
		await _ready_again(SELF)
		var middle: Vector2 = _tamer_at() + Vector2(8.0, 0.0)
		var bank: Array[int] = _shoal_of(middle, many)
		await _frames(25)
		await _launch(SELF, FIRST, _at(SELF), _at(SELF))
		await _frames(6)
		await _photo("tuffo_%d" % many)
		await _frames(40)
		_check(bank.all(func(i: int) -> bool: return _horde._hp[i] < LIFE), "si tuffa sul banco e li prende tutti", bank.map(func(i: int) -> float: return LIFE - _horde._hp[i]))
		dealt.append(LIFE - _horde._hp[bank[0]])
		if many == 15:
			_check(_done(&"SHOALS_HIT") == 1, "quindici insieme contano per crescere", _deeds)
		else:
			_check(_done(&"SHOALS_HIT") == 0 and _done(&"SHOAL_CAUGHT") == 5, "cinque no, ma si contano", _deeds)
		await _frames(150)
		_check(absf(_at(SELF).distance_to(_tamer_at()) - 9.0) < 0.6, "poi torna al suo posto, sul giro del Perimetro", _at(SELF) - _tamer_at())
		await _clear()
	_check(absf(dealt[1] / dealt[0] - 1.75 / 1.25) < 0.03, "più nemici, più male: 5% a testa", dealt)


func _test_specchi() -> void:
	await _calm()
	await _ready_again(SELF)
	await _ready_again(FERRET_HERE)
	var middle: Vector2 = _tamer_at() + Vector2(5.0, 0.0)
	var bank: Array[int] = _shoal_of(middle, 8, 1.6, true)
	await _frames(25)
	var spread: float = _spread_of(bank)
	await _launch(SELF, LAST, _at(SELF), _at(SELF))
	await _frames(4)
	_check(_horde._wiles.mirrors.size() == 1 and _horde._hp[bank[0]] == LIFE and _has(bank[0], 0) == false, "gli specchi si piantano sul banco, senza ferire", _horde._wiles.mirrors.size())
	_check(_signs() >= 6, "e si vedono tutto attorno", _signs())
	_check(bank.all(func(i: int) -> bool: return _horde._armor_left[i] > 0.0), "e lasciano l'armatura rotta")
	await _photo("specchi")
	var blow: Array[float] = []
	for launch: int in [900001, 900001, 0] as Array[int]:
		var before: float = _horde._hp[bank[2]]
		_hit_with(bank[2], FERRET_HERE, 10.0, "", launch)
		blow.append(before - _horde._hp[bank[2]])
	_check(absf(blow[0] / blow[2] - 1.4) < 0.02 and absf(blow[1] / blow[2] - 1.0) < 0.02, "la mossa di un compagno rimbalza una volta al 40%, un attacco base no", blow)
	var mine: float = _horde._hp[bank[3]]
	_hit_with(bank[3], SELF, 10.0, "", 900002)
	var own: float = mine - _horde._hp[bank[3]]
	_check(own < blow[2] * 1.35, "le sue no", [own, blow[2]])
	await _frames(60)
	_check(_spread_of(bank) < spread - 0.3, "i nemici si stringono verso il centro", [spread, _spread_of(bank)])
	await _frames(60 * 5 + 10)
	_check(_horde._wiles.mirrors.is_empty(), "dopo sei secondi spariscono", _horde._wiles.mirrors.size())
	await _clear()


func _spread_of(bank: Array[int]) -> float:
	var middle: Vector2 = Vector2.ZERO
	for i: int in bank:
		middle += _horde._pos[i] / bank.size()
	var all: float = 0.0
	for i: int in bank:
		all += _horde._pos[i].distance_to(middle) / bank.size()
	return all


func _test_acqua() -> void:
	for on: bool in [true, false]:
		_give(SELF, "acqua_vera" if on else "")
		await _calm()
		await _ready_again(SELF)
		var bank: Array[int] = _shoal_of(_tamer_at() + Vector2(6.0, 0.0), 8)
		for k: int in 5:
			_leave_mark(bank[k], "water")
		await _frames(25)
		await _launch(SELF, FIRST, _at(SELF), _at(SELF))
		var left: float = _squad._cooldown_left[_slot(SELF, FIRST)]
		_check((left <= 0.0) == on, "col banco bagnato Deep Dive torna subito pronto" if on else "senza la passiva no", left)
		if on:
			_check(not _squad._shoal.keeps_ready(SELF, _live(SELF, FIRST)), "una volta per raffica")
		await _frames(120)
		await _clear()
	_give(SELF, "")


func _test_ramo() -> void:
	for on: bool in [true, false]:
		_give(SELF, "contro_il_ramo" if on else "")
		await _calm()
		var spot: Vector2 = _tamer_at() + Vector2(4.0, 0.0)
		var near: int = _place(spot)
		var far: int = _place(spot + Vector2(0.0, 5.0))
		_horde._shoal.things = PackedVector2Array([spot + Vector2(1.2, 0.0)])
		_hit_with(near, SELF, 5.0)
		_hit_with(far, SELF, 5.0)
		_check((_horde._state[near] == Horde.STATE_DOWNED) == on and _horde._state[far] != Horde.STATE_DOWNED, "accanto a una cosa della squadra va a terra, lontano no" if on else "senza la passiva no", [_horde._state[near], _horde._state[far]])
		_horde._shoal.things = PackedVector2Array()
		await _clear()
	_give(SELF, "contro_il_ramo")
	await _calm()
	_combat._traps.append([Vector2(3.0, 3.0)])
	_combat._inborn._tell_spots()
	_check(_horde._shoal.things.has(Vector2(3.0, 3.0)), "le trappole della squadra contano", _horde._shoal.things)
	_combat._traps.clear()
	_combat._inborn._tell_spots()
	_give(SELF, "")


func _test_specchietto() -> void:
	_give(SELF, "specchietto")
	await _calm()
	await _ready_again(SELF)
	var middle: Vector2 = _tamer_at() + Vector2(6.0, 0.0)
	_shoal_of(middle, 6)
	var near: int = _place(middle + Vector2(3.2, 0.0))
	await _frames(25)
	await _launch(SELF, FIRST, _at(SELF), _at(SELF))
	await _frames(4)
	_check(_has_bait(HordeWiles.Bait.FEATHER) and _way(near) == HordeWiles.Way.BAITED, "ogni sua mossa lascia la piuma, e i vicini ci vanno", [_horde._wiles.lures.size(), _way(near)])
	await _photo("piuma")
	await _frames(60 * 5 + 5)
	_check(not _has_bait(HordeWiles.Bait.FEATHER) and _way(near) == 0, "per cinque secondi", _horde._wiles.lures.size())
	_give(SELF, "")
	await _clear()


func _test_mira() -> void:
	await _calm()
	await _ready_again(SELF)
	_shoal_of(_tamer_at() + Vector2(6.0, 0.0), 9)
	await _frames(25)
	await _open_focus()
	await _aim_at(SELF, FIRST, _at(SELF))
	await _frames(10)
	_check(_aim._enemy_count == 9 and _aim.why_not() == "" and _says("banco di 9: +45%"), "la mira segna il banco e dice quanto vale", [_aim._enemy_count, _aim.why_not(), _aim.card_lines()])
	await _photo("mira_tuffo")
	await _press(&"focus")
	await _frames(240)
	await _clear()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	_squad.set_stage(SELF, 0)
	await _calm()
	await _ready_again(SELF)
	var before: int = evolution._progress[SELF]
	_shoal_of(_tamer_at() + Vector2(6.0, 0.0), 6)
	await _frames(25)
	await _launch(SELF, FIRST, _at(SELF), _at(SELF))
	await _frames(60)
	_check(evolution._progress[SELF] == before + 6, "chi prende con Deep Dive conta per crescere", evolution._progress[SELF] - before)
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	await _clear()
