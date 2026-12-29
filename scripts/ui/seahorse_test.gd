class_name SeahorseTest
extends NewLineTest
## Il cavalluccio nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il quarto gruppo, e
## firme.md): i Due schizzi, il secondo occhio, Snout Shot, Drifting Garden, le tre passive e la mira.
## Scena: scenes/tests/test_seahorse.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, schizzi, occhio, getti, giardino, guardia, rincaro, ubbidienti, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "schizzi", "occhio", "getti", "giardino", "guardia", "rincaro", "ubbidienti", "cresce"]
const MY_COUNT: int = 35
const SHOT: String = "signatures/snout_shot"
const GARDEN: String = "signatures/drifting_garden"

var _deeds: Dictionary[StringName, int] = {}


func _file_name() -> String:
	return "cavalluccio"


func _own_moves() -> PackedStringArray:
	return [SHOT, GARDEN]


func _mate_moves() -> PackedStringArray:
	return [HIT]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


func _calm() -> void:
	if not _squad.deed_done.is_connected(_note):
		_squad.deed_done.connect(_note)
		_horde.deed_done.connect(_note)
	_hold(0.0)
	_squad._held[SELF] = 0
	_squad._surface_left[SELF] = 0.0
	_squad._eyes._loading.clear()
	await _frames(30)
	_deeds.clear()


func _note(deed: StringName, count: int, _monster: int) -> void:
	_deeds[deed] = _deeds.get(deed, 0) + count


func _done(deed: StringName) -> int:
	return _deeds.get(deed, 0)


func _power() -> float:
	return _squad._stat_multiplier(SELF, MonsterData.Stat.POWER)


func _center() -> Vector2:
	return _squad._tamer_pos


func _has_gauge() -> bool:
	return false


func _hold(_amount: float) -> void:
	pass  # non ha niente da riempire


# --- Due schizzi ---

func _test_dati() -> void:
	_check(_line.gauge == null, "non ha una riserva: la sua particolarità sono i due occhi")
	await super()


func _test_schizzi() -> void:
	await _calm()
	var at: Vector2 = _at(SELF)
	var one: int = _place(at + Vector2(3.0, 0.0))
	var blows: Array = []
	var hear: Callable = func(_positions: PackedVector2Array, amounts: PackedFloat32Array, _colors: PackedColorArray, _weak: PackedByteArray) -> void: blows.append_array(Array(amounts))
	_horde.enemies_hit.connect(hear)
	await _base()
	_horde.enemies_hit.disconnect(hear)
	var twice: float = LIFE - _horde._hp[one]
	_check(blows.size() == 2 and _marked_by(one, "water") and _horde._status[one] & Horde.STATUS_SLOW == 0, "uno solo li prende tutti e due, col segno di Acqua e senza stato", [blows, _horde._status[one]])
	var other: int = _place(at + Vector2(0.0, 5.0))
	var far: int = _place(at + Vector2(-14.0, 0.0))
	_deeds.clear()
	await _base()
	await _photo("schizzi")
	_check(_horde._hp[other] < LIFE and _horde._hp[one] < LIFE - twice * 1.2 and _horde._hp[far] == LIFE, "in due ne prendono uno a testa", [_horde._hp[one], _horde._hp[other], _horde._hp[far]])
	_check(_done(&"TWIN_HITS") == 1, "e conta per evolvere", _done(&"TWIN_HITS"))
	await _clear()
	await _calm()


func _test_occhio() -> void:
	await _calm()
	var near: int = _place(_center() + Vector2(1.5, 0.0))
	await _frames(3)
	_check(_squad._eyes.looks_at(SELF).distance_to(_horde._pos[near]) < 0.1, "guarda chi è più vicino al domatore", _squad._eyes.looks_at(SELF))
	_check(_squad._signs != null and _squad._signs.shown() == 1, "e c'è un cerchietto sopra", _squad._signs.shown() if _squad._signs != null else -1)
	await _photo("occhio_vicino")
	var big: int = _elite(_at(SELF) + Vector2(6.0, 0.0))
	await _frames(12)
	_check(_squad._eyes.looks_at(SELF).distance_to(_horde._pos[big]) < 0.1, "ma se c'è un élite guarda lui", _squad._eyes.looks_at(SELF))
	await _photo("occhio_elite")
	await _clear()
	await _calm()


# --- Snout Shot e Drifting Garden ---

func _test_getti() -> void:
	await _calm()
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	var aimed: Array[int] = [_place(from + Vector2(3.0, 0.0)), _place(from + Vector2(7.0, 0.0))]
	var watched: int = _elite(from + Vector2(0.0, 6.0))
	var free: int = _place(from + Vector2(-5.0, 0.0))
	await _frames(12)
	await _launch(SELF, SHOT, from, from + Vector2(_live(SELF, SHOT).attack_range, 0.0))
	await _frames(4)
	await _photo("getti")
	_check(aimed.all(func(i: int) -> bool: return _horde._hp[i] < LIFE and _horde._status[i] & Horde.STATUS_SLOW != 0), "il primo getto ferisce e rallenta tutta la fila")
	_check(_horde._hp[watched] < LIFE and _horde._hp[free] == LIFE, "il secondo parte verso chi guarda l'altro occhio", [_horde._hp[watched], _horde._hp[free]])
	await _clear()
	await _calm()


