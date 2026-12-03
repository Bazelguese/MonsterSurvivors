class_name VolumeEffects
extends Node3D
## Sistema Effetti a volume (prototipo): effetti che occupano davvero lo
## spazio, così reggono con qualunque camera. Solo disegno, nessun danno.
## Ogni effetto (VfxVolume, scritto dal forno) ha tre parti:
## - a terra: un foglio steso sul terreno;
## - in piedi: un foglio tenuto girato verso la camera;
## - che vola: scintille, sassi, palle di fuoco e fumo, mossi qui uno per uno
##   nello spazio (altezza, caduta, rimbalzo, ombra a terra).
## Tutto sta in pool creati all'avvio: gli attivi occupano i primi posti degli
## array. I tempi sono secondi di gioco: in Focus rallenta tutto.

## Che cosa può volare. Lo stesso ordine del forno (tools/vfx_core.py).
## La luce degli effetti in corso è cambiata: per chi disegna figure che la
## devono prendere (orda, squadra). Sempre LIGHTS voci: spots = dove sta la luce
## (x, z del mondo) e fin dove arriva (0 = spenta); glows = il suo colore già
## moltiplicato per la forza del momento.
signal lights_changed(spots: PackedVector3Array, glows: PackedVector3Array)

enum Kind { SPARK, EMBER, FIRE, SMOKE, GRIT, STAR, DUST }

## Numeri per istanza nei buffer dei MultiMesh: 12 di posizione/forma, poi
## 4 di colore e 4 di dato extra (cose che volano e ombre) o solo 4 di dato
## extra (fogli).
const STRIDE: int = 20
const SHEET_STRIDE: int = 16
const FLAG_SMOKES: int = 1
const FLAG_SHADOW: int = 2
const FLAG_NO_BOUNCE: int = 4
## Quante luci di effetti possono essere accese insieme (quante ne leggono gli shader).
const LIGHTS: int = 8
## Il gradino della scala dell'elemento con cui si colora la luce.
const LIGHT_STEP: int = 5
## Quanti pixel dell'effetto fa un'unità del gioco.
const PIXELS_PER_UNIT: float = 16.0
## La scala neutra e la sua posizione nel numero che va allo shader.
const RAMP_GREY: int = 1
const RAMP_SHIFT: int = 16
# Come frena ogni cosa nell'aria (quota di velocità persa al secondo) e verso
# che velocità di salita tende (unità al secondo): gli stessi numeri con cui
# il forno disegnava gli effetti piatti, per avere lo stesso carattere.
const SPARK_DRAG: float = 1.6
const SPARK_FALL_DRAG: float = 0.6
const GRIT_DRAG: float = 0.8
const EMBER_RISE: float = 1.6
const EMBER_PULL: float = 1.8
const EMBER_DRIFT: float = 2.5
const EMBER_DRIFT_PULL: float = 2.2
const FIRE_DRAG: float = 3.2
const FIRE_RISE: float = 2.1
const FIRE_PULL: float = 3.0
const PUFF_DRAG: float = 2.4
const SMOKE_RISE: float = 1.0
const DUST_RISE: float = 0.2
const PUFF_PULL: float = 2.2
## Quanto dura il fumo in cui finisce una palla di fuoco, in secondi di gioco.
const SMOKE_SECONDS_MIN: float = 0.5
const SMOKE_SECONDS_MAX: float = 0.85
## L'ombra di una cosa a terra: quanto è fitta, e il suo lato minimo in pixel.
const SHADOW_DENSITY: float = 0.6
const SHADOW_MIN_PIXELS: float = 2.0
## Sotto questa inclinazione della camera (seno dell'angolo) i fogli in piedi
## non vengono più avvicinati: guardando quasi in orizzontale non serve.
const MIN_TILT_SIN: float = 0.17

@export var config: VolumeEffectsConfig
## Per l'inclinazione di partenza della camera (poi arriva da tilt_changed).
@export var camera_config: CameraConfig

