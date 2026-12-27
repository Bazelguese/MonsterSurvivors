class_name SquadSelect
extends CanvasLayer
## Schermata di scelta della squadra, prima della run: si scelgono tanti
## mostri del roster quanti ne porta la classe del domatore (senza classe
## scelta, quanti ne dice il roster). Passando a una classe che ne porta meno
## restano fuori gli ultimi scelti. Finché è aperta ferma tutti i tasti del gioco.
##
## Per ogni mostro scelto si scelgono una passiva fra le 2 del suo stadio 1
## (è già scelta la prima, o quella dell'ultima volta) e le mosse d'inizio
## (piano delle mosse, M5): le firme dello stadio 1 ci sono da sole, e dal
## gruppo d'inizio se ne scelgono 2 (squad.tres, start_move_count; già scelte
## le prime 2, o quelle dell'ultima volta).
##
## Dal 2026-12-22 nello stile "Manifesto" scelto da Davide: a sinistra il
## poster (ChoicePoster) del mostro che si sta guardando, cioè quello sotto il
## mouse o, se no, quello di cui si scelgono passiva e mosse; a destra il
## titolo (ChoiceHeader), gli otto mostri come caselle (ChoiceTile; tasti da 1
## a 8 o clic: dentro o fuori dalla squadra), poi passiva e mosse **di un
## mostro alla volta** (le linguette coi nomi o A e D lo cambiano; Q, E, R, F, T, Y
## le sue mosse), le classi (Z, X, C) e "Inizia la run" (Invio).
##
## Ricorda la scelta tra una run e l'altra: R ricomincia con la stessa
## squadra, la stessa classe, le stesse passive e le stesse mosse, C riporta qui.

## La classe del domatore è stata scelta. Parte subito prima di squad_chosen.
signal class_chosen(tamer_class: ClassData)
## Cosa indossa il domatore (guardaroba): sempre subito prima della classe.
signal look_chosen(look: TamerLook)
## Le passive scelte, una per mostro nell'ordine della squadra. Parte subito
## prima di squad_chosen.
signal passives_chosen(passives: Array[PassiveData])
## Le mosse d'inizio scelte: un Array[TechniqueData] per mostro, nell'ordine
## della squadra (le firme no: ci sono da sole). Parte subito prima di
## passives_chosen.
signal start_moves_chosen(moves: Array)
## La squadra è stata scelta: la run può partire.
signal squad_chosen(monsters: Array[MonsterData])
## Un mostro, una classe, una passiva o una mossa scelti (true), o un mostro o
## una mossa tolti (false), per i suoni.
signal choice_changed(added: bool)
## Una scelta rifiutata (la squadra o le mosse sono già piene), per i suoni.
signal choice_refused

const ZONE_NAMES: PackedStringArray = ["Attorno", "Campo", "Perimetro"]
## I tasti delle classi, nell'ordine delle classi del roster (azioni class_1-3).
const CLASS_KEYS: PackedStringArray = ["Z", "X", "C"]
## I tasti delle mosse del gruppo d'inizio (azioni focus_technique_1-4).
const CLASS_COLOR: Color = Color(1.0, 0.78, 0.25)
const PASSIVE_COLOR: Color = Color(0.6, 0.45, 1.0)
const GOLD: Color = Color(1.0, 0.8, 0.3)
const BACK_COLOR: Color = Color(0.04, 0.045, 0.08, 1.0)
const DIM: Color = Color(1.0, 1.0, 1.0, 0.82)
## Dove stanno i pezzi (pixel dall'alto). Ogni fila comincia dove passa il
## taglio del poster alla sua altezza, più EDGE_MARGIN: così le file scendono
## a scalare lungo la diagonale e nessuna finisce sopra il poster. A destra
## finiscono tutte entro il bordo del titolo (ChoiceHeader.RIGHT).
const EDGE_MARGIN: float = 26.0
const HEADER_SIZE: int = 120
## Gli otto mostri: quanti per riga, misura di una casella, spazio fra due,
## di quanto la seconda riga sta più a destra, da dove parte la prima riga.
const ROSTER_COLUMNS: int = 4
const ROSTER_TILE: Vector2 = Vector2(266.0, 96.0)
const ROSTER_GAP: Vector2 = Vector2(8.0, 12.0)
const ROSTER_TOP: float = 218.0
## Passiva e mosse del mostro guardato: le linguette coi nomi, la riga che
## dice cosa scegliere, le passive, le mosse (due per riga).
const TABS_TOP: float = 436.0
const TAB_SIZE: Vector2 = Vector2(214.0, 42.0)
const LOADOUT_HEAD_TOP: float = 498.0
const PASSIVES_TOP: float = 508.0
const OPTION_SIZE: Vector2 = Vector2(515.0, 76.0)
const OPTION_GAP: Vector2 = Vector2(10.0, 8.0)
const MOVES_TOP: float = 592.0
## Le mosse d'inizio stanno su due file: quando sono più di quattro, a tre a tre e più strette.
const MOVE_ROWS: int = 2
const NARROW_HEIGHT: float = 94.0
## Le classi: la riga del titolo, le caselle, le tre righe che le spiegano.
const CLASSES_HEAD_TOP: float = 810.0
const CLASSES_TOP: float = 820.0
const CLASS_TILE: Vector2 = Vector2(248.0, 66.0)
const WARDROBE_COLOR: Color = Color(0.93, 0.62, 0.22)
const CLASS_TEXT_TOP: float = 906.0
const START_TOP: float = 956.0
## Il comando del duello di prova: in alto, a sinistra del titolo.
const BOSS_DUEL_TOP: float = 60.0
## Sotto, il comando della vetrina della mappa.
const MAP_VIEW_TOP: float = 116.0
## Il comando della partita nel canyon sta sopra gli altri: accanto a loro
## toccherebbe il titolo, e una riga più sotto la frase sotto il titolo.
const CANYON_GAME_TOP: float = 6.0
## Il comando dell'altra partita sta a destra di quello del canyon, sopra il titolo.
const OTHER_GAME_GAP: float = 22.0
const HELP_TEXT: String = "In partita: Spazio apre il Focus · Tab la scheda dei mostri · R ricomincia con la stessa squadra · C torna qui · F1 il pannello di debug"

