class_name WardrobeScreen
extends Control
## Il guardaroba del domatore, aperto dalla scelta della squadra: tiene cosa indossa, tasti e mouse, e riempie
## WardrobeBoard che disegna. Si cambia tutto insieme (i set interi) o un posto per volta (W / S), quale con A / D;
## il mouse su un ritratto lo fa provare, il clic lo mette. In ogni posto si può mettere il pezzo di qualunque set,
## anche quelli delle altre classi. Dietro c'è la sartoria (WardrobeStage), che inquadra il posto che si sceglie. I
## tasti glieli passa la schermata della squadra (take).
## Gira a tempo reale.

signal look_changed(look: TamerLook)
signal closed
signal choice_changed(added: bool)

const KEYS_AT: Vector2 = Vector2(1890.0, 984.0)
const KEYS_GAP: float = 8.0
const MIXED: String = "Mescolato"
const MIXED_PHRASE: String = "Un pezzo di qua, un pezzo di là: così non lo porta nessun altro."

var _wardrobe: GearWardrobeData
var _class: ClassData
var _look: TamerLook = TamerLook.new()
## Quello che si sta provando col mouse (null = niente), e su quale ritratto sta il mouse.
var _tried: TamerLook
var _hover: int = -1
## La fila: su "tutto" i set interi (il primo è null, gli abiti della classe), se no quelli che in quel posto hanno
## un pezzo loro, col proprio per primo.
var _choices: Array[GearSetData] = [null]
## La lama: 0 = tutto, poi un posto (GearPieceData.Slot + 1).
var _row: int = 0
var _cursor: int = 0
## I pezzi da leggere prima che servano, uno per fotogramma.
var _unread: Array[GearPieceData] = []

var _board: WardrobeBoard = WardrobeBoard.new()
var _stage: WardrobeStage = WardrobeStage.new()
var _random: ChoiceKey = ChoiceKey.new()
var _done: ChoiceKey = ChoiceKey.new()


func setup(wardrobe: GearWardrobeData) -> void:
	_wardrobe = wardrobe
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


## Si apre con quello che indossa adesso, sopra gli abiti di questa classe. from = da dove guardava la telecamera di
## prima, se era già nella sartoria: la ripresa continua da lì.
func open(look: TamerLook, tamer_class: ClassData, from: LakeShot = null) -> void:
	_look = look.copy()
	_class = tamer_class
	_tried = null
	_hover = -1
	_row = 0
	visible = true
	_choices = choices_of(_row)
	_find_cursor()
	_stage.open(_row, from)
	_board.wait_for(_stage.words_after())
	_refresh(true)


func _process(_delta: float) -> void:
	if not _unread.is_empty():
		GearOutfit.prepare(_unread.pop_back())


## Il guardaroba è a un passo: comincia a leggere la via e i pezzi.
func prepare() -> void:
	_stage.prepare()
	_unread = _wardrobe.pieces.duplicate()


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


func choices() -> Array[GearSetData]:
	return _choices


## Cosa si può mettere da questa lama.
func choices_of(row: int) -> Array[GearSetData]:
	if row == 0:
		return ([null] as Array[GearSetData]) + _wardrobe.own_sets()
	var mine: StringName = _own().families[row - 1]
	var out: Array[GearSetData] = _wardrobe.sets.filter(func(one: GearSetData) -> bool: return one.has_own(row - 1) and one.id != mine)
	out.push_front(_wardrobe.set_of(mine))
	return out


func _pick_row(row: int) -> void:
	_row = row
	_tried = null
	_stage.look_at_row(row)
	_choices = choices_of(row)
	_hover = -1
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
		for slot: int in mixed.families.size():
			_put(mixed, slot, choices_of(slot + 1).pick_random())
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


# Un pezzo in un posto. Se è quello che la classe porta di suo resta "di classe", e cambia con lei.
func _put(worn: TamerLook, slot: int, from: GearSetData) -> void:
	worn.put(slot, from.id if from.id != _own().families[slot] else &"")


# Quello che indosserebbe scegliendo questo.
func _with(index: int) -> TamerLook:
	var out: TamerLook = _look.copy()
	if _row == 0:
		out.put_all(_choices[index])
	else:
		_put(out, _row - 1, _choices[index])
	return out


# Il cursore parte da quello che c'è addosso.
func _find_cursor() -> void:
	_cursor = maxi(_choices.find(_whole(_look) if _row == 0 else _set_at(_look, _row - 1)), 0)


func _own() -> GearSetData:
	return TamerLook.own_of(_class, _wardrobe)


# Il set che ha addosso intero; null anche se sono gli abiti della classe, o se è mescolato.
func _whole(worn: TamerLook) -> GearSetData:
	return _wardrobe.set_of(worn.families[0]) if worn.is_whole() else null


# Di che set è il pezzo che ha in quel posto.
func _set_at(worn: TamerLook, slot: int) -> GearSetData:
	return _wardrobe.set_of(worn.family_at(slot, _class, _wardrobe))


func _refresh(restart: bool = false) -> void:
	var worn: TamerLook = _tried if _tried != null else _look
	var index: int = _hover if _tried != null else _cursor
	var slot: int = _row - 1
	var shown: WardrobeBoard.Look = WardrobeBoard.Look.new()
	shown.row = _row
	shown.role = _class.display_name if _class != null else ""
	shown.is_piece = _row > 0
	shown.is_mixed = not worn.is_whole()
	for one: GearSetData in _choices:
		var dressed: GearSetData = one if one != null else _own()
		shown.faces.append(dressed.pictures[slot] if _row > 0 else dressed.face)
		shown.tones.append(Enamel.tinted(dressed.color))
		shown.given.append(_set_at(worn, slot) == one if _row > 0 else worn.families.has(one.id if one != null else &""))
	var whole: GearSetData = _whole(worn)
	shown.names.append(MIXED if shown.is_mixed else whole.title if whole != null else "Di classe")
	shown.row_tones.append(shown.tones[index] if _row == 0 else Enamel.tinted((whole if whole != null else _own()).color))
	for k: int in worn.families.size():
		var here: GearSetData = _set_at(worn, k)
		shown.names.append(here.names[k])
		shown.row_tones.append(Enamel.tinted(here.color))
	var looked: GearSetData = _choices[index] if _choices[index] != null else _own()
	shown.phrase = looked.phrases[slot] if _row > 0 else looked.phrase
	if _row == 0 and shown.is_mixed:
		shown.phrase = MIXED_PHRASE
	_stage.dress(worn, _class, shown.tones[index])
	_board.fill(shown, index, restart)
