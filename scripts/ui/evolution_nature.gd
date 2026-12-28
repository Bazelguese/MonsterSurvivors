class_name EvolutionNature
extends EvolutionShell
## La natura (lumaca): una felce spunta dietro al mostro, gli cresce attorno e si arrotola a spirale stretta, come il
## suo guscio. Verso lo stadio 2 la spirale si srotola e si alza dritta (il ricciolo di Uncinella); verso lo stadio 3
## si srotola e intanto dietro si apre un ventaglio di fronde. Le fronde che restano si ritirano nei suoi punti.

const SOLID: Shader = preload("res://shaders/evolve_solid.gdshader")
const TURNS: float = 2.7
## In quanti pezzi è fatto il gambo della spirale, e quanti il gambo di una fronda del ventaglio.
const LINKS: int = 74
const FAN_LINKS: int = 18
const FAN: int = 7
const LEAVES: int = 46
## Quanto la spirale è più larga del mostro nuovo, e quanto sta davanti a lui (unità).
const ROOM: float = 0.56
const AHEAD: float = 0.2
## Srotolata si accorcia: quanta ne resta.
const LONG_FREE: float = 0.13


## Una fronda: un gambo a pezzi con due foglioline ognuno. La sua forma si dà come una fila di versi.
class Frond:
	var stem: MultiMesh
	var leaves: MultiMesh
	var count: int
	var places: PackedVector2Array = PackedVector2Array()
	var ways: PackedFloat32Array = PackedFloat32Array()


var _coil: Frond
var _fan: Array[Frond] = []
var _loose: MultiMesh
var _skin: ShaderMaterial
var _back_skin: ShaderMaterial
var _core: MeshInstance3D
var _core_skin: ShaderMaterial
var _leaf_from: PackedVector3Array = PackedVector3Array()
var _leaf_dice: PackedVector4Array = PackedVector4Array()
var _clock: float = 0.0
var _light: float = 0.0
var _beat: float = 0.0
var _beats_done: int = 0
var _radius: float = 1.0
## 1 = il gambo sale a destra. Sta dalla parte della coda.
var _side: float = 1.0
## La spirale chiusa: il verso di ogni pezzo e quanto è lungo.
var _shut_ways: PackedFloat32Array = PackedFloat32Array()
var _steps: PackedFloat32Array = PackedFloat32Array()


func build() -> void:
	_radius = maxf(cast.new_size.x, cast.new_size.y) * ROOM
	_side = -1.0 if cast.looks_right else 1.0
	_skin = _solid(cast.shell.ramp)
	_back_skin = _solid(PackedColorArray([cast.shell.husk_dark, cast.shell.ramp[0], cast.shell.ramp[1], cast.shell.ramp[2]]))
	_core_skin = _solid(PackedColorArray([cast.shell.husk_dark, cast.shell.husk_dark, cast.shell.husk_dark, cast.shell.husk_dark]))
	_read_spiral()
	if cast.to_stage == 2:
		for k: int in FAN:
			_fan.append(_frond(FAN_LINKS, _back_skin if k % 2 == 1 else _skin))
	_coil = _frond(LINKS, _skin)
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = _radius * 0.84
	disc.bottom_radius = disc.top_radius
	disc.height = 0.02
	disc.radial_segments = 14
	disc.rings = 1
	_core = _add(disc, _core_skin)
	_core.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, _radius, AHEAD * 0.6))
	_core.visible = false
	_scatter()


