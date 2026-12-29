class_name PadroneFighter
extends BossModel
## Il Padrone nel duello: il suo corpo (PadroneModel) comandato come ogni altro boss, con gli stessi
## nomi e gli stessi tempi di BossModel. Le braccia sono corte: sul bersaglio ci si butta con tutto il
## corpo, e la mano (o il muso) arriva proprio lì. A metà vita si strappa la faccia, crolla e cambia
## corpo: da lì è a quattro zampe fino alla fine.
## Numeri: data/config/padrone_fighter.tres.

@export var fighter: PadroneFighterConfig

const LAND: StringName = &"land"
const TEAR: StringName = &"tear"
const SMOOTH: StringName = &"smooth"
const ORDER: StringName = &"order"
## eyes_out quando sono spenti tutti (come in BossModel).
const EYES_ALL: float = 9.0
const ROW_STEP: float = 1.0 / 60.0
const MUZZLE: String = "muzzle"
const GAZE_BONES: PackedStringArray = ["neck1", "neck2", "head"]
const UPRIGHT: PadroneModel.Form = PadroneModel.Form.UPRIGHT
const CRAWLING: PadroneModel.Form = PadroneModel.Form.CRAWLING
## I nomi che il duello chiede e che per lui sono un altro movimento, in piedi e a quattro zampe.
const SAME: Dictionary[StringName, StringName] = {&"slamB": &"slamR", &"snapB": &"snapL", &"poundL": &"slamL", &"poundR": &"slamR", &"ready_slamB": &"ready_slamR", &"ready_snapB": &"ready_snapL", &"ready_poundL": &"ready_slamL", &"ready_poundR": &"ready_slamR"}
const SAME_UPRIGHT: Dictionary[StringName, StringName] = {SPLIT: TEAR, TWITCH: SMOOTH}
const SAME_CRAWLING: Dictionary[StringName, StringName] = {SPLIT: LAND, STUCK: LOOM, STUCK_LEFT: LOOM}

var _beast: PadroneModel
## Dove arriva ogni colpo rispetto a lui (a grandezza 1), per ogni corpo.
var _planned: Array[Dictionary] = [{}, {}]
## Di quanto il corpo è fuori posto (a grandezza 1) e girato, e com'era quando è cominciato il movimento.
var _leap: Vector3 = Vector3.ZERO
var _leap_from: Vector3 = Vector3.ZERO
var _turn: float = 0.0
var _turn_from: float = 0.0
var _torn: bool = false
## I suoi passi, da quanto è partito il colpo, fra quanto arrivava allora (secondi veri), e se sta tornando al suo posto.
var _steps: PadroneSteps = PadroneSteps.new()
var _since: float = 0.0
var _lands_in: float = 0.0
var _homing: bool = false
var _step: float = 0.0
## La spazzata su tutti: chi prende, dove si pianta (rispetto al nodo) e quanto si gira, quando tocca il primo.
var _row: PackedVector3Array = PackedVector3Array()
var _row_goal: Vector3 = Vector3.ZERO
var _row_turn: float = 0.0
var _row_first: float = 0.0
var _row_times: PackedFloat32Array = PackedFloat32Array()
## Per ogni spazzata e ogni corpo dove passa la mano, da row_span.x a row_span.y (ROW_STEP secondi per volta).
var _arcs: Array[Dictionary] = [{}, {}]
## Chi guarda quando non attacca, dove stanno guardando gli occhi adesso, e quanto la testa li segue (0-1).
var _watched: Vector3 = Vector3.ZERO
var _watches: bool = false
# Quanto lo sguardo gira e piega collo e testa, in gradi.
var _bend: Vector2
## Per le prove: scrive a ogni fotogramma quanto lo sguardo piega la testa, da dare a tools/padrone_gaze.py.
var tells_bend: bool = OS.get_cmdline_user_args().has("--bends")
var _gaze_at: Vector3 = Vector3.ZERO
var _gaze: float = 0.0
var _gaze_step: float = 0.0
## Chi tiene sotto la zampa (INF = nessuno), e se ci si è messo di colpo, a uno stacco.
var _captive: Vector3 = Vector3.INF
var _cut: bool = false
## Chi tiene per la sciarpa (INF = nessuno).
var _leashed: Vector3 = Vector3.INF
## Cosa fa mentre aspetta: si liscia la faccia o dà un ordine.
var _twitch: StringName = SMOOTH


