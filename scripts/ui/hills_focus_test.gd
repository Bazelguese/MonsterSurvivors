extends Node
## Controlli del passo C7 di docs/PIANO_RILIEVO.md, sulla partita intera con le
## colline: scenes/tests/test_terrain_focus.tscn. Il punto mirato deve stare
## sotto il cursore anche sul pendio, da ogni lato della collina; poi due
## mosse in coda e la raffica.
## Con -- --quit-at-end si chiude da sola; --shots=<cartella> salva le schermate.

const START_KEYS: Array[Key] = [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER]
## Pixel d'errore ammessi fra il cursore e il punto mirato.
const NEAR_PIXELS: float = 1.5

@onready var _tamer: Tamer = $Main/Tamer
@onready var _squad: Squad = $Main/Squad
@onready var _wheel: TechniqueWheel = $Main/TechniqueWheel
@onready var _aim: AimPreview = $Main/AimPreview
@onready var _map: Node = $Main/Minimap
@onready var _stars: FocusConstellation = $Main/FocusConstellation
@onready var _time: Node = $Main/TimeSystem
@onready var _terrain: TerrainData = _tamer.terrain

var _checks: int = 0
var _failures: int = 0
var _hold: Vector2 = Vector2.INF
# La quota più alta mirata con l'ultima tecnica, e se una ha mirato in alto.
var _highest: float = 0.0
var _uphill: bool = false


func _ready() -> void:
	process_priority = -200
	_run.call_deferred()


func _process(_delta: float) -> void:
	if _hold == Vector2.INF:
		return
	_tamer.global_position = TerrainData.ground(_terrain, _hold)
	_tamer._stand_on_ground()
	_tamer.position_changed.emit(_tamer.global_position)


func _run() -> void:
	await _frames(5)
	for code: Key in START_KEYS:
		await _key(code)
	await _frames(10)
	var hill: Vector4 = _terrain.hills[0]
	for other: Vector4 in _terrain.hills:
		if other.w / other.z > hill.w / hill.z:
			hill = other
	var top: Vector2 = Vector2(hill.x, hill.y)
	# Sotto la collina, che sale davanti alla camera.
	_hold = top + Vector2(0.0, hill.z * 0.55)
	await _frames(90)
	_sight()
	_radar()
	await _aiming()
	await _burst()
	print("%d controlli, %d falliti" % [_checks, _failures])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(1 if _failures > 0 else 0)


# Tanti punti dello schermo: lo sguardo tocca il terreno proprio lì, e prima
# non lo attraversa.
func _sight() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var view: Vector2 = get_viewport().get_visible_rect().size
	var off: float = 0.0
	var hidden: int = 0
	var high: int = 0
	for i: int in 24:
		for j: int in 14:
			var pixel: Vector2 = Vector2((i + 0.5) / 24.0, (j + 0.5) / 14.0) * view
			var origin: Vector3 = camera.project_ray_origin(pixel)
			var way: Vector3 = camera.project_ray_normal(pixel)
			if way.y > -0.05:
				continue
			var spot: Vector3 = TerrainData.ground(_terrain, TerrainData.seen(_terrain, origin, way))
			off = maxf(off, camera.unproject_position(spot).distance_to(pixel))
			if spot.y > 0.5:
				high += 1
			for n: int in 200:
				var middle: Vector3 = origin.lerp(spot, n / 200.0)
				if middle.y < _terrain.height_at(Vector2(middle.x, middle.z)) - 0.05:
					hidden += 1
					break
	_check("il punto trovato sta sotto il cursore", off < NEAR_PIXELS and high > 20, "sbaglia %.2f pixel; %d punti in alto" % [off, high])
	_check("e niente lo copre", hidden == 0, str(hidden))


func _radar() -> void:
	var corners: PackedVector2Array = _map._camera_view()
	var camera: Camera3D = get_viewport().get_camera_3d()
	var view: Vector2 = get_viewport().get_visible_rect().size
	var off: float = 0.0
	var k: int = 0
	for corner: Vector2 in [Vector2.ZERO, Vector2(view.x, 0.0), view, Vector2(0.0, view.y)]:
		if k < corners.size():
			var spot: Vector2 = corners[k] / _map._scale() + _map._tamer
			off = maxf(off, camera.unproject_position(TerrainData.ground(_terrain, spot)).distance_to(corner) / view.y)
		k += 1
	_check("il radar mostra il pezzo inquadrato", corners.size() == 4 and off < 0.05, "%d angoli, sbaglia %.3f" % [corners.size(), off])


