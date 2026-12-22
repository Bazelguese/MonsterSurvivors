extends Node
## Prova della presentazione della costellazione rifatta (schermate di
## scelta, passo P3 del piano in docs/DIARIO.md). Solo la presentazione: la
## prova le dà gli stessi messaggi che le arrivano in partita (le mosse di
## furetto e talpa, la coda, i nemici presi contati dalla mira, il costo del
## Focus) e controlla i numeri di ogni scheda e il totale. Scena:
## scenes/tests/test_cut_in.tscn. Opzioni dopo "--": --quit-at-end;
## --pose=1 (tre schede coi numeri, ferme a metà presentazione).

const FERRET: int = 0
const MOLE: int = 1

@onready var _cut_in: FocusCutIn = $FocusCutIn

var _techniques: Array[TechniqueData] = []
var _owners: Array[MonsterData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _checks: int = 0
var _failed: int = 0


func _ready() -> void:
	var pose: int = 0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pose="):
			pose = int(arg.trim_prefix("--pose="))
	var files: Array[String] = ["furetto_mascherato", "talpa_geode"]
	for slot: int in files.size():
		var data: MonsterData = load("res://data/monsters/%s.tres" % files[slot]) as MonsterData
		var moves: Array[TechniqueData] = data.signature_moves_at(0).duplicate()
		for move: TechniqueData in data.first_start_moves(2):
			moves.append(move)
		for move: TechniqueData in moves:
			_techniques.append(move)
			_owners.append(data)
			_owner_slots.append(slot)
	_cut_in.on_techniques_ready(_techniques, _owners, _owner_slots)
	_cut_in.on_monster_stages_changed(PackedInt32Array([0, 0]))
	await get_tree().process_frame
	print("Prova della presentazione della costellazione")
	if pose > 0:
		_queue_three()
		_cut_in.on_cut_in_changed(true)
		# Ferma a metà: schede entrate, numeri visibili.
		await get_tree().create_timer(0.9).timeout
		_cut_in.set_process(false)
		return
	_check_numbers()
	await _check_show()
	print("Presentazione: %s (%d controlli%s)." % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON TORNA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("  %s %s" % ["ok" if ok else "NO", what])


# Le mosse numero n del mostro, nell'elenco delle tecniche.
func _slot_of(monster: int, n: int) -> int:
	var seen: int = 0
	for k: int in _owner_slots.size():
		if _owner_slots[k] == monster:
			if seen == n:
				return k
			seen += 1
	return -1


# Due mosse del furetto e una della talpa, coi nemici contati dalla mira.
func _queue_three() -> void:
	var first: int = _slot_of(FERRET, 0)
	var second: int = _slot_of(FERRET, 1)
	var third: int = _slot_of(MOLE, 0)
	_cut_in.on_aim_counted(first, 4, 1)
	_cut_in.on_technique_queue_changed(PackedInt32Array([first]))
	_cut_in.on_aim_counted(second, 7, 2)
	_cut_in.on_technique_queue_changed(PackedInt32Array([first, second]))
	_cut_in.on_aim_counted(third, 6, 0)
	_cut_in.on_technique_queue_changed(PackedInt32Array([first, second, third]))


func _check_numbers() -> void:
	var time: TimeConfig = _cut_in.time_config
	var base: float = time.focus_cost_per_technique
	var repeat: float = time.focus_cost_repeat
	_queue_three()
	var one: Dictionary = _cut_in.shown_numbers(0)
	var two: Dictionary = _cut_in.shown_numbers(1)
	var three: Dictionary = _cut_in.shown_numbers(2)
	_check(is_equal_approx(one["focus"], base) and is_equal_approx(two["focus"], base + repeat) and is_equal_approx(three["focus"], base), "costo: %d, poi %d per la seconda dello stesso mostro, poi %d per l'altro mostro" % [one["focus"], two["focus"], three["focus"]])
	_check(one["hits"] == 4 and one["weak"] == 1 and two["hits"] == 7 and two["weak"] == 2 and three["hits"] == 6 and three["weak"] == 0, "nemici presi e deboli come li ha contati la mira (4/1, 7/2, 6/0)")
	var first: TechniqueData = _techniques[_slot_of(FERRET, 0)]
	_check(is_equal_approx(one["damage"], first.damage if first.damage > 0.0 else first.damage_per_second), "il danno è quello della mossa in campo (%s: %s)" % [first.display_name, ChoiceFacts.number(one["damage"])])
	_check(_cut_in.shown_total() == "3 TECNICHE  ·  %d FOCUS  ·  17 COLPITI" % roundi(base * 3.0 + repeat), "il totale: \"%s\"" % _cut_in.shown_total())
	# Affilatura: il costo di base scende, e il conto lo segue.
	_cut_in.on_focus_cost_changed(base * 0.5)
	_check(is_equal_approx(_cut_in.shown_numbers(1)["focus"], (base + repeat) * 0.5), "con lo sconto dell'Affilatura il costo scritto scende (%d)" % _cut_in.shown_numbers(1)["focus"])
	_cut_in.on_focus_cost_changed(base)
	# Tolta l'ultima dalla coda, il suo conteggio non resta.
	_cut_in.on_technique_queue_changed(PackedInt32Array([_slot_of(FERRET, 0), _slot_of(FERRET, 1)]))
	_check(_cut_in.shown_total() == "2 TECNICHE  ·  %d FOCUS  ·  11 COLPITI" % roundi(base * 2.0 + repeat) and not (_cut_in.get("_counts") as Dictionary).has(_slot_of(MOLE, 0)), "tolta l'ultima, il totale torna a \"%s\"" % _cut_in.shown_total())
	# Una tecnica senza conteggio (non si è mirato): niente nemici, il resto sì.
	var other: int = _slot_of(MOLE, 1)
	_cut_in.on_technique_queue_changed(PackedInt32Array([other]))
	var alone: Dictionary = _cut_in.shown_numbers(0)
	_check(alone["hits"] == -1 and is_equal_approx(alone["focus"], base) and _cut_in.shown_total() == "1 TECNICA  ·  %d FOCUS" % roundi(base), "senza conteggio della mira: solo costo e danno (\"%s\")" % _cut_in.shown_total())
	_check(_cut_in.shown_numbers(5).is_empty(), "una scheda che non c'è non ha numeri")


func _check_show() -> void:
	_queue_three()
	var shown: Array[int] = []
	var announced: Array[int] = []
	_cut_in.cut_in_shown.connect(func(index: int) -> void: shown.append(index))
	_cut_in.announce_shown.connect(func() -> void: announced.append(1))
	_cut_in.on_cut_in_changed(true)
	# A coda svuotata dal lancio i numeri restano fino alla fine della presentazione.
	_cut_in.on_technique_queue_changed(PackedInt32Array())
	await get_tree().create_timer(0.8).timeout
	_check(announced.size() == 1 and shown == [0, 1, 2], "titolo e tre schede annunciati una volta sola, in ordine (per i suoni)")
	_check(_cut_in.shown_numbers(1)["hits"] == 7 and _cut_in.shown_total().begins_with("3 TECNICHE"), "durante la presentazione i numeri sono quelli della coda fotografata")
	var canvas: Control = _cut_in.get_node("%Canvas")
	_check(canvas.visible, "la presentazione è a schermo")
	_cut_in.on_cut_in_changed(false)
	await get_tree().process_frame
	_check(not canvas.visible, "finita, sparisce")
