class_name BoutView
extends MultiMeshInstance3D
## I segni dell'ottavo gruppo di mostri nuovi: le bolle della canocchia addosso ai nemici, ognuna del suo
## colore; i sassi del casuario; la sfida del grillo sopra al rivale e gli occhi di chi sta a guardare; la
## spina nel fianco, il fiore della testa finta, la testa lasciata a terra e i cactus del diavolo spinoso.
## Un solo disegno per tutti, col tempo del gioco; qui non ci sono conti di gioco.
## Disegni: tools/sign_sprites.py. Lo riempie la Squadra.

const SHEET: Texture2D = preload("res://art/rig/bouts.png")
const SHADER: Shader = preload("res://shaders/bout_sign.gdshader")
enum Kind { BUBBLE, POP, POP_LATE, STONE, STONE_TURNED, SHADE, TRAIL, RIVAL, RIVAL_HIGH, WATCHER, THORN, FLOWER, DECOY = 16, CACTUS }
const KINDS: int = 18
const MOST: int = 512
const BUBBLE_SIZE: float = 0.46
const STONE_SIZE: float = 0.7
const SHADE_COLOR: Color = Color(0.5, 0.5, 0.62)
const RIVAL_SIZE: float = 0.95
const WATCHER_SIZE: float = 0.4
const THORN_SIZE: float = 0.62
const FLOWER_SIZE: float = 0.95
## Quanti gradini ha il fiore, da chiuso ad aperto.
const FLOWER_STEPS: int = 5
const DECOY_SIZE: float = 1.25
const CACTUS_SIZE: float = 1.0
const POP_SIZE: float = 0.95
const POP_HEIGHT: float = 0.65
const POP_SECONDS: float = 0.2
## Nell'ultima parte del suo tempo una pianta lampeggia.
const LAST_SHARE: float = 0.15
## Fin dove si cerca, nel fotogramma prima, lo stesso sasso.
const STRIDE_MOST: float = 1.6

var terrain: TerrainData
## [dove, quanto è alto il nemico, i colori (una bolla l'uno), seme]
var bubbles: Array[Array] = []
## [dove, quota, quanto è girato, colore, si muove]
var stones: Array[Array] = []
## [dove, quanto è alto, forza 0-1]
var rivals: Array[Array] = []
## [dove, quanto è alto]
var watchers: Array[Array] = []
## [dove, quanto è alto]
var thorns: Array[Array] = []
## [dove, quota, parte dei morsi che restano]
var flowers: Array[Array] = []
## [dove, parte del tempo che resta, genere (0 = la testa finta, 1 = un cactus)]
var plants: Array[Array] = []
## Le bolle che stanno scoppiando: [dove, colore, da quanto]
var _pops: Array[Array] = []
## Dov'erano i sassi nel fotogramma prima: da lì si capisce da che parte lasciano la scia.
var _stones_before: PackedVector2Array = []
var _facing: Basis = Basis.IDENTITY
var _time: float = 0.0
var _count: int = 0


func _init() -> void:
	name = "BoutView"
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = SHADER
	look.set_shader_parameter(&"sheet", SHEET)
	look.set_shader_parameter(&"kinds", float(KINDS))
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	material_override = look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 1000.0


## Quanti segni si vedono adesso (per le prove).
func shown() -> int:
	return multimesh.visible_instance_count


## Una bolla che scoppia, solo da vedere.
func pop(at: Vector2, color: Color) -> void:
	_pops.append([at, color, 0.0])


## hidden = figure in posa, o una scena: non si vede niente.
func advance(sim_delta: float, hidden: bool, tilt: float, turn: float) -> void:
	_time += sim_delta
	_count = 0
	for k: int in range(_pops.size() - 1, -1, -1):
		_pops[k][2] = (_pops[k][2] as float) + sim_delta
		if _pops[k][2] >= POP_SECONDS:
			_pops.remove_at(k)
	if hidden:
		_pops.clear()
	else:
		_facing = CameraConfig.sprite_basis(tilt, turn)
		# Prima le cose a terra, poi quelle addosso ai nemici.
		_draw_plants()
		_draw_stones()
		_draw_marks()
		_draw_bubbles()
	multimesh.visible_instance_count = _count


