extends Node
## La prova della prima schermata (passo I6 dell'interfaccia), da sola: a squadra intera (arena e
## canyon) e con un mostro solo (brughiera), coi tasti e col mouse veri. Controlla che si legga
## tutto quello che si sa di mostri, mosse e classi, che ci stia e che niente si copra. Cosa parte
## nella partita lo provano test_class_squads, test_start_moves e test_zones_squad.
## Scena: scenes/tests/test_squad_screen.tscn. Si lancia con --headless --fixed-fps 60; dopo "--":
##   --quit-at-end      fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --shots=<cartella> fotografa (serve uno schermo, anche finto); --only=shots soltanto le foto
##   --tour             il giro della schermata, da registrare con --write-movie <file>.avi --fixed-fps 30

const EXPECTED: int = 85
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
	if asked.has("--only=camera"):
		await _camera()
	elif not asked.has("--only=shots"):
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
	_check(_step() == FirstState.Step.WHO and _says("Chi viene con te?") and _says("0 di 3") and _page.spots(&"figure") == _roster.monsters.size(), "si apre sullo schedario con tutti i mostri, e nessuno scelto", _page.told().left(60))
	_drawers()
	# Dove porta davvero lo guarda test_start_scene: qui la scena non deve cambiare.
	var title: String = _select.title_scene
	_select.title_scene = ""
	_select._refresh()
	await _key(KEY_ESCAPE)
	_check(_step() == FirstState.Step.WHO and _select._open and not _says("torna al titolo") and title.ends_with("title.tscn"), "senza un titolo Esc qui non fa niente")
	_select.title_scene = title
	await _key(KEY_ENTER)
	_check(_select._selected() == PackedInt32Array([0]) and _says("1 di 3"), "Invio mette in squadra chi si guarda")
	await _key(KEY_ENTER)
	_check(_select._selected() == PackedInt32Array([0]) and _refused == 1 and _says("scegli ancora 2 mostri"), "di nuovo Invio: dice che ne mancano due")
	await _key(KEY_A)
	var end: int = _last_in_line()
	_check(_select.current_monster() == end and _says("porta %s" % _roster.monsters[end].name_at(0)) and _select._selected().size() == 1, "A, dal primo: si guarda l'ultimo dello schedario, ma non è ancora in squadra")
	_select.look_at(LAST)
	await _key(KEY_ENTER)
	_select.look_at(2)
	await _key(KEY_ENTER)
	_check(_says("3 di 3") and _says("Invio avanti") and _select._selected() == PackedInt32Array([0, 2, LAST]), "con tre è piena, e Invio va avanti")
	_select.look_at(4)
	await _key(KEY_ENTER)
	_check(_step() == FirstState.Step.CLASS and _select._selected() == PackedInt32Array([0, 2, LAST]), "a squadra piena Invio non aggiunge nessuno: va alle classi")
	await _key(KEY_ESCAPE)
	await _loadout()
	await _classes()


# Le file dello schedario: una per elemento, e i tasti che ci si muovono.
func _drawers() -> void:
	var drawers: Array[PackedInt32Array] = FirstCabinet.drawers_of(_roster.monsters)
	var found: int = 0
	for drawer: PackedInt32Array in drawers:
		found += drawer.size()
	_check(found == _roster.monsters.size() and drawers.all(func(drawer: PackedInt32Array) -> bool: return Array(drawer).all(func(k: int) -> bool: return _roster.monsters[k].elements(0)[0] == _roster.monsters[drawer[0]].elements(0)[0])), "ogni mostro sta in una fila sola, quella del suo elemento")
	var all: PackedVector3Array = FirstCabinet.places(_roster.monsters, _page.config)
	var wrong: PackedStringArray = PackedStringArray()
	for k: int in all.size():
		var at: Vector2 = Vector2(all[k].x, all[k].y)
		if at.x + all[k].z > 776.0 or at.y + all[k].z > 690.0:
			wrong.append("%s esce dallo schedario" % _roster.monsters[k].name_at(0))
		if _page.spot_at(at) == null or _page.spot_at(at).which != k:
			wrong.append("sul muso di %s non si clicca lui" % _roster.monsters[k].name_at(0))
		for other: int in k:
			var away: Vector2 = (at - Vector2(all[other].x, all[other].y)).abs()
			if away.x + away.y < all[k].z + all[other].z:
				wrong.append("%s copre %s" % [_roster.monsters[k].name_at(0), _roster.monsters[other].name_at(0)])
	_check(wrong.is_empty(), "i rombi si incastrano senza coprirsi, e ognuno si clicca", " | ".join(wrong.slice(0, 3)))
	# In giro con ogni tasto si passa da tutti, e si torna da dove si era.
	for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT] as Array[Vector2i]:
		var seen: Dictionary = {}
		var now: int = 0
		for n: int in _roster.monsters.size():
			seen[now] = true
			now = _select.beside(now, way)
		_check(seen.size() == _roster.monsters.size() and now == 0, "di lato si passa da tutti (%s)" % way)
	_check(range(_roster.monsters.size()).all(func(k: int) -> bool: return drawers.find_custom(func(drawer: PackedInt32Array) -> bool: return drawer.has(_select.beside(k, Vector2i.DOWN))) == posmod(drawers.find_custom(func(drawer: PackedInt32Array) -> bool: return drawer.has(k)) + 1, drawers.size())), "giù si va sempre nella fila dopo")


