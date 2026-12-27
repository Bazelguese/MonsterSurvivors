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
const LINKS: LinksConfig = preload("res://data/config/links.tres")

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
	await _check_links()
	await _check_gem_numbers()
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
	# Lo stesso nelle fasce basse della pagina "quale mossa lasci".
	var probe: ChoiceRibbon = ChoiceRibbon.new()
	probe.ribbon_width = LearnMoveScreen.SLOT_WIDTH
	probe.compact = true
	var probe_facts: ChoiceFacts = ChoiceFacts.new()
	probe_facts.title = "Prova"
	probe_facts.add_row("DANNO", "", "1")
	probe_facts.duel = longest
	probe.setup("1", Color.WHITE, null, probe_facts)
	var tight: PackedStringArray = PackedStringArray()
	for path: String in _move_paths():
		var move: TechniqueData = load(path) as TechniqueData
		if move == null:
			continue
		for pair: Array in [[TechniqueInfo.duel_line(move), probe.duel_rect().size, 16, 11], [ChoiceFacts.without_numbers(TechniqueInfo.describe(move, move.type)), probe.lines_rect().size, 18, 13]]:
			if pair[0] == "":
				continue
			var text_size: int = ChoiceCard.block_size(font, pair[0], pair[1], pair[2], pair[3])
			if font.get_multiline_string_size(pair[0], HORIZONTAL_ALIGNMENT_LEFT, (pair[1] as Vector2).x, text_size).y > (pair[1] as Vector2).y + 0.5:
				tight.append(move.display_name)
	probe.free()
	_check(tight.is_empty(), "le frasi di tutte le mosse stanno anche nelle fasce basse%s" % ("" if tight.is_empty() else " NON CI STANNO: " + ", ".join(tight)))
	_check(ChoiceFacts.without_numbers("Danno 12 · 4 al secondo · brucia · ricarica 7 s") == "4 al secondo · brucia" and ChoiceFacts.without_numbers("Danno x2 · ricarica breve") == "Danno x2 · ricarica breve", "la frase perde solo \"Danno N\" e \"ricarica N s\", che stanno già nelle righe")


# Tutti i file delle mosse del gioco.
func _move_paths() -> PackedStringArray:
	var paths: PackedStringArray = PackedStringArray()
	var folders: Array[String] = ["res://data/moves"]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for sub: String in DirAccess.get_directories_at(folder):
			folders.append(folder.path_join(sub))
		for file: String in DirAccess.get_files_at(folder):
			if file.ends_with(".tres"):
				paths.append(folder.path_join(file))
	return paths


