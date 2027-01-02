class_name SeekerFighter
extends BossModel
## Il Cercatore nel duello: il suo corpo (SeekerModel) comandato come ogni altro boss, con gli stessi nomi e gli stessi
## tempi di BossModel. Prima di metà vita la testa sta nella pancia e colpisce con la mano; dopo è fuori, e colpisce con
## quella. Sul bersaglio ci va a passi, e quando il colpo parte è già piantato.
## È un corpo solo, ma conta per due (body_count): gli occhi che contano prima sono quelli nella pancia, dopo i suoi.
## Numeri: data/config/seeker_fighter.tres e seeker_fighter_own.tres.

@export var fighter: SeekerFighterConfig

## eyes_out quando sono spenti tutti (come in BossModel).
const EYES_ALL: float = 9.0
const ROW_STEP: float = 1.0 / 60.0
const INSIDE: int = 0
const OUTSIDE: int = 1
const GUT: String = "gut"
const THROAT: String = "neck8"
## Fin dove dall'osso della pancia la testa ci sta dentro (unità del modello).
const IN_GUT: float = 0.75
## I nomi di BossModel e i suoi movimenti, con la testa dentro; fuori sono gli stessi con "out_" (o OUT per fermo).
const SAME: Dictionary[StringName, StringName] = {IDLE: &"calm", TWITCH: &"calm", LOOM: &"calm", POINT: &"calm", POINT_LEFT: &"calm", STUCK: &"calm", STUCK_LEFT: &"calm",
		RUN: &"walk", WALK: &"walk", HIT: &"hit", FALL: &"fall", DOWNED: &"downed", RISE: &"rise"}
const SIDES: PackedStringArray = ["L", "R", BOTH]

var _seeker: SeekerModel
var _own: AnimationLibrary
var _names: AnimationLibrary
var _form: int = INSIDE
## La testa è uscita almeno una volta; adesso deve tornare a cercare; questa è la sua fine.
var _found: bool = false
var _searches: bool = false
var _ending: bool = false
## Per ogni nome di BossModel il movimento vero, con la testa dove sta adesso.
var _real: Dictionary[StringName, StringName] = {}
## Dove arriva ogni colpo rispetto a lui (unità, a piedi fermi), e la strada che fa una spazzata da row_span.x a y.
var _planned: Dictionary[StringName, Vector3] = {}
var _arcs: Dictionary[StringName, PackedVector3Array] = {}
## Di quanto il corpo è fuori posto e girato, e com'era quando è cominciato il movimento.
var _leap: Vector3 = Vector3.ZERO
var _leap_from: Vector3 = Vector3.ZERO
var _turn: float = 0.0
var _turn_from: float = 0.0
var _steps: BossSteps = BossSteps.new()
var _step: float = 0.0
## Con la testa fuori, il collo fra un movimento e l'altro.
var _neck: NeckFlow = NeckFlow.new()
## Da quanto è partito il movimento, fra quanto arrivava allora il colpo (secondi veri), e se sta tornando al suo posto.
var _since: float = 0.0
var _lands_in: float = 0.0
var _homing: bool = false
## La spazzata su tutti: chi prende, dove si pianta e quanto si gira, quando tocca ognuno e quando il primo.
var _row: PackedVector3Array = PackedVector3Array()
var _row_goal: Vector3 = Vector3.ZERO
var _row_turn: float = 0.0
var _row_times: PackedFloat32Array = PackedFloat32Array()
var _row_first: float = 0.0
## Dei getti di Acqua nera: quanti sono già partiti.
var _spits: int = 0
## Da dove passa davvero ogni getto: chi interviene può spostarlo.
var _roads: Dictionary[int, Callable] = {}
## Una testata dopo l'altra: da che secondo del movimento a quale torna indietro, in quanto, e da quanto lo fa.
var _back_from: float = 0.0
var _back_to: float = 0.0
var _back_for: float = 0.0
var _back_time: float = 0.0
## Chi guarda quando non attacca, e per quanto ancora guarda chi ha appena scelto.
var _watched: Vector3 = Vector3.INF
var _pointing: float = 0.0
## A che altezza del corpo si tiene chi ha preso (unità), e quanto deve rimpicciolire per stargli dentro.
var _prey_up: float = 1.0
var _prey_fit: float = 1.0
## La posa con cui minaccerà, se si sa già che attacco farà.
var _threat: StringName = &""
## Sta andando addosso a qualcuno: il movimento sotto è quello da fermo, e i piedi lo seguono (BossSteps).
var _hurries: bool = false


