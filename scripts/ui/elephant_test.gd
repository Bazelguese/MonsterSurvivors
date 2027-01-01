class_name ElephantTest
extends GroupFiveLineTest
## L'elefante d'argilla nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il quinto gruppo, e
## firme.md): la Palla di fango, le impronte, Clay Cast, Memory Lane, le tre passive, Pinpoint e come
## evolve. Scena: scenes/tests/test_elephant.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, palla, impronte, argilla, strada, dimentica, terracotta, manate, pinpoint, mira, cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const MY_GROUPS: PackedStringArray = ["dati", "palla", "impronte", "argilla", "strada", "dimentica", "terracotta", "manate", "pinpoint", "mira", "cresce"]
const MY_COUNT: int = 41
const CLAY: String = "signatures/clay_cast"
const LANE: String = "signatures/memory_lane"
const PIN: String = "body/pinpoint"


func _file_name() -> String:
	return "elefante"


func _own_moves() -> PackedStringArray:
	return [CLAY, LANE, PIN]


func _mate_moves() -> PackedStringArray:
	return [HIT]


func _groups() -> PackedStringArray:
	return MY_GROUPS


func _expected() -> int:
	return MY_COUNT


## Un compagno lancia Assalto da lì a lì.
func _mate_hits(mate: int, from: Vector2, to: Vector2) -> void:
	_stand(mate, from)
	await _ready_again(mate)
	await _launch(mate, HIT, from, to)
	await _until(func() -> bool: return _squad._held[mate] == 0, 60)


func _test_palla() -> void:
	await _calm()
	var spot: Vector2 = _at(SELF) + Vector2(4.0, 0.0)
	var i: int = _place(spot)
	var near: int = _place(spot + Vector2(0.7, 0.0))
	_lets_base = true
	_squad._attack_timer[SELF] = 0.0
	await _until(func() -> bool: return not _squad._lobs.balls.is_empty(), 60)
	_lets_base = false
	_check(_squad._lobs.balls.size() == 1 and _horde._hp[i] == LIFE, "la palla vola: non colpisce subito", _horde._hp[i])
	await _frames(12)
	await _photo("palla")
	await _until(func() -> bool: return _squad._lobs.balls.is_empty(), 90)
	await _frames(2)
	_check(_horde._hp[i] < LIFE and _horde._hp[near] < LIFE and _marked_by(i, "earth"), "dove cade colpisce chi c'è attorno, col segno di Terra", [_horde._hp[i], _horde._hp[near]])
	await _clear()


func _test_impronte() -> void:
	await _calm()
	var from: Vector2 = _at(SELF) + Vector2(3.0, 2.0)
	await _mate_hits(FERRET_HERE, from, from + Vector2(3.0, 0.0))
	var prints: Array[PrintMark] = _squad._prints.of(SELF)
	_check(prints.size() == 1 and prints[0].element == load("res://data/types/fire.tres") and _held() == 1.0, "la mossa di un compagno lascia un'impronta del suo elemento", prints.size())
	_check(prints.size() == 1 and prints[0].a.distance_to(from) < 3.5, "dov'è il colpo", prints[0].a if not prints.is_empty() else null)
	await _mate_hits(JELLY_HERE, from + Vector2(0.0, 2.0), from + Vector2(3.0, 2.0))
	await _mate_hits(FERRET_HERE, from, from + Vector2(3.0, 0.0))
	prints = _squad._prints.of(SELF)
	_check(prints.size() == 2 and prints[0].element == load("res://data/types/water.tres"), "allo stadio 1 ne ricorda due: la più vecchia se ne va", prints.map(func(mark: PrintMark) -> String: return mark.element.display_name))
	_check(_done(&"PRINTS_TAKEN") == 3, "e le conta per crescere", _deeds)
	_check(_game.get_node("Hud").shown_gauge(SELF).begins_with("Impronte 2") and _wheel.tab_line(SELF).contains("impronte"), "si legge nella scheda e nella lista del Focus", [_game.get_node("Hud").shown_gauge(SELF), _wheel.tab_line(SELF)])
	await _photo("impronte")
	await _frames(60 * 12)
	_check(_squad._prints.of(SELF).is_empty() and _held() == 0.0, "dopo dodici secondi si scordano", _held())
	await _clear()


