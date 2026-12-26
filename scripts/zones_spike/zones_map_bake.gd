extends Node
## Il forno delle foto della mappa: lo lancia tools/moor_map.py, non serve al gioco. Fotografa la
## brughiera vera senza nessuno: tutta, dalla camera del plastico, e ogni luogo da vicino, in mano
## ai nemici e libero, col terreno e le costruzioni in due foto.

const CONFIG: ZonesMapConfig = preload("res://data/config/zones_map.tres")
## Le miniature: quanto si guarda in giù, e quante unità stanno in altezza.
const TILT: float = -36.0
const TALL: float = 52.0

@onready var _moor: ZonesMoor = $Main/Moor

var _to: String = ""
var _part: int = 0


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--to="):
			_to = arg.trim_prefix("--to=")
		elif arg.begins_with("--part="):
			_part = int(arg.trim_prefix("--part="))
	_run.call_deferred()


func _run() -> void:
	RenderingServer.render_loop_enabled = false
	var config: ZonesConfig = _moor.config.duplicate()
	config.strongholds = config.places
	config.lair = config.lairs[0]
	_moor.on_run_drawn(config)
	for k: int in 5:
		await get_tree().process_frame
	var ground: Array[GeometryInstance3D] = _undress()
	# Senza ombre di nuvole: ogni zolla ha la stessa luce.
	for material: ShaderMaterial in _moor._materials:
		material.set_shader_parameter(&"cloud_dark", 0.0 if _part > 0 else 0.3)
	var eye: Camera3D = Camera3D.new()
	add_child(eye)
	eye.far = 3000.0
	eye.current = true
	if _part == 0:
		eye.fov = CONFIG.fov
		eye.global_transform = CONFIG.view()
		for material: ShaderMaterial in _moor._materials:
			material.set_shader_parameter(&"place_count", 0)
			material.set_shader_parameter(&"road_count", 0)
		await _photo("table")
		for material: ShaderMaterial in _moor._materials:
			material.set_shader_parameter(&"cloud_dark", 0.0)
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = TALL
	eye.rotation_degrees = Vector3(TILT, 0.0, 0.0)
	var spots: PackedVector2Array = PackedVector2Array([config.lair])
	for place: StrongholdData in config.places:
		spots.append(place.center)
	for k: int in spots.size():
		if k % 4 != _part:
			continue
		eye.position = Vector3(spots[k].x, 1.0, spots[k].y) + eye.basis.z * 200.0
		for is_free: bool in [false, true]:
			if k == 0 and is_free:
				continue
			for n: int in _moor._reach.size():
				_moor._reach[n] = ZonesMoor.WAVE_END if is_free else 0.0
			_moor._told_at = Vector2.INF
			_moor.on_tamer_position_changed(Vector3(spots[k].x, 0.0, spots[k].y))
			for part: String in ["ground", "things"]:
				for shape: GeometryInstance3D in ground:
					shape.visible = part == "ground"
				await _photo("place_%d_%s_%s" % [k, "free" if is_free else "held", part])
	get_tree().quit()


# Via tutto quello che non è brughiera, e la foschia. Dice cosa è terreno (il resto è costruito).
func _undress() -> Array[GeometryInstance3D]:
	var ground: Array[GeometryInstance3D] = []
	for node: Node in find_children("*", "CanvasLayer", true, false):
		(node as CanvasLayer).visible = false
	for node: Node in find_children("*", "WorldEnvironment", true, false):
		(node as WorldEnvironment).environment = null
	for node: Node in find_children("*", "GeometryInstance3D", true, false):
		var shape: GeometryInstance3D = node as GeometryInstance3D
		var own: ShaderMaterial = shape.material_override as ShaderMaterial
		var mesh: MeshInstance3D = shape as MeshInstance3D
		if own == null and mesh != null and mesh.mesh != null and mesh.mesh.get_surface_count() > 0:
			own = mesh.get_active_material(0) as ShaderMaterial
		var path: String = own.shader.resource_path if own != null and own.shader != null else ""
		if not path.contains("moor"):
			shape.visible = shape.name == &"Arena"
			if shape.visible:
				ground.append(shape)
			continue
		own.set_shader_parameter(&"fog_span", Vector2(3000.0, 6000.0))
		if path.contains("ground") or path.contains("mark") or (path.contains("plant") and own != _moor.oak_material):
			ground.append(shape)
	get_viewport().transparent_bg = true
	return ground


func _photo(called: String) -> void:
	RenderingServer.render_loop_enabled = true
	for k: int in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_to, called])
	RenderingServer.render_loop_enabled = false
	print("foto ", called)
