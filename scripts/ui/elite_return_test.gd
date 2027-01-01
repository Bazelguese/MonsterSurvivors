extends Node
## Prova dell'élite battuto che torna piccolo (scenes/tests/test_elite_return.tscn; progetto in
## docs/superpowers/specs/2026-12-28-elite-torna-piccolo-design.md), nella partita vera.
## Dopo --: --quit-at-end; --in=arena|moor|canyon; --only=<gruppi separati da virgola> fra tempi, linee, patto,
## riserva, fuga, cresciuto, girata, lento; con lo schermo finto --shots=<cartella> fotografa i momenti
## (--line=<elemento>, --after=pact|flee|reserve cosa succede dopo) e --tour gira il filmato (--write-movie).

const SCENES: Dictionary[String, String] = {"arena": "res://scenes/main.tscn", "moor": "res://scenes/moor.tscn", "canyon": "res://scenes/tests/test_canyon_game.tscn", "wood": "res://scenes/wood.tscn"}
const ELEMENTS: PackedStringArray = ["fire", "earth", "nature", "metal", "water", "air", "lightning", "corruption"]
const STEP: float = 1.0 / 60.0

var _main: Node
var _where: String = "arena"
var _only: PackedStringArray = PackedStringArray()
var _shots: String = ""
var _element: String = "fire"
var _after: String = "pact"
var _checks: int = 0
var _wrong: int = 0
var _errors: ScriptErrors = ScriptErrors.new()

var _tamer: Tamer
var _squad: Squad
var _horde: Horde
var _camera: CameraRig
var _pact: PactSystem
var _bars: EliteBars
var _evolution: EvolutionSystem
var _returns: EliteReturn

# [nome, fotogramma, argomenti...] di quello che si è sentito.
var _heard: Array[Array] = []


func _ready() -> void:
	OS.add_logger(_errors)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--in="):
			_where = arg.get_slice("=", 1)
		elif arg.begins_with("--only="):
			_only = arg.get_slice("=", 1).split(",")
		elif arg.begins_with("--shots="):
			_shots = arg.get_slice("=", 1)
		elif arg.begins_with("--line="):
			_element = arg.get_slice("=", 1)
		elif arg.begins_with("--after="):
			_after = arg.get_slice("=", 1)
	_run.call_deferred()


func _run() -> void:
	await _open()
	if _has("--tour"):
		await _film()
	elif not _shots.is_empty():
		await _shoot()
	else:
		for group: Array in [["tempi", _timing_checks], ["linee", _line_checks], ["fuga", _flee_checks], ["girata", _turned_checks], ["lento", _slow_checks], ["cresciuto", _grown_checks], ["riserva", _reserve_checks], ["patto", _pact_checks]]:
			if _only.is_empty() or _only.has(group[0]):
				print("--- %s" % group[0])
				await (group[1] as Callable).call()
		_check("nessun errore in tutta la prova, di script o del motore", _errors.count == 0 and _errors.engine == 0, _errors.told_all())
	OS.remove_logger(_errors)
	print("L'ÉLITE TORNA PICCOLO (%s): %d controlli, %d sbagliati" % [_where, _checks, _wrong])
	if _has("--quit-at-end"):
		get_tree().quit(1 if _wrong > 0 else 0)


