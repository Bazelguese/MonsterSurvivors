class_name DuelCamera
extends Camera3D
## La camera del duello col boss (docs/PIANO_REGIA_DUELLO.md, sezione 3). Va da
## un'inquadratura all'altra, ondeggia mentre si sceglie e dà una scossa sui
## colpi. hold() la ferma del tutto finché ci sono colpi del boss in arrivo:
## quello che le si chiede intanto aspetta. I numeri sono in DuelStageConfig.

## È cambiato l'angolo: quanto guarda in giù e quanto è girata, in gradi.
signal view_changed(tilt: float, turn: float)

const FAR: float = 300.0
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
## Quanto si è già avvicinata mentre si sceglie (0-1).
var _creep: float = 0.0
## La scossa in corso (secondi che restano).
var _shake_left: float = 0.0
var _shake_amount: float = 0.0
## Quanta scossa vuole il giocatore (Opzioni), 0-1.
var shake_share: float = 1.0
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
	_creep = 0.0
	_shake_left = 0.0
	_held = false
	_waiting.clear()
	_angle = Vector2.INF
	_apply()


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if _config == null:
		return
	delta *= speed
	if _held:
		# Ferma: al più finisce di tremare.
		if _shake_left > 0.0:
			_shake_left = maxf(_shake_left - delta, 0.0)
			_apply()
		return
	_elapsed = minf(_elapsed + delta, _seconds)
	_sway = move_toward(_sway, _sway_wanted, delta / _config.sway_fade)
	_sway_time += delta
	# Si avvicina piano solo da ferma, mentre si sceglie; poi torna indietro svelta.
	var closing: bool = _sway_wanted > 0.0 and _elapsed >= _seconds
	_creep = move_toward(_creep, 1.0 if closing else 0.0, delta / (_config.creep_seconds if closing else _config.sway_fade))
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


## even_held: anche mentre è ferma per i colpi in arrivo (solo se non c'è niente da premere).
func shake(amount: float, even_held: bool = false) -> void:
	if (_held and not even_held) or amount * _config.shake_strength * shake_share <= 0.0:
		return
	_shake_amount = amount * _config.shake_strength * shake_share
	_shake_left = _config.shake_seconds


## Ferma, finché non arriva release().
func hold() -> void:
	if _held:
		return
	if _elapsed < _seconds:
		# Non aveva finito di arrivare: ci si mette adesso.
		_elapsed = _seconds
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
	var eye: Vector3 = shot.look_at + view.z * shot.distance * (1.0 - _config.creep * smoothstep(0.0, 1.0, _creep))
	if _shake_left > 0.0:
		var fade: float = _shake_left / _config.shake_seconds
		var side: float = _shake_amount * fade * sin((1.0 - fade) * _config.shake_beats * TAU + 0.6)
		eye += view.x * side + view.y * side * 0.5
	fov = shot.fov
	transform = Transform3D(view * Basis(Vector3.BACK, deg_to_rad(roll)), eye)
	if absf(_angle.x - tilt) > SAME_ANGLE or absf(_angle.y - turn) > SAME_ANGLE:
		_angle = Vector2(tilt, turn)
		view_changed.emit(tilt, turn)
