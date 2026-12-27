class_name PlaytestLog
extends CanvasLayer
## Registro di playtest: durante una run conta quello che il design chiede di
## registrare (uso del Focus, classe e All-Out, squadra, esito e causa della
## sconfitta, carte di level-up) e a fine run mostra un riepilogo, lo stampa
## nel pannello Output di Godot e lo aggiunge a un file. Gira a tempo reale.
## Dal passo M31 del piano delle mosse scrive anche le mosse (d'inizio,
## imparate, sostituite, rifiutate, prese con la carta "mossa nuova"), i
## potenziamenti di numeri e le alterazioni presi con le carte (e quelli persi
## quando la mossa è sostituita) e i salvataggi della medusa immortale.
## Tiene anche il conto delle vittorie che servono al gate della fase 2:
## "vincere con due squadre diverse e con classi diverse" (due squadre sono
## diverse se non hanno gli stessi 3 mostri).

## Il bersaglio del gate: secondi reali tra un uso del Focus e il successivo.
const GATE_MIN_SECONDS: float = 15.0
const GATE_MAX_SECONDS: float = 30.0
const LOG_FOLDER: String = "user://playtest"
const LOG_FILE: String = "user://playtest/registro.txt"
## Dove si ricordano, da una run all'altra, le vittorie utili al gate della fase 2.
const GATE_FILE: String = "user://playtest/gate_fase_2.cfg"
## Nel file: la sezione e la chiave con l'elenco delle vittorie (ognuna è
## [squadra, classe]). Le sezioni "monotipo" e "mista" del formato vecchio
## (vittorie coi 6 mostri del folklore) non contano più e vengono tolte.
const GATE_SECTION: String = "vittorie"
const GATE_KEY: String = "elenco"
const OLD_GATE_SECTIONS: PackedStringArray = ["monotipo", "mista"]

## Se le vittorie di questa scena contano per il gate della fase 2. Acceso
## solo nel gioco vero: nelle scene di prova la run è più corta o non c'è.
@export var counts_for_gate: bool = false
## Quando cade il domatore il riepilogo aspetta questi secondi veri, se no coprirebbe la caduta.
@export var fall_seconds: float = 0.0
## Se a fine run si legge tutto anche sullo schermo. Nel gioco vero no: lì c'è EndScreen, e il
## registro finisce solo nel file e nel pannello Output.
@export var on_screen: bool = true

@onready var _panel: PanelContainer = %SummaryPanel
@onready var _text: Label = %SummaryText

var _running: bool = true
var _real_seconds: float = 0.0
var _focus_open: bool = false
var _focus_seconds: float = 0.0
var _openings: int = 0
var _useful_openings: int = 0  # aperture con almeno una tecnica confermata
var _queued_in_this_opening: int = 0
var _launched: int = 0
var _defeated: int = 0