@export var roster: RosterData
## I posti delle mosse: quante mosse ha un mostro e quante se ne scelgono dal
## gruppo d'inizio (move_slots, start_move_count).
@export var squad_config: SquadConfig
## La scena del duello col boss, che si apre da qui col comando o col tasto B
## (per provarlo: non è ancora la fine della partita). Vuoto = niente comando.
@export_file("*.tscn") var boss_duel_scene: String = ""
## La vetrina della mappa (il canyon, solo da guardare finché non entra nella
## partita), che si apre da qui col comando o col tasto M. Vuoto = niente comando.
@export_file("*.tscn") var map_view_scene: String = ""
## La partita di prova sul terreno del canyon (passo K2), che si apre da qui col
## comando o col tasto N: è un'altra scena, con la sua schermata della squadra.
## Vuoto = niente comando.
@export_file("*.tscn") var canyon_game_scene: String = ""
## L'altra partita, col tasto V: dalla brughiera l'arena da 10 minuti, dall'arena e dal
## canyon la brughiera. Vuoto = niente comando.
@export_file("*.tscn") var other_game_scene: String = ""
@export var other_game_text: String = ""

## Colpi legati: le caselle delle mosse dicono il carattere, il poster la frase
## intera. Vuoto: i testi di sempre.
@export var links_config: LinksConfig
## I set del domatore da scegliere nel guardaroba (G). Vuoto: niente guardaroba.
@export var wardrobe: TamerWardrobeData

@onready var _screen: Control = %Screen

# Ricaricare la scena azzera tutto: la scelta fatta si tiene qui, fuori dalla scena.
static var _remembered: PackedInt32Array = PackedInt32Array()
static var _remembered_class: int = -1
# La passiva scelta per ogni mostro: indice nel roster -> indice della passiva
# fra quelle del suo stadio 1. Chi non c'è ha la prima.
static var _remembered_passives: Dictionary = {}
# Le mosse d'inizio scelte per ogni mostro: indice nel roster -> indici (in
# ordine) fra le mosse del suo gruppo d'inizio. Chi non c'è ha le prime.
static var _remembered_moves: Dictionary = {}
static var _ask_again: bool = true
# Quello che il domatore indossa: resta finché il gioco è aperto.
static var _look: TamerLook = TamerLook.new()

var _open: bool = false
# Chi è in squadra (uno per mostro del roster) e la classe scelta (-1 = nessuna).
var _in_squad: Array[bool] = []
var _class: int = -1
# Il mostro (indice nel roster) su cui agiscono A, D e Q, E, R, F, T, Y; -1 = nessuno.
var _current: int = -1
# I mostri scelti, dal primo scelto all'ultimo (indici nel roster).
var _pick_order: PackedInt32Array = PackedInt32Array()
# Il mostro e la classe sotto il mouse (-1 = nessuno), e la mossa di cui si
# legge la frase del duello.
var _hover_monster: int = -1
var _hover_class: int = -1
# L'ultimo mostro guardato col mouse: finché la squadra è vuota resta lui sul poster.
var _last_seen: int = 0
var _duel_move: TechniqueData = null

var _poster: ChoicePoster
var _header: ChoiceHeader
var _texts: Control
var _roster_tiles: Array[ChoiceTile] = []
var _class_tiles: Array[ChoiceTile] = []
var _loadout: Control
var _tab_tiles: Array[ChoiceTile] = []
var _passive_tiles: Array[ChoiceTile] = []
var _move_tiles: Array[ChoiceTile] = []
# Con la squadra vuota: passive e mosse del mostro guardato, solo da leggere.
var _preview_tiles: Array[ChoiceTile] = []
var _start: ChoiceButton
var _wardrobe_tile: ChoiceTile
var _wardrobe: WardrobeScreen
var _boss_duel: ChoiceMini
var _map_view: ChoiceMini
var _canyon_game: ChoiceMini
var _other_game: ChoiceMini
var _status_text: String = ""
var _loadout_head: String = ""


func _ready() -> void:
	_screen.theme = ElectricUi.theme()
	_in_squad.resize(roster.monsters.size())
	_in_squad.fill(false)
	_build()
	var class_known: bool = roster.classes.is_empty() or (_remembered_class >= 0 and _remembered_class < roster.classes.size())
	if class_known and _remembered.size() == _picks_for(_remembered_class) and not _ask_again:
		# Run ricominciata con R: stessa squadra, niente schermata. Si aspetta
		# un attimo, così tutti i sistemi della scena sono pronti a sentirlo.
		_screen.visible = false
		_emit_choice.call_deferred(_remembered, _remembered_class)
		return
	_open = true
	_screen.visible = true
	_recall()
	_refresh(true)


# Rimette la scelta dell'ultima volta (se adesso se ne scelgono meno, i primi).
func _recall() -> void:
	_in_squad.fill(false)
	if _remembered_class >= 0 and _remembered_class < roster.classes.size():
		_class = _remembered_class
	for index: int in _remembered.slice(0, _field_size()):
		if index < _in_squad.size():
			_in_squad[index] = true
	var picked: PackedInt32Array = _selected()
	_current = picked[0] if not picked.is_empty() else -1


