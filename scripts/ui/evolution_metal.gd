class_name EvolutionMetal
extends EvolutionSolid
## Il metallo (tartaruga): piastre che salgono una fila dopo l'altra, da sotto quella di prima, e si imbullonano.
## Verso lo stadio 2 saltano via, e quattro le restano addosso (le pinne e l'elmo); verso lo stadio 3 la cupola si
## apre a spicchi, come i portoni di una fortezza, e le punte vanno sul suo guscio.

const RINGS: PackedFloat32Array = [0.0, 0.34, 0.7, 0.94]
const WIDTHS: PackedFloat32Array = [1.0, 1.04, 0.78, 0.3]
const AROUND: int = 8
## A che grado comincia la prima piastra: così una sta dritta davanti a chi guarda.
const TURNED: float = 22.5
## Di quanto si apre uno spicchio (gradi) e in quanto (parte della rottura).
const OPENS: float = 104.0
## I bulloni: quanto partono staccati (unità) e in quanto si avvitano (parte della chiusura).
const BOLT_OUT: float = 0.34
const BOLT_LASTS: float = 0.12

var _bolts: Array[MeshInstance3D] = []
var _bolt_homes: Array[Vector3] = []
var _bolt_ways: Array[Vector3] = []
var _bolt_starts: PackedFloat32Array = PackedFloat32Array()
## Per ogni pezzo: a quale spicchio appartiene (-1 = la cima).
var _slice: Dictionary[Piece, int] = {}


func _make_pieces() -> void:
	_stone.set_shader_parameter(&"shine", 0.7)
	for ring: int in RINGS.size() - 1:
		for k: int in AROUND:
			var a: float = TURNED + 360.0 / AROUND * k
			var b: float = a + 360.0 / AROUND
			var piece: Piece = _slab(PackedVector3Array([_on_shell(WIDTHS[ring], RINGS[ring], a), _on_shell(WIDTHS[ring], RINGS[ring], b), _on_shell(WIDTHS[ring + 1], RINGS[ring + 1], b), _on_shell(WIDTHS[ring + 1], RINGS[ring + 1], a)]), 0.09 * _half.x, 0.014, 0.4 + 0.04 * (k % 2), 0.045 * _half.x, 0.84)
			_slice[piece] = k
			# Sale da dietro la fila di sotto (la prima da sotto terra), stretta contro il corpo.
			var home: Vector3 = piece.home.origin
			var below: Vector3 = Vector3(home.x * 0.86, home.y - _half.y * (0.36 if ring > 0 else 0.5), home.z * 0.86)
			piece.away = Transform3D(Basis.IDENTITY, below)
			piece.over = Vector3(home.x * 1.1, home.y - _half.y * 0.06, home.z * 1.1)
			piece.starts = 0.02 + ring * 0.21 + 0.025 * ((k * 3) % AROUND)
			piece.lasts = 0.13
			_leave(piece, 0.0 if cast.to_stage == 1 else cast.timing.breaks * 0.05 * k)
			_put_bolts(piece, ring)
	var cap: PackedVector3Array = PackedVector3Array()
	for k: int in AROUND:
		cap.append(_on_shell(WIDTHS[-1], RINGS[-1], TURNED + 360.0 / AROUND * k))
	var top: Piece = _slab(cap, 0.08 * _half.x, 0.012, 0.42, 0.05 * _half.x, 0.7)
	_slice[top] = -1
	top.away = Transform3D(Basis.IDENTITY.rotated(Vector3.UP, 2.4), top.home.origin + Vector3.UP * _half.y * 0.45)
	top.over = top.home.origin + Vector3.UP * _half.y * 0.2
	top.starts = 0.72
	top.lasts = 0.16
	_leave(top, 0.0)
	_choose_kept()


func _leave(piece: Piece, after: float) -> void:
	_throw(piece, 1.15, 1.0)
	piece.leaves = after


