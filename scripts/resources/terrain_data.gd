class_name TerrainData
extends Resource
## Il rilievo della mappa (docs/PIANO_RILIEVO.md, passo C4): un elenco di
## colline tonde. I file veri sono in data/terrain/. Lo stesso file va a ogni
## sistema che disegna qualcosa a terra; senza file il terreno è piatto.
## L'altezza è solo da vedere: spinte, colpi e distanze restano in piano.
## Al posto delle colline può esserci la forma di una mappa (docs/PIANO_CANYON.md,
## passo K2): quote e rettangolo vengono da lì, e possono scendere sotto lo zero.

## Fino a che pendenza può arrivare una collina (gradi): oltre, gli sprite,
## inclinati come la camera, comincerebbero a entrare nel pendio alle loro spalle.
const MAX_SLOPE: float = 30.0
const SLOPE_REACH: float = 0.25
## Di quanto si avanza alla volta cercando dove uno sguardo tocca il terreno.
const RAY_STEP: float = 0.25
## Sopra la forma di una mappa si va prima a passi lunghi: tanto, per ogni unità
## che separa lo sguardo dal terreno sotto di lui.
const RAY_STRIDE: float = 0.5
## Quanto poco può guardare in giù la camera nei conti di "nearer".
const MIN_VIEW: float = 0.17
## In quante parti si divide per lato un foglio di effetti steso a terra.
const SHEET_CUTS: int = 15

## La forma di una mappa. Se c'è, size, cell e hills non contano.
@export var shape: MapShape
## Lato della mappa quadrata e lato di un quadretto del rilievo (unità).
@export var size: float = 200.0
@export_range(0.1, 2.0, 0.05) var cell: float = 0.5
## Le colline: x e z del centro, raggio, altezza.
@export var hills: Array[Vector4] = []

var _side: int = 0
var _heights: PackedFloat32Array = PackedFloat32Array()
var _highest: float = 0.0
var _map: ImageTexture


## La quota di un punto (x, z del mondo) sul rilievo; senza rilievo è zero.
static func height(terrain: TerrainData, p: Vector2) -> float:
	return terrain.height_at(p) if terrain != null else 0.0


## Un punto del terreno nello spazio, alzato di lift.
static func ground(terrain: TerrainData, p: Vector2, lift: float = 0.0) -> Vector3:
	return Vector3(p.x, height(terrain, p) + lift, p.y)


## Il punto del terreno che si vede lungo uno sguardo (quello sotto il cursore):
## parte da origin e va in direction, che deve scendere.
static func seen(terrain: TerrainData, origin: Vector3, direction: Vector3) -> Vector2:
	# Dove lo sguardo arriva alla quota più bassa: più in là non può andare.
	var bottom: float = terrain.lowest() if terrain != null else 0.0
	var flat: Vector3 = origin + direction * ((origin.y - bottom) / -direction.y)
	if terrain == null:
		return Vector2(flat.x, flat.z)
	# Dalla quota della cima più alta in giù, finché non si è sotto il terreno.
	var before: Vector3 = origin + direction * maxf((origin.y - terrain.highest()) / -direction.y, 0.0)
	if terrain.shape != null:
		before = _strode(terrain, before, flat)
	var steps: int = maxi(ceili(before.distance_to(flat) / RAY_STEP), 1)
	var after: Vector3 = flat
	for k: int in range(1, steps + 1):
		after = before.lerp(flat, 1.0 / (steps - k + 1))
		if after.y <= terrain.height_at(Vector2(after.x, after.z)):
			break
		before = after
	for k: int in 6:
		var middle: Vector3 = (before + after) * 0.5
		if middle.y <= terrain.height_at(Vector2(middle.x, middle.z)):
			after = middle
		else:
			before = middle
	return Vector2(after.x, after.z)


# Il primo pezzo dello sguardo da from a to, a passi lunghi quando è alto sul terreno:
# l'ultimo punto ancora sopra, da dove si cerca coi passi corti. In un canyon le pareti
# sono più alte della camera, e coi soli passi corti si partirebbe sempre dall'occhio.
static func _strode(terrain: TerrainData, from: Vector3, to: Vector3) -> Vector3:
	var length: float = from.distance_to(to)
	var way: Vector3 = from.direction_to(to)
	var reached: float = 0.0
	var next: float = 0.0
	while next < length:
		var at: Vector3 = from + way * next
		var above: float = at.y - terrain.height_at(Vector2(at.x, at.z))
		if above <= 0.0:
			break
		reached = next
		next += maxf(above * RAY_STRIDE, RAY_STEP)
	return from + way * reached


## Come va girata una cosa piccola e piatta per posarla sul pendio in p.
static func lean(terrain: TerrainData, p: Vector2) -> Basis:
	if terrain == null:
		return Basis.IDENTITY
	var slope: Vector2 = terrain.slope_at(p)
	return Basis(Quaternion(Vector3.UP, Vector3(-slope.x, 1.0, -slope.y).normalized()))


## Di quanto far contare più vicino alla camera un riquadro in piedi che
## scende di "below" sotto il suo punto d'appoggio, perché il pendio davanti
## non lo tagli (view: il verso degli sprite). In piano: below per la
## cotangente dell'inclinazione.
static func nearer(terrain: TerrainData, p: Vector2, below: float, view: Basis) -> float:
	var toward: Vector2 = Vector2(view.z.x, view.z.z)
	var tilt_cos: float = toward.length()
	var tilt_sin: float = maxf(view.z.y, MIN_VIEW)
	if below <= 0.0 or tilt_cos < 0.001:
		return 0.0
	# Quanto sale il terreno verso la camera, fin dove la vista lo incontra.
	var reach: float = below / tilt_sin
	var slope: float = (height(terrain, p + toward / tilt_cos * reach) - height(terrain, p)) / reach
	return below * (tilt_cos + slope * tilt_sin) / maxf(tilt_sin - slope * tilt_cos, MIN_VIEW)