func _last_in_line() -> int:
	var drawers: Array[PackedInt32Array] = FirstCabinet.drawers_of(_roster.monsters)
	return drawers[-1][-1]


# Chi comincia con due elementi: J dice quale usa per Assalto e Stuzzica.
func _two_elements() -> void:
	var at: int = _roster.monsters.find_custom(func(monster: MonsterData) -> bool: return monster.elements(0).size() > 1)
	_select.look_at(at)
	var both: MonsterData = _roster.monsters[at]
	var choices: Array[TechniqueData] = both.start_move_choices()
	var taunt: TechniqueData = choices.filter(func(move: TechniqueData) -> bool: return move.owner_element)[0]
	await _hover(_page.spot_of(&"move", choices.find(taunt)).get_center())
	_check(taunt.element_in(both, 0) == both.primary_type and _says("J un altro elemento"), "con due elementi, Assalto e Stuzzica partono dal primo")
	await _key(KEY_J)
	_check(taunt.element_in(both, 0) == both.secondary_type and taunt.fitted_to(both, 0).type == both.secondary_type and _card_says("%s." % both.secondary_type.display_name), "J: passano al secondo, e si legge")
	await _key(KEY_J)
	_check(taunt.element_in(both, 0) == both.primary_type, "J di nuovo: tornano al primo")
	_select.look_at(0)
	await _hover(_page.spot_of(&"move", 4).get_center())
	_check(_roster.monsters[0].elements(0).size() == 1 and not _says("J un altro"), "chi ha un elemento solo non sceglie")


func _loadout() -> void:
	_select.look_at(2)
	var data: MonsterData = _roster.monsters[2]
	var choices: Array[TechniqueData] = data.start_move_choices()
	_check(_page.spots(&"passive") == 2 and _page.spots(&"move") == choices.size() + data.signature_moves_at(0).size() and _select.moves_for(2) == [choices[0], choices[1]], "due passive, la firma e le mosse d'inizio, già scelte le prime")
	_select.look_at(0)
	var passives: Array[PassiveData] = _roster.monsters[0].passives
	await _key(KEY_2)
	_check(_select._picked_passive(0) == passives[1], "2: l'altra passiva")
	await _key(KEY_1)
	_check(_select._picked_passive(0) == passives[0], "1: di nuovo la prima")
	await _key(KEY_2)
	await _key(KEY_Q)
	_check(_select.moves_for(0).size() == 1 and not _select.can_start() and _says("scegli ancora una mossa") and _says("1 di 2"), "Q lascia la prima mossa, e Invio dice cosa manca")
	await _key(KEY_ENTER)
	_check(_step() == FirstState.Step.WHO and _refused == 2, "con una mossa in meno non si va avanti")
	_select.look_at(2)
	await _key(KEY_ENTER)
	_check(_select.current_monster() == 0 and _step() == FirstState.Step.WHO, "da un altro mostro, Invio porta da chi manca una mossa")
	await _key(KEY_R)
	var first: Array[TechniqueData] = _roster.monsters[0].start_move_choices()
	_check(_select.moves_for(0) == [first[1], first[2]] and _says_all(TechniqueInfo.help_line(first[2])), "R prende la terza, e se ne legge tutto")
	await _key(KEY_F)
	_check(_select.moves_for(0) == [first[1], first[2]] and _refused == 3 and _card_says(first[3].display_name), "una mossa in più è rifiutata, ma la si legge")
	await _key(KEY_R)
	await _key(KEY_Y)
	_check(first.size() == 6 and _select.moves_for(0) == [first[1], first[5]], "R la lascia, Y prende la sesta: una mossa comune")
	# Spazio le legge una per una, a partire dalla firma, e alla fine torna a chi è.
	_select.look_at(2)
	_select.look_at(0)
	var read: Array[String] = []
	for n: int in first.size() + 1:
		await _key(KEY_SPACE)
		read.append(_select._state().reads()[_select._told].display_name)
	var wanted: Array = (_roster.monsters[0].signature_moves_at(0) + first).map(func(move: TechniqueData) -> String: return move.display_name)
	await _key(KEY_SPACE)
	_check(read == wanted and _select._told == -1 and _card_says(_roster.monsters[0].pitch), "Spazio legge la firma e tutte le mosse, poi di nuovo chi è", str(read))
	await _seeking()


