class_name VolumeEffects
extends Node3D
## Sistema Effetti a volume (prototipo): effetti che occupano davvero lo
## spazio, così reggono con qualunque camera. Solo disegno, nessun danno.
## Ogni effetto (VfxVolume, scritto dal forno) ha tre parti:
## - a terra: un foglio steso sul terreno;
## - in piedi: un foglio tenuto girato verso la camera;
## - che vola: scintille, sassi, palle di fuoco e fumo, mossi qui uno per uno
##   nello spazio (altezza, caduta, rimbalzo, ombra a terra).
## Un effetto può durare un attimo oppure restare (fiamme, scudo, gorgo): chi
## lo chiede dice per quanti secondi; i fogli ripetono la loro parte centrale e
## le cose che volano ripartono a ogni giro. Può anche seguire il domatore.
## Un effetto può avere una direzione (i coni e le linee): la parte a terra è
## girata da quella parte e allungata o allargata quanto serve, e le cose che
## volano partono lungo quella direzione.
## Un effetto può avere anche dei pezzi che volano (foglie, folate): piccoli
## fogli in piedi che si muovono a mezz'aria, ognuno con la sua ombra a terra.
## Oppure un pezzo lungo quanto il colpo (una lama, un getto): sta sollevato
## da terra lungo la direzione, col lato largo verso la camera.
## Tutto sta in pool creati all'avvio: gli attivi occupano i primi posti degli
## array. I tempi sono secondi di gioco: in Focus rallenta tutto.

## Che cosa può volare. Lo stesso ordine del forno (tools/vfx_core.py).
## La luce degli effetti in corso è cambiata: per chi disegna figure che la
## devono prendere (orda, squadra). Sempre LIGHTS voci: spots = dove sta la luce
## (x, z del mondo) e fin dove arriva (0 = spenta); glows = il suo colore già
## moltiplicato per la forza del momento.
signal lights_changed(spots: PackedVector3Array, glows: PackedVector3Array)
## L'ultimo effetto in corso è finito (per chi li fa ripartire: l'anteprima della mira).
signal finished

enum Kind { SPARK, EMBER, FIRE, SMOKE, GRIT, STAR, DUST }

## Numeri per istanza nei buffer dei MultiMesh: 12 di posizione/forma, poi
## 4 di colore e 4 di dato extra (cose che volano e ombre) o solo 4 di dato
## extra (fogli).
const STRIDE: int = 20
const SHEET_STRIDE: int = 16
const FLAG_SMOKES: int = 1
const FLAG_SHADOW: int = 2
const FLAG_NO_BOUNCE: int = 4
## Nei fogli in corso: 1 = resta, 2 = segue il domatore, 4 = è un pezzo che
## vola, 8 = è un pezzo lungo quanto il colpo.
const LAYER_LASTS: int = 1
const LAYER_FOLLOWS: int = 2
const LAYER_FLIES: int = 4
const LAYER_SPANS: int = 8
const LAYER_MIRRORED: int = 16
const LAYER_BEHIND: int = 32
## Quanto più lontano dalla camera conta un foglio che sta dietro la figura del suo posto.
const BEHIND_BY: float = 0.6
## Un pezzo che vola sparisce a scacchi nell'ultima parte della sua vita.
const FLIER_FADE: float = 0.25
## A che passi va avanti advance(), in secondi.
const ADVANCE_STEP: float = 1.0 / 30.0
## Per scegliere quali cose che volano saltare in un effetto più sobrio, sparse lungo l'elenco.
const GOLDEN: float = 0.618034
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
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData
## Di quanto si alzano verso chi guarda i fogli stesi a terra, in gradi (0 =
## stesi del tutto). Serve al duello, dove la camera è quasi raso terra.
@export_range(0.0, 45.0, 1.0, "degrees") var flat_rise: float = 0.0
## In quante parti si divide un'ombra per lato, per piegarsi sul pendio.
const SHADOW_CUTS: int = 5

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
var _l_phase: PackedFloat32Array = PackedFloat32Array()  # sfasamento della parte che si ripete
var _l_offset: PackedVector2Array = PackedVector2Array()  # dove sta rispetto al centro dell'effetto
## Gli effetti che partono adesso sono visti allo specchio (i colpi del boss del duello, che
## arrivano da destra).
var _mirrored: bool = false
## Di quanto sono alzati da terra gli effetti che partono da qui in poi (vedi on_raised).
var _lifted: float = 0.0
var _l_flags: PackedByteArray = PackedByteArray()  # 1 = resta (usa inizio, giro, chiusura), 2 = segue il domatore
var _l_dir: PackedVector2Array = PackedVector2Array()  # verso dove guarda (fogli stesi a terra)
var _l_across: PackedFloat32Array = PackedFloat32Array()  # ingrandimento di traverso (in lungo è _l_scale)
# Solo per i pezzi che volano: altezza da terra, spinta, freno e larghezza dell'ombra in pixel.
var _l_lift: PackedFloat32Array = PackedFloat32Array()
var _l_vel: PackedVector3Array = PackedVector3Array()
var _l_drag: PackedFloat32Array = PackedFloat32Array()
var _l_shadow: PackedFloat32Array = PackedFloat32Array()
var _l_shown: PackedFloat32Array = PackedFloat32Array()  # quanto si vede (1 = tutto; sotto, diradato a scacchi)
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
var _p_shown: PackedFloat32Array = PackedFloat32Array()  # quanto si vede (1 = tutta; sotto, diradata a scacchi)
var _particles: int = 0
# Gli effetti in corso: quale, dove, quanto grande, di che colore, da quanto
# (sotto 0 = non ancora partito) e per quanto.
var _e_volume: Array[VfxVolume] = []
var _e_pos: PackedVector2Array = PackedVector2Array()
var _e_scale: PackedFloat32Array = PackedFloat32Array()
var _e_row: PackedInt32Array = PackedInt32Array()
var _e_age: PackedFloat32Array = PackedFloat32Array()
var _e_duration: PackedFloat32Array = PackedFloat32Array()
var _e_follow: PackedByteArray = PackedByteArray()
var _e_next: PackedFloat32Array = PackedFloat32Array()  # quando ripartono le cose che volano (-1 = mai)
var _e_dir: PackedVector2Array = PackedVector2Array()
var _e_across: PackedFloat32Array = PackedFloat32Array()
var _e_strength: PackedFloat32Array = PackedFloat32Array()
var _tamer_pos: Vector2 = Vector2.ZERO
# Le luci accese: dove, fin dove, colore, forza, da quanto e per quanto.
var _g_spot: PackedVector3Array = PackedVector3Array()
var _g_color: PackedVector3Array = PackedVector3Array()
var _g_strength: PackedFloat32Array = PackedFloat32Array()
var _g_age: PackedFloat32Array = PackedFloat32Array()
var _g_seconds: PackedFloat32Array = PackedFloat32Array()
var _g_spots_out: PackedVector3Array = PackedVector3Array()
var _g_glows_out: PackedVector3Array = PackedVector3Array()
# Una scena con gioco fermo (on_staged_changed).
var _staged: bool = false
var _g_lit: bool = false
var _effects: int = 0

