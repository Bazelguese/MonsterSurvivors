class_name SquadSelect
extends CanvasLayer
## Schermata di scelta della squadra, prima della run: una carta per ogni
## mostro del roster, se ne scelgono tanti quanti ne porta la classe del
## domatore (senza classe scelta, quanti ne dice il roster). Passando a una
## classe che ne porta meno restano fuori gli ultimi scelti.
## Finché è aperta ferma tutti i tasti del gioco.
##
## Sotto le carte, per ogni mostro scelto, le 2 passive del suo stadio 1: una
## è già scelta (la prima, o quella dell'ultima volta), clic per cambiarla.
## Sotto le passive le sue mosse (piano delle mosse, M5): le firme dello stadio
## 1 col rombo ◆ (ci sono da sole, non si tolgono) e il gruppo d'inizio, da cui
## se ne scelgono 2 (squad.tres, start_move_count). Già scelte le prime 2, o
## quelle dell'ultima volta. Clic su una mossa per prenderla o lasciarla; da
## tastiera A e D scelgono il mostro, Q, E, R, F la prima, seconda, terza e
## quarta mossa (come nella lista del Focus).
##
## Ricorda la scelta tra una run e l'altra: R ricomincia con la stessa
## squadra, la stessa classe, le stesse passive e le stesse mosse, C riporta qui.
## Dal 2026-12-19 in veste Elettrico (passo U3): carte e pulsanti inclinati del
## colore dell'elemento, accesi quando sono scelti, scritte della veste.

## La classe del domatore è stata scelta. Parte subito prima di squad_chosen.
signal class_chosen(tamer_class: ClassData)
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
## Misure pensate per lo schermo di riferimento (1920x1080): 8 carte in fila
## con lo spazio fra l'una e l'altra stanno in 1840 px.
const CARD_SIZE: Vector2 = Vector2(218.0, 300.0)
## Una passiva da scegliere, una mossa da scegliere (2 per riga sotto le
## passive), e l'altezza della fila di passive e mosse (resta la stessa anche
## quando è vuota, così la schermata non salta).
const PASSIVE_SIZE: Vector2 = Vector2(290.0, 92.0)
const MOVE_SIZE: Vector2 = Vector2(290.0, 66.0)
## La frase "Nel duello: ..." della mossa guardata.
const DUEL_TEXT_COLOR: Color = Color(1.0, 0.86, 0.45)
const LOADOUT_ROW_HEIGHT: float = 304.0
## Quanto può essere larga tutta la fila, e lo spazio fra due mostri e fra due
## pulsanti: con 4 mostri i pulsanti si stringono quanto serve per starci.
const LOADOUT_ROW_WIDTH: float = 1840.0
const LOADOUT_GAP: float = 24.0
const LOADOUT_BUTTON_GAP: float = 8.0
## Le descrizioni nei pulsanti stretti: righe più vicine (pixel), lettere più piccole.
const NARROW_LINE_SPACING: int = -5
const NARROW_FONT_SIZE: int = 11
## Lo sprite dello stadio 1 sulla carta.
const SPRITE_SIZE: Vector2 = Vector2(80.0, 80.0)
const CLASS_CARD_SIZE: Vector2 = Vector2(590.0, 102.0)
## I tasti delle classi, nell'ordine delle classi del roster (azioni class_1-3).
const CLASS_KEYS: PackedStringArray = ["Z", "X", "C"]
## I tasti delle mosse del gruppo d'inizio (azioni focus_technique_1-4).
const MOVE_KEYS: PackedStringArray = ["Q", "E", "R", "F"]
## Il colore del mostro su cui agiscono A, D e Q, E, R, F.
const CURRENT_COLOR: Color = Color(1.0, 0.85, 0.4)
const SELECTED_TINT: Color = Color(1.0, 1.0, 1.0)
const IDLE_TINT: Color = Color(0.82, 0.82, 0.86)
## Veste Elettrico: il colore del pulsante per iniziare e delle carte delle classi.
const START_COLOR: Color = Color(0.3, 0.9, 0.5)
const CLASS_COLOR: Color = Color(1.0, 0.78, 0.25)
const PASSIVE_COLOR: Color = Color(0.6, 0.45, 1.0)
const BOSS_DUEL_COLOR: Color = Color(0.9, 0.35, 0.6)
const LINKED_DEMO_COLOR: Color = Color(1.0, 0.8, 0.25)