var _squad_names: PackedStringArray = PackedStringArray()
# Le passive: quella scelta per ogni mostro a inizio run, e i cambi durante la
# run (evoluzione), già in parole.
var _passives: PackedStringArray = PackedStringArray()
var _passive_changes: PackedStringArray = PackedStringArray()
var _passive_change_slots: Array = []  # per ogni cambio: [slot, frame]
# Le mosse d'inizio scelte per ogni mostro (le firme no), già in parole.
var _start_moves: PackedStringArray = PackedStringArray()
# Le mosse a livello (sistema Mosse, M6) e le firme arrivate coi posti
# pieni, già in parole: imparate in un posto libero, sostituite, rifiutate.
var _moves_learned: PackedStringArray = PackedStringArray()
var _moves_replaced: PackedStringArray = PackedStringArray()
var _moves_refused: PackedStringArray = PackedStringArray()
# Gli obiettivi delle mosse raggiunti (M7), già in parole.
var _goals_reached: PackedStringArray = PackedStringArray()
# Le carte "mossa nuova" scelte (M8), i potenziamenti di numeri (M9) e le
# alterazioni (M10) presi con le carte, già in parole.
var _new_move_cards: PackedStringArray = PackedStringArray()
var _upgrades_taken: PackedStringArray = PackedStringArray()
var _alterations_taken: PackedStringArray = PackedStringArray()
var _gem_cards: PackedStringArray = PackedStringArray()
# Quanti potenziamenti e alterazioni ha ogni mossa di ogni mostro (chiave
# "slot:percorso del file"): una mossa sostituita li perde, e il registro lo
# dice nella riga della sostituzione.
var _upgrade_counts: Dictionary = {}
# I salvataggi della medusa immortale (M18), già in parole.
var _saves: PackedStringArray = PackedStringArray()
# I nomi della squadra prima dell'ultimo cambio: il salvataggio arriva dopo
# che la medusa è già tornata polipo, e si vuole scrivere chi era.
var _names_before: PackedStringArray = PackedStringArray()
# Le evoluzioni, già in parole: chi, quando (tempo della run) e come.
var _evolutions: PackedStringArray = PackedStringArray()
var _run_clock: float = -1.0
var _all_outs: int = 0
var _level: int = 0
var _rerolls: int = 0
var _cards_chosen: PackedStringArray = PackedStringArray()
var _cards_discarded: PackedStringArray = PackedStringArray()
var _class_name: String = ""
var _reactions: int = 0
# La squadra per il gate: i nomi dei mostri (stadio 1) in ordine alfabetico,
# così la stessa squadra scelta in un altro ordine conta come la stessa.
var _squad_key: String = ""
# Gli elementi della squadra, in parole (solo per il riepilogo).
var _squad_elements: String = ""
var _all_out_charged: int = 0
var _all_out_was_full: bool = false
var _wave_name: String = ""
var _alive: int = 0
# La squadra di adesso (patti ed evoluzioni compresi): nomi dello stadio
# attuale e livelli dei mostri, dai segnali della Squadra e dei Livelli.
var _names: PackedStringArray = PackedStringArray()
var _levels: PackedInt32Array = PackedInt32Array()
# Com'era la squadra quando il patto ha chiesto chi lasciare (il gioco è
# fermo da lì alla scelta): serve a scrivere chi è uscito.
var _names_at_ask: PackedStringArray = PackedStringArray()
var _levels_at_ask: PackedInt32Array = PackedInt32Array()
# I patti fatti, in ordine: {clock, elite, offer, slot, out, in}. "in" lo
# scrive monster_replaced della Squadra, che può arrivare prima o dopo
# pact_accepted (dipende dall'ordine dei collegamenti).
var _pacts: Array[Dictionary] = []
# Ultimo arrivo per slot non ancora abbinato a un patto: slot -> testo.
var _arrivals: Dictionary = {}
# Le sostituzioni (chiave "slot:frame"): la passiva che cambia in quello slot
# nello stesso frame è quella del nuovo arrivato, non un cambio di passiva.
var _replaced_at: Dictionary = {}


func _ready() -> void:
	_panel.visible = false


func _process(delta: float) -> void:
	if not _running:
		return
	_real_seconds += delta
	if _focus_open:
		_focus_seconds += delta


## Da collegare al segnale focus_changed del sistema Tempo.
func on_focus_changed(active: bool) -> void:
	if not _running or active == _focus_open:
		return
	_focus_open = active
	if active:
		_openings += 1
		_queued_in_this_opening = 0
	elif _queued_in_this_opening > 0:
		_useful_openings += 1


## Da collegare al segnale technique_queued della squadra.
func on_technique_queued(_repeat: int = 0) -> void:
	_queued_in_this_opening += 1


## Da collegare al segnale technique_unqueued della squadra.
func on_technique_unqueued() -> void:
	_queued_in_this_opening = maxi(_queued_in_this_opening - 1, 0)


## Da collegare al segnale technique_launched della squadra.
func on_technique_launched(_slot: int, _technique: TechniqueData, _origin: Vector2, _a: Vector2, _b: Vector2) -> void:
	if _running:
		_launched += 1


## Da collegare al segnale enemies_defeated dell'orda.
func on_enemies_defeated(total: int) -> void:
	_defeated = total


## Da collegare al segnale xp_changed della progressione.
func on_xp_changed(_xp: float, _needed: float, level: int) -> void:
	_level = level


## Da collegare al segnale cards_resolved della progressione: le carte scelte
## e quelle scartate (anche con una rimescolata) finiscono nel registro, con
## il nome del mostro per le carte di un mostro.
func on_cards_resolved(chosen: CardData, discarded: Array[CardData]) -> void:
	if not _running:
		return
	if chosen != null:
		_cards_chosen.append(chosen.log_name())
		_note_move_card(chosen)
	else:
		_rerolls += 1
	for card: CardData in discarded:
		_cards_discarded.append(card.log_name())


