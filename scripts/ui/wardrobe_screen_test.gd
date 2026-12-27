extends Node
## Prova del guardaroba (WardrobeScreen) nella scelta della squadra, coi tasti e col mouse veri, e di quello che
## ne esce: la scelta che parte prima della classe, i pezzi, la sciarpa, il ritratto.
## Dopo --: --quit-at-end (codice 1 se qualcosa non va); con xvfb-run --shots=<cartella> fotografa. Il ritratto si
## controlla solo con lo schermo. La partita e il duello si provano con test_tamer_game e test_duel_tamer (--look=N).

const CLASS_KEYS: Array[Key] = [KEY_Z, KEY_X, KEY_C]
## Quanti set oltre agli abiti di classe, e il posto del Palombaro.
const LAST: int = 16
const DIVER: int = 4

@onready var _select: SquadSelect = $SquadSelect

var _screen: WardrobeScreen
var _told: Array = []
var _shots: String = ""
var _checks: int = 0
var _wrong: int = 0
var _errors: ScriptErrors = ScriptErrors.new()


func _ready() -> void:
	OS.add_logger(_errors)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
	_select.look_chosen.connect(func(look: TamerLook) -> void: _told.append(look))
	_select.class_chosen.connect(func(tamer_class: ClassData) -> void: _told.append(tamer_class))
	await _frames(3)
	_screen = _select.wardrobe_screen()
	_check_data()
	await _check_opening()
	await _check_whole()
	await _check_parts()
	await _check_mouse()
	await _check_leaving()
	await _check_portrait()
	OS.remove_logger(_errors)
	_check("nessun errore in tutta la prova", _errors.count == 0, _errors.told())
	print("GUARDAROBA: %d controlli, %d sbagliati" % [_checks, _wrong])
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _wrong > 0 else 0)


func _check_data() -> void:
	var sets: Array[TamerSetData] = _select.wardrobe.sets
	_check("ogni set ha nome, frase, ritratto e i tre pezzi", sets.all(func(one: TamerSetData) -> bool:
		return one.title != "" and one.phrase != "" and one.face != null and range(3).all(func(slot: int) -> bool: return one.piece(slot) != null and one.piece(slot).slot == slot)))
	for one: ClassData in _select.roster.classes:
		_check("%s: ha i suoi abiti a pezzi e il colore della sciarpa" % one.display_name, one.tamer_set != null and one.tamer_set.of_class and one.tamer_scarf != null)
	var themes: PackedStringArray = PackedStringArray()
	for one: TamerSetData in sets:
		if not one.of_class and (themes.is_empty() or themes[-1] != one.theme):
			themes.append(one.theme)
	_check("ogni set ha il suo tema, e quelli dello stesso tema stanno vicini", themes.size() == 12 and Array(themes).all(func(one: String) -> bool: return one != "" and themes.count(one) == 1), ", ".join(themes))
	var plain: TamerLook = TamerLook.new()
	_check("senza scelta è il domatore di sempre", plain.is_plain() and plain.is_whole())
	var hunter: ClassData = _select.roster.classes[2]
	var mixed: TamerLook = plain.copy()
	mixed.put(TamerPieceData.Slot.HANDS, sets[5])
	var pieces: Array[TamerPieceData] = mixed.pieces(hunter, _select.wardrobe)
	_check("un pezzo solo: gli altri due restano della classe", not mixed.is_plain() and plain.is_plain() and pieces[0] == hunter.tamer_set.head and pieces[1] == sets[5].hands and pieces[2] == hunter.tamer_set.dress)
	_check("con la testa della classe la sciarpa è quella di sempre", mixed.scarf(hunter, _select.wardrobe) == _select.wardrobe.scarves[0])
	mixed.put(TamerPieceData.Slot.HEAD, sets[5])
	_check("con un'altra testa prende il colore della classe", mixed.scarf(hunter, _select.wardrobe) == hunter.tamer_scarf and hunter.tamer_scarf != _select.wardrobe.scarves[0])


