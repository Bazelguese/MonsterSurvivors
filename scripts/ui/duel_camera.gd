class_name DuelCamera
extends Camera3D
## La camera del duello col boss (docs/PIANO_REGIA_DUELLO.md, sezione 3). Va da
## un'inquadratura all'altra, ondeggia mentre si sceglie e dà una scossa sui
## colpi. hold() la ferma del tutto finché ci sono colpi del boss in arrivo:
## quello che le si chiede intanto aspetta. I numeri sono in DuelStageConfig.

## È cambiato l'angolo: quanto guarda in giù e quanto è girata, in gradi.
signal view_changed(tilt: float, turn: float)
## Uno stacco: la camera è da un'altra parte senza fare la strada (solo con DuelFlow).
signal cut

const FAR: float = 300.0
## Per quanto, passata una tappa, le scritte si mettono ancora come se fosse lì.
const STOP_LASTS: float = 0.08
## Entro quante unità e gradi due inquadrature sono la stessa.
const SAME_SHOT: float = 0.01
## La velocità massima di un viaggio, rispetto a quella media.
const PEAK: float = 1.875
## Di quanto si allunga per volta un viaggio troppo svelto.
const CALMER: float = 1.08
## In quanti pezzi si guarda la strada per trovare il punto in cui corre di più.
const PEAK_STEPS: int = 48
## Arrivando comincia già a scivolare: la strada da sola deve stare un filo sotto la velocità massima.
const DRIFTS: float = 0.96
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
## Con DuelFlow: le inquadrature da passare con quando ci arriva e a che velocità
## ({at, values, speed}), dov'è adesso e quanto corre (i valori di _values), quanto
## ha continuato a scivolare da quando è arrivata, e quanto scorre il suo tempo.
var _flow: DuelFlow
var _knots: Array[Dictionary] = []
var _state: PackedFloat32Array = PackedFloat32Array()
var _rush: PackedFloat32Array = PackedFloat32Array()
## Le tappe in cui succede qualcosa: {at, shot}.
var _stops: Array[Dictionary] = []
var _drift: float = 0.0
var _drift_way: float = 1.0
var _rate: float = 1.0
var _stills: bool = false
## Lo stacco chiesto, che si fa al prossimo fotogramma: se intanto le si chiede un
## viaggio parte da dov'è. E quanto si avvicina scivolando (0-1).
var _cut_to: DuelShot
var _drift_near: float = 1.0


func setup(config: DuelStageConfig) -> void:
	_config = config
	_flow = config.flow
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
	_rate = 1.0
	_stills = false
	_stops = []
	_cut_to = null
	if _flow != null:
		_jump(_to)
	_apply()


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if _config == null:
		return
	delta *= speed
	if _flow != null:
		_flow_on(delta)
		return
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
	if _flow != null:
		travel([shot], PackedFloat32Array([_unhurried(shot, seconds)]), sway)
		_calm_down(seconds * _flow.longest)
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
	if _elapsed < _seconds and _flow == null:
		# Non aveva finito di arrivare: ci si mette adesso.
		_elapsed = _seconds
		_shake_left = 0.0
		_apply()
	_held = true


func release() -> void:
	_held = false
	_stills = false
	if not _waiting.is_empty():
		go(_waiting["shot"], _waiting["seconds"], _waiting["sway"])
		_waiting.clear()


func is_held() -> bool:
	return _held


## Dov'è adesso, senza scosse né ondeggio.
func place() -> DuelShot:
	return _now()


## L'inquadratura dove sta andando.
func aim() -> DuelShot:
	return _to


## Fra quanti secondi ci arriva.
func time_left() -> float:
	return maxf(_seconds - _elapsed, 0.0)


## Dove si vedrà un punto (da 0 a 1 sullo schermo) quando sarà arrivata.
func project_at_arrival(point: Vector3) -> Vector2:
	var view: Vector2 = get_viewport().get_visible_rect().size
	if view.x <= 0.0 or view.y <= 0.0:
		return Vector2.ZERO
	# Ci si mette là per un istante: a schermo non si vede.
	var here: Transform3D = transform
	var lens: float = fov
	var there: DuelShot = _soon()
	transform = Transform3D(there.view(), there.eye())
	fov = there.fov
	var seen: Vector2 = unproject_position(point) / view
	transform = here
	fov = lens
	return seen


# La tappa a cui sta arrivando, o in cui è appena stata.
func _soon() -> DuelShot:
	for stop: Dictionary in _stops:
		if _elapsed <= (stop["at"] as float) + STOP_LASTS:
			return stop["shot"]
	return _to


