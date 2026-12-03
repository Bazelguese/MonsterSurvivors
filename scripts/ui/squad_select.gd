class_name SquadSelect
extends CanvasLayer
## Schermata di scelta della squadra, prima della run: una carta per ogni
## mostro del roster, se ne scelgono tanti quanti ne chiede il roster.
## Finché è aperta ferma tutti i tasti del gioco.
##
## Ricorda la scelta tra una run e l'altra: R ricomincia con la stessa
## squadra e la stessa classe, C riporta qui.

## La classe del domatore è stata scelta. Parte subito prima di squad_chosen.
signal class_chosen(tamer_class: ClassData)
## La squadra è stata scelta: la run può partire.
signal squad_chosen(monsters: Array[MonsterData])

const ZONE_NAMES: PackedStringArray = ["Attorno", "Campo", "Perimetro"]
## Misure pensate per lo schermo di riferimento (1920x1080): 8 carte in fila
## con lo spazio fra l'una e l'altra stanno in 1840 px.
const CARD_SIZE: Vector2 = Vector2(218.0, 530.0)
## Lo sprite dello stadio 1 sulla carta.
const SPRITE_SIZE: Vector2 = Vector2(112.0, 112.0)
const CLASS_CARD_SIZE: Vector2 = Vector2(590.0, 128.0)
## I tasti delle classi, nell'ordine delle classi del roster (azioni class_1-3).
const CLASS_KEYS: PackedStringArray = ["Z", "X", "C"]
const SELECTED_TINT: Color = Color(1.0, 1.0, 1.0)
const IDLE_TINT: Color = Color(0.72, 0.72, 0.78)

@export var roster: RosterData

@onready var _screen: Control = %Screen
@onready var _title: Label = %Title
@onready var _cards: HBoxContainer = %Cards
@onready var _classes: HBoxContainer = %Classes
@onready var _status: Label = %Status
@onready var _start: Button = %Start

# Ricaricare la scena azzera tutto: la scelta fatta si tiene qui, fuori dalla scena.
static var _remembered: PackedInt32Array = PackedInt32Array()
static var _remembered_class: int = -1
static var _ask_again: bool = true

var _buttons: Array[Button] = []
var _marks: Array[Label] = []
var _class_buttons: Array[Button] = []
var _open: bool = false


func _ready() -> void:
	_title.text = "Scegli %d mostri%s" % [roster.squad_size, "" if roster.classes.is_empty() else " e una classe"]
	_build_cards()
	_build_classes()
	_start.pressed.connect(_confirm)
	var class_known: bool = roster.classes.is_empty() or (_remembered_class >= 0 and _remembered_class < roster.classes.size())
	if _remembered.size() == roster.squad_size and class_known and not _ask_again:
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
	_refresh()


func _input(event: InputEvent) -> void:
	if not _open or not event is InputEventKey:
		return
	# Tasti 1-8: scegli o togli un mostro. Z, X, C: la classe. Invio: parti.
	for k: int in _buttons.size():
		if event.is_action_pressed(_pick_action(k)):
			_toggle(k)
	for k: int in _class_buttons.size():
		if event.is_action_pressed(StringName("class_%d" % (k + 1))):
			_pick_class(k)
	if event.is_action_pressed(&"ui_accept") and not event.is_action_pressed(&"focus"):
		_confirm()
	# Mentre si sceglie, nessun tasto arriva al gioco.
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not _open and event.is_action_pressed(&"change_squad"):
		_ask_again = true
		get_tree().reload_current_scene()


# L'azione del tasto che sceglie il mostro k: i tasti 1-6 sono quelli delle
# tecniche (technique_1-6), 7 e 8 hanno le loro (squad_pick_7-8).
func _pick_action(k: int) -> StringName:
	return StringName("technique_%d" % (k + 1)) if k < 6 else StringName("squad_pick_%d" % (k + 1))


func _toggle(index: int) -> void:
	var button: Button = _buttons[index]
	if not button.button_pressed and _selected().size() >= roster.squad_size:
		return  # squadra già piena: prima se ne toglie uno
	button.set_pressed_no_signal(not button.button_pressed)
	_refresh()


func _on_card_toggled(pressed: bool, index: int) -> void:
	if pressed and _selected().size() > roster.squad_size:
		_buttons[index].set_pressed_no_signal(false)
	_refresh()