var _particle_mesh: MultiMesh
var _particle_buffer: PackedFloat32Array = PackedFloat32Array()
var _shadow_mesh: MultiMesh
var _shadow_buffer: PackedFloat32Array = PackedFloat32Array()
# Quante ombre ha già scritto chi disegna i pezzi che volano (le altre vengono dopo).
var _flier_shadows: int = 0
# Quanto si vedono i fogli dell'effetto che si sta facendo partire (vedi play).
var _adding_shown: float = 1.0
# La forza degli effetti che partono da qui in poi (vedi on_strength_changed).
var _strength: float = 1.0
# Dentro advance(): si fanno i conti ma non si ridisegna né si avvisa delle luci.
var _quiet: bool = false
var _sim_speed: float = 1.0
# Da che parte guarda la camera: fogli in piedi e cose che volano la seguono.
var _view: Basis = Basis.IDENTITY
# Inclinazione e rotazione della camera (la rotazione solo nel Focus e nella
# raffica): gli sprite le seguono.
# Carica della raffica: se è in corso e dov'è il mostro che sta per lanciare.
var _windup: bool = false
var _windup_subject: Vector2 = Vector2.ZERO
var _view_tilt: float = 0.0
var _view_turn: float = 0.0



func _ready() -> void:
	if camera_config != null:
		on_camera_tilt_changed(camera_config.tilt_degrees)
	for volume: VfxVolume in config.volumes:
		for sheet: VfxSheet in [volume.ground, volume.body, volume.flier]:
			if sheet != null and not _sheet_of.has(sheet):
				_sheet_of[sheet] = _sheets.size()
				_sheets.append(sheet)
	_sheet_counts.resize(_sheets.size())
	for sheet: VfxSheet in _sheets:
		var material: ShaderMaterial = sheet.material(config.ramps, config.brightness)
		var multimesh: MultiMesh = _new_multimesh(material, config.layer_pool, false)
		if sheet.flat:
			TerrainData.bend_sheet(terrain, multimesh.mesh as QuadMesh, material)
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
	_l_phase.resize(_layer_capacity)
	_l_offset.resize(_layer_capacity)
	_l_flags.resize(_layer_capacity)
	_l_dir.resize(_layer_capacity)
	_l_across.resize(_layer_capacity)
	_l_lift.resize(_layer_capacity)
	_l_vel.resize(_layer_capacity)
	_l_drag.resize(_layer_capacity)
	_l_shadow.resize(_layer_capacity)
	_l_shown.resize(_layer_capacity)
	_e_volume.resize(config.effect_pool)
	_e_pos.resize(config.effect_pool)
	_e_scale.resize(config.effect_pool)
	_e_row.resize(config.effect_pool)
	_e_age.resize(config.effect_pool)
	_e_duration.resize(config.effect_pool)
	_e_follow.resize(config.effect_pool)
	_e_next.resize(config.effect_pool)
	_e_dir.resize(config.effect_pool)
	_e_across.resize(config.effect_pool)
	_e_strength.resize(config.effect_pool)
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
	_p_shown.resize(pool)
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
	if terrain != null:
		TerrainData.teach(terrain, flying)
		TerrainData.teach(terrain, shade)
		(_shadow_mesh.mesh as QuadMesh).subdivide_width = SHADOW_CUTS
	_shadow_buffer.resize(pool * STRIDE)


