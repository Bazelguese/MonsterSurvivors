class_name LakeStage
extends TextureRect
## Il lago delle domande dell'inizio (progetto "La regia delle domande: il lago"): una luna enorme, monti
## lontani, foschia, un albero morto da cui pendono le sciarpe, e il domatore in piedi sull'acqua che lo
## rispecchia. Un mondo 3D suo, che disegna solo da aperto, a tempo reale. Non sa niente delle domande:
## QuestionsView gli dice che inquadratura fare, quali sciarpe appendere, quale guardare e quale mandargli.
## Il riflesso è una seconda camera capovolta sotto il pelo dell'acqua. Numeri: LakeConfig.

const FRAME: Vector2 = Vector2(1920.0, 1080.0)
const FILTER: PackedScene = preload("res://scenes/hd2d_filter.tscn")
const SKY: Shader = preload("res://shaders/lake_sky.gdshader")
const WATER: Shader = preload("res://shaders/lake_water.gdshader")
const SHAPE: Shader = preload("res://shaders/lake_shape.gdshader")
const FOG: Shader = preload("res://shaders/lake_fog.gdshader")
## Il gesto con cui si mette la sciarpa.
const WRAP: StringName = &"scarf"
## Cosa vede ogni camera: tutto il resto sta nel primo strato, l'acqua no nel riflesso.
const ALL: int = 1
const LAKE: int = 2
const FAR: float = 600.0
## Le file di monti: quanto lontane, alte, frastagliate, e i colori in basso e in alto.
const RIDGES: Array[Array] = [
	[190.0, 13.0, 3.0, Color(0.16, 0.205, 0.245), Color(0.115, 0.155, 0.20)],
	[130.0, 7.5, 7.0, Color(0.16, 0.205, 0.245), Color(0.062, 0.09, 0.125)],
	[88.0, 3.6, 12.0, Color(0.045, 0.063, 0.085), Color(0.024, 0.037, 0.056)]]
const RIDGE_CUTS: int = 360
## Sotto la luna i monti si abbassano, così lei tocca l'acqua.
const PASS: Vector2 = Vector2(0.72, 0.30)
## I banchi di foschia: quanto lontani e densi.
const BANKS: Array[Vector2] = [Vector2(84.0, 0.62), Vector2(60.0, 0.5), Vector2(42.0, 0.45), Vector2(28.0, 0.36), Vector2(18.0, 0.3), Vector2(11.0, 0.22), Vector2(7.0, 0.16)]
const BARK: Color = Color(0.011, 0.016, 0.024)
const BARK_RIM: Color = Color(0.215, 0.247, 0.273)

@export var config: LakeConfig

var _world: SubViewport
var _mirror: SubViewport
var _camera: Camera3D
var _under: Camera3D
var _tamer: TamerModel
var _water: ShaderMaterial
# Chi si muove da solo e chi si spegne con la luna.
var _living: Array[ShaderMaterial] = []
var _lit: Array[ShaderMaterial] = []
var _strips: Array[LakeScarf] = []
var _colors: Array[ScarfColorData] = []
var _flight: ScarfFlight
var _sheets: Dictionary[Texture2D, Texture2D] = {}
var _hooks: PackedVector3Array = PackedVector3Array()
var _shot: LakeShot
var _shot_time: float = 0.0
# Da dove arriva la camera quando non stacca ma ci va: occhio, dove guarda, angolo; e in quanti secondi.
var _left: Array = []
var _glide: float = 0.0
var _clock: float = 0.0
var _hang_time: float = 0.0
var _hang_wait: Vector3 = Vector3.ZERO
var _looked: int = -1
var _sent: int = -1
var _sent_time: float = 0.0
var _lights: PackedFloat32Array = PackedFloat32Array()
var _wind: float = 1.0
var _wind_goal: float = 1.0
var _light: float = 1.0
var _light_goal: float = 1.0
var _is_alone: bool = false
var _running: bool = false


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	expand_mode = EXPAND_IGNORE_SIZE
	_world = _board(Viewport.MSAA_4X)
	_world.own_world_3d = true
	add_child(_world)
	_camera = _eye(ALL | LAKE)
	_world.add_child(_camera)
	_mirror = _board(Viewport.MSAA_2X)
	_world.add_child(_mirror)
	_mirror.world_3d = _world.find_world_3d()
	_under = _eye(ALL)
	_mirror.add_child(_under)
	_build_sky()
	_build_water()
	_build_ridges()
	_build_fog()
	_build_tree()
	_build_tamer()
	var filter: Hd2dFilter = FILTER.instantiate() as Hd2dFilter
	filter.config = config.filter
	_world.add_child(filter)
	texture = _world.get_texture()
	cut_to(config.love_shot)
	advance(0.0)
	_set_running(false)
	# Un fotogramma subito, a schermata coperta: gli shader si preparano lì, quello delle sciarpe compreso.
	var sample: LakeScarf = LakeScarf.new()
	sample.hook = Vector3(0.0, 2.5, 0.0)
	sample.roll = 1.0
	sample.dye(PackedColorArray([Color.BLACK, Color.BLACK, Color.BLACK, Color.BLACK]))
	_world.add_child(sample)
	sample.hang(0.0)
	_strips.append(sample)
	_world.render_target_update_mode = SubViewport.UPDATE_ONCE
	_mirror.render_target_update_mode = SubViewport.UPDATE_ONCE


# --- Quello che gli si chiede ----------------------------------------------------------------

## Si apre, da capo: nessuna sciarpa, vento leggero, luna piena.
func start() -> void:
	_world.size = _sharp_size()
	_mirror.size = Vector2i(Vector2(_world.size) * config.mirror_share)
	_take_down()
	_is_alone = false
	_wind = config.breeze
	_wind_goal = config.breeze
	_light = 1.0
	_light_goal = 1.0
	wear(null)
	_set_running(true)


## Da chiamare a schermata sparita: da qui non disegna più.
func stop() -> void:
	_set_running(false)
	_take_down()


func is_running() -> bool:
	return _running


## Un'altra inquadratura, di colpo.
func cut_to(shot: LakeShot) -> void:
	_shot = shot
	_shot_time = 0.0
	_glide = 0.0


## Ci arriva da dov'è, senza stacco.
func glide_to(shot: LakeShot, seconds: float) -> void:
	_left = _view()
	cut_to(shot)
	_glide = seconds


## Appende queste sciarpe; si srotolano una dopo l'altra. Una sola = quella di chi non ama nessuno.
func hang(scarves: Array[ScarfColorData]) -> void:
	_take_down()
	_colors = scarves.duplicate()
	var is_single: bool = scarves.size() == 1
	_hang_time = 0.0
	_hang_wait = Vector3(config.alone_unroll_after, 0.0, config.alone_unroll_seconds) if is_single else Vector3(config.unroll_after, config.unroll_gap, config.unroll_seconds)
	_wind_goal = _wind_goal if is_single else config.gust
	for k: int in scarves.size():
		# Il suo foglio si cuce adesso, a schermo buio: alla scelta il gioco non deve esitare.
		_sheet_of(scarves[k].cloth)
		var x: float = config.alone_hook if is_single else lerpf(config.hooks.x, config.hooks.y, k / (scarves.size() - 1.0))
		_hooks.append(config.tree_at + LakeTree.hook(x - config.tree_at.x) + Vector3(0.0, 0.02, 0.07))
		var strip: LakeScarf = LakeScarf.new()
		strip.number = k
		strip.dye(scarves[k].shades)
		strip.hook = _hooks[k]
		strip.width = config.scarf_width
		strip.length = config.scarf_length
		strip.fold = 0.35 if is_single else 0.75
		strip.paint(&"moon_direction", config.moon + Vector3.UP * 0.3)
		strip.paint(&"rim_strength", config.alone_scarf_rim if is_single else config.scarf_rim)
		strip.visible = false
		_world.add_child(strip)
		_strips.append(strip)
		_lights.append(0.0)


## Quale si guarda (-1 = nessuna).
func look(which: int) -> void:
	_looked = which


## Quella scelta si stacca e va da lui, che se la stringe al collo; le altre si ritirano. Dura
## config.sealed_seconds, qualunque inquadratura si faccia intanto.
func send(which: int) -> void:
	_sent = which
	_sent_time = 0.0
	_tamer.dye(_sheet_of(_colors[which].cloth))
	_tamer.perform(WRAP, config.move_blend)
	_flight = ScarfFlight.new()
	_flight.setup(config, _strips[which], _tamer.skeleton())
	glide_to(config.flight_shot if _strips.size() > 1 else config.alone_flight_shot, config.flight_seconds * 1.25)


## Se la stava ancora mettendo, ce l'ha già.
func settle() -> void:
	if _sent >= 0:
		_tamer.paint(&"bare", 0.0)
	_take_down()
	_wind_goal = 0.0 if _is_alone else config.breeze


## Senza sciarpa (null) o con questa addosso, da subito.
func wear(scarf: Texture2D) -> void:
	_take_down()
	_tamer.dye(_sheet_of(scarf if scarf != null else config.other_scarf))
	_tamer.paint(&"bare", 1.0 if scarf == null else 0.0)
	_tamer.stand()


## Il vento cade, l'acqua si ferma e la luna si spegne a metà: ha risposto che non ama nessuno.
func be_alone() -> void:
	_is_alone = true
	_wind_goal = 0.0
	_light_goal = config.alone_light


## Quanta luce c'è, da qui in poi.
func shine(share: float) -> void:
	_light_goal = share


## Dove si vede la sciarpa k, in pixel dello schermo: una colonna, dal ramo alla punta.
func scarf_spot(k: int) -> Rect2:
	var top: Vector2 = on_screen(_hooks[k])
	var tip: Vector2 = scarf_tip(k)
	var middle: float = (top.x + tip.x) * 0.5
	var half: float = 70.0
	for other: int in _hooks.size():
		if other != k:
			half = minf(half, absf((on_screen(_hooks[other]).x - top.x)) * 0.5)
	return Rect2(middle - half, top.y - 20.0, half * 2.0, tip.y - top.y + 50.0)


## La punta della sciarpa k quando pende tutta, senza il dondolio.
func scarf_tip(k: int) -> Vector2:
	var angle: float = _hanging(k, false)
	return on_screen(_hooks[k] + Vector3(sin(angle), -cos(angle), 0.0) * config.scarf_length)


func on_screen(point: Vector3) -> Vector2:
	return _camera.unproject_position(point) * FRAME / Vector2(_world.size)


## La sciarpa in volo (null = nessuna), per le prove.
func flying() -> LakeScarf:
	return _strips[_sent] if _sent >= 0 else null


func strips() -> Array[LakeScarf]:
	return _strips


func tamer() -> TamerModel:
	return _tamer


# --- Il tempo che passa ----------------------------------------------------------------------

func advance(delta: float) -> void:
	_clock += delta
	_shot_time += delta
	_wind = lerpf(_wind, _wind_goal, 1.0 - exp(-delta / config.wind_seconds))
	_light = lerpf(_light, _light_goal, 1.0 - exp(-delta / config.light_seconds))
	_aim()
	for one: ShaderMaterial in _living:
		one.set_shader_parameter(&"clock", _clock)
	for one: ShaderMaterial in _lit:
		one.set_shader_parameter(&"dim", _light)
	_tamer.paint(&"dim", lerpf(1.0, _light, 0.6))
	_water.set_shader_parameter(&"rough", minf(_wind, 1.2))
	var rings: Array[Vector4] = []
	for k: int in 3:
		var age: float = fmod(_clock + k * config.ring_every / 3.0, config.ring_every)
		rings.append(Vector4(0.05 * k, 0.0, age, 0.7 * minf(_wind, 1.0)))
	_water.set_shader_parameter(&"rings", rings)
	_swing(delta)


# La camera va piano verso dove deve arrivare e non si ferma mai del tutto.
func _view() -> Array:
	var share: float = 1.0 - exp(-_shot_time / _shot.seconds)
	var view: Array = [_shot.eye_from.lerp(_shot.eye_to, share), _shot.look_from.lerp(_shot.look_to, share), lerpf(_shot.fov_from, _shot.fov_to, share)]
	if _shot_time < _glide:
		var near: float = smoothstep(0.0, 1.0, _shot_time / _glide)
		for k: int in 3:
			view[k] = lerp(_left[k], view[k], near)
	return view


func _aim() -> void:
	var view: Array = _view()
	var eye: Vector3 = view[0] + Vector3(sin(_clock * 0.5), sin(_clock * 0.37) * 0.8, 0.0) * config.sway
	_camera.fov = view[2]
	_camera.look_at_from_position(eye, view[1])
	# La stessa camera vista allo specchio; l'immagine esce capovolta e la rigira l'acqua.
	var own: Transform3D = _camera.transform
	var flip: Vector3 = Vector3(1.0, -1.0, 1.0)
	_under.fov = _camera.fov
	_under.transform = Transform3D(Basis(own.basis.x * flip, -(own.basis.y * flip), own.basis.z * flip), own.origin * flip)


func _swing(delta: float) -> void:
	if _strips.is_empty():
		return
	_hang_time += delta
	_sent_time += delta
	var is_single: bool = _strips.size() == 1
	for k: int in _strips.size():
		var strip: LakeScarf = _strips[k]
		var light: float = config.scarf_light.x
		if is_single:
			light = config.alone_scarf_light
		elif _looked >= 0:
			light = config.scarf_light.z if k == _looked else config.scarf_light.y
		_lights[k] = lerpf(_lights[k], light, 1.0 - exp(-7.0 * delta))
		strip.lit = _lights[k]
		if _sent == k:
			_flight.place(strip, _sent_time)
			strip.paint(&"worn", smoothstep(config.flight_seconds * 0.5, config.flight_seconds, _sent_time))
			strip.paint(&"dim", lerpf(1.0, _light, 0.6))
			strip.paint(&"gone", smoothstep(config.seal_seconds, config.sealed_seconds, _sent_time) * 1.01)
			continue
		strip.roll = smoothstep(0.0, _hang_wait.z, _hang_time - _hang_wait.x - k * _hang_wait.y)
		if _sent >= 0:
			strip.roll *= 1.0 - smoothstep(0.0, 0.9, _sent_time - absi(k - _sent) * 0.07)
		strip.angle = _hanging(k, true)
		strip.hang(_clock * (0.4 + _wind))
	if _sent >= 0 and _sent_time >= config.seal_seconds:
		_tamer.paint(&"bare", 0.0)
		if _sent_time >= config.sealed_seconds:
			settle()


# Come pende la sciarpa k: il vento la porta verso la luna.
func _hanging(k: int, swings: bool) -> float:
	var swing: float = 0.16 * sin(_clock * 0.9 + k * 0.5) if swings else 0.0
	return -(0.14 * _wind if swings else 0.14 * _wind_goal) - swing * _wind * 0.5


# --- Quello che c'è --------------------------------------------------------------------------

func _build_sky() -> void:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 400.0
	ball.height = 800.0
	var skin: ShaderMaterial = _skin(SKY, true, true)
	skin.set_shader_parameter(&"moon", config.moon)
	skin.set_shader_parameter(&"moon_size", config.moon_size)
	_put(ball, skin, Vector3.ZERO)


func _build_water() -> void:
	var sheet: PlaneMesh = PlaneMesh.new()
	sheet.size = Vector2.ONE * 700.0
	_water = _skin(WATER, true, false)
	_water.set_shader_parameter(&"mirror", _mirror.get_texture())
	_put(sheet, _water, Vector3.ZERO).layers = LAKE


func _build_ridges() -> void:
	for ridge: Array in RIDGES:
		var noise: FastNoiseLite = FastNoiseLite.new()
		noise.seed = int(ridge[2])
		noise.frequency = 0.9
		var tool: SurfaceTool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var before: Vector3 = Vector3.ZERO
		for k: int in RIDGE_CUTS + 1:
			var angle: float = TAU * k / RIDGE_CUTS
			var way: Vector2 = Vector2.from_angle(angle)
			var under_moon: float = wrapf(angle - atan2(config.moon.z, config.moon.x), -PI, PI) / PASS.y
			var tall: float = ridge[1] * (0.35 + 1.17 * absf(noise.get_noise_2d(way.x * ridge[2], way.y * ridge[2])))
			# I più vicini hanno le punte degli alberi.
			tall += absf(sin(k * 2.7)) * 1.3 if ridge[0] < 100.0 else 0.0
			var top: Vector3 = Vector3(way.x * ridge[0], tall * (1.0 - PASS.x * exp(-under_moon * under_moon)), way.y * ridge[0])
			if k > 0:
				for corner: Vector3 in [before, top, Vector3(before.x, -1.0, before.z), top, Vector3(top.x, -1.0, top.z), Vector3(before.x, -1.0, before.z)]:
					tool.set_normal(Vector3.UP)
					tool.add_vertex(corner)
			before = top
		var skin: ShaderMaterial = _skin(SHAPE, false, true)
		_tone(skin, ridge[3], ridge[4], ridge[1] * 0.7)
		_put(tool.commit(), skin, Vector3.ZERO)


func _build_fog() -> void:
	for k: int in BANKS.size():
		var sheet: QuadMesh = QuadMesh.new()
		sheet.size = Vector2(BANKS[k].x * 3.4, BANKS[k].x * 0.10 + 1.0)
		var skin: ShaderMaterial = _skin(FOG, true, true)
		skin.set_shader_parameter(&"seed", k * 1.37)
		skin.set_shader_parameter(&"thick", BANKS[k].y)
		_put(sheet, skin, Vector3(0.0, sheet.size.y * 0.5 - 0.02, -BANKS[k].x))


func _build_tree() -> void:
	var skin: ShaderMaterial = _skin(SHAPE, false, true)
	_tone(skin, BARK, BARK, 6.0)
	skin.set_shader_parameter(&"rim", Vector3(BARK_RIM.r, BARK_RIM.g, BARK_RIM.b))
	skin.set_shader_parameter(&"moon", config.moon + Vector3.UP * 0.25)
	_put(LakeTree.new().grow(config.tree_seed), skin, config.tree_at)


func _build_tamer() -> void:
	_tamer = config.tamer_scene.instantiate() as TamerModel
	_tamer.config = config.tamer_model
	_world.add_child(_tamer)
	_dress()


# Gli abiti della prima classe del guardaroba; la sciarpa si cambia col foglio.
func _dress() -> void:
	var look: TamerLook = TamerLook.new()
	look.own_scarf = config.other_scarf
	_tamer.wear_look(look, null)
	var lesson: Node = config.moves.instantiate()
	var teacher: AnimationPlayer = lesson.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	_tamer.learn(WRAP, teacher.get_animation(WRAP))
	lesson.free()
	_tamer.paint(&"other_cloth", _sheet_of(_tamer.wardrobe.scarves[0]))
	_tamer.paint(&"moon_direction", config.moon + Vector3.UP * 0.3)
	_tamer.paint(&"rim_strength", config.rim_strength)
	_tamer.shade(&"shadow_color", Color.TRANSPARENT)
	_tamer.set_feet_light(Color.TRANSPARENT, 0.0, 0.0)
	# Guarda la luna.
	_tamer.face_now(Vector2(config.moon.x, config.moon.z))
	_tamer.stand()


# Il foglio intero con questa sciarpa: cucirlo costa, quindi si tiene.
func _sheet_of(scarf: Texture2D) -> Texture2D:
	if not _sheets.has(scarf):
		var look: TamerLook = TamerLook.new()
		var cloths: Array[Texture2D] = [scarf]
		for piece: TamerPieceData in look.pieces(null, _tamer.wardrobe):
			cloths.append(piece.cloth)
		_sheets[scarf] = TamerOutfit.sew(cloths)
	return _sheets[scarf]


func _take_down() -> void:
	for strip: LakeScarf in _strips:
		strip.queue_free()
	_strips.clear()
	_hooks.clear()
	_lights.clear()
	_looked = -1
	_sent = -1
	_flight = null


func _skin(shader: Shader, moves: bool, dims: bool) -> ShaderMaterial:
	var skin: ShaderMaterial = ShaderMaterial.new()
	skin.shader = shader
	if moves:
		_living.append(skin)
	if dims:
		_lit.append(skin)
	return skin


static func _tone(skin: ShaderMaterial, low: Color, top: Color, tall: float) -> void:
	skin.set_shader_parameter(&"low", Vector3(low.r, low.g, low.b))
	skin.set_shader_parameter(&"top", Vector3(top.r, top.g, top.b))
	skin.set_shader_parameter(&"tall", tall)


func _put(shape: Mesh, skin: ShaderMaterial, at: Vector3) -> MeshInstance3D:
	var body: MeshInstance3D = MeshInstance3D.new()
	body.mesh = shape
	body.material_override = skin
	body.position = at
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(body)
	return body


static func _board(smooth: Viewport.MSAA) -> SubViewport:
	var board: SubViewport = SubViewport.new()
	board.size = Vector2i(FRAME)
	board.msaa_3d = smooth
	return board


static func _eye(sees: int) -> Camera3D:
	var camera: Camera3D = Camera3D.new()
	camera.far = FAR
	camera.cull_mask = sees
	camera.current = true
	return camera


# Un pixel del foglio per pixel dello schermo vero, senza passare la misura piena.
func _sharp_size() -> Vector2i:
	var window: Vector2 = Vector2(get_window().size)
	return Vector2i(FRAME * clampf(minf(window.x / FRAME.x, window.y / FRAME.y), 0.5, 1.0))


func _set_running(on: bool) -> void:
	_running = on
	for board: SubViewport in [_world, _mirror]:
		board.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	_tamer.process_mode = PROCESS_MODE_INHERIT if on else PROCESS_MODE_DISABLED