func _check_opening() -> void:
	var tile: ChoiceTile = _select.wardrobe_tile()
	_check("accanto alle classi c'è la casella del guardaroba", tile != null and tile.key_text == "G" and tile.subtitle == "di classe" and _inside([tile]) and _select.class_tiles().all(func(one: ChoiceTile) -> bool: return not one.get_global_rect().intersects(tile.get_global_rect())))
	_check("e le sue scritte ci stanno", _fits([tile]) and _fits(_select.class_tiles()))
	await _key(KEY_X)
	await _shot("0_squadra")
	await _key(KEY_G)
	_check("G apre il guardaroba", _screen.is_open() and _screen.view().is_running())
	_check("un set per casella, più gli abiti della classe", _screen.tiles().size() == LAST + 1 and _screen.tiles()[0].title == "Di classe" and _screen.tiles()[0].subtitle == "Stratega" and _screen.tiles()[0].chosen)
	await _check_rows()
	_check("le caselle stanno sullo schermo e non si coprono", _inside(_shown() + _screen.tabs()) and _apart(_shown() + _screen.tabs()) and _screen.buttons().all(func(one: Control) -> bool: return _shown().all(func(tile_: ChoiceTile) -> bool: return not tile_.get_global_rect().intersects(one.get_global_rect()))))
	_check("e le loro scritte ci stanno", _fits(_screen.tiles()) and _fits(_screen.tabs()))
	_check("sul poster gira il domatore", _screen.poster().shown_picture() == _screen.view().get_texture() and _screen.view().model().cloth == _select.roster.classes[1].tamer_cloth)
	await _shot("1_di_classe")


func _check_whole() -> void:
	var plain: int = _screen.view().model().triangles()
	await _key(KEY_D)
	_check("D: il set dopo, addosso subito", _screen.look().is_whole() and _screen.look().sets[0].title == "Corvo" and _screen.poster().shown_name() == "Corvo" and _screen.view().model().triangles() != plain)
	_check("la sua casella è accesa, quella di prima no", _screen.tiles()[1].chosen and _screen.tiles()[1].mark == "✓" and not _screen.tiles()[0].chosen)
	await _key(KEY_S)
	_check("S: quello sotto", _screen.look().sets[0].title == _screen.tiles()[4].title)
	await _key(KEY_W)
	_check("W: quello sopra", _screen.look().sets[0].title == "Corvo")
	for n: int in 2:
		await _key(KEY_W)
	_check("in cima ci sono gli abiti di classe, e ci si ferma", _screen.look().is_plain() and _screen.tiles()[0].visible)
	await _key(KEY_A)
	_check("A, dal primo si va all'ultimo, e si vede", _screen.look().sets[0].title == _screen.tiles()[LAST].title and _screen.tiles()[LAST].visible and not _screen.tiles()[0].visible)
	_check("anche lì le caselle stanno al loro posto", _inside(_shown()) and _apart(_shown() + _screen.tabs()))
	await _key(KEY_S)
	_check("in fondo ci si ferma", _screen.look().sets[0].title == _screen.tiles()[LAST].title)
	await _shot("2_ultimo")
	for k: int in range(1, LAST + 1):
		await _key(KEY_D)
		if k > 1:
			await _shot("set_%d" % (k - 1))
	_check("la classe sotto non è cambiata: qui i tasti sono del guardaroba", _select.current_monster() == -1)


