class_name DuelBossBody
extends DuelBoss
## Il boss col suo corpo in 3D (BossModel, dai dati di BossBodyData). Il riquadro della figura resta
## come misura per inquadrature, anelli e scritte, e non si disegna. Quello che per uno sprite è una
## piega qui è un movimento vero: indica chi colpirà, si piega se colpito, crolla, apre la faccia,
## muore. Guarda sempre la squadra. È come DuelTamer, che è il domatore.

## Con cosa si può interrompere quello che sta facendo per farlo piegare o indicare.
const IDLING: Array[StringName] = [BossModel.IDLE, BossModel.STUCK, BossModel.TWITCH, BossModel.POINT, BossModel.POINT_LEFT, BossModel.LOOM, BossModel.HIT]
## Dove stanno volto e gabbia nel suo corpo, visto da davanti, con lo zero in basso.
const EYES_ZONE: Rect2 = Rect2(0.3, 0.45, 0.4, 0.5)
## Quanto è largo un occhio, in unità, e quanto resta libero attorno.
const EYE_SIDE: float = 0.22
const LOOM_LOOKS: int = 6
## Quanto dura al massimo la sua fine.
const LONGEST: float = 6.0
## Il colpo che fa ogni gesto (CAST non ha la mano).
const STRIKES: Dictionary[BossAttackData.Gesture, String] = {BossAttackData.Gesture.SLAM: BossModel.SLAM, BossAttackData.Gesture.SWEEP: BossModel.SWEEP, BossAttackData.Gesture.SNAP: BossModel.SNAP, BossAttackData.Gesture.GRAB: BossModel.GRAB, BossAttackData.Gesture.POUND: BossModel.POUND}

var _body: BossBodyData
## Dove sta il corpo: segue la posa, ma dritto nel mondo e non girato verso la camera.
var _stand: Node3D
var _model: BossModel
var _facing: Basis = Basis.IDENTITY
## Dove sono gli occhi quando sta fermo, rispetto ai piedi.
var _rest_eyes: PackedVector3Array = PackedVector3Array()
## E quando sta sospeso sul bersaglio (allarme), in LOOM_LOOKS momenti.
var _loom_eyes: PackedVector3Array = PackedVector3Array()
var _eye_light: float = 1.0
var _since_hit: float = INF
var _hit_wait: Tween
## L'attacco in corso: i colpi che mancano, da quanto è cominciato, dove vanno a finire.
var _blows: Array[Blow] = []
## Con che mano arriva ogni colpo.
var _sides: PackedStringArray = PackedStringArray()
var _attack_time: float = 0.0
var _blow_at: Vector3 = Vector3.ZERO
var _kind: BossAttackData.Gesture = BossAttackData.Gesture.SLAM
## L'attacco che sta per fare e con che mano comincia: in agguato tiene già quella (vuoto = non lo sa).
var _next: BossAttackData
var _next_side: String = ""
var _next_at: Vector3 = Vector3.ZERO
var _next_all: bool = false
## Per quanto ancora sta alzando il braccio, all'inizio dell'agguato.
var _raising: float = 0.0
## Chi afferra la presa, il colore dell'attacco, le schegge che fa saltare.
var _prey: DuelFigure
## Quanto chi è in mano va stretto di lato in più perché ci stia.
var _tight: float = 1.0
var _chip_tint: Color = Color.WHITE
var _rubble: DuelRubble


## I pugni a bersagli diversi: dove cade ognuno, e quello in corso.
var _spots: PackedVector3Array = PackedVector3Array()
var _spot: int = 0
## La spazzata che prende tutti: i due capi della strada della mano, e il colpo in corso.
var _path: PackedVector3Array = PackedVector3Array()
var _passing: Blow


## Un colpo dell'attacco: quando comincia, quando arriva, con che mano.
class Blow:
	var starts: float = 0.0
	var lands: float = 0.0
	var side: String = ""


