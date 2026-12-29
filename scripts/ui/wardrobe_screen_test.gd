extends Node
## Prova del guardaroba (WardrobeScreen) nella scelta della squadra, coi tasti e col mouse veri, e di quello che
## ne esce: la scelta che parte prima della classe, i pezzi, la sciarpa, il ritratto.
## Dopo --: --quit-at-end (codice 1 se qualcosa non va); con xvfb-run --shots=<cartella> fotografa, --tour=1 e
## --tour=2 sono le due metà del giro da filmare (--write-movie, --fixed-fps 30; insieme). Il ritratto si
## controlla solo con lo schermo. La partita e il duello si provano con test_tamer_game e test_duel_tamer (--look=N).

const CLASS_KEYS: Array[Key] = [KEY_Z, KEY_X, KEY_C]
## Quante scelte dopo la prima, da ogni lama.
const LASTS: Array[int] = [3, 5, 4, 3, 3, 3]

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
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--row="):
			await _shoot_row(int(arg.trim_prefix("--row=")))
			get_tree().quit()
			return
	_check_data()
	await _check_opening()
	await _check_whole()
	await _check_framing()
	await _check_parts()
	await _check_mouse()
	await _check_camera()
	await _check_leaving()
	await _check_portrait()
	OS.remove_logger(_errors)
	_check("nessun errore in tutta la prova", _errors.count == 0, _errors.told())
	print("GUARDAROBA: %d controlli, %d sbagliati" % [_checks, _wrong])
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _wrong > 0 else 0)


# Il giro da filmare: si arriva, i set interi, testa e spalle; la seconda metà busto, braccia, gambe, a caso, un giro
# su sé stesso.
func _tour(is_second: bool) -> void:
	await _key(KEY_X)
	await _until(func() -> bool: return _screen.stage()._is_read())
	await _frames(20)
	print("TAGLIO %d" % Engine.get_process_frames())
	await _key(KEY_G)
	await _frames(125)
	if is_second:
		await _key(KEY_S)
		await _key(KEY_S)
		for row: int in 3:
			await _key(KEY_S)
			await _frames(66)
			for n: int in LASTS[row + 3]:
				await _key(KEY_D)
				await _frames(26)
		await _key(KEY_S)
		await _frames(50)
		for n: int in 4:
			await _key(KEY_N)
			await _frames(40)
		await _frames(290)
		await _key(KEY_ENTER)
		await _frames(30)
		return
	for n: int in LASTS[0]:
		await _key(KEY_D)
		await _frames(30)
	for row: int in 2:
		await _key(KEY_S)
		await _frames(68)
		for n: int in LASTS[row + 1]:
			await _key(KEY_D)
			await _frames(28)
	await _frames(40)


# Tutti i set visti da questa lama, a telecamera ferma (--row=0..5 con --shots): un set nuovo si guarda qui.
func _shoot_row(row: int) -> void:
	RenderingServer.render_loop_enabled = false
	await _key(KEY_X)
	await _key(KEY_G)
	for n: int in row:
		await _key(KEY_S)
	await _until(func() -> bool: return _screen.stage().is_there() and not _screen.stage().is_going())
	for k: int in LASTS[row] + 1:
		await _shot("lama%d_%02d" % [row, k])
		await _key(KEY_D)


func _until(done: Callable) -> void:
	for n: int in 1200:
		if done.call():
			return
		await get_tree().process_frame