func _input(event: InputEvent) -> void:
	if not _open or not event is InputEventKey:
		return
	# Col guardaroba aperto i tasti sono suoi.
	if _wardrobe != null and _wardrobe.is_open():
		get_viewport().set_input_as_handled()
		_wardrobe.take(event)
		return
	if event.is_action_pressed(&"open_wardrobe"):
		_open_wardrobe()
	# Tasti 1-8: scegli o togli un mostro. Z, X, C: la classe. A, D: il
	# mostro di cui si scelgono le mosse; Q, E, R, F, T, Y: le sue mosse. Invio: parti.
	for k: int in _in_squad.size():
		if event.is_action_pressed(_pick_action(k)):
			_toggle(k)
	for k: int in roster.classes.size():
		if event.is_action_pressed(StringName("class_%d" % (k + 1))):
			_pick_class(k)
	if event.is_action_pressed(&"wheel_previous"):
		_step_current(-1)
	elif event.is_action_pressed(&"wheel_next"):
		_step_current(1)
	var move_key: int = MoveChoice.start_key(event, MoveChoice.START_KEYS.size())
	if move_key != -1 and _current != -1:
		_toggle_move(_current, move_key)
		get_viewport().set_input_as_handled()  # T fuori di qui cambia la maniera della telecamera
		return
	if event.is_action_pressed(&"ui_accept") and not event.is_action_pressed(&"focus"):
		_confirm()
	if event.is_action_pressed(&"open_boss_duel"):
		# Si cambia scena: questa schermata non c'è più, quindi si esce subito.
		get_viewport().set_input_as_handled()
		_open_boss_duel()
		return
	if event.is_action_pressed(&"open_map_view") and not map_view_scene.is_empty():
		get_viewport().set_input_as_handled()
		_open_map_view()
		return
	if event.is_action_pressed(&"open_canyon_game") and not canyon_game_scene.is_empty():
		get_viewport().set_input_as_handled()
		_open_canyon_game()
		return
	if event.is_action_pressed(&"open_other_game") and not other_game_scene.is_empty():
		get_viewport().set_input_as_handled()
		_open_other_game()
		return
	# Mentre si sceglie, nessun tasto arriva al gioco.
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not _open and event.is_action_pressed(&"change_squad"):
		_ask_again = true
		get_tree().reload_current_scene()


# Lascia la partita e apre la scena del duello col boss.
func _open_boss_duel() -> void:
	if boss_duel_scene.is_empty():
		return
	_open = false
	var picked: int = _selected_class()
	DuelGate.practice_class = roster.classes[picked] if picked >= 0 else null
	DuelGate.practice_look = _look
	get_tree().change_scene_to_file(boss_duel_scene)


# Il guardaroba, sopra questa schermata, con gli abiti della classe scelta (o della prima).
func _open_wardrobe() -> void:
	if _wardrobe != null:
		_wardrobe.open(_look, _shown_class())


func _shown_class() -> ClassData:
	return roster.classes[maxi(_class, 0)] if not roster.classes.is_empty() else null


func _on_look_changed(look: TamerLook) -> void:
	_look = look


# Lascia la partita e apre la vetrina della mappa.
func _open_map_view() -> void:
	_leave_for(map_view_scene)


# Lascia questa partita e apre quella di prova nel canyon, che chiede di nuovo la
# squadra; lì C torna alla schermata della squadra, sempre nel canyon.
func _open_canyon_game() -> void:
	_leave_for(canyon_game_scene)


# Lascia questa partita e apre l'altra: brughiera o arena.
func _open_other_game() -> void:
	_leave_for(other_game_scene)


# Dove si arriva (o al ritorno) la squadra si sceglie di nuovo.
func _leave_for(scene: String) -> void:
	if scene.is_empty():
		return
	_open = false
	_ask_again = true
	get_tree().change_scene_to_file(scene)


# L'azione del tasto che sceglie il mostro k: i tasti da 1 a 8 (pick_1-8).
func _pick_action(k: int) -> StringName:
	return StringName("pick_%d" % (k + 1))


# Tasto o clic su un mostro: entra in squadra, o ne esce.
func _toggle(index: int) -> void:
	if not _in_squad[index] and _selected().size() >= _field_size():
		choice_refused.emit()
		return  # squadra già piena: prima se ne toglie uno
	_in_squad[index] = not _in_squad[index]
	choice_changed.emit(_in_squad[index])
	if _in_squad[index]:
		_current = index
		_hover_monster = -1
	_refresh()


# A e D: il mostro scelto prima o dopo (nell'ordine del roster), in giro.
func _step_current(step: int) -> void:
	var picked: PackedInt32Array = _selected()
	if picked.is_empty():
		return
	var at: int = picked.find(_current)
	at = 0 if at == -1 else posmod(at + step, picked.size())
	_current = picked[at]
	# Il poster segue il mostro guardato, anche se il mouse è fermo su un altro.
	_hover_monster = -1
	_refresh()


# Una classe sola alla volta.
func _pick_class(index: int) -> void:
	choice_changed.emit(true)
	_class = index
	# Una classe con meno posti: gli ultimi scelti restano fuori.
	for n: int in range(_field_size(), _pick_order.size()):
		_in_squad[_pick_order[n]] = false
	_refresh()


# Quanti mostri si scelgono adesso, con la classe accesa.
func _field_size() -> int:
	return _picks_for(_selected_class())


# Quanti mostri si scelgono con la classe class_index (-1 = nessuna).
func _picks_for(class_index: int) -> int:
	return roster.field_size(class_index)


# Le scritte che cambiano se se ne sceglie uno solo (ZonesSquadSelect): il
# titolo, cosa scegliere, e il pulsante per andare avanti.
func _title_text() -> String:
	return "La squadra"


func _task_text(size: int) -> String:
	return "Scegli %d mostri" % size


func _go_text() -> String:
	return "Inizia la run"


func _ready_text() -> String:
	return "Tutto pronto. Premi Invio o il pulsante per iniziare."


# Tiene _pick_order al passo coi pulsanti: via chi è uscito, in fondo chi è entrato.
func _note_picks(chosen: PackedInt32Array) -> void:
	var order: PackedInt32Array = PackedInt32Array()
	for index: int in _pick_order:
		if chosen.has(index):
			order.append(index)
	for index: int in chosen:
		if not order.has(index):
			order.append(index)
	_pick_order = order


func _selected_class() -> int:
	return _class


func _selected() -> PackedInt32Array:
	var picked: PackedInt32Array = PackedInt32Array()
	for k: int in _in_squad.size():
		if _in_squad[k]:
			picked.append(k)
	return picked


func _confirm() -> void:
	var picked: PackedInt32Array = _selected()
	var picked_class: int = _selected_class()
	if not _open or picked.size() != _field_size() or (picked_class == -1 and not roster.classes.is_empty()):
		return
	if not _missing_moves(picked).is_empty():
		return
	_remembered = picked
	_remembered_class = picked_class
	_ask_again = false
	_open = false
	_screen.visible = false
	_emit_choice(picked, picked_class)


