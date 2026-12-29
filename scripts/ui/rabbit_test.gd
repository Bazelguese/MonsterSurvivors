class_name RabbitTest
extends NewLineTest
## Il coniglio nella partita (docs/nuovo_sistema/gli_altri_mostri.md, il secondo gruppo, e
## firme.md): il sorriso, la Spina, Peekaboo, Last Laugh, le tre passive e come evolve.
## Scena: scenes/tests/test_rabbit.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, sorriso, spina, cucu, risata, faccia, contagio, anchio, mira o cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const RABBIT_GROUPS: PackedStringArray = ["dati", "sorriso", "spina", "cucu", "risata", "faccia", "contagio", "anchio", "mira", "cresce"]
const RABBIT_EXPECTED: int = 61
const PEEK: String = "signatures/peekaboo"
const LAUGH: String = "signatures/last_laugh"
const SPORES: String = "nature/spore_burst"
const FUMES: String = "corruption/miasma"


func _file_name() -> String:
	return "coniglio"


func _own_moves() -> PackedStringArray:
	return [PEEK, LAUGH, SPORES, FUMES, HIT]


func _mate_moves() -> PackedStringArray:
	return [HIT]


func _groups() -> PackedStringArray:
	return RABBIT_GROUPS


func _expected() -> int:
	return RABBIT_EXPECTED


func _center() -> Vector2:
	return _squad._tamer_pos


func _weak(i: int) -> bool:
	return _horde._status[i] & Horde.STATUS_WEAKENED != 0


func _rotten(i: int) -> bool:
	return _horde._status[i] & Horde.STATUS_CORRUPTED != 0


func _element(name: String) -> String:
	return _live(SELF, name).type.display_name


# --- Il sorriso ---

func _test_sorriso() -> void:
	_hold(0.0)
	await _frames(360)
	_check(absf(_held() - 1.0) < 0.06, "da solo un dente ogni sei secondi", _held())
	_hold(0.0)
	_place(_center() + Vector2(3.5, 0.0))
	await _frames(360)
	_check(absf(_held() - 2.0) < 0.1, "coi nemici vicino al domatore uno ogni tre", _held())
	_hold(5.0)
	await _frames(120)
	_check(_held() == 5.0, "al massimo cinque", _held())
	_check(_game.get_node("Hud").shown_gauge(SELF).begins_with("Sorriso "), "si legge nella scheda", _game.get_node("Hud").shown_gauge(SELF))
	await _clear()
	# Più è largo, più è forte la Corruzione e più è debole la Natura.
	for name: String in [SPORES, FUMES] as Array[String]:
		var drops: PackedFloat32Array = []
		for held: float in [0.0, 5.0] as Array[float]:
			_hold(held)
			await _ready_again(SELF)
			var i: int = _place(_at(SELF) + Vector2(2.0, 0.0))
			await _launch(SELF, name, _at(SELF), _at(SELF) + Vector2(3.0, 0.0))
			await _frames(3)
			drops.append(LIFE - _horde._hp[i])
			await _frames(20)
			await _clear()
		var want: float = 0.7 if name == SPORES else 1.5
		_check(drops[0] > 0.0 and absf(drops[1] / drops[0] - want) < 0.03, "%s a sorriso pieno: x%.1f" % [name, want], drops)
	_hold(0.0)


# --- La spina ---

func _test_spina() -> void:
	var near: int = _place(_center() + Vector2(2.6, 0.0))
	var far: int = _place(_at(SELF) + (_at(SELF) - _center()).normalized() * 2.4)
	if _horde._pos[far].distance_to(_center()) < 2.7:
		_horde._pos[far] = _center() + (_at(SELF) - _center()).normalized() * 3.6
	await _base()
	await _photo("spina")
	_check(_horde._hp[near] < LIFE and _horde._hp[far] == LIFE and _marked_by(near, "nature"), "sul più vicino al domatore, anche se un altro è più vicino a lui, e lascia il segno della Natura", [_horde._hp[near], _horde._hp[far]])
	_check(not _weak(near), "non indebolisce")
	await _clear()


# --- Peekaboo ---

