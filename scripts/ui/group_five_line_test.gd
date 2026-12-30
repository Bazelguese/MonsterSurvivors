class_name GroupFiveLineTest
extends NewLineTest
## Quello che hanno in comune le quattro prove del quinto gruppo (elefante, pesce palla, upupa,
## formica): conta le imprese e rimette tutto fermo fra una parte e l'altra.

var _deeds: Dictionary[StringName, int] = {}


func _calm() -> void:
	if not _squad.deed_done.is_connected(_note):
		_squad.deed_done.connect(_note)
		_horde.deed_done.connect(_note)
	_hold(0.0)
	_squad._prints.reset()
	_squad._fear.reset()
	_squad._scent.reset()
	_horde._ash.clear()
	_combat._blooms.blooms.clear()
	for monster: int in 3:
		_squad._held[monster] = 0
		_squad._surface_left[monster] = 0.0
	await _frames(30)
	_deeds.clear()


func _note(deed: StringName, count: int, _monster: int) -> void:
	_deeds[deed] = _deeds.get(deed, 0) + count


func _done(deed: StringName) -> int:
	return _deeds.get(deed, 0)


func _power() -> float:
	return _squad._stat_multiplier(SELF, MonsterData.Stat.POWER)


## Il mostro monster sta in at.
func _stand(monster: int, at: Vector2) -> void:
	_squad._offsets[monster] = at - _squad._tamer_pos
	_squad._world_positions[monster] = at
	_squad._hold_position[monster] = at


func _has(i: int, status: int) -> bool:
	return _horde._status[i] & status != 0
