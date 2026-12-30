class_name AntTest
extends GroupFiveLineTest
## La formica corazzata nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il quinto gruppo, e
## firme.md): la Tenaglia, la preda e l'odore, Follow the Leader, Crunch Time, le tre passive e come
## evolve. Scena: scenes/tests/test_ant.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, tenaglia, preda, odore, segui, stretta, breccia, indietro, noi, mira, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "tenaglia", "preda", "odore", "segui", "stretta", "breccia", "indietro", "noi", "mira", "cresce"]
const MY_COUNT: int = 43
const LEAD: String = "signatures/follow_the_leader"
const CRUNCH: String = "signatures/crunch_time"


func _file_name() -> String:
	return "formica"


func _own_moves() -> PackedStringArray:
	return [LEAD, CRUNCH]


func _mate_moves() -> PackedStringArray:
	return [HIT]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


## Il compagno mate colpisce il nemico i, come con un attacco base.
func _bite(i: int, mate: int = FERRET_HERE, damage: float = 1.0) -> void:
	var blow: AttackInfo = AttackInfo.new(damage, null, false)
	blow.source = mate
	blow.leaves_mark = false
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 0.05, blow)


func _test_tenaglia() -> void:
	await _calm()
	var i: int = _place(_at(SELF) + Vector2(0.9, 0.0))
	await _base()
	_check(_horde._hp[i] < LIFE and _marked_by(i, "nature"), "morde e lascia il segno di Natura", _horde._hp[i])
	await _photo("tenaglia")
	await _clear()


func _test_preda() -> void:
	await _calm()
	var from: Vector2 = _at(SELF)
	var small: int = _place(from + Vector2(2.0, 0.0), LIFE * 0.5)
	var big: int = _place(from + Vector2(4.0, 1.0))
	await _frames(3)
	_check(_squad._scent.prey_of(SELF).distance_to(_horde._pos[big]) < 0.1, "la preda è chi ha più vita", _squad._scent.prey_of(SELF))
	_check(_squad._signs != null and _squad._signs.shown() >= 1, "e ha il suo segno sopra", _squad._signs.shown() if _squad._signs != null else -1)
	await _photo("preda")
	await _frames(60)
	_check(_at(SELF).distance_to(_horde._pos[big]) < 2.2, "le va addosso", _at(SELF).distance_to(_horde._pos[big]))
	var elite: int = _elite(_at(SELF) + Vector2(5.0, 0.0))
	await _frames(3)
	_check(_squad._scent.prey_of(SELF).distance_to(_horde._pos[elite]) < 0.1, "se arriva un élite, è lui", _squad._scent.prey_of(SELF))
	_check(_squad._base_target(_squad.monsters[FERRET_HERE], _horde._pos[elite] + Vector2(-1.6, 0.0), 2.5).distance_to(_horde._pos[elite]) < 0.1, "e i compagni a portata attaccano lei per prima")
	await _clear()


func _test_odore() -> void:
	await _calm()
	var prey: int = _place(_at(SELF) + Vector2(3.0, 0.0))
	await _frames(3)
	for k: int in 3:
		_bite(prey)
	_check(_held() == 3.0, "ogni colpo di un compagno è un punto di odore", _held())
	_bite(prey, SELF)
	_check(_held() == 3.0, "i suoi no", _held())
	_check(_game.get_node("Hud").shown_gauge(SELF).begins_with("Odore 3") and _wheel.tab_line(SELF).contains("odore"), "si legge nella scheda e nella lista del Focus", [_game.get_node("Hud").shown_gauge(SELF), _wheel.tab_line(SELF)])
	for k: int in 12:
		_bite(prey, JELLY_HERE)
	_check(_held() == _squad._gauges.usual(SELF), "fino al massimo", _held())
	var next: int = _place(_at(SELF) + Vector2(-3.0, 0.0), LIFE * 0.9)
	_kill(prey)
	await _frames(4)
	_check(_held() == 0.0 and _done(&"PREY_FELLED") == 1, "caduta la preda ricomincia da zero", [_held(), _deeds])
	_check(_squad._scent.prey_of(SELF).is_finite() and next >= 0, "e ne sceglie un'altra", _squad._scent.prey_of(SELF))
	await _clear()