func _test_argilla() -> void:
	for element: String in ["", "fire", "water"]:
		await _calm()
		await _ready_again(SELF)
		var from: Vector2 = _at(SELF)
		var spot: Vector2 = from + Vector2(5.0, 0.0)
		if element != "":
			var mate: int = FERRET_HERE if element == "fire" else JELLY_HERE
			await _mate_hits(mate, from + Vector2(-2.0, 3.0), from + Vector2(-2.0, 6.0))
		var i: int = _place(spot + Vector2(1.0, 0.0))
		await _launch(SELF, CLAY, spot, spot)
		await _frames(3)
		await _photo("argilla_%s" % (element if element != "" else "vuota"))
		var wanted: int = {"": Horde.STATUS_UNBALANCED, "fire": Horde.STATUS_BURN, "water": Horde.STATUS_SLOW}[element]
		_check(_has(i, wanted) and _horde._hp[i] > LIFE - 50.0, "senza impronte li sbilancia" if element == "" else "con l'ultima di %s lascia il suo stato" % element, _horde._status[i])
		if element != "":
			_check(_marked_by(i, element) and _held() == 1.0, "e il segno; l'impronta resta", [_horde._mark[i], _held()])
			_check(_live(SELF, CLAY).type == load("res://data/types/earth.tres"), "dopo il lancio la mossa è di nuovo di Terra")
		await _clear()


func _test_strada() -> void:
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	_check(_squad._gauges.refusal(SELF, _live(SELF, LANE), 0.0) != "", "senza impronte non parte", _squad._gauges.refusal(SELF, _live(SELF, LANE), 0.0))
	var spots: Array[Vector2] = [from + Vector2(5.0, 0.0), from + Vector2(-5.0, 1.0), from + Vector2(0.0, 6.0), from + Vector2(0.6, 6.0)]
	for k: int in spots.size():
		var mark: PrintMark = PrintMark.new()
		mark.element = load("res://data/types/fire.tres")
		mark.a = spots[k]
		mark.b = spots[k]
		mark.size = 1.6
		_squad._prints._take(SELF, mark)
	var hit: Array[int] = []
	for k: int in 3:
		hit.append(_place(spots[k]))
	var far: int = _place(from + Vector2(9.0, 6.0))
	await _launch(SELF, LANE, from, from)
	await _frames(3)
	await _photo("strada")
	_check(hit.all(func(i: int) -> bool: return _horde._hp[i] < LIFE and _has(i, Horde.STATUS_SLOW)), "colpisce in ogni punto ricordato, e rallenta", hit.map(func(i: int) -> float: return LIFE - _horde._hp[i]))
	_check(_horde._hp[far] == LIFE, "e altrove niente")
	_check(absf((LIFE - _horde._hp[hit[2]]) / (LIFE - _horde._hp[hit[0]]) - 1.5) < 0.02, "chi sta in due getti prende la metà in più", (LIFE - _horde._hp[hit[2]]) / (LIFE - _horde._hp[hit[0]]))
	_check(_held() == 0.0 and _squad._prints.of(SELF).is_empty() and _done(&"LONG_MEMORY") == 1 and _done(&"MEMORIES") == 3, "poi le ha dimenticate tutte", [_held(), _deeds])
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_dimentica() -> void:
	for on: bool in [true, false]:
		_give(SELF, "non_dimentica" if on else "")
		await _calm()
		_squad.on_monster_struck(SELF, 5.0, load("res://data/types/lightning.tres"), true)
		_check((_squad._prints.of(SELF).size() == 1) == on, "il colpo di un élite gli lascia un'impronta" if on else "senza la passiva no", _squad._prints.of(SELF).size())
	_give(SELF, "")


func _test_terracotta() -> void:
	_give(SELF, "terracotta")
	await _calm()
	var from: Vector2 = _at(SELF) + Vector2(3.0, 2.0)
	await _mate_hits(FERRET_HERE, from, from + Vector2(3.0, 0.0))
	_check(_squad._prints.is_baked(SELF) and _held() == 0.0, "una mossa di Fuoco lo cuoce, e non lascia impronte", _held())
	await _photo("cotto")
	var life: float = _health._life[SELF]
	_health.on_monster_struck(SELF, 5.0, load("res://data/types/fire.tres"), true)
	_check(_health._life[SELF] == life and not _squad._prints.is_baked(SELF), "il primo colpo di un élite si ferma nella crosta, che si rompe", [_health._life[SELF], life])
	_health.on_monster_struck(SELF, 5.0, load("res://data/types/fire.tres"), true)
	_check(_health._life[SELF] < life, "il secondo no", _health._life[SELF])
	_health._life[SELF] = life
	_give(SELF, "")
	await _clear()


