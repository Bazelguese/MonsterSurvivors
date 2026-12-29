class_name ZonesGiantBody
extends Node3D
## Il gigante col suo corpo in 3D (BossModel, dai dati di BossBodyData): lo muove
## con le fasi e i punti che dice ZonesGiant. Cammina e corre sulle quattro mani, si mette davanti al
## punto da colpire e ci cala la mano, che resta lì finché non la libera. Solo disegno: dove e quando
## colpisce non lo decide lui. Lo crea ZonesGiantView.

## In una scena (ZonesEntrance) una mano si è piantata a terra, forte tanto (1 = il colpo, o lui che cade).
signal planted(strength: float)
## Dove sono i suoi occhi, a ogni fotogramma.
signal eyes_moved(at: Vector3)
## E la mano con cui colpisce, mentre c'è la scena.
signal hand_moved(at: Vector3)

## Sotto questa distanza (unità) e questo angolo (gradi) è già al suo posto.
const THERE: float = 0.4
const FACING: float = 3.0
## Dopo un colpo la mano resta giù un attimo prima che si sposti.
const HAND_STAYS: float = 0.16
## Nell'ingresso, cosa fa finito un movimento.
const FOLLOWS: Dictionary[StringName, StringName] = {BossModel.ARISE: BossModel.LOOM, BossModel.BOW: BossModel.LEER, BossModel.COMMAND: &"ready_crushL"}
## Da spento va piano così.
const SPENT_PACE: float = 0.1
## Gli occhi che si spengono e si riaccendono: tanti (DuelBoss conta uguale).
const EYES: float = 9.0
const FLASH_SECONDS: float = 0.22
const FLASH: float = 0.55
## Quanto lo scuote una mossa che gli prende la mano, in unità.
const JOLT: float = 0.35
## Oltre questa distanza (unità), in una scena, è uno stacco. E in quanto la mano presa finisce di lato (secondi).
const JUMPS: float = 0.5
const ASIDE_FLASH: float = 0.3
const ASIDE_SECONDS: float = 0.1
## A che altezza passa la mano mentre spazza, in parti della grandezza.
const SWEEP_HEIGHT: float = 0.3
const HAND_HEIGHT: float = 0.1
## A che altezza ha gli occhi il domatore: chi sa girare la testa guarda lì.
const TAMER_EYES: float = 1.6
const TAMER_WAIST: float = 0.8
## Fin dove si apre la finestra, oltre il domatore; e nelle carte, dove una faccia può stargli addosso.
const WINDOW_PAST: Vector2 = Vector2(-0.5, 0.45)
## Dove si apre ancora la terra se il colpo è lungo una riga, in parti della strada fino alla mano.
const LINE_CRACKS: Array[float] = [0.55, 1.35]

var config: ZonesConfig
var terrain: TerrainData

var _data: BossBodyData
var _model: BossModel
var _rubble: DuelRubble
var _crater: ZonesGiantCrater
var _sim_speed: float = 1.0
var _phase: ZonesGiant.Phase = ZonesGiant.Phase.HIDDEN
var _left: float = 0.0
var _length: float = 1.0
## Dove sta il corpo e da che parte guarda (gradi, 0 = verso +z).
var _stand: Vector2 = Vector2.ZERO
var _yaw: float = 0.0
## Dove dice ZonesGiant che è, e il domatore.
var _at: Vector2 = Vector2.ZERO
var _tamer: Vector2 = Vector2.ZERO
var _angry: bool = false
## Nelle carte del level-up: chi si guarda al posto del domatore, quanto largo, e quanto ci si è già spostati.
var _parted_at: Vector2 = Vector2.ZERO
var _parted_wide: float = 0.0
var _parted: float = 0.0
var _window: Vector4 = Vector4.ZERO
## Il colpo: quale, i due capi della strada della mano, dove si mette il corpo, girato come, con che mano.
var _blow: ZonesGiant.Blow = ZonesGiant.Blow.STOMP
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _start: Vector2 = Vector2.ZERO
var _spot: Vector2 = Vector2.ZERO
var _start_yaw: float = 0.0
var _spot_yaw: float = 0.0
var _kind: String = BossModel.SLAM
var _hand: String = "R"
var _travel: float = 0.0
var _swinging: bool = false
var _flash: float = 0.0
var _jolt: float = 0.0
## La scena dell'ingresso: quante mani si sono già piantate, e se il corpo è già uscito.
var _hands: int = 0
var _is_out: bool = false
## Quanto sono accesi i suoi occhi (0-1): caduto si spegne, e quasi non si muove più.
var _lit: float = 1.0
# A che punto è la mano spinta via (0-1).
var _aside: float = 1.0
# In una scena si guardano gli occhi di una faccia sola.
var _one: bool = false


