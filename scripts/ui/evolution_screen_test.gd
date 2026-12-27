extends Node
## Prova della schermata dell'evoluzione rifatta (schermate di scelta, passo
## P4 del piano in docs/DIARIO.md). Solo la schermata: la prova le dà gli
## stessi messaggi che le arrivano in partita (la talpa che evolve allo stadio
## 2, senza strade e con tre strade, prima con un posto libero e poi coi posti
## pieni e una mossa potenziata) e controlla fascia "Continua", foglietto dei
## numeri, schede delle strade, pagina della firma con le carte perse, tasti,
## clic ed Esc. Quando si apre e cosa succede dopo lo provano test_evolution e
## test_learn_moves.
## Scena: scenes/tests/test_evolution_screen.tscn. Opzioni dopo "--":
## --quit-at-end; --pose=1 (le strade) e --pose=2 (la firma coi posti pieni).

const MOLE: int = 0
const LINKS: LinksConfig = preload("res://data/config/links.tres")
const WIDE: MonsterStatsConfig = preload("res://data/config/monster_stats_wide.tres")
## Dove comincia la striscia dei mostri, contando dal basso.
const KEEP_ABOVE: float = 190.0

@onready var _screen: EvolutionScreen = $EvolutionScreen

var _data: MonsterData
var _moves: Array[TechniqueData] = []
var _picked: Array[int] = []  # le strade scelte
var _confirmed: int = 0
var _drops: Array = []
var _bad: int = 0
var _checks: int = 0
var _failed: int = 0


