class_name CollectionSandbox
extends RefCounted
## Le prove non leggono e non scrivono mai la collezione vera di chi gioca: enter() in _enter_tree, prima
## che la scena sia pronta, poi leave() alla fine. Il file ha dentro il numero del programma, così due prove
## lanciate insieme non si disturbano.


static func enter() -> void:
	CollectionSystem.file = "user://collezione_prova_%d.json" % OS.get_process_id()
	_clean()
	CollectionSystem.forget()


## Una collezione a cui manca solo una linea (il nome del suo file).
static func lack(line: String, monsters: Array[MonsterData]) -> void:
	var names: Array = monsters.map(func(data: MonsterData) -> String: return data.resource_path.get_file().get_basename())
	names.erase(line)
	var out: FileAccess = FileAccess.open(CollectionSystem.file, FileAccess.WRITE)
	out.store_string(JSON.stringify({CollectionSystem.LINES: names}))
	out.close()
	CollectionSystem.forget()


static func leave() -> void:
	_clean()


static func _clean() -> void:
	for path: String in [CollectionSystem.file, CollectionSystem.file + CollectionSystem.HALFWAY]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
