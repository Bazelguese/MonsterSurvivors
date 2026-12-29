extends Node
## Prova della sella (scenes/tests/test_saddle.tscn): nella brughiera vera il domatore cavalca gli otto
## mostri nei tre stadi, e si guarda che stia seduto sul loro dorso.
## Il punto d'appoggio, il verso e le gambe si controllano per ogni stadio, da ogni parte.
## Dopo --: --half=0|1 quattro mostri alla volta (da lanciare insieme), --only=0,1 solo quelli della metà,
## --quit-at-end; con lo schermo finto --shots=<cartella> salva un foglio per mostro (righe = stadi;
## colonne = verso destra, sinistra, su, giù, in diagonale, fermo), --near da vicino. Si lancia con --fixed-fps 60.

const WAYS: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN, Vector2(1, -1), Vector2.ZERO]
const CUT: int = 250

@onready var _game: Node = $Main
@onready var _tamer: Tamer = $Main/Tamer
@onready var _squad: Squad = $Main/Squad
@onready var _ride: ZonesRide = $Main/ZonesRide
@onready var _draw: ZonesDraw = $Main/ZonesDraw

var _half: int = 0
var _only: PackedStringArray = PackedStringArray()
var _shots: String = ""
var _near: bool = "--near" in OS.get_cmdline_user_args()
var _checks: int = 0
var _wrong: int = 0
var _stops: int = 0
var _errors: ScriptErrors = ScriptErrors.new()


func _enter_tree() -> void:
	OS.add_logger(_errors)
	($Main/SquadSelect as ZonesSquadSelect).offers = false
	# Qui si guarda la sella sul disegno del mostro, quella di prima (F5) e della Terra intatta: la Bardatura ha la sua prova.
	($Main/ZonesBard as ZonesBard).model_scene = null


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--half="):
			_half = int(arg.trim_prefix("--half="))
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",")
		elif arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
	_run.call_deferred()


func _run() -> void:
	_draw.code = "PROVA2"
	_draw.with_events = false
	_draw.with_storm = false
	_draw.with_quarter = false
	# Con lo schermo finto disegnare è lento: si disegna solo quando si fotografa (_photo).
	RenderingServer.render_loop_enabled = false
	await _frames(5)
	# Quattro del roster alla volta; se in fondo ne mancano, la squadra si riempie coi primi.
	var select: SquadSelect = $Main/SquadSelect as SquadSelect
	var count: int = select.roster.monsters.size()
	await _key(KEY_X)
	while select.step_now() != FirstState.Step.WHO:
		await _key(KEY_ESCAPE)
	for k: int in 4:
		var index: int = (_half * 4 + k) % count
		while select.current_monster() != index:
			await _key(KEY_D)
		await _key(KEY_ENTER)
	for n: int in 3:
		await _key(KEY_ENTER)
	await _frames(20)
	# Nessuno combatte: un livello aprirebbe la scelta delle carte, che ferma il gioco.
	for fired: Signal in [_squad.base_attack_fired, _squad.base_area_attack_fired] as Array[Signal]:
		for link: Dictionary in fired.get_connections():
			fired.disconnect(link["callable"])
	for monster: int in mini(4, count - _half * 4):
		if _only.is_empty() or str(monster) in _only:
			await _try(monster)
	OS.remove_logger(_errors)
	_check("il gioco non si è mai fermato", _stops == 0, "%d volte" % _stops)
	_check("nessun errore in tutta la prova, di script o del motore", _errors.count == 0 and _errors.engine == 0, _errors.told_all())
	print("SELLA: %d controlli, %d sbagliati" % [_checks, _wrong])
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _wrong > 0 else 0)