func _ready() -> void:
	scale = Vector3.ONE * config.size
	_beast = model_scene.instantiate() as PadroneModel
	add_child(_beast)
	# Lo muove lui: il suo tempo e la sua misura vengono da qui.
	_beast.set_process(false)
	_beast.scale = Vector3.ONE
	for which: PadroneModel.Form in [UPRIGHT, CRAWLING]:
		_beast.set_form(which)
		_rename(_beast.player(), SAME)
		_rename(_beast.player(), SAME_UPRIGHT if which == UPRIGHT else SAME_CRAWLING)
		for id: String in _beast.player().get_animation_list():
			if _loops(id):
				_beast.player().get_animation(id).loop_mode = Animation.LOOP_LINEAR
		_take()
		_learn_strikes(which)
	paint(&"menace_color", config.menace_color * config.menace_strength)
	paint(&"menace_reach", config.menace_reach * config.size)
	# Per chi ascolta da fuori il momento forte di metà vita è sempre split.
	landed.connect(func(id: StringName, at: Vector3) -> void:
		if id == LAND:
			landed.emit(SPLIT, at))
	reset()


func _rename(player: AnimationPlayer, names: Dictionary[StringName, StringName]) -> void:
	var library: AnimationLibrary = player.get_animation_library(&"")
	for name: StringName in names:
		if library.has_animation(name):
			library.remove_animation(name)
		library.add_animation(name, library.get_animation(names[name]))


# Da adesso comanda il corpo che si vede.
func _take() -> void:
	_player = _beast.player()
	_mesh = _beast.mesh_view()
	_skeleton = _beast.bones()
	_paint = _mesh.material_override as ShaderMaterial
	_bones.clear()
	for k: int in _skeleton.get_bone_count():
		_bones[_skeleton.get_bone_name(k)] = k
	_steps.wear(_beast.form == CRAWLING)


# Dove arriva ogni colpo, com'è scritto: lo si guarda una volta sola.
func _learn_strikes(which: PadroneModel.Form) -> void:
	for id: StringName in config.strike_hand:
		if id in [CAST, AGAIN] or not config.strike_at.has(id) or not _player.has_animation(id):
			continue
		_player.play(id, 0.0)
		_player.seek(config.strike_at[id], true)
		_planned[which][id] = to_local(strike_point())
		if String(id).begins_with(SWEEP):
			var arc: PackedVector3Array = PackedVector3Array()
			var time: float = fighter.row_span.x
			while time <= fighter.row_span.y:
				_player.seek(time, true)
				arc.append(Basis(Vector3.UP, _twist(id, time, which)) * to_local(strike_point()))
				time += ROW_STEP
			_arcs[which][id] = arc
	_player.stop()


func body_count() -> int:
	return 2


func worn_body() -> int:
	return _beast.form


func wear_body(which: int) -> void:
	_beast.set_form(which as PadroneModel.Form)
	_take()
	_leap = Vector3.ZERO
	_turn = 0.0
	_start(IDLE, 0.0)
	advance(0.0)


func advance(seconds: float) -> void:
	_beast.advance_shreds(seconds)
	if _beast.form == UPRIGHT and current_movement() == SPLIT:
		var tears_for: float = length_of(SPLIT)
		if not _torn and _at + seconds >= tears_for - _beast.config.shreds_lead:
			_torn = true
			_beast.burst()
		if not _player.is_playing():
			_change()
			_start(LAND, 0.0)
	_gaze_step += seconds
	_step += seconds
	_since += seconds
	super(seconds)


func stop_here() -> void:
	_leap = Vector3.ZERO
	_turn = 0.0
	_captive = Vector3.INF
	_leashed = Vector3.INF
	_steps.forget()
	super()


# Il corpo di prima sparisce e compare l'altro, nello stesso punto.
func _change() -> void:
	_beast.set_form(CRAWLING)
	_take()
	changed_body.emit()


func _start(id: StringName, blend: float = -1.0) -> void:
	_leap_from = _leap
	_turn_from = _turn
	_since = 0.0
	_homing = false
	_cut = blend == 0.0
	if id == TWITCH and _beast.form == UPRIGHT:
		# Quando pensa che nessuno guardi: si liscia la faccia di lui, o dà un ordine.
		_twitch = SMOOTH if randf() < fighter.smooth_share else ORDER
		_rename(_player, {TWITCH: _twitch})
	super(id, blend)