# Tab: chi ha più di una statistica.
func _seeking() -> void:
	var before: int = _page.items().size()
	await _key(KEY_TAB)
	var stat: int = MonsterData.STAT_ORDER[0]
	var lit: PackedInt32Array = _page.cabinet().brightest()
	var least: float = Array(lit).map(func(k: int) -> float: return _roster.monsters[k].values.value(stat)).min()
	_check(_says("Chi ha più potenza") and _page.items().size() > before + 30 and lit.size() >= _page.config.heat_count, "Tab: su ognuno si legge la sua Potenza")
	_check(range(_roster.monsters.size()).all(func(k: int) -> bool: return lit.has(k) == (_roster.monsters[k].values.value(stat) >= least)), "restano accesi quelli che ne hanno di più, e tutti i pari")
	await _hover(_page.spot_of(&"stat", MonsterData.Stat.LIFE).get_center())
	await _wait()
	await _click(_page.spot_of(&"stat", MonsterData.Stat.LIFE).get_center())
	_check(_says("Chi ha più vita"), "un clic su Vita cerca quella")
	await _wait()
	await _click(_page.spot_of(&"stat", MonsterData.Stat.LIFE).get_center())
	_check(_select._heat == -1 and not _says("Chi ha più vita"), "un altro clic, e si smette")
	for n: int in MonsterData.STAT_ORDER.size():
		await _key(KEY_TAB)
	var was_last: bool = _says("Chi ha più difesa magica")
	await _key(KEY_TAB)
	_check(was_last and _select._heat == -1, "dopo l'ultima statistica Tab spegne")


func _classes() -> void:
	await _key(KEY_ENTER)
	_check(_step() == FirstState.Step.CLASS and _select._class == 0 and _page.spots(&"figure") == 3 and _says("Come combatti?"), "Invio: le tre classi, si parte dalla prima")
	_check(_select.can_start() and _says("inizia la partita"), "tutto pronto: Invio adesso fa partire")
	_check(_select.stage().worn() != null and _select.stage()._class == _roster.classes[0], "il domatore ha gli abiti di quella classe")
	await _key(KEY_S)
	_check(_select._class == 1 and not _select.can_start() and _says("scegli ancora 1 mostro") and _select.stage()._class == _roster.classes[1], "S: lo Stratega ne porta quattro, ne manca uno, e il domatore si cambia")
	await _key(KEY_D)
	_check(_select._class == 2 and _select._selected() == PackedInt32Array([0, LAST]) and _says_all("Resta fuori Ciottolo."), "D: il Cacciatore ne porta due, e dice chi resta fuori", str(_select._selected()))
	await _key(KEY_D)
	_check(_select._class == 0 and _select._selected() == PackedInt32Array([0, 2, LAST]), "tornando allo Specialista non si è perso nessuno")
	await _key(KEY_D)
	await _key(KEY_ENTER)
	_check(_step() == FirstState.Step.WHO and _says("3 di 4"), "Invio, con uno in meno: si torna a sceglierlo")
	await _key(KEY_C)
	_check(_step() == FirstState.Step.CLASS and _select._class == 2, "C: il Cacciatore, e si va al suo passo")
	var moves: Array[TechniqueData] = _select.moves_for(0)
	await _key(KEY_Q)
	_check(_step() == FirstState.Step.WHO and _select.moves_for(0) == moves and _select._selected() == PackedInt32Array([0, LAST]), "Q da lì riporta ai mostri, e basta; con due posti chi era fuori è uscito davvero", str(_select._selected()))
	await _key(KEY_P)
	_check(_page.spots(&"trial") == 0 and _select.trials().is_empty() and not _says("le prove"), "le modalità stanno nel titolo: P non apre niente")
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	_check(_select._selected().is_empty() and _says("torna al titolo") and _apart(), "Esc lascia l'ultimo, poi porta al titolo", _covered())


