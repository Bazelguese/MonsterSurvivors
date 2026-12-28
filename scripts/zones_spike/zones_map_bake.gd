extends Node
## Il forno delle foto dei luoghi: lo lancia tools/moor_map.py, non serve al gioco. Fotografa ogni
## luogo della brughiera vera da vicino, senza nessuno, in mano ai nemici e libero, col terreno e le
## costruzioni in due foto (le usa la strada della fine della partita, EndRoad).

## Le miniature: quanto si guarda in giù, e quante unità stanno in altezza.
const TILT: float = -36.0
const TALL: float = 52.0
## Con --part=4 non fotografa: scrive le forme delle costruzioni per il libro (tools/book_model.py).
const SHAPES: int = 4
## Il Bosco (tools/moor_map.py --wood): si guarda più da vicino, perché pozze e disegni fini della sua terra da
## lontano spariscono. L'Albero padre è enorme: si inquadra il tronco, con tre volte più mondo attorno.
const WOOD_AWAY: float = 60.0
const FATHER_WIDER: float = 3.0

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
	if _part == SHAPES:
		_write_shapes(config)
		get_tree().quit()
		return
	var ground: Array[GeometryInstance3D] = _undress()
	# Senza ombre di nuvole: ogni zolla ha la stessa luce.
	for material: ShaderMaterial in _moor._materials:
		material.set_shader_parameter(&"cloud_dark", 0.0)
	var eye: Camera3D = Camera3D.new()
	add_child(eye)
	eye.far = 3000.0
	eye.current = true
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = TALL
	eye.rotation_degrees = Vector3(TILT, 0.0, 0.0)
	var spots: PackedVector2Array = PackedVector2Array([config.lair])
	for place: StrongholdData in config.places:
		spots.append(place.center)
	var wood: ZonesWood = _moor as ZonesWood
	for k: int in spots.size():
		if k % 4 != _part:
			continue
		var wider: float = 1.0
		if wood != null:
			if k > 0 and config.places[k - 1].landmark == StrongholdData.Landmark.FATHER:
				spots[k] = wood.numbers.father_at
				wider = FATHER_WIDER
			_light_wood(wood, config.places[maxi(k - 1, 0)])
		eye.size = TALL * wider
		var foot: float = TerrainData.ground(wood.terrain, spots[k]).y if wood != null else 0.0
		eye.position = Vector3(spots[k].x, 1.0 + foot, spots[k].y) + eye.basis.z * (WOOD_AWAY * wider if wood != null else 200.0)
		for is_free: bool in [false, true]:
			if k == 0 and is_free:
				continue
			for n: int in _moor._reach.size():
				_moor._reach[n] = ZonesMoor.WAVE_END if is_free else 0.0
			_moor._told_at = Vector2.INF
			_moor.on_tamer_position_changed(Vector3(spots[k].x, 0.0, spots[k].y))
			if wood != null:
				wood._tell_places()
				wood.land.tree_material.set_shader_parameter(&"walker_at", Vector3(0.0, -900.0, 0.0))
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
		if path.contains("wilds_ground") or (path.contains("wilds_tree") and shape.get_parent() is WildsLand):
			if path.contains("ground"):
				ground.append(shape)
			continue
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


# Di giorno e senza foschia, con la malattia del solo luogo che si fotografa.
func _light_wood(wood: ZonesWood, place: StrongholdData) -> void:
	wood.growth.visible = false
	for material: ShaderMaterial in wood.land._materials:
		WildsLand.teach(material, wood.numbers, wood.terrain)
		material.set_shader_parameter(&"haze_most", 0.0)
		material.set_shader_parameter(&"in_woods", 0.0)
	for material: ShaderMaterial in _moor._materials:
		material.set_shader_parameter(&"day_tint", Color.WHITE)
	var only: Array[StrongholdData] = [place]
	_moor.config.strongholds = only


func _photo(called: String) -> void:
	RenderingServer.render_loop_enabled = true
	for k: int in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_to, called])
	RenderingServer.render_loop_enabled = false
	print("foto ", called)


# Pietre, muri, travi e ferri della brughiera, triangolo per triangolo, e di che materiale sono.
func _write_shapes(config: ZonesConfig) -> void:
	var points: FileAccess = FileAccess.open(_to + "/shapes.bin", FileAccess.WRITE)
	var parts: Array[Array] = []
	for child: Node in _moor.get_children():
		var view: MultiMeshInstance3D = child as MultiMeshInstance3D
		if view == null:
			continue
		var kind: String = view.material_override.resource_path.get_file().get_basename()
		if kind in ["moor_plants", "moor_banners", "moor_oak"]:
			continue
		var faces: PackedVector3Array = view.multimesh.mesh.get_faces()
		for k: int in view.multimesh.instance_count:
			var pose: Transform3D = view.multimesh.get_instance_transform(k)
			var at: Vector3 = pose.origin + view.position
			parts.append([kind, faces.size(), snappedf(at.x, 0.001), snappedf(at.z, 0.001)])
			for corner: Vector3 in faces:
				var point: Vector3 = pose * corner + view.position
				for value: float in [point.x, point.y, point.z]:
					points.store_float(value)
	var told: FileAccess = FileAccess.open(_to + "/shapes.json", FileAccess.WRITE)
	var places: Array[Array] = []
	for place: StrongholdData in config.places:
		var pools: Array = []
		if place.landmark in [StrongholdData.Landmark.SPRINGS, StrongholdData.Landmark.BOG]:
			for n: int in place.trick.spots.size():
				pools.append([place.trick.spots[n].x, place.trick.spots[n].y, place.trick.size_of(n)])
		places.append([place.center.x, place.center.y, pools])
	var paths: Array[Array] = []
	for road: Vector4 in config.paths:
		paths.append([road.x, road.y, road.z, road.w])
	told.store_string(JSON.stringify({"parts": parts, "places": places, "paths": paths, "lairs": Array(config.lairs).map(func(at: Vector2) -> Array: return [at.x, at.y])}))
	print("forme: ", parts.size())
