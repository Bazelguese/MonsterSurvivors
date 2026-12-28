extends Node
## Vetrina della Bardatura, la bestia da sella (passo BD1, docs/superpowers/specs/2026-12-28-bardatura-design.md),
## nella brughiera vera, col domatore in groppa. Si guarda e basta: nella partita non c'è ancora.
## 1-8 l'elemento che la riempie, 0 quella neutra; Tab lo stadio; P la posa; T il domatore sì o no; O l'ora del giorno;
## Q/E le si gira attorno; W/S più vicino o più lontano; Z/X più in alto o più in basso; H le scritte.
## Prove: -- --check --quit-at-end (con xvfb-run e --fixed-fps 60, per gli shader);
## -- --shots=<cartella> (--only=giro,stadi,gioco,ore, --signs=0,1); -- --tour=1 … 3 il giro automatico, da registrare con --write-movie.

const BARD: PackedScene = preload("res://scenes/bard_model.tscn")
const TAMER: PackedScene = preload("res://scenes/tamer_model.tscn")
const SIGNS: Array[BardSignData] = [
	preload("res://data/bard/neutral.tres"), preload("res://data/bard/fire.tres"), preload("res://data/bard/water.tres"), preload("res://data/bard/earth.tres"), preload("res://data/bard/nature.tres"),
	preload("res://data/bard/air.tres"), preload("res://data/bard/lightning.tres"), preload("res://data/bard/metal.tres"), preload("res://data/bard/corruption.tres")]
const POSES: Array[StringName] = [&"stand", &"stretched", &"gathered"]
const MOST: int = 4500
const TURN_SPEED: float = 80.0
const FOV: float = 36.0
## Le viste: distanza, inclinazione, giro (0 = da dietro), a che altezza guarda.
const FIRST: Vector4 = Vector4(6.4, 14.0, 128.0, 1.15)
const PLAY: Vector4 = Vector4(15.0, 45.0, 0.0, 0.9)

@onready var _game: Node = $Main
@onready var _draw: ZonesDraw = $Main/ZonesDraw
@onready var _day: ZonesDay = $Main/ZonesDay

var _bard: BardModel
var _tamer: TamerModel
var _camera: Camera3D
var _help: Label
var _on: int = 0
var _stage: int = 2
var _pose: int = 1
var _hour: int = 0
var _view: Vector4 = FIRST
var _automatic: bool = false
var _spot: Vector3
var _checks: int = 0
var _wrong: int = 0
var _errors: ScriptErrors = ScriptErrors.new()


func _enter_tree() -> void:
	OS.add_logger(_errors)
	($Main/SquadSelect as ZonesSquadSelect).offers = false


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_draw.code = "PROVA2"
	_draw.with_events = false
	_draw.with_storm = false
	_draw.with_quarter = false
	RenderingServer.render_loop_enabled = false
	await _frames(5)
	for code: int in [KEY_X, KEY_1, KEY_2, KEY_3, KEY_4, KEY_ENTER, KEY_ENTER, KEY_ENTER]:
		await _key(code as Key)
	await _frames(12)
	_empty_stage()
	_build()
	await _frames(3)
	RenderingServer.render_loop_enabled = true
	for option: String in OS.get_cmdline_user_args():
		if option == "--check":
			_check_all()
		elif option.begins_with("--shots="):
			_take_shots(option.get_slice("=", 1))
		elif option.begins_with("--tour="):
			_tour(int(option.get_slice("=", 1)))


# Della partita resta il luogo: niente squadra, orda, schermata e telecamera sua.
func _empty_stage() -> void:
	_spot = ($Main/Tamer as Node3D).global_position
	for node: Node in _game.get_children():
		if node is CanvasLayer:
			(node as CanvasLayer).visible = "2d" in String(node.name).to_lower()
		if node != _day and not node.name in [&"Moor", &"ZonesMoor", &"Arena"]:
			node.process_mode = Node.PROCESS_MODE_DISABLED
	for path: NodePath in [^"Tamer", ^"Squad", ^"Horde", ^"MonsterBars"] as Array[NodePath]:
		if _game.has_node(path) and _game.get_node(path) is Node3D:
			(_game.get_node(path) as Node3D).visible = false
	# Anche la pioggia del temporale, che sta più sotto.
	for layer: Node in _game.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = "2d" in String(layer.name).to_lower()
	for plants: Node in _game.find_children("*", "MultiMeshInstance3D", true, false):
		var many: MultiMesh = (plants as MultiMeshInstance3D).multimesh
		if many == null or many.transform_format != MultiMesh.TRANSFORM_3D:
			continue
		# I ciuffi attorno coprirebbero le zampe.
		for i: int in many.instance_count:
			var place: Transform3D = many.get_instance_transform(i)
			if Vector2(place.origin.x - _spot.x, place.origin.z - _spot.z).length() < 4.0:
				many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), place.origin + Vector3.DOWN * 5.0))


