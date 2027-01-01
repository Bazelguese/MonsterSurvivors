extends Node
## La prova della prima schermata (passo I6 dell'interfaccia), da sola: a squadra intera (arena e
## canyon) e con un mostro solo (brughiera), coi tasti e col mouse veri. Controlla che si legga
## tutto quello che si sa di mostri, mosse e classi, che ci stia e che niente si copra. Cosa parte
## nella partita lo provano test_class_squads, test_start_moves e test_zones_squad.
## Scena: scenes/tests/test_squad_screen.tscn. Si lancia con --headless --fixed-fps 60; dopo "--":
##   --quit-at-end      fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --shots=<cartella> fotografa (serve uno schermo, anche finto); --only=shots soltanto le foto
##   --tour             il giro della schermata, da registrare con --write-movie <file>.avi --fixed-fps 30

const EXPECTED: int = 88
## L'ultimo mostro del roster (una linea nuova va in fondo).
static var LAST: int = (load("res://data/config/roster.tres") as RosterData).monsters.size() - 1
const SCREEN: PackedScene = preload("res://scenes/squad_select.tscn")
const SINGLE: Script = preload("res://scripts/zones_spike/zones_squad_select.gd")
const LINKS: LinksConfig = preload("res://data/config/links.tres")
const VIEW: Rect2 = Rect2(0.0, 0.0, 1920.0, 1080.0)
const LONGEST_NOTE: String = "Rompe la Pietra con l'occhio: 2 sulla mappa."

var _select: SquadSelect
var _page: FirstPage
var _roster: RosterData
var _sent: Array = []
var _firsts: Array = []
var _refused: int = 0
var _shots: String = ""
var _checks: int = 0
var _failed: int = 0
var _errors: ScriptErrors = ScriptErrors.new()


func _ready() -> void:
	OS.add_logger(_errors)
	var asked: PackedStringArray = OS.get_cmdline_user_args()
	for arg: String in asked:
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
	if asked.has("--tour"):
		await _open(true)
		await _tour()
		return
	if not _shots.is_empty():
		RenderingServer.render_loop_enabled = false  # si disegna solo quando si fotografa
	if not asked.has("--only=shots"):
		await _whole_team()
		await _two_elements()
		await _reads_all()
		await _mouse()
		await _start_and_again()
		await _one_monster()
		await _bones()
		await _missing_ones()
		_check(_checks == EXPECTED - 2, "i controlli sono tutti", "%d su %d" % [_checks + 2, EXPECTED])
	if not _shots.is_empty():
		await _photos()
	OS.remove_logger(_errors)
	_check(_errors.count == 0 and _errors.engine == 0 or DisplayServer.get_name() != "headless" and _errors.count == 0, "nessun errore in tutta la prova", _errors.told())
	print("PRIMA SCHERMATA: %d controlli, %d sbagliati" % [_checks, _failed])
	if asked.has("--quit-at-end"):
		get_tree().quit(1 if _failed > 0 else 0)


# --- A squadra intera ----------------------------------------------------------------------

func _whole_team() -> void:
	_forget()
	await _open(false)
	_check(_step() == FirstState.Step.WHO and _says("Chi viene con te?") and _says("0 di 3") and _page.spots(&"figure") == 8, "si apre sugli otto mostri in fila, con nessuno scelto", _page.told().left(60))
	_check(_select.stage().monsters_shown() == 8 and _in_row().size() == 8 and _in_row().all(func(k: int) -> bool: return _says(_roster.monsters[k].name_at(0))), "ognuno ha il suo nome")
	await _key(KEY_A)
	_check(_select.current_monster() == LAST and _says(_roster.monsters[LAST].name_at(0)) and _select.stage().monsters_shown() == 8, "scorrendo arrivano gli altri, sempre otto alla volta", _page.told().left(60))
	await _key(KEY_D)
	# Dove porta davvero lo guarda test_start_scene: qui la scena non deve cambiare.
	var title: String = _select.title_scene
	_select.title_scene = ""
	_select._refresh()
	await _key(KEY_ESCAPE)
	_check(_step() == FirstState.Step.WHO and _select._open and not _says("torna al titolo") and title.ends_with("title.tscn"), "senza un titolo Esc qui non fa niente")
	_select.title_scene = title
	await _key(KEY_Q)
	_check(_step() == FirstState.Step.WHO and _refused == 1, "senza nessuno in squadra alle mosse non si va")
	await _key(KEY_ENTER)
	_check(_select._selected() == PackedInt32Array([0]) and _says("1 di 3"), "Invio mette in squadra chi è in luce")
	await _key(KEY_ENTER)
	_check(_select._selected() == PackedInt32Array([0]) and _refused == 2 and _says("scegli ancora 2 mostri"), "di nuovo Invio: dice che ne mancano due")
	await _key(KEY_A)
	_check(_select.current_monster() == LAST and _says("porta %s" % _roster.monsters[LAST].name_at(0)) and _select._selected().size() == 1, "A, dal primo: l'ultimo viene in luce, ma non è ancora in squadra")
	await _key(KEY_ENTER)
	await _key(KEY_3)
	_check(_select._selected() == PackedInt32Array([0, 2, LAST]) and _select.current_monster() == 2 and _says("avanti"), "3: il terzo entra e viene in luce; la squadra è piena")
	await _key(KEY_5)
	_check(_select._selected().size() == 3 and _refused == 3 and _select.current_monster() == 4, "un quarto è rifiutato, ma si guarda")
	await _key(KEY_ESCAPE)
	_check(_select._selected() == PackedInt32Array([0, LAST]), "Esc lascia l'ultimo scelto")
	await _key(KEY_3)
	await _key(KEY_ENTER)
	_check(_step() == FirstState.Step.MOVES and _says("Cosa sa fare?") and _page.spots(&"mate") == 3 and _select.current_monster() == 2, "Invio, squadra piena: passiva e mosse, coi nomi dei tre")
	await _loadout()
	await _classes()


