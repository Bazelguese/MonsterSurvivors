class_name ZonesLandmarks
extends RefCounted
## Le costruzioni che si riconoscono da lontano negli otto luoghi della brughiera
## (docs/PIANO_LUOGHI.md): pietre, Quercia, pozze, torre caduta, lame di ferro, mulino,
## palude, nido. Le mette insieme con rocce, blocchi e travi; a disegnarle è ZonesMoor.

const LAIR_ROCKS: int = 26
const OAK_SIZE: float = 17.0
## I blocchi della torre e del mulino: larghi, alti, spessi. Quanti in un giro.
const BLOCK: Vector3 = Vector3(1.9, 1.15, 1.1)
const RING: int = 13
const ROOTS: int = 7
## Dove stanno torre e mulino, rispetto al centro: di lato, così in mezzo si combatte.
const TOWER_AT: Vector2 = Vector2(5.0, -14.0)
const MILL_AT: Vector2 = Vector2(2.0, -15.0)
## La camera guarda in giù: quello che sta più in alto di 6 o 7 non si vede quasi mai.
const BLADE: float = 7.4
const MILL_COURSES: int = 6

var moor: ZonesMoor
var rng: RandomNumberGenerator


func build(place: StrongholdData) -> void:
	match place.landmark:
		StrongholdData.Landmark.STONES:
			_stones(place)
		StrongholdData.Landmark.OAK:
			_oak(place.center)
		StrongholdData.Landmark.SPRINGS:
			_springs(place)
		StrongholdData.Landmark.TOWER:
			_tower(place.center)
		StrongholdData.Landmark.RIDGE:
			_ridge(place)
		StrongholdData.Landmark.MILL:
			_mill(place.center)
		StrongholdData.Landmark.BOG:
			_bog(place)
		StrongholdData.Landmark.NEST:
			_nest(place.center)
		StrongholdData.Landmark.FATHER:
			_father(place)


## La tana: un ferro di cavallo di massi enormi, aperto verso il centro della mappa.
func lair(at: Vector2, radius: float) -> void:
	var gap: float = at.direction_to(moor.config.middle).angle()
	# Basse: dentro si combatte, e la camera guarda da sopra il cerchio.
	for n: int in LAIR_ROCKS:
		moor.rock(_boulder(n), at + Vector2.from_angle(gap + lerpf(0.33, TAU - 0.33, n / (LAIR_ROCKS - 1.0))) * (radius + 2.6), rng.randf() * TAU, Vector3(3.4, rng.randf_range(1.2, 2.0), 2.8))


func _boulder(n: int) -> Mesh:
	return moor.boulder_shapes[n % moor.boulder_shapes.size()]


# L'Albero padre c'è già (WildsLand): qui le sue radici, che escono dalla terra da quella parte.
func _father(place: StrongholdData) -> void:
	for n: int in ROOTS:
		var way: Vector2 = Vector2.from_angle(-PI * 0.5 + lerpf(-0.85, 0.85, n / (ROOTS - 1.0)) + rng.randf_range(-0.08, 0.08))
		moor.rock(_boulder(n), place.center + way * rng.randf_range(24.0, 27.0), rng.randf() * TAU, Vector3(1.4, 0.9, 1.4) * rng.randf_range(0.8, 1.3))


# Dove stanno le pietre lo dice la cosa speciale del luogo: ognuna ha quella di fronte.
func _stones(place: StrongholdData) -> void:
	for n: int in place.trick.spots.size():
		var turn: float = place.trick.spots[n].angle()
		moor.rock(moor.standing_shapes[n % moor.standing_shapes.size()], place.center + place.trick.spots[n], -turn + PI * 0.5 + rng.randf_range(-0.2, 0.2),
				Vector3(1.5, rng.randf_range(3.0, 4.2), 1.1), moor.is_built)
	moor.rock(_boulder(0), place.center, 0.3, Vector3(2.2, 1.2, 2.0))


