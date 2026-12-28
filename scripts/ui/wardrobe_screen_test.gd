extends Node
## Prova del guardaroba (WardrobeScreen) nella scelta della squadra, coi tasti e col mouse veri, e di quello che
## ne esce: la scelta che parte prima della classe, i pezzi, la sciarpa, il ritratto.
## Dopo --: --quit-at-end (codice 1 se qualcosa non va); con xvfb-run --shots=<cartella> fotografa, --tour=1 e
## --tour=2 sono le due metà del giro da filmare (--write-movie, --fixed-fps 30; insieme). Il ritratto si
## controlla solo con lo schermo. La partita e il duello si provano con test_tamer_game e test_duel_tamer (--look=N).

const CLASS_KEYS: Array[Key] = [KEY_Z, KEY_X, KEY_C]
const LAST: int = 12

@onready var _select: SquadSelect = $SquadSelect

var _screen: WardrobeScreen
var _board: WardrobeBoard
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
	_board = _screen.board()
	var tour: String = "".join(Array(OS.get_cmdline_user_args()).filter(func(arg: String) -> bool: return arg.begins_with("--tour=")))
	if tour != "":
		await _tour(tour.trim_prefix("--tour=") == "2")
		get_tree().quit()
		return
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


# Il giro da filmare: qualche set, un pezzo per volta, a caso, e un giro su sé stesso.
func _tour(is_second: bool) -> void:
	await _key(KEY_X)
	await _frames(20)
	await _key(KEY_G)
	if is_second:
		await _key(KEY_D)
		await _frames(330)
		await _key(KEY_ENTER)
		await _frames(40)
		return
	await _frames(30)
	for n: int in 5:
		await _key(KEY_D)
		await _frames(18)
	await _key(KEY_S)
	await _frames(12)
	for n: int in 3:
		await _key(KEY_D)
		await _frames(16)
	await _key(KEY_S)
	await _frames(12)
	for n: int in 2:
		await _key(KEY_D)
		await _frames(16)
	for n: int in 3:
		await _key(KEY_N)
		await _frames(24)
	await _frames(20)


func _check_data() -> void:
	var sets: Array[TamerSetData] = _select.wardrobe.sets
	_check("ogni set ha nome, frase, ritratto e i tre pezzi", sets.all(func(one: TamerSetData) -> bool:
		return one.title != "" and one.phrase != "" and one.face != null and range(3).all(func(slot: int) -> bool: return one.piece(slot) != null and one.piece(slot).slot == slot)))
	for one: ClassData in _select.roster.classes:
		_check("%s: ha i suoi abiti a pezzi e il colore della sciarpa" % one.display_name, one.tamer_set != null and one.tamer_set.of_class and one.tamer_scarf != null)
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
	await _key(KEY_X)
	_check("al passo della classe si legge il guardaroba, e cosa indossa", _worn("gli abiti di classe"))
	await _shot("0_squadra")
	await _key(KEY_G)
	_check("G apre il guardaroba", _screen.is_open() and _screen.view().is_running())
	_check("un ritratto per set, più gli abiti della classe", _board.shown().faces.size() == LAST + 1 and _screen.choices()[0] == null and _board.shown().faces.all(func(face: Texture2D) -> bool: return face != null))
	_check("si parte da tutto, con gli abiti di classe", _reads("Tutto", "Di classe") and _reads("Vestito", "Di classe") and _board.cursor() == 0 and _board.shown().role == "Stratega")
	_check("si vede il domatore, coi suoi abiti", _board.shown_picture() == _screen.view().get_texture() and _screen.view().model().cloth == _select.roster.classes[1].tamer_cloth)
	var spots: Array = range(LAST + 1).map(func(k: int) -> Rect2: return _board.rect_of(k))
	var rows: Array = range(4).map(func(k: int) -> Rect2: return _board.row_rect(k))
	var keys: Array = _screen.keys().map(func(key: ChoiceKey) -> Rect2: return key.get_global_rect())
	_check("i tasti in basso si leggono e non toccano fila e comandi", _board.told().contains("tutto o un pezzo") and _board.texts().filter(func(text: Array) -> bool: return (text[2] as Vector2).y == WardrobeBoard.KEYS_AT.y).all(func(text: Array) -> bool: return _apart([EnamelBoard.text_rect(text)] + spots + keys)))
	_check("i posti da cliccare stanno sullo schermo e non si coprono", _apart(spots + rows + keys))
	await _shot("1_di_classe")


