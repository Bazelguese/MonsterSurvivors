class_name AxolotlTest
extends NewLineTest
## L'axolotl nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il terzo gruppo, e
## firme.md): il Risucchio, le branchie che stacca e che ricrescono, Spare Gill, Gill Tide, le tre
## passive, la mira e come evolve. Scena: scenes/tests/test_axolotl.tscn.
## Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, risucchio, branchie, ciuffo, marea, trapianto, compagnone, nuovo, mira, elementi o cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const AXO_GROUPS: PackedStringArray = ["dati", "risucchio", "branchie", "ciuffo", "marea", "trapianto", "compagnone", "nuovo", "mira", "elementi", "cresce"]
const AXO_EXPECTED: int = 65
const TUFT: String = "signatures/spare_gill"
const TIDE: String = "signatures/gill_tide"
const LICK: String = "common/lecca_ferite"
const SHELTER: String = "common/riparo"
const CHEER: String = "common/incoraggia"


func _file_name() -> String:
	return "axolotl"


func _own_moves() -> PackedStringArray:
	return [TUFT, TIDE]


func _mate_moves() -> PackedStringArray:
	return [HIT, LICK, SHELTER, CHEER]


func _groups() -> PackedStringArray:
	return AXO_GROUPS


func _expected() -> int:
	return AXO_EXPECTED


func _center() -> Vector2:
	return _squad._tamer_pos


func _calm() -> void:
	_combat._wards.clear()
	_squad._inborn._grafts.clear()
	_squad._inborn._tell_grafts()
	_health.on_squad_healed()
	await _clear()
	await _frames(40)


func _refused() -> String:
	return _squad._gauges.refusal(SELF, _live(SELF, TUFT), _held())


func _corrupted(i: int) -> bool:
	return _horde._status[i] & Horde.STATUS_CORRUPTED != 0


# --- Il Risucchio ---

func _test_risucchio() -> void:
	var dealt: PackedFloat32Array = []
	for held: int in [0, 6] as Array[int]:
		await _calm()
		_hold(held)
		var home: Vector2 = _at(SELF)
		var i: int = _place(home + Vector2(2.6, 0.0))
		var beside: int = _place(home + Vector2(2.6, 0.9))
		_horde._pin_left[i] = 0.0
		var away: float = _horde._pos[i].distance_to(home)
		_lets_base = true
		_squad._attack_timer[SELF] = 0.0
		await _until(func() -> bool: return _horde._hp[i] < LIFE, 60)
		await _photo("risucchio_%d" % held)
		await _frames(24)
		_lets_base = false
		dealt.append(LIFE - _horde._hp[i])
		var now: float = _horde._pos[i].distance_to(_at(SELF))
		_check(now < away - 0.6 and now > 0.3, "tira a sé il più vicino, senza farlo passare oltre", [away, now])
		_check(_horde._hp[beside] == LIFE, "uno solo per volta", _horde._hp[beside])
		_check(_marked_by(i, "corruption") and not _corrupted(i), "lascia il segno di Corruzione, non lo stato", _horde._mark[i])
	_check(absf(dealt[1] / dealt[0] - 1.6) < 0.03, "con sei branchie fa il 60% di danno in più", dealt)
	_hold(6)
	await _calm()


# --- Le branchie ---

func _test_branchie() -> void:
	await _calm()
	_squad._gauges.reset(SELF)
	_check(_held() == 6.0, "comincia con tutte e sei le branchie", _held())
	_hold(3)
	await _frames(60 * 8 + 4)
	_check(absf(_held() - 4.0) < 0.05, "in otto secondi ne ricresce una", _held())
	_hold(5.9)
	await _frames(120)
	_check(_held() == 6.0, "mai più di sei", _held())
	_hold(5)
	_squad.set_stage(SELF, 2)
	await _frames(4)
	_check(absf(_held() - 5.0) < 0.05 and _squad._gauges.usual(SELF) == 6.0, "evolvendo restano sei", [_held(), _squad._gauges.usual(SELF)])
	_check(_game.get_node("Hud").shown_gauge(SELF).begins_with("Branchie") and _wheel.tab_line(SELF).contains("branchie"), "si legge nella scheda e nella lista del Focus", [_game.get_node("Hud").shown_gauge(SELF), _wheel.tab_line(SELF)])
	_squad.set_stage(SELF, 0)
	_hold(6)


