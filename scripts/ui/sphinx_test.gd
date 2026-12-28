class_name SphinxTest
extends NewLineTest
## La sfinge nella partita (docs/nuovo_sistema/primo-gruppo.md e firme.md): la Scheggia, gli
## enigmi e i sigilli, Gatekeeper, Khamsin, le tre passive e come evolve.
## Scena: scenes/tests/test_sphinx.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, scheggia, enigma, risposte, soglia, vento, doppia, braccio, curioso, mira o cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const SPHINX_GROUPS: PackedStringArray = ["dati", "scheggia", "enigma", "risposte", "soglia", "vento", "doppia", "braccio", "curioso", "mira", "cresce"]
const SPHINX_EXPECTED: int = 63
const GATE: String = "signatures/gatekeeper"
const WIND: String = "signatures/khamsin"
const RIDDLES: RiddleConfig = preload("res://data/config/riddles.tres")
const Kind := RiddleData.Kind

var _solved: Array[int] = []


func _file_name() -> String:
	return "sfinge"


func _own_moves() -> PackedStringArray:
	return [GATE, WIND, HIT, "earth/tremor"]


func _mate_moves() -> PackedStringArray:
	return [HIT, "fire/hot_breath", "water/water_jet"]


func _groups() -> PackedStringArray:
	return SPHINX_GROUPS


func _expected() -> int:
	return SPHINX_EXPECTED


func _center() -> Vector2:
	return _squad._tamer_pos


func _around(count: int, far: float) -> Array[int]:
	var out: Array[int] = []
	for k: int in count:
		out.append(_place(_center() + Vector2.RIGHT.rotated(TAU * k / count) * far))
	return out


# Fa fare alla sfinge proprio questa domanda.
func _ask(kind: Kind, element: TypeData = null, seals: int = 1) -> RiddleAsk:
	var riddle: RiddleData = RIDDLES.list.filter(func(one: RiddleData) -> bool: return one.kind == kind)[0]
	var turn: SquadRiddles.Turn = SquadRiddles.Turn.new()
	turn.left = RIDDLES.seconds
	turn.wait = RIDDLES.every
	turn.asks = [RiddleAsk.new(riddle, seals, element)] as Array[RiddleAsk]
	_squad._riddles._turns[SELF] = turn
	_squad._riddles._tell(SELF)
	return turn.asks[0]


func _quiet_riddles() -> void:
	_squad._riddles.reset()
	var turn: SquadRiddles.Turn = SquadRiddles.Turn.new()
	turn.wait = INF
	_squad._riddles._turns[SELF] = turn


# --- La scheggia ---

func _test_scheggia() -> void:
	_quiet_riddles()
	var far: int = _place(_at(SELF) + (_at(SELF) - _center()).normalized() * 1.2)
	var near: int = _place(_center() + (_center() - _at(SELF)).normalized() * 1.0)
	await _base()
	await _frames(20)
	await _photo("scheggia")
	_check(_horde._hp[near] < LIFE and _horde._hp[far] == LIFE, "la scheggia va sul più vicino al domatore, non a lei", [_horde._hp[near], _horde._hp[far]])
	_check(_marked_by(near, "earth"), "e lascia il segno della Terra")
	await _clear()


# --- L'enigma: quando, cosa, quanto ---