# I fogli di tutti gli effetti, ognuno col suo MultiMesh.
var _sheets: Array[VfxSheet] = []
var _sheet_of: Dictionary[VfxSheet, int] = {}
var _sheet_meshes: Array[MultiMesh] = []
var _sheet_buffers: Array[PackedFloat32Array] = []
var _sheet_counts: PackedInt32Array = PackedInt32Array()

# Le parti a terra e in piedi in corso.
var _l_sheet: PackedInt32Array = PackedInt32Array()
var _l_pos: PackedVector2Array = PackedVector2Array()
var _l_scale: PackedFloat32Array = PackedFloat32Array()
var _l_age: PackedFloat32Array = PackedFloat32Array()
var _l_duration: PackedFloat32Array = PackedFloat32Array()
var _l_row: PackedInt32Array = PackedInt32Array()
var _layers: int = 0
var _layer_capacity: int = 0

# Le cose che volano.
var _p_kind: PackedInt32Array = PackedInt32Array()
var _p_pos: PackedVector3Array = PackedVector3Array()
var _p_vel: PackedVector3Array = PackedVector3Array()
var _p_life: PackedFloat32Array = PackedFloat32Array()
var _p_max: PackedFloat32Array = PackedFloat32Array()
var _p_size: PackedFloat32Array = PackedFloat32Array()  # in pixel dell'effetto
var _p_pixel: PackedFloat32Array = PackedFloat32Array()  # quanto è grande un suo pixel, in unità
var _p_look: PackedInt32Array = PackedInt32Array()  # riga dell'elemento + 16 per la scala
var _p_step: PackedInt32Array = PackedInt32Array()
var _p_flags: PackedInt32Array = PackedInt32Array()
var _p_delay: PackedFloat32Array = PackedFloat32Array()
var _particles: int = 0
# Per ogni effetto in corso, i secondi di gioco che gli restano.
var _e_left: PackedFloat32Array = PackedFloat32Array()
# Le luci accese: dove, fin dove, colore, forza, da quanto e per quanto.
var _g_spot: PackedVector3Array = PackedVector3Array()
var _g_color: PackedVector3Array = PackedVector3Array()
var _g_strength: PackedFloat32Array = PackedFloat32Array()
var _g_age: PackedFloat32Array = PackedFloat32Array()
var _g_seconds: PackedFloat32Array = PackedFloat32Array()
var _g_spots_out: PackedVector3Array = PackedVector3Array()
var _g_glows_out: PackedVector3Array = PackedVector3Array()
var _g_lit: bool = false
var _effects: int = 0

var _particle_mesh: MultiMesh
var _particle_buffer: PackedFloat32Array = PackedFloat32Array()
var _shadow_mesh: MultiMesh
var _shadow_buffer: PackedFloat32Array = PackedFloat32Array()
var _sim_speed: float = 1.0
# Da che parte guarda la camera: fogli in piedi e cose che volano la seguono.
var _view: Basis = Basis.IDENTITY