# --- Spare Gill ---

func _test_ciuffo() -> void:
	await _calm()
	await _ready_again(SELF)
	_hold(6)
	var i: int = _place(_center() + Vector2(1.6, 0.0))
	var far: int = _place(_center() + Vector2(6.0, 0.0))
	await _launch(SELF, TUFT, _center(), _center())
	await _frames(12)
	await _photo("ciuffo_1")
	_check(_held() < 5.2 and _held() >= 5.0, "stacca una branchia", _held())
	_check(_horde._hp[i] < LIFE and _corrupted(i), "morde chi è vicino al domatore, e lo lascia corrotto", _horde._hp[i])
	_check(_horde._hp[far] == LIFE, "chi è lontano no")
	var first: float = LIFE - _horde._hp[i]
	await _frames(150)
	var bites: float = (LIFE - _horde._hp[i]) / first
	_check(bites > 2.7 and bites < 3.9, "un morso al secondo", bites)
	await _ready_again(SELF)
	await _launch(SELF, TUFT, _center(), _center())
	await _frames(10)
	_check(_combat._wards.size() == 2, "se ne può staccare un altro prima che il primo finisca", _combat._wards.size())
	await _photo("ciuffo_2")
	await _until(func() -> bool: return _combat._wards.is_empty(), 60 * 8)
	var life: float = _horde._hp[i]
	await _frames(90)
	_check(_combat._wards.is_empty() and _horde._hp[i] == life, "poi si sciolgono")
	_hold(0.5)
	await _ready_again(SELF)
	_check(_refused() != "", "senza branchie non parte", _refused())
	_hold(6)
	await _calm()


# --- Gill Tide ---

func _test_marea() -> void:
	_squad.set_stage(SELF, 1)
	for held: int in [6, 1] as Array[int]:
		await _calm()
		await _ready_again(SELF)
		_hold(held)
		_tamer.hp = roundi(_tamer.data.max_hp * 0.3)
		var hp: int = _tamer.hp
		var i: int = _place(_center() + Vector2(2.4, 0.0))
		var live: TechniqueData = _live(SELF, TIDE)
		await _launch(SELF, TIDE, _center(), _center())
		await _frames(14)
		await _photo("marea_%d" % held)
		var share: float = float(_tamer.hp - hp) / _tamer.data.max_hp
		var due: float = live.heal_fraction * (1.0 + 0.8 * (6 - held))
		_check(absf(share - due) < 0.02, "con %d branchie cura il %d%%" % [held, roundi(due * 100.0)], share)
		_check(_held() == 6.0, "e poi tornano tutte", _held())
		_check(_horde._status[i] & Horde.STATUS_SLOW != 0 and _horde._hp[i] == LIFE, "chi è attorno rallenta, senza ferirsi", [_horde._status[i], _horde._hp[i]])
		_check(_marked_by(i, "water"), "e resta segnato d'Acqua", _horde._mark[i])
	_check(is_equal_approx(_live(SELF, TIDE).heal_fraction, _squad._technique_bases[_slot(SELF, TIDE)].heal_fraction * _live(SELF, TIDE).affinity), "la cura della mossa torna quella di sempre", _live(SELF, TIDE).heal_fraction)
	_squad.set_stage(SELF, 0)
	await _calm()


# --- Trapianto ---