func _ready() -> void:
	scale = Vector3.ONE * config.size
	# I tempi cambiano con la testa: i suoi, non quelli del file.
	config = config.duplicate() as BossModelConfig
	_seeker = model_scene.instantiate() as SeekerModel
	add_child(_seeker)
	# Lo muove lui: il suo tempo e la sua misura vengono da qui.
	_seeker.set_process(false)
	_seeker.scale = Vector3.ONE
	_player = _seeker.player()
	# I movimenti come li ha fatti il forno, e una raccolta sua dove i nomi di BossModel li prendono in prestito:
	# quella del modello è di tutti, e non si tocca.
	_own = _player.get_animation_library(&"")
	_names = _own.duplicate() as AnimationLibrary
	_player.remove_animation_library(&"")
	_player.add_animation_library(&"", _names)
	_mesh = _seeker.mesh_view()
	_skeleton = _seeker.bones()
	_paint = _mesh.material_override as ShaderMaterial
	for k: int in _skeleton.get_bone_count():
		_bones[_skeleton.get_bone_name(k)] = k
	_neck.setup(_skeleton)
	_steps.setup(_seeker, _skeleton, fighter.steps, config.size)
	# L'acqua già in volo non va con lui.
	_seeker.water().top_level = true
	landed.connect(_throw_up)
	_wear(INSIDE)
	reset()


# Da adesso la testa è dentro o fuori: i nomi di BossModel diventano i movimenti di quel momento.
func _wear(form: int) -> void:
	_form = form
	_seeker.head_out(form == OUTSIDE)
	_player.stop()
	_real.clear()
	for id: StringName in SAME:
		_call(id, SAME[id], form)
	for kind: String in fighter.moves:
		if kind == String(CAST):
			_call(CAST, fighter.moves[kind], form)
			_call(StringName(READY + kind), StringName(READY + fighter.moves[kind]), form)
			continue
		for side: String in SIDES:
			_call(StringName(kind + side), fighter.moves[kind], form)
			_call(StringName(READY + kind + side), StringName(READY + fighter.moves[kind]), form)
	_learn_blows()
	_steps.bare()
	for side: String in ["L", "R"]:
		_steps.add("thigh" + side, "shin" + side, "foot" + side, "foot" + side, 0.26, 0 if side == "L" else 1)
	if form == OUTSIDE:
		# Con la testa fuori si appoggia anche alla sinistra.
		_steps.add("armL", "foreL", "handL", "handL", 0.3, 1)


# Il nome id vuol dire questo movimento (nella versione giusta, se la testa è fuori).
func _call(id: StringName, movement: StringName, form: int) -> void:
	if form == OUTSIDE:
		movement = &"out" if movement == SeekerModel.CALM else StringName(READY + SeekerModel.AFTER + movement.trim_prefix(READY)) if movement.begins_with(READY) else StringName(SeekerModel.AFTER + movement)
	# Anche quando il nome è lo stesso: l'altra forma può averlo preso in prestito ("fall" era rimasto "out_fall").
	if _names.has_animation(id):
		_names.remove_animation(id)
	_names.add_animation(id, _own.get_animation(movement))
	_real[id] = movement