func _ready() -> void:
	if camera_config != null:
		on_camera_tilt_changed(camera_config.tilt_degrees)
	for volume: VfxVolume in config.volumes:
		for sheet: VfxSheet in [volume.ground, volume.body]:
			if sheet != null and not _sheet_of.has(sheet):
				_sheet_of[sheet] = _sheets.size()
				_sheets.append(sheet)
	_sheet_counts.resize(_sheets.size())
	for sheet: VfxSheet in _sheets:
		var multimesh: MultiMesh = _new_multimesh(sheet.material(config.ramps, config.brightness), config.layer_pool, false)
		_sheet_meshes.append(multimesh)
		var buffer: PackedFloat32Array = PackedFloat32Array()
		buffer.resize(config.layer_pool * SHEET_STRIDE)
		_sheet_buffers.append(buffer)
	_layer_capacity = config.layer_pool * _sheets.size()
	_l_sheet.resize(_layer_capacity)
	_l_pos.resize(_layer_capacity)
	_l_scale.resize(_layer_capacity)
	_l_age.resize(_layer_capacity)
	_l_duration.resize(_layer_capacity)
	_l_row.resize(_layer_capacity)
	_e_left.resize(config.effect_pool)
	_g_spot.resize(LIGHTS)
	_g_color.resize(LIGHTS)
	_g_strength.resize(LIGHTS)
	_g_age.resize(LIGHTS)
	_g_seconds.resize(LIGHTS)
	_g_spots_out.resize(LIGHTS)
	_g_glows_out.resize(LIGHTS)
	var pool: int = config.particle_pool
	_p_kind.resize(pool)
	_p_pos.resize(pool)
	_p_vel.resize(pool)
	_p_life.resize(pool)
	_p_max.resize(pool)
	_p_size.resize(pool)
	_p_pixel.resize(pool)
	_p_look.resize(pool)
	_p_step.resize(pool)
	_p_flags.resize(pool)
	_p_delay.resize(pool)
	var flying: ShaderMaterial = ShaderMaterial.new()
	flying.shader = load("res://shaders/vfx_particle.gdshader") as Shader
	flying.set_shader_parameter(&"ramps", config.ramps.shader_ramps())
	flying.set_shader_parameter(&"grey", config.ramps.shader_grey())
	flying.set_shader_parameter(&"warm", config.ramps.shader_warm())
	_particle_mesh = _new_multimesh(flying, pool, true)
	_particle_buffer.resize(pool * STRIDE)
	var shade: ShaderMaterial = ShaderMaterial.new()
	shade.shader = load("res://shaders/vfx_shadow.gdshader") as Shader
	_shadow_mesh = _new_multimesh(shade, pool, true)
	_shadow_buffer.resize(pool * STRIDE)


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	var e: int = 0
	while e < _effects:
		_e_left[e] -= sim_delta
		if _e_left[e] <= 0.0:
			_effects -= 1
			_e_left[e] = _e_left[_effects]
		else:
			e += 1
	_update_lights(sim_delta)
	_update_layers(sim_delta, _view)
	_update_particles(sim_delta, _view)


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale tilt_changed della camera: la camera del gioco non
## ruota, cambia solo inclinazione, e tutto resta rivolto verso di lei.
func on_camera_tilt_changed(tilt_degrees: float) -> void:
	_view = Basis(Vector3.RIGHT, deg_to_rad(-tilt_degrees))


## Solo per le scene di prova con una camera che gira (OrbitCamera): da che
## parte guarda, tutta intera.
func on_camera_facing_changed(facing: Basis) -> void:
	_view = facing


## Quanti effetti a volume sono in corso e quanti ce ne stanno al massimo
## (per le scene di prova).
func active_count() -> int:
	return _effects


func capacity() -> int:
	return config.effect_pool


## Fa partire un effetto a volume nel punto "at" del terreno (x = X, y = Z del
## mondo), grande "size" unità (di solito il raggio dell'area colpita), con i
## colori dell'elemento più vicino a "color".
func play(volume: VfxVolume, at: Vector2, size: float, color: Color) -> void:
	if _effects >= config.effect_pool:
		return  # troppi insieme: questo si perde, non si crea niente di nuovo
	var scale: float = size / volume.radius
	var row: int = config.ramps.row_of(color)
	var lasts: float = 0.0
	for sheet: VfxSheet in [volume.ground, volume.body]:
		if sheet != null and _sheet_of.has(sheet) and _layers < _layer_capacity:
			var l: int = _layers
			_layers += 1
			_l_sheet[l] = _sheet_of[sheet]
			_l_pos[l] = at
			_l_scale[l] = scale
			_l_age[l] = 0.0
			_l_duration[l] = sheet.seconds()
			_l_row[l] = row
			lasts = maxf(lasts, sheet.seconds())
	var origin: Vector3 = Vector3(at.x, 0.0, at.y)
	for k: int in volume.kinds.size():
		if _particles >= config.particle_pool:
			break  # pool esaurito: il resto si perde, non si crea niente di nuovo
		var i: int = _particles
		_particles += 1
		_p_kind[i] = volume.kinds[k]
		_p_pos[i] = origin + volume.starts[k] * scale
		_p_vel[i] = volume.velocities[k] * scale
		_p_life[i] = volume.lives[k]
		_p_max[i] = volume.lives[k]
		_p_size[i] = volume.sizes[k]
		_p_pixel[i] = scale / PIXELS_PER_UNIT
		_p_look[i] = row + volume.ramps[k] * RAMP_SHIFT
		_p_step[i] = volume.steps[k]
		_p_flags[i] = volume.flags[k]
		_p_delay[i] = volume.delays[k]
		# Una palla di fuoco che diventa fumo dura ancora un po' (vedi _update_particles).
		lasts = maxf(lasts, volume.delays[k] + volume.lives[k] + (SMOKE_SECONDS_MAX if volume.flags[k] & FLAG_SMOKES != 0 else 0.0))
	_e_left[_effects] = lasts
	_effects += 1
	if volume.light_strength > 0.0:
		_add_light(at, volume.light_reach * scale, config.ramps.ramps[row][LIGHT_STEP], volume)


