class_name CameraRig
extends Camera3D
## La camera. Non ruota mai in orizzontale. Ha tre inquadrature:
## - classica: segue il domatore dall'alto;
## - Focus: si avvicina e si abbassa sul mostro scelto nella ruota (lasciando
##   la destra alla ruota); mentre si mira si allontana quanto basta per far
##   vedere la gittata;
## - raffica: alla chiusura del Focus segue i colpi uno alla volta (deciso da
##   Davide il 2026-12-04): inquadra il mostro che lancia e la sua area, resta
##   un attimo sul colpo partito, poi scivola sul prossimo; dopo l'ultimo
##   colpo torna classica.
## I passaggi girano a tempo reale (non rallentano col Focus). Quando
## l'inclinazione cambia lo dice a tutti quelli che disegnano sprite, perché
## li tengano rivolti alla camera.
## I numeri sono in data/config/camera.tres.

## Gli angoli del terreno inquadrato, relativi al punto guardato (x = X, y = Z),
## in ordine: alto-sinistra, alto-destra, basso-destra, basso-sinistra.
## È sempre la vista classica: l'orda la usa per far nascere i nemici fuori
## dallo schermo, e non deve farli nascere vicino quando la camera si avvicina.
signal ground_view_changed(corners: PackedVector2Array)
## L'inclinazione della camera è cambiata (gradi verso il basso).
signal tilt_changed(tilt_degrees: float)
## L'inquadratura è cambiata (Mode: classica, Focus, raffica).
signal view_mode_changed(mode: int)
## Nella raffica, il colpo che la camera inquadra adesso: i suoi punti (dove
## colpisce e il mostro che lancia) e quanto spazio occupa l'area attorno;
## vuoto quando la raffica è finita. Per scurire il resto (2026-12-04).
signal shot_framed(points: PackedVector2Array, pad: float)

enum Mode { CLASSIC, FOCUS, BURST }

## Sotto queste differenze il passaggio si considera finito.
const SNAP_DISTANCE: float = 0.001
const SNAP_DEGREES: float = 0.01
## Passo con cui si cerca la distanza giusta per inquadrare un'area.
const FIT_STEP: float = 0.25

@export var config: CameraConfig

var _mode: Mode = Mode.CLASSIC
var _tamer: Vector2 = Vector2.ZERO
# Inquadratura attuale: dove guarda rispetto al domatore, inclinazione, distanza.
var _offset: Vector2 = Vector2.ZERO
var _tilt: float = 0.0
var _distance: float = 0.0
var _sent_tilt: float = -1.0

# Focus: il mostro in risalto e quanto terreno serve vedergli attorno.
var _spotlight: int = -1
var _reach: float = 0.0
var _monster_positions: PackedVector2Array = PackedVector2Array()
# Coda: per ogni tecnica confermata, i punti da inquadrare nella raffica.
var _techniques: Array[TechniqueData] = []
var _queued: Dictionary = {}  # slot -> PackedVector2Array (mostro, a, b)
var _queue_size: int = 0
var _queue_order: PackedInt32Array = PackedInt32Array()  # la coda, in ordine
# Raffica, un colpo alla volta (Davide, 2026-12-04): i colpi fotografati alla
# chiusura del Focus, nell'ordine in cui partono, con i punti da inquadrare
# (mostro e area) e lo spazio attorno; quello inquadrato adesso; quanto resta
# sul colpo appena partito prima di passare al prossimo.
var _shots: PackedInt32Array = PackedInt32Array()
var _shot_points: Array[PackedVector2Array] = []
var _shot_pads: PackedFloat32Array = PackedFloat32Array()
var _shot_index: int = 0
var _shot_left: float = 0.0
var _framed_index: int = -1
var _owner_slots: PackedInt32Array = PackedInt32Array()  # di chi è ogni tecnica  # l'ultimo colpo annunciato con shot_framed
var _hold_left: float = 0.0
# Colpi della raffica (2026-12-04): scatto in avanti (quota della distanza,
# che torna a zero da sola) e scossa (unità, per i secondi che restano).
var _punch: float = 0.0
var _shake: float = 0.0
var _shake_left: float = 0.0
var _shake_time: float = 0.0
var _queue_left: int = 0  # colpi ancora in coda, per riconoscere l'ultimo
# Dopo il colpo finale la camera torna alla vista classica con calma.
var _returning: bool = false


