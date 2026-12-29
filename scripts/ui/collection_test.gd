extends Node
## La collezione (docs/superpowers/plans/2026-12-27-collezione-q3-i-mostri-restano.md): cosa si salva,
## quando, e cosa succede se il file manca o è rovinato.
## tools/godot.sh --headless --fixed-fps 60 --path . scenes/tests/test_collection.tscn -- --quit-at-end

const SOLO: String = "res://scenes/moor_solo.tscn"
const KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8]
const ROSTER: RosterData = preload("res://data/config/roster.tres")
const QUESTIONS: QuestionsConfig = preload("res://data/config/questions.tres")
const FERRET: MonsterData = preload("res://data/monsters/furetto_mascherato.tres")
const SNAIL: MonsterData = preload("res://data/monsters/lumaca_felce.tres")
const SNAIL_ELITE: EnemyData = preload("res://data/enemies/nature_elite.tres")

var _file: String = ""
var _checks: int = 0
var _failures: int = 0
var _errors: ScriptErrors = ScriptErrors.new()
# L'ultima cosa detta dalla collezione, e le linee annunciate.
var _kept: Array[MonsterData] = []
var _newest: MonsterData
var _scarf: Texture2D
var _told: int = 0
var _lines: Array[MonsterData] = []


func _ready() -> void:
	OS.add_logger(_errors)
	CollectionSandbox.enter()
	_file = CollectionSystem.file
	_save_checks()
	_broken_checks()
	await _screen_checks()
	_sandbox_checks()
	CollectionSandbox.leave()
	_check(_errors.told_all() == "", "nessun errore in tutta la prova", _errors.told_all())
	OS.remove_logger(_errors)
	print("LA COLLEZIONE: %d controlli, %d sbagliati" % [_checks, _failures])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(1 if _failures > 0 else 0)


func _save_checks() -> void:
	var ochre: Texture2D = QUESTIONS.scarves[0].cloth
	var one: CollectionSystem = _open(true)
	_check(_scarf == null and _kept.is_empty() and _newest == null, "senza file le domande sono da fare")
	one.on_questions_answered(FERRET, ochre)
	_check(_kept == [FERRET] and _scarf == ochre, "risposto alle domande: il primo mostro e la sciarpa")
	_check(_lines.is_empty() and _newest == null, "il primo non si annuncia come preso")
	one = _open(true)
	_check(_kept == [FERRET] and _scarf == ochre, "chiuso e riaperto il gioco ci sono ancora")
	_check(SNAIL_ELITE.monster == SNAIL and SNAIL_ELITE.stage == 3, "la creatura del patto è allo stadio 3")
	one.on_pact_accepted(7, SNAIL_ELITE, null, 1)
	_check(_lines == [SNAIL], "una linea nuova si annuncia")
	_check(_kept == [FERRET, SNAIL] or _kept == [SNAIL, FERRET], "e si ha")
	_check(_kept == ROSTER.monsters.filter(func(data: MonsterData) -> bool: return data in [FERRET, SNAIL]), "nell'ordine della fila")
	one = _open(true)
	_check(_kept.has(SNAIL) and _newest == SNAIL, "è salvata subito, ed è quella nuova")
	var told: int = _told
	one.on_pact_accepted(8, SNAIL_ELITE, null, 1)
	_check(_lines.is_empty() and _told == told, "la stessa linea una seconda volta non dice niente")
	one.on_squad_chosen([FERRET] as Array[MonsterData])
	_check(_newest == SNAIL, "partendo con un altro resta nuova")
	one.on_squad_chosen([SNAIL] as Array[MonsterData])
	_check(_newest == null, "partendo con lei non lo è più")
	_open(true)
	_check(_newest == null and _kept.size() == 2, "nemmeno riaprendo il gioco")
	one.on_start_over_wanted()
	_check(_kept.is_empty() and _scarf == null, "da capo: niente mostri e niente sciarpa")
	_open(true)
	_check(_kept.is_empty() and _scarf == null, "nemmeno riaprendo il gioco")
	one = _open(true)
	one.on_questions_answered(SNAIL, QUESTIONS.alone_scarf.cloth)
	_open(true)
	_check(_scarf == QUESTIONS.alone_scarf.cloth, "anche la sciarpa nera si ricorda")