func _check_parts() -> void:
	await _key(KEY_E)
	_check("E: un pezzo per volta, si parte dalla testa", _screen.tabs()[1].chosen and not _screen.tabs()[0].chosen)
	var before: TamerLook = _screen.look()
	await _key(KEY_D)
	_check("cambia solo la testa", _screen.look().sets[0] != before.sets[0] and _screen.look().sets[1] == before.sets[1] and _screen.look().sets[2] == before.sets[2])
	_check("il poster dice da dove viene ogni pezzo", _screen.poster().shown_name() == "Mescolato" and _screen.poster().shown_info().contains("testa: ") and _screen.poster().shown_info().contains("vestito: "))
	await _key(KEY_Q)
	_check("mescolato: ogni casella dice quale pezzo dà", _screen.tiles().filter(func(tile: ChoiceTile) -> bool: return tile.mark != "").size() == 2 and _screen.tiles().all(func(tile: ChoiceTile) -> bool: return not tile.chosen))
	await _shot("3_mescolato")
	await _key(KEY_Q)
	_check("Q dal primo va all'ultimo: il vestito", _screen.tabs()[3].chosen)
	await _key(KEY_Q)
	await _key(KEY_Q)
	await _key(KEY_Q)
	var seen: Dictionary = {}
	for n: int in 6:
		await _key(KEY_N)
		seen[_screen.look().sets.map(func(one: TamerSetData) -> String: return one.title if one != null else "")] = true
	_check("N: a caso, ogni volta un altro", seen.size() >= 5, "%d" % seen.size())


func _check_mouse() -> void:
	var worn: TamerLook = _screen.look()
	await _wheel(_shown()[0], MOUSE_BUTTON_WHEEL_UP, 6)
	await _hover(_screen.tiles()[DIVER])
	_check("il mouse su una casella la fa provare, senza sceglierla", _screen.look() == worn and _screen.poster().shown_name() == "Palombaro")
	await _hover(_screen.buttons()[0])
	_check("via il mouse, torna quello che ha", _screen.look() == worn and _screen.poster().shown_name() != "Palombaro")
	await _click(_screen.tiles()[DIVER])
	_check("il clic la mette", _screen.look().is_whole() and _screen.look().sets[0].title == "Palombaro")
	await _click(_screen.tabs()[2])
	_check("il clic su una linguetta la apre", _screen.tabs()[2].chosen)
	await _click(_screen.tabs()[0])


func _check_leaving() -> void:
	await _key(KEY_ESCAPE)
	_check("Esc torna alla squadra e la vista smette di disegnare", not _screen.is_open() and not _screen.view().is_running())
	_check("la casella dice cosa indossa, col ritratto", _select.wardrobe_tile().subtitle == "Palombaro" and _select.wardrobe_tile().picture == _screen.look().sets[0].face)
	await _shot("4_squadra")
	await _click(_select.wardrobe_tile())
	_check("anche il clic lo apre, su quello che indossa", _screen.is_open() and _screen.look().sets[0].title == "Palombaro")
	await _key(KEY_ENTER)
	_check("Invio lo chiude, e la partita non parte", not _screen.is_open() and _told.is_empty())
	for key: Key in [KEY_1, KEY_2, KEY_3, KEY_4] as Array[Key]:
		await _key(key)
	await _key(KEY_ENTER)
	_check("alla partenza dice prima cosa indossa e poi la classe", _told.size() == 2 and _told[0] is TamerLook and (_told[0] as TamerLook).sets[0].title == "Palombaro" and _told[1] == _select.roster.classes[1])


func _check_portrait() -> void:
	if DisplayServer.get_name() == "headless":
		print("     il ritratto si controlla solo con lo schermo (xvfb-run)")
		return
	RenderingServer.render_loop_enabled = true
	var view: TamerView = TamerView.new()
	add_child(view)
	for k: int in [3, 7, 8, 10, 18]:
		var look: TamerLook = TamerLook.new()
		look.put_all(_select.wardrobe.sets[k])
		var face: Texture2D = await view.portrait(look, _select.roster.classes[0])
		var image: Image = face.get_image()
		var used: Rect2i = image.get_used_rect()
		_check("%s: il ritratto riempie il riquadro, col fondo trasparente" % _select.wardrobe.sets[k].title, image.get_size() == Vector2i(256, 256) and used.size.y > 220 and used.size.x > 120 and image.get_pixel(253, 2).a == 0.0, str(used))
		if not _shots.is_empty():
			image.save_png("%s/ritratto_%d.png" % [_shots, k])
	_check("finito, la vista non disegna più", not view.is_running())
	view.queue_free()