func _ready() -> void:
	fov = config.fov_degrees
	_tilt = config.tilt_degrees
	_distance = config.distance
	get_viewport().size_changed.connect(_emit_ground_view)
	_emit_ground_view()
	_apply()


func _process(delta: float) -> void:
	if _mode == Mode.BURST:
		# Dopo un attimo sul colpo appena partito, si va dal prossimo che lancerà.
		if _shot_left > 0.0:
			_shot_left -= delta
			if _shot_left <= 0.0 and _shot_index + 1 < _shots.size():
				_shot_index += 1
		if _queue_size == 0 and _shot_left <= 0.0:
			_hold_left -= delta
			if _hold_left <= 0.0:
				_set_mode(Mode.CLASSIC)
		_emit_shot_framed()
	var target: Array = _target()
	var target_offset: Vector2 = target[0]
	var target_tilt: float = target[1]
	var target_distance: float = target[2]
	_punch = move_toward(_punch, 0.0, delta * config.punch_recovery)
	_shake_time += delta
	if _shake_left > 0.0:
		_shake_left = maxf(_shake_left - delta, 0.0)
	var speed: float = config.return_speed if _returning else config.transition_speed
	var share: float = 1.0 - exp(-speed * delta)
	_offset = _offset.lerp(target_offset, share)
	_tilt = lerpf(_tilt, target_tilt, share)
	_distance = lerpf(_distance, target_distance, share)
	if _offset.distance_to(target_offset) < SNAP_DISTANCE:
		_offset = target_offset
	if absf(_tilt - target_tilt) < SNAP_DEGREES:
		_tilt = target_tilt
	if absf(_distance - target_distance) < SNAP_DISTANCE:
		_distance = target_distance
	if _returning and _offset == target_offset and _distance == target_distance and _tilt == target_tilt:
		_returning = false
	_apply()


## Da collegare al segnale position_changed del domatore.
func follow_target(target_position: Vector3) -> void:
	_tamer = Vector2(target_position.x, target_position.z)
	_apply()


## Da collegare al segnale spotlight_changed della ruota: il mostro da
## mettere in risalto (-1 = nessuno) e quanto terreno serve vedergli attorno.
func on_spotlight_changed(monster: int, reach: float) -> void:
	_spotlight = monster
	_reach = reach
	if _mode == Mode.BURST:
		return
	_set_mode(Mode.FOCUS if monster != -1 else Mode.CLASSIC)


## Da collegare al segnale monster_positions_changed della squadra.
func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_monster_positions = positions


