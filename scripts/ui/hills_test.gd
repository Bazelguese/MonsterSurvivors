extends Node
## Controlli delle colline (passo T3 di docs/PIANO_MAPPA3D.md):
## scenes/tests/test_hills_check.tscn, che contiene la scena da giocare
## (scenes/tests/test_hills.tscn). Le pareti fermano tutti, si sale dalle rampe,
## tutti alla quota giusta, la camera non entra nel terreno, e quanti nemici
## riescono a raggiungere chi sta in cima a un altopiano.
## Con -- --quit-at-end si chiude da sola; --shots=<cartella> salva le schermate.

@onready var _play: HillsPlay = $Hills
@onready var _terrain: HillsTerrain = $Hills/Terrain
@onready var _tamer: HillsTamer = $Hills/Tamer
@onready var _rig: HillsCameraRig = $Hills/CameraRig
@onready var _horde: Horde = $Hills/Horde

var _checks: int = 0
var _failures: int = 0
# Controllati a ogni fotogramma, dopo tutti gli altri.
var _on_wall: int = 0
var _off_ground: int = 0
var _camera_low: float = INF
var _monsters_lost: float = 0.0


func _ready() -> void:
	process_priority = 200
	_run.call_deferred()


func _process(_delta: float) -> void:
	for i: int in _horde._count:
		if _terrain.is_wall(_horde._pos[i]):
			_on_wall += 1
	var at: Vector2 = _tamer_at()
	if _terrain.is_wall(at):
		_on_wall += 1
	if absf(_tamer.global_position.y - _terrain.height_at(at)) > 0.01:
		_off_ground += 1
	for k: int in _play.monsters_at().size():
		var p: Vector2 = _play.monsters_at()[k]
		if _terrain.is_wall(p):
			_on_wall += 1
		if absf(_play._views[k].global_position.y - _terrain.height_at(p)) > 0.01:
			_off_ground += 1
		_monsters_lost = maxf(_monsters_lost, p.distance_to(at))
	var eye: Vector3 = _rig.global_position
	_camera_low = minf(_camera_low, eye.y - _terrain.height_at(Vector2(eye.x, eye.z)))


func _run() -> void:
	var config: HillsConfig = _play.config
	await _frames(5)
	_check("300 nemici", _play.enemies_alive() == config.enemy_count, str(_play.enemies_alive()))
	for hill: Vector4 in config.hills:
		_check("la collina in %.0f, %.0f si sale da ogni parte" % [hill.x, hill.y], _free_all_round(hill), "alta %.1f" % _terrain.height_at(Vector2(hill.x, hill.y)))
	for k: int in config.plateaus.size():
		var top: Vector4 = config.plateaus[k]
		var center: Vector2 = Vector2(top.x, top.y)
		var ramps: PackedFloat32Array = [config.ramps[k].x, config.ramps[k].y]
		for turn: float in ramps:
			_check("altopiano %d: la rampa a %.0f° è libera" % [k + 1, turn], _free_line(center + Vector2.from_angle(deg_to_rad(turn)) * (top.z + config.ramp_length + 1.0), center))
			_check("altopiano %d: a %.0f° c'è la parete" % [k + 1, turn + 90.0], not _free_line(center + Vector2.from_angle(deg_to_rad(turn + 90.0)) * (top.z + 3.0), center))
	await _shot("partenza")
	# Contro la parete dell'altopiano vicino, da nord: non si passa, si scivola.
	var near: Vector4 = config.plateaus[0]
	_put(Vector2(near.x + 1.5, near.y - near.z - 3.0))
	_send_key(KEY_S, true)
	await _frames(50)
	_check("contro la parete non si passa", _tamer.global_position.y < 0.3, "quota %.2f" % _tamer.global_position.y)
	var before: Vector2 = _tamer_at()
	_send_key(KEY_D, true)
	await _frames(20)
	_send_key(KEY_D, false)
	_send_key(KEY_S, false)
	_check("ma si scivola di lato", _tamer_at().x - before.x > 0.3, "%.2f" % (_tamer_at().x - before.x))
	await _shot("parete")
	# Su per la rampa a ovest.
	_put(Vector2(near.x - near.z - config.ramp_length - 1.0, near.y))
	_send_key(KEY_D, true)
	await _until(func() -> bool: return _tamer_at().x >= near.x, 240)
	_send_key(KEY_D, false)
	_check("per la rampa si arriva in cima", is_equal_approx(_tamer.global_position.y, near.w), "quota %.2f" % _tamer.global_position.y)
	await _frames(60)
	_check("la telecamera è salita con lui", absf(_rig._lift - near.w) < 0.05, "%.2f" % _rig._lift)
	_check("e i mostri l'hanno seguito", _terrain.height_at(_play.monsters_at()[0]) > near.w - 0.3)
	for angle: int in [0, 90, 200]:
		_rig._look_turn = angle
		await _frames(40)
		await _shot("cima_%d" % angle)
	# Quanti ci raggiungono lassù, e quanti restano sotto le pareti.
	for n: int in (1 if _wants_shots() else 5):
		await _frames(300)
		_count_reaching(near, (n + 1) * 5)
	await _shot("assediato")
	_measure_cost()
	# Dietro l'altopiano, dalla parte che la camera non vede.
	_rig._look_turn = 0.0
	_put(Vector2(near.x, near.y - near.z - config.wall_width - 0.3))
	await _frames(60)
	_check("dietro la parete il domatore si vede in trasparenza", _play._ghost.visible)
	await _shot("nascosto")
	# La camera più bassa, sopra una collina: gira tutto attorno.
	_put(Vector2(-14.0, -2.0))
	_rig._look_tilt = _rig.free_config.tilt_min
	for n: int in 90:
		_rig._look_turn += 4.0
		await _frames(1)
	await _shot("collina")
	_check("la telecamera non entra mai nel terreno", _camera_low >= config.ground_margin, "minimo %.1f sopra" % _camera_low)
	_check("nessuno è mai finito su una parete", _on_wall == 0, str(_on_wall))
	_check("domatore e mostri sempre con i piedi a terra", _off_ground == 0, str(_off_ground))
	_play.change_enemies(100)
	await _frames(2)
	_check("2: cento nemici in più", _play.enemies_alive() == config.enemy_count + 100)
	_play.change_enemies(-100)
	_play.change_enemies(-100)
	await _frames(2)
	_check("1: cento in meno", _play.enemies_alive() == config.enemy_count - 100)
	print("%d controlli, %d falliti" % [_checks, _failures])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(1 if _failures > 0 else 0)