func step(phase: EvolutionTiming.Phase, at: float, share: float, delta: float) -> void:
	_clock += delta
	_beat = maxf(_beat - delta * 3.2, 0.0)
	var strengths: Vector4 = cast.shell.light_strengths
	var glow: float = 0.0
	match phase:
		EvolutionTiming.Phase.DESCEND:
			# Un germoglio si affaccia.
			_pose_coil(0.07 * smoothstep(0.55, 1.0, share), 0.0, 1.0)
		EvolutionTiming.Phase.SHUT:
			var grows: float = smoothstep(0.0, 1.0, minf(share * 1.1, 1.0))
			_pose_coil(lerpf(0.07, 1.0, grows), 0.0, 1.0)
			_core.visible = share > 0.9
			if share > 0.9:
				old_skin.set_shader_parameter(&"crumble", 1.0)
			_light = strengths.x * sin(PI * minf(share * 1.1, 1.0))
		EvolutionTiming.Phase.HUSH:
			while _beats_done < cast.timing.beats.size() and at >= cast.timing.beats[_beats_done]:
				_beats_done += 1
				_beat = 1.0
			_core.visible = true
			old_skin.set_shader_parameter(&"crumble", 1.0)
			# Si stringe un poco ogni volta, come se respirasse; prima di aprirsi si carica.
			var pushes: float = smoothstep(0.6, 1.0, share)
			glow = _beat * 0.8 + pushes * 0.7
			_pose_coil(1.0, -0.025 * _beat - 0.03 * pushes, 1.0)
			_light = strengths.y + (_beat * 0.7 + pushes * 0.6) * strengths.x
		EvolutionTiming.Phase.BREAK:
			_core.visible = false
			var opens: float = 1.0 - pow(1.0 - share, 2.2)
			glow = 0.7 * (1.0 - share)
			_pose_coil(1.0, opens * 0.86, 1.0)
			_open_fan(smoothstep(0.1, 1.0, share), 0.0)
			_drop(at)
			_light = eased(strengths.x, strengths.z, minf(share * 2.0, 1.0))
		EvolutionTiming.Phase.SHOWN:
			var after: float = smoothstep(0.0, 0.5, share)
			# Finisce di srotolarsi, oscilla e torna nella terra da cui è venuta.
			_pose_coil(1.0, minf(0.86 + 0.14 * after, 1.0), 1.0 - smoothstep(0.12, 0.62, share))
			_open_fan(1.0, smoothstep(0.25, 0.75, share))
			_drop(cast.timing.breaks + at)
			new_skin.set_shader_parameter(&"mark_glow", sin(PI * clampf((share - 0.25) / 0.7, 0.0, 1.0)))
			_light = lerpf(strengths.z, strengths.w, after)
		EvolutionTiming.Phase.NAMED:
			_pose_coil(0.0, 1.0, 0.0)
			_open_fan(1.0, 1.0)
			_drop(cast.timing.breaks + cast.timing.shown + at)
			new_skin.set_shader_parameter(&"mark_glow", 0.0)
			_light = lerpf(strengths.w, 0.0, share)
	new_skin.set_shader_parameter(&"clock", _clock)
	_core_skin.set_shader_parameter(&"flash", glow * 0.75)
	_skin.set_shader_parameter(&"flash", glow * 0.16)


func light() -> float:
	return _light


func finish() -> void:
	visible = false
	_light = 0.0
	new_skin.set_shader_parameter(&"mark_glow", 0.0)


# --- La spirale ---

# Un tratto dritto che sale da terra, poi la spirale verso il mezzo. Si tiene come versi e passi, così srotolarla è
# solo raddrizzare i versi.
func _read_spiral() -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var inner: float = _radius * 0.1
	for k: int in LINKS + 1:
		var s: float = float(k) / LINKS
		if s < 0.08:
			points.append(Vector2(_radius * 0.96, lerpf(-0.05, _radius, s / 0.08)))
			continue
		# Passi più fitti verso il mezzo, dove la curva è più stretta.
		var turn: float = TAU * TURNS * pow((s - 0.08) / 0.92, 0.82)
		var wide: float = lerpf(_radius * 0.96, inner, turn / (TAU * TURNS)) - _radius * 0.13 * smoothstep(0.0, 1.2, turn)
		points.append(Vector2(cos(turn), sin(turn)) * maxf(wide, inner * 0.6) + Vector2(0.0, _radius))
	var before: float = PI * 0.5
	for k: int in LINKS:
		var way: Vector2 = points[k + 1] - points[k]
		# Di seguito, senza salti di un giro intero: se no srotolandosi si annoderebbe.
		before += angle_difference(before, way.angle())
		_shut_ways.append(before)
		_steps.append(way.length())


