class_name DuelBoss
extends DuelFigure
## Il boss nel duello, col suo corpo in 3D (BossModel, dai dati di BossBodyData): una figura come le
## altre, che in più sa dove ha gli occhi e fa le cose che fa solo lui (va a terra, ruggisce, si
## infuria, finisce). Il regista (DuelStage) gliele chiede. Il riquadro della figura resta
## come misura per inquadrature, anelli e scritte, e non si disegna. Quello che per un mostro è una
## piega qui è un movimento vero: indica chi colpirà, si piega se colpito, crolla, apre la faccia,
## muore. Guarda sempre la squadra. È come DuelTamer, che è il domatore.

## Con cosa si può interrompere quello che sta facendo per farlo piegare o indicare.
const IDLING: Array[StringName] = [BossModel.IDLE, BossModel.STUCK, BossModel.TWITCH, BossModel.POINT, BossModel.POINT_LEFT, BossModel.LOOM, BossModel.HIT]
## Dove stanno volto e gabbia nel suo corpo, visto da davanti, con lo zero in basso.
const EYES_ZONE: Rect2 = Rect2(0.3, 0.45, 0.4, 0.5)
## Quanto è largo un occhio, in unità, e quanto resta libero attorno.
const EYE_SIDE: float = 0.22
const EYES_ROOM: float = 0.02
## A terra: di quanto si abbassa il riquadro (lì finiscono scritte e anelli).
const DOWNED_SHAPE: Vector2 = Vector2(1.15, 0.45)
const LOOM_LOOKS: int = 6
## Il colpo che fa ogni gesto (CAST non ha la mano).
const STRIKES: Dictionary[BossAttackData.Gesture, String] = {BossAttackData.Gesture.SLAM: BossModel.SLAM, BossAttackData.Gesture.SWEEP: BossModel.SWEEP, BossAttackData.Gesture.SNAP: BossModel.SNAP, BossAttackData.Gesture.GRAB: BossModel.GRAB, BossAttackData.Gesture.POUND: BossModel.POUND, BossAttackData.Gesture.MAW: BossModel.MAW, BossAttackData.Gesture.LEASH: BossModel.LEASH, BossAttackData.Gesture.ENGULF: BossModel.ENGULF}

var _body: BossBodyData
var _corruption: CorruptionConfig
var _eyes: Tween
## Dove sta il corpo: segue la posa, ma dritto nel mondo e non girato verso la camera.
var _stand: Node3D
var _model: BossModel
var _facing: Basis = Basis.IDENTITY
## Dove sono gli occhi quando sta fermo, rispetto ai piedi, per ogni corpo che ha.
var _rest_eyes: Array[PackedVector3Array] = []
## E quando sta sospeso sul bersaglio (allarme), in LOOM_LOOKS momenti.
var _loom_eyes: Array[PackedVector3Array] = []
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
var _voice: DuelVoice
## Tiene il domatore sotto la zampa (DuelCaptive): sta fermo dov'è, qualunque cosa gli arrivi.
var _keeps: bool = false
## Tiene qualcuno per la sciarpa (DuelLeash), che sta lì.
var _leashing: bool = false
var _leash_at: Vector3 = Vector3.ZERO
## Chi guarda quando non sta attaccando.
var _watched: DuelFigure
## Entra a terra ma già col volto su, a questo secondo di STIR (meno di zero = steso e basta).
var wakes_from: float = -1.0


## I pugni a bersagli diversi: dove cade ognuno, e quello in corso.
var _spots: PackedVector3Array = PackedVector3Array()
var _spot: int = 0
## La spazzata che prende tutti: i due capi della strada della mano, e il colpo in corso.
## Vero se li prende tutti da fermo, girando il braccio (BossModel.sweep_row).
var _in_row: bool = false
var _path: PackedVector3Array = PackedVector3Array()
var _passing: Blow


## Un colpo dell'attacco: quando comincia, quando arriva, con che mano.
class Blow:
	var starts: float = 0.0
	var lands: float = 0.0
	## Da quando scatta a quando arriva addosso (da vicino 0).
	var flight: float = 0.0
	var side: String = ""


