class_name DigClods
extends MultiMeshInstance3D
## Le zolle che saltano su quando la talpa avanza mezza sepolta: nascono lungo la riga in cui il
## corpo entra nella terra, restano dove sono mentre lei passa, e ricadono. Coprono il taglio fra
## corpo e terreno. Un solo disegno per tutte, col tempo del gioco. Numeri: FieldBonesConfig, "Scavo".

const SHEET: Texture2D = preload("res://art/rig/clods.png")
const SHADER: Shader = preload("res://shaders/dig_clod.gdshader")
const KINDS: int = 4
const MOST: int = 96
## In più, il bordo di chi è sepolto adesso.
const MOST_RIM: int = 80

var config: FieldBonesConfig
var terrain: TerrainData

## Ognuna: dove (x e z del mondo), età, durata, grandezza, giro, quale, colore.
var _clods: Array[Array] = []
var _next: int = 0
## Le zolle del bordo di questo fotogramma: posto, alzata, grandezza, giro, quale, colore.
var _rim: Array[Array] = []
var _time: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	name = "DigClods"
	_rng.seed = 11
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
	multimesh.instance_count = MOST + MOST_RIM
	multimesh.visible_instance_count = 0
	material_override = look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 1000.0


## Ne fa saltare count attorno ad at. across = la riga del taglio (mezza larghezza, verso destra
## dello schermo), front = verso chi guarda; ahead = dove va: davanti ne nascono di più.
func scatter(count: int, at: Vector2, across: Vector2, front: Vector2, ahead: Vector2, tone: Color) -> void:
	for n: int in count:
		var side: float = _rng.randf_range(-1.0, 1.0)
		var near: bool = _rng.randf() < config.clod_front
		var place: Vector2 = at + across * side + ahead * _rng.randf_range(0.0, 1.0) + front * (_rng.randf_range(0.08, 0.34) if near else -_rng.randf_range(0.05, 0.3))
		var clod: Array = [place, 0.0, config.clod_seconds * _rng.randf_range(0.75, 1.3), _rng.randf_range(config.clod_size.x, config.clod_size.y), _rng.randf_range(-0.6, 0.6),
			_rng.randi_range(0, KINDS - 1), tone.lightened(_rng.randf_range(0.0, 0.22)) if _rng.randf() < 0.5 else tone.darkened(_rng.randf_range(0.0, 0.2))]
		if _clods.size() < MOST:
			_clods.append(clod)
		else:
			_clods[_next] = clod
			_next = (_next + 1) % MOST


## Il bordo di terra smossa attorno a chi è sepolto adesso: sta dove il corpo entra nel terreno e gli
## scorre sotto mentre avanza. share = quanto è sepolto, run = strada fatta finora verso la destra dello
## schermo. Va chiesto a ogni fotogramma.
func rim(at: Vector2, across: Vector2, front: Vector2, share: float, run: float, tone: Color) -> void:
	var gap: float = 2.0 * across.length() / config.rim_clods
	# Scorre più piano del terreno vero: se no si vedrebbe solo uno sfarfallio.
	var slid: float = run * 0.35 / gap
	for k: int in config.rim_clods:
		if _rim.size() >= MOST_RIM:
			return
		var u: float = (k + 1.0 - fposmod(slid, 1.0)) / config.rim_clods
		var who: int = k + floori(slid)
		var luck: float = absf(fmod(sin(who * 12.9898) * 437.585, 1.0))
		var luck_two: float = absf(fmod(sin(who * 78.233) * 437.585, 1.0))
		var side: float = u * 2.0 - 1.0
		var arc: float = sqrt(maxf(1.0 - side * side, 0.0))
		var size: float = config.rim_size * front.length() * lerpf(0.75, 1.25, luck) * (0.35 + 0.65 * smoothstep(0.0, 0.3, arc)) * share
		_rim.append([at + across * side + front * (0.03 + 0.09 * arc + 0.04 * luck_two), 0.26 + 0.12 * sin(_time * 17.0 + luck * TAU), size, (luck_two - 0.5) * 1.1, posmod(who, KINDS),
			tone.lightened(0.2 * luck_two) if luck > 0.45 else tone.darkened(0.25 * luck_two)])


## tilt e turn = come sta la camera (gradi).
func advance(sim_delta: float, tilt: float, turn: float) -> void:
	_time += sim_delta
	var k: int = 0
	while k < _clods.size():
		_clods[k][1] += sim_delta
		if _clods[k][1] >= _clods[k][2]:
			_clods[k] = _clods[-1]
			_clods.pop_back()
		else:
			k += 1
	_next = _next % maxi(_clods.size(), 1)
	multimesh.visible_instance_count = _clods.size() + _rim.size()
	if multimesh.visible_instance_count == 0:
		return
	var facing: Basis = CameraConfig.sprite_basis(tilt, turn)
	for n: int in _clods.size():
		var clod: Array = _clods[n]
		var u: float = clod[1] / clod[2]
		# Salta su in un attimo, resta, e torna nella terra.
		var out: float = smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.55, 1.0, u))
		var hop: float = 0.55 * maxf(sin(PI * minf(u / 0.5, 1.0)), 0.0)
		var size: float = clod[3] * (0.55 + 0.45 * out)
		var place: Vector3 = TerrainData.ground(terrain, clod[0], size * (out * 0.62 + hop * 0.5 - 0.5))
		multimesh.set_instance_transform(n, Transform3D(facing * Basis(Vector3.BACK, clod[4] * (1.0 + u)) * Basis.from_scale(Vector3(size * 1.15, size, size)), place))
		multimesh.set_instance_color(n, clod[6])
		multimesh.set_instance_custom_data(n, Color(clod[5], 0.0, 0.0, 0.0))
	for k_rim: int in _rim.size():
		var piece: Array = _rim[k_rim]
		var size: float = piece[2]
		multimesh.set_instance_transform(_clods.size() + k_rim, Transform3D(facing * Basis(Vector3.BACK, piece[3]) * Basis.from_scale(Vector3(size * 1.2, size, size)), TerrainData.ground(terrain, piece[0], size * piece[1])))
		multimesh.set_instance_color(_clods.size() + k_rim, piece[5])
		multimesh.set_instance_custom_data(_clods.size() + k_rim, Color(piece[4], 0.0, 0.0, 0.0))
	_rim.clear()
