extends Node
## Prova della schermata della mossa da imparare rifatta (schermate di scelta,
## passo P2 del piano in docs/DIARIO.md). Solo la schermata: la prova le dà
## gli stessi messaggi che le arrivano in partita (la tartaruga con due firme
## e due mosse di catalogo, una potenziata due volte) e controlla fascia,
## scheda della mossa nuova, lista delle mosse che ha coi numeri, pulsanti,
## schede della pagina Sostituisci, carte perse, tasti, clic ed Esc. Il resto
## (quando si apre, cosa succede dopo la scelta) lo provano test_learn_moves
## e test_cards. Scena: scenes/tests/test_learn_screen.tscn.
## Opzioni dopo "--": --quit-at-end; --pose=1 (la proposta) e --pose=2
## (quale mossa lascia il posto), ferme, per le fotografie.

const TURTLE: int = 1

@onready var _screen: LearnMoveScreen = $LearnMoveScreen

var _data: MonsterData
var _moves: Array[TechniqueData] = []
var _signatures: PackedByteArray = PackedByteArray()
var _new_move: TechniqueData
var _learned: int = 0
var _refused: int = 0
var _bad: int = 0
var _replaced: Array[TechniqueData] = []
var _checks: int = 0
var _failed: int = 0


func _ready() -> void:
	var pose: int = 0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pose="):
			pose = int(arg.trim_prefix("--pose="))
	_screen.learn_chosen.connect(func() -> void: _learned += 1)
	_screen.refuse_chosen.connect(func() -> void: _refused += 1)
	_screen.choice_refused.connect(func() -> void: _bad += 1)
	_screen.replace_chosen.connect(func(move: TechniqueData) -> void: _replaced.append(move))
	_data = load("res://data/monsters/tartaruga_cyborg.tres") as MonsterData
	_moves = _data.signature_moves_at(0).duplicate()
	for move: TechniqueData in _data.first_start_moves(2):
		_moves.append(move)
	for move: TechniqueData in _moves:
		_signatures.append(1 if _data.is_signature(move) else 0)
	_new_move = load("res://data/moves/body/chomp.tres") as TechniqueData
	# La squadra dice le mosse in campo e i loro potenziamenti: l'ultima mossa
	# della tartaruga ha preso due volte il danno e una la ricarica.
	var owners: Array[MonsterData] = []
	var slots: PackedInt32Array = PackedInt32Array()
	var upgrades: Array = []
	for k: int in _moves.size():
		owners.append(_data)
		slots.append(TURTLE)
		upgrades.append({})
	upgrades[_moves.size() - 1] = {&"damage": 2, &"cooldown": 1}
	_screen.on_techniques_ready(_moves, owners, slots)
	_screen.on_technique_upgrades_changed(upgrades)
	await _frames(2)
	print("Prova della schermata della mossa da imparare")
	if pose > 0:
		_screen.on_level_up_changed(true)
		_offer(0, 1)
		if pose == 2:
			_screen.on_replace_offered()
		return
	await _check_offer()
	await _check_replace()
	print("Schermata della mossa: %s (%d controlli%s)." % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON TORNA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("  %s %s" % ["ok" if ok else "NO", what])


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _settle() -> void:
	await get_tree().create_timer(LearnMoveScreen.ACCEPT_DELAY + 0.1).timeout


func _offer(free_slots: int, left: int) -> void:
	var moves: Array[TechniqueData] = _moves.slice(0, _moves.size() - free_slots)
	_screen.on_move_offered(TURTLE, _data, 0, _new_move, moves, _signatures.slice(0, moves.size()), free_slots, left)


func _press_key(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _click(at: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_viewport().push_input(motion, true)
	await _frames(1)
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
		get_viewport().push_input(click, true)
		await _frames(2)


func _fits(card: ChoiceCard) -> bool:
	for text: Array in card.measured_texts():
		if float(text[2]) > float(text[3]) + 0.5:
			return false
	return true


# La frase "Nel duello" di tutte le mosse del gioco sta nel suo riquadro in
# fondo alla scheda, anche la più lunga (alla grandezza più piccola).
func _check_duel_lines() -> void:
	var font: Font = ElectricUi.small_font()
	var room: Vector2 = ChoiceCard.DUEL_RECT.size
	var count: int = 0
	var longest: String = ""
	var too_long: PackedStringArray = PackedStringArray()
	var smallest_sentence: int = 17
	var folders: Array[String] = ["res://data/moves"]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for sub: String in DirAccess.get_directories_at(folder):
			folders.append(folder.path_join(sub))
		for file: String in DirAccess.get_files_at(folder):
			if not file.ends_with(".tres"):
				continue
			var move: TechniqueData = load(folder.path_join(file)) as TechniqueData
			if move == null:
				continue
			var line: String = TechniqueInfo.duel_line(move)
			if line == "":
				continue
			count += 1
			if line.length() > longest.length():
				longest = line
			var text_size: int = ChoiceCard.block_size(font, line, room, 16, 11)
			if font.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, room.x, text_size).y > room.y + 0.5:
				too_long.append(move.display_name)
			# Anche la frase di cosa fa in partita, nel riquadro sopra.
			var sentence: String = ChoiceFacts.without_numbers(TechniqueInfo.describe(move, move.type))
			var sentence_room: Vector2 = ChoiceCard.DUEL_SENTENCE_RECT.size
			var sentence_size: int = ChoiceCard.block_size(font, sentence, sentence_room, 17, 11)
			smallest_sentence = mini(smallest_sentence, sentence_size)
			if font.get_multiline_string_size(sentence, HORIZONTAL_ALIGNMENT_LEFT, sentence_room.x, sentence_size).y > sentence_room.y + 0.5:
				too_long.append("%s (frase)" % move.display_name)
	_check(count > 0 and too_long.is_empty(), "le frasi del duello di %d mosse stanno nella scheda (la più lunga a grandezza %d: \"%s\"; la frase della partita più piccola a grandezza %d)%s" % [count, ChoiceCard.block_size(font, longest, room, 16, 11), longest, smallest_sentence, "" if too_long.is_empty() else " NON CI STANNO: " + ", ".join(too_long)])
	_check(ChoiceFacts.without_numbers("Danno 12 · 4 al secondo · brucia · ricarica 7 s") == "4 al secondo · brucia" and ChoiceFacts.without_numbers("Danno x2 · ricarica breve") == "Danno x2 · ricarica breve", "la frase perde solo \"Danno N\" e \"ricarica N s\", che stanno già nelle righe")


func _check_offer() -> void:
	# Con un posto libero.
	_offer(1, 1)
	await _frames(2)
	var band: ChoiceBand = _screen.get("_band")
	var name_text: String = _data.name_at(0)
	_check(_screen.shown_page() == "proposta" and _screen.shown_title() == "%s può imparare Chomp" % name_text and band.shown_text() == ("%s può imparare Chomp" % name_text).to_upper(), "la fascia dice \"%s\"" % band.shown_text())
	var holder: Control = _screen.get("_new_card_holder")
	var card: ChoiceCard = holder.get_child(holder.get_child_count() - 1) as ChoiceCard
	_check(card.facts.tag.begins_with("MOSSA NUOVA · ") and card.facts.title == "Chomp" and card.facts.rows.size() == 2 and card.facts.rows[0][0] == "DANNO" and card.facts.rows[1][2].ends_with(" s") and _fits(card),
			"la scheda della mossa nuova: %s" % card.facts.summary())
	_check(card.facts.pips_have == 3 and card.facts.pips_gain == 1 and card.facts.pips_max == 4, "posti: 3 presi, 1 che si riempie, 4 in tutto")
	var chomp: TechniqueData = load("res://data/moves/body/chomp.tres") as TechniqueData
	_check(card.facts.duel == TechniqueInfo.duel_line(chomp) and card.facts.duel.begins_with("Nel duello: "), "in fondo alla scheda la frase del duello: %s" % card.facts.duel)
	_check_duel_lines()
	var lines: PackedStringArray = _screen.owned_lines()
	_check(lines.size() == 3 and lines[0].begins_with("◆ ") and lines[0].contains("RICARICA") and not lines[2].begins_with("◆"), "le mosse che ha, coi numeri e il rombo sulle firme: %s" % " / ".join(lines))
	_check(_screen.shown_choices() == [true, true, true] and _screen.shown_details().contains("1 posto libero") and _screen.shown_details().contains("ancora 1 mossa"), "Impara, Sostituisci e Rifiuta si possono scegliere; i testi di prima ci sono ancora")
	# Prima del ritardo un tasto non sceglie.
	await _press_key(KEY_1)
	_check(_learned == 0, "un tasto premuto subito non sceglie")
	await _settle()
	await _press_key(KEY_1)
	_check(_learned == 1, "tasto 1: Impara")
	await _click(_screen.click_point(2))
	_check(_refused == 1, "clic su Rifiuta")
	# Coi posti pieni Impara è spento.
	_offer(0, 0)
	await _settle()
	_check(_screen.shown_choices() == [false, true, true] and _screen.shown_details().contains("posti pieni"), "coi posti pieni Impara è spento")
	await _press_key(KEY_1)
	_check(_learned == 1 and _bad == 1, "tasto 1 coi posti pieni: rifiutato, col suo segnale")
	# Sopra le carte il fondo lascia vedere la striscia dei mostri; altrimenti è pieno.
	_check(not bool(_screen.get("_over_cards")), "sopra una schermata qualunque il fondo è pieno")
	_screen.on_level_up_changed(true)
	_check(bool(_screen.get("_over_cards")), "sopra le carte il fondo si ferma sopra la striscia dei mostri")
	_screen.on_level_up_changed(false)


func _check_replace() -> void:
	await _press_key(KEY_2)
	await _frames(2)
	var band: ChoiceBand = _screen.get("_band")
	_check(_screen.shown_page() == "sostituisci" and band.shown_text() == "QUALE MOSSA LASCIA IL POSTO A CHOMP?", "tasto 2: la fascia dice \"%s\"" % band.shown_text())
	var cards: PackedStringArray = _screen.shown_move_cards()
	var buttons: Array = _screen.get("_move_buttons")
	var ok: bool = cards.size() == 4
	for k: int in cards.size():
		var signature: bool = _signatures[k] == 1
		ok = ok and cards[k].contains(_moves[k].display_name) and cards[k].contains("non si toglie") == signature and cards[k].begins_with("◆ ") == signature
		ok = ok and (buttons[k] as ChoiceCard).enabled == (not signature) and _fits(buttons[k]) and cards[k].contains("CARTE PERSE") == (not signature)
	_check(ok, "una scheda per mossa: le firme grigie col rombo e \"non si toglie\", le altre con le carte perse")
	print("    %s" % " / ".join(cards))
	var last: int = _moves.size() - 1
	_check(_screen.lost_cards(last) == 3 and _screen.lost_cards(last - 1) == 0 and cards[last].contains("CARTE PERSE 3"), "la mossa potenziata tre volte dice che si perdono 3 carte")
	# I numeri contano i potenziamenti: danno +40%, ricarica -12%.
	var move: TechniqueData = _moves[last]
	var rows: Array[PackedStringArray] = (buttons[last] as ChoiceCard).facts.rows
	var damage: float = move.damage if move.damage > 0.0 else move.damage_per_second
	_check(rows[0][2] == ChoiceFacts.number(damage * 1.4) and rows[1][2] == "%s s" % ChoiceFacts.number(move.cooldown * 0.88), "i suoi numeri contano i potenziamenti (%s %s, %s %s)" % [rows[0][0], rows[0][2], rows[1][0], rows[1][2]])
	_check(_screen.replaceable_positions() == PackedInt32Array([2, 3]), "si possono togliere solo le due mosse di catalogo")
	_check((buttons[last] as ChoiceCard).facts.duel == TechniqueInfo.duel_line(move) and cards[last].contains("Nel duello: ") == (TechniqueInfo.duel_line(move) != ""), "ogni scheda ha la frase del duello della sua mossa")
	await _settle()
	# Una firma non si sceglie, né col tasto né col clic.
	await _press_key(KEY_1)
	await _click(_screen.click_point(1))
	_check(_replaced.is_empty() and _bad == 3, "una firma non si toglie: tasto e clic rifiutati")
	# Esc torna alla proposta.
	await _press_key(KEY_ESCAPE)
	_check(_screen.shown_page() == "proposta" and band.shown_text().ends_with("CHOMP"), "Esc torna alla proposta")
	await _settle()
	await _press_key(KEY_2)
	await _settle()
	await _click(_screen.click_point(-1))
	_check(_screen.shown_page() == "proposta", "anche il pulsante Indietro")
	await _settle()
	await _press_key(KEY_2)
	await _settle()
	await _click(_screen.click_point(3))
	_check(_replaced.size() == 1 and _replaced[0] == _moves[3], "clic sulla quarta scheda: lascia il posto %s" % _moves[3].display_name)
	_screen.on_learning_changed(false)
	_check(_screen.shown_page() == "" and not (_screen.get("_screen") as Control).visible, "finita la proposta la schermata si chiude")