## Lo mette al suo posto, dopo averlo aggiunto alla scena.
func dress(boss: BossData, corruption: CorruptionConfig, config: DuelStageConfig) -> void:
	_body = boss.body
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
	for which: int in _model.body_count():
		_model.wear_body(which)
		_learn_eyes()
	_model.reset()
	# Per le prove: chi cambia corpo a metà vita comincia già col secondo.
	if OS.get_cmdline_user_args().has("--boss-torn"):
		_model.wear_body(_model.body_count() - 1)
	_model.gripped.connect(_on_gripped)
	_rubble = DuelRubble.new()
	add_child(_rubble)
	if _body.voice_seconds > 0.0:
		_voice = DuelVoice.new()
		add_child(_voice)
		_voice.setup(_body)
		_voice.throat = _model.throat
		_voice.rubble = _rubble


# Dove ha gli occhi col corpo che ha adesso.
func _learn_eyes() -> void:
	var rest: PackedVector3Array = PackedVector3Array()
	var loom: PackedVector3Array = PackedVector3Array()
	for eye: Vector3 in _model.eyes():
		rest.append(eye - home)
	# Chi si tende verso il bersaglio lo fa dritto davanti a sé; _eye_places poi lo gira verso quello vero.
	if _model.leans_to_target():
		_model.watch(home + face_way() * _config.boss_at.distance_to(_config.tamer_at))
	# Sospeso sul bersaglio dondola: si guarda in più momenti, in ogni posa da cui minaccia.
	for pose: StringName in _model.looming():
		_model.play(pose)
		var before: float = 0.0
		for k: int in LOOM_LOOKS:
			var at: float = _model.looming_moment(pose, float(k + 1) / LOOM_LOOKS)
			_model.advance(at - before)
			before = at
			for eye: Vector3 in _model.eyes():
				loom.append(eye - home)
	_rest_eyes.append(rest)
	_loom_eyes.append(loom)


## I dati del suo corpo (null finché non è vestito).
func body() -> BossBodyData:
	return _body


## Quanto dura al massimo la fine di chi ha questo corpo.
static func longest(body: BossBodyData) -> float:
	return body.end_seconds + body.end_more + 0.1


## Dove guarda, in piano.
func face_way() -> Vector3:
	return -_config.line()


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
	if _watched != null:
		_model.watch(_watched.feet + Vector3.UP * _watched.side * 0.5)
	_rubble.speed = speed * drag
	_rubble.advance(delta)
	if _voice != null:
		_voice.speed = speed * drag
		_voice.view = _view
		_voice.advance(delta)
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
	var able: float = 0.0 if _model.is_down() or _model.is_dying() or _keeps else 1.0
	var shape: Vector2 = Vector2.ONE.lerp(squash * swell * crush, give * able)
	var mood: Vector4 = _mood() * give * able
	var bent: Basis = Basis(_view.z.normalized(), deg_to_rad((lean + bend + rest_bend) * give * able + mood.z)) * _facing
	_stand.global_transform = Transform3D(bent.scaled_local(Vector3(shape.x, shape.y, shape.x)),
			feet + Vector3(rush.x, 0.0, rush.z) + (knock + _mood_step()) * give * able + Vector3.UP * (lift + mood.y * side) + _view.x * jolt)


# --- Gli occhi ---

## Quanto brillano, in volte la loro luce di sempre.
func light_eyes(times: float, seconds: float) -> void:
	if _corruption == null:
		return
	if _eyes != null and _eyes.is_valid():
		_eyes.kill()
	var now: float = painted(&"eye_glow")
	_eyes = create_tween()
	_eyes.tween_method(func(glow: float) -> void: paint(&"eye_glow", glow), now, _corruption.eye_glow * times, seconds)


## Dove sono adesso nella scena.
func eyes_point() -> Vector3:
	var sum: Vector3 = Vector3.ZERO
	var eyes: PackedVector3Array = _model.eyes()
	for eye: Vector3 in eyes:
		sum += eye / eyes.size()
	return sum


## I pezzi del suo riquadro da non coprire, da 0 a 1: uno per occhio. Il corpo sta davanti e dietro
## al riquadro, quindi conta dove gli occhi si vedono, non dove sono.
func eyes_boxes() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var flat: Transform3D = global_transform.affine_inverse()
	var from: Vector3 = flat * get_viewport().get_camera_3d().global_position
	var room: float = eye_side() / side + EYES_ROOM
	for eye: Vector3 in _model.eyes():
		var at: Vector3 = flat * eye
		var on: Vector3 = from.lerp(at, from.z / (from.z - at.z)) / side
		out.append(Rect2(0.5 + on.x, 0.5 - on.y, 0.0, 0.0).grow(room))
	return out