func dress(body: BossBodyData, drawn: ZonesConfig, ground: TerrainData) -> void:
	_data = body
	config = drawn
	terrain = ground
	_model = body.duel_scene.instantiate() as BossModel
	# Lo stesso corpo del duello, alto quanto il gigante.
	_model.config = _model.config.duplicate()
	_model.config.size *= config.giant_size / body.height
	_model.config.strike_grow = body.lair_hand_grow
	_model.open_color = body.lair_open_color
	add_child(_model)
	_model.set_process(false)
	_model.exact = true
	_model.teach(terrain)
	_model.landed.connect(_on_landed)
	_rubble = DuelRubble.new()
	add_child(_rubble)
	_rubble.grain = config.giant_size / body.height
	_crater = ZonesGiantCrater.new()
	add_child(_crater)


## Da CardScene: la finestra si apre attorno a chi riceve la carta (amount 0 = di nuovo attorno al domatore).
func part_for(at: Vector2, wide: float, amount: float) -> void:
	if amount > 0.0:
		_parted_at = at
		_parted_wide = wide
	_parted = amount


## Dov'è aperto adesso, e quanto largo (per le prove; zero = questo corpo non si apre).
func window() -> Vector4:
	return _window


func model() -> BossModel:
	return _model


func rubble() -> DuelRubble:
	return _rubble


func crater() -> ZonesGiantCrater:
	return _crater


## Dov'è la mano che colpisce, nel mondo.
func strikes_at() -> Vector3:
	return _model.palm("F" + _arm())


# Con che mano dà quel colpo: chi dà il manrovescio usa quella opposta.
func _arm() -> String:
	return _model.hand_of(StringName(_kind + _hand)).right(1)


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta / FLASH_SECONDS, 0.0)
	_model.breathe(delta, is_visible_in_tree() and (_sim_speed > 0.0 or _phase in [ZonesGiant.Phase.ENTERING, ZonesGiant.Phase.FALLING]))
	if not is_visible_in_tree():
		return
	var sim: float = delta * _sim_speed
	_left = maxf(_left - sim, 0.0)
	_jolt = move_toward(_jolt, 0.0, sim / 0.3)
	match _phase:
		ZonesGiant.Phase.CALM:
			_turn(_yaw_to(_tamer - _stand), sim)
			if _model.current_movement() != BossModel.WAKE:
				_step(_at, maxf(config.giant_walk * 1.2, _stand.distance_to(_at) * 3.0), sim)
		ZonesGiant.Phase.RAGING:
			_turn(_yaw_to(_tamer - _stand), sim)
		ZonesGiant.Phase.WARNING:
			_warn(sim)
		ZonesGiant.Phase.LIFTING:
			if _length - _left > HAND_STAYS:
				_step(_at, _start.distance_to(_at) / maxf(_length - HAND_STAYS, 0.1), sim)
	_place()
	if _data.lair_window > 0.0:
		var seen: Vector3 = TerrainData.ground(terrain, _tamer.lerp(_parted_at, _parted), TAMER_WAIST)
		_window = Vector4(seen.x, seen.y, seen.z, maxf(_data.lair_window, _parted_wide * _parted) if _phase != ZonesGiant.Phase.ENTERING and _phase != ZonesGiant.Phase.FALLING else 0.0)
		_model.paint(&"window", _window)
		_model.paint(&"window_past", lerpf(WINDOW_PAST.x, WINDOW_PAST.y, _parted))
	_model.watch(TerrainData.ground(terrain, _tamer, TAMER_EYES))
	# Quando entra gli occhi sono spenti solo perché è buio: si muove lo stesso.
	_model.advance(sim * (1.0 if _phase == ZonesGiant.Phase.ENTERING else lerpf(SPENT_PACE, 1.0, _lit)))
	_tell_where()
	if _phase == ZonesGiant.Phase.ENTERING:
		if _aside < 1.0:
			_aside = minf(_aside + sim / ASIDE_SECONDS, 1.0)
			_model.retarget(_on_ground(_from.lerp(_to, smoothstep(0.0, 1.0, _aside)), HAND_HEIGHT))
		_break_ground()
	_model.paint(&"flash", _flash * FLASH)
	_rubble.advance(sim)
	_crater.advance(sim)