func _test_enigma() -> void:
	_squad._riddles.reset()
	_hold(0.0)
	await _frames(int((RIDDLES.first + 1.0) * 60.0))
	_check(_squad._riddles.asked(SELF).is_empty(), "senza nemici attorno non chiede niente")
	_around(8, 6.0)
	await _frames(40)
	_check(_squad._riddles.asked(SELF).size() == 1, "coi nemici fa una domanda", _squad._riddles.asked(SELF).size())
	var hud: Hud = _game.get_node("Hud")
	await _frames(20)
	var asked: RiddleAsk = _squad._riddles.asked(SELF)[0]
	_check(hud._notices.shown().any(func(message: HudMessage) -> bool: return message.title == asked.text()), "si legge fra gli avvisi", [asked.text(), hud._notices.shown().map(func(message: HudMessage) -> String: return message.title)])
	await _photo("enigma")
	var left: float = _squad._riddles._turns[SELF].left
	await _open_focus()
	await _frames(60)
	_check(is_equal_approx(_squad._riddles._turns[SELF].left, left) or left - _squad._riddles._turns[SELF].left < 0.3, "nel Focus il tempo resta fermo", [left, _squad._riddles._turns[SELF].left])
	_check(_wheel.tab_note(SELF).contains(asked.short_text()), "e la domanda sta sopra al suo muso", _wheel.tab_note(SELF))
	await _photo("enigma_focus")
	_time._set_focus_active(false)
	await _frames(30)
	_squad._riddles._turns[SELF].left = 0.1
	await _frames(15)
	_check(_squad._riddles.asked(SELF).is_empty() and _held() == 0.0, "se il tempo finisce non succede niente", _held())
	_check(_squad._riddles._turns[SELF].wait > RIDDLES.every - RIDDLES.seconds - 5.0, "e la prossima arriva più tardi", _squad._riddles._turns[SELF].wait)
	# Mai la stessa due volte di fila, e solo cose che si possono fare.
	var before: RiddleData = null
	var twice: bool = false
	var kinds: Dictionary = {}
	for k: int in 60:
		var turn: SquadRiddles.Turn = _squad._riddles._turns[SELF]
		turn.asks = [] as Array[RiddleAsk]
		_squad._riddles._ask(SELF, turn, RIDDLES)
		twice = twice or turn.asks[0].data == before
		before = turn.asks[0].data
		kinds[before.kind] = true
	_check(not twice, "mai la stessa due volte di fila")
	_check(kinds.has(Kind.REACTION) and kinds.has(Kind.ELEMENT) and kinds.has(Kind.HARMLESS) and kinds.has(Kind.UNTOUCHED) and not kinds.has(Kind.CROWD) and not kinds.keys().any(func(kind: Kind) -> bool: return kind >= Kind.COMBO), "chiede solo cose che si possono fare qui e adesso", kinds.keys())
	await _clear()


# --- Le risposte ---

func _test_risposte() -> void:
	_squad.riddle_solved.connect(_note_solved)
	var earth: TypeData = load("res://data/types/earth.tres")
	var fire: TypeData = load("res://data/types/fire.tres")
	_hold(0.0)
	# Una mossa di quell'elemento.
	_ask(Kind.ELEMENT, fire)
	var foe: int = _place(_center() + Vector2.RIGHT * 4.0)
	await _launch(SELF, "earth/tremor", _at(SELF), _at(SELF))
	_check(_solved.is_empty(), "una mossa di un altro elemento non risponde", _solved)
	await _launch(FERRET_HERE, "fire/hot_breath", _at(FERRET_HERE), _horde._pos[foe])
	_check(_solved == [1] and _held() == 1.0 and _squad._riddles.asked(SELF).is_empty(), "quella giusta sì: un sigillo", [_solved, _held()])
	await _frames(10)
	_check(_game.get_node("Hud")._notices.shown().any(func(message: HudMessage) -> bool: return message.title == "Risposta giusta"), "e lo si legge")
	await _clear()
	# Senza danno.
	_solved.clear()
	_ask(Kind.HARMLESS)
	await _launch(FERRET_HERE, "fire/hot_breath", _at(FERRET_HERE), _at(FERRET_HERE) + Vector2.RIGHT)
	_check(_solved.is_empty(), "senza danno: una che ferisce non vale")
	_quiet_riddles()
	_hold(0.0)
	_ask(Kind.HARMLESS)
	await _launch(SELF, GATE, _at(SELF), _at(SELF))
	_check(_solved == [1], "Gatekeeper sì", _solved)
	await _frames(260)
	await _clear()
	# Una reazione vera: il segno della Terra e poi il fuoco.
	_solved.clear()
	_ask(Kind.REACTION)
	foe = _place(_at(FERRET_HERE) + Vector2.RIGHT * 2.0)
	_horde._mark_from(foe, _horde._type_index[earth], AttackInfo.new(0.0, earth, false))
	await _launch(FERRET_HERE, "fire/hot_breath", _at(FERRET_HERE), _horde._pos[foe])
	await _frames(10)
	_check(_solved == [1], "una reazione vera risponde", _solved)
	await _clear()
	# A terra, in gruppo, senza farsi colpire.
	_solved.clear()
	var falls: RiddleAsk = _ask(Kind.FALLS)
	_squad.on_enemies_knocked_down(3)
	_check(falls.progress() == "3/5" and _solved.is_empty(), "a terra: si contano", falls.progress())
	_squad.on_enemies_knocked_down(2)
	_check(_solved == [1], "e al quinto è risolto")
	_solved.clear()
	_ask(Kind.CROWD)
	_squad.on_enemies_struck(14, FERRET_HERE, _live(FERRET_HERE, "fire/hot_breath"))
	_check(_solved.is_empty(), "con una mossa sola: quattordici non bastano")
	_squad.on_enemies_struck(15, FERRET_HERE, _live(FERRET_HERE, "fire/hot_breath"))
	_check(_solved == [1], "quindici sì")
	_solved.clear()
	var calm: RiddleAsk = _ask(Kind.UNTOUCHED)
	await _frames(300)
	_squad.on_tamer_damaged(1)
	_check(calm.done < 0.1, "se colpiscono il domatore si ricomincia", calm.done)
	_squad._riddles._turns[SELF].left = 30.0
	await _frames(620)
	_check(_solved == [1], "dieci secondi senza colpi ed è risolto", _solved)
	_check(_held() == 3.0, "al massimo tre sigilli", _held())
	_squad.riddle_solved.disconnect(_note_solved)
	_solved.clear()
	_quiet_riddles()