# Quando e dove arriva ogni colpo, com'è scritto: lo si guarda una volta sola.
func _learn_blows() -> void:
	_planned.clear()
	_arcs.clear()
	var own: SeekerModelConfig = _seeker.config
	var right: bool = _form == OUTSIDE
	for id: StringName in _real:
		if id.begins_with(READY) or not own.strike_at.has(_real[id]):
			continue
		var at: float = own.water_at[_real[id]][0] if id == CAST else own.strike_at[_real[id]][0]
		config.strike_at[id] = at
		if own.grip_at.has(_real[id]) and (id.begins_with(GRAB) or id.begins_with(ENGULF)):
			config.grip_at[id] = own.grip_at[_real[id]]
		config.loaded_at[String(id).trim_suffix("L").trim_suffix("R").trim_suffix(BOTH) if id != CAST else String(id)] = fighter.loaded_at.get(_real[id], 0.0)
		if id == CAST:
			config.strike_hand[id] = GUT
			continue
		# La spazzata va da sinistra a destra con la mano, da destra a sinistra con la testa.
		config.strike_hand[id] = "FR" if right else "FL"
		_player.play(id, 0.0)
		_player.seek(at, true)
		# Chi viene preso ricade dov'era: il corpo si mette dove lo riprenderebbe.
		_planned[id] = to_local(_seeker.prey().origin if config.grip_at.has(id) else strike_point())
		if String(id).begins_with(SWEEP):
			var arc: PackedVector3Array = PackedVector3Array()
			var time: float = _row_span().x
			while time <= _row_span().y:
				_player.seek(time, true)
				arc.append(to_local(strike_point()))
				time += ROW_STEP
			_arcs[id] = arc
	config.strike_at[FALL] = own.fall_at.y if right else own.fall_at.x
	_player.stop()


func _row_span() -> Vector2:
	return fighter.row_span_outside if _form == OUTSIDE else fighter.row_span_inside


func body_count() -> int:
	return 2


func worn_body() -> int:
	return _form


func wear_body(which: int) -> void:
	_wear(which)
	_found = which == OUTSIDE
	_searches = false
	_leap = Vector3.ZERO
	_turn = 0.0
	_start(IDLE, 0.0)
	advance(0.0)


func _loops(id: String) -> bool:
	return SeekerModel.loops(_real.get(StringName(id), StringName(id)))


func advance(seconds: float) -> void:
	_step += seconds
	_since += seconds
	_pointing = maxf(_pointing - seconds, 0.0)
	if current_movement() == SPLIT and not _player.is_playing():
		_come_out()
	if _is_crossing() and not _player.is_playing():
		_cross_over()
		_start(DIE if _ending else resting(), 0.0)
	elif _found and not _ending and _searches == (_form == OUTSIDE) and _is_free():
		_start(SeekerModel.BACK if _searches else SeekerModel.EMERGE)
	super(seconds)


# Sta rimettendo la testa nella pancia, o la tira di nuovo fuori.
func _is_crossing() -> bool:
	return current_movement() in [SeekerModel.BACK, SeekerModel.EMERGE]


# La testa è dall'altra parte.
func _cross_over() -> void:
	_wear(INSIDE if current_movement() == SeekerModel.BACK else OUTSIDE)
	changed_body.emit()


# Non sta facendo altro, ed è al suo posto.
func _is_free() -> bool:
	return current_movement() in [IDLE, STUCK, STUCK_LEFT] and not is_poised() and _leap.length() < 0.02 and not _hurries


## "Torna a cercare": dopo metà vita rimette la testa nella pancia, appena ha finito quello che sta facendo, e ci resta
## finché la regola non lo lascia. Prima è già lì: si vede solo che non guarda più nessuno.
func pin(on: bool) -> void:
	_pinned = on
	_searches = on and _found
	if not _down and not is_dying() and current_movement() in [IDLE, STUCK, STUCK_LEFT]:
		play(resting())


func pin_seconds() -> float:
	if _searches != (_form == OUTSIDE):
		return 0.0
	var left: float = _player.current_animation_length - _at if is_striking() else 0.0
	return left + length_of(SeekerModel.BACK) + fighter.search_wait


# La testa è uscita, per sempre.
func _come_out() -> void:
	_wear(OUTSIDE)
	_found = true
	changed_body.emit()
	_start(IDLE, 0.0)