func _test_giardino() -> void:
	_squad.set_stage(SELF, 1)
	await _calm()
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	var here: Vector2 = from + Vector2(5.0, 0.0)
	var mine: int = _place(here)
	var watched: int = _elite(from + Vector2(0.0, 6.0))
	var free: int = _place(from + Vector2(-6.0, 0.0))
	await _frames(12)
	await _launch(SELF, GARDEN, here, here)
	await _frames(30)
	await _photo("giardino")
	_check(_horde._status[mine] & Horde.STATUS_WEAKENED != 0 and _horde._status[watched] & Horde.STATUS_WEAKENED != 0 and _horde._status[free] & Horde.STATUS_WEAKENED == 0, "due ciuffi: dove punti e sotto chi guarda l'altro occhio", [_horde._status[mine], _horde._status[watched], _horde._status[free]])
	_check(_horde._hp[mine] == LIFE, "senza danno", _horde._hp[mine])
	_check(_done(&"BOTH_TUFTS") == 1 and _done(&"GARDEN_WEAKENED") == 2, "e tutte e due le cose contano", _deeds)
	_horde._pos[mine] = from + Vector2(-8.0, 0.0)
	await _frames(60)
	_check(_horde._status[mine] & Horde.STATUS_WEAKENED == 0, "chi esce torna com'era", _horde._status[mine])
	await _frames(60 * 6)
	_check(_combat._burns.is_empty(), "spariscono dopo sei secondi", _combat._burns.size())
	await _clear()
	_squad.set_stage(SELF, 0)
	await _calm()


# --- Le passive ---

func _test_guardia() -> void:
	var attacks: EliteAttacks = _game.get_node("EliteAttacks")
	for on: bool in [true, false]:
		_give(SELF, "occhio_di_guardia" if on else "")
		await _calm()
		var big: int = _elite(_at(SELF) + Vector2(4.0, 0.0))
		await _frames(3)
		var id: int = _horde._elite_id[big]
		var state: Dictionary = attacks._elites[id]
		attacks._start_attack(id, state, state["kind"], _center(), Vector2.ZERO, -1)
		var before: float = state["left"]
		await _base()
		var gained: float = (state["left"] as float) - before
		_check((gained > 0.6) == on, "lo schizzo in faccia ritarda il colpo di un secondo" if on else "senza la passiva no", gained)
		await _base()
		_check(state["left"] < before + 1.0 - (0.0 if on else 1.0) + 0.01, "una volta per attacco", state["left"])
		attacks._cancel(id, state)
		await _clear()
	_give(SELF, "")
	await _calm()


func _test_rincaro() -> void:
	for on: bool in [true, false]:
		_give(SELF, "rincaro" if on else "")
		await _calm()
		var clean: int = _place(_at(SELF) + Vector2(3.0, 0.0))
		await _base()
		_check(_horde._status[clean] & Horde.STATUS_SLOW == 0, "chi non ha niente non rallenta", _horde._status[clean])
		_ignite(clean)
		await _base()
		_check((_horde._status[clean] & Horde.STATUS_SLOW != 0) == on, "chi ha già uno stato sì" if on else "senza la passiva no", _horde._status[clean])
		await _clear()
	_give(SELF, "")
	await _calm()


func _test_ubbidienti() -> void:
	for on: bool in [true, false]:
		_give(SELF, "occhi_ubbidienti" if on else "")
		await _calm()
		await _ready_again(SELF)
		var from: Vector2 = _at(SELF)
		_place(_center() + Vector2(1.5, 0.0))
		await _open_focus()
		await _aim_at(SELF, SHOT, from + Vector2(5.0, 0.0))
		await _confirm()
		_check(_aim.is_on_second() == on, "un secondo clic per l'altro occhio" if on else "senza la passiva un clic basta", _aim.is_on_second())
		if on:
			await _point_at(from + Vector2(0.0, 5.0))
			await _frames(10)
			await _photo("mira_occhi")
			var eye: Vector2 = _live(SELF, SHOT).eye_at
			await _confirm()
			_check(_squad._queue_slots.size() == 1 and _live(SELF, SHOT).eye_at.distance_to(eye) < 0.1 and eye.distance_to(_squad._eyes.looks_at(SELF)) > 1.0, "e guarda dove gli si dice", [eye, _squad._eyes.looks_at(SELF)])
		else:
			_check(_squad._queue_slots.size() == 1, "e va in coda", _squad._queue_slots)
		_time._set_focus_active(false)
		await _frames(240)
		await _clear()
	_give(SELF, "")
	await _calm()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	await _calm()
	var before: int = evolution._progress[SELF]
	_place(_at(SELF) + Vector2(3.0, 0.0))
	_place(_at(SELF) + Vector2(0.0, 5.0))
	await _base()
	await _frames(3)
	_check(evolution._progress[SELF] == before + 1, "due schizzi su due nemici contano per lo stadio 2", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	await _clear()
	await _calm()
