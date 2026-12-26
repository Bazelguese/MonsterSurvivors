extends CanvasLayer
## Scena di prova del passo M4 del piano delle mosse: i quattro posti e le
## firme fisse (scenes/tests/test_move_slots.tscn).
## Per ognuna delle 8 linee crea una Squadra nuova (squad.tscn vera) con quel
## solo mostro e controlla, senza nemici e senza niente lasciato al caso:
## - inizio run: le firme del suo stadio 1 (segnate come firme) più le prime
##   mosse del suo gruppo d'inizio che hanno un file, mai più di 4;
## - evoluzione 1 → 2 → 3 coi posti liberi: a ogni stadio arriva la sua firma
##   (quella della scheda, se ha il file), in fondo, e nient'altro;
## - evoluzione coi posti pieni (riempiti con set_start_moves): la firma prende
##   il posto dell'ultima mossa di catalogo, nello stesso posto, senza la sua
##   carta, la sua ricarica e la sua coda; le firme non si toccano;
## - set_start_moves dopo l'avvio: cambia solo le mosse di catalogo, le firme
##   restano; mai più di 4, niente doppioni;
## - la lista del Focus (ruota vera collegata alla squadra) mostra proprio le
##   mosse dei posti, aperta sul mostro; l'HUD ne ha tante quante; le carte di
##   potenziamento (progressione vera, carte fatte dal codice) vedono solo le
##   mosse che il mostro ha, e la carta "mossa nuova" solo quelle che non ha.
## Poi una squadra di 3 per le cose che toccano più mostri: le mosse d'inizio
## scelte prima dell'avvio (set_start_moves), il patto (replace_monster: il
## reclutato riparte con firme dello stadio 1 e prime mosse d'inizio).
## Ogni controllo nel pannello Output: "[ok]" oppure "[NO]". Alla fine:
## "Quattro posti: tutto come previsto (N controlli)." oppure cosa non va.
## Con -- --quit-at-end si chiude da sola. -- --pose=1, 2 o 3: niente prove, la
## squadra di 3 (furetto allo stadio 3 coi posti pieni, tartaruga, colibrì
## allo stadio 2) con la lista del Focus aperta su quel mostro, per guardarla.

const SQUAD_SCENE: PackedScene = preload("res://scenes/squad.tscn")
## Le firme di ogni linea, con lo stadio della scheda (MOSTRI.md): nome e
## stadio (0 = il primo).
const EXPECTED_SIGNATURES: Dictionary = {
	"furetto_mascherato.tres": [["Riposte", 0], ["Flèche", 2]],
	"medusa_ciclope.tres": [["Transfix", 0], ["Maelstrom", 1]],
	"talpa_geode.tres": [["Fault Line", 0], ["Undermine", 1]],
	"lumaca_felce.tres": [["Unfurl", 0], ["Frond Fan", 2]],
	"colibri_vortice.tres": [["Wing Frenzy", 0], ["Heartpiercer", 1]],
	"lemure.tres": [["Blow a Fuse", 0], ["Stormcatcher", 2]],
	"tartaruga_cyborg.tres": [["Bear Trap", 0], ["Clamp Down", 0]],
	"tasso_occhi.tres": [["Third Eye", 0], ["Ravage", 1]],
}
## Cose che il passo M4 cambia nel gioco (piano delle mosse), per nome.
const FERRET_FILE: String = "furetto_mascherato.tres"
const SNAIL_FILE: String = "lumaca_felce.tres"
const TURTLE_FILE: String = "tartaruga_cyborg.tres"
const TAIL_SWEEP: TechniqueData = preload("res://data/moves/body/tail_sweep.tres")
const SECOND_WIND: TechniqueData = preload("res://data/moves/air/second_wind.tres")
const BLAZE_TRAIL: TechniqueData = preload("res://data/moves/fire/blaze_trail.tres")