func _check_whole() -> void:
	var plain: int = _screen.view().model().triangles()
	await _key(KEY_D)
	_check("D: il set dopo, addosso subito", _screen.look().is_whole() and _screen.look().sets[0].title == "Corvo" and _reads("Tutto", "Corvo") and _reads("Mani", "Corvo") and _screen.view().model().triangles() != plain)
	_check("la gemma sta sul suo ritratto e basta", range(LAST + 1).filter(_board.gives) == [1] and _board.cursor() == 1)
	for n: int in 2:
		await _key(KEY_LEFT if n == 0 else KEY_A)
	_check("A, dal primo si va all'ultimo", _screen.look().sets[0].title == _screen.choices()[LAST].title)
	await _shot("2_ultimo")
	var bad: PackedStringArray = PackedStringArray()
	for k: int in LAST + 1:
		await _key(KEY_D)
		bad.append_array(_wrong_words())
		if not _board.told().contains((_screen.choices()[k] if k > 0 else _select.roster.classes[1].tamer_set).phrase.left(24)):
			bad.append("frase di %d" % k)
		if k > 0:
			await _shot("set_%d" % k)
	_check("di ogni set si leggono nome e frase, e niente si copre", bad.is_empty(), ", ".join(bad))
	_check("sotto non è cambiato niente: qui i tasti sono del guardaroba", _select.current_monster() == 0 and _select._selected().is_empty() and _select._class == 1)


func _check_parts() -> void:
	await _key(KEY_S)
	_check("S: un pezzo per volta, si parte dalla testa", _board.shown().row == 1)
	var before: TamerLook = _screen.look()
	await _key(KEY_D)
	_check("cambia solo la testa", _screen.look().sets[0] != before.sets[0] and _screen.look().sets[1] == before.sets[1] and _screen.look().sets[2] == before.sets[2])
	_check("mescolato: ogni lama dice da dove viene il suo pezzo", _reads("Tutto", "Mescolato") and _reads("Testa", _screen.look().sets[0].title if _screen.look().sets[0] != null else "Di classe") and _reads("Vestito", before.sets[2].title))
	_check("e hanno la gemma tutti e due i set", range(LAST + 1).filter(_board.gives).size() == 2)
	await _key(KEY_W)
	await _key(KEY_UP)
	_check("W dal primo va all'ultimo: il vestito", _board.shown().row == 3)
	await _key(KEY_DOWN)
	_check("e S torna a tutto", _board.shown().row == 0)
	var longest: PackedStringArray = PackedStringArray()
	var most: int = -1
	for k: int in range(1, LAST + 1):
		if most == -1 or _screen.choices()[k].title.length() > _screen.choices()[most].title.length():
			most = k
	var worst: TamerLook = TamerLook.new()
	worst.put_all(_screen.choices()[most])
	worst.put(TamerPieceData.Slot.HANDS, _screen.choices()[1])
	_screen.open(worst, _select.roster.classes[1])
	for row: int in 4:
		longest.append_array(_wrong_words())
		if row == 1:
			await _shot("3_mescolato")
		await _key(KEY_S)
	_check("anche il nome più lungo ci sta, su ogni lama", longest.is_empty(), ", ".join(longest))
	var scarf: Texture2D = _select.wardrobe.scarves[2]
	_screen.look().own_scarf = scarf
	var seen: Dictionary = {}
	for n: int in 6:
		await _key(KEY_N)
		seen[_screen.look().sets.map(func(one: TamerSetData) -> String: return one.title if one != null else "")] = true
	_check("N: a caso, ogni volta un altro", seen.size() >= 5, "%d" % seen.size())
	_check("a caso non toglie la sciarpa scelta con le domande", _screen.look().own_scarf == scarf)
	_screen.look().own_scarf = null


func _check_mouse() -> void:
	var worn: TamerLook = _screen.look()
	await _hover_at(_board.rect_of(2).get_center())
	_check("il mouse su un ritratto lo fa provare, senza sceglierlo", _screen.look() == worn and _reads("Tutto", "Palombaro") and _board.cursor() == 2)
	await _hover_at(Vector2(400.0, 300.0))
	_check("via il mouse, torna quello che ha", _screen.look() == worn and not _reads("Tutto", "Palombaro"))
	await _hover_at(_board.rect_of(2).get_center())
	await _hover_at(_screen.keys()[0].get_global_rect().get_center())
	_check("anche sopra un comando", _screen.look() == worn and not _reads("Tutto", "Palombaro"))
	await _hover_at(_board.rect_of(2).get_center())
	await _click_at(_board.rect_of(2).get_center())
	_check("il clic lo mette", _screen.look().is_whole() and _screen.look().sets[0].title == "Palombaro")
	await _click_at(_board.row_rect(2).get_center())
	_check("il clic su una lama la apre", _board.shown().row == 2)
	await _click_at(_screen.keys()[0].get_global_rect().get_center())
	_check("il clic su N mescola", not _screen.look().is_whole())
	await _click_at(_board.row_rect(0).get_center())
	await _click_at(_board.rect_of(2).get_center())
	# Fermo per un po', fa un giro intero e torna di tre quarti.
	var view: TamerView = _screen.view()
	var turned: float = 0.0
	for n: int in 60 * 14:
		await get_tree().process_frame
		turned = maxf(turned, absf(wrapf(view._turn - TamerView.BIG_TURN, -180.0, 180.0)))
	_check("ogni tanto si volta, così si vede anche dietro, e torna di fronte", turned > 170.0 and is_equal_approx(view._turn, TamerView.BIG_TURN), "%.0f gradi" % turned)