func _process(delta: float) -> void:
	_step(delta * _sim_speed)


## Manda avanti di "seconds" tutto quello che è in corso, subito. Serve
## all'anteprima della mira: quando il cursore si sposta l'effetto riparte nel
## posto nuovo dallo stesso punto dell'animazione.
func advance(seconds: float) -> void:
	_quiet = true
	var left: float = seconds
	while left > 0.0:
		var step: float = minf(left, ADVANCE_STEP)
		_step(step)
		left -= step
	_quiet = false


# Un passo di tutti gli effetti, lungo sim_delta secondi di gioco.
func _step(sim_delta: float) -> void:
	var had: bool = _effects > 0
	var e: int = 0
	while e < _effects:
		_e_age[e] += sim_delta
		if _e_age[e] >= _e_duration[e]:
			_effects -= 1
			_e_volume[e] = _e_volume[_effects]
			_e_pos[e] = _e_pos[_effects]
			_e_scale[e] = _e_scale[_effects]
			_e_row[e] = _e_row[_effects]
			_e_age[e] = _e_age[_effects]
			_e_duration[e] = _e_duration[_effects]
			_e_follow[e] = _e_follow[_effects]
			_e_next[e] = _e_next[_effects]
			_e_dir[e] = _e_dir[_effects]
			_e_across[e] = _e_across[_effects]
			_e_strength[e] = _e_strength[_effects]
			_e_volume[_effects] = null
			continue
		if _e_follow[e] == 1:
			_e_pos[e] = _tamer_pos
		# Un effetto che resta fa ripartire le sue cose che volano a ogni giro,
		# ma non proprio alla fine: devono avere il tempo di spegnersi.
		if _e_next[e] >= 0.0 and _e_age[e] >= _e_next[e]:
			var volume: VfxVolume = _e_volume[e]
			if _e_age[e] < _e_duration[e] - volume.repeat_seconds:
				_emit(volume, _e_pos[e], _e_scale[e], _e_across[e], _e_dir[e], _e_row[e], 0.0, _e_strength[e])
				if volume.flier != null:
					_adding_shown = _e_strength[e]
					_add_fliers(volume, _e_pos[e], _e_scale[e], _e_across[e], _e_dir[e], _e_row[e], 0.0, 0.0, 0)
			_e_next[e] += volume.repeat_seconds
		e += 1
	_update_lights(sim_delta)
	_update_layers(sim_delta, _view)
	_update_particles(sim_delta, _view)
	if had and _effects == 0:
		finished.emit()


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale trial_changed di CardScene: il fantasma disegna una mossa provata sul campo, più piano.
func on_trial_changed(_active: bool, _lasting: float, pace: float) -> void:
	_sim_speed = pace


## Da collegare al segnale tilt_changed della camera: la camera del gioco non
## ruota, cambia solo inclinazione, e tutto resta rivolto verso di lei.
func on_camera_tilt_changed(tilt_degrees: float) -> void:
	_view_tilt = tilt_degrees
	_set_view()

## Da collegare al segnale turn_changed della camera: nel Focus e nella raffica
## la camera gira a destra o sinistra, e gli sprite con lei.
func on_camera_turn_changed(turn_degrees: float) -> void:
	_view_turn = turn_degrees
	_set_view()


func _set_view() -> void:
	_view = CameraConfig.sprite_basis(_view_tilt, _view_turn)


## Da collegare al segnale mirror_changed di DuelStage: gli effetti che partono da qui in
## poi si vedono allo specchio.
func on_mirror_changed(mirrored: bool) -> void:
	_mirrored = mirrored


## Da collegare al segnale hits_raised di DuelStage: gli effetti che partono da qui in poi stanno
## più in alto (o più in basso) di così.
func on_raised(height: float) -> void:
	_lifted = height


## Da collegare al segnale volume_strength_changed di AttackEffects: quanta
## forza hanno gli effetti che partono da qui in poi (1 = piena). Sotto 1 sono
## più sobri: i fogli si diradano a scacchi, partono meno cose che volano
## (diradate anche loro) e fanno meno ombra e meno luce.
func on_strength_changed(strength: float) -> void:
	_strength = clampf(strength, 0.0, 1.0)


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


## Da collegare al segnale position_changed del domatore: per gli effetti che lo seguono.
func on_tamer_position_changed(tamer_position: Vector3) -> void:
	_tamer_pos = Vector2(tamer_position.x, tamer_position.z)


