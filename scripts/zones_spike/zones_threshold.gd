class_name ZonesThreshold
extends Node
## Il regista della soglia: quando si chiede di entrare nella tana, la telecamera scende alle spalle del domatore,
## davanti all'orda che aspetta; guardando "Non ancora" gli gira attorno e si vede la brughiera con la luna. La
## schermata (ZonesLairScreen) è disegnata sopra e gli dice cosa si guarda.
## Il gioco è già fermo. Qui si sposta solo quello che si vede: se non si entra, dietro al nero tutti tornano
## dov'erano; se si entra, la telecamera si butta nella tana e la mano passa a ZonesEntrance. Solo segnali.

signal staged_changed(active: bool)
signal framed(look: Vector3, tilt: float, turn: float, distance: float, lens: float, roll: float)
signal released(turn: float, at_once: bool)
signal tamer_led(at: Vector2, way: Vector2, movement: StringName, speed: float, at_once: bool)
signal tamer_looked(at: Vector3, at_once: bool)
signal squad_placed(spots: PackedVector2Array, look: Vector2, tint: Color, at_once: bool)
## Chi è in sella scende.
signal dismounted
## L'orda della tana si vede a cerchi attorno a center, ferma; gli altri nemici non si vedono. E la fine.
signal crowd_posed(center: Vector2, hole: float, way: Vector2, lane: float)
signal crowd_unposed
signal grass_parted(at: Vector2, way: Vector2, radius: float, amount: float)
signal music_hushed(active: bool, seconds: float)
signal sound_wanted(sound: SoundData)
## Per ZonesEntranceView: la luce, quanto è nero lo schermo (0-1), e la fine.
signal shot_started(shot: ZonesShot, moon: Vector3, home: Vector2, way: Vector2)
signal dimmed(amount: float)
signal closed
## Per la schermata: le scritte entrano fra tanti secondi.
signal words_wanted(seconds: float)
## Per la tana: si entra, o non ancora. Arrivano quando qui è tutto finito.
signal entered
signal left

enum Step { AWAY, SHUTTING, HERE, PLUNGING, LEAVING }

@export var config: ZonesThresholdConfig
@export var terrain: TerrainData
## Il centro della mappa: la tana si apre da quella parte (come in ZonesConfig).
@export var middle: Vector2 = Vector2.ZERO
## Spento, la conferma si apre sul gioco e basta: per le prove che parlano d'altro.
@export var plays: bool = true

## Un fotogramma lento non fa saltare un pezzo di scena.
const LONGEST_STEP: float = 0.1
## Del viaggio verso la sciarpa: fin dove si va dritti, e da dove le si gira attorno.
const MARK_TRAVEL: float = 0.8
const MARK_ORBIT: float = 0.35


## Dove sta la telecamera.
class View:
	var look: Vector3
	var tilt: float
	var heading: float
	var distance: float
	var lens: float

	static func of(shot: ZonesShot, share: float) -> View:
		var out: View = View.new()
		out.look = shot.look_from.lerp(shot.look_to, share)
		out.tilt = lerpf(shot.tilt.x, shot.tilt.y, share)
		out.heading = lerpf(shot.heading.x, shot.heading.y, share)
		out.distance = lerpf(shot.distance.x, shot.distance.y, share)
		out.lens = lerpf(shot.lens, shot.lens_to, share) if shot.lens_to > 0.0 else shot.lens
		return out

	## Un po' di qua e un po' di là; around = quanto si è girata.
	func mixed(to: View, share: float, around: float = share) -> View:
		var out: View = View.new()
		out.look = look.lerp(to.look, share)
		out.tilt = lerpf(tilt, to.tilt, share)
		out.heading = lerpf(heading, to.heading, around)
		out.distance = lerpf(distance, to.distance, share)
		out.lens = lerpf(lens, to.lens, share)
		return out


var step: Step = Step.AWAY
var _clock: float = INF
var _age: float = 0.0
var _home: Vector2 = Vector2.ZERO
# Verso il varco, e a destra guardando di là.
var _way: Vector2 = Vector2.DOWN
var _side: Vector2 = Vector2.RIGHT
# Quanto si è girati verso la brughiera (0-1), dove si vuole arrivare e quanto si va svelti; e lo stesso per la pagina del segno.
var _turned: float = 0.0
var _turn_goal: float = 0.0
var _turn_speed: float = 0.0
var _marked: float = 0.0
var _mark_goal: float = 0.0
var _mark_speed: float = 0.0
var _light: ZonesShot
var _moon: Vector3 = Vector3.FORWARD
var _plunge_from: View
# Com'era prima: dove stavano il domatore e i mostri (per posto), da che parte guardava la telecamera.
var _tamer: Vector2 = Vector2.ZERO
var _positions: PackedVector2Array = PackedVector2Array()
var _field: PackedInt32Array = PackedInt32Array()
var _tamer_was: Vector2 = Vector2.ZERO
var _squad_was: PackedVector2Array = PackedVector2Array()
var _turn_was: float = 0.0


