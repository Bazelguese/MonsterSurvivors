extends Node
## Prova della schermata del patto nello stile "Manifesto" (passo M4 del piano
## in docs/DIARIO.md). Solo la schermata: la prova le dà gli stessi messaggi
## che le arrivano in partita (una squadra di tre mostri, poi la riserva piena
## e sei mostri) e controlla poster, titolo, fasce, i numeri dei prezzi (che
## siano quelli che i sistemi applicano), i tasti e i clic. Chi apre il patto
## e cosa succede dopo lo provano test_pact, test_pact_recruit e test_reserve_pact.
## Scena: scenes/tests/test_pact_screen.tscn. Opzioni dopo "--":
## --quit-at-end; --pose=1 (offerte, con posto in riserva), --pose=2 (chi
## lasci, cinque mostri), --pose=3 (le mosse), --pose=4 (chi lasci, sei mostri).

const LINKS: LinksConfig = preload("res://data/config/links.tres")
const LINES: Array[String] = ["furetto_mascherato", "medusa_ciclope", "talpa_geode", "colibri_vortice", "tartaruga_cyborg", "lumaca_felce"]
const LEVELS: Array[int] = [6, 4, 5, 3, 4, 2]

@onready var _screen: PactScreen = $PactScreen

var _kind: EnemyData
var _offers: Array[PactOfferData] = []
var _picked_offers: Array[int] = []
var _picked_slots: Array[int] = []
var _picked_moves: Array = []
var _backs: int = 0
var _declines: int = 0
var _checks: int = 0
var _failed: int = 0


