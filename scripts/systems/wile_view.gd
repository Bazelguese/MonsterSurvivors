class_name WileView
extends MultiMeshInstance3D
## I segni del sesto gruppo di mostri nuovi: il cuore su chi imbocca il cuculo, la stella su chi è
## abbagliato, gli aculei dell'istrice sulla schiena dei nemici (col numero sopra gli élite), l'uovo, la
## falsa luce e la piuma, gli specchi, e il cerchio d'acqua del banco. Un solo disegno per tutti i segni,
## col tempo del gioco. Disegni: tools/sign_sprites.py. Lo tiene la Squadra.

const SHEET: Texture2D = preload("res://art/rig/wiles.png")
const SHADER: Shader = preload("res://shaders/dig_clod.gdshader")
const SHOAL: Shader = preload("res://shaders/shoal.gdshader")
enum Kind { HEART, STAR, QUILL, EGG, LIGHT, FEATHER, MIRROR, DIGIT }
const KINDS: int = 17
const MOST: int = 320
const HEART_SIZE: float = 0.4
const STAR_SIZE: float = 0.42
const QUILL_SIZE: float = 0.55
const EGG_SIZE: float = 0.95
const LIGHT_SIZE: float = 0.8
const FEATHER_SIZE: float = 0.75
const MIRROR_SIZE: float = 1.15
const DIGIT_SIZE: float = 0.42
## Quanti aculei al più si disegnano su un nemico: oltre non si contano a occhio.
const QUILLS_SEEN: int = 6
## Uno specchio ogni tanto lungo il giro.
const MIRROR_GAP: float = 1.6
const MIRRORS_MOST: int = 12
## Quanto resta acceso uno specchio che ha rimandato un colpo.
const FLASH_SECONDS: float = 0.22
## Un'onda ogni tanti nemici, e quante al più.
const WAVE_EACH: float = 4.0
const WAVES_MOST: float = 7.0
const SHOAL_FADE: float = 5.0

class Bank:
	var view: MeshInstance3D
	var at: Vector2 = Vector2.INF
	var radius: float = 0.0
	var count: int = 0
	var seen: float = 0.0

var terrain: TerrainData
var marks: Array[Array] = []
var quilled: Array[Array] = []
var lures: Array[HordeWiles.Lure] = []
var mirrors: Array[HordeWiles.Mirrors] = []
var _banks: Dictionary[int, Bank] = {}
var _flashes: Array[Vector3] = []
var _time: float = 0.0
var _count: int = 0


func _init() -> void:
	name = "WileView"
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


## Uno specchio ha rimandato un colpo in at.
func flash(at: Vector2) -> void:
	_flashes.append(Vector3(at.x, at.y, FLASH_SECONDS))


## Il banco del mostro monster (at INF = non c'è più).
func set_bank(monster: int, at: Vector2, radius: float, count: int) -> void:
	if not _banks.has(monster):
		if not at.is_finite():
			return
		_banks[monster] = Bank.new()
		_banks[monster].view = _new_shoal()
		_banks[monster].at = at
	var bank: Bank = _banks[monster]
	if at.is_finite() and (bank.seen <= 0.01 or not bank.at.is_finite()):
		_place(bank, at)
	bank.at = at
	bank.radius = radius if at.is_finite() else bank.radius
	bank.count = count


func _new_shoal() -> MeshInstance3D:
	var view: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE
	plane.subdivide_width = 24
	plane.subdivide_depth = 24
	view.mesh = plane
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.extra_cull_margin = 8.0
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SHOAL
	paint.render_priority = GroundMark.PRIORITY
	TerrainData.teach(terrain, paint)
	view.material_override = paint
	view.visible = false
	add_child(view)
	return view


func _place(bank: Bank, at: Vector2) -> void:
	bank.view.position = Vector3(at.x, 0.0, at.y)


## out = figure in posa, o una scena: non si vede niente.
func advance(sim_delta: float, out: bool, tilt: float, turn: float) -> void:
	_time += sim_delta
	_count = 0
	_advance_banks(sim_delta, out)
	var facing: Basis = CameraConfig.sprite_basis(tilt, turn)
	var side: Vector2 = Vector2(facing.x.x, facing.x.z)
	if not out:
		for mark: Array in marks:
			var bob: float = 0.05 * sin(_time * 4.0 + (mark[0] as Vector2).x)
			if mark[2] == HordeWiles.Way.FOOLED:
				_put(facing, mark[0], (mark[1] as float) + 0.18 + bob, HEART_SIZE * (1.0 + 0.12 * maxf(sin(_time * 7.0), 0.0)), 0.0, Kind.HEART)
			else:
				# Le stelle girano attorno alla testa.
				for k: int in 2:
					var angle: float = _time * 4.0 + PI * k
					_put(facing, (mark[0] as Vector2) + side * cos(angle) * 0.32, (mark[1] as float) + 0.12 + 0.07 * sin(angle), STAR_SIZE * (0.8 + 0.2 * sin(angle)), angle * 0.3, Kind.STAR)
		for worn: Array in quilled:
			_draw_quills(facing, side, worn)
		for lure: HordeWiles.Lure in lures:
			if lure.left < SignView.LAST_SECONDS and fmod(lure.left, 0.3) < 0.1:
				continue
			match lure.kind:
				HordeWiles.Bait.EGG:
					_put(facing, lure.at, EGG_SIZE * 0.42, EGG_SIZE, 0.08 * sin(_time * 6.0) * float(fmod(_time, 1.6) < 0.5), Kind.EGG)
				HordeWiles.Bait.LIGHT:
					_put(facing, lure.at, 0.75 + 0.08 * sin(_time * 2.2), LIGHT_SIZE, 0.06 * sin(_time * 1.7), Kind.LIGHT)
				HordeWiles.Bait.FEATHER:
					_put(facing, lure.at, 0.5 + 0.12 * sin(_time * 2.6), FEATHER_SIZE, 0.3 * sin(_time * 1.9), Kind.FEATHER)
		for hall: HordeWiles.Mirrors in mirrors:
			_draw_mirrors(facing, hall)
	for k: int in range(_flashes.size() - 1, -1, -1):
		_flashes[k].z -= sim_delta
		if _flashes[k].z <= 0.0:
			_flashes.remove_at(k)
	multimesh.visible_instance_count = _count