## Le 8 linee.
@export var lines: Array[MonsterData] = []
## La squadra di 3 della seconda parte (e della posa): furetto, tartaruga, colibrì.
@export var team: Array[MonsterData] = []
## Mosse di catalogo per riempire i posti (le prime che il mostro non ha).
@export var filler_moves: Array[TechniqueData] = []
@export var wheel: TechniqueWheel
@export var hud: Hud
@export var progression: ProgressionSystem

static var _quit_at_end: bool = false
static var _pose: int = 0

var _failures: PackedStringArray = PackedStringArray()
var _checks: int = 0
var _squad: Squad
# Quello che la squadra di prova manda.
var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _queue: PackedInt32Array = PackedInt32Array()
var _unqueued: int = 0
var _changes: int = 0


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--quit-at-end":
			_quit_at_end = true
		elif arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=").to_int()
	if _pose > 0:
		_show_pose.call_deferred()
	else:
		_run.call_deferred()


func _run() -> void:
	print("Quattro posti: %d linee, poi una squadra di 3." % lines.size())
	for data: MonsterData in lines:
		_test_start(data)
		_test_evolution_free(data)
		_test_evolution_full(data)
		_test_restart_moves(data)
	_test_signature_leaves()
	_test_team()
	_test_game_changes()
	_report()


