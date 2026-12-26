class_name ZonesGiantView
extends Node3D
## Il gigante, da vedere (docs/PIANO_TANA.md): il boss del duello alto nove unità, con lo
## stesso shader (corrotto, occhi sempre rossi), e una zampa a parte che arriva fin dove
## colpisce, legata alla spalla da un braccio. Un boss coi suoi BossLairData va invece lui
## sul bersaglio (ZonesGiantMoves), senza zampa. Solo disegno: cosa fa lo dice ZonesGiant.

@export var config: ZonesConfig
@export var terrain: TerrainData
@export var corruption: CorruptionConfig
@export var boss_shader: Shader
@export var paw_texture: Texture2D
@export var arm_texture: Texture2D

## Quanto è grande la zampa, dove finisce il polso nel disegno, quanto è largo il braccio.
const PAW_SIZE: float = 5.4
const WRIST: float = 4.6
const ARM_WIDE: float = 5.0
## Dove stanno spalla e polso nel disegno del braccio, in parti: da sinistra, e da sotto.
const ARM_ENDS: Vector3 = Vector3(0.11, 0.9, 0.3)
## La spalla, in parti della sua altezza: di lato e in alto. E dove tiene la zampa alzata.
const SHOULDER: Vector2 = Vector2(0.12, 0.56)
const RAISED: Vector2 = Vector2(0.52, 0.42)
## L'ultima parte dell'avviso, in cui la zampa cala.
const DROP_FROM: float = 0.86
## Dei colpi che passano, quanta di quell'ultima parte serve per toccare terra.
const TOUCH: float = 0.35
const ASLEEP_SHAPE: Vector2 = Vector2(1.12, 0.55)
const FALLEN_SHAPE: Vector2 = Vector2(1.18, 0.42)
const FLASH_SECONDS: float = 0.22
const SHADOW_COLOR: Color = Color(0.0, 0.0, 0.03, 0.5)

var _body: MeshInstance3D
var _paw: MeshInstance3D
var _arm: MeshInstance3D
var _shadows: Array[MeshInstance3D] = []
var _paints: Array[ShaderMaterial] = []
var _tilt: float = 45.0
var _turn: float = 0.0
var _sim_speed: float = 1.0
var _clock: float = 0.0
var _flash: float = 0.0
# Da che parte guarda adesso (-1 = a sinistra dello schermo), con dolcezza.
var _side: float = -1.0
var _faces_right: bool = false
# Il colpo di adesso: da dove parte e dove finisce la zampa; se è già arrabbiato; se sta
# uscendo dalla terra invece di svegliarsi.
var _blow: ZonesGiant.Blow = ZonesGiant.Blow.STOMP
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _again: bool = false
var _anger: float = 0.0
var _angry: bool = false
var _surfaced: bool = false
var _was_right: bool = false
# Chi va lui sul bersaglio (null = resta dov'è e usa la zampa).
var _moves: ZonesGiantMoves
# Il suo corpo in 3D (null = lo sprite): allora fa tutto lui.
var _giant_body: ZonesGiantBody


func _ready() -> void:
	visible = false


# Il corpo di chi è uscito in questa partita.
func _dress() -> void:
	if config.boss.shown_body() != null:
		_giant_body = ZonesGiantBody.new()
		add_child(_giant_body)
		_giant_body.dress(config.boss.shown_body(), config, terrain)
		return
	var stage: int = config.boss.stage - 1
	var sprite: Texture2D = config.boss.monster.sprite_at(stage)
	_faces_right = config.boss.monster.stages[stage].sprite_faces_right if not config.boss.monster.stages.is_empty() else false
	var blank: Image = Image.create_empty(8, 8, true, Image.FORMAT_L8)
	_arm = _part(Vector2.ONE, Vector3.ZERO, _paint(arm_texture, blank))
	_body = _part(Vector2.ONE * config.giant_size, Vector3(0.0, config.giant_size * 0.5, 0.0), _paint(sprite, corruption.eye_mask(sprite)))
	if config.boss.front_shape != null:
		_paints[1].set_shader_parameter(&"front_shape", config.boss.front_shape)
	if config.boss.lair != null:
		_moves = ZonesGiantMoves.new(config.boss.lair, config.giant_size)
	_paw = _part(Vector2.ONE * PAW_SIZE, Vector3(0.0, PAW_SIZE * 0.5, 0.0), _paint(paw_texture, blank))
	for wide: float in [config.giant_size * 0.72, PAW_SIZE]:
		_shadows.append(_shadow(wide))