func _check_offer() -> void:
	# Con un posto libero.
	_offer(1, 1)
	await _frames(2)
	var name_text: String = _data.name_at(0)
	_check(_screen.shown_page() == "proposta" and _screen.shown_title() == "%s può imparare Chomp" % name_text and _screen.header_title() == "Mossa nuova" and _screen.header_hint().begins_with("%s può imparare Chomp" % name_text), "in alto: \"%s\", e sotto \"%s\"" % [_screen.header_title(), _screen.header_hint()])
	var poster: ChoicePoster = _screen.poster()
	_check(poster.shown_name() == name_text and poster.shown_picture() == _data.sprite_at(0) and poster.shown_info().ends_with("posti 3 di 4") and poster.shown_detail().begins_with("Chomp: "), "il poster: %s, \"%s\", e la frase intera della mossa" % [poster.shown_name(), poster.shown_info()])
	var card: ChoiceRibbon = _screen.new_move_ribbon()
	_check(card != null and card.lit and is_equal_approx(card.size.x, LearnMoveScreen.NEW_RIBBON_WIDTH) and card.get_global_rect().end.x <= get_viewport().get_visible_rect().size.x, "la mossa nuova è una fascia accesa, dentro lo schermo")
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
	var poster: ChoicePoster = _screen.poster()
	_check(_screen.shown_page() == "sostituisci" and _screen.header_title() == "Quale mossa lascia il posto a Chomp?" and _screen.header_hint().begins_with("Entra Chomp · danno ") and poster.shown_detail() == LearnMoveScreen.WARNING_TEXT, "tasto 2: in alto \"%s\", sotto \"%s\"" % [_screen.header_title(), _screen.header_hint()])
	var cards: PackedStringArray = _screen.shown_move_cards()
	var buttons: Array = _screen.get("_move_buttons")
	var ok: bool = cards.size() == 4
	for k: int in cards.size():
		var signature: bool = _signatures[k] == 1
		ok = ok and cards[k].contains(_moves[k].display_name) and cards[k].contains("Lascia il posto") and cards[k].begins_with("◆ ") == signature
		ok = ok and (buttons[k] as ChoiceCard).enabled and _fits(buttons[k]) and cards[k].contains("CARTE PERSE")
	_check(ok, "una fascia per mossa, le firme col rombo: con due firme può andarsene anche una di loro")
	var view: Vector2 = get_viewport().get_visible_rect().size
	var placed: bool = true
	for k: int in buttons.size():
		var ribbon: ChoiceRibbon = buttons[k]
		placed = placed and ribbon.compact and ribbon.get_global_rect().end.x <= view.x and ribbon.get_global_rect().end.y <= view.y - LearnMoveScreen.BACK_ENDS_ABOVE
		if k > 0:
			placed = placed and ribbon.position.y >= (buttons[k - 1] as ChoiceRibbon).position.y + (buttons[k - 1] as ChoiceRibbon).size.y and ribbon.position.x > (buttons[k - 1] as ChoiceRibbon).position.x
	_check(placed, "le quattro fasce basse stanno una sotto l'altra, a scalare, dentro lo schermo e sopra la striscia dei mostri (l'ultima finisce a %s, schermo %s)" % [(buttons[buttons.size() - 1] as ChoiceRibbon).get_global_rect().end, view])
	print("    %s" % " / ".join(cards))
	var last: int = _moves.size() - 1
	_check(_screen.lost_cards(last) == 3 and _screen.lost_cards(last - 1) == 0 and cards[last].contains("CARTE PERSE 3"), "la mossa potenziata tre volte dice che si perdono 3 carte")
	# I numeri contano i potenziamenti: danno +40%, ricarica -12%.
	var move: TechniqueData = _moves[last]
	var rows: Array[PackedStringArray] = (buttons[last] as ChoiceCard).facts.rows
	var damage: float = move.damage if move.damage > 0.0 else move.damage_per_second
	_check(rows[0][2] == ChoiceFacts.number(damage * 1.4) and rows[1][2] == "%s s" % ChoiceFacts.number(move.cooldown * 0.88), "i suoi numeri contano i potenziamenti (%s %s, %s %s)" % [rows[0][0], rows[0][2], rows[1][0], rows[1][2]])
	_check(_screen.replaceable_positions() == PackedInt32Array([0, 1, 2, 3]), "si può togliere ognuna delle quattro")
	_check((buttons[last] as ChoiceCard).facts.duel == TechniqueInfo.duel_line(move) and cards[last].contains("Nel duello: ") == (TechniqueInfo.duel_line(move) != ""), "ogni scheda ha la frase del duello della sua mossa")
	await _settle()
	# L'ultima firma rimasta non si sceglie, né col tasto né col clic.
	_screen._signatures = PackedByteArray([0, 1, 0, 0])
	_screen._moves[0] = _moves[2]
	_check(_screen.replaceable_positions() == PackedInt32Array([0, 2, 3]), "con una firma sola, quella non può lasciare il posto")
	await _press_key(KEY_2)
	await _click(_screen.click_point(1))
	_check(_replaced.is_empty() and _bad == 3, "l'ultima firma non si toglie: tasto e clic rifiutati")
	# Esc torna alla proposta.
	await _press_key(KEY_ESCAPE)
	_check(_screen.shown_page() == "proposta" and _screen.header_title() == "Mossa nuova", "Esc torna alla proposta")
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


