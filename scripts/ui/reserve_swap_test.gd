extends Node
## Scena di prova del cambio con la riserva, passo R4 (docs/PIANO_RISERVA.md):
## scenes/tests/test_reserve_swap.tscn. Apre la scena di gioco vera, mette due
## mostri in riserva (F8), ferisce la medusa e la cambia nel Focus coi tasti,
## come farebbe Davide: G apre "chi entra?", Q, E o il clic scelgono. Controlla
## costo, ricarica, coda, suono, e che la medusa ferita torni com'era.
## Con -- --quit-at-end si chiude da sola. Per guardare: -- --pose=row (la voce
## "Cambia") o --pose=swap (chi entra), con --shot=<file> per la foto.

const FIRE: TypeData = preload("res://data/types/fire.tres")

@onready var _squad: Squad = $Main/Squad
@onready var _reserve: ReserveSystem = $Main/Reserve
@onready var _health: MonsterHealth = $Main/MonsterHealth
@onready var _time: TimeSystem = $Main/TimeSystem
@onready var _wheel: TechniqueWheel = $Main/TechniqueWheel
@onready var _sounds: SoundSystem = $Main/Sounds

var _checks: int = 0
var _failures: int = 0
var _played: Array[SoundData] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await _frames(3)
	_health.set_process(false)
	_sounds.sound_played.connect(func(sound: SoundData, _pitch: float) -> void: _played.append(sound))
	for code: Key in [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER]:
		await _key(code)
	await _frames(5)
	await _key(KEY_SPACE)
	_check("con la riserva vuota la voce \"Cambia\" non c'è", _wheel.shown()["swap"] == "", _wheel.shown()["swap"])
	await _key(KEY_G)
	_check("e G non fa niente", _wheel.shown()["level"] == "techniques")
	await _key(KEY_SPACE)
	await _key(KEY_F8)
	await _key(KEY_F8)
	var pose: String = _option("--pose=")
	if pose != "":
		await _show_pose(pose)
		return
	await _check_swap()
	await _check_recharge()
	await _check_mouse()
	print("Cambio con la riserva: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _check_swap() -> void:
	var cost: float = _reserve.config.swap_focus_cost
	_check("il cambio costa 25 Focus e si ricarica in 20 s", is_equal_approx(cost, 25.0) and is_equal_approx(_reserve.config.swap_recharge_seconds, 20.0))
	_health.on_monster_struck(1, 40.0, FIRE, true)
	var hurt: float = _health.life_of(1)
	_time.on_focus_granted(1000.0)
	await _key(KEY_SPACE)
	await _key(KEY_2)
	_check("nel Focus, sotto le mosse c'è \"Cambia\"", _wheel.shown()["swap"].contains("25"), _wheel.shown()["swap"])
	# La medusa mette in coda una mossa: uscendo la perde, e il Focus torna.
	var slot: int = _slot_of(1)
	_squad.on_technique_confirmed(slot, _squad._world_positions[1], _squad._world_positions[1] + Vector2.RIGHT)
	await _key(KEY_2)
	var before: float = _time.focus
	var refund: float = _time.config.focus_cost_per_technique
	await _key(KEY_G)
	var shown: Dictionary = _wheel.shown()
	_check("G chiede chi entra: i due in riserva", shown["level"] == "swap" and shown["reserve"].size() == 2, str(shown["reserve"]))
	_check("con livello e vita di ognuno", shown["reserve"][0].contains("Liv. ") and shown["reserve"][0].contains("Vita "), str(shown["reserve"]))
	await _key(KEY_G)
	_check("G ancora torna alle mosse", _wheel.shown()["level"] == "techniques" and _wheel.shown()["monster"] == 1)
	await _key(KEY_G)
	_played.clear()
	var at: Vector2 = _squad._world_positions[1]
	await _key(KEY_E)
	_check("E sceglie il secondo: entra lui al posto 2", _reserve.field() == PackedInt32Array([0, 4, 2]) and _reserve.reserve() == PackedInt32Array([3, 1]), "%s %s" % [_reserve.field(), _reserve.reserve()])
	_check("compare dov'era lei", _squad._world_positions[4].distance_to(at) < 0.6)
	_check("la lista mostra le mosse di chi è entrato", _wheel.shown()["level"] == "techniques" and _wheel.shown()["monster"] == 4)
	_check("la coda è vuota", _squad._queue_slots.is_empty())
	_check("pagati 25 Focus, tornati quelli della mossa", absf(_time.focus - (before - cost + refund)) < 1.0, "%s, prima %s" % [_time.focus, before])
	_check("si sente il suono del cambio", _played.has(_sounds.config.monster_swap) and _sounds.config.monster_swap != null)
	_check("la medusa in riserva è ferita com'era", is_equal_approx(_health.life_of(1), hurt))


func _check_recharge() -> void:
	_check("subito dopo la voce dice i secondi", _wheel.shown()["swap"].contains("20 s"), _wheel.shown()["swap"])
	var focus: float = _time.focus
	await _key(KEY_G)
	_check("e non si apre", _wheel.shown()["level"] == "techniques")
	_reserve.on_swap_requested(4, 1)
	_check("neanche chiesto direttamente", _reserve.field() == PackedInt32Array([0, 4, 2]) and _time.focus >= focus)
	_reserve.advance(10.0)
	_check("a metà ricarica ancora no", _wheel.shown()["swap"].contains("10 s"), _wheel.shown()["swap"])
	_reserve.advance(10.0)
	_time.on_focus_granted(-_time.focus)
	_check("senza Focus dice quanto serve", _wheel.shown()["swap"].contains("serve 25"), _wheel.shown()["swap"])
	_reserve.on_swap_requested(4, 1)
	_check("e non si cambia", _reserve.field() == PackedInt32Array([0, 4, 2]))
	_time.on_focus_granted(1000.0)
	await _key(KEY_G)
	await _key(KEY_1)
	_check("scegliendo un altro mostro si torna alle mosse", _wheel.shown()["level"] == "techniques" and _wheel.shown()["monster"] == 0)


func _check_mouse() -> void:
	var hurt: float = _health.life_of(1)
	await _key(KEY_2)
	await _click(_wheel.sector_center(_wheel.shown()["sectors"].size()))
	_check("il clic sulla voce chiede chi entra", _wheel.shown()["level"] == "swap", _wheel.shown()["level"])
	await _click(_wheel.sector_center(1))
	_check("il clic sulla medusa la rimette in campo", _reserve.field() == PackedInt32Array([0, 1, 2]), str(_reserve.field()))
	_check("ferita com'era, con le sue mosse", is_equal_approx(_health.life_of(1), hurt) and _wheel.shown()["sectors"].size() == _squad.moves_of(1).size())
	await _key(KEY_SPACE)
	_check("la ricarica scorre col tempo di gioco", _reserve.swap_left() > 19.0)
	await get_tree().create_timer(1.0).timeout
	_check("e scende", _reserve.swap_left() < 19.6 and _reserve.swap_left() > 15.0, "%s" % _reserve.swap_left())


# --- Aiuti ------------------------------------------------------------------------

func _show_pose(pose: String) -> void:
	_health.on_monster_struck(1, 40.0, FIRE, true)
	_reserve.swap(1, 3)
	_time.on_focus_granted(1000.0)
	await _key(KEY_SPACE)
	await _key(KEY_1)
	if pose == "swap":
		await _key(KEY_G)
		await _key(KEY_S)
	else:
		for k: int in _wheel.shown()["sectors"].size():
			await _key(KEY_S)
	var shot: String = _option("--shot=")
	if shot != "":
		await get_tree().create_timer(1.5).timeout
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()


func _option(prefix: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.trim_prefix(prefix)
	return ""


func _slot_of(monster: int) -> int:
	return _squad._technique_owner.find(monster)


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if ok or detail == "" else " — " + detail])


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(3)


func _click(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		event.pressed = pressed
		get_viewport().push_input(event, true)
		await _frames(3)
