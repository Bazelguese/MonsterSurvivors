extends "res://scripts/ui/padrone_model_test.gd"
## Usa e getta: le tavole dell'attacco speciale. --set=1|2|3 --shots=<cartella> [--one=nome]
const SIDE: float = 21.5
## nome, corpo, gesto, secondo, quanto è lontano | domatore: gesto, share, cosa guarda | camera: guarda (di lato, alto, verso il boss), distanza, giù, giro, lente, pende | buio | stoffa (da, a) nel verso di lui | altro
var list: Array = []

func _ready() -> void:
	super()
	for node: Node in get_children():
		if node is CanvasLayer:
			(node as CanvasLayer).visible = false
	_film.call_deferred()

func _process(_delta: float) -> void:
	pass

func _film() -> void:
	_automatic = true
	RenderingServer.render_loop_enabled = false
	var folder: String = _option("--out=")
	DirAccess.make_dir_recursive_absolute(folder)
	list = str_to_var(FileAccess.get_file_as_string(_option("--list=")))
	var line: Vector3 = _stage.config.line()
	var tamer: DuelTamer = _stage.figure_of(DuelStage.TAMER) as DuelTamer
	for k: int in 40:
		await get_tree().process_frame
	(_stage._front as Node3D).visible = false
	_boss.scale = Vector3.ONE * (load("res://data/config/padrone_fighter.tres") as Resource).get(&"size")
	for s: Dictionary in list:
		if _option("--one=") != "" and not (s["n"] as String) in _option("--one=").split(","):
			continue
		var there: Vector3 = tamer.home
		_boss.set_form(s.get("form", 0) as PadroneModel.Form)
		var turned: float = deg_to_rad(s.get("facing", 0.0))
		_boss.position = there + line * float(s["far"]) + line.cross(Vector3.UP) * float(s.get("aside", 0.0))
		_boss.rotation.y = atan2(-line.x, -line.z) + turned
		_boss.visible = s.get("boss", true)
		for i: int in 4:
			if _stage.figure_of(i) != null and i < _stage._fighters.size():
				_stage.figure_of(i).visible = s.get("squad", false)
		if s.has("guard"):
			var g: Vector3 = s["guard"]
			var who: DuelFigure = _stage.figure_of(int(g.x))
			who.visible = true
			who.home = there + line * g.z + line.cross(Vector3.UP) * g.y + Vector3.UP * float(s.get("lift", 0.0))
			who.feet = who.home
		tamer.visible = s.get("tamer", true)
		tamer.model().visible = s.get("tamer", true)
		_stage.darken(float(s.get("dark", 0.0)), 0.0)
		_stage._scenery.set_dark(float(s.get("dark", 0.0)), 0.0)
		var shot: DuelShot = DuelShot.new()
		var at: Vector3 = s["at"]
		shot.look_at = there + line * at.z + Vector3.UP * at.y + line.cross(Vector3.UP) * at.x
		shot.distance = s["d"]
		shot.tilt = s.get("tilt", 0.0)
		shot.turn = SIDE + float(s.get("turn", 0.0))
		shot.fov = s.get("fov", 38.0)
		shot.roll = s.get("roll", 0.0)
		if s.has("in_mouth"):
			# Dalla gola, guardando il domatore.
			_boss.play(StringName(s["clip"]), s.get("t", 0.0))
			_boss.on_sim_speed_changed(0.0)
			await get_tree().process_frame
			var bones: Skeleton3D = _boss.bones()
			var m: Vector3 = s["in_mouth"]
			var from: Vector3 = _joint("head")
			var to: Vector3 = _joint("muzzle")
			var eye: Vector3 = from.lerp(to, m.z) + Vector3.UP * m.y + line.cross(Vector3.UP) * m.x
			var way: Vector3 = (there + Vector3.UP * float(s.get("aim", 1.2)) - eye)
			shot.distance = way.length()
			shot.look_at = eye + way
			shot.turn = rad_to_deg(atan2(-way.x, -way.z))
			shot.tilt = rad_to_deg(asin(-way.y / way.length()))
		var ribbon: MeshInstance3D = null
		for k: int in 40:
			_boss.play(StringName(s["clip"]), s.get("t", 0.0))
			_boss.on_sim_speed_changed(0.0)
			tamer.model().hold(StringName(s.get("gesture", "guard")), s.get("share", 0.3))
			if s.has("looks"):
				var l: Vector3 = s["looks"]
				tamer.model().look_to(there + line * l.z + Vector3.UP * l.y + line.cross(Vector3.UP) * l.x, true)
				tamer.model()._turn_head(1.0)
			_stage._camera.go(shot, 0.0)
			if s.has("guard"):
				_stage.figure_of(int((s["guard"] as Vector3).x)).feet = _stage.figure_of(int((s["guard"] as Vector3).x)).home
			if s.has("eyes"):
				_boss.paint(&"eye_glow", s["eyes"])
			if s.has("cloth") and k == 36:
				var ends: Array = (s["cloth"] as Array).duplicate()
				if ends[1] is String:
					var p: Vector3 = _joint(ends[1]) - there + Vector3.UP * float(s.get("tie", 0.0))
					ends[1] = Vector3(p.dot(line.cross(Vector3.UP)), p.y, p.dot(line))
				ribbon = _cloth(ends, there, line)
			RenderingServer.render_loop_enabled = k > 35
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [folder, s["n"]], 0.93)
		var h: Skeleton3D = _boss.bones()
		var say: String = ""
		for b: String in ["handR", "handL", "head", "muzzle"]:
			var p: Vector3 = h.global_transform * h.get_bone_global_pose(h.find_bone(b)).origin - there
			say += " %s(%.2f %.2f %.2f)" % [b, p.dot(line.cross(Vector3.UP)), p.y, p.dot(line)]
		print("FOTO %s%s" % [s["n"], say])
		RenderingServer.render_loop_enabled = false
		if ribbon != null:
			ribbon.queue_free()
	get_tree().quit()

func _cloth(ends: Array, there: Vector3, line: Vector3) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	var mesh: ImmediateMesh = ImmediateMesh.new()
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var a: Vector3 = ends[0]
	var b: Vector3 = ends[1]
	var sag: float = ends[2]
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, paint)
	for k: int in 25:
		var x: float = k / 24.0
		var p: Vector3 = a.lerp(b, x) + Vector3.DOWN * sag * 4.0 * x * (1.0 - x)
		var wide: float = lerpf(0.17, 0.12, x) * (1.0 + 0.25 * sin(x * 17.0))
		var at: Vector3 = there + line * p.z + Vector3.UP * p.y + line.cross(Vector3.UP) * p.x
		var twist: Vector3 = Vector3.UP.rotated(line, 0.5 * sin(x * 9.0))
		mesh.surface_set_color(Color(0.55, 0.33, 0.07).lerp(Color(0.80, 0.52, 0.12), 0.5 + 0.5 * sin(x * 23.0)))
		mesh.surface_add_vertex(at + twist * wide)
		mesh.surface_set_color(Color(0.36, 0.20, 0.05))
		mesh.surface_add_vertex(at - twist * wide)
	mesh.surface_end()
	node.mesh = mesh
	add_child(node)
	return node


func _joint(bone: String) -> Vector3:
	var bones: Skeleton3D = _boss.bones()
	return bones.global_transform * bones.get_bone_global_pose(bones.find_bone(bone)).origin