func _test_segui() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	var spot: Vector2 = from + Vector2(8.0, 0.0)
	var usual: int = _place(from + Vector2(-3.0, 0.0), LIFE * 2.0)
	var pointed: int = _place(spot)
	await _frames(3)
	await _launch(SELF, LEAD, spot, spot)
	await _frames(3)
	_check(_squad._scent.prey_of(SELF).distance_to(_horde._pos[pointed]) < 0.1 and usual >= 0, "la preda è quella indicata", _squad._scent.prey_of(SELF))
	_check(absf(_squad._scent.hurry() - 1.5) < 0.01, "per sei secondi attaccano tutti più in fretta", _squad._scent.hurry())
	await _frames(90)
	await _photo("segui")
	_check(range(3).all(func(m: int) -> bool: return _at(m).distance_to(_horde._pos[pointed]) < 5.0), "e le corrono tutti addosso", range(3).map(func(m: int) -> float: return _at(m).distance_to(_horde._pos[pointed])))
	_hold(0.0)
	_bite(pointed)
	_check(_held() == 2.0, "ogni colpo vale il doppio", _held())
	_check(_done(&"RALLIES") == 1, "e conta per l'obiettivo", _deeds)
	await _frames(60 * 6)
	_check(_squad._scent.hurry() == 1.0 and _at(FERRET_HERE).distance_to(_horde._pos[pointed]) > 3.0, "poi ognuno torna al suo posto", _at(FERRET_HERE).distance_to(_horde._pos[pointed]))
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_stretta() -> void:
	await _calm()
	await _ready_again(SELF)
	_check(_squad._gauges.refusal(SELF, _live(SELF, CRUNCH), 0.0) != "", "senza preda non parte", _squad._gauges.refusal(SELF, _live(SELF, CRUNCH), 0.0))
	var dealt: Array[float] = []
	for held: int in [0, 6] as Array[int]:
		await _calm()
		await _ready_again(SELF)
		var prey: int = _place(_at(SELF) + Vector2(5.0, 0.0))
		await _frames(3)
		_hold(held)
		var from: Vector2 = _at(SELF)
		await _launch(SELF, CRUNCH, from, from)
		await _frames(3)
		dealt.append(LIFE - _horde._hp[prey])
		await _photo("stretta_%d" % held)
		await _frames(20)
		_check(_at(SELF).distance_to(_horde._pos[prey]) < 1.8 and _held() == 0.0, "le salta addosso e spende l'odore", [_at(SELF).distance_to(_horde._pos[prey]), _held()])
		await _clear()
	_check(dealt[0] > 0.0 and absf(dealt[1] / dealt[0] - 1.9) < 0.03, "sei punti: il 90% in più", dealt)
	await _calm()
	await _ready_again(SELF)
	var last: int = _place(_at(SELF) + Vector2(4.0, 0.0), 8.0)
	_place(_at(SELF) + Vector2(4.0, 3.0), 7.0)
	await _frames(3)
	await _launch(SELF, CRUNCH, _at(SELF), _at(SELF))
	await _frames(8)
	_check(_held() == 3.0 and last >= 0, "se la finisce, la prossima parte da tre", _held())
	await _clear()


