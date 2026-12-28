extends Node
## Prova della schermata dell'evoluzione nella veste smalto (passo S5). Solo la schermata: la prova le dà gli
## stessi messaggi che le arrivano in partita (la talpa che evolve allo stadio 2, senza strade e con tre strade,
## prima con un posto libero e poi coi posti pieni e una mossa potenziata) e controlla quello che si legge, le
## strade coi numeri prima e dopo, la pagina della firma con le carte perse, tasti, mouse, clic ed Esc; poi, per
## ogni linea, evoluzione e strada del gioco, che le scritte ci stiano e non si coprano. Quando si apre e cosa
## succede dopo lo provano test_evolution e test_learn_moves.
## Scena: scenes/tests/test_evolution_screen.tscn. Opzioni dopo "--": --quit-at-end; --pose=1 (le strade),
## --pose=2 (la firma coi posti pieni), --pose=3 ("Continua"); --shots=<cartella>.

const MOLE: int = 0
const LINKS: LinksConfig = preload("res://data/config/links.tres")
const WIDE: MonsterStatsConfig = preload("res://data/config/monster_stats_wide.tres")
const LINES: Array[String] = ["furetto_mascherato", "medusa_ciclope", "talpa_geode", "colibri_vortice", "tartaruga_cyborg", "lumaca_felce", "lemure", "tasso_occhi"]
const VIEW: Vector2 = Vector2(1920.0, 1080.0)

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
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--word="):
			EnamelWord.look = int(arg.trim_prefix("--word=")) as EnamelWord.Look
	var pose: int = 0
	var shots: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pose="):
			pose = int(arg.trim_prefix("--pose="))
		elif arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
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
	if shots != "":
		await _shoot(shots)
		get_tree().quit()
		return
	if pose > 0:
		await _pose(pose)
		return
	await _check_continue()
	await _check_paths()
	await _check_signature()
	await _check_links()
	await _check_everything()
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


# Cosa non va nella pagina aperta: scritte piccole, fuori posto, una sopra l'altra.
func _page_wrong() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var board: EvolutionBoard = _screen.board()
	var free: Array = []
	for text: Array in board.texts():
		free.append([text[0], text[1], Rect2((text[2] as Vector2).x, (text[2] as Vector2).y - text[1] * 0.72, Enamel.wide(text[0], text[1]), text[1] * 0.9)])
	var letters: Array[Array] = board.letters()
	var first: PackedVector2Array = letters[0][5]
	var last: PackedVector2Array = letters[-1][5]
	free.append([board.shown_name(), 60, Rect2(first[0].x, first[0].y + 20.0, last[2].x - first[0].x, 130.0)])
	var keys: Array[ChoiceKey] = []
	if _screen.shown_page() == "firma":
		keys.append(_screen._back_button)
		if _screen._keep_button.visible:
			keys.append(_screen._keep_button)
	for k: int in free.size():
		var rect: Rect2 = free[k][2]
		if free[k][1] < Enamel.CONFIG.smallest:
			out.append("\"%s\" piccola" % free[k][0])
		if not Rect2(Vector2.ZERO, VIEW).encloses(rect):
			out.append("\"%s\" fuori (%s)" % [free[k][0], rect])
		for n: int in k:
			if (free[n][2] as Rect2).grow(-3.0).intersects(rect.grow(-3.0)):
				out.append("\"%s\" sopra \"%s\"" % [free[k][0], free[n][0]])
	var under: Array[Rect2] = []
	for k: int in _screen.slabs().size():
		var slab: ChoiceSlab = _screen.slabs()[k]
		out.append_array(SlabChecks.wrong(slab))
		under.append(Rect2(_screen._list.place_of(k), slab.size))
	for key: ChoiceKey in keys:
		under.append(key.get_global_rect())
	for k: int in under.size():
		if under[k].end.x > VIEW.x or under[k].end.y > VIEW.y - 14.0:
			out.append("il pezzo %d esce (%s)" % [k + 1, under[k]])
		for text: Array in free:
			if under[k].intersects(text[2]):
				out.append("\"%s\" sotto il pezzo %d (%s, %s)" % [text[0], k + 1, text[2], under[k]])
		for n: int in k:
			if under[n].intersects(under[k]):
				out.append("il pezzo %d sul %d" % [k + 1, n + 1])
	return out


func _all_wrong() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var start: int = _screen.look()
	for k: int in _screen.slabs().size():
		_screen.look_at_choice(k)
		out.append_array(_page_wrong())
	_screen.look_at_choice(start)
	return out


func _clean(what: String) -> void:
	var wrong: PackedStringArray = _all_wrong()
	_check(wrong.is_empty(), "%s: tutto si legge, ci sta e non si copre%s" % [what, "" if wrong.is_empty() else ": " + "; ".join(wrong.slice(0, 4))])


