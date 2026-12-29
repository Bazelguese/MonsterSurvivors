class_name BardMotion
extends RefCounted
## Come si muove la Bardatura (un pezzo di BardModel): sceglie e mescola i movimenti del forno
## (tools/bard_moves.py) e ci mette sopra quello che dipende dal momento: il muso che gira prima del corpo, la coda che
## resta indietro, lo strappo di chi parte, il tremito di chi è colpito.
## I passi vanno con la strada fatta davvero: è così che gli zoccoli non pattinano. Numeri: BardModelConfig.

const TROT: StringName = &"trot"
const CANTER: StringName = &"canter"
const GALLOP: StringName = &"gallop"
const STAND: StringName = &"stand"
const PAW: StringName = &"paw"
const SHAKE: StringName = &"shake"
const BRAKE: StringName = &"brake"
const SHY: StringName = &"shy"
## Come sta ferma quando i finimenti sono vuoti.
const HOLLOW: StringName = &"hollow"
## Non è un movimento: sono i passi, mescolati secondo la velocità.
const RUN: StringName = &"run"
const NECK: PackedStringArray = ["neck0", "neck1", "neck2", "head"]
const TAIL: PackedStringArray = ["tail0", "tail1", "tail2", "tail3"]
const HAIR: PackedStringArray = ["mane2", "mane1", "mane0", "crown"]
const SHAKEN: PackedStringArray = ["neck0", "neck1", "neck2", "head", "earL", "earR", "FLa", "FRa", "BLa", "BRa"]

var config: BardModelConfig
## Come sta quando non fa niente: STAND, o HOLLOW se dentro non c'è nessuno.
var still: StringName = STAND

var _skeleton: Skeleton3D
var _clips: Dictionary[StringName, Animation] = {}
# Per ogni movimento e ogni osso: quale traccia dice com'è girato e quale dov'è (-1 = nessuna).
var _turn_tracks: Dictionary[StringName, PackedInt32Array] = {}
var _place_tracks: Dictionary[StringName, PackedInt32Array] = {}
var _turns: Array[Quaternion] = []
var _places: PackedVector3Array = PackedVector3Array()
var _old_turns: Array[Quaternion] = []
var _old_places: PackedVector3Array = PackedVector3Array()
var _bones: Dictionary[String, int] = {}
var _state: StringName = STAND
var _at: float = 0.0
var _phase: float = 0.0
var _speed: float = 0.0
var _ran_for: float = 0.0
var _rested_for: float = 0.0
var _next_gesture: float = INF
# Quanto è già al galoppo invece che al trotto, e quanto manca a lasciare la posa di prima.
var _lope: float = 1.0
var _fade: float = 0.0
var _fade_seconds: float = 0.0
var _rear: float = 0.0
var _rear_speed: float = 0.0
var _look: float = 0.0
var _swing: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _shiver: float = 0.0
var _clock: float = 0.0


func setup(skeleton: Skeleton3D, player: AnimationPlayer, new_config: BardModelConfig) -> void:
	_skeleton = skeleton
	config = new_config
	var count: int = skeleton.get_bone_count()
	for bone: int in count:
		_bones[skeleton.get_bone_name(bone)] = bone
		_turns.append(Quaternion.IDENTITY)
		_places.append(skeleton.get_bone_rest(bone).origin)
	for id: StringName in player.get_animation_list():
		var clip: Animation = player.get_animation(id)
		_clips[id] = clip
		var turns: PackedInt32Array = PackedInt32Array()
		var places: PackedInt32Array = PackedInt32Array()
		turns.resize(count)
		turns.fill(-1)
		places.resize(count)
		places.fill(-1)
		for track: int in clip.get_track_count():
			var bone: int = _bones.get(String(clip.track_get_path(track).get_concatenated_subnames()), -1)
			if bone < 0:
				continue
			if clip.track_get_type(track) == Animation.TYPE_ROTATION_3D:
				turns[bone] = track
			elif clip.track_get_type(track) == Animation.TYPE_POSITION_3D:
				places[bone] = track
		_turn_tracks[id] = turns
		_place_tracks[id] = places
	_wait_gesture()


