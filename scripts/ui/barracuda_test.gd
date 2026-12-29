class_name BarracudaTest
extends NewLineTest
## Il barracuda nella partita (docs/nuovo_sistema/primo-gruppo.md e firme.md): gli anelli, il
## Dardo d'acqua, Coil Shot, Tide Cannon, le tre passive e come evolve.
## Scena: scenes/tests/test_barracuda.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppi> solo dati, dardo, anelli, bobina, marea, ultimo, risparmio, idea, mira o cresce
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const FISH_GROUPS: PackedStringArray = ["dati", "dardo", "anelli", "bobina", "marea", "ultimo", "risparmio", "idea", "mira", "cresce"]
const FISH_EXPECTED: int = 56
const COIL: String = "signatures/coil_shot"
const TIDE: String = "signatures/tide_cannon"
const SKY: String = "lightning/skybolt"


func _file_name() -> String:
	return "barracuda"


func _own_moves() -> PackedStringArray:
	return [COIL, TIDE, HIT, SKY]


func _mate_moves() -> PackedStringArray:
	return [HIT, "fire/hot_breath"]


func _groups() -> PackedStringArray:
	return FISH_GROUPS


func _expected() -> int:
	return FISH_EXPECTED


func _center() -> Vector2:
	return _squad._tamer_pos


# Dal mostro verso il domatore: di lì c'è posto.
func _inward() -> Vector2:
	return (_center() - _at(SELF)).normalized()


# --- Il dardo ---

func _test_dardo() -> void:
	var i: int = _place(_at(SELF) + _inward() * 6.0)
	await _base()
	await _until(func() -> bool: return _horde._hp[i] < LIFE, 90)
	_check(_horde._hp[i] < LIFE and _marked_by(i, "water"), "da lontano, sul più vicino, e lascia il segno dell'Acqua", _horde._hp[i])
	await _clear()


# --- Gli anelli ---

func _test_anelli() -> void:
	_hold(0.0)
	_squad._gauges.moving(SELF, false)
	var from: Vector2 = _squad._offsets[SELF]
	await _frames(250)
	_check(_held() > 0.9 and _held() < 1.2, "da fermo ne accende uno ogni 4 secondi", _held())
	_check(_game.get_node("Hud").shown_gauge(SELF).begins_with("Anelli ") and _wheel.tab_line(SELF).contains("anelli"), "si legge nella scheda e nella lista del Focus", [_game.get_node("Hud").shown_gauge(SELF), _wheel.tab_line(SELF)])
	for k: int in 6:
		_place(_center() - from.normalized() * (9.0 + 0.3 * k))
	await _frames(300)
	_check(_squad._offsets[SELF].distance_to(from) < 0.1, "finché ne ha non si sposta, nemmeno se i nemici sono dall'altra parte", _squad._offsets[SELF].distance_to(from))
	_check(_held() == 2.0 and _squad._gauges.maximum(SELF) == 2.0, "allo stadio 1 ne tiene due", _held())
	await _photo("anelli")
	# Finiti: va dov'è la fila più lunga.
	_hold(0.0)
	_squad._gauges.moving(SELF, true)
	await _frames(20)
	_check(_held() == 0.0, "mentre si sposta non si carica", _held())
	await _until(func() -> bool: return not _squad._gauges.is_moving(SELF), 400)
	_check(_squad._offsets[SELF].normalized().dot(from.normalized()) < 0.5, "finiti, va dal lato dove sono i nemici", [from, _squad._offsets[SELF]])
	await _clear()


# --- Coil Shot ---