# --- Si legge tutto ------------------------------------------------------------------------

# Ogni mostro, ogni mossa, ogni classe: c'è tutto, ci sta, non si copre.
func _reads_all() -> void:
	var notes: Dictionary[TypeData, String] = {}
	for links: LinksConfig in [LINKS, null] as Array[LinksConfig]:
		_select.links_config = links
		var unsaid: PackedStringArray = PackedStringArray()
		var wrong: PackedStringArray = PackedStringArray()
		await _key(KEY_X)
		for index: int in _roster.monsters.size():
			_select._order = PackedInt32Array([index, (index + 1) % _roster.monsters.size(), (index + 2) % _roster.monsters.size(), (index + 3) % _roster.monsters.size()])
			_select._enter(FirstState.Step.WHO)
			_select._told = -1
			_select._looked = index
			for turn: int in _roster.monsters[index].passives.size():
				_select._remembered_passives[index] = turn
				_select._refresh()
				_look(unsaid, wrong, _monster_facts(index, turn))
			for heat: int in MonsterData.STAT_ORDER.size():
				_select._heat = heat
				_select._refresh()
				_look(unsaid, wrong, [MonsterData.STAT_NAMES[MonsterData.STAT_ORDER[heat]]])
			_select._heat = -1
			var reads: Array[TechniqueData] = _select._state().reads()
			for k: int in reads.size():
				_select._told = k
				_select._refresh()
				_look(unsaid, wrong, _move_facts(index, reads[k], links))
			_select._told = -1
		for k: int in 3:
			_select._pick_class(k)
			_look(unsaid, wrong, _class_facts(k))
		var how: String = "coi colpi legati" if links != null else "senza colpi legati"
		_check(unsaid.is_empty(), "%s: di ogni mostro, mossa e classe si legge tutto" % how, " | ".join(unsaid.slice(0, 6)))
		_check(wrong.is_empty(), "%s: ci sta sempre, mai piccolo, e niente si copre" % how, " | ".join(wrong.slice(0, 6)))
	_select.links_config = LINKS
	var bare: Array = _roster.monsters.filter(func(one: MonsterData) -> bool: return one.pitch == "" or one.role == "")
	_check(bare.is_empty() and notes.is_empty(), "ogni mostro ha ruolo e frase")


func _look(unsaid: PackedStringArray, wrong: PackedStringArray, facts: PackedStringArray) -> void:
	for fact: String in facts:
		if fact != "" and not _says_all(fact):
			unsaid.append("%s, %s: \"%s\"" % [_select.roster.monsters[_select._looked].name_at(0), _select._told, fact])
	if _covered() != "":
		wrong.append("%s, %s: %s" % [_select.roster.monsters[_select._looked].name_at(0), _select._told, _covered()])


func _monster_facts(index: int, turn: int) -> PackedStringArray:
	var data: MonsterData = _roster.monsters[index]
	var facts: PackedStringArray = [data.name_at(0), data.role, data.pitch, data.primary_type.display_name, FirstCard.ZONE_WORDS[data.zone], MonsterData.STAT_NAMES[data.values.nature], "Batte", "Teme"]
	for stat: int in MonsterData.STAT_ORDER:
		facts.append(MonsterData.STAT_SHORT[stat])
		facts.append(str(roundi(data.values.value(stat))))
	for passive: PassiveData in data.passives:
		facts.append(passive.display_name)
	var passive: PassiveData = data.passives[turn]
	facts.append_array([passive.description, passive.duel_text, passive.late_text()])
	for move: TechniqueData in data.start_move_choices() + data.signature_moves_at(0):
		facts.append_array([move.display_name, MonsterData.STAT_SHORT[move.trains]])
		for row: PackedStringArray in MoveChoice.numbers(move):
			facts.append(row[1])
		_expect_kind(move, facts)
	return facts


func _expect_kind(move: TechniqueData, facts: PackedStringArray) -> void:
	facts.append(FirstMoves.kinds_of(move) if move.skeletons != 0 else "senza tipo: %s" % move.display_name)