## Fa partire un effetto a volume nel punto "at" del terreno (x = X, y = Z del
## mondo), grande "size" unità (di solito il raggio dell'area colpita), con i
## colori dell'elemento più vicino a "color".
## seconds: per quanto resta (0 = dura quanto è disegnato). follow: segue il
## domatore. delay: parte dopo tanti secondi di gioco.
## direction: per coni e linee, verso dove va (da "at", la punta o l'inizio);
## "size" è allora la lunghezza. across: quanto è allargato di traverso
## rispetto a com'è disegnato (0 = quanto in lungo).
## La forza con cui parte è quella detta per ultima a on_strength_changed.
func play(volume: VfxVolume, at: Vector2, size: float, color: Color, seconds: float = 0.0, follow: bool = false, delay: float = 0.0, direction: Vector2 = Vector2.RIGHT, across: float = 0.0) -> void:
	if _effects >= config.effect_pool:
		return  # troppi insieme: questo si perde, non si crea niente di nuovo
	var scale: float = size / volume.radius
	if across <= 0.0:
		across = scale
	if _mirrored:
		direction = -direction
	var sideways: Vector2 = Vector2(-direction.y, direction.x)
	var row: int = config.ramps.row_of(color)
	var lasting: bool = seconds > 0.0
	var lasts: float = seconds
	var flags: int = (1 if lasting else 0) | (2 if follow else 0) | (LAYER_MIRRORED if _mirrored else 0)
	var strength: float = _strength
	_adding_shown = strength
	if volume.ground != null:
		lasts = maxf(lasts, _add_layer(volume.ground, at, Vector2.ZERO, scale, across, direction, row, seconds, delay, 0.0, flags))
	# Un'area che resta e si allarga sparge i suoi disegni, non li ingigantisce.
	var stature: float = _stature(scale, across) if not lasting else minf(_stature(scale, across), config.lasting_body_max)
	if volume.body_most > 0.0:
		stature = minf(stature, volume.body_most)
	if volume.body != null:
		if volume.body_spots.is_empty():
			lasts = maxf(lasts, _add_layer(volume.body, at, Vector2.ZERO, across, across, direction, row, seconds, delay, 0.0, flags))
		for k: int in volume.body_spots.size():
			var spot: Vector3 = volume.body_spots[k]
			var late: float = volume.body_delays[k] if k < volume.body_delays.size() else 0.0
			var phase: float = volume.body_phases[k] if k < volume.body_phases.size() else 0.0
			var offset: Vector2 = direction * (spot.x * scale) + sideways * (spot.y * across)
			lasts = maxf(lasts, _add_layer(volume.body, at, offset, stature * spot.z, stature * spot.z, direction, row, maxf(seconds - late, 0.0), delay + late, phase, flags | (LAYER_BEHIND if volume.body_behind else 0)))
	var repeats: bool = lasting and volume.repeat_seconds > 0.0
	if volume.flier != null and not repeats:
		lasts = maxf(lasts, _add_fliers(volume, at, scale, across, direction, row, seconds, delay, flags))
	if not repeats:
		lasts = maxf(lasts, _emit(volume, at, scale, across, direction, row, delay, strength))
	var e: int = _effects
	_effects += 1
	_e_volume[e] = volume
	_e_pos[e] = at
	_e_scale[e] = scale
	_e_row[e] = row
	_e_age[e] = -delay
	_e_duration[e] = lasts
	_e_follow[e] = 1 if follow else 0
	_e_next[e] = 0.0 if repeats else -1.0
	_e_dir[e] = direction
	_e_across[e] = across
	_e_strength[e] = strength
	if volume.light_strength > 0.0:
		_add_light(at, volume.light_reach * scale, config.ramps.ramps[row][LIGHT_STEP], volume, strength)


# Quanto si ingrandisce ciò che sta in piedi o vola: segue la larghezza, ma non
# oltre tallest_per_length volte la lunghezza. Un cono aperto dalla statistica Area
# è largo il triplo: le palle di fuoco no.
func _stature(scale: float, across: float) -> float:
	return minf(across, scale * config.tallest_per_length)


# Mette in corso un foglio (a terra o in piedi). Risponde per quanto dura.
func _add_layer(sheet: VfxSheet, at: Vector2, offset: Vector2, scale: float, across: float, direction: Vector2, row: int, seconds: float, delay: float, phase: float, flags: int) -> float:
	if not _sheet_of.has(sheet):
		push_warning("VolumeEffects: il foglio %s non è preparato: l'effetto va aggiunto a 'volumes' in data/config/volume_effects.tres." % sheet.resource_path)
		return 0.0
	if _layers >= _layer_capacity:
		return 0.0
	var l: int = _layers
	_layers += 1
	var duration: float = seconds if flags & 1 != 0 and seconds > 0.0 else sheet.seconds()
	_l_sheet[l] = _sheet_of[sheet]
	_l_pos[l] = at + offset
	_l_offset[l] = offset
	_l_scale[l] = scale
	_l_across[l] = across
	_l_dir[l] = direction
	_l_age[l] = -delay
	_l_duration[l] = duration
	_l_row[l] = row
	_l_phase[l] = phase
	_l_flags[l] = flags
	_l_lift[l] = _lifted
	_l_vel[l] = Vector3.ZERO
	_l_drag[l] = 0.0
	_l_shadow[l] = 0.0
	_l_shown[l] = _adding_shown
	return duration