# --- Sempre in movimento (DuelFlow) ---

## Passa da queste inquadrature senza fermarsi, e all'ultima arriva piano. times: a
## quanti secondi da adesso è su ognuna (la prima a zero = ci si mette subito).
## Parte da dov'è, con la velocità che ha. stops: a ogni tappa succede qualcosa, e le scritte
## vanno messe dove si vedrà da lì (project_at_arrival), non da dove finisce il viaggio.
func travel(shots: Array[DuelShot], times: PackedFloat32Array, sway: float = 0.0, stops: bool = false) -> void:
	_stops = []
	var goal: DuelShot = shots[-1]
	_sway_wanted = sway
	# Ci sta già andando: continua (se non deve prima passare da un'altra parte).
	if shots.size() == 1 and times[-1] > 0.0 and _cut_to == null and not _knots.is_empty() and _is_same(goal, _to):
		_to = goal
		return
	_to = goal
	_drift_near = 1.0
	_cut_to = goal if times[-1] <= 0.0 else null
	if _cut_to != null:
		return
	if times[0] <= 0.0:
		_jump(shots[0])
		cut.emit()
	_knots = _route(shots, times)
	_elapsed = 0.0
	_seconds = _knots[-1]["at"]
	if stops:
		for k: int in shots.size():
			_stops.append({"at": times[k], "shot": shots[k]})
	_drift = 0.0
	# Continua a girare dalla parte in cui stava girando.
	var turned: float = _values(goal)[5] - _state[5]
	if absf(turned) > 0.5:
		_drift_way = signf(turned)


## Quanto correrebbe, partendo adesso, passando da queste inquadrature (times come in travel): fino a 1 non è troppo.
func haste_of(shots: Array[DuelShot], times: PackedFloat32Array) -> float:
	return _peak(_route(shots, times), PEAK_STEPS / 2) / (_flow.fastest * DRIFTS)


# La strada da dov'è: le inquadrature da passare, con quando ci arriva e quanto corre lì.
func _route(shots: Array[DuelShot], times: PackedFloat32Array) -> Array[Dictionary]:
	var knots: Array[Dictionary] = [{"at": 0.0, "values": _state.duplicate(), "speed": _rush.duplicate()}]
	for k: int in range(1 if times[0] <= 0.0 else 0, shots.size()):
		knots.append({"at": maxf(times[k], knots[-1]["at"] + 0.01), "values": _values(shots[k]), "speed": _nothing()})
	# Nelle inquadrature di passaggio corre come fra quella prima e quella dopo.
	for k: int in range(1, knots.size() - 1):
		var before: Dictionary = knots[k - 1]
		var after: Dictionary = knots[k + 1]
		for i: int in _state.size():
			knots[k]["speed"][i] = (after["values"][i] - before["values"][i]) / (after["at"] - before["at"])
	return knots


# Quanti secondi ci vogliono per arrivarci senza correre troppo.
func _unhurried(shot: DuelShot, seconds: float) -> float:
	if seconds <= 0.0:
		return 0.0
	return clampf(_flow.seconds_for(_now(), shot), seconds, seconds * _flow.longest)


# Chi parte di corsa verso un'altra parte ci mette un po' di più, al massimo most secondi: se no nella
# svolta correrebbe troppo. Chi arriva già di corsa, col viaggio più lungo può anche correre di più: se nessuna
# durata basta si tiene la più calma.
func _calm_down(most: float) -> void:
	if _knots.size() != 2 or _elapsed > 0.0 or _seconds <= 0.0:
		return
	var calmest: float = _seconds
	var least: float = _peak(_knots)
	var long: float = _seconds
	while least > _flow.fastest * DRIFTS and long * CALMER <= most:
		long *= CALMER
		_knots[1]["at"] = long
		var peak: float = _peak(_knots)
		if peak < least:
			least = peak
			calmest = long
	_knots[1]["at"] = calmest
	_seconds = calmest


# Quanto correrà l'occhio nel punto in cui corre di più.
func _peak(knots: Array[Dictionary], steps: int = PEAK_STEPS) -> float:
	var out: float = 0.0
	var long: float = knots[-1]["at"]
	var last: Vector3 = _shot_of(_along(0.0, knots)).eye()
	for k: int in range(1, steps + 1):
		var next: Vector3 = _shot_of(_along(long * k / steps, knots)).eye()
		out = maxf(out, next.distance_to(last) * steps / long)
		last = next
	return out


## Arrivata, scivola da questa parte (1 o -1) senza avvicinarsi.
func steer(way: float) -> void:
	_drift_way = way
	_drift_near = 0.0