func _process(delta: float) -> void:
	if step != Step.AWAY:
		_advance(minf(delta, LONGEST_STEP))
	elif _clock < config.open_seconds:
		# Tornati al gioco: si riaccende.
		_clock = minf(_clock + delta, config.open_seconds)
		dimmed.emit(1.0 - smoothstep(0.0, 1.0, _clock / config.open_seconds))


## Mentre si va via nessun tasto arriva al gioco; uno qualunque accorcia.
func _input(event: InputEvent) -> void:
	if step != Step.PLUNGING and step != Step.LEAVING:
		return
	if event is InputEventKey or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if step == Step.PLUNGING and event.is_pressed() and not event.is_echo():
			_clock = maxf(_clock, _plunge().seconds - config.shut_seconds)


func is_playing() -> bool:
	return step != Step.AWAY


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	_home = drawn.lair
	_way = _home.direction_to(middle)
	_side = -_way.orthogonal()


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_positions = positions


func on_field_changed(field: PackedInt32Array, _reserve: PackedInt32Array) -> void:
	_field = field


## Da ZonesLair, dopo che l'ha sentito la schermata.
func on_confirm_offered(_life: float, _damage: float, _standing: int, _prizes_left: int, _altars_left: int) -> void:
	if not plays:
		return
	step = Step.SHUTTING
	_clock = 0.0
	staged_changed.emit(true)
	words_wanted.emit(config.shut_seconds + config.words_after)


## Dalla schermata: si guarda "Entra adesso" (0) o "Non ancora" (1).
func on_looked(index: int) -> void:
	if index == int(_turn_goal) or not is_playing():
		return
	_turn_goal = float(index)
	if step == Step.HERE:
		sound_wanted.emit(config.turn_sound)


## Dalla schermata: si apre o si chiude la pagina del segno.
func on_marking_changed(active: bool) -> void:
	if not is_playing():
		return
	_mark_goal = 1.0 if active else 0.0
	sound_wanted.emit(config.turn_sound)
	words_wanted.emit(config.mark_words_after)


## Dalla schermata: si entra.
func on_entered() -> void:
	if step == Step.SHUTTING:
		_stand_here()
	if step != Step.HERE:
		entered.emit()
		return
	_plunge_from = _view()
	step = Step.PLUNGING
	_clock = 0.0
	sound_wanted.emit(config.plunge_sound)


## Dalla schermata: non ancora.
func on_left() -> void:
	if step == Step.SHUTTING:
		_stand_here()
	if step == Step.HERE:
		step = Step.LEAVING
		_clock = 0.0
	elif step == Step.AWAY:
		left.emit()


# --- La scena ---------------------------------------------------------------------------

func _advance(delta: float) -> void:
	_clock += delta
	match step:
		Step.SHUTTING:
			dimmed.emit(smoothstep(0.0, 1.0, _clock / config.shut_seconds))
			if _clock >= config.shut_seconds:
				_stand_here()
			return
		Step.HERE:
			dimmed.emit(1.0 - smoothstep(0.0, 1.0, _age / config.open_seconds))
		Step.PLUNGING:
			dimmed.emit(smoothstep(_plunge().seconds - config.shut_seconds, _plunge().seconds, _clock))
			if _clock >= _plunge().seconds:
				_let_go()
				entered.emit()
				dimmed.emit(0.0)
				return
		Step.LEAVING:
			dimmed.emit(smoothstep(0.0, 1.0, _clock / config.shut_seconds))
			if _clock >= config.shut_seconds:
				_let_go()
				left.emit()
				return
	_age += delta
	var damped: Vector2 = _damped(_turned, _turn_goal, _turn_speed, config.turn_smooth, delta)
	_turned = damped.x
	_turn_speed = damped.y
	damped = _damped(_marked, _mark_goal, _mark_speed, config.mark_smooth, delta)
	if damped.x != _marked or _age < config.descent.seconds + LONGEST_STEP:
		_marked = damped.x
		_light_up()
	_mark_speed = damped.y
	_lead(false)
	_frame(_view())


# Dietro al nero: tutti al loro posto sulla soglia.
func _stand_here() -> void:
	step = Step.HERE
	_age = 0.0
	_turned = _turn_goal
	_turn_speed = 0.0
	_marked = 0.0
	_mark_goal = 0.0
	_mark_speed = 0.0
	_tamer_was = _tamer
	dismounted.emit()
	_squad_was = PackedVector2Array()
	for monster: int in _field:
		_squad_was.append(_positions[monster] if monster >= 0 and monster < _positions.size() else _tamer)
	var camera: Camera3D = get_viewport().get_camera_3d()
	_turn_was = camera.global_rotation_degrees.y if camera != null else 0.0
	_lead(true)
	var spots: PackedVector2Array = PackedVector2Array()
	for spot: Vector2 in config.enter.monsters:
		spots.append(_ground(spot))
	var light: float = config.enter.monster_light
	squad_placed.emit(spots, _home, Color(light, light, minf(light * 1.13, 1.0)), true)
	crowd_posed.emit(_home, config.enter.crowd_hole, _way, config.enter.crowd_lane)
	grass_parted.emit(_ground(config.grass_at), _side, config.grass_wide, 1.0)
	_light = config.enter.duplicate() as ZonesShot
	var eye: Vector3 = _eye(View.of(config.wait, 0.0))
	_moon = (_spot(config.enter.moon_behind) - eye).normalized()
	_light_up()
	music_hushed.emit(true, config.hush_seconds)
	sound_wanted.emit(config.wind_sound)
	_frame(_view())