func _broken_checks() -> void:
	for words: String in ["ciao", "", "[1, 2]", "{\"linee\": 4, \"sciarpa\": [], \"nuova\": 1}"]:
		_write(_file, words)
		_open(true)
		_check(_kept.is_empty() and _scarf == null, "un file rovinato vale come nessun file: '%s'" % words)
	_write(_file, "{\"linee\": [\"mostro_che_non_esiste\", \"lumaca_felce\"], \"sciarpa\": \"scarf_ochre\", \"nuova\": \"mostro_che_non_esiste\"}")
	_open(true)
	_check(_kept == [SNAIL] and _scarf != null and _newest == null, "un mostro che non c'è più si salta")
	_write(_file, "{\"linee\": [\"mostro_che_non_esiste\"], \"sciarpa\": \"scarf_ochre\"}")
	_open(true)
	_check(_kept.is_empty() and _scarf == null, "se non ne resta nessuno si rifanno le domande")
	# Il gioco si è chiuso mentre salvava.
	_write(_file, "{\"linee\": [\"lumaca_felce\"], \"sciarpa\": \"scarf_ochre\"}")
	_write(_file + ".nuovo", "{\"linee\": [\"lum")
	_open(true)
	_check(_kept == [SNAIL], "una scrittura lasciata a metà non rovina quella buona")
	# Chiuso fra il togliere il file vecchio e il mettere il nuovo (su Windows non è un passo solo).
	DirAccess.remove_absolute(_file)
	_write(_file + ".nuovo", "{\"linee\": [\"lumaca_felce\"], \"sciarpa\": \"scarf_ochre\"}")
	_open(true)
	_check(_kept == [SNAIL], "se è rimasto solo il file nuovo si legge quello")
	DirAccess.remove_absolute(_file + ".nuovo")
	# Il disco non si può scrivere.
	CollectionSystem.file = "user://cartella_che_non_c_e/collezione.json"
	var one: CollectionSystem = _open(true)
	one.on_questions_answered(FERRET, QUESTIONS.scarves[1].cloth)
	one.on_pact_accepted(1, SNAIL_ELITE, null, 1)
	_open(false)
	_check(_kept.size() == 2 and _scarf == QUESTIONS.scarves[1].cloth, "se non si può salvare vale finché il gioco è aperto")
	CollectionSystem.file = _file


# --- La prima schermata, nella scena vera ---------------------------------------------------

var _game: Node
var _select: ZonesSquadSelect
var _refused: int = 0