# Chi comincia con due elementi: J dice quale usa per Assalto e Stuzzica.
func _two_elements() -> void:
	_forget()
	await _open(false)
	var at: int = _roster.monsters.find_custom(func(monster: MonsterData) -> bool: return monster.elements(0).size() > 1)
	while _select.current_monster() != at:
		await _key(KEY_D)
	await _key(KEY_ENTER)
	await _key(KEY_1)
	await _key(KEY_2)
	await _key(KEY_ENTER)
	while _select.current_monster() != at:
		await _key(KEY_D)
	var both: MonsterData = _roster.monsters[at]
	var taunt: TechniqueData = both.start_move_choices().filter(func(move: TechniqueData) -> bool: return move.owner_element)[0]
	_check(taunt.element_in(both, 0) == both.primary_type and _says("Assalto e Stuzzica di %s" % both.primary_type.display_name) and _page.spots(&"element") == 1, "con due elementi, Assalto e Stuzzica partono dal primo")
	await _key(KEY_J)
	_check(taunt.element_in(both, 0) == both.secondary_type and taunt.fitted_to(both, 0).type == both.secondary_type and _says("Assalto e Stuzzica di %s" % both.secondary_type.display_name), "J: passano al secondo")
	await _key(KEY_J)
	_check(taunt.element_in(both, 0) == both.primary_type, "J di nuovo: tornano al primo")


func _loadout() -> void:
	var data: MonsterData = _roster.monsters[2]
	var choices: Array[TechniqueData] = data.start_move_choices()
	_check(_page.spots(&"passive") == 2 and _page.spots(&"move") == choices.size() and _select.moves_for(2) == [choices[0], choices[1]], "due passive e le mosse d'inizio, già scelte le prime")
	await _key(KEY_D)
	_check(_select.current_monster() == LAST, "D: un altro della squadra")
	# L'axolotl il secondo elemento lo prende evolvendo: qui non c'è niente da scegliere.
	_check(_roster.monsters[LAST].elements(0).size() == 1 and _page.spots(&"element") == 0, "chi ha un elemento solo non sceglie quello di Assalto e Stuzzica")
	await _key(KEY_D)
	_check(_select.current_monster() == 0, "in giro, fino al primo")
	var passives: Array[PassiveData] = _roster.monsters[0].passives
	await _key(KEY_S)
	_check(_select._picked_passive(0) == passives[1], "S: l'altra passiva")
	await _key(KEY_W)
	_check(_select._picked_passive(0) == passives[0], "W: di nuovo la prima")
	await _key(KEY_S)
	await _key(KEY_Q)
	_check(_select.moves_for(0).size() == 1 and not _select.can_start() and _says("scegli ancora una mossa"), "Q lascia la prima mossa, e Invio dice cosa manca")
	await _key(KEY_ENTER)
	_check(_step() == FirstState.Step.MOVES and _refused == 4, "con una mossa in meno non si va avanti")
	await _key(KEY_D)
	await _key(KEY_ENTER)
	_check(_select.current_monster() == 0 and _step() == FirstState.Step.MOVES, "da un altro mostro, Invio porta da chi manca una mossa")
	await _key(KEY_R)
	var first: Array[TechniqueData] = _roster.monsters[0].start_move_choices()
	_check(_select.moves_for(0) == [first[1], first[2]] and _says_all(TechniqueInfo.help_line(first[2])), "R prende la terza, e se ne legge tutto")
	await _key(KEY_F)
	_check(_select.moves_for(0) == [first[1], first[2]] and _refused == 5, "una mossa in più è rifiutata")
	await _key(KEY_R)
	await _key(KEY_Y)
	_check(first.size() == 6 and _select.moves_for(0) == [first[1], first[5]], "R la lascia, Y prende la sesta: una mossa comune")


