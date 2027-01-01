class_name GroupSevenLineTest
extends GroupSixLineTest
## Quello che hanno in comune le quattro prove del settimo gruppo (ghepardo, rana, gipeto, bruco):
## rimettere tutto fermo fra una parte e l'altra.


func _calm() -> void:
	_horde._chase.clear()
	_squad._sprint.reset()
	await super._calm()


## Quanta vita ha perso il nemico i.
func _lost(i: int) -> float:
	return LIFE - _horde._hp[i]