func _test_manate() -> void:
	_squad.set_stage(SELF, 1)
	_give(SELF, "due_manate")
	await _calm()
	var from: Vector2 = _at(SELF)
	await _mate_hits(FERRET_HERE, from + Vector2(-2.0, 3.0), from + Vector2(-2.0, 6.0))
	await _mate_hits(JELLY_HERE, from + Vector2(-3.0, 3.0), from + Vector2(-3.0, 6.0))
	await _ready_again(SELF)
	var spot: Vector2 = from + Vector2(5.0, 0.0)
	var i: int = _place(spot)
	await _launch(SELF, CLAY, spot, spot)
	await _frames(3)
	_check(_has(i, Horde.STATUS_BURN) and _has(i, Horde.STATUS_SLOW), "lascia gli stati delle ultime due", _horde._status[i])
	_check(_held() == 0.0, "e le cancella", _held())
	_give(SELF, "")
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_pinpoint() -> void:
	await _calm()
	await _ready_again(SELF)
	var spot: Vector2 = _at(SELF) + Vector2(5.0, 0.0)
	var plain: int = _place(spot)
	var resists: int = _resisting(load("res://data/types/earth.tres"))
	_check(resists >= 0, "c'è un nemico che resiste alla Terra")
	await _launch(SELF, PIN, spot, spot)
	await _frames(3)
	var usual: float = LIFE - _horde._hp[plain]
	if _horde._kind_weak_bits[_horde._type[plain]] & _horde._type_bit[load("res://data/types/earth.tres")] != 0:
		usual /= 1.5
	await _clear()
	await _ready_again(SELF)
	var tough: int = _place_kind(spot, resists)
	var beside: int = _place(spot + Vector2(1.0, 0.0))
	await _launch(SELF, PIN, spot, spot)
	await _frames(3)
	await _photo("pinpoint")
	_check(LIFE - _horde._hp[tough] >= usual * 0.99 and usual > 0.0, "a chi resiste fa il danno intero", [usual, LIFE - _horde._hp[tough]])
	_check(_horde._hp[beside] == LIFE, "e prende uno solo", _horde._hp[beside])
	await _clear()


func _test_mira() -> void:
	await _calm()
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	await _mate_hits(FERRET_HERE, from + Vector2(-2.0, 3.0), from + Vector2(-2.0, 6.0))
	await _open_focus()
	var at: Vector2 = _at(SELF) + Vector2(3.0, 0.0)
	_place(at)
	await _aim_at(SELF, CLAY, at)
	await _frames(10)
	_check(_says("ultima impronta: Fuoco"), "la carta dice quale stato lascerà", _aim.card_lines())
	await _photo("mira_argilla")
	await _confirm()
	_time._set_focus_active(false)
	await _frames(240)
	await _clear()
	_squad.set_stage(SELF, 2)
	await _calm()
	await _ready_again(SELF)
	for k: int in 3:
		var mark: PrintMark = PrintMark.new()
		mark.element = load("res://data/types/%s.tres" % ["fire", "water", "nature"][k])
		mark.a = _at(SELF) + Vector2(3.0 * k - 3.0, 4.0)
		mark.b = mark.a
		mark.size = 1.6
		_squad._prints._take(SELF, mark)
	_place(_at(SELF) + Vector2(-3.0, 4.0))
	_place(_at(SELF) + Vector2(0.0, 4.0))
	await _open_focus()
	await _aim_at(SELF, LANE, _at(SELF))
	await _frames(10)
	_check(_aim._enemy_count == 2, "Memory Lane segna chi sta nelle impronte", _aim._enemy_count)
	await _photo("mira_strada")
	await _press(&"focus")
	await _frames(240)
	_squad.set_stage(SELF, 0)
	await _clear()


func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	await _calm()
	var before: int = evolution._progress[SELF]
	var from: Vector2 = _at(SELF) + Vector2(3.0, 2.0)
	await _mate_hits(FERRET_HERE, from, from + Vector2(3.0, 0.0))
	await _frames(3)
	_check(evolution._progress[SELF] == before + 1, "ogni impronta conta per crescere", evolution._progress[SELF])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	await _clear()
