class_name DuelDarkScenes
extends RefCounted
## "Il buio" (docs/superpowers/specs/2026-12-27-boss-padrone-design.md): le scene di chi attacca senza che
## si veda chi punta. Prima i suoi occhi da vicinissimo, poi si guarda con quelli, uno alla volta, e in campo
## largo si spegne la luna. Fatta la scelta tutto diventa nero, e quando torna la luce lui è già addosso a
## chi aveva scelto: non lo si vede mai muoversi.
## Come DuelMoments è un pezzo del regista, non un sistema a parte. Numeri in data/config/duel_stage.tres,
## gruppo "Il buio". Finché è buio niente qui deve dire chi punta: tutti sono guardati allo stesso modo, e
## conta solo quanto a lungo.

var stage: DuelStage


func _init(director: DuelStage) -> void:
	stage = director


## Quanto passa da quando la luce torna a quando qualcuno si muove, compreso il nero.
func appear_seconds() -> float:
	return stage.numbers().dark_shut + stage.numbers().dark_stare


# --- Lo sguardo ---

## Guarda over uno per uno (0 = il domatore, poi i mostri), prey più a lungo: seconds = quanto (x gli altri, y lui).
func gaze(over: PackedInt32Array, prey: int, seconds: Vector2) -> void:
	var config: DuelStageConfig = stage.numbers()
	_blink()
	stage.stare_at(DuelStage.EVERYONE)
	stage.look(_eyes_shot(config.gaze_far), 0.0)
	stage.camera().advance(0.0)
	stage.look(_eyes_shot(config.gaze_near), config.gaze_lead)
	stage.light_eyes(config.prepare_eyes, config.gaze_lead)
	stage.boss_growled.emit()
	var at: float = config.gaze_lead
	for k: int in over.size():
		stage.later(at, _gaze_at.bind(over[k] - 1, k == 0))
		at += seconds.y if over[k] == prey else seconds.x
	stage.later(at, _moon_dies)
	stage.occupy(at + config.moon_seconds + config.lights_out_seconds)


# Con i suoi occhi: chi guarda sta in mezzo, sotto ha il cerchio rosso, e si ritrae.
func _gaze_at(who: int, first: bool) -> void:
	var config: DuelStageConfig = stage.numbers()
	if first:
		_blink()
	# Più guarda qualcuno, più gli si avvicina: è lo stesso passo per tutti.
	var near: DuelShot = _his_view(who)
	near.distance -= config.gaze_push * config.gaze_stare
	var turn: float = 0.0 if first else config.gaze_turn
	if config.flow != null:
		stage.travel([_his_view(who), near], PackedFloat32Array([turn, turn + config.gaze_stare]))
	else:
		stage.look(_his_view(who), turn)
	stage.stare_at(who)


func _moon_dies() -> void:
	var config: DuelStageConfig = stage.numbers()
	_blink()
	stage.stare_at(DuelStage.EVERYONE)
	stage.look(stage.everyone_shot(), 0.0)
	stage.light_eyes(config.roar_eyes, config.moon_seconds)
	stage.later(config.moon_seconds, func() -> void: stage.darken(1.0, config.lights_out_seconds))


# Gli occhi da vicino, di tre quarti dalla parte della squadra.
func _eyes_shot(distance: float) -> DuelShot:
	var shot: DuelShot = stage.numbers().gaze_shot.duplicate() as DuelShot
	shot.look_at += stage.rest_eyes_point()
	shot.distance = distance
	return shot


# Dai suoi occhi verso who.
func _his_view(who: int) -> DuelShot:
	var config: DuelStageConfig = stage.numbers()
	var middle: Vector3 = stage.figure_of(who).middle()
	var from: Vector3 = stage.rest_eyes_point()
	return seen_from(from + from.direction_to(middle) * config.gaze_ahead, middle, config.gaze_fov, config.gaze_roll)


func _blink() -> void:
	var config: DuelStageConfig = stage.numbers()
	stage.screen_blinked.emit(config.blink_shut, config.blink_opens, true)


# --- Torna la luce ---

## Nero di colpo; poi lui è già lì, addosso a target.
func appear(target: int) -> void:
	var config: DuelStageConfig = stage.numbers()
	stage.screen_blinked.emit(config.dark_shut, 0.0, false)
	stage.darken(0.0, 0.0)
	stage.look(reveal_shot(target), 0.0, target)
	stage.later(config.dark_shut, func() -> void:
		stage.boss_growled.emit()
		stage.quake(config.dark_shake))
	stage.occupy(appear_seconds() + 0.02)


## Da dietro a target, in basso: lui davanti, e il boss che lo sovrasta. Arretra e abbassa lo sguardo quanto
## basta perché si vedano tutti e due: lui sopra le caselle, gli occhi del boss sotto la sua barra.
func reveal_shot(target: int) -> DuelShot:
	var config: DuelStageConfig = stage.numbers()
	var eyes: Vector3 = stage.eyes_point()
	var back: float = config.reveal_eye.z
	while back < config.reveal_most:
		var up: float = config.reveal_up
		while up > 0.0:
			var shot: DuelShot = _behind(target, back, up)
			var low: float = stage.seen_in(shot, target).position.y
			var high: float = (eyes - shot.eye()).dot(shot.view().y) / (shot.depth_of(eyes) * tan(deg_to_rad(shot.fov) * 0.5))
			if low >= config.reveal_room.x and high <= config.reveal_room.y:
				return shot
			up -= 0.2
		back += 0.4
	return _behind(target, config.reveal_most, config.reveal_up * 0.5)


func _behind(target: int, far: float, up: float) -> DuelShot:
	var config: DuelStageConfig = stage.numbers()
	var place: Vector3 = stage.place_of(target)
	var boss: Vector3 = stage.boss_place()
	var way: Vector3 = place.direction_to(boss)
	var across: Vector3 = way.cross(Vector3.UP)
	var eye: Vector3 = place - way * far + across * config.reveal_eye.x + Vector3.UP * config.reveal_eye.y
	var at: Vector3 = place.lerp(boss, config.reveal_share) + Vector3.UP * up
	return seen_from(eye, at, config.reveal_fov, config.reveal_roll)


## L'inquadratura di chi sta in eye e guarda at.
static func seen_from(eye: Vector3, at: Vector3, fov: float, roll: float) -> DuelShot:
	var shot: DuelShot = DuelShot.new()
	var back: Vector3 = at.direction_to(eye)
	shot.look_at = at
	shot.distance = at.distance_to(eye)
	shot.tilt = rad_to_deg(asin(back.y))
	shot.turn = rad_to_deg(atan2(back.x, back.z))
	shot.fov = fov
	shot.roll = roll
	return shot
