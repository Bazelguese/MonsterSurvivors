class_name BonesKey
extends Node
## Tasto di debug (F6) del duello e della partita: i mostri con lo scheletro tornano al disegno intero, e
## viceversa. Serve a confrontare.

signal bones_toggled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_bones"):
		bones_toggled.emit()