## Il pezzo di body (il suo corpo in un'inquadratura, con lo zero in basso) dove stanno gli occhi.
func eyes_zone(body: Rect2) -> Rect2:
	return Rect2(body.position + body.size * EYES_ZONE.position, body.size * EYES_ZONE.size)


## Dove si vedrebbero gli occhi in quest'inquadratura (parti dello schermo: 0, 0 = in alto a
## sinistra), coi piedi in at e slanciato di degrees gradi verso la squadra (allarme). Vuoto se
## sono dietro la camera. screen = quanto è grande lo schermo.
func eyes_seen(shot: DuelShot, at: Vector3, degrees: float, screen: Vector2) -> Rect2:
	# Con la camera che guarda in su gli sprite restano dritti in piedi.
	var standing: Basis = CameraConfig.sprite_basis(maxf(shot.tilt, 0.0), shot.turn)
	var out: Rect2 = Rect2()
	var eyes: PackedVector4Array = _eye_places(standing, degrees)
	for k: int in eyes.size():
		var point: Vector3 = at + Vector3(eyes[k].x, eyes[k].y, eyes[k].z)
		var depth: float = shot.depth_of(point)
		if depth <= 0.5:
			return Rect2()
		var half: float = depth * tan(deg_to_rad(shot.fov) * 0.5)
		var on: Vector2 = seen_at(shot, point, screen)
		var wide: float = 0.5 * eyes[k].w / half
		var box: Rect2 = Rect2(on, Vector2.ZERO).grow_individual(wide * screen.y / screen.x, wide, wide * screen.y / screen.x, wide)
		out = box if k == 0 else out.merge(box)
	return out


## Quanto posto si tiene libero attorno a un suo occhio (unità).
func eye_side() -> float:
	return EYE_SIDE * _body.eyes_size


# Il corpo che ha; mentre lo cambia conta già quello nuovo, così la camera gli fa posto in tempo.
func _coming_body() -> int:
	return _model.body_count() - 1 if _model.current_movement() == BossModel.SPLIT else _model.worn_body()


## Quanto è alta la cima della sua testa, se la camera le deve fare posto (0 = no).
func crown() -> Vector2:
	if _model == null or _model.is_down() or _model.is_dying() or _body.crowns.is_empty():
		return Vector2.ZERO
	return _body.crowns[_coming_body()] + Vector2(_body.crown_striking if _model.is_striking() else 0.0, 0.0)


## Dove si vedrebbe un punto del mondo in quest'inquadratura (0, 0 = in alto a sinistra); INF = dietro.
func seen_at(shot: DuelShot, point: Vector3, screen: Vector2) -> Vector2:
	var depth: float = shot.depth_of(point)
	if depth <= 0.5:
		return Vector2.INF
	var view: Basis = shot.view()
	var from: Vector3 = point - shot.eye()
	var seen: Vector2 = Vector2(from.dot(view.x), from.dot(view.y)).rotated(-deg_to_rad(shot.roll)) / (depth * tan(deg_to_rad(shot.fov) * 0.5))
	return Vector2(0.5 + 0.5 * seen.x * screen.y / screen.x, 0.5 - 0.5 * seen.y)


# Ogni occhio rispetto ai piedi (w = quanto è grande), girato come standing.
func _eye_places(standing: Basis, degrees: float) -> PackedVector4Array:
	var out: PackedVector4Array = PackedVector4Array()
	# degrees dice quanto è slanciato nell'allarme: lui non si piega, passa a stare sospeso.
	var share: float = clampf(degrees / maxf(_config.alarm_lean, 0.01), 0.0, 1.0)
	var bent: Basis = Basis(standing.z.normalized(), deg_to_rad(lean * _body.give))
	var which: int = _coming_body()
	var rest: PackedVector3Array = _rest_eyes[which]
	var loom: PackedVector3Array = _loom_eyes[which]
	# Per ogni posa ci sono LOOM_LOOKS momenti, con tutti gli occhi.
	var many: int = LOOM_LOOKS * rest.size()
	var turned: Basis = Basis.IDENTITY
	if _next != null and _model.leans_to_target():
		var way: Vector3 = _next_at - home
		turned = Basis(Vector3.UP, atan2(way.x, way.z)) * _facing.inverse()
	for pose: StringName in _model.looming_now():
		var from: int = _model.looming().find(pose) * many
		for k: int in range(from, from + many):
			var place: Vector3 = bent * rest[k % rest.size()].lerp(turned * loom[k], share)
			out.append(Vector4(place.x, place.y, place.z, eye_side() + _model.eyes_wander() * share))
	return out