func stop_here() -> void:
	_leap = Vector3.ZERO
	_turn = 0.0
	_steps.forget()
	super()


func _start(id: StringName, blend: float = -1.0) -> void:
	if id == HIT and current_movement() == HIT and _player.is_playing() and blend < 0.0:
		# Colpito di nuovo: non ricomincia di scatto, torna indietro fin dove il colpo lo piega, e riparte da lì.
		if _at > fighter.hit_again_at + fighter.hit_again_seconds and _back_time >= _back_for:
			_back_from = _at
			_back_to = fighter.hit_again_at
			_back_for = fighter.hit_again_seconds
			_back_time = 0.0
		return
	if _is_crossing() and not _ending and _player.is_playing():
		# Gli tocca fare altro: la testa è già dov'era diretta.
		_cross_over()
	_leap_from = _leap
	_turn_from = _turn
	_since = 0.0
	_homing = false
	_hurries = false
	_spits = 0
	_back_for = 0.0
	_back_time = 0.0
	if _form == OUTSIDE and blend != 0.0 and _player.is_playing():
		var body: float = blend if blend > 0.0 else config.blends.get(id, config.blend_seconds)
		_neck.leave(clampf(body, fighter.neck_seconds.x, fighter.neck_seconds.y), body)
		_seeker.look_afresh()
	else:
		_neck.forget()
	super(id, blend)
	if id in [STUCK, STUCK_LEFT]:
		# Cerca più in fretta, e non smette.
		_player.speed_scale = fighter.search_pace


# --- Il corpo che va addosso al bersaglio ---

func _finish_pose() -> void:
	var id: StringName = current_movement()
	if not _neck.is_over():
		_seeker.tie_leash(_neck.step(_step, _player.get_animation(id), _player.current_animation_position, fighter.neck_lag))
	if is_gripping():
		# Ce l'ha: i piedi restano dove sono, qualunque cosa succeda al bersaglio.
		pass
	elif _has_target and not _homing and is_striking():
		_leap_at(id)
	else:
		var share: float = _paced(_since / (fighter.home_seconds if _homing else fighter.settle_seconds))
		_leap = _leap_from.lerp(Vector3.ZERO, share)
		_turn = lerpf(_turn_from, _facing(to_local(_target)) if _has_target and is_poised() else 0.0, share)
	_seeker.position = _leap
	_seeker.rotation = Vector3(0.0, _turn, 0.0)
	if _keeps_feet(id):
		_steps.walk(_step)
	else:
		_steps.forget()
	_seeker.watch(gaze_target())
	_seeker.follow(_real.get(id, id), _at, _step)
	_step = 0.0
	if ember > 0.0:
		var gut: Vector3 = joint(GUT)
		paint(&"menace_b", Vector4(gut.x, gut.y, gut.z, ember * fighter.ember_glow))
	else:
		paint(&"menace_b", Vector4.ZERO)


# Verso dove si gira per averlo davanti.
func _facing(at: Vector3) -> float:
	var most: float = deg_to_rad(fighter.turn_degrees)
	return clampf(atan2(at.x, at.z), -most, most)


func _leap_at(id: StringName) -> void:
	var there: Vector3 = to_local(_target)
	var turned: float = _facing(there)
	var goal: Vector3 = Vector3.ZERO
	if _sweeps_all(id):
		turned = _row_turn
		goal = _row_goal
	elif _planned.has(id):
		# Si gira quanto basta perché il punto che colpisce sia sulla strada del bersaglio.
		var planned: Vector3 = _planned[id]
		turned = _facing(there) - atan2(planned.x, planned.z) * 0.5
		goal = there - Basis(Vector3.UP, turned) * planned
	goal.y = 0.0
	goal = goal.limit_length(fighter.leap_most / config.size)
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


# Vero se in questo movimento i piedi li tiene fermi lui: il passo ha già i suoi, e a terra non cammina.
func _keeps_feet(id: StringName) -> bool:
	return not id in [WALK, FALL, DOWNED, RISE, DIE, SPLIT, SeekerModel.BACK, SeekerModel.EMERGE]