func _test_cucu() -> void:
	for held: float in [0.0, 5.0] as Array[float]:
		_hold(held)
		await _ready_again(SELF)
		var close: int = _place(_center() + Vector2(1.6, 0.0))
		var wide: int = _place(_center() + Vector2(0.0, 4.2))
		await _launch(SELF, PEEK, _center(), _center())
		await _frames(15)
		await _photo("cucu_%d" % held)
		_check(_weak(close) and _horde._hp[close] == LIFE, "indebolisce chi è attorno al domatore, senza ferirlo", _horde._hp[close])
		_check(_weak(wide) == (held > 0.0), "col sorriso pieno arriva molto più lontano" if held > 0.0 else "a sorriso chiuso è piccolo")
		_check(_held() < 0.3, "e il sorriso si chiude", _held())
		_check(_horde._weaken_factor[close] < 0.45 and _horde._weaken_left[close] > 5.0, "colpiscono molto più piano, per qualche secondo", [_horde._weaken_factor[close], _horde._weaken_left[close]])
		await _frames(60)
		_check(_combat._wards.is_empty(), "è un momento solo", _combat._wards.size())
		await _clear()
	_hold(0.0)


# --- Last Laugh ---

func _test_risata() -> void:
	_squad.set_stage(SELF, 2)
	await _frames(20)
	_hold(1.0)
	await _ready_again(SELF)
	var one: int = _place(_center() + Vector2(1.4, 0.0))
	var two: int = _place(_center() + Vector2(-2.6, 0.0))
	var out: int = _place(_center() + Vector2(0.0, 8.0))
	await _launch(SELF, LAUGH, _center(), _center())
	await _frames(2)
	_check(_horde._hp[one] < LIFE and _horde._hp[two] == LIFE and _rotten(one), "la prima puntura va al più vicino al domatore, e lo corrompe", [_horde._hp[one], _horde._hp[two]])
	_check(_held() == 5.0, "il sorriso si apre del tutto", _held())
	var first: float = LIFE - _horde._hp[one]
	await _photo("risata")
	await _frames(22)
	_check(LIFE - _horde._hp[one] > first * 1.8, "poi punge ancora, ogni pochi decimi", [first, LIFE - _horde._hp[one]])
	_horde._pos[one] = _center() + Vector2(9.0, 0.0)
	await _frames(26)
	await _photo("risata_dopo")
	_check(_horde._hp[two] < LIFE and _horde._hp[out] == LIFE, "se il più vicino se ne va tocca al prossimo, mai a chi è lontano", [_horde._hp[two], _horde._hp[out]])
	await _frames(400)
	var left: float = _horde._hp[two]
	await _frames(60)
	_check(_horde._hp[two] == left and _combat._wards.is_empty() and _held() == 5.0, "finita non punge più, e il sorriso resta aperto", [_held(), _combat._wards.size()])
	# Già alla prima puntura vale come a sorriso pieno.
	await _clear()
	_hold(5.0)
	await _ready_again(SELF)
	one = _place(_center() + Vector2(1.4, 0.0))
	await _launch(SELF, LAUGH, _center(), _center())
	await _frames(2)
	_check(absf((LIFE - _horde._hp[one]) - first) < 0.05, "fa lo stesso danno, con qualunque sorriso si cominci", [first, LIFE - _horde._hp[one]])
	_combat._wards.clear()
	_squad.set_stage(SELF, 0)
	_hold(0.0)
	await _frames(20)
	await _clear()


# --- Le passive ---

func _test_faccia() -> void:
	_hold(2.0)
	await _frames(3)
	_check([_element(SPORES), _element(FUMES)] == ["Natura", "Corruzione"], "senza la passiva ognuna ha il suo elemento", [_element(SPORES), _element(FUMES)])
	_give(SELF, "una_faccia_sola")
	await _frames(3)
	_check([_element(SPORES), _element(FUMES), _element(HIT)] == ["Natura", "Natura", "Natura"], "fino a due denti tutte di Natura", [_element(SPORES), _element(FUMES), _element(HIT)])
	_hold(3.0)
	await _frames(3)
	_check([_element(SPORES), _element(FUMES), _element(HIT)] == ["Corruzione", "Corruzione", "Corruzione"], "da tre in su tutte di Corruzione", [_element(SPORES), _element(FUMES), _element(HIT)])
	_check([_element(PEEK), _element(LAUGH)] == ["Natura", "Corruzione"], "le firme no", [_element(PEEK), _element(LAUGH)])
	await _ready_again(SELF)
	var i: int = _place(_at(SELF) + Vector2(2.0, 0.0))
	await _launch(SELF, SPORES, _at(SELF), _at(SELF) + Vector2(3.0, 0.0))
	await _frames(3)
	await _photo("faccia")
	_check(_rotten(i) and not _weak(i), "e le spore lasciano corrotto, non indebolito")
	_give(SELF, "")
	await _frames(3)
	_check([_element(SPORES), _element(FUMES)] == ["Natura", "Corruzione"], "tolta la passiva tornano com'erano", [_element(SPORES), _element(FUMES)])
	_hold(0.0)
	await _frames(20)
	await _clear()