## La camera ci è appena arrivata, senza passaggio: chi si volta verso chi guarda è già voltato.
func meet_view(eye: Vector3) -> void:
	_model.meet_view(eye)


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
	return not _keeps and not _model.is_down() and not _model.is_dying() and (_model.is_poised() or IDLING.has(_model.current_movement()))


## Minaccia: indica chi ha nel mirino.
func play(gesture: DuelGesture, way: Vector3, strength: float = 1.0) -> void:
	super(gesture, way, strength)
	prepare(home + way * _config.boss_at.distance_to(_config.tamer_at), 0.0)


## Prende la mira su chi sta in at, prima di un attacco: indica con la mano piccola dalla parte di quella che colpirà.
func prepare(at: Vector3, _seconds: float) -> void:
	if _is_idling() and not _model.is_pinned():
		var side: String = _next_side if _next != null else _model.side_of(at)
		_model.aim(BossModel.POINT_LEFT if side == "L" else BossModel.POINT, at + Vector3.UP)


## Da adesso guarda lui, ovunque vada (chi sa girare la testa: BossModel.watch).
func watch(figure: DuelFigure) -> void:
	_watched = figure


## Sa già che attacco farà e su chi (at), prima ancora di scattare: quello che fa da qui in poi lo
## annuncia. all = il colpo prende tutti.
func choose(attack: BossAttackData, at: Vector3, all: bool) -> void:
	_model.announce(attack)
	_next = attack
	_next_at = at
	_next_all = all
	_next_side = _first_side(attack, at, all) if attack != null else ""


# Con che mano comincia: quella dalla parte del bersaglio, o la sinistra se la destra è incastrata a
# terra. Da lontano indica sempre con la piccola di destra.
func _first_side(attack: BossAttackData, at: Vector3, all: bool) -> String:
	if not STRIKES.has(_gesture_of(attack, all)):
		return "R"
	if _keeps and attack.gesture in [BossAttackData.Gesture.MAW, BossAttackData.Gesture.LEASH]:
		return "R"
	if attack.both_hands and not all:
		return BossModel.BOTH
	return "L" if _model.is_pinned() else _model.side_of(at)


# Presa e pugni restano quello che sono anche se prendono tutti: gli altri li butta giù l'urto.
func _gesture_of(attack: BossAttackData, all: bool) -> BossAttackData.Gesture:
	if attack.gesture == BossAttackData.Gesture.MAW and not _keeps:
		# Non ha nessuno sotto la zampa: morde come gli altri.
		return BossAttackData.Gesture.SNAP
	if attack.gesture == BossAttackData.Gesture.LEASH and not _leashing:
		return BossAttackData.Gesture.SWEEP if all else BossAttackData.Gesture.SNAP
	if attack.gesture == BossAttackData.Gesture.ENGULF and not _model.engulfs():
		return BossAttackData.Gesture.SNAP
	return BossAttackData.Gesture.SWEEP if all and not attack.gesture in [BossAttackData.Gesture.GRAB, BossAttackData.Gesture.POUND, BossAttackData.Gesture.ENGULF] else attack.gesture


# In agguato: il braccio è già carico per il colpo che sta per fare.
func _lie_in_wait() -> void:
	if _next == null:
		_model.play(BossModel.LOOM)
		return
	_raising = _model.config.poise_seconds
	var gesture: BossAttackData.Gesture = _gesture_of(_next, _next_all)
	_model.poise(StringName(STRIKES[gesture] + _next_side) if STRIKES.has(gesture) else BossModel.CAST, _next_at + Vector3.UP)


## Compare già in agguato, senza passarci.
func lurk() -> void:
	if _model.is_down() or _model.is_dying():
		return
	_lie_in_wait()
	_raising = 0.0
	_model.advance(_model.config.poise_seconds)
	_model.advance(0.0)