@export var roster: RosterData
## I posti delle mosse: quante mosse ha un mostro e quante se ne scelgono dal
## gruppo d'inizio (move_slots, start_move_count).
@export var squad_config: SquadConfig
## La scena del duello col boss, che si apre da qui col pulsante o col tasto B
## (per provarlo: non è ancora la fine della partita). Vuoto = niente pulsante.
@export_file("*.tscn") var boss_duel_scene: String = ""
## La demo dei colpi legati nel Focus (prova del 2026-12-22), che si apre da qui
## col pulsante o col tasto G. Vuoto = niente pulsante.
@export_file("*.tscn") var linked_demo_scene: String = ""

@onready var _screen: Control = %Screen
@onready var _title: Label = %Title
@onready var _cards: HBoxContainer = %Cards
@onready var _loadouts: HBoxContainer = %Passives
@onready var _classes: HBoxContainer = %Classes
@onready var _status: Label = %Status
var _duel_line: Label
@onready var _start: Button = %Start
@onready var _boss_duel: Button = %BossDuel
@onready var _linked_demo: Button = %LinkedDemo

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

var _buttons: Array[Button] = []
var _marks: Array[Label] = []
var _class_buttons: Array[Button] = []
var _open: bool = false
# Il mostro (indice nel roster) su cui agiscono A, D e Q, E, R, F; -1 = nessuno.
var _current: int = -1
# I mostri scelti, dal primo scelto all'ultimo (indici nel roster).
var _pick_order: PackedInt32Array = PackedInt32Array()
# La larghezza dei pulsanti di passive e mosse, secondo quanti mostri si scelgono.
var _loadout_button_width: float = PASSIVE_SIZE.x


func _ready() -> void:
	_screen.theme = ElectricUi.theme()
	ElectricUi.dress_label(_title, 56, ElectricUi.style().white, true)
	ElectricUi.dress_label(_status, 28, ElectricUi.style().white, true)
	# Sopra lo stato: cosa fa nel duello la mossa guardata (col mouse) o scelta.
	_duel_line = _label("Passa il mouse su una mossa, o sceglila: qui leggi cosa fa nel duello col boss.", 20, DUEL_TEXT_COLOR)
	_status.get_parent().add_child(_duel_line)
	_status.get_parent().move_child(_duel_line, _status.get_index())
	ElectricUi.dress_button(_start, START_COLOR, false, 0.3)
	_start.add_theme_font_size_override(&"font_size", 34)
	_build_cards()
	_build_classes()
	_loadouts.custom_minimum_size = Vector2(0.0, LOADOUT_ROW_HEIGHT)
	_start.pressed.connect(_confirm)
	ElectricUi.dress_button(_boss_duel, BOSS_DUEL_COLOR, false, 0.3)
	_boss_duel.visible = not boss_duel_scene.is_empty()
	_boss_duel.pressed.connect(_open_boss_duel)
	ElectricUi.dress_button(_linked_demo, LINKED_DEMO_COLOR, false, 0.3)
	_linked_demo.visible = not linked_demo_scene.is_empty()
	_linked_demo.pressed.connect(_open_linked_demo)
	var class_known: bool = roster.classes.is_empty() or (_remembered_class >= 0 and _remembered_class < roster.classes.size())
	if class_known and _remembered.size() == roster.field_size(_remembered_class) and not _ask_again:
		# Run ricominciata con R: stessa squadra, niente schermata. Si aspetta
		# un attimo, così tutti i sistemi della scena sono pronti a sentirlo.
		_screen.visible = false
		_emit_choice.call_deferred(_remembered, _remembered_class)
		return
	_open = true
	_screen.visible = true
	for index: int in _remembered:
		if index < _buttons.size():
			_buttons[index].set_pressed_no_signal(true)
	if _remembered_class >= 0 and _remembered_class < _class_buttons.size():
		_class_buttons[_remembered_class].set_pressed_no_signal(true)
	var picked: PackedInt32Array = _selected()
	_current = picked[0] if not picked.is_empty() else -1
	_refresh()