func _screen_checks() -> void:
	var order: Array[MonsterData] = ROSTER.monsters
	var saved_now: String = ""
	var ferret: int = order.find(FERRET)
	var snail: int = order.find(SNAIL)
	var ochre: Texture2D = QUESTIONS.scarves[0].cloth
	_write(_file, "")
	# In memoria c'è una squadra della partita di sempre, con mostri che qui non si hanno.
	SquadSelect._remembered = PackedInt32Array([2, 5, 6])
	SquadSelect._remembered_class = 0
	SquadSelect._ask_again = true
	await _play(true)
	_check(_asks() and not _select._screen.visible and not _select._open, "la prima volta ci sono le domande")
	await _answer(FERRET, ochre)
	_check(_select.step_now() == FirstState.Step.CLASS and _select.current_monster() == ferret and _look_scarf() == ochre, "poi la classe, col mostro e la sciarpa scelti")
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	_check(_select.step_now() == FirstState.Step.WHO and _says("1 di %d è con te" % RosterLines.files().size()), "tornando indietro si vede che si ha solo lui", _told_now())

	await _play(true)
	_check(not _asks() and _select._open and _select.step_now() == FirstState.Step.WHO, "la seconda volta niente domande: si sceglie")
	_check(_select.current_monster() == ferret and _look_scarf() == ochre, "in luce c'è chi si ha, con la sua sciarpa")
	SquadSelect._remembered = PackedInt32Array([snail, 5, 6])
	SquadSelect._ask_again = true
	await _play(false)
	_check(_select.current_monster() == ferret, "anche arrivando dalla partita di sempre con altri in memoria")

	# Chi manca si guarda e basta, con qualunque tasto.
	_refused = 0
	await _key(KEYS[snail])
	_check(_select.current_monster() == snail and _says("???") and not _says(SNAIL.name_at(0)) and _says("non è ancora con te"), "col suo tasto chi manca si guarda", _told_now())
	_check(_refused == 1 and not _select.can_start(), "ma non si prende")
	for code: Key in [KEY_ENTER, KEY_Q, KEY_Z, KEY_X, KEY_C, KEY_G]:
		var before: int = _refused
		await _key(code)
		_check(_refused == before + 1 and _select._open and _select.step_now() == FirstState.Step.WHO and _select.current_monster() == snail, "guardando chi manca %s è rifiutato" % OS.get_keycode_string(code))
	var at: Vector2 = _select.page().spot_of(&"figure", snail).get_center()
	await _wait_click()
	await _click(at)
	_check(_select._open and _select.step_now() == FirstState.Step.WHO, "e anche il clic")
	await _key(KEYS[ferret])
	await _key(KEY_ENTER)
	await _key(KEYS[snail])
	_check(_select.step_now() == FirstState.Step.WHO and _select.current_monster() == snail, "dalle mosse, il tasto di chi manca torna alla fila")

	# Un patto vero nella partita: da lì il mostro c'è.
	await _key(KEYS[ferret])
	for code: Key in [KEY_ENTER, KEY_ENTER, KEY_ENTER]:
		await _key(code)
	await _frames(10)
	_check(not _select._open and (_game.get_node("Squad") as Squad).monsters == [FERRET], "si parte con lui")
	(_game.get_node("PactSystem") as PactSystem).pact_accepted.emit(3, SNAIL_ELITE, null, 9)
	await _frames(3)
	_check(not _select._open and not _asks(), "il patto non apre niente")
	SquadSelect._ask_again = false
	await _play(true)
	_check(not _select._open and (_game.get_node("Squad") as Squad).monsters == [FERRET], "R riparte con lo stesso di prima")
	# Anche ripartendo con R la creatura vicina sa cosa manca: qui solo la tartaruga.
	saved_now = FileAccess.get_file_as_string(_file)
	var wrong: PackedStringArray = PackedStringArray()
	for n: int in 3:
		CollectionSandbox.lack("tartaruga_cyborg", order)
		SquadSelect._ask_again = false
		await _play(true)
		var near: Array = (_game.get_node("ZonesFirst") as ZonesFirst).tracks().map(func(one: ZonesFirst.Track) -> MonsterData: return one.kind.monster)
		if not near.has(order[6]):
			wrong.append(str(near.map(func(one: MonsterData) -> String: return one.name_at(0))))
	_check(wrong.is_empty(), "e fra le tre vicine c'è quella che manca", ", ".join(wrong))
	_write(_file, saved_now)
	SquadSelect._ask_again = true
	await _play(true)
	_check(_select.current_monster() == snail and _says("nuovo") and _says("2 di %d sono con te" % RosterLines.files().size()), "C: in luce c'è quello nuovo", _told_now())
	# Se si preferisce un altro, la volta dopo in luce c'è l'altro.
	await _key(KEYS[ferret])
	for code: Key in [KEY_ENTER, KEY_ENTER, KEY_ENTER]:
		await _key(code)
	SquadSelect._ask_again = true
	await _play(true)
	_check(_select.current_monster() == ferret and _says("nuovo"), "visto una volta, quello nuovo non torna in luce da solo ma resta segnato", _told_now())
	await _key(KEYS[snail])
	for code: Key in [KEY_ENTER, KEY_ENTER, KEY_ENTER]:
		await _key(code)
	await _frames(10)
	_check((_game.get_node("Squad") as Squad).monsters == [SNAIL], "e si parte con lui")
	SquadSelect._ask_again = true
	await _play(true)
	_check(not _says("nuovo") and _select.current_monster() == snail, "dopo non è più nuovo")

	# I comandi di prova.
	var saved: String = FileAccess.get_file_as_string(_file)
	await _key(KEY_P)
	_check(_select.trials().map(func(row: PackedStringArray) -> String: return row[1]) == ["K", "U"] and _says("rifai le domande") and _says("tutti i mostri") and _covered() == "", "P apre i comandi di prova, K e U, e niente si copre", _covered())
	await _key(KEY_P)
	await _key(KEY_U)
	_check(not _says("???") and not _says("di 8"), "U: si vedono tutti")
	await _key(KEY_8)
	for code: Key in [KEY_ENTER, KEY_ENTER, KEY_ENTER]:
		await _key(code)
	await _frames(10)
	_check((_game.get_node("Squad") as Squad).monsters == [order[7]], "e si parte con uno che non si ha")
	_check(FileAccess.get_file_as_string(_file) == saved, "la collezione salvata non cambia")
	SquadSelect._ask_again = true
	await _play(false)
	_check(_select.current_monster() == 7 and not _says("???"), "vale finché il gioco è aperto")
	await _key(KEY_ENTER)
	await _key(KEY_U)
	_check(_select.step_now() == FirstState.Step.WHO and _says("???"), "di nuovo U: tornano le sagome, e si torna alla fila")
	await _key(KEYS[ferret])
	await _key(KEY_K)
	_check(_says("INVIO sì") and _says("ESC no"), "K chiede conferma")
	await _key(KEY_D)
	_check(_select.current_monster() == ferret and _says("INVIO sì"), "e intanto gli altri tasti non fanno niente")
	await _key(KEY_ESCAPE)
	_check(not _says("INVIO sì") and FileAccess.get_file_as_string(_file) == saved, "Esc: non cambia niente")
	await _key(KEY_K)
	await _click(_select.page().spot_of(&"yes").get_center())
	_check(not _asks(), "un clic appena aperta non conferma")
	await _wait_click()
	await _click(_select.page().spot_of(&"no").get_center())
	_check(not _says("INVIO sì") and not _asks(), "il clic su no")
	await _key(KEY_K)
	await _key(KEY_ENTER)
	await _frames(5)
	_check(_asks() and not _select._open and not _select._screen.visible, "Invio: si torna alle domande")
	await _play(true)
	_check(_asks(), "anche riaprendo il gioco")
	await _answer(SNAIL, QUESTIONS.alone_scarf.cloth)
	_check(_select.current_monster() == snail and _look_scarf() == QUESTIONS.alone_scarf.cloth, "e si ricomincia con altre risposte")
	_clear()