## Un passo del tempo del gioco. speed = quanto va svelta davvero; turned = di quanto è girata in questo passo (radianti);
## ahead = di quanto le manca per guardare dove sta andando.
func advance(step: float, speed: float, turned: float, ahead: float) -> void:
	_clock += step
	_decide(step, speed)
	_at += step
	if _state == RUN:
		_phase = fposmod(_phase + speed * step / stride(speed), 1.0)
		_lope = move_toward(_lope, 1.0 if speed > config.trot_most else 0.0, step / config.gait_seconds)
	_sample()
	if _fade > 0.0:
		_fade = maxf(_fade - step, 0.0)
		var left: float = smoothstep(0.0, 1.0, _fade / _fade_seconds)
		for bone: int in _turns.size():
			_turns[bone] = _turns[bone].slerp(_old_turns[bone], left)
			_places[bone] = _places[bone].lerp(_old_places[bone], left)
	_feel(step, turned, ahead)
	_put()


## Quanto è lungo un giro del passo a questa velocità.
func stride(speed: float) -> float:
	return lerpf(config.trot_stride, lerpf(config.canter_stride, config.gallop_stride, _stretch(speed)), _lope)


## A che punto è il giro (0-1), o -1 se non corre: ci va dietro chi sta in sella.
func beat() -> float:
	return _phase if _state == RUN else -1.0


## Se corre al galoppo (se no trotta).
func is_loping() -> bool:
	return _lope > 0.5


func state() -> StringName:
	return _state


## Colpita: da ferma fa lo scarto, in corsa trema e basta.
func flinch() -> void:
	_shiver = 1.0
	if _state != RUN and still == STAND:
		play(SHY, config.shy_blend)


## Un gesto da ferma, subito.
func play(movement: StringName, blend: float) -> void:
	_old_turns = _turns.duplicate()
	_old_places = _places.duplicate()
	_fade = blend
	_fade_seconds = maxf(blend, 0.001)
	_state = movement
	_at = 0.0


## Dentro c'è qualcuno, o no: cambia come sta ferma. blend = in quanto ci arriva.
func settle(rests_as: StringName, blend: float) -> void:
	var was: StringName = still
	still = rests_as
	if _state == was and was != still:
		play(still, blend)
		_wait_gesture()


## Prende la posa di un'altra, a che punto è compreso: due modelli che si separano partono uguali.
func copy_from(other: BardMotion) -> void:
	_turns = other._turns.duplicate()
	_places = other._places.duplicate()
	_old_turns = other._old_turns.duplicate()
	_old_places = other._old_places.duplicate()
	_swing = other._swing.duplicate()
	for id: StringName in [&"still", &"_state", &"_at", &"_phase", &"_speed", &"_ran_for", &"_rested_for", &"_next_gesture", &"_lope", &"_fade", &"_fade_seconds", &"_rear", &"_rear_speed", &"_look", &"_shiver", &"_clock"] as Array[StringName]:
		set(id, other.get(id))
	_put()


## Una posa ferma, per foto e prove: share = a che punto del movimento.
func hold(movement: StringName, share: float) -> void:
	_fade = 0.0
	_state = movement
	_at = share * _clips[movement].length
	_look = 0.0
	_rear = 0.0
	_shiver = 0.0
	_swing.fill(0.0)
	_take(movement, _at)
	_put()


func _decide(step: float, speed: float) -> void:
	var was: float = _speed
	_speed = speed
	var runs: bool = speed > config.still_speed
	if runs:
		_ran_for += step
		_rested_for = 0.0
		if _state != RUN:
			play(RUN, config.start_blend)
			# Parte spingendo con le zampe dietro.
			_phase = config.start_phase
			_lope = 1.0 if speed > config.trot_most else 0.0
			_rear_speed += config.rear_push * clampf((speed - was) / config.gallop_speed, 0.0, 1.0)
		return
	if _state == RUN:
		if _ran_for >= config.brake_after:
			play(BRAKE, config.brake_blend)
		else:
			play(still, config.stand_blend)
		_ran_for = 0.0
		_wait_gesture()
	elif _state != still:
		if _at >= _clips[_state].length - config.stand_blend:
			play(still, config.stand_blend)
			_wait_gesture()
	elif still == STAND:
		_rested_for += step
		if _rested_for >= _next_gesture:
			play(PAW if randf() < 0.5 else SHAKE, config.stand_blend)


