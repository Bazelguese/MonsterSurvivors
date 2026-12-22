class_name DuelCamera
extends Camera3D
## La camera del duello col boss (docs/PIANO_REGIA_DUELLO.md, sezione 3). Va da
## un'inquadratura all'altra, ondeggia mentre si sceglie, dà una spinta quando
## si cambia mostro e una scossa sui colpi. hold() la ferma del tutto finché ci
## sono colpi del boss in arrivo: quello che le si chiede intanto aspetta.
## I numeri sono in DuelStageConfig.

## È cambiato l'angolo: quanto guarda in giù e quanto è girata, in gradi.
signal view_changed(tilt: float, turn: float)

const FAR: float = 300.0
## In quanti secondi l'ondeggiare nasce o si spegne.
const SWAY_FADE: float = 0.4
const SHAKE_SECONDS: float = 0.3
const SHAKE_BEATS: float = 4.0
## Sotto questa differenza (gradi) l'angolo è lo stesso.
const SAME_ANGLE: float = 0.001

## Quanto corre (1 = normale).
var speed: float = 1.0

var _config: DuelStageConfig
var _from: DuelShot
var _to: DuelShot
var _elapsed: float = 0.0
var _seconds: float = 0.0
## L'ondeggiare: quanto adesso, quanto deve diventare, a che punto è.
var _sway: float = 0.0
var _sway_wanted: float = 0.0
var _sway_time: float = 0.0
## La spinta e la scossa in corso (secondi che restano).
var _push_left: float = 0.0
var _push_at: Vector3 = Vector3.ZERO
var _shake_left: float = 0.0
var _shake_amount: float = 0.0
var _held: bool = false
## L'inquadratura chiesta mentre era ferma: {shot, seconds, sway}.
var _waiting: Dictionary = {}
var _angle: Vector2 = Vector2.INF


func setup(config: DuelStageConfig) -> void:
	_config = config
	far = FAR
	_from = config.wide_shot
	_to = config.wide_shot
	_elapsed = 0.0
	_seconds = 0.0
	_sway = 0.0
	_sway_wanted = 0.0
	_sway_time = 0.0
	_push_left = 0.0
	_shake_left = 0.0
	_held = false
	_waiting.clear()
	_angle = Vector2.INF
	_apply()


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if _held or _config == null:
		return
	delta *= speed
	_elapsed = minf(_elapsed + delta, _seconds)
	_sway = move_toward(_sway, _sway_wanted, delta / SWAY_FADE)
	_sway_time += delta
	_push_left = maxf(_push_left - delta, 0.0)
	_shake_left = maxf(_shake_left - delta, 0.0)
	_apply()


## Va su un'inquadratura in seconds secondi. sway: quanto ondeggia poi (0-1).
func go(shot: DuelShot, seconds: float, sway: float = 0.0) -> void:
	if _held:
		_waiting = {"shot": shot, "seconds": seconds, "sway": sway}
		return
	_from = _now()
	_to = shot
	_elapsed = 0.0
	_seconds = maxf(seconds, 0.0)
	_sway_wanted = sway


## Una spinta breve verso un punto a terra, e ritorno.
func push(toward: Vector3) -> void:
	if _held:
		return
	_push_at = toward
	if _push_left <= 0.0:
		_push_left = _config.push_seconds
	elif _push_left < _config.push_seconds * 0.5:
		# Stava tornando: riparte da dov'è, senza scatti.
		_push_left = _config.push_seconds - _push_left


func shake(amount: float) -> void:
	if _held or amount * _config.shake_strength <= 0.0:
		return
	_shake_amount = amount * _config.shake_strength
	_shake_left = SHAKE_SECONDS


## Ferma, finché non arriva release().
func hold() -> void:
	if _held:
		return
	if _elapsed < _seconds:
		# Non aveva finito di arrivare: ci si mette adesso.
		_elapsed = _seconds
		_push_left = 0.0
		_shake_left = 0.0
		_apply()
	_held = true


func release() -> void:
	_held = false
	if not _waiting.is_empty():
		go(_waiting["shot"], _waiting["seconds"], _waiting["sway"])
		_waiting.clear()


func is_held() -> bool:
	return _held


## L'inquadratura dove sta andando.
func aim() -> DuelShot:
	return _to


## Dove si vedrà un punto (da 0 a 1 sullo schermo) quando sarà arrivata.
func project_at_arrival(point: Vector3) -> Vector2:
	var view: Vector2 = get_viewport().get_visible_rect().size
	if view.x <= 0.0 or view.y <= 0.0:
		return Vector2.ZERO
	# Ci si mette là per un istante: a schermo non si vede.
	var here: Transform3D = transform
	var lens: float = fov
	transform = Transform3D(_to.view(), _to.eye())
	fov = _to.fov
	var seen: Vector2 = unproject_position(point) / view
	transform = here
	fov = lens
	return seen


func _now() -> DuelShot:
	if _seconds <= 0.0 or _elapsed >= _seconds:
		return _to
	return DuelShot.between(_from, _to, smoothstep(0.0, 1.0, sqrt(_elapsed / _seconds)))


func _apply() -> void:
	var shot: DuelShot = _now()
	var beat: float = _sway_time * TAU / maxf(_config.sway_seconds, 0.1)
	# Gira attorno al centro della scena: i tre giri non coincidono mai.
	var tilt: float = shot.tilt + _sway * _config.sway_tilt * sin(beat * 1.37 + 1.0)
	var turn: float = shot.turn + _sway * _config.sway_turn * sin(beat)
	var roll: float = shot.roll + _sway * _config.sway_roll * sin(beat * 0.73)
	var view: Basis = CameraConfig.sprite_basis(tilt, turn)
	var eye: Vector3 = shot.look_at + view.z * shot.distance
	if _push_left > 0.0:
		var share: float = sin(PI * _push_left / _config.push_seconds)
		eye += (_push_at + Vector3.UP - eye).normalized() * _config.push_distance * share
		roll += _config.push_roll * share
	if _shake_left > 0.0:
		var fade: float = _shake_left / SHAKE_SECONDS
		var side: float = _shake_amount * fade * sin((1.0 - fade) * SHAKE_BEATS * TAU + 0.6)
		eye += view.x * side + view.y * side * 0.5
	fov = shot.fov
	transform = Transform3D(view * Basis(Vector3.BACK, deg_to_rad(roll)), eye)
	if absf(_angle.x - tilt) > SAME_ANGLE or absf(_angle.y - turn) > SAME_ANGLE:
		_angle = Vector2(tilt, turn)
		view_changed.emit(tilt, turn)
