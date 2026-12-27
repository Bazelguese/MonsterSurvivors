class_name BonesKey
extends Node
## Tasto di debug (F6) del duello, della partita e dei menu: i mostri con lo scheletro tornano al disegno
## intero, e viceversa. Serve a confrontare. Si guarda la tastiera, e non gli eventi, perché i menu aperti
## si tengono tutti i tasti.

signal bones_toggled()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed(&"debug_bones"):
		bones_toggled.emit()