func _open() -> void:
	seed(7)
	_main = (load(SCENES[_where]) as PackedScene).instantiate()
	if _where in ["moor", "wood"]:
		(_main.get_node(^"SquadSelect") as ZonesSquadSelect).offers = false
		var draw: ZonesDraw = _main.get_node(^"ZonesDraw") as ZonesDraw
		draw.code = "PROVA2"
		draw.with_events = false
		draw.with_storm = false
		draw.with_quarter = false
	(_main.get_node(^"EvolutionScene") as EvolutionScene).plays = false
	add_child(_main)
	_tamer = _main.get_node(^"Tamer") as Tamer
	_squad = _main.get_node(^"Squad") as Squad
	_horde = _main.get_node(^"Horde") as Horde
	_camera = _main.get_node(^"CameraRig") as CameraRig
	_pact = _main.get_node(^"PactSystem") as PactSystem
	_bars = _main.get_node(^"EliteBars") as EliteBars
	_evolution = _main.get_node(^"EvolutionSystem") as EvolutionSystem
	_returns = _main.get_node(^"EliteReturn") as EliteReturn
	for told: String in ["elite_defeated", "elite_returning", "elite_body_left", "elite_returned", "elite_purified", "elite_removed", "enemies_died"]:
		_hear(_horde, told)
	_hear(_squad, "monster_arrived")
	_hear(_evolution, "evolution_offered")
	RenderingServer.render_loop_enabled = false
	await _frames(5)
	for code: Key in [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER] as Array[Key]:
		await _key(code)
	await _frames(20)
	# Niente ondate e niente attacchi: gli élite li mette e li batte la prova.
	(_main.get_node(^"RunSystem") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(_main.get_node(^"CombatSystem") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	if _where in ["moor", "wood"]:
		(_main.get_node(^"ZonesWar") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	# E niente esperienza: un livello salito aprirebbe le carte a metà di un controllo.
	for told: String in ["enemies_defeated", "enemies_defeated_by"]:
		for link: Dictionary in _horde.get_signal_connection_list(told):
			_horde.disconnect(told, link["callable"])
	# Il domatore non deve perdere: mentre si aspetta che uno scheletro sia letto (a tempo vero, coi fotogrammi che volano) chi gli sta
	# addosso lo batterebbe, la partita finirebbe e tutto il resto starebbe fermo.
	for link: Dictionary in _horde.tamer_hit.get_connections():
		_horde.tamer_hit.disconnect(link["callable"])
	_horde._count = 0
	await _frames(30)


func _hear(from: Object, told: String) -> void:
	for one: Dictionary in from.get_signal_list():
		if one["name"] == told:
			from.connect(told, _listener(told, (one["args"] as Array).size()))


func _listener(told: String, count: int) -> Callable:
	match count:
		1: return func(a: Variant) -> void: _heard.append([told, Engine.get_process_frames(), a])
		2: return func(a: Variant, b: Variant) -> void: _heard.append([told, Engine.get_process_frames(), a, b])
		3: return func(a: Variant, b: Variant, c: Variant) -> void: _heard.append([told, Engine.get_process_frames(), a, b, c])
		5: return func(a: Variant, b: Variant, c: Variant, d: Variant, e: Variant) -> void: _heard.append([told, Engine.get_process_frames(), a, b, c, d, e])
	return func(a: Variant, b: Variant, c: Variant, d: Variant, e: Variant, f: Variant, g: Variant) -> void: _heard.append([told, Engine.get_process_frames(), a, b, c, d, e, f, g])


func _heard_of(told: String) -> Array:
	return _heard.filter(func(one: Array) -> bool: return one[0] == told)


func _frame_of(told: String) -> int:
	var all: Array = _heard_of(told)
	return -1 if all.is_empty() else all[-1][1]


# --- Un élite, battuto ---

# L'élite di quell'elemento, a side unità a destra del domatore (sullo schermo) e ahead verso il fondo.
func _elite(element: String, side: float = 3.0, ahead: float = 1.0) -> int:
	var kind: EnemyData = null
	for one: EnemyData in _horde.enemy_types:
		if one.elite and one.monster != null and one.resource_path.get_file() == "%s_elite.tres" % element:
			kind = one
	if kind == null:
		return -1
	_horde.on_elite_requested(kind)
	var i: int = _horde._count - 1
	var right: Vector2 = _horde._screen_side()
	_horde._pos[i] = _tamer_at() + right * side + Vector2(right.y, -right.x) * ahead
	return _horde._elite_id[i]


func _defeat(id: int) -> void:
	_heard.clear()
	var i: int = _index(id)
	_horde._set_hitter(AttackInfo.SOURCE_SQUAD, null)
	_horde._apply_damage(i, _horde._hp[i] * 40.0, 0, false, 1.0, false)
	_horde._set_hitter(AttackInfo.SOURCE_NONE, null)


func _index(id: int) -> int:
	for i: int in _horde._count:
		if _horde._elite_id[i] == id:
			return i
	return -1


func _tamer_at() -> Vector2:
	return Vector2(_tamer.global_position.x, _tamer.global_position.z)


func _returned(id: int) -> void:
	for n: int in 400:
		if _index(id) < 0 or _horde._return[_index(id)] == Horde.Return.DONE:
			break
		await get_tree().process_frame
	await _frames(2)


func _clear() -> void:
	for i: int in range(_horde._count - 1, -1, -1):
		if _horde._defeat_left[i] > 0.0:
			_horde._defeat_left[i] = 0.001
			_horde._return[i] = Horde.Return.DONE if _horde._return[i] > 0 else 0
	for n: int in 600:
		await get_tree().process_frame
		if _horde._count == 0 and _returns.leaving().is_empty() and _returns.get_child_count() == 0:
			return


# --- Controlli ---

func _timing_checks() -> void:
	var config: EliteReturnConfig = _returns.config
	var id: int = _elite("fire")
	await _frames(3)
	_defeat(id)
	var start: int = Engine.get_process_frames()
	var early: bool = false
	var stood: bool = false
	for n: int in 400:
		await get_tree().process_frame
		if not _heard_of("elite_returned").is_empty():
			break
		early = early or _pact.prompt_id() == id or not _sign(id).is_empty()
		stood = stood or (_horde._return[_index(id)] == Horde.Return.CHANGING and _horde._buffer[_index(id) * Horde.STRIDE] != 0.0)
	_check("finché torna piccolo non c'è né segno né patto", not early)
	_check("quando c'è la controfigura l'orda non lo disegna", not stood)
	var held: float = (_frame_of("elite_body_left") - _frame_of("elite_returning")) * STEP
	var change: float = (_frame_of("elite_returned") - _frame_of("elite_body_left")) * STEP
	_check("resta giù %.2f s e scende in %.2f s" % [config.hold_seconds, config.change_seconds], absf(held - config.hold_seconds) < 0.04 and absf(change - config.change_seconds) < 0.04, "%.2f e %.2f" % [held, change])
	_check("tutto dura meno di 2,5 secondi", (_frame_of("elite_returned") - start) * STEP < 2.5, "%.2f" % ((_frame_of("elite_returned") - start) * STEP))
	var at: Vector2 = _heard_of("elite_returned")[0][3]
	await _frames(3)
	_check("il segno dice che è sconfitto, coi secondi", (_sign(id).get("text", "") as String).begins_with(EliteBars.DEFEATED_WORD), _sign(id).get("text", ""))
	_check("il suo tempo comincia adesso", _horde._defeat_left[_index(id)] > _horde._kind_defeated_seconds[_horde._type[_index(id)]] - 0.2)
	_tamer.on_start_drawn(at + _horde._screen_side() * -1.2)
	await _frames(20)
	_check("da vicino si può fare il patto", _pact.prompt_id() == id)
	_check("il corpo sta dove dice l'orda", _returns.figure_of(id).place().distance_to(_horde._pos[_index(id)]) < 0.01)
	await _clear()


func _line_checks() -> void:
	for element: String in ELEMENTS:
		var id: int = _elite(element, 3.0 if ELEMENTS.find(element) % 2 == 0 else -3.0)
		if id < 0:
			_check("%s: c'è un élite" % element, _where != "arena", "in questa scena no")
			continue
		var kind: EnemyData = _horde.enemy_types[_horde._type[_index(id)]]
		await _frames(3)
		_defeat(id)
		var stages: PackedInt32Array = PackedInt32Array()
		var last: float = INF
		var grew: float = 0.0
		var jump: float = 0.0
		var was: Vector2 = Vector2.INF
		for n: int in 400:
			await get_tree().process_frame
			var figure: ReturnFigure = _returns.figure_of(id)
			if figure != null and figure.step_now() >= ReturnFigure.Step.CHANGE:
				if stages.is_empty() or stages[-1] != figure.shown_stage():
					stages.append(figure.shown_stage())
				grew = maxf(grew, figure.tall() - last)
				last = figure.tall()
				if was.is_finite():
					jump = maxf(jump, was.distance_to(figure.place()))
				was = figure.place()
			if figure != null and figure.step_now() == ReturnFigure.Step.WAIT:
				break
		await _frames(40)
		var wanted: PackedInt32Array = PackedInt32Array(range(kind.stage - 1, -1, -1))
		_check("%s: scende uno stadio alla volta" % element, stages == wanted, str(stages))
		_check("%s: si rimpicciolisce senza scatti" % element, grew < 0.25 and jump < 0.25, "%.2f, %.2f" % [grew, jump])
		var small: float = EvolutionCast.figure_size(kind.monster.rig_at(0), kind.monster.stages[0].sprite_size).y
		_check("%s: alla fine è alto come in squadra" % element, absf(_returns.figure_of(id).tall() - small) < 0.02, "%.2f e %.2f" % [_returns.figure_of(id).tall(), small])
		await _clear()


func _flee_checks() -> void:
	var id: int = _elite("earth")
	_defeat(id)
	await _returned(id)
	var figure: ReturnFigure = _returns.figure_of(id)
	var from: float = figure.place().distance_to(_tamer_at())
	_horde._defeat_left[_index(id)] = 0.05
	await _frames(8)
	_check("finito il tempo se ne va una volta sola, senza sbuffo", _heard_of("elite_removed").size() == 1 and _heard_of("enemies_died").is_empty() and _heard_of("elite_purified").is_empty())
	_check("e scappa, ancora corrotto", figure.step_now() == ReturnFigure.Step.FLEE and figure.freed() == 0.0)
	var far: float = from
	for n: int in 400:
		await get_tree().process_frame
		if not is_instance_valid(figure) or figure.is_gone():
			break
		far = figure.place().distance_to(_tamer_at())
	_check("lontano dal domatore, poi sparisce", far > from + 8.0, "da %.1f a %.1f" % [from, far])
	await _frames(3)
	_check("non resta niente", _returns.get_child_count() == 0)


func _turned_checks() -> void:
	for turn: float in [90.0, 200.0] as Array[float]:
		_turn_to(turn)
		await _frames(20)
		var id: int = _elite("fire", 2.5)
		await _frames(3)
		_defeat(id)
		var drawn: Vector2 = Vector2.INF
		var center: Vector2 = Vector2.INF
		for n: int in 300:
			await get_tree().process_frame
			var i: int = _index(id)
			if _horde._return[i] == Horde.Return.HOLDING:
				drawn = Vector2(_horde._buffer[i * Horde.STRIDE + 3], _horde._buffer[i * Horde.STRIDE + 11])
				center = _horde._lying_center(i)
				# Chi ha le ossa è già scivolato dov'è il suo corpo: nel riquadro ci sono solo i segni.
				var bones: EliteBody = (_main.get_node(^"EliteBones") as EliteBones).body_of(id)
				if bones != null and bones.visible:
					drawn = Vector2(bones.global_position.x, bones.global_position.z)
			elif _horde._return[i] == Horde.Return.DONE:
				break
		var side: Vector2 = _horde._screen_side()
		_check("telecamera a %d gradi: il piccolo compare dov'era il corpo" % int(turn), absf((drawn - center).dot(side)) < 0.1 and _horde._pos[_index(id)].distance_to(center) < 0.05, "%.2f" % (drawn - center).dot(side))
		await _clear()
	_turn_to(0.0)
	await _frames(20)


func _turn_to(turn: float) -> void:
	_horde.on_camera_turn_changed(turn)
	_returns.on_turn_changed(turn)


func _slow_checks() -> void:
	var id: int = _elite("fire")
	await _frames(3)
	_defeat(id)
	for n: int in 200:
		await get_tree().process_frame
		if not _heard_of("elite_returning").is_empty():
			break
	_horde.on_sim_speed_changed(0.1)
	_returns.on_sim_speed_changed(0.1)
	await _frames(60)
	_check("nel Focus rallenta con tutto il resto", _heard_of("elite_body_left").is_empty())
	_horde.on_sim_speed_changed(1.0)
	_returns.on_sim_speed_changed(1.0)
	await _returned(id)
	await _clear()


func _grown_checks() -> void:
	var id: int = _elite("water")
	var kind: EnemyData = _horde.enemy_types[_horde._type[_index(id)]]
	_horde._return_stage[id] = 1
	_defeat(id)
	await _returned(id)
	await _frames(30)
	_check("chi arriva già cresciuto si ferma a quello stadio", _returns.figure_of(id).shown_stage() == mini(1, kind.stage - 1), str(_returns.figure_of(id).shown_stage()))
	await _clear()
	_check("e non ne resta il ricordo", _horde._return_stage.is_empty())


# Il patto vero, coi suoi passi; slot = chi si lascia (se non c'è posto in riserva).
func _make_pact(id: int, slot: int) -> void:
	_pact._open(id)
	await _frames(3)
	# Mai il Patto puro: porta il mostro al livello 1.
	for k: int in _pact._offers.size():
		if _pact._offers[k].effect != PactOfferData.Effect.RECRUIT_LEVEL:
			_pact.on_offer_picked(k)
			break
	await _frames(3)
	if _pact._step == PactSystem.Step.REPLACEMENT:
		_pact.on_slot_picked(slot)
		await _frames(3)
	if _pact._step == PactSystem.Step.MOVES:
		var line: MonsterData = _horde.enemy_types[_horde._type[_index(id)]].monster
		var moves: Array[TechniqueData] = []
		moves.assign(line.start_move_choices().slice(0, _pact.move_pick_count(_horde.enemy_types[_horde._type[_index(id)]])))
		_pact.on_moves_picked(moves)


# Patto con un posto da lasciare: compare lì, e solo dopo evolve.
func _pact_checks() -> void:
	_squad._level[1] = 12
	(_main.get_node(^"MonsterLevels") as MonsterLevels)._level[1] = 12
	_pact.on_room_changed(0, -1)
	var id: int = _elite("fire")
	await _frames(3)
	_defeat(id)
	await _returned(id)
	await _frames(30)
	var figure: ReturnFigure = _returns.figure_of(id)
	var at: Vector2 = figure.place()
	_heard.clear()
	var still: float = figure.freed()
	await _make_pact(id, 1)
	await _frames(2)
	_check("fino al patto è corrotto, poi il viola si stacca", still == 0.0 and figure.step_now() == ReturnFigure.Step.GREET and figure.freed() > 0.0 and figure.freed() < 0.2, "%.2f" % figure.freed())
	var clean: float = 0.0
	for n: int in 300:
		await get_tree().process_frame
		if not _heard_of("monster_arrived").is_empty():
			break
		clean = figure.freed()
	_check("quando arriva il mostro vero è già libero", clean == 1.0, "%.2f" % clean)
	_check("il mostro vero compare dov'era il piccolo", not _heard_of("monster_arrived").is_empty() and (_heard_of("monster_arrived")[0][3] as Vector2).distance_to(at) < 0.3)
	await _frames(1)
	_check("nello stesso momento la controfigura sparisce", not is_instance_valid(figure) or figure.is_queued_for_deletion())
	for n: int in 200:
		if not _heard_of("evolution_offered").is_empty():
			break
		await get_tree().process_frame
	_check("evolve solo dopo essere arrivato", _frame_of("evolution_offered") > _frame_of("monster_arrived") and _frame_of("monster_arrived") > 0, "%d, %d" % [_frame_of("monster_arrived"), _frame_of("evolution_offered")])
	for n: int in 6:
		await _key(KEY_1)
		await _key(KEY_ENTER)
		await _frames(20)
	await _clear()


func _reserve_checks() -> void:
	var id: int = _elite("nature", 5.0)
	await _frames(3)
	_defeat(id)
	await _returned(id)
	await _frames(20)
	_pact.on_room_changed(1, _squad.monsters.size())
	var figure: ReturnFigure = _returns.figure_of(id)
	_heard.clear()
	await _make_pact(id, 0)
	var ran: bool = false
	var closest: float = INF
	for n: int in 400:
		await get_tree().process_frame
		if not is_instance_valid(figure) or figure.is_gone():
			break
		ran = ran or figure.step_now() == ReturnFigure.Step.JOIN
		closest = minf(closest, figure.place().distance_to(_tamer_at()))
	_check("chi va in riserva corre dal domatore e svanisce", ran and closest < 1.2 and _heard_of("monster_arrived").is_empty(), "%.1f" % closest)
	_check("e l'evoluzione non resta ad aspettare", not _evolution._traveling)
	await _clear()


func _sign(id: int) -> Dictionary:
	for shown: Dictionary in _bars.shown_bars():
		if shown["id"] == id and shown["defeated"]:
			return shown
	return {}


# --- Foto e filmato ---

func _shoot() -> void:
	DirAccess.make_dir_recursive_absolute(_shots)
	_set_hour()
	# La squadra non deve stargli davanti.
	for view: Node3D in _squad._views:
		view.scale = Vector3.ONE * 0.001
	var id: int = _elite(_element, 2.6, 0.6)
	await _frames(5)
	_defeat(id)
	# I battiti sono a 0,76 e 1,31 secondi dal colpo che lo batte.
	var marks: Array[Array] = []
	for at_second: float in [0.35, 0.5, 0.6, 0.68, 0.74, 0.79, 0.84, 0.92, 1.02, 1.14, 1.22, 1.29, 1.34, 1.4, 1.5, 1.7, 1.9, 3.0]:
		marks.append(["%03d" % roundi(at_second * 100.0), at_second])
	var clock: float = 0.0
	for mark: Array in marks:
		while clock < mark[1]:
			await get_tree().process_frame
			clock += STEP
		await _shot("%s_%s" % [_element, mark[0]], _index(id))
	var at: Vector2 = _returns.figure_of(id).place()
	if _after == "flee":
		_horde._defeat_left[_index(id)] = 0.05
	else:
		_pact.on_room_changed(1 if _after == "reserve" else 0, _squad.monsters.size())
		await _make_pact(id, 1)
	for n: int in 6:
		await _frames(14)
		await _shot("%s_n_dopo_%d" % [_element, n], -1, at)


func _shot(named: String, i: int, at: Vector2 = Vector2.INF) -> void:
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	var spot: Vector2 = _horde._lying_center(i) if i >= 0 else at
	var seen: Vector2 = get_viewport().get_camera_3d().unproject_position(TerrainData.ground(_returns.terrain, spot, 1.4))
	var scale: float = image.get_width() / get_viewport().get_visible_rect().size.x
	var size: Vector2i = Vector2i(560, 350) if i >= 0 else Vector2i(800, 500)
	var corner: Vector2i = Vector2i((seen * scale).round()) - size / 2
	image.get_region(Rect2i(corner.clamp(Vector2i.ZERO, image.get_size() - size), size)).save_png("%s/%s.png" % [_shots, named])


# --hour=1|2: con la luce di quell'ora (brughiera).
func _set_hour() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--hour="):
			var day: ZonesDay = _main.get_node(^"ZonesDay") as ZonesDay
			day._ahead = day.config.hours[int(arg.get_slice("=", 1))].from + day.config.hour_seconds


func _film() -> void:
	_set_hour()
	var id: int = _elite(_element, 0.4, 3.6)
	await _frames(20)
	RenderingServer.render_loop_enabled = true
	var from: int = Engine.get_process_frames()
	await _frames(20)
	_defeat(id)
	await _returned(id)
	await _frames(45)
	if _after == "flee":
		_horde._defeat_left[_index(id)] = 0.05
		await _frames(100)
	else:
		_pact.on_room_changed(1 if _after == "reserve" else 0, _squad.monsters.size())
		await _make_pact(id, 1)
		await _frames(80)
	print("TAGLIO %d %d" % [from, Engine.get_process_frames()])


# --- Attrezzi ---

func _key(code: Key) -> void:
	for down: bool in [true, false] as Array[bool]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().process_frame


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _has(option: String) -> bool:
	return OS.get_cmdline_user_args().has(option)


func _check(what: String, good: bool, detail: String = "") -> void:
	_checks += 1
	if not good:
		_wrong += 1
	print("%s %s%s" % ["[ok]" if good else "[NO]", what, "" if detail.is_empty() else " (%s)" % detail])