func _note_solved(_monster: int, seals: int) -> void:
	_solved.append(seals)


# --- Gatekeeper ---

func _test_soglia() -> void:
	_quiet_riddles()
	_hold(0.0)
	await _ready_again(SELF)
	var inside: Array[int] = _around(6, 1.8)
	var outside: int = _place(_center() + Vector2.UP * 4.5)
	await _launch(SELF, GATE, _at(SELF), _at(SELF))
	await _frames(20)
	await _photo("soglia")
	_check(inside.all(func(i: int) -> bool: return _horde._stone[i] == 1 and _horde._status[i] & Horde.STATUS_STUN != 0 and _horde._hp[i] == LIFE), "chi è vicino al domatore diventa di pietra, senza danno", inside.map(func(i: int) -> int: return _horde._stone[i]))
	_check(_horde._stone[outside] == 0, "chi è lontano no")
	_horde._pos[outside] = _center() + Vector2.UP * 1.5
	await _frames(20)
	_check(_horde._stone[outside] == 1, "chi arriva dopo sì")
	# Segue il domatore.
	var later: int = _place(_center() + Vector2.RIGHT * 9.0)
	_tamer.position += Vector3(8.0, 0.0, 0.0)
	_tamer.position_changed.emit(_tamer.global_position)
	await _frames(25)
	_check(_horde._stone[later] == 1 and _horde._status[later] & Horde.STATUS_STUN != 0, "il cerchio va col domatore")
	_tamer.position -= Vector3(8.0, 0.0, 0.0)
	_tamer.position_changed.emit(_tamer.global_position)
	await _frames(340)
	_check(_combat._wards.is_empty() and _horde._status[inside[0]] & Horde.STATUS_STUN == 0, "senza sigilli dura quattro secondi, e poi si torna di carne", [_combat._wards.size(), _horde._stun_left[inside[0]]])
	await _clear()
	_hold(3.0)
	await _ready_again(SELF)
	await _launch(SELF, GATE, _at(SELF), _at(SELF))
	await _frames(2)
	_check(_combat._wards.size() == 1 and _combat._wards[0].left > 9.0 and _held() == 0.0, "tre sigilli: dieci secondi, e li spende tutti", [_combat._wards[0].left, _held()])
	_combat._wards.clear()
	# Un élite solo a metà.
	await _clear()
	var lord: int = _elite(_center() + Vector2.RIGHT * 1.6)
	await _ready_again(SELF)
	await _launch(SELF, GATE, _at(SELF), _at(SELF))
	await _frames(3)
	_check(_horde._stun_left[lord] < 1.3 and _horde._stone[lord] == 1, "un élite resta di pietra la metà", _horde._stun_left[lord])
	_combat._wards.clear()
	await _clear()