func _test_trapianto() -> void:
	for given: bool in [true, false] as Array[bool]:
		_give(SELF, "trapianto" if given else "")
		await _calm()
		await _ready_again(SELF)
		_hold(6)
		_check(_live(SELF, TUFT).helps_ally() == given, "Trapianto: Spare Gill si mira anche su un compagno" if given else "senza la passiva no")
		await _launch(SELF, TUFT, _at(FERRET_HERE), _at(FERRET_HERE))
		await _frames(10)
		_check(_combat._wards.is_empty() == given and _squad._inborn._grafts.has(FERRET_HERE) == given, "il ciuffo va addosso a lui" if given else "il ciuffo resta col domatore", [_combat._wards.size(), _squad._inborn._grafts])
		_combat._wards.clear()
		if given:
			_check((_game.get_node("MonsterBars") as MonsterBars).shown().any(func(row: Dictionary) -> bool: return row["monster"] == FERRET_HERE and row["tuft"]) and _wheel.tab_note(FERRET_HERE).contains("CIUFFO"), "si vede accanto alla sua barretta e nella lista del Focus", _wheel.tab_note(FERRET_HERE))
		await _photo("trapianto_%s" % given)
		await _ready_again(FERRET_HERE)
		var at: Vector2 = _at(FERRET_HERE) + Vector2(3.0, 0.0)
		var i: int = _place(at)
		await _launch(FERRET_HERE, HIT, at, at)
		await _until(func() -> bool: return _horde._hp[i] < LIFE, 120)
		await _frames(3)
		_check(_corrupted(i) == given, "quello che colpisce resta corrotto" if given else "e quello che colpisce no", _horde._status[i])
		if given:
			await _frames(60 * 10)
			_check(_squad._inborn._grafts.is_empty(), "dopo dieci secondi finisce")
			await _ready_again(SELF)
			await _launch(SELF, TUFT, _center(), _center())
			await _frames(6)
			_check(_combat._wards.size() == 1 and _squad._inborn._grafts.is_empty(), "mirato sul domatore fa come sempre", _combat._wards.size())
	_give(SELF, "")
	await _calm()


# --- Compagnone ---

func _test_compagnone() -> void:
	for given: bool in [true, false] as Array[bool]:
		_give(SELF, "compagnone" if given else "")
		await _calm()
		for monster: int in 3:
			_health._set_life(monster, _health._max_life[monster] * 0.4)
		await _frames(3)
		var near: int = _squad._inborn.shares_with(SELF, FERRET_HERE)
		await _ready_again(FERRET_HERE)
		var live: TechniqueData = _live(FERRET_HERE, LICK)
		await _launch(FERRET_HERE, LICK, _at(SELF), _at(SELF))
		await _frames(20)
		_check(absf(_share(SELF) - 0.4 - live.heal_fraction) < 0.02, "la cura del compagno la riceve", _share(SELF))
		if given:
			_check(near > 0 and absf(_share(near) - 0.4 - live.heal_fraction) < 0.02, "Compagnone: e anche il mostro più vicino, intera", [near, _share(near)])
			await _photo("compagnone")
			_give(SELF, "")
			_give(SELF, "compagnone")
		else:
			_check(absf(_share(FERRET_HERE) - 0.4) < 0.02 and absf(_share(JELLY_HERE) - 0.4) < 0.02, "senza la passiva solo lui", [_share(FERRET_HERE), _share(JELLY_HERE)])
		_health.on_squad_healed()
		await _launch(FERRET_HERE, SHELTER, _at(SELF), _at(SELF))
		await _frames(6)
		var shielded: int = _combat._ally_guards.size()
		_check(shielded == (2 if given else 1), "anche lo scudo" if given else "lo scudo solo a lui", _combat._ally_guards.keys())
		_squad._boosts.clear()
		await _launch(FERRET_HERE, CHEER, _at(SELF), _at(SELF))
		await _frames(6)
		_check(_squad._boosts.size() == (2 if given else 1), "e il potenziamento" if given else "il potenziamento solo a lui", _squad._boosts.size())
		_squad._boosts.clear()
		await _frames(60 * 6)
	_give(SELF, "")
	await _calm()


# --- Come nuovo ---