func _report() -> void:
	print("")
	if _failures.is_empty():
		print("Quattro posti: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Quattro posti: qualcosa non va (%d controlli su %d):" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - " + line)
	if _quit_at_end:
		get_tree().quit()


# --- Le prove, linea per linea -------------------------------------------------

# Inizio run: firme dello stadio 1 e prime mosse d'inizio col file, al massimo 4.
func _test_start(data: MonsterData) -> void:
	var who: String = "%s, inizio" % data.name_at(0)
	_new_squad([data])
	var expected: Array[TechniqueData] = _default_start(data)
	var moves: Array[TechniqueData] = _squad.moves_of(0)
	_check(who, "mosse: %s" % _names_of(expected), moves == expected, "ha: %s" % _names_of(moves))
	_check(who, "al massimo %d mosse" % _slots(), moves.size() <= _slots(), "%d" % moves.size())
	_check(who, "le firme sono quelle del suo stadio 1: %s" % _names_of(data.signature_moves_at(0)), _squad.signatures_of(0) == data.signature_moves_at(0), "firme: %s" % _names_of(_squad.signatures_of(0)))
	var start_count: int = 0
	for move: TechniqueData in moves:
		if not data.signature_moves_at(0).has(move):
			start_count += 1
			_check(who, "%s è nel suo gruppo d'inizio" % move.display_name, _start_group_has(data, move), "")
	_check(who, "%d mosse d'inizio (al massimo %d, quelle col file)" % [start_count, _squad.config.start_move_count], start_count == mini(_squad.config.start_move_count, data.first_start_moves(99).size()) or moves.size() == _slots(), "%d" % start_count)
	_check_signature_table(data)
	_check_focus_list(who, 0)
	_free_squad()


# Evoluzione coi posti liberi: a ogni stadio arriva la sua firma, in fondo.
func _test_evolution_free(data: MonsterData) -> void:
	_new_squad([data])
	var expected: Array[TechniqueData] = _default_start(data)
	for stage: int in [1, 2]:
		var who: String = "%s, stadio %d (posti liberi)" % [data.name_at(stage), stage + 1]
		var arriving: Array[TechniqueData] = _table_signatures(data, stage)
		var before: Array[TechniqueData] = _squad.moves_of(0)
		_changes = 0
		_squad.on_stage_change_requested(0, stage, data.passives_at(stage)[0])
		for move: TechniqueData in arriving:
			if expected.size() < _slots():
				expected.append(move)
		var moves: Array[TechniqueData] = _squad.moves_of(0)
		if arriving.is_empty():
			_check(who, "nessuna firma a questo stadio: le mosse restano %s" % _names_of(before), moves == before and _changes == 0, "ha: %s" % _names_of(moves))
		else:
			_check(who, "arriva la firma %s, in fondo: %s" % [_names_of(arriving), _names_of(expected)], moves == expected and _changes == 1, "ha: %s (%d avvisi)" % [_names_of(moves), _changes])
			for move: TechniqueData in arriving:
				_check(who, "%s è segnata come firma" % move.display_name, _squad.signatures_of(0).has(move), "")
		_check(who, "al massimo %d mosse" % _slots(), moves.size() <= _slots(), "%d" % moves.size())
		_check_focus_list(who, 0)
		_check_cards(who, 0)
	_free_squad()


# Evoluzione coi posti pieni: la firma prende l'ultimo posto di catalogo, nello
# stesso posto, nuova (senza carta, ricarica né coda); le firme restano.
func _test_evolution_full(data: MonsterData) -> void:
	var fill: Array[TechniqueData] = data.first_start_moves(99)
	for move: TechniqueData in filler_moves:
		if not fill.has(move) and not data.signature_moves_at(2).has(move):
			fill.append(move)
	_new_squad([data], {0: fill})
	var who_start: String = "%s, posti pieni" % data.name_at(0)
	var moves: Array[TechniqueData] = _squad.moves_of(0)
	_check(who_start, "set_start_moves riempie i posti senza superarli: %d mosse" % _slots(), moves.size() == _slots(), "ha: %s" % _names_of(moves))
	_check(who_start, "le firme dello stadio 1 restano, prima delle altre", moves.slice(0, data.signature_moves_at(0).size()) == data.signature_moves_at(0), "ha: %s" % _names_of(moves))
	for stage: int in [1, 2]:
		var who: String = "%s, stadio %d (posti pieni)" % [data.name_at(stage), stage + 1]
		var arriving: Array[TechniqueData] = _table_signatures(data, stage)
		var before: Array[TechniqueData] = _squad.moves_of(0)
		var signatures_before: Array[TechniqueData] = _squad.signatures_of(0)
		var last: int = _last_catalog_slot(0)
		var card_ok: bool = true
		if not arriving.is_empty() and last != -1:
			# La mossa che se ne andrà: una carta sulla sua copia, in ricarica e in coda.
			var card: CardData = _card_for(_techniques[last].source_file())
			if card != null:
				_squad.on_card_applied(card.make_offer(0, data.name_at(stage - 1), null, 1))
				card_ok = _squad._technique_bases[last].get(card.property) != _techniques[last].source_file().get(card.property)
			_squad.on_technique_confirmed(last, Vector2.ZERO, Vector2.ONE)
			_check(who, "prima: %s è in coda (per vedere che ne esce)" % _techniques[last].display_name, _queue.has(last), "coda: %s" % [_queue])
			_squad._cooldown_left[last] = 5.0
		_unqueued = 0
		_squad.on_stage_change_requested(0, stage, data.passives_at(stage)[0])
		moves = _squad.moves_of(0)
		if arriving.is_empty():
			_check(who, "nessuna firma: le mosse restano %s" % _names_of(before), moves == before, "ha: %s" % _names_of(moves))
			continue
		var expected: Array[TechniqueData] = before.duplicate()
		var index: int = _index_in_monster(0, last)
		expected[index] = arriving[0]
		_check(who, "%s prende il posto di %s, l'ultima di catalogo: %s" % [arriving[0].display_name, before[index].display_name, _names_of(expected)], moves == expected, "ha: %s" % _names_of(moves))
		_check(who, "sempre %d mosse" % _slots(), moves.size() == _slots(), "%d" % moves.size())
		for move: TechniqueData in signatures_before:
			_check(who, "la firma %s è ancora lì" % move.display_name, moves.has(move) and _squad.signatures_of(0).has(move), "")
		_check(who, "%s è segnata come firma" % arriving[0].display_name, _squad.signatures_of(0).has(arriving[0]), "")
		var slot: int = _slot_of_move(0, arriving[0])
		_check(who, "nello stesso posto dell'elenco (slot %d)" % last, slot == last, "slot %d" % slot)
		if slot != -1:
			var base: TechniqueData = _squad._technique_bases[slot]
			_check(who, "copia nuova, coi numeri del suo file (niente carta della vecchia)", card_ok and is_equal_approx(base.damage, arriving[0].damage) and is_equal_approx(base.cooldown, arriving[0].cooldown) and base.origin == arriving[0], "danno %.2f / %.2f" % [base.damage, arriving[0].damage])
			_check(who, "pronta (la ricarica della vecchia se n'è andata)", _squad._cooldown_left[slot] == 0.0, "%.2f" % _squad._cooldown_left[slot])
		_check(who, "la vecchia esce dalla coda (il Focus torna) e il mostro è libero", not _queue.has(last) and _unqueued == 1 and _squad._held[0] == 0, "coda %s, tolte %d" % [_queue, _unqueued])
		_check_focus_list(who, 0)
		_check_cards(who, 0)
	_free_squad()


# set_start_moves dopo l'avvio: cambiano solo le mosse di catalogo.
func _test_restart_moves(data: MonsterData) -> void:
	var who: String = "%s, mosse cambiate in corsa" % data.name_at(0)
	_new_squad([data])
	var signatures: Array[TechniqueData] = data.signature_moves_at(0)
	var none: Array[TechniqueData] = []
	_squad.set_start_moves(0, none)
	_check(who, "senza mosse d'inizio restano solo le firme: %s" % _names_of(signatures), _squad.moves_of(0) == signatures, "ha: %s" % _names_of(_squad.moves_of(0)))
	# Tante mosse, con doppioni e una firma in mezzo: entrano solo quelle che stanno.
	var many: Array[TechniqueData] = []
	for move: TechniqueData in filler_moves:
		many.append(move)
		many.append(move)
	if not signatures.is_empty():
		many.insert(1, signatures[0])
	_squad.set_start_moves(0, many)
	var moves: Array[TechniqueData] = _squad.moves_of(0)
	var expected: Array[TechniqueData] = signatures.duplicate()
	for move: TechniqueData in many:
		if expected.size() < _slots() and not expected.has(move):
			expected.append(move)
	_check(who, "con %d mosse proposte: %s" % [many.size(), _names_of(expected)], moves == expected, "ha: %s" % _names_of(moves))
	_check(who, "mai più di %d, niente doppioni" % _slots(), moves.size() <= _slots() and _no_duplicates(moves), "%d" % moves.size())
	_check(who, "le firme sono ancora firme", _squad.signatures_of(0) == signatures, "")
	_check_focus_list(who, 0)
	_free_squad()


# Una firma resta sempre, l'altra si può togliere (DESIGN.md, "I quattro posti").
func _test_signature_leaves() -> void:
	var group: String = "Una firma si toglie"
	var medusa: MonsterData = _line("medusa_ciclope.tres")
	var first: TechniqueData = medusa.signature_moves_at(0)[0]
	var second: TechniqueData = medusa.stage_signature_moves(1)[0]
	var extra: TechniqueData = null
	for move: TechniqueData in filler_moves:
		if not medusa.first_start_moves(99).has(move):
			extra = move
	var fill: Array[TechniqueData] = medusa.first_start_moves(99) + filler_moves.filter(func(move: TechniqueData) -> bool: return move != extra)
	# La firma nuova al posto della vecchia, poi il ritorno allo stadio 1.
	_new_squad([medusa], {0: fill})
	_squad.on_signature_drop_chosen(0, second, first)
	_squad.on_stage_change_requested(0, 1, medusa.passives_at(1)[0])
	_check(group, "%s prende il posto di %s" % [second.display_name, first.display_name], _squad.signatures_of(0) == [second] and _squad.moves_of(0).size() == _slots(), "ha: %s" % _names_of(_squad.moves_of(0)))
	_squad.on_move_learned(0, extra, second)
	_check(group, "l'ultima firma non se ne va", _squad.signatures_of(0) == [second] and not _squad.moves_of(0).has(extra), "ha: %s" % _names_of(_squad.moves_of(0)))
	_squad.on_move_learned(0, first, second)
	_check(group, "ma può lasciare il posto a un'altra firma", _squad.signatures_of(0) == [first] and _squad.moves_of(0).size() == _slots(), "ha: %s" % _names_of(_squad.moves_of(0)))
	_squad.on_move_learned(0, second, first)
	_squad._revert_to_first_stage(0)
	_check(group, "tornata polipo senza la firma del suo stadio, la riprende", _squad.signatures_of(0) == [first], "ha: %s" % _names_of(_squad.moves_of(0)))
	# La firma nuova non entra.
	_new_squad([medusa], {0: fill})
	var before: Array[TechniqueData] = _squad.moves_of(0)
	_squad.on_signature_drop_chosen(0, second, second)
	_squad.on_stage_change_requested(0, 1, medusa.passives_at(1)[0])
	_check(group, "\"Tieni queste\": %s non entra e le mosse restano" % second.display_name, _squad.moves_of(0) == before and _squad._stage[0] == 1, "ha: %s" % _names_of(_squad.moves_of(0)))
	# Con tutte e due, una lascia il posto a una mossa qualsiasi.
	_new_squad([medusa], {0: fill})
	_squad.on_stage_change_requested(0, 1, medusa.passives_at(1)[0])
	_squad.on_move_learned(0, extra, first)
	_check(group, "con due firme una lascia il posto a %s" % extra.display_name, _squad.signatures_of(0) == [second] and _squad.moves_of(0).has(extra), "ha: %s" % _names_of(_squad.moves_of(0)))
	_free_squad()


# Squadra di 3: mosse d'inizio scelte prima dell'avvio per uno solo, patto.
func _test_team() -> void:
	var group: String = "Squadra di 3"
	var chosen: Array[TechniqueData] = [filler_moves[0]]
	_new_squad(team, {1: chosen})
	for m: int in team.size():
		var expected: Array[TechniqueData] = _default_start(team[m])
		if m == 1:
			expected = team[m].signature_moves_at(0)
			for move: TechniqueData in chosen:
				if expected.size() < _slots() and not expected.has(move):
					expected.append(move)
		_check(group, "%s: %s" % [team[m].name_at(0), _names_of(expected)], _squad.moves_of(m) == expected, "ha: %s" % _names_of(_squad.moves_of(m)))
		_check_focus_list(group, m)
	_check(group, "l'HUD ha una casella per ogni mossa (%d)" % _techniques.size(), hud._cooldown_labels.size() == _techniques.size(), "%d" % hud._cooldown_labels.size())
	# Il patto: al posto del mostro 2 (con le mosse scelte) entra un'altra linea.
	var recruit: MonsterData = null
	for data: MonsterData in lines:
		if recruit == null and not team.has(data):
			recruit = data
	_squad.replace_monster(1, recruit, 3, null)
	_check(group, "patto: %s riparte con le firme dello stadio 1 e le prime mosse d'inizio" % recruit.name_at(0), _squad.moves_of(1) == _default_start(recruit), "ha: %s" % _names_of(_squad.moves_of(1)))
	_check(group, "patto: le firme del reclutato sono firme", _squad.signatures_of(1) == recruit.signature_moves_at(0), "")
	_check(group, "patto: gli altri due non cambiano", _squad.moves_of(0) == _default_start(team[0]) and _squad.moves_of(2) == _default_start(team[2]), "")
	_check_focus_list(group + ", dopo il patto", 1)
	_free_squad()


# Le cose del gioco che il passo cambia, dette nel piano.
func _test_game_changes() -> void:
	var group: String = "Nel gioco"
	var ferret: MonsterData = _line(FERRET_FILE)
	var snail: MonsterData = _line(SNAIL_FILE)
	var turtle: MonsterData = _line(TURTLE_FILE)
	_new_squad([ferret, snail, turtle])
	var riposte: TechniqueData = ferret.signature_moves_at(0)[0] if not ferret.signature_moves_at(0).is_empty() else null
	_check(group, "il furetto parte con Riposte e Blaze Trail", _squad.moves_of(0).has(riposte) and _squad.moves_of(0).has(BLAZE_TRAIL) and riposte != null and riposte.display_name == "Riposte", "ha: %s" % _names_of(_squad.moves_of(0)))
	_check(group, "la lumaca non ha Second Wind (non è nel suo gruppo d'inizio)", not _squad.moves_of(1).has(SECOND_WIND) and not _start_group_has(snail, SECOND_WIND), "ha: %s" % _names_of(_squad.moves_of(1)))
	_check(group, "la tartaruga parte coi %d posti pieni, le sue 2 firme per prime" % _slots(), _squad.moves_of(2).size() == _slots() and _squad.signatures_of(2).size() == 2 and _squad.signatures_of(2)[0].display_name == "Bear Trap" and _squad.signatures_of(2)[1].display_name == "Clamp Down", "ha: %s" % _names_of(_squad.moves_of(2)))
	_squad.on_stage_change_requested(0, 1, ferret.passives_at(1)[0])
	_check(group, "allo stadio 2 il furetto non prende Tail Sweep", not _squad.moves_of(0).has(TAIL_SWEEP), "ha: %s" % _names_of(_squad.moves_of(0)))
	var tail_card: CardData = _card_for(TAIL_SWEEP)
	_check(group, "e la carta di Tail Sweep non è per lui", tail_card != null and not progression._owners_of(tail_card).has(0), "")
	_squad.on_stage_change_requested(0, 2, ferret.passives_at(2)[0])
	var fleche: Array[TechniqueData] = ferret.stage_signature_moves(2)
	_check(group, "allo stadio 3 arriva Flèche", fleche.size() == 1 and fleche[0].display_name == "Flèche" and _squad.moves_of(0).has(fleche[0]) and _squad.signatures_of(0).has(fleche[0]), "ha: %s" % _names_of(_squad.moves_of(0)))
	_free_squad()


# --- Posa ---------------------------------------------------------------------

func _show_pose() -> void:
	var fill: Array[TechniqueData] = team[0].first_start_moves(99)
	for move: TechniqueData in filler_moves:
		if not fill.has(move):
			fill.append(move)
	_new_squad(team, {0: fill})
	for stage: int in [1, 2]:
		_squad.on_stage_change_requested(0, stage, team[0].passives_at(stage)[0])
	_squad.on_stage_change_requested(2, 1, team[2].passives_at(1)[0])
	wheel.on_focus_changed(true)
	wheel._current = clampi(_pose - 1, 0, team.size() - 1)
	wheel._cursor = 0
	wheel._refresh()
	print("Posa: lista del Focus su %s: %s" % [_squad.monsters[wheel._current].name_at(_squad._stage[wheel._current]), _names_of(_squad.moves_of(wheel._current))])


# --- Aiuti --------------------------------------------------------------------

# Una squadra nuova (squad.tscn vera) coi mostri chosen, collegata a lista del
# Focus, HUD e progressione; start: le mosse d'inizio scelte prima dell'avvio
# (slot -> mosse).
func _new_squad(chosen: Array[MonsterData], start: Dictionary = {}) -> void:
	_free_squad()
	_techniques = []
	_owner_slots = PackedInt32Array()
	_queue = PackedInt32Array()
	_squad = SQUAD_SCENE.instantiate() as Squad
	_squad.wait_for_choice = true
	add_child(_squad)
	_squad.techniques_ready.connect(_on_techniques)
	_squad.techniques_changed.connect(_on_techniques)
	_squad.techniques_changed.connect(func(_t: Array[TechniqueData], _o: Array[MonsterData], _s: PackedInt32Array) -> void: _changes += 1)
	_squad.technique_queue_changed.connect(func(slots: PackedInt32Array) -> void: _queue = slots.duplicate())
	_squad.technique_unqueued.connect(func() -> void: _unqueued += 1)
	for target: Object in [wheel, hud, progression]:
		_squad.techniques_ready.connect(Callable(target, &"on_techniques_ready"))
		_squad.techniques_changed.connect(Callable(target, &"on_techniques_ready"))
	_squad.monster_names_changed.connect(wheel.on_monster_names_changed)
	_squad.monster_names_changed.connect(hud.on_monster_names_changed)
	_squad.technique_queue_changed.connect(wheel.on_technique_queue_changed)
	_squad.technique_cooldowns_changed.connect(wheel.on_technique_cooldowns_changed)
	for slot: int in start:
		_squad.set_start_moves(slot, start[slot])
	_squad.on_squad_chosen(chosen)


func _free_squad() -> void:
	if _squad != null:
		remove_child(_squad)
		_squad.free()
		_squad = null


func _on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


# Le mosse con cui parte un mostro della linea data senza scelte: le firme del
# suo stadio 1, poi le prime del gruppo d'inizio col file, finché c'è posto.
func _default_start(data: MonsterData) -> Array[TechniqueData]:
	var list: Array[TechniqueData] = data.signature_moves_at(0)
	for move: TechniqueData in data.first_start_moves(_squad.config.start_move_count if _squad != null else 0):
		if list.size() < _slots() and not list.has(move):
			list.append(move)
	return list


# Le firme che arrivano allo stadio stage secondo la scheda (EXPECTED_SIGNATURES),
# solo quelle che hanno un file.
func _table_signatures(data: MonsterData, stage: int) -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	for item: Array in EXPECTED_SIGNATURES.get(data.resource_path.get_file(), []):
		if item[1] != stage:
			continue
		for entry: MoveEntry in data.signatures_at(2):
			if entry.planned_name == item[0] and entry.exists():
				list.append(entry.move)
	return list


# I dati dicono le stesse firme della scheda, allo stesso stadio.
func _check_signature_table(data: MonsterData) -> void:
	var who: String = "%s, firme" % data.name_at(0)
	var expected: Array = EXPECTED_SIGNATURES.get(data.resource_path.get_file(), [])
	_check(who, "la linea è nella tabella della prova", not expected.is_empty(), data.resource_path.get_file())
	for stage: int in data.stages.size():
		var from_data: Array[TechniqueData] = data.stage_signature_moves(stage)
		_check(who, "stadio %d: firme col file %s" % [stage + 1, _names_of(_table_signatures(data, stage))], from_data == _table_signatures(data, stage), "nei dati: %s" % _names_of(from_data))


# La lista del Focus (vera) mostra per il mostro m proprio le mosse dei posti:
# le righe che ha in memoria e, aperta su di lui, quelle che disegna.
func _check_focus_list(who: String, m: int) -> void:
	var names: PackedStringArray = PackedStringArray()
	for move: TechniqueData in _squad.moves_of(m):
		names.append(move.display_name)
	var rows: PackedStringArray = PackedStringArray()
	if m < wheel._monster_techniques.size():
		for slot: int in wheel._monster_techniques[m]:
			rows.append(wheel._techniques[slot].display_name)
	wheel.on_focus_changed(true)
	wheel._current = m
	wheel._refresh()
	var shown: PackedStringArray = wheel.shown()["sectors"]
	wheel.on_focus_changed(false)
	_check(who, "lista del Focus: %s" % ", ".join(names), rows == names and shown == names, "righe %s, aperta %s" % [", ".join(rows), ", ".join(shown)])


# Le carte della progressione vera vedono le mosse del mostro m: una carta di
# potenziamento (TECHNIQUE, la strada di M9; le carte di tecnica di prima sono
# state tolte col passo M8, qui sono fatte dal codice) va solo a chi ha la
# mossa; la carta "mossa nuova" propone solo mosse che non ha, mai firme.
func _check_cards(who: String, m: int) -> void:
	var right: bool = true
	var detail: PackedStringArray = PackedStringArray()
	var data: MonsterData = _squad.monsters[m]
	var every: Array[TechniqueData] = data.start_move_choices()
	for entry: MoveEntry in data.level_move_entries():
		every.append(entry.move)
	for stage: int in data.stages.size():
		every.append_array(data.stage_signature_moves(stage))
	every.append_array(filler_moves)
	for move: TechniqueData in every:
		var owned: bool = _squad.moves_of(m).has(move)
		if progression._owners_of(_card_for(move)).has(m) != owned:
			right = false
			detail.append(move.display_name)
	_check(who, "carte di potenziamento solo per le mosse che ha", right, ", ".join(detail))
	var offered: Array[TechniqueData] = progression.new_moves_of(m)
	var wrong: PackedStringArray = PackedStringArray()
	for move: TechniqueData in offered:
		if _squad.moves_of(m).has(move) or data.is_signature(move):
			wrong.append(move.display_name)
	_check(who, "carta \"mossa nuova\": solo mosse che non ha, niente firme (%s)" % _names_of(offered), wrong.is_empty(), ", ".join(wrong))


# Una carta di potenziamento della mossa move, fatta dal codice (le carte di
# tecnica di prima sono state tolte col passo M8): ricarica a metà, un numero
# che tutte le mosse hanno.
func _card_for(move: TechniqueData) -> CardData:
	return CardData.technique_card(move, &"cooldown", 0.5, 0.0, "Prova: %s più rapida" % move.display_name)


# L'ultimo posto di catalogo del mostro m (-1 se ha solo firme).
func _last_catalog_slot(m: int) -> int:
	var last: int = -1
	var signatures: Array[TechniqueData] = _squad.signatures_of(m)
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m and not signatures.has(_techniques[slot].source_file()):
			last = slot
	return last


# Che mossa del mostro m è lo slot (0, 1...).
func _index_in_monster(m: int, slot: int) -> int:
	var index: int = 0
	for k: int in slot:
		if _owner_slots[k] == m:
			index += 1
	return index


func _slot_of_move(m: int, move: TechniqueData) -> int:
	for slot: int in mini(_owner_slots.size(), _techniques.size()):
		if _owner_slots[slot] == m and _techniques[slot].source_file() == move:
			return slot
	return -1


func _start_group_has(data: MonsterData, move: TechniqueData) -> bool:
	for entry: MoveEntry in data.start_moves:
		if entry.move == move:
			return true
	return false


func _line(file: String) -> MonsterData:
	for data: MonsterData in lines:
		if data.resource_path.get_file() == file:
			return data
	return null


func _slots() -> int:
	return _squad.config.move_slots if _squad != null else 0


func _no_duplicates(moves: Array[TechniqueData]) -> bool:
	for k: int in moves.size():
		if moves.find(moves[k]) != k:
			return false
	return true


func _names_of(moves: Array[TechniqueData]) -> String:
	var names: PackedStringArray = PackedStringArray()
	for move: TechniqueData in moves:
		names.append(move.display_name)
	return ", ".join(names) if not names.is_empty() else "nessuna"


func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	var line: String = "[%s] %s: %s" % ["ok" if ok else "NO", group, what]
	if not ok and not detail.is_empty():
		line += " (%s)" % detail
	print(line)
	if not ok:
		_failures.append("%s: %s%s" % [group, what, " (%s)" % detail if not detail.is_empty() else ""])
