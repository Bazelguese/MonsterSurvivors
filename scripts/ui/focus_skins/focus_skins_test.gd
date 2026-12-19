extends Node
## Prova delle vesti del Focus (2026-12-05, secondo giro). Il gioco vero gira
## sotto: la lista, la mira, i cut-in e le scritte di prima funzionano ma sono
## nascosti, e la veste scelta ridisegna tutto coi dati veri, animando i
## passaggi tra una fase e l'altra. Si gioca normalmente: Spazio apre il Focus,
## Q E R F scelgono, il mouse mira, il clic conferma, Spazio chiude e parte la
## raffica. F1-F7 cambiano veste (Sigillo, Costellazione, Orologio,
## Costellazione nel Sigillo).
## Da riga di comando: -- --tour=<0-6> fa da solo un giro completo con quella
## veste (Focus, tre tecniche di cui due dello stesso mostro, raffica) e chiude.
## Scena: scenes/tests/test_focus_skins.tscn.

const KEYS: PackedStringArray = ["Q", "E", "R", "F"]

@export var time_system: TimeSystem
@export var squad: Squad
@export var wheel: TechniqueWheel
@export var aim_preview: AimPreview
@export var horde: Horde
@export var camera_rig: CameraRig
@export var hidden_layers: Array[CanvasLayer] = []
@export var skins: Array[FocusSkin] = []

var _direction: int = 0
var _tour: int = -1
# -- --real: nessuna veste di prova, si vede l'interfaccia vera del gioco
# (per registrare i passi della veste Elettrico con lo stesso giro).
var _real: bool = false
# La sequenza fotografata alla chiusura del Focus: la raffica la consuma, ma la
# presentazione e la raffica devono ancora vederla tutta.
var _sequence: Array = []
var _present_total: float = 1.0
var _was_focus: bool = false
var _cursor_screen: Vector2 = Vector2.ZERO


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--tour="):
			_tour = int(arg.substr(7))
		elif arg == "--real":
			_real = true
	_show_direction(-1 if _real else maxi(_tour, 0))
	_setup()


func _process(_delta: float) -> void:
	if _real:
		return
	for layer: CanvasLayer in hidden_layers:
		if layer != null:
			layer.visible = false
	if aim_preview != null:
		aim_preview._overlay.visible = false
		aim_preview._shapes.visible = false
	var current: Dictionary = _data()
	for skin: FocusSkin in skins:
		skin.data = current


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
		KEY_F4:
			_show_direction(3)
		KEY_F5:
			_show_direction(4)
		KEY_F6:
			_show_direction(5)
		KEY_F7:
			_show_direction(6)


func _show_direction(k: int) -> void:
	_direction = k
	for i: int in skins.size():
		skins[i].visible = i == k


func _setup() -> void:
	await _wait(0.5)
	horde.spawn(160)
	if _tour < 0:
		return
	await _wait(2.5)
	await _run_tour()
	get_tree().quit()


# Un giro completo, coi comandi veri.
func _run_tour() -> void:
	await _press(&"focus")
	await _wait(1.3)
	await _press(&"move_down")
	await _wait(0.5)
	await _press(&"move_up")
	await _wait(0.5)
	await _choose_and_aim(&"focus_technique_1", Vector2(3.2, -2.2))
	# Di nuovo lo stesso mostro, la sua seconda tecnica.
	await _press(&"pick_1")
	await _wait(0.8)
	await _choose_and_aim(&"focus_technique_2", Vector2(-2.5, -3.0))
	await _press(&"pick_3")
	await _wait(0.8)
	await _choose_and_aim(&"focus_technique_1", Vector2(2.5, -2.5))
	await _wait(0.4)
	await _press(&"focus")
	await _wait(6.5)


func _choose_and_aim(key: StringName, offset: Vector2) -> void:
	await _press(key)
	await _wait(0.7)
	if wheel._state != 2:
		return
	var monster: Vector2 = squad._world_positions[wheel._owner_slots[wheel._chosen]]
	var camera: Camera3D = get_viewport().get_camera_3d()
	var start: Vector2 = camera.unproject_position(Vector3(monster.x, 0.0, monster.y))
	var steps: int = 40
	for k: int in steps:
		var share: float = float(k + 1) / steps
		var goal: Vector2 = monster + offset * (share * share * (3.0 - 2.0 * share))
		_move_mouse(camera.unproject_position(Vector3(goal.x, 0.0, goal.y)))
		await get_tree().process_frame
	await _wait(0.6)
	await _press(&"focus_confirm")
	await _wait(0.9)