func _build() -> void:
	var terrain: TerrainData = ($Main/Tamer as Tamer).terrain
	_bard = BARD.instantiate() as BardModel
	add_child(_bard)
	_bard.global_position = _spot
	# Guarda a nord, come chi va avanti con W.
	_bard.rotation.y = PI
	_bard.set_terrain(terrain)
	_tamer = TAMER.instantiate() as TamerModel
	var config: TamerModelConfig = (_bard.config.light as TamerModelConfig).duplicate() as TamerModelConfig
	config.seated_size = _bard.config.rider_size
	_tamer.config = config
	# La sella si conta da dove sta chi la porta.
	var holder: Node3D = Node3D.new()
	add_child(holder)
	holder.global_position = _spot
	holder.add_child(_tamer)
	_tamer.set_terrain(terrain)
	_camera = Camera3D.new()
	_camera.fov = FOV
	add_child(_camera)
	_camera.make_current()
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_help = Label.new()
	_help.position = Vector2(28.0, 20.0)
	_help.add_theme_font_size_override(&"font_size", 24)
	_help.add_theme_constant_override(&"outline_size", 8)
	_help.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(_help)
	_show()
	_look()


func _show() -> void:
	_bard.wear(SIGNS[_on], _stage)
	_bard.pose(POSES[_pose])
	_bard.on_momentum_changed(0.0 if _pose == 0 else 1.0)
	# Il domatore galoppa se lei galoppa.
	var ahead: Vector3 = _bard.global_basis.z.normalized()
	_tamer.on_moved(Vector2(ahead.x, ahead.z) * (0.0 if _pose == 0 else 12.0))
	_seat()
	_help.text = "%s   stadio %d   posa: %s\n1-8 elemento   0 neutra   Tab stadio   P posa   T domatore   O ora   Q/E gira   W/S vicino   Z/X alto   H scritte" % [
		SIGNS[_on].title, _stage + 1, ["ferma", "allungata", "raccolta"][_pose]]


func _seat() -> void:
	_tamer.on_seat_changed(_bard.seat(), 1.0)


func _process(delta: float) -> void:
	if _bard == null:
		return
	if not _automatic:
		_view.z += (_held(KEY_E) - _held(KEY_Q)) * TURN_SPEED * delta
		_view.x = clampf(_view.x * (1.0 + (_held(KEY_S) - _held(KEY_W)) * delta), 2.0, 30.0)
		_view.y = clampf(_view.y + (_held(KEY_Z) - _held(KEY_X)) * 40.0 * delta, -4.0, 75.0)
	_seat()
	_look()


func _look() -> void:
	var tilt: float = deg_to_rad(_view.y)
	var turn: float = deg_to_rad(_view.z)
	var at: Vector3 = _spot + Vector3.UP * _view.w
	_camera.global_position = at + Vector3(sin(turn) * cos(tilt), sin(tilt), cos(turn) * cos(tilt)) * _view.x
	_camera.look_at(at)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if _bard == null or _automatic or key == null or not key.pressed or key.echo:
		return
	var code: Key = key.physical_keycode
	if code >= KEY_0 and code <= KEY_8:
		_on = code - KEY_0
	elif code == KEY_TAB:
		_stage = (_stage + 1) % 3
	elif code == KEY_P:
		_pose = (_pose + 1) % POSES.size()
	elif code == KEY_T:
		_tamer.visible = not _tamer.visible
	elif code == KEY_O:
		_set_hour((_hour + 1) % 3)
	elif code == KEY_H:
		_help.visible = not _help.visible
	else:
		return
	_show()