func _oak(center: Vector2) -> void:
	moor.plant([[Vector2.ZERO, 0, OAK_SIZE]], moor.oak_material, center)
	for n: int in 6:
		moor.rock(_boulder(n), center + Vector2.from_angle(n * 1.07) * rng.randf_range(3.6, 5.6), rng.randf() * TAU, Vector3.ONE * rng.randf_range(0.5, 1.0))


func _springs(place: StrongholdData) -> void:
	for n: int in place.trick.spots.size():
		var at: Vector2 = place.center + place.trick.spots[n]
		var wide: float = place.trick.size_of(n)
		moor.pool(at, wide, false)
		for k: int in 9:
			moor.rock(_boulder(n + k), at + Vector2.from_angle(k * TAU / 9.0 + rng.randf() * 0.4) * (wide + 0.7), rng.randf() * TAU, Vector3.ONE * rng.randf_range(0.4, 0.85))


# Un mozzicone di torre rotto di sbieco, e il resto coricato in tre pezzi.
func _tower(center: Vector2) -> void:
	var foot: Vector2 = center + TOWER_AT
	_ring_wall(foot, 4.2, 4.2, func(turn: float) -> int: return roundi(4.6 + 2.4 * cos(turn - 0.4) + rng.randf_range(-0.5, 0.5)))
	var way: float = PI * 0.93
	var along: float = 7.5
	for part: int in 3:
		var turn: float = way + rng.randf_range(-0.12, 0.12)
		var courses: int = [5, 4, 5][part]
		var start: Vector2 = foot + Vector2.from_angle(way) * along + Vector2.from_angle(way).orthogonal() * rng.randf_range(-0.8, 0.8)
		_lying_wall(start, turn, courses, 3.7 - part * 0.25, part == 2)
		along += courses * BLOCK.x * 0.62 + 1.7
	moor.loose = true
	for n: int in 12:
		var at: Vector2 = center + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(8.0, 19.0)
		moor.piece(moor.block, at, 0.25, Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))).scaled_local(BLOCK), true)
	moor.loose = false


# Un muro tondo in piedi: quanti giri di blocchi, lo dice courses per ogni direzione.
func _ring_wall(foot: Vector2, low: float, high: float, courses: Callable) -> void:
	var corners: PackedVector3Array = PackedVector3Array()
	for n: int in RING:
		var most: int = courses.call(n * TAU / RING)
		for row: int in most:
			var turn: float = (n + 0.5 * (row % 2)) * TAU / RING
			var radius: float = lerpf(low, high, row / 8.0)
			var up: float = (row + 0.5) * BLOCK.y
			var size: Vector3 = Vector3(BLOCK.x * radius / 4.0 * 1.04, BLOCK.y, BLOCK.z) * rng.randf_range(0.94, 1.03)
			moor.piece(moor.block, foot + Vector2.from_angle(turn) * radius, up, Basis(Vector3.UP, PI * 0.5 - turn + rng.randf_range(-0.05, 0.05)).scaled_local(size), false)
			corners.append(Vector3(cos(turn) * (radius + 0.5), up + 0.5, sin(turn) * (radius + 0.5)))
			corners.append(Vector3(cos(turn) * (radius + 0.5), 0.0, sin(turn) * (radius + 0.5)))
	moor.shade(foot, corners)


# Lo stesso muro coricato, mezzo sprofondato: turn è la direzione in cui è caduto.
func _lying_wall(start: Vector2, turn: float, courses: int, radius: float, is_top: bool) -> void:
	var way: Vector2 = Vector2.from_angle(turn)
	var axis: Vector3 = Vector3(way.x, 0.0, way.y)
	var side: Vector3 = Vector3(-way.y, 0.0, way.x)
	var corners: PackedVector3Array = PackedVector3Array()
	for row: int in courses:
		for n: int in RING:
			if rng.randf() < 0.07 or (is_top and row == courses - 1 and n % 2 == 0):
				continue
			var around: float = (n + 0.5 * (row % 2)) * TAU / RING
			var out: Vector3 = side * cos(around) + Vector3.UP * sin(around)
			var from: Vector3 = axis * row * BLOCK.y + out * radius
			var up: float = from.y + radius * 0.45
			if up < -0.4:
				continue
			var spot: Vector2 = start + Vector2(from.x, from.z)
			moor.piece(moor.block, spot, up, Basis(axis.cross(out), axis, out).scaled_local(Vector3(BLOCK.x * radius / 4.0, BLOCK.y, BLOCK.z) * rng.randf_range(0.92, 1.02)), false)
			corners.append(Vector3(from.x, maxf(up, 0.0), from.z) + out * 0.5)
	moor.shade(start, corners)