# Tutte le scritte dello sfondo.
func _said() -> String:
	return " ".join(_screen.board().texts().map(func(text: Array) -> String: return text[0]))


# Senza strade: si guarda il cambio e si va avanti.
func _check_continue() -> void:
	# Con un posto libero: la firma nuova entra da sola.
	_send_squad(3)
	_offer()
	await _frames(2)
	var board: EvolutionBoard = _screen.board()
	_check(_screen.shown_page() == "continua" and _said().begins_with("%s evolve in" % _data.name_at(0)) and board.shown_name() == _data.name_at(1) and board.shown_picture() == _data.sprite_at(1) and board.shown_before() == _data.name_at(0), "\"%s evolve in\", e a lettere ritagliate %s, enorme; quello di prima è piccolo" % [_data.name_at(0), board.shown_name()])
	_check(_said().contains("stadio 2") and _said().contains("%s a tutte le statistiche" % WIDE.evolution_text(1).split(" ")[0]) and _said().contains("Come ci è arrivato: livello 5"), "lo stadio, di quanto cresce e come ci è arrivato")
	_check((_screen.get("_old_name") as Label).text == _data.name_at(0) and (_screen.get("_new_name") as Label).text == _data.name_at(1), "i nomi che leggono le altre prove")
	var rows: Array[PackedStringArray] = _screen.info_rows()
	var signature: TechniqueData = _data.stage_signature_moves(1)[0]
	_check(rows.size() == 3 and rows[0] == PackedStringArray(["STADIO", "1 → 2"]) and rows[1][0] == "STATISTICHE" and rows[1][1].begins_with("+") and rows[2][1].begins_with(signature.display_name) and rows[2][1].contains("ricarica"),
			"il cambio in numeri: %s" % " / ".join(rows.map(func(row: PackedStringArray) -> String: return " ".join(row))))
	_check((_screen.get("_lines") as Label).text.contains("Firma nuova: %s" % signature.display_name) and _said().contains("Firma nuova: %s · danno " % signature.display_name), "la firma nuova coi numeri")
	var slabs: Array[ChoiceSlab] = _screen.slabs()
	var texts: PackedStringArray = _screen.shown_cards()
	_check(slabs.size() == 1 and slabs[0].lit and slabs[0].facts.title == "Continua" and slabs[0].facts.sentence == EvolutionScreen.ONLY_CHANGE_TEXT and texts.size() == 2 and texts[1].begins_with("[1] | Continua"), "una lastra sola, \"Continua\": la strada e la passiva restano quelle")
	_clean("Continua")
	await _press_key(KEY_1)
	_check(_confirmed == 0, "un tasto premuto subito non conferma")
	await _settle()
	await _press_key(KEY_2)
	_check(_confirmed == 0, "un tasto senza lastra non fa niente")
	await _click(_screen.click_point(0))
	_check(_confirmed == 1 and _picked.is_empty() and _drops.is_empty(), "clic su Continua: confermato, nessuna strada e nessuna mossa da togliere")
	_screen.on_evolution_changed(false)
	_check(_screen.shown_page() == "" and not (_screen.get("_screen") as Control).visible, "finita l'evoluzione la schermata si chiude")
	# Coi posti pieni c'è la firma, ed Esc torna qui.
	_send_squad(_moves.size())
	_offer()
	await _settle()
	await _press_key(KEY_ENTER)
	_check(_screen.shown_page() == "firma" and _confirmed == 1, "coi posti pieni Invio su Continua porta alla firma")
	await _settle()
	await _press_key(KEY_ESCAPE)
	_check(_screen.shown_page() == "continua" and _said().contains("Come ci è arrivato"), "Esc torna a Continua")
	_screen.on_evolution_changed(false)


