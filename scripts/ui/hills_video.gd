extends Node
## Il video delle colline per Davide (passo T3): scenes/tests/test_hills_video.tscn.
## Nessuno tocca i tasti: il domatore segue un percorso e la telecamera gira.
## -- --part=1: le colline; -- --part=2: l'altopiano. Si chiude da solo.

const NEAR: float = 0.4
const SEEN_FROM: Vector2 = Vector2(12.0, -3.0)  # partenza della parte 1
const HILLS_WAY: PackedVector2Array = [Vector2(12, -14), Vector2(3, -20), Vector2(-4, -12), Vector2(-14, -10), Vector2(-18, 0)]
const PLATEAU_FROM: Vector2 = Vector2(-4.0, 6.0)  # partenza della parte 2
const PLATEAU_WAY: PackedVector2Array = [Vector2(2, 12), Vector2(14, 12), Vector2(14.5, 12)]
const LEAVE_WAY: PackedVector2Array = [Vector2(26, 12), Vector2(26, 3), Vector2(14, 5)]
const TURN_SPEED: float = 26.0  # gradi al secondo
const WAIT_ON_TOP: float = 5.0

@onready var _play: HillsPlay = $Hills
@onready var _terrain: HillsTerrain = $Hills/Terrain
@onready var _tamer: HillsTamer = $Hills/Tamer
@onready var _rig: HillsCameraRig = $Hills/CameraRig

var _turning: float = 1.0


func _ready() -> void:
	_run.call_deferred()


func _process(delta: float) -> void:
	_rig._look_turn += TURN_SPEED * _turning * delta


func _run() -> void:
	var second: bool = OS.get_cmdline_user_args().has("--part=2")
	var from: Vector2 = PLATEAU_FROM if second else SEEN_FROM
	_tamer.global_position = Vector3(from.x, _terrain.height_at(from), from.y)
	_tamer.position_changed.emit(_tamer.global_position)
	_play._trail.clear()
	_play._at.fill(from)
	if not second:
		await _walk(HILLS_WAY)
	else:
		_turning = 0.5
		await _walk(PLATEAU_WAY)
		_turning = 1.6
		await get_tree().create_timer(WAIT_ON_TOP).timeout
		_turning = -0.8
		await _walk(LEAVE_WAY)
	get_tree().quit()


# Preme i tasti che servono per arrivare a ogni punto, comunque sia girata la camera.
func _walk(way: PackedVector2Array) -> void:
	for goal: Vector2 in way:
		var left: int = 300
		while left > 0:
			var to: Vector2 = goal - Vector2(_tamer.global_position.x, _tamer.global_position.z)
			if to.length() < NEAR:
				break
			_push(CameraConfig.turn_ground(to.normalized(), -_rig._turn))
			await get_tree().process_frame
			left -= 1
	_push(Vector2.ZERO)


func _push(way: Vector2) -> void:
	Input.action_press(&"move_right", maxf(way.x, 0.0))
	Input.action_press(&"move_left", maxf(-way.x, 0.0))
	Input.action_press(&"move_down", maxf(way.y, 0.0))
	Input.action_press(&"move_up", maxf(-way.y, 0.0))