# Fa partire i pezzi che volano di un effetto (foglie, folate, lame). Come per
# le cose che volano, le misure sono scritte per un effetto rivolto a destra e
# qui si girano; altezza e grandezza seguono l'ingrandimento di traverso.
# Un pezzo lungo quanto il colpo si allunga invece come la parte a terra, e
# resta quanto l'effetto. Risponde tra quanto finisce l'ultimo.
func _add_fliers(volume: VfxVolume, at: Vector2, scale: float, across: float, direction: Vector2, row: int, seconds: float, delay: float, flags: int) -> float:
	var lasts: float = 0.0
	var along: Vector3 = Vector3(direction.x, 0.0, direction.y) * scale
	var side: Vector3 = Vector3(-direction.y, 0.0, direction.x) * across
	var stature: float = _stature(scale, across)
	var up: Vector3 = Vector3.UP * stature
	for k: int in volume.flier_starts.size():
		var start: Vector3 = volume.flier_starts[k]
		var push: Vector3 = volume.flier_velocities[k]
		var from: Vector3 = along * start.x + up * start.y + side * start.z
		var size: float = volume.flier_sizes[k]
		var late: float = delay + volume.flier_delays[k]
		var duration: float = 0.0
		if volume.flier_spans:
			duration = _add_layer(volume.flier, at, Vector2(from.x, from.z), scale * size, across * size, direction, row, maxf(seconds - volume.flier_delays[k], 0.0), late,
					volume.flier_phases[k], flags | LAYER_FLIES | LAYER_SPANS)
		else:
			duration = _add_layer(volume.flier, at, Vector2(from.x, from.z), stature * size, stature * size, direction, row, volume.flier_lives[k], late,
					volume.flier_phases[k], LAYER_LASTS | LAYER_FLIES)
		if duration <= 0.0:
			continue
		var l: int = _layers - 1
		_l_lift[l] = from.y + _lifted
		_l_vel[l] = along * push.x + up * push.y + side * push.z
		_l_drag[l] = volume.flier_drag
		_l_shadow[l] = volume.flier_shadow
		lasts = maxf(lasts, volume.flier_delays[k] + duration)
	return lasts


# Fa partire le cose che volano di un effetto. Risponde tra quanto finiscono.
# Le loro misure sono scritte per un effetto rivolto a destra: x in lungo,
# z di traverso. Qui si girano nella direzione dell'effetto; altezza e
# grandezza seguono l'ingrandimento di traverso (un effetto più lungo non deve
# fare scintille più grosse).
# share: quante ne partono (1 = tutte); le altre si saltano, sempre le stesse,
# e quelle che partono si vedono diradate a scacchi della stessa quota.
func _emit(volume: VfxVolume, at: Vector2, scale: float, across: float, direction: Vector2, row: int, delay: float, share: float = 1.0) -> float:
	var lasts: float = 0.0
	var origin: Vector3 = Vector3(at.x, _lifted, at.y)
	var along: Vector3 = Vector3(direction.x, 0.0, direction.y) * scale
	var side: Vector3 = Vector3(-direction.y, 0.0, direction.x) * across
	var stature: float = _stature(scale, across)
	var up: Vector3 = Vector3.UP * stature
	for k: int in volume.kinds.size():
		if share < 1.0 and fposmod(k * GOLDEN, 1.0) >= share:
			continue
		if _particles >= config.particle_pool:
			break  # pool esaurito: il resto si perde, non si crea niente di nuovo
		var i: int = _particles
		_particles += 1
		_p_kind[i] = volume.kinds[k]
		var start: Vector3 = volume.starts[k]
		var push: Vector3 = volume.velocities[k]
		_p_pos[i] = origin + along * start.x + up * start.y + side * start.z
		_p_vel[i] = along * push.x + up * push.y + side * push.z
		_p_life[i] = volume.lives[k]
		_p_max[i] = volume.lives[k]
		_p_size[i] = volume.sizes[k]
		_p_pixel[i] = stature / PIXELS_PER_UNIT
		_p_look[i] = row + volume.ramps[k] * RAMP_SHIFT
		_p_step[i] = volume.steps[k]
		_p_flags[i] = volume.flags[k]
		_p_delay[i] = volume.delays[k] + delay
		_p_shown[i] = share
		# Una palla di fuoco che diventa fumo dura ancora un po' (vedi _update_particles).
		lasts = maxf(lasts, delay + volume.delays[k] + volume.lives[k] + (SMOKE_SECONDS_MAX if volume.flags[k] & FLAG_SMOKES != 0 else 0.0))
	return lasts


# Quale fotogramma mostrare. I fogli degli effetti che restano hanno un
# inizio, un pezzo che si ripete finché dura e una chiusura.
func _frame(sheet: VfxSheet, age: float, duration: float, phase: float, lasting: bool) -> float:
	var last: int = sheet.frame_count - 1
	if not lasting or sheet.loop_frames <= 0:
		return minf(floorf(age / duration * sheet.frame_count), last)
	var intro: float = sheet.intro_frames / sheet.fps
	var outro_frames: int = sheet.frame_count - sheet.intro_frames - sheet.loop_frames
	var outro: float = outro_frames / sheet.fps
	if duration < intro + outro:
		return minf(floorf(age / duration * sheet.frame_count), last)
	if age < intro:
		return floorf(age * sheet.fps)
	if age >= duration - outro:
		return minf(sheet.intro_frames + sheet.loop_frames + floorf((age - (duration - outro)) * sheet.fps), last)
	return sheet.intro_frames + fposmod(floorf((age - intro + phase) * sheet.fps), sheet.loop_frames)