# Ogni prova che apre la scena da soli mette da parte la collezione vera.
func _sandbox_checks() -> void:
	var careless: PackedStringArray = PackedStringArray()
	for path: String in DirAccess.get_files_at("res://scenes/tests"):
		var text: String = FileAccess.get_file_as_string("res://scenes/tests/" + path)
		if not path.ends_with(".tscn") or not text.contains(SOLO):
			continue
		var is_careful: bool = false
		for line: String in text.split("\n"):
			if line.contains("type=\"Script\""):
				is_careful = is_careful or FileAccess.get_file_as_string("res://" + line.get_slice("res://", 1).get_slice("\"", 0)).contains("CollectionSandbox.enter()")
		if not is_careful:
			careless.append(path)
	for folder: String in ["res://scripts/ui/", "res://scripts/zones_spike/", "res://scripts/systems/"]:
		for path: String in DirAccess.get_files_at(folder):
			var code: String = FileAccess.get_file_as_string(folder + path) if path.ends_with(".gd") else ""
			var opens: bool = code.contains("change_scene_to_file") or code.contains("LoadingScreen.travel") or code.contains("load(SOLO)")
			if opens and code.contains("\"%s\"" % SOLO) and not code.contains("CollectionSandbox.enter()"):
				careless.append(path)
	_check(careless.is_empty(), "nessuna prova tocca la collezione vera", ", ".join(careless))


