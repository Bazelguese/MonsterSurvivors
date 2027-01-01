class_name GroupTwelveLineTest
extends GroupElevenLineTest
## Quello che hanno in comune le due prove del dodicesimo gruppo (geco elettrostatico, stella canestro): rimettere tutto
## fermo fra una parte e l'altra.


func _calm() -> void:
	_horde._poles.clear()
	_squad._poles.reset()
	await super._calm()