func _classes() -> void:
	await _key(KEY_ENTER)
	_check(_step() == FirstState.Step.CLASS and _select._class == 0 and _page.spots(&"figure") == 3 and _says("Che domatore sei?"), "Invio: le tre classi, si parte dalla prima")
	_check(_select.can_start() and _says("inizia la partita"), "tutto pronto: Invio adesso fa partire")
	_check(_select.stage().views().size() == 3 and _select.stage().views().all(func(view: TamerView) -> bool: return view.is_running()), "i tre domatori si disegnano")
	await _key(KEY_D)
	_check(_select._class == 1 and not _select.can_start() and _says("scegli ancora 1 mostro"), "D: lo Stratega ne porta quattro, ne manca uno")
	await _key(KEY_D)
	_check(_select._class == 2 and _select._selected() == PackedInt32Array([0, LAST]) and _says_all("Resta fuori Ciottolo."), "D: il Cacciatore ne porta due, e dice chi resta fuori", str(_select._selected()))
	await _key(KEY_D)
	_check(_select._class == 0 and _select._selected() == PackedInt32Array([0, 2, LAST]), "tornando allo Specialista non si è perso nessuno")
	await _key(KEY_D)
	await _key(KEY_ENTER)
	_check(_step() == FirstState.Step.WHO and _says("3 di 4"), "Invio, con uno in meno: si torna a sceglierlo")
	_check(_select.stage().views().all(func(view: TamerView) -> bool: return not view.is_running()), "e i domatori non si disegnano più")
	await _key(KEY_C)
	_check(_step() == FirstState.Step.CLASS and _select._class == 2, "C: il Cacciatore, e si va al suo passo")
	await _key(KEY_1)
	_check(_step() == FirstState.Step.WHO and _select._selected() == PackedInt32Array([LAST]), "1: si torna ai mostri; con due posti chi era fuori è uscito davvero", str(_select._selected()))
	await _key(KEY_P)
	_check(_page.spots(&"trial") == 0 and _select.trials().is_empty() and not _says("le prove"), "le modalità stanno nel titolo: P non apre niente")
	await _key(KEY_ESCAPE)
	_check(_select._selected().is_empty() and _says("torna al titolo") and _apart(), "Esc lascia l'ultimo, poi porta al titolo", _covered())


# --- Si legge tutto ------------------------------------------------------------------------

# Ogni mostro in ogni passo, ogni mossa, ogni classe: c'è tutto, ci sta, non si copre.
func _reads_all() -> void:
	for links: LinksConfig in [LINKS, null] as Array[LinksConfig]:
		_select.links_config = links
		var unsaid: PackedStringArray = PackedStringArray()
		var wrong: PackedStringArray = PackedStringArray()
		var least: float = 1.0
		var tightest: String = ""
		await _key(KEY_X)
		_fill([0, 1, 2, 3])
		for turn: int in 2:
			for index: int in _roster.monsters.size():
				_select._order = PackedInt32Array([index, (index + 1) % _roster.monsters.size(), (index + 2) % _roster.monsters.size(), (index + 3) % _roster.monsters.size()])
				_select._enter(FirstState.Step.WHO)
				_select.look_at(index)
				_look(unsaid, wrong, _monster_facts(index))
				_select._enter(FirstState.Step.MOVES)
				var choices: Array[TechniqueData] = _roster.monsters[index].start_move_choices()
				for k: int in choices.size():
					_select._told = k
					_select._remembered_passives[index] = turn
					_select._refresh()
					_look(unsaid, wrong, _move_facts(index, choices[k], links))
					if _page.share() < least:
						least = _page.share()
						tightest = "%s, %s" % [_roster.monsters[index].display_name, choices[k].display_name]
		for k: int in 3:
			_select._pick_class(k)
			_look(unsaid, wrong, _class_facts(k))
		var how: String = "coi colpi legati" if links != null else "senza colpi legati"
		_check(unsaid.is_empty(), "%s: di ogni mostro, mossa e classe si legge tutto" % how, " | ".join(unsaid.slice(0, 4)))
		_check(wrong.is_empty(), "%s: ci sta sempre e niente si copre" % how, " | ".join(wrong.slice(0, 4)))
		_check(least >= 0.8, "%s: la colonna si stringe poco" % how, "%.2f, %s" % [least, tightest])
	_select.links_config = LINKS
	var bare: Array = _roster.monsters.filter(func(one: MonsterData) -> bool: return one.pitch == "" or one.role == "")
	_check(bare.is_empty(), "ogni mostro ha ruolo e frase")