func _check_data() -> void:
	var gear: GearWardrobeData = _select.wardrobe
	_check("ogni set ha nome, frase, ritratto e un pezzo per posto", gear.sets.all(func(one: GearSetData) -> bool:
		return one.title != "" and one.phrase != "" and one.face != null and range(5).all(func(slot: int) -> bool: return gear.piece(one.families[slot], slot) != null or (slot == 0 and one.id == &"bare"))))
	_check("ogni pezzo ha nome, frase e il suo ritratto", gear.pieces.all(func(piece: GearPieceData) -> bool:
		var from: GearSetData = gear.set_of(piece.family)
		return from.has_own(piece.slot) and from.names[piece.slot] != "" and from.phrases[piece.slot] != "" and from.pictures[piece.slot] != null))
	for one: ClassData in _select.roster.classes:
		_check("%s: ha i suoi abiti, il volto e il colore della sciarpa" % one.display_name, one.tamer_gear != null and one.tamer_gear.of_class and one.tamer_face == one.tamer_gear.face and one.tamer_scarf != null)
	var plain: TamerLook = TamerLook.new()
	_check("senza scelta è il domatore di sempre", plain.is_plain() and plain.is_whole())
	var hunter: ClassData = _select.roster.classes[2]
	var mixed: TamerLook = plain.copy()
	mixed.put(GearPieceData.Slot.ARMS, &"stag")
	var pieces: Array[GearPieceData] = mixed.pieces(hunter, gear)
	_check("un pezzo solo: gli altri quattro restano della classe", not mixed.is_plain() and plain.is_plain() and range(5).all(func(slot: int) -> bool: return pieces[slot] == gear.piece(&"stag" if slot == GearPieceData.Slot.ARMS else hunter.tamer_gear.families[slot], slot)))
	_check("con la testa della classe la sciarpa è quella di sempre", mixed.scarf(hunter, gear) == gear.scarves[0])
	mixed.put(GearPieceData.Slot.HEAD, &"stag")
	_check("con un'altra testa prende il colore della classe", mixed.scarf(hunter, gear) == hunter.tamer_scarf and hunter.tamer_scarf != gear.scarves[0])
	mixed.put(GearPieceData.Slot.HEAD, &"bare")
	_check("anche a capo scoperto, se non è lo Specialista", mixed.pieces(hunter, gear)[0] == null and mixed.scarf(hunter, gear) == hunter.tamer_scarf and mixed.scarf(_select.roster.classes[0], gear) == gear.scarves[0])


func _check_opening() -> void:
	await _key(KEY_X)
	_check("al passo della classe si legge il guardaroba, e cosa indossa", _worn("gli abiti di classe"))
	await _shot("0_squadra")
	await _key(KEY_G)
	_check("G apre il guardaroba", _screen.is_open() and _screen.stage().is_running())
	_check("un ritratto per set, più gli abiti della classe", _board.shown().faces.size() == LASTS[0] + 1 and _screen.choices()[0] == null and _board.shown().faces.all(func(face: Texture2D) -> bool: return face != null))
	_check("si parte da tutto, con gli abiti di classe", _reads("Tutto", "Di classe") and _board.shown().names == PackedStringArray(["Di classe", "Cappuccio", "Mantellina", "Cappotto", "Guantone", "Falde e stivali"]) and not _board.is_mixed() and _board.cursor() == 0 and _board.shown().role == "Stratega")
	_check("si vede il domatore, coi suoi abiti", _screen.stage().worn().is_same(_screen.look()) and _dressed())
	var spots: Array = range(LASTS.max() + 1).map(func(k: int) -> Rect2: return _board.rect_of(k))
	var rows: Array = range(6).map(func(k: int) -> Rect2: return _board.row_rect(k))
	var keys: Array = _screen.keys().map(func(key: ChoiceKey) -> Rect2: return key.get_global_rect())
	_check("i tasti in basso si leggono e non toccano fila e comandi", _board.told().contains("tutto o un pezzo") and _board.texts().filter(func(text: Array) -> bool: return (text[2] as Vector2).y == WardrobeBoard.KEYS_AT.y).all(func(text: Array) -> bool: return _apart([EnamelBoard.text_rect(text)] + spots + keys)))
	_check("i posti da cliccare stanno sullo schermo e non si coprono", _apart(spots + rows + keys))
	await _shot("1_di_classe")


func _check_whole() -> void:
	var plain: int = _screen.stage().model().triangles()
	await _key(KEY_D)
	_check("D: il set dopo, addosso subito", _screen.look().is_whole() and _screen.look().families[0] == &"raven" and _reads("Tutto", "Corvo") and _dressed() and _screen.stage().model().triangles() != plain)
	_check("la gemma sta sul suo ritratto e basta", range(4).filter(_board.gives) == [1] and _board.cursor() == 1)
	for n: int in 2:
		await _key(KEY_LEFT if n == 0 else KEY_A)
	_check("A, dal primo si va all'ultimo", _screen.look().families[0] == _screen.choices()[LASTS[0]].id)
	await _shot("2_ultimo")
	var bad: PackedStringArray = PackedStringArray()
	for k: int in LASTS[0] + 1:
		await _key(KEY_D)
		bad.append_array(_wrong_words())
		if not _board.told().contains((_screen.choices()[k] if k > 0 else _select.roster.classes[1].tamer_gear).phrase.left(24)):
			bad.append("frase di %d" % k)
		if k > 0:
			await _shot("set_%d" % k)
	_check("di ogni set si leggono nome e frase, e niente si copre", bad.is_empty(), ", ".join(bad))
	_check("sotto non è cambiato niente: qui i tasti sono del guardaroba", _select.current_monster() == 0 and _select._selected().is_empty() and _select._class == 1)