func _set_hour(hour: int) -> void:
	_hour = hour
	var config: ZonesConfig = _day.config
	_day._ahead = 0.0 if hour == 0 else config.hours[hour].from + config.hour_seconds


# --- Le prove ------------------------------------------------------------------------------------

func _check_all() -> void:
	_automatic = true
	# Qui si guardano numeri: si disegna solo quando servono i colori.
	RenderingServer.render_loop_enabled = false
	for k: int in SIGNS.size():
		_on = k
		var tails: PackedFloat32Array = PackedFloat32Array()
		for stage: int in 3:
			_stage = stage
			_show()
			await _frames(1)
			tails.append(_bard.tail_length())
		var title: String = SIGNS[k].title
		_check("%s: un segno solo addosso, e il conto dei triangoli" % title, _bard.signs_worn() == 1 and _bard.triangles() <= MOST, "%d" % _bard.triangles())
		_check("%s: cresce con lo stadio" % title, tails[0] < tails[1] - 0.05 and tails[1] < tails[2] - 0.05, "%.2f %.2f %.2f" % [tails[0], tails[1], tails[2]])
		_check("%s: è l'elemento giusto" % title, SIGNS[k].light.size() == 5 and (SIGNS[k].element == null if k == 0 else SIGNS[k].element != null and SIGNS[k].element.display_name == title))
	# Il domatore sta sulla sella e guarda dove guarda lei, da ogni parte e in ogni posa.
	var off: float = 0.0
	var turned: float = 0.0
	for pose: int in POSES.size():
		_pose = pose
		for way: int in 8:
			_bard.rotation.y = TAU * way / 8.0
			_show()
			await _frames(22)
			var seat: Transform3D = _bard.seat()
			var bottom: Vector3 = _tamer.position + _tamer._model.global_basis.y.normalized() * _tamer.config.seated_hips * _tamer.config.seated_size
			off = maxf(off, bottom.distance_to(seat.origin))
			turned = maxf(turned, absf(rad_to_deg(angle_difference(_tamer.rotation.y, _bard.rotation.y))))
	# Ogni elemento del gioco ha il suo segno, e uno solo.
	var elements: int = 0
	for file: String in DirAccess.get_files_at("res://data/types"):
		var kind: TypeData = load("res://data/types/" + file.trim_suffix(".remap")) as TypeData
		if kind != null:
			elements += 1
			_check("un segno solo per %s" % kind.display_name, SIGNS.filter(func(one: BardSignData) -> bool: return one.element == kind).size() == 1)
	_check("e non ce n'è di troppo", elements == SIGNS.size() - 1, "%d elementi" % elements)
	_check("il domatore sta sulla sella", off < 0.08, "al più a %.3f" % off)
	_check("e guarda dove guarda lei", turned < 1.0, "%.1f gradi" % turned)
	_bard.rotation.y = PI
	RenderingServer.render_loop_enabled = true
	# La luce si muove col tempo del gioco, e in Focus si ferma con lui.
	_bard.on_sim_speed_changed(0.0)
	await _frames(2)
	var stopped: float = _bard._seconds
	await _frames(10)
	_check("a gioco fermo la luce sta ferma", _bard._seconds == stopped)
	_bard.on_sim_speed_changed(1.0)
	await _check_light()
	OS.remove_logger(_errors)
	_check("nessun errore in tutta la prova, di script o del motore", _errors.count == 0 and _errors.engine == 0, _errors.told_all())
	print("BARDATURA: %d controlli, %d sbagliati" % [_checks, _wrong])
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _wrong > 0 else 0)