func _test_bobina() -> void:
	_hold(2.0)
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	var way: Vector2 = _inward()
	var line: Array = [2.0, 7.0, 13.0].map(func(far: float) -> int: return _place(from + way * far))
	var beside: int = _place(from + way * 7.0 + way.orthogonal() * 1.6)
	await _launch(SELF, COIL, from, from + way * 16.0)
	await _frames(3)
	await _photo("bobina")
	_check(line.all(func(i: int) -> bool: return _horde._hp[i] < LIFE) and _horde._hp[beside] == LIFE, "trapassa tutta la fila, stretta", line.map(func(i: int) -> float: return _horde._hp[i]))
	_check(line.all(func(i: int) -> bool: return _horde._status[i] & Horde.STATUS_CHARGED != 0), "chi viene preso resta carico")
	_check(absf(_held() - 1.0) < 0.1, "spende un anello solo", _held())
	_check(_squad._cooldown_left[_slot(SELF, COIL)] < 2.0, "e torna pronta presto", _squad._cooldown_left[_slot(SELF, COIL)])
	await _clear()
	# Senza anelli non parte e non costa niente.
	_hold(0.0)
	await _ready_again(SELF)
	_launched.clear()
	await _open_focus()
	_place(_at(SELF) + _inward() * 4.0)
	await _aim_at(SELF, COIL, _at(SELF) + _inward() * 4.0)
	await _frames(3)
	_check(_says("Serve almeno un anello"), "senza anelli la mira lo dice", _aim.card_lines())
	await _confirm()
	_check(_squad._queue_slots.is_empty(), "e la mossa non entra in coda", _squad._queue_slots)
	_time._set_focus_active(false)
	await _frames(30)
	await _clear()


# --- Tide Cannon ---

func _test_marea() -> void:
	_squad.set_stage(SELF, 2)
	await _frames(20)
	_check(_squad._gauges.maximum(SELF) == 5.0, "allo stadio 3 gli anelli sono cinque", _squad._gauges.maximum(SELF))
	var drops: PackedFloat32Array = []
	var bursts: PackedFloat32Array = []
	var live: TechniqueData = _live(SELF, TIDE)
	var note: Callable = func(shape: TechniqueData.Shape, _a: Vector2, _b: Vector2, size: float, _color: Color, _vfx: TechniqueData.Vfx, sheet: VfxSheet) -> void:
		if shape == TechniqueData.Shape.CIRCLE and sheet == live.end_burst_sheet and sheet != null:
			bursts.append(size)
	_combat.hit_area_shown.connect(note)
	for rings: float in [1.0, 5.0] as Array[float]:
		_hold(rings)
		await _ready_again(SELF)
		var from: Vector2 = _at(SELF)
		var way: Vector2 = _inward()
		var end: Vector2 = from + way * _live(SELF, TIDE).attack_range
		var middle: int = _place(from + way * 6.0)
		var last: int = _place(end + way.orthogonal() * 1.8)
		await _launch(SELF, TIDE, from, end)
		await _frames(4)
		await _photo("marea_%d" % rings)
		drops.append(LIFE - _horde._hp[middle])
		_check(_horde._hp[middle] < LIFE and _horde._hp[last] < LIFE, "trapassa la fila, e in fondo scoppia" if rings == 1.0 else "anche con tutti gli anelli", [_horde._hp[middle], _horde._hp[last]])
		_check(_horde._status[middle] & Horde.STATUS_SLOW != 0 and _horde._status[last] & Horde.STATUS_SLOW != 0, "chi resta in piedi è rallentato")
		_check(_held() < 0.2, "e gli anelli sono finiti", _held())
		await _frames(20)
		await _clear()
	_combat.hit_area_shown.disconnect(note)
	_check(drops[1] > drops[0] * 1.9, "con cinque anelli fa molto più danno che con uno", drops)
	_check(bursts.size() == 2 and bursts[1] > bursts[0] * 1.2, "e lo scoppio è più grande", bursts)
	_squad.set_stage(SELF, 0)
	await _frames(20)
	await _clear()


# --- Le passive ---