# Una classe sola alla volta.
func _pick_class(index: int) -> void:
	for k: int in _class_buttons.size():
		_class_buttons[k].set_pressed_no_signal(k == index)
	_refresh()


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
	if not _open or picked.size() != roster.squad_size or (picked_class == -1 and not roster.classes.is_empty()):
		return
	_remembered = picked
	_remembered_class = picked_class
	_ask_again = false
	_open = false
	_screen.visible = false
	_emit_choice(picked, picked_class)


# La squadra va sempre nell'ordine del roster, così i tasti delle tecniche
# non dipendono dall'ordine dei clic.
func _emit_choice(picked: PackedInt32Array, picked_class: int) -> void:
	if picked_class >= 0 and picked_class < roster.classes.size():
		class_chosen.emit(roster.classes[picked_class])
	var chosen: Array[MonsterData] = []
	for index: int in picked:
		chosen.append(roster.monsters[index])
	squad_chosen.emit(chosen)


func _refresh() -> void:
	var picked: int = _selected().size()
	for k: int in _buttons.size():
		var chosen: bool = _buttons[k].button_pressed
		_marks[k].text = "IN SQUADRA" if chosen else ""
		_buttons[k].modulate = SELECTED_TINT if chosen else IDLE_TINT
	for button: Button in _class_buttons:
		button.modulate = SELECTED_TINT if button.button_pressed else IDLE_TINT
	var class_ok: bool = roster.classes.is_empty() or _selected_class() != -1
	var ready_to_go: bool = picked == roster.squad_size and class_ok
	_start.disabled = not ready_to_go
	if ready_to_go:
		_status.text = "Tutto pronto. Premi Invio o il pulsante per iniziare."
	elif picked == roster.squad_size:
		_status.text = "Squadra pronta. Scegli la classe del domatore."
	else:
		_status.text = "Mostri scelti: %d di %d%s" % [picked, roster.squad_size, "" if class_ok else "  ·  manca la classe"]


# Una carta per mostro, con quello che ha allo stadio 1: nome, sprite,
# elementi (una fascia colorata per elemento), ruolo, zona e tecniche.
func _build_cards() -> void:
	for k: int in roster.monsters.size():
		var data: MonsterData = roster.monsters[k]
		var button: Button = Button.new()
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = CARD_SIZE
		button.toggled.connect(_on_card_toggled.bind(k))
		var box: VBoxContainer = VBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
		box.add_theme_constant_override(&"separation", 4)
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
		box.add_child(_label("[%d]" % (k + 1), 18, Color(1.0, 1.0, 1.0, 0.55)))
		box.add_child(_label(data.name_at(0), 30, Color.WHITE))
		box.add_child(_label(" / ".join(element_names), 20, data.primary_type.color.lightened(0.35)))
		box.add_child(_label("Ruolo: %s" % data.role, 17, Color(1.0, 1.0, 1.0, 0.85)))
		box.add_child(_label("Zona: %s" % ZONE_NAMES[data.zone], 17, Color(1.0, 1.0, 1.0, 0.85)))
		box.add_child(_label("Tecniche:", 16, Color(1.0, 1.0, 1.0, 0.55)))
		for technique: TechniqueData in data.techniques_at(0):
			box.add_child(_label(technique.display_name, 19, technique.type.color.lightened(0.35)))
		var spacer: Control = Control.new()
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(spacer)
		var mark: Label = _label("", 22, Color(0.55, 1.0, 0.6))
		box.add_child(mark)
		_cards.add_child(button)
		_buttons.append(button)
		_marks.append(mark)


# Una carta per classe: nome e le tre righe scritte nei suoi dati.
func _build_classes() -> void:
	for k: int in roster.classes.size():
		var data: ClassData = roster.classes[k]
		var button: Button = Button.new()
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = CLASS_CARD_SIZE
		button.pressed.connect(_pick_class.bind(k))
		var box: VBoxContainer = VBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
		box.add_theme_constant_override(&"separation", 0)
		button.add_child(box)
		var key: String = CLASS_KEYS[k] if k < CLASS_KEYS.size() else "-"
		box.add_child(_label("[%s]  %s" % [key, data.display_name], 26, Color.WHITE))
		for line: String in [data.charge_text, data.bonus_text, data.all_out_text]:
			box.add_child(_label(line, 17, Color(1.0, 1.0, 1.0, 0.8)))
		_classes.add_child(button)
		_class_buttons.append(button)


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