# Occhi e mano. Anche appena si mette in posa: a uno stacco la telecamera li cerca subito.
func _tell_where() -> void:
	var eyes: PackedVector3Array = _model.eyes_of_one() if _one else _model.eyes()
	eyes_moved.emit((eyes[0] + eyes[1]) * 0.5)
	if _phase == ZonesGiant.Phase.ENTERING:
		hand_moved.emit(strikes_at())


# --- Collegamenti (li gira ZonesGiantView) ------------------------------------------------

func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_enraged() -> void:
	_angry = true


func on_paw_struck() -> void:
	_model.flinch(strikes_at())
	_flash = 1.0
	_jolt = 1.0


func on_blow_chosen(blow: ZonesGiant.Blow, from: Vector2, to: Vector2) -> void:
	_blow = blow
	_from = from
	_to = to


func on_posed(at: Vector2) -> void:
	_at = at


func on_phase_timed(phase: ZonesGiant.Phase, seconds: float) -> void:
	var before: ZonesGiant.Phase = _phase
	_phase = phase
	_length = seconds
	_model.restless = phase != ZonesGiant.Phase.ENTERING
	_left = seconds
	_start = _stand
	_start_yaw = _yaw
	if before == ZonesGiant.Phase.STUCK and phase != ZonesGiant.Phase.SPENT or before == ZonesGiant.Phase.SPENT:
		_crater.close()
	match phase:
		ZonesGiant.Phase.DOZING:
			_model.play(BossModel.ASLEEP)
		ZonesGiant.Phase.CALM:
			if before == ZonesGiant.Phase.DOZING:
				_model.play(BossModel.WAKE)
			elif before == ZonesGiant.Phase.ENTERING:
				_model.play(_model.resting())
		ZonesGiant.Phase.RAGING:
			_model.play(BossModel.ROAR)
			_model.ember = _data.lair_rage_glow
		ZonesGiant.Phase.WARNING:
			_plan()
		ZonesGiant.Phase.STUCK:
			_model.hold_down(_arm(), _on_ground(_to, HAND_HEIGHT))
			_crack(_to)
		ZonesGiant.Phase.LIFTING:
			if before == ZonesGiant.Phase.WARNING:
				_crack(_to, _length)
		ZonesGiant.Phase.FALLING:
			_model.fall()


# --- Le scene (ZonesEntrance) -------------------------------------------------------------

## Il prossimo movimento lo fa verso reach (INF = verso nessuno); one = i suoi occhi sono quelli di una faccia sola.
func lead(reach: Vector2, one: bool) -> void:
	_one = one
	_model.reach_toward(_on_ground(reach) if reach != Vector2.INF else Vector3.INF)


## Sta lì girato verso way, e da adesso fa quel movimento, cominciando da from secondi.
func act(movement: StringName, from: float, at: Vector2, way: Vector2) -> void:
	var jumps: bool = _stand.distance_to(at) > JUMPS
	_stand = at
	_yaw = _yaw_to(way)
	if movement.begins_with(BossModel.READY):
		# Prima del colpo la terra ricade: chi si butta di lato ha la strada libera. E si sa con che mano.
		_kind = String(movement).trim_prefix(BossModel.READY).left(-1)
		_hand = String(movement).right(1)
		_crater.close()
	if movement == _model.current_movement() and from >= _model.position_in_movement():
		# Lo stesso di prima: va avanti, o salta fin lì.
		_model.advance(maxf(from - _model.position_in_movement(), 0.0))
		_tell_where()
		return
	if movement == BossModel.ARISE:
		_model.reset()
		_hands = 0
		_is_out = false
	elif movement != BossModel.BOW and movement != BossModel.COMMAND:
		# Finché lo guarda la terra resta rotta com'è; ricade quando carica il colpo.
		_crater.close()
	if movement == BossModel.COMMAND:
		# La mano che alza è quella che colpirà.
		_hand = "L"
	if movement == BossModel.FALL:
		_model.reset()
		_model.fall()
	elif movement.begins_with(BossModel.READY) or jumps:
		# A uno stacco è già lì, in quella posa.
		_model.cut_to(movement)
	else:
		_model.play(movement)
	_place()
	_model.advance(from)
	_tell_where()


