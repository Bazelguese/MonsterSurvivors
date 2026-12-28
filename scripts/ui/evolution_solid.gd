class_name EvolutionSolid
extends EvolutionShell
## La parte comune degli involucri fatti di pezzi veri (pietra, piastre): lastre con uno spessore, a pochi piani
## netti, che arrivano una per una, si chiudono attorno al mostro e alla fine volano via, cadono e si posano.
## Chi la estende dice com'è fatto il guscio e da dove arriva ogni pezzo. Qualcuno dei pezzi resta addosso al
## corpo nuovo: vola sui suoi punti (evolution_marks) e lì si fonde.

const SOLID: Shader = preload("res://shaders/evolve_solid.gdshader")
## Quanto è tirato giù un pezzo che vola (unità al secondo, per secondo), e quanto rimbalza.
const WEIGHT: float = 9.0
const BOUNCE: float = 0.28
## Il guscio, in mezze larghezze e altezze del mostro nuovo.
const ROOM: Vector2 = Vector2(1.12, 1.06)


## Un pezzo e la sua strada.
class Piece:
	var node: MeshInstance3D
	## Dove sta chiuso, da dove parte, e il punto verso cui curva arrivando.
	var home: Transform3D
	var away: Transform3D
	var over: Vector3
	## Quando parte e quanto ci mette (parte del momento in cui l'involucro si chiude).
	var starts: float = 0.0
	var lasts: float = 0.3
	## Quando si rompe: in che secondo si stacca, come vola, come gira.
	var leaves: float = 0.0
	var speed: Vector3
	var axis: Vector3 = Vector3.UP
	var spin: float = 0.0
	var size: float = 0.3
	## Il punto del corpo nuovo su cui va a fondersi (-1 = cade a terra).
	var mark: int = -1
	var from: Transform3D
	var loose: bool = false


var _pieces: Array[Piece] = []
var _stone: ShaderMaterial
var _core: MeshInstance3D
var _core_skin: ShaderMaterial
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
var _clock: float = 0.0
var _light: float = 0.0
var _beat: float = 0.0
var _beats_done: int = 0
var _landed: int = 0
## Mezza larghezza, altezza e mezza profondità del guscio.
var _half: Vector3
## Il su del mondo, visto da dentro il riquadro.
var _up: Vector3 = Vector3.UP
## Il verso del terreno lì sotto (sui pendii i pezzi si posano sul pendio).
var _ground: Vector3 = Vector3.UP


## I pezzi, uno per uno (chi estende).
func _make_pieces() -> void:
	pass


## Quello che si muove di suo oltre ai pezzi (bulloni, cristalli...).
func _step_more(_phase: EvolutionTiming.Phase, _at: float, _share: float, _delta: float) -> void:
	pass


func build() -> void:
	_dice.seed = 23
	_half = Vector3(cast.new_size.x * 0.5 * ROOM.x, cast.new_size.y * ROOM.y, cast.new_size.x * 0.34)
	_stone = _solid(cast.shell.ramp)
	_make_pieces()
	_core_skin = _solid(PackedColorArray([cast.shell.husk_dark, cast.shell.husk_dark, cast.shell.husk_dark, cast.shell.husk_dark]))
	_core = _add(_ball(), _core_skin)
	_core.visible = false
	for piece: Piece in _pieces:
		piece.node.transform = piece.away
		piece.node.visible = false