func _test_breccia() -> void:
	for on: bool in [true, false]:
		_give(SELF, "breccia" if on else "")
		await _calm()
		await _ready_again(FERRET_HERE)
		var spot: Vector2 = _at(FERRET_HERE) + Vector2(2.0, 0.0)
		var i: int = _place(spot)
		var blow: AttackInfo = AttackInfo.new(5.0, _weak_type(i), false)
		blow.source = SELF
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, spot, spot, 0.05, blow)
		_check((_horde._scent.breach[i] == SELF + 1) == on, "lei lo colpisce nel punto debole: si apre una breccia" if on else "senza la passiva no", _horde._scent.breach[i])
		_horde._hp[i] = LIFE
		await _launch(FERRET_HERE, HIT, spot, spot)
		await _frames(4)
		_check(_horde._scent.breach[i] == 0, "la mossa di un compagno la usa", _horde._scent.breach[i])
		_breach_damage.append(LIFE - _horde._hp[i])
		await _clear()
	_check(_breach_damage[1] > 0.0 and _breach_damage[0] > _breach_damage[1] * 1.3, "e vale come su una debolezza", _breach_damage)
	_give(SELF, "")


var _breach_damage: Array[float] = []


## Un elemento a cui il nemico i è debole.
func _weak_type(i: int) -> TypeData:
	for name: String in ["fire", "water", "earth", "nature", "air", "lightning", "metal", "corruption"]:
		var type: TypeData = load("res://data/types/%s.tres" % name)
		if _horde._kind_weak_bits[_horde._type[i]] & _horde._type_bit[type] != 0:
			return type
	return null


func _test_indietro() -> void:
	_give(SELF, "nessuno_resta_indietro")
	await _calm()
	var far: Vector2 = _tamer_at() + Vector2(7.0, 0.0)
	_stand(JELLY_HERE, far)
	_squad.on_monster_knocked_out(JELLY_HERE)
	await _frames(20)
	_check(_squad._scent.carried_by(SELF) == JELLY_HERE, "va a prendere chi è a terra", _squad._scent.carried_by(SELF))
	await _frames(60)
	await _photo("indietro")
	await _until(func() -> bool: return _squad._down_at[JELLY_HERE].distance_to(_tamer_at()) < 1.3, 400)
	_check(_squad._down_at[JELLY_HERE].distance_to(_tamer_at()) < 1.3, "e lo porta dal domatore", _squad._down_at[JELLY_HERE].distance_to(_tamer_at()))
	await _frames(5)
	_check(_squad._scent.carried_by(SELF) == -1 and _squad._scent._rest[SELF] > 20.0, "poi non lo rifà subito", _squad._scent._rest.get(SELF, 0.0))
	_squad.on_monster_revived(JELLY_HERE, true)
	_give(SELF, "")
	await _frames(30)
	await _clear()


func _test_noi() -> void:
	for on: bool in [true, false]:
		_give(SELF, "uno_di_noi" if on else "")
		await _calm()
		_stand(SELF, _tamer_at() + Vector2(0.0, 3.0))
		var prey: int = _place(_at(SELF) + Vector2(3.0, 0.0))
		for k: int in 4:
			_place(_horde._pos[prey] + Vector2.from_angle(TAU * k / 4.0) * 1.2, LIFE * 0.5)
		await _frames(3)
		_hold(5.0)
		await _frames(90)
		_check((_horde._hp[prey] < LIFE) == on, "chi le sta vicino la morde" if on else "senza la passiva no", _horde._hp[prey])
		if on:
			await _photo("uno_di_noi")
		await _clear()
	_give(SELF, "")


func _test_mira() -> void:
	await _calm()
	await _ready_again(SELF)
	var prey: int = _place(_at(SELF) + Vector2(5.0, 0.0))
	await _frames(3)
	await _open_focus()
	await _aim_at(SELF, CRUNCH, _at(SELF))
	await _frames(10)
	_check(_aim._enemy_count == 1 and _aim.why_not() == "", "la mira segna la preda", [_aim._enemy_count, _aim.why_not()])
	await _photo("mira_stretta")
	await _press(&"focus")
	await _frames(240)
	await _clear()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	await _calm()
	var before: int = evolution._progress[SELF]
	var prey: int = _place(_at(SELF) + Vector2(2.0, 0.0))
	await _frames(3)
	_kill(prey)
	await _frames(4)
	_check(evolution._progress[SELF] == before + 1, "ogni preda caduta conta per crescere", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	await _clear()
