extends Node
## Prova delle vesti del Focus (2026-12-05, Davide: "voglio vedere i risultati
## e confrontarli"). Il gioco vero gira sotto: Focus aperto, due tecniche dello
## stesso mostro in coda, la lista vera che funziona (Q E R F, A/D, W/S) ma è
## nascosta; sopra, la veste scelta la ridisegna coi dati veri.
## Tasti: F1, F2, F3 = direzione (Araldica, Sigillo, Taglio di scena);
## F5 entrata, F6 lista, F7 mira, F8 presentazione (entrata e presentazione
## ripartono a ogni pressione). Da riga di comando: -- --snap=<cartella>
## salva 12 immagini (3 direzioni x 4 momenti) e chiude; -- --tour=<0-2> fa
## vedere una direzione in tutti i momenti, uno dopo l'altro, e chiude (per i video).
## Scena: scenes/tests/test_focus_skins.tscn.

const NAMES: PackedStringArray = ["araldica", "sigillo", "taglio"]
const MOMENT_NAMES: PackedStringArray = ["entrata", "lista", "mira", "presentazione"]
## A che punto si fotografa ogni momento (secondi dall'inizio).
const SNAP_TIMES: Array[float] = [0.42, 1.4, 1.4, 0.62]
const KEYS: PackedStringArray = ["Q", "E", "R", "F"]

@export var time_system: TimeSystem
@export var squad: Squad
@export var wheel: TechniqueWheel
@export var aim_preview: AimPreview
@export var horde: Horde
@export var hidden_layers: Array[CanvasLayer] = []
@export var skins: Array[FocusSkin] = []

var _direction: int = 0
var _moment: FocusSkin.Moment = FocusSkin.Moment.LIST
var _moment_time: float = 0.0
var _ready_to_show: bool = false
var _snap_dir: String = ""
var _tour: int = -1
var _frozen: bool = false  # per le foto: il tempo del momento non avanza


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--snap="):
			_snap_dir = arg.substr(7)
		elif arg.begins_with("--tour="):
			_tour = int(arg.substr(7))
	_show_direction(0)
	_setup()


func _process(delta: float) -> void:
	# La lista, la mira e le scritte di prima restano attive ma non si vedono.
	for layer: CanvasLayer in hidden_layers:
		if layer != null:
			layer.visible = false
	if aim_preview != null:
		aim_preview._overlay.visible = false
		aim_preview._shapes.visible = false
	if not _frozen:
		_moment_time += delta
	if not _ready_to_show:
		return
	var current: Dictionary = _data()
	for k: int in skins.size():
		skins[k].data = current
		skins[k].moment = _moment
		skins[k].time = _moment_time


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match (event as InputEventKey).keycode:
		KEY_F1:
			_show_direction(0)
		KEY_F2:
			_show_direction(1)
		KEY_F3:
			_show_direction(2)
		KEY_F5:
			_set_moment(FocusSkin.Moment.ENTRY)
		KEY_F6:
			_set_moment(FocusSkin.Moment.LIST)
		KEY_F7:
			_set_moment(FocusSkin.Moment.AIM)
			_start_aiming()
		KEY_F8:
			_set_moment(FocusSkin.Moment.PRESENT)


func _show_direction(k: int) -> void:
	_direction = k
	for i: int in skins.size():
		skins[i].visible = i == k


func _set_moment(m: FocusSkin.Moment) -> void:
	_moment = m
	_moment_time = 0.0


# Il gioco in posa: nemici, Focus aperto, due tecniche del primo mostro in
# coda, la lista sul terzo mostro.
func _setup() -> void:
	await _wait(0.6)
	horde.spawn(160)
	await _wait(2.5)
	await _press(&"focus")
	await _wait(0.6)
	_queue(0, 0)
	_queue(0, 1)
	await _wait(0.3)
	await _press(&"pick_3")
	await _wait(1.0)
	_ready_to_show = true
	if _tour >= 0:
		await _run_tour(_tour)
		get_tree().quit()
		return
	if _snap_dir.is_empty():
		_set_moment(FocusSkin.Moment.ENTRY)
		return
	await _snap_all()
	get_tree().quit()


func _run_tour(direction: int) -> void:
	_show_direction(direction)
	_set_moment(FocusSkin.Moment.ENTRY)
	await _wait(1.6)
	_set_moment(FocusSkin.Moment.LIST)
	await _wait(1.4)
	await _press(&"move_down")
	await _wait(0.8)
	await _press(&"move_down")
	await _wait(0.8)
	_set_moment(FocusSkin.Moment.AIM)
	_start_aiming()
	await _wait(2.2)
	_queue(2, 0)
	_set_moment(FocusSkin.Moment.PRESENT)
	await _wait(1.8)


func _snap_all() -> void:
	DirAccess.make_dir_recursive_absolute(_snap_dir)
	_frozen = true
	for m: int in [FocusSkin.Moment.ENTRY, FocusSkin.Moment.LIST]:
		for d: int in skins.size():
			await _snap(d, m)
	_start_aiming()
	await _wait(1.2)
	for d: int in skins.size():
		await _snap(d, FocusSkin.Moment.AIM)
	_queue(2, 0)
	await _wait(0.3)
	for d: int in skins.size():
		await _snap(d, FocusSkin.Moment.PRESENT)


