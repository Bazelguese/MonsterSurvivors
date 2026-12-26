extends Node3D
## Prova della costellazione sul campo (passo E5 della veste Elettrico): tre
## tecniche confermate lasciano tre stelle nei punti giusti (fine per linee e
## coni, centro per i cerchi), nell'ordine della coda; togliere una tecnica
## dalla coda o lanciarla toglie la sua stella. Una conferma che la squadra non
## mette in coda non lascia la stella, in qualunque ordine arrivino conferma e
## coda (2026-12-24). Se la squadra rinumera le mosse con qualcosa in coda, ogni
## stella segue la sua mossa. Poi resta a schermo per guardarla.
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
	# La squadra può rifiutare una conferma senza dire niente (mostro a terra o
	# ancora fermo per uno scatto, mossa in ricarica): la coda non cambia.
	constellation.on_technique_queue_changed(PackedInt32Array())
	constellation.on_technique_confirmed(0, Vector2(0, 0), Vector2(-3, -2))
	_check("una conferma che la squadra non mette in coda non lascia la stella", constellation.shown().is_empty(), str(constellation.shown()))
	# Due fotogrammi: il primo dopo _ready ha ancora lo stesso numero.
	await get_tree().process_frame
	await get_tree().process_frame
	_check("e non la lascia nemmeno dopo", constellation.shown().is_empty(), str(constellation.shown()))
	# Più tardi la stessa mossa, mirata altrove, entra in coda. Qui la squadra
	# risponde prima che la conferma arrivi alla costellazione: è l'ordine dei
	# collegamenti della scena di gioco.
	constellation.on_technique_queue_changed(PackedInt32Array([0]))
	constellation.on_technique_confirmed(0, Vector2(0, 0), Vector2(4, 4))
	_check("accettata più tardi, con la squadra che risponde per prima: la stella c'è", constellation.shown() == PackedInt32Array([0]), str(constellation.shown()))
	_check("ed è nel punto mirato adesso, non in quello della conferma rifiutata", constellation._stars.size() == 1 and constellation._stars[0].at == Vector2(4, 4), str(constellation._stars))
	# Una mossa già in coda la squadra non la riprende.
	constellation.on_technique_confirmed(0, Vector2(0, 0), Vector2(-5, -5))
	_check("una mossa già in coda confermata di nuovo: la stella resta dov'è", constellation.shown() == PackedInt32Array([0]) and constellation._stars[0].at == Vector2(4, 4), str(constellation._stars))
	# Un'altra mossa, sempre con la squadra che risponde per prima.
	constellation.on_technique_queue_changed(PackedInt32Array([0, 1]))
	constellation.on_technique_confirmed(1, Vector2(2, -1), Vector2(2, -1))
	_check("la seconda si aggiunge in fondo, nell'ordine della coda", constellation.shown() == PackedInt32Array([0, 1]) and constellation._stars[1].at == Vector2(2, -1), str(constellation._stars))
	constellation.on_technique_queue_changed(PackedInt32Array())
	# La squadra toglie la prima mossa dell'elenco con le altre due in coda: scalano
	# di posto. La coda coi numeri nuovi arriva prima dell'elenco nuovo, e in mezzo
	# qualcuno può guardare le stelle.
	constellation.on_technique_confirmed(1, Vector2(2, -1), Vector2(2, -1))
	constellation.on_technique_confirmed(2, Vector2(1, 1), Vector2(3, 2))
	constellation.on_technique_queue_changed(PackedInt32Array([1, 2]))
	_check("due mosse in coda, ai posti 1 e 2", constellation.shown() == PackedInt32Array([1, 2]), str(constellation.shown()))
	constellation.on_technique_queue_changed(PackedInt32Array([0, 1]))
	constellation.shown()
	var fewer: Array[TechniqueData] = [circle, cone]
	var fewer_owners: Array[MonsterData] = [null, null]
	constellation.on_techniques_ready(fewer, fewer_owners, PackedInt32Array([0, 1]))
	_check("rinumerate le mosse, le stelle ci sono ancora, coi posti nuovi", constellation.shown() == PackedInt32Array([0, 1]), str(constellation.shown()))
	_check("e ognuna è rimasta nel punto della sua mossa", constellation._stars.size() == 2 and constellation._stars[0].at == Vector2(2, -1) and constellation._stars[1].at == Vector2(3, 2), str(constellation._stars.map(func(star: Dictionary) -> Vector2: return star.at)))
	constellation.on_techniques_ready(techniques, owners, PackedInt32Array([0, 0, 1]))
	constellation.on_technique_queue_changed(PackedInt32Array())
	print("Controlli: %d, sbagliati: %d" % [_checks, _failures.size()])
	for failure: String in _failures:
		print("  NO " + failure)
	print("FOCUS_CONSTELLATION_TEST OK" if _failures.is_empty() else "FOCUS_CONSTELLATION_TEST FALLITO")
	# Per guardarla: rimette le tre stelle.
	constellation.on_technique_confirmed(0, Vector2(0, 0), Vector2(-3, -2))
	constellation.on_technique_confirmed(1, Vector2(2, -1), Vector2(2, -1))
	constellation.on_technique_confirmed(2, Vector2(1, 1), Vector2(3, 2))
	constellation.on_technique_queue_changed(PackedInt32Array([0, 1, 2]))
	if OS.get_cmdline_user_args().has("--quit"):
		await get_tree().process_frame
		get_tree().quit(0 if _failures.is_empty() else 1)


func _check(what: String, ok: bool, detail: String) -> void:
	_checks += 1
	if not ok:
		_failures.append("%s (%s)" % [what, detail])