# grown = quanta ne è cresciuta; opened = quanto è srotolata (sotto zero si stringe); tall = quanto è alta ancora.
func _pose_coil(grown: float, opened: float, tall: float) -> void:
	var at: Vector2 = Vector2(_radius * 0.96, -0.05)
	var tip: float = grown * LINKS
	var free: float = clampf(opened, 0.0, 1.0)
	var band: float = _radius / TURNS * 0.92
	_coil.places.resize(LINKS)
	_coil.ways.resize(LINKS)
	for k: int in LINKS:
		var s: float = float(k) / LINKS
		var way: float = _shut_ways[k]
		if opened > 0.0:
			# Si srotola dal piede: la cima resta arricciata fino all'ultimo.
			var loose: float = smoothstep(s * 0.75, s * 0.75 + 0.25, free * 1.02)
			var straight: float = PI * 0.5 - 0.34 * free * sin(s * 2.6) + 0.1 * sin(_clock * 9.0 + s * 4.0) * (1.0 - free) + 4.6 * smoothstep(0.55, 1.0, s)
			way = lerpf(way, straight, loose)
		else:
			way += opened * 3.0 * s
		# La punta che cresce fa da sé il suo ricciolo.
		way += 1.1 * smoothstep(tip - 9.0, tip, float(k)) * float(grown < 0.995)
		var long: float = _steps[k] * lerpf(1.0, LONG_FREE, free) * tall
		_coil.places[k] = at
		_coil.ways[k] = way
		at += Vector2.from_angle(way) * long
	var stretch: float = lerpf(1.0, LONG_FREE, free) * tall
	for k: int in LINKS:
		var s: float = float(k) / LINKS
		var here: float = smoothstep(tip, tip - 5.0, float(k)) if grown < 0.995 else 1.0
		var wide: float = band * lerpf(1.0, 0.62, s) * lerpf(1.0, 0.62, free) * (0.6 + 0.45 * smoothstep(0.0, 0.1, s)) * here * tall
		# La spirale è una cupola: il mezzo sta più avanti.
		_put_link(_coil, k, _coil.places[k], _coil.ways[k], maxf(_steps[k] * stretch, 0.0), wide, AHEAD + 0.2 * _radius * s * (1.0 - free), lerpf(0.55, 1.0, free) * here, s)


# --- Il ventaglio (stadio 3) ---

# opened = da un mazzo chiuso al ventaglio; gone = quanto si è ritirato nei punti del corpo nuovo.
func _open_fan(opened: float, gone: float) -> void:
	for n: int in _fan.size():
		var frond: Frond = _fan[n]
		var side: float = lerpf(-1.0, 1.0, float(n) / (_fan.size() - 1))
		var opens: float = smoothstep(0.12 * absf(side), 0.7 + 0.3 * absf(side), opened)
		var way: float = PI * 0.5 - side * 1.0 * opens
		var long: float = _radius * (2.0 - 0.35 * absf(side)) * lerpf(0.25, 1.0, opens) * (1.0 - gone)
		var at: Vector2 = Vector2(0.0, _radius * 0.35)
		frond.places.resize(FAN_LINKS)
		for k: int in FAN_LINKS:
			var s: float = float(k) / FAN_LINKS
			# Il ricciolo in cima si apre per ultimo e un poco resta.
			var turns: float = way - side * 0.7 * s * opens - signf(side + 0.01) * lerpf(5.0, 3.6, opens) * smoothstep(0.66, 1.0, s)
			var wide: float = _radius * 0.14 * (1.0 - 0.6 * s) * (1.0 - gone) * smoothstep(0.0, 0.2, opened)
			_put_link(frond, k, at, turns, long / FAN_LINKS, wide, -0.1 - 0.03 * absf(side), 1.25 * opens * sin(PI * (0.12 + 0.8 * s)) + 0.05, s)
			at += Vector2.from_angle(turns) * long / FAN_LINKS


# --- Le foglie che volano ---

func _scatter() -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 31
	_loose = _many(_leaf_shape(), _skin, LEAVES)
	for k: int in LEAVES:
		var turn: float = dice.randf() * TAU
		_leaf_from.append(Vector3(cos(turn) * _radius * dice.randf_range(0.3, 1.0), _radius + sin(turn) * _radius * dice.randf_range(0.3, 1.0), AHEAD + 0.1))
		_leaf_dice.append(Vector4(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
		_loose.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))


func _drop(at: float) -> void:
	for k: int in LEAVES:
		var mine: Vector4 = _leaf_dice[k]
		var lasts: float = 1.0 + 1.1 * mine.w
		var size: float = _radius * 0.2 * (0.6 + 0.7 * mine.z) * smoothstep(0.0, 0.06, at) * (1.0 - smoothstep(0.7, 1.0, at / lasts))
		var out: Vector3 = (_leaf_from[k] - Vector3(0.0, _radius * 0.8, 0.0)) * (1.0 - exp(-at * 3.0)) * (0.7 + mine.x)
		# Cadono cullandosi.
		var place: Vector3 = _leaf_from[k] + out + Vector3(sin(at * 4.0 + mine.y * 9.0) * 0.12 * at, 0.5 * at - 0.85 * at * at * (0.5 + 0.5 * mine.z), 0.0) * _radius
		place.y = maxf(place.y, 0.03)
		var turned: Basis = Basis.from_euler(Vector3(sin(at * 5.0 + mine.x * 7.0) * 1.1, mine.y * 6.0 + at * 2.0, mine.z * 6.0 + at * 3.0 * (mine.x - 0.5)))
		_loose.set_instance_transform(k, Transform3D(turned.scaled(Vector3.ONE * maxf(size, 0.0001)), place))