# Con tre strade: una lastra per ognuna.
func _check_paths() -> void:
	_confirmed = 0
	_send_squad(3)
	var paths: Array[GrowthPathData] = WIDE.paths.slice(0, 3)
	_offer(paths)
	await _frames(2)
	_check(_screen.shown_page() == "strada" and _said().contains(EvolutionScreen.PATH_TEXT) and _said().contains("Come ci è arrivato") and _said().contains("Firma nuova: "), "con le strade: cosa vuol dire, la firma nuova e come ci è arrivato")
	var slabs: Array[ChoiceSlab] = _screen.slabs()
	var texts: PackedStringArray = _screen.shown_cards()
	_check(slabs.size() == paths.size() and slabs[0].facts.title == paths[0].display_name and slabs[0].facts.sentence == paths[0].sentence, "una lastra per strada, col nome e cosa vuol dire (%s, %s, %s)" % [slabs[0].facts.title, slabs[1].facts.title, slabs[2].facts.title])
	var before: int = roundi(WIDE.start_value(_data, paths[0].stat_a))
	_check(slabs[0].facts.rows.size() == 2 and slabs[0].facts.rows[0][1] == str(before) and slabs[0].facts.rows[0][2] == str(before + roundi(WIDE.stage_points + WIDE.path_points)), "e le due statistiche che salgono, prima e dopo (%s)" % slabs[0].facts.summary())
	_check(slabs[0].lit and not slabs[1].lit and not slabs[2].lit, "accesa la prima")
	_check(texts[0] == "Scegli la strada" and texts[1] == "[1] | %s | %s" % [paths[0].display_name, paths[0].stats_text()], "i testi che leggono le altre prove")
	_clean("le strade")
	await _press_key(KEY_2)
	_check(_picked.is_empty() and _confirmed == 0, "un tasto premuto subito non sceglie")
	await _settle()
	await _click(_screen.click_point(1))
	_check(_picked == [1] and _confirmed == 1 and _drops.is_empty(), "clic sulla seconda strada: scelta e confermata, nessuna mossa da togliere")
	await _press_key(KEY_S)
	await _press_key(KEY_ENTER)
	_check(_picked == [1, 2] and _screen.look() == 2, "S e Invio: la terza")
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
	_check(_screen.shown_page() == "firma" and _picked.is_empty() and _confirmed == 0 and _said().begins_with("Quale mossa lascia il posto a %s? Entra %s · danno " % [signature.display_name, signature.display_name]) and _said().contains(EvolutionScreen.WARNING_TEXT), "tasto 1 coi posti pieni: \"%s\"" % _said())
	var slabs: Array[ChoiceSlab] = _screen.slabs()
	var texts: PackedStringArray = _screen.shown_cards()
	_check(slabs.size() == 4 and slabs[0].enabled and slabs[3].enabled and slabs[0].brief.begins_with("Firma"), "quattro lastre: anche la firma di prima può lasciare il posto")
	_check(texts[0].contains("Firma nuova: %s" % signature.display_name) and texts[1].contains("◆ %s" % _moves[0].display_name) and texts[1].contains("Lascia il posto") and texts[4].contains("Lascia il posto"), "i testi che leggono le altre prove sono quelli di prima")
	_check(slabs[3].warning == "Perde 2 carte" and slabs[3].brief.contains("perde 2 carte") and slabs[1].warning == "", "la mossa potenziata due volte dice che si perdono 2 carte (\"%s\")" % slabs[3].brief)
	_check(_screen.signature_choices() == PackedInt32Array([0, 1, 2, 3]), "può lasciare il posto ognuna delle quattro")
	var keep: ChoiceKey = _screen.get("_keep_button")
	_check(keep.visible and keep.shown() == "5 Tieni queste: %s non entra" % signature.display_name, "e sotto \"%s\"" % keep.shown())
	_check(slabs[3].facts.duel == TechniqueInfo.duel_line(_moves[3]) and texts[4].contains(slabs[3].facts.duel), "ogni lastra ha la frase del duello della sua mossa (%s)" % slabs[3].facts.duel)
	_clean("la firma")
	await _settle()
	await _press_key(KEY_6)
	_check(_drops.is_empty() and _screen.shown_page() == "firma", "un tasto senza lastra non fa niente")
	await _press_key(KEY_ESCAPE)
	_check(_screen.shown_page() == "strada" and _said().contains("Come ci è arrivato"), "Esc torna alle strade")
	await _settle()
	await _press_key(KEY_1)
	await _settle()
	await _click(_screen.click_point(-1))
	_check(_screen.shown_page() == "strada", "anche il comando \"Esc Indietro\" col clic")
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
	# Col clic sul comando in fondo.
	_screen.on_evolution_changed(false)
	_drops.clear()
	_offer()
	await _settle()
	await _press_key(KEY_1)
	await _settle()
	await _click((_screen.get("_keep_button") as ChoiceKey).get_global_rect().get_center())
	_check(_drops.size() == 1 and _drops[0][2] == signature, "clic su \"Tieni queste\": la firma nuova non entra")