func _test_ultimo() -> void:
	for on: bool in [false, true]:
		_give(SELF, "ultimo_colpo" if on else "")
		_hold(1.0)
		await _ready_again(SELF)
		var from: Vector2 = _at(SELF)
		var before: Vector2 = _squad._offsets[SELF]
		# I nemici sono dall'altra parte: lì andrà.
		var far: Array = range(6).map(func(k: int) -> int: return _place(_center() - before.normalized() * (7.0 + 0.4 * k)))
		var repeated: Array = []
		var note: Callable = func(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2, share: float) -> void: repeated.append([slot, technique, origin, a, b, share])
		_squad.technique_repeated.connect(note)
		_launched.clear()
		await _launch(SELF, COIL, from, from + _inward().orthogonal() * 16.0)
		await _frames(70)
		await _photo("ultimo_%s" % on)
		_squad.technique_repeated.disconnect(note)
		_check(repeated.size() == int(on), "speso l'ultimo anello parte un altro Coil Shot, gratis" if on else "senza la passiva parte una volta sola", repeated.size())
		if on:
			_check((repeated[0][2] as Vector2).distance_to(from) > 4.0 and _horde._hp[far[0]] < LIFE, "dal posto nuovo, sui nemici che ha davanti", [from, repeated[0][2], _horde._hp[far[0]]])
			_check(_launched.size() == 1 and _held() < 0.5, "e non conta come una mossa in più né spende altro", [_launched.size(), _held()])
		await _clear()
	# Con due anelli, spenderne uno non basta.
	_hold(2.0)
	await _ready_again(SELF)
	var here: Vector2 = _at(SELF)
	await _launch(SELF, COIL, here, here + _inward() * 16.0)
	await _frames(40)
	_check(_at(SELF).distance_to(here) < 0.2, "con un anello ancora acceso resta dov'è", _at(SELF).distance_to(here))
	await _clear()


func _test_risparmio() -> void:
	for on: bool in [false, true]:
		_give(FERRET_HERE, "risparmiatore" if on else "")
		_hold(2.0)
		for monster: int in 3:
			await _ready_again(monster)
		_check(await _burst_of(2) == 2 and _squad._inborn.spare_places == int(on), "dopo una raffica di due la prossima ha un posto in più" if on else "senza la passiva la coda è di tre", _squad._inborn.spare_places)
		await _open_focus()
		await _frames(3)
		_check(_wheel.queue_places() == (4 if on else 3), "e nel Focus si vede", _wheel.queue_places())
		if on:
			await _photo("risparmio")
		_time._set_focus_active(false)
		await _frames(30)
		for monster: int in 3:
			await _ready_again(monster)
		_hold(2.0)
		_check(await _burst_of(4) == (4 if on else 3), "ne partono quattro" if on else "la quarta non entra", _launched.size())
		_check(_squad._inborn.spare_places == 0, "e il posto è speso", _squad._inborn.spare_places)
		await _clear()


# Mette in coda count mosse a Focus aperto, lo chiude e conta quante ne partono.
func _burst_of(count: int) -> int:
	var i: int = _place(_center() + Vector2(2.0, 0.0))
	_launched.clear()
	_squad._focus_active = true
	for pair: Array in [[SELF, HIT], [FERRET_HERE, HIT], [JELLY_HERE, HIT], [SELF, SKY]].slice(0, count):
		_squad.on_technique_confirmed(_slot(pair[0], pair[1]), _horde._pos[i], _horde._pos[i])
	_squad.on_focus_changed(false)
	await _until(func() -> bool: return _squad._queue_slots.is_empty(), 400)
	await _frames(60)
	return _launched.size()