func _move_facts(index: int, told: TechniqueData, links: LinksConfig) -> PackedStringArray:
	var data: MonsterData = _roster.monsters[index]
	var does: String = ChoiceFacts.without_numbers(TechniqueInfo.describe(told, told.element_in(data, 0)))
	var facts: PackedStringArray = does.split(" · ") if does != "" else PackedStringArray(["Solo danno"])
	facts.append_array(TechniqueInfo.duel_line(told).split(" · se attacca")[0].split(" · "))
	# Chi non si usa in difesa non ha la frase dell'aiuto.
	if TechniqueInfo.help_line(told) != "":
		facts.append(TechniqueInfo.help_line(told))
	if links != null and told.character != null:
		facts.append_array([told.character.display_name, told.character.when_text, told.character.text])
	return facts


func _class_facts(k: int) -> PackedStringArray:
	var data: ClassData = _roster.classes[k]
	return [data.display_name, "%d mostri" % _roster.field_size(k), "%d in riserva" % data.reserve_monsters, data.bonus_text, data.duel_text, data.charge_text, data.all_out_text, "guardaroba", FirstClasses.HELP_TEXT]


# --- Mouse ---------------------------------------------------------------------------------

func _mouse() -> void:
	_forget()
	_select._class = -1
	_select._show_again()
	await _wait()
	await _hover(_page.spot_of(&"figure", 3).get_center())
	_check(_select._pointed == 3 and _select.current_monster() == 0 and _select._selected().is_empty(), "il mouse accende, e non sceglie")
	await _click(_page.spot_of(&"figure", 3).get_center())
	_check(_select.current_monster() == 3 and _select._selected().is_empty(), "il clic su un altro lo fa guardare")
	await _press_mouse(_page.spot_of(&"figure", 3).get_center())
	_check(_select._selected().is_empty(), "il secondo di un doppio clic non conta")
	await _wait()
	await _click(_page.spot_of(&"figure", 3).get_center())
	_check(_select._selected() == PackedInt32Array([3]), "un altro clic su di lui lo prende")
	await _wait()
	await _click(_page.spot_of(&"figure", 3).get_center())
	_check(_select._selected().is_empty(), "e un altro lo lascia")
	_fill([0, 3, 5])
	_select.look_at(5)
	_select._refresh()
	await _hover(_page.spot_of(&"move", 3).get_center())
	var last: TechniqueData = _roster.monsters[5].start_move_choices()[3]
	var where: Rect2 = _page.spot_of(&"move", 3)
	_check(_select._told == _select._read_of(3) and _says_all(TechniqueInfo.help_line(last)) and _select.moves_for(5).size() == 2, "il mouse su una mossa ne fa leggere tutto")
	await _hover(_page.spot_of(&"move", -2 if _page.spot_of(&"move", -2).has_area() else 0).get_center())
	_check(_page.spot_of(&"move", 3) == where, "e passando da una all'altra niente si sposta")
	var signature: Vector2 = Vector2(where.get_center().x, FirstMoves.ROWS_AT - 10.0)
	await _hover(signature)
	await _wait()
	await _press_mouse(signature)
	_check(_select._told == 0 and _card_says(_roster.monsters[5].signature_moves_at(0)[0].display_name) and _select.moves_for(5).size() == 2, "anche la firma si legge, e il clic non la toglie")
	await _wait()
	await _click(_page.spot_of(&"passive", 1).get_center())
	_check(_select._passive_index(5) == 1, "il clic sceglie la passiva")
	await _wait()
	await _click(_page.spot_of(&"go").get_center())
	await _wait()
	await _click(_page.spot_of(&"figure", 1).get_center())
	_check(_step() == FirstState.Step.CLASS and _select._class == 1, "avanti, e il clic sullo Stratega")
	await _wait()
	await _press_mouse(VIEW.get_center() + Vector2(0.0, -400.0), MOUSE_BUTTON_RIGHT)
	_check(_step() == FirstState.Step.WHO, "il tasto destro torna indietro")


# --- Si parte ------------------------------------------------------------------------------