func _check_parts() -> void:
	_screen.open(TamerLook.new(), _select.roster.classes[1])
	await _key(KEY_S)
	_check("S: un posto per volta, si parte dalla testa", _board.shown().row == 1 and _board.shown().is_piece)
	var bad: PackedStringArray = PackedStringArray()
	for row: int in range(1, 6):
		var before: Array[StringName] = _screen.look().families.duplicate()
		_check("%s: ci sono i pezzi di ogni set, il suo per primo" % WardrobeBoard.ROWS[row], _screen.choices().size() == LASTS[row] + 1 and _screen.choices()[0].id == _select.roster.classes[1].tamer_gear.families[row - 1] and _board.cursor() == 0, ", ".join(_screen.choices().map(func(one: GearSetData) -> StringName: return one.id)))
		for k: int in LASTS[row]:
			await _key(KEY_D)
			bad.append_array(_wrong_words())
			var piece: GearSetData = _screen.choices()[_board.cursor()]
			if not _board.told().contains(piece.phrases[row - 1].left(24)) or not _reads(WardrobeBoard.ROWS[row], piece.names[row - 1]) or range(LASTS[row] + 1).filter(_board.gives) != [_board.cursor()] or not _dressed():
				bad.append(piece.names[row - 1])
			if range(5).any(func(slot: int) -> bool: return slot != row - 1 and _screen.look().families[slot] != before[slot]):
				bad.append("%s cambia anche altro" % piece.names[row - 1])
		if row == 1:
			_check("mescolato: ogni lama dice cosa c'è addosso", _board.is_mixed() and _reads("Tutto", "Mescolato") and _reads("Gambe", "Falde e stivali"))
			await _shot("3_mescolato")
		await _key(KEY_D)
		_check("e in fondo si torna al suo, che è di nuovo quello di classe", _screen.look().families[row - 1] == &"")
		await _key(KEY_S)
	_check("di ogni pezzo si leggono nome e frase, è addosso, e niente si copre", bad.is_empty(), ", ".join(bad))
	_check("dopo le gambe si torna a tutto", _board.shown().row == 0)
	await _key(KEY_UP)
	_check("e W dal primo va all'ultimo", _board.shown().row == 5)
	await _key(KEY_DOWN)
	var worst: TamerLook = TamerLook.new()
	for slot: int in 5:
		var most: String = ""
		for one: GearSetData in _screen.choices_of(slot + 1):
			if one.names[slot].length() > most.length():
				most = one.names[slot]
				worst.put(slot, one.id)
	_screen.open(worst, _select.roster.classes[1])
	var longest: PackedStringArray = PackedStringArray()
	for row: int in 6:
		longest.append_array(_wrong_words())
		await _key(KEY_S)
	_check("anche coi nomi più lunghi tutti insieme ci sta, su ogni lama", longest.is_empty(), ", ".join(longest))
	_check("e da mescolato c'è la sua frase, non quella di un set", _board.shown().row == 0 and _board.told().contains("un pezzo di là"))
	_check("la gemma di 'tutto' sta su ogni set che dà un pezzo", range(4).filter(_board.gives).size() >= 2, str(range(4).filter(_board.gives)))
	# Chi porta il pezzo della sua classe, cambiando classe, prende quello della nuova.
	_screen.open(TamerLook.new(), _select.roster.classes[2])
	_check("ogni classe apre coi suoi", _reads("Testa", "Cappello") and _reads("Spalle", "Bavero") and _dressed())
	_screen.open(worst, _select.roster.classes[1])
	var scarf: Texture2D = _select.wardrobe.scarves[2]
	_screen.look().own_scarf = scarf
	var seen: Dictionary = {}
	for n: int in 6:
		await _key(KEY_N)
		seen["/".join(_screen.look().families)] = true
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
	_check("il clic lo mette", _screen.look().is_whole() and _screen.look().families[0] == &"diver")
	await _click_at(_board.row_rect(2).get_center())
	_check("il clic su una lama la apre", _board.shown().row == 2)
	await _click_at(_screen.keys()[0].get_global_rect().get_center())
	_check("il clic su N mescola", not _screen.look().is_whole() and _dressed())
	await _click_at(_board.row_rect(0).get_center())
	await _click_at(_board.rect_of(2).get_center())
	# Fermo per un po', fa un giro intero e torna di tre quarti.
	var stage: WardrobeStage = _screen.stage()
	await _until(stage.is_there)
	var turned: float = 0.0
	for n: int in 60 * 14:
		await get_tree().process_frame
		turned = maxf(turned, absf(wrapf(stage.spun(), -180.0, 180.0)))
		if turned > 170.0 and stage.spun() == 0.0:
			break
	_check("ogni tanto si volta, così si vede anche dietro, e torna di fronte", turned > 170.0 and stage.spun() == 0.0, "%.0f gradi" % turned)