func _input(event: InputEvent) -> void:
	if not _open or not event is InputEventKey:
		return
	# Tasti 1-8: scegli o togli un mostro. Z, X, C: la classe. A, D: il
	# mostro di cui si scelgono le mosse; Q, E, R, F: le sue mosse. Invio: parti.
	for k: int in _buttons.size():
		if event.is_action_pressed(_pick_action(k)):
			_toggle(k)
	for k: int in _class_buttons.size():
		if event.is_action_pressed(StringName("class_%d" % (k + 1))):
			_pick_class(k)
	if event.is_action_pressed(&"wheel_previous"):
		_step_current(-1)
	elif event.is_action_pressed(&"wheel_next"):
		_step_current(1)
	for k: int in MOVE_KEYS.size():
		if event.is_action_pressed(StringName("focus_technique_%d" % (k + 1))) and _current != -1:
			_toggle_move(_current, k)
	if event.is_action_pressed(&"ui_accept") and not event.is_action_pressed(&"focus"):
		_confirm()
	if event.is_action_pressed(&"open_boss_duel"):
		# Si cambia scena: questa schermata non c'è più, quindi si esce subito.
		get_viewport().set_input_as_handled()
		_open_boss_duel()
		return
	if event.is_action_pressed(&"open_linked_demo") and not linked_demo_scene.is_empty():
		get_viewport().set_input_as_handled()
		_open_linked_demo()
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
	get_tree().change_scene_to_file(boss_duel_scene)


# Apre la demo dei colpi legati: parte subito con la squadra scelta, o con i
# primi mostri se la scelta non è completa. Senza classe, quella che porta i
# mostri di sempre (roster.squad_size).
func _open_linked_demo() -> void:
	if linked_demo_scene.is_empty():
		return
	var picked_class: int = _selected_class()
	for k: int in roster.classes.size():
		if picked_class == -1 and roster.field_size(k) == roster.squad_size:
			picked_class = k
	var picked: PackedInt32Array = _selected()
	if picked.size() != roster.field_size(picked_class) or not _missing_moves(picked).is_empty():
		picked = PackedInt32Array(range(roster.field_size(picked_class)))
		for index: int in picked:
			_remembered_moves.erase(index)
	_remembered = picked
	_remembered_class = picked_class
	_ask_again = false
	_open = false
	get_tree().change_scene_to_file(linked_demo_scene)


## Al prossimo avvio della partita si torna a questa schermata (per la demo).
static func ask_again() -> void:
	_ask_again = true


# L'azione del tasto che sceglie il mostro k: i tasti da 1 a 8 (pick_1-8).
func _pick_action(k: int) -> StringName:
	return StringName("pick_%d" % (k + 1))


func _toggle(index: int) -> void:
	var button: Button = _buttons[index]
	if not button.button_pressed and _selected().size() >= _field_size():
		choice_refused.emit()
		return  # squadra già piena: prima se ne toglie uno
	button.set_pressed_no_signal(not button.button_pressed)
	choice_changed.emit(button.button_pressed)
	if button.button_pressed:
		_current = index
	_refresh()


func _on_card_toggled(pressed: bool, index: int) -> void:
	if pressed and _selected().size() > _field_size():
		_buttons[index].set_pressed_no_signal(false)
		choice_refused.emit()
	else:
		choice_changed.emit(pressed)
		if pressed:
			_current = index
	_refresh()


# A e D: il mostro scelto prima o dopo (nell'ordine del roster), in giro.
func _step_current(step: int) -> void:
	var picked: PackedInt32Array = _selected()
	if picked.is_empty():
		return
	var at: int = picked.find(_current)
	at = 0 if at == -1 else posmod(at + step, picked.size())
	_current = picked[at]
	_refresh()


# Una classe sola alla volta.
func _pick_class(index: int) -> void:
	choice_changed.emit(true)
	for k: int in _class_buttons.size():
		_class_buttons[k].set_pressed_no_signal(k == index)
	# Una classe con meno posti: gli ultimi scelti restano fuori.
	for n: int in range(_field_size(), _pick_order.size()):
		_buttons[_pick_order[n]].set_pressed_no_signal(false)
	_refresh()


# Quanti mostri si scelgono adesso, con la classe accesa.
func _field_size() -> int:
	return roster.field_size(_selected_class())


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
	for k: int in _class_buttons.size():
		if _class_buttons[k].button_pressed:
			return k
	return -1


func _selected() -> PackedInt32Array:
	var picked: PackedInt32Array = PackedInt32Array()
	for k: int in _buttons.size():
		if _buttons[k].button_pressed:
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
		class_chosen.emit(roster.classes[picked_class])
	var chosen: Array[MonsterData] = []
	var passives: Array[PassiveData] = []
	var moves: Array = []
	for index: int in picked:
		chosen.append(roster.monsters[index])
		passives.append(_picked_passive(index))
		moves.append(moves_for(index))
	start_moves_chosen.emit(moves)
	passives_chosen.emit(passives)
	squad_chosen.emit(chosen)


## Il mostro (indice nel roster) di cui A, D e Q, E, R, F scelgono le mosse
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


