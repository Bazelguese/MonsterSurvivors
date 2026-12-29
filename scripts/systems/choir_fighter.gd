class_name ChoirFighter
extends BossModel
## Il Coro nel duello: il suo corpo (ChoirModel) comandato come ogni altro boss, con gli stessi nomi e gli
## stessi tempi di BossModel. Non ha mani: dove gli altri portano il pugno, lui porta le sue facce. A metà
## vita la stoffa cade, e da lì è il volto grande fino alla fine.
## Numeri: data/config/choir_fighter.tres e choir_fighter_own.tres.

@export var fighter: ChoirFighterConfig

## eyes_out quando sono spenti tutti (come in BossModel).
const EYES_ALL: float = 9.0
const REST: StringName = &""
const LOOM_MOVE: StringName = &"loom"
const DOWN_MOVE: StringName = &"down"
const TURN_MOVE: StringName = &"turn"
const VOICE_MOVE: StringName = &"voice"
const STARE_MOVE: StringName = &"stare"
## I movimenti che per lui sono il collo teso verso qualcuno.
const REACHING: Array[StringName] = [LOOM, RUN, WALK, STUCK, STUCK_LEFT]
const FACE: ChoirModel.Form = ChoirModel.Form.FACE
const BODY: ChoirModel.Form = ChoirModel.Form.BODY

var _choir: ChoirModel
## Il movimento com'è stato chiesto, col nome di BossModel.
var _doing: StringName = IDLE
## L'attacco che sta per fare, e con che movimento (vuoto = lo dice il gesto).
var _attack_move: StringName = REST
## Chi guarda quando non attacca.
var _watched: Vector3 = Vector3.ZERO
var _watches: bool = false
## Per quanto ancora guarda chi ha scelto.
var _pointing: float = 0.0
## Dove si tende il collo adesso: insegue il bersaglio.
var _reaching: Vector3 = Vector3.ZERO
var _last_view: float = INF
var _last_eye: Vector3 = Vector3.INF
## Quello che manda addosso da lontano, e quanto restano a bocca aperta mentre si carica.
var _voices: ChoirVoices
var _hush: float = 0.0
var _sound: ChoirSound
## Nella tana (exact): dov'era e com'era girato, per sapere quanto striscia.
var _stood: Vector3 = Vector3.INF
var _faced: float = 0.0
## Un colpo su tre viene da un'altra parte: non sbattono sempre le stesse.
var _knock_from: int = 0
## In una scena: verso dove fa il prossimo movimento (INF = verso nessuno).
var _next_target: Vector3 = Vector3.INF


func _ready() -> void:
	scale = Vector3.ONE * config.size
	_choir = model_scene.instantiate() as ChoirModel
	add_child(_choir)
	# Lo muove lui: il suo tempo viene da qui.
	_choir.set_process(false)
	_mesh = _choir.cloth_view()
	_paint = _mesh.material_override as ShaderMaterial
	_choir.landed.connect(func(_id: StringName, _beat: int, at: Vector3) -> void: landed.emit(_doing, at))
	_choir.changed_body.connect(func() -> void: changed_body.emit())
	_voices = ChoirVoices.new()
	add_child(_voices)
	_voices.setup(self, _choir, fighter.voices)
	if fighter.sounds != null:
		_sound = ChoirSound.new(_choir, fighter.sounds)
		_sound.wanted.connect(sound_wanted.emit)
		_sound.held.connect(sound_held.emit)
	reset()


func body_count() -> int:
	return 2


func worn_body() -> int:
	return _choir.form


func wear_body(which: int) -> void:
	_choir.set_form(which as ChoirModel.Form)
	_doing = IDLE
	_at = 0.0
	advance(0.0)