# Accende la luce di un effetto: prende il posto libero o quello più vicino a spegnersi.
func _add_light(at: Vector2, reach: float, color: Color, volume: VfxVolume) -> void:
	var slot: int = 0
	var least: float = INF
	for k: int in LIGHTS:
		var left: float = _g_seconds[k] - _g_age[k]
		if left < least:
			least = left
			slot = k
	_g_spot[slot] = Vector3(at.x, at.y, reach)
	_g_color[slot] = Vector3(color.r, color.g, color.b)
	_g_strength[slot] = volume.light_strength
	_g_age[slot] = -volume.light_delay
	_g_seconds[slot] = volume.light_seconds


# Fa spegnere piano le luci e avvisa chi le disegna, finché ce n'è una accesa
# (e una volta ancora dopo, per spegnerle tutte).
func _update_lights(sim_delta: float) -> void:
	var any: bool = false
	for k: int in LIGHTS:
		var glow: float = 0.0
		if _g_age[k] < _g_seconds[k]:
			_g_age[k] += sim_delta
			any = true
			if _g_age[k] >= 0.0 and _g_age[k] < _g_seconds[k]:
				var left: float = 1.0 - _g_age[k] / _g_seconds[k]
				glow = _g_strength[k] * left * left
		_g_spots_out[k] = _g_spot[k] if glow > 0.0 else Vector3.ZERO
		_g_glows_out[k] = _g_color[k] * glow
	if any or _g_lit:
		lights_changed.emit(_g_spots_out, _g_glows_out)
	_g_lit = any


## Toglie subito tutto quello che è in corso (serve alla galleria di prova).
func clear() -> void:
	_layers = 0
	_particles = 0
	_effects = 0
	_g_seconds.fill(0.0)


func _new_multimesh(material: ShaderMaterial, count: int, colors: bool) -> MultiMesh:
	var quad: QuadMesh = QuadMesh.new()
	quad.material = material
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = colors
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = count
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = AABB(Vector3(-1000.0, -10.0, -1000.0), Vector3(2000.0, 60.0, 2000.0))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return multimesh


