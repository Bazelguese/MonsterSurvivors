extends Node
## Giro delle schermate (2026-12-19, veste Elettrico, passi U): una partita di
## prova in cui, con -- --tour, un giocatore finto fa salire di livello la
## squadra più volte e sceglie le carte coi tasti, così si vedono le carte del
## level-up e, se esce una mossa nuova, la schermata della mossa da imparare.
## Serve a registrare i video delle schermate; senza --tour si gioca normalmente
## (L sale di livello). Scena: scenes/tests/test_ui_screens.tscn.

@export var horde: Horde


func _ready() -> void:
	if OS.get_cmdline_user_args().has("--tour"):
		_tour()


func _tour() -> void:
	await _wait(0.5)
	if horde != null:
		horde.spawn(80)
	await _wait(1.5)
	for k: int in 4:
		await _press(&"debug_level_up")
		await _wait(1.8)
		# Le schermate di scelta ascoltano i tasti veri, non le azioni.
		await _key(KEY_1 + k % 3)
		await _wait(1.8)
		# Se si è aperta la mossa da imparare: prima scelta.
		await _key(KEY_1)
		await _wait(1.2)
	get_tree().quit()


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


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
