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
	var straight: Vector3 = tamer.model().rotation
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
			print("ALTO ", who.side)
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
		if s.has("eye"):
			# Da un punto (o da un osso) verso un altro.
			_boss.play(StringName(s["clip"]), s.get("t", 0.0))
			_boss.on_sim_speed_changed(0.0)
			for w: int in 3:
				await get_tree().process_frame
			var from: Vector3 = _spot(s["eye"], there, line)
			var to: Vector3 = _spot(s["at"], there, line)
			var way: Vector3 = line * (to.z - from.z) + Vector3.UP * (to.y - from.y) + line.cross(Vector3.UP) * (to.x - from.x)
			shot.distance = way.length()
			shot.turn = rad_to_deg(atan2(-way.x, -way.z))
			shot.tilt = rad_to_deg(asin(-way.y / way.length()))
		var ribbon: MeshInstance3D = null
		var loop: MeshInstance3D = null
		for k: int in 40:
			_boss.play(StringName(s["clip"]), s.get("t", 0.0))
			_boss.on_sim_speed_changed(0.0)
			tamer.model().hold(StringName(s.get("gesture", "guard")), s.get("share", 0.3))
			tamer.model().rotation = straight
			if s.has("lean"):
				tamer.model().global_rotate(line.cross(Vector3.UP), deg_to_rad(s["lean"]))
			tamer.model().position.y = s.get("rise", 0.0)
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
				ribbon = _cloth((s["cloth"] as Array).map(func(one: Variant) -> Vector3: return _spot(one, there, line)), s.get("sag", 0.0), there, line)
			if s.has("loop") and k == 36:
				# Un giro attorno al collo di chi è un disegno: la metà davanti si vede, quella dietro no.
				var l: Vector3 = s["loop"]
				var ring: Array = []
				for q: int in 13:
					var angle: float = TAU * q / 12.0
					ring.append(l + Vector3(cos(angle) * 0.30, 0.10 * sin(angle) - 0.10 * cos(angle), sin(angle) * float(s.get("girth", 0.34))))
				loop = _cloth(ring, 0.0, there, line)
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
		if loop != null:
			loop.queue_free()
	get_tree().quit()

# Una striscia di stoffa tesa per tutti i punti: larga ai capi, stretta in mezzo, con le pieghe lunghe di quando la si tira.
func _cloth(points: Array, sag: float, there: Vector3, line: Vector3) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	var mesh: ImmediateMesh = ImmediateMesh.new()
	var paint: ShaderMaterial = ShaderMaterial.new()
	var code: Shader = Shader.new()
	code.code = """shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 tone;
void vertex() { tone = COLOR.rgb; }
float noise(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 cell = floor(UV * vec2(34.0, 34.0));
	float grain = noise(cell) * 0.35 + noise(floor(cell / vec2(9.0, 1.0))) * 0.45;
	ALBEDO = pow(tone, vec3(2.2)) * (0.72 + 0.6 * grain);
}"""
	paint.shader = code
	var across: Vector3 = line.cross(Vector3.UP)
	var spots: PackedVector3Array = PackedVector3Array()
	for p: Vector3 in points:
		spots.append(there + line * p.z + Vector3.UP * p.y + across * p.x)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, paint)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 7
	var run: float = 0.0
	for part: int in spots.size() - 1:
		var a: Vector3 = spots[part]
		var b: Vector3 = spots[part + 1]
		var long: float = a.distance_to(b)
		var way: Vector3 = (b - a).normalized()
		var side: Vector3 = way.cross(Vector3.UP).normalized()
		var up: Vector3 = side.cross(way).normalized()
		var steps: int = maxi(ceili(long / 0.3), 3)
		var rows: Array = []
		for k: int in steps + 1:
			var x: float = float(k) / steps
			var p: Vector3 = a.lerp(b, x) + Vector3.DOWN * sag * 4.0 * x * (1.0 - x)
			var wide: float = lerpf(0.15, 0.085, sin(x * PI)) * random.randf_range(0.9, 1.12)
			var twist: float = 0.55 * sin((run + x * long) * 0.9)
			var row: PackedVector3Array = PackedVector3Array()
			for c: int in 5:
				var h: float = (c / 2.0 - 1.0) * wide
				var deep: float = (0.055 if c % 2 == 0 else -0.045) * random.randf_range(0.7, 1.2)
				row.append(p + up.rotated(way, twist) * h + side.rotated(way, twist) * deep)
			rows.append(row)
		for k: int in steps:
			for c: int in 4:
				var q: Array[Vector3] = [rows[k][c], rows[k + 1][c], rows[k + 1][c + 1], rows[k][c + 1]]
				var n: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
				var lit: float = absf(n.dot(Vector3(0.35, 0.85, 0.4).normalized()))
				var tone: Color = Color(0.44, 0.31, 0.12).lerp(Color(0.80, 0.60, 0.22), clampf(0.25 + lit * 0.7 + (0.12 if c < 2 else -0.12), 0.0, 1.0))
				for v: int in [0, 1, 2, 0, 2, 3]:
					mesh.surface_set_color(tone)
					mesh.surface_set_uv(Vector2(run + long * (k + (1 if v in [1, 2] else 0)) / steps, (c + (1 if v >= 2 else 0)) * 0.12))
					mesh.surface_add_vertex(q[v])
		run += long
	mesh.surface_end()
	node.mesh = mesh
	add_child(node)
	return node


# Un punto della tavola: un Vector3 (di lato, alto, verso il boss), o un osso del Padrone con quanto spostarsi.
func _spot(what: Variant, there: Vector3, line: Vector3) -> Vector3:
	if what is Vector3:
		return what
	var p: Vector3 = _joint((what as String).get_slice(":", 0)) - there
	var out: Vector3 = Vector3(p.dot(line.cross(Vector3.UP)), p.y, p.dot(line))
	if (what as String).contains(":"):
		var off: PackedStringArray = (what as String).get_slice(":", 1).split(";")
		out += Vector3(off[0].to_float(), off[1].to_float(), off[2].to_float())
	return out


func _joint(bone: String) -> Vector3:
	var bones: Skeleton3D = _boss.bones()
	return bones.global_transform * bones.get_bone_global_pose(bones.find_bone(bone)).origin
