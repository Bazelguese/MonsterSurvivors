extends Node
## Prova della schermata del patto nella veste smalto (passo S5). Solo la schermata: la prova le dà gli stessi
## messaggi che le arrivano in partita (squadre di due, tre, cinque e sei mostri, con e senza posto) e
## controlla quello che si legge, i numeri dei prezzi (che siano quelli che i sistemi applicano), i tasti, il
## mouse e i clic; poi, per ogni creatura, prezzo, passiva e mossa del gioco, che le scritte ci stiano, siano
## grandi abbastanza e non si coprano. Chi apre il patto e cosa succede dopo lo provano test_pact,
## test_pact_recruit e test_reserve_pact.
## Scena: scenes/tests/test_pact_screen.tscn. Opzioni dopo "--": --quit-at-end; --pose=1 (offerte), 2 (chi
## lasci, cinque mostri), 3 (le mosse), 4 (chi lasci, sei mostri), 5 (le passive); --shots=<cartella>.

const LINKS: LinksConfig = preload("res://data/config/links.tres")
static var LINES: PackedStringArray = RosterLines.files()
const LEVELS: Array[int] = [6, 4, 5, 3, 4, 2]
const PRICES: Array[String] = ["patto_del_sangue", "patto_della_mente", "patto_della_furia", "patto_del_compagno", "patto_puro", "patto_della_rinuncia"]
const VIEW: Vector2 = Vector2(1920.0, 1080.0)
## Sotto a sinistra c'è la squadra, rimpicciolita.
const SQUAD_TOP: float = 962.0
const SQUAD_END: float = 620.0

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
	var shots: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pose="):
			pose = int(arg.trim_prefix("--pose="))
		elif arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
	_screen.offer_picked.connect(func(index: int) -> void: _picked_offers.append(index))
	_screen.slot_picked.connect(func(slot: int) -> void: _picked_slots.append(slot))
	_screen.moves_picked.connect(func(moves: Array[TechniqueData]) -> void: _picked_moves.append(moves))
	_screen.back_requested.connect(func() -> void: _backs += 1)
	_screen.declined.connect(func() -> void: _declines += 1)
	_kind = load("res://data/enemies/fire_elite.tres") as EnemyData
	for file: String in PRICES:
		_offers.append(load("res://data/pact/%s.tres" % file) as PactOfferData)
	await get_tree().process_frame
	print("Prova della schermata del patto")
	if shots != "":
		await _shoot(shots)
		get_tree().quit()
		return
	if pose > 0:
		await _pose(pose)
		return
	await _check_offers()
	await _check_monsters()
	await _check_moves()
	await _check_links()
	await _check_passives()
	await _check_everything()
	print("Schermata del patto: %s (%d controlli%s)." % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON TORNA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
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
		passives.append(line.passives[0])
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


func _row(k: int) -> String:
	var row: PackedStringArray = _screen.slabs()[k].facts.rows[0]
	return "%s %s%s" % [row[0], row[1] + " › " if row[1] != "" else "", row[2]]


# Cosa non va nella pagina aperta: scritte piccole, fuori posto, una sopra l'altra.
func _page_wrong() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var free: Array = []
	if _screen.shown_page() == "mostri":
		var row: PactRow = _screen.row()
		free = row.texts()
		free.append([row.shown_title(), row.title_size(), PactRow.TITLE_AT, Color.WHITE])
		for k: int in row.entries().size():
			free.append_array(row.labels(k))
			for text: Array in row.labels(k):
				if (text[2] as Vector2).x + Enamel.wide(text[0], text[1]) > row.rect_of(k, true).end.x + 4.0:
					out.append("\"%s\" esce dal riquadro" % text[0])
	else:
		var board: PactBoard = _screen.board()
		free = board.texts()
		if _screen.shown_page() != "offerte":
			free.append([board.shown_title(), board.title_size(), PactBoard.TITLE_AT, Color.WHITE])
		for text: Array in board.texts():
			if (text[2] as Vector2).y > board.text_end() and (text[2] as Vector2).y < PactBoard.FOOT_AT.y:
				out.append("\"%s\" esce dalla fascia (%d)" % [text[0], (text[2] as Vector2).y])
		for k: int in _screen.slabs().size():
			var slab: ChoiceSlab = _screen.slabs()[k]
			out.append_array(SlabChecks.wrong(slab))
			var area: Rect2 = Rect2(_screen._list.place_of(k), slab.size)
			if area.end.x > VIEW.x - 20.0 or area.end.y > SQUAD_TOP and area.position.x < SQUAD_END:
				out.append("la lastra %d esce (%s)" % [k + 1, area])
			for text: Array in free:
				if _rect(text).intersects(area):
					out.append("\"%s\" sotto la lastra %d" % [text[0], k + 1])
	var keys: Array[ChoiceKey] = [_screen._leave_key]
	if _screen.shown_page() == "mosse":
		keys.append(_screen._confirm_key)
		if _screen._element_key.visible:
			keys.append(_screen._element_key)
	for k: int in free.size():
		var rect: Rect2 = _rect(free[k])
		if free[k][1] < Enamel.CONFIG.smallest:
			out.append("\"%s\" piccola (%d)" % [free[k][0], free[k][1]])
		if not Rect2(0.0, 0.0, VIEW.x, SQUAD_TOP if rect.position.x < SQUAD_END else VIEW.y - 20.0).encloses(rect):
			out.append("\"%s\" fuori (%s)" % [free[k][0], rect])
		for n: int in k:
			if _rect(free[n]).grow(-3.0).intersects(rect.grow(-3.0)):
				out.append("\"%s\" sopra \"%s\"" % [free[k][0], free[n][0]])
		for key: ChoiceKey in keys:
			if key.get_global_rect().intersects(rect):
				out.append("\"%s\" sotto il comando \"%s\"" % [free[k][0], key.shown()])
	for key: ChoiceKey in keys:
		var area: Rect2 = key.get_global_rect()
		if area.position.x < SQUAD_END and area.end.y > SQUAD_TOP or area.end.x > VIEW.x or area.end.y > VIEW.y - 20.0:
			out.append("il comando \"%s\" esce (%s)" % [key.shown(), area])
		for k: int in _screen.slabs().size():
			if Rect2(_screen._list.place_of(k), _screen.slabs()[k].size).intersects(area):
				out.append("il comando \"%s\" sulla lastra %d" % [key.shown(), k + 1])
	return out


func _rect(text: Array) -> Rect2:
	return Rect2((text[2] as Vector2).x, (text[2] as Vector2).y - text[1] * 0.72, Enamel.wide(text[0], text[1]), text[1] * 0.9)


# Niente di sbagliato, guardando ogni scelta della pagina.
func _all_wrong() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for k: int in _screen.choice_count():
		_screen.look_at_choice(k)
		out.append_array(_page_wrong())
	_screen.look_at_choice(0)
	return out


func _clean(what: String) -> void:
	var wrong: PackedStringArray = _all_wrong()
	_check(wrong.is_empty(), "%s: tutto si legge, ci sta e non si copre%s" % [what, "" if wrong.is_empty() else ": " + "; ".join(wrong.slice(0, 4))])


func _check_offers() -> void:
	# Tre mostri in campo, riserva vuota: c'è posto.
	_send_squad(3, 3, 2)
	_screen.on_pact_changed(true)
	_screen.on_offers_shown(7, _kind, _offers.slice(0, 3))
	await _frames(2)
	var line: MonsterData = _kind.monster
	var board: PactBoard = _screen.board()
	_check(_screen.shown_page() == "offerte" and board.shown_title() == "Il patto" and board.shown_hint().contains(line.name_at(0)), "in alto \"%s\", sotto \"%s\"" % [board.shown_title(), board.shown_hint()])
	_check(board.shown_name() == line.name_at(0) and board.shown_picture() == line.sprite_at(0) and board.shown_info().contains("va in riserva, al livello 4") and board.shown_info().contains("Firma: ") and board.shown_info().contains(PactScreen.ROOM_TEXT) and board.shown_info().contains("Indole: "),
			"la creatura: %s, \"%s\"; entra al livello più basso di chi è in campo, e c'è posto" % [board.shown_name(), board.shown_info()])
	var slabs: Array[ChoiceSlab] = _screen.slabs()
	_check(slabs.size() == 3 and slabs[0].facts.title == _offers[0].display_name and slabs[0].facts.sentence == _offers[0].cost_text and slabs[0].lit and not slabs[1].lit, "tre lastre, una per offerta, col nome e la frase del costo; accesa la prima")
	_clean("offerte")
	# I numeri dei prezzi: quelli che i sistemi applicano (vita 100 → 80, Focus 100 → 80, carica 45 → 0).
	_check(_row(0) == "Vita massima 100 › %d" % maxi(roundi(100 * (1.0 - _offers[0].amount)), 1) and _row(1) == "Focus massimo 100 › %s" % ChoiceFacts.number(maxf(100.0 - _offers[1].amount, 0.0)) and _row(2) == "Carica dell'All-Out 45 › 0",
			"i prezzi coi numeri: %s / %s / %s" % [_row(0), _row(1), _row(2)])
	_screen.on_offers_shown(7, _kind, _offers.slice(3, 6))
	await _frames(2)
	_check(_row(0) == "Livello di %s 6 › %d" % [line.name_at(0), maxi(6 - roundi(_offers[3].amount), 1)], "Patto del compagno: paga il mostro in campo col livello più alto (%s)" % _row(0))
	_check(_row(1) == "Livello a cui entra 4 › 1" and _row(2) == "Scelte di level-up saltate 1", "Patto puro e della rinuncia: %s / %s" % [_row(1), _row(2)])
	_clean("le altre tre offerte")
	# Il ritardo conta da quando il patto si apre: lo si riapre qui, per non
	# dipendere da quanto ci hanno messo i controlli di prima.
	_screen.on_pact_changed(true)
	await _press_key(KEY_2)
	_check(_picked_offers.is_empty(), "un tasto premuto subito non sceglie")
	await _settle()
	await _press_key(KEY_2)
	await _click(_screen.click_point(0))
	_check(_picked_offers == [1, 0], "tasto 2 e clic sulla prima lastra: scelte la seconda e la prima offerta")
	await _press_key(KEY_D)
	await _press_key(KEY_D)
	await _press_key(KEY_ENTER)
	_check(_screen.look() == 2 and _picked_offers == [1, 0, 2], "D due volte e Invio: la terza offerta")
	await _click(_screen.click_point(-1))
	await _press_key(KEY_ESCAPE)
	_check(_declines == 2, "clic su \"Rifiuta\" ed Esc: rifiutato due volte")


func _check_monsters() -> void:
	# Riserva piena: cinque mostri, tre in campo e due in riserva.
	_send_squad(5, 3, 0)
	_screen.on_offers_shown(7, _kind, _offers.slice(0, 3))
	await _frames(2)
	_check(_screen.board().shown_info().contains(PactScreen.FULL_TEXT) and _screen.board().shown_info().contains("prende posto e livello di chi lasci"), "a riserva piena le offerte dicono che dovrai lasciare un mostro")
	_clean("offerte a riserva piena")
	_screen.on_replacement_asked(7, _kind, _offers[0])
	await _frames(2)
	var row: PactRow = _screen.row()
	var line: MonsterData = _kind.monster
	_check(_screen.shown_page() == "mostri" and row.visible and not _screen.board().visible and row.shown_title() == "Chi lasci per %s?" % line.name_at(0) and row.shown_hint().begins_with(_offers[0].display_name), "in alto \"%s\", sotto \"%s\"" % [row.shown_title(), row.shown_hint()])
	var texts: PackedStringArray = _screen.shown_card_texts()
	_check(row.entries().size() == 5 and texts[0].contains("Stessa linea") and not texts[1].contains("Stessa linea") and texts[2].contains("In campo") and texts[3].contains("In riserva") and texts[2].contains("Stadio 2 · Liv. 5"), "cinque mostri: campo e riserva, stadio e livello, la stessa linea segnata")
	_screen.look_at_choice(2)
	var said: String = _screen.shown_texts()
	var passive: PassiveData = (load("res://data/monsters/talpa_geode.tres") as MonsterData).passives[0]
	_check(said.contains("livello 5") and said.contains("2 carte sulle mosse") and said.contains("stadio 2") and said.contains(passive.full_text()) and _screen.shown_warning() == PactScreen.WARNING_TEXT and row.entries()[2].place == "Livello 5", "di quello guardato si legge tutto: livello, stadio, carte, passiva intera e l'avviso")
	_check(row.shown_comes() == line.sprite_at(0), "e, piccola, c'è la creatura che entra")
	await _settle()
	await _hover(_screen.click_point(3))
	_check(row.cursor() == 3 and _screen.shown_texts().contains("in riserva · stadio 1 · livello 3"), "mouse sul quarto: si legge lui")
	_check(_screen.back_key() == "Esc", "con più di tre mostri \"Indietro\" è solo Esc")
	_clean("chi lasci, cinque mostri")
	await _settle()
	await _press_key(KEY_4)
	await _click(_screen.click_point(1))
	_check(_picked_slots == [3, 1], "tasto 4 e clic sul secondo: scelti il quarto e il secondo mostro")
	await _press_key(KEY_D)
	await _press_key(KEY_ENTER)
	_check(_picked_slots == [3, 1, 2], "D e Invio: il terzo")
	await _click(_screen.click_point(-1))
	_check(_backs == 1, "clic su \"Esc Indietro\": torna alle offerte")
	for count: int in [2, 3, 4, 6]:
		_send_squad(count, mini(count, 4), 0)
		_screen.on_replacement_asked(7, _kind, _offers[3])
		await _frames(2)
		_clean("chi lasci, %d mostri" % count)


func _check_moves() -> void:
	_send_squad(3, 3, 2)
	_screen.on_moves_asked(7, _kind, _offers[0], 3)
	await _frames(2)
	var line: MonsterData = _kind.monster
	var board: PactBoard = _screen.board()
	var texts: PackedStringArray = _screen.shown_moves_texts()
	var all: String = " ".join(board.texts().map(func(text: Array) -> String: return text[0]))
	_check(_screen.shown_page() == "mosse" and board.shown_title() == "Le mosse di %s" % line.name_at(0) and texts[1].ends_with("va in riserva") and board.shown_hint().contains("va in riserva") and board.shown_hint().contains("scegli 2 mosse") and all.contains("Firme: %s" % line.signature_moves_at(0)[0].display_name) and all.contains(PactScreen.MOVES_TEXT), "in alto \"%s\", sotto \"%s\", in fondo le firme" % [board.shown_title(), board.shown_hint()])
	var slabs: Array[ChoiceSlab] = _screen.slabs()
	var choices: Array[TechniqueData] = _screen.move_choices()
	_check(slabs.size() == choices.size() and slabs[0].key_text == "Q" and slabs[3].key_text == "F" and slabs[5].key_text == "Y" and slabs[0].picked == 1 and slabs[1].picked == 1 and slabs[2].picked == 0 and slabs[0].brief.begins_with("Presa") and not slabs[2].brief.begins_with("Presa"), "una lastra per mossa coi tasti Q, E, R, F, T, Y; le prime due accese e \"Presa\"")
	await _hover(_screen.click_point(4))
	_check(_screen.look() == 4 and board.shown_info().contains(choices[4].display_name) and board.shown_info().contains(TechniqueInfo.duel_line(choices[4])), "sotto il mouse, in alto cosa fa %s, anche nel duello" % choices[4].display_name)
	_clean("mosse d'inizio")
	await _settle()
	await _press_key(KEY_Q)
	_check(_screen.picked_moves() == [choices[1]] and slabs[0].picked == 0 and texts != _screen.shown_moves_texts() and _screen.shown_moves_texts()[4].contains("manca") and _screen._confirm_key.shown().contains("manca"), "Q lascia la prima: ne manca una (\"%s\")" % _screen.shown_moves_texts()[4])
	_clean("mosse, una in meno")
	await _click(_screen.click_point(-2))
	_check(_picked_moves.is_empty() and _screen.move_refusals() == 1, "con una mossa sola \"Stringi il patto\" è rifiutato")
	await _press_key(KEY_S)
	_check(_screen.look() == 2 and _screen.picked_moves() == [choices[1]], "S guarda quella sotto, senza prenderla")
	await _click(_screen.click_point(2))
	await _press_key(KEY_ENTER)
	var want: Array[TechniqueData] = [choices[1], choices[2]]
	_check(_picked_moves.size() == 1 and _picked_moves[0] == want and slabs[2].picked == 1, "clic sulla terza, poi Invio: patto stretto con %s e %s" % [choices[1].display_name, choices[2].display_name])
	await _click(_screen.click_point(-1))
	_check(_backs == 2, "clic su \"Indietro\": torna a chi lasciare")
	_screen.on_pact_changed(false)
	_check(_screen.shown_page() == "", "finito il patto la schermata si chiude")


# Coi colpi legati: il carattere sulle mosse d'inizio di chi arriva, le gemme di
# chi si lascerebbe.
func _check_links() -> void:
	_screen.links_config = LINKS
	_screen.on_pact_changed(true)
	_send_squad(3, 3, 2)
	_screen.on_moves_asked(7, _kind, _offers[0], 3)
	await _frames(2)
	var choices: Array[TechniqueData] = _screen.move_choices()
	var ok: bool = _screen.slabs().size() == choices.size()
	for k: int in choices.size():
		_screen.look_at_choice(k)
		ok = ok and _screen.slabs()[k].brief.contains("%s  ·  %s" % [choices[k].character.display_name, TechniqueInfo.trains_short(choices[k])]) and _screen.board().shown_info().contains(TechniqueInfo.character_line(choices[k])) and _screen.shown_card_texts()[k].contains(choices[k].character.display_name)
	_check(ok, "mosse d'inizio: ognuna col suo carattere e la statistica, e in alto cosa fa il carattere")
	_clean("mosse d'inizio col carattere")
	_send_squad(3, 3, 0)
	var owners: PackedInt32Array = _screen.get("_owner_slots")
	_send_gems(owners.find(1), 1)
	_screen.on_replacement_asked(7, _kind, _offers[0])
	await _frames(2)
	_screen.look_at_choice(1)
	var said: String = _screen.shown_texts()
	_screen.look_at_choice(0)
	_check(said.contains("Gemme che perdi: %s su " % LINKS.gems[1].display_name) and _screen.shown_card_texts()[1].contains(LINKS.gems[1].display_name) and not _screen.shown_texts().contains("Gemme che perdi"), "chi lasci: si legge quali gemme si perdono")
	_clean("chi lasci, con una gemma")


# La gemma which sulla mossa del posto at, e su quante ne ha (all).
func _send_gems(at: int, which: int, everywhere: bool = false) -> void:
	var gems: Array[MoveGemData] = []
	gems.resize((_screen.get("_owner_slots") as PackedInt32Array).size())
	for k: int in gems.size():
		if k == at or everywhere:
			gems[k] = LINKS.gems[which]
	_screen.on_technique_gems_changed(gems)


func _check_passives() -> void:
	var picks: Array[int] = []
	_screen.passive_picked.connect(func(index: int) -> void: picks.append(index))
	var line: MonsterData = _kind.monster
	_screen.on_passives_asked(7, _kind, _offers[0], _all_passives(line))
	await _frames(2)
	_check(_screen.shown_page() == "passive" and _screen.slabs().size() == 3 and _screen.shown_texts().contains(PactScreen.KEEP_TEXT) and _screen.slabs()[2].brief.begins_with("Nascosta"), "creatura rara: tre passive, la terza nascosta")
	await _settle()
	await _press_key(KEY_3)
	await _press_key(KEY_A)
	await _press_key(KEY_ENTER)
	_check(picks == [2, 2], "tasto 3, poi A (dall'altra parte) e Invio: la nascosta tutte e due le volte (%s)" % [picks])
	await _press_key(KEY_4)
	_check(_backs == 3, "tasto 4: indietro")


func _all_passives(line: MonsterData) -> Array[PassiveData]:
	var all: Array[PassiveData] = line.passives.duplicate()
	all.append(line.hidden_passive)
	return all


# Ogni creatura del gioco, in tutte le pagine, con ogni prezzo e coi segreti della mappa.
func _check_everything() -> void:
	var notes: Dictionary[TypeData, String] = {}
	for file: String in LINES:
		notes[(load("res://data/monsters/%s.tres" % file) as MonsterData).primary_type] = "Rompe la Palude di miasmi: 2 sulla mappa"
	_screen.on_keys_changed(notes)
	for file: String in LINES:
		var line: MonsterData = load("res://data/monsters/%s.tres" % file) as MonsterData
		var kind: EnemyData = _kind.duplicate()
		kind.monster = line
		var wrong: PackedStringArray = PackedStringArray()
		_send_squad(6, 4, 0)
		_send_gems(0, 2, true)
		for k: int in _offers.size():
			_screen.on_offers_shown(7, kind, [_offers[k], _offers[(k + 1) % 6], _offers[(k + 2) % 6]])
			wrong.append_array(_all_wrong())
		_screen.on_replacement_asked(7, kind, _offers[2])
		wrong.append_array(_all_wrong())
		_screen.on_passives_asked(7, kind, _offers[2], _all_passives(line))
		wrong.append_array(_all_wrong())
		_screen.on_moves_asked(7, kind, _offers[2], 2)
		wrong.append_array(_all_wrong())
		# Chi il secondo elemento lo prende evolvendo, appena catturato ne ha uno solo: niente da scegliere.
		if line.elements(0).size() > 1:
			await _settle()
			var at: int = _screen.move_choices().find_custom(func(move: TechniqueData) -> bool: return move.owner_element)
			await _press_key(KEY_J)
			_check(_screen.slabs()[at].tones == Enamel.element(line.secondary_type) and _screen._element_key.shown().contains(line.secondary_type.display_name), "%s: J passa al secondo elemento per %s" % [line.name_at(0), _screen.move_choices()[at].display_name])
			wrong.append_array(_all_wrong())
			await _press_key(KEY_J)
			_check(_screen.slabs()[at].tones == Enamel.element(line.primary_type), "J di nuovo torna al primo")
		_check(wrong.is_empty(), "%s in tutte le pagine%s" % [line.name_at(0), "" if wrong.is_empty() else ": " + "; ".join(wrong.slice(0, 4))])
		await _frames(1)


# Le foto di ogni pagina.
func _shoot(folder: String) -> void:
	# Disegna solo i fotogrammi delle foto: vuole --fixed-fps 60.
	RenderingServer.render_loop_enabled = false
	_screen.links_config = LINKS
	var background: TextureRect = TextureRect.new()
	background.texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://docs/bozze/interfaccia/15_mentre_giochi/sorgenti/0024_0_pulita.jpg"))) if FileAccess.file_exists("res://docs/bozze/interfaccia/15_mentre_giochi/sorgenti/0024_0_pulita.jpg") else null
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	move_child(background, 0)
	for file: String in LINES:
		_kind = _kind.duplicate()
		_kind.monster = load("res://data/monsters/%s.tres" % file) as MonsterData
		await _pose(1)
		await _picture("%s/offerta_%s.png" % [folder, file])
	for pose: int in [1, 2, 3, 4, 5]:
		await _pose(pose)
		await _picture("%s/patto_%d.png" % [folder, pose])


func _picture(file: String) -> void:
	await _frames(60)
	RenderingServer.render_loop_enabled = true
	await _frames(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(file)
	RenderingServer.render_loop_enabled = false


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
		5:
			_send_squad(3, 3, 2)
			_screen.on_passives_asked(7, _kind, _offers[0], _all_passives(_kind.monster))
		_:
			_send_squad(6, 4, 0)
			_screen.on_offers_shown(7, _kind, _offers.slice(0, 3))
			_screen.on_replacement_asked(7, _kind, _offers[0])
