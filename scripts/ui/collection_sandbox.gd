class_name CollectionSandbox
extends RefCounted
## Le prove non leggono e non scrivono mai la collezione vera di chi gioca: enter() in _enter_tree, prima
## che la scena sia pronta, poi leave() alla fine. Il file ha dentro il numero del programma, così due prove
## lanciate insieme non si disturbano.


static func enter() -> void:
	CollectionSystem.file = "user://collezione_prova_%d.json" % OS.get_process_id()
	_clean()
	CollectionSystem.forget()


static func leave() -> void:
	_clean()


static func _clean() -> void:
	for path: String in [CollectionSystem.file, CollectionSystem.file + CollectionSystem.HALFWAY]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