func _look(unsaid: PackedStringArray, wrong: PackedStringArray, facts: PackedStringArray) -> void:
	for fact: String in facts:
		if not _says_all(fact):
			unsaid.append("%s, %s: \"%s\"" % [_select.roster.monsters[_select._looked].name_at(0), _select._told, fact])
	if _covered() != "":
		wrong.append(_covered())
	if _page.column_end() > _page.column().end.y + 6.0:
		wrong.append("%s: la colonna arriva a %d" % [_roster.monsters[_select.current_monster()].name_at(0), int(_page.column_end())])


func _monster_facts(index: int) -> PackedStringArray:
	var data: MonsterData = _roster.monsters[index]
	var facts: PackedStringArray = [data.name_at(0), data.role, data.pitch, data.primary_type.display_name, FirstPage.ZONE_WORDS[data.zone], "Debole contro"]
	for move: TechniqueData in data.signature_moves_at(0):
		facts.append(move.display_name)
		facts.append(FirstPage._numbers(move))
	return facts


func _move_facts(index: int, told: TechniqueData, links: LinksConfig) -> PackedStringArray:
	var data: MonsterData = _roster.monsters[index]
	var facts: PackedStringArray = PackedStringArray()
	for passive: PassiveData in data.passives:
		facts.append(passive.display_name)
		facts.append(passive.description)
		facts.append(passive.duel_text)
		if passive.late_text() != "":
			facts.append(passive.late_text())
	for move: TechniqueData in data.start_move_choices() + data.signature_moves_at(0):
		facts.append(move.display_name)
		# Le mosse comuni si raccontano solo quando le si guarda.
		if move == told or not data.common_moves.entries.any(func(entry: MoveEntry) -> bool: return entry.move == move):
			var does: String = ChoiceFacts.without_numbers(TechniqueInfo.describe(move, move.element_in(data, 0)))
			facts.append_array(does.split(" · ") if does != "" else PackedStringArray(["Solo danno"]))
		for row: PackedStringArray in MoveChoice.numbers(move):
			facts.append(row[1])
	facts.append_array(TechniqueInfo.duel_line(told).split(" · se attacca")[0].split(" · "))
	# Chi non si usa in difesa non ha la frase dell'aiuto.
	if TechniqueInfo.help_line(told) != "":
		facts.append(TechniqueInfo.help_line(told))
	facts.append(TechniqueInfo.trains_line(told))
	if links != null and told.character != null:
		facts.append_array([told.character.display_name, told.character.when_text, told.character.text])
	return facts


func _class_facts(k: int) -> PackedStringArray:
	var data: ClassData = _roster.classes[k]
	return [data.display_name, "%d mostri" % _roster.field_size(k), data.bonus_text, data.duel_text, data.charge_text, data.all_out_text, "guardaroba", FirstPage.HELP_TEXT]


# --- Mouse ---------------------------------------------------------------------------------

