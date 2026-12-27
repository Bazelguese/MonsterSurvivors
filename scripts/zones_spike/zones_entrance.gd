class_name ZonesEntrance
extends Node
## Il regista della scena in cui il boss entra nella tana (docs/superpowers/specs/2026-12-27-ingresso-boss-design.md,
## passo E1). ZonesGiant la chiede quando si è scesi; lui porta telecamera, domatore, mostri, orda e boss di
## inquadratura in inquadratura, e alla fine glielo dice. Il gioco intanto è fermo: chi si deve muovere
## riceve da qui la velocità (pace_wanted). Saltata o no, lascia tutti negli stessi posti. Parla solo a segnali;
## la luce, la sciarpa e le scritte sono di ZonesEntranceView.

signal staged_changed(active: bool)
## La velocità per chi si vede vivo nella scena (collegato a on_sim_speed_changed).
signal pace_wanted(speed: float)
signal framed(look: Vector3, tilt: float, turn: float, distance: float, lens: float)
signal released(turn: float, at_once: bool)
signal tamer_led(at: Vector2, way: Vector2, movement: StringName, speed: float, at_once: bool)
signal squad_placed(spots: PackedVector2Array, look: Vector2, tint: Color, at_once: bool)
signal crowd_hushed(center: Vector2, hole: float, way: Vector2, lane: float, stares: bool)
signal crowd_unhushed
signal boss_acted(movement: StringName, from: float, at: Vector2, way: Vector2)
signal boss_slammed(at: Vector2, seconds: float, hand: String)
signal boss_tinted(tint: Color)
signal music_hushed(active: bool, seconds: float)
signal sound_wanted(sound: SoundData)
signal shaken(amount: float)
## Per ZonesEntranceView: comincia un'inquadratura (moon = verso la luna, dalla telecamera); a che secondo
## ne è; la sciarpa è sparita; il nome; la scena è finita.
signal shot_started(shot: ZonesShot, moon: Vector3)
signal shot_moved(seconds: float)
signal name_shown
signal closed(at_once: bool)
## Per ZonesGiant: il boss è qui, si combatte.
signal ended(at: Vector2)

@export var config: ZonesEntranceConfig
@export var terrain: TerrainData
## Spento, si passa subito alla fine: per le prove che parlano d'altro.
@export var plays: bool = true

## Un fotogramma lento non fa saltare un pezzo di scena.
const LONGEST_STEP: float = 0.1

var _home: Vector2 = Vector2.ZERO
## Verso il varco, e a destra guardando di là.
var _way: Vector2 = Vector2.DOWN
var _side: Vector2 = Vector2.RIGHT
var _index: int = -1
var _at: float = 0.0
var _age: float = 0.0
var _done: Dictionary[StringName, bool] = {}
var _tamer_acts: StringName = &""


func _process(delta: float) -> void:
	if not is_playing():
		return
	var step: float = minf(delta, LONGEST_STEP)
	_age += step
	_at += step
	var shot: ZonesShot = config.shots[_index]
	if _at < shot.seconds:
		_follow(shot, false)
		return
	_at -= shot.seconds
	if _index + 1 < config.shots.size():
		_start_shot(_index + 1)
	else:
		_finish(false)


func _input(event: InputEvent) -> void:
	if not is_playing():
		return
	if event.is_released():
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		# Finché dura nessun tasto arriva al gioco; Invio la salta.
		get_viewport().set_input_as_handled()
		if event.is_action_pressed(&"ui_accept", false, true) and not event.is_action(&"focus") and _age >= config.skip_from:
			_finish(true)


func is_playing() -> bool:
	return _index >= 0


## A che inquadratura è (per le prove; -1 = non c'è scena).
func shot_index() -> int:
	return _index


# --- Collegamenti -----------------------------------------------------------------------