## È di nuovo al suo posto, fermo, senza averci messo un passo.
func stand_still() -> void:
	if not _model.is_down() and not _model.is_dying():
		_model.stop_here()


## Dove ha gli occhi quando sta fermo al suo posto.
func rest_eyes_point() -> Vector3:
	var sum: Vector3 = Vector3.ZERO
	var eyes: PackedVector3Array = _rest_eyes[_model.worn_body()]
	for eye: Vector3 in eyes:
		sum += eye / eyes.size()
	return home + sum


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


## Va a terra o si rialza. at_once = c'era già. Dice per quanti secondi la scena lo deve aspettare,
## oltre al solito.
func go_down(down: bool, at_once: bool) -> float:
	settle(DOWNED_SHAPE if down else Vector2.ONE, 0.01 if at_once else _config.dim_seconds)
	_blows.clear()
	if not down:
		wakes_from = -1.0
		if not _model.is_down():
			return 0.0
		_model.rise()
		return _model.length_of(BossModel.RISE)
	if at_once and _model.is_down() and wakes_from >= 0.0:
		# È già lì, col volto su.
		return 0.0
	if at_once:
		_model.lie()
		if wakes_from >= 0.0:
			_model.play(BossModel.STIR)
			# Due volte: la prima finisce la dissolvenza dal movimento di prima.
			_model.advance(wakes_from)
			_model.advance(0.0)
	else:
		_model.fall()
	return 0.0


## Dopo quanti secondi tocca terra quando ci va.
func touch_down_seconds() -> float:
	return _model.config.strike_at[BossModel.FALL]


## Quanto gli manca per finire di rialzarsi.
func rising_seconds() -> float:
	return _model.length_of(BossModel.RISE) - _model.position_in_movement() if _model.current_movement() == BossModel.RISE else 0.0


## Si infuria: dopo quanti secondi arriva il momento forte.
func enrage() -> float:
	_model.split()
	return _model.split_seconds()


## Quanto dura la sua fine.
func ending_seconds() -> float:
	return _body.end_seconds - _model.death_start()


## Quando, nella sua fine, qualcosa batte a terra: l'ultimo è il crollo.
func ending_beats() -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	for beat: float in _body.end_beats:
		if beat > _model.death_start():
			out.append(beat - _model.death_start())
	out.append(_model.config.strike_at[BossModel.DIE] - _model.death_start())
	return out


## È vinto: finisce.
func perish() -> void:
	_blows.clear()
	_model.die()


# --- Attacca ---

## Attacca chi sta in at: ogni colpo arriva dopo tanti secondi da adesso (impacts), e la sua luce
## parte ahead secondi prima. all = il colpo prende tutti.
##
## Ogni colpo ha il suo gesto, e la mano arriva quando arriva il colpo. In una raffica le mani si danno
## il cambio: una parte appena l'altra ha toccato. Da lontano conta quando il colpo scatta, non quando
## arriva. Un colpo che prende tutti è una spazzata.
func attack(attack: BossAttackData, at: Vector3, _way: Vector3, impacts: PackedFloat32Array, ahead: float, all: bool) -> void:
	_blows.clear()
	_sides.clear()
	_passing = null
	_spot = -1
	_attack_time = 0.0
	_blow_at = at
	if attack == null or _model.is_down() or _model.is_dying():
		return
	_model.announce(attack)
	_kind = _gesture_of(attack, all)
	_model.far_reach = not _spots.is_empty() or not _path.is_empty()
	_chip_tint = attack.type.color if attack.type != null else Color.WHITE
	# La mano che ha fatto vedere in agguato, anche se intanto il bersaglio si è spostato.
	var side: String = _next_side if _next == attack and _next_all == all else _first_side(attack, at if _spots.is_empty() else _spots[0], all)
	_next = null
	var free_at: float = 0.0
	for impact: float in impacts:
		var blow: Blow = Blow.new()
		blow.lands = impact if STRIKES.has(_kind) else impact - (_body.voice_seconds if uses_voice() else ahead * _body.cast_share)
		blow.flight = impact - blow.lands
		blow.starts = free_at
		blow.side = side
		_blows.append(blow)
		_sides.append(side)
		free_at = blow.lands + _body.blow_hold
		if side != BossModel.BOTH and not _leashing:
			side = "R" if side == "L" else "L"


