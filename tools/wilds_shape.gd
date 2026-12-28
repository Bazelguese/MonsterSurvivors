extends SceneTree
## La forma della Terra intatta, ricalcata dalla bozza approvata (docs/bozze/ambienti/sorgenti/regioni.gd)
## punto per punto: qui una unità è una della bozza, cioè dieci del gioco. La chiama tools/wilds_bake.py:
## tools/godot.sh --headless --path . --script res://tools/wilds_shape.gd -- <file da scrivere>
## Scrive, riga per riga, FIELDS numeri per punto (float a 32 bit) su una griglia da STEP.

const STEP: float = 0.2
const X0: float = -132.0
const Z0: float = -106.0
const COLUMNS: int = 1321
const ROWS: int = 1031
## Quota, strada (quanto è lontana), regione, distanza dal confine, canyon (sopra zero si è sul bordo o dentro),
## terra bruciata, quanto si è dentro la costa, stagni (sopra zero c'è acqua).
const FIELDS: int = 8

const COAST: PackedVector2Array = [Vector2(-116, -64), Vector2(-98, -88), Vector2(-52, -97), Vector2(0, -99), Vector2(50, -96), Vector2(94, -90), Vector2(122, -66), Vector2(113, -36), Vector2(125, -8), Vector2(106, 14), Vector2(117, 42), Vector2(94, 60), Vector2(78, 51), Vector2(58, 72), Vector2(36, 88), Vector2(20, 78), Vector2(9, 66), Vector2(0, 80), Vector2(-24, 91), Vector2(-50, 80), Vector2(-66, 90), Vector2(-93, 71), Vector2(-88, 48), Vector2(-117, 34), Vector2(-122, 2), Vector2(-107, -20), Vector2(-121, -42)]
## Centro (x, z) e quale terra (0 = a ovest della gola, 1 = canyon, 2 = a est).
const LANDS: PackedVector3Array = [Vector3(-56, 63, 0), Vector3(-88, 24, 0), Vector3(-32, 12, 0), Vector3(-84, -14, 0), Vector3(-76, -60, 1), Vector3(0, -60, 1), Vector3(76, -60, 1), Vector3(34, 4, 2), Vector3(90, -14, 2), Vector3(88, 34, 2), Vector3(36, 60, 2)]
const GATES: PackedVector2Array = [Vector2(-74, 44), Vector2(-46, 38), Vector2(-59, 18), Vector2(-86, 4), Vector2(-58, 0), Vector2(-80, -36), Vector2(-38, -61), Vector2(38, -58), Vector2(80, -36), Vector2(62, -6), Vector2(88, 10), Vector2(62, 46), Vector2(38, 30)]
const TRACKS: Array[PackedVector2Array] = [
	[Vector2(-54, 66), Vector2(-74, 44), Vector2(-66, 30), Vector2(-59, 18), Vector2(-40, -12), Vector2(-58, 0), Vector2(-66, -14), Vector2(-80, -36), Vector2(-74, -54), Vector2(-38, -61), Vector2(-20, -58), Vector2(3, -60), Vector2(38, -58), Vector2(56, -56), Vector2(80, -36), Vector2(76, -10), Vector2(62, -6), Vector2(48, -8), Vector2(38, 30), Vector2(44, 44), Vector2(62, 46), Vector2(76, 32), Vector2(88, 10), Vector2(76, -10)],
	[Vector2(-54, 66), Vector2(-46, 38), Vector2(-40, -12)], [Vector2(-66, 30), Vector2(-86, 4), Vector2(-66, -14)], [Vector2(76, 32), Vector2(100, 34)]]