# Le carte che toccano le mosse: la mossa nuova, il potenziamento di numeri,
# l'alterazione e la gemma, ognuna nella sua riga del riepilogo.
func _note_move_card(card: CardData) -> void:
	if card.technique == null:
		return
	var who: String = card.monster_name if not card.monster_name.is_empty() else _monster_name(card.monster)
	if card.kind == CardData.Kind.NEW_MOVE:
		_new_move_cards.append("%s (%s, %s)" % [card.technique.display_name, who, _clock(_now())])
	elif card.kind == CardData.Kind.GEM and card.gem != null:
		var second: String = " (%s)" % card.gem.second.display_name if card.gem.second != null else ""
		_gem_cards.append("%s%s su %s (%s, %s)" % [card.gem.display_name, second, card.technique.display_name, who, _clock(_now())])
	elif card.kind == CardData.Kind.UPGRADE:
		if card.alteration != null:
			_alterations_taken.append("%s (%s, %s)" % [card.display_name, who, _clock(_now())])
		else:
			_upgrades_taken.append("%s, volta %d (%s, %s)" % [card.display_name, card.upgrade_times, who, _clock(_now())])
		var key: String = _upgrade_key(card.monster, card.technique)
		_upgrade_counts[key] = int(_upgrade_counts.get(key, 0)) + 1


# La chiave del conto dei potenziamenti della mossa move del mostro slot.
func _upgrade_key(slot: int, move: TechniqueData) -> String:
	var file: TechniqueData = move.source_file() if move != null else null
	return "%d:%s" % [slot, file.resource_path if file != null else ""]


# " (persi N potenziamenti)" se la mossa move del mostro slot ne aveva, e il
# conto si azzera: chi lascia il posto li perde (MOSSE.md, sezione 5).
func _lost_upgrades(slot: int, move: TechniqueData) -> String:
	var key: String = _upgrade_key(slot, move)
	var lost: int = int(_upgrade_counts.get(key, 0))
	_upgrade_counts.erase(key)
	if lost <= 0:
		return ""
	return " (perso 1 potenziamento)" if lost == 1 else " (persi %d potenziamenti)" % lost


## Da collegare al segnale class_chosen della schermata di scelta.
func on_class_chosen(tamer_class: ClassData) -> void:
	_class_name = tamer_class.display_name


## Da collegare al segnale reactions_triggered dell'orda.
func on_reactions_triggered(_reaction: ReactionData, positions: PackedVector2Array, _links: PackedVector2Array, _source: int) -> void:
	if _running:
		_reactions += positions.size()


## Da collegare al segnale all_out_hit del sistema All-Out.
func on_all_out_hit() -> void:
	if _running:
		_all_outs += 1


## Da collegare al segnale squad_chosen della schermata di scelta: la squadra
## finisce nel registro.
func on_squad_chosen(monsters: Array[MonsterData]) -> void:
	_squad_names.clear()
	var elements: PackedStringArray = PackedStringArray()
	for data: MonsterData in monsters:
		_squad_names.append(data.name_at(0))
		for element: TypeData in data.elements():
			if not elements.has(element.display_name):
				elements.append(element.display_name)
	var sorted_names: PackedStringArray = _squad_names.duplicate()
	sorted_names.sort()
	_squad_key = ", ".join(sorted_names)
	_squad_elements = ", ".join(elements)


## Da collegare al segnale start_moves_chosen della schermata di scelta: le
## mosse d'inizio scelte per ogni mostro (un Array[TechniqueData] per mostro,
## nell'ordine della squadra).
func on_start_moves_chosen(moves: Array) -> void:
	_start_moves.clear()
	for list: Array in moves:
		var names: PackedStringArray = PackedStringArray()
		for move: TechniqueData in list:
			names.append(move.display_name)
		_start_moves.append(", ".join(names) if not names.is_empty() else "nessuna")


## Da collegare al segnale passives_changed della squadra: la prima volta sono
## le passive scelte; dopo, ogni passiva cambiata finisce fra i cambi.
func on_passives_changed(passives: Array[PassiveData]) -> void:
	var names: PackedStringArray = PackedStringArray()
	for passive: PassiveData in passives:
		names.append(passive.display_name if passive != null else "nessuna")
	if _passives.is_empty():
		_passives = names
		return
	for k: int in mini(names.size(), _passives.size()):
		if names[k] != _passives[k]:
			_passive_changes.append("%s a %s: %s" % [_monster_name(k), _clock(_now()), names[k]])
			_passive_change_slots.append([k, Engine.get_process_frames()])
	_passives = names


