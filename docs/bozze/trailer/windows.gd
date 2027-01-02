extends Node
## TRWIN="a-b,c-d" (fotogrammi): si disegna solo lì, e dopo l'ultimo si chiude. TRSHOT=cartella TREVERY=N: foto.
var _wins: Array[Vector2i] = []
var _dir: String = ""
var _every: int = 60
var _last: int = 0
var _busy: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100000
	for w: String in OS.get_environment("TRWIN").split(",", false):
		_wins.append(Vector2i(int(w.get_slice("-", 0)), int(w.get_slice("-", 1))))
		_last = maxi(_last, _wins[-1].y)
	_dir = OS.get_environment("TRSHOT")
	if OS.has_environment("TREVERY"):
		_every = int(OS.get_environment("TREVERY"))
	if OS.has_environment("TREND"):
		_last = int(OS.get_environment("TREND"))
	if not _dir.is_empty():
		_shoot.call_deferred()

func _process(_d: float) -> void:
	var bus: int = AudioServer.get_bus_index(&"Music")
	if bus < 0:
		bus = AudioServer.get_bus_index(&"Musica")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, true)
	var f: int = Engine.get_process_frames()
	if not _wins.is_empty():
		var on: bool = false
		for w: Vector2i in _wins:
			on = on or (f >= w.x and f <= w.y)
		RenderingServer.render_loop_enabled = on
	elif not _dir.is_empty():
		RenderingServer.render_loop_enabled = _busy
	if _last > 0 and f > _last:
		get_tree().quit()

func _shoot() -> void:
	while true:
		while Engine.get_process_frames() % _every != 0:
			await get_tree().process_frame
		_busy = true
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var f: int = Engine.get_process_frames()
		get_viewport().get_texture().get_image().save_jpg("%s/f%05d.jpg" % [_dir, f], 0.8)
		_busy = false
		await get_tree().process_frame