func _aiming() -> void:
	# Pochi nemici e appena arrivati: i mostri restano vicini, sulla collina.
	$Main/Horde.spawn(20)
	await _frames(5)
	await _press(&"focus")
	await _wait(1.3)
	var names: Array[String] = ["linea", "cerchio", "cono"]
	# Il cerchio del terzo mostro, la linea del primo, il cono del secondo.
	for turn: Vector2i in [Vector2i(2, 1), Vector2i(0, 1), Vector2i(1, 0)]:
		var m: int = turn.x
		var t: int = turn.y
		await _press(StringName("pick_%d" % (m + 1)))
		await _wait(0.5)
		await _press(StringName("focus_technique_%d" % (t + 1)))
		await _wait(0.5)
		if _wheel._state != 2 or _wheel._chosen < 0:
			continue
		var technique: TechniqueData = _wheel._techniques[_wheel._chosen]
		var off: float = await _aim_around(technique, _squad._world_positions[_wheel._owner_slots[_wheel._chosen]])
		var title: String = names[technique.shape] if technique.shape < names.size() else str(technique.shape)
		_check("%s: la mira segue il cursore" % technique.display_name, off < NEAR_PIXELS, "%s, sbaglia %.2f pixel, quota %.1f" % [title, off, _highest])
		_uphill = _uphill or _highest > 0.8
		await _wait(0.7)
		await _shot("mira_%d%d" % [m + 1, t + 1])
		await _press(&"focus_confirm")
		await _wait(0.6)
	_check("almeno una mira arriva in alto", _uphill)
	await _wait(0.5)
	var worst: float = 0.0
	var camera: Camera3D = get_viewport().get_camera_3d()
	for star: Dictionary in _stars._stars:
		# Quelle dietro la camera non si disegnano.
		if camera.is_position_behind(TerrainData.ground(_terrain, star.at, FocusConstellation.STAR_HEIGHT)):
			continue
		worst = maxf(worst, _stars._screen(camera, star.at).distance_to(camera.unproject_position(TerrainData.ground(_terrain, star.at, FocusConstellation.STAR_HEIGHT))))
	_check("le stelle della coda stanno sul pendio", _stars._stars.size() == 3 and worst < NEAR_PIXELS, "%d stelle, %.2f" % [_stars._stars.size(), worst])
	await _shot("coda")


# Gira il cursore tutto attorno al mostro, anche verso la cima. Per i cerchi il
# centro deve stare sotto il cursore; per linee e coni la direzione.
func _aim_around(technique: TechniqueData, monster: Vector2) -> float:
	var worst: float = 0.0
	_highest = 0.0
	for k: int in 13:
		# L'ultimo giro finisce verso la cima, per la schermata.
		var goal: Vector2 = monster + Vector2.from_angle(TAU * k / 12.0 - PI * 0.35) * technique.attack_range * 0.7
		var camera: Camera3D = get_viewport().get_camera_3d()
		var pixel: Vector2 = camera.unproject_position(TerrainData.ground(_terrain, goal))
		_move_mouse(pixel)
		await _frames(2)
		camera = get_viewport().get_camera_3d()
		var cursor: Vector2 = _aim._cursor_on_ground()
		worst = maxf(worst, camera.unproject_position(TerrainData.ground(_terrain, cursor)).distance_to(pixel))
		_highest = maxf(_highest, _terrain.height_at(cursor))
		if technique.shape == TechniqueData.Shape.CIRCLE and cursor.distance_to(monster) < technique.attack_range:
			worst = maxf(worst, camera.unproject_position(TerrainData.ground(_terrain, _aim._aim_a)).distance_to(pixel))
	return worst


func _burst() -> void:
	await _press(&"focus")
	for k: int in 6:
		await _wait(0.45)
		await _shot("raffica_%d" % k)
	_check("la raffica è partita", _stars._stars.size() < 6, "%d stelle rimaste" % _stars._stars.size())


# --- Aiuti ----------------------------------------------------------------------

func _move_mouse(at: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	_aim._input(motion)


func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(1)


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s (%s)" % ["ok" if ok else "NO", what, detail])


func _shot(title: String) -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(arg.get_slice("=", 1).path_join(title + ".png"))


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)