# --- Il corpo che si butta sul bersaglio ---

func _finish_pose() -> void:
	var id: StringName = current_movement()
	if _is_held(id):
		_stay_on(id)
	elif _leashed.is_finite():
		_plant_before()
	elif _captive.is_finite() and fighter.captive_places.has(id):
		_stand_over(id)
	elif _has_target and not _homing and _planned[_beast.form].has(id):
		_leap_at(id)
	else:
		var share: float = _paced(_since / (fighter.home_seconds if _homing else fighter.settle_seconds))
		_leap = _leap_from.lerp(Vector3.ZERO, share)
		_turn = lerpf(_turn_from, _facing(to_local(_target)) if _has_target and not _homing else 0.0, share)
	_beast.position = _leap
	_beast.rotation = Vector3(0.0, _turn, 0.0)
	if _keeps_feet(id) and not _leashed.is_finite():
		_steps.walk(self, _step)
	else:
		_steps.forget()
	_step = 0.0
	_look()
	if is_dying():
		_beast.dim(_dimmed())
	# La mano accesa coprirebbe il colore della stoffa che stringe: lì la minaccia è quella.
	paint(&"menace_a", Vector4.ZERO if _leashed.is_finite() else _menace_at(_menacing))
	var throat_at: Vector3 = throat()
	paint(&"menace_b", Vector4(throat_at.x, throat_at.y, throat_at.z, maxf(ember, glow())))


# --- Lo sguardo ---

func watch(at_point: Vector3) -> void:
	_watched = at_point
	_watches = true


## Dove deve tenere gli occhi adesso: su chi attacca, se no su chi gli si è detto.
func gaze_target() -> Vector3:
	return _target if _is_aiming() else _watched


# Vero se ha nel mirino qualcuno: lo indica, è in agguato, lo colpisce, o sta tornando dal colpo.
func _is_aiming() -> bool:
	return _has_target and (is_poised() or is_striking() or current_movement() in [POINT, POINT_LEFT] or not _watches)


## Quanto la testa sta seguendo chi guarda (0-1): in certi movimenti non guarda nessuno.
func gaze() -> float:
	return _gaze


## Dove guarda la testa, nel mondo (lungo 1), e dove dovrebbe.
func gaze_way() -> Vector3:
	return (_skeleton.global_basis * _skeleton.get_bone_global_pose(_bones["head"]).basis * _front()).normalized()


func gaze_wanted() -> Vector3:
	return _gaze_from().direction_to(gaze_target())


func _front() -> Vector3:
	return (fighter.gaze_crawling if _beast.form == CRAWLING else fighter.gaze_upright).normalized()


func _gaze_from() -> Vector3:
	return joint("eyeL").lerp(joint("eyeR"), 0.5)


# Come si chiama nel forno il movimento che sta facendo.
func _named() -> StringName:
	var id: StringName = current_movement()
	if _beast.form == UPRIGHT:
		return _twitch if id == TWITCH else SAME_UPRIGHT.get(id, id)
	return SAME_CRAWLING.get(id, id)


# Vero se in questo movimento, a questo punto, guarda qualcuno.
func _is_looking() -> bool:
	if not _has_target and not _watches:
		return false
	var id: StringName = _named()
	var span: Vector2 = fighter.gaze_spans.get(StringName("%s_%d" % [id, _beast.form]), fighter.gaze_spans.get(id, Vector2(0.0, INF)))
	return _at >= span.x and _at < span.y