## Da collegare al segnale move_learned del sistema Mosse: una mossa
## imparata in un posto libero, o al posto di un'altra.
func on_move_learned(monster: int, move: TechniqueData, replaced: TechniqueData) -> void:
	if not _running or move == null:
		return
	if replaced == null:
		_moves_learned.append("%s (%s, %s)" % [move.display_name, _monster_name(monster), _clock(_now())])
	else:
		_moves_replaced.append("%s al posto di %s (%s, %s)%s" % [move.display_name, replaced.display_name, _monster_name(monster), _clock(_now()), _lost_upgrades(monster, replaced)])


## Da collegare al segnale move_refused del sistema Mosse.
func on_move_refused(monster: int, move: TechniqueData) -> void:
	if _running and move != null:
		_moves_refused.append("%s (%s, %s)" % [move.display_name, _monster_name(monster), _clock(_now())])


## Da collegare al segnale goal_reached del sistema Mosse: un obiettivo
## raggiunto, con la sua mossa (se non ha ancora un file, non si propone).
func on_goal_reached(monster: int, entry: MoveEntry) -> void:
	if not _running or entry == null:
		return
	var move_name: String = entry.move.display_name if entry.move != null else entry.planned_name
	var missing: String = "" if entry.exists() else "; la mossa non c'è ancora"
	_goals_reached.append("%d %s → %s (%s, %s%s)" % [entry.goal_count, entry.goal_text, move_name, _monster_name(monster), _clock(_now()), missing])


## Da collegare al segnale signature_drop_picked della schermata
## dell'evoluzione: la firma nuova prende il posto di una mossa di catalogo.
func on_signature_drop_picked(monster: int, signature: TechniqueData, dropped: TechniqueData) -> void:
	if _running and signature != null and dropped == signature:
		_moves_replaced.append("%s (firma) non entra, tiene quelle che ha (%s, %s)" % [signature.display_name, _monster_name(monster), _clock(_now())])
	elif _running and signature != null and dropped != null:
		_moves_replaced.append("%s (firma) al posto di %s (%s, %s)%s" % [signature.display_name, dropped.display_name, _monster_name(monster), _clock(_now()), _lost_upgrades(monster, dropped)])


## Da collegare al segnale evolved dell'evoluzione: chi è evoluto, quando
## (tempo della run) e come.
func on_evolved(_monster: int, stage: int, old_name: String, new_name: String, how: String) -> void:
	if _running:
		_evolutions.append("%s → %s (stadio %d) a %s, %s" % [old_name, new_name, stage + 1, _clock(_now()), how])


## Da collegare al segnale run_clock_changed del sistema Run: il tempo della
## run, per scrivere quando succedono le cose.
func on_run_clock_changed(elapsed: float, _duration: float) -> void:
	_run_clock = elapsed


## Da collegare al segnale charge_changed del sistema All-Out: conta quante
## volte la carica è arrivata in cima.
func on_all_out_charge_changed(charge: float, maximum: float, _next_multiplier: float) -> void:
	var full: bool = charge >= maximum
	if full and not _all_out_was_full and _running:
		_all_out_charged += 1
	_all_out_was_full = full


## Da collegare al segnale wave_changed del sistema Run: serve a dire durante
## quale ondata è arrivata la sconfitta.
func on_wave_changed(element: TypeData, _share: float) -> void:
	_wave_name = "di %s" % element.display_name if element != null else "mista"


## Da collegare al segnale enemy_count_changed dell'orda.
func on_enemy_count_changed(count: int) -> void:
	_alive = count


## Da collegare al segnale monster_names_changed della squadra: i nomi
## (stadio attuale) della squadra di adesso.
func on_monster_names_changed(names: PackedStringArray) -> void:
	_names_before = _names
	_names = names.duplicate()


## Da collegare al segnale level_changed dei Livelli dei mostri.
func on_monster_level_changed(monster: int, level: int, _xp: float, _needed: float) -> void:
	if monster < 0:
		return
	if _levels.size() <= monster:
		_levels.resize(monster + 1)
	_levels[monster] = level