func _move_mouse(at: Vector2) -> void:
	_cursor_screen = at
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	aim_preview._input(motion)


# --- Dati per le vesti ------------------------------------------------------------

func _data() -> Dictionary:
	var monsters: Array = []
	for m: int in wheel._monsters.size():
		var info: MonsterData = wheel._monsters[m]
		var stage: int = squad._stage[m] if m < squad._stage.size() else 0
		var status: Array = wheel._monster_status(m)
		monsters.append({
			"name": wheel._names[m] if m < wheel._names.size() else info.display_name,
			"sprite": info.sprite_at(stage), "faces_right": _faces_right(info, stage),
			"color": info.primary_type.color if info.primary_type != null else Color.WHITE,
			"element": info.primary_type.display_name if info.primary_type != null else "",
			"status": status[0], "can": status[1], "queued": wheel._queued_count(m),
			"world": squad._world_positions[m] if m < squad._world_positions.size() else Vector2.ZERO,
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
				"color": wheel._techniques[slot].type.color, "element": wheel._techniques[slot].type.display_name, "cost": paid,
				"slot": slot, "at": _aimed_at(slot, owner)})
	var focus_on: bool = time_system.focus_active
	if focus_on:
		_sequence = queue
	var state: String = "idle"
	if time_system._cut_in_left > 0.0:
		state = "present"
	elif focus_on:
		state = "aim" if wheel._state == 2 else "menu"
	elif camera_rig._mode == CameraRig.Mode.BURST:
		state = "burst"
	if state == "present" and _was_focus:
		_present_total = maxf(time_system._cut_in_left, 0.01)
	_was_focus = focus_on
	var result: Dictionary = {
		"state": state, "monsters": monsters, "current": current, "rows": rows, "cursor": wheel._cursor,
		"queue": queue, "sequence": _sequence, "queue_size": squad.config.queue_size,
		"focus": time_system.focus, "focus_max": time_system.config.focus_max,
		"subject_world": monsters[current].world if current < monsters.size() else Vector2.ZERO,
		"present": 1.0 - time_system._cut_in_left / _present_total if state == "present" else 0.0,
		"cursor_screen": _cursor_screen,
	}
	if aim_preview._chosen != -1:
		var technique: TechniqueData = aim_preview._techniques[aim_preview._chosen]
		result["aim"] = {"technique": technique.display_name, "color": technique.type.color,
				"element": technique.type.display_name, "shape": technique.shape,
				"a": aim_preview._aim_a, "b": aim_preview._aim_b, "radius": technique.radius,
				"width": technique.width, "range": technique.attack_range,
				"info": TechniqueInfo.describe(technique), "cost": wheel._cost_of(aim_preview._chosen),
				"from": squad._world_positions[aim_preview._owner_slots[aim_preview._chosen]]}
	if state == "burst" and camera_rig._shot_index < camera_rig._shots.size():
		var index: int = camera_rig._shot_index
		var slot: int = camera_rig._shots[index]
		var owner: int = squad._technique_owner[slot]
		var points: PackedVector2Array = camera_rig._shot_points[index]
		result["burst"] = {"shot": index, "strike": camera_rig._strike, "windup": time_system._windup_left > 0.0,
				"monster": owner, "technique": squad._techniques[slot].display_name,
				"color": squad._techniques[slot].type.color, "at": points[0],
				"from": squad._world_positions[owner]}
	return result


# Dove è stata mirata una tecnica in coda (dalla camera, che se lo ricorda).
func _aimed_at(slot: int, owner: int) -> Vector2:
	if camera_rig._queued.has(slot):
		var points: PackedVector2Array = camera_rig._queued[slot]
		if not points.is_empty():
			return points[0]
	return squad._world_positions[owner] if owner < squad._world_positions.size() else Vector2.ZERO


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