# Coi colpi legati il carattere si legge sulla mossa nuova e su quelle che ha,
# la gemma che si perde è scritta; senza, i testi sono quelli di prima.
func _check_links() -> void:
	_offer(0, 0)
	await _frames(2)
	var card: ChoiceRibbon = _screen.new_move_ribbon()
	var off: bool = card.facts.duel == TechniqueInfo.duel_line(_new_move)
	_screen.links_config = LINKS
	var gems: Array[MoveGemData] = []
	gems.resize(_moves.size())
	gems[_moves.size() - 1] = _double(LINKS.characters[0])
	_screen.on_technique_gems_changed(gems)
	_offer(0, 0)
	await _frames(2)
	card = _screen.new_move_ribbon()
	_check(off and card.facts.duel == TechniqueInfo.notes(_new_move) and card.facts.duel.begins_with("%s · %s · " % [TechniqueInfo.trains_line(_new_move), _new_move.character.display_name]) and _fits(card), "mossa nuova: senza colpi legati i testi di prima, coi colpi legati il carattere sopra la frase del duello (%s)" % card.facts.duel)
	await _settle()
	await _press_key(KEY_2)
	await _frames(2)
	var buttons: Array = _screen.get("_move_buttons")
	var view: Vector2 = get_viewport().get_visible_rect().size
	var ok: bool = buttons.size() == 4
	for k: int in buttons.size():
		var ribbon: ChoiceRibbon = buttons[k]
		ok = ok and ribbon.facts.duel == TechniqueInfo.notes(_moves[k]) and ribbon.facts.duel.contains(_moves[k].character.display_name) and _fits(ribbon) and ribbon.rows_fit()
	ok = ok and (buttons[3] as ChoiceRibbon).get_global_rect().end.y <= view.y - LearnMoveScreen.BACK_ENDS_ABOVE
	var lost: Array = (buttons[3] as ChoiceRibbon).facts.rows.filter(func(row: PackedStringArray) -> bool: return row[0] == "GEMMA PERSA")
	ok = ok and lost.size() == 1 and lost[0][2] == "Doppia natura" and not (buttons[2] as ChoiceRibbon).facts.summary().contains("GEMMA")
	_check(ok, "quale mossa lascia: ogni fascia ha il carattere, quella con la gemma dice \"GEMMA PERSA\", e le quattro stanno sopra la striscia (l'ultima finisce a %d)" % (buttons[3] as ChoiceRibbon).get_global_rect().end.y)
	_check(_screen.poster().shown_detail().contains(_new_move.character.display_name), "e il poster ricorda il carattere della mossa che entra")
	await _settle()
	await _press_key(KEY_ESCAPE)
	_check_longest_notes()


# Danno e ricarica delle mosse che ha, col prezzo della gemma: nella lista e
# nelle fasce di "quale mossa lascia".
func _check_gem_numbers() -> void:
	var last: int = _moves.size() - 1
	for id: MoveGemData.Id in [MoveGemData.Id.RELAY, MoveGemData.Id.STUBBORN, MoveGemData.Id.FOURTH, MoveGemData.Id.LONG_THREAD, MoveGemData.Id.DOUBLE_KNOT]:
		var gem: MoveGemData = LINKS.gems.filter(func(g: MoveGemData) -> bool: return g.id == id)[0]
		var gems: Array[MoveGemData] = []
		gems.resize(_moves.size())
		gems[last] = gem
		_screen.on_technique_gems_changed(gems)
		_offer(0, 0)
		await _frames(2)
		var move: TechniqueData = _moves[last]
		var taken: Dictionary = _screen._taken(move)
		var harm: String = "damage" if move.damage > 0.0 else "damage_per_second"
		var words: PackedStringArray = PackedStringArray([
			ChoiceFacts.number(float(move.get(harm)) * MoveChoice.factor(harm, taken, _screen.move_upgrades) * gem.damage_multiplier),
			"%s s" % ChoiceFacts.number(move.cooldown * MoveChoice.factor("cooldown", taken, _screen.move_upgrades) * gem.cooldown_multiplier)])
		var line: String = _screen.owned_lines()[last]
		_screen.on_replace_offered()
		await _frames(2)
		var rows: Array[PackedStringArray] = (_screen.get("_move_buttons")[last] as ChoiceCard).facts.rows
		_check(rows[0][2] == words[0] and rows[1][2] == words[1] and line.contains(" %s · " % words[0]) and line.ends_with(" " + words[1]), "%s: %s e %s, nella lista e nella fascia (%s | %s, %s)" % [gem.display_name, words[0], words[1], line, rows[0][2], rows[1][2]])
	_screen.on_learning_changed(false)
	# Chi fa danno subito e nel tempo dice il secondo nella frase.
	var lava: TechniqueData = load("res://data/moves/fire/lava_flow.tres")
	var relay: MoveGemData = LINKS.gems.filter(func(g: MoveGemData) -> bool: return g.id == MoveGemData.Id.RELAY)[0]
	var sentence: String = MoveChoice.slot_facts(lava, lava.type, "", {}, null, LINKS, relay).sentence
	_check(sentence.begins_with("%s al secondo" % ChoiceFacts.number(lava.damage_per_second * relay.damage_multiplier)), "Lava Flow con Staffetta: anche il danno al secondo della frase (%s)" % sentence)