func _process(delta: float) -> void:
	_clock += delta * _sim_speed
	_flash = maxf(_flash - delta / FLASH_SECONDS, 0.0)
	if not visible or _giant_body != null:
		return
	_anger = move_toward(_anger, 1.0 if _angry else 0.0, delta * _sim_speed)
	for paint: ShaderMaterial in _paints:
		paint.set_shader_parameter(&"anim_time", _clock)
		paint.set_shader_parameter(&"flash", _flash * 0.8)
		paint.set_shader_parameter(&"anger", _anger * (0.8 + 0.2 * sin(_clock * 5.0)))


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_dress()


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed
	if _giant_body != null:
		_giant_body.on_sim_speed_changed(sim_speed)


func on_tamer_position_changed(at: Vector3) -> void:
	if _giant_body != null:
		_giant_body.on_tamer_position_changed(at)


## Da ZonesGiant, subito prima di on_phase_changed.
func on_phase_timed(phase: ZonesGiant.Phase, seconds: float) -> void:
	if _giant_body != null:
		_giant_body.on_phase_timed(phase, seconds)


func on_tilt_changed(tilt: float) -> void:
	_tilt = tilt


func on_turn_changed(turn: float) -> void:
	_turn = turn


func on_phase_changed(phase: ZonesGiant.Phase) -> void:
	if _moves != null:
		_moves.begin()
	visible = not phase in [ZonesGiant.Phase.HIDDEN, ZonesGiant.Phase.RISING]


func on_blow_chosen(blow: ZonesGiant.Blow, from: Vector2, to: Vector2, again: bool) -> void:
	_blow = blow
	_from = from
	_to = to
	_again = again
	if _giant_body != null:
		_giant_body.on_blow_chosen(blow, from, to)


func on_enraged() -> void:
	_angry = true
	if _giant_body != null:
		_giant_body.on_enraged()


func on_surfaced(_center: Vector2) -> void:
	_surfaced = true
	if _giant_body != null:
		_giant_body.on_surfaced()


func on_paw_struck(_at: Vector2, _notches: int, _weak: bool) -> void:
	_flash = 1.0
	if _giant_body != null:
		_giant_body.on_paw_struck()