func dress(boss: BossData, corruption: CorruptionConfig, _shader: Shader, config: DuelStageConfig) -> void:
	_data = boss
	_body = boss.shown_body()
	_corruption = corruption
	setup(null, _body.height, config.boss_at, false, config)
	layers = 0
	_shadow.layers = 0
	var way: Vector3 = -config.line()
	_facing = Basis(Vector3.UP, atan2(way.x, way.z))
	_stand = Node3D.new()
	_stand.name = "Stand"
	_stand.top_level = true
	add_child(_stand)
	_model = _body.duel_scene.instantiate() as BossModel
	_stand.add_child(_model)
	_model.shade(&"shadow_reach", config.shadow_reach)
	_model.shade(&"shadow_color", config.shadow_color)
	_model.paint(&"moon_direction", config.moon_direction)
	_eye_light = corruption.eye_glow if corruption != null else 1.0
	paint(&"eye_glow", _eye_light)
	pose()
	for eye: Vector3 in _model.eyes():
		_rest_eyes.append(eye - home)
	# Sospeso sul bersaglio dondola: si guarda in più momenti.
	_model.play(BossModel.LOOM)
	for k: int in LOOM_LOOKS:
		_model.advance(_model.length_of(BossModel.LOOM) / LOOM_LOOKS)
		for eye: Vector3 in _model.eyes():
			_loom_eyes.append(eye - home)
	_model.reset()
	_model.gripped.connect(_on_gripped)
	_rubble = DuelRubble.new()
	add_child(_rubble)


func model() -> BossModel:
	return _model


func paint(what: StringName, value: Variant) -> void:
	super(what, value)
	if _model == null:
		return
	_model.paint(what, value / _eye_light if what == &"eye_glow" else value)
	if what == &"gone":
		_model.shade(what, value)


func advance(delta: float) -> void:
	super(delta)
	_since_hit += delta * speed
	_attack_time += delta * speed
	# Il braccio si carica a tempo vero, e lì il mondo rallentato lo ferma.
	_model.on_sim_speed_changed(speed * (1.0 if _raising > 0.0 else drag))
	_raising -= delta * speed
	_model.hold_view = _view
	_rubble.speed = speed * drag
	_rubble.advance(delta)
	while not _blows.is_empty() and _attack_time >= _blows[0].starts:
		_strike(_blows.pop_front())
	if _passing != null and _model.is_striking():
		_model.retarget(_landing())


func pose() -> void:
	super()
	if _stand == null:
		return
	var give: float = _body.give
	# A terra non lo sposta più nessuno; un corpo così grande, in piedi, poco.
	var able: float = 0.0 if _model.is_down() or _model.is_dying() else 1.0
	var shape: Vector2 = Vector2.ONE.lerp(squash * swell * crush, give * able)
	var mood: Vector4 = _mood() * give * able
	var bent: Basis = Basis(_view.z.normalized(), deg_to_rad((lean + bend + rest_bend) * give * able + mood.z)) * _facing
	_stand.global_transform = Transform3D(bent.scaled_local(Vector3(shape.x, shape.y, shape.x)),
			feet + Vector3(rush.x, 0.0, rush.z) + (knock + _mood_step()) * give * able + Vector3.UP * (lift + mood.y * side) + _view.x * jolt)


# --- Gli occhi ---

func eyes_point() -> Vector3:
	var sum: Vector3 = Vector3.ZERO
	var eyes: PackedVector3Array = _model.eyes()
	for eye: Vector3 in eyes:
		sum += eye / eyes.size()
	return sum