func _ready() -> void:
	var pose: int = 0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pose="):
			pose = int(arg.trim_prefix("--pose="))
	_screen.offer_picked.connect(func(index: int) -> void: _picked_offers.append(index))
	_screen.slot_picked.connect(func(slot: int) -> void: _picked_slots.append(slot))
	_screen.moves_picked.connect(func(moves: Array[TechniqueData]) -> void: _picked_moves.append(moves))
	_screen.back_requested.connect(func() -> void: _backs += 1)
	_screen.declined.connect(func() -> void: _declines += 1)
	_kind = load("res://data/enemies/fire_elite.tres") as EnemyData
	for file: String in ["patto_del_sangue", "patto_della_mente", "patto_della_furia", "patto_del_compagno", "patto_puro", "patto_della_rinuncia"]:
		_offers.append(load("res://data/pact/%s.tres" % file) as PactOfferData)
	await get_tree().process_frame
	print("Prova della schermata del patto")
	if pose > 0:
		await _pose(pose)
		return
	await _check_offers()
	await _check_monsters()
	await _check_moves()
	await _check_links()
	print("Schermata del patto: %s (%d controlli%s)." % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON TORNA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("  %s %s" % ["ok" if ok else "NO", what])


# Tutto il riquadro sta fuori dal cerchio in basso a destra.
func _off_dial(control: Control) -> bool:
	var rect: Rect2 = control.get_global_rect()
	return rect.end.distance_to(get_viewport().get_visible_rect().end) > HudCorner.RADIUS


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _settle() -> void:
	await get_tree().create_timer(PactScreen.ACCEPT_DELAY + 0.1).timeout


func _press_key(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _hover(at: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_viewport().push_input(motion, true)
	await _frames(2)


func _click(at: Vector2) -> void:
	await _hover(at)
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
		get_viewport().push_input(click, true)
		await _frames(2)


# La squadra come la dicono i segnali: i primi count mostri, i primi in_field
# in campo e gli altri in riserva; free = posti liberi in riserva.
func _send_squad(count: int, in_field: int, free: int) -> void:
	var names: PackedStringArray = PackedStringArray()
	var stages: PackedInt32Array = PackedInt32Array()
	var sprites: Array[Texture2D] = []
	var passives: Array[PassiveData] = []
	var techniques: Array[TechniqueData] = []
	var owners: Array[MonsterData] = []
	var slots: PackedInt32Array = PackedInt32Array()
	var upgrades: Array = []
	for k: int in count:
		var line: MonsterData = load("res://data/monsters/%s.tres" % LINES[k]) as MonsterData
		var stage: int = 1 if k == 2 else 0
		names.append(line.name_at(stage))
		stages.append(stage)
		sprites.append(line.sprite_at(stage))
		passives.append(line.passives_at(stage)[0] if not line.passives_at(stage).is_empty() else null)
		for move: TechniqueData in line.signature_moves_at(0):
			techniques.append(move)
			owners.append(line)
			slots.append(k)
			upgrades.append({&"damage": k} if k > 0 else {})
		_screen.on_monster_level_changed(k, LEVELS[k], 0.0, 10.0)
	_screen.on_monster_names_changed(names)
	_screen.on_monster_stages_changed(stages)
	_screen.on_monster_sprites_changed(sprites)
	_screen.on_passives_changed(passives)
	_screen.on_techniques_ready(techniques, owners, slots)
	_screen.on_technique_upgrades_changed(upgrades)
	_screen.on_field_changed(PackedInt32Array(range(in_field)), PackedInt32Array(range(in_field, count)))
	_screen.on_room_changed(free, -1)
	_screen.on_tamer_hp_changed(90, 100)
	_screen.on_focus_amount_changed(40.0, 100.0)
	_screen.on_all_out_charge_changed(45.0, 100.0, 1.0)


func _fit(cards: Array[ChoiceRibbon]) -> bool:
	for card: ChoiceRibbon in cards:
		for text: Array in card.measured_texts():
			if float(text[2]) > float(text[3]) + 0.5:
				return false
	return true


func _row(card: ChoiceRibbon) -> String:
	var row: PackedStringArray = card.facts.rows[0]
	return "%s %s%s" % [row[0], row[1] + " ▶ " if row[1] != "" else "", row[2]]


func _check_offers() -> void:
	# Tre mostri in campo, riserva vuota: c'è posto.
	_send_squad(3, 3, 2)
	_screen.on_pact_changed(true)
	_screen.on_offers_shown(7, _kind, _offers.slice(0, 3))
	await _frames(2)
	var line: MonsterData = _kind.monster
	var poster: ChoicePoster = _screen.poster()
	var header: ChoiceHeader = _screen.header()
	_check(_screen.shown_page() == "offerte" and header.shown_title() == "Il patto" and header.shown_hint().contains(line.name_at(0)), "in alto \"%s\", sotto \"%s\"" % [header.shown_title(), header.shown_hint()])
	_check(poster.shown_name() == line.name_at(0) and poster.shown_picture() == line.sprite_at(0) and poster.shown_info().ends_with("va in riserva, al livello 4") and poster.shown_detail().contains("Firma ◆ ") and poster.shown_detail().ends_with(PactScreen.ROOM_TEXT),
			"il poster: %s, \"%s\"; entra al livello più basso di chi è in campo, e c'è posto" % [poster.shown_name(), poster.shown_info()])
	var cards: Array[ChoiceRibbon] = _screen.shown_ribbons()
	_check(cards.size() == 3 and cards[0].facts.title == _offers[0].display_name and cards[0].facts.sentence == _offers[0].cost_text and cards[0].lit and _fit(cards), "tre fasce, una per offerta, col nome e la frase del costo; accesa la prima")
	# I numeri dei prezzi: quelli che i sistemi applicano (vita 100 → 80, Focus 100 → 80, carica 45 → 0).
	_check(_row(cards[0]) == "Vita massima 100 ▶ %d" % maxi(roundi(100 * (1.0 - _offers[0].amount)), 1) and _row(cards[1]) == "Focus massimo 100 ▶ %s" % ChoiceFacts.number(maxf(100.0 - _offers[1].amount, 0.0)) and _row(cards[2]) == "Carica dell'All-Out 45 ▶ 0",
			"i prezzi coi numeri: %s / %s / %s" % [_row(cards[0]), _row(cards[1]), _row(cards[2])])
	_screen.on_offers_shown(7, _kind, _offers.slice(3, 6))
	await _frames(2)
	cards = _screen.shown_ribbons()
	_check(_row(cards[0]) == "Livello di %s 6 ▶ %d" % [line.name_at(0), maxi(6 - roundi(_offers[3].amount), 1)], "Patto del compagno: paga il mostro in campo col livello più alto (%s)" % _row(cards[0]))
	_check(_row(cards[1]) == "Livello a cui entra 4 ▶ 1" and _row(cards[2]) == "Scelte di level-up saltate 1", "Patto puro e della rinuncia: %s / %s" % [_row(cards[1]), _row(cards[2])])
	var view: Vector2 = get_viewport().get_visible_rect().size
	_check(cards[2].get_global_rect().end.x <= view.x and cards[2].position.x > cards[1].position.x and _screen.click_point(-1).y < view.y - PactScreen.VEIL_ENDS_ABOVE, "le fasce a scalare dentro lo schermo, \"Rifiuta\" sopra la striscia dei mostri")
	_check(_off_dial(_screen._decline_button), "\"Rifiuta\" non sale sullo spicchio del domatore")
	# Il ritardo conta da quando il patto si apre: lo si riapre qui, per non
	# dipendere da quanto ci hanno messo i controlli di prima.
	_screen.on_pact_changed(true)
	await _press_key(KEY_2)
	_check(_picked_offers.is_empty(), "un tasto premuto subito non sceglie")
	await _settle()
	await _press_key(KEY_2)
	await _click(_screen.click_point(0))
	_check(_picked_offers == [1, 0], "tasto 2 e clic sulla prima fascia: scelte la seconda e la prima offerta")
	await _click(_screen.click_point(-1))
	await _press_key(KEY_ESCAPE)
	_check(_declines == 2, "clic su \"Rifiuta\" ed Esc: rifiutato due volte")


func _check_monsters() -> void:
	# Riserva piena: cinque mostri, tre in campo e due in riserva.
	_send_squad(5, 3, 0)
	_screen.on_offers_shown(7, _kind, _offers.slice(0, 3))
	await _frames(2)
	_check(_screen.poster().shown_detail().ends_with(PactScreen.FULL_TEXT) and _screen.poster().shown_info().ends_with("prende posto e livello di chi lasci") and _row(_screen.shown_ribbons()[0]).begins_with("Vita massima"), "a riserva piena le offerte dicono che dovrai lasciare un mostro")
	_screen.on_replacement_asked(7, _kind, _offers[0])
	await _frames(2)
	var header: ChoiceHeader = _screen.header()
	var poster: ChoicePoster = _screen.poster()
	var line: MonsterData = _kind.monster
	_check(_screen.shown_page() == "mostri" and header.shown_title() == "Chi lasci per %s?" % line.name_at(0) and header.shown_hint().begins_with(_offers[0].display_name), "in alto \"%s\", sotto \"%s\"" % [header.shown_title(), header.shown_hint()])
	var cards: Array[ChoiceRibbon] = _screen.shown_ribbons()
	var texts: PackedStringArray = _screen.shown_card_texts()
	_check(cards.size() == 5 and cards[0].compact and not cards[0].slim and texts[0].contains("Stessa linea") and not texts[1].contains("Stessa linea") and texts[2].contains("In campo") and texts[3].contains("In riserva") and texts[2].contains("Stadio 2 · Liv. 5") and _fit(cards),
			"cinque fasce basse: campo e riserva, stadio e livello, la stessa linea segnata")
	_check(cards[2].facts.rows[0] == PackedStringArray(["Livello", "", "5", ""]) and cards[2].facts.rows[1] == PackedStringArray(["Carte sulle mosse", "", "2", ""]) and cards[0].facts.rows[1][2] == "0", "su ogni fascia il livello e le carte prese dalle sue mosse (%s %s, %s %s)" % [cards[2].facts.rows[0][0], cards[2].facts.rows[0][2], cards[2].facts.rows[1][0], cards[2].facts.rows[1][2]])
	_check(poster.shown_name() == cards[0].facts.title and poster.shown_before() == "%s entra" % line.name_at(0) and poster.shown_detail().ends_with(PactScreen.WARNING_TEXT) and _screen.shown_warning() == PactScreen.WARNING_TEXT, "il poster mostra chi perderesti (il primo), con %s piccolo che entra e l'avviso" % line.name_at(0))
	await _hover(cards[3].get_global_rect().get_center())
	_check(poster.shown_name() == cards[3].facts.title and poster.shown_info().contains("in riserva") and poster.shown_info().ends_with("livello 3") and cards[3].lit and not cards[0].lit, "mouse sulla quarta fascia: il poster mostra lei (\"%s\")" % poster.shown_info())
	var view: Vector2 = get_viewport().get_visible_rect().size
	_check(cards[4].get_global_rect().end.x <= view.x and cards[4].get_global_rect().end.y <= view.y - PactScreen.VEIL_ENDS_ABOVE and _screen.back_key() == "Esc" and _screen.click_point(-1).y < cards[0].get_global_rect().position.y, "le cinque fasce stanno nello schermo sopra la striscia; con più di tre mostri \"Indietro\" è solo Esc")
	await _settle()
	await _press_key(KEY_4)
	await _click(_screen.click_point(1))
	_check(_picked_slots == [3, 1], "tasto 4 e clic sulla seconda fascia: scelti il quarto e il secondo mostro")
	await _click(_screen.click_point(-1))
	_check(_backs == 1, "clic su \"Esc Indietro\": torna alle offerte")
	# Sei mostri (Stratega con la riserva piena): fasce ancora più basse.
	_send_squad(6, 4, 0)
	_screen.on_replacement_asked(7, _kind, _offers[0])
	await _frames(2)
	cards = _screen.shown_ribbons()
	_check(cards.size() == 6 and cards[5].slim and _fit(cards) and cards[5].get_global_rect().end.y <= view.y - PactScreen.VEIL_ENDS_ABOVE and cards[5].get_global_rect().end.x <= view.x, "con sei mostri le fasce sono più basse e stanno ancora sopra la striscia (l'ultima finisce a %d)" % cards[5].get_global_rect().end.y)


func _check_moves() -> void:
	_send_squad(3, 3, 2)
	_screen.on_moves_asked(7, _kind, _offers[0], 3)
	await _frames(2)
	var line: MonsterData = _kind.monster
	var header: ChoiceHeader = _screen.header()
	var poster: ChoicePoster = _screen.poster()
	var texts: PackedStringArray = _screen.shown_moves_texts()
	_check(_screen.shown_page() == "mosse" and header.shown_title() == "Le mosse di %s" % line.name_at(0) and texts[1].ends_with("va in riserva") and header.shown_hint().contains("va in riserva") and poster.shown_before() == "" and poster.shown_detail().begins_with("Firme: ◆ "), "in alto \"%s\", sotto \"%s\"" % [header.shown_title(), header.shown_hint()])
	var cards: Array[ChoiceRibbon] = _screen.shown_ribbons()
	var choices: Array[TechniqueData] = _screen.move_choices()
	var view: Vector2 = get_viewport().get_visible_rect().size
	_check(cards.size() == choices.size() and cards[0].key_text == "Q" and cards[3].key_text == "F" and cards[0].lit and cards[1].lit and not cards[2].lit and cards[0].facts.tag == "✓ Scelta" and cards[5].key_text == "Y" and _fit(cards), "una fascia per mossa coi tasti Q, E, R, F, T, Y; le prime due accese con \"✓ Scelta\"")
	# Con sei fasce la frase del duello sta sul poster, per la mossa guardata.
	cards[4].mouse_entered.emit()
	_check(cards[4].facts.duel == "" and poster.shown_detail().contains(choices[4].display_name) and poster.shown_detail().contains(TechniqueInfo.duel_line(choices[4])), "sotto il mouse, sul poster la frase del duello di %s" % choices[4].display_name)
	var confirm: Vector2 = _screen.click_point(-2)
	_check(cards[5].get_global_rect().end.y < confirm.y and confirm.y < view.y - PactScreen.VEIL_ENDS_ABOVE + ChoiceButton.BUTTON_SIZE.y * 0.5 and cards[5].get_global_rect().end.x <= view.x, "le sei fasce e sotto \"Stringi il patto\", dentro lo schermo")
	await _settle()
	await _press_key(KEY_Q)
	_check(_screen.picked_moves() == [choices[1]] and not cards[0].lit and texts != _screen.shown_moves_texts() and _screen.shown_moves_texts()[4].contains("manca"), "Q lascia la prima: ne manca una (\"%s\")" % _screen.shown_moves_texts()[4])
	await _click(confirm)
	_check(_picked_moves.is_empty() and _screen.move_refusals() == 1, "con una mossa sola \"Stringi il patto\" è rifiutato")
	await _click(cards[2].get_global_rect().get_center())
	await _press_key(KEY_ENTER)
	var want: Array[TechniqueData] = [choices[1], choices[2]]
	_check(_picked_moves.size() == 1 and _picked_moves[0] == want and cards[2].lit, "clic sulla terza, poi Invio: patto stretto con %s e %s" % [choices[1].display_name, choices[2].display_name])
	await _click(_screen.click_point(-1))
	_check(_backs == 2, "clic su \"Indietro\": torna a chi lasciare")
	_screen.on_pact_changed(false)
	_check(_screen.shown_page() == "", "finito il patto la schermata si chiude")


func _pose(pose: int) -> void:
	_screen.on_pact_changed(true)
	match pose:
		1:
			_send_squad(3, 3, 2)
			_screen.on_offers_shown(7, _kind, [_offers[2], _offers[3], _offers[0]])
			await get_tree().create_timer(0.5).timeout
			await _hover(_screen.click_point(2))
		2:
			_send_squad(5, 3, 0)
			_screen.on_offers_shown(7, _kind, _offers.slice(0, 3))
			_screen.on_replacement_asked(7, _kind, _offers[0])
			await get_tree().create_timer(0.5).timeout
			await _hover(_screen.click_point(2))
		3:
			_send_squad(3, 3, 2)
			_screen.on_offers_shown(7, _kind, _offers.slice(0, 3))
			_screen.on_moves_asked(7, _kind, _offers[0], 3)
		_:
			_send_squad(6, 4, 0)
			_screen.on_offers_shown(7, _kind, _offers.slice(0, 3))
			_screen.on_replacement_asked(7, _kind, _offers[0])


# Coi colpi legati: il carattere sulle mosse d'inizio di chi arriva, le gemme di
# chi si lascerebbe. Senza (i controlli di sopra) i testi sono quelli di prima.
func _check_links() -> void:
	_screen.links_config = LINKS
	_screen.on_pact_changed(true)
	_send_squad(3, 3, 2)
	_screen.on_moves_asked(7, _kind, _offers[0], 3)
	await _frames(2)
	var cards: Array[ChoiceRibbon] = _screen.shown_ribbons()
	var choices: Array[TechniqueData] = _screen.move_choices()
	var ok: bool = cards.size() == choices.size()
	for k: int in cards.size():
		cards[k].mouse_entered.emit()
		ok = ok and cards[k].facts.who.contains("%s · %s" % [choices[k].character.display_name, TechniqueInfo.trains_short(choices[k])]) and _screen.poster().shown_detail().contains(TechniqueInfo.character_line(choices[k])) and _screen.shown_card_texts()[k].contains(choices[k].character.display_name)
	var view: Vector2 = get_viewport().get_visible_rect().size
	var confirm: Vector2 = _screen.click_point(-2)
	_check(ok and _fit(cards), "mosse d'inizio: ognuna col suo carattere e la statistica, e sul poster cosa fa il carattere")
	_check(cards[5].get_global_rect().end.y < confirm.y - ChoiceButton.BUTTON_SIZE.y * 0.5 and confirm.y < view.y - PactScreen.VEIL_ENDS_ABOVE + ChoiceButton.BUTTON_SIZE.y * 0.5, "le sei fasce e sotto \"Stringi il patto\", ancora dentro (finiscono a %d)" % cards[5].get_global_rect().end.y)
	_send_squad(3, 3, 0)
	var gems: Array[MoveGemData] = []
	gems.resize((_screen.get("_owner_slots") as PackedInt32Array).size())
	var owners: PackedInt32Array = _screen.get("_owner_slots")
	gems[owners.find(1)] = LINKS.gems[1]
	_screen.on_technique_gems_changed(gems)
	_screen.on_replacement_asked(7, _kind, _offers[0])
	await _frames(2)
	cards = _screen.shown_ribbons()
	await _hover(cards[1].get_global_rect().get_center())
	var row: PackedStringArray = PackedStringArray(["Gemme sulle mosse", "", "1", ""])
	_check(cards[1].facts.rows.has(row) and not cards[0].facts.summary().contains("Gemme") and cards[1].rows_fit() and _screen.poster().shown_detail().contains("Gemme che perdi: %s su " % LINKS.gems[1].display_name) and _screen.shown_card_texts()[1].contains(LINKS.gems[1].display_name), "chi lasci: la fascia conta le gemme, il poster dice quali (%s)" % _screen.poster().shown_detail())