func _start_and_again() -> void:
	await _key(KEY_Z)
	var was: Array[MonsterData] = [_roster.monsters[0], _roster.monsters[3], _roster.monsters[5]]
	await _key(KEY_ENTER)
	var sent: bool = _sent.size() == 1 and _sent[0][0] == _roster.classes[0] and _sent[0][3] == was
	_check(sent and (_sent[0][2] as Array)[2] == _roster.monsters[5].passives[1] and (_sent[0][1] as Array).size() == 3, "\"Z, Invio\" con tutto pronto: partono classe, mosse, passive e squadra")
	_check(not _select._open and not (_select._screen as Control).visible and not _select.stage().is_running() and _select.shelf().bones_of(was[0]) == null, "e la schermata si chiude, senza più disegnare")
	# R: la scena si ricarica e si riparte subito.
	await _open(false)
	_check(not _select._open and _sent.size() == 2 and _sent[1] == _sent[0], "R: stessa squadra, senza schermata")
	# C: si torna qui, con tutto già scelto.
	SquadSelect._ask_again = true
	await _open(false)
	_check(_select._open and _step() == FirstState.Step.WHO and _select._selected() == PackedInt32Array([0, 3, 5]), "C: si ritrova tutto già scelto")
	for n: int in 2:
		await _key(KEY_ENTER)
	_check(_sent.size() == 3 and _sent[2] == _sent[0], "e con due Invio si riparte uguale")


# --- Un mostro solo ------------------------------------------------------------------------

func _one_monster() -> void:
	_forget()
	await _open(true)
	_check(_says("Con chi parti?") and _says("prendi Scintillo") and not _says("0 di 1"), "nella brughiera se ne sceglie uno: quello che si guarda")
	await _key(KEY_S)
	_check(_select._selected() == PackedInt32Array([_select.current_monster()]) and _roster.monsters[_select.current_monster()].primary_type != _roster.monsters[0].primary_type and _says("prendi %s" % _roster.monsters[_select.current_monster()].name_at(0)), "S: nella fila sotto, e cambia chi parte")
	var unsaid: PackedStringArray = PackedStringArray()
	var wrong: PackedStringArray = PackedStringArray()
	var notes: Dictionary[TypeData, String] = {}
	for one: MonsterData in _roster.monsters:
		notes[one.primary_type] = LONGEST_NOTE
	(_select as ZonesSquadSelect).on_keys_changed(notes)
	for index: int in _roster.monsters.size():
		_select.look_at(index)
		_look(unsaid, wrong, _monster_facts(index, _select._passive_index(index)) + PackedStringArray([LONGEST_NOTE]))
		_select._enter(FirstState.Step.CLASS)
		_look(unsaid, wrong, ["Con %s" % _roster.monsters[index].name_at(0)])
		_select._enter(FirstState.Step.WHO)
	_check(unsaid.is_empty() and wrong.is_empty(), "di ognuno si legge tutto, anche cosa rompe sulla mappa", " | ".join((unsaid + wrong).slice(0, 5)))
	_select.look_at(1)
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
		var others: Array = range(count).filter(func(k: int) -> bool: return k != index)
		var data: MonsterData = _roster.monsters[index]
		_select._looked = index
		for heat: int in [-1, 0]:
			_select._heat = heat
			_show_missing([index], -1)
			var secrets: Array = [data.name_at(0), data.role, data.pitch, FirstCard.ZONE_WORDS[data.zone], LONGEST_NOTE, "Teme", "La sua passiva", "Le sue mosse"]
			for secret: String in secrets + data.signature_moves_at(0).map(func(move: TechniqueData) -> String: return move.display_name):
				if _says_all(secret):
					leaks.append("%s: %s" % [data.name_at(0), secret])
			if _page.spots(&"stat") > 0 or _page.spots(&"move") > 0:
				leaks.append("%s: si leggono i suoi numeri" % data.name_at(0))
			if not (_says("???") and _says_all(data.primary_type.display_name) and _says_all("Non è ancora con te") and _says_all("Fai un patto con una creatura così, nella brughiera") and _says("%d di %d" % [count - 1, count])):
				leaks.append("%s: %s" % [data.name_at(0), _page.told()])
		_select._heat = -1
		_show_missing(others, index)
		if _covered() != "":
			wrong.append(_covered())
		if not _says("1 di %d" % count) or not _says("nuovo") or not _says(data.name_at(0)):
			leaks.append("solo %s: %s" % [data.name_at(0), _page.told()])
		_show_missing([1, 4, 6].filter(func(k: int) -> bool: return k != index), index)
		if _covered() != "":
			wrong.append(_covered())
	_check(leaks.is_empty(), "di chi manca si sa solo l'elemento, e chi si ha si legge", " | ".join(leaks.slice(0, 3)))
	_check(wrong.is_empty(), "e niente si copre, con uno, cinque e sette", " | ".join(wrong.slice(0, 3)))
	# La conferma.
	var state: FirstState = _select._state()
	state.sure = "Cancello i mostri presi e la sciarpa, e torniamo al lago?"
	_page.show_state(state)
	_check(_says_all(state.sure) and _says("Invio sì") and _says("Esc no") and _page.spots(&"yes") == 1 and _page.spots(&"no") == 1, "la conferma si legge, e si può rispondere col mouse")
	# In scena: nero, e non esulta.
	_select._looked = 2
	_show_missing([2, 3], -1)
	await _bones_ready(2)
	var cheered: bool = false
	for wait: int in 60:
		await _frames(1)
		cheered = cheered or _bones_of(2).is_gesturing()
	_check(_page.figure().body().modulate == FirstFigure.HIDDEN and not cheered and _bones_of(2).is_running(), "chi manca è una sagoma nera: respira ma non esulta")
	_show_missing([3], -1)
	await _frames(2)
	_check(_page.figure().body().modulate == Color.WHITE, "appena si ha torna com'è")
	_check(FirstState.new().missing_lines.is_empty() and not FirstState.new().is_missing(0), "di norma non manca nessuno")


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