## Da collegare al segnale replacement_asked del sistema Patto: il gioco è
## fermo e la squadra è ancora quella di prima; si ricorda com'è.
func on_pact_replacement_asked(_elite_id: int, _kind: EnemyData, _offer: PactOfferData) -> void:
	_names_at_ask = _names.duplicate()
	_levels_at_ask = _levels.duplicate()


## Da collegare al segnale pact_accepted del sistema Patto: un patto fatto
## (élite, offerta, chi esce dalla squadra).
func on_pact_accepted(_elite_id: int, kind: EnemyData, offer: PactOfferData, slot: int) -> void:
	if not _running:
		return
	var stage: StageData = kind.stage_data() if kind != null else null
	var names: PackedStringArray = _names_at_ask if slot < _names_at_ask.size() else _names
	var levels: PackedInt32Array = _levels_at_ask if slot < _levels_at_ask.size() else _levels
	# Nessuno ha chiesto "chi lasci?": c'era posto in riserva.
	var joined: bool = _names_at_ask.is_empty()
	var pact: Dictionary = {
		"clock": _clock(_now()),
		"elite": stage.display_name if stage != null else (kind.display_name if kind != null else "?"),
		"offer": offer.display_name if offer != null else "?",
		"slot": slot,
		"out": "nessuno (in riserva)" if joined else _with_level(names[slot] if slot < names.size() else _monster_name(slot), levels[slot] if slot < levels.size() else 0),
		"in": _arrivals.get(slot, ""),
	}
	_arrivals.erase(slot)
	_pacts.append(pact)
	_names_at_ask = PackedStringArray()
	_levels_at_ask = PackedInt32Array()


## Da collegare al segnale monster_replaced della squadra: chi entra in
## squadra col patto (nome, livello, passiva).
func on_monster_replaced(monster: int, data: MonsterData, level: int, passive: PassiveData) -> void:
	_replaced_at["%d:%d" % [monster, Engine.get_process_frames()]] = true
	# Il mostro che esce si porta via i suoi potenziamenti.
	for key: String in _upgrade_counts.keys():
		if key.begins_with("%d:" % monster):
			_upgrade_counts.erase(key)
	var arrival: String = _with_level(data.name_at(0) if data != null else "?", level)
	if passive != null:
		arrival += ", passiva %s" % passive.display_name
	# Se il patto è già scritto (pact_accepted arrivato prima), si completa.
	for k: int in range(_pacts.size() - 1, -1, -1):
		if _pacts[k]["slot"] == monster and _pacts[k]["in"] == "":
			_pacts[k]["in"] = arrival
			return
	_arrivals[monster] = arrival


## Da collegare al segnale tamer_saved della squadra: la medusa immortale ha
## salvato il domatore ed è tornata allo stadio stage (polipo); ricresce con
## regrowth volte le condizioni dell'evoluzione.
func on_tamer_saved(monster: int, stage: int, regrowth: float) -> void:
	if not _running:
		return
	var now_name: String = _monster_name(monster)
	var was: String = _names_before[monster] if monster < _names_before.size() and _names_before[monster] != now_name else now_name
	_saves.append("%s salva il domatore a %s e torna %s (stadio %d), ricresce con il %d%% delle condizioni" % [was, _clock(_now()), now_name, stage + 1, roundi(regrowth * 100.0)])


## Da collegare al segnale run_ended del sistema Run.
## Vita dei mostri (V5): la run è finita perché tutti i mostri erano a terra.
var _squad_down: bool = false


## Da collegare al segnale all_knocked_out di MonsterHealth.
func on_all_monsters_knocked_out() -> void:
	_squad_down = true


func on_run_ended(survived: bool, elapsed: float) -> void:
	if not _running:
		return
	# Un Focus ancora aperto alla fine conta, se dentro c'era almeno una tecnica.
	if _focus_open and _queued_in_this_opening > 0:
		_useful_openings += 1
	_running = false
	var report: String = _build_report(survived, elapsed)
	_text.text = report + ("\n\nR: nuova run con la stessa squadra\nC: cambia squadra" if not _squad_names.is_empty() else "\n\nR: nuova run")
	_text.add_theme_color_override(&"font_color", Color(0.6, 1.0, 0.6) if survived else Color(1.0, 0.65, 0.5))
	if not on_screen:
		pass
	elif survived or _squad_down or fall_seconds <= 0.0:
		_panel.visible = true
	else:
		get_tree().create_timer(fall_seconds).timeout.connect(_panel.show)
	print(report)
	_save(report)