func _test_nuovo() -> void:
	for case: Array in [["come_nuovo", 1], ["", 1]]:
		_squad.set_stage(SELF, case[1])
		_give(SELF, case[0])
		await _calm()
		for monster: int in 3:
			await _ready_again(monster)
		var hit: int = _slot(FERRET_HERE, HIT)
		var lick: int = _slot(FERRET_HERE, LICK)
		_squad._cooldown_left[hit] = 4.0
		_squad._cooldown_left[lick] = 9.0
		await _launch(SELF, TIDE, _center(), _center())
		await _frames(6)
		var renewed: bool = case[0] != ""
		_check((_squad._cooldown_left[lick] <= 0.0) == renewed and _squad._cooldown_left[hit] > 3.0, "Come nuovo: torna pronta la mossa che mancava di più, e solo quella" if renewed else "senza la passiva no", [_squad._cooldown_left[lick], _squad._cooldown_left[hit]])
	_give(SELF, "")
	_squad.set_stage(SELF, 0)
	await _calm()


# --- La mira ---

func _test_mira() -> void:
	_squad.set_stage(SELF, 1)
	await _calm()
	await _ready_again(SELF)
	_hold(2)
	await _open_focus()
	await _aim_at(SELF, TIDE, _center() + Vector2(2.0, 0.0))
	await _frames(20)
	var due: int = roundi(_live(SELF, TIDE).heal_fraction * (1.0 + 0.8 * 4) * 100.0)
	_check(_says("Adesso: cura il %d%%" % due), "Gill Tide dice quanto curerebbe adesso", _aim.card_lines())
	await _photo("mira_marea")
	await _aim_at(SELF, TUFT, _center() + Vector2(2.0, 0.0))
	await _frames(20)
	await _photo("mira_ciuffo")
	_time._set_focus_active(false)
	await _frames(240)
	_give(SELF, "trapianto")
	await _ready_again(SELF)
	await _open_focus()
	await _aim_at(SELF, TUFT, _at(JELLY_HERE))
	await _frames(20)
	_check(_aim._ally == JELLY_HERE, "con Trapianto si mira un compagno", _aim._ally)
	await _photo("mira_trapianto")
	_time._set_focus_active(false)
	await _frames(240)
	_give(SELF, "")
	_hold(6)
	_squad.set_stage(SELF, 0)
	await _calm()


func _test_elementi() -> void:
	for stage: int in 3:
		_squad.set_stage(SELF, stage)
		await _frames(10)
		_check(_line.elements(stage).size() == (1 if stage == 0 else 2), "stadio %d: %s" % [stage + 1, _line.element_words(stage)], _line.elements(stage).size())
		await _photo("stadio_%d" % (stage + 1))
	_squad.set_stage(SELF, 0)
	await _frames(10)


# --- Come evolve e come impara ---

func _test_cresce() -> void:
	var evolution: EvolutionSystem = _fresh_growth()
	var moves: MovesSystem = _game.get_node("MovesSystem")
	await _calm()
	await _ready_again(SELF)
	_hold(6)
	var before: int = evolution._progress[SELF]
	await _launch(SELF, TUFT, _center(), _center())
	await _frames(6)
	_check(evolution._progress[SELF] == before + 1, "ogni branchia staccata conta per Branchiolo", [before, evolution._progress[SELF]])
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	for held: int in [1, 5] as Array[int]:
		await _calm()
		await _ready_again(SELF)
		_hold(held)
		before = evolution._progress[SELF]
		var low: int = moves.goal_count(SELF, MoveEntry.Goal.HEALED_LOW)
		await _launch(SELF, TIDE, _center(), _center())
		await _frames(6)
		_check(evolution._progress[SELF] == before + 1, "ogni Gill Tide conta per Eternotl", [before, evolution._progress[SELF]])
		_check(moves.goal_count(SELF, MoveEntry.Goal.HEALED_LOW) == low + (1 if held == 1 else 0), "con almeno quattro branchie in meno conta anche per Ebb Tide" if held == 1 else "con poche in meno no", moves.goal_count(SELF, MoveEntry.Goal.HEALED_LOW))
	evolution._stage[SELF] = 0
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	_squad.set_stage(SELF, 0)
	await _calm()