# Accende la luce di un effetto: prende il posto libero o quello più vicino a spegnersi.
func _add_light(at: Vector2, reach: float, color: Color, volume: VfxVolume, strength: float) -> void:
	var slot: int = 0
	var least: float = INF
	for k: int in LIGHTS:
		var left: float = _g_seconds[k] - _g_age[k]
		if left < least:
			least = left
			slot = k
	_g_spot[slot] = Vector3(at.x, at.y, reach)
	_g_color[slot] = Vector3(color.r, color.g, color.b)
	_g_strength[slot] = volume.light_strength * strength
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
	if (any or _g_lit) and not _quiet and not _staged:
		lights_changed.emit(_g_spots_out, _g_glows_out)
	_g_lit = any


## Da collegare al segnale volume_ended di AttackEffects: quello che resta a
## terra in at sparisce al prossimo fotogramma.
func on_volume_ended(at: Vector2) -> void:
	for e: int in _effects:
		if _e_follow[e] == 0 and _e_pos[e].is_equal_approx(at):
			_e_duration[e] = minf(_e_duration[e], _e_age[e])
	for l: int in _layers:
		if _l_flags[l] & (LAYER_FOLLOWS | LAYER_FLIES) == 0 and (_l_pos[l] - _l_offset[l]).is_equal_approx(at):
			_l_duration[l] = minf(_l_duration[l], _l_age[l])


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
			_l_phase[l] = _l_phase[_layers]
			_l_offset[l] = _l_offset[_layers]
			_l_flags[l] = _l_flags[_layers]
			_l_dir[l] = _l_dir[_layers]
			_l_across[l] = _l_across[_layers]
			_l_lift[l] = _l_lift[_layers]
			_l_vel[l] = _l_vel[_layers]
			_l_drag[l] = _l_drag[_layers]
			_l_shadow[l] = _l_shadow[_layers]
			_l_shown[l] = _l_shown[_layers]
		else:
			if _l_flags[l] & LAYER_FOLLOWS != 0:
				_l_pos[l] = _tamer_pos + _l_offset[l]
			if _l_flags[l] & LAYER_FLIES != 0 and _l_age[l] >= 0.0:
				# Un pezzo che vola: va avanti frenando, senza mai toccare terra.
				var v: Vector3 = _l_vel[l] * maxf(1.0 - _l_drag[l] * sim_delta, 0.0)
				_l_vel[l] = v
				_l_pos[l] += Vector2(v.x, v.z) * sim_delta
				_l_lift[l] = maxf(_l_lift[l] + v.y * sim_delta, 0.0)
			l += 1
	# Un foglio in piedi conta come più vicino alla camera di quanto scende
	# sotto il suo punto d'appoggio, per non farsi tagliare dal terreno.
	var tilt_sin: float = clampf(view.z.y, MIN_TILT_SIN, 1.0)
	var nearer_per_unit: float = sqrt(1.0 - tilt_sin * tilt_sin) / tilt_sin
	_sheet_counts.fill(0)
	_flier_shadows = 0
	for k: int in _layers:
		if _l_age[k] < 0.0:
			continue  # non ancora partito
		if _hidden_at(_l_pos[k]):
			continue  # congelato vicino a chi sta per lanciare
		var s: int = _l_sheet[k]
		var slot: int = _sheet_counts[s]
		if slot >= config.layer_pool:
			continue
		_sheet_counts[s] = slot + 1
		var sheet: VfxSheet = _sheets[s]
		# In lungo e di traverso un foglio steso può essere ingrandito in modo diverso.
		var unit: float = _l_scale[k] / sheet.pixels_per_unit
		var unit_across: float = _l_across[k] / sheet.pixels_per_unit
		# Steso a terra: il lato lungo segue la direzione dell'effetto.
		var x_axis: Vector3 = Vector3(_l_dir[k].x, 0.0, _l_dir[k].y)
		var y_axis: Vector3 = Vector3(_l_dir[k].y, 0.0, -_l_dir[k].x)
		var z_axis: Vector3 = Vector3.UP
		var nearer: float = 0.0
		if sheet.flat and flat_rise > 0.0:
			var axes: Array[Vector3] = _raised(sheet, [x_axis, y_axis, z_axis], view, Vector2(sheet.frame_size.x * unit, sheet.frame_size.y * unit_across))
			x_axis = axes[0]
			y_axis = axes[1]
			z_axis = axes[2]
		if not sheet.flat:
			x_axis = -view.x if _l_flags[k] & LAYER_MIRRORED != 0 else view.x
			y_axis = view.y
			z_axis = view.z
			# Un foglio che resta tutto sopra terra sta al suo posto, mai più lontano.
			nearer = maxf(sheet.frame_size.y - sheet.origin.y, 0.0) * unit_across * nearer_per_unit
			if terrain != null:
				nearer = TerrainData.nearer(terrain, _l_pos[k], (sheet.frame_size.y - sheet.origin.y) * unit_across, view)
			if _l_flags[k] & LAYER_BEHIND != 0:
				nearer -= BEHIND_BY
		# La quota del terreno sotto il suo punto (i fogli stesi li alza lo shader).
		var ground: float = 0.0
		if terrain != null:
			ground = GroundShapes.HILL_LIFT if sheet.flat else terrain.height_at(_l_pos[k])
		var flies: bool = _l_flags[k] & LAYER_FLIES != 0
		var frame: float = 0.0
		var shown: float = _l_shown[k]
		if flies:
			# Steso lungo il verso in cui va (o lungo il colpo, se sta fermo), col
			# lato largo girato verso la camera e mai capovolto.
			var aim: Vector3 = _l_vel[k]
			if aim.length_squared() < 0.0001:
				aim = Vector3(_l_dir[k].x, 0.0, _l_dir[k].y)
			if terrain != null and _l_flags[k] & LAYER_SPANS != 0:
				# Lungo quanto il colpo: va dal terreno di qui a quello in fondo,
				# e se in mezzo c'è una gobba le passa sopra.
				var span: Vector2 = _l_dir[k] * (sheet.radius * _l_scale[k])
				var far: float = terrain.height_at(_l_pos[k] + span)
				aim = Vector3(span.x, far - ground, span.y)
				var hump: float = 0.0
				for part: float in [0.25, 0.5, 0.75]:
					hump = maxf(hump, terrain.height_at(_l_pos[k] + span * part) - lerpf(ground, far, part))
				ground += hump
			x_axis = aim.normalized()
			y_axis = view.z.cross(x_axis)
			y_axis = y_axis.normalized() if y_axis.length_squared() > 0.0001 else view.y
			if y_axis.dot(view.y) < 0.0:
				y_axis = -y_axis
			z_axis = view.z
			# Se la sua parte bassa finirebbe sotto il pavimento, conta come più vicino.
			var below: float = (sheet.frame_size.y - sheet.origin.y) * unit_across * y_axis.y - _l_lift[k]
			nearer = maxf(below, 0.0) / maxf(y_axis.y, MIN_TILT_SIN) * nearer_per_unit
			if terrain != null:
				nearer = TerrainData.nearer(terrain, _l_pos[k], maxf(below, 0.0) / maxf(y_axis.y, MIN_TILT_SIN), view)
			var faint: float = 1.0 - _l_lift[k] / config.shadow_height
			var on_ground: Vector2 = Vector2(x_axis.x, x_axis.z)
			if _l_flags[k] & LAYER_SPANS != 0:
				frame = _frame(sheet, _l_age[k], _l_duration[k], _l_phase[k], _l_flags[k] & LAYER_LASTS != 0)
				if _l_shadow[k] > 0.0 and faint > 0.0 and _flier_shadows < config.particle_pool:
					# L'ombra: una striscia a terra sotto tutta la sua lunghezza, che si dirada verso la fine.
					var reach: Vector2 = on_ground * (sheet.radius * _l_scale[k])
					_write_shadow(_flier_shadows, _l_pos[k].x + reach.x * 0.5, _l_pos[k].y + reach.y * 0.5, reach, Vector2(-on_ground.y, on_ground.x) * (_l_shadow[k] * unit_across),
							Vector2(sheet.radius * sheet.pixels_per_unit, _l_shadow[k]), SHADOW_DENSITY * faint * shown * minf((1.0 - _l_age[k] / _l_duration[k]) * 2.0, 1.0))
					_flier_shadows += 1
			else:
				frame = fposmod(floorf((_l_age[k] + _l_phase[k]) * sheet.fps), sheet.frame_count)
				shown *= minf((1.0 - _l_age[k] / _l_duration[k]) / FLIER_FADE, 1.0)
				if _l_shadow[k] > 0.0 and faint > 0.0 and _flier_shadows < config.particle_pool:
					var wide: float = _l_shadow[k] * unit_across
					_write_shadow(_flier_shadows, _l_pos[k].x, _l_pos[k].y, Vector2(wide, 0.0), Vector2(0.0, -wide), Vector2(_l_shadow[k], _l_shadow[k]), SHADOW_DENSITY * faint * shown)
					_flier_shadows += 1
		else:
			frame = _frame(sheet, _l_age[k], _l_duration[k], _l_phase[k], _l_flags[k] & LAYER_LASTS != 0)
		var center: Vector3 = Vector3(_l_pos[k].x, GroundShapes.HEIGHT + _l_lift[k] + ground, _l_pos[k].y) \
				+ x_axis * ((sheet.frame_size.x * 0.5 - sheet.origin.x) * unit) \
				+ y_axis * ((sheet.origin.y - sheet.frame_size.y * 0.5) * unit_across)
		var wide: float = sheet.frame_size.x * unit
		var tall: float = sheet.frame_size.y * unit_across
		if sheet.flat and not flies:
			center.y += GroundShapes.raised_center([x_axis, y_axis, z_axis], Vector2(wide, tall))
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
		buffer[b + 12] = frame
		buffer[b + 13] = float(_l_row[k])
		buffer[b + 14] = shown
		buffer[b + 15] = nearer
		_sheet_buffers[s] = buffer
	if _quiet:
		return
	for s: int in _sheets.size():
		_sheet_meshes[s].visible_instance_count = _sheet_counts[s]
		if _sheet_counts[s] > 0:
			_sheet_meshes[s].buffer = _sheet_buffers[s]