func _strike(blow: Blow) -> void:
	var seconds: float = maxf(blow.lands - _attack_time, 0.05)
	_spot += 1
	_passing = blow if _kind == BossAttackData.Gesture.SWEEP and _path.size() >= 2 else null
	if _kind == BossAttackData.Gesture.LEASH:
		_model.strike(BossModel.YANKS[mini(_spot, BossModel.YANKS.size() - 1)], _landing(), seconds, blow.side)
	elif STRIKES.has(_kind):
		_model.strike(STRIKES[_kind], _landing(), seconds, blow.side)
	else:
		_model.flight = blow.flight
		_model.cast_at(_landing(), seconds)


# Il punto che la mano deve toccare: a terra se schiaccia, a mezza altezza se spazza o afferra.
# Chi è lì e non ha niente davanti lo prende in mezzo al corpo (l'altezza di _blow_at).
func _landing() -> Vector3:
	if _kind == BossAttackData.Gesture.LEASH:
		return _leash_at
	if seizes() and _prey != null and not _model.is_gripping():
		return _prey.grip_point()
	if _passing != null:
		return _path_at(_passing) if not _in_row else _path[_path.size() / 2]
	if _kind == BossAttackData.Gesture.POUND and not _spots.is_empty():
		var spot: Vector3 = _spots[clampi(_spot, 0, _spots.size() - 1)]
		return Vector3(spot.x, _body.blow_heights[_kind], spot.z)
	var aims_body: bool = _blow_at.y > 0.0 and _kind in [BossAttackData.Gesture.SWEEP, BossAttackData.Gesture.SNAP, BossAttackData.Gesture.MAW]
	return Vector3(_blow_at.x, _blow_at.y if aims_body else _body.blow_heights[_kind], _blow_at.z)


# Dov'è adesso la mano che passa su tutti: tocca il primo quando il colpo arriva, e l'ultimo poco dopo.
# L'ultimo tratto lo fa già il gesto da sé.
func _path_at(blow: Blow) -> Vector3:
	var row: PackedVector3Array = _path.duplicate()
	if blow.side == "R":
		row.reverse()
	var left: float = maxf(_row_length(row) - _body.sweep_carry, 0.0) * clampf((_attack_time - blow.lands) / _body.sweep_seconds, 0.0, 1.0)
	for k: int in row.size() - 1:
		var step: float = row[k].distance_to(row[k + 1])
		if left <= step or k == row.size() - 2:
			return row[k].move_toward(row[k + 1], left)
		left -= step
	return row[0]


func _row_length(row: PackedVector3Array) -> float:
	var out: float = 0.0
	for k: int in row.size() - 1:
		out += row[k].distance_to(row[k + 1])
	return out


# Fra quanto la mano che passa su tutti arriva a figure.
func _reached_in(figure: DuelFigure) -> float:
	if _in_row:
		return _model.row_reaches(figure.home)
	var across: Vector3 = _path[-1] - _path[0]
	var share: float = clampf((figure.home - _path[0]).dot(across) / maxf(across.length_squared(), 0.01), 0.0, 1.0)
	return (1.0 - share if String(_model.current_movement()).ends_with("R") else share) * _body.sweep_seconds


## Prima di attack, se ogni colpo va su un bersaglio diverso: dove cade ognuno. Vuoto = tutti nello
## stesso punto.
func scatter(spots: PackedVector3Array) -> void:
	_spots = spots
	if _model.is_striking() and _kind == BossAttackData.Gesture.POUND and not spots.is_empty() and _spot >= 0:
		_model.retarget(_landing())


## Prima di attack, se il colpo prende tutti: dove sta ognuno, in fila (la mano passa dal primo all'ultimo).
## Chi ha il braccio lungo va dritto da un capo all'altro. Vuoto = va su uno solo.
func pass_over(path: PackedVector3Array) -> void:
	_path = path if path.size() < 2 else PackedVector3Array([path[0], path[-1]])
	if path.size() >= 2 and to_model(path[0]).x < to_model(path[-1]).x:
		_path.reverse()
	_in_row = _model.sweep_row(path if path.size() >= 2 else PackedVector3Array()) and path.size() >= 2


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


## Vero se l'attacco in corso lo fa col suo corpo: allora niente luce in volo né disegno del colpo,
## si vede la mano che arriva.
func hits_by_hand() -> bool:
	return STRIKES.has(_kind)


