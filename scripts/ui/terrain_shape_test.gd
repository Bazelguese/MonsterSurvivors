extends Node
## Controlli del passo K2 di docs/PIANO_CANYON.md: il rilievo del gioco
## (TerrainData) preso dalla forma di una mappa, compreso il terreno sotto lo
## zero, e le colline che restano come prima. scenes/tests/test_terrain_shape.tscn.
## Con -- --quit-at-end si chiude da sola.

const CANYON: String = "res://data/terrain/canyon.tres"
const HILLS: String = "res://data/terrain/hills.tres"
## I punti guardati: 25 per 20, a passo fisso, dentro il rettangolo.
const POINTS: Vector2i = Vector2i(25, 20)
const NEAR: float = 0.0001
## Sotto questa quota un punto conta come "sotto lo zero".
const LOW: float = -1.0
const OUTSIDE: float = 50.0
const EYE_LIFT: float = 20.0
const SEEN_NEAR: float = 0.3
## Lo sguardo radente: da che altezza sul terreno, e di quanti gradi sotto l'orizzonte.
const LOW_EYE: float = 12.0
const LOW_DEGREES: float = 15.0

var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	var canyon: TerrainData = load(CANYON) as TerrainData
	if canyon == null or canyon.shape == null:
		_check("%s ha la forma del canyon" % CANYON, false)
	else:
		_heights(canyon)
		_outside(canyon)
		_sight(canyon)
		_low_sight(canyon)
		_limits(canyon)
		_lesson(canyon)
	_hills(load(HILLS) as TerrainData)
	_flat()
	if _failures == 0:
		print("Rilievo da una forma: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Rilievo da una forma: %d controlli, %d falliti." % [_checks, _failures])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(1 if _failures > 0 else 0)


func _heights(canyon: TerrainData) -> void:
	var worst: float = 0.0
	var low: int = 0
	for p: Vector2 in _points(canyon.shape.rect):
		var here: float = TerrainData.height(canyon, p)
		worst = maxf(worst, absf(here - canyon.shape.height_at(p)))
		low += int(here < LOW)
	_check("le quote sono quelle della forma (scarto massimo %.6f)" % worst, worst <= NEAR)
	_check("fra i punti guardati ce ne sono sotto %.0f (%d)" % [LOW, low], low > 0)


# Oltre ogni lato vale la quota del bordo più vicino.
func _outside(canyon: TerrainData) -> void:
	var area: Rect2 = canyon.shape.rect
	var middle: Vector2 = area.get_center()
	for edge: Vector2 in [Vector2(area.position.x, middle.y), Vector2(area.end.x, middle.y),
			Vector2(middle.x, area.position.y), Vector2(middle.x, area.end.y)]:
		var there: float = TerrainData.height(canyon, edge + (edge - middle).normalized() * OUTSIDE)
		var wanted: float = canyon.shape.height_at(edge)
		_check("fuori, oltre %s, vale il bordo (%.2f, bordo %.2f)" % [edge, there, wanted],
				absf(there - wanted) <= NEAR and not is_zero_approx(there))


# Guardando in giù a 45° da sopra ogni punto basso, il punto visto sta sullo sguardo.
func _sight(canyon: TerrainData) -> void:
	for toward: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		var worst: float = 0.0
		var below: int = 0
		for p: Vector2 in _points(canyon.shape.rect):
			if canyon.shape.height_at(p) >= LOW:
				continue
			var eye: Vector3 = TerrainData.ground(canyon, p, EYE_LIFT)
			var spot: Vector2 = TerrainData.seen(canyon, eye, Vector3(toward.x, -1.0, toward.y).normalized())
			var ground: float = canyon.shape.height_at(spot)
			below += int(ground < LOW)
			# A 45° lo sguardo scende di quanto va avanti.
			var ahead: float = (spot - p).dot(toward)
			worst = maxf(worst, absf(ground - (eye.y - ahead)))
			worst = maxf(worst, (p + toward * ahead).distance_to(spot))
		_check("lo sguardo verso %s tocca il terreno (scarto massimo %.3f, %d volte sotto lo zero)" % [toward, worst, below],
				worst <= SEEN_NEAR and below > 0)