# --- Khamsin ---

func _test_vento() -> void:
	_squad.set_stage(SELF, 2)
	await _frames(20)
	_quiet_riddles()
	var sizes: PackedFloat32Array = []
	for seals: float in [0.0, 3.0] as Array[float]:
		await _ready_again(SELF)
		_hold(seals)
		var foes: Array[int] = _around(6, 1.6)
		for i: int in foes:
			_horde._pin_left[i] = 0.0
		var mid: int = _place(_center() + Vector2.UP * 6.2)
		_horde._pin_left[mid] = 0.0
		await _launch(SELF, WIND, _at(SELF), _at(SELF))
		sizes.append(_combat._wards[0].radius)
		var left: float = _combat._wards[0].left
		await _frames(16)
		await _photo("vento_%d" % seals)
		await _frames(60)
		var far: Array = foes.map(func(i: int) -> float: return _horde._pos[i].distance_to(_center()))
		_check(foes.all(func(i: int) -> bool: return _horde._hp[i] == LIFE and _horde._status[i] & Horde.STATUS_CONFUSED != 0) and far.min() > 2.4, "spinge via e confonde, senza danno" if seals == 0.0 else "anche con tre sigilli", far)
		_check((_horde._pos[mid].distance_to(_center()) > 6.4) == (seals > 0.0), "da vuota arriva poco lontano" if seals == 0.0 else "coi sigilli arriva più in là", [_horde._pos[mid].distance_to(_center()), sizes])
		_check(left < 3.2 if seals == 0.0 else left > 5.8, "e dura %s" % ("poco" if seals == 0.0 else "il doppio"), left)
		_combat._wards.clear()
		await _clear()
	_check(is_equal_approx(sizes[1], sizes[0] * 1.6), "tre sigilli: larga il 60% in più", sizes)
	_check(_squad._techniques[_slot(SELF, WIND)].radius == _file(WIND).radius * _squad._stat_multiplier(SELF, MonsterData.Stat.AREA), "e dopo la mossa è quella di prima", _squad._techniques[_slot(SELF, WIND)].radius)
	_squad.set_stage(SELF, 0)
	await _frames(20)


# --- Domanda doppia ---

func _test_doppia() -> void:
	_give(SELF, "domanda_doppia")
	_squad._riddles.reset()
	_hold(0.0)
	var foes: Array[int] = _around(20, 6.0)
	await _frames(int((RIDDLES.first + 1.0) * 60.0))
	var asks: Array[RiddleAsk] = _squad._riddles.asked(SELF)
	_check(asks.size() == 2 and not asks[0].data.is_hard and asks[1].data.is_hard and asks[0].seals == 1 and asks[1].seals == 2, "due domande insieme: la facile un sigillo, la difficile due", asks.map(func(ask: RiddleAsk) -> String: return ask.text()))
	await _frames(20)
	await _photo("doppia")
	_squad._riddles._solve(SELF, asks[1])
	_check(_held() == 2.0 and _squad._riddles.asked(SELF).is_empty(), "risolta una, l'altra sparisce", _held())
	_check(foes.size() == 20, "coi nemici attorno")
	_give(SELF, "")
	_quiet_riddles()
	await _clear()


# --- Braccio destro ---

func _test_braccio() -> void:
	_quiet_riddles()
	var foe: int = _place(_center() + Vector2.RIGHT * 0.9)
	_squad.on_tamer_damaged(1)
	await _frames(20)
	_check(_horde._hp[foe] == LIFE, "senza la passiva non risponde")
	_give(SELF, "braccio_destro")
	_squad.on_tamer_damaged(1)
	await _frames(20)
	var after: float = _horde._hp[foe]
	_check(after < LIFE and _marked_by(foe, "earth"), "chi colpisce il domatore prende una scheggia, e resta segnato", after)
	_squad.on_tamer_damaged(1)
	await _frames(20)
	_check(_horde._hp[foe] == after, "una volta ogni tre secondi", _horde._hp[foe])
	await _frames(180)
	_squad.on_tamer_damaged(1)
	await _frames(20)
	_check(_horde._hp[foe] < after, "poi di nuovo", _horde._hp[foe])
	_give(SELF, "")
	await _clear()


