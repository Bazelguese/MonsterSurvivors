extends Node
## Il giro del Focus (2026-12-19): una partita di prova con 160 nemici in cui,
## con -- --tour, un giocatore finto fa da solo un giro completo coi comandi
## veri (apre il Focus, scorre la lista, tre tecniche di cui due dello stesso
## mostro, la mira col mouse, chiude e parte la raffica) e poi chiude. Serve a
## registrare i video dell'interfaccia (veste Elettrico); senza --tour si gioca
## normalmente. Viene dalla prova delle vesti, tolta quando Davide ha scelto.
## Scena: scenes/tests/test_focus_tour.tscn. Registrazione:
## xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --path . --resolution 1920x1080
##   --write-movie <cartella>/f.png --fixed-fps 30 res://scenes/tests/test_focus_tour.tscn -- --tour

@export var squad: Squad
@export var wheel: TechniqueWheel
@export var aim_preview: AimPreview
@export var horde: Horde

var _tour: bool = false


func _ready() -> void:
	_tour = OS.get_cmdline_user_args().has("--tour")
	_setup()


func _setup() -> void:
	await _wait(0.5)
	horde.spawn(160)
	if not _tour:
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


# Sceglie una tecnica e porta il mouse dal mostro al punto (offset nel mondo),
# poi conferma. Legge dalla lista e dalla squadra chi mira: è solo una prova.
func _choose_and_aim(key: StringName, offset: Vector2) -> void:
	await _press(key)
	await _wait(0.7)
	if wheel._state != 2:
		return
	var monster: Vector2 = squad._world_positions[wheel._owner_slots[wheel._chosen]]
	var camera: Camera3D = get_viewport().get_camera_3d()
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
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	aim_preview._input(motion)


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
