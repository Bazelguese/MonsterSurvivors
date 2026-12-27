extends Node
## Controlli delle colline (passo C4 di docs/PIANO_RILIEVO.md) sulla partita
## intera (scenes/main.tscn): scenes/tests/test_terrain.tscn. Domatore e mostri con i piedi sul
## terreno, ombre comprese; la telecamera sale con lui e non entra nel pendio;
## i nemici raggiungono chi sta in cima; ogni sistema del gioco che sa del
## rilievo lo riceve.
## Con -- --quit-at-end si chiude da sola; --shots=<cartella> salva le schermate.

const FEW: int = 40
const START_KEYS: Array[Key] = [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER]

@onready var _rig: CameraRig = $Main/CameraRig
@onready var _tamer: Tamer = $Main/Tamer
@onready var _horde: Horde = $Main/Horde
@onready var _squad: Squad = $Main/Squad
@onready var _arena: Arena = $Main/Arena
@onready var _terrain: TerrainData = _tamer.terrain

var _checks: int = 0
var _failures: int = 0
# Guardati a ogni fotogramma, dopo tutti gli altri.
var _watching: bool = false
var _tamer_off: float = 0.0
var _monsters_off: float = 0.0
var _shadows_off: float = 0.0
var _camera_low: float = INF


func _ready() -> void:
	process_priority = 200
	_run.call_deferred()


func _process(_delta: float) -> void:
	if not _watching:
		return
	_tamer_off = maxf(_tamer_off, absf(_tamer.global_position.y - _terrain.height_at(_flat(_tamer.global_position))))
	for i: int in _squad._views.size():
		var at: Vector3 = _squad._views[i].global_position
		var ground: float = _terrain.height_at(_flat(at))
		_monsters_off = maxf(_monsters_off, absf(at.y - ground))
		var look: ShaderMaterial = _squad._shadows[i].material_override as ShaderMaterial
		_shadows_off = maxf(_shadows_off, absf((look.get_shader_parameter(&"feet_height") as float) - ground))
	var eye: Vector3 = _rig.global_position
	_camera_low = minf(_camera_low, eye.y - _terrain.height_at(_flat(eye)))


func _run() -> void:
	_tamer.hp_changed.connect(func(hp: int, max_hp: int) -> void:
		if hp < max_hp * 0.6:
			_tamer.on_heal_requested.call_deferred(1.0))
	# Niente esperienza: una schermata di livello aperta a caso fermerebbe la prova.
	for system: Node in [$Main/ProgressionSystem, $Main/MonsterLevels]:
		for link: Dictionary in system.get_incoming_connections():
			if (link["signal"] as Signal).get_name() in [&"enemies_defeated", &"enemies_defeated_by"]:
				(link["signal"] as Signal).disconnect(link["callable"])
	_map_checks()
	_flat_checks()
	await _frames(5)
	for code: Key in START_KEYS:
		await _key(code)
	await _frames(30)
	_watching = true
	_check("si parte in pianura", is_zero_approx(_tamer.global_position.y))
	# Per le schermate ne bastano pochi: si devono vedere piedi e ombre.
	_horde.spawn(FEW if _wants_shots() else 300)
	await _frames(120)
	await _shot("partenza")
	# A piedi fino in cima alla collina più vicina, girati a guardarla.
	var hill: Vector4 = _nearest_hill()
	var top: Vector2 = Vector2(hill.x, hill.y)
	var highest: float = 0.0
	_look_at(top)
	_send_key(KEY_W, true)
	for n: int in 600:
		await _frames(1)
		_look_at(top)
		highest = maxf(highest, _tamer.global_position.y)
		if n == 60:
			await _shot("pendio")
		if _flat(_tamer.global_position).distance_to(top) < 0.4:
			break
	_send_key(KEY_W, false)
	_check("si sale in cima camminando", absf(highest - hill.w) < 0.05, "%.2f su %.2f" % [highest, hill.w])
	await _frames(90)
	_check("la telecamera è salita con lui", absf(_rig._lift - hill.w) < 0.05, "%.2f" % _rig._lift)
	for angle: int in [0, 90, 200]:
		_rig.on_looked(Vector2((_rig._look_turn - angle) / _rig.free_config.turn_per_pixel, 0.0))
		await _frames(100)
		await _shot("cima_%d" % angle)
	var close: int = 0
	for i: int in _horde._count:
		if _horde._pos[i].distance_to(top) < 3.0:
			close += 1
	_check("i nemici arrivano in cima", close >= 5, "%d entro 3 unità" % close)
	# La telecamera più bassa, tutto attorno alla collina.
	_rig.on_looked(Vector2(0.0, -9999.0))
	for n: int in 120:
		_rig.on_looked(Vector2(20.0, 0.0))
		await _frames(1)
	await _shot("bassa")
	# Nel Focus la telecamera si abbassa e si avvicina.
	await _key(KEY_SPACE)
	await _frames(60)
	await _shot("focus")
	await _key(KEY_SPACE)
	await _frames(60)
	_check("il domatore ha sempre i piedi a terra", _tamer_off < 0.01, "%.3f" % _tamer_off)
	_check("i mostri anche", _monsters_off < 0.01, "%.3f" % _monsters_off)
	_check("le loro ombre partono dai piedi", _shadows_off < 0.01, "%.3f" % _shadows_off)
	_check("la telecamera non entra mai nel terreno", _camera_low >= _rig.free_config.ground_margin - 0.01, "minimo %.1f sopra" % _camera_low)
	print("%d controlli, %d falliti" % [_checks, _failures])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(1 if _failures > 0 else 0)