# Coi colpi legati: il carattere della firma nuova e delle mosse che ha, e la gemma che si perde.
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
	_check(line != "" and _said().contains(line), "la firma nuova col suo carattere (%s)" % line)
	await _settle()
	await _press_key(KEY_1)
	await _frames(2)
	var slabs: Array[ChoiceSlab] = _screen.slabs()
	var ok: bool = slabs.size() == 4
	for k: int in slabs.size():
		ok = ok and slabs[k].facts.duel == MoveChoice.notes(_moves[k], LINKS) and _screen.shown_cards()[k + 1].contains(_moves[k].character.display_name)
	_check(ok and slabs[3].warning == "Perde 2 carte e la gemma %s" % LINKS.gems[1].display_name and slabs[2].warning == "", "quale mossa lascia: carattere su ogni lastra, e la gemma che si perde (\"%s\")" % slabs[3].warning)
	_check(_said().contains(line), "e resta scritto il carattere della firma che entra")
	_clean("la firma, con carattere e gemma")
	# I numeri della mossa che lascia, col prezzo della sua gemma.
	var plain: Array[PackedStringArray] = MoveChoice.numbers(_moves[3], _screen._taken(_moves[3]), _screen._upgrades())
	var priced: Array = []
	for id: MoveGemData.Id in [MoveGemData.Id.RELAY, MoveGemData.Id.LONG_THREAD]:
		gems[3] = LINKS.gems.filter(func(g: MoveGemData) -> bool: return g.id == id)[0]
		_screen.on_technique_gems_changed(gems)
		_screen._show_signature_page()
		var rows: Array[PackedStringArray] = _screen.slabs()[3].facts.rows
		priced.append([rows[0][2], rows[1][2]])
	var damage: float = plain[0][1].to_float()
	var recharge: float = plain[1][1].to_float()
	_check(absf(priced[0][0].to_float() - damage * 0.5) <= 0.1 and priced[0][1] == plain[1][1] and priced[1][0] == plain[0][1] and absf(priced[1][1].to_float() - recharge * 1.5) <= 0.1, "con Staffetta metà danno, con Filo lungo ricarica una volta e mezza (%s, senza %s)" % [priced, plain])
	_screen.on_evolution_changed(false)


# Ogni linea, ogni evoluzione (anche quella che salta uno stadio) e ogni strada.
func _check_everything() -> void:
	var talpa: MonsterData = _data
	for file: String in LINES:
		_data = load("res://data/monsters/%s.tres" % file) as MonsterData
		_moves = _data.signature_moves_at(0).duplicate()
		for move: TechniqueData in _data.first_start_moves(6):
			if _moves.size() < 4 and not _moves.has(move):
				_moves.append(move)
		_send_squad(_moves.size())
		var gems: Array[MoveGemData] = []
		for k: int in _moves.size():
			gems.append(LINKS.gems[2])
		_screen.on_technique_gems_changed(gems)
		var wrong: PackedStringArray = PackedStringArray()
		for change: Array in [[0, 1], [1, 2], [0, 2]]:
			for first: int in WIDE.paths.size():
				var paths: Array[GrowthPathData] = []
				for k: int in 3:
					paths.append(WIDE.paths[(first + k) % WIDE.paths.size()])
				_screen.on_paths_offered(paths)
				_screen.on_evolution_offered(MOLE, _data, change[0], change[1], "si è salvata due volte da sola restando sotto metà vita")
				wrong.append_array(_all_wrong())
			var none: Array[GrowthPathData] = []
			_screen.on_paths_offered(none)
			_screen.on_evolution_offered(MOLE, _data, change[0], change[1], "livello 12")
			wrong.append_array(_all_wrong())
			_screen._page_seconds = 1.0
			_screen._pick(0)
			if _screen.shown_page() == "firma":
				wrong.append_array(_all_wrong())
			_screen.on_evolution_changed(false)
		_check(wrong.is_empty(), "%s: le evoluzioni, le strade e la firma%s" % [_data.name_at(0), "" if wrong.is_empty() else ": " + "; ".join(wrong.slice(0, 4))])
		await _frames(1)
	_data = talpa


func _pose(pose: int) -> void:
	_screen.on_evolution_changed(false)
	_screen.links_config = LINKS
	_send_squad(_moves.size())
	if pose == 3:
		_offer()
	else:
		_offer(WIDE.paths.slice(0, 3))
	if pose == 2:
		await _settle()
		await _press_key(KEY_1)


# Le foto di ogni pagina, con tre linee diverse.
func _shoot(folder: String) -> void:
	# Disegna solo i fotogrammi delle foto: vuole --fixed-fps 60.
	RenderingServer.render_loop_enabled = false
	for file: String in ["talpa_geode", "lemure", "medusa_ciclope"]:
		_data = load("res://data/monsters/%s.tres" % file) as MonsterData
		_moves = _data.signature_moves_at(0).duplicate()
		_moves.append_array(_data.first_start_moves(3))
		for pose: int in ([1, 2, 3] if file == "talpa_geode" else [1]):
			await _pose(pose)
			await _frames(60)
			RenderingServer.render_loop_enabled = true
			await _frames(2)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/evoluzione_%s_%d.png" % [folder, file, pose])
			RenderingServer.render_loop_enabled = false