func advance(seconds: float) -> void:
	_look_back(seconds)
	_bounced += seconds
	if _pointing > 0.0:
		_pointing -= seconds
	if current_movement() == IDLE:
		_next_twitch -= seconds
		if _next_twitch <= 0.0:
			_perform(TWITCH)
	if exact:
		_live_in_lair(seconds)
	else:
		if _has_target:
			_reaching = _reaching.lerp(_target, 1.0 - exp(-seconds / fighter.follow_seconds))
			if current_movement() != IDLE:
				_choir.reach_for(_reaching if is_striking() else _near(_reaching))
		if _choir.current_movement() == ChoirModel.LIES:
			_choir.watch_viewer()
		else:
			_choir.watch(_target if _is_aiming() else _watched)
	if current_movement() == SPLIT:
		for span: Vector3 in fighter.split_spans:
			if _choir.position_in_movement() >= span.x and _choir.position_in_movement() < span.y:
				seconds *= span.z
				break
	_hush = move_toward(_hush, float(ember > 0.0 and not is_down() and not is_dying()), seconds / fighter.voices.hush_seconds)
	_choir.open_mouths(smoothstep(0.0, 1.0, _hush) * fighter.voices.hush)
	if _choir.is_marked():
		_clock += seconds
		_choir.whisper = fighter.voices.whisper * maxf(sin(_clock * TAU * fighter.voices.whisper_speed) * sin(_clock * 1.3), 0.0)
	_choir.advance(seconds)
	_at = _choir.position_in_movement()
	if _sound != null:
		_sound.flight = flight
		_sound.follow()
	_voices.blow(_at if _real() == TURN_MOVE and is_striking() else -1.0, _target, seconds)
	_voices.advance(seconds)
	var id: StringName = current_movement()
	if not _has_landed and not _has_target and config.strike_at.has(id) and _at >= config.strike_at[id]:
		_has_landed = true
		landed.emit(id, global_position)


## Il borbottio, il sussurro dell'enigma, lo strisciare. Mentre lo speciale si carica: bocche aperte, nessuna voce.
func breathe(seconds: float, awake: bool) -> void:
	if _sound != null:
		_sound.breathe(seconds, awake, _hush > 0.0)


# Nella tana la testa va proprio dove dice il gigante, le facce guardano sempre chi gioca, e il corpo striscia.
func _live_in_lair(_seconds: float) -> void:
	if _has_target:
		_choir.reach_for(_target)
	if _real() == REST and fighter.lair_moves.has(IDLE):
		_choir.play(fighter.lair_moves[IDLE])
	_choir.watch_viewer()
	_choir.head_planted = _has_target and (is_striking() or _doing in [STUCK, STUCK_LEFT])
	var turned: float = global_rotation.y
	var moved: Vector3 = global_position - _stood if _stood != Vector3.INF else Vector3.ZERO
	var far: float = moved.length() + absf(rad_to_deg(angle_difference(_faced, turned))) / fighter.creep_degrees
	# Uno stacco non è strada.
	_choir.creep(moved, far if far < fighter.creep_most else 0.0)
	if _sound != null and far < fighter.creep_most:
		_sound.crept(far)
	_stood = global_position
	_faced = turned


# Il movimento del Coro per questo nome, se nella tana ne ha uno suo (vuoto = no).
func _lair_move(id: StringName) -> StringName:
	return fighter.lair_moves.get(id, REST) if exact else REST