# Clic, o Q, E, R, F: prende o lascia la mossa choice del gruppo d'inizio del
# mostro index. Se ne ha già tante quante se ne scelgono, prima se ne lascia una.
func _toggle_move(index: int, choice: int, from_click: bool = false) -> void:
	if choice >= roster.monsters[index].start_move_choices().size():
		return
	_current = index
	_show_duel_line(roster.monsters[index].start_move_choices()[choice])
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
		# Dopo: il pulsante cliccato sta ancora mandando il suo segnale.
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
	# Dopo: il pulsante cliccato sta ancora mandando il suo segnale.
	_refresh.call_deferred()


func _refresh() -> void:
	var picked: int = _selected().size()
	var size: int = _field_size()
	_title.text = "Scegli %d mostri%s" % [size, "" if roster.classes.is_empty() else " e una classe"]
	for k: int in _buttons.size():
		var chosen: bool = _buttons[k].button_pressed
		_marks[k].text = "IN SQUADRA" if chosen else ""
		_buttons[k].modulate = SELECTED_TINT if chosen else IDLE_TINT
	for button: Button in _class_buttons:
		button.modulate = SELECTED_TINT if button.button_pressed else IDLE_TINT
	var chosen: PackedInt32Array = _selected()
	_note_picks(chosen)
	if not chosen.has(_current):
		_current = chosen[chosen.size() - 1] if not chosen.is_empty() else -1
	_build_loadouts()
	var class_ok: bool = roster.classes.is_empty() or _selected_class() != -1
	var missing: PackedStringArray = _missing_moves(chosen)
	var ready_to_go: bool = picked == size and class_ok and missing.is_empty()
	_start.disabled = not ready_to_go
	if ready_to_go:
		_status.text = "Tutto pronto. Premi Invio o il pulsante per iniziare."
	elif picked == size and not missing.is_empty():
		_status.text = "Scegli le mosse di %s." % ", ".join(missing)
	elif picked == size:
		_status.text = "Squadra pronta. Scegli la classe del domatore."
	else:
		_status.text = "Mostri scelti: %d di %d%s" % [picked, size, "" if class_ok else "  ·  manca la classe"]


# Una carta per mostro, con quello che ha allo stadio 1: nome, sprite,
# elementi (una fascia colorata per elemento), ruolo, zona e tecniche.
func _build_cards() -> void:
	for k: int in roster.monsters.size():
		var data: MonsterData = roster.monsters[k]
		var button: Button = Button.new()
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = CARD_SIZE
		ElectricUi.dress_button(button, data.primary_type.color, false, 0.04)
		button.toggled.connect(_on_card_toggled.bind(k))
		var box: VBoxContainer = VBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
		box.add_theme_constant_override(&"separation", 2)
		button.add_child(box)
		# Una fascia per elemento: la prima, più alta, è quella dell'attacco base.
		var elements: Array[TypeData] = data.elements()
		var element_names: PackedStringArray = PackedStringArray()
		for e: int in elements.size():
			box.add_child(_stripe(elements[e].color, 14.0 if e == 0 else 6.0))
			element_names.append(elements[e].display_name)
		var sprite: Texture2D = data.sprite_at(0)
		if sprite != null:
			box.add_child(_portrait(sprite))
		var name_label: Label = _label("%d  %s" % [k + 1, data.name_at(0).to_upper()], 30, Color.WHITE)
		ElectricUi.dress_label(name_label, 30, ElectricUi.style().white, true)
		box.add_child(name_label)
		box.add_child(_label(" / ".join(element_names).to_upper(), 18, ElectricUi.vivid(data.primary_type.color).lightened(0.5)))
		box.add_child(_label(data.role, 15, Color(1.0, 1.0, 1.0, 0.85)))
		box.add_child(_label("Zona: %s" % ZONE_NAMES[data.zone], 15, Color(1.0, 1.0, 1.0, 0.85)))
		# Le firme dello stadio 1 (fisse, col rombo): le mosse d'inizio si
		# scelgono sotto, quando il mostro è in squadra.
		for technique: TechniqueData in data.signature_moves_at(0):
			box.add_child(_label("◆ %s" % technique.display_name, 17, ElectricUi.vivid(technique.element_in(data, 0).color).lightened(0.5)))
		var spacer: Control = Control.new()
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(spacer)
		var mark: Label = _label("", 18, Color(0.55, 1.0, 0.6))
		box.add_child(mark)
		_cards.add_child(button)
		_buttons.append(button)
		_marks.append(mark)