# Gira collo e testa finché gli occhi sono su chi guarda, entro i loro limiti. Il movimento resta sotto: qui si
# aggiunge solo quello che manca.
func _look() -> void:
	var step: float = _gaze_step
	_bend = Vector2.ZERO
	_gaze_step = 0.0
	_gaze = move_toward(_gaze, 1.0 if _is_looking() else 0.0, step / fighter.gaze_back_seconds)
	if not _has_target and not _watches:
		return
	_gaze_at = gaze_target() if _gaze_at == Vector3.ZERO else _gaze_at.lerp(gaze_target(), 1.0 - exp(-step / fighter.gaze_seconds))
	if _gaze <= 0.0:
		return
	var body: Basis = _skeleton.global_basis.orthonormalized()
	var now: Vector3 = body.inverse() * gaze_way()
	var wanted: Vector3 = body.inverse() * _gaze_from().direction_to(_gaze_at)
	var turn: float = clampf(wrapf(atan2(wanted.x, wanted.z) - atan2(now.x, now.z), -PI, PI), -deg_to_rad(fighter.gaze_turn), deg_to_rad(fighter.gaze_turn)) * smoothstep(0.0, 1.0, _gaze)
	var tilt: float = clampf(asin(now.y) - asin(wanted.y), -deg_to_rad(fighter.gaze_tilt), deg_to_rad(fighter.gaze_tilt)) * smoothstep(0.0, 1.0, _gaze)
	_bend = Vector2(rad_to_deg(turn), rad_to_deg(tilt))
	if tells_bend:
		print("SGUARDO %d %s %.3f %.1f %.1f" % [_beast.form, _named(), _at, _bend.x, _bend.y])
	var side: Vector3 = Vector3(wanted.z, 0.0, -wanted.x).normalized()
	for k: int in 3:
		var bone: int = _bones[GAZE_BONES[k]]
		var parent: Basis = _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone)).basis.orthonormalized()
		var more: Basis = Basis(Vector3.UP, turn * fighter.gaze_shares[k]) * Basis(side, tilt * fighter.gaze_shares[k])
		_skeleton.set_bone_pose_rotation(bone, (parent.inverse() * more * parent * Basis(_skeleton.get_bone_pose_rotation(bone))).get_rotation_quaternion())


# Da quanto dura il movimento, anche se si ripete.
func _clock_of_movement() -> float:
	return _at


# Verso dove si gira per averlo davanti.
func _facing(at: Vector3) -> float:
	var most: float = deg_to_rad(fighter.turn_degrees)
	return clampf(atan2(at.x, at.z), -most, most)


func _leap_at(id: StringName) -> void:
	var there: Vector3 = to_local(_target)
	var planned: Vector3 = _planned[_beast.form][id]
	if exact and _at > config.strike_at[id]:
		# Nella tana il bersaglio può muoversi ancora: conta dove sta la mano adesso.
		_beast.position = Vector3.ZERO
		_beast.rotation.y = 0.0
		planned = to_local(strike_point())
	# Si gira quanto basta perché il punto dove colpisce sia sulla strada del bersaglio, e ci arriva a passi: quando
	# il colpo parte è già piantato.
	var turned: float = _facing(there)
	var goal: Vector3 = there - Basis(Vector3.UP, turned) * planned
	if not _row.is_empty() and String(id).begins_with(SWEEP):
		turned = _row_turn + _twist(id, _at, _beast.form)
		goal = _row_goal
	goal.y = 0.0
	goal = goal.limit_length(fighter.leap_most)
	var plants: float = maxf(_lands_in - fighter.plant_seconds, 0.05)
	var begins: float = maxf(plants - fighter.leap_seconds, 0.0)
	var share: float = _paced((_since - begins) / (plants - begins))
	_turn = lerpf(_turn_from, turned, share)
	_leap = _leap_from.lerp(goal, share)
	if _bounced < config.bounce_seconds:
		# Respinto: indietro e su, di colpo, poi ricade.
		var kick: float = sin(PI * sqrt(_bounced / config.bounce_seconds))
		_leap += (Vector3.UP * config.bounce.y - Basis(Vector3.UP, turned).z * config.bounce.x) * kick


# Parte e si ferma in fretta, e in mezzo va sempre uguale: chi cammina non scivola via piano.
func _paced(share: float) -> float:
	const STARTS: float = 0.3
	const STOPS: float = 0.2
	const TOP: float = 1.0 / (1.0 - (STARTS + STOPS) * 0.5)
	var x: float = clampf(share, 0.0, 1.0)
	if x < STARTS:
		return TOP * x * x / (2.0 * STARTS)
	if x > 1.0 - STOPS:
		return 1.0 - TOP * (1.0 - x) * (1.0 - x) / (2.0 * STOPS)
	return TOP * (x - STARTS * 0.5)