# Lame di ferro in piedi lungo i due fianchi del dosso; le punte restano aperte.
func _ridge(place: StrongholdData) -> void:
	var way: Vector2 = Vector2.from_angle(deg_to_rad(place.turn))
	for n: int in 19:
		var along: float = lerpf(-30.0, 30.0, n / 18.0) + rng.randf_range(-1.0, 1.0)
		for side: int in [-1, 1]:
			var share: float = sqrt(1.0 - pow(along / place.radius, 2.0))
			var at: Vector2 = place.center + way * along + way.orthogonal() * side * (place.half_width * share + rng.randf_range(-0.6, 1.6))
			for k: int in rng.randi_range(1, 3):
				var tall: float = rng.randf_range(2.2, 5.4) * (1.0 if k == 0 else 0.55)
				var lean: Basis = Basis(Vector3(way.x, 0.0, way.y), -side * rng.randf_range(0.05, 0.4)) * Basis(Vector3.UP, rng.randf() * TAU)
				moor.piece(moor.iron_shapes[rng.randi() % moor.iron_shapes.size()], at + Vector2(rng.randf_range(-1.3, 1.3), rng.randf_range(-1.3, 1.3)) * minf(k, 1.0), 0.0,
						lean.scaled_local(Vector3(0.75, tall, 0.55)), true)


func _mill(center: Vector2) -> void:
	var foot: Vector2 = center + MILL_AT
	_ring_wall(foot, 4.6, 3.3, func(turn: float) -> int: return MILL_COURSES if cos(turn - 2.4) < 0.75 else 3)
	var top: float = MILL_COURSES * BLOCK.y
	moor.piece(moor.roof, foot + Vector2(0.3, 0.2), top + 1.5, Basis.from_euler(Vector3(0.12, 0.0, -0.1)).scaled_local(Vector3(4.6, 3.8, 4.6)), false)
	# Il mozzo guarda il centro del luogo; tre pale restano, la quarta gira a terra
	# (ZonesTrickView).
	var hub: Vector2 = foot + Vector2(0.0, 5.2)
	moor.piece(moor.beam, foot + Vector2(0.0, 4.2), top - 1.6, Basis.IDENTITY.scaled_local(Vector3(0.7, 0.7, 3.4)), false)
	for n: int in 4:
		var turn: float = 0.42 + n * PI * 0.5
		var out: Vector3 = Vector3(cos(turn), sin(turn), 0.0)
		_blade(hub, top - 1.6, out, Vector3(-out.y, out.x, 0.0), 0.24 if n == 3 else 1.0)
	moor.loose = true
	for n: int in 9:
		moor.piece(moor.beam, center + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(7.0, 18.0), 0.1, Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, 0.0)).scaled_local(Vector3(0.3, 0.2, rng.randf_range(1.2, 2.8))), true)
	moor.loose = false


# Una pala: una trave con la sua griglia di listelli, da un lato solo.
func _blade(hub: Vector2, up: float, out: Vector3, side: Vector3, share: float) -> void:
	var size: float = BLADE * share
	var frame: Basis = Basis(side.normalized(), out.normalized(), side.cross(out).normalized())
	var parts: Array[Array] = [[Vector2(0.0, 0.5), Vector3(0.36, size, 0.3)]]
	if share > 0.5:
		parts.append([Vector2(1.9, 0.6), Vector3(0.18, size * 0.78, 0.18)])
		for n: int in 7:
			if rng.randf() > 0.12:
				parts.append([Vector2(1.0, 0.24 + n * 0.12), Vector3(2.1, 0.2, 0.14)])
	var corners: PackedVector3Array = PackedVector3Array()
	for part: Array in parts:
		var from: Vector3 = frame.x * part[0].x + frame.y * part[0].y * size
		moor.piece(moor.beam, hub + Vector2(from.x, from.z), up + from.y, frame.scaled_local(part[1]), false)
	for corner: Vector2 in [Vector2(-0.2, 0.0), Vector2(2.0, 0.1), Vector2(2.0, 1.0), Vector2(-0.2, 1.0)]:
		corners.append(frame.x * corner.x + frame.y * corner.y * size + Vector3.UP * up)
	moor.shade(hub, corners)