## Da ZonesGiant: si è scesi, la tana è attorno a center.
func on_entrance_wanted(center: Vector2) -> void:
	_home = center
	_way = center.direction_to(Vector2.ZERO)
	_side = -_way.orthogonal()
	_age = 0.0
	if not plays or config == null or config.shots.is_empty():
		_finish(true)
		return
	staged_changed.emit(true)
	pace_wanted.emit(1.0)
	music_hushed.emit(true, config.hush_seconds)
	_at = 0.0
	_start_shot(0)


## Da collegare per ultimo al segnale sim_speed_changed del Tempo: se il gioco si ferma ancora, la scena no.
func on_sim_speed_changed(_sim_speed: float) -> void:
	if is_playing():
		pace_wanted.emit(1.0)


## Dal corpo del boss: una mano ha toccato terra.
func on_planted(strength: float) -> void:
	if not is_playing():
		return
	sound_wanted.emit(config.slam_sound if strength >= 1.0 else config.plant_sound if strength > 0.0 else config.hand_sound)
	if strength > 0.0:
		shaken.emit(config.shake * strength)
	if strength >= 1.0:
		# Il colpo è il segnale: la musica torna e l'orda parte.
		music_hushed.emit(false, config.music_back_seconds)


## La partita è finita, o il duello è partito da solo.
func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_abort()


func on_boss_requested(_elapsed: float) -> void:
	_abort()


# --- La scena ---------------------------------------------------------------------------

func _start_shot(index: int) -> void:
	_index = index
	_done.clear()
	_tamer_acts = &""
	var shot: ZonesShot = config.shots[index]
	if shot.crowd_hole > 0.0:
		crowd_hushed.emit(_home, shot.crowd_hole, _way, shot.crowd_lane, false)
	if not shot.boss_move.is_empty():
		boss_acted.emit(shot.boss_move, shot.boss_from, boss_at(), -_way)
	boss_tinted.emit(Color(shot.boss_light, shot.boss_light, shot.boss_light * 1.1))
	if not shot.monsters.is_empty():
		_place_squad(shot)
	var eye: Vector3 = _spot(shot.look_from) + Basis(Vector3.UP, deg_to_rad(_turn_of(shot.heading.x))) * CameraConfig.eye_offset_for(shot.tilt.x, shot.distance.x)
	if terrain != null:
		eye.y = maxf(eye.y, terrain.height_at(Vector2(eye.x, eye.z)))
	shot_started.emit(shot, (_spot(shot.moon_behind) - eye).normalized())
	_follow(shot, true)


func _follow(shot: ZonesShot, cut: bool) -> void:
	var share: float = clampf(_at / shot.seconds, 0.0, 1.0)
	_lead_tamer(shot, cut)
	framed.emit(_spot(shot.look_from.lerp(shot.look_to, share)), lerpf(shot.tilt.x, shot.tilt.y, share), _turn_of(lerpf(shot.heading.x, shot.heading.y, share)),
			lerpf(shot.distance.x, shot.distance.y, share), shot.lens)
	shot_moved.emit(_at)
	if shot.crowd_stares_at >= 0.0 and _at >= shot.crowd_stares_at and _once(&"stare"):
		crowd_hushed.emit(_home, 0.0, _way, 0.0, true)
	if shot.sound != null and _at >= shot.sound_at and _once(&"sound"):
		sound_wanted.emit(shot.sound)
	if shot.scarf_torn_at > 0.0 and _at >= shot.scarf_torn_at and _once(&"scarf"):
		sound_wanted.emit(config.snatch_sound)
	if shot.slam_at > 0.0 and _at >= shot.slam_at - config.slam_seconds and _once(&"slam"):
		boss_slammed.emit(_ground(shot.slam_spot), config.slam_seconds, config.hand)
	if shot.name_at > 0.0 and _at >= shot.name_at and _once(&"name"):
		name_shown.emit()


func _once(what: StringName) -> bool:
	if _done.has(what):
		return false
	_done[what] = true
	return true


