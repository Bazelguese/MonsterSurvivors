class_name SquirrelTest
extends NewLineTest
## Lo scoiattolo nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il quarto gruppo, e
## firme.md): la Scintilla, il pelo, Hair Trigger, Updraft Glide, le tre passive e come evolve.
## Scena: scenes/tests/test_squirrel.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, scintilla, pelo, grilletto, planata, strofina, facile, secondo, mira, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "scintilla", "pelo", "grilletto", "planata", "strofina", "facile", "secondo", "mira", "cresce"]
const MY_COUNT: int = 44
const TRIGGER: String = "signatures/hair_trigger"
const GLIDE: String = "signatures/updraft_glide"
const PIT: String = "common/buca"

var _deeds: Dictionary[StringName, int] = {}


func _file_name() -> String:
	return "scoiattolo"


func _own_moves() -> PackedStringArray:
	return [TRIGGER, GLIDE]


func _mate_moves() -> PackedStringArray:
	return [HIT, PIT]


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
	_squad._crowd.reset(SELF)
	await _frames(30)
	_deeds.clear()


func _note(deed: StringName, count: int, _monster: int) -> void:
	_deeds[deed] = _deeds.get(deed, 0) + count


func _done(deed: StringName) -> int:
	return _deeds.get(deed, 0)


func _power() -> float:
	return _squad._stat_multiplier(SELF, MonsterData.Stat.POWER)


# Una folla attorno a at, che si può sorvolare.
func _crowd_at(at: Vector2, count: int, gap: float) -> Array[int]:
	var out: Array[int] = []
	for k: int in count:
		out.append(_place(at + Vector2.from_angle(k * 2.39996) * gap * sqrt(k + 0.5)))
	return out


# --- La Scintilla ---

func _test_scintilla() -> void:
	for full: bool in [false, true]:
		await _calm()
		var many: Array[int] = []
		for k: int in 6:
			many.append(_place(_at(SELF) + Vector2(2.2 + 1.0 * k, 0.0)))
		await _frames(2)
		_hold(25.0 if full else 0.0)
		await _base()
		var hit: int = many.filter(func(i: int) -> bool: return _horde._hp[i] < LIFE).size()
		_check(hit == (4 if full else 1), "a pelo pieno salta su altri tre" if full else "prende il più vicino", hit)
		_check(_marked_by(many[0], "lightning") and _horde._status[many[0]] & Horde.STATUS_CHARGED == 0, "lascia il segno di Fulmine, non lo stato", _horde._mark[many[0]])
		await _photo("scintilla_%s" % full)
		await _clear()
	await _calm()


# --- Il pelo ---

func _test_pelo() -> void:
	await _calm()
	var at: Vector2 = _at(SELF)
	for k: int in 3:
		_place(at + Vector2.from_angle(TAU * k / 3.0) * 0.8)
	_place(at + Vector2(4.0, 0.0))
	_squad._held[SELF] = 1
	_squad._hold_position[SELF] = at
	await _frames(4)
	_check(absf(_held() - 3.0) < 0.01, "ogni nemico sfiorato è una scossa, chi è lontano no", _held())
	await _frames(100)
	_check(absf(_held() - 3.0) < 0.01, "lo stesso non conta di nuovo subito", _held())
	await _frames(120)
	_check(absf(_held() - 6.0) < 0.01, "ma dopo tre secondi sì", _held())
	_squad._held[SELF] = 0
	_hold(99.0)
	await _frames(20)
	_check(_held() > 24.9 and _squad._signs != null and _squad._signs.shown() >= 7, "pieno a venticinque, e si vedono le scosse", [_held(), _squad._signs.shown() if _squad._signs != null else -1])
	await _photo("pelo_pieno")
	_check(_game.get_node("Hud").shown_gauge(SELF).begins_with("Pelo 25"), "si legge nella scheda", _game.get_node("Hud").shown_gauge(SELF))
	await _clear()
	await _calm()


# --- Hair Trigger ---