## Da ZonesGiant: la posa di questo momento.
func on_posed(phase: ZonesGiant.Phase, share: float, at: Vector2, paw: Vector2) -> void:
	if _giant_body != null:
		_giant_body.on_posed(at)
		return
	var upright: Basis = CameraConfig.sprite_basis(_tilt, _turn)
	var feet: Vector3 = TerrainData.ground(terrain, at)
	var target: Vector3 = TerrainData.ground(terrain, paw)
	if phase == ZonesGiant.Phase.WARNING:
		target = TerrainData.ground(terrain, _from)
		_side = 1.0 if (target - feet).dot(upright.x) > 0.0 else -1.0
	if _moves != null and phase == ZonesGiant.Phase.WARNING:
		_face(at, upright)
	var shape: Vector2 = Vector2.ONE
	var lean: float = 0.0
	# Dove sta la zampa: a terra sul bersaglio, o alzata accanto alla spalla.
	var raised: Vector3 = feet + upright * Vector3(_side * RAISED.x, RAISED.y, 0.02) * config.giant_size
	var paw_at: Vector3 = target
	var shows_paw: bool = true
	var breath: float = sin(_clock * 1.6)
	match phase:
		ZonesGiant.Phase.ASLEEP, ZonesGiant.Phase.CALLED, ZonesGiant.Phase.DOZING:
			shape = ASLEEP_SHAPE + Vector2(-0.015, 0.035) * breath
			shows_paw = false
		ZonesGiant.Phase.WAKING:
			# Si alza di scatto, un po' più alto del dovuto, e trema mentre ruggisce.
			var up: float = clampf(share * 2.4, 0.0, 1.0)
			shape = ASLEEP_SHAPE.lerp(Vector2.ONE, ease(up, 0.3)) + Vector2(-0.05, 0.12) * sin(PI * clampf(share * 1.1, 0.0, 1.0))
			if _surfaced:
				# Esce dalla terra di scatto, per intero.
				shape = Vector2.ONE + Vector2(-0.06, 0.12) * sin(PI * clampf(share * 1.6, 0.0, 1.0))
				feet += Vector3.DOWN * config.giant_size * 0.95 * (1.0 - ease(up, 0.3))
			feet += upright.x * sin(_clock * 55.0) * 0.1 * (1.0 - share)
			shows_paw = false
		ZonesGiant.Phase.RAGING:
			# Si impenna e trema tutto.
			var rears: float = sin(PI * clampf(share, 0.0, 1.0))
			shape = Vector2(1.0 - 0.05 * rears, 1.0 + 0.16 * rears)
			feet += upright.x * sin(_clock * 60.0) * 0.16 * rears
			shows_paw = false
		ZonesGiant.Phase.CALM:
			shape += Vector2(-0.008, 0.018) * breath
			shows_paw = false
		ZonesGiant.Phase.WARNING:
			if share < DROP_FROM:
				var lifted: float = ease(share / DROP_FROM, 0.35)
				paw_at = feet.lerp(raised, lifted)
				lean = -_side * 5.0 * lifted
				shape = Vector2(1.0 - 0.04 * lifted, 1.0 + 0.07 * lifted)
			elif _blow != ZonesGiant.Blow.STOMP:
				# Prima tocca terra dove comincia il colpo, poi ci passa sopra fino in fondo.
				var run: float = (share - DROP_FROM) / (1.0 - DROP_FROM)
				var swung: float = clampf((run - TOUCH) / (1.0 - TOUCH), 0.0, 1.0)
				paw_at = raised.lerp(target, run / TOUCH) if run < TOUCH else TerrainData.ground(terrain, _swing(at, swung), 0.4 * sin(PI * swung))
				if _moves == null:
					_side = clampf((paw_at - feet).dot(upright.x) / 3.0, -1.0, 1.0)
				lean = _side * 8.0
				shape = Vector2(1.02, lerpf(1.05, 0.92, run))
			else:
				var down: float = pow((share - DROP_FROM) / (1.0 - DROP_FROM), 2.0)
				paw_at = raised.lerp(target, down)
				lean = _side * lerpf(-5.0, 9.0, down)
				shape = Vector2(1.0, lerpf(1.07, 0.93, down))
		ZonesGiant.Phase.STUCK:
			# Tira per liberarsi, sempre più forte.
			var pulls: float = sin(_clock * 9.0) * share
			lean = _side * (9.0 + 2.0 * pulls)
			shape = Vector2(1.03, 0.92 + 0.02 * pulls)
			paw_at += upright.x * pulls * 0.12
		ZonesGiant.Phase.LIFTING:
			var back: float = smoothstep(0.0, 1.0, share)
			paw_at = target.lerp(feet + upright * Vector3(_side * SHOULDER.x, SHOULDER.y * 0.4, 0.0) * config.giant_size, back) + Vector3.UP * sin(PI * share) * 2.0
			lean = _side * 9.0 * (1.0 - back)
		ZonesGiant.Phase.FALLING, ZonesGiant.Phase.DONE:
			var fallen: float = clampf(share * 4.0, 0.0, 1.0) if phase == ZonesGiant.Phase.FALLING else 1.0
			shape = Vector2.ONE.lerp(FALLEN_SHAPE, fallen * fallen)
			lean = _side * 14.0 * sin(PI * fallen)
			shows_paw = false
	if _moves != null:
		shows_paw = false
		_move_body(phase, share, at, paw, feet, shape, lean, upright)
		feet = _moves.feet
		shape = _moves.shape
		lean = _moves.lean
	var tipped: Basis = upright * Basis(Vector3.BACK, -deg_to_rad(lean))
	_body.transform = Transform3D(tipped.scaled_local(Vector3(shape.x, shape.y, 1.0)), feet)
	var right: bool = _side > 0.0
	_paints[1].set_shader_parameter(&"mirrored", 1.0 if right == _faces_right else -1.0)
	_shadows[0].position = TerrainData.ground(terrain, at if _moves == null else Vector2(feet.x, feet.z), 0.07)
	_paw.visible = shows_paw
	_arm.visible = shows_paw
	_shadows[1].visible = shows_paw
	if not shows_paw:
		return
	# Appena davanti al corpo, così non ci finisce dentro.
	_paw.transform = Transform3D(upright, paw_at + upright.z * 0.35)
	_shadows[1].position = TerrainData.ground(terrain, Vector2(paw_at.x, paw_at.z), 0.08)
	var shoulder: Vector3 = feet + tipped * Vector3(_side * SHOULDER.x, SHOULDER.y * shape.y, 0.0) * config.giant_size + upright.z * 0.2
	_stretch(shoulder, paw_at + upright * Vector3(0.0, WRIST, 0.25), upright)