func _mouse() -> void:
	_forget()
	_select._class = -1
	_select._show_again()
	await _wait()
	await _hover(_page.spot_of(&"figure", 3).get_center())
	_check(_select._pointed == 3 and _select.current_monster() == 0 and _select._selected().is_empty(), "il mouse accende, e non sceglie")
	await _click(_page.spot_of(&"figure", 3).get_center())
	_check(_select.current_monster() == 3 and _select._selected() == PackedInt32Array([3]), "il clic porta in luce e in squadra")
	await _press_mouse(_page.spot_of(&"figure", 3).get_center())
	_check(_select._selected() == PackedInt32Array([3]), "il secondo di un doppio clic non lo toglie")
	await _wait()
	await _click(_page.spot_of(&"figure", 3).get_center())
	_check(_select._selected().is_empty(), "un altro clic su chi è in luce lo toglie")
	_fill([0, 3, 5])
	_select._refresh()
	await _wait()
	await _click(_page.spot_of(&"figure", 5).get_center())
	_check(_select.current_monster() == 5 and _select._selected().size() == 3, "chi è già in squadra col clic si guarda soltanto")
	await _wait()
	await _click(_page.spot_of(&"step", 1).get_center())
	_check(_step() == FirstState.Step.MOVES and _select.current_monster() == 5, "il clic su un passo ci va")
	await _hover(_page.spot_of(&"move", 3).get_center())
	var last: TechniqueData = _roster.monsters[5].start_move_choices()[3]
	var where: Rect2 = _page.spot_of(&"move", 3)
	_check(_select._told == 3 and _says_all(TechniqueInfo.help_line(last)) and _select.moves_for(5).size() == 2, "il mouse su una mossa ne fa leggere tutto")
	await _hover(_page.spot_of(&"move", 0).get_center())
	_check(_page.spot_of(&"move", 3) == where, "e passando da una all'altra niente si sposta")
	await _wait()
	await _click(_page.spot_of(&"passive", 1).get_center())
	await _wait()
	await _click(_page.spot_of(&"mate", 0).get_center())
	_check(_select._passive_index(5) == 1 and _select.current_monster() == 0, "il clic sceglie la passiva, e il nome di un altro lo fa guardare")
	await _wait()
	await _click(_page.spot_of(&"go").get_center())
	await _wait()
	await _click(_page.spot_of(&"figure", 1).get_center())
	_check(_step() == FirstState.Step.CLASS and _select._class == 1, "avanti, e il clic sullo Stratega")
	await _wait()
	await _press_mouse(VIEW.get_center() + Vector2(0.0, -400.0), MOUSE_BUTTON_RIGHT)
	_check(_step() == FirstState.Step.MOVES, "il tasto destro torna indietro")


# --- Si parte ------------------------------------------------------------------------------

func _start_and_again() -> void:
	await _key(KEY_Z)
	var was: Array[MonsterData] = [_roster.monsters[0], _roster.monsters[3], _roster.monsters[5]]
	await _key(KEY_ENTER)
	var sent: bool = _sent.size() == 1 and _sent[0][0] == _roster.classes[0] and _sent[0][3] == was
	_check(sent and (_sent[0][2] as Array)[2] == _roster.monsters[5].passives[1] and (_sent[0][1] as Array).size() == 3, "\"Z, Invio\" con tutto pronto: partono classe, mosse, passive e squadra")
	_check(not _select._open and not (_select._screen as Control).visible and _select.stage().views().all(func(view: TamerView) -> bool: return not view.is_running()), "e la schermata si chiude, senza più disegnare")
	# R: la scena si ricarica e si riparte subito.
	await _open(false)
	_check(not _select._open and _sent.size() == 2 and _sent[1] == _sent[0], "R: stessa squadra, senza schermata")
	# C: si torna qui, con tutto già scelto.
	SquadSelect._ask_again = true
	await _open(false)
	_check(_select._open and _step() == FirstState.Step.WHO and _select._selected() == PackedInt32Array([0, 3, 5]), "C: si ritrova tutto già scelto")
	for n: int in 3:
		await _key(KEY_ENTER)
	_check(_sent.size() == 3 and _sent[2] == _sent[0], "e con tre Invio si riparte uguale")


# --- Un mostro solo ------------------------------------------------------------------------

func _one_monster() -> void:
	_forget()
	await _open(true)
	_check(_says("Con chi parti?") and _says("parti con Scintillo") and not _says("0 di 1"), "nella brughiera se ne sceglie uno: quello in luce")
	await _key(KEY_D)
	await _key(KEY_D)
	_check(_select._selected() == PackedInt32Array([2]) and _says("parti con Ciottolo"), "A e D cambiano chi parte")
	var unsaid: PackedStringArray = PackedStringArray()
	var wrong: PackedStringArray = PackedStringArray()
	var notes: Dictionary[TypeData, String] = {}
	for one: MonsterData in _roster.monsters:
		notes[one.primary_type] = LONGEST_NOTE
	(_select as ZonesSquadSelect).on_keys_changed(notes)
	for index: int in 8:
		_select.look_at(index)
		_look(unsaid, wrong, _monster_facts(index) + PackedStringArray([LONGEST_NOTE]))
		_select._enter(FirstState.Step.MOVES)
		_look(unsaid, wrong, PackedStringArray())
		_select._enter(FirstState.Step.WHO)
	_check(unsaid.is_empty() and wrong.is_empty(), "di ognuno si legge tutto, anche cosa rompe sulla mappa", " | ".join(unsaid + wrong))
	await _key(KEY_2)
	await _key(KEY_ENTER)
	_check(_step() == FirstState.Step.MOVES and _page.spots(&"mate") == 0, "le sue mosse, senza altri nomi")
	await _key(KEY_ENTER)
	_check(_says("vedi chi ti segue"), "la classe, e poi chi ti segue")
	await _key(KEY_ENTER)
	_check(_firsts.size() == 1 and _firsts[0] == _roster.monsters[1] and _sent.size() == 3, "parte il primo; la partita aspetta gli altri")
	(_select as ZonesSquadSelect).on_first_reopened()
	_check(_select._open and _step() == FirstState.Step.WHO and _select.current_monster() == 1, "\"Cambia il primo\" riapre qui, su chi era stato scelto")


