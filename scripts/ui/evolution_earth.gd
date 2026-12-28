class_name EvolutionEarth
extends EvolutionSolid
## La terra (talpa): dal terreno si alzano lastre di pietra e si chiudono in un sasso. Verso lo stadio 2 il sasso si
## spacca e un pezzo le resta sulla schiena; verso lo stadio 3 dalle crepe escono prima i cristalli.

## Quanti anelli di lastre e quante per anello; quanto è largo il sasso a ogni quota (da terra alla cima).
const RINGS: PackedFloat32Array = [0.0, 0.26, 0.55, 0.82, 1.0]
const WIDTHS: PackedFloat32Array = [0.94, 1.04, 0.95, 0.62, 0.16]
const AROUND: int = 9
## I cristalli che bucano il sasso: da che parte (x, y, z), lunghi quanto (parte della mezza larghezza), di che colore.
const SPIKES: Array[Array] = [[Vector3(-0.25, 0.9, 0.4), 0.85, 0], [Vector3(0.45, 0.75, 0.45), 0.7, 1], [Vector3(-0.8, 0.5, 0.35), 0.75, 2], [Vector3(0.85, 0.3, 0.4), 0.62, 3],
	[Vector3(0.1, 0.35, 0.95), 0.5, 0], [Vector3(-0.45, 0.15, 0.85), 0.42, 1]]
const GEMS: Array[PackedColorArray] = [
	[Color(0.09, 0.3, 0.36), Color(0.2, 0.55, 0.58), Color(0.36, 0.78, 0.76), Color(0.74, 0.97, 0.93)],
	[Color(0.08, 0.3, 0.17), Color(0.16, 0.52, 0.28), Color(0.3, 0.75, 0.42), Color(0.72, 0.96, 0.75)],
	[Color(0.44, 0.23, 0.04), Color(0.7, 0.42, 0.07), Color(0.9, 0.66, 0.16), Color(1.0, 0.9, 0.55)],
	[Color(0.09, 0.17, 0.42), Color(0.17, 0.33, 0.68), Color(0.3, 0.53, 0.87), Color(0.68, 0.84, 1.0)]]

## I cristalli: il nodo, da dove spunta, quando (parte della rottura).
var _spikes: Array[MeshInstance3D] = []
var _spike_ways: Array[Vector3] = []


func _make_pieces() -> void:
	# I punti del sasso, storti ma in comune fra vicini: così chiuso non ha buchi.
	var points: Array[PackedVector3Array] = []
	for ring: int in RINGS.size():
		var row: PackedVector3Array = PackedVector3Array()
		for k: int in AROUND:
			var lump: float = _dice.randf_range(0.86, 1.1)
			var rise: float = _dice.randf_range(-0.07, 0.06) if ring > 0 else 0.0
			row.append(_on_shell(WIDTHS[ring] * lump, clampf(RINGS[ring] + rise, 0.0, 1.0), 360.0 / AROUND * (k + 0.5 * (ring % 2) + _dice.randf_range(-0.16, 0.16))))
		points.append(row)
	for ring: int in RINGS.size() - 1:
		for k: int in AROUND:
			var next: int = (k + 1) % AROUND
			var a: Vector3 = points[ring][k]
			var b: Vector3 = points[ring][next]
			var c: Vector3 = points[ring + 1][next]
			var d: Vector3 = points[ring + 1][k]
			# Gli anelli sono sfalsati: si prendono i quattro angoli in un verso o nell'altro.
			if ring % 2 == 1:
				c = points[ring + 1][(next + 1) % AROUND]
				d = points[ring + 1][next]
			if _dice.randf() < 0.3 and ring < 3:
				_place_slab(PackedVector3Array([a, b, c]), ring)
				_place_slab(PackedVector3Array([a, c, d]), ring)
			else:
				_place_slab(PackedVector3Array([a, b, c, d]), ring)
	_place_slab(points[-1], RINGS.size() - 1)
	_choose_kept()
	if cast.to_stage == 2:
		_make_spikes()