## Il suo corpo in 3D (per le prove).
func body() -> ZonesGiantBody:
	return _giant_body


## Dov'è il petto del gigante nel mondo, e se la zampa si vede (per le prove).
func middle() -> Vector3:
	return _body.position + _body.basis.y * config.giant_size * 0.5


## Dov'è adesso, nel mondo, la parte che colpisce (per le prove).
func strikes_at() -> Vector3:
	if _giant_body != null:
		return _giant_body.strikes_at()
	if _moves == null:
		return _paw.position
	var touch: Vector2 = config.boss.lair.touch
	return _body.transform * Vector3((1.0 if _side > 0.0 else -1.0) * touch.x * config.giant_size, touch.y * config.giant_size, 0.0)


func shows_paw() -> bool:
	return visible and _paw != null and _paw.visible


# --- Disegno ----------------------------------------------------------------------------

# Chi va lui sul bersaglio guarda dove va: verso il punto, o lungo la strada del colpo. Se va
# quasi dritto verso la camera (o via), resta girato com'era.
func _face(at: Vector2, upright: Basis) -> void:
	var way: Vector2 = _from - at if _blow == ZonesGiant.Blow.STOMP or _from.is_equal_approx(_to) else _to - _from
	var across: float = Vector3(way.x, 0.0, way.y).dot(upright.x)
	_side = signf(across) if absf(across) > 0.5 else (1.0 if _was_right else -1.0)
	_was_right = _side > 0.0