func _try(monster: int) -> void:
	var sheet: Image = Image.create(CUT * 2 * WAYS.size(), CUT * 2 * 3, false, Image.FORMAT_RGB8)
	for stage: int in 3:
		if stage > 0:
			_squad.set_stage(monster, stage)
		var worst: float = 0.0
		var turned: float = 0.0
		var sits: bool = true
		if not _squad.monsters[monster].stages[stage].can_carry:
			# Un bozzolo: chi preme il suo tasto resta a piedi.
			_ride._choose(monster)
			await _frames(4)
			_check("%s, stadio %d: non si cavalca" % [_squad.monsters[monster].display_name, stage + 1], _tamer.seat_height() == 0.0)
			continue
		_ride._mount(monster)
		for k: int in WAYS.size():
			_go(WAYS[k])
			await _frames(34)
			_stops += int(_tamer._sim_speed == 0.0)
			var seat: Transform3D = _squad._saddle_of(monster)
			var model: TamerModel = _tamer._model
			var bottom: Vector3 = model.position + model._model.global_basis.y.normalized() * model.config.seated_hips * model.config.seated_size
			worst = maxf(worst, bottom.distance_to(seat.origin))
			var side: float = 1.0 if _squad._view_sprites[monster].flip_h != _squad._faces_right(monster) else -1.0
			turned = maxf(turned, absf(rad_to_deg(angle_difference(model.rotation.y, atan2(seat.basis.x.x * side, seat.basis.x.z * side)))))
			sits = sits and model.current_movement() == (TamerModel.SADDLED if WAYS[k] == Vector2.ZERO else TamerModel.RIDE)
			await _photo(sheet, Vector2i(k, stage))
			_go(Vector2.ZERO)
		_ride.dismount()
		var who: String = "%s, stadio %d" % [_squad.monsters[monster].display_name, stage + 1]
		_check("%s: il punto della sella è segnato" % who, _squad.monsters[monster].stages[stage].saddle_point != Vector2.ZERO)
		_check("%s: poggia sul dorso in ogni verso" % who, worst < 0.12, "al più a %.2f" % worst)
		_check("%s: guarda dove guarda il mostro" % who, turned <= _tamer._model.config.seated_turn + 1.0, "%.0f gradi" % turned)
		_check("%s: al galoppo e da fermo la sua posa" % who, sits)
		_check("%s: sceso, torna in piedi" % who, _tamer.seat_height() == 0.0 and _tamer._model.position == Vector3.ZERO)
	if not _shots.is_empty():
		DirAccess.make_dir_recursive_absolute(_shots)
		sheet.save_png("%s/%s.png" % [_shots, _squad.monsters[monster].resource_path.get_file().get_basename()])


# --- Attrezzi ------------------------------------------------------------------------------

func _go(way: Vector2) -> void:
	for pair: Array in [[&"move_right", way.x > 0.0], [&"move_left", way.x < 0.0], [&"move_down", way.y > 0.0], [&"move_up", way.y < 0.0]]:
		if pair[1]:
			Input.action_press(pair[0])
		else:
			Input.action_release(pair[0])


func _photo(sheet: Image, at: Vector2i) -> void:
	if _shots.is_empty():
		return
	for plants: Node in ($Main/Moor as Node).find_children("*", "MultiMeshInstance3D", true, false):
		(plants as MultiMeshInstance3D).visible = false
	var game_view: Camera3D = get_viewport().get_camera_3d()
	var look: Camera3D = Camera3D.new()
	if _near:
		add_child(look)
		look.global_basis = game_view.global_basis
		look.global_position = _tamer.global_position + Vector3.UP * 0.8 + game_view.global_basis.z * 5.0
		look.fov = 35.0
		look.make_current()
	RenderingServer.render_loop_enabled = true
	for n: int in 2:
		await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	image.convert(Image.FORMAT_RGB8)
	var size: int = image.get_height() if _near else CUT
	var middle: Vector2 = Vector2(image.get_size()) * 0.5 if _near else get_viewport().get_camera_3d().unproject_position(_tamer.global_position + Vector3.UP * 0.8) * Vector2(image.get_size()) / get_viewport().get_visible_rect().size
	var cut: Image = image.get_region(Rect2i(Vector2i(middle) - Vector2i.ONE * size / 2, Vector2i.ONE * size))
	look.queue_free()
	game_view.make_current()
	cut.resize(CUT * 2, CUT * 2, Image.INTERPOLATE_NEAREST)
	sheet.blit_rect(cut, Rect2i(Vector2i.ZERO, cut.get_size()), at * CUT * 2)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _check(what: String, good: bool, detail: String = "") -> void:
	_checks += 1
	if not good:
		_wrong += 1
	print("%s %s%s" % ["ok  " if good else "[NO]", what, "" if detail.is_empty() else " (%s)" % detail])