func _test_grilletto() -> void:
	for case: Array in [[0.0, 5], [12.5, 15], [25.0, 25]]:
		await _calm()
		await _ready_again(SELF)
		_hold(case[0])
		var from: Vector2 = _at(SELF)
		var many: Array[int] = []
		for k: int in 40:
			many.append(_place(from + Vector2.from_angle(k * 2.39996) * (1.6 + 0.09 * k)))
		var far: int = _place(from + Vector2(9.0, 0.0))
		_hold(case[0])
		await _launch(SELF, TRIGGER, from, from)
		await _frames(4)
		await _photo("grilletto_%d" % case[1])
		var hit: int = many.filter(func(i: int) -> bool: return _horde._hp[i] < LIFE).size()
		_check(absi(hit - case[1]) <= 1 and _horde._hp[far] == LIFE, "col pelo a %d prende %d nemici, i più vicini a lui" % [case[0], case[1]], hit)
		_check(_horde._hp[many[0]] < LIFE and _horde._status[many[0]] & Horde.STATUS_CHARGED != 0, "e li lascia carichi", _horde._status[many[0]])
		_check(_held() < 6.0, "spende tutto", _held())
		await _clear()
	await _calm()


# --- Updraft Glide ---

func _test_planata() -> void:
	_squad.set_stage(SELF, 1)
	await _calm()
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	var many: Array[int] = []
	for k: int in 8:
		many.append(_place(from + Vector2(2.0 + k, 0.3 * (k % 3))))
	_hold(0.0)
	await _launch(SELF, GLIDE, from, from + Vector2(11.0, 0.0))
	await _frames(25)
	await _photo("planata")
	_check(_squad._leap_lift[SELF] > 0.3 and _at(SELF).distance_to(from) > 1.5, "plana sopra a tutti", [_squad._leap_lift[SELF], _at(SELF) - from])
	await _until(func() -> bool: return _squad._dashing[SELF] == 0, 120)
	_check(_at(SELF).distance_to(from + Vector2(11.0, 0.0)) < 0.6, "e atterra in fondo", _at(SELF) - from)
	_check(many.all(func(i: int) -> bool: return _horde._hp[i] == LIFE and _horde._status[i] & Horde.STATUS_CONFUSED != 0), "nessun danno: li confonde", many.map(func(i: int) -> int: return _horde._status[i]))
	_check(absf(_held() - 8.0) < 0.1 and _done(&"GLIDED") == 8, "ognuno vale come uno sfiorato, una volta sola", [_held(), _done(&"GLIDED")])
	await _clear()
	_squad.set_stage(SELF, 0)
	await _calm()


# --- Le passive ---

func _test_strofina() -> void:
	for on: bool in [true, false]:
		_give(SELF, "strofina_tutto" if on else "")
		await _calm()
		await _ready_again(FERRET_HERE)
		var spot: Vector2 = _at(FERRET_HERE) + Vector2(2.0, 0.0)
		await _launch(FERRET_HERE, PIT, spot, spot)
		await _frames(30)
		_combat._inborn._rubbed.clear()  # nell'attesa può esserci già passato sopra
		_hold(0.0)
		_squad._held[SELF] = 1
		_squad._hold_position[SELF] = _combat._traps[0][0]
		await _frames(6)
		_check((absf(_held() - 5.0) < 0.01) == on, "passa sopra una trappola: cinque scosse" if on else "senza la passiva niente", _held())
		await _frames(30)
		_check(_held() < 5.1, "una volta sola per cosa", _held())
		if on:
			var i: int = _place(_combat._traps[0][0] + Vector2(_combat._traps[0][1] + 0.35, 0.0))
			await _frames(30)
			_check(_horde._status[i] & Horde.STATUS_CHARGED != 0, "e chi tocca quella cosa resta carico", _horde._status[i])
			await _photo("strofina")
		await _clear()
	_give(SELF, "")
	await _calm()