## Da collegare al segnale boss_requested della partita: il tempo è scaduto e
## si va al duello col boss. Il riepilogo della partita si salva adesso;
## l'esito del duello lo aggiunge la scena del duello (save_duel_result).
func on_boss_requested(elapsed: float) -> void:
	if not _running:
		return
	if _focus_open and _queued_in_this_opening > 0:
		_useful_openings += 1
	_running = false
	var report: String = boss_report(elapsed)
	print(report)
	_save(report)


## Il riepilogo della partita quando si arriva al boss: non è ancora una
## vittoria (la decide il duello) e non tocca il conto del gate.
func boss_report(elapsed: float) -> String:
	return _build_report(true, elapsed, false, "Esito: ARRIVATO AL BOSS a %s di gioco: comincia il duello" % _clock(elapsed))


## La riga del registro con l'esito del duello col boss. finished falso = il
## giocatore ha lasciato il duello prima della fine (R o Esc).
static func duel_line(won: bool, rounds: int, finished: bool = true) -> String:
	var outcome: String = "lasciato"
	if finished:
		outcome = "vinto" if won else "perso"
	return "DUELLO COL BOSS: %s al giro %d" % [outcome, rounds]


## Aggiunge al registro l'esito del duello col boss.
static func save_duel_result(won: bool, rounds: int, finished: bool = true) -> void:
	var line: String = duel_line(won, rounds, finished)
	print(line)
	DirAccess.make_dir_recursive_absolute(LOG_FOLDER)
	var file: FileAccess = FileAccess.open(LOG_FILE, FileAccess.READ_WRITE if FileAccess.file_exists(LOG_FILE) else FileAccess.WRITE)
	if file == null:
		return
	file.seek_end()
	file.store_string(line + "\n\n")
	file.close()


## Il riepilogo della run fin qui, senza chiuderla e senza salvarlo né
## toccare il conto del gate: per la partita automatica, che si ferma prima
## della fine della run (--seconds).
func report_so_far() -> String:
	return _build_report(false, _now(), false)


