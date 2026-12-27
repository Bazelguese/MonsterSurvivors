class_name Footing
extends RefCounted
## Dove un mostro disegnato tocca terra, da sinistra a destra. Le zampe più lontane sono disegnate più in
## alto: per l'ombra sarebbero sospese, e resterebbe staccata. Qui si cercano i punti d'appoggio, e fra uno
## e l'altro si tira una linea.

## In quante fette si divide il disegno (gli appoggi sono una in più).
const SLICES: int = 32
## Più in alto di così (parti del lato del disegno) non è un appoggio: è la pancia, o una coda.
const HIGHEST: float = 0.12
## Un appoggio sta più in basso di quello che ha attorno di almeno tanto.
const STEP: float = 0.012
## Una zampa è larga: attorno al suo punto più basso l'appoggio resta pari per tante fette.
const PAW: int = 2
const INK: float = 0.5
## I pezzi del corpo a ossa si guardano in questi punti di ogni triangolo.
const INSIDE: Array[Vector3] = [Vector3(0.9, 0.05, 0.05), Vector3(0.05, 0.9, 0.05), Vector3(0.05, 0.05, 0.9), Vector3(0.48, 0.48, 0.04), Vector3(0.04, 0.48, 0.48), Vector3(0.48, 0.04, 0.48), Vector3(0.34, 0.33, 0.33)]

static var _pictures: Dictionary = {}
## Gli appoggi già cercati, per disegno e per scheletro steso: non cambiano.
static var _known: Dictionary = {}


## Gli appoggi del disegno intero, com'è (parti del lato, da sinistra).
static func of_picture(texture: Texture2D, mirrored: bool) -> PackedFloat32Array:
	if not _known.has(texture):
		_known[texture] = _look_at_picture(texture)
	return _turned(_known[texture], mirrored)


static func _look_at_picture(texture: Texture2D) -> PackedFloat32Array:
	var image: Image = _image(texture)
	var low: PackedFloat32Array = _empty()
	var size: Vector2i = image.get_size()
	for x: int in size.x:
		for up: int in ceili(HIGHEST * size.y):
			if image.get_pixel(x, size.y - 1 - up).a > INK:
				_lower(low, (x + 0.5) / size.x, float(up) / size.y)
				break
	return _joined(low)


## Gli appoggi di un corpo a ossa steso (la posa in cui resta è sempre la stessa).
static func of_fallen(body: RigBody, mirrored: bool) -> PackedFloat32Array:
	if not _known.has(body.data):
		_known[body.data] = _look_at_body(body)
	return _turned(_known[body.data], mirrored)


static func _look_at_body(body: RigBody) -> PackedFloat32Array:
	var data: RigData = body.data
	var image: Image = _image(data.atlas)
	var size: Vector2 = image.get_size()
	var places: PackedVector2Array = body.places()
	var low: PackedFloat32Array = _empty()
	var highest: float = HIGHEST * data.picture_size
	for t: int in range(0, data.triangles.size(), 3):
		var a: int = data.triangles[t]
		var b: int = data.triangles[t + 1]
		var c: int = data.triangles[t + 2]
		if minf(places[a].y, minf(places[b].y, places[c].y)) > highest:
			continue
		for share: Vector3 in INSIDE:
			var at: Vector2 = places[a] * share.x + places[b] * share.y + places[c] * share.z
			if at.y > highest:
				continue
			var dot: Vector2 = (data.uvs[a] * share.x + data.uvs[b] * share.y + data.uvs[c] * share.z) * size
			if image.get_pixel(clampi(int(dot.x), 0, int(size.x) - 1), clampi(int(dot.y), 0, int(size.y) - 1)).a > INK:
				_lower(low, at.x / data.picture_size + 0.5, at.y / data.picture_size)
	return _joined(low)


## L'appoggio medio: a che altezza sta, in tutto, il terreno sotto la figura.
static func mean(footing: PackedFloat32Array) -> float:
	var sum: float = 0.0
	for low: float in footing:
		sum += low
	return sum / maxf(footing.size(), 1.0)


static func _turned(found: PackedFloat32Array, mirrored: bool) -> PackedFloat32Array:
	var turned: PackedFloat32Array = found.duplicate()
	if mirrored:
		turned.reverse()
	return turned


static func _empty() -> PackedFloat32Array:
	var low: PackedFloat32Array = PackedFloat32Array()
	low.resize(SLICES + 1)
	low.fill(INF)
	return low


static func _lower(low: PackedFloat32Array, across: float, high: float) -> void:
	var k: int = clampi(roundi(across * SLICES), 0, SLICES)
	low[k] = minf(low[k], high)


# Tiene i punti più bassi di quello che hanno attorno, e li unisce.
static func _joined(low: PackedFloat32Array) -> PackedFloat32Array:
	var found: PackedInt32Array = PackedInt32Array()
	for k: int in low.size():
		if low[k] < INF and _rises(low, k, -1) and _rises(low, k, 1):
			found.append(k)
	var joined: PackedFloat32Array = PackedFloat32Array()
	joined.resize(low.size())
	for k: int in low.size():
		var after: int = 0
		while after < found.size() and found[after] < k:
			after += 1
		if found.is_empty():
			joined[k] = 0.0
		elif after == 0:
			joined[k] = low[found[0]]
		elif after == found.size():
			joined[k] = low[found[-1]]
		else:
			var from: float = minf(found[after - 1] + PAW, (found[after - 1] + found[after]) * 0.5)
			var to: float = maxf(found[after] - PAW, (found[after - 1] + found[after]) * 0.5)
			joined[k] = lerpf(low[found[after - 1]], low[found[after]], clampf((k - from) / maxf(to - from, 0.001), 0.0, 1.0))
	return joined


# Andando da quella parte il disegno sale abbastanza prima di tornare più in basso di qui.
static func _rises(low: PackedFloat32Array, from: int, way: int) -> bool:
	var k: int = from + way
	while k >= 0 and k < low.size():
		if low[k] < low[from] or (low[k] == low[from] and way < 0):
			return false
		if low[k] > low[from] + STEP:
			return true
		k += way
	return true


static func _image(texture: Texture2D) -> Image:
	if not _pictures.has(texture):
		var image: Image = texture.get_image()
		if image.is_compressed():
			image.decompress()
		_pictures[texture] = image
	return _pictures[texture]