## Dopo uno stacco, chi si volta verso chi guarda si vede già voltato.
func meet(eye: Vector3) -> void:
	_model.meet_view(eye)
	_tell_where()


## Quanto sono accesi gli occhi: 0 = spento, 1 = tutti. Si riaccendono per primi quelli del volto.
func light_eyes(lit: float) -> void:
	_lit = lit
	_model.paint(&"eyes_out", EYES * (1.0 - lit))


## Cala la mano su quel punto fra seconds secondi, di cui gone già passati.
func slam(at: Vector2, seconds: float, hand: String, gone: float = 0.0) -> void:
	_to = at
	_kind = BossModel.SLAM
	_hand = hand
	# Se ha già il braccio disteso sopra di sé, cade da lì.
	var high: bool = _model.current_movement() == StringName(BossModel.READY + BossModel.CRUSH + hand)
	_model.strike(BossModel.CRUSH if high else BossModel.SLAM, _on_ground(at, HAND_HEIGHT), seconds, hand)
	_model.advance(gone)


## La mano che sta calando viene spinta da un'altra parte: ci arriva piegando, non di colpo.
func turn_aside(at: Vector2) -> void:
	_from = _to
	_to = at
	_aside = 0.0
	_flash = ASIDE_FLASH


# Mentre esce: la terra si apre dove sale la prima mano, dove si pianta ognuna e dove passa il corpo.
func _break_ground() -> void:
	var now: float = _model.position_in_movement()
	var id: StringName = _model.current_movement()
	if FOLLOWS.has(id) and now >= _model.length_of(id) - 0.06:
		_model.play(FOLLOWS[id])
	if id != BossModel.ARISE:
		return
	var beats: Array[float] = _model.config.arise_at
	while _hands < beats.size() and now >= beats[_hands]:
		var palm: Vector3 = _model.palm(_model.config.arise_hands[_hands])
		var at: Vector2 = Vector2(palm.x, palm.z)
		var first: bool = _hands == 0
		_crater.open(terrain, at, _data.lair_crater.x * (0.7 if first else 0.85), _data.lair_slabs / 2, _data.lair_crater.y * (0.7 if first else 0.8), _data.lair_ground_color)
		if not first:
			_burst(at, Vector3.ZERO)
		planted.emit(0.0 if first else 0.5)
		_hands += 1
	if not _is_out and now >= _model.config.arise_out_at:
		_is_out = true
		_burst(_stand, Vector3.ZERO)
		_crater.open(terrain, _stand, config.giant_rise_radius * 0.45, _data.lair_slabs, _data.lair_crater.y * 1.2, _data.lair_ground_color)
		planted.emit(0.7)


# --- Il colpo -----------------------------------------------------------------------------

# Dove si mette il corpo, e con che mano colpisce.
func _plan() -> void:
	_swinging = false
	var way: Vector2 = _to - _at
	match _blow:
		ZonesGiant.Blow.SWEEP:
			# Resta dov'è e si gira con la mano: comincia dalla parte da cui viene.
			_kind = BossModel.SWEEP
			var middle: float = _yaw_to((_from - _at).normalized() + way.normalized())
			_hand = "L" if angle_difference(deg_to_rad(middle), deg_to_rad(_yaw_to(_from - _at))) > 0.0 else "R"
			_spot = _at
			_spot_yaw = middle
		_:
			_kind = BossModel.SLAM if _blow == ZonesGiant.Blow.STOMP else DuelBoss.STRIKES[_data.lair_line_gesture]
			# Le mani si danno il cambio.
			_hand = "L" if _hand == "R" else "R"
			var from: Vector2 = _stand if _blow == ZonesGiant.Blow.STOMP else _at
			var line: Vector2 = _to - from
			if line.length() < 1.0:
				line = _forward(_yaw)
			_spot = _to - line.normalized() * clampf(line.length(), _data.lair_stand.x, _data.lair_stand.y)
			_spot_yaw = _yaw_to(line) - _data.lair_side_degrees * (1.0 if _hand == "L" else -1.0)
	var turned: float = absf(rad_to_deg(angle_difference(deg_to_rad(_yaw), deg_to_rad(_spot_yaw))))
	var needs: float = maxf(_stand.distance_to(_spot) / _data.lair_run, turned / (_data.lair_turn * 2.0))
	_travel = 0.0 if _stand.distance_to(_spot) < THERE and turned < FACING else clampf(needs, 0.2, _length * _data.lair_run_share)


