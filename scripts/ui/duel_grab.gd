class_name DuelGrab
extends RefCounted
## La presa del boss in 3D (BossAttackData.Gesture.GRAB), vista dal regista: chi è stato afferrato segue
## la sua mano, girandosi con lei, e si dibatte, la camera si avvicina mentre lui lo guarda, poi torna indietro in tempo per
## lo schianto. Se qualcuno ferma il colpo, la mano si apre e lui torna al suo posto. Il movimento è del
## corpo (tools/boss_moves.py, grab); i tempi della camera in data/config/duel_stage.tres, "La presa".

## In quanto si attacca alla mano che lo prende.
const HOLD_SECONDS: float = 0.07

var stage: DuelStage

var _who: int = 0
var _victim: DuelFigure
var _held: bool = false
var _landed: bool = false
var _next_kick: float = 0.0
## L'inquadratura dei colpi, a cui tornare.
var _shot: DuelShot
## Una presa nuova rende vecchie le cose rimandate da quella prima.
var _turn: int = 0
## Il viaggio della camera, per chi ne ha uno suo in questo colpo.
var _view: DuelGrabView
## Il viaggio si chiede una volta, quando il corpo ha cominciato a muoversi.
var _asked: bool = true


func _init(director: DuelStage) -> void:
	stage = director


## Sta per afferrare who.
func begin(who: int, shot: DuelShot) -> void:
	drop()
	_turn += 1
	_who = who
	_victim = stage.figure_of(who)
	_shot = shot
	# Prima si muove lui, poi chi ha in mano: se no resterebbe un fotogramma indietro.
	stage.boss_figure().moves_first(true)
	_view = null
	_asked = stage.numbers().flow == null
	var times: Vector4 = stage.numbers().grab_times
	stage.later(times.x, _look_close.bind(_turn))
	stage.later(times.z, _look_back.bind(_turn))


## Vero mentre qualcuno è nella sua mano.
func is_holding() -> bool:
	return _held


func advance(delta: float) -> void:
	if _victim == null:
		return
	if not _asked and stage.boss_figure().model().is_striking():
		_asked = true
		_view = stage.boss_figure().grab_view()
		if _view != null:
			_follow(0)
	if not stage.boss_figure().is_holding():
		if _held:
			_release()
		return
	if not _held:
		_held = true
		_next_kick = 0.0
	# È un pezzo solo con la mano: ci va in un attimo, poi la segue e si gira con lei.
	_victim.held = stage.boss_figure().holding()
	_victim.held_share = move_toward(_victim.held_share, 1.0, delta / HOLD_SECONDS)
	# Chi sparisce dentro al boss è grande quanto dice lui, in quell'istante.
	var shape: Vector2 = stage.boss_figure().grip_shape()
	_victim.squeezed = shape if _view != null else _victim.squeezed.move_toward(shape, delta * 3.0)
	_next_kick -= delta
	if _next_kick <= 0.0 and not _landed:
		_next_kick = stage.numbers().grab_struggle_seconds
		_victim.struggle()


## La mano è arrivata a terra: resta schiacciato lì sotto finché lei si riapre. Se è stata fermata
## (freed) lui le scappa subito.
func lands(freed: bool) -> void:
	if _victim == null:
		return
	_landed = true
	if freed or not _held:
		_release()


# La mano si apre: si rialza al suo posto.
func _release() -> void:
	if is_instance_valid(_victim) and _victim.held_share > 0.0:
		_victim.let_down(stage.numbers().grab_freed_seconds, 0.12 if _landed else 0.35)
	_let_go()


## L'attacco è finito: chi è sotto la mano ci resta finché lei si alza, gli altri tornano giù.
func over() -> void:
	if not _landed:
		_release()


## Subito: il duello ricomincia o la presa è un'altra.
func drop() -> void:
	if _victim != null:
		_release()


func _let_go() -> void:
	_victim = null
	_held = false
	_landed = false
	if stage.boss_figure() != null:
		stage.boss_figure().moves_first(false)


# Il viaggio dall'inquadratura from al prossimo stacco, che fa ripartire il resto.
func _follow(from: int) -> void:
	var model: BossModel = stage.boss_figure().model()
	var shots: Array[DuelShot] = []
	var times: PackedFloat32Array = PackedFloat32Array()
	for k: int in range(from, _view.shots.size()):
		var wait: float = model.seconds_until(_view.moments[k])
		if _view.cuts.has(k) and k > from:
			stage.later(maxf(wait - stage.numbers().blink_shut * 0.5, 0.0), _cut.bind(k, _turn))
			break
		shots.append(stage.framed(_view.shots[k], _who))
		times.append(0.0 if _view.cuts.has(k) else wait)
	if from == 0:
		stage.blow_scenes().unhurried(shots, times)
	stage.travel(shots, times, _who, DuelStage.EVERYONE, true)


func _cut(k: int, turn: int) -> void:
	# Se nel frattempo è finito tutto, o qualcuno gliel'ha fatto sputare, si resta dove si è.
	if turn != _turn or _victim == null or _landed:
		return
	stage.screen_blinked.emit(stage.numbers().blink_shut, stage.numbers().blink_opens, false)
	_follow(k)


func _look_close(turn: int) -> void:
	if turn != _turn or not _held or _view != null:
		return
	var config: DuelStageConfig = stage.numbers()
	var shot: DuelShot = _shot.duplicate() as DuelShot
	var ahead: Vector3 = stage.boss_figure().face_way()
	shot.look_at = stage.boss_figure().eyes_point() + ahead * config.grab_aim.x + Vector3.UP * config.grab_aim.y
	var across: Vector3 = ahead.cross(Vector3.UP).normalized()
	shot.look_at += across * signf((_victim.held.origin - stage.boss_place()).dot(across)) * config.grab_aim.z
	shot.distance = config.grab_distance
	shot.tilt = config.grab_tilt
	# Gira attorno a lui solo quanto basta: troppo di lato, chi ha in mano gli coprirebbe il volto.
	var eye: Vector3 = _shot.view().z
	var aside: float = rad_to_deg(Vector2(ahead.x, ahead.z).angle_to(Vector2(eye.x, eye.z)))
	shot.turn = _shot.turn + aside - clampf(aside, -config.grab_side, config.grab_side)
	shot.source = _shot.origin()
	if config.flow != null:
		var lasts: float = config.grab_times.z - config.grab_times.x
		stage.blow_scenes().grab(shot, _shot, config.grab_times.y, lasts, _who)
		return
	stage.look_through_hold(shot, config.grab_times.y, _who)


func _look_back(turn: int) -> void:
	if turn == _turn and _held and _view == null and stage.numbers().flow == null:
		stage.look_through_hold(_shot, stage.numbers().grab_times.w, _who)