# Vero se in questo movimento i piedi li tiene fermi lui: corsa e camminata hanno già i loro passi, e a terra non cammina.
func _keeps_feet(id: StringName) -> bool:
	return is_poised() or _planned[_beast.form].has(id) or id in [CAST, AGAIN, IDLE, LOOM, POINT, POINT_LEFT]


func _aim_in(id: StringName, target: Vector3, seconds: float) -> float:
	if String(id).begins_with(SWEEP) and not _row.is_empty():
		_plan_row(id)
	_lands_in = super(id, target, seconds)
	return _lands_in


## Corregge il punto dove batte la spazzata: su tutti conta quando tocca il primo.
func strike_time(id: StringName) -> float:
	return _row_first if not _row.is_empty() and String(id).begins_with(SWEEP) else super(id)


func sweep_row(points: PackedVector3Array) -> bool:
	_row = points
	return true


func row_reaches(at_point: Vector3) -> float:
	var best: int = 0
	for k: int in _row.size():
		if _flat(_row[k], at_point) < _flat(_row[best], at_point):
			best = k
	return _row_times[best] - _row_first if best < _row_times.size() else 0.0


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# Quanto è girato il bacino in quel momento della spazzata su tutti: parte dalla mano e la accompagna dall'altra parte.
func _twist(id: StringName, time: float, form: int) -> float:
	var share: float = smoothstep(fighter.row_span.x - 0.04, fighter.row_span.y, time)
	return deg_to_rad(fighter.row_twist[form]) * (1.0 - 2.0 * share) * (1.0 if String(id).ends_with("L") else -1.0)


# Dove piantarsi perché il braccio, girando da fermo, passi il più vicino possibile a ognuno.
func _plan_row(id: StringName) -> void:
	var arc: PackedVector3Array = _arcs[_beast.form][id]
	var spots: PackedVector3Array = PackedVector3Array()
	var middle: Vector3 = Vector3.ZERO
	for point: Vector3 in _row:
		spots.append(to_local(point))
		middle += spots[-1] / _row.size()
	_row_turn = _facing(middle)
	var turned: Basis = Basis(Vector3.UP, _row_turn)
	var hands: PackedVector3Array = PackedVector3Array()
	for hand: Vector3 in arc:
		hands.append(turned * hand)
	var best: float = INF
	var aside: float = -3.0
	while aside <= 3.0:
		var on: float = 0.0
		while on <= fighter.leap_most:
			var goal: Vector3 = turned * Vector3(aside, 0.0, on)
			var worst: float = absf(aside) * 0.05
			for spot: Vector3 in spots:
				var near: float = INF
				for k: int in range(0, hands.size(), 2):
					near = minf(near, _flat(goal + hands[k], spot))
				worst = maxf(worst, near) if _flat(goal, spot) >= fighter.row_room else INF
			if worst < best:
				best = worst
				_row_goal = goal
			on += 0.4
		aside += 0.5
	_row_times.clear()
	_row_first = INF
	for spot: Vector3 in spots:
		var nearest: int = 0
		for k: int in hands.size():
			if _flat(_row_goal + hands[k], spot) < _flat(_row_goal + hands[nearest], spot):
				nearest = k
		_row_times.append(fighter.row_span.x + nearest * ROW_STEP)
		_row_first = minf(_row_first, _row_times[-1])


# La mano è rimasta piantata (nella tana): si dimena, ma il palmo non si stacca dal punto.
func _is_held(id: StringName) -> bool:
	return _has_target and _beast.form == UPRIGHT and id in [STUCK, STUCK_LEFT]


func _stay_on(id: StringName) -> void:
	var share: float = smoothstep(0.0, fighter.held_seconds, _at)
	var there: Vector3 = to_local(_target)
	_turn = lerpf(_turn_from, _facing(there), share)
	_beast.position = Vector3.ZERO
	_beast.rotation.y = _turn
	var goal: Vector3 = there - to_local(palm(hand_of(id)))
	goal.y = 0.0
	_leap = _leap_from.lerp(goal.limit_length(fighter.leap_most), share)


# --- Sotto la zampa ---

func captures() -> bool:
	return _beast.form == CRAWLING and _player.has_animation(UNDER)


func keep_under(id: StringName, at: Vector3, at_once: bool) -> void:
	_poised = &""
	_has_target = false
	_captive = at
	if at_once:
		_steps.forget()
	_start(id, 0.0 if at_once else -1.0)