# Fa avanzare i fogli a terra e in piedi e ne riscrive i riquadri.
func _update_layers(sim_delta: float, view: Basis) -> void:
	var l: int = 0
	while l < _layers:
		_l_age[l] += sim_delta
		if _l_age[l] >= _l_duration[l]:
			_layers -= 1
			_l_sheet[l] = _l_sheet[_layers]
			_l_pos[l] = _l_pos[_layers]
			_l_scale[l] = _l_scale[_layers]
			_l_age[l] = _l_age[_layers]
			_l_duration[l] = _l_duration[_layers]
			_l_row[l] = _l_row[_layers]
		else:
			l += 1
	# Un foglio in piedi conta come più vicino alla camera di quanto scende
	# sotto il suo punto d'appoggio, per non farsi tagliare dal terreno.
	var tilt_sin: float = clampf(view.z.y, MIN_TILT_SIN, 1.0)
	var nearer_per_unit: float = sqrt(1.0 - tilt_sin * tilt_sin) / tilt_sin
	_sheet_counts.fill(0)
	for k: int in _layers:
		var s: int = _l_sheet[k]
		var slot: int = _sheet_counts[s]
		if slot >= config.layer_pool:
			continue
		_sheet_counts[s] = slot + 1
		var sheet: VfxSheet = _sheets[s]
		var unit: float = _l_scale[k] / sheet.pixels_per_unit
		var x_axis: Vector3 = Vector3.RIGHT
		var y_axis: Vector3 = Vector3.FORWARD
		var z_axis: Vector3 = Vector3.UP
		var nearer: float = 0.0
		if not sheet.flat:
			x_axis = view.x
			y_axis = view.y
			z_axis = view.z
			nearer = (sheet.frame_size.y - sheet.origin.y) * unit * nearer_per_unit
		var center: Vector3 = Vector3(_l_pos[k].x, GroundShapes.HEIGHT, _l_pos[k].y) \
				+ x_axis * ((sheet.frame_size.x * 0.5 - sheet.origin.x) * unit) \
				+ y_axis * ((sheet.origin.y - sheet.frame_size.y * 0.5) * unit)
		var wide: float = sheet.frame_size.x * unit
		var tall: float = sheet.frame_size.y * unit
		var buffer: PackedFloat32Array = _sheet_buffers[s]
		var b: int = slot * SHEET_STRIDE
		buffer[b] = x_axis.x * wide
		buffer[b + 1] = y_axis.x * tall
		buffer[b + 2] = z_axis.x
		buffer[b + 3] = center.x
		buffer[b + 4] = x_axis.y * wide
		buffer[b + 5] = y_axis.y * tall
		buffer[b + 6] = z_axis.y
		buffer[b + 7] = center.y
		buffer[b + 8] = x_axis.z * wide
		buffer[b + 9] = y_axis.z * tall
		buffer[b + 10] = z_axis.z
		buffer[b + 11] = center.z
		buffer[b + 12] = minf(floorf(_l_age[k] / _l_duration[k] * sheet.frame_count), sheet.frame_count - 1)
		buffer[b + 13] = float(_l_row[k])
		buffer[b + 14] = 1.0
		buffer[b + 15] = nearer
		_sheet_buffers[s] = buffer
	for s: int in _sheets.size():
		_sheet_meshes[s].visible_instance_count = _sheet_counts[s]
		if _sheet_counts[s] > 0:
			_sheet_meshes[s].buffer = _sheet_buffers[s]


