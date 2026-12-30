extends Node
## L'hub nel trailer: --take=nome, telecamera a punti (tempo, occhio, mira, lente, rollio) fra cui si passa morbidi.
@onready var _hub: HubVisit = $Hub
const TAKES: Dictionary = {
	"conca": {"in": false, "night": false, "at": Vector2(0.15, 13.6), "way": 0.0, "walk": [0.0, 9.0], "push": 0.42, "secs": 7.0, "wait": 40,
		"cam": [[0.0, Vector3(1.9, 1.35, 17.0), Vector3(-0.2, 1.7, 8.0), 34.0, 0.0], [7.0, Vector3(1.2, 2.3, 14.6), Vector3(-0.1, 3.0, 0.0), 40.0, 0.0]]},
	"creature": {"in": false, "night": false, "at": Vector2(0.15, 9.0), "way": 0.0, "walk": [9.0, 9.0], "secs": 5.0, "wait": 60,
		"cam": [[0.0, Vector3(-1.2, 0.7, 12.6), Vector3(-4.0, 0.9, 7.0), 30.0, 0.0], [5.0, Vector3(0.6, 0.8, 12.2), Vector3(-3.4, 1.0, 6.0), 30.0, 0.0]]},
	"notte": {"in": false, "night": true, "at": Vector2(0.15, 9.5), "way": 0.0, "walk": [0.0, 9.0], "secs": 6.0, "wait": 40,
		"cam": [[0.0, Vector3(5.0, 1.0, 12.0), Vector3(-1.5, 3.2, 0.0), 42.0, 0.0], [6.0, Vector3(3.4, 1.3, 9.6), Vector3(-1.0, 3.6, 0.0), 40.0, 0.0]]},
	"porta": {"in": false, "night": true, "at": Vector2(0.0, 5.2), "way": 0.0, "walk": [0.0, 1.9], "secs": 4.0, "wait": 40,
		"cam": [[0.0, Vector3(0.9, 1.5, 8.2), Vector3(-0.1, 1.6, 0.5), 38.0, 0.0], [4.0, Vector3(0.3, 1.5, 4.8), Vector3(-0.1, 1.5, 0.5), 38.0, 0.0]]},
	"corte": {"in": true, "at": Vector2(0.5, 2.0), "way": 0.0, "walk": [2.6, 5.5], "push": 0.4, "secs": 7.0, "wait": 60,
		"cam": [[0.0, Vector3(0.3, 7.2, 1.9), Vector3(0.3, 0.0, 1.0), 62.0, 14.0], [3.4, Vector3(0.8, 4.6, 3.4), Vector3(0.3, 0.8, 0.4), 58.0, 4.0], [7.0, Vector3(1.0, 0.9, 3.7), Vector3(0.2, 2.6, -1.5), 60.0, 0.0]]},
	"via": {"in": true, "at": Vector2(-14.6, 0.2), "way": -90.0, "walk": [0.0, 9.0], "push": 0.36, "secs": 6.0, "wait": 60,
		"cam": [[0.0, Vector3(-10.6, 1.0, 0.6), Vector3(-16.0, 1.4, 0.3), 44.0, 0.0], [6.0, Vector3(-4.9, 1.1, 0.6), Vector3(-10.2, 1.4, 0.3), 44.0, 0.0]]},
	"bagni": {"in": true, "at": Vector2(7.2, 1.0), "way": -90.0, "walk": [0.0, 1.2], "secs": 6.0, "wait": 60,
		"cam": [[0.0, Vector3(14.6, 0.35, 1.6), Vector3(7.5, 1.4, 0.8), 40.0, 0.0], [6.0, Vector3(12.0, 0.5, 1.2), Vector3(7.5, 1.6, 0.8), 40.0, 0.0]]},
}
var _t: float = -1.0
var _take: Dictionary = {}

func _opt(n: String, d: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n):
			return a.get_slice("=", 1)
	return d

func _ready() -> void:
	process_priority = -1000
	_run.call_deferred()

func _place_camera() -> void:
	var keys: Array = _take["cam"]
	var t: float = maxf(_t, 0.0)
	var k: int = 0
	while k < keys.size() - 2 and t > keys[k + 1][0]:
		k += 1
	var a: Array = keys[k]
	var b: Array = keys[k + 1]
	var x: float = clampf((t - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	x = lerpf(x, smoothstep(0.0, 1.0, x), 0.6)
	_hub._camera.set_meta(&"led", [(a[1] as Vector3).lerp(b[1], x), (a[2] as Vector3).lerp(b[2], x), lerpf(a[3], b[3], x), lerpf(a[4], b[4], x)])

func _process(delta: float) -> void:
	if _take.is_empty():
		return
	for n: String in ["Paper", "Fps"]:
		(_hub.get_node("Ui/" + n) as Control).visible = false
	_place_camera()
	_hub._camera._wanted_turn = _take["way"]
	if _t >= -0.5:
		_t += delta
	var walk: Array = _take["walk"]
	if _t >= walk[0] - 0.5 and _t < walk[1]:
		Input.action_press(&"move_up", float(_take.get("push", 1.0)))
	else:
		Input.action_release(&"move_up")

func _frames(n: int) -> void:
	for k: int in n:
		await get_tree().process_frame

func _run() -> void:
	RenderingServer.render_loop_enabled = false
	var name_: String = _opt("take", "conca")
	await _frames(40)
	var take: Dictionary = TAKES[name_]
	_hub._hint_left = 0.0
	if take["in"]:
		_hub._pass_door()
		while _hub.is_crossing() or not _hub.is_inside():
			await get_tree().process_frame
		_hub._doll = false
	else:
		_hub._night = take["night"]
		_hub._show_hour()
	_hub.put(take["at"], take["way"])
	_take = take
	await _frames(int(take["wait"]))
	_t = -0.5
	await _frames(20)
	var pics: String = _opt("stills", "")
	var from: int = Engine.get_process_frames()
	var total: int = roundi(float(take["secs"]) * 60.0)
	var every: int = int(_opt("every", "90"))
	if pics.is_empty():
		RenderingServer.render_loop_enabled = true
		await _frames(total)
	else:
		for k: int in total:
			if k % every == 0:
				RenderingServer.render_loop_enabled = true
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [pics, name_, k], 0.85)
				RenderingServer.render_loop_enabled = false
			await get_tree().process_frame
	print("TAGLIO ", name_, " ", from + 2, " ", Engine.get_process_frames())
	get_tree().quit()