## Centro e raggi.
const LAKES: Array[Vector4] = [Vector4(-90, 28, 13.0, 9.0), Vector4(-104, 10, 3.6, 2.6), Vector4(-110, 15, 3.0, 2.2), Vector4(-102, 16, 2.4, 1.8), Vector4(-88, -20, 4.6, 3.0), Vector4(-78, -24, 4.0, 2.8), Vector4(-94, -14, 3.4, 2.2), Vector4(-82, -10, 3.0, 2.2), Vector4(-74, -17, 2.6, 2.0)]
const GULLIES: Array[PackedVector2Array] = [[Vector2(-3, 40), Vector2(-14, 45), Vector2(-28, 43)], [Vector2(13, 58), Vector2(24, 50)], [Vector2(4, 14), Vector2(14, 18)]]
const RAMPS: Array[PackedVector2Array] = [[Vector2(-80, -28), Vector2(-78, -47)], [Vector2(81, -28), Vector2(76, -48)]]
const MESAS: PackedVector3Array = [Vector3(-62, -78, 6.5), Vector3(-26, -74, 5.5), Vector3(24, -72, 6.5), Vector3(58, -76, 5.0), Vector3(-96, -52, 4.6), Vector3(98, -52, 5.0), Vector3(16, -46, 4.0), Vector3(-30, -46, 3.8)]
const RIVER: PackedVector2Array = [Vector2(14, 100), Vector2(2, 76), Vector2(13, 58), Vector2(-5, 40), Vector2(6, 22), Vector2(-3, 6), Vector2(4, -10), Vector2(-3, -25), Vector2(3, -37), Vector2(12, -52), Vector2(3, -68), Vector2(6, -84)]
const CRAGS: PackedVector2Array = [Vector2(104, 6), Vector2(96, 20), Vector2(104, 28)]

var _noise: FastNoiseLite = FastNoiseLite.new()
var _shore: PackedFloat32Array = PackedFloat32Array()
var _stream: PackedFloat32Array = PackedFloat32Array()
var _out: Array[PackedFloat32Array] = []


func _init() -> void:
	_noise.seed = 11
	_noise.frequency = 0.02
	_read_coast()
	_read_river()
	_out.resize(ROWS)
	var task: int = WorkerThreadPool.add_group_task(_row, ROWS, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var file: FileAccess = FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	for row: PackedFloat32Array in _out:
		file.store_buffer(row.to_byte_array())
	quit()


func _row(j: int) -> void:
	var row: PackedFloat32Array = PackedFloat32Array()
	row.resize(COLUMNS * FIELDS)
	var z: float = Z0 + j * STEP
	for i: int in COLUMNS:
		var x: float = X0 + i * STEP
		var land: Vector2 = _region(x, z)
		var at: int = i * FIELDS
		row[at] = _high(x, z, land)
		row[at + 1] = _road(x, z)
		row[at + 2] = land.x
		row[at + 3] = land.y
		row[at + 4] = _rim(x, z)
		row[at + 5] = maxf(smoothstep(16, 7, Vector2(x - 106, z - 38).length()), smoothstep(12, 7, Vector2(x - 98, z + 20).length()))
		row[at + 6] = _inland(x, z)
		row[at + 7] = _ponds(x, z)
	_out[j] = row


func _n(x: float, z: float, f: float) -> float:
	return _noise.get_noise_2d(x * f, z * f)


# Quanto si è dentro la terra, su una griglia da 2.
func _read_coast() -> void:
	_shore.resize(161 * 121)
	for j: int in 121:
		for i: int in 161:
			var p: Vector2 = Vector2(i * 2 - 160, j * 2 - 120)
			var d: float = _path(COAST, p.x, p.y)
			d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, COAST[-1], COAST[0])))
			_shore[j * 161 + i] = d if Geometry2D.is_point_in_polygon(p, COAST) else -d


func _inland(x: float, z: float) -> float:
	var u: float = clampf((x + 160) / 2, 0, 159.9)
	var v: float = clampf((z + 120) / 2, 0, 119.9)
	var i: int = int(u)
	var j: int = int(v)
	u -= i
	v -= j
	return lerpf(lerpf(_shore[j * 161 + i], _shore[j * 161 + i + 1], u), lerpf(_shore[(j + 1) * 161 + i], _shore[(j + 1) * 161 + i + 1], u), v) + _n(x, z, 3.2) * 9 + _n(x, z, 9) * 2.5