# La fila sotto le carte: per ogni mostro scelto, nell'ordine del roster, il
# suo nome, le sue 2 passive (nome e frase; quella scelta è accesa), le firme
# dello stadio 1 col rombo e le mosse del gruppo d'inizio (nome, elemento e una
# riga di descrizione; quelle scelte sono accese).
func _build_loadouts() -> void:
	_loadout_button_width = PASSIVE_SIZE.x
	var columns: int = _selected().size()
	if columns > 0:
		var column_width: float = (LOADOUT_ROW_WIDTH - LOADOUT_GAP * (columns - 1)) / columns
		_loadout_button_width = minf(PASSIVE_SIZE.x, floorf((column_width - LOADOUT_BUTTON_GAP) * 0.5))
	for child: Node in _loadouts.get_children():
		_loadouts.remove_child(child)
		child.queue_free()
	var picked: PackedInt32Array = _selected()
	if picked.is_empty():
		var hint: Label = _label("Qui, per ogni mostro scelto, sceglierai la sua passiva (un effetto sempre acceso) e le sue mosse d'inizio.", 20, Color(1.0, 1.0, 1.0, 0.5))
		hint.autowrap_mode = TextServer.AUTOWRAP_OFF
		hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_loadouts.add_child(hint)
		return
	for index: int in picked:
		var data: MonsterData = roster.monsters[index]
		var is_current: bool = index == _current
		var column: VBoxContainer = VBoxContainer.new()
		column.name = "Loadout%d" % index
		column.add_theme_constant_override(&"separation", 4)
		var title: String = ("▶ %s ◀" if is_current else "%s") % data.name_at(0)
		var column_title: Label = _label(title.to_upper(), 28, CURRENT_COLOR if is_current else ElectricUi.vivid(data.primary_type.color).lightened(0.4))
		ElectricUi.dress_label(column_title, 28, CURRENT_COLOR if is_current else ElectricUi.vivid(data.primary_type.color).lightened(0.4), true)
		column.add_child(column_title)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 8)
		column.add_child(row)
		var options: Array[PassiveData] = data.passives_at(0)
		var current: int = clampi(_remembered_passives.get(index, 0), 0, maxi(options.size() - 1, 0))
		for choice: int in options.size():
			row.add_child(_passive_button(options[choice], choice == current, index, choice))
		# Le firme: ci sono da sole e non si tolgono, quindi non sono pulsanti.
		var signatures: PackedStringArray = PackedStringArray()
		for technique: TechniqueData in data.signature_moves_at(0):
			signatures.append("◆ %s" % technique.display_name)
		var count: int = _move_count(index)
		var head: String = "Mosse: scegline %d" % count
		if not signatures.is_empty():
			head = "Mosse: %s, più %d da scegliere" % ["  ".join(signatures), count]
		var head_label: Label = _label(head, 16, Color(1.0, 1.0, 1.0, 0.75))
		head_label.name = "MovesHead"
		column.add_child(head_label)
		var grid: GridContainer = GridContainer.new()
		grid.name = "Moves"
		grid.columns = 2
		grid.add_theme_constant_override(&"h_separation", 8)
		grid.add_theme_constant_override(&"v_separation", 6)
		column.add_child(grid)
		var chosen_moves: PackedInt32Array = _picked_moves(index)
		var choices: Array[TechniqueData] = data.start_move_choices()
		for choice: int in choices.size():
			var key: String = MOVE_KEYS[choice] if is_current and choice < MOVE_KEYS.size() else ""
			grid.add_child(_move_button(choices[choice], data, chosen_moves.has(choice), key, index, choice))
		_loadouts.add_child(column)