# --- Chi manca alla collezione -------------------------------------------------------------

# Lo stato lo fa la prova: chi manca lo decide ZonesSquadSelect (test_collection).
func _missing_ones() -> void:
	_forget()
	await _open(true)
	var before: String = _page.told()
	_show_missing([], -1)
	_check(_page.told() == before and not _says("%d di %d" % [_roster.monsters.size(), _roster.monsters.size()]), "senza nessuno che manca la pagina è quella di prima")
	var leaks: PackedStringArray = PackedStringArray()
	var wrong: PackedStringArray = PackedStringArray()
	var count: int = _roster.monsters.size()
	for index: int in count:
		var others: Array = range(_roster.monsters.size()).filter(func(k: int) -> bool: return k != index)
		_select._looked = index
		_show_missing([index], -1)
		var data: MonsterData = _roster.monsters[index]
		for secret: String in [data.name_at(0), data.role, data.pitch, FirstPage.ZONE_WORDS[data.zone], LONGEST_NOTE, "Debole contro"] + data.signature_moves_at(0).map(func(move: TechniqueData) -> String: return move.display_name):
			if _says_all(secret):
				leaks.append("%s: %s" % [data.name_at(0), secret])
		if not (_says("???") and _says_all(data.primary_type.display_name) and _says_all("Non è ancora con te") and _says_all("Fai un patto con una creatura così, nella brughiera") and _says("%d di %d sono con te" % [count - 1, count])):
			leaks.append("%s: %s" % [data.name_at(0), _page.told()])
		_show_missing(others, index)
		if _covered() != "":
			wrong.append(_covered())
		if not _says("1 di %d è con te" % count) or not _says("nuovo") or not _says(data.name_at(0)):
			leaks.append("solo %s: %s" % [data.name_at(0), _page.told()])
		# Nella fila, visto da un altro.
		_select._looked = posmod(index + 1, count)
		_show_missing(others, index)
		if _covered() != "" or not _says("nuovo") or not _says(data.name_at(0)):
			wrong.append("%s nella fila: %s" % [data.name_at(0), _covered()])
		_show_missing([1, 4, 6].filter(func(k: int) -> bool: return k != index), index)
		if _covered() != "":
			wrong.append(_covered())
	_check(leaks.is_empty(), "di chi manca si sa solo l'elemento, e chi si ha si legge", " | ".join(leaks.slice(0, 3)))
	_check(wrong.is_empty(), "e niente si copre, con uno, cinque e sette", " | ".join(wrong.slice(0, 3)))
	_check(_page.items().all(func(item: FirstPage.Item) -> bool: return item.size >= 16), "niente è più piccolo di 16")
	# La conferma.
	var state: FirstState = _select._state()
	state.sure = "Cancello i mostri presi e la sciarpa, e torniamo al lago?"
	_page.show_state(state)
	_check(_says(state.sure) and _says("INVIO sì") and _says("ESC no") and not _says("guarda gli altri") and _covered() == "", "la conferma prende il posto dei comandi", _covered())
	_check(_page.spots(&"yes") == 1 and _page.spots(&"no") == 1 and _page.spots(&"go") == 0, "e si può rispondere col mouse")
	# In scena: neri, e non esultano.
	var stage: SunsetStage = _select.stage()
	_select._looked = 2
	_show_missing([2, 3], -1)
	for wait: int in 200:
		if stage.bones_of(2) != null and stage.bones_of(0) != null:
			break
		await _frames(2)
	_check(range(_roster.monsters.size()).all(func(k: int) -> bool: return (stage._monsters[k].material.get_shader_parameter(&"hidden") == 1.0) == (k in [2, 3])), "sono sagome nere solo loro")
	var cheered: bool = false
	for wait: int in 60:
		await _frames(1)
		cheered = cheered or stage.bones_of(2).is_gesturing()
	_check(not cheered and stage.bones_of(2).is_running(), "una sagoma nera respira ma non esulta")
	_show_missing([3], -1)
	_check(stage._monsters[2].material.get_shader_parameter(&"hidden") == 0.0, "appena si ha torna com'è")
	_check(FirstState.new().missing_lines.is_empty() and not FirstState.new().is_missing(0), "di norma non manca nessuno")