func _read_river() -> void:
	_stream.resize(401)
	for i: int in 401:
		var z: float = 100.0 - i * 0.5
		var k: int = 0
		while k < RIVER.size() - 2 and RIVER[k + 1].y > z:
			k += 1
		var t: float = clampf((RIVER[k].y - z) / (RIVER[k].y - RIVER[k + 1].y), 0, 1)
		_stream[400 - i] = cubic_interpolate(RIVER[k].x, RIVER[k + 1].x, RIVER[maxi(k - 1, 0)].x, RIVER[mini(k + 2, RIVER.size() - 1)].x, t) + _n(0, z, 6) * 1.6


func _river_x(z: float) -> float:
	var i: float = clampf((z + 100.0) * 2.0, 0, 399.9)
	return lerpf(_stream[int(i)], _stream[int(i) + 1], i - int(i))


func _gorge(x: float, z: float) -> float:
	if z < -84.0:
		return Vector2(x - _river_x(-84), z + 84).length()
	return absf(x - _river_x(z)) / sqrt(1.0 + pow(_river_x(z + 0.5) - _river_x(z - 0.5), 2))


func _path(line: PackedVector2Array, x: float, z: float) -> float:
	var best: float = 999.0
	var p: Vector2 = Vector2(x, z)
	for k: int in line.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[k], line[k + 1])))
	return best


func _hill(x: float, z: float, cx: float, cz: float, r: float, h: float) -> float:
	return smoothstep(r, r * 0.25, Vector2(x - cx, z - cz).length()) * h


# Dove comincia il canyon.
func _brim(x: float) -> float:
	return -29.0 - 7.0 * smoothstep(30, 100, absf(x)) + _n(x, 7, 3) * 12


func _region(x: float, z: float) -> Vector2:
	x += _n(z, x, 3) * 14
	z += _n(x, z, 3) * 14
	var side: float = 1.0 if z < _brim(x) + 2.0 else (0.0 if x < _river_x(z) else 2.0)
	var best: float = 999.0
	var next: float = 999.0
	var who: int = 0
	for k: int in LANDS.size():
		if LANDS[k].z != side:
			continue
		var d: float = Vector2(x - LANDS[k].x, z - LANDS[k].y).length()
		if d < best:
			next = best
			best = d
			who = k
		elif d < next:
			next = d
	return Vector2(who, next - best)


func _cut(x: float, z: float) -> float:
	x += _n(z, x, 4) * 3.0
	z += _n(x, z, 5) * 3.0
	var b: float = 4.8 + 3.8 * smoothstep(9, 0, absf(z - 20)) + 3.0 * smoothstep(60, 74, z) - _gorge(x, z)
	if absf(x) < 34:
		for g: PackedVector2Array in GULLIES:
			b = maxf(b, 2.4 - _path(g, x, z))
	return b + _n(x, z, 11) * 1.5


func _wide(x: float, z: float) -> float:
	return minf(_brim(x) - z + _n(x, z, 5) * 6, _inland(x, z) - 10.0 + _n(x, z, 6) * 5)


func _isle(x: float, z: float) -> float:
	return Vector2(x - 5.0, z - 20.5).length()


func _rim(x: float, z: float) -> float:
	return maxf(_cut(x, z), _wide(x, z)) if _isle(x, z) > 2.7 else -3.0


func _ponds(x: float, z: float) -> float:
	if x > -60 or z > 44 or z < -34:
		return -9.0
	var r: float = -9.0
	for l: Vector4 in LAKES:
		r = maxf(r, (1.0 - Vector2((x - l.x) / l.z, (z - l.y) / l.w).length()) * minf(l.z, l.w) + _n(x, z, 9) * 1.2)
	return r