# Una riga per tema, e la rotella che le scorre senza cambiare quello che indossa.
func _check_rows() -> void:
	var tiles: Array[ChoiceTile] = _screen.tiles()
	_check("i tre corvi stanno in una riga, gli abissi in quella sotto", range(1, 4).all(func(k: int) -> bool: return tiles[k].subtitle == "Corvi" and tiles[k].position.y == tiles[1].position.y and tiles[k + 3].subtitle == "Abissi" and tiles[k + 3].position.y == tiles[4].position.y) and tiles[4].position.y > tiles[1].position.y)
	_check("si vede dall'inizio, e non tutto insieme", tiles[0].visible and not tiles[LAST].visible)
	await _wheel(tiles[5], MOUSE_BUTTON_WHEEL_DOWN, 1)
	_check("la rotella scorre di una riga", not tiles[0].visible and tiles[1].visible and _screen.look().is_plain())
	await _wheel(tiles[5], MOUSE_BUTTON_WHEEL_DOWN, 9)
	_check("fino in fondo, e basta", tiles[LAST].visible and _shown().size() > 9 and _screen.look().is_plain())
	await _wheel(_shown()[0], MOUSE_BUTTON_WHEEL_UP, 9)
	_check("e torna in cima", tiles[0].visible)
	await _hover(_screen.buttons()[0])


# --- Attrezzi ------------------------------------------------------------------------------

func _shown() -> Array[ChoiceTile]:
	return _screen.tiles().filter(func(tile: ChoiceTile) -> bool: return tile.visible)


func _wheel(on: Control, which: MouseButton, times: int) -> void:
	for n: int in times:
		var turn: InputEventMouseButton = InputEventMouseButton.new()
		turn.button_index = which
		turn.pressed = true
		turn.position = on.get_global_rect().get_center()
		turn.global_position = turn.position
		get_viewport().push_input(turn, true)
		turn = turn.duplicate()
		turn.pressed = false
		get_viewport().push_input(turn, true)
		await _frames(1)


func _inside(tiles: Array[ChoiceTile]) -> bool:
	return tiles.all(func(tile: ChoiceTile) -> bool: return get_viewport().get_visible_rect().encloses(tile.get_global_rect()))


# Le caselle sono storte: i loro riquadri possono toccarsi di lato, non coprirsi.
func _apart(tiles: Array[ChoiceTile]) -> bool:
	for k: int in tiles.size():
		for other: int in range(k + 1, tiles.size()):
			if tiles[k].get_global_rect().intersects(tiles[other].get_global_rect()):
				return false
	return true


func _fits(tiles: Array[ChoiceTile]) -> bool:
	return tiles.all(func(tile: ChoiceTile) -> bool: return tile.measured_texts().all(func(text: Array) -> bool: return float(text[2]) <= float(text[3]) + 0.5 and not str(text[0]).ends_with("…")))


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _hover(on: Control) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = on.get_global_rect().get_center()
	motion.global_position = motion.position
	get_viewport().push_input(motion, true)
	await _frames(2)


func _click(on: Control) -> void:
	await _hover(on)
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = on.get_global_rect().get_center()
		click.global_position = click.position
		get_viewport().push_input(click, true)
		await _frames(2)


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


# Si disegna solo per le foto (serve --fixed-fps 60; da togliere se arrivano particelle della scheda).
func _shot(called: String) -> void:
	if _shots.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(_shots)
	RenderingServer.render_loop_enabled = false
	await _frames(25)
	RenderingServer.render_loop_enabled = true
	for n: int in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, called])
	RenderingServer.render_loop_enabled = false


func _check(what: String, good: bool, detail: String = "") -> void:
	_checks += 1
	if not good:
		_wrong += 1
	print("%s %s%s" % ["ok  " if good else "[NO]", what, "" if detail.is_empty() else " (%s)" % detail])