func _wait_gesture() -> void:
	_rested_for = 0.0
	_next_gesture = randf_range(config.gesture_after.x, config.gesture_after.y) if config.gesture_after.y > 0.0 else INF


func _stretch(speed: float) -> float:
	return clampf((speed - config.canter_speed) / (config.gallop_speed - config.canter_speed), 0.0, 1.0)


func _sample() -> void:
	if _state != RUN:
		var clip: Animation = _clips[_state]
		_take(_state, fmod(_at, clip.length) if _state in [STAND, HOLLOW] else minf(_at, clip.length))
		return
	_take(CANTER, _phase)
	var more: float = _stretch(_speed)
	if more > 0.0:
		_mix(GALLOP, _phase, more)
	if _lope < 1.0:
		_mix(TROT, _phase, 1.0 - smoothstep(0.0, 1.0, _lope))


func _take(movement: StringName, at: float) -> void:
	var clip: Animation = _clips[movement]
	var turns: PackedInt32Array = _turn_tracks[movement]
	var places: PackedInt32Array = _place_tracks[movement]
	for bone: int in _turns.size():
		_turns[bone] = clip.rotation_track_interpolate(turns[bone], at) if turns[bone] >= 0 else Quaternion.IDENTITY
		_places[bone] = clip.position_track_interpolate(places[bone], at) if places[bone] >= 0 else _skeleton.get_bone_rest(bone).origin


func _mix(movement: StringName, at: float, share: float) -> void:
	var clip: Animation = _clips[movement]
	var turns: PackedInt32Array = _turn_tracks[movement]
	var places: PackedInt32Array = _place_tracks[movement]
	for bone: int in _turns.size():
		if turns[bone] >= 0:
			_turns[bone] = _turns[bone].slerp(clip.rotation_track_interpolate(turns[bone], at), share)
		if places[bone] >= 0:
			_places[bone] = _places[bone].lerp(clip.position_track_interpolate(places[bone], at), share)


# Quello che non è scritto nei movimenti.
func _feel(step: float, turned: float, ahead: float) -> void:
	# Chi parte si impenna appena, poi ricade.
	_rear_speed += (-_rear * config.rear_spring - _rear_speed * config.rear_brake) * step
	_rear = maxf(_rear + _rear_speed * step, 0.0)
	_add("hips", Vector3(-_rear, 0.0, 0.0))
	# Il muso va per primo dove si sta andando.
	var most: float = config.look_most
	_look = lerpf(_look, clampf(rad_to_deg(ahead) + rad_to_deg(turned / step) * config.look_ahead, -most, most), 1.0 - exp(-config.look_speed * step))
	for k: int in NECK.size():
		_add(NECK[k], Vector3(0.0, _look * [0.30, 0.26, 0.20, 0.24][k], 0.0))
	# La coda resta dov'era: ogni pezzo segue quello prima un attimo dopo.
	var pull: float = clampf(-rad_to_deg(turned / step) * config.tail_lag, -config.tail_most, config.tail_most)
	for k: int in TAIL.size():
		_swing[k] = lerpf(_swing[k], pull if k == 0 else _swing[k - 1] * 1.15, 1.0 - exp(-config.tail_speed * step))
		_add(TAIL[k], Vector3(0.0, _swing[k] * 0.5, 0.0))
	for k: int in HAIR.size():
		_add(HAIR[k], Vector3(0.0, _swing[1] * 0.35, 0.0))
	if _shiver > 0.0:
		_shiver = maxf(_shiver - step / config.shiver_seconds, 0.0)
		for k: int in SHAKEN.size():
			var much: float = config.shiver_degrees * _shiver * _shiver * (2.0 if k in [3, 4, 5] else 1.0)
			_add(SHAKEN[k], Vector3(sin(_clock * 71.0 + k * 2.4), 0.6 * sin(_clock * 83.0 + k * 1.7), sin(_clock * 97.0 + k * 3.1)) * much)


func _add(id: String, degrees: Vector3) -> void:
	var bone: int = _bones[id]
	_turns[bone] = _turns[bone] * Quaternion.from_euler(degrees * (PI / 180.0))


func _put() -> void:
	for bone: int in _turns.size():
		_skeleton.set_bone_pose_rotation(bone, _turns[bone])
		_skeleton.set_bone_pose_position(bone, _places[bone])
