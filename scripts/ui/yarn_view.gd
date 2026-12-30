class_name YarnView
extends MultiMeshInstance3D
## I segni del settimo gruppo di mostri nuovi: le ossa del gipeto (in fila sopra di lui, in prestito
## attorno a chi le ha, in volo), i giri di seta e i bozzoli del bruco con le farfalle e il filo teso, la
## zeta di chi la rana ha addormentato, gli sbuffi del ghepardo che ansima. Un solo disegno per tutti, col
## tempo del gioco. Disegni: tools/sign_sprites.py. Lo tiene la Squadra.

const SHEET: Texture2D = preload("res://art/rig/yarns.png")
const SHADER: Shader = preload("res://shaders/dig_clod.gdshader")
enum Kind { BONE, BAND, COCOON, MOTH, MOTH_SHUT, SLEEP, PUFF, STRAND }
const KINDS: int = 8
const MOST: int = 256
const TROPHY_SIZE: float = 0.4
const LENT_SIZE: float = 0.5
const DROP_SIZE: float = 0.62
const MOTH_SIZE: float = 0.72
const SLEEP_SIZE: float = 0.62
const PUFF_SIZE: float = 0.5
const STRAND_THICK: float = 0.55
const STRAND_SECONDS: float = 0.22
## Quanti sbuffi per chi ansima, e quanto dura ognuno.
const PUFFS: int = 3
const PUFF_SECONDS: float = 0.8
## Gli ultimi secondi un osso in prestito lampeggia.
const LAST_SECONDS: float = 2.0

## Le ossa in prestito a qualcuno: quante e per quanto ancora.
class Lent:
	var count: int = 0
	var left: float = 0.0

var terrain: TerrainData
## [dove, quanto è alto, fili (-1 = chiuso), quanto ha rotolato]
var cocoons: Array[Array] = []
var wings: Array[HordeCocoons.Wing] = []
var sleepers: Array[Array] = []
## Le ossa in prestito, per mostro (-1 = il domatore).
var lent: Dictionary[int, Lent] = {}
var _strands: Array[Array] = []
var _time: float = 0.0
var _count: int = 0


func _init() -> void:
	name = "YarnView"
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


## who = -1 il domatore. count 0 = non ne ha più.
func lend(who: int, count: int, seconds: float) -> void:
	if count <= 0:
		lent.erase(who)
		return
	var bones: Lent = Lent.new()
	bones.count = count
	bones.left = seconds
	lent[who] = bones


## Un osso di who si è rotto fermando un colpo.
func snap(who: int) -> void:
	if lent.has(who):
		lent[who].count -= 1
		if lent[who].count <= 0:
			lent.erase(who)


## Il filo appena sputato, da from a to (a terra; up = da che altezza parte).
func spin(from: Vector2, to: Vector2, up: float) -> void:
	_strands.append([from, to, up, STRAND_SECONDS])


## trophies: [dove, quanto in alto, i colori]. pants: [dove, quanto è grande, da che parte ha il muso].
## bearers: per ognuno che può avere ossa in prestito, [dove, quanto è grande]. balls: le ossa in volo.
## out = figure in posa, o una scena: non si vede niente.
func advance(sim_delta: float, out: bool, trophies: Array[Array], pants: Array[Array], bearers: Dictionary[int, Array], balls: Array[SquadLobs.Ball], tilt: float, turn: float) -> void:
	_time += sim_delta
	_count = 0
	for who: int in lent.keys():
		lent[who].left -= sim_delta
		if lent[who].left <= 0.0:
			lent.erase(who)
	for k: int in range(_strands.size() - 1, -1, -1):
		_strands[k][3] = (_strands[k][3] as float) - sim_delta
		if _strands[k][3] <= 0.0:
			_strands.remove_at(k)
	if not out:
		var facing: Basis = CameraConfig.sprite_basis(tilt, turn)
		var side: Vector2 = Vector2(facing.x.x, facing.x.z)
		_draw_silk(facing, side)
		_draw_bones(facing, side, trophies, bearers, balls)
		for mark: Array in sleepers:
			for k: int in 2:
				var rise: float = fposmod(_time * 0.55 + k * 0.5 + (mark[0] as Vector2).x * 0.3, 1.0)
				_put(facing, (mark[0] as Vector2) + side * (0.12 + 0.3 * rise), (mark[1] as float) * 0.9 + 0.55 * rise, SLEEP_SIZE * (0.5 + 0.5 * rise) * minf((1.0 - rise) * 5.0, 1.0), 0.15 * sin(rise * 6.0), Kind.SLEEP)
		for pant: Array in pants:
			for k: int in PUFFS:
				var age: float = fposmod(_time / PUFF_SECONDS + k / float(PUFFS), 1.0)
				var size: float = pant[1]
				_put(facing, (pant[0] as Vector2) + side * (pant[2] as float) * size * (0.42 + 0.3 * age), size * (0.42 + 0.35 * age), PUFF_SIZE * (0.5 + 0.7 * age) * minf((1.0 - age) * 3.0, 1.0), k + age, Kind.PUFF)
	multimesh.visible_instance_count = _count