func _sweeps_all(id: StringName) -> bool:
	return not _row.is_empty() and String(id).begins_with(SWEEP)


func _aim_in(id: StringName, target: Vector3, seconds: float) -> float:
	if id == CAST and current_movement() == CAST and is_striking() and _spits == 1:
		# Il secondo getto è già in questo movimento.
		_has_landed = false
		_target = target
		_loaded_at = strike_time(CAST)
		_rate = maxf(_loaded_at - _at, 0.01) / maxf(seconds, 0.01)
		return seconds
	if _sweeps_all(id):
		_plan_row(id)
	var now: StringName = current_movement()
	if _form == OUTSIDE and _real.get(id, id) == _real.get(now, now) and is_striking() and not id.begins_with(SWEEP) and id != CAST and seconds > 0.0 and _has_landed and _at < strike_time(now) + fighter.again_within:
		# Una testata dopo l'altra: è già lì addosso. Risale un po' per la strada da cui è scesa, e ricade.
		_target = target
		_lands_in = seconds
		_back_from = _at
		_back_to = strike_time(id) - minf(fighter.again_seconds, seconds * 0.5)
		_back_for = seconds - (strike_time(id) - _back_to)
		_back_time = 0.0
		_leap_from = _leap
		_turn_from = _turn
		_since = 0.0
		_homing = false
		_rate = 1.0
		return seconds
	_lands_in = super(id, target, seconds)
	if config.grip_at.has(id):
		# Deve essere già lì quando lo prende, non quando lo lascia.
		_lands_in = seconds_until(config.grip_at[id])
		return seconds
	return _lands_in


# Fra una testata e l'altra torna indietro nel suo stesso movimento.
func _move_on(seconds: float) -> void:
	if _back_time < _back_for:
		_back_time += seconds
		_at = lerpf(_back_from, _back_to, smoothstep(0.0, 1.0, _back_time / _back_for))
		_player.speed_scale = 1.0
		_player.seek(_at, true)
		if _back_time >= _back_for:
			_has_landed = false
		return
	super(seconds)


## Su tutti conta quando tocca il primo; l'Acqua nera rigetta due volte.
func strike_time(id: StringName) -> float:
	if _sweeps_all(id) and not _row_times.is_empty():
		return _row_first
	if id == CAST and _spits == 1:
		return _seeker.config.water_at[_real[CAST]][1]
	return super(id)


func sweep_row(points: PackedVector3Array) -> bool:
	_row = points
	_row_times.clear()
	return true


func row_reaches(at_point: Vector3) -> float:
	var best: int = 0
	for k: int in _row.size():
		if _flat(_row[k], at_point) < _flat(_row[best], at_point):
			best = k
	return _row_times[best] - _row_first if best < _row_times.size() else 0.0


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# Dove piantarsi perché quello che spazza, girando, passi il più vicino possibile a ognuno.
func _plan_row(id: StringName) -> void:
	var spots: PackedVector3Array = PackedVector3Array()
	var middle: Vector3 = Vector3.ZERO
	for point: Vector3 in _row:
		spots.append(to_local(point))
		middle += spots[-1] / _row.size()
	var hands: PackedVector3Array = PackedVector3Array()
	_row_turn = _facing(middle)
	for hand: Vector3 in _arcs[id]:
		hands.append(Basis(Vector3.UP, _row_turn) * hand)
	var best: float = INF
	var size: float = config.size
	for aside: int in range(-6, 7):
		for on: int in int(fighter.leap_most / 0.4):
			var goal: Vector3 = Basis(Vector3.UP, _row_turn) * Vector3(aside * 0.5, 0.0, on * 0.4) / size
			var worst: float = absi(aside) * 0.025 / size
			for spot: Vector3 in spots:
				if _flat(goal, spot) < fighter.row_room / size:
					worst = INF
					break
				var near: float = INF
				for k: int in range(0, hands.size(), 2):
					near = minf(near, _flat(goal + hands[k], spot))
				worst = maxf(worst, near)
			if worst < best:
				best = worst
				_row_goal = goal
	_row_times.clear()
	_row_first = INF
	for spot: Vector3 in spots:
		var nearest: int = 0
		for k: int in hands.size():
			if _flat(_row_goal + hands[k], spot) < _flat(_row_goal + hands[nearest], spot):
				nearest = k
		_row_times.append(_row_span().x + nearest * ROW_STEP)
		_row_first = minf(_row_first, _row_times[-1])