func _count_reaching(top: Vector4, seconds: int) -> void:
	var up: int = 0
	var under: int = 0
	var close: int = 0
	for i: int in _horde._count:
		var far: float = _horde._pos[i].distance_to(Vector2(top.x, top.y))
		if far < 12.0:
			close += 1
		if far < top.z:
			up += 1
		elif far < top.z + 4.0 and _terrain.height_at(_horde._pos[i]) < 0.3:
			under += 1
	print("  dopo %d s: %d in cima, %d fermi sotto le pareti, %d entro 12 unità" % [seconds, up, under, close])


# Quanto costa a ogni fotogramma tenere l'orda fuori dalle pareti, a confronto
# con i conti dell'orda stessa. La scheda video qui non si può misurare.
func _measure_cost() -> void:
	var walls: int = 0
	var horde: int = 0
	for n: int in 60:
		var start: int = Time.get_ticks_usec()
		_horde._update_enemies(1.0 / 60.0)
		var middle: int = Time.get_ticks_usec()
		_play._keep_enemies_out()
		walls += Time.get_ticks_usec() - middle
		horde += middle - start
	print("  costo per fotogramma con %d nemici: orda %.2f ms, pareti %.2f ms" % [_horde._count, horde / 60000.0, walls / 60000.0])


func _free_all_round(hill: Vector4) -> bool:
	for n: int in 16:
		if not _free_line(Vector2(hill.x, hill.y) + Vector2.from_angle(TAU * n / 16.0) * hill.z, Vector2(hill.x, hill.y)):
			return false
	return true


func _free_line(from: Vector2, to: Vector2) -> bool:
	for n: int in 201:
		if _terrain.is_wall(from.lerp(to, n / 200.0)):
			return false
	return true


func _tamer_at() -> Vector2:
	return Vector2(_tamer.global_position.x, _tamer.global_position.z)


# Sposta il domatore di colpo, coi suoi mostri.
func _put(at: Vector2) -> void:
	_tamer.global_position = Vector3(at.x, _terrain.height_at(at), at.y)
	_tamer.position_changed.emit(_tamer.global_position)
	_play._trail.clear()
	for k: int in _play._at.size():
		_play._at[k] = at


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s %s" % ["ok" if ok else "NO", what, detail])


# Con le schermate si va piano: dell'assedio basta l'inizio.
func _wants_shots() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			return true
	return false


func _shot(title: String) -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--shots=").path_join(title + ".png"))


func _until(done: Callable, frames: int) -> void:
	for n: int in frames:
		if done.call():
			return
		await get_tree().process_frame


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _send_key(code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