func _check_leaving() -> void:
	await _key(KEY_ESCAPE)
	_check("Esc torna alla squadra e la vista smette di disegnare", not _screen.is_open() and not _screen.view().is_running())
	_check("la schermata dice cosa indossa, e i tre domatori ce l'hanno addosso", _worn("Palombaro") and _select.stage().views().all(func(view: TamerView) -> bool: return view.is_running() and view._shown.sets == _screen.look().sets))
	await _shot("4_squadra")
	await get_tree().create_timer(SquadSelect.CLICK_WAIT + 0.05, true, false, true).timeout
	await _click_at(_select.page().spot_of(&"wardrobe").get_center())
	_check("anche il clic lo apre, su quello che indossa", _screen.is_open() and _screen.look().sets[0].title == "Palombaro")
	await _key(KEY_ENTER)
	_check("Invio lo chiude, e la partita non parte", not _screen.is_open() and _told.is_empty())
	for key: Key in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_ENTER, KEY_ENTER, KEY_ENTER] as Array[Key]:
		await _key(key)
	_check("alla partenza dice prima cosa indossa e poi la classe", _told.size() == 2 and _told[0] is TamerLook and (_told[0] as TamerLook).sets[0].title == "Palombaro" and _told[1] == _select.roster.classes[1])


func _check_portrait() -> void:
	if DisplayServer.get_name() == "headless":
		print("     il ritratto si controlla solo con lo schermo (xvfb-run)")
		return
	RenderingServer.render_loop_enabled = true
	var view: TamerView = TamerView.new()
	add_child(view)
	for k: int in [3, 6, 14]:
		var look: TamerLook = TamerLook.new()
		look.put_all(_select.wardrobe.sets[k])
		var face: Texture2D = await view.portrait(look, _select.roster.classes[0])
		var image: Image = face.get_image()
		var used: Rect2i = image.get_used_rect()
		_check("%s: il ritratto riempie il riquadro, col fondo trasparente" % _select.wardrobe.sets[k].title, image.get_size() == Vector2i(256, 256) and used.size.y > 225 and used.size.x > 120 and image.get_pixel(253, 2).a == 0.0, str(used))
		if not _shots.is_empty():
			image.save_png("%s/ritratto_%d.png" % [_shots, k])
	_check("finito, la vista non disegna più", not view.is_running())
	view.queue_free()


# --- Attrezzi ------------------------------------------------------------------------------

func _apart(rects: Array) -> bool:
	for k: int in rects.size():
		if not Rect2(0.0, 0.0, 1920.0, 1080.0).encloses(rects[k]):
			return false
		for other: int in k:
			if (rects[k] as Rect2).grow(-1.0).intersects(rects[other]):
				return false
	return true


# Cosa c'è scritto sulla lama con questo nome.
func _reads(row: String, what: String) -> bool:
	return _board.shown().names[WardrobeBoard.ROWS.find(row)] == what and _board.told().contains(what)


# Le scritte troppo piccole, fuori dallo schermo, tagliate dal nero o una sopra l'altra.
func _wrong_words() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var rects: Array[Rect2] = []
	var band: Rect2 = Rect2(0.0, 806.0, 1920.0, 274.0)
	for text: Array in _board.texts():
		var rect: Rect2 = EnamelBoard.text_rect(text)
		if text[1] < Enamel.CONFIG.smallest or not Rect2(0.0, 0.0, 1910.0, 1080.0).encloses(rect) or (rect.intersects(band) and (text[2] as Vector2).y != WardrobeBoard.KEYS_AT.y) or rect.intersects(_board.lit_rect()):
			out.append(text[0])
		for other: Rect2 in rects:
			if other.grow(-2.0).intersects(rect.grow(-2.0)):
				out.append("%s sopra un'altra" % text[0])
		rects.append(rect)
	return out


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


# Quello che la schermata sotto dice del guardaroba.
func _worn(what: String) -> bool:
	return _select.page().told().contains("G il guardaroba. Adesso: %s." % what)


func _hover_at(at: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_viewport().push_input(motion, true)
	await _frames(2)


func _click_at(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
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