# --- L'acqua nera ---

## Da lontano rigetta: niente luce in volo né disegno del colpo.
func shoots() -> bool:
	return true


# Il getto parte quando la pancia (o la bocca) si apre, e arriva quando arriva il colpo.
func _throw_up(id: StringName, _where: Vector3) -> void:
	if id != CAST or not _has_target:
		return
	_spits += 1
	# Va dritta verso di lui; se qualcuno la devia si sposta per strada.
	var push: Vector3 = _pushed(_spits - 1)
	_seeker.spit(_target - push, maxf(flight, 0.2))
	_seeker.water().push = _seeker.water().to_local(push) - _seeker.water().to_local(Vector3.ZERO)


# Il getto quanto-esimo prende questa strada.
func shoot(beat: int, road: Callable, _when: Callable, _color: Color) -> void:
	if beat == 0:
		_roads.clear()
	_roads[beat] = road


func stop_shots() -> void:
	_seeker.water().halt()


# Di quanto, arrivando, il getto quanto-esimo viene spostato di lato (la sua strada, senza nessuno di mezzo, è una
# parabola: da tre punti si sa dove sarebbe finita).
func _pushed(beat: int) -> Vector3:
	if not _roads.has(beat):
		return Vector3.ZERO
	var road: Callable = _roads[beat]
	var first: Vector3 = road.call(0.0)
	if not first.is_finite():
		return Vector3.ZERO
	var half: Vector3 = road.call(0.5)
	var bow: Vector3 = (first - (road.call(0.25) as Vector3) * 2.0 + half) * 8.0
	var straight: Vector3 = half * 2.0 - bow * 0.5 - (first - bow)
	return ((road.call(1.0) as Vector3) - straight) * Vector3(1.0, 0.0, 1.0)


func throat() -> Vector3:
	return _seeker.mouth()


# --- Chi prende e si mette dentro ---

func engulfs() -> bool:
	return true


func fit_prey(up: float, side: float) -> void:
	_prey_up = up
	_prey_fit = minf(fighter.gut_room / maxf(side, 0.01), 1.0)


# Quanto è grande adesso chi ha preso (larghezza, altezza): entrando rimpicciolisce finché ci sta, dalla bocca passa strizzato.
func grip_shape() -> Vector2:
	var at: Transform3D = _seeker.prey()
	var passes: float = clampf(at.basis.get_scale().x / global_basis.get_scale().x, 0.0, 1.0)
	var far: float = at.origin.distance_to(joint(GUT)) / config.size
	var inside: float = 1.0 - smoothstep(fighter.gut_near.x, fighter.gut_near.y, far)
	# Nel collo non si vede.
	var size: float = lerpf(1.0, _prey_fit, maxf(inside, 1.0 - passes)) * smoothstep(0.05, 0.4, passes)
	return Vector2(lerpf(fighter.mouth_squeeze.x, 1.0, passes), lerpf(fighter.mouth_squeeze.y, 1.0, passes)) * maxf(size, 0.02)


