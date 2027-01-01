class_name ZonesLootView
extends Node3D
## Il cimelio rubato, in bocca a uno dei ladri (ZonesHorde.bearer_moved): si vede girare sopra di lui, e
## quando cade vola a chi lo prende dopo. Solo disegno.

const SCALE: float = 0.85
const ABOVE: float = 0.55
## In quanto raggiunge chi lo porta, e quanto si alza volando.
const FLY_SECONDS: float = 0.3
const FLY_UP: float = 1.6

@export var terrain: TerrainData

var _relic: RelicModel = RelicModel.new()
var _from: Vector2 = Vector2.INF
var _at: Vector2 = Vector2.ZERO
var _tall: float = 1.0
var _flown: float = 1.0
var _sim_speed: float = 1.0


func _ready() -> void:
	_relic.scale = Vector3.ONE * SCALE
	add_child(_relic)
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_flown = minf(_flown + delta * _sim_speed / FLY_SECONDS, 1.0)
	var spot: Vector2 = _from.lerp(_at, _flown)
	_relic.position = TerrainData.ground(terrain, spot, _tall + ABOVE + FLY_UP * sin(PI * _flown))


func on_loot_carried(relic: RelicData) -> void:
	_from = Vector2.INF
	_relic.wear(relic)
	if relic == null:
		visible = false


func on_bearer_moved(at: Vector2, tall: float) -> void:
	# Un salto: è passato a un altro.
	if not _from.is_finite():
		_from = at
		_flown = 1.0
	elif _at.distance_to(at) > 0.8:
		_from = _from.lerp(_at, _flown)
		_flown = 0.0
	_at = at
	_tall = tall
	visible = true


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed
	_relic.on_sim_speed_changed(sim_speed)


func on_staged_changed(active: bool) -> void:
	_relic.visible = not active


## Per le prove.
func shown_at() -> Vector3:
	return _relic.position