## Vero se l'attacco in corso è da lontano e lo fa a modo suo: anche lì niente luce in volo né disegno.
func shoots() -> bool:
	return not hits_by_hand() and _model.shoots()


## Parte il colpo beat: passa da road e arriva quando dice clock.
func shoot(beat: int, road: Callable, clock: Callable, color: Color) -> void:
	_model.shoot(beat, road, clock, color)


## Un colpo da lontano è arrivato addosso a figure: vero se ha fatto lui il lampo.
func shot_lands(figure: DuelFigure, alive: bool) -> bool:
	if _model.shot_chips() > 0:
		_rubble.burst(figure.home, _model.shot_chips(), Vector3.ZERO, _body.rubble_color, _chip_tint)
	if not alive or _model.shot_stone().a <= 0.0:
		return false
	figure.flash(0.0, _model.shot_stone(), _model.shot_hold())
	return true


## Vero se nell'attacco in corso colpisce con la voce: niente luce in volo, si vede l'onda.
func uses_voice() -> bool:
	return _voice != null and _kind == BossAttackData.Gesture.CAST


## Vero se quell'attacco lo farà con la voce.
func will_call(attack: BossAttackData, all: bool) -> bool:
	return _voice != null and attack != null and _gesture_of(attack, all) == BossAttackData.Gesture.CAST


## Vero se l'attacco che ha in agguato lo farà con la voce.
func about_to_call() -> bool:
	return will_call(_next, _next_all)


func voice() -> DuelVoice:
	return _voice


## La sua voce è arrivata addosso a figure: la butta indietro (alive falso = è appena caduta).
func voice_lands(figure: DuelFigure, alive: bool) -> void:
	var how: DuelReaction = _body.victims[_kind] if _kind < _body.victims.size() else null
	var way: Vector3 = (_facing.z + Vector3.UP * 0.25).normalized()
	if alive and how != null:
		figure.react(how, way, 1.0, -signf(way.dot(_view.x)) if way.dot(_view.x) != 0.0 else 1.0)
	_rubble.burst(figure.home, _body.rubble_count, _facing.z * 1.2, _body.rubble_color, _chip_tint)


## Si muove prima di tutti gli altri: chi ha in mano la segue senza restare indietro.
func moves_first(on: bool) -> void:
	_model.process_priority = -1 if on else 0


## Vero se in questo attacco deve ancora colpire.
func strikes_again() -> bool:
	return not _blows.is_empty()


## Vero se l'attacco in corso prende qualcuno e se lo tiene.
func seizes() -> bool:
	return _kind in [BossAttackData.Gesture.GRAB, BossAttackData.Gesture.ENGULF]


## Vero se quell'attacco prenderà qualcuno.
func will_seize(attack: BossAttackData, all: bool) -> bool:
	return attack != null and _gesture_of(attack, all) in [BossAttackData.Gesture.GRAB, BossAttackData.Gesture.ENGULF]


## Come si guarda il colpo in corso, se ha un viaggio suo (null = come gli altri).
func grab_view() -> DuelGrabView:
	var movement: StringName = _model.real_movement()
	for view: DuelGrabView in _body.grab_views:
		if view.movement == movement:
			return view
	return null


## Chi afferrerà la presa: si dice prima di attack.
func set_prey(figure: DuelFigure) -> void:
	_prey = figure
	_tight = _model.fit_grip(figure.grip_width() * _body.squeeze.x)
	_model.fit_prey(figure.grip_point().y - figure.feet.y, figure.side)


## Vero mentre tiene qualcuno in mano; dove lo tiene e quanto lo ha girato (nel mondo), e quanto lo stringe.
func is_holding() -> bool:
	return _model.is_gripping()


func holding() -> Transform3D:
	return _model.grip()


func grip_shape() -> Vector2:
	var own: Vector2 = _model.grip_shape()
	if own != Vector2.ZERO:
		return own
	return Vector2(_body.squeeze.x * _tight, _body.squeeze.y)