# Una ripresa sola: da ogni lama a ogni altra, col cappello più alto, senza scatti né muri.
func _check_camera() -> void:
	var stage: WardrobeStage = _screen.stage()
	await _until(stage.is_there)
	_check("la via c'è, e il mondo sotto non si disegna", stage.is_there() and get_viewport().disable_3d)
	await _key(KEY_A)
	await _key(KEY_A)
	await _key(KEY_A)
	var walls: int = 0
	var where: PackedStringArray = PackedStringArray()
	var fastest: float = 0.0
	var turned: float = 0.0
	var turns: Dictionary[Array, float] = {}
	# Qui si misura soltanto: senza disegnare, con --fixed-fps 60, dura secondi invece di minuti.
	RenderingServer.render_loop_enabled = false
	for pair: Array in _pairs():
		stage.look_at_row(pair[0])
		await _until(func() -> bool: return not stage.is_going())
		await _frames(30)
		stage.look_at_row(pair[1])
		var was: Transform3D = stage.camera().global_transform
		for n: int in 130:
			await get_tree().process_frame
			var now: Transform3D = stage.camera().global_transform
			if not stage.yard().is_open(now.origin):
				walls += 1
				if where.size() < 6 and walls % 9 == 1:
					where.append("%s %.2v" % [pair, now.origin])
			fastest = maxf(fastest, was.origin.distance_to(now.origin) / get_process_delta_time())
			var angle: float = rad_to_deg(was.basis.get_rotation_quaternion().angle_to(now.basis.get_rotation_quaternion())) / get_process_delta_time()
			turns[pair] = maxf(turns.get(pair, 0.0), angle)
			turned = maxf(turned, angle)
			was = now
		if stage.is_going():
			fastest = INF
	RenderingServer.render_loop_enabled = true
	_check("la telecamera non entra mai in un muro o in un mobile", walls == 0, "%d: %s" % [walls, ", ".join(where)])
	_check("e non fa scatti", fastest < 12.0 and turned < 330.0, "%.1f unità e %.0f gradi al secondo; svelte: %s" % [fastest, turned, turns.keys().filter(func(pair: Array) -> bool: return turns[pair] > 330.0).map(func(pair: Array) -> String: return "%s %.0f" % [pair, turns[pair]])])
	stage.look_at_row(_board.shown().row)
	await _until(func() -> bool: return not stage.is_going())
	var head: Vector2 = stage.seen(Vector3.UP * 1.6)
	await _click_at(_board.rect_of(2).get_center())
	_check("il domatore sta a sinistra delle scritte", head.x > 150.0 and head.x < WardrobeBoard.NAME_AT.x - 300.0, str(head))


# Il pezzo che si sceglie sta intero fra le bande nere e le scritte, in mezzo e grande: ogni pezzo di ogni lama,
# misurato sulla figura com'è davvero in quel momento, mentre respira.
func _check_framing() -> void:
	var stage: WardrobeStage = _screen.stage()
	var room: Rect2 = WardrobeStage.CONFIG.room
	var free: Rect2 = Rect2(20.0, WardrobeBoard.BAR_TOP, WardrobeBoard.NAME_AT.x - 20.0, WardrobeBoard.BAR_LOW - WardrobeBoard.BAR_TOP)
	var bad: PackedStringArray = PackedStringArray()
	var least: float = INF
	var most: float = 0.0
	RenderingServer.render_loop_enabled = false
	for row: int in 6:
		_screen.open(TamerLook.new(), _select.roster.classes[1])
		for n: int in row:
			await _key(KEY_S)
		await _until(func() -> bool: return not stage.is_going())
		for k: int in LASTS[row] + 1:
			await _frames(50)
			for n: int in 4:
				await _frames(9)
				var points: PackedVector3Array = WardrobeFraming.subject(row, stage.pieces(), stage.model(), &"", rad_to_deg(stage.model().rotation.y))
				var box: Rect2 = Rect2(stage.seen(points[0]), Vector2.ZERO)
				for at: Vector3 in points:
					box = box.expand(stage.seen(at))
				var big: float = maxf(box.size.x / room.size.x, box.size.y / room.size.y)
				var aside: Vector2 = (box.get_center() - room.get_center()).abs()
				least = minf(least, big)
				most = maxf(most, maxf(aside.x, aside.y))
				if not free.encloses(box) or big < 0.7 or aside.x > 70.0 or aside.y > 70.0:
					bad.append("%s %d: da %.0v largo %.0v" % [WardrobeBoard.ROWS[row], k, box.position, box.size])
					break
			await _key(KEY_D)
	RenderingServer.render_loop_enabled = true
	_check("il pezzo che si sceglie si vede intero, in mezzo e grande", bad.is_empty(), "almeno %.0f%% dello spazio, al più %.0f pixel dal centro; %s" % [least * 100.0, most, "; ".join(bad)])