func step(phase: EvolutionTiming.Phase, at: float, share: float, delta: float) -> void:
	_clock += delta
	_beat = maxf(_beat - delta * 3.2, 0.0)
	_up = (global_basis.inverse() * Vector3.UP).normalized()
	_ground = (global_basis.inverse() * TerrainData.lean(terrain, cast.at).y).normalized()
	var strengths: Vector4 = cast.shell.light_strengths
	var glow: float = 0.0
	match phase:
		EvolutionTiming.Phase.SHUT:
			_close(share)
			_light = strengths.x * sin(PI * minf(share * 1.2, 1.0))
			glow = 0.35 * sin(PI * minf(share * 1.2, 1.0))
		EvolutionTiming.Phase.HUSH:
			_close(1.0)
			while _beats_done < cast.timing.beats.size() and at >= cast.timing.beats[_beats_done]:
				_beats_done += 1
				_beat = 1.0
			# Prima di rompersi, da dentro spinge: le fessure si accendono.
			var pushes: float = smoothstep(0.6, 1.0, share)
			glow = _beat * 0.9 + pushes * 0.8
			_swell(_beat * 0.022 + pushes * 0.03, pushes)
			_light = strengths.y + _beat * strengths.x * 0.7 + pushes * strengths.x * 0.5
		EvolutionTiming.Phase.BREAK:
			_swell(0.03, 0.0)
			_burst(at, delta)
			glow = lerpf(1.0, 0.5, share)
			_light = eased(strengths.x, strengths.z, minf(share * 3.0, 1.0))
		EvolutionTiming.Phase.SHOWN:
			_burst(cast.timing.breaks + at, delta)
			glow = lerpf(0.5, 0.0, minf(share * 2.0, 1.0))
			new_skin.set_shader_parameter(&"mark_glow", sin(PI * clampf((share - 0.25) / 0.7, 0.0, 1.0)))
			_light = lerpf(strengths.z, strengths.w, smoothstep(0.0, 0.7, share))
		EvolutionTiming.Phase.NAMED:
			_burst(cast.timing.breaks + cast.timing.shown + at, delta)
			new_skin.set_shader_parameter(&"mark_glow", 0.0)
			_sink(share)
			_light = lerpf(strengths.w, 0.0, share)
	new_skin.set_shader_parameter(&"clock", _clock)
	_stone.set_shader_parameter(&"glow", glow)
	_core_skin.set_shader_parameter(&"flash", glow)
	_step_more(phase, at, share, delta)


func light() -> float:
	return _light


func finish() -> void:
	visible = false
	_light = 0.0
	new_skin.set_shader_parameter(&"mark_glow", 0.0)


# --- Si chiude ---

func _close(share: float) -> void:
	var shut: bool = true
	for piece: Piece in _pieces:
		var way: float = clampf((share - piece.starts) / piece.lasts, 0.0, 1.0)
		piece.node.visible = way > 0.0
		shut = shut and way >= 1.0
		piece.node.transform = _arriving(piece, way)
	# Chiuso del tutto, dentro è buio: nelle fessure si vede solo quello.
	_core.visible = shut
	if shut:
		old_skin.set_shader_parameter(&"crumble", 1.0)


# A che punto è un pezzo che arriva: si alza piano, poi va al suo posto di colpo.
func _arriving(piece: Piece, way: float) -> Transform3D:
	if way >= 1.0:
		return piece.home
	var k: float = way * way * (2.2 - 1.2 * way)
	var a: Vector3 = piece.away.origin.lerp(piece.over, k)
	var b: Vector3 = piece.over.lerp(piece.home.origin, k)
	var turned: Basis = Basis(piece.away.basis.get_rotation_quaternion().slerp(piece.home.basis.get_rotation_quaternion(), k))
	return Transform3D(turned.scaled(Vector3.ONE * lerpf(0.55, 1.0, minf(way * 3.0, 1.0))), a.lerp(b, k))


# Il guscio chiuso si gonfia un poco (e trema, se da dentro spinge).
func _swell(much: float, trembles: float) -> void:
	var middle: Vector3 = Vector3(0.0, _half.y * 0.45, 0.0)
	for k: int in _pieces.size():
		var piece: Piece = _pieces[k]
		if piece.loose:
			continue
		var out: Vector3 = (piece.home.origin - middle) * much * (1.0 + 0.8 * sin(k * 2.4))
		var shiver: Vector3 = Vector3(sin(_clock * 71.0 + k), sin(_clock * 83.0 + k * 1.7), 0.0) * 0.008 * trembles
		piece.node.transform = Transform3D(piece.home.basis, piece.home.origin + out + shiver)


# --- Si rompe ---

func _burst(at: float, delta: float) -> void:
	_core.visible = false
	for piece: Piece in _pieces:
		if at < piece.leaves:
			continue
		if not piece.loose:
			piece.loose = true
			piece.from = piece.node.transform
		if piece.mark >= 0:
			_onto_body(piece, at - piece.leaves)
		else:
			_go(piece, at - piece.leaves, delta)