func _draw_plants() -> void:
	for plant: Array in plants:
		var left: float = plant[1]
		if left < LAST_SHARE and fposmod(_time, 0.3) < 0.1:
			continue
		var at: Vector2 = plant[0]
		var sway: float = 0.05 * sin(_time * 2.2 + at.x)
		if plant[2] == 0:
			_put(at, 0.0, DECOY_SIZE * 0.42, DECOY_SIZE * Vector2.ONE, sway * 0.4, Kind.DECOY)
			_put_flower(at, DECOY_SIZE * 0.92, left, sway)
		else:
			_put(at, 0.0, CACTUS_SIZE * 0.46, CACTUS_SIZE * Vector2(1.0 - sway, 1.0 + sway), sway, Kind.CACTUS)
	for mark: Array in flowers:
		_put_flower(mark[0], mark[1], mark[2], 0.07 * sin(_time * 2.6 + (mark[0] as Vector2).x))


# Quanto è aperto il fiore: chiuso solo quando i morsi sono finiti.
func _put_flower(at: Vector2, up: float, part: float, sway: float) -> void:
	var step: int = 0 if part <= 0.0 else clampi(ceili(part * (FLOWER_STEPS - 1)), 1, FLOWER_STEPS - 1)
	_put(at, 0.0, up + FLOWER_SIZE * 0.1, FLOWER_SIZE * Vector2.ONE, sway, Kind.FLOWER + step, Color.WHITE, false, 0.2)


func _draw_stones() -> void:
	var before: PackedVector2Array = _stones_before
	_stones_before = PackedVector2Array()
	for stone: Array in stones:
		var at: Vector2 = stone[0]
		var lift: float = stone[1]
		var turned: float = stone[2]
		var color: Color = stone[3]
		_stones_before.append(at)
		_put_shade(at, STONE_SIZE * 0.95 / (1.0 + lift * 0.5))
		if stone[4]:
			var way: Vector2 = _way_from(before, at)
			if way != Vector2.ZERO:
				# Dietro al sasso, lungo la strada come la si vede sullo schermo.
				var seen: Vector2 = Vector2(way.x * _facing.x.x + way.y * _facing.x.z, way.x * _facing.y.x + way.y * _facing.y.z)
				_put(at - way * 0.62, lift, STONE_SIZE * 0.5, Vector2(1.0, 0.62), seen.angle(), Kind.TRAIL, color, true)
		var hop: float = 1.0 + (0.06 * sin(_time * 30.0) if stone[4] else 0.0)
		_put(at, lift, STONE_SIZE * 0.44, STONE_SIZE * Vector2(1.0 / hop, hop), turned, Kind.STONE_TURNED if posmod(floori(turned / PI), 2) == 1 else Kind.STONE, color, true, 0.16)


# Da che parte va un sasso: il più vicino del fotogramma prima.
func _way_from(before: PackedVector2Array, at: Vector2) -> Vector2:
	var nearest: float = STRIDE_MOST
	var way: Vector2 = Vector2.ZERO
	for spot: Vector2 in before:
		var far: float = spot.distance_to(at)
		if far > 0.001 and far < nearest:
			nearest = far
			way = (at - spot) / far
	return way


