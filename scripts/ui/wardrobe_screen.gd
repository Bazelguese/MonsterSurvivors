class_name WardrobeScreen
extends Control
## Il guardaroba del domatore, aperto dalla scelta della squadra: tiene cosa indossa, tasti e mouse, e riempie
## WardrobeBoard che disegna. Si cambia tutto insieme o un pezzo per volta (W / S), il set con A / D; il mouse su
## un ritratto lo fa provare, il clic lo mette. Dietro c'è la sartoria (WardrobeStage), che inquadra il pezzo che
## si sceglie. I tasti glieli passa la schermata della squadra (take).
## Gira a tempo reale.

signal look_changed(look: TamerLook)
signal closed
signal choice_changed(added: bool)

const KEYS_AT: Vector2 = Vector2(1890.0, 984.0)
const KEYS_GAP: float = 8.0
const MIXED: String = "Mescolato"

var _wardrobe: TamerWardrobeData
var _class: ClassData
var _look: TamerLook = TamerLook.new()
## Quello che si sta provando col mouse (null = niente), e su quale set sta il mouse.
var _tried: TamerLook
var _hover: int = -1
## I set della fila; il primo è null, gli abiti della classe.
var _choices: Array[TamerSetData] = [null]
## La lama: 0 = tutto, poi un pezzo.
var _row: int = 0
var _cursor: int = 0

var _board: WardrobeBoard = WardrobeBoard.new()
var _stage: WardrobeStage = WardrobeStage.new()
var _random: ChoiceKey = ChoiceKey.new()
var _done: ChoiceKey = ChoiceKey.new()


func setup(wardrobe: TamerWardrobeData) -> void:
	_wardrobe = wardrobe
	for one: TamerSetData in wardrobe.sets:
		if not one.of_class:
			_choices.append(one)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


func _ready() -> void:
	add_child(_stage)
	add_child(_board)
	_board.pointed.connect(_try)
	_board.picked.connect(_pick)
	_board.row_picked.connect(_pick_row)
	_board.came_out.connect(func(on: bool) -> void:
		_random.visible = on
		_done.visible = on)
	_board.mouse_exited.connect(_try.bind(-1))
	_random.setup("N", "a caso")
	_random.pressed.connect(_shuffle)
	_done.setup("Invio", "va bene così")
	_done.pressed.connect(close)
	for key: ChoiceKey in [_random, _done] as Array[ChoiceKey]:
		add_child(key)
		key.mouse_entered.connect(_try.bind(-1))
	_random.position = Vector2(KEYS_AT.x - _done.size.x - KEYS_GAP - _random.size.x, KEYS_AT.y)
	_done.position = Vector2(KEYS_AT.x - _done.size.x, KEYS_AT.y)


## Si apre con quello che indossa adesso, sopra gli abiti di questa classe.
func open(look: TamerLook, tamer_class: ClassData) -> void:
	_look = look.copy()
	_class = tamer_class
	_tried = null
	_hover = -1
	_row = 0
	visible = true
	_find_cursor()
	_stage.open(_row)
	_board.wait_for(_stage.words_after())
	_refresh(true)


## Il guardaroba è a un passo: comincia a leggere la via.
func prepare() -> void:
	_stage.prepare()


## La partita comincia: non serve più.
func forget() -> void:
	_stage.forget()


func close() -> void:
	if not visible:
		return
	visible = false
	_stage.stop()
	closed.emit()


func is_open() -> bool:
	return visible


## Un tasto, dalla schermata della squadra.
func take(event: InputEvent) -> void:
	if event.is_pressed():
		_board.hurry()
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"open_wardrobe") or (event.is_action_pressed(&"ui_accept") and not event.is_action_pressed(&"focus")):
		close()
	elif event.is_action_pressed(&"wardrobe_random"):
		_shuffle()
	elif event.is_action_pressed(&"move_up", true) or event.is_action_pressed(&"ui_up", true):
		_pick_row(posmod(_row - 1, WardrobeBoard.ROWS.size()))
	elif event.is_action_pressed(&"move_down", true) or event.is_action_pressed(&"ui_down", true):
		_pick_row(posmod(_row + 1, WardrobeBoard.ROWS.size()))
	elif event.is_action_pressed(&"move_left", true) or event.is_action_pressed(&"ui_left", true):
		_pick(posmod(_cursor - 1, _choices.size()))
	elif event.is_action_pressed(&"move_right", true) or event.is_action_pressed(&"ui_right", true):
		_pick(posmod(_cursor + 1, _choices.size()))


## Per le prove.
func look() -> TamerLook:
	return _look


func board() -> WardrobeBoard:
	return _board


func stage() -> WardrobeStage:
	return _stage


func keys() -> Array[ChoiceKey]:
	return [_random, _done]


func choices() -> Array[TamerSetData]:
	return _choices


func _pick_row(row: int) -> void:
	_row = row
	_tried = null
	_stage.look_at_row(row)
	choice_changed.emit(true)
	_find_cursor()
	_refresh()


func _pick(index: int) -> void:
	_cursor = index
	_tried = null
	_look = _with(index)
	choice_changed.emit(true)
	look_changed.emit(_look)
	_refresh()


func _shuffle() -> void:
	var mixed: TamerLook = _look.copy()
	# Sempre mescolato davvero: un set intero si sceglie già dalla fila.
	while mixed.is_same(_look) or mixed.is_whole():
		for slot: int in mixed.sets.size():
			mixed.put(slot, _choices.pick_random())
	_look = mixed
	_tried = null
	choice_changed.emit(true)
	look_changed.emit(_look)
	_find_cursor()
	_refresh()


# Il mouse su un ritratto: si vede addosso finché ci resta (-1 = su nessuno).
func _try(index: int) -> void:
	if index == _hover:
		return
	_hover = index
	_tried = _with(index) if index >= 0 else null
	_refresh()


# Quello che indosserebbe scegliendo questo set.
func _with(index: int) -> TamerLook:
	var out: TamerLook = _look.copy()
	if _row == 0:
		out.put_all(_choices[index])
	else:
		out.put(_row - 1, _choices[index])
	return out


# Il cursore parte da quello che c'è addosso.
func _find_cursor() -> void:
	_cursor = _choices.find(_look.sets[maxi(_row - 1, 0)])


func _own() -> TamerSetData:
	return _class.tamer_set if _class != null else _wardrobe.sets[0]


func _named(one: TamerSetData) -> String:
	return one.title if one != null else "Di classe"


func _refresh(restart: bool = false) -> void:
	var worn: TamerLook = _tried if _tried != null else _look
	var index: int = _hover if _tried != null else _cursor
	var shown: WardrobeBoard.Look = WardrobeBoard.Look.new()
	for one: TamerSetData in _choices:
		var dressed: TamerSetData = one if one != null else _own()
		shown.faces.append(dressed.face)
		shown.tones.append(Enamel.tinted(dressed.color))
	shown.role = _class.display_name if _class != null else ""
	shown.row = _row
	shown.names[0] = _named(worn.sets[0]) if worn.is_whole() else MIXED
	shown.from[0] = _choices.find(worn.sets[0]) if worn.is_whole() else -1
	for slot: int in worn.sets.size():
		shown.names[slot + 1] = _named(worn.sets[slot])
		shown.from[slot + 1] = _choices.find(worn.sets[slot])
	shown.phrase = (_choices[index] if _choices[index] != null else _own()).phrase
	_stage.dress(worn, _class, shown.tones[index])
	_board.fill(shown, index, restart)