# La scena da capo; from_disk = come riaprendo il gioco.
func _play(from_disk: bool) -> void:
	_clear()
	await _frames(2)
	if from_disk:
		CollectionSystem.forget()
	_game = (load(SOLO) as PackedScene).instantiate()
	_select = _game.get_node("SquadSelect") as ZonesSquadSelect
	_select.choice_refused.connect(func() -> void: _refused += 1)
	add_child(_game)
	await _frames(8)


func _clear() -> void:
	for old: Node in get_children():
		remove_child(old)
		old.free()


func _asks() -> bool:
	return (_game.get_node("Questions") as QuestionsScreen).is_open()


# Come in fondo alle domande (il giro intero coi tasti lo fanno test_questions e test_start_scene).
func _answer(first: MonsterData, scarf: Texture2D) -> void:
	var questions: QuestionsScreen = _game.get_node("Questions") as QuestionsScreen
	questions._state.monsters = [first] as Array[MonsterData]
	questions._state.looked = 0
	questions._state.scarf = ScarfColorData.new()
	questions._state.scarf.cloth = scarf
	questions._finish()
	await _frames(3)


func _look_scarf() -> Texture2D:
	return SquadSelect._look.own_scarf


func _told_now() -> String:
	return _select.page().told()


func _says(words: String) -> bool:
	return _told_now().contains(words)


func _covered() -> String:
	var items: Array[FirstPage.Item] = _select.page().items()
	for k: int in items.size():
		if not Rect2(0.0, 0.0, 1920.0, 1080.0).encloses(items[k].box):
			return "\"%s\" esce dallo schermo" % items[k].text
		for other: int in range(k + 1, items.size()):
			if items[k].box.grow(-1.5).intersects(items[other].box.grow(-1.5)):
				return "\"%s\" sopra \"%s\"" % [items[k].text, items[other].text]
	return ""


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _click(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
		get_viewport().push_input(click, true)
		await _frames(1)


# Quanto basta perché un clic conti: è tempo vero.
func _wait_click() -> void:
	var from: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < SquadSelect.CLICK_WAIT * 1000.0 + 40.0:
		await get_tree().process_frame


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


# --- Attrezzi del salvataggio ----------------------------------------------------------------

# Un nodo nuovo, come ricaricando la scena; from_disk = come riaprendo il gioco.
func _open(from_disk: bool) -> CollectionSystem:
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	if from_disk:
		CollectionSystem.forget()
	var one: CollectionSystem = CollectionSystem.new()
	one.roster = ROSTER
	one.questions = QUESTIONS
	_kept = []
	_newest = null
	_scarf = null
	_lines = []
	one.collection_told.connect(func(kept: Array[MonsterData], newest: MonsterData, scarf: Texture2D) -> void:
		_told += 1
		_kept = kept
		_newest = newest
		_scarf = scarf)
	one.line_kept.connect(func(monster: MonsterData) -> void: _lines.append(monster))
	add_child(one)
	one.tell()
	return one


func _write(path: String, words: String) -> void:
	var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	out.store_string(words)
	out.close()


func _check(ok: bool, what: String, told: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("%s %s%s" % ["[ok]" if ok else "[NO]", what, "" if told.is_empty() else ": " + told])
