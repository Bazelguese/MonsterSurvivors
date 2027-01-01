class_name GroupNineLineTest
extends GroupEightLineTest
## Quello che hanno in comune le quattro prove del nono gruppo (cactus, calamaro volante, rana pescatrice,
## chitone): rimettere tutto fermo fra una parte e l'altra.


func _calm() -> void:
	_horde._kids.clear()
	_horde._wakes.clear()
	_horde._wires.clear()
	_horde._scrapes.clear()
	_horde._riders.clear()
	_squad._kids.reset()
	_squad._wires.reset()
	_squad._plates.reset()
	await super._calm()


func _alive(uid: int) -> bool:
	return _index(uid) >= 0