func _build_report(survived: bool, elapsed: float, finished: bool = true, outcome: String = "") -> String:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("=== Run del %s ===" % Time.get_datetime_string_from_system(false, true))
	if not outcome.is_empty():
		lines.append(outcome)
	elif not finished:
		lines.append("Esito: run ancora in corso a %s di gioco (riepilogo fin qui)" % _clock(elapsed))
	elif survived:
		lines.append("Esito: VITTORIA, sopravvissuto fino a %s di gioco" % _clock(elapsed))
	else:
		lines.append("Esito: SCONFITTA a %s di gioco (minuto %d)" % [_clock(elapsed), int(elapsed) / 60 + 1])
		var cause: String = ("Causa: tutta la squadra a terra con %d nemici vivi" if _squad_down else "Causa: domatore a 0 HP con %d nemici vivi") % _alive
		if _wave_name != "":
			cause += ", durante l'ondata %s" % _wave_name
		lines.append(cause)
	if not _squad_names.is_empty():
		lines.append("Squadra scelta: %s  [%s]" % [", ".join(_squad_names), _squad_elements])
	if not _squad_names.is_empty() or not _names.is_empty():
		lines.append("Squadra finale: %s" % _final_squad())
	if _pacts.is_empty():
		lines.append("Patti: nessuno")
	else:
		lines.append("Patti: %d" % _pacts.size())
		for pact: Dictionary in _pacts:
			lines.append("  - %s: %s, %s; esce %s, entra %s" % [pact["clock"], pact["elite"], pact["offer"], pact["out"], pact["in"] if pact["in"] != "" else "?"])
	if not _passives.is_empty():
		var chosen: PackedStringArray = PackedStringArray()
		for k: int in _passives.size():
			chosen.append("%s (%s)" % [_passives[k], _monster_name(k)])
		lines.append("Passive: %s" % ", ".join(chosen))
		var changes: PackedStringArray = _real_passive_changes()
		if not changes.is_empty():
			lines.append("Passive cambiate: %s" % ", ".join(changes))
	if not _start_moves.is_empty():
		var picked: PackedStringArray = PackedStringArray()
		for k: int in _start_moves.size():
			picked.append("%s (%s)" % [_start_moves[k], _squad_names[k] if k < _squad_names.size() else "mostro %d" % (k + 1)])
		lines.append("Mosse d'inizio: %s" % "; ".join(picked))
	if not _moves_learned.is_empty() or not _moves_replaced.is_empty() or not _moves_refused.is_empty():
		lines.append("Mosse imparate: %s" % ("; ".join(_moves_learned) if not _moves_learned.is_empty() else "nessuna"))
		lines.append("Mosse sostituite: %s" % ("; ".join(_moves_replaced) if not _moves_replaced.is_empty() else "nessuna"))
		lines.append("Mosse rifiutate: %s" % ("; ".join(_moves_refused) if not _moves_refused.is_empty() else "nessuna"))
	if not _new_move_cards.is_empty():
		lines.append("Mosse nuove da carta: %s" % "; ".join(_new_move_cards))
	if not _gem_cards.is_empty():
		lines.append("Gemme prese: %s" % "; ".join(_gem_cards))
	if not _goals_reached.is_empty():
		lines.append("Obiettivi raggiunti: %s" % "; ".join(_goals_reached))
	if not _upgrades_taken.is_empty() or not _alterations_taken.is_empty():
		lines.append("Potenziamenti presi: %s" % ("; ".join(_upgrades_taken) if not _upgrades_taken.is_empty() else "nessuno"))
		lines.append("Alterazioni prese: %s" % ("; ".join(_alterations_taken) if not _alterations_taken.is_empty() else "nessuna"))
	if not _saves.is_empty():
		lines.append("Salvataggi della medusa: %s" % "; ".join(_saves))
	if not _evolutions.is_empty():
		lines.append("Evoluzioni: %s" % "; ".join(_evolutions))
	if _class_name != "":
		lines.append("Classe: %s" % _class_name)
	lines.append("Durata reale: %s" % _clock(_real_seconds))
	lines.append("Focus aperto %d volte, di cui %d con almeno una tecnica" % [_openings, _useful_openings])
	if _useful_openings > 0:
		var every: float = _real_seconds / _useful_openings
		var verdict: String = "nel bersaglio del gate"
		if every < GATE_MIN_SECONDS:
			verdict = "più spesso del bersaglio del gate"
		elif every > GATE_MAX_SECONDS:
			verdict = "più di rado del bersaglio del gate"
		lines.append("Focus usato in media ogni %.0f s reali: %s (%d-%d s)" % [every, verdict, int(GATE_MIN_SECONDS), int(GATE_MAX_SECONDS)])
	else:
		lines.append("Focus mai usato per lanciare una tecnica (il gate chiede ogni %d-%d s)" % [int(GATE_MIN_SECONDS), int(GATE_MAX_SECONDS)])
	var share: float = 100.0 * _focus_seconds / maxf(_real_seconds, 0.001)
	var per_minute: float = _openings / maxf(_real_seconds / 60.0, 0.001)
	lines.append("Tempo con il Focus aperto: %.0f%% della run, %.1f aperture al minuto" % [share, per_minute])
	lines.append("Tecniche lanciate (dalla coda del Focus): %d" % _launched)
	lines.append("All-Out: caricato %d volte, lanciato %d" % [_all_out_charged, _all_outs])
	if _level > 0:
		lines.append("Livello raggiunto: %d, rimescolate usate: %d" % [_level, _rerolls])
		lines.append("Carte scelte: %s" % (", ".join(_cards_chosen) if not _cards_chosen.is_empty() else "nessuna"))
		lines.append("Carte scartate: %s" % (", ".join(_cards_discarded) if not _cards_discarded.is_empty() else "nessuna"))
	lines.append("Nemici che hanno fatto una reazione: %d" % _reactions)
	lines.append("Nemici sconfitti: %d" % _defeated)
	if finished and counts_for_gate and _class_name != "" and _squad_key != "":
		lines.append_array(_gate_lines(survived))
	return "\n".join(lines)