func gape(at: Vector3) -> void:
	_captive = at
	poise(StringName(MAW + "R"), at)


func let_captive_go() -> void:
	_captive = Vector3.INF
	_leashed = Vector3.INF


func leashes() -> bool:
	return _player.has_animation(LEASH_READY)


func hold_leash(id: StringName, at: Vector3, at_once: bool) -> void:
	_leashed = at
	_steps.forget()
	_poised = id if id == LEASH_READY else &""
	_start(id, 0.0 if at_once else -1.0)
	_target = at
	_has_target = true


## Dalle dita, o fra i denti.
func leash_point() -> Vector3:
	if _beast.form == CRAWLING:
		return joint("head").lerp(joint(MUZZLE), fighter.leash_teeth)
	return joint("handR").lerp(joint("tipsR"), fighter.leash_fist)


# Resta dov'è, girato verso chi tiene: i passi li ha già il movimento.
func _plant_before() -> void:
	var there: Vector3 = to_local(_leashed)
	_turn = atan2(there.x, there.z)
	_leap = Vector3.ZERO


# Il corpo sta dove deve perché la zampa (o la bocca) sia su chi tiene, che non si muove.
func _stand_over(id: StringName) -> void:
	var share: float = 1.0 if _cut else _paced(_since / fighter.settle_seconds)
	var there: Vector3 = to_local(_captive)
	var turned: float = atan2(there.x, there.z)
	var goal: Vector3 = there - Basis(Vector3.UP, turned) * fighter.captive_places[id]
	goal.y = 0.0
	_turn = lerpf(_turn_from, turned, share)
	_leap = _leap_from.lerp(goal, share)


func mouth() -> PackedVector3Array:
	return PackedVector3Array([joint("head"), joint(MUZZLE)])


func strike_point() -> Vector3:
	var id: StringName = current_movement()
	return palm(hand_of(id)) if not hand_of(id).is_empty() else global_position


## In piedi il manrovescio parte dalla spalla opposta: per passare dalla stessa parte lo dà l'altra mano.
func hand_of(id: StringName) -> String:
	return fighter.upright_hands.get(id, super(id)) if _beast.form == UPRIGHT else super(id)


## La mano da quella parte; se morde, il muso.
func palm(arm: String) -> Vector3:
	if bites() or arm == CAGE_BONE:
		return joint(MUZZLE)
	if arm.ends_with(BOTH):
		return (palm("FL") + palm("FR")) * 0.5
	return joint("hand" + arm.right(1)).lerp(joint("tips" + arm.right(1)), 0.6)


## Le mani davanti (handFL, handFR) sono quelle con cui colpisce: se morde, il muso.
func joint(bone: String) -> Vector3:
	if bone.begins_with("handF"):
		return palm(bone.trim_prefix("hand"))
	return super(MUZZLE if bone.ends_with(CAGE_BONE) else bone)


# Impennato o raccolto, la testa cambia posto: contano tutte le pose d'agguato.
func looming() -> Array[StringName]:
	return [LOOM, &"ready_slamL", &"ready_slamR", &"ready_sweepL", &"ready_sweepR", &"ready_snapL", &"ready_snapR"]


func bites() -> bool:
	var id: String = String(current_movement()).trim_prefix(READY)
	if _beast.form == CRAWLING and (id == GRASP or Array(YANKS).any(func(yank: String) -> bool: return id.begins_with(yank))):
		return true
	return id.begins_with(SNAP) or id.begins_with(MAW)


func throat() -> Vector3:
	return joint(MUZZLE)


func _menace_at(side: String) -> Vector4:
	if _menace <= 0.0:
		return Vector4.ZERO
	var at: Vector3 = palm("F" + side)
	return Vector4(at.x, at.y, at.z, _menace)


## Quanto gli brucia in gola quello che sta per sputare.
func glow() -> float:
	var id: StringName = StringName(String(current_movement()).trim_prefix(READY))
	if not id in [CAST, AGAIN]:
		return 0.0
	var hits: float = config.strike_at[id]
	return fighter.ready_glow if is_poised() else smoothstep(0.0, hits, _at) * (1.0 - smoothstep(hits, hits + 0.5, _at))


# --- Quello che per lui è diverso ---