# --- Curioso ---

func _test_curioso() -> void:
	var chart: TypeChart = _horde.type_chart
	_give(SELF, "curioso")
	var some: Array[ReactionData] = []
	for reaction: ReactionData in chart.reactions:
		some.append(reaction)
	_squad._inborn._set_spare(0)
	await _launch(FERRET_HERE, "fire/hot_breath", _at(FERRET_HERE), _at(FERRET_HERE) + Vector2.RIGHT)
	_squad._inborn.reacted(some[0])
	_squad._inborn.reacted(some[0])
	_check(_squad._inborn.spare_places == 0, "la stessa reazione due volte non basta")
	_squad._inborn.reacted(some[1])
	_check(_squad._inborn.spare_places == 1, "due diverse: la prossima coda ha un posto in più", _squad._inborn.spare_places)
	await _frames(10)
	_check(_wheel.queue_places() == _squad.config.queue_size + 1, "e il Focus lo mostra", _wheel.queue_places())
	_squad._inborn._set_spare(0)
	await _frames(180)
	_squad._inborn.reacted(some[0])
	_squad._inborn.reacted(some[1])
	_check(_squad._inborn.spare_places == 0, "fuori dalla raffica non conta")
	_give(SELF, "")


# --- La mira ---

func _test_mira() -> void:
	_quiet_riddles()
	_hold(2.0)
	await _ready_again(SELF)
	_ask(Kind.HARMLESS)
	var foes: Array[int] = _around(5, 1.7)
	await _open_focus()
	_wheel._current = SELF
	_wheel._cursor = _wheel._monster_techniques[SELF].find(_slot(SELF, GATE))
	await _frames(4)
	_check(_wheel.footer_lines().any(func(line: Array) -> bool: return line[0] == "Risponde all'enigma"), "la lista dice quale mossa risponde", _wheel.footer_lines())
	await _aim_at(SELF, GATE, _center())
	await _frames(25)
	await _photo("mira_soglia")
	_check(_aim._enemy_count == foes.size(), "la mira conta chi è attorno al domatore", _aim._enemy_count)
	_time._set_focus_active(false)
	await _frames(90)
	_squad.set_stage(SELF, 2)
	await _frames(20)
	_hold(3.0)
	await _open_focus()
	await _aim_at(SELF, WIND, _center())
	await _frames(25)
	await _photo("mira_vento")
	_check(absf(_aim.drawn_move(_aim._chosen).radius - 1.6 * LINKS.opener_scale * _squad._techniques[_slot(SELF, WIND)].radius) < 0.01, "e coi sigilli il cerchio di Khamsin è già largo (e di più, se apre la raffica)", _aim.drawn_move(_aim._chosen).radius)
	print("      %s" % [_aim.card_lines().map(func(line: Array) -> String: return line[0])])
	_time._set_focus_active(false)
	await _frames(30)
	_squad.set_stage(SELF, 0)
	_quiet_riddles()
	await _clear()


# --- Come cresce ---

func _test_cresce() -> void:
	var evolution: EvolutionSystem = _game.get_node("EvolutionSystem")
	var moves: MovesSystem = _game.get_node("MovesSystem")
	_check(_squad.riddle_solved.is_connected(evolution.on_riddle_solved) and _squad.riddle_solved.is_connected(moves.on_riddle_solved), "evoluzione e mosse sentono gli enigmi risolti")
	evolution._pending.clear()  # gli altri gruppi ne hanno già risolti: qui si riparte
	evolution._progress[SELF] = 0
	var before: int = evolution._progress[SELF]
	_squad.riddle_solved.emit(SELF, 1)
	_check(evolution._progress[SELF] == before + 1, "un enigma risolto conta per evolvere", evolution._progress[SELF])