# Il conto delle vittorie per il gate della fase 2, tenuto in un file tra una
# run e l'altra: ogni vittoria è una coppia [squadra, classe]. Il gate è
# superato quando ci sono due vittorie con squadre diverse e classi diverse.
func _gate_lines(survived: bool) -> PackedStringArray:
	var record: ConfigFile = ConfigFile.new()
	record.load(GATE_FILE)  # se il file non c'è ancora si parte da zero
	var changed: bool = false
	for old: String in OLD_GATE_SECTIONS:
		if record.has_section(old):
			record.erase_section(old)
			changed = true
	var wins: Array = []
	var stored: Variant = record.get_value(GATE_SECTION, GATE_KEY, [])
	if stored is Array:
		for entry: Variant in stored:
			# Voci scritte male o di un formato diverso: si saltano.
			if (entry is Array or entry is PackedStringArray) and entry.size() == 2:
				wins.append([str(entry[0]), str(entry[1])])
	if survived:
		var win: Array = [_squad_key, _class_name]
		if not wins.has(win):
			wins.append(win)
			record.set_value(GATE_SECTION, GATE_KEY, wins)
			changed = true
	if changed:
		DirAccess.make_dir_recursive_absolute(LOG_FOLDER)
		record.save(GATE_FILE)
	var lines: PackedStringArray = PackedStringArray()
	if wins.is_empty():
		lines.append("Gate della fase 2: ancora nessuna vittoria")
	else:
		lines.append("Gate della fase 2, vittorie finora:")
		for win: Array in wins:
			lines.append("  - %s  con la classe %s" % [win[0], win[1]])
	var pair: Array = _gate_pair(wins)
	if pair.is_empty():
		lines.append("Gate della fase 2: non ancora superato (servono due vittorie con squadre diverse e classi diverse)")
	else:
		lines.append("Gate della fase 2: SUPERATO (%s con %s; %s con %s)" % [pair[0][0], pair[0][1], pair[1][0], pair[1][1]])
	return lines


# Due vittorie con squadra diversa e classe diversa, se ci sono (vuoto se no).
func _gate_pair(wins: Array) -> Array:
	for i: int in wins.size():
		for j: int in range(i + 1, wins.size()):
			if wins[i][0] != wins[j][0] and wins[i][1] != wins[j][1]:
				return [wins[i], wins[j]]
	return []


# La squadra alla fine della run: nome dello stadio attuale e livello di ogni
# mostro (se i segnali non sono collegati, quella scelta).
func _final_squad() -> String:
	if _names.is_empty():
		return ", ".join(_squad_names)
	var members: PackedStringArray = PackedStringArray()
	for k: int in _names.size():
		members.append(_with_level(_names[k], _levels[k] if k < _levels.size() else 0))
	return ", ".join(members)


func _with_level(monster_name: String, level: int) -> String:
	return "%s Liv. %d" % [monster_name, level] if level > 0 else monster_name


# I cambi di passiva, senza quelli dei mostri entrati col patto (la passiva
# del nuovo arrivato è già nella riga del patto).
func _real_passive_changes() -> PackedStringArray:
	var kept: PackedStringArray = PackedStringArray()
	for k: int in _passive_changes.size():
		if _replaced_at.has("%d:%d" % _passive_change_slots[k]):
			continue
		kept.append(_passive_changes[k])
	return kept


# Adesso: il tempo della run se si sa, altrimenti i secondi reali.
func _now() -> float:
	return _run_clock if _run_clock >= 0.0 else _real_seconds


func _clock(seconds: float) -> String:
	var whole: int = int(seconds)
	return "%d:%02d" % [whole / 60, whole % 60]


# Il nome del mostro k della squadra (quello di adesso, se la squadra lo ha
# detto; se no quello scelto, stadio 1), o il suo numero se non si sa.
func _monster_name(k: int) -> String:
	if k < _names.size():
		return _names[k]
	return _squad_names[k] if k < _squad_names.size() else "mostro %d" % (k + 1)


# Aggiunge il riepilogo in fondo al file del registro, così le run si accumulano.
func _save(report: String) -> void:
	DirAccess.make_dir_recursive_absolute(LOG_FOLDER)
	var file: FileAccess = FileAccess.open(LOG_FILE, FileAccess.READ_WRITE if FileAccess.file_exists(LOG_FILE) else FileAccess.WRITE)
	if file == null:
		push_warning("Registro di playtest: non riesco a scrivere il file %s" % LOG_FILE)
		return
	file.seek_end()
	file.store_string(report + "\n\n")
	file.close()
	print("Registro salvato in: ", ProjectSettings.globalize_path(LOG_FILE))