# Verso lo stadio 2 le piastre più vicine ai suoi punti; verso il 3 quelle in alto, che si aprono per ultime.
func _choose_kept() -> void:
	for mark: int in cast.new_stage().evolution_marks.size():
		var best: Piece = null
		var near: float = INF
		for piece: Piece in _pieces:
			var far: float = piece.home.origin.distance_to(_mark_place(mark) + Vector3(0.0, 0.15, _half.z * 0.4))
			if piece.mark < 0 and far < near:
				near = far
				best = piece
		best.mark = mark


# Due bulloni per piastra, solo dalla parte di chi guarda.
func _put_bolts(piece: Piece, ring: int) -> void:
	var home: Vector3 = piece.home.origin
	if home.z < _half.z * 0.2 or ring == 2:
		return
	var out: Vector3 = Vector3(home.x / (_half.x * _half.x), 0.0, home.z / (_half.z * _half.z)).normalized()
	var side: Vector3 = Vector3.UP.cross(out)
	for way: float in [-1.0, 1.0] as Array[float]:
		var bolt: MeshInstance3D = _add(_bolt_shape(), _stone, piece.node)
		bolt.basis = Basis(Quaternion(Vector3.UP, out))
		_bolts.append(bolt)
		_bolt_homes.append(side * way * piece.size * 0.27 - Vector3.UP * piece.size * 0.16 + out * 0.05 * _half.x)
		_bolt_ways.append(out)
		_bolt_starts.append(piece.starts + piece.lasts + 0.04 + (0.05 if way > 0.0 else 0.0))


# Un bullone: un dado a sei facce, la testa verso la sua y.
func _bolt_shape() -> Mesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide: float = 0.058 * _half.x
	var top: Vector3 = Vector3.UP * wide * 0.9
	for k: int in 6:
		var a: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU / 6.0 * k) * wide
		var b: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU / 6.0 * (k + 1)) * wide
		_face(tool, [a, a * 0.9 + top, b * 0.9 + top], 0.4, 0.0)
		_face(tool, [a, b * 0.9 + top, b], 0.4, 0.0)
		_face(tool, [top, b * 0.9 + top, a * 0.9 + top], 0.78, 0.0)
	return tool.commit()


func _step_more(phase: EvolutionTiming.Phase, _at: float, share: float, _delta: float) -> void:
	if phase > EvolutionTiming.Phase.HUSH:
		return
	for k: int in _bolts.size():
		var way: float = clampf((share - _bolt_starts[k]) / BOLT_LASTS, 0.0, 1.0) if phase == EvolutionTiming.Phase.SHUT else float(phase == EvolutionTiming.Phase.HUSH)
		_bolts[k].visible = way > 0.0
		_bolts[k].position = _bolt_homes[k] + _bolt_ways[k] * BOLT_OUT * (1.0 - way) * (1.0 - way)
		_bolts[k].basis = Basis(Quaternion(Vector3.UP, _bolt_ways[k])).rotated(_bolt_ways[k], -7.0 * (1.0 - way))


# Verso lo stadio 3 non volano: ogni spicchio gira attorno al suo piede e cade aperto, con un rimbalzo.
func _go(piece: Piece, at: float, delta: float) -> void:
	var slice: int = _slice[piece]
	if cast.to_stage == 1 or slice < 0:
		_fly(piece, delta)
		return
	var turn: float = deg_to_rad(TURNED + 360.0 / AROUND * (slice + 0.5))
	var out: Vector3 = Vector3(sin(turn) * _half.x, 0.0, cos(turn) * _half.z).normalized()
	var foot: Vector3 = _on_shell(WIDTHS[0], 0.0, rad_to_deg(turn))
	var falls: float = clampf(at / (cast.timing.breaks * 0.75), 0.0, 1.0)
	var angle: float = OPENS * falls * falls
	if falls >= 1.0:
		angle -= 9.0 * maxf(sin(minf((at - cast.timing.breaks * 0.75) / 0.22, 1.0) * PI), 0.0)
	var swing: Transform3D = Transform3D(Basis.IDENTITY, foot) * Transform3D(Basis(Vector3.UP.cross(out).normalized(), deg_to_rad(angle)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -foot)
	piece.node.transform = swing * piece.home
