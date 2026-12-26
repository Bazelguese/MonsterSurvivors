extends Node
## Prova della scelta della squadra nello stile "Manifesto" (passo M5 del
## piano in docs/DIARIO.md). Solo la schermata: sceglie mostri, classe, passive
## e mosse coi tasti e col mouse e controlla poster, caselle, linguette, quello
## che parte alla fine. Le regole (quanti mostri per classe, le mosse d'inizio)
## le provano test_class_squads e test_start_moves.
## Scena: scenes/tests/test_squad_screen.tscn. Opzioni dopo "--":
## --quit-at-end; --pose=1 (niente scelto), --pose=2 (tre mostri e la classe),
## --pose=3 (quattro mostri, Stratega); con --shot=<file> fotografa la posa e chiude.

const LINKS: LinksConfig = preload("res://data/config/links.tres")

@onready var _select: SquadSelect = $SquadSelect

var _squads: Array = []
var _passives: Array = []
var _moves: Array = []
var _classes: Array[ClassData] = []
var _refused: int = 0
var _checks: int = 0
var _failed: int = 0


func _ready() -> void:
	var pose: int = 0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pose="):
			pose = int(arg.trim_prefix("--pose="))
	_select.squad_chosen.connect(func(monsters: Array[MonsterData]) -> void: _squads.append(monsters))
	_select.passives_chosen.connect(func(passives: Array[PassiveData]) -> void: _passives.append(passives))
	_select.start_moves_chosen.connect(func(moves: Array) -> void: _moves.append(moves))
	_select.class_chosen.connect(func(tamer_class: ClassData) -> void: _classes.append(tamer_class))
	_select.choice_refused.connect(func() -> void: _refused += 1)
	await get_tree().process_frame
	await get_tree().process_frame
	print("Prova della scelta della squadra")
	if pose > 0:
		RenderingServer.render_loop_enabled = not "--shot=" in " ".join(OS.get_cmdline_user_args())
		await _pose(pose)
		return
	await _check_all()
	await _check_links()
	_check_class_lines()
	print("Scelta della squadra: %s (%d controlli%s)." % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON TORNA", _checks, "" if _failed == 0 else ", %d sbagliati" % _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failed == 0 else 1)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("  %s %s" % ["ok" if ok else "NO", what])


# Le righe della classe: una per l'orda e una per il duello, intere, sopra il pulsante.
func _check_class_lines() -> void:
	for k: int in _select.roster.classes.size():
		var data: ClassData = _select.roster.classes[k]
		_check(_select.class_text(k).contains(data.bonus_text) and _select.class_text(k).contains(data.duel_text), "%s: si leggono la frase dell'orda e quella del duello" % data.display_name)
		var lines: Array[Rect2] = _select.class_line_rects(k)
		_check(lines.size() == 4 and lines.all(func(line: Rect2) -> bool: return line.size.x > 0.0 and line.position.y > 0.0), "%s: quattro righe" % data.display_name)
		for line: Rect2 in lines:
			_check(not line.intersects(_select.start_rect()), "%s: la riga non va sotto il pulsante (%s, %s)" % [data.display_name, line, _select.start_rect()])


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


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


func _center(tile: Control) -> Vector2:
	return tile.get_global_rect().get_center()


func _fit(tiles: Array[ChoiceTile]) -> bool:
	var view: Vector2 = get_viewport().get_visible_rect().size
	for tile: ChoiceTile in tiles:
		if tile.get_global_rect().position.x < 0.0 or tile.get_global_rect().end.x > view.x or tile.get_global_rect().end.y > view.y:
			return false
		for text: Array in tile.measured_texts():
			if float(text[2]) > float(text[3]) + 0.5:
				return false
	return true


# I comandi piccoli in alto: dentro lo schermo, nessuno sopra un altro, né sopra le
# caselle dei mostri, né sopra il titolo o la frase sotto il titolo, e ognuno apre
# una scena che esiste.
func _commands_ok() -> bool:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var minis: Array[ChoiceMini] = _select.commands()
	var header: ChoiceHeader = _select.header()
	var title_left: float = view.x * 0.5 + ChoiceHeader.RIGHT - ElectricUi.text_width(ElectricUi.title_font(), header.shown_title(), SquadSelect.HEADER_SIZE, 3.0)
	var hint_top: float = ChoiceHeader.TITLE_BASE + (SquadSelect.HEADER_SIZE - ChoiceHeader.NORMAL_SIZE) * 0.66 + ChoiceHeader.HINT_BELOW - ChoiceHeader.HINT_SIZE
	# La prima riga di comandi sta sopra il titolo: lì può allargarsi.
	var title_top: float = ChoiceHeader.TITLE_BASE + (SquadSelect.HEADER_SIZE - ChoiceHeader.NORMAL_SIZE) * 0.66 - SquadSelect.HEADER_SIZE * 0.75
	for k: int in minis.size():
		var box: Rect2 = minis[k].get_global_rect()
		if box.position.x < 0.0 or box.position.y < 0.0 or box.end.x > view.x or (box.end.x > title_left and box.end.y > title_top) or box.end.y > hint_top:
			return false
		for other: int in range(k + 1, minis.size()):
			if box.intersects(minis[other].get_global_rect()):
				return false
		for tile: ChoiceTile in _select.roster_tiles():
			if box.intersects(tile.get_global_rect()):
				return false
	for scene: String in _select.command_scenes():
		if not ResourceLoader.exists(scene):
			return false
	return minis.size() == _select.command_scenes().size()


func _lit(tiles: Array[ChoiceTile]) -> PackedInt32Array:
	var list: PackedInt32Array = PackedInt32Array()
	for k: int in tiles.size():
		if tiles[k].chosen:
			list.append(k)
	return list


func _check_all() -> void:
	var roster: RosterData = _select.roster
	var poster: ChoicePoster = _select.poster()
	var header: ChoiceHeader = _select.header()
	var tiles: Array[ChoiceTile] = _select.roster_tiles()
	var keys: PackedStringArray = PackedStringArray()
	for mini: ChoiceMini in _select.commands():
		keys.append(mini.key_text)
	_check(keys == PackedStringArray(["B", "M", "N", "V"]) and _select.map_view_scene.ends_with("test_map_view.tscn") and _select.canyon_game_scene.ends_with("test_canyon_game.tscn") and InputMap.has_action(&"open_map_view") and InputMap.has_action(&"open_canyon_game") and _select.other_game_scene.ends_with("/moor.tscn") and InputMap.has_action(&"open_other_game") and _commands_ok(), "in alto i comandi %s (duello di prova, vetrina del canyon, partita nel canyon, la brughiera): si leggono, non si coprono, e le loro scene esistono" % ", ".join(keys))
	# All'apertura: niente scelto.
	_check(header.shown_title() == "La squadra" and header.shown_hint().begins_with("Scegli ") and tiles.size() == roster.monsters.size() and _fit(tiles) and _lit(tiles).is_empty(), "in alto \"%s\"; %d caselle di mostri dentro lo schermo, nessuna accesa" % [header.shown_title(), tiles.size()])
	_check(tiles[0].key_text == "1" and tiles[0].title == roster.monsters[0].name_at(0) and tiles[0].picture == roster.monsters[0].sprite_at(0) and poster.shown_name() == roster.monsters[0].name_at(0), "ogni casella ha tasto, faccina e nome; il poster mostra il primo (%s)" % poster.shown_name())
	_check(not _select.can_start() and _select.status_text().begins_with("Mostri scelti: 0 di") and _select.move_tiles().is_empty() and _select.tab_tiles().is_empty() and _select.preview_tiles().size() == roster.monsters[0].passives_at(0).size() + roster.monsters[0].start_move_choices().size() and _fit(_select.preview_tiles()), "non si parte: \"%s\"; niente da scegliere finché non c'è un mostro, ma passive e mosse del primo si leggono" % _select.status_text())
	# Il mouse su un mostro: il poster lo mostra, con ruolo, zona e firma.
	await _hover(_center(tiles[4]))
	var fifth: MonsterData = roster.monsters[4]
	_check(poster.shown_name() == fifth.name_at(0) and poster.shown_picture() == fifth.sprite_at(0) and poster.shown_info().contains(fifth.role) and poster.shown_info().contains("zona: ") and poster.shown_detail().contains("Firma ◆ ") and _select.loadout_head().begins_with(fifth.name_at(0)) and _select.preview_tiles()[fifth.passives_at(0).size()].title == fifth.start_move_choices()[0].display_name, "mouse sul quinto mostro: il poster dice \"%s\", e sotto si leggono le sue mosse" % poster.shown_info())
	# Scelta coi tasti e col clic: classe, tre mostri.
	await _press_key(KEY_Z)
	await _press_key(KEY_1)
	await _press_key(KEY_3)
	await _click(_center(tiles[6]))
	var classes: Array[ChoiceTile] = _select.class_tiles()
	_check(_select._selected() == PackedInt32Array([0, 2, 6]) and _lit(tiles) == PackedInt32Array([0, 2, 6]) and tiles[2].mark == "2°" and tiles[6].mark == "3°" and _lit(classes) == PackedInt32Array([0]) and _fit(classes), "Z, 1, 3 e clic sul settimo: tre mostri accesi col loro posto, la prima classe accesa")
	_check(_select.can_start() and _select.status_text().begins_with("Tutto pronto") and _select.current_monster() == 6, "si può partire (\"%s\"); si guarda l'ultimo scelto" % _select.status_text())
	await _press_key(KEY_5)
	_check(_refused == 1 and _select._selected().size() == 3, "un quarto mostro con la squadra piena: rifiutato")
	# Passiva e mosse di un mostro alla volta.
	var tabs: Array[ChoiceTile] = _select.tab_tiles()
	var current: MonsterData = roster.monsters[6]
	_check(tabs.size() == 3 and _lit(tabs) == PackedInt32Array([2]) and _select.loadout_head().begins_with(current.name_at(0)) and _select.passive_tiles().size() == current.passives_at(0).size() and _select.move_tiles().size() == current.start_move_choices().size(), "tre linguette, accesa quella di %s: sotto le sue %d passive e %d mosse (\"%s\")" % [current.name_at(0), _select.passive_tiles().size(), _select.move_tiles().size(), _select.loadout_head()])
	_check(_lit(_select.passive_tiles()) == PackedInt32Array([0]) and _lit(_select.move_tiles()) == PackedInt32Array([0, 1]) and _select.move_tiles()[0].key_text == "Q" and _fit(_select.passive_tiles()) and _fit(_select.move_tiles()) and _fit(tabs), "già scelte la prima passiva e le prime due mosse (Q, E); tutto dentro lo schermo, le scritte nelle caselle")
	await _press_key(KEY_A)
	_check(_select.current_monster() == 2 and _lit(_select.tab_tiles()) == PackedInt32Array([1]) and poster.shown_name() == roster.monsters[2].name_at(0), "A: si guarda il mostro prima (%s), e il poster lo segue" % poster.shown_name())
	await _click(_center(_select.tab_tiles()[0]))
	await _frames(2)
	_check(_select.current_monster() == 0 and _select.loadout_head().begins_with(roster.monsters[0].name_at(0)), "clic sulla prima linguetta: si guarda %s" % roster.monsters[0].name_at(0))
	# Cambia passiva e mosse del primo.
	var first: MonsterData = roster.monsters[0]
	await _click(_center(_select.passive_tiles()[1]))
	await _frames(2)
	_check(_lit(_select.passive_tiles()) == PackedInt32Array([1]) and poster.shown_detail().contains(first.passives_at(0)[1].display_name), "clic sulla seconda passiva: accesa, e il poster la dice")
	await _press_key(KEY_Q)
	_check(_lit(_select.move_tiles()) == PackedInt32Array([1]) and not _select.can_start() and _select.status_text().contains(first.name_at(0)), "Q lascia la prima mossa: non si parte (\"%s\")" % _select.status_text())
	await _click(_center(_select.move_tiles()[2]))
	await _frames(2)
	var choices: Array[TechniqueData] = first.start_move_choices()
	_check(_select.moves_for(0) == [choices[1], choices[2]] and _lit(_select.move_tiles()) == PackedInt32Array([1, 2]) and _select.can_start(), "clic sulla terza: le mosse sono %s e %s" % [choices[1].display_name, choices[2].display_name])
	await _hover(_center(_select.move_tiles()[3]))
	_check(TechniqueInfo.duel_line(choices[3]) == "" or poster.shown_detail().contains(TechniqueInfo.duel_line(choices[3])), "mouse sulla quarta mossa: il poster dice cosa fa nel duello")
	_check(TechniqueInfo.help_line(choices[3]) != "" and poster.shown_detail().contains(TechniqueInfo.help_line(choices[3])), "e cosa fa quando attacca il boss, per intero")
	await _press_key(KEY_F)
	_check(_refused == 2, "una terza mossa con due già prese: rifiutata")
	# Le classi: quante ne porta ognuna, e cosa fanno.
	var texts_ok: bool = true
	for k: int in roster.classes.size():
		texts_ok = texts_ok and _select.class_text(k).contains("%d mostri" % roster.field_size(k)) and _select.class_text(k).contains(roster.classes[k].charge_text)
	_check(texts_ok, "ogni classe dice quanti mostri porta e le sue tre righe")
	# Stratega: un mostro in più; Cacciatore: restano i primi scelti.
	await _press_key(KEY_X)
	_check(roster.field_size(1) == 4 and not _select.can_start() and _select.status_text().contains("3 di 4"), "X: lo Stratega ne vuole 4 (\"%s\")" % _select.status_text())
	await _press_key(KEY_5)
	_check(_select._selected().size() == 4 and _select.tab_tiles().size() == 4 and _fit(_select.tab_tiles()) and _select.can_start(), "col quarto mostro si parte, e le quattro linguette stanno nello schermo")
	await _press_key(KEY_Z)
	_check(_select._selected() == PackedInt32Array([0, 2, 6]), "tornando allo Specialista resta fuori l'ultimo scelto")
	# Si parte: quello che la schermata manda.
	await _press_key(KEY_ENTER)
	var sent: bool = _squads.size() == 1 and _classes == [roster.classes[0]] and _passives.size() == 1 and _moves.size() == 1
	sent = sent and (_squads[0] as Array[MonsterData]) == [roster.monsters[0], roster.monsters[2], roster.monsters[6]]
	sent = sent and (_passives[0] as Array[PassiveData])[0] == first.passives_at(0)[1] and (_moves[0] as Array)[0] == [choices[1], choices[2]]
	_check(sent and not (_select.get("_screen") as Control).visible, "Invio: partono classe, squadra, passive e mosse scelte, e la schermata si chiude")


# Coi colpi legati: il nome del carattere sulle caselle delle mosse, la frase
# intera sul poster. Senza (i controlli di sopra) i testi sono quelli di prima.
func _check_links() -> void:
	var off: bool = _select.move_tiles().all(func(tile: ChoiceTile) -> bool: return tile.tag.begins_with("allena ") and not tile.tag.contains(" · "))
	_select.links_config = LINKS
	(_select.get("_screen") as Control).visible = true
	_select.set("_open", true)
	var roster: RosterData = _select.roster
	var ok: bool = off
	var names: PackedStringArray = PackedStringArray()
	for index: int in [0, 2, 6]:
		_select.look_at(index)
		await _frames(2)
		var choices: Array[TechniqueData] = roster.monsters[index].start_move_choices()
		var tiles: Array[ChoiceTile] = _select.move_tiles()
		for k: int in tiles.size():
			ok = ok and tiles[k].tag == "%s · %s" % [choices[k].character.display_name, TechniqueInfo.trains_short(choices[k])] and tiles[k].shown_text().contains(tiles[k].tag)
		ok = ok and _fit(tiles)
		names.append(", ".join(tiles.map(func(tile: ChoiceTile) -> String: return tile.tag)))
	_check(ok, "ogni casella di mossa dice il suo carattere (%s)" % " / ".join(names))
	var last: TechniqueData = roster.monsters[6].start_move_choices()[3]
	await _hover(_center(_select.move_tiles()[3]))
	_check(_select.poster().shown_detail().contains("%s · %s" % [last.display_name, TechniqueInfo.notes(last)]), "mouse sulla quarta mossa: il poster dice il carattere per intero")


func _pose(pose: int) -> void:
	if pose >= 2:
		await _press_key(KEY_X if pose == 3 else KEY_Z)
	elif pose == 1:
		await _hover(_center(_select.roster_tiles()[5]))
	if pose >= 2:
		for key: Key in [KEY_1, KEY_3, KEY_7]:
			await _press_key(key)
		if pose == 3:
			await _press_key(KEY_5)
		_select.look_at(0)
		await _frames(2)
		await _hover(_center(_select.move_tiles()[1]))
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			await _frames(20)
			RenderingServer.render_loop_enabled = true
			await _frames(5)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--shot="))
			get_tree().quit()