func _road(x: float, z: float) -> float:
	x += _n(z, x, 2.2) * 8.0
	z += _n(x, z, 2.6) * 6.0
	var b: float = 99.0
	for t: PackedVector2Array in TRACKS:
		b = minf(b, _path(t, x, z))
	return b


func _gate(x: float, z: float) -> float:
	var b: float = 99.0
	for g: Vector2 in GATES:
		b = minf(b, Vector2(x - g.x, z - g.y).length())
	return b


func _high(x: float, z: float, land: Vector2) -> float:
	var k: float = _inland(x, z)
	if k < -5.0:
		return -16.0
	var g: float = _cut(x, z)
	var w: float = _wide(x, z)
	if _isle(x, z) <= 2.7:
		g = -3.0
	var c: float = maxf(g, w)
	var broad: bool = w >= g
	var ramp: float = minf(_path(RAMPS[0], x, z), _path(RAMPS[1], x, z)) if absf(z + 38) < 16 else 99.0
	var open: float = minf(_gate(x, z) - 4.0, (_road(x, z) - 1.5) * 1.6)
	var ridge: float = smoothstep(5.5, 1.0, land.y) * smoothstep(0, 4, open)
	var h: float = _n(x, z, 1.6) * 5.0 * smoothstep(0, -9, c) + _n(x, z, 6) * 0.5 + 0.6
	# I crinali fra una regione e l'altra.
	h += ridge * (3.4 + _n(x, z, 9) * 3.0) * smoothstep(0, 6, k) * smoothstep(0, -3, c)
	h += _hill(x, z, 106, 38, 17, 5.5) + _hill(x, z, -22, 6, 10, 2.5) + _hill(x, z, 22, 10, 8, 3.6) + _hill(x, z, -104, 44, 12, 4) + _hill(x, z, 60, 62, 9, 3)
	# Le montagne che chiudono il canyon.
	if z < _brim(x) + 4.0:
		h += smoothstep(4, -10, z - _brim(x)) * (7.0 + _n(x, z, 7) * 9.0) * smoothstep(-1, 5, k) * smoothstep(3.0, 8.0, ramp)
	h += smoothstep(8, 2, _path(CRAGS, x, z)) * 4.0
	var q: float = Vector2(x - 98, z + 20).length()
	h += 3.0 * exp(-pow((q - 9) / 2.2, 2)) - smoothstep(8, 3, q) * 2.6
	var pond: float = _ponds(x, z)
	h = lerpf(maxf(h, 0.0), 0.3, smoothstep(-1.5, 0.5, pond)) - smoothstep(-0.6, 1.4, pond) * 1.6
	var down: float = (smoothstep(0, 1.4, c) * 3.0 + smoothstep(3.0, 4.4, c) * 2.6 + smoothstep(6.0, 7.4, c) * 2.4) if broad else smoothstep(0, 1.6, c) * 8.0
	if broad and c > 3.0:
		for m: Vector3 in MESAS:
			var e: float = m.z - Vector2(x - m.x, z - m.y).length() + _n(x, z, 8) * 2.4
			down = minf(down, 8.0 - 2.6 * smoothstep(0, 1.0, e) - 2.4 * smoothstep(2.0, 3.0, e))
		down = minf(down, 8.0 - smoothstep(0.15, 0.4, ridge * smoothstep(0, 5, _gorge(x, z) - 4)) * 3.4 - smoothstep(0.55, 0.8, ridge) * 2.6)
	if broad:
		down = lerpf(clampf(c / 12.0, 0, 1) * 8.0, down, smoothstep(1.6, 3.2, ramp))
	h = h * smoothstep(1.0, -1.5, c) - down
	if _isle(x, z) > 2.7:
		h -= smoothstep(2.2, 1.1, _gorge(x, z)) * smoothstep(-1, 1, c) * (0.35 if Vector2(x - _river_x(-60), z + 60).length() < 2.4 else 1.0)
	return lerpf(h, -14.0, smoothstep(0.4, -1.8, k)) if k < 0.4 else h
