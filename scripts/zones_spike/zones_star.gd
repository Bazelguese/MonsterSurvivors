class_name ZonesStar
extends Node
## Cade una stella (docs/superpowers/specs/2027-01-01-eventi-brughiera-design.md, sezione 4): un'ombra che si
## allarga, e chi c'è sotto quando arriva. Quando comincia lo dice ZonesEvents, il danno lo fa l'orda, il disegno
## è di ZonesStarView. Parla solo a segnali.

## Per il disegno: fra quanti secondi arriva (INF = non c'è), e dov'è; è arrivata.
signal star_told(at: Vector2, left: float)
signal star_fell(at: Vector2)
signal marks_changed(marks: Array)
## Per l'orda: conta chi c'è sotto (raggio 0 = basta); schiacciali.
signal star_aimed(at: Vector2, radius: float)
signal star_struck(at: Vector2, radius: float, elite_share: float)
## Per ZonesEvents: quanti ce ne sono sotto adesso; è caduta, e quanti ne ha presi.
signal progressed(count: int, left: float)
signal star_landed(count: int)
## Al domatore: questa parte della vita, ma non ne muore.
signal tamer_struck(share: float)
signal tamer_shoved(way: Vector2)
signal gain_scaled(factor: float)
signal focus_granted(amount: float)
signal shaken(amount: float)
## Mentre viene giù si guarda da più lontano, se no non la si vede arrivare.
signal camera_widened(multiplier: float)
signal sound_wanted(sound: SoundData)

## L'esperienza di chi è rimasto sotto arriva subito dopo il colpo: per tanti secondi vale di più.
const GAIN_SECONDS: float = 0.5
const SHOVE: float = 6.0
const SHAKE: float = 1.0
const ALL_FOCUS: float = 9999.0
const WIDE: float = 1.3
## Quanti secondi prima della caduta ci si allontana, e quanti dopo l'impatto si torna.
const WIDE_BEFORE: float = 1.8
const WIDE_AFTER: float = 1.6

@export var config: ZonesConfig
@export var look: MarkLook
@export var fall_sound: SoundData
@export var land_sound: SoundData

var _at: Vector2 = Vector2.ZERO
var _left: float = INF
var _total: float = 1.0
var _goal: int = 0
var _count: int = 0
var _whistled: bool = false
var _gain_left: float = 0.0
# Finché è più di zero la telecamera è larga.
var _wide_left: float = 0.0
var _sim_speed: float = 1.0
var _tamer: Vector2 = Vector2.ZERO


func _process(delta: float) -> void:
	var sim: float = delta * _sim_speed
	if sim <= 0.0:
		return
	if _wide_left > 0.0:
		_wide_left -= sim
		if _wide_left <= 0.0:
			camera_widened.emit(1.0)
	if _gain_left > 0.0:
		_gain_left -= sim
		if _gain_left <= 0.0:
			gain_scaled.emit(1.0)
	if _left == INF:
		return
	_left -= sim
	if _wide_left <= 0.0 and _left <= config.star_falls + WIDE_BEFORE:
		_wide_left = _left + WIDE_AFTER
		camera_widened.emit(WIDE)
	if not _whistled and _left <= config.star_falls:
		_whistled = true
		sound_wanted.emit(fall_sound)
	if _left <= 0.0:
		_land()
		return
	_tell_mark()
	star_told.emit(_at, _left)
	progressed.emit(_count, _left)


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn


## Da ZonesEvents: cade qui fra tanti secondi; goal = quanti ce ne vogliono per il Focus.
func on_star_called(at: Vector2, seconds: float, goal: int) -> void:
	_at = at
	_left = seconds
	_total = seconds
	_goal = goal
	_count = 0
	_whistled = false
	star_aimed.emit(at, config.star_radius)


func on_star_over() -> void:
	if _left == INF:
		return
	_left = INF
	star_aimed.emit(Vector2.ZERO, 0.0)
	marks_changed.emit([])
	star_told.emit(_at, INF)


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


## Dall'orda: quanti ce ne sono sotto.
func on_star_filled(count: int) -> void:
	_count = count


func is_coming() -> bool:
	return _left < INF


func left() -> float:
	return _left


func _land() -> void:
	var count: int = _count
	gain_scaled.emit(config.star_gain)
	_gain_left = GAIN_SECONDS
	star_struck.emit(_at, config.star_radius, config.star_elite)
	on_star_over()
	star_fell.emit(_at)
	sound_wanted.emit(land_sound)
	shaken.emit(SHAKE)
	if _tamer.distance_to(_at) < config.star_radius:
		tamer_struck.emit(config.star_tamer)
		tamer_shoved.emit((_tamer - _at).normalized() * SHOVE)
	if count >= _goal:
		focus_granted.emit(ALL_FOCUS)
	star_landed.emit(count)


func _tell_mark() -> void:
	var mark: ZonesTricks.Mark = ZonesTricks.Mark.new()
	mark.a = _at
	mark.b = _at
	mark.size = config.star_radius
	mark.share = clampf(1.0 - _left / _total, 0.02, 1.0)
	mark.harms = true
	mark.is_boss = true
	mark.look = look
	marks_changed.emit([mark])