# Fa volare scintille, sassi, fuoco e fumo, e ne riscrive i riquadri e le ombre.
func _update_particles(sim_delta: float, view: Basis) -> void:
	var right: Vector3 = view.x
	var up: Vector3 = view.y
	var back: Vector3 = view.z
	var gravity: float = config.gravity * sim_delta
	var drawn: int = 0
	var shadows: int = 0
	var i: int = 0
	while i < _particles:
		if _p_delay[i] > 0.0:
			_p_delay[i] -= sim_delta
			i += 1
			continue
		var kind: int = _p_kind[i]
		var life: float = _p_life[i] - sim_delta
		if life <= 0.0:
			if kind == Kind.FIRE and _p_flags[i] & FLAG_SMOKES != 0:
				# La palla di fuoco finisce in fumo: resta lì e cambia natura.
				kind = Kind.SMOKE
				_p_kind[i] = kind
				life = randf_range(SMOKE_SECONDS_MIN, SMOKE_SECONDS_MAX)
				_p_max[i] = life
				_p_size[i] *= randf_range(0.6, 0.85)
				_p_vel[i] = Vector3(_p_vel[i].x * 0.4, _p_vel[i].y * 0.5 + SMOKE_RISE * 0.5, _p_vel[i].z * 0.4)
				_p_look[i] = RAMP_GREY * RAMP_SHIFT
				_p_flags[i] = 0
			else:
				_particles -= 1
				var last: int = _particles
				_p_kind[i] = _p_kind[last]
				_p_pos[i] = _p_pos[last]
				_p_vel[i] = _p_vel[last]
				_p_life[i] = _p_life[last]
				_p_max[i] = _p_max[last]
				_p_size[i] = _p_size[last]
				_p_pixel[i] = _p_pixel[last]
				_p_look[i] = _p_look[last]
				_p_step[i] = _p_step[last]
				_p_flags[i] = _p_flags[last]
				_p_delay[i] = _p_delay[last]
				continue
		_p_life[i] = life
		var v: Vector3 = _p_vel[i]
		var p: Vector3 = _p_pos[i]
		match kind:
			Kind.SPARK:
				v.y -= gravity
				v.x *= 1.0 - SPARK_DRAG * sim_delta
				v.z *= 1.0 - SPARK_DRAG * sim_delta
				v.y *= 1.0 - SPARK_FALL_DRAG * sim_delta
			Kind.GRIT:
				v.y -= gravity
				v.x *= 1.0 - GRIT_DRAG * sim_delta
				v.z *= 1.0 - GRIT_DRAG * sim_delta
			Kind.EMBER, Kind.STAR:
				v.y += (EMBER_RISE - v.y) * EMBER_PULL * sim_delta
				v.x += (randf_range(-EMBER_DRIFT, EMBER_DRIFT) - v.x) * EMBER_DRIFT_PULL * sim_delta
				v.z += (randf_range(-EMBER_DRIFT, EMBER_DRIFT) - v.z) * EMBER_DRIFT_PULL * sim_delta
			Kind.FIRE:
				v.x *= 1.0 - FIRE_DRAG * sim_delta
				v.z *= 1.0 - FIRE_DRAG * sim_delta
				v.y += (FIRE_RISE - v.y) * FIRE_PULL * sim_delta
			_:
				v.x *= 1.0 - PUFF_DRAG * sim_delta
				v.z *= 1.0 - PUFF_DRAG * sim_delta
				v.y += ((SMOKE_RISE if kind == Kind.SMOKE else DUST_RISE) - v.y) * PUFF_PULL * sim_delta
		p += v * sim_delta
		if p.y < 0.0 and (kind == Kind.SPARK or kind == Kind.GRIT) and _p_flags[i] & FLAG_NO_BOUNCE == 0:
			# Tocca terra: rimbalza perdendo quasi tutta la spinta, poi si ferma.
			p.y = 0.0
			v.y = absf(v.y) * (config.spark_bounce if kind == Kind.SPARK else config.grit_bounce)
			v.x *= config.bounce_grip
			v.z *= config.bounce_grip
			if v.y < config.rest_speed:
				v = Vector3(v.x * 0.3, 0.0, v.z * 0.3)
		_p_vel[i] = v
		_p_pos[i] = p
		# --- il riquadro, girato verso la camera ---
		var left: float = life / _p_max[i]
		var pixel: float = _p_pixel[i]
		var wide: float = 1.0
		var tall: float = 1.0
		var x_axis: Vector3 = right
		var y_axis: Vector3 = up
		var center: Vector3 = p
		match kind:
			Kind.SPARK:
				# Una scia lungo la direzione in cui la si vede andare, tanto più lunga quanto va veloce.
				var seen: Vector2 = Vector2(v.dot(right), v.dot(up))
				var speed: float = v.length()
				wide = clampf(speed * config.streak_per_speed, 0.0, config.streak_max) * (0.4 + 0.6 * left) + 1.0
				if seen.length_squared() > 0.0001:
					var along: Vector2 = seen.normalized()
					x_axis = right * along.x + up * along.y
					y_axis = up * along.x - right * along.y
				center = p - x_axis * (wide * pixel * 0.5)
			Kind.FIRE:
				var age: float = 1.0 - left
				wide = maxf(_p_size[i] * (0.55 + 0.75 * minf(age * 3.0, 1.0)) * (1.0 - 0.35 * age) * 2.0, 2.0)
				tall = wide
			Kind.SMOKE:
				wide = maxf(_p_size[i] * (0.7 + 0.6 * (1.0 - left)) * 2.0, 2.0)
				tall = wide
			Kind.DUST:
				wide = maxf(_p_size[i] * (0.6 + 0.9 * (1.0 - left)) * 2.0, 2.0)
				tall = wide
			Kind.STAR:
				wide = 1.0 + 2.0 * floorf(_p_size[i] * (0.4 + 0.6 * (0.5 + 0.5 * sin(life * 22.0))) * minf(1.0, left * 2.5))
				tall = wide
			_:
				wide = maxf(roundf(_p_size[i]), 1.0)
				tall = wide
		wide = roundf(wide)
		tall = roundf(tall)
		# Niente affonda nel terreno: il bordo basso del riquadro resta sopra.
		center.y = maxf(center.y, tall * pixel * 0.5 * absf(y_axis.y) + config.floor_height)
		var b: int = drawn * STRIDE
		drawn += 1
		_particle_buffer[b] = x_axis.x * wide * pixel
		_particle_buffer[b + 1] = y_axis.x * tall * pixel
		_particle_buffer[b + 2] = back.x
		_particle_buffer[b + 3] = center.x
		_particle_buffer[b + 4] = x_axis.y * wide * pixel
		_particle_buffer[b + 5] = y_axis.y * tall * pixel
		_particle_buffer[b + 6] = back.y
		_particle_buffer[b + 7] = center.y
		_particle_buffer[b + 8] = x_axis.z * wide * pixel
		_particle_buffer[b + 9] = y_axis.z * tall * pixel
		_particle_buffer[b + 10] = back.z
		_particle_buffer[b + 11] = center.z
		_particle_buffer[b + 12] = wide
		_particle_buffer[b + 13] = tall
		_particle_buffer[b + 14] = 0.0
		_particle_buffer[b + 15] = 1.0
		_particle_buffer[b + 16] = float(kind)
		_particle_buffer[b + 17] = float(_p_look[i])
		_particle_buffer[b + 18] = left
		_particle_buffer[b + 19] = float(_p_step[i])
		if _p_flags[i] & FLAG_SHADOW != 0 and p.y < config.shadow_height:
			# L'ombra: stesa a terra sotto di lei, più rada quanto più è in alto.
			var side: float = maxf(wide, SHADOW_MIN_PIXELS)
			var s: int = shadows * STRIDE
			shadows += 1
			_shadow_buffer[s] = side * pixel
			_shadow_buffer[s + 1] = 0.0
			_shadow_buffer[s + 2] = 0.0
			_shadow_buffer[s + 3] = p.x
			_shadow_buffer[s + 4] = 0.0
			_shadow_buffer[s + 5] = 0.0
			_shadow_buffer[s + 6] = 1.0
			_shadow_buffer[s + 7] = config.floor_height * 0.5
			_shadow_buffer[s + 8] = 0.0
			_shadow_buffer[s + 9] = -side * pixel
			_shadow_buffer[s + 10] = 0.0
			_shadow_buffer[s + 11] = p.z
			_shadow_buffer[s + 12] = side
			_shadow_buffer[s + 13] = side
			_shadow_buffer[s + 14] = SHADOW_DENSITY * (1.0 - maxf(p.y, 0.0) / config.shadow_height) * minf(1.0, left * 3.0)
			_shadow_buffer[s + 15] = 1.0
			_shadow_buffer[s + 16] = 0.0
			_shadow_buffer[s + 17] = 0.0
			_shadow_buffer[s + 18] = 0.0
			_shadow_buffer[s + 19] = 0.0
		i += 1
	_particle_mesh.visible_instance_count = drawn
	if drawn > 0:
		_particle_mesh.buffer = _particle_buffer
	_shadow_mesh.visible_instance_count = shadows
	if shadows > 0:
		_shadow_mesh.buffer = _shadow_buffer