## Da collegare al segnale techniques_ready della squadra.
func on_techniques_ready(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


## Da collegare al segnale technique_confirmed della mira: si ricorda dove
## colpirà, per inquadrarlo nella raffica.
func on_technique_confirmed(slot: int, a: Vector2, b: Vector2) -> void:
	var points: PackedVector2Array = PackedVector2Array([a, b])
	# Una tecnica senza mira (scudo, cura...) non ha punti: si inquadra il
	# domatore, attorno a cui succede.
	if slot < _techniques.size() and _techniques[slot].shape == TechniqueData.Shape.NO_AIM:
		points = PackedVector2Array([_tamer])
	# Il mostro che lancia è quello della tecnica (non quello in risalto: alla
	# conferma la lista è già passata al mostro dopo).
	if slot < _owner_slots.size() and _owner_slots[slot] < _monster_positions.size():
		points.append(_monster_positions[_owner_slots[slot]])
	_queued[slot] = points


## Da collegare al segnale technique_queue_changed della squadra.
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	_queue_size = slots.size()
	_queue_left = slots.size()
	if _mode != Mode.BURST:
		_queue_order = slots.duplicate()
	for slot: int in _queued.keys():
		if not slots.has(slot):
			_queued.erase(slot)
	if _mode == Mode.BURST and _queue_size == 0:
		_hold_left = config.burst_hold_seconds


## Da collegare al segnale focus_changed del sistema Tempo: alla chiusura,
## se c'è una coda, si passa alla raffica.
func on_focus_changed(active: bool) -> void:
	if active:
		return
	if _queued.is_empty():
		_set_mode(Mode.CLASSIC)
		return
	_set_mode(Mode.BURST)
	_shots = PackedInt32Array()
	_shot_points.clear()
	_shot_pads = PackedFloat32Array()
	for slot: int in _queue_order:
		if not _queued.has(slot):
			continue
		_shots.append(slot)
		_shot_points.append(_queued[slot])
		_shot_pads.append(_area_size(slot))
	_shot_index = 0
	_shot_left = 0.0
	_hold_left = config.burst_hold_seconds
	_framed_index = -1
	_emit_shot_framed()


## Da collegare al segnale technique_launched della squadra: nella raffica la
## camera resta un attimo sul colpo appena partito, poi passa al prossimo.
func on_technique_launched(slot: int, _technique: TechniqueData, _origin: Vector2, _a: Vector2, _b: Vector2) -> void:
	if _mode != Mode.BURST:
		return
	var index: int = _shots.find(slot)
	if index == -1:
		return
	_shot_index = index
	_shot_left = config.shot_hold_seconds
	# Scatto in avanti e scossa; l'ultimo colpo (coda vuota) li ha più forti.
	var finale: bool = _queue_left == 0
	_punch = config.finale_punch if finale else config.punch
	_shake = config.finale_shake if finale else config.shake
	_shake_left = config.shake_seconds * (2.0 if finale else 1.0)
	if finale:
		_shot_left = config.finale_hold_seconds


## Da collegare al segnale enemies_knocked_down dell'orda: nella raffica più
## nemici a terra, più forte la scossa.
func on_enemies_knocked_down(count: int) -> void:
	if _mode != Mode.BURST or _shake_left <= 0.0:
		return
	_shake = minf(_shake + count * config.shake_per_knockdown, config.shake_max)


## L'inquadratura in cui si trova adesso (per le scene di prova).
func mode() -> Mode:
	return _mode


# --- Inquadrature -----------------------------------------------------------

# [dove guarda rispetto al domatore, inclinazione, distanza] per il modo attuale.
func _target() -> Array:
	match _mode:
		Mode.FOCUS:
			if _spotlight >= 0 and _spotlight < _monster_positions.size():
				var subject: Vector2 = _monster_positions[_spotlight]
				if _reach > 0.0:
					var pad: float = _reach + config.aim_margin
					var framed: Array = _frame(PackedVector2Array([subject]), pad, config.aim_tilt_degrees, config.focus_distance, config.aim_max_distance)
					return [framed[0] - _tamer, config.aim_tilt_degrees, framed[1]]
				# Il mostro a sinistra, la ruota a destra: si guarda un po' più a destra.
				var width: float = 2.0 * config.focus_distance * tan(deg_to_rad(config.fov_degrees) * 0.5) * _aspect()
				var look: Vector2 = subject + Vector2.RIGHT * width * (0.5 - config.focus_subject_screen_x)
				return [look - _tamer, config.focus_tilt_degrees, config.focus_distance]
		Mode.BURST:
			# Un colpo alla volta: il mostro che lancia e la sua area.
			if _shot_index < _shot_points.size():
				var framed: Array = _frame(_shot_points[_shot_index], _shot_pads[_shot_index] + config.burst_margin, config.burst_tilt_degrees, config.focus_distance, config.burst_max_distance)
				return [framed[0] - _tamer, config.burst_tilt_degrees, framed[1]]
	return [Vector2.ZERO, config.tilt_degrees, config.distance]


# La distanza più corta (tra min e max) da cui, con quell'inclinazione, si
# vedono tutti i punti con pad unità di spazio attorno, e dove guardare
# perché stiano al centro: [punto guardato, distanza].
func _frame(points: PackedVector2Array, pad: float, tilt: float, min_distance: float, max_distance: float) -> Array:
	var low: Vector2 = points[0]
	var high: Vector2 = points[0]
	for p: Vector2 in points:
		low = low.min(p)
		high = high.max(p)
	low -= Vector2.ONE * pad
	high += Vector2.ONE * pad
	var middle_x: float = (low.x + high.x) * 0.5
	var aspect: float = _aspect()
	var dist: float = min_distance
	while true:
		# Il terreno visto è un trapezio: stretto in basso (vicino), largo in alto.
		# Si conta solo lo schermo tra le bande nere.
		var far: Vector2 = config.ground_point_for(Vector2(1.0, config.band_screen_top), aspect, tilt, dist)
		var near: Vector2 = config.ground_point_for(Vector2(1.0, 1.0 - config.band_screen_bottom), aspect, tilt, dist)
		# Il riquadro sta al centro, in profondità, del terreno visto.
		var look_z: float = (low.y + high.y) * 0.5 - (far.y + near.y) * 0.5
		var depth_fits: bool = high.y - low.y <= near.y - far.y
		# Larghezza del terreno visto alla riga più vicina del riquadro.
		var row: float = clampf((high.y - look_z - far.y) / maxf(near.y - far.y, 0.001), 0.0, 1.0)
		var half_width: float = lerpf(far.x, near.x, row)
		var width_fits: bool = (high.x - low.x) * 0.5 <= half_width
		if (depth_fits and width_fits) or dist >= max_distance:
			return [Vector2(middle_x, look_z), minf(dist, max_distance)]
		dist += FIT_STEP
	return [Vector2(middle_x, (low.y + high.y) * 0.5), max_distance]


# Quanto è grande l'area di una tecnica attorno ai suoi punti.
func _area_size(slot: int) -> float:
	if slot >= _techniques.size():
		return 0.0
	var technique: TechniqueData = _techniques[slot]
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			return technique.radius
		TechniqueData.Shape.LINE:
			return technique.width * 0.5
	return 0.0


# Annuncia il colpo inquadrato, quando cambia.
func _emit_shot_framed() -> void:
	if _mode != Mode.BURST or _shot_index == _framed_index or _shot_index >= _shot_points.size():
		return
	_framed_index = _shot_index
	shot_framed.emit(_shot_points[_shot_index], _shot_pads[_shot_index])


func _aspect() -> float:
	var size: Vector2 = get_viewport().get_visible_rect().size
	return size.x / maxf(size.y, 1.0)


func _set_mode(mode: Mode) -> void:
	if mode == _mode:
		return
	if mode != Mode.BURST and _framed_index != -1:
		_framed_index = -1
		shot_framed.emit(PackedVector2Array(), 0.0)
	_returning = _mode == Mode.BURST and mode == Mode.CLASSIC
	_mode = mode
	view_mode_changed.emit(mode)


func _apply() -> void:
	var look: Vector3 = Vector3(_tamer.x + _offset.x, 0.0, _tamer.y + _offset.y)
	# La scossa: un tremolio che si spegne, in due direzioni a velocità diverse.
	if _shake_left > 0.0:
		var fade: float = _shake_left / maxf(config.shake_seconds, 0.001)
		var amount: float = _shake * minf(fade, 1.0)
		look += Vector3(sin(_shake_time * 61.0), 0.0, cos(_shake_time * 47.0)) * amount
	global_position = look + CameraConfig.eye_offset_for(_tilt, _distance * (1.0 - _punch))
	rotation_degrees = Vector3(-_tilt, 0.0, 0.0)
	if absf(_tilt - _sent_tilt) >= SNAP_DEGREES * 0.5:
		_sent_tilt = _tilt
		tilt_changed.emit(_tilt)


# La vista classica: la camera non ruota e resta alla stessa altezza, quindi il
# terreno inquadrato ha sempre la stessa forma e si sposta col domatore.
func _emit_ground_view() -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size
	var aspect: float = size.x / size.y
	ground_view_changed.emit(PackedVector2Array([
		config.ground_point(Vector2(0.0, 0.0), aspect),
		config.ground_point(Vector2(1.0, 0.0), aspect),
		config.ground_point(Vector2(1.0, 1.0), aspect),
		config.ground_point(Vector2(0.0, 1.0), aspect),
	]))