func _ready() -> void:
	var pose: int = 0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pose="):
			pose = int(arg.trim_prefix("--pose="))
	_screen.path_picked.connect(func(index: int) -> void: _picked.append(index))
	_screen.confirmed.connect(func() -> void: _confirmed += 1)
	_screen.signature_drop_picked.connect(func(monster: int, signature: TechniqueData, dropped: TechniqueData) -> void: _drops.append([monster, signature, dropped]))
	_screen.choice_refused.connect(func() -> void: _bad += 1)
	_data = load("res://data/monsters/talpa_geode.tres") as MonsterData
	_moves = _data.signature_moves_at(0).duplicate()
	for move: TechniqueData in _data.first_start_moves(3):
		_moves.append(move)
	await get_tree().process_frame
	print("Prova della schermata dell'evoluzione")
	if pose > 0:
		_send_squad(_moves.size())
		_offer(WIDE.paths.slice(0, 3))
		if pose == 2:
			await _settle()
			await _press_key(KEY_1)
		return
	await _check_continue()
	await _check_paths()
	await _check_signature()
	await _check_links()
	print("Schermata dell'evoluzione: %s (%d controlli%s)." % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON TORNA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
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
	await get_tree().create_timer(EvolutionScreen.ACCEPT_DELAY + 0.1).timeout


# La squadra dice le mosse della talpa (le prime count) e i loro potenziamenti:
# l'ultima ha preso due carte.
func _send_squad(count: int) -> void:
	var moves: Array[TechniqueData] = _moves.slice(0, count)
	var owners: Array[MonsterData] = []
	var slots: PackedInt32Array = PackedInt32Array()
	var upgrades: Array = []
	for k: int in moves.size():
		owners.append(_data)
		slots.append(MOLE)
		upgrades.append({})
	upgrades[moves.size() - 1] = {&"damage": 1, &"cooldown": 1}
	_screen.on_techniques_ready(moves, owners, slots)
	_screen.on_technique_upgrades_changed(upgrades)


# La talpa evolve allo stadio 2, con queste strade fra cui scegliere (vuoto = nessuna).
func _offer(paths: Array[GrowthPathData] = []) -> void:
	_screen.stats_config = WIDE
	_screen.on_paths_offered(paths)
	_screen.on_evolution_offered(MOLE, _data, 0, 1, "livello 5")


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


func _fit(cards: Array[ChoiceCard]) -> bool:
	for card: ChoiceCard in cards:
		for text: Array in card.measured_texts():
			if float(text[2]) > float(text[3]) + 0.5:
				return false
	return true


# Senza strade: si guarda il cambio e si va avanti.
func _check_continue() -> void:
	# Con un posto libero: la firma nuova entra da sola.
	_send_squad(3)
	_offer()
	await _frames(2)
	var header: ChoiceHeader = _screen.header()
	var poster: ChoicePoster = _screen.poster()
	var title: String = "%s evolve in %s" % [_data.name_at(0), _data.name_at(1)]
	_check(_screen.shown_page() == "continua" and header.shown_title() == "Evoluzione" and header.shown_hint().begins_with(title), "in alto \"%s\", sotto \"%s\"" % [header.shown_title(), header.shown_hint()])
	_check(poster.shown_name() == _data.name_at(1) and poster.shown_picture() == _data.sprite_at(1) and poster.shown_before() == _data.name_at(0) and poster.shown_info().contains("stadio 1 → 2") and poster.shown_info().contains("statistiche +"), "il poster: %s grande, %s piccolo con la freccia, \"%s\"" % [poster.shown_name(), poster.shown_before(), poster.shown_info()])
	_check((_screen.get("_old_name") as Label).text == _data.name_at(0) and (_screen.get("_new_name") as Label).text == _data.name_at(1), "sotto i due mostri i loro nomi")
	var rows: Array[PackedStringArray] = _screen.info_rows()
	var signature: TechniqueData = _data.stage_signature_moves(1)[0]
	_check(rows.size() == 3 and rows[0] == PackedStringArray(["STADIO", "1 → 2"]) and rows[1][0] == "STATISTICHE" and rows[1][1].begins_with("+") and rows[2][1].begins_with(signature.display_name) and rows[2][1].contains("ricarica"),
			"il foglietto: %s" % " / ".join(rows.map(func(row: PackedStringArray) -> String: return " ".join(row))))
	_check((_screen.get("_lines") as Label).text.contains("Firma nuova: %s" % signature.display_name) and poster.shown_detail().contains("Firma nuova: %s · danno " % signature.display_name) and poster.shown_detail().ends_with("Come ci è arrivato: livello 5"), "sul poster la firma nuova coi numeri e come ci è arrivato; le righe di prima restano per le altre prove")
	var cards: Array[ChoiceCard] = _screen.shown_choice_cards()
	var texts: PackedStringArray = _screen.shown_cards()
	_check(cards.size() == 1 and cards[0] is ChoiceRibbon and cards[0].lit and cards[0].facts.title == "Continua" and cards[0].facts.sentence == EvolutionScreen.ONLY_CHANGE_TEXT and _fit(cards) and texts.size() == 2 and texts[1].begins_with("[1] | Continua"), "una fascia sola, \"Continua\": la strada e la passiva restano quelle")
	await _press_key(KEY_1)
	_check(_confirmed == 0, "un tasto premuto subito non conferma")
	await _settle()
	await _press_key(KEY_2)
	_check(_confirmed == 0, "un tasto senza fascia non fa niente")
	await _click(_screen.click_point(0))
	_check(_confirmed == 1 and _picked.is_empty() and _drops.is_empty(), "clic su Continua: confermato, nessuna strada e nessuna mossa da togliere")
	_screen.on_evolution_changed(false)
	_check(_screen.shown_page() == "" and not (_screen.get("_screen") as Control).visible, "finita l'evoluzione la schermata si chiude")
	# Coi posti pieni c'è la firma, ed Esc torna qui.
	_send_squad(_moves.size())
	_offer()
	await _settle()
	await _press_key(KEY_1)
	_check(_screen.shown_page() == "firma" and _confirmed == 1, "coi posti pieni Continua porta alla firma")
	await _settle()
	await _press_key(KEY_ESCAPE)
	_check(_screen.shown_page() == "continua" and header.shown_title() == "Evoluzione" and poster.shown_detail().contains("Come ci è arrivato"), "Esc torna a Continua")
	_screen.on_evolution_changed(false)


# Con tre strade: una fascia per ognuna.
func _check_paths() -> void:
	_confirmed = 0
	_send_squad(3)
	var paths: Array[GrowthPathData] = WIDE.paths.slice(0, 3)
	_offer(paths)
	await _frames(2)
	var header: ChoiceHeader = _screen.header()
	var poster: ChoicePoster = _screen.poster()
	_check(_screen.shown_page() == "strada" and header.shown_title() == "Evoluzione" and header.shown_hint().begins_with("%s evolve in %s: scegli la strada" % [_data.name_at(0), _data.name_at(1)]) and poster.shown_detail().ends_with(EvolutionScreen.PATH_TEXT) and poster.shown_detail().contains("Come ci è arrivato"), "con le strade, la firma nuova e come ci è arrivato: in alto \"%s\", sotto \"%s\"" % [header.shown_title(), header.shown_hint()])
	var cards: Array[ChoiceCard] = _screen.shown_choice_cards()
	var texts: PackedStringArray = _screen.shown_cards()
	_check(cards.size() == paths.size() and cards[0] is ChoiceRibbon and cards[0].facts.tag == "STRADA" and cards[0].facts.title == paths[0].display_name and cards[0].facts.sentence == paths[0].sentence and _fit(cards), "una fascia per strada, col nome e cosa vuol dire (%s, %s, %s)" % [cards[0].facts.title, cards[1].facts.title, cards[2].facts.title])
	var before: int = roundi(WIDE.start_value(_data, paths[0].stat_a))
	_check(cards[0].facts.rows.size() == 2 and cards[0].facts.rows[0][1] == str(before) and cards[0].facts.rows[0][2] == str(before + roundi(WIDE.stage_points + WIDE.path_points)), "e le due statistiche che salgono, prima e dopo (%s)" % cards[0].facts.summary())
	_check(cards[0].lit and not cards[1].lit and not cards[2].lit and cards[1].position.x > cards[0].position.x and cards[2].position.x > cards[1].position.x and cards[2].get_global_rect().end.x <= get_viewport().get_visible_rect().size.x, "le fasce a scalare dentro lo schermo, accesa la prima")
	_check(texts[0] == "Scegli la strada" and texts[1] == "[1] | %s | %s" % [paths[0].display_name, paths[0].stats_text()], "i testi che leggono le altre prove")
	# Il velo lascia libera la striscia dei mostri, e le schede stanno sopra.
	var view: float = get_viewport().get_visible_rect().size.y
	_check(cards[1].get_global_rect().end.y < view - EvolutionScreen.VEIL_FULL_ABOVE + 1.0 and cards[2].get_global_rect().end.y <= view - EvolutionScreen.VEIL_ENDS_ABOVE, "le prime due fasce stanno sulla parte piena del velo, la terza sopra la striscia dei mostri (finisce a %.0f)" % cards[2].get_global_rect().end.y)
	await _press_key(KEY_2)
	_check(_picked.is_empty() and _confirmed == 0, "un tasto premuto subito non sceglie")
	await _settle()
	await _click(_screen.click_point(1))
	_check(_picked == [1] and _confirmed == 1 and _drops.is_empty(), "clic sulla seconda strada: scelta e confermata, nessuna mossa da togliere")
	_screen.on_evolution_changed(false)


func _check_signature() -> void:
	# Coi posti pieni: dopo la strada si sceglie chi lascia il posto alla firma.
	_picked.clear()
	_confirmed = 0
	_send_squad(_moves.size())
	_offer(WIDE.paths.slice(0, 3))
	await _settle()
	await _press_key(KEY_1)
	await _frames(2)
	var signature: TechniqueData = _data.stage_signature_moves(1)[0]
	var header: ChoiceHeader = _screen.header()
	_check(_screen.shown_page() == "firma" and _picked.is_empty() and _confirmed == 0 and header.shown_title() == "Quale mossa lascia il posto a %s?" % signature.display_name and header.shown_hint().begins_with("Entra %s · danno " % signature.display_name) and _screen.poster().shown_detail() == EvolutionScreen.WARNING_TEXT, "tasto 1 coi posti pieni: in alto \"%s\", sotto \"%s\"" % [header.shown_title(), header.shown_hint()])
	var cards: Array[ChoiceCard] = _screen.shown_choice_cards()
	var texts: PackedStringArray = _screen.shown_cards()
	_check(cards.size() == 4 and cards[0].enabled and cards[0].facts.tag == MoveChoice.LEAVING_SIGNATURE and cards[3].enabled and _fit(cards), "quattro fasce: anche la firma di prima può lasciare il posto")
	var view: Vector2 = get_viewport().get_visible_rect().size
	_check((cards[3] as ChoiceRibbon).compact and cards[3].get_global_rect().end.x <= view.x and cards[3].get_global_rect().end.y <= view.y - EvolutionScreen.VEIL_ENDS_ABOVE and cards[3].position.y >= cards[2].position.y + cards[2].size.y, "le quattro fasce basse stanno una sotto l'altra, dentro lo schermo e sopra la striscia dei mostri")
	_check(texts[0].contains("Firma nuova: %s" % signature.display_name) and texts[1].contains("◆ %s" % _moves[0].display_name) and texts[1].contains("Lascia il posto") and texts[4].contains("Lascia il posto"), "i testi che leggono le altre prove sono quelli di prima")
	var last: PackedStringArray = PackedStringArray()
	for row: PackedStringArray in cards[3].facts.rows:
		last.append("%s %s" % [row[0], row[2]])
	_check(cards[3].facts.rows[cards[3].facts.rows.size() - 1] == PackedStringArray(["CARTE PERSE", "", "2", ""]) and cards[1].facts.rows[cards[1].facts.rows.size() - 1][2] == "0", "la mossa potenziata due volte dice che si perdono 2 carte (%s)" % ", ".join(last))
	_check(_screen.signature_choices() == PackedInt32Array([0, 1, 2, 3]), "può lasciare il posto ognuna delle quattro")
	var keep: ChoiceMini = _screen.get("_keep_button")
	_check(keep.visible and keep.text.contains("%s non entra" % signature.display_name) and keep.get_global_rect().position.y >= cards[3].get_global_rect().end.y and keep.get_global_rect().end.y <= view.y - KEEP_ABOVE and keep.get_global_rect().end.x <= view.x, "e sotto \"%s\", sopra la striscia dei mostri (finisce a %s)" % [keep.text, keep.get_global_rect().end])
	_check(cards[3].facts.duel == TechniqueInfo.duel_line(_moves[3]) and texts[4].contains(cards[3].facts.duel), "ogni scheda ha la frase del duello della sua mossa (%s)" % cards[3].facts.duel)
	await _settle()
	await _press_key(KEY_6)
	_check(_drops.is_empty() and _screen.shown_page() == "firma", "un tasto senza fascia non fa niente")
	await _press_key(KEY_ESCAPE)
	_check(_screen.shown_page() == "strada" and header.shown_title() == "Evoluzione" and _screen.poster().shown_detail().ends_with(EvolutionScreen.PATH_TEXT), "Esc torna alle strade")
	await _settle()
	await _press_key(KEY_1)
	await _settle()
	await _click(_screen.click_point(-1))
	_check(_screen.shown_page() == "strada", "anche il comando \"Esc Strada\" col clic")
	await _settle()
	await _press_key(KEY_2)
	await _settle()
	await _press_key(KEY_4)
	_check(_drops.size() == 1 and _drops[0][0] == MOLE and _drops[0][1] == signature and _drops[0][2] == _moves[3] and _picked == [1] and _confirmed == 1, "strada 2, poi tasto 4: %s lascia il posto a %s, e la strada scelta è la seconda" % [_moves[3].display_name, signature.display_name])
	# La firma di prima lascia il posto a quella nuova; oppure quella nuova non entra.
	for case: Array in [[KEY_1, _moves[0], "tasto 1: la firma di prima lascia il posto"], [KEY_5, signature, "tasto 5: si tengono queste, la firma nuova non entra"]]:
		_screen.on_evolution_changed(false)
		_drops.clear()
		_picked.clear()
		_offer(WIDE.paths.slice(0, 3))
		await _settle()
		await _press_key(KEY_1)
		await _settle()
		await _press_key(case[0])
		_check(_drops.size() == 1 and _drops[0][1] == signature and _drops[0][2] == case[1] and _picked == [0], case[2])


# Coi colpi legati: il carattere della firma nuova e delle mosse che ha, e la
# gemma che si perde. Senza (i controlli di sopra) i testi sono quelli di prima.
func _check_links() -> void:
	_screen.on_evolution_changed(false)
	_screen.links_config = LINKS
	_send_squad(_moves.size())
	var gems: Array[MoveGemData] = []
	gems.resize(_moves.size())
	gems[3] = LINKS.gems[1]
	_screen.on_technique_gems_changed(gems)
	_offer()
	await _frames(2)
	var signature: TechniqueData = _data.stage_signature_moves(1)[0]
	var line: String = TechniqueInfo.character_line(signature)
	_check(line != "" and _screen.poster().shown_detail().contains(line), "la firma nuova sul poster col suo carattere (%s)" % line)
	await _settle()
	await _press_key(KEY_1)
	await _frames(2)
	var cards: Array[ChoiceCard] = _screen.shown_choice_cards()
	var view: Vector2 = get_viewport().get_visible_rect().size
	var ok: bool = cards.size() == 4 and cards[3].get_global_rect().end.y <= view.y - EvolutionScreen.VEIL_ENDS_ABOVE
	for k: int in cards.size():
		ok = ok and cards[k].facts.duel == TechniqueInfo.notes(_moves[k]) and (cards[k] as ChoiceRibbon).rows_fit() and (not cards[k].enabled or _screen.shown_cards()[k + 1].contains(_moves[k].character.display_name))
	ok = ok and _fit(cards) and cards[3].facts.summary().contains("GEMMA PERSA") and cards[3].facts.summary().contains(LINKS.gems[1].display_name) and not cards[2].facts.summary().contains("GEMMA")
	_check(ok, "quale mossa lascia: carattere su ogni fascia, \"GEMMA PERSA\" su quella con la gemma, tutte sopra la striscia")
	_check(_screen.poster().shown_detail().contains(line), "e il poster ricorda il carattere della firma che entra")
	# I numeri della mossa che lascia, col prezzo della sua gemma.
	var plain: Array[PackedStringArray] = MoveChoice.numbers(_moves[3], _screen._taken(_moves[3]), _screen._upgrades())
	var priced: Array = []
	for id: MoveGemData.Id in [MoveGemData.Id.RELAY, MoveGemData.Id.LONG_THREAD]:
		gems[3] = LINKS.gems.filter(func(g: MoveGemData) -> bool: return g.id == id)[0]
		_screen.on_technique_gems_changed(gems)
		_screen._show_signature_page()
		var rows: Array[PackedStringArray] = _screen.shown_choice_cards()[3].facts.rows
		priced.append([rows[0][2], rows[1][2]])
	var damage: float = plain[0][1].to_float()
	var recharge: float = plain[1][1].to_float()
	_check(absf(priced[0][0].to_float() - damage * 0.5) <= 0.1 and priced[0][1] == plain[1][1] and priced[1][0] == plain[0][1] and absf(priced[1][1].to_float() - recharge * 1.5) <= 0.1, "con Staffetta metà danno, con Filo lungo ricarica una volta e mezza (%s, senza %s)" % [priced, plain])