# La squadra va sempre nell'ordine del roster, così i tasti 1, 2, 3 del Focus
# non dipendono dall'ordine dei clic.
func _emit_choice(picked: PackedInt32Array, picked_class: int) -> void:
	if picked_class >= 0 and picked_class < roster.classes.size():
		_announce_class(roster.classes[picked_class])
	var chosen: Array[MonsterData] = []
	var passives: Array[PassiveData] = []
	var moves: Array = []
	for index: int in picked:
		chosen.append(roster.monsters[index])
		passives.append(_picked_passive(index))
		moves.append(moves_for(index))
	_send(chosen, passives, moves)


# Prima cosa indossa, poi la classe: chi veste il domatore lo fa una volta sola.
func _announce_class(tamer_class: ClassData) -> void:
	look_chosen.emit(_look)
	class_chosen.emit(tamer_class)


# La squadra è fatta: lo dice a tutti.
func _send(chosen: Array[MonsterData], passives: Array[PassiveData], moves: Array) -> void:
	start_moves_chosen.emit(moves)
	passives_chosen.emit(passives)
	squad_chosen.emit(chosen)


## Il mostro (indice nel roster) di cui A, D e Q, E, R, F, T, Y scelgono le mosse
## (-1 = nessuno): per la partita automatica e le prove.
func current_monster() -> int:
	return _current


## Le mosse d'inizio scelte ora per il mostro index del roster, nell'ordine del
## suo gruppo d'inizio (senza le firme).
func moves_for(index: int) -> Array[TechniqueData]:
	var choices: Array[TechniqueData] = roster.monsters[index].start_move_choices()
	var list: Array[TechniqueData] = []
	for choice: int in _picked_moves(index):
		list.append(choices[choice])
	return list


# Quante mosse del gruppo d'inizio si scelgono per il mostro index: quelle di
# squad.tres, se ce ne sono abbastanza e se stanno nei posti lasciati dalle firme.
func _move_count(index: int) -> int:
	if squad_config == null:
		return 0
	return roster.monsters[index].start_move_pick_count(squad_config.move_slots, squad_config.start_move_count)


# Le mosse scelte per il mostro index (indici nel gruppo d'inizio, in ordine):
# quelle dell'ultima volta, o le prime.
func _picked_moves(index: int) -> PackedInt32Array:
	var size: int = roster.monsters[index].start_move_choices().size()
	var limit: int = _move_count(index)
	var picked: PackedInt32Array = PackedInt32Array()
	if _remembered_moves.has(index):
		for choice: int in _remembered_moves[index]:
			if choice >= 0 and choice < size and not picked.has(choice) and picked.size() < limit:
				picked.append(choice)
		picked.sort()
		return picked
	for choice: int in limit:
		picked.append(choice)
	return picked


# Clic, o Q, E, R, F, T, Y: prende o lascia la mossa choice del gruppo d'inizio del
# mostro index. Se ne ha già tante quante se ne scelgono, prima se ne lascia una.
func _toggle_move(index: int, choice: int, from_click: bool = false) -> void:
	if choice >= roster.monsters[index].start_move_choices().size():
		return
	_current = index
	_duel_move = roster.monsters[index].start_move_choices()[choice]
	var picked: PackedInt32Array = _picked_moves(index)
	var at: int = picked.find(choice)
	if at != -1:
		picked.remove_at(at)
		choice_changed.emit(false)
	elif picked.size() >= _move_count(index):
		choice_refused.emit()
	else:
		picked.append(choice)
		picked.sort()
		choice_changed.emit(true)
	_remembered_moves[index] = picked
	if from_click:
		# Dopo: la casella cliccata sta ancora mandando il suo segnale.
		_refresh.call_deferred()
	else:
		_refresh()


# I nomi dei mostri scelti che non hanno ancora tutte le loro mosse.
func _missing_moves(picked: PackedInt32Array) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for index: int in picked:
		if _picked_moves(index).size() < _move_count(index):
			names.append(roster.monsters[index].name_at(0))
	return names


# La passiva scelta per il mostro index del roster (null se non ne ha).
func _picked_passive(index: int) -> PassiveData:
	var options: Array[PassiveData] = roster.monsters[index].passives_at(0)
	if options.is_empty():
		return null
	return options[clampi(_remembered_passives.get(index, 0), 0, options.size() - 1)]


# Clic su una passiva: diventa quella del mostro index (una sola per mostro).
func _pick_passive(index: int, choice: int) -> void:
	_remembered_passives[index] = choice
	_current = index
	choice_changed.emit(true)
	# Dopo: la casella cliccata sta ancora mandando il suo segnale.
	_refresh.call_deferred()


# Clic su una linguetta: si guardano passiva e mosse di quel mostro.
func _look_at(index: int) -> void:
	if _in_squad[index]:
		_current = index
		_hover_monster = -1
		_refresh.call_deferred()


## Per le prove e la partita automatica: fa guardare il mostro index (uno
## della squadra), come un clic sulla sua linguetta, e aspetta niente.
func look_at(index: int) -> void:
	if index >= 0 and index < _in_squad.size() and _in_squad[index]:
		_current = index
		_refresh()


## Per le prove: se si può partire, e la riga che dice cosa manca.
func can_start() -> bool:
	return _start.enabled


func status_text() -> String:
	return _status_text


## Per le prove: il titolo in alto, il poster, le caselle.
func header() -> ChoiceHeader:
	return _header


func poster() -> ChoicePoster:
	return _poster


func roster_tiles() -> Array[ChoiceTile]:
	return _roster_tiles


## Per le prove: i comandi piccoli in alto (duello di prova, vetrina della
## mappa, partita nel canyon, prova della brughiera) che si vedono, e la scena che ognuno apre.
func commands() -> Array[ChoiceMini]:
	var list: Array[ChoiceMini] = []
	for mini: ChoiceMini in [_boss_duel, _map_view, _canyon_game, _other_game]:
		if mini.visible:
			list.append(mini)
	return list