# Chi è nella fila adesso: otto alla volta.
func _in_row() -> Array:
	var count: int = _roster.monsters.size()
	return range(count).filter(func(k: int) -> bool: return k == _select.current_monster() or _page.config.has_room(posmod(k - _select.current_monster(), count), count))


func _show_missing(missing: Array, newest: int) -> void:
	var state: FirstState = _select._state()
	state.note = LONGEST_NOTE
	state.missing_lines = PackedInt32Array(missing)
	state.newest = newest
	if state.is_missing(state.looked):
		state.go = "non è ancora con te"
	if missing.is_empty():
		state.note = _select._state().note
	_select.stage().show_state(state)
	_page.show_state(state)


# --- Le ossa -------------------------------------------------------------------------------

func _bones() -> void:
	_forget()
	await _open(true)
	var stage: SunsetStage = _select.stage()
	var all: Array = _in_row()
	for wait: int in 200:
		if all.all(func(k: int) -> bool: return stage.bones_of(k) != null):
			break
		await _frames(2)
	_check(all.all(func(k: int) -> bool: return stage.bones_of(k) != null and stage.bones_of(k).body.data == _roster.monsters[k].rig_at(0)), "gli otto mostri hanno le loro ossa")
	await _frames(4)
	var before: Array = all.map(func(k: int) -> PackedVector2Array: return _joints(stage.bones_of(k).body))
	await _frames(20)
	_check(all.all(func(k: int) -> bool: return _joints(stage.bones_of(k).body) != before[all.find(k)] and stage.bones_of(k).is_running()), "respirano tutti, anche in ombra")
	var cut: PackedStringArray = PackedStringArray()
	for k: int in all:
		var view: BonesView = stage.bones_of(k)
		var side: float = view.body.data.picture_size
		var frame: Rect2 = Rect2(-0.5 * BonesView.ROOM, -BonesView.UNDER, BonesView.ROOM, BonesView.ROOM)
		view.gesture("joy")
		for step: int in 45:
			view.advance(1.0 / 20.0)
			var seen: Rect2 = view.body.reach()
			if not frame.encloses(Rect2(seen.position / side, seen.size / side)):
				cut.append("%s a %.2f: %s" % [_roster.monsters[k].name_at(0), step / 20.0, seen])
				break
	_check(cut.is_empty(), "respirando ed esultando nessuno esce dalla sua immagine", str(cut))
	await _key(KEY_D)
	await _frames(10)
	var early: bool = stage.bones_of(1).is_gesturing()
	await _frames(30)
	_check(not early and stage.bones_of(1).is_gesturing() and not stage.bones_of(2).is_gesturing(), "chi resta in luce esulta, e solo lui")
	await _frames(150)
	_check(not stage.bones_of(1).is_gesturing() and stage.bones_of(1).body.moods.is_empty(), "una volta sola")
	await _key(KEY_ENTER)
	await _frames(60)
	_check(all.all(func(k: int) -> bool: return stage.bones_of(k).is_running() == (k == 1)), "nel passo delle mosse si disegna solo il suo")
	stage.on_bones_toggled()
	await _frames(2)
	var whole: bool = all.all(func(k: int) -> bool: return stage.bones_of(k) == null)
	stage.on_bones_toggled()
	# Tornano uno per fotogramma, e i mostri crescono.
	await _frames(_roster.monsters.size() * 2 + 20)
	_check(whole and all.all(func(k: int) -> bool: return stage.bones_of(k) != null), "si può tornare ai disegni interi, e di nuovo alle ossa")


func _joints(body: RigBody) -> PackedVector2Array:
	var all: PackedVector2Array = PackedVector2Array()
	for i: int in body.get_bone_count():
		all.append(body.moved(i))
	return all


# --- Foto e filmato ------------------------------------------------------------------------

func _photos() -> void:
	for single: bool in [true, false]:
		_forget()
		await _open(single)
		var from: String = "uno" if single else "squadra"
		if single:
			await _shot("%s_1_chi" % from)
			await _key(KEY_2)
		else:
			await _key(KEY_X)
			for key: Key in [KEY_1, KEY_4, KEY_7] as Array[Key]:
				await _key(key)
			await _shot("%s_1_chi" % from)
			await _key(KEY_3)
		await _key(KEY_ENTER)
		await _shot("%s_2_mosse" % from)
		await _key(KEY_ENTER)
		await _shot("%s_3_classe" % from)
		if not single:
			await _key(KEY_D)
			await _shot("%s_3_cacciatore" % from)


	_forget()
	await _open(true)
	var shown: Array = [["collezione_uno", 0, [1, 2, 3, 4, 5, 6, 7], -1], ["collezione_quattro", 3, [1, 4, 6, 7], 3], ["collezione_sagoma", 4, [1, 4, 6], 3], ["collezione_sette", 7, [2], -1]]
	for one: Array in shown:
		_select._looked = one[1]
		_show_missing(one[2], one[3])
		await _shot(one[0])