func _test_contagio() -> void:
	for on: bool in [false, true]:
		_give(SELF, "contagioso" if on else "")
		await _ready_again(SELF)
		var sick: int = _place(_at(SELF) + Vector2(2.0, 0.0))
		await _launch(SELF, SPORES, _at(SELF), _at(SELF) + Vector2(3.0, 0.0))
		await _frames(5)
		var next: int = _place(_horde._pos[sick] + Vector2(2.0, 1.0))
		var last: int = _place(_horde._pos[sick] + Vector2(5.0, 1.0))
		_check(_weak(sick) and not _weak(next), "uno è indebolito, l'altro no")
		_kill(sick)
		await _frames(1)
		var spread: Array = range(_horde._count).filter(func(k: int) -> bool: return _horde._hp[k] > 0.0 and _weak(k))
		_check(spread.size() == int(on), "cade, e lo stato passa al più vicino" if on else "senza la passiva finisce lì", spread)
		if on and spread.size() == 1:
			_kill(spread[0])
			await _frames(1)
			_check(range(_horde._count).filter(func(k: int) -> bool: return _horde._hp[k] > 0.0 and _weak(k)).size() == 1, "e da quello al prossimo")
		await _photo("contagio_%s" % on)
		await _frames(20)
		await _clear()
	# Lo stato di un compagno non passa.
	var other: int = _place(_at(SELF) + Vector2(2.0, 0.0))
	_ignite(other)
	_place(_horde._pos[other] + Vector2(1.5, 0.0))
	_kill(other)
	await _frames(2)
	_check(range(_horde._count).filter(func(k: int) -> bool: return _horde._hp[k] > 0.0 and _burning(k)).is_empty(), "lo stato messo da un altro no")
	_give(SELF, "")
	await _clear()


func _test_anchio() -> void:
	for on: bool in [false, true]:
		_give(SELF, "anch_io" if on else "")
		_squad._inborn.open_burst()
		await _ready_again(SELF)
		await _ready_again(FERRET_HERE)
		var i: int = _place(_center() + Vector2(3.0, 1.0))
		var repeats: Array = []
		var note: Callable = func(slot: int, _technique: TechniqueData, _origin: Vector2, _a: Vector2, _b: Vector2, share: float) -> void: repeats.append([_squad._technique_owner[slot], share])
		_squad.technique_repeated.connect(note)
		await _launch(FERRET_HERE, HIT, _horde._pos[i], _horde._pos[i])
		await _frames(12)
		var once: float = LIFE - _horde._hp[i]
		await _photo("anchio_%s" % on)
		await _frames(50)
		_check(repeats == ([[SELF, 1.0]] if on else []), "il furetto fa Assalto, e il coniglio lo rifà" if on else "senza la passiva no", repeats)
		_check((LIFE - _horde._hp[i] > once * 1.3) == on, "il nemico li prende tutti e due" if on else "un colpo solo", [once, LIFE - _horde._hp[i]])
		if on:
			_check(_squad._cooldown_left[_slot(SELF, HIT)] <= 0.0, "gratis: la sua resta pronta", _squad._cooldown_left[_slot(SELF, HIT)])
			await _ready_again(JELLY_HERE)
			await _ready_again(FERRET_HERE)
			repeats.clear()
			for monster: int in [FERRET_HERE, JELLY_HERE]:
				_squad.on_technique_confirmed(_slot(monster, HIT), _horde._pos[i], _horde._pos[i])
			await _frames(200)
			_check(repeats.size() == 1 and _launched.size() >= 2, "in una raffica di due Assalti lo rifà una volta sola", [repeats, _launched.size()])
			repeats.clear()
			await _ready_again(SELF)
			await _launch(SELF, HIT, _horde._pos[i], _horde._pos[i])
			await _frames(60)
			_check(repeats.is_empty(), "e non copia sé stesso", repeats)
		_squad.technique_repeated.disconnect(note)
		await _clear()
	_give(SELF, "")


