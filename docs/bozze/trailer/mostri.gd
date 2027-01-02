extends CanvasLayer
## I mostri uno per uno, ognuno a casa sua, con la sua mossa. --list=linea:stadio(1-3):mossa:habitat:colpo,...
## colpo = secondi dopo i quali ci si aspetta il momento forte (solo scritto). --stills=cartella --every=N per le foto.
const CONFIG: HabitatConfig = preload("res://data/config/habitats.tres")
var _stage: HabitatStage
var _pics: String = ""
var _every: int = 12
var _nn: int = 0
var _tt: float = 0.0


func _opt(n: String, d: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n):
			return a.get_slice("=", 1)
	return d


func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	_pics = _opt("stills", "")
	_every = int(_opt("every", "12"))
	_stage = HabitatStage.new()
	add_child(_stage)
	_go.call_deferred()


func _process(delta: float) -> void:
	_tt += delta


func _go() -> void:
	await get_tree().process_frame
	var side: int = 0
	for word: String in _opt("list", "").split(",", false):
		var p: PackedStringArray = word.split(":")
		var monster: MonsterData = load("res://data/monsters/%s.tres" % p[0]) as MonsterData
		var grown: int = int(p[1]) - 1
		var high: float = [1.25, 1.75, 2.3][grown]
		HabitatGuest.grown = grown
		HabitatGuest.high = high
		HabitatStage.forced = load("res://data/habitats/%s.tres" % p[3]) as HabitatData if p.size() > 3 and not p[3].is_empty() else null
		monster.prepare_rig(grown)
		while not monster.is_rig_ready(grown):
			await get_tree().process_frame
		_stage._tries = side
		_stage.take(monster)
		while _stage._homes[monster].place == null or _stage._homes[monster].guest == null or _stage._homes[monster].guest.body == null:
			await get_tree().process_frame
		_stage._whip = HabitatStage.Whip.NONE
		if _stage._shown != _stage._homes[monster]:
			_stage._enter(_stage._homes[monster])
		var guest: HabitatGuest = _stage.shown_guest()
		var place: HabitatData = _stage.shown_place().data
		var at: Vector3 = place.planted(place.stand)
		guest.home = at
		guest._spot = at
		guest._mode = HabitatGuest.Mode.TRIES
		guest.body.play(guest.move_name("stand"), 0.0)
		var right: bool = side % 2 == 1
		guest._turn_to(right)
		var way: float = 1.0 if right else -1.0
		_stage._light = 1.0
		_stage._shade = 0.0
		var far: float = high * (2.05 if grown == 0 else 1.9)
		var base: float = [-16.0, 12.0, 20.0, -10.0, 4.0, -22.0][side % 6]
		_tt = 0.0
		_stage.led = func() -> Array:
			var t: float = _tt
			var turn: float = deg_to_rad(base + way * lerpf(-6.0, 6.0, smoothstep(0.0, 1.0, t / 1.4)))
			var near: float = far * lerpf(1.08, 0.94, smoothstep(0.0, 1.0, t / 1.4))
			var look: Vector3 = at + Vector3(way * high * 0.24, high * 0.54, 0.0)
			var eye: Vector3 = look + Vector3(sin(turn), 0.0, cos(turn)) * near
			eye.y = maxf(at.y + high * 0.42, place.ground_at(eye.x, eye.z) + 0.25)
			return [eye, look, 40.0, way * -2.0]
		for n: int in 4:
			await get_tree().process_frame
		_tt = 0.0
		var from: int = Engine.get_process_frames()
		_film.call_deferred(75)
		for n: int in 8:
			await get_tree().process_frame
		var move: TechniqueData = load("res://data/moves/%s.tres" % p[2]) as TechniqueData
		if move != null:
			_stage._tries = side
			_stage.try_move(move)
		while Engine.get_process_frames() < from + 78:
			await get_tree().process_frame
		_stage._stop_trying()
		_stage._volumes.clear()
		print("TAGLIO %s_%s %d %d" % [p[0], p[1], from + 2, from + 76])
		side += 1
	print("FINE ")
	get_tree().quit()


func _film(count: int) -> void:
	if _pics.is_empty():
		RenderingServer.render_loop_enabled = true
		for n: int in count:
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = false
		return
	for n: int in count:
		if n % _every == 6:
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/m%03d.jpg" % [_pics, _nn], 0.85)
			_nn += 1
			RenderingServer.render_loop_enabled = false
		await get_tree().process_frame