func _warn(sim: float) -> void:
	var gone: float = _length - _left
	if gone < _travel:
		var share: float = smoothstep(0.0, 1.0, gone / _travel)
		var speed: float = _start.distance_to(_spot) / _travel * 1.5
		var before: Vector2 = _stand
		_stand = _start.lerp(_spot, share)
		_yaw = _start_yaw + rad_to_deg(angle_difference(deg_to_rad(_start_yaw), deg_to_rad(_spot_yaw))) * share
		_gait(speed * (1.0 if (_stand - before).dot(_forward(_yaw)) >= 0.0 else -1.0), true)
		return
	if not _swinging:
		_stand = _spot
		_yaw = _spot_yaw
		var late: float = _data.lair_sweep_seconds if _blow == ZonesGiant.Blow.SWEEP else 0.0
		if _left <= maxf(_data.lair_swing_seconds + late, _length * 0.35):
			_swinging = true
			_model.strike(_kind, _landing(), maxf(_left - late, 0.1), _hand)
		elif not _model.is_poised():
			_model.poise(StringName(_kind + _hand), _on_ground(_to, HAND_HEIGHT))
	elif _blow == ZonesGiant.Blow.SWEEP:
		# Il corpo si gira con la mano, di scatto.
		var turn: float = _data.lair_sweep_degrees * (-1.0 if _hand == "L" else 1.0)
		_yaw = _spot_yaw + turn * smoothstep(_data.lair_sweep_seconds * 2.0, 0.0, _left)
		_model.retarget(_landing())
	if _swinging and sim > 0.0 and _left <= 0.0:
		_model.retarget(_on_ground(_to, HAND_HEIGHT))


# Il punto dove sta andando la mano adesso.
func _landing() -> Vector3:
	if _blow != ZonesGiant.Blow.SWEEP:
		return _on_ground(_to, HAND_HEIGHT)
	var share: float = clampf(1.0 - _left / (_data.lair_sweep_seconds * 2.0), 0.0, 1.0)
	var arm: Vector2 = _from - _at
	return _on_ground(_at + arm.rotated(arm.angle_to(_to - _at) * share), lerpf(SWEEP_HEIGHT, HAND_HEIGHT, share * share))


func _on_landed(id: StringName, _where: Vector3) -> void:
	if _phase == ZonesGiant.Phase.ENTERING:
		_crater.close()
		# Niente lastre addosso a chi si è appena buttato via.
		_crater.spare = _to.direction_to(_tamer)
		_crack(_to)
		_crater.spare = Vector2.ZERO
		_burst(_to, Vector3.ZERO)
		# Resta giù finché si comincia.
		_model.hold_down(_hand, _on_ground(_to, HAND_HEIGHT))
		planted.emit(1.0)
		return
	match id:
		BossModel.FALL:
			_burst(_stand, Vector3.ZERO)
			_crater.open(terrain, _stand, config.giant_rise_radius * 0.6, _data.lair_slabs * 2, _data.lair_crater.y, _data.lair_ground_color)
			planted.emit(1.0)
		BossModel.WAKE, BossModel.ROAR:
			pass
		_:
			# La spazzata tocca terra a metà strada, e trascina tutto con sé.
			var at: Vector3 = _landing()
			var way: Vector2 = (_to - _from).normalized() if _blow == ZonesGiant.Blow.SWEEP else Vector2.ZERO
			_burst(Vector2(at.x, at.z), Vector3(way.x, 0.0, way.y) * 1.6)