# --- La mira ---

func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	await _frames(20)
	await _ready_again(SELF)
	for held: float in [0.0, 5.0] as Array[float]:
		_hold(held)
		await _open_focus()
		_place(_center() + Vector2(1.6, 0.0))
		_place(_center() + Vector2(0.0, 4.0))
		await _aim_at(SELF, PEEK, _center())
		await _frames(6)
		_check(_says("2 colpiti" if held > 0.0 else "1 colpito"), "Peekaboo mostra l'area vera, col sorriso che ha", _aim.card_lines())
		await _photo("mira_cucu_%d" % held)
		if held > 0.0:
			await _aim_at(SELF, LAUGH, _center())
			await _frames(6)
			await _photo("mira_risata")
		_time._set_focus_active(false)
		await _frames(240)
		await _clear()
	_squad.set_stage(SELF, 0)
	_hold(0.0)
	await _frames(20)


# --- Come evolve e come impara ---

func _test_cresce() -> void:
	var evolution: EvolutionSystem = _game.get_node("EvolutionSystem")
	var moves: MovesSystem = _game.get_node("MovesSystem")
	_hold(0.0)
	evolution._progress[SELF] = 0
	evolution._pending.clear()
	evolution.process_mode = Node.PROCESS_MODE_INHERIT
	_hold(5.0)
	await _frames(2)
	_check(evolution._progress[SELF] == 1, "ogni sorriso pieno conta per diventare Ghignello", evolution._progress[SELF])
	var full: int = moves.goal_count(SELF, MoveEntry.Goal.GAUGE_FULL_SECONDS)
	await _frames(125)
	_check(moves.goal_count(SELF, MoveEntry.Goal.GAUGE_FULL_SECONDS) - full in [2, 3], "i secondi a sorriso pieno contano per Shadow Brood", moves.goal_count(SELF, MoveEntry.Goal.GAUGE_FULL_SECONDS) - full)
	_squad.set_stage(SELF, 1)
	evolution._stage[SELF] = 1
	await _frames(20)
	var weakened: int = moves.goal_count(SELF, MoveEntry.Goal.ENEMIES_WEAKENED)
	for held: float in [1.0, 4.0] as Array[float]:
		_hold(held)
		var before: int = evolution._progress[SELF]
		await _ready_again(SELF)
		for k: int in 3:
			_place(_at(SELF) + Vector2(2.0, 0.6 * (k - 1)))
		await _launch(SELF, FUMES, _at(SELF), _at(SELF) + Vector2(3.0, 0.0))
		await _frames(10)
		_check(evolution._progress[SELF] - before == (3 if held >= 3.0 else 0), "con almeno tre denti i corrotti contano per Ghignaspina" if held >= 3.0 else "con un dente no", evolution._progress[SELF] - before)
		await _clear()
	await _ready_again(SELF)
	for k: int in 3:
		_place(_at(SELF) + Vector2(2.0, 0.6 * (k - 1)))
	await _launch(SELF, SPORES, _at(SELF), _at(SELF) + Vector2(3.0, 0.0))
	await _frames(10)
	_check(moves.goal_count(SELF, MoveEntry.Goal.ENEMIES_WEAKENED) == weakened + 3, "gli indeboliti per Fairy Ring", moves.goal_count(SELF, MoveEntry.Goal.ENEMIES_WEAKENED) - weakened)
	evolution._stage[SELF] = 0
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	await _clear()
	for stage: int in [0, 1, 2]:
		_squad.set_stage(SELF, stage)
		await _frames(120)
		await _photo("stadio_%d" % (stage + 1))
		_check(_squad._stage[SELF] == stage and _at(SELF).distance_to(_center()) < 3.5, "%s sta accanto al domatore" % _line.name_at(stage), _at(SELF).distance_to(_center()))
	_squad.set_stage(SELF, 0)
	await _clear()
