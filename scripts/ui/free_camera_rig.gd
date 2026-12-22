class_name FreeCameraRig
extends CameraRig
## PROVA, da buttare se non piace (docs/PIANO_MAPPA3D.md, passo T1): la camera
## del gioco, girata dal giocatore. Fuori dal Focus gira tutto attorno al
## domatore e cambia di poco l'inclinazione; nel Focus e nella raffica tiene
## l'angolo in cui si stava guardando, e la piccola rotazione automatica del
## gioco è spenta. Avvicinamento, mira e raffica restano quelli del gioco.

@export var free_config: FreeCameraConfig

var free_turn: float = 0.0
var free_tilt: float = 45.0


func _ready() -> void:
	free_tilt = free_config.tilt_start
	super()


## Il mouse si è mosso di tanti pixel: a destra si guarda a destra, in su si
## guarda più lontano. Vale solo nella vista normale.
func look(pixels: Vector2) -> void:
	if _mode != Mode.CLASSIC:
		return
	var turned: float = -pixels.x * free_config.turn_per_pixel
	var before: float = free_tilt
	free_turn += turned
	free_tilt = clampf(free_tilt + pixels.y * free_config.tilt_per_pixel, free_config.tilt_min, free_config.tilt_max)
	# Subito, senza la dolcezza dei passaggi: la mano non deve sentire ritardo.
	_turn += turned
	_tilt += free_tilt - before
	_apply()


func mode_now() -> Mode:
	return _mode


## Il terreno inquadrato nella vista normale, attorno al domatore, con la
## camera girata com'è adesso (stesso ordine di ground_view_changed).
func free_corners() -> PackedVector2Array:
	var corners: PackedVector2Array = PackedVector2Array()
	for uv: Vector2 in [Vector2.ZERO, Vector2(1.0, 0.0), Vector2.ONE, Vector2(0.0, 1.0)]:
		corners.append(CameraConfig.turn_ground(config.ground_point_for(uv, _aspect(), free_tilt, config.distance), free_turn))
	return corners


func _target_turn() -> float:
	return free_turn


func _target() -> Array:
	var target: Array = super()
	# La vista normale (anche nel Focus prima che si scelga un mostro).
	if target[1] == config.tilt_degrees and target[2] == config.distance and target[0] == Vector2.ZERO:
		target[1] = free_tilt
	return target


# Nel primo piano della carica la camera guarda un po' dietro i piedi del
# mostro: "dietro" qui segue la rotazione, nel gioco è sempre a nord.
func _burst_target() -> Array:
	var target: Array = super()
	var share: float = 1.0
	if _strike:
		share = 0.0 if config.burst_style == CameraConfig.BurstStyle.CUT else 1.0 - smoothstep(0.0, 1.0, _phase_time / config.follow_seconds)
	var lift: Vector2 = Vector2(0.0, -WINDUP_LIFT)
	target[0] = (target[0] as Vector2) + (CameraConfig.turn_ground(lift, free_turn) - lift) * share
	return target