func _bones_of(k: int) -> BonesView:
	return _select.shelf().bones_of(_roster.monsters[k])


func _bones_ready(k: int) -> void:
	for wait: int in 200:
		if _bones_of(k) != null:
			return
		await _frames(2)


func _bones() -> void:
	_forget()
	await _open(true)
	await _bones_ready(0)
	_check(_bones_of(0) != null and _bones_of(0).body.data == _roster.monsters[0].rig_at(0) and _page.figure().body().texture == _bones_of(0).get_texture(), "chi si guarda ha le sue ossa")
	await _frames(4)
	var before: PackedVector2Array = _joints(_bones_of(0).body)
	await _frames(20)
	_check(_joints(_bones_of(0).body) != before and _bones_of(0).is_running(), "e respira")
	var cut: PackedStringArray = PackedStringArray()
	for k: int in _roster.monsters.size():
		_select.look_at(k)
		await _bones_ready(k)
		var view: BonesView = _bones_of(k)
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
	_check(_select.shelf()._views.size() <= BonesShelf.KEPT, "di quaranta scheletri se ne tengono pochi")
	_select.look_at(1)
	await _bones_ready(1)
	await _frames(10)
	var early: bool = _bones_of(1).is_gesturing()
	await _frames(30)
	_check(not early and _bones_of(1).is_gesturing(), "chi si guarda per un attimo esulta")
	await _frames(150)
	_check(not _bones_of(1).is_gesturing() and _bones_of(1).body.moods.is_empty(), "una volta sola")
	_select.on_bones_toggled()
	await _frames(2)
	var whole: bool = _bones_of(1) == null and _page.figure().body().texture == _roster.monsters[1].sprite_at(0)
	_select.on_bones_toggled()
	await _bones_ready(1)
	_check(whole and _bones_of(1) != null, "si può tornare ai disegni interi, e di nuovo alle ossa")


func _joints(body: RigBody) -> PackedVector2Array:
	var all: PackedVector2Array = PackedVector2Array()
	for i: int in body.get_bone_count():
		all.append(body.moved(i))
	return all


# --- La ripresa ----------------------------------------------------------------------------

