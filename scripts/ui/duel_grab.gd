class_name DuelGrab
extends RefCounted
## La presa del boss in 3D (BossAttackData.Gesture.GRAB), vista dal regista: chi è stato afferrato segue
## la sua mano e si dibatte, la camera si avvicina mentre lui lo guarda, poi torna indietro in tempo per
## lo schianto. Se qualcuno ferma il colpo, la mano si apre e lui torna al suo posto. Il movimento è del
## corpo (tools/boss_moves.py, grab); i tempi della camera in data/config/duel_stage.tres, "La presa".

var stage: DuelStage

var _who: int = 0
var _victim: DuelFigure
var _held: bool = false
var _next_kick: float = 0.0
## L'inquadratura dei colpi, a cui tornare.
var _shot: DuelShot
## Una presa nuova rende vecchie le cose rimandate da quella prima.
var _turn: int = 0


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
	var times: Vector4 = stage.numbers().grab_times
	stage.later(times.x, _look_close.bind(_turn))
	stage.later(times.z, _look_back.bind(_turn))


## Vero mentre qualcuno è nella sua mano.
func is_holding() -> bool:
	return _held


func advance(delta: float) -> void:
	if _victim == null:
		return
	var hand: Vector3 = stage.boss_figure().holding()
	if not hand.is_finite():
		if _held:
			drop()
		return
	if not _held:
		_held = true
		_next_kick = 0.0
	# Un po' davanti alla mano e sopra: le dita lo stringono, ma si vede.
	var config: DuelStageConfig = stage.numbers()
	_victim.carried = hand - _victim.middle() + _victim.global_basis.z.normalized() * config.grab_show.x * _victim.thinness() + Vector3.UP * config.grab_show.y
	# Mai sotto terra.
	_victim.carried.y = maxf(_victim.carried.y, 0.0)
	_victim.squeezed = _victim.squeezed.move_toward(stage.boss_figure().grip_shape(), delta * 3.0)
	_next_kick -= delta
	if _next_kick <= 0.0:
		_next_kick = stage.numbers().grab_struggle_seconds
		_victim.struggle()


## La mano è arrivata a terra, o è stata fermata (freed): lui torna al suo posto.
func lands(freed: bool) -> void:
	if _victim == null:
		return
	_victim.let_down(stage.numbers().grab_freed_seconds if freed and _held else 0.06, freed and _held)
	_let_go()


## Subito, senza scena: l'attacco è finito o il duello ricomincia.
func drop() -> void:
	if _victim != null and is_instance_valid(_victim):
		lands(true)
	_let_go()


func _let_go() -> void:
	_victim = null
	_held = false
	if stage.boss_figure() != null:
		stage.boss_figure().moves_first(false)


func _look_close(turn: int) -> void:
	if turn != _turn or not _held:
		return
	var config: DuelStageConfig = stage.numbers()
	var shot: DuelShot = _shot.duplicate() as DuelShot
	var ahead: Vector3 = stage.boss_figure().face_way()
	shot.look_at = stage.boss_figure().eyes_point() + ahead * config.grab_aim.x + Vector3.UP * config.grab_aim.y
	shot.distance = config.grab_distance
	shot.tilt = config.grab_tilt
	# Gira attorno a lui solo quanto basta: troppo di lato, chi ha in mano gli coprirebbe il volto.
	var eye: Vector3 = _shot.view().z
	var aside: float = rad_to_deg(Vector2(ahead.x, ahead.z).angle_to(Vector2(eye.x, eye.z)))
	shot.turn = _shot.turn + aside - clampf(aside, -config.grab_side, config.grab_side)
	shot.source = _shot.origin()
	stage.look_through_hold(shot, config.grab_times.y, _who)


func _look_back(turn: int) -> void:
	if turn == _turn and _held:
		stage.look_through_hold(_shot, stage.numbers().grab_times.w, _who)
