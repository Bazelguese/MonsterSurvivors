extends "res://scripts/zones_spike/zones_autoplay.gd"
## La partita automatica nel Bosco di notte (docs/superpowers/plans/2026-12-28-notte-nel-bosco.md): quella della
## brughiera, stesse opzioni, ma gira attorno a tronchi e pareti. Accanto ha il sorvegliante (canyon_watch.gd), che
## alla fine dice se qualcuno è mai stato dentro un tronco.
## tools/godot.sh --headless --fixed-fps 30 --path . scenes/tests/test_wood_autoplay.tscn -- --pact --quit-at-end

## Quanto avanti guarda, e di quanto prova a girare (gradi).
const LOOK: float = 7.0
const TURNS: PackedFloat32Array = [0.0, 18.0, 36.0, 55.0, 75.0, 100.0, 130.0]
## Per quanti secondi tiene la parte da cui ha cominciato a girare.
const KEEP_SIDE: float = 1.5

var _side: float = 1.0
var _side_left: float = 0.0


func _physics_process(delta: float) -> void:
	_side_left -= delta


func _clear_way(goal: Vector2) -> Vector2:
	var shape: MapShape = _tamer.map_shape
	var to: Vector2 = goal - _tamer_pos
	if to.length() < 0.5:
		return goal
	var far: float = minf(to.length(), LOOK)
	for turn: float in TURNS:
		for side: float in [_side, -_side]:
			var ahead: Vector2 = _tamer_pos + to.normalized().rotated(deg_to_rad(turn * side)) * far
			if shape.reached(_tamer_pos, ahead, false).distance_to(ahead) < 0.05:
				if turn == 0.0:
					return goal
				if side != _side and _side_left > 0.0 and turn < 90.0:
					continue
				if side != _side or _side_left <= 0.0:
					_side_left = KEEP_SIDE
				_side = side
				return ahead
	return goal