func command_scenes() -> PackedStringArray:
	var list: PackedStringArray = PackedStringArray()
	for scene: String in [boss_duel_scene, map_view_scene, canyon_game_scene, other_game_scene]:
		if not scene.is_empty():
			list.append(scene)
	return list


## Per le prove: la casella del guardaroba e la sua schermata (null se non c'è).
func wardrobe_tile() -> ChoiceTile:
	return _wardrobe_tile


func wardrobe_screen() -> WardrobeScreen:
	return _wardrobe


func class_tiles() -> Array[ChoiceTile]:
	return _class_tiles


## Per le prove: linguette, passive e mosse del mostro che si sta guardando, e
## la riga che dice cosa scegliere.
func tab_tiles() -> Array[ChoiceTile]:
	return _tab_tiles


func passive_tiles() -> Array[ChoiceTile]:
	return _passive_tiles


func move_tiles() -> Array[ChoiceTile]:
	return _move_tiles


func loadout_head() -> String:
	return _loadout_head


## Per le prove: con la squadra vuota, le caselle solo da leggere (passive e
## mosse del mostro guardato).
func preview_tiles() -> Array[ChoiceTile]:
	return _preview_tiles


## Per le prove: un punto sulla riga che nomina le firme (non è un pulsante).
func head_point() -> Vector2:
	return Vector2(_left_at(PASSIVES_TOP) + 60.0, LOADOUT_HEAD_TOP - 6.0)


## Per le prove: quello che la schermata dice della classe k (casella e righe).
func class_text(k: int) -> String:
	var data: ClassData = roster.classes[k]
	return "\n".join(PackedStringArray([_class_tiles[k].shown_text()] + _class_lines(data)))


# Le righe di una classe: carica, All-Out, cosa sa fare nell'orda e nel duello.
func _class_lines(data: ClassData) -> Array:
	return [data.bonus_text, data.duel_text, data.charge_text, data.all_out_text]


## Dove si scrivono le righe della classe k, sullo schermo.
func class_line_rects(k: int) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var small: Font = ElectricUi.small_font()
	for row: Array in _class_rows(k):
		var width: float = ElectricUi.text_width(small, row[0], row[1], 0.5)
		out.append(Rect2(_texts.global_position + row[2] - Vector2(0.0, row[1]), Vector2(width, row[1] * 1.2)))
	return out


## Il pulsante che comincia la partita, sullo schermo.
func start_rect() -> Rect2:
	return _start.get_global_rect()


# Le righe della classe k: [testo, misura, dove].
func _class_rows(k: int) -> Array[Array]:
	var out: Array[Array] = []
	var left: float = _left_at(CLASS_TEXT_TOP + 63.0)
	var y: float = CLASS_TEXT_TOP
	for line: String in _class_lines(roster.classes[k]):
		var fitted: Array = ChoiceCard.one_line(ElectricUi.small_font(), line, 17, 12, _texts.size.x * 0.5 + ChoiceHeader.RIGHT - left, 0.5)
		out.append([fitted[0], fitted[1], Vector2(left, y)])
		y += 21.0
	return out


func _refresh(restart: bool = false) -> void:
	var chosen: PackedInt32Array = _selected()
	_note_picks(chosen)
	if not chosen.has(_current):
		_current = chosen[chosen.size() - 1] if not chosen.is_empty() else -1
	var size: int = _field_size()
	# Le caselle dei mostri: accese quelle in squadra, col loro posto (l'ordine
	# è quello del roster: sono i tasti 1, 2, 3 del Focus).
	for k: int in _roster_tiles.size():
		_roster_tiles[k].set_chosen(_in_squad[k], "%d°" % (chosen.find(k) + 1) if _in_squad[k] else "")
	for k: int in _class_tiles.size():
		_class_tiles[k].set_chosen(k == _class, "✓" if k == _class else "")
	if _wardrobe_tile != null:
		_show_wardrobe_tile()
	_build_loadout()
	var class_ok: bool = roster.classes.is_empty() or _selected_class() != -1
	var missing: PackedStringArray = _missing_moves(chosen)
	var ready_to_go: bool = chosen.size() == size and class_ok and missing.is_empty()
	if ready_to_go:
		_status_text = _ready_text()
	elif chosen.size() == size and not missing.is_empty():
		_status_text = "Scegli le mosse di %s." % ", ".join(missing)
	elif chosen.size() == size:
		_status_text = "Squadra pronta. Scegli la classe del domatore."
	else:
		_status_text = "Mostri scelti: %d di %d%s" % [chosen.size(), size, "" if class_ok else "  ·  manca la classe"]
	_start.setup("Invio", _go_text(), "Mostri %d di %d%s" % [chosen.size(), size, " · " + roster.classes[_class].display_name if _class >= 0 and _class < roster.classes.size() else ""], GOLD, ready_to_go)
	_header.announce(_title_text(), "%s%s · 1-8 i mostri · A / D quale guardi · %s le sue mosse%s" % [_task_text(size), "" if roster.classes.is_empty() else " e una classe", MoveChoice.start_keys(_most_moves(), " "), "" if roster.classes.is_empty() else " · Z X C la classe"], restart, HEADER_SIZE)
	_show_poster(restart)
	_texts.queue_redraw()


# La casella del guardaroba: il ritratto della testa che porta e il nome del set.
func _show_wardrobe_tile() -> void:
	var own: TamerSetData = _shown_class().tamer_set
	var head: TamerSetData = _look.sets[TamerPieceData.Slot.HEAD]
	var worn: String = "di classe" if _look.is_plain() else "mescolato" if not _look.is_whole() else head.title
	_wardrobe_tile.setup(CLASS_TILE, "G", "Guardaroba", worn, WARDROBE_COLOR, head.face if head != null else own.face)