# Dal fondo della via allo schedario, dal domatore e ritorno: senza muri né scatti (serve uno schermo, anche finto).
func _camera() -> void:
	RenderingServer.render_loop_enabled = false
	_forget()
	ShopStage._was_seen = false
	await _open(true)
	var stage: ShopStage = _select.stage()
	_check(_page.is_waiting() and _page.cabinet().position.x < -900.0, "la prima volta si guarda la via, senza scritte")
	await _key(KEY_ENTER)
	await _frames(40)
	_check(not _page.is_waiting() and _step() == FirstState.Step.WHO and _page.cabinet().position.x == 0.0, "il primo Invio le fa solo comparire")
	for wait: int in 2000:
		if stage.yard() != null:
			break
		await _frames(1)
	_check(stage.yard() != null and stage.is_running() and get_viewport().disable_3d, "la via c'è, e il mondo sotto non si disegna")
	var walls: PackedStringArray = PackedStringArray()
	var fastest: float = 0.0
	var turned: float = 0.0
	for key: Key in [KEY_NONE, KEY_ENTER, KEY_ESCAPE, KEY_ENTER] as Array[Key]:
		if key != KEY_NONE:
			await _key(key)
		var was: Transform3D = stage.camera().global_transform
		for n: int in 230:
			await get_tree().process_frame
			var now: Transform3D = stage.camera().global_transform
			if not stage.yard().is_open(now.origin) and walls.size() < 6:
				walls.append("%s %.2v" % [OS.get_keycode_string(key), now.origin])
			if n > 0:
				fastest = maxf(fastest, was.origin.distance_to(now.origin) * 60.0)
				turned = maxf(turned, rad_to_deg(was.basis.get_rotation_quaternion().angle_to(now.basis.get_rotation_quaternion())) * 60.0)
			was = now
	_check(walls.is_empty(), "la telecamera non entra mai in un muro", ", ".join(walls))
	_check(fastest < 12.0 and turned < 200.0 and not stage.is_going(), "e non fa scatti", "%.1f unità e %.0f gradi al secondo" % [fastest, turned])
	var mate: TextureRect = stage.mates()[0]
	_check(mate.visible and VIEW.encloses(Rect2(mate.position, mate.size)), "chi parte è arrivato accanto al domatore")
	# Il guardaroba è nello stesso posto: si continua da dove si era.
	var before: Transform3D = stage.camera().global_transform
	await _key(KEY_G)
	var wardrobe: WardrobeStage = _select.wardrobe_screen().stage()
	for wait: int in 2000:
		if wardrobe.is_there():
			break
		await _frames(1)
	_check(not stage.is_running() and wardrobe.is_running() and before.origin.distance_to(wardrobe.camera().global_position) < 1.2, "G: il guardaroba parte da dove guardava la telecamera", "%.2f" % before.origin.distance_to(wardrobe.camera().global_position))
	await _key(KEY_ENTER)
	_check(stage.is_running() and not wardrobe.is_running(), "chiuso il guardaroba si torna qui")


# --- Foto e filmato ------------------------------------------------------------------------

func _photos() -> void:
	for single: bool in [true, false]:
		_forget()
		await _open(single)
		var from: String = "uno" if single else "squadra"
		await _shot("%s_1_chi" % from)
		if single:
			_select.look_at(_roster.monsters.size() - 3)
			await _shot("%s_1_lungo" % from)
			_select.look_at(5)
			_select._seek(7)
			await _shot("%s_1_vita" % from)
			_select._seek(-1)
			await _key(KEY_R)
			await _shot("%s_2_mossa" % from)
		else:
			await _key(KEY_X)
			await _key(KEY_ESCAPE)
			_fill([0, 11, 27, 36])
			_select.look_at(27)
			_select._refresh()
			await _shot("%s_2_presi" % from)
		await _key(KEY_ENTER)
		await _frames(150)
		for k: int in 3:
			_select._pick_class(k)
			await _shot("%s_3_classe_%d" % [from, k])
	_forget()
	await _open(true)
	for one: Array in [["collezione_uno", 0, range(1, _roster.monsters.size()), -1], ["collezione_sagoma", 4, [1, 4, 6, 12, 20, 33], 3]]:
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
	ShopStage._was_seen = false
	while _select.stage().yard() == null:
		await _frames(1)
	await _frames(110)
	for step: Array in [[KEY_D, 30], [KEY_D, 12], [KEY_D, 40], [KEY_S, 12], [KEY_S, 12], [KEY_S, 50], [KEY_D, 12], [KEY_S, 50], [KEY_2, 50], [KEY_SPACE, 60], [KEY_SPACE, 60], [KEY_E, 30], [KEY_F, 70],
			[KEY_TAB, 50], [KEY_TAB, 50], [KEY_D, 40], [KEY_ENTER, 170], [KEY_S, 90], [KEY_S, 90], [KEY_G, 110], [KEY_D, 30], [KEY_D, 30], [KEY_D, 40], [KEY_ENTER, 70], [KEY_ESCAPE, 120]]:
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


# Nella scheda a destra.
func _card_says(words: String) -> bool:
	return _plain(" ".join(_page._card.items.map(func(item: FirstPage.Item) -> String: return item.text))).contains(_plain(words))


func _apart() -> bool:
	return _covered() == ""


# La prima cosa scritta male: fuori dallo schermo, o sopra un'altra ("" = tutto bene).
func _covered() -> String:
	var items: Array[FirstPage.Item] = _page.items()
	for k: int in items.size():
		if not VIEW.encloses(items[k].box):
			return "\"%s\" esce dallo schermo" % items[k].text
		if items[k].size < Enamel.CONFIG.smallest:
			return "\"%s\" è piccola (%d)" % [items[k].text, items[k].size]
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