# --- Le forme ---

func _frond(count: int, material: ShaderMaterial) -> Frond:
	var frond: Frond = Frond.new()
	frond.count = count
	frond.stem = _many(_link_shape(), material, count)
	frond.leaves = _many(_leaf_shape(), material, count * 2)
	return frond


# Un pezzo di gambo e le sue due foglioline. leafy = quanto sono aperte.
func _put_link(frond: Frond, k: int, at: Vector2, way: float, long: float, wide: float, ahead: float, leafy: float, s: float) -> void:
	var place: Vector3 = Vector3(at.x * _side, at.y, ahead)
	var turn: float = way if _side > 0.0 else PI - way
	var along: Basis = Basis(Vector3.BACK, turn)
	var thick: float = maxf(wide, 0.0001)
	frond.stem.set_instance_transform(k, Transform3D(along.scaled_local(Vector3(maxf(long, 0.0001) * 1.25, thick, thick * 0.8)), place))
	for n: int in 2:
		var side: float = 1.0 if n == 0 else -1.0
		# Dalla parte di dentro della spirale sono chiuse sul gambo.
		var outer: float = 1.0 if side * _side < 0.0 else clampf(leafy * 1.6 - 0.9, 0.0, 1.0)
		var size: float = (thick * (1.05 - 0.4 * s) + _radius * 0.05) * outer * leafy * (0.85 + 0.3 * float(k % 2))
		var leans: Basis = Basis(Vector3.BACK, turn + side * 1.05) * Basis(Vector3.RIGHT, 0.5 * side)
		frond.leaves.set_instance_transform(k * 2 + n, Transform3D(leans.scaled(Vector3.ONE * maxf(size, 0.0001)), place + along.y * side * thick * 0.42 + Vector3(0.0, 0.0, 0.02 * float(k % 2))))


# Un gambo lungo 1 lungo x, a sei lati, un filo più grosso dove comincia.
func _link_shape() -> Mesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in 6:
		var a: Vector3 = Vector3.UP.rotated(Vector3.RIGHT, TAU / 6.0 * k) * 0.5
		var b: Vector3 = Vector3.UP.rotated(Vector3.RIGHT, TAU / 6.0 * (k + 1)) * 0.5
		_face(tool, [a * 1.06, b * 1.06, b * 0.9 + Vector3.RIGHT])
		_face(tool, [a * 1.06, b * 0.9 + Vector3.RIGHT, a * 0.9 + Vector3.RIGHT])
	return tool.commit()


# Una fogliolina lunga 1 lungo x: due falde piegate lungo la costa.
func _leaf_shape() -> Mesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip: Vector3 = Vector3(1.0, 0.06, 0.0)
	for side: float in [1.0, -1.0] as Array[float]:
		_face(tool, [Vector3.ZERO, Vector3(0.38, 0.27 * side, 0.1), tip])
	return tool.commit()


func _face(tool: SurfaceTool, points: Array) -> void:
	var normal: Vector3 = ((points[1] as Vector3) - (points[0] as Vector3)).cross((points[2] as Vector3) - (points[0] as Vector3)).normalized()
	for point: Vector3 in points:
		tool.set_normal(normal)
		tool.set_color(Color(0.5, 0.0, 0.0))
		tool.add_vertex(point)


func _many(shape: Mesh, material: ShaderMaterial, count: int) -> MultiMesh:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = shape
	many.instance_count = count
	var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
	view.multimesh = many
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.extra_cull_margin = 8.0
	add_child(view)
	return many


func _solid(ramp: PackedColorArray) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SOLID
	material.set_shader_parameter(&"ramp", ramp)
	material.set_shader_parameter(&"inner", cast.shell.light)
	return material


func _add(mesh: Mesh, material: ShaderMaterial) -> MeshInstance3D:
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	return view