# Il poster: il mostro sotto il mouse, o quello di cui si scelgono passiva e
# mosse, o il primo del roster. Dice ruolo e zona, le firme coi numeri, la
# passiva scelta e la frase del duello dell'ultima mossa guardata.
func _show_poster(restart: bool = false) -> void:
	var index: int = _looked()
	if index < 0 or index >= roster.monsters.size():
		return
	var data: MonsterData = roster.monsters[index]
	var element_names: PackedStringArray = PackedStringArray()
	for element: TypeData in data.elements():
		element_names.append(element.display_name)
	var news: PackedStringArray = PackedStringArray([" / ".join(element_names), data.role, "zona: %s" % ZONE_NAMES[data.zone].to_lower()])
	var details: PackedStringArray = PackedStringArray()
	if _poster_note(data) != "":
		details.append(_poster_note(data))
	if links_config != null and TechniqueInfo.nature_line(data) != "":
		details.append(TechniqueInfo.nature_line(data))
	for technique: TechniqueData in data.signature_moves_at(0):
		var numbers: String = MoveChoice.numbers_line(technique).to_lower()
		details.append("Firma ◆ %s%s" % [technique.display_name, " · " + numbers if numbers != "" else ""])
	var passive: PassiveData = _picked_passive(index)
	if passive != null and _in_squad[index]:
		details.append("%s: %s" % [passive.display_name, passive.description])
	if _duel_move != null and index == _current:
		var notes: String = MoveChoice.notes(_duel_move, links_config)
		if notes != "":
			details.append("%s · %s" % [_duel_move.display_name, notes])
		if TechniqueInfo.help_line(_duel_move) != "":
			details.append(TechniqueInfo.help_line(_duel_move))
	_poster.show_choice(data.primary_type.color, data.sprite_at(0), PackedColorArray(), data.name_at(0), " · ".join(news), "\n".join(details), restart)


# Una riga in più sul poster ("" = niente): dove la mappa ha cose che solo certi elementi aprono.
func _poster_note(_data: MonsterData) -> String:
	return ""


# Il mostro che si guarda: quello sotto il mouse, o quello di cui si scelgono
# passiva e mosse, o (con la squadra vuota) l'ultimo guardato.
func _looked() -> int:
	if _hover_monster != -1:
		return _hover_monster
	return _current if _current != -1 else _last_seen


# Passiva e mosse del mostro che si sta guardando: le linguette dei mostri in
# squadra, le 2 passive (quella scelta è accesa) e le mosse del gruppo
# d'inizio coi tasti Q, E, R, F, T, Y (accese quelle scelte). Con la squadra vuota
# si vedono quelle del mostro sul poster, spente e solo da leggere.
func _build_loadout() -> void:
	for child: Node in _loadout.get_children():
		_loadout.remove_child(child)
		child.queue_free()
	_tab_tiles.clear()
	_passive_tiles.clear()
	_move_tiles.clear()
	_preview_tiles.clear()
	_loadout_head = ""
	var picked: PackedInt32Array = _selected()
	if picked.is_empty() or _current == -1:
		_build_preview(_looked())
		return
	var tabs_left: float = _left_at(TABS_TOP + TAB_SIZE.y)
	for n: int in picked.size():
		var index: int = picked[n]
		var tab: ChoiceTile = ChoiceTile.new()
		tab.setup(TAB_SIZE, "", roster.monsters[index].name_at(0), "", roster.monsters[index].primary_type.color)
		tab.set_chosen(index == _current)
		tab.position = Vector2(tabs_left + n * (TAB_SIZE.x + 8.0), TABS_TOP)
		tab.pressed.connect(_look_at.bind(index))
		_loadout.add_child(tab)
		_tab_tiles.append(tab)
	var data: MonsterData = roster.monsters[_current]
	var signatures: PackedStringArray = PackedStringArray()
	for technique: TechniqueData in data.signature_moves_at(0):
		signatures.append("◆ %s" % technique.display_name)
	var count: int = _move_count(_current)
	_loadout_head = "%s: una passiva (clic) e %d mosse d'inizio (%s)" % [data.name_at(0), count, MoveChoice.start_keys(data.start_move_choices().size(), " ")]
	if not signatures.is_empty():
		_loadout_head += " · firme: %s" % "  ".join(signatures)
	var options: Array[PassiveData] = data.passives_at(0)
	var current: int = clampi(_remembered_passives.get(_current, 0), 0, maxi(options.size() - 1, 0))
	for choice: int in options.size():
		var tile: ChoiceTile = ChoiceTile.new()
		tile.setup(OPTION_SIZE, "", options[choice].display_name, options[choice].description, PASSIVE_COLOR)
		tile.set_chosen(choice == current, "✓" if choice == current else "")
		tile.position = Vector2(_left_at(PASSIVES_TOP + OPTION_SIZE.y) + choice * (OPTION_SIZE.x + OPTION_GAP.x), PASSIVES_TOP)
		tile.pressed.connect(_pick_passive.bind(_current, choice))
		_loadout.add_child(tile)
		_passive_tiles.append(tile)
	var chosen_moves: PackedInt32Array = _picked_moves(_current)
	var choices: Array[TechniqueData] = data.start_move_choices()
	for choice: int in choices.size():
		var technique: TechniqueData = choices[choice]
		var element: TypeData = technique.element_in(data, 0)
		var tile: ChoiceTile = ChoiceTile.new()
		tile.setup(_move_size(choices.size()), MoveChoice.start_key_name(choice), technique.display_name, _move_note(technique, element), element.color if element != null else GOLD)
		tile.set_chosen(chosen_moves.has(choice), "✓" if chosen_moves.has(choice) else "")
		tile.tag = _move_tag(technique)
		tile.tag_below = _move_columns(choices.size()) > 2
		tile.position = _move_at(choice, choices.size())
		tile.pressed.connect(_toggle_move.bind(_current, choice, true))
		tile.mouse_entered.connect(_show_duel_line.bind(technique))
		_loadout.add_child(tile)
		_move_tiles.append(tile)