## Prepara un foglio steso a terra: diviso in quadretti, si piega sul pendio
## (lo alza lo shader).
static func bend_sheet(terrain: TerrainData, quad: QuadMesh, material: ShaderMaterial) -> void:
	if terrain == null:
		return
	quad.subdivide_width = SHEET_CUTS
	quad.subdivide_depth = SHEET_CUTS
	teach(terrain, material)


## Dà il rilievo a un materiale il cui shader usa terrain.gdshaderinc. Va
## chiamata anche senza rilievo: i materiali condivisi tornano così in piano.
static func teach(terrain: TerrainData, material: ShaderMaterial) -> void:
	if terrain == null:
		material.set_shader_parameter(&"terrain_size", 0.0)
		material.set_shader_parameter(&"terrain_map", null)
		return
	terrain._prepare()
	var area: Rect2 = terrain.rect()
	material.set_shader_parameter(&"terrain_map", terrain._map)
	material.set_shader_parameter(&"terrain_rect", Vector4(area.position.x, area.position.y, area.size.x, area.size.y))
	material.set_shader_parameter(&"terrain_grid", Vector2(terrain._map.get_size()))
	material.set_shader_parameter(&"terrain_clamp", 1.0 if terrain.shape != null else 0.0)
	material.set_shader_parameter(&"terrain_size", maxf(area.size.x, area.size.y))


## Il rettangolo coperto dal rilievo: con le colline, il quadrato centrato.
func rect() -> Rect2:
	return shape.rect if shape != null else Rect2(-Vector2.ONE * size * 0.5, Vector2.ONE * size)


## La quota in un punto. Fuori dal rettangolo: con una forma vale il bordo più
## vicino, con le colline zero.
func height_at(p: Vector2) -> float:
	if shape != null:
		return shape.height_at(p)
	_prepare()
	var x: float = (p.x / size + 0.5) * (_side - 1)
	var y: float = (p.y / size + 0.5) * (_side - 1)
	if x < 0.0 or y < 0.0 or x >= _side - 1 or y >= _side - 1:
		return 0.0
	var i: int = int(x)
	var j: int = int(y)
	var at: int = j * _side + i
	var u: float = x - i
	return lerpf(lerpf(_heights[at], _heights[at + 1], u), lerpf(_heights[at + _side], _heights[at + _side + 1], u), y - j)


## Verso dove sale il terreno, e di quanto per ogni unità.
func slope_at(p: Vector2) -> Vector2:
	return Vector2(height_at(p + Vector2(SLOPE_REACH, 0.0)) - height_at(p - Vector2(SLOPE_REACH, 0.0)),
			height_at(p + Vector2(0.0, SLOPE_REACH)) - height_at(p - Vector2(0.0, SLOPE_REACH))) / (2.0 * SLOPE_REACH)


func highest() -> float:
	if shape != null:
		return shape.height_max
	_prepare()
	return _highest


## La quota più bassa: le colline partono tutte da zero.
func lowest() -> float:
	return shape.height_min if shape != null else 0.0


## Se in un quadrato della mappa c'è un pezzo di collina. Con una forma tutto
## il suo rettangolo è rilievo.
func is_hilly(area: Rect2) -> bool:
	if shape != null:
		return shape.rect.intersects(area)
	for hill: Vector4 in hills:
		var center: Vector2 = Vector2(hill.x, hill.y)
		if center.distance_to(center.clamp(area.position, area.end)) < hill.z:
			return true
	return false


# La tabella delle quote e la sua immagine, una volta sola. Con una forma la
# tabella è già pronta; con le colline si calcola, solo attorno a loro.
func _prepare() -> void:
	if _map != null:
		return
	if shape != null:
		_map = _picture(shape.heights(), shape.grid_size())
		return
	_side = roundi(size / cell) + 1
	_heights.resize(_side * _side)
	_heights.fill(0.0)
	for hill: Vector4 in hills:
		var center: Vector2 = (Vector2(hill.x, hill.y) + Vector2.ONE * size * 0.5) / cell
		var reach: float = hill.z / cell
		for j: int in range(maxi(ceili(center.y - reach), 0), mini(floori(center.y + reach), _side - 1) + 1):
			for i: int in range(maxi(ceili(center.x - reach), 0), mini(floori(center.x + reach), _side - 1) + 1):
				var far: float = Vector2(i, j).distance_to(center) / reach
				if far < 1.0:
					var at: int = j * _side + i
					_heights[at] = maxf(_heights[at], hill.w * (0.5 + 0.5 * cos(PI * far)))
		_highest = maxf(_highest, hill.w)
	_map = _picture(_heights, Vector2i(_side, _side))


# Le quote come immagine per gli shader, un punto per quota.
func _picture(table: PackedFloat32Array, grid: Vector2i) -> ImageTexture:
	var image: Image = Image.create_from_data(grid.x, grid.y, false, Image.FORMAT_RF, table.to_byte_array())
	image.convert(Image.FORMAT_RH)  # questo formato si sfuma su ogni scheda video
	return ImageTexture.create_from_image(image)
