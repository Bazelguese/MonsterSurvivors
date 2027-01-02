extends Node
## La Costa dei fiori di giorno, per il trailer. --take=friend|walk|ride --stills=cartella --every=N
@onready var _wilds: WildsVisit = $Wilds
@onready var _tamer: Tamer = $Wilds/Tamer
@onready var _rig: CameraRig = $Wilds/CameraRig
@onready var _squad: Squad = $Wilds/Squad
@onready var _ride: ZonesRide = $Wilds/Ride
var _view_: Callable = Callable()
var _tt: float = 0.0
var _pics: String = ""
var _step_: int = 15
var _nn: int = 0
var _from: int = 0
var _snapping: bool = true
var _what: String = ""
var _hold: bool = false
var _lone: bool = false

func _ready() -> void:
	process_priority = -2000
	_run.call_deferred()

func _opt(n: String, d: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n):
			return a.get_slice("=", 1)
	return d

func g(p: Vector2, up: float = 0.0) -> Vector3:
	return TerrainData.ground(_tamer.terrain, p, up)

func ease_(a: float, b: float, t: float, all: float) -> float:
	return lerpf(a, b, smoothstep(0.0, 1.0, clampf(t / all, 0.0, 1.0)))

func _process(delta: float) -> void:
	for name_: String in ["Ui", "Fps", "Paper"]:
		var node: Node = _wilds.get_node_or_null(name_)
		if node is CanvasLayer:
			(node as CanvasLayer).visible = false
	for view: Node3D in _squad._views:
		(view.get_node("Halo") as Node3D).visible = false
	if _lone:
		for k: int in _squad._views.size():
			_squad._views[k].visible = k == 0
		_tamer._body.visible = false
	if _view_.is_valid():
		var a: Array = _view_.call(_tt)
		_rig.on_directed(a[0], a[1], a[2], a[3], a[4], a[5] if a.size() > 5 else 0.0)
	_tt += delta

func _frames(n: int) -> void:
	for k: int in n:
		await get_tree().process_frame

func press(action: StringName) -> void:
	for down: bool in [true, false]:
		var e: InputEventAction = InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame

func _snap() -> void:
	while _snapping:
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [_pics, _what, _nn], 0.85)
		_nn += 1
		RenderingServer.render_loop_enabled = false
		await _frames(_step_)

func _on() -> void:
	_from = Engine.get_process_frames()
	_tt = 0.0
	if _pics.is_empty():
		RenderingServer.render_loop_enabled = true
	else:
		_snap.call_deferred()

func _off() -> void:
	_snapping = false
	print("TAGLIO ", _what, " ", _from + 2, " ", Engine.get_process_frames())
	RenderingServer.render_loop_enabled = false

func _run() -> void:
	RenderingServer.render_loop_enabled = false
	_what = _opt("take", "walk")
	_pics = _opt("stills", "")
	_step_ = int(_opt("every", "30"))
	var team: Array[MonsterData] = []
	for n: String in _opt("team", "furetto,medusa,colibri").split(","):
		for f: String in DirAccess.get_files_at("res://data/monsters"):
			if f.begins_with(n) and f.ends_with(".tres"):
				team.append(load("res://data/monsters/" + f))
				break
	_wilds.team = team
	_wilds.squad_ready.emit(team)
	await _frames(20)
	var p: PackedStringArray = _opt("at", "-537,668").split(",")
	var c: Vector2 = Vector2(float(p[0]), float(p[1]))
	var way: float = float(_opt("way", "0"))
	_tamer.on_start_drawn(c)
	_rig.on_released(way, true)
	await _frames(100)
	if _what == "friend":
		_lone = true
		var side: Vector2 = Vector2.UP.rotated(deg_to_rad(way))
		_view_ = func(t: float) -> Array:
			var m: Vector3 = _squad._views[0].global_position
			var q: Vector2 = Vector2(m.x, m.z)
			return [g(q, float(_opt("lift", "0.55"))), 7.0, way + ease_(-6.0, 6.0, t, 6.0), float(_opt("far", "4.6")), 34.0]
		await _frames(60)
		_on()
		await _frames(300)
	elif _what == "ride":
		await press(&"pick_1")
		await _frames(140)
		_view_ = func(t: float) -> Array:
			return [g(_tamer.position_2d() if _tamer.has_method("position_2d") else Vector2(_tamer.position.x, _tamer.position.z), 1.2), 6.0, way + float(_opt("side", "70")) + ease_(-12.0, 12.0, t, 5.0), 7.5, 36.0]
		Input.action_press(&"move_up")
		await _frames(100)
		_on()
		await _frames(300)
	else:
		_view_ = func(t: float) -> Array:
			return [g(Vector2(_tamer.position.x, _tamer.position.z), 1.1), 5.0, way + float(_opt("side", "0")) + ease_(-10.0, 10.0, t, 6.0), ease_(7.0, 5.4, t, 6.0), 36.0]
		Input.action_press(&"move_up")
		await _frames(100)
		_on()
		await _frames(360)
	_off()
	print("TRAILER fine")
	get_tree().quit()