# Con la squadra vuota: passive e mosse d'inizio del mostro index, da leggere
# prima di sceglierlo. Non si cliccano e non si accendono.
func _build_preview(index: int) -> void:
	if index < 0 or index >= roster.monsters.size():
		return
	var data: MonsterData = roster.monsters[index]
	_loadout_head = "%s (tasto %d per metterlo in squadra): poi sceglierai una passiva e %d mosse d'inizio fra queste" % [data.name_at(0), index + 1, _move_count(index)]
	var options: Array[PassiveData] = data.passives_at(0)
	for choice: int in options.size():
		_add_preview(Vector2(_left_at(PASSIVES_TOP + OPTION_SIZE.y) + choice * (OPTION_SIZE.x + OPTION_GAP.x), PASSIVES_TOP), "", options[choice].display_name, options[choice].description, PASSIVE_COLOR)
	var choices: Array[TechniqueData] = data.start_move_choices()
	for choice: int in choices.size():
		var element: TypeData = choices[choice].element_in(data, 0)
		var tile: ChoiceTile = _add_preview(_move_at(choice, choices.size()), "", choices[choice].display_name, _move_note(choices[choice], element), element.color if element != null else GOLD, _move_size(choices.size()))
		tile.tag = _move_tag(choices[choice])
		tile.tag_below = _move_columns(choices.size()) > 2


func _add_preview(at: Vector2, key: String, name_text: String, note: String, color: Color, tile_size: Vector2 = OPTION_SIZE) -> ChoiceTile:
	var tile: ChoiceTile = ChoiceTile.new()
	tile.setup(tile_size, key, name_text, note, color)
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.modulate = Color(1.0, 1.0, 1.0, 0.7)
	tile.position = at
	_loadout.add_child(tile)
	_preview_tiles.append(tile)
	return tile


# Quante mosse d'inizio ha al massimo un mostro: i tasti da nominare nel titolo.
func _most_moves() -> int:
	var most: int = 0
	for monster: MonsterData in roster.monsters:
		most = maxi(most, monster.start_move_choices().size())
	return most


# Grandezza e posto delle caselle delle mosse d'inizio, quando sono count.
func _move_columns(count: int) -> int:
	return maxi(ceili(float(count) / MOVE_ROWS), 2)


func _move_size(count: int) -> Vector2:
	var columns: int = _move_columns(count)
	return Vector2(floorf((OPTION_SIZE.x * 2.0 + OPTION_GAP.x - OPTION_GAP.x * (columns - 1)) / columns), OPTION_SIZE.y if columns == 2 else NARROW_HEIGHT)


func _move_at(choice: int, count: int) -> Vector2:
	var columns: int = _move_columns(count)
	@warning_ignore("integer_division")
	var top: float = MOVES_TOP + (choice / columns) * (_move_size(count).y + OPTION_GAP.y)
	return Vector2(_left_at(top + _move_size(count).y) + (choice % columns) * (_move_size(count).x + OPTION_GAP.x), top)


# L'etichetta accanto al nome di una mossa: il suo carattere (coi colpi legati)
# e la statistica che allena (col sistema nuovo).
func _move_tag(technique: TechniqueData) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if links_config != null and technique.character != null:
		parts.append(technique.character.display_name)
	var trained: String = TechniqueInfo.trains_short(technique)
	if trained != "":
		parts.append(trained)
	return " · ".join(parts)


# La riga sotto il nome di una mossa: i numeri, poi il resto della sua
# descrizione (la stessa della lista del Focus, coi numeri portati davanti).
func _move_note(technique: TechniqueData, element: TypeData) -> String:
	var numbers: String = MoveChoice.numbers_line(technique).to_lower()
	var words: String = ChoiceFacts.without_numbers(TechniqueInfo.describe(technique, element))
	if numbers == "" or words == "":
		return numbers + words
	return "%s · %s%s" % [numbers, words.left(1).to_lower(), words.substr(1)]


# Il mouse su una mossa: il poster dice cosa fa nel duello col boss (e, coi
# colpi legati, il suo carattere).
func _show_duel_line(technique: TechniqueData) -> void:
	_duel_move = technique
	_show_poster()


# Il mouse su un mostro (o via, con -1): il poster lo mostra.
func _hover(index: int) -> void:
	if index == -1 and _hover_monster == -1:
		return
	_hover_monster = index
	if index != -1:
		_last_seen = index
	_show_poster()
	if _current == -1:
		# Squadra vuota: sotto si leggono passive e mosse del mostro guardato.
		_build_loadout()
		_texts.queue_redraw()


# --- Costruzione ----------------------------------------------------------------

func _build() -> void:
	var back: ColorRect = ColorRect.new()
	back.color = BACK_COLOR
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(back)
	_poster = ChoicePoster.new()
	_poster.fade_bottom = false
	_poster.detail_height = 190.0
	_poster.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(_poster)
	_header = ChoiceHeader.new()
	_header.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(_header)
	# Le scritte che non sono caselle: cosa scegliere, le classi, lo stato, l'aiuto.
	_texts = Control.new()
	_texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_texts.draw.connect(_draw_texts)
	_screen.add_child(_texts)
	_loadout = Control.new()
	_loadout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loadout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(_loadout)
	for k: int in roster.monsters.size():
		var data: MonsterData = roster.monsters[k]
		var element_names: PackedStringArray = PackedStringArray()
		for element: TypeData in data.elements():
			element_names.append(element.display_name)
		var tile: ChoiceTile = ChoiceTile.new()
		tile.mark_lift = 22.0
		tile.setup(ROSTER_TILE, str(k + 1), data.name_at(0), " / ".join(element_names), data.primary_type.color, data.sprite_at(0))
		tile.pressed.connect(_toggle.bind(k))
		tile.mouse_entered.connect(_hover.bind(k))
		tile.mouse_exited.connect(_hover.bind(-1))
		_screen.add_child(tile)
		_roster_tiles.append(tile)
	for k: int in roster.classes.size():
		var tile: ChoiceTile = ChoiceTile.new()
		tile.setup(CLASS_TILE, CLASS_KEYS[k] if k < CLASS_KEYS.size() else "-", roster.classes[k].display_name, _team_text(k), CLASS_COLOR)
		tile.pressed.connect(_pick_class.bind(k))
		tile.mouse_entered.connect(func() -> void:
			_hover_class = k
			_texts.queue_redraw())
		tile.mouse_exited.connect(func() -> void:
			_hover_class = -1
			_texts.queue_redraw())
		_screen.add_child(tile)
		_class_tiles.append(tile)
	if wardrobe != null and not roster.classes.is_empty():
		_wardrobe_tile = ChoiceTile.new()
		_wardrobe_tile.pressed.connect(_open_wardrobe)
		_screen.add_child(_wardrobe_tile)
	_start = ChoiceButton.new()
	_start.setup("Invio", "Inizia la run", "", GOLD, false)
	_start.pressed.connect(_confirm)
	_screen.add_child(_start)
	_boss_duel = ChoiceMini.new()
	_boss_duel.setup("B", "Prova il duello col boss")
	_boss_duel.visible = not boss_duel_scene.is_empty()
	_boss_duel.pressed.connect(_open_boss_duel)
	_screen.add_child(_boss_duel)
	_map_view = ChoiceMini.new()
	_map_view.setup("M", "Guarda il canyon")
	_map_view.visible = not map_view_scene.is_empty()
	_map_view.pressed.connect(_open_map_view)
	_screen.add_child(_map_view)
	_canyon_game = ChoiceMini.new()
	_canyon_game.setup("N", "Prova la partita nel canyon")
	_canyon_game.visible = not canyon_game_scene.is_empty()
	_canyon_game.pressed.connect(_open_canyon_game)
	_screen.add_child(_canyon_game)
	_other_game = ChoiceMini.new()
	_other_game.setup("V", other_game_text)
	_other_game.visible = not other_game_scene.is_empty()
	_other_game.pressed.connect(_open_other_game)
	_screen.add_child(_other_game)
	if _wardrobe_tile != null:
		_wardrobe = WardrobeScreen.new()
		_wardrobe.setup(wardrobe)
		_wardrobe.look_changed.connect(_on_look_changed)
		_wardrobe.choice_changed.connect(choice_changed.emit)
		_wardrobe.closed.connect(_refresh)
		_screen.add_child(_wardrobe)
		_show_wardrobe_tile()
	_screen.resized.connect(_place)
	_place()