# Da ogni lama a ogni altra.
func _pairs() -> Array[Array]:
	var out: Array[Array] = []
	for from: int in 6:
		for to: int in 6:
			if from != to:
				out.append([from, to])
	return out


func _check_leaving() -> void:
	await _key(KEY_ESCAPE)
	_check("Esc torna alla squadra e la vista smette di disegnare", not _screen.is_open() and not _screen.stage().is_running())
	_check("la schermata dice cosa indossa, e i tre domatori ce l'hanno addosso", _worn("Palombaro") and _select.stage().views().all(func(view: TamerView) -> bool: return view.is_running() and view._shown.families == _screen.look().families))
	await _shot("4_squadra")
	await get_tree().create_timer(SquadSelect.CLICK_WAIT + 0.05, true, false, true).timeout
	await _click_at(_select.page().spot_of(&"wardrobe").get_center())
	_check("anche il clic lo apre, su quello che indossa", _screen.is_open() and _screen.look().families[0] == &"diver")
	await _key(KEY_ENTER)
	_check("Invio lo chiude, e la partita non parte", not _screen.is_open() and _told.is_empty())
	for key: Key in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_ENTER, KEY_ENTER, KEY_ENTER] as Array[Key]:
		await _key(key)
	await _frames(3)
	_check("e la via si butta via: la memoria è della partita", not _screen.stage().is_there() and not get_viewport().disable_3d)
	_check("alla partenza dice prima cosa indossa e poi la classe", _told.size() == 2 and _told[0] is TamerLook and (_told[0] as TamerLook).families[0] == &"diver" and _told[1] == _select.roster.classes[1])


func _check_portrait() -> void:
	if DisplayServer.get_name() == "headless":
		print("     il ritratto si controlla solo con lo schermo (xvfb-run)")
		return
	RenderingServer.render_loop_enabled = true
	var view: TamerView = TamerView.new()
	add_child(view)
	for k: int in _select.wardrobe.sets.size():
		var look: TamerLook = TamerLook.new()
		look.put_all(_select.wardrobe.sets[k])
		var face: Texture2D = await view.portrait(look, _select.roster.classes[0])
		var image: Image = face.get_image()
		var used: Rect2i = image.get_used_rect()
		_check("%s: il ritratto riempie il riquadro, col fondo trasparente" % _select.wardrobe.sets[k].title, image.get_size() == Vector2i(256, 256) and used.size.y > 200 and used.size.x > 120 and image.get_pixel(253, 2).a == 0.0, str(used))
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


# Cosa c'è sulla lama con questo nome; scritto, se è quella aperta o se sono mescolati.
func _reads(row: String, what: String) -> bool:
	var k: int = WardrobeBoard.ROWS.find(row)
	return _board.shown().names[k] == what and (_board.told().contains(what) or (k != _board.shown().row and not _board.is_mixed()))


# Il domatore nella via ha addosso proprio quello che dice la schermata.
func _dressed() -> bool:
	return _screen.stage().worn().is_same(_screen.look()) and LookSamples.is_worn(_screen.stage().model(), _screen.look(), _screen._class)


# Le scritte troppo piccole, fuori dallo schermo, a cavallo di una banda o una sopra l'altra.
func _wrong_words() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var rects: Array[Rect2] = []
	for text: Array in _board.texts():
		var rect: Rect2 = EnamelBoard.text_rect(text)
		if text[1] < Enamel.CONFIG.smallest or not Rect2(0.0, 0.0, 1910.0, 1080.0).encloses(rect) or (rect.position.y > WardrobeBoard.BAR_TOP and rect.end.y > WardrobeBoard.BAR_LOW) or (rect.position.y < WardrobeBoard.BAR_TOP and rect.end.y > WardrobeBoard.BAR_TOP) or rect.intersects(_board.lit_rect()):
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
	await _frames(70)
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