# Con lo schermo: ogni elemento ha davvero il suo colore, visto da dietro e dall'alto come giocando.
func _check_light() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_view = Vector4(7.0, 40.0, 0.0, 1.0)
	_tamer.visible = false
	_pose = 0
	_stage = 2
	var hues: Array[Color] = []
	for k: int in SIGNS.size():
		_on = k
		_show()
		await _frames(2)
		await RenderingServer.frame_post_draw
		var image: Image = get_viewport().get_texture().get_image()
		var sum: Vector3 = Vector3.ZERO
		var count: int = 0
		var size: Vector2i = image.get_size()
		for y: int in range(size.y / 4, size.y * 3 / 4, 3):
			for x: int in range(size.x * 2 / 5, size.x * 3 / 5, 3):
				var c: Color = image.get_pixel(x, y)
				if c.v > 0.5:
					sum += Vector3(c.r, c.g, c.b)
					count += 1
		var mean: Color = Color(sum.x, sum.y, sum.z) / maxf(count, 1.0)
		hues.append(mean)
		_check("%s: da dietro si vede acceso" % SIGNS[k].title, count > 250, "%d punti" % count)
	var closest: float = INF
	var pair: String = ""
	for a: int in hues.size():
		for b: int in range(a + 1, hues.size()):
			var gap: float = Vector3(hues[a].r - hues[b].r, hues[a].g - hues[b].g, hues[a].b - hues[b].b).length()
			if gap < closest:
				closest = gap
				pair = "%s e %s" % [SIGNS[a].title, SIGNS[b].title]
	_check("nessuna coppia ha lo stesso colore", closest > 0.12, "%.2f fra %s" % [closest, pair])


func _check(what: String, good: bool, detail: String = "") -> void:
	_checks += 1
	if not good:
		_wrong += 1
	print("%s %s%s" % ["ok  " if good else "[NO]", what, "" if detail.is_empty() else " (%s)" % detail])


# --- Foto e giro -----------------------------------------------------------------------------------

func _take_shots(folder: String) -> void:
	_automatic = true
	_help.visible = false
	var only: PackedStringArray = PackedStringArray()
	var signs: PackedInt32Array = PackedInt32Array(range(SIGNS.size()))
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--only="):
			only = option.get_slice("=", 1).split(",")
		elif option.begins_with("--signs="):
			signs = PackedInt32Array(Array(option.get_slice("=", 1).split(",")).map(func(q: String) -> int: return int(q)))
	DirAccess.make_dir_recursive_absolute(folder)
	for k: int in signs:
		_on = k
		var id: String = SIGNS[k].resource_path.get_file().get_basename()
		if only.is_empty() or "giro" in only:
			_pose = 1
			_stage = 2
			for turn: int in [128, 90, 0, 40, 180]:
				await _photo("%s/giro_%s_%d.png" % [folder, id, turn], Vector4(6.4, 14.0 if turn > 45 else 32.0, turn, 1.15))
			_pose = 0
			await _photo("%s/giro_%s_ferma.png" % [folder, id], FIRST)
		if "stadi" in only:
			_pose = 1
			for stage: int in 3:
				_stage = stage
				await _photo("%s/stadio_%s_%d.png" % [folder, id, stage], Vector4(6.4, 24.0, 52.0, 1.15))
			_stage = 2
		if "gioco" in only:
			_pose = 1
			for tilt: int in [20, 45, 70]:
				await _photo("%s/gioco_%s_%d.png" % [folder, id, tilt], Vector4(PLAY.x, tilt, PLAY.z, PLAY.w))
		if "ore" in only:
			_pose = 1
			for hour: int in 3:
				_set_hour(hour)
				await _frames(3)
				await _photo("%s/ora_%s_%d.png" % [folder, id, hour], Vector4(8.0, 30.0, 35.0, 1.1))
			_set_hour(0)
	get_tree().quit()


func _photo(path: String, view: Vector4) -> void:
	_view = view
	_show()
	RenderingServer.render_loop_enabled = false
	await _frames(20)
	RenderingServer.render_loop_enabled = true
	for n: int in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)


# Tre per pezzo: per ognuno un giro intero, crescendo.
func _tour(part: int) -> void:
	_automatic = true
	_help.position = Vector2(60.0, 50.0)
	_help.add_theme_font_size_override(&"font_size", 46)
	for k: int in range((part - 1) * 3, part * 3):
		_on = k
		for f: int in 180:
			var s: float = f / 180.0
			_stage = mini(int(s * 6.0), 2)
			_pose = 0 if s < 0.12 else 1
			_view = Vector4(6.6, 16.0 + 16.0 * sin(s * PI), 150.0 - 300.0 * smoothstep(0.0, 1.0, s), 1.2)
			if f % 6 == 0:
				_show()
			_help.text = SIGNS[k].title
			await get_tree().process_frame
	get_tree().quit()


func _held(key: Key) -> float:
	return float(Input.is_physical_key_pressed(key))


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
