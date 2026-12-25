class_name ScriptErrors
extends Logger
## Tiene il conto degli errori di script che Godot scrive mentre una prova gira: un errore di
## script non ferma la scena, e senza questo una prova passerebbe lo stesso. Si accende con
## OS.add_logger e si spegne con OS.remove_logger; poi si guarda count.

var count: int = 0
var first: String = ""
var _lock: Mutex = Mutex.new()


func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	if error_type != ERROR_TYPE_SCRIPT:
		return
	_lock.lock()
	count += 1
	if first == "":
		first = "%s (%s:%d, %s)" % [rationale if rationale != "" else code, file, line, function]
	_lock.unlock()


## Cosa scrivere accanto al controllo: niente se è andata bene.
func told() -> String:
	return "" if count == 0 else "%d, il primo: %s" % [count, first]