# Come se ne va un pezzo staccato (at = da quanti secondi). Di norma vola via.
func _go(piece: Piece, _at: float, delta: float) -> void:
	_fly(piece, delta)


func _fly(piece: Piece, delta: float) -> void:
	piece.speed -= _up * WEIGHT * delta
	var node: MeshInstance3D = piece.node
	var place: Vector3 = node.position + piece.speed * delta
	var high: float = place.dot(_ground)
	var rests: float = piece.size * 0.32
	if high < rests and piece.speed.dot(_ground) < 0.0:
		# A terra: un rimbalzo, poi scivola e si ferma.
		place += _ground * (rests - high)
		var falls: float = piece.speed.dot(_ground)
		piece.speed -= _ground * falls
		piece.speed = piece.speed * 0.45 - _ground * falls * BOUNCE * (1.0 if falls < -1.2 else 0.0)
		piece.spin *= 0.35
	node.position = place
	if absf(piece.spin) > 0.05:
		node.basis = node.basis.rotated(piece.axis, piece.spin * delta)


# Va sul suo punto del corpo nuovo, rimpicciolisce e ci si fonde.
func _onto_body(piece: Piece, at: float) -> void:
	var share: float = clampf(at / (cast.timing.breaks * 0.6 + cast.timing.shown * 0.42), 0.0, 1.0)
	var spot: Vector3 = _mark_place(piece.mark)
	var k: float = smoothstep(0.0, 1.0, share)
	var over: Vector3 = piece.from.origin + piece.speed * 0.22
	var place: Vector3 = piece.from.origin.lerp(over, k).lerp(over.lerp(spot, k), k)
	var small: float = lerpf(1.0, clampf(_mark_size(piece.mark) * 1.5 / piece.size, 0.2, 1.0), k) * (1.0 - smoothstep(0.86, 1.0, share))
	piece.node.visible = share < 1.0
	piece.node.transform = Transform3D(piece.from.basis.rotated(piece.axis, piece.spin * 0.12 * k).scaled(Vector3.ONE * maxf(small, 0.01)), place)


# I pezzi a terra affondano.
func _sink(share: float) -> void:
	for k: int in _pieces.size():
		var piece: Piece = _pieces[k]
		var small: float = 1.0 - smoothstep(0.1 + 0.4 * fmod(k * 0.37, 1.0), 0.45 + 0.4 * fmod(k * 0.37, 1.0), share)
		if piece.mark < 0:
			piece.node.visible = small > 0.01
			piece.node.scale = Vector3.ONE * maxf(small, 0.01)


# Dove sta un punto del corpo nuovo, nel riquadro.
func _mark_place(mark: int) -> Vector3:
	var point: Vector3 = cast.new_stage().evolution_marks[mark]
	return Vector3((point.x - 0.5) * cast.new_side * (-1.0 if cast.looks_right else 1.0), (1.0 - point.y) * cast.new_side, 0.12)


func _mark_size(mark: int) -> float:
	return cast.new_stage().evolution_marks[mark].z * cast.new_side


# Come vola via un pezzo: verso fuori, di lato più che verso chi guarda, così il corpo nuovo si vede subito.
func _throw(piece: Piece, strong: float, high: float) -> void:
	var out: Vector3 = piece.home.origin - Vector3(0.0, _half.y * 0.4, 0.0)
	var side: float = signf(out.x) if absf(out.x) > 0.04 else (1.0 if _dice.randf() < 0.5 else -1.0)
	var reach: float = maxf(_half.x, _half.y)
	piece.speed = Vector3(side * _dice.randf_range(0.8, 1.5) * strong * (0.95 + 0.6 * absf(out.x) / _half.x), _dice.randf_range(0.5, 1.2) * high + maxf(out.y, 0.0) * 0.9, _dice.randf_range(-0.7, 0.4)) * reach * 1.25
	piece.axis = Vector3(_dice.randf_range(-1.0, 1.0), _dice.randf_range(-1.0, 1.0), _dice.randf_range(-1.0, 1.0)).normalized()
	piece.spin = _dice.randf_range(4.0, 10.0)