# La terra si spacca attorno alla mano: finché resta giù, o per seconds secondi.
func _crack(at: Vector2, seconds: float = 0.0) -> void:
	_crater.open(terrain, at, _data.lair_crater.x, _data.lair_slabs, _data.lair_crater.y, _data.lair_ground_color, seconds)
	if _blow == ZonesGiant.Blow.LINE and config.boss.line_move.is_physical():
		# La terra si apre lungo tutta la riga.
		for share: float in LINE_CRACKS:
			_crater.open(terrain, _at + (at - _at) * share, _data.lair_crater.x * 0.6, _data.lair_slabs / 2, _data.lair_crater.y * 0.8, _data.lair_ground_color, seconds)
	if _blow == ZonesGiant.Blow.SWEEP:
		_burst(at, Vector3.ZERO)


func _burst(at: Vector2, push: Vector3) -> void:
	_rubble.ground = TerrainData.height(terrain, at)
	_rubble.burst(Vector3(at.x, 0.0, at.y), _data.lair_rubble_count, push, _data.lair_ground_color * 1.5, _data.lair_ground_color * 2.2)


# --- Dove sta e come ci va ------------------------------------------------------------------

func _step(to: Vector2, speed: float, sim: float) -> void:
	var before: Vector2 = _stand
	_stand = _stand.move_toward(to, speed * sim)
	var moved: Vector2 = _stand - before
	if sim <= 0.0:
		return
	var pace: float = moved.length() / sim
	# Mentre indietreggia da un colpo la mano deve prima staccarsi.
	_gait(pace * (1.0 if moved.dot(_forward(_yaw)) >= 0.0 else -1.0), pace > 0.05)


func _turn(to: float, sim: float) -> void:
	var left: float = rad_to_deg(angle_difference(deg_to_rad(_yaw), deg_to_rad(to)))
	if absf(left) < FACING and _phase == ZonesGiant.Phase.CALM and _model.current_movement() == BossModel.IDLE:
		return
	_yaw += clampf(left * 0.12, -1.0, 1.0) * _data.lair_turn * sim


# Cammina, corre o sta fermo, secondo quanto si sposta. Un gesto che sta finendo (l'urlo, la mano che
# torna) non si interrompe se il corpo è fermo.
func _gait(speed: float, moves: bool) -> void:
	# Libera la mano anche se il corpo non deve spostarsi.
	var walking: bool = _model.current_movement() in [BossModel.WALK, BossModel.RUN, BossModel.STUCK, BossModel.STUCK_LEFT]
	if moves and absf(speed) >= _data.lair_run_from:
		_model.run(speed)
	elif moves:
		_model.walk(speed)
	elif walking:
		_model.play(BossModel.IDLE)


# Il corpo posato sul pendio: quattro mani, quattro quote.
func _place() -> void:
	var turned: Basis = Basis(Vector3.UP, deg_to_rad(_yaw))
	var reach: float = _model.config.size
	var high: PackedFloat32Array = PackedFloat32Array()
	for way: Vector3 in [turned.x, -turned.x, turned.z, -turned.z]:
		high.append(TerrainData.height(terrain, _stand + Vector2(way.x, way.z) * reach))
	var right: Vector3 = turned.x + Vector3.UP * (high[0] - high[1]) / (2.0 * reach)
	var ahead: Vector3 = turned.z + Vector3.UP * (high[2] - high[3]) / (2.0 * reach)
	var up: Vector3 = ahead.cross(right).normalized()
	var side: Vector3 = right.slide(up).normalized()
	var jolt: Vector3 = Vector3.ZERO
	if _jolt > 0.0:
		jolt = -turned.z * JOLT * _jolt + turned.x * sin(_jolt * 40.0) * JOLT * 0.5 * _jolt
	_model.transform = Transform3D(Basis(side, up, side.cross(up)).scaled_local(Vector3.ONE * _model.config.size),
			Vector3(_stand.x, (high[0] + high[1] + high[2] + high[3]) * 0.25, _stand.y) + jolt)


func _on_ground(at: Vector2, share: float = 0.0) -> Vector3:
	return TerrainData.ground(terrain, at, share * _model.config.size)


func _yaw_to(way: Vector2) -> float:
	return rad_to_deg(atan2(way.x, way.y)) if way.length_squared() > 0.0001 else _yaw


func _forward(yaw: float) -> Vector2:
	return Vector2(sin(deg_to_rad(yaw)), cos(deg_to_rad(yaw)))