func _test_facile() -> void:
	var reacted: Array = []
	_horde.reactions_triggered.connect(func(reaction: ReactionData, positions: PackedVector2Array, _l: PackedVector2Array, source: int) -> void: reacted.append([reaction.display_name, positions.size(), source]))
	for on: bool in [false, true]:
		_give(SELF, "grilletto_facile" if on else "")
		await _calm()
		reacted.clear()
		var many: Array[int] = []
		for k: int in 4:
			many.append(_place(_at(SELF) + Vector2(2.2 + 1.0 * k, 0.0)))
			_leave_mark(many[k], "water")
		await _frames(2)
		_hold(25.0)
		await _base()
		var took: int = 0
		for told: Array in reacted:
			took += told[1] if told[2] == SELF else 0
		_check(took == (4 if on else 0), "a pelo pieno l'attacco base fa reagire tutti e quattro" if on else "senza la passiva no", reacted)
		await _photo("facile_%s" % on)
		if on:
			_leave_mark(many[0], "water")
			reacted.clear()
			await _base()
			_check(reacted.is_empty(), "poi per quattro secondi no", reacted)
			await _frames(60 * 4)
			_squad._held[SELF] = 1
			_squad._hold_position[SELF] = _horde._pos[many[0]] - Vector2(2.2, 0.0)
			await _frames(3)
			for i: int in many:
				_leave_mark(i, "water")
			await _base()
			_check(not reacted.is_empty(), "e dopo di nuovo sì", reacted)
		await _clear()
	_give(SELF, "")
	await _calm()


func _test_secondo() -> void:
	for on: bool in [true, false]:
		_give(SELF, "secondo_tempo" if on else "")
		await _calm()
		for slot: int in _squad._techniques.size():
			_squad._cooldown_left[slot] = 5.0
		_game.get_node("AllOutSystem")._hit()
		await _frames(2)
		var mine: bool = _squad._cooldown_left[_slot(SELF, TRIGGER)] <= 0.0
		_check(mine == on and _squad._cooldown_left[_slot(FERRET_HERE, HIT)] > 1.0, "dopo l'All-Out le sue mosse sono pronte, quelle degli altri no" if on else "senza la passiva no", Array(_squad._cooldown_left))
	_give(SELF, "")
	await _ready_again(SELF)
	await _calm()


# --- La mira ---

func _test_mira() -> void:
	_squad.set_stage(SELF, 1)
	await _calm()
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	for k: int in 30:
		_place(from + Vector2.from_angle(k * 2.39996) * (1.6 + 0.1 * k))
	_hold(25.0)
	await _frames(4)
	await _open_focus()
	await _aim_at(SELF, TRIGGER, from)
	# Il pelo si sgonfia piano anche mentre si mira: si riempie appena prima di leggere.
	_hold(25.0)
	await _frames(6)
	_check(_aim._enemy_count >= 23, "Hair Trigger dice quanti ne prende adesso", _aim.card_lines())
	await _photo("mira_trigger")
	await _aim_at(SELF, GLIDE, from + Vector2(6.0, 0.0))
	await _frames(20)
	await _photo("mira_glide")
	_time._set_focus_active(false)
	await _frames(240)
	_squad.set_stage(SELF, 0)
	await _clear()
	await _calm()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	await _calm()
	var before: int = evolution._progress[SELF]
	_hold(24.0)
	_squad._gauges.rise(SELF, 1.0)
	await _frames(3)
	_check(evolution._progress[SELF] == before + 1, "ogni volta che il pelo è pieno conta", evolution._progress[SELF])
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	await _calm()
	await _ready_again(SELF)
	before = evolution._progress[SELF]
	var from: Vector2 = _at(SELF)
	for k: int in 5:
		_place(from + Vector2(2.0 + k, 0.0))
	await _launch(SELF, GLIDE, from, from + Vector2(11.0, 0.0))
	await _frames(90)
	_check(evolution._progress[SELF] == before + 5, "poi contano i nemici sorvolati", [before, evolution._progress[SELF]])
	evolution._stage[SELF] = 0
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	_squad.set_stage(SELF, 0)
	await _clear()
	await _calm()