func _test_idea() -> void:
	_give(SELF, "idea_fissa")
	_hold(2.0)
	_time.focus = _time.config.focus_max
	await _ready_again(SELF)
	var sky: int = _slot(SELF, SKY)
	var i: int = _place(_at(SELF) + _inward() * 5.0)
	await _launch(SELF, SKY, _horde._pos[i], _horde._pos[i])
	await _frames(20)
	_check(_squad._cooldown_left[sky] <= 0.0, "la mossa usata è già pronta", _squad._cooldown_left[sky])
	_check(_wheel._technique_status(_slot(SELF, HIT)) == "pensa ad altro" and not _wheel._is_available(_slot(SELF, HIT)) and _wheel._is_available(sky), "le altre sono chiuse, e la lista lo dice", [_wheel._technique_status(_slot(SELF, HIT)), _wheel._technique_status(sky)])
	_launched.clear()
	_squad.on_technique_confirmed(_slot(SELF, HIT), _horde._pos[i], _horde._pos[i])
	await _frames(30)
	_check(_launched.is_empty(), "e non partono", _launched.size())
	await _open_focus()
	await _frames(3)
	await _photo("idea")
	_time._set_focus_active(false)
	await _frames(20)
	# Una raffica senza di lui, e può pensare a un'altra.
	await _ready_again(FERRET_HERE)
	await _launch(FERRET_HERE, HIT, _horde._pos[i], _horde._pos[i])
	await _frames(20)
	_check(_wheel._is_available(_slot(SELF, HIT)), "saltata una raffica si riaprono", _wheel._technique_status(_slot(SELF, HIT)))
	await _ready_again(SELF)
	await _launch(SELF, HIT, _horde._pos[i], _horde._pos[i])
	await _frames(20)
	_check(_squad._cooldown_left[_slot(SELF, HIT)] <= 0.0 and not _wheel._is_available(sky), "e adesso pensa a quella", _wheel._technique_status(sky))
	_give(SELF, "")
	await _frames(3)
	_check(_wheel._is_available(sky), "senza la passiva sono tutte aperte", _wheel._technique_status(sky))
	await _clear()


# --- La mira ---

func _test_mira() -> void:
	_squad.set_stage(SELF, 2)
	await _frames(20)
	await _ready_again(SELF)
	_give(SELF, "ultimo_colpo")
	_hold(5.0)
	await _open_focus()
	var from: Vector2 = _at(SELF)
	for k: int in 5:
		_place(from + _inward() * (3.0 + 2.5 * k))
	await _aim_at(SELF, TIDE, from + _inward() * 8.0)
	await _frames(4)
	_check(_says("Adesso") and _aim.drawn_move(_aim._chosen).width > _live(SELF, TIDE).width * 1.4, "Tide Cannon mostra quanto è larga adesso e quanto farebbe", [_aim.card_lines(), _aim.drawn_move(_aim._chosen).width])
	_check(_says("poi un altro colpo"), "e con Ultimo colpo dice che ne parte un altro", _aim.card_lines())
	await _photo("mira_marea")
	_hold(1.0)
	await _aim_at(SELF, COIL, from + _inward() * 8.0)
	await _frames(4)
	_check(_says("poi un altro colpo"), "anche Coil Shot, se è l'ultimo anello", _aim.card_lines())
	await _photo("mira_bobina")
	_hold(3.0)
	await _frames(20)
	_check(not _says("poi un altro colpo"), "ma non se gliene restano", _aim.card_lines())
	_time._set_focus_active(false)
	await _frames(200)
	_give(SELF, "")
	_squad.set_stage(SELF, 0)
	_hold(0.0)
	await _clear()


# --- Come evolve ---

func _test_cresce() -> void:
	var evolution: EvolutionSystem = _game.get_node("EvolutionSystem")
	evolution.process_mode = Node.PROCESS_MODE_INHERIT
	_hold(2.0)
	await _ready_again(SELF)
	var from: Vector2 = _at(SELF)
	for k: int in 4:
		_place(from + _inward() * (3.0 + k))
	var before: int = evolution._progress[SELF]
	await _launch(SELF, COIL, from, from + _inward() * 16.0)
	await _frames(6)
	_check(evolution._progress[SELF] == before + 4, "ogni nemico trapassato con Coil Shot conta", [before, evolution._progress[SELF]])
	evolution.process_mode = Node.PROCESS_MODE_DISABLED
	await _clear()
	for stage: int in [1, 2]:
		_squad.set_stage(SELF, stage)
		await _frames(30)
		await _photo("stadio_%d" % (stage + 1))
		_check(_squad._stage[SELF] == stage, "diventa %s" % _line.name_at(stage), _squad._stage[SELF])
	_hold(0.0)
	await _clear()