func _double(second: MoveCharacterData) -> MoveGemData:
	var gem: MoveGemData = (LINKS.gems.filter(func(g: MoveGemData) -> bool: return g.id == MoveGemData.Id.DOUBLE)[0] as MoveGemData).duplicate()
	gem.second = second
	return gem


# Carattere, gemma e duello di ogni mossa con ogni gemma (Doppia natura con
# ogni secondo carattere), nelle fasce normali, basse e più basse: tutto nel
# bordo, e il carattere intero e mai più piccolo delle altre scritte della banda.
func _check_longest_notes() -> void:
	var probes: Array[ChoiceRibbon] = []
	for shape: int in 3:
		var probe: ChoiceRibbon = ChoiceRibbon.new()
		probe.ribbon_width = [ChoiceRibbon.WIDTH, LearnMoveScreen.SLOT_WIDTH, PactScreen.SLOT_WIDTH][shape]
		probe.compact = shape > 0
		probe.slim = shape == 2
		probes.append(probe)
	var wrong: PackedStringArray = PackedStringArray()
	var count: int = 0
	var moves: int = 0
	var font: Font = ElectricUi.small_font()
	for path: String in _move_paths():
		var move: TechniqueData = load(path) as TechniqueData
		if move == null:
			continue
		moves += 1
		var gems: Array[MoveGemData] = [null]
		for gem: MoveGemData in LINKS.gems:
			if gem.id != MoveGemData.Id.DOUBLE:
				gems.append(gem)
		for second: MoveCharacterData in LinkRules.second_characters(move, LINKS):
			gems.append(_double(second))
		var facts: ChoiceFacts = ChoiceFacts.new()
		facts.tag = "LASCIA IL POSTO"
		facts.who = "Acqua"
		facts.title = move.display_name
		for row: PackedStringArray in MoveChoice.numbers(move):
			facts.add_row(row[0], "", row[1])
		facts.add_row("CARTE PERSE", "", "3")
		facts.add_row("GEMMA PERSA", "", "Doppia natura")
		facts.sentence = ChoiceFacts.without_numbers(TechniqueInfo.describe(move, move.type))
		for gem: MoveGemData in gems:
			facts.duel = TechniqueInfo.notes(move, gem)
			var head: String = facts.duel.trim_suffix(TechniqueInfo.duel_line(move)).strip_edges()
			for probe: ChoiceRibbon in probes:
				count += 1
				probe.setup("1", Color.WHITE, null, facts)
				var texts: Array = probe.measured_texts()
				var fine: bool = _fits(probe) and probe.rows_fit()
				var whole: Array = texts.filter(func(text: Array) -> bool: return text[0] == head)
				var duel: Array = texts.filter(func(text: Array) -> bool: return text[0] == TechniqueInfo.duel_line(move))
				var area: Rect2 = probe.notes_rect()
				# Le mosse di prova senza carattere (e senza gemma) non hanno niente da scrivere lì.
				if head != "":
					fine = fine and whole.size() == 1 and whole[0][1] >= 16 and (duel.is_empty() or whole[0][1] >= duel[0][1])
					fine = fine and whole.size() == 1 and font.get_multiline_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, area.size.x, whole[0][1]).y <= area.size.y + 0.5
				fine = fine and area.end.y <= probe.duel_rect().position.y + 0.5 and probe.duel_rect().end.y <= probe.size.y
				if not fine:
					wrong.append("%s + %s (%s)" % [move.display_name, gem.display_name if gem != null else "-", "slim" if probe.slim else ("compact" if probe.compact else "normale")])
	for probe: ChoiceRibbon in probes:
		probe.free()
	_check(moves >= 90 and wrong.is_empty(), "carattere, gemma e duello di %d mosse in %d fasce: tutto nel bordo, il carattere intero%s" % [moves, count, "" if wrong.is_empty() else " NO: " + ", ".join(wrong.slice(0, 6))])