## Corre com'è scritto il passo di quel corpo.
func run(speed: float) -> void:
	if speed < 0.0 and is_striking():
		# Finito il colpo torna al suo posto a passi, all'indietro: il gesto intanto finisce da sé.
		_leap_from = _leap
		_turn_from = _turn
		_since = 0.0
		_homing = true
		return
	_stride(RUN, speed / (fighter.run_speeds.y if _beast.form == CRAWLING else fighter.run_speeds.x))


func walk(speed: float) -> void:
	_stride(WALK, speed / (fighter.walk_speeds.y if _beast.form == CRAWLING else fighter.walk_speeds.x))


## Si strappa la faccia e crolla a quattro zampe. Se c'è già, ringhia soltanto.
func split() -> void:
	_torn = false
	super()


func split_seconds() -> float:
	return config.strike_at[LAND] + (length_of(SPLIT) if _beast.form == UPRIGHT else 0.0)


func die() -> void:
	if _beast.form == UPRIGHT:
		_beast.burst()
		_change()
	super()


func death_start() -> float:
	return 0.0


func reset() -> void:
	_beast.set_form(UPRIGHT)
	_take()
	_torn = false
	_captive = Vector3.INF
	_leashed = Vector3.INF
	_leap = Vector3.ZERO
	_turn = 0.0
	_watches = false
	_gaze = 0.0
	_gaze_at = Vector3.ZERO
	super()
	_beast.dim(0.0)


## A terra la rabbia si spegne: se no la gola gli arrossa la punta del muso anche da finito.
func fall() -> void:
	ember = 0.0
	super()


func is_face_open() -> bool:
	return _beast.form == CRAWLING


func face_gap() -> float:
	return 1.0 if is_face_open() else 0.0


## Dentro non ha niente che si disfi: a finire è la luce degli occhi, che si spengono insieme.
func cage_gone() -> float:
	return _dimmed()


func eyes_out() -> float:
	return EYES_ALL * _dimmed()


func _dimmed() -> float:
	return smoothstep(_beast.config.eyes_from, _beast.config.eyes_from + _beast.config.eyes_fade, _at) if is_dying() else 0.0


## Non afferra nessuno.
func fit_grip(_width: float) -> float:
	return 1.0


func paint(what: StringName, value: Variant) -> void:
	_beast.paint(what, value)


func shade(what: StringName, value: Variant) -> void:
	_beast.shade(what, value)


func teach(terrain: TerrainData) -> void:
	_beast.teach(terrain)


## Quello che appoggia a terra: i piedi, e a quattro zampe anche le mani.
func soles() -> PackedStringArray:
	return ["footL", "footR"] if _beast.form == UPRIGHT else ["footL", "footR", "handL", "handR"]


## Sotto quest'altezza (nel mondo) quel piede è appoggiato.
func sole_height(foot: String) -> float:
	return (0.36 if foot.begins_with("foot") else 0.55) * config.size


# --- I passi (PadroneSteps) ---

## Dov'è il corpo adesso, nel mondo.
func stands_at() -> Vector3:
	return _beast.global_position


## Verso dove guarda il corpo, e di quanti gradi pende da quella parte (attorno ai piedi).
func faces() -> Vector3:
	return _beast.global_basis.z.normalized()


func lean(degrees: float) -> void:
	_beast.basis = _beast.basis * Basis(Vector3.RIGHT, deg_to_rad(degrees))


## Il corpo più in basso di much (nel mondo): le gambe si piegano.
func sink(much: float) -> void:
	_beast.global_position.y -= much


func bone_basis(bone: String) -> Basis:
	return _skeleton.global_basis.orthonormalized() * _skeleton.get_bone_global_pose(_bones[bone]).basis.orthonormalized()


## Quell'osso guarda dove si dice (nel mondo), chiunque sia girato sopra di lui.
func set_bone_basis(bone: String, wanted: Basis) -> void:
	var parent: Basis = bone_basis(_skeleton.get_bone_name(_skeleton.get_bone_parent(_bones[bone])))
	_skeleton.set_bone_pose_rotation(_bones[bone], (parent.inverse() * wanted).get_rotation_quaternion())


func turn_bone(bone: String, by: Quaternion) -> void:
	set_bone_basis(bone, Basis(by) * bone_basis(bone))