# Sguardi radenti dai punti del campo verso ogni lato: il punto visto sta sullo sguardo,
# e prima niente lo copre.
func _low_sight(canyon: TerrainData) -> void:
	var fall: float = tan(deg_to_rad(LOW_DEGREES))
	var worst: float = 0.0
	var hidden: int = 0
	var looks: int = 0
	for p: Vector2 in _points(canyon.shape.bounds()):
		if canyon.shape.is_outside(p):
			continue
		var eye: Vector3 = TerrainData.ground(canyon, p, LOW_EYE)
		for toward: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
			var spot: Vector2 = TerrainData.seen(canyon, eye, Vector3(toward.x, -fall, toward.y).normalized())
			var ahead: float = (spot - p).dot(toward)
			looks += 1
			worst = maxf(worst, absf(canyon.shape.height_at(spot) - (eye.y - ahead * fall)))
			for k: int in int(ahead / SEEN_NEAR):
				var far: float = k * SEEN_NEAR
				if canyon.shape.height_at(p + toward * far) > eye.y - far * fall + SEEN_NEAR:
					hidden += 1
					break
	_check("%d sguardi a %.0f gradi si fermano sul primo terreno (scarto massimo %.3f, coperti %d)" % [looks, LOW_DEGREES, worst, hidden],
			looks > 0 and worst <= SEEN_NEAR and hidden == 0)


func _limits(canyon: TerrainData) -> void:
	_check("la quota più bassa è quella della forma (%.2f)" % canyon.lowest(), canyon.lowest() == canyon.shape.height_min)
	_check("la quota più alta è quella della forma (%.2f)" % canyon.highest(), canyon.highest() == canyon.shape.height_max)
	_check("il rettangolo è quello della forma (%s)" % canyon.rect(), canyon.rect() == canyon.shape.rect)
	var area: Rect2 = canyon.rect()
	_check("dentro il rettangolo c'è sempre rilievo, fuori no",
			canyon.is_hilly(Rect2(area.get_center(), Vector2.ONE)) and canyon.is_hilly(Rect2(area.position, Vector2.ONE))
			and not canyon.is_hilly(Rect2(area.end + Vector2.ONE, Vector2.ONE)))


# Quello che arriva agli shader.
func _lesson(canyon: TerrainData) -> void:
	var material: ShaderMaterial = ShaderMaterial.new()
	TerrainData.teach(canyon, material)
	var grid: Vector2i = canyon.shape.grid_size()
	_check("shader: il rettangolo della forma", material.get_shader_parameter(&"terrain_rect") == _as_vector(canyon.shape.rect))
	_check("shader: fuori vale il bordo", material.get_shader_parameter(&"terrain_clamp") == 1.0)
	_check("shader: c'è rilievo, lungo quanto il lato più lungo",
			material.get_shader_parameter(&"terrain_size") == maxf(canyon.shape.rect.size.x, canyon.shape.rect.size.y))
	_check("shader: i punti della tabella (%s)" % grid, material.get_shader_parameter(&"terrain_grid") == Vector2(grid))
	var picture: Image = (material.get_shader_parameter(&"terrain_map") as Texture2D).get_image()
	var corner: Vector2i = grid - Vector2i.ONE
	_check("shader: l'immagine è quella delle quote", picture.get_size() == grid
			and absf(picture.get_pixelv(corner).r - canyon.shape.height_at(canyon.shape.rect.end)) < 0.05
			and absf(picture.get_pixel(corner.x, 0).r - canyon.shape.height_at(Vector2(canyon.shape.rect.end.x, canyon.shape.rect.position.y))) < 0.05)


func _hills(hills: TerrainData) -> void:
	var square: Rect2 = Rect2(-Vector2.ONE * hills.size * 0.5, Vector2.ONE * hills.size)
	_check("colline: il rettangolo è il quadrato centrato (%s)" % hills.rect(), hills.rect() == square)
	_check("colline: la quota più bassa è zero", hills.lowest() == 0.0)
	_check("colline: fuori è zero", TerrainData.height(hills, square.end + Vector2.ONE * OUTSIDE) == 0.0)
	var material: ShaderMaterial = ShaderMaterial.new()
	TerrainData.teach(hills, material)
	_check("colline: agli shader arriva il quadrato, e fuori zero",
			material.get_shader_parameter(&"terrain_rect") == _as_vector(square)
			and material.get_shader_parameter(&"terrain_size") == hills.size
			and material.get_shader_parameter(&"terrain_clamp") == 0.0)


func _flat() -> void:
	var material: ShaderMaterial = ShaderMaterial.new()
	TerrainData.teach(null, material)
	_check("senza rilievo la quota è zero", TerrainData.height(null, Vector2(3.0, 4.0)) == 0.0)
	_check("senza rilievo gli shader restano in piano", material.get_shader_parameter(&"terrain_size") == 0.0)


func _points(area: Rect2) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for j: int in POINTS.y:
		for i: int in POINTS.x:
			points.append(area.position + area.size * (Vector2(i, j) + Vector2.ONE * 0.5) / Vector2(POINTS))
	return points


func _as_vector(area: Rect2) -> Vector4:
	return Vector4(area.position.x, area.position.y, area.size.x, area.size.y)


func _check(what: String, good: bool) -> void:
	_checks += 1
	if not good:
		_failures += 1
	print("%s %s" % ["[ok]" if good else "[NO]", what])