func _draw_quills(facing: Basis, side: Vector2, worn: Array) -> void:
	var at: Vector2 = worn[0]
	var tall: float = worn[1]
	var many: int = mini(worn[2], QUILLS_SEEN)
	var size: float = QUILL_SIZE * clampf(tall, 0.8, 1.6)
	var up: float = tall * (0.32 if worn[4] else 0.78)
	for k: int in many:
		# Un ventaglio sulla schiena.
		var turned: float = (k - (many - 1) * 0.5) * 0.42
		_put(facing, at + side * sin(turned) * tall * 0.36, up + tall * 0.22 * cos(turned), size, -turned, Kind.QUILL)
	if worn[3]:
		var text: String = str(worn[2])
		for k: int in text.length():
			_put(facing, at + side * (k - (text.length() - 1) * 0.5) * DIGIT_SIZE * 0.72, tall + 0.62, DIGIT_SIZE, 0.0, Kind.DIGIT + int(text[k]))


func _draw_mirrors(facing: Basis, hall: HordeWiles.Mirrors) -> void:
	var many: int = clampi(roundi(TAU * hall.radius / MIRROR_GAP), 5, MIRRORS_MOST)
	var grown: float = clampf((hall.total - hall.left) * 5.0, 0.0, 1.0) * clampf(hall.left * 4.0, 0.0, 1.0)
	for k: int in many:
		var at: Vector2 = hall.at + Vector2.from_angle(TAU * (k + 0.5) / many) * hall.radius
		var lit: float = 0.0
		for spot: Vector3 in _flashes:
			if Vector2(spot.x, spot.y).distance_to(at) < hall.radius:
				lit = maxf(lit, spot.z / FLASH_SECONDS)
		_put(facing, at, MIRROR_SIZE * 0.5 * grown, MIRROR_SIZE * grown, 0.0, Kind.MIRROR, Color.WHITE.lerp(Color(1.9, 1.9, 1.7), lit))


func _advance_banks(sim_delta: float, out: bool) -> void:
	for monster: int in _banks:
		var bank: Bank = _banks[monster]
		bank.seen = move_toward(bank.seen, 1.0 if bank.at.is_finite() else 0.0, sim_delta * SHOAL_FADE)
		bank.view.visible = bank.seen > 0.0 and not out
		if not bank.view.visible:
			continue
		if bank.at.is_finite():
			# Segue i suoi nemici senza scatti; se è lontano è un altro banco.
			var now: Vector2 = Vector2(bank.view.position.x, bank.view.position.z)
			_place(bank, bank.at if now.distance_to(bank.at) > bank.radius * 2.0 else now.lerp(bank.at, 1.0 - exp(-8.0 * sim_delta)))
		bank.view.scale = Vector3(bank.radius * 2.1, 1.0, bank.radius * 2.1)
		var paint: ShaderMaterial = bank.view.material_override
		paint.set_shader_parameter(&"center", Vector2(bank.view.position.x, bank.view.position.z))
		paint.set_shader_parameter(&"size", bank.radius)
		paint.set_shader_parameter(&"waves", clampf(bank.count / WAVE_EACH, 1.0, WAVES_MOST))
		paint.set_shader_parameter(&"clock", _time)
		paint.set_shader_parameter(&"seen", bank.seen)


func _put(facing: Basis, at: Vector2, up: float, size: float, roll: float, kind: int, color: Color = Color.WHITE) -> void:
	if _count >= MOST or size <= 0.01:
		return
	var place: Vector3 = TerrainData.ground(terrain, at, up) + facing.z * 0.12
	multimesh.set_instance_transform(_count, Transform3D(facing * Basis(Vector3.BACK, roll) * Basis.from_scale(Vector3(size, size, size)), place))
	multimesh.set_instance_color(_count, color)
	multimesh.set_instance_custom_data(_count, Color(kind, 0.0, 0.0, 0.0))
	_count += 1