## La sua mano è arrivata addosso a figure (alive falso = è appena caduta: non reagisce più).
## Chi la prende incassa come vuole il gesto: schiacciato, sbattuto via, stretto.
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
		BossAttackData.Gesture.SNAP, BossAttackData.Gesture.MAW:
			way = (Vector3.UP * 0.8 - _facing.z * 0.6).normalized()
		BossAttackData.Gesture.LEASH:
			# Lo tira a sé.
			way = figure.home.direction_to(home + rush)
	if alive and _kind < _body.victims.size() and _body.victims[_kind] != null:
		figure.react(_body.victims[_kind], way, 1.0, -signf(way.dot(_view.x)) if way.dot(_view.x) != 0.0 else 1.0)
	if _kind == BossAttackData.Gesture.LEASH:
		return
	var many: int = _body.rubble_count * (2 if seizes() or _sides.has(BossModel.BOTH) else 1)
	_rubble.burst(figure.home, many, way * Vector3(1.0, 0.0, 1.0), _body.rubble_color, _chip_tint)


func rubble() -> DuelRubble:
	return _rubble


## Il colpo in arrivo va a finire in at: qualcuno si è messo in mezzo, o lo devia.
func blow_moves(at: Vector3) -> void:
	_blow_at = at
	if _model.is_striking() and not (seizes() and not _model.is_gripping()):
		_model.retarget(_landing())


## Un colpo è stato fermato prima di arrivare.
func blow_stopped() -> void:
	if STRIKES.has(_kind) and _model.is_striking():
		_model.rebound()
	elif shoots():
		_model.stop_shots()


## Da dove esce la luce del colpo numero hit adesso.
func throws_from(hit: int) -> Vector3:
	return _model.palm("F" + _sides[hit]) if STRIKES.has(_kind) and hit < _sides.size() else _model.throat()


## Per quanti secondi, finito l'attacco, resta ancora dov'è.
func recover_seconds() -> float:
	return _body.recover_seconds if _model.is_striking() else 0.0


## In quanto torna al suo posto dopo un attacco (0 = come tutti: alarm_back di duel_stage.tres).
func back_seconds() -> float:
	return _body.back_seconds


## L'allarme (DuelAlarm) è in questa fase, e lui si sta spostando di tanto al secondo: corre sulle quattro mani, resta sospeso sul bersaglio col volto vicino, torna correndo.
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


# --- Il domatore sotto la zampa (DuelCaptive) ---

## Viene avanti piano, a tante unità al secondo.
func walks(speed_now: float) -> void:
	_model.walk(speed_now)


## Gli tiene la zampa addosso, a chi sta in at: vedi BossModel.keep_under.
func keep_under(id: StringName, at: Vector3, at_once: bool) -> void:
	_keeps = true
	pose()
	_model.keep_under(id, at, at_once)
	if at_once:
		_model.advance(0.0)


func gape(at: Vector3) -> void:
	_model.gape(at)


## Tiene per la sciarpa chi sta in at: vedi BossModel.hold_leash.
func leash(id: StringName, at: Vector3, at_once: bool) -> void:
	_keeps = true
	_leashing = true
	_leash_at = at
	pose()
	_model.hold_leash(id, at, at_once)
	if at_once:
		_model.advance(0.0)


func leash_point() -> Vector3:
	return _model.leash_point()


## Non lo tiene più: se è in piedi è di nuovo al suo posto, fermo.
func let_captive_go() -> void:
	_keeps = false
	_leashing = false
	_model.let_captive_go()
	pose()
	stand_still()


# --- La sua regola ---

## Resta piantato a terra dopo l'attacco speciale, o si libera.
## Torna quanto gli ci vuole per mettersi così.
func plant(on: bool) -> float:
	_model.pin(on)
	return _model.pin_seconds() if on else 0.0


## Si sta caricando (attacco speciale in arrivo, "Si carica" piena), o non più.
func charge(on: bool) -> void:
	_model.ember = _body.charged_glow if on else 0.0


## La regola ha un elemento (null = non più): se sa portarlo addosso, lo porta.
func bear(element: TypeData) -> void:
	if element == null:
		_model.unmark()
	else:
		_model.mark(element.color)


## Da dove parte il segno della sua regola: da chi porta l'elemento, o dal mezzo del corpo.
func sign_point() -> Vector3:
	var at: Vector3 = _model.marked_point()
	return at if at.is_finite() else middle()


## Chiede il suo enigma.
func ask() -> void:
	if _is_idling() and not _model.is_pinned():
		_model.play(BossModel.TWITCH)