# Un foglio steso alzato verso chi guarda: uno tondo attorno all'orizzontale
# dello schermo, uno lungo quanto il colpo attorno a sé stesso.
func _raised(sheet: VfxSheet, axes: Array[Vector3], view: Basis, size: Vector2) -> Array[Vector3]:
	return GroundShapes.raised(axes, view, flat_rise, Vector3.ZERO if sheet.is_centered() else axes[0], (maxf(size.x, size.y) if sheet.is_centered() else size.y) * 0.5)


# Fa volare scintille, sassi, fuoco e fumo, e ne riscrive i riquadri e le ombre.
func _update_particles(sim_delta: float, view: Basis) -> void:
	var right: Vector3 = view.x
	var up: Vector3 = view.y
	var back: Vector3 = view.z
	var gravity: float = config.gravity * sim_delta
	var drawn: int = 0
	var shadows: int = _flier_shadows  # le prime sono quelle dei pezzi che volano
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
				_p_shown[i] = _p_shown[last]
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
		if _hidden_at(Vector2(p.x, p.z)):
			i += 1
			continue  # congelato vicino a chi sta per lanciare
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
		_particle_buffer[b + 15] = _p_shown[i]
		_particle_buffer[b + 16] = float(kind)
		_particle_buffer[b + 17] = float(_p_look[i])
		_particle_buffer[b + 18] = left
		_particle_buffer[b + 19] = float(_p_step[i])
		if _p_flags[i] & FLAG_SHADOW != 0 and p.y < config.shadow_height and shadows < config.particle_pool:
			# L'ombra: stesa a terra sotto di lei, più rada quanto più è in alto.
			var side: float = maxf(wide, SHADOW_MIN_PIXELS)
			_write_shadow(shadows, p.x, p.z, Vector2(side * pixel, 0.0), Vector2(0.0, -side * pixel), Vector2(side, side),
					SHADOW_DENSITY * (1.0 - maxf(p.y, 0.0) / config.shadow_height) * minf(1.0, left * 3.0))
			shadows += 1
		i += 1
	if _quiet:
		return
	_particle_mesh.visible_instance_count = drawn
	if drawn > 0:
		_particle_mesh.buffer = _particle_buffer
	_shadow_mesh.visible_instance_count = shadows
	if shadows > 0:
		_shadow_mesh.buffer = _shadow_buffer


