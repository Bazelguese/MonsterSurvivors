class_name ScriptErrors
extends Logger
## Tiene il conto degli errori che Godot scrive mentre una prova gira: un errore di script non
## ferma la scena, e senza questo una prova passerebbe lo stesso. Si accende con
## OS.add_logger e si spegne con OS.remove_logger; poi si guarda count.

var count: int = 0
var first: String = ""
## Gli altri errori, quelli che scrive il motore (un disegno che non riesce, uno shader): non
## fermano niente nemmeno loro. Gli avvisi non contano.
var engine: int = 0
var first_engine: String = ""
var _lock: Mutex = Mutex.new()


func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_WARNING:
		return
	var what: String = "%s (%s:%d, %s)" % [rationale if rationale != "" else code, file, line, function]
	_lock.lock()
	if error_type == ERROR_TYPE_SCRIPT:
		count += 1
		if first == "":
			first = what
	else:
		engine += 1
		if first_engine == "":
			first_engine = what
	_lock.unlock()


## Cosa scrivere accanto al controllo: niente se è andata bene.
func told() -> String:
	return "" if count == 0 else "%d, il primo: %s" % [count, first]


## Lo stesso, contando anche gli errori del motore.
func told_all() -> String:
	var engine_told: String = "" if engine == 0 else "%d del motore, il primo: %s" % [engine, first_engine]
	return engine_told if count == 0 else "%s%s" % [told(), "" if engine == 0 else "; " + engine_told]
