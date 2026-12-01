class_name RunSystem
extends Node
## Sistema Run. Nella fase 0 fa una cosa sola: il tasto R ricomincia da capo.
## Orologio della run, ondate, vittoria e sconfitta arriveranno nelle fasi dopo.


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"restart_run"):
		get_tree().reload_current_scene()