# Tutto com'era.
func _let_go() -> void:
	var was: Step = step
	step = Step.AWAY
	_turn_goal = 0.0
	_clock = 0.0 if was == Step.LEAVING else INF
	crowd_unposed.emit()
	grass_parted.emit(_ground(config.grass_at), _side, config.grass_wide, 0.0)
	tamer_looked.emit(Vector3.INF, true)
	tamer_led.emit(_tamer_was, -_way, &"", 0.0, true)
	if not _squad_was.is_empty():
		squad_placed.emit(_squad_was, _home, Color.WHITE, true)
	squad_placed.emit(PackedVector2Array(), Vector2.ZERO, Color.WHITE, false)
	music_hushed.emit(false, config.music_back_seconds)
	released.emit(_turn_was, true)
	closed.emit()
	staged_changed.emit(false)


func _lead(cut: bool) -> void:
	tamer_led.emit(_ground(config.enter.tamer_to), _way.rotated(deg_to_rad(config.enter.tamer_facing.y)), config.enter.tamer_move, 0.0, cut)
	tamer_looked.emit(_spot(config.enter.tamer_look_spot), cut)


# La nebbia dall'alto comincia più lontano, e dalle parti della sciarpa è un'altra.
func _light_up() -> void:
	_light.mist = config.enter.mist.lerp(config.mark.mist, _marked)
	_light.mist = config.descent.mist.lerp(_light.mist, smoothstep(0.0, 1.0, _age / config.descent.seconds))
	shot_started.emit(_light, _moon, _home, _way)


func _plunge() -> ZonesShot:
	return config.mark_plunge if _mark_goal > 0.5 else config.plunge


# Dove guarda adesso.
func _view() -> View:
	var breath: float = 0.5 - 0.5 * cos(TAU * _age / config.breath_seconds)
	var out: View = _turned_view(View.of(config.enter, breath), View.of(config.wait, breath))
	if _marked > 0.0:
		var to: View = View.of(config.mark, breath)
		out = out.mixed(to, smoothstep(0.0, MARK_TRAVEL, _marked), smoothstep(MARK_ORBIT, 1.0, _marked))
	if _age < config.descent.seconds:
		out = View.of(config.descent, 0.0).mixed(out, smoothstep(0.0, 1.0, _age / config.descent.seconds))
	if step == Step.PLUNGING:
		var shot: ZonesShot = _plunge()
		out = _plunge_from.mixed(View.of(shot, 1.0), pow(clampf(_clock / shot.seconds, 0.0, 1.0), shot.haste))
	return out


# Girando gli si avvicina e per un momento guarda lui.
func _turned_view(from: View, to: View) -> View:
	var out: View = from.mixed(to, _turned)
	var half: float = 4.0 * _turned * (1.0 - _turned)
	out.distance -= config.turn_pull * half
	out.look = out.look.lerp(config.turn_look, 0.8 * half)
	return out


func _frame(view: View) -> void:
	framed.emit(_spot(view.look), view.tilt, _turn_of(view.heading), view.distance, view.lens, 0.0)


func _eye(view: View) -> Vector3:
	return _spot(view.look) + Basis(Vector3.UP, deg_to_rad(_turn_of(view.heading))) * CameraConfig.eye_offset_for(view.tilt, view.distance)


# --- Conti ------------------------------------------------------------------------------

# Va da value a goal senza scatti, nemmeno se goal cambia a metà strada: [dove, a che velocità].
static func _damped(value: float, goal: float, speed: float, smooth: float, delta: float) -> Vector2:
	var omega: float = 2.0 / smooth
	var x: float = omega * delta
	var fade: float = 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var gap: float = value - goal
	var push: float = (speed + omega * gap) * delta
	var out: float = goal + (gap + push) * fade
	var next: float = (speed - omega * push) * fade
	return Vector2(goal, 0.0) if absf(out - goal) < 0.0005 and absf(next) < 0.005 else Vector2(out, next)


# Da "contato dal centro della tana" al mondo.
func _ground(spot: Vector2) -> Vector2:
	return _home + _side * spot.x + _way * spot.y


func _spot(at: Vector3) -> Vector3:
	return TerrainData.ground(terrain, _ground(Vector2(at.x, at.z)), at.y)


func _turn_of(heading: float) -> float:
	return rad_to_deg(-Vector2.UP.angle_to(_way.rotated(deg_to_rad(heading))))