# Dove sta chi ha preso, per il punto da cui lo tiene. È una figura piatta: si gira solo come si vedrebbe da chi guarda.
func grip() -> Transform3D:
	var at: Transform3D = _seeker.prey()
	var up: Vector3 = at.basis.y.normalized()
	var flat: Vector2 = Vector2(up.dot(hold_view.x), up.dot(hold_view.y))
	# A terra si conta dai piedi; in mano e nella pancia, dal mezzo di chi ci sta.
	var far: float = at.origin.distance_to(joint(GUT)) / config.size
	var inside: float = 1.0 - smoothstep(fighter.gut_near.x, fighter.gut_near.y, far)
	var lifted: float = smoothstep(0.0, 0.5, to_local(at.origin).y)
	var half: float = lerpf(lerpf(_prey_up, fighter.prey_half.x * config.size, lifted), fighter.prey_half.y * config.size, inside)
	return Transform3D(Basis(hold_view.z.normalized(), atan2(-flat.x, flat.y) * minf(flat.length(), 1.0)), at.origin + up * half)


func fit_grip(_width: float) -> float:
	return 1.0


func real_movement() -> StringName:
	return _real.get(current_movement(), current_movement())


# --- Chi guarda ---

func watch(at_point: Vector3) -> void:
	_watched = at_point


## Dove tiene gli occhi adesso: su chi attacca o ha appena scelto, se no su chi gli si è detto.
func gaze_target() -> Vector3:
	if _pinned and not is_poised() and not is_striking():
		# È tornato a cercare: non guarda nessuno.
		return Vector3.INF
	return _target if _has_target and (_pointing > 0.0 or is_poised() or is_striking() or _watched == Vector3.INF) else _watched


## Lo sceglie: prima di metà vita si voltano gli occhi nella pancia, lui no. Non smette di fare quello che fa.
func aim(id: StringName, target: Vector3) -> void:
	if not id in [POINT, POINT_LEFT]:
		super(id, target)
		return
	if current_movement() != IDLE:
		_start(IDLE)
	_target = target + Vector3.UP * 0.5
	_has_target = true
	_pointing = fighter.point_seconds


## Gli occhi che contano: nella pancia finché la testa è dentro, poi i suoi. handFL e handFR è quello con cui colpisce.
func joint(bone: String) -> Vector3:
	var side: int = EYE_BONES.find(bone)
	if side >= 0 and _form == INSIDE:
		bone = fighter.belly_eyes[side]
	elif bone == CAGE_BONE:
		# Con la testa fuori l'acqua sale per il collo: si guarda lì.
		bone = GUT if _form == INSIDE else THROAT
	elif bone.begins_with("handF"):
		return palm(bone)
	elif bone == "hand" + GUT:
		return throat()
	return super(bone)


# --- Quello che colpisce ---

func strike_point() -> Vector3:
	return palm(hand_of(current_movement()))


## Il palmo della sinistra, o la faccia. L'Acqua nera esce dalla pancia o dalla bocca.
func palm(_arm: String) -> Vector3:
	if is_gripping():
		return _seeker.mouth()
	if _form == OUTSIDE:
		return _seeker.face(fighter.face_ahead)
	return joint(fighter.palm_bones[0]).lerp(joint(fighter.palm_bones[1]), 0.5)


## Vero con la testa fuori: è lei che arriva addosso.
func bites() -> bool:
	return _form == OUTSIDE


# In agguato alza la testa o la porta di lato: contano tutte quelle pose.
func looming() -> Array[StringName]:
	return [LOOM, &"ready_slamL", &"ready_sweepL", &"ready_cast", &"ready_grabL", &"ready_engulfL"]


func announce(attack: BossAttackData) -> void:
	_threat = &""
	if attack != null:
		match attack.gesture:
			BossAttackData.Gesture.SWEEP:
				_threat = &"ready_sweepL"
			BossAttackData.Gesture.CAST:
				_threat = &"ready_cast"
			BossAttackData.Gesture.GRAB:
				_threat = &"ready_grabL"
			BossAttackData.Gesture.ENGULF:
				_threat = &"ready_engulfL"
			_:
				_threat = &"ready_slamL"


func looming_now() -> Array[StringName]:
	return looming() if _threat.is_empty() else [_threat] as Array[StringName]


## In agguato si gira verso chi ha puntato.
func leans_to_target() -> bool:
	return true