# --- Le forme ---

func _solid(ramp: PackedColorArray) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SOLID
	material.set_shader_parameter(&"ramp", ramp)
	material.set_shader_parameter(&"inner", cast.shell.light)
	return material


func _add(mesh: Mesh, material: ShaderMaterial, parent: Node3D = null) -> MeshInstance3D:
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else self).add_child(view)
	return view


# Un pezzo fatto da quel contorno (i punti in fila, a mano sinistra visto da fuori): di fuori quei punti, di dentro gli
# stessi portati verso il mezzo. pulls = di quanto sta staccato dai vicini; raised = di quanto è rialzata la faccia di fuori,
# flat = quanta ne resta piana (0 = una punta sbozzata, come la pietra; 0.8 = un bordo smussato, come una lamiera).
func _slab(outline: PackedVector3Array, thick: float, pulls: float, tone: float, raised: float, flat: float) -> Piece:
	var middle: Vector3 = Vector3.ZERO
	for point: Vector3 in outline:
		middle += point / outline.size()
	var heart: Vector3 = Vector3(0.0, middle.y * 0.75, 0.0)
	var outside: PackedVector3Array = PackedVector3Array()
	var inside: PackedVector3Array = PackedVector3Array()
	for point: Vector3 in outline:
		var near: Vector3 = point.move_toward(middle, pulls)
		outside.append(near - middle)
		inside.append(near.move_toward(heart, thick) * 1.0 - middle)
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count: int = outline.size()
	var top: Vector3 = (middle - heart).normalized() * raised
	if flat <= 0.0:
		top += outside[_dice.randi() % count] * 0.3
	for k: int in count:
		var next: int = (k + 1) % count
		if flat <= 0.0:
			_face(tool, [outside[k], outside[next], top], tone + _dice.randf_range(-0.05, 0.05), 0.0)
			continue
		var a: Vector3 = outside[k] * flat + top
		var b: Vector3 = outside[next] * flat + top
		_face(tool, [outside[k], outside[next], b], tone + 0.06, 0.0)
		_face(tool, [outside[k], b, a], tone + 0.06, 0.0)
		_face(tool, [a, b, top], tone, 0.0)
	for k: int in range(1, count - 1):
		_face(tool, [inside[0], inside[k + 1], inside[k]], 0.38, 1.0)
	for k: int in count:
		var next: int = (k + 1) % count
		_face(tool, [outside[k], inside[k], inside[next]], tone - 0.12, 0.35)
		_face(tool, [outside[k], inside[next], outside[next]], tone - 0.12, 0.35)
	var piece: Piece = Piece.new()
	piece.node = _add(tool.commit(), _stone)
	piece.home = Transform3D(Basis.IDENTITY, middle)
	piece.size = outside[0].distance_to(outside[count / 2])
	_pieces.append(piece)
	return piece


func _face(tool: SurfaceTool, points: Array, tone: float, within: float) -> void:
	var normal: Vector3 = ((points[1] as Vector3) - (points[0] as Vector3)).cross((points[2] as Vector3) - (points[0] as Vector3)).normalized()
	for point: Vector3 in points:
		tool.set_normal(normal)
		tool.set_color(Color(clampf(tone, 0.0, 1.0), within, 0.0))
		tool.add_vertex(point)


# Il buio di dentro: il guscio stesso, appena più piccolo.
func _ball() -> Mesh:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 10
	ball.rings = 6
	var arrays: Array = ball.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for k: int in points.size():
		points[k] = Vector3(points[k].x * _half.x * 0.8, (points[k].y * 0.5 + 0.5) * _half.y * 0.92, points[k].z * _half.z * 0.72)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# Un punto del guscio: high = da 0 (terra) a 1 (cima), around = gradi, 0 verso chi guarda. swell(high) = quanto è largo lì.
func _on_shell(wide: float, high: float, around: float) -> Vector3:
	var turn: float = deg_to_rad(around)
	return Vector3(sin(turn) * _half.x * wide, high * _half.y, cos(turn) * _half.z * wide)
