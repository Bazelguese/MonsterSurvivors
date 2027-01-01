class_name SignView
extends MultiMeshInstance3D
## I piccoli segni sopra a mostri e nemici: il cerchietto di chi guarda il secondo occhio del
## cavalluccio, le corna che il cervo ha lasciato a terra, una luce per ogni punta che ha adesso, e le
## scosse che corrono sul pelo dello scoiattolo; le impronte dell'elefante, la preda della formica, la
## cenere e i fiori dell'upupa, le palle di fango e le faville in volo. Un solo disegno per tutti, col tempo del gioco.
## Disegni: tools/sign_sprites.py.

const SHEET: Texture2D = preload("res://art/rig/signs.png")
const SHADER: Shader = preload("res://shaders/dig_clod.gdshader")
const KINDS: int = 11
enum Kind { EYE, ANTLER, TIP, SPARK, SPARK_WIDE, PRINT, PREY, ASH, PETAL, MUD, EMBER }
const MOST: int = 128
const EYE_SIZE: float = 0.62
const ANTLER_SIZE: float = 1.0
const TIP_SIZE: float = 0.26
const SPARK_SIZE: float = 0.42
const PRINT_SIZE: float = 0.3
const PREY_SIZE: float = 0.7
const ASH_SIZE: float = 0.8
const PETAL_SIZE: float = 0.95
const MUD_SIZE: float = 0.75
const EMBER_SIZE: float = 0.45
## Gli ultimi secondi a terra le corna lampeggiano.
const LAST_SECONDS: float = 2.0
## Quante scosse a pelo pieno.
const SPARKS_FULL: int = 7

var terrain: TerrainData
var _time: float = 0.0
var _count: int = 0


func _init() -> void:
	name = "SignView"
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


## Quanti se ne vedono adesso (per le prove).
func shown() -> int:
	return multimesh.visible_instance_count


## eyes: [dove, quanto in alto]. antlers: le corna a terra. lights: [dove, quanto è grande il disegno,
## quante unità, quanto è piena la riserva, come si vede, quanto è sollevato].
func advance(sim_delta: float, eyes: Array[Array], antlers: Array[SquadAntlers.Fallen], lights: Array[Array], tilt: float, turn: float) -> void:
	_time += sim_delta
	_count = 0
	var facing: Basis = CameraConfig.sprite_basis(tilt, turn)
	for eye: Array in eyes:
		var beat: float = 0.5 + 0.5 * sin(_time * 5.0)
		_put(facing, eye[0], (eye[1] as float) + 0.08 * beat, EYE_SIZE * (0.94 + 0.08 * beat), 0.0, Kind.EYE)
	for left: SquadAntlers.Fallen in antlers:
		if left.left < LAST_SECONDS and fmod(left.left, 0.3) < 0.1:
			continue
		var age: float = left.life - left.left
		var fall: float = maxf(1.0 - age * 4.0, 0.0)
		_put(facing, left.at, ANTLER_SIZE * 0.42 + 1.4 * fall * fall, ANTLER_SIZE, fall * 0.8, Kind.ANTLER)
	for light: Array in lights:
		var at: Vector2 = light[0]
		var wide: float = light[1]
		var lift: float = light[5]
		if light[4] == GaugeData.Shown.PRINTS:
			# I pallini delle impronte, in fila sopra la testa: l'ultima è più grande.
			var colors: PackedColorArray = light[6]
			for k: int in colors.size():
				var last: bool = k == colors.size() - 1
				var side: Vector2 = Vector2(facing.x.x, facing.x.z) * (k - (colors.size() - 1) * 0.5) * PRINT_SIZE * 1.05
				_put(facing, at + side, lift + wide * 1.02 + 0.2 + (0.05 * sin(_time * 4.0) if last else 0.0), PRINT_SIZE * (1.45 if last else 1.0), 0.0, Kind.PRINT, colors[k])
		elif light[4] == GaugeData.Shown.TIPS:
			var many: int = light[2]
			for k: int in many:
				# Un ventaglio sopra la testa, una luce per punta.
				var turned: float = (k - (many - 1) * 0.5) * minf(0.3, 1.9 / maxf(many, 1))
				var side: Vector2 = Vector2(facing.x.x, facing.x.z) * sin(turned) * wide * 0.5
				_put(facing, at + side, lift + wide * (0.62 + 0.42 * cos(turned)) + 0.03 * sin(_time * 3.0 + k), TIP_SIZE, -turned, Kind.TIP)
		else:
			var share: float = light[3]
			for k: int in roundi(SPARKS_FULL * share):
				# Saltano da un punto all'altro del corpo, più svelte quando è pieno.
				var step: float = floorf(_time * (5.0 + 5.0 * share) + k * 0.37)
				var spot: float = fposmod(sin(step * 12.9898 + k * 78.233) * 43758.5453, 1.0)
				var other: float = fposmod(sin(step * 39.346 + k * 11.135) * 24634.6345, 1.0)
				var side: Vector2 = Vector2(facing.x.x, facing.x.z) * (spot - 0.5) * wide * 0.9
				_put(facing, at + side, lift + wide * (0.15 + 0.7 * other), SPARK_SIZE * (0.6 + 0.4 * share), (spot - 0.5) * 3.0, Kind.SPARK if k % 3 != 0 else Kind.SPARK_WIDE)
	multimesh.visible_instance_count = _count