# La luce rossa gliela dà il suo corpo (SeekerModel), che sa quale parte colpisce.
func _light_menace(_delta: float) -> void:
	pass


# --- Quello che per lui è diverso ---

func run(speed: float) -> void:
	if speed < 0.0 and is_striking():
		# Finito il colpo torna al suo posto a passi, all'indietro: il gesto intanto finisce da sé.
		_leap_from = _leap
		_turn_from = _turn
		_since = 0.0
		_homing = true
		return
	# Da fermo in piedi: dove va il corpo, i piedi lo seguono coi loro passi.
	_poised = &""
	_has_target = false
	if not current_movement() in [IDLE, RUN]:
		_start(IDLE)
	_hurries = true


func current_movement() -> StringName:
	var id: StringName = super()
	return RUN if _hurries and id == IDLE else id


func walk(speed: float) -> void:
	_stride(WALK, speed * length_of(WALK) / _seeker.config.walk_way)


## La testa esce. Se è già fuori si tende soltanto.
func split() -> void:
	if _found:
		_poised = &""
		play(LOOM)
		return
	super()


func split_seconds() -> float:
	return config.strike_at[SPLIT] if not _found else 0.5


func die() -> void:
	ember = 0.0
	_ending = true
	if current_movement() == SeekerModel.EMERGE:
		# La sta già tirando fuori: finisce, e poi.
		_pinned = false
		_has_target = false
		return
	if _form == INSIDE and current_movement() != SPLIT:
		# La testa prima deve uscire.
		_poised = &""
		_pinned = false
		_has_target = false
		_down = false
		_start(SeekerModel.EMERGE, config.die_blend_seconds)
		_player.speed_scale = fighter.hasty
		return
	if _form == INSIDE:
		_wear(OUTSIDE)
	super()


## Con la testa ancora dentro la fine comincia dopo che l'ha tirata fuori: meno di zero.
func death_start() -> float:
	return super() if _form == OUTSIDE or current_movement() == SPLIT else -length_of(SeekerModel.EMERGE) / fighter.hasty


func is_dying() -> bool:
	return current_movement() == DIE or (_ending and current_movement() == SeekerModel.EMERGE)


func fall() -> void:
	ember = 0.0
	_searches = false
	super()


func reset() -> void:
	_found = false
	_searches = false
	_ending = false
	_wear(INSIDE)
	_leap = Vector3.ZERO
	_turn = 0.0
	_steps.forget()
	_row = PackedVector3Array()
	_watched = Vector3.INF
	_pointing = 0.0
	_seeker.water().clear()
	paint(&"eyes_out", 0.0)
	super()


func is_face_open() -> bool:
	return _form == OUTSIDE


## Quanto la testa è fuori dalla pancia, misurata: prima di metà vita zero, in qualunque movimento.
func face_gap() -> float:
	var head: Vector3 = _skeleton.get_bone_global_pose(_bones["head"]).origin
	return maxf(head.distance_to(_skeleton.get_bone_global_pose(_bones[GUT]).origin) - IN_GUT, 0.0)


## Dentro non ha niente che si disfi: a finire sono gli occhi, che si spengono uno a uno.
func cage_gone() -> float:
	return eyes_out() / EYES_ALL


func eyes_out() -> float:
	return EYES_ALL * _seeker.eyes_shut(_at) if current_movement() == DIE else 0.0


func glow() -> float:
	return 0.0


func paint(what: StringName, value: Variant) -> void:
	if what == &"eye_glow":
		_seeker.eye_light = value
	_seeker.paint(what, value)


func shade(what: StringName, value: Variant) -> void:
	_seeker.shade(what, value)


func teach(terrain: TerrainData) -> void:
	_seeker.teach(terrain)


## Quello che appoggia a terra, e sotto che altezza (nel mondo) è appoggiato.
func soles() -> PackedStringArray:
	return ["footL", "footR"] if _form == INSIDE else ["footL", "footR", "handL"]


func sole_height(_foot: String) -> float:
	return 0.28 * config.size