func _lead_tamer(shot: ZonesShot, cut: bool) -> void:
	var ends: float = shot.tamer_when.y if shot.tamer_when.y > 0.0 else shot.seconds
	var share: float = clampf((_at - shot.tamer_when.x) / maxf(ends - shot.tamer_when.x, 0.01), 0.0, 1.0)
	var walks: bool = shot.tamer_from != shot.tamer_to and share > 0.0 and share < 1.0 or (cut and shot.tamer_from != shot.tamer_to and shot.tamer_when.x <= 0.0)
	if walks:
		_tamer_acts = TamerModel.WALK
	elif _at >= shot.tamer_move_at or _tamer_acts.is_empty():
		_tamer_acts = shot.tamer_move
	elif _tamer_acts == TamerModel.WALK:
		_tamer_acts = TamerModel.IDLE
	var speed: float = shot.tamer_from.distance_to(shot.tamer_to) / maxf(ends - shot.tamer_when.x, 0.01)
	var turned: float = lerpf(shot.tamer_facing.x, shot.tamer_facing.y, smoothstep(0.0, 1.0, share))
	tamer_led.emit(_ground(shot.tamer_from.lerp(shot.tamer_to, share)), _way.rotated(deg_to_rad(turned)), _tamer_acts, speed, cut)


func _place_squad(shot: ZonesShot) -> void:
	var spots: PackedVector2Array = PackedVector2Array()
	for spot: Vector2 in shot.monsters:
		spots.append(_ground(spot))
	var tint: Color = Color(shot.monster_light, shot.monster_light, minf(shot.monster_light * 1.13, 1.0))
	squad_placed.emit(spots, _home + _way * shot.look_from.z, tint, shot.monsters_cut)


# La fine, uguale per chi guarda e per chi salta: tutti al posto dell'ultima inquadratura.
func _finish(at_once: bool) -> void:
	_index = -1
	if config == null or config.shots.is_empty():
		ended.emit(boss_at())
		return
	var last: ZonesShot = config.shots[-1]
	if at_once:
		tamer_led.emit(_ground(last.tamer_to), _way.rotated(deg_to_rad(last.tamer_facing.y)), TamerModel.IDLE, 0.0, true)
		_place_squad(last)
		var hole: float = 0.0
		for shot: ZonesShot in config.shots:
			hole = shot.crowd_hole if shot.crowd_hole > 0.0 else hole
		crowd_hushed.emit(_home, hole, _way, 0.0, true)
		boss_acted.emit(BossModel.IDLE, 0.0, boss_at(), -_way)
		music_hushed.emit(false, config.music_back_seconds)
	boss_tinted.emit(Color.WHITE)
	_let_go(at_once)
	ended.emit(boss_at())


# La partita è finita sotto la scena: si lascia tutto com'è.
func _abort() -> void:
	if not is_playing():
		return
	_index = -1
	music_hushed.emit(false, config.music_back_seconds)
	_let_go(true)


func _let_go(at_once: bool) -> void:
	squad_placed.emit(PackedVector2Array(), Vector2.ZERO, Color.WHITE, false)
	crowd_unhushed.emit()
	released.emit(_turn_of(0.0), at_once)
	closed.emit(at_once)
	staged_changed.emit(false)


# --- Conti ------------------------------------------------------------------------------

## Dove sta il boss alla fine della scena.
func boss_at() -> Vector2:
	return _home + _way * (config.boss_ahead if config != null else 0.0)


# Da "contato dal centro della tana" al mondo.
func _ground(spot: Vector2) -> Vector2:
	return _home + _side * spot.x + _way * spot.y


func _spot(at: Vector3) -> Vector3:
	return TerrainData.ground(terrain, _ground(Vector2(at.x, at.z)), at.y)


func _turn_of(heading: float) -> float:
	return rad_to_deg(-Vector2.UP.angle_to(_way.rotated(deg_to_rad(heading))))