func _draw_marks() -> void:
	for mark: Array in watchers:
		var at: Vector2 = mark[0]
		_put(at, 0.0, (mark[1] as float) * 0.98 + 0.12 + 0.05 * absf(sin(_time * 5.0 + at.x * 3.0)), WATCHER_SIZE * Vector2.ONE, 0.0, Kind.WATCHER)
	for mark: Array in thorns:
		var tall: float = mark[1]
		var size: float = THORN_SIZE * clampf(tall, 0.9, 1.8)
		_put(mark[0], 0.0, tall * 0.46, size * Vector2.ONE, 0.06 * sin(_time * 7.0), Kind.THORN, Color.WHITE, false, 0.22, -tall * 0.3)
	for mark: Array in rivals:
		var force: float = clampf(mark[2], 0.0, 1.0)
		var beat: float = 1.0 + (0.05 + 0.07 * force) * sin(_time * (6.0 + 6.0 * force))
		var kind: int = Kind.RIVAL_HIGH if fposmod(_time * (3.0 + 4.0 * force), 1.0) < 0.5 else Kind.RIVAL
		_put(mark[0], 0.0, (mark[1] as float) + 0.42 + 0.12 * force, RIVAL_SIZE * (0.75 + 0.4 * force) * beat * Vector2.ONE, 0.0, kind, Color.WHITE.lerp(Color(0.85, 0.74, 0.74), 1.0 - force))


func _draw_bubbles() -> void:
	for body: Array in bubbles:
		var tall: float = body[1]
		var colors: PackedColorArray = body[2]
		var dice: int = body[3]
		var size: float = BUBBLE_SIZE * clampf(0.55 + 0.45 * tall, 0.85, 1.9)
		for k: int in colors.size():
			var angle: float = dice * 2.4 + TAU * k / maxi(colors.size(), 1)
			var spread: float = 0.0 if colors.size() == 1 else 0.32
			var shake: float = sin(_time * 9.0 + dice + k * 2.1)
			_put(body[0], 0.0, tall * (0.56 + spread * 0.9 * sin(angle)) + 0.02 * shake, size * (1.0 - 0.1 * (k % 2)) * Vector2(1.0 + 0.07 * shake, 1.0 - 0.07 * shake), 0.0, Kind.BUBBLE, colors[k], true, 0.2 + 0.02 * k, tall * spread * cos(angle))
	for burst: Array in _pops:
		var gone: float = (burst[2] as float) / POP_SECONDS
		_put(burst[0], 0.0, POP_HEIGHT, POP_SIZE * (0.75 + 0.5 * gone) * Vector2.ONE, 0.0, Kind.POP if gone < 0.45 else Kind.POP_LATE, burst[1], true, 0.3)


# L'ombra sotto a un sasso, stesa sul terreno.
func _put_shade(at: Vector2, size: float) -> void:
	if _count >= MOST:
		return
	var flat: Basis = TerrainData.lean(terrain, at)
	_write(Transform3D(Basis(flat.x * size, flat.z * -size, flat.y), TerrainData.ground(terrain, at, 0.06)), Kind.SHADE, SHADE_COLOR, false)


# Un segno rivolto alla telecamera: lift = quanto è staccato da terra, up = quanto in alto e aside = quanto di
# lato lungo il disegno del nemico, near = quanto più vicino a chi guarda.
func _put(at: Vector2, lift: float, up: float, size: Vector2, roll: float, kind: int, color: Color = Color.WHITE, dyed: bool = false, near: float = 0.14, aside: float = 0.0) -> void:
	if _count >= MOST or size.x <= 0.01:
		return
	var place: Vector3 = TerrainData.ground(terrain, at, lift) + _facing.y * up + _facing.x * aside + _facing.z * near
	_write(Transform3D(_facing * Basis(Vector3.BACK, roll) * Basis.from_scale(Vector3(size.x, size.y, 1.0)), place), kind, color, dyed)


func _write(where: Transform3D, kind: int, color: Color, dyed: bool) -> void:
	multimesh.set_instance_transform(_count, where)
	multimesh.set_instance_color(_count, color)
	multimesh.set_instance_custom_data(_count, Color(kind, 1.0 if dyed else 0.0, 0.0, 0.0))
	_count += 1