func _shot(title: String) -> void:
	await _frames(80)
	RenderingServer.render_loop_enabled = true
	await _frames(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, title])
	RenderingServer.render_loop_enabled = false


func _tour() -> void:
	await _frames(50)
	for step: Array in [[KEY_D, 34], [KEY_D, 34], [KEY_D, 34], [KEY_A, 14], [KEY_A, 14], [KEY_7, 46], [KEY_6, 50], [KEY_ENTER, 60], [KEY_S, 30], [KEY_Q, 26], [KEY_R, 50], [KEY_ENTER, 66], [KEY_D, 60], [KEY_D, 60],
			[KEY_G, 50], [KEY_D, 24], [KEY_D, 24], [KEY_D, 30], [KEY_ENTER, 60], [KEY_A, 60], [KEY_ESCAPE, 40], [KEY_ESCAPE, 46]]:
		await _key(step[0])
		await _frames(step[1])
	get_tree().quit()


# --- Attrezzi ------------------------------------------------------------------------------

func _forget() -> void:
	SquadSelect._remembered = PackedInt32Array()
	SquadSelect._remembered_class = -1
	SquadSelect._remembered_passives = {}
	SquadSelect._remembered_moves = {}
	SquadSelect._ask_again = true


# Una schermata nuova al posto di quella di prima, come quando la scena si ricarica.
func _open(single: bool) -> void:
	if _select != null:
		_select.queue_free()
		await _frames(1)
	_select = SCREEN.instantiate() as SquadSelect
	if single:
		var kept: Dictionary = {}
		for property: String in ["roster", "squad_config", "wardrobe", "title_scene"]:
			kept[property] = _select.get(property)
		_select.set_script(SINGLE)
		for property: String in kept:
			_select.set(property, kept[property])
		(_select as ZonesSquadSelect).first_chosen.connect(func(monster: MonsterData, _passive: PassiveData, _moves: Array[TechniqueData], _places: int) -> void: _firsts.append(monster))
	_select.links_config = LINKS
	var parts: Array = [null, null, null]
	_select.class_chosen.connect(func(tamer_class: ClassData) -> void: parts[0] = tamer_class)
	_select.start_moves_chosen.connect(func(moves: Array) -> void: parts[1] = moves)
	_select.passives_chosen.connect(func(passives: Array[PassiveData]) -> void: parts[2] = passives)
	_select.squad_chosen.connect(func(monsters: Array[MonsterData]) -> void: _sent.append(parts + [monsters]))
	_select.choice_refused.connect(func() -> void: _refused += 1)
	add_child(_select)
	_page = _select.page()
	_roster = _select.roster
	await _frames(3)


func _fill(team: Array[int]) -> void:
	_select._order = PackedInt32Array(team)


func _step() -> FirstState.Step:
	return _select.step_now()


func _says(words: String) -> bool:
	return _page.told().contains(words)


# Le frasi vanno a capo parola per parola: si cercano senza guardare a maiuscole e segni.
func _says_all(words: String) -> bool:
	return _plain(_page.told()).contains(_plain(words))


func _plain(words: String) -> String:
	var kept: String = ""
	for letter: String in words.to_lower():
		if letter not in " .,:;·◆":
			kept += letter
	return kept


func _apart() -> bool:
	return _covered() == ""


# La prima cosa scritta male: fuori dallo schermo, o sopra un'altra ("" = tutto bene).
func _covered() -> String:
	var items: Array[FirstPage.Item] = _page.items()
	for k: int in items.size():
		if not VIEW.encloses(items[k].box):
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


func _hover(at: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_viewport().push_input(motion, true)
	await _frames(2)


func _click(at: Vector2) -> void:
	await _hover(at)
	await _press_mouse(at)


func _press_mouse(at: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = button
		click.pressed = pressed
		click.position = at
		click.global_position = at
		get_viewport().push_input(click, true)
		await _frames(1)


# Quanto basta perché un clic conti di nuovo: è tempo vero.
func _wait() -> void:
	var from: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < SquadSelect.CLICK_WAIT * 1000.0 + 40.0:
		await get_tree().process_frame


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _check(ok: bool, what: String, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("%s %s%s" % ["[ok]" if ok else "[NO]", what, "" if ok or detail == "" else " (%s)" % detail])