## Il segno sulla preda della formica ([dove, quanto in alto, quanto odore c'è]), la cenere, i fiori
## da cogliere e le palle in volo. Si chiama dopo advance.
func advance_more(prey: Array[Array], ash: PackedVector2Array, ash_left: PackedFloat32Array, petals: PackedVector2Array, petals_left: PackedFloat32Array, balls: Array[SquadLobs.Ball], tilt: float, turn: float) -> void:
	var facing: Basis = CameraConfig.sprite_basis(tilt, turn)
	for mark: Array in prey:
		var smell: float = mark[2]
		_put(facing, mark[0], (mark[1] as float) + 0.07 * sin(_time * (3.0 + 5.0 * smell)), PREY_SIZE * (0.85 + 0.5 * smell), 0.0, Kind.PREY)
	for k: int in ash.size():
		if not (ash_left[k] < LAST_SECONDS and fmod(ash_left[k], 0.3) < 0.1):
			_put(facing, ash[k], ASH_SIZE * 0.3, ASH_SIZE, 0.0, Kind.ASH)
	for k: int in petals.size():
		if not (petals_left[k] < LAST_SECONDS and fmod(petals_left[k], 0.3) < 0.1):
			_put(facing, petals[k], PETAL_SIZE * 0.45, PETAL_SIZE * (1.0 + 0.05 * sin(_time * 3.0 + k)), 0.08 * sin(_time * 2.0 + k * 1.7), Kind.PETAL)
	for ball: SquadLobs.Ball in balls:
		if ball.bone or ball.sand:
			continue
		var at: Vector3 = SquadLobs.place_of(ball)
		_put(facing, Vector2(at.x, at.z), at.y, EMBER_SIZE if ball.ember else MUD_SIZE, ball.time * (14.0 if ball.ember else 7.0), Kind.EMBER if ball.ember else Kind.MUD)
	multimesh.visible_instance_count = _count


func _put(facing: Basis, at: Vector2, up: float, size: float, roll: float, kind: Kind, color: Color = Color.WHITE) -> void:
	if _count >= MOST:
		return
	var place: Vector3 = TerrainData.ground(terrain, at, up) + facing.z * 0.12
	multimesh.set_instance_transform(_count, Transform3D(facing * Basis(Vector3.BACK, roll) * Basis.from_scale(Vector3(size, size, size)), place))
	multimesh.set_instance_color(_count, color)
	multimesh.set_instance_custom_data(_count, Color(kind, 0.0, 0.0, 0.0))
	_count += 1