## Ferma del tutto mentre c'è un tasto da premere a tempo, e poi riparte.
func still(on: bool) -> void:
	_stills = on


func _is_same(a: DuelShot, b: DuelShot) -> bool:
	return a.eye().distance_to(b.eye()) < SAME_SHOT and a.look_at.distance_to(b.look_at) < SAME_SHOT and absf(a.fov - b.fov) < SAME_SHOT


func _flow_on(delta: float) -> void:
	if _cut_to != null:
		_jump(_cut_to)
		_cut_to = null
		cut.emit()
	_shake_left = maxf(_shake_left - delta, 0.0)
	_rate = move_toward(_rate, 0.0 if _stills else 1.0, delta / _flow.still_seconds)
	delta *= _rate
	if delta <= 0.0:
		_apply()
		return
	_elapsed = minf(_elapsed + delta, _seconds)
	var before: PackedFloat32Array = _state
	# Comincia a scivolare già mentre arriva, così non c'è mai un istante ferma.
	_drift += delta * smoothstep(0.4, 1.0, _elapsed / maxf(_seconds, 0.01) if _seconds > 0.0 else 1.0)
	var gone: float = 1.0 - exp(-_drift / _flow.drift_seconds)
	_state = _along(_elapsed, _knots)
	if _sway_wanted <= 0.0:
		_state[3] *= 1.0 - _flow.drift_near * _drift_near * gone
		_state[5] += _drift_way * _flow.drift_turn * gone
	# Guarda in su quanto basta per restare sopra il terreno.
	_state[4] = maxf(_state[4], rad_to_deg(asin(clampf((_flow.lowest - _state[1]) / _state[3], -1.0, 1.0))))
	for i: int in _state.size():
		_rush[i] = (_state[i] - before[i]) / delta
	_sway = move_toward(_sway, _sway_wanted, delta / maxf(_config.sway_fade * maxf(_sway_wanted, _sway) * 2.0, 0.1))
	_sway_time += delta
	var closing: bool = _sway_wanted > 0.0 and _elapsed >= _seconds
	_creep = move_toward(_creep, 1.0 if closing else 0.0, delta / (_config.creep_seconds if closing else _config.sway_fade * 2.0))
	_apply()


func _jump(shot: DuelShot) -> void:
	_state = _values(shot)
	_rush = _nothing()
	_knots = [{"at": 0.0, "values": _values(shot), "speed": _nothing()}]
	_elapsed = 0.0
	_seconds = 0.0
	_drift = 0.0
	_creep = 0.0
	_sway = _sway_wanted


# Dov'è lungo la strada dopo at secondi: fra un'inquadratura e l'altra parte e
# arriva senza strappi, né di velocità né di spinta.
func _along(at: float, knots: Array[Dictionary]) -> PackedFloat32Array:
	var k: int = 1
	while k < knots.size() - 1 and at > knots[k]["at"]:
		k += 1
	if k >= knots.size():
		return (knots[-1]["values"] as PackedFloat32Array).duplicate()
	var from: Dictionary = knots[k - 1]
	var to: Dictionary = knots[k]
	var long: float = to["at"] - from["at"]
	var s: float = clampf((at - from["at"]) / long, 0.0, 1.0)
	var out: PackedFloat32Array = _nothing()
	for i: int in out.size():
		var gap: float = to["values"][i] - from["values"][i]
		var starts: float = from["speed"][i] * long
		var ends: float = to["speed"][i] * long
		out[i] = from["values"][i] + starts * s + (10.0 * gap - 6.0 * starts - 4.0 * ends) * pow(s, 3.0) \
				+ (-15.0 * gap + 8.0 * starts + 7.0 * ends) * pow(s, 4.0) + (6.0 * gap - 3.0 * starts - 3.0 * ends) * pow(s, 5.0)
	return out


static func _values(shot: DuelShot) -> PackedFloat32Array:
	return PackedFloat32Array([shot.look_at.x, shot.look_at.y, shot.look_at.z, shot.distance, shot.tilt, shot.turn, shot.fov, shot.roll])


static func _shot_of(values: PackedFloat32Array) -> DuelShot:
	var out: DuelShot = DuelShot.new()
	out.look_at = Vector3(values[0], values[1], values[2])
	out.distance = values[3]
	out.tilt = values[4]
	out.turn = values[5]
	out.fov = values[6]
	out.roll = values[7]
	return out


static func _nothing() -> PackedFloat32Array:
	return PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])


func _now() -> DuelShot:
	if _flow != null:
		return _shot_of(_state)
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