func _draw_silk(facing: Basis, side: Vector2) -> void:
	for mark: Array in cocoons:
		var at: Vector2 = mark[0]
		var tall: float = mark[1]
		var turned: float = mark[3]
		if mark[2] == -1:
			# Chiuso: ogni tanto chi c'è dentro si agita; se rotola, gira.
			var kick: float = 0.09 * sin(_time * 34.0) * float(fposmod(_time + at.x * 0.7, 1.9) < 0.25)
			_put(facing, at, tall * 0.56, tall * 1.22, kick - turned, Kind.COCOON)
		else:
			for k: int in mark[2]:
				_put(facing, at, tall * (0.3 + 0.24 * k), tall * (0.98 - 0.1 * k), 0.12 * (1.0 if k % 2 == 0 else -1.0), Kind.BAND)
	for wing: HordeCocoons.Wing in wings:
		var beat: bool = fposmod(_time * 7.0 + wing.seed, 1.0) < 0.55
		_put(facing, wing.at, 0.85 + 0.14 * sin(_time * 6.0 + wing.seed), MOTH_SIZE * minf(wing.left * 4.0, 1.0), 0.25 * sin(_time * 3.0 + wing.seed), Kind.MOTH if beat else Kind.MOTH_SHUT)
	for strand: Array in _strands:
		var from: Vector3 = TerrainData.ground(terrain, strand[0], strand[2])
		var to: Vector3 = TerrainData.ground(terrain, strand[1], 0.6)
		var gone: float = 1.0 - (strand[3] as float) / STRAND_SECONDS
		# Il filo corre dal bruco al nemico, poi si stacca dal bruco.
		_stretch(facing, from.lerp(to, clampf(gone * 2.0 - 1.0, 0.0, 1.0)), from.lerp(to, clampf(gone * 3.0, 0.0, 1.0)))


func _draw_bones(facing: Basis, side: Vector2, trophies: Array[Array], bearers: Dictionary[int, Array], balls: Array[SquadLobs.Ball]) -> void:
	for worn: Array in trophies:
		var colors: PackedColorArray = worn[2]
		for k: int in colors.size():
			var off: float = k - (colors.size() - 1) * 0.5
			# In fila sopra la testa, lungo il disegno: con la telecamera alta non gli finiscono dietro.
			var up: float = (worn[1] as float) + 0.3 - 0.05 * off * off
			var lean: Vector2 = Vector2(facing.y.x, facing.y.z) * up
			_put(facing, (worn[0] as Vector2) + lean + side * off * TROPHY_SIZE * 0.95, facing.y.y * up, TROPHY_SIZE, -0.18 * off + 0.05 * sin(_time * 2.4 + k), Kind.BONE, colors[k].lerp(Color.WHITE, 0.35))
	for who: int in lent:
		if not bearers.has(who):
			continue
		var bones: Lent = lent[who]
		if bones.left < LAST_SECONDS and fposmod(bones.left, 0.3) < 0.1:
			continue
		var size: float = bearers[who][1]
		for k: int in bones.count:
			var angle: float = _time * 1.8 + TAU * k / bones.count
			var ring: Vector2 = Vector2.from_angle(angle) * (0.35 + size * 0.42)
			_put(facing, (bearers[who][0] as Vector2) + ring, size * 0.5, LENT_SIZE, _time * 2.0 + k, Kind.BONE)
	for ball: SquadLobs.Ball in balls:
		if ball.bone:
			var at: Vector3 = SquadLobs.place_of(ball)
			_put(facing, Vector2(at.x, at.z), at.y, DROP_SIZE, ball.time * 13.0, Kind.BONE)


# Un pezzo di filo da a a b, voltato verso chi guarda.
func _stretch(facing: Basis, a: Vector3, b: Vector3) -> void:
	var length: float = a.distance_to(b)
	if length < 0.05 or _count >= MOST:
		return
	var along: Vector3 = (b - a) / length
	var up: Vector3 = facing.z.cross(along).normalized()
	multimesh.set_instance_transform(_count, Transform3D(Basis(along * length, up * STRAND_THICK, along.cross(up)), (a + b) * 0.5 + facing.z * 0.12))
	multimesh.set_instance_color(_count, Color.WHITE)
	multimesh.set_instance_custom_data(_count, Color(Kind.STRAND, 0.0, 0.0, 0.0))
	_count += 1


func _put(facing: Basis, at: Vector2, up: float, size: float, roll: float, kind: Kind, color: Color = Color.WHITE) -> void:
	if _count >= MOST or size <= 0.01:
		return
	var place: Vector3 = TerrainData.ground(terrain, at, up) + facing.z * 0.12
	multimesh.set_instance_transform(_count, Transform3D(facing * Basis(Vector3.BACK, roll) * Basis.from_scale(Vector3(size, size, size)), place))
	multimesh.set_instance_color(_count, color)
	multimesh.set_instance_custom_data(_count, Color(kind, 0.0, 0.0, 0.0))
	_count += 1