# Le maschere restano dalla parte di chi guarda; dopo uno stacco ci sono già.
func _look_back(_seconds: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null:
		return
	var here: Vector3 = to_local(camera.global_position)
	var view: float = atan2(here.x, here.z)
	# Da così vicino, scivolando dalla parte di chi guarda, la vicina le passerebbe davanti.
	if _choir.current_movement() == ChoirModel.LIES and eyes()[0].distance_to(camera.global_position) < fighter.lies_still:
		_last_eye = camera.global_position
		_last_view = view
		return
	_choir.see_from(camera.global_position)
	# In una scena si stacca anche restando dalla stessa parte.
	var leapt: bool = exact and _last_eye != Vector3.INF and camera.global_position.distance_to(_last_eye) > fighter.cut_far
	_last_eye = camera.global_position
	if leapt or absf(angle_difference(_last_view, view)) > deg_to_rad(fighter.cut_degrees) or _last_view == INF:
		if leapt and _choir.current_movement() == ChoirModel.LIES:
			# Ferme a terra: si vedono già a posto, non mentre ci vanno.
			meet_view(camera.global_position)
		else:
			_choir.face_viewer()
	_last_view = view


func meet_view(eye: Vector3) -> void:
	_choir.see_from(eye)
	_choir.face_viewer()
	# Ferme a terra hanno il tempo di sistemarsi; in un movimento no, o andrebbe avanti da solo.
	var left: float = fighter.settle_seconds if _choir.current_movement() == ChoirModel.LIES else 0.0
	while left > 0.0:
		_choir.advance(0.05)
		left -= 0.05
	var here: Vector3 = to_local(eye)
	_last_eye = eye
	_last_view = atan2(here.x, here.z)


# Vero se ha nel mirino qualcuno: lo ha scelto, gli sta addosso, lo colpisce.
func _is_aiming() -> bool:
	return _has_target and (_pointing > 0.0 or is_poised() or is_striking() or not _watches)


# Comincia il movimento id (il nome di BossModel).
func _perform(id: StringName) -> void:
	_doing = id
	_at = 0.0
	_has_landed = false
	_pointing = 0.0
	if id == IDLE:
		_next_twitch = randf_range(config.twitch_every.x, config.twitch_every.y)
	if _lair_move(id) != REST:
		_choir.play(_lair_move(id))
	elif _has_move(id):
		_choir.play(id)
	elif exact and id in [WALK, RUN]:
		_choir.play(_lair_move(IDLE))
	elif REACHING.has(id):
		_reaching = _target if _has_target else _watched
		_choir.reach_for(_near(_reaching))
		_choir.play(LOOM_MOVE)
	elif id == HIT:
		_choir.hit(_struck_from())
	elif id == TWITCH:
		_choir.play(TWITCH)
	elif looming().has(id):
		_reaching = _watched
		_choir.reach_for(_near(_reaching))
		_choir.play(id)
	else:
		_choir.play(REST)


# Verso target, ma non più lontano di quanto si tende per minacciare.
func _near(target: Vector3) -> Vector3:
	var way: Vector3 = target - global_position
	return global_position + Vector3(way.x, 0.0, way.z).limit_length(fighter.threat_reach)


# Da dove arriva il colpo che ha preso: da chi guarda, ogni volta più in alto o più di lato.
func _struck_from() -> Vector3:
	_knock_from = (_knock_from + 1) % 3
	var from: Vector3 = _watched if _watches else global_position + global_basis.z * 5.0
	return from + Vector3.UP * (2.0 + 2.5 * _knock_from) + global_basis.x * 2.5 * (_knock_from - 1)


# --- Quello che gli si chiede ---

func play(id: StringName) -> void:
	_has_target = false
	# A terra ci resta.
	if id == DOWNED:
		if _choir.current_movement() != ChoirModel.LIES:
			lie()
	elif id == STIR:
		_wake_down()
	elif is_down() and id == HIT:
		return
	elif exact and String(id).begins_with(READY) and not _has_move(id):
		poise(StringName(String(id).trim_prefix(READY)), _next_target if _next_target != Vector3.INF else _watched)
	elif id == SPLIT:
		split()
	elif id == FALL:
		fall()
	elif id == RISE:
		rise()
	elif id == DIE:
		die()
	else:
		_poised = &""
		_perform(id)
		if _next_target != Vector3.INF:
			_take_aim(_next_target)
			_choir.reach_for(_next_target)
	_next_target = Vector3.INF


# Il volto grande a terra resta com'è: le sue facce sono troppe perché tornino su senza farsi vedere.
func _wake_down() -> void:
	if _choir.current_movement() == ChoirModel.LIES or _choir.form == FACE:
		return
	_let_all_go(FALL)
	_choir.lie_awake()
	_has_landed = true


# Un movimento che ha solo lui, per le scene della tana.
func _has_move(id: StringName) -> bool:
	return exact and _choir.moves.find(id) != null


func reach_toward(target_point: Vector3) -> void:
	_next_target = target_point


func eyes_of_one() -> PackedVector3Array:
	return _choir.late_eyes()


func cut_to(id: StringName) -> void:
	play(id)
	advance(1.0)


## Sa già che attacco farà: il movimento lo sceglie da qui.
func announce(attack: BossAttackData) -> void:
	_attack_move = fighter.attack_moves.get(attack, REST) if attack != null else REST


# Con che movimento fa il colpo kind ("slam", "cast"...).
func _move_of(kind: String) -> StringName:
	if exact:
		return _lair_move(StringName(kind))
	return _attack_move if _attack_move != REST else fighter.gesture_moves[kind]


func _kind_of(id: StringName) -> String:
	return String(id) if id == CAST else String(id).left(-1)


func poise(id: StringName, target: Vector3) -> void:
	_take_aim(target)
	_poised = StringName(READY + id)
	_doing = _poised
	_choir.poise(_move_of(_kind_of(id)), target if exact else _near(target))


func calm() -> void:
	var held: bool = is_poised()
	_poised = &""
	if held:
		_choir.calm()
		_doing = IDLE


## Lo sceglie: si voltano tutte verso di lui, e una arriva dopo. Non smettono di fare quello che fanno.
func aim(id: StringName, target: Vector3) -> void:
	_take_aim(target)
	if not id in [POINT, POINT_LEFT]:
		return
	_perform(id)
	_pointing = fighter.point_seconds


func _take_aim(target: Vector3) -> void:
	_pointing = 0.0
	_target = target
	_reaching = target
	_has_target = true


func strike(kind: String, target: Vector3, seconds: float = 0.0, side: String = "") -> float:
	return _hit_with(StringName(kind + (side if not side.is_empty() else side_of(target))), _move_of(kind), target, seconds)


func cast_at(target: Vector3, seconds: float = 0.0) -> float:
	return _hit_with(CAST, _move_of(String(CAST)), target, seconds)


func _hit_with(id: StringName, move: StringName, target: Vector3, seconds: float) -> float:
	var poised: bool = is_poised()
	var goes_on: bool = seconds > 0.0 and is_striking() and absf(_choir.next_hit_in() - seconds) < fighter.same_run_seconds and _is_doing(move)
	_doing = id
	_poised = &""
	_has_target = true
	_target = target
	if goes_on:
		return seconds
	# Dall'agguato parte da dove era teso, e il collo lo raggiunge strada facendo: se no farebbe uno scatto.
	_reaching = _near(target) if poised and not exact else target
	var takes: float = _choir.strike(move, target, seconds)
	_choir.reach_for(_reaching)
	return takes


func _is_doing(move: StringName) -> bool:
	return _real() == move


## Quello che manda da lontano lo fa con le sue facce: niente luce in volo né disegno del colpo.
func shoots() -> bool:
	return true


func shoot(beat: int, road: Callable, clock: Callable, color: Color) -> void:
	var move: StringName = _move_of(String(CAST))
	var kind: ChoirVoices.Kind = ChoirVoices.Kind.OWN if move == VOICE_MOVE else ChoirVoices.Kind.GAZE if move == STARE_MOVE else ChoirVoices.Kind.ECHO
	_voices.send(kind, beat, road, clock, color)
	if _sound != null and kind == ChoirVoices.Kind.ECHO:
		_sound.sing(beat)


func stop_shots() -> void:
	_voices.halt()


func voices() -> ChoirVoices:
	return _voices


## Chi si fissa diventa pietra per un attimo.
func shot_stone() -> Color:
	return fighter.voices.stone if _move_of(String(CAST)) == STARE_MOVE else Color.TRANSPARENT


func shot_chips() -> int:
	return fighter.voices.stone_chips if _move_of(String(CAST)) == STARE_MOVE else 0


func shot_hold() -> float:
	return fighter.voices.stone_seconds


## Dove va a finire quello che manda: sul bersaglio, o contro chi si è messo in mezzo; all'altezza di at.
func aimed_at(at: Vector3) -> Vector3:
	return Vector3(_target.x, at.y, _target.z) if _has_target else at


## L'enigma: una faccia sola ha il colore dell'elemento, e muove le labbra.
func mark(color: Color) -> void:
	_choir.mark(color)


func unmark() -> void:
	_choir.unmark()


func marked_point() -> Vector3:
	return _choir.mask_in_world(_choir.marked_one()).origin if _choir.is_marked() else Vector3.INF


## Fermato: tutta la fila sbatte indietro.
func rebound() -> void:
	_bounced = 0.0
	_choir.hit(_target + Vector3.UP * 2.0)
	_doing = HIT
	_has_target = false


func watch(at_point: Vector3) -> void:
	_watched = at_point
	_watches = true


func pin(on: bool) -> void:
	_pinned = on
	if not is_down() and not is_dying():
		play(STUCK if on else IDLE)


func hold_down(_side: String, target: Vector3) -> void:
	_take_aim(target)
	_perform(STUCK)


## Andando si tende verso dove va; indietreggiando ritira il collo.
func run(speed: float) -> void:
	if exact:
		_go(RUN)
		return
	_poised = &""
	_has_target = false
	_perform(RUN if speed > 0.0 else IDLE)


func walk(speed: float) -> void:
	if exact:
		_go(WALK)
	else:
		run(speed)


## Le facce della testa rimasta a terra sbattono: il resto non molla.
func flinch(at_point: Vector3) -> void:
	_choir.knock(at_point + Vector3.UP * 3.0)
	_choir.paint(&"flash_at", Vector4(at_point.x, at_point.y, at_point.z, fighter.head_flash))


# Nella tana si sposta strisciando: non smette di fare quello che stava facendo (alzare la testa da terra), e se
# aspettava comincia da lì.
func _go(id: StringName) -> void:
	if is_poised() or _doing == id:
		return
	_has_target = false
	if _real() == REST or _choir.is_holding():
		_perform(id)


func fall() -> void:
	ember = 0.0
	_let_all_go(FALL)
	_choir.fall()


func lie() -> void:
	ember = 0.0
	_let_all_go(FALL)
	_choir.lie()
	_has_landed = true


func rise() -> void:
	_let_all_go(RISE)
	_choir.rise()


## La stoffa cade, e le facce fanno il volto. Se è già il volto, si sporge e ti fissa.
func split() -> void:
	if _choir.form == FACE:
		_perform(LOOM)
		return
	_let_all_go(SPLIT)
	_choir.split()


func split_seconds() -> float:
	if _choir.form == FACE:
		return _choir.length_of(LOOM_MOVE)
	var left: float = config.strike_at[SPLIT]
	for span: Vector3 in fighter.split_spans:
		left -= (span.y - span.x) * (1.0 - 1.0 / span.z)
	return left


func die() -> void:
	# Se stava ancora cambiando corpo, finisce di colpo.
	if current_movement() == SPLIT:
		_choir.set_form(FACE)
	_let_all_go(DIE)
	_choir.die()


# Comincia qualcosa che conta di più: niente bersaglio, niente agguato.
func _let_all_go(id: StringName) -> void:
	_poised = &""
	_pinned = false
	_has_target = false
	_has_landed = false
	_pointing = 0.0
	_doing = id
	_at = 0.0


func death_start() -> float:
	return 0.0


func reset() -> void:
	_let_all_go(IDLE)
	_stood = Vector3.INF
	_attack_move = REST
	_watches = false
	_watched = global_position + global_basis.z * 8.0 + Vector3.UP * 1.5
	_last_view = INF
	ember = 0.0
	_look_back(0.0)
	_choir.watch(_watched)
	_choir.set_form(BODY)
	_choir.unmark()
	_hush = 0.0
	_bounced = INF
	_voices.clear()
	_next_twitch = randf_range(config.twitch_every.x, config.twitch_every.y)


# --- Quello che si vuole sapere ---

# Il movimento del Coro adesso, senza dire con quale corpo.
func _real() -> StringName:
	return StringName(String(_choir.current_movement()).trim_suffix(ChoirModel.OF_FACE))


func current_movement() -> StringName:
	var real: StringName = _real()
	if real == REST or exact and real == _lair_move(IDLE):
		return _doing if _pointing > 0.0 or exact and _doing in [WALK, RUN] else IDLE
	if real == DOWN_MOVE or real == ChoirModel.LIES:
		return DOWNED
	if real == ChoirModel.GETS_UP:
		return RISE
	return real if real in [FALL, RISE, SPLIT, DIE, TWITCH, HIT] else _doing


func position_in_movement() -> float:
	return _choir.position_in_movement()


func movements() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for move: ChoirMove in _choir.moves.moves:
		out.append(move.id)
	return out


func length_of(id: StringName) -> float:
	if id == IDLE:
		return fighter.point_seconds
	if id in [POINT, POINT_LEFT]:
		return fighter.point_seconds
	if id == DOWNED:
		return _choir.length_of(DOWN_MOVE)
	if _lair_move(id) != REST:
		return _choir.length_of(_lair_move(id))
	if REACHING.has(id):
		return _choir.length_of(LOOM_MOVE)
	var plain: String = String(id).trim_prefix(READY)
	if fighter.gesture_moves.has(_kind_of(StringName(plain))):
		return _choir.length_of(StringName((READY if String(id).begins_with(READY) else "") + _move_of(_kind_of(StringName(plain)))))
	return _choir.length_of(id)


func is_down() -> bool:
	return _choir.is_down()


func is_dying() -> bool:
	return _choir.is_dying()


func resting() -> StringName:
	return DOWNED if is_down() else STUCK if _pinned else _poised if is_poised() else IDLE


func is_gripping() -> bool:
	return false


func fit_grip(_width: float) -> float:
	return 1.0


func is_face_open() -> bool:
	return _choir.form == FACE


func face_gap() -> float:
	return 1.0 if is_face_open() else 0.0


func eyes() -> PackedVector3Array:
	return _choir.eyes()


## La bocca di chi canta: la faccia in cima, o il volto grande.
func throat() -> Vector3:
	if _choir.form == FACE:
		return _choir.mouth_of_face()
	var pair: PackedVector3Array = eyes()
	var middle: Vector3 = pair[0].lerp(pair[1], 0.5)
	return middle - global_basis.y.normalized() * pair[0].distance_to(pair[1]) * fighter.mouth_low


func strike_point() -> Vector3:
	return throat()


## Nella tana è la testa intera che batte a terra, non una faccia.
func solids() -> Array[Transform3D]:
	return _choir.solids()


func palm(_arm: String) -> Vector3:
	if not exact:
		return throat()
	var head: Vector3 = _choir.spine_at(fighter.head_at)
	return _choir.to_global(head + Vector3.DOWN * minf(_choir.girth_at(fighter.head_at), head.y))


func joint(bone: String) -> Vector3:
	var side: int = EYE_BONES.find(bone)
	return eyes()[side] if side >= 0 else throat()


## Il collo teso, e un agguato diverso per ogni colpo.
func looming() -> Array[StringName]:
	return [LOOM, &"ready_embrace", &"ready_canon", &"ready_turn", &"ready_stare", &"ready_voice"]


func looming_now() -> Array[StringName]:
	return looming() if _attack_move == REST else [StringName(READY + _attack_move)] as Array[StringName]


func leans_to_target() -> bool:
	return true


# Nell'agguato ci arriva a tempo vero (poise_seconds), prima che il mondo rallenti: conta dove sta dopo.
func looming_moment(pose: StringName, share: float) -> float:
	return length_of(pose) + fighter.wander_seconds * share


func eyes_wander() -> float:
	return fighter.eyes_wander


func glow() -> float:
	return 0.0


## Dentro non ha niente che si disfi: a finire sono gli occhi, che smettono di guardare.
func cage_gone() -> float:
	return _dimmed()


func eyes_out() -> float:
	return EYES_ALL * _dimmed()


func _dimmed() -> float:
	var span: Vector2 = fighter.eyes_out_face if _choir.form == FACE else fighter.eyes_out_body
	return smoothstep(span.x, span.y, _at) if is_dying() else 0.0


func triangles() -> int:
	return _choir.triangles()


func tint_hand(_color: Color) -> void:
	pass


func paint(what: StringName, value: Variant) -> void:
	_choir.paint(what, value)


func shade(what: StringName, value: Variant) -> void:
	_choir.shade(what, value)


func teach(terrain: TerrainData) -> void:
	_choir.teach(terrain)