# Una mossa del gruppo d'inizio: nome ed elemento (col tasto, se il mostro è
# quello di A e D) e la riga che la descrive, come nella lista del Focus.
func _move_button(technique: TechniqueData, data: MonsterData, chosen: bool, key: String, index: int, choice: int) -> Button:
	var button: Button = Button.new()
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(_loadout_button_width, MOVE_SIZE.y)
	ElectricUi.dress_button(button, technique.element_in(data, 0).color, false, 0.12)
	button.set_pressed_no_signal(chosen)
	button.modulate = SELECTED_TINT if chosen else IDLE_TINT
	button.pressed.connect(_toggle_move.bind(index, choice, true))
	var box: VBoxContainer = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	box.add_theme_constant_override(&"separation", 0)
	button.add_child(box)
	var element: TypeData = technique.element_in(data, 0)
	# Nei pulsanti stretti l'elemento lo dice solo il colore: così il nome sta su una riga.
	var narrow: bool = _loadout_button_width < PASSIVE_SIZE.x
	var title: String = technique.display_name if narrow else "%s  ·  %s" % [technique.display_name, element.display_name]
	if key != "":
		title = "[%s]  %s" % [key, title]
	if chosen:
		title = "✓ " + title
	box.add_child(_label(title, 16 if narrow else 17, Color(0.55, 1.0, 0.6) if chosen else ElectricUi.style().white))
	var text: Label = _label(TechniqueInfo.describe(technique, element), 12, Color(1.0, 1.0, 1.0, 0.85))
	text.custom_minimum_size = Vector2(_loadout_button_width - 12.0, 0.0)
	_tighten(text)
	box.add_child(text)
	button.mouse_entered.connect(_show_duel_line.bind(technique))
	return button


# Nei pulsanti stretti le descrizioni vanno su più righe: si avvicinano.
func _tighten(text: Label) -> void:
	if _loadout_button_width < PASSIVE_SIZE.x:
		text.add_theme_constant_override(&"line_spacing", NARROW_LINE_SPACING)
		text.add_theme_font_size_override(&"font_size", NARROW_FONT_SIZE)


func _show_duel_line(technique: TechniqueData) -> void:
	var line: String = TechniqueInfo.duel_line(technique)
	if not line.is_empty():
		_duel_line.text = "%s  ·  %s" % [technique.display_name, line]


func _passive_button(passive: PassiveData, chosen: bool, index: int, choice: int) -> Button:
	var button: Button = Button.new()
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(_loadout_button_width, PASSIVE_SIZE.y)
	ElectricUi.dress_button(button, PASSIVE_COLOR, false, 0.12)
	button.set_pressed_no_signal(chosen)
	button.modulate = SELECTED_TINT if chosen else IDLE_TINT
	button.pressed.connect(_pick_passive.bind(index, choice))
	var box: VBoxContainer = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	box.add_theme_constant_override(&"separation", 2)
	button.add_child(box)
	box.add_child(_label(passive.display_name, 20, Color(0.55, 1.0, 0.6) if chosen else Color.WHITE))
	var text: Label = _label(passive.description, 12, Color(1.0, 1.0, 1.0, 0.85))
	text.custom_minimum_size = Vector2(_loadout_button_width - 16.0, 0.0)
	_tighten(text)
	box.add_child(text)
	return button


# Una carta per classe: nome e le tre righe scritte nei suoi dati.
func _build_classes() -> void:
	for k: int in roster.classes.size():
		var data: ClassData = roster.classes[k]
		var button: Button = Button.new()
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = CLASS_CARD_SIZE
		ElectricUi.dress_button(button, CLASS_COLOR, false, 0.1)
		button.pressed.connect(_pick_class.bind(k))
		var box: VBoxContainer = VBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
		box.add_theme_constant_override(&"separation", 0)
		button.add_child(box)
		var key: String = CLASS_KEYS[k] if k < CLASS_KEYS.size() else "-"
		var class_title: Label = _label("%s  %s  ·  %s" % [key, data.display_name.to_upper(), _team_text(k)], 26, Color.WHITE)
		ElectricUi.dress_label(class_title, 26, ElectricUi.style().white, true)
		box.add_child(class_title)
		for line: String in [data.charge_text, data.bonus_text, data.all_out_text]:
			box.add_child(_label(line, 15, Color(1.0, 1.0, 1.0, 0.8)))
		_classes.add_child(button)
		_class_buttons.append(button)


# Quanti mostri porta la classe k e, se cambia, quanto danno fanno.
func _team_text(k: int) -> String:
	var text: String = "%d mostri" % roster.field_size(k)
	var damage: float = roster.classes[k].monster_damage_multiplier
	if is_equal_approx(damage, 1.0):
		return text
	return "%s, danno ×%s" % [text, String.num(damage, 2).replace(".", ",")]


func _portrait(texture: Texture2D) -> TextureRect:
	var portrait: TextureRect = TextureRect.new()
	portrait.texture = texture
	portrait.custom_minimum_size = SPRITE_SIZE
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return portrait


func _stripe(color: Color, height: float) -> ColorRect:
	var stripe: ColorRect = ColorRect.new()
	stripe.color = color
	stripe.custom_minimum_size = Vector2(0.0, height)
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return stripe


func _label(text: String, size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# I testi lunghi (ruoli, nomi delle tecniche) vanno a capo dentro la carta.
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
