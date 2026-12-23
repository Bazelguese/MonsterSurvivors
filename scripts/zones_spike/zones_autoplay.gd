extends "res://scripts/ui/autoplay_test.gd"
## La partita automatica sulla brughiera (docs/PIANO_ZONE.md, prova 1): sale in
## sella, va alla roccaforte più vicina ancora nemica, ci gira dentro finché è
## libera e passa alla prossima. Usa Focus, carte ed evoluzioni come la partita
## automatica normale, con le stesse opzioni. In fondo scrive, per ogni
## roccaforte, quanto ci ha messo e quanti ne ha battuti al secondo.
## tools/godot.sh --headless --fixed-fps 30 --path . scenes/tests/test_zones_autoplay.tscn -- --seconds=600 --quit-at-end

@onready var _war: ZonesWar = $Main/ZonesWar
@onready var _ride: ZonesRide = $Main/ZonesRide
@onready var _moor_horde: ZonesHorde = $Main/Horde

## Dentro gira attorno al centro: a che parte del raggio, e quanto avanti guarda.
const CIRCLE_SHARE: float = 0.5
const CIRCLE_STEP: float = 0.5
const MOUNT_FROM: float = 20.0
const MOUNT_EVERY: float = 1.0

var _target: int = -1
var _entered_at: Dictionary[int, float] = {}
var _army_at: Dictionary[int, int] = {}
var _kills: int = 0
var _kills_at: Dictionary[int, int] = {}
var _lines: PackedStringArray = PackedStringArray()
var _mount_wait: float = 0.0
var _most_alive: int = 0
var _trampled: int = 0
var _alive_sum: float = 0.0
var _alive_time: float = 0.0


func _ready() -> void:
	super()
	_moor_horde.band_lost.connect(func(_band: int, amount: int) -> void: _kills += amount)
	_moor_horde.trampled.connect(func(count: int, _center: Vector2) -> void: _trampled += count)
	_war.stronghold_entered.connect(_on_entered)
	_war.stronghold_freed.connect(_on_freed)
	_war.column_departed.connect(func(target: int, size: int) -> void: _log("colonna di %d verso %s a %.0f s" % [size, _place(target).display_name, _run_clock]))


func _walk(delta: float, can_move: bool) -> void:
	_most_alive = maxi(_most_alive, _enemy_count)
	if not can_move:
		_release_moves()
		return
	if _war._inside >= 0:
		_alive_sum += _enemy_count * delta
		_alive_time += delta
	if _target < 0 or _war.army(_target) == 0:
		_target = _next()
	var goal: Vector2 = Vector2.ZERO
	if _target >= 0:
		var center: Vector2 = _place(_target).center
		var from: Vector2 = _tamer_pos - center
		var away: float = from.length() - _place(_target).radius
		goal = center
		if away <= 0.0:
			goal = center + Vector2.from_angle(from.angle() + CIRCLE_STEP) * _place(_target).radius * CIRCLE_SHARE
		elif away > MOUNT_FROM and _ride.mounted() < 0:
			_mount_wait -= delta
			if _mount_wait <= 0.0:
				_mount_wait = MOUNT_EVERY
				_tap(KEY_1)
	var fallen: Array = _fallen_in_field()
	if not fallen.is_empty() and fallen[0] < _positions.size():
		goal = _positions[fallen[0]]
	var way: Vector2 = CameraConfig.turn_ground(goal - _tamer_pos, -_tamer._view_turn)
	# In diagonale solo se serve davvero: così si va dritti e lo slancio cresce.
	var most: float = maxf(absf(way.x), absf(way.y))
	_hold_key(KEY_D, way.x > maxf(0.3, most * 0.4))
	_hold_key(KEY_A, way.x < -maxf(0.3, most * 0.4))
	_hold_key(KEY_S, way.y > maxf(0.3, most * 0.4))
	_hold_key(KEY_W, way.y < -maxf(0.3, most * 0.4))


func _place(index: int) -> StrongholdData:
	return _war.config.strongholds[index]


func _next() -> int:
	var best: int = -1
	for k: int in _war.config.strongholds.size():
		if _war.army(k) > 0 and (best < 0 or _tamer_pos.distance_to(_place(k).center) < _tamer_pos.distance_to(_place(best).center)):
			best = k
	return best


func _on_entered(index: int) -> void:
	if not _entered_at.has(index):
		_entered_at[index] = _run_clock
		_army_at[index] = _war.army(index)
		_kills_at[index] = _kills
		_log("dentro %s a %.0f s: %d" % [_place(index).display_name, _run_clock, _war.army(index)])


func _on_freed(index: int) -> void:
	var seconds: float = maxf(_run_clock - _entered_at.get(index, _run_clock), 0.1)
	var beaten: int = _kills - int(_kills_at.get(index, _kills))
	_lines.append("%s: libera a %.0f s, in %.0f s, %d battuti (%.1f al secondo), livelli %s" % [_place(index).display_name, _run_clock, seconds, beaten, beaten / seconds, _monster_level.values()])
	_log(_lines[-1])


func _report() -> void:
	super()
	for line: String in _lines:
		_log("ROCCAFORTE  " + line)
	_log("BRUGHIERA  battuti %d in %.0f s, travolti %d, al massimo %d vivi, in media %.0f dentro le roccaforti, eserciti %s" % [
		_kills, _run_clock, _trampled, _most_alive, _alive_sum / maxf(_alive_time, 0.1), [_war.army(0), _war.army(1), _war.army(2)]])
