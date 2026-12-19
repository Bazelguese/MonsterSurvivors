extends Node3D
## Prova della costellazione sul campo (passo E5 della veste Elettrico): tre
## tecniche confermate lasciano tre stelle nei punti giusti (fine per linee e
## coni, centro per i cerchi), nell'ordine della coda; togliere una tecnica
## dalla coda o lanciarla toglie la sua stella. Poi resta a schermo per guardarla.
## Scena: scenes/tests/test_focus_constellation.tscn. Con -- --quit si chiude.

@export var constellation: FocusConstellation

var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()


func _ready() -> void:
	print("Prova della costellazione sul campo")
	var line: TechniqueData = load("res://data/moves/fire/blaze_trail.tres") as TechniqueData
	var circle: TechniqueData = load("res://data/moves/fire/flare.tres") as TechniqueData
	var cone: TechniqueData = load("res://data/moves/fire/fan_the_flames.tres") as TechniqueData
	var techniques: Array[TechniqueData] = [line, circle, cone]
	var owners: Array[MonsterData] = [null, null, null]
	constellation.on_techniques_ready(techniques, owners, PackedInt32Array([0, 0, 1]))
	constellation.on_technique_confirmed(0, Vector2(0, 0), Vector2(-3, -2))
	constellation.on_technique_queue_changed(PackedInt32Array([0]))
	constellation.on_technique_confirmed(1, Vector2(2, -1), Vector2(2, -1))
	constellation.on_technique_queue_changed(PackedInt32Array([0, 1]))
	constellation.on_technique_confirmed(2, Vector2(1, 1), Vector2(3, 2))
	constellation.on_technique_queue_changed(PackedInt32Array([0, 1, 2]))
	_check("tre stelle, nell'ordine della coda", constellation.shown() == PackedInt32Array([0, 1, 2]), str(constellation.shown()))
	_check("la linea mette la stella alla sua fine", constellation._stars[0].at == Vector2(-3, -2), str(constellation._stars[0].at))
	_check("il cerchio mette la stella al centro", constellation._stars[1].at == Vector2(2, -1), str(constellation._stars[1].at))
	_check("il cono mette la stella alla sua fine", constellation._stars[2].at == Vector2(3, 2), str(constellation._stars[2].at))
	_check("ogni stella ha il colore acceso dell'elemento", constellation._stars[0].color == ElectricUi.vivid(line.type.color), str(constellation._stars[0].color))
	# Clic destro sulla lista: si toglie l'ultima.
	constellation.on_technique_queue_changed(PackedInt32Array([0, 1]))
	_check("tolta l'ultima dalla coda, sparisce la sua stella", constellation.shown() == PackedInt32Array([0, 1]), str(constellation.shown()))
	constellation.on_technique_confirmed(2, Vector2(1, 1), Vector2(3, 2))
	constellation.on_technique_queue_changed(PackedInt32Array([0, 1, 2]))
	# La raffica lancia la prima.
	constellation.on_technique_queue_changed(PackedInt32Array([1, 2]))
	_check("lanciata la prima, restano le altre due", constellation.shown() == PackedInt32Array([1, 2]), str(constellation.shown()))
	print("Controlli: %d, sbagliati: %d" % [_checks, _failures.size()])
	for failure: String in _failures:
		print("  NO " + failure)
	print("FOCUS_CONSTELLATION_TEST OK" if _failures.is_empty() else "FOCUS_CONSTELLATION_TEST FALLITO")
	# Per guardarla: rimette le tre stelle.
	constellation.on_technique_confirmed(0, Vector2(0, 0), Vector2(-3, -2))
	constellation.on_technique_queue_changed(PackedInt32Array([0, 1, 2]))
	if OS.get_cmdline_user_args().has("--quit"):
		await get_tree().process_frame
		get_tree().quit(0 if _failures.is_empty() else 1)


func _check(what: String, ok: bool, detail: String) -> void:
	_checks += 1
	if not ok:
		_failures.append("%s (%s)" % [what, detail])