func _place_slab(outline: PackedVector3Array, ring: int) -> void:
	var piece: Piece = _slab(outline, 0.13 * _half.x, 0.012, _dice.randf_range(0.38, 0.54), _dice.randf_range(0.05, 0.13) * _half.x, 0.0)
	var home: Vector3 = piece.home.origin
	var out: Vector3 = Vector3(home.x, 0.0, home.z).normalized() if Vector2(home.x, home.z).length() > 0.05 else Vector3(0.0, 0.0, 1.0)
	# Parte distesa sotto la terra smossa, più in là; si alza e poi ci sbatte contro.
	var tilt: Basis = Basis(out.cross(Vector3.UP).normalized(), deg_to_rad(_dice.randf_range(70.0, 105.0)))
	piece.away = Transform3D(tilt.rotated(Vector3.UP, _dice.randf_range(-0.6, 0.6)), Vector3(home.x, 0.0, home.z) + out * _half.x * _dice.randf_range(0.35, 0.6) - Vector3.UP * (piece.size * 0.5 + 0.1))
	piece.over = home + out * _half.x * 0.62 + Vector3.UP * _half.y * 0.2
	piece.starts = ring * 0.13 + _dice.randf_range(0.0, 0.12)
	piece.lasts = 0.32
	_throw(piece, 1.0, 1.1)
	piece.leaves = 0.0 if cast.to_stage == 1 else cast.timing.breaks * 0.34 + _dice.randf_range(0.0, 0.05)


# Quelle in alto restano addosso al corpo nuovo, sui suoi punti.
func _choose_kept() -> void:
	var marks: int = cast.new_stage().evolution_marks.size()
	for mark: int in marks:
		var best: Piece = null
		var near: float = INF
		for piece: Piece in _pieces:
			var far: float = piece.home.origin.distance_to(_mark_place(mark) + Vector3(0.0, 0.1, _half.z * 0.5))
			if piece.mark < 0 and far < near:
				near = far
				best = piece
		best.mark = mark


func _make_spikes() -> void:
	for spike: Array in SPIKES:
		var way: Vector3 = (spike[0] as Vector3).normalized()
		var long: float = (spike[1] as float) * _half.x
		var view: MeshInstance3D = _add(_gem(long * 0.26, long), _solid(GEMS[spike[2]]))
		(view.material_override as ShaderMaterial).set_shader_parameter(&"inner", GEMS[spike[2]][3])
		view.visible = false
		_spikes.append(view)
		_spike_ways.append(way)


# Un cristallo: un prisma a sei facce con la punta storta, che cresce lungo la sua y.
func _gem(wide: float, long: float) -> Mesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip: Vector3 = Vector3(wide * 0.2, long, 0.0)
	for k: int in 6:
		var a: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU / 6.0 * k) * wide
		var b: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU / 6.0 * (k + 1)) * wide
		var high: Vector3 = Vector3.UP * long * 0.68
		_face(tool, [a * 0.8, a + high, b + high], 0.5 + 0.06 * (k % 3 - 1), 0.0)
		_face(tool, [a * 0.8, b + high, b * 0.8], 0.5 + 0.06 * (k % 3 - 1), 0.0)
		_face(tool, [a + high, tip, b + high], 0.6, 0.0)
	return tool.commit()


func _step_more(phase: EvolutionTiming.Phase, at: float, share: float, _delta: float) -> void:
	for k: int in _spikes.size():
		var grows: float = 0.0
		var leaves: float = 0.0
		if phase == EvolutionTiming.Phase.HUSH:
			# Le punte si affacciano appena, prima del colpo.
			grows = 0.3 * smoothstep(0.72, 1.0, share)
		elif phase == EvolutionTiming.Phase.BREAK:
			grows = lerpf(0.3, 1.0, 1.0 - pow(1.0 - clampf((at - k * 0.025) / (cast.timing.breaks * 0.4), 0.0, 1.0), 3.0))
			leaves = smoothstep(0.45, 1.0, share) * 0.6
		elif phase == EvolutionTiming.Phase.SHOWN:
			grows = 1.0
			leaves = 0.6 + 0.4 * smoothstep(0.0, 0.3, share)
		var view: MeshInstance3D = _spikes[k]
		view.visible = grows > 0.0 and leaves < 1.0
		if not view.visible:
			continue
		var way: Vector3 = _spike_ways[k]
		var root: Vector3 = Vector3(way.x * _half.x, _half.y * 0.42 + way.y * _half.y * 0.5, way.z * _half.z) * 0.72
		var marks: int = cast.new_stage().evolution_marks.size()
		if leaves > 0.0 and marks > 0:
			root = root.lerp(_mark_place(k % marks), leaves)
		view.transform = Transform3D(Basis(Quaternion(Vector3.UP, way)).scaled_local(Vector3(1.0, grows, 1.0) * (1.0 - leaves * 0.85)), root)