# Mette al loro posto le caselle fisse: mostri, classi, "Inizia la run".
func _place() -> void:
	var middle: float = _screen.size.x * 0.5
	for k: int in _roster_tiles.size():
		@warning_ignore("integer_division")
		var top: float = ROSTER_TOP + (k / ROSTER_COLUMNS) * (ROSTER_TILE.y + ROSTER_GAP.y)
		_roster_tiles[k].position = Vector2(_left_at(top + ROSTER_TILE.y) + (k % ROSTER_COLUMNS) * (ROSTER_TILE.x + ROSTER_GAP.x), top)
	for k: int in _class_tiles.size():
		_class_tiles[k].position = Vector2(_left_at(CLASSES_TOP + CLASS_TILE.y) + k * (CLASS_TILE.x + 8.0), CLASSES_TOP)
	if _wardrobe_tile != null:
		_wardrobe_tile.position = Vector2(_left_at(CLASSES_TOP + CLASS_TILE.y) + _class_tiles.size() * (CLASS_TILE.x + 8.0), CLASSES_TOP)
	_start.position = Vector2(middle + ChoiceHeader.RIGHT - ChoiceButton.BUTTON_SIZE.x, START_TOP)
	_boss_duel.position = Vector2(_left_at(BOSS_DUEL_TOP + ChoiceMini.HEIGHT), BOSS_DUEL_TOP)
	_map_view.position = Vector2(_left_at(MAP_VIEW_TOP + ChoiceMini.HEIGHT), MAP_VIEW_TOP)
	_canyon_game.position = Vector2(_left_at(CANYON_GAME_TOP + ChoiceMini.HEIGHT), CANYON_GAME_TOP)
	_other_game.position = Vector2(_canyon_game.position.x + _canyon_game.size.x + OTHER_GAME_GAP, CANYON_GAME_TOP)
	if _open:
		_build_loadout()


# Dove comincia una fila che finisce all'altezza bottom: appena a destra del
# taglio del poster.
func _left_at(bottom: float) -> float:
	return ChoicePoster.edge_at(_screen.size.x, bottom) + EDGE_MARGIN


# Le scritte fra le caselle.
func _draw_texts() -> void:
	var white: Color = ElectricUi.style().white
	var right: float = _texts.size.x * 0.5 + ChoiceHeader.RIGHT
	var small: Font = ElectricUi.small_font()
	var head_left: float = _left_at(PASSIVES_TOP)
	if _loadout_head != "":
		var head: Array = ChoiceCard.one_line(small, _loadout_head, 20, 13, right - head_left, 0.5)
		ElectricUi.write(_texts, Vector2(head_left, LOADOUT_HEAD_TOP), head[0], head[1], Color(white, 0.85), 0.0, 0.5)
	if not _class_tiles.is_empty():
		ElectricUi.write(_texts, Vector2(_left_at(CLASSES_TOP), CLASSES_HEAD_TOP), "La classe del domatore", 19, Color(white, 0.85), 0.0, 1.0)
		# Le righe della classe sotto il mouse, o di quella scelta.
		var shown: int = _hover_class if _hover_class != -1 else _class
		if shown >= 0 and shown < roster.classes.size():
			for row: Array in _class_rows(shown):
				ElectricUi.write(_texts, row[2], row[0], row[1], Color(white, 0.82), 0.0, 0.5)
	var bottom_left: float = _left_at(_texts.size.y)
	var status: Array = ChoiceCard.one_line(small, _status_text, 21, 13, _start.position.x - 24.0 - bottom_left, 0.5)
	ElectricUi.write(_texts, Vector2(_start.position.x - 24.0, START_TOP + 56.0), status[0], status[1], GOLD, 1.0, 0.5)
	var help: Array = ChoiceCard.one_line(small, HELP_TEXT, 15, 11, right - bottom_left, 0.5)
	ElectricUi.write(_texts, Vector2(right, _texts.size.y - 8.0), help[0], help[1], Color(white, 0.5), 1.0, 0.5)


# Quanti mostri porta la classe k e, se cambia, quanto danno fanno.
func _team_text(k: int) -> String:
	var text: String = "%d mostri" % roster.field_size(k)
	var damage: float = roster.classes[k].monster_damage_multiplier
	if is_equal_approx(damage, 1.0):
		return text
	return "%s, danno ×%s" % [text, String.num(damage, 2).replace(".", ",")]