# Il file della mappa: dolce ovunque, piano dove si parte, dentro l'arena.
func _map_checks() -> void:
	var steepest: float = 0.0
	for hill: Vector4 in _terrain.hills:
		for k: int in 24:
			for far: float in [0.35, 0.5, 0.65]:
				steepest = maxf(steepest, _terrain.slope_at(Vector2(hill.x, hill.y) + Vector2.from_angle(TAU * k / 24.0) * hill.z * far).length())
	_check("nessun pendio oltre %d°" % roundi(TerrainData.MAX_SLOPE), rad_to_deg(atan(steepest)) <= TerrainData.MAX_SLOPE, "il più ripido %.0f°" % rad_to_deg(atan(steepest)))
	_check("la mappa è grande come l'arena", is_equal_approx(_terrain.size, _arena.config.size))
	var plain: int = 0
	for tile: Node in _arena.get_children():
		if tile is MeshInstance3D and ((tile as MeshInstance3D).mesh as PlaneMesh).subdivide_width == 0:
			plain += 1
	_check("tutti hanno lo stesso rilievo", _rig.terrain == _terrain and _horde.terrain == _terrain and _squad.terrain == _terrain and _arena.terrain == _terrain)
	print("  colline: %d, lastre lisce: %d" % [_terrain.hills.size(), plain])
	# Lo shader legge la stessa tabella: la quota al centro di ogni collina.
	var map: Image = _terrain._map.get_image()
	var off: float = 0.0
	for hill: Vector4 in _terrain.hills:
		var at: Vector2i = Vector2i(((Vector2(hill.x, hill.y) / _terrain.size + Vector2.ONE * 0.5) * (_terrain._side - 1)).round())
		off = maxf(off, absf(map.get_pixelv(at).r - hill.w))
	_check("disegno e conti usano le stesse quote", off < 0.01, "%.3f" % off)


# Senza file tutto è piatto; nel gioco vero non deve mancare a nessuno.
func _flat_checks() -> void:
	_check("senza file la quota è zero", TerrainData.height(null, Vector2(3.0, 4.0)) == 0.0)
	var given: int = 0
	var without: PackedStringArray = PackedStringArray()
	for node: Node in $Main.get_children():
		if &"terrain" in node:
			if node.get(&"terrain") == _terrain:
				given += 1
			else:
				without.append(node.name)
	_check("nel gioco vero tutti i sistemi hanno le colline", given > 20 and without.is_empty(), "%d; senza: %s" % [given, ", ".join(without)])


# --- Aiuti ----------------------------------------------------------------------

func _nearest_hill() -> Vector4:
	var best: Vector4 = _terrain.hills[0]
	for hill: Vector4 in _terrain.hills:
		if Vector2(hill.x, hill.y).length() < Vector2(best.x, best.y).length():
			best = hill
	return best


func _look_at(point: Vector2) -> void:
	var way: Vector2 = point - _flat(_tamer.global_position)
	var turn: float = rad_to_deg(Vector2.UP.angle_to(way)) * -1.0
	_rig.on_looked(Vector2(rad_to_deg(angle_difference(deg_to_rad(turn), deg_to_rad(_rig._look_turn))) / _rig.free_config.turn_per_pixel, 0.0))


func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s %s" % ["ok" if ok else "NO", what, detail])


func _shot(title: String) -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--shots=").path_join(title + ".png"))


func _wants_shots() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			return true
	return false


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _send_key(code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		_send_key(code, pressed)
		await _frames(2)
