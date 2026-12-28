extends "res://scripts/zones_spike/zones_autoplay.gd"
## La partita automatica nel Bosco di notte (docs/superpowers/plans/2026-12-28-notte-nel-bosco.md): quella della
## brughiera, stesse opzioni, ma gira attorno a tronchi e pareti. Accanto ha il sorvegliante (canyon_watch.gd), che
## alla fine dice se qualcuno è mai stato dentro un tronco.
## Con xvfb-run, --film=<cartella> --windows=12-20,60-75 salva i fotogrammi di quei secondi (quelli scritti nel log) e
## non disegna gli altri: si trovano prima con un lancio senza schermo, stesse opzioni e stesso --fixed-fps.
## tools/godot.sh --headless --fixed-fps 30 --path . scenes/tests/test_wood_autoplay.tscn -- --pact --quit-at-end

## Quanto avanti guarda, e di quanto prova a girare (gradi).
const LOOK: float = 7.0
const TURNS: PackedFloat32Array = [0.0, 18.0, 36.0, 55.0, 75.0, 100.0, 130.0]
## Per quanti secondi tiene la parte da cui ha cominciato a girare.
const KEEP_SIDE: float = 1.5

var _film: String = ""
var _windows: PackedVector2Array = PackedVector2Array()
var _seconds_seen: float = 0.0
var _shots: int = 0
var _side: float = 1.0
var _side_left: float = 0.0


func _enter_tree() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--film="):
			_film = arg.trim_prefix("--film=")
			# Vuole --fixed-fps: senza disegnare i fotogrammi corrono.
			RenderingServer.render_loop_enabled = false
			RenderingServer.frame_post_draw.connect(_save_frame)
		elif arg.begins_with("--windows="):
			for window: String in arg.trim_prefix("--windows=").split(","):
				_windows.append(Vector2(float(window.get_slice("-", 0)), float(window.get_slice("-", 1))))


func _process(delta: float) -> void:
	super(delta)
	if _film.is_empty():
		return
	_seconds_seen += delta
	RenderingServer.render_loop_enabled = Array(_windows).any(func(window: Vector2) -> bool: return _seconds_seen >= window.x and _seconds_seen < window.y)
	if _windows[-1].y < _seconds_seen:
		get_tree().quit()


func _save_frame() -> void:
	get_viewport().get_texture().get_image().save_jpg("%s_%05d.jpg" % [_film, _shots], 0.92)
	_shots += 1


func _physics_process(delta: float) -> void:
	_side_left -= delta


func _clear_way(goal: Vector2) -> Vector2:
	var shape: MapShape = _tamer.map_shape
	var to: Vector2 = goal - _tamer_pos
	if to.length() < 0.5:
		return goal
	var far: float = minf(to.length(), LOOK)
	for turn: float in TURNS:
		for side: float in [_side, -_side]:
			var ahead: Vector2 = _tamer_pos + to.normalized().rotated(deg_to_rad(turn * side)) * far
			if shape.reached(_tamer_pos, ahead, false).distance_to(ahead) < 0.05:
				if turn == 0.0:
					return goal
				if side != _side and _side_left > 0.0 and turn < 90.0:
					continue
				if side != _side or _side_left <= 0.0:
					_side_left = KEEP_SIDE
				_side = side
				return ahead
	return goal