# Scrive un'ombra a terra: un ovale con il centro in (x, z), lungo "long" e
# largo "wide" (unità del mondo, X e Z), fatto di "dims" pixel e fitto quanto
# dice "density" (0-1).
func _write_shadow(slot: int, x: float, z: float, long: Vector2, wide: Vector2, dims: Vector2, density: float) -> void:
	var s: int = slot * STRIDE
	_shadow_buffer[s] = long.x
	_shadow_buffer[s + 1] = wide.x
	_shadow_buffer[s + 2] = 0.0
	_shadow_buffer[s + 3] = x
	_shadow_buffer[s + 4] = 0.0
	_shadow_buffer[s + 5] = 0.0
	_shadow_buffer[s + 6] = 1.0
	_shadow_buffer[s + 7] = config.floor_height * 0.5
	_shadow_buffer[s + 8] = long.y
	_shadow_buffer[s + 9] = wide.y
	_shadow_buffer[s + 10] = 0.0
	_shadow_buffer[s + 11] = z
	_shadow_buffer[s + 12] = dims.x
	_shadow_buffer[s + 13] = dims.y
	_shadow_buffer[s + 14] = density
	_shadow_buffer[s + 15] = 1.0
	_shadow_buffer[s + 16] = 0.0
	_shadow_buffer[s + 17] = 0.0
	_shadow_buffer[s + 18] = 0.0
	_shadow_buffer[s + 19] = 0.0

## Da collegare al segnale windup_changed del sistema Tempo: durante la carica
## di un colpo della raffica gli effetti vicini a chi sta per lanciare si
## nascondono (sono congelati a metà e lo coprirebbero).
func on_windup_changed(active: bool) -> void:
	_windup = active


## Da collegare al segnale shot_framed della camera: durante la carica dice
## dov'è il mostro che sta per lanciare (un punto solo).
func on_shot_framed(points: PackedVector2Array, _pad: float) -> void:
	if points.size() == 1:
		_windup_subject = points[0]


# Se un effetto in quel punto va nascosto adesso (carica della raffica).
func _hidden_at(at: Vector2) -> bool:
	return _windup and config.windup_clear_radius > 0.0 and at.distance_squared_to(_windup_subject) < config.windup_clear_radius * config.windup_clear_radius


## Da collegare al segnale staged_changed di ZonesEntrance: nelle scene del boss il gioco è fermo e quello che
## era in aria resterebbe appeso davanti alla telecamera.
func on_staged_changed(active: bool) -> void:
	visible = not active
	_staged = active
	# A gioco fermo una luce accesa non si spegnerebbe più, e coprirebbe quella della scena.
	if active and _g_lit and not _quiet:
		_g_spots_out.fill(Vector3.ZERO)
		_g_glows_out.fill(Vector3.ZERO)
		lights_changed.emit(_g_spots_out, _g_glows_out)