# Quattro pozze di fango (da lì esce l'orda), alberi morti, canne e una passerella rotta.
func _bog(place: StrongholdData) -> void:
	for n: int in place.trick.spots.size():
		moor.pool(place.center + place.trick.spots[n], place.trick.size_of(n), true)
	var reeds: Array[Array] = []
	for gate: Vector2 in place.gates:
		for n: int in 16:
			reeds.append([gate + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(4.7, 6.6), [0, 0, 5][n % 3], rng.randf_range(1.9, 2.9)])
	moor.plant(reeds, moor.reed_material, place.center)
	var trees: Array[Array] = []
	for n: int in 7:
		trees.append([Vector2.from_angle(n * TAU / 7.0 + 0.4) * rng.randf_range(22.0, 26.0), 0, rng.randf_range(6.0, 9.5)])
	moor.plant(trees, moor.dead_material, place.center)
	# La passerella c'è solo dove qualcuno l'ha costruita.
	for n: int in 15 if moor.is_built else 0:
		if n in [5, 6, 11]:
			continue
		var at: Vector2 = place.center + Vector2(lerpf(24.0, 5.0, n / 14.0), sin(n * 0.35) * 1.4)
		moor.piece(moor.beam, at, 0.32, Basis.from_euler(Vector3(rng.randf_range(-0.06, 0.06), rng.randf_range(-0.12, 0.12), rng.randf_range(-0.08, 0.08))).scaled_local(Vector3(0.95, 0.16, 2.7)), true)
		if n % 3 == 0:
			for side: int in [-1, 1]:
				moor.piece(moor.beam, at + Vector2(0.0, side * 1.35), 0.6, Basis.from_euler(Vector3(side * 0.12, 0.0, 0.05)).scaled_local(Vector3(0.24, 1.8, 0.24)), false)


# Un anello di rami grossi come tronchi, aperto in cinque punti, coi gusci delle uova.
func _nest(center: Vector2) -> void:
	for n: int in 190:
		var turn: float = rng.randf() * TAU
		if fposmod(turn, TAU / 5.0) < 0.36:
			continue
		var layer: float = rng.randf()
		var tilt: Basis = Basis(Vector3.UP, -turn + PI * 0.5 + rng.randf_range(-0.45, 0.45)) * Basis(Vector3.RIGHT, PI * 0.5 + rng.randf_range(-0.3, 0.3))
		var thick: float = rng.randf_range(0.4, 0.95)
		moor.piece(moor.branch, center + Vector2.from_angle(turn) * (lerpf(14.2, 12.6, layer) + rng.randf_range(-1.0, 1.0)), 0.25 + layer * 2.1, tilt.scaled_local(Vector3(thick, rng.randf_range(3.8, 7.0), thick)), layer > 0.86)
	for n: int in 3:
		var at: Vector2 = center + Vector2.from_angle(n * TAU / 3.0 + 0.9) * 6.4
		moor.piece(moor.shell, at, 0.0, Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.35), rng.randf() * TAU, rng.randf_range(-0.35, 0.35))).scaled_local(Vector3(1.3, 1.6, 1.3)), true)
		moor.piece(moor.shell, at + Vector2(2.6, 1.3).rotated(n * 2.0), 0.35, Basis.from_euler(Vector3(PI + 0.5, n, 0.3)).scaled_local(Vector3(0.8, 0.7, 0.8)), true)