# Chi va lui sul bersaglio: le pose da fermo sono le stesse, il resto lo dice ZonesGiantMoves.
func _move_body(phase: ZonesGiant.Phase, share: float, at: Vector2, paw: Vector2, feet: Vector3, shape: Vector2, lean: float, upright: Basis) -> void:
	match phase:
		ZonesGiant.Phase.WARNING:
			var swung: float = clampf(((share - DROP_FROM) / (1.0 - DROP_FROM) - TOUCH) / (1.0 - TOUCH), 0.0, 1.0)
			var stomps: bool = _blow == ZonesGiant.Blow.STOMP
			var start: Vector3 = TerrainData.ground(terrain, paw if stomps else _from)
			_moves.warn(share, DROP_FROM, start, start if stomps else TerrainData.ground(terrain, _swing(at, swung)), _side, upright)
		ZonesGiant.Phase.STUCK:
			_moves.stuck(TerrainData.ground(terrain, paw), sin(_clock * 9.0) * share, _side, upright)
		ZonesGiant.Phase.LIFTING:
			_moves.back_home(share, feet)
		ZonesGiant.Phase.FALLING, ZonesGiant.Phase.DONE:
			var fallen: float = clampf(share * 4.0, 0.0, 1.0) if phase == ZonesGiant.Phase.FALLING else 1.0
			_moves.fall(TerrainData.ground(terrain, Vector2(_moves.feet.x, _moves.feet.z)), fallen, shape, lean)
		_:
			var sleeps: bool = phase in [ZonesGiant.Phase.ASLEEP, ZonesGiant.Phase.CALLED, ZonesGiant.Phase.DOZING]
			_moves.rest(feet, shape, lean, 0.0 if sleeps else (share if phase == ZonesGiant.Phase.WAKING else 1.0))

# Dove passa la zampa: la spazzata gli gira attorno, la mossa della linea va dritta.
func _swing(at: Vector2, share: float) -> Vector2:
	if _blow != ZonesGiant.Blow.SWEEP:
		return _from.lerp(_to, share)
	var start: Vector2 = _from - at
	return at + start.rotated(start.angle_to(_to - at) * share)


# Il braccio: una striscia dalla spalla al polso, col lato largo verso la camera.
func _stretch(from: Vector3, to: Vector3, upright: Basis) -> void:
	var along: Vector3 = to - from
	if along.length() < 0.05:
		_arm.visible = false
		return
	var x: Vector3 = along.normalized()
	# Il pelo pende sempre in giù.
	var y: Vector3 = upright.z.cross(x).normalized()
	if y.dot(upright.y) < 0.0:
		y = -y
	# Il disegno è più lungo del tratto fra spalla e polso, e ad arco.
	var long: float = along.length() / (ARM_ENDS.y - ARM_ENDS.x)
	var wide: float = minf(ARM_WIDE, long * 0.6)
	var middle_at: Vector3 = from + x * long * (0.5 - ARM_ENDS.x) + y * wide * (0.5 - ARM_ENDS.z)
	_arm.transform = Transform3D(Basis(x * long, y * wide, x.cross(y)), middle_at)


func _part(size: Vector2, center: Vector3, paint: ShaderMaterial) -> MeshInstance3D:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = size
	quad.center_offset = center
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = quad
	view.material_override = paint
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.extra_cull_margin = 4.0
	add_child(view)
	return view


# Lo shader del boss vuole pile di sprite: qui ce n'è uno per pila.
func _paint(texture: Texture2D, eyes: Image) -> ShaderMaterial:
	var image: Image = texture.get_image()
	image.generate_mipmaps()
	var stack: Texture2DArray = Texture2DArray.new()
	stack.create_from_images([image])
	var masks: Texture2DArray = Texture2DArray.new()
	masks.create_from_images([eyes])
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = boss_shader
	paint.set_shader_parameter(&"sprites", stack)
	paint.set_shader_parameter(&"eye_masks", masks)
	paint.set_shader_parameter(&"mirrored", 1.0)
	corruption.apply(paint)
	_paints.append(paint)
	return paint


func _shadow(wide: float) -> MeshInstance3D:
	var fade: Gradient = Gradient.new()
	fade.set_color(0, SHADOW_COLOR)
	fade.set_color(1, Color(SHADOW_COLOR, 0.0))
	fade.set_offset(0, 0.55)
	var round_picture: GradientTexture2D = GradientTexture2D.new()
	round_picture.gradient = fade
	round_picture.fill = GradientTexture2D.FILL_RADIAL
	round_picture.fill_from = Vector2(0.5, 0.5)
	round_picture.fill_to = Vector2(1.0, 0.5)
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_texture = round_picture
	paint.render_priority = -1
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * wide
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = plane
	view.material_override = paint
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	return view