func _snap(direction: int, m: int) -> void:
	_show_direction(direction)
	_moment = m as FocusSkin.Moment
	_moment_time = SNAP_TIMES[m]
	await _frames(3)
	await RenderingServer.frame_post_draw
	var path: String = "%s/%s_%d_%s.png" % [_snap_dir, NAMES[direction], m + 1, MOMENT_NAMES[m]]
	get_viewport().get_texture().get_image().save_png(path)


# Mette in coda la tecnica j del mostro m come farebbe la mira, puntando verso
# il gruppo di nemici più vicino.
func _queue(m: int, j: int) -> void:
	var slots: PackedInt32Array = wheel._monster_techniques[m]
	if j >= slots.size():
		return
	var slot: int = slots[j]
	var from: Vector2 = squad._world_positions[squad._technique_owner[slot]]
	var target: Vector2 = from + Vector2(3.0, -2.0)
	squad.on_technique_confirmed(slot, target, target + Vector2(2.0, -1.0))
	wheel.on_technique_queue_changed(squad._queue_slots)


func _start_aiming() -> void:
	if wheel._state != 1:  # solo dalla lista
		return
	await _press(&"focus_technique_1")
	await _wait(0.2)
	var camera: Camera3D = get_viewport().get_camera_3d()
	var monster: Vector2 = squad._world_positions[wheel._current]
	var aim: Vector2 = monster + Vector2(3.5, -2.5)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = camera.unproject_position(Vector3(aim.x, 0.0, aim.y))
	motion.global_position = motion.position
	aim_preview._input(motion)


# --- Dati per le vesti ------------------------------------------------------------

func _data() -> Dictionary:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var monsters: Array = []
	for m: int in wheel._monsters.size():
		var info: MonsterData = wheel._monsters[m]
		var stage: int = squad._stage[m] if m < squad._stage.size() else 0
		var status: Array = wheel._monster_status(m)
		monsters.append({
			"name": wheel._names[m] if m < wheel._names.size() else info.display_name,
			"sprite": info.sprite_at(stage),
			"faces_right": _faces_right(info, stage),
			"color": info.primary_type.color if info.primary_type != null else Color.WHITE,
			"element": info.primary_type.display_name if info.primary_type != null else "",
			"status": status[0], "can": status[1], "queued": wheel._queued_count(m),
		})
	var current: int = wheel._current
	var rows: Array = []
	if current < wheel._monster_techniques.size():
		var slots: PackedInt32Array = wheel._monster_techniques[current]
		for k: int in slots.size():
			var technique: TechniqueData = wheel._techniques[slots[k]]
			rows.append({
				"key": KEYS[k] if k < KEYS.size() else "", "name": technique.display_name,
				"color": technique.type.color, "element": technique.type.display_name,
				"status": wheel._technique_status(slots[k]), "available": wheel._is_available(slots[k]),
				"queued": wheel._queue.has(slots[k]), "cost": wheel._cost_of(slots[k]),
				"info": TechniqueInfo.describe(technique),
			})
	var queue: Array = []
	for k: int in wheel._queue.size():
		var slot: int = wheel._queue[k]
		var owner: int = wheel._owner_slots[slot]
		var paid: float = time_system._paid[k] if k < time_system._paid.size() else 0.0
		queue.append({"technique": wheel._techniques[slot].display_name, "monster": owner,
				"name": monsters[owner].name, "sprite": monsters[owner].sprite, "faces_right": monsters[owner].faces_right,
				"color": wheel._techniques[slot].type.color, "element": wheel._techniques[slot].type.display_name, "cost": paid})
	var feet: Vector2 = squad._world_positions[current] if current < squad._world_positions.size() else Vector2.ZERO
	var result: Dictionary = {
		"monsters": monsters, "current": current, "rows": rows, "cursor": wheel._cursor,
		"queue": queue, "queue_size": squad.config.queue_size,
		"focus": wheel._focus, "focus_max": time_system.config.focus_max,
		"subject": camera.unproject_position(Vector3(feet.x, 0.0, feet.y)) if camera != null else Vector2.ZERO,
		"subject_world": feet,
	}
	if aim_preview._chosen != -1:
		var technique: TechniqueData = aim_preview._techniques[aim_preview._chosen]
		result["aim"] = {"technique": technique.display_name, "color": technique.type.color,
				"element": technique.type.display_name, "shape": technique.shape,
				"a": aim_preview._aim_a, "b": aim_preview._aim_b, "radius": technique.radius,
				"width": technique.width, "range": technique.attack_range,
				"info": TechniqueInfo.describe(technique), "cost": wheel._cost_of(aim_preview._chosen),
				"from": squad._world_positions[aim_preview._owner_slots[aim_preview._chosen]]}
	return result


func _faces_right(info: MonsterData, stage: int) -> bool:
	if not info.stages.is_empty():
		return info.stages[clampi(stage, 0, info.stages.size() - 1)].sprite_faces_right
	return info.sprite_faces_right


func _press(action: StringName) -> void:
	var down: InputEventAction = InputEventAction.new()
	down.action = action
	down.pressed = true
	Input.parse_input_event(down)
	await get_tree().process_frame
	var up: InputEventAction = InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame
