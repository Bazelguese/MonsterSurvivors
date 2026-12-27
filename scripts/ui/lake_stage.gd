class_name LakeStage
extends TextureRect
## Il lago delle domande dell'inizio (progetto "La regia delle domande: il lago"): una luna enorme, monti
## lontani, foschia, un albero morto da cui pendono le sciarpe, e il domatore in piedi sull'acqua che lo
## rispecchia. Un mondo 3D suo, che disegna solo da aperto, a tempo reale. Non sa niente delle domande:
## QuestionsView gli dice che inquadratura fare, quali sciarpe appendere, quale guardare e quale mandargli.
## Il riflesso è una seconda camera capovolta sotto il pelo dell'acqua. La ripresa è una sola, senza stacchi:
## la fa LakeCamera; ogni inquadratura (LakeShot) porta anche il suo tempo sul lago. Numeri: LakeConfig.

## Un lampo, adesso (il tuono arriva dopo).
signal flashed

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
## Chi si vede solo nel riflesso.
const LOST: int = 4
const FAR: float = 600.0
const EYES: Shader = preload("res://shaders/lake_eyes.gdshader")
const LIGHTS: Shader = preload("res://shaders/lake_lights.gdshader")
## Gli occhi sull'altra riva: quante paia, quanto lontane, da che parte (attorno alla luna) e quanto grandi.
const EYE_COUNT: int = 46
const EYE_FAR: Vector2 = Vector2(68.0, 84.0)
const EYE_WIDE: float = 0.62
const EYE_SIZE: Vector2 = Vector2(0.75, 1.7)
## I cerchi sull'acqua: quattro sono di lui (tre mentre sta fermo e quello della risposta), gli altri dei mostri.
const RINGS: int = 12
const RING_LIVES: float = 5.0
const LIGHT_COUNT: int = 260
const LIGHT_REACH: Vector2 = Vector2(1.3, 15.0)
## Un lampo ogni tanti secondi, e quanto dura: mai due vicini.
const FLASH_EVERY: Vector2 = Vector2(2.4, 4.2)
const FLASH_SECONDS: float = 0.75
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
var _lost: TamerModel
var _monsters: LakeMonsters
# I cerchi dei mostri: x, z, quando sono nati, quanto sono forti.
var _drops: Array[Vector4] = []
var _water: ShaderMaterial
# Chi si muove da solo e chi si spegne con la luna.
var _living: Array[ShaderMaterial] = []
var _lit: Array[ShaderMaterial] = []
var _strips: Array[LakeScarf] = []
var _colors: Array[ScarfColorData] = []
var _flight: ScarfFlight
var _sheets: Dictionary[Texture2D, Texture2D] = {}
var _hooks: PackedVector3Array = PackedVector3Array()
var _eye_way: LakeCamera = LakeCamera.new()
var _shot: LakeShot
var _shot_time: float = 0.0
var _sky: ShaderMaterial
var _eyes: ShaderMaterial
var _lights_skin: ShaderMaterial
# Quello che sta succedendo sul lago (0-1), sempre in cammino verso quello che vuole l'inquadratura.
var _storm: float = 0.0
var _fear: float = 0.0
var _glow: float = 0.0
var _clear: float = 0.0
var _there: float = 0.0
var _flash_wait: float = 0.0
var _flash_age: float = INF
var _flash_side: float = 0.0
var _flash: float = 0.0
var _pulse_age: float = INF
# I fogli delle sciarpe ancora da cucire: uno per fotogramma, finché lo schermo è nero.
var _to_sew: Array[Texture2D] = []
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
	_build_lost()
	_monsters = LakeMonsters.new()
	_monsters.config = config
	_monsters.stepped.connect(_drip)
	_world.add_child(_monsters)
	_build_eyes()
	_build_lights()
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

## Si apre, da capo: nessuna sciarpa, vento leggero, luna piena. I fogli di queste sciarpe si cuciono subito,
## finché è buio: dopo la camera non si ferma più e non deve esitare.
func start(scarves: Array[ScarfColorData] = []) -> void:
	_world.size = _sharp_size()
	_mirror.size = Vector2i(Vector2(_world.size) * config.mirror_share)
	_take_down()
	_is_alone = false
	_light = 1.0
	_storm = 0.0
	_fear = 0.0
	_glow = 0.0
	_clear = 0.0
	_there = 0.0
	_pulse_age = INF
	_drops.clear()
	_monsters.dismiss()
	_tamer.paint(&"red_eyes", 0.0)
	_to_sew.clear()
	for scarf: ScarfColorData in scarves:
		if not _sheets.has(scarf.cloth):
			_to_sew.append(scarf.cloth)
	wear(null)
	cut_to(config.open_shot)
	_wind = _wind_goal
	_set_running(true)


## Da chiamare a schermata sparita: da qui non disegna più.
func stop() -> void:
	_set_running(false)
	_take_down()
	_monsters.dismiss()


func is_running() -> bool:
	return _running


## Un'altra inquadratura, di colpo: solo a schermo buio, e per le prove.
func cut_to(shot: LakeShot) -> void:
	_eye_way.cut_to(shot)
	_feel(shot)


## Ci arriva da dov'è, senza stacco, e il lago cambia intanto.
func go(shot: LakeShot) -> void:
	_eye_way.go(shot)
	_feel(shot)


## Un cerchio largo parte dai suoi piedi: ha risposto.
func pulse() -> void:
	_pulse_age = 0.0


func camera() -> LakeCamera:
	return _eye_way


## Appende queste sciarpe; si srotolano una dopo l'altra. Una sola = quella di chi non ama nessuno.
func hang(scarves: Array[ScarfColorData]) -> void:
	_take_down()
	_colors = scarves.duplicate()
	var is_single: bool = scarves.size() == 1
	_hang_time = 0.0
	_hang_wait = Vector3(config.alone_unroll_after, 0.0, config.alone_unroll_seconds) if is_single else Vector3(config.unroll_after, config.unroll_gap, config.unroll_seconds)
	for k: int in scarves.size():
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
	_lost.paint(&"own_sheet", _sheet_of(_colors[which].cloth))
	var tone: Color = _colors[which].shades[3].lerp(Color(0.93, 0.88, 0.79), 0.25 if _strips.size() > 1 else 0.6)
	_lights_skin.set_shader_parameter(&"tone", Vector3(tone.r, tone.g, tone.b))
	_tamer.perform(WRAP, config.move_blend)
	_flight = ScarfFlight.new()
	_flight.setup(config, _strips[which], _tamer.skeleton())
	# La camera gli gira attorno dalla stessa parte della sciarpa, fino al volto.
	go(config.tamer_shot)


## Se la stava ancora mettendo, ce l'ha già.
func settle() -> void:
	if _sent >= 0:
		_tamer.paint(&"bare", 0.0)
	_take_down()


## Senza sciarpa (null) o con questa addosso, da subito.
func wear(scarf: Texture2D) -> void:
	_take_down()
	_tamer.dye(_sheet_of(scarf if scarf != null else config.other_scarf))
	_tamer.paint(&"bare", 1.0 if scarf == null else 0.0)
	_tamer.stand()


## Arrivano loro tre, dove li guarderà la camera una volta ferma. Da chiamare con la loro inquadratura.
func call_monsters(monsters: Array[MonsterData]) -> void:
	var shot: LakeShot = config.monsters_shot
	_monsters.call_them(monsters, Transform3D(Basis.looking_at(shot.look_to - shot.eye_to), shot.eye_to), shot.fov_to)


## Quello scelto esulta e la camera gli si stringe addosso; gli altri tornano nel buio.
func keep_monster(which: int) -> void:
	_monsters.choose(which)
	var shot: LakeShot = config.monsters_shot.duplicate() as LakeShot
	var spot: Vector3 = _monsters.front(which)
	var away: Vector3 = (Vector3(shot.eye_to.x, 0.0, shot.eye_to.z) - spot).normalized()
	shot.eye_from = spot + away * config.farewell_near + Vector3.UP * shot.eye_to.y
	shot.eye_to = shot.eye_from - away * 0.3
	shot.look_from = spot + Vector3.UP * config.monster_tall * 0.42
	shot.look_to = shot.look_from
	shot.fov_from = config.farewell_fov
	shot.fov_to = config.farewell_fov
	shot.rise = 0.0
	shot.wait = 0.0
	shot.travel = config.farewell_seconds * 0.9
	go(shot)


func monsters() -> LakeMonsters:
	return _monsters


## Il posto del mostro k sullo schermo, in pixel: dai piedi alla testa, dov'è adesso.
func monster_spot(k: int) -> Rect2:
	var feet: Vector2 = on_screen(_monsters.figure(k).feet)
	var tall: float = feet.y - on_screen(_monsters.figure(k).feet + Vector3.UP * config.monster_tall).y
	return Rect2(feet.x - tall * 0.5, feet.y - tall, tall, tall)


## Il vento cade, l'acqua si ferma e la luna si spegne a metà: ha risposto che non ama nessuno.
func be_alone() -> void:
	_is_alone = true
	_wind_goal = 0.0
	_light_goal = config.alone_light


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


## Quanto vento c'è, quanta paura (0-1) e quanto si vede chi compare nel riflesso (0-1): per i suoni.
func wind_now() -> float:
	return _wind


func fear_now() -> float:
	return _fear


func lost_now() -> float:
	return _there


func strips() -> Array[LakeScarf]:
	return _strips


func tamer() -> TamerModel:
	return _tamer


# --- Il tempo che passa ----------------------------------------------------------------------

func advance(delta: float) -> void:
	_clock += delta
	_shot_time += delta
	_pulse_age += delta
	if not _to_sew.is_empty():
		_sheet_of(_to_sew.pop_back())
	_wind = lerpf(_wind, _wind_goal, 1.0 - exp(-delta / config.wind_seconds))
	_light = lerpf(_light, _light_goal, 1.0 - exp(-delta / config.light_seconds))
	_eye_way.advance(delta)
	_aim()
	_change(delta)
	for one: ShaderMaterial in _living:
		one.set_shader_parameter(&"clock", _clock)
	for one: ShaderMaterial in _lit:
		one.set_shader_parameter(&"dim", _light)
	# Il lampo accende anche lui.
	_tamer.paint(&"dim", lerpf(1.0, _light, 0.6) + _flash * 0.9)
	_tamer.paint(&"rim_strength", config.rim_strength * (1.0 + _flash * 1.6))
	_water.set_shader_parameter(&"rough", minf(_wind, 1.2))
	_monsters.advance(delta, _light)
	var rings: Array[Vector4] = []
	for k: int in 3:
		var age: float = fmod(_clock + k * config.ring_every / 3.0, config.ring_every)
		rings.append(Vector4(0.05 * k, 0.0, age, 0.7 * minf(_wind, 1.0)))
	# Quello della risposta: più forte e più svelto.
	rings.append(Vector4(0.0, 0.0, _pulse_age * 1.7, 2.4) if _pulse_age < 5.0 else Vector4.ZERO)
	for drop: Vector4 in _drops:
		rings.append(Vector4(drop.x, drop.y, _clock - drop.z, drop.w) if _clock - drop.z < RING_LIVES else Vector4.ZERO)
	rings.resize(RINGS)
	_water.set_shader_parameter(&"rings", rings)
	_swing(delta)


# Un passo sull'acqua: prende il posto del cerchio più vecchio.
func _drip(at: Vector3, strength: float) -> void:
	_drops.append(Vector4(at.x, at.z, _clock, strength))
	if _drops.size() > RINGS - 4:
		_drops.pop_front()


# Il tempo che vuole questa inquadratura; con chi non ama nessuno c'è meno luce e meno vento.
func _feel(shot: LakeShot) -> void:
	_shot = shot
	_shot_time = 0.0
	_wind_goal = shot.wind * (config.alone_wind if _is_alone else 1.0)
	# A lui, avuta la sua sciarpa, un po' di luce torna.
	var has_scarf: bool = _sent >= 0 or _tamer.painted(&"bare") == 0.0
	_light_goal = shot.light * (1.0 if not _is_alone else config.alone_light_after if has_scarf else config.alone_light)
	_flash_wait = config.flash_after


# Temporale, paura, luci e riflesso vanno verso quello che vuole l'inquadratura.
func _change(delta: float) -> void:
	_storm = move_toward(_storm, _shot.storm, delta / config.storm_seconds)
	_fear = move_toward(_fear, _shot.fear, delta / (config.fear_seconds if _shot.fear > _fear else config.calm_seconds))
	_glow = move_toward(_glow, _shot.lights, delta / config.lights_seconds)
	_clear = move_toward(_clear, _shot.clear, delta / config.calm_seconds)
	var shows: bool = _shot.shows_lost and _shot_time >= config.lost_after
	_there = move_toward(_there, 1.0 if shows else 0.0, delta / (config.lost_seconds if shows else config.lost_seconds * 0.4))
	_flash_age += delta
	_flash_wait -= delta
	if _shot.storm > 0.3 and _flash_wait <= 0.0:
		_flash_age = 0.0
		_flash_wait = randf_range(FLASH_EVERY.x, FLASH_EVERY.y)
		_flash_side = randf_range(-0.7, 0.7)
		flashed.emit()
	_flash = smoothstep(0.0, 0.06, _flash_age) * pow(maxf(1.0 - _flash_age / FLASH_SECONDS, 0.0), 2.0) * _storm
	for pair: Array in [[&"storm", _storm], [&"fear", _fear], [&"flash", _flash], [&"flash_at", _flash_side]]:
		_sky.set_shader_parameter(pair[0], pair[1])
	_eyes.set_shader_parameter(&"fear", _fear)
	_lights_skin.set_shader_parameter(&"amount", _glow)
	_water.set_shader_parameter(&"clear", _clear)
	# A chi non ama nessuno non compare nessuno: diventano rossi gli occhi del suo stesso riflesso.
	_tamer.paint(&"red_eyes", smoothstep(0.5, 1.0, _there) if _is_alone else 0.0)
	_lost.visible = _there > 0.0 and not _is_alone
	_lost.paint(&"there", _there * 1.1)
	_lost.paint(&"clock", _clock)


func _aim() -> void:
	var eye: Vector3 = _eye_way.eye() + Vector3(sin(_clock * 0.5), sin(_clock * 0.37) * 0.8, 0.0) * config.sway
	_camera.fov = _eye_way.fov()
	_camera.transform = Transform3D(_eye_way.basis(), eye)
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
	_sky = skin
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


# La persona amata, corrotta: sta accanto a lui ma la vede solo la camera del riflesso.
func _build_lost() -> void:
	_lost = config.tamer_scene.instantiate() as TamerModel
	_lost.config = config.tamer_model
	_world.add_child(_lost)
	var look: TamerLook = TamerLook.new()
	look.put_all(config.lost_set)
	look.own_scarf = config.other_scarf
	_lost.wear_look(look, null)
	var other: Array[Texture2D] = [_lost.wardrobe.scarves[0]]
	for piece: TamerPieceData in look.pieces(null, _lost.wardrobe):
		other.append(piece.cloth)
	_lost.paint(&"other_cloth", TamerOutfit.sew(other))
	_lost.paint(&"moon_direction", config.moon + Vector3.UP * 0.3)
	_lost.paint(&"lost", 1.0)
	var corner: Vector2 = Vector2(TamerOutfit._corner(1 + TamerPieceData.Slot.HEAD))
	_lost.paint(&"eye_spots", (Vector4(corner.x, corner.y, corner.x, corner.y) + config.lost_eyes) * 0.5)
	_lost.shade(&"shadow_color", Color.TRANSPARENT)
	_lost.set_feet_light(Color.TRANSPARENT, 0.0, 0.0)
	_lost.position = config.lost_at
	_lost.face_now(Vector2(config.moon.x, config.moon.z))
	_lost.stand()
	_lost.body().layers = LOST
	_lost.visible = false
	_under.cull_mask = ALL | LOST


# Le paia d'occhi sulla riva sotto la luna, e le luci che salgono dall'acqua: un disegno solo per tutte.
func _build_eyes() -> void:
	_eyes = _skin(EYES, true, false)
	_eyes.render_priority = 5
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = config.tree_seed
	var crowd: MultiMesh = _crowd(EYE_COUNT)
	var middle: float = atan2(config.moon.x, -config.moon.z)
	for k: int in EYE_COUNT:
		# Sparsi, non in fila: uno per spicchio, con un po' di disordine.
		var angle: float = middle + ((k + dice.randf_range(0.1, 0.9)) / EYE_COUNT - 0.5) * 2.0 * EYE_WIDE
		var far: float = dice.randf_range(EYE_FAR.x, EYE_FAR.y)
		var size: float = dice.randf_range(EYE_SIZE.x, EYE_SIZE.y)
		var turned: Basis = Basis(Vector3.UP, -angle).scaled_local(Vector3.ONE * size)
		crowd.set_instance_transform(k, Transform3D(turned, Vector3(sin(angle) * far, dice.randf_range(0.5, 3.4), -cos(angle) * far)))
		crowd.set_instance_color(k, Color(dice.randf(), dice.randf_range(-0.0, 1.0), dice.randf()))
	_put_crowd(crowd, _eyes)


func _build_lights() -> void:
	_lights_skin = _skin(LIGHTS, true, false)
	_lights_skin.render_priority = 6
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = config.tree_seed + 1
	var crowd: MultiMesh = _crowd(LIGHT_COUNT)
	for k: int in LIGHT_COUNT:
		var way: Vector2 = Vector2.from_angle(TAU * dice.randf()) * lerpf(LIGHT_REACH.x, LIGHT_REACH.y, pow(dice.randf(), 0.8))
		crowd.set_instance_transform(k, Transform3D(Basis.IDENTITY, Vector3(way.x, 0.0, way.y)))
		crowd.set_instance_color(k, Color(dice.randf(), dice.randf(), dice.randf()))
	_put_crowd(crowd, _lights_skin)


static func _crowd(count: int) -> MultiMesh:
	var crowd: MultiMesh = MultiMesh.new()
	crowd.transform_format = MultiMesh.TRANSFORM_3D
	crowd.use_colors = true
	crowd.mesh = QuadMesh.new()
	crowd.instance_count = count
	return crowd


func _put_crowd(crowd: MultiMesh, skin: ShaderMaterial) -> void:
	var body: MultiMeshInstance3D = MultiMeshInstance3D.new()
	body.multimesh = crowd
	body.material_override = skin
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.custom_aabb = AABB(Vector3.ONE * -120.0, Vector3.ONE * 240.0)
	_world.add_child(body)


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
	for one: Node3D in [_tamer, _lost, _monsters]:
		one.process_mode = PROCESS_MODE_INHERIT if on else PROCESS_MODE_DISABLED