# Il corpo sta davanti e dietro al suo riquadro: conta dove gli occhi si vedono, non dove sono.
func eyes_boxes(_band: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var flat: Transform3D = global_transform.affine_inverse()
	var from: Vector3 = flat * get_viewport().get_camera_3d().global_position
	var room: float = EYE_SIDE / side + EYES_ROOM * 0.5
	for eye: Vector3 in _model.eyes():
		var at: Vector3 = flat * eye
		var on: Vector3 = from.lerp(at, from.z / (from.z - at.z)) / side
		out.append(Rect2(0.5 + on.x, 0.5 - on.y, 0.0, 0.0).grow(room))
	return out


func eyes_zone(body: Rect2) -> Rect2:
	return Rect2(body.position + body.size * EYES_ZONE.position, body.size * EYES_ZONE.size)


# Le mani restano a terra: nell'allarme non si stacca.
func eyes_seen(shot: DuelShot, at: Vector3, _raised: float, degrees: float, screen: Vector2) -> Rect2:
	return super(shot, at, 0.0, degrees, screen)


func _eye_places(standing: Basis, degrees: float) -> PackedVector4Array:
	var out: PackedVector4Array = PackedVector4Array()
	# degrees dice quanto è slanciato nell'allarme: lui non si piega, passa a stare sospeso.
	var share: float = clampf(degrees / maxf(_config.alarm_lean, 0.01), 0.0, 1.0)
	var bent: Basis = Basis(standing.z.normalized(), deg_to_rad(lean * _body.give))
	for k: int in _loom_eyes.size():
		var place: Vector3 = bent * _rest_eyes[k % _rest_eyes.size()].lerp(_loom_eyes[k], share)
		out.append(Vector4(place.x, place.y, place.z, EYE_SIDE))
	return out


func body_box() -> Rect2:
	return Rect2(0.0, 0.0, 1.0, 1.0)


# --- Quello che gli succede ---

func recoil(push: Vector3, delay: float = 0.0) -> void:
	super(push, delay)
	_flinch(delay)


func react(how: DuelReaction, push: Vector3, strength: float = 1.0, side_way: float = 1.0) -> void:
	super(how, push, strength, side_way)
	_flinch(0.0)


# Si piega, se non sta facendo qualcosa che conta di più. Tanti colpi di fila lo piegano ogni tanto.
func _flinch(delay: float) -> void:
	if delay > 0.0:
		_run().tween_callback(_flinch.bind(0.0)).set_delay(delay)
	elif _since_hit >= _body.hit_rest_seconds and _is_idling():
		_since_hit = 0.0
		_model.play(BossModel.HIT)


func _is_idling() -> bool:
	return not _model.is_down() and not _model.is_dying() and (_model.is_poised() or IDLING.has(_model.current_movement()))


## Minaccia: indica chi ha nel mirino.
func play(gesture: DuelGesture, way: Vector3, strength: float = 1.0) -> void:
	super(gesture, way, strength)
	prepare(home + way * _config.boss_at.distance_to(_config.tamer_at), 0.0)


# Indica con la mano piccola dalla parte di quella che colpirà.
func prepare(at: Vector3, _seconds: float) -> void:
	if _is_idling() and not _model.is_pinned():
		var side: String = _next_side if _next != null else _model.side_of(at)
		_model.aim(BossModel.POINT_LEFT if side == "L" else BossModel.POINT, at + Vector3.UP)


func choose(attack: BossAttackData, at: Vector3, all: bool) -> void:
	_next = attack
	_next_at = at
	_next_all = all
	_next_side = _first_side(attack, at, all) if attack != null else ""


# Con che mano comincia: quella dalla parte del bersaglio, o la sinistra se la destra è incastrata a
# terra. Da lontano indica sempre con la piccola di destra.
func _first_side(attack: BossAttackData, at: Vector3, all: bool) -> String:
	if not STRIKES.has(_gesture_of(attack, all)):
		return "R"
	if attack.both_hands and not all:
		return BossModel.BOTH
	return "L" if _model.is_pinned() else _model.side_of(at)


# Presa e pugni restano quello che sono anche se prendono tutti: gli altri li butta giù l'urto.
func _gesture_of(attack: BossAttackData, all: bool) -> BossAttackData.Gesture:
	return BossAttackData.Gesture.SWEEP if all and not attack.gesture in [BossAttackData.Gesture.GRAB, BossAttackData.Gesture.POUND] else attack.gesture


# In agguato: il braccio è già carico per il colpo che sta per fare.
func _lie_in_wait() -> void:
	if _next == null:
		_model.play(BossModel.LOOM)
		return
	_raising = _model.config.poise_seconds
	var gesture: BossAttackData.Gesture = _gesture_of(_next, _next_all)
	_model.poise(StringName(STRIKES[gesture] + _next_side) if STRIKES.has(gesture) else BossModel.CAST, _next_at + Vector3.UP)


# Si alza sulle braccia e incombe, senza schiacciarsi come uno sprite; hop_home, lunge e il primo
# colpo lo riportano calmo.
func rear_up(_seconds: float) -> void:
	if _is_idling():
		_model.play(BossModel.LOOM)


func hop_home(height: float, seconds: float) -> void:
	super(height, seconds)
	_settle_down()


func lunge(offset: Vector3, out: float, back: float) -> void:
	super(offset, out, back)
	_settle_down()


func _settle_down() -> void:
	_model.calm()
	if _model.current_movement() == BossModel.LOOM:
		_model.play(BossModel.IDLE)


func go_down(down: bool, at_once: bool) -> float:
	super(down, at_once)
	_blows.clear()
	if not down:
		if not _model.is_down():
			return 0.0
		_model.rise()
		return _model.length_of(BossModel.RISE)
	if at_once:
		_model.lie()
	else:
		_model.fall()
	return 0.0


func touch_down_seconds() -> float:
	return _model.config.strike_at[BossModel.FALL]


func falls_slowly() -> bool:
	return false


func rising_seconds() -> float:
	return _model.length_of(BossModel.RISE) - _model.position_in_movement() if _model.current_movement() == BossModel.RISE else 0.0


func enrage() -> float:
	_model.split()
	return _model.config.strike_at[BossModel.SPLIT]


func ending_seconds(_seconds: float) -> float:
	return _body.end_seconds - _model.death_start()


func ending_beats() -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	for beat: float in _body.end_beats:
		if beat > _model.death_start():
			out.append(beat - _model.death_start())
	out.append(_model.config.strike_at[BossModel.DIE] - _model.death_start())
	return out


func perish(_seconds: float) -> void:
	_blows.clear()
	_model.die()


# --- Attacca ---

# Ogni colpo ha il suo gesto, e la mano arriva quando arriva il colpo. In una raffica le mani si danno
# il cambio: una parte appena l'altra ha toccato. Da lontano conta quando il colpo scatta, non quando
# arriva. Un colpo che prende tutti è una spazzata.
func attack(attack: BossAttackData, at: Vector3, _way: Vector3, impacts: PackedFloat32Array, ahead: float, all: bool) -> void:
	_blows.clear()
	_sides.clear()
	_passing = null
	_spot = -1
	_attack_time = 0.0
	_blow_at = at
	if attack == null or _model.is_down() or _model.is_dying():
		return
	_kind = _gesture_of(attack, all)
	_model.far_reach = not _spots.is_empty() or not _path.is_empty()
	_chip_tint = attack.type.color if attack.type != null else Color.WHITE
	# La mano che ha fatto vedere in agguato, anche se intanto il bersaglio si è spostato.
	var side: String = _next_side if _next == attack and _next_all == all else _first_side(attack, at if _spots.is_empty() else _spots[0], all)
	_next = null
	var free_at: float = 0.0
	for impact: float in impacts:
		var blow: Blow = Blow.new()
		blow.lands = impact if STRIKES.has(_kind) else impact - ahead * _body.cast_share
		blow.starts = free_at
		blow.side = side
		_blows.append(blow)
		_sides.append(side)
		free_at = blow.lands + _body.blow_hold
		if side != BossModel.BOTH:
			side = "R" if side == "L" else "L"


func _strike(blow: Blow) -> void:
	var seconds: float = maxf(blow.lands - _attack_time, 0.05)
	_spot += 1
	_passing = blow if _kind == BossAttackData.Gesture.SWEEP and _path.size() == 2 else null
	if STRIKES.has(_kind):
		_model.strike(STRIKES[_kind], _landing(), seconds, blow.side)
	else:
		_model.cast_at(_landing(), seconds)


# Il punto che la mano deve toccare: a terra se schiaccia, a mezza altezza se spazza o afferra.
# Chi è lì e non ha niente davanti lo prende in mezzo al corpo (l'altezza di _blow_at).
func _landing() -> Vector3:
	if _kind == BossAttackData.Gesture.GRAB and _prey != null and not _model.is_gripping():
		return _prey.grip_point()
	if _passing != null:
		return _path_at(_passing)
	if _kind == BossAttackData.Gesture.POUND and not _spots.is_empty():
		var spot: Vector3 = _spots[clampi(_spot, 0, _spots.size() - 1)]
		return Vector3(spot.x, _body.blow_heights[_kind], spot.z)
	var aims_body: bool = _blow_at.y > 0.0 and _kind in [BossAttackData.Gesture.SWEEP, BossAttackData.Gesture.SNAP]
	return Vector3(_blow_at.x, _blow_at.y if aims_body else _body.blow_heights[_kind], _blow_at.z)


# Dov'è adesso la mano che passa su tutti: tocca il primo quando il colpo arriva, e l'ultimo poco dopo.
# L'ultimo tratto lo fa già il gesto da sé.
func _path_at(blow: Blow) -> Vector3:
	var ends: PackedVector3Array = _path.duplicate()
	if blow.side == "R":
		ends.reverse()
	var across: Vector3 = ends[1] - ends[0]
	var gone: float = clampf((_attack_time - blow.lands) / _body.sweep_seconds, 0.0, 1.0)
	return ends[0] + across.normalized() * maxf(across.length() - _body.sweep_carry, 0.0) * gone


# Fra quanto la mano che passa su tutti arriva a figure.
func _reached_in(figure: DuelFigure) -> float:
	var across: Vector3 = _path[1] - _path[0]
	var share: float = clampf((figure.home - _path[0]).dot(across) / maxf(across.length_squared(), 0.01), 0.0, 1.0)
	return (1.0 - share if _model.striking_arm() == "FR" else share) * _body.sweep_seconds


func scatter(spots: PackedVector3Array) -> void:
	_spots = spots
	if _model.is_striking() and _kind == BossAttackData.Gesture.POUND and not spots.is_empty() and _spot >= 0:
		_model.retarget(_landing())


## path: il capo dalla parte della sua mano sinistra, poi l'altro.
func pass_over(path: PackedVector3Array) -> void:
	_path = path
	if path.size() == 2 and to_model(path[0]).x < to_model(path[1]).x:
		_path.reverse()


func to_model(at: Vector3) -> Vector3:
	return _model.to_local(at)


# Ce l'ha in mano: da adesso il bersaglio è dove lo schianterà.
func _on_gripped() -> void:
	if _prey != null:
		_rubble.burst(_prey.home, _body.rubble_count / 3, Vector3.ZERO, _body.rubble_color, _chip_tint)
	# La mano si stacca da lì solo quando comincia ad alzarsi.
	_run().tween_callback(func() -> void:
		if _model.is_gripping():
			_model.retarget(_landing())).set_delay(1.2)


func hits_by_hand() -> bool:
	return STRIKES.has(_kind)


func moves_first(on: bool) -> void:
	_model.process_priority = -1 if on else 0


func strikes_again() -> bool:
	return not _blows.is_empty()


func seizes() -> bool:
	return _kind == BossAttackData.Gesture.GRAB


func set_prey(figure: DuelFigure) -> void:
	_prey = figure
	_tight = _model.fit_grip(figure.grip_width() * _body.squeeze.x)


func is_holding() -> bool:
	return _model.is_gripping()


func holding() -> Transform3D:
	return _model.grip()


func grip_shape() -> Vector2:
	return Vector2(_body.squeeze.x * _tight, _body.squeeze.y)


# Chi la prende incassa come vuole il gesto: schiacciato, sbattuto via, stretto.
func hand_lands(figure: DuelFigure, alive: bool) -> void:
	var wait: float = _reached_in(figure) if _passing != null else 0.0
	if wait > 0.01:
		_run().tween_callback(_hand_lands.bind(figure, alive)).set_delay(wait)
	else:
		_hand_lands(figure, alive)


func _hand_lands(figure: DuelFigure, alive: bool) -> void:
	var way: Vector3 = Vector3.ZERO
	match _kind:
		BossAttackData.Gesture.SWEEP:
			# Dalla parte opposta a quella da cui arriva la mano, e un po' via da lui.
			var across: Vector3 = _facing.x * (-1.0 if _model.striking_arm() == "FL" else 1.0)
			way = (across + _facing.z * 0.6 + Vector3.UP * 0.45).normalized()
		BossAttackData.Gesture.SNAP:
			way = (Vector3.UP * 0.8 - _facing.z * 0.6).normalized()
	if alive and _kind < _body.victims.size() and _body.victims[_kind] != null:
		figure.react(_body.victims[_kind], way, 1.0, -signf(way.dot(_view.x)) if way.dot(_view.x) != 0.0 else 1.0)
	var many: int = _body.rubble_count * (2 if _kind == BossAttackData.Gesture.GRAB or _sides.has(BossModel.BOTH) else 1)
	_rubble.burst(figure.home, many, way * Vector3(1.0, 0.0, 1.0), _body.rubble_color, _chip_tint)


func rubble() -> DuelRubble:
	return _rubble


func blow_moves(at: Vector3) -> void:
	_blow_at = at
	if _model.is_striking() and not (seizes() and not _model.is_gripping()):
		_model.retarget(_landing())


func blow_stopped() -> void:
	if STRIKES.has(_kind) and _model.is_striking():
		_model.rebound()


func throws_from(hit: int) -> Vector3:
	return _model.palm("F" + _sides[hit]) if STRIKES.has(_kind) and hit < _sides.size() else _model.joint(BossModel.CAGE_BONE)


func recover_seconds() -> float:
	return _body.recover_seconds if _model.is_striking() else 0.0


# Corre sulle quattro mani, resta sospeso sul bersaglio col volto vicino, torna correndo.
func alarm_moves(phase: DuelAlarm.Phase, ground_speed: float) -> void:
	if _model.is_down() or _model.is_dying() or _model.is_pinned():
		return
	match phase:
		DuelAlarm.Phase.SURGE, DuelAlarm.Phase.BACK:
			_model.run(ground_speed)
		DuelAlarm.Phase.CREEP:
			_lie_in_wait()
		DuelAlarm.Phase.NONE:
			_model.calm()
			if _model.current_movement() == BossModel.RUN:
				_model.play(BossModel.IDLE)


# --- Le regole della creatura che c'è nei numeri ---

func plant(on: bool) -> void:
	_model.pin(on)


func charge(on: bool) -> void:
	_model.ember = _body.charged_glow if on else 0.0


func ask() -> void:
	if _is_idling() and not _model.is_pinned():
		_model.play(BossModel.TWITCH)
