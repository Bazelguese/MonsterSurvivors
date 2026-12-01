class_name SquadSelect
extends CanvasLayer
## Schermata di scelta della squadra, prima della run: una carta per ogni
## mostro del roster, se ne scelgono tanti quanti ne chiede il roster.
## Finché è aperta ferma tutti i tasti del gioco.
##
## Ricorda la scelta tra una run e l'altra: R ricomincia con la stessa
## squadra, C riporta qui. La classe del domatore si sceglierà qui quando
## esisteranno le classi (passo 10 della fase 2).

## La squadra è stata scelta: la run può partire.
signal squad_chosen(monsters: Array[MonsterData])

const ZONE_NAMES: PackedStringArray = ["Attorno", "Campo", "Perimetro"]
const CARD_SIZE: Vector2 = Vector2(270.0, 550.0)
## Lo sprite del mostro sulla carta: 64 px ingranditi due volte, senza sfumature.
const SPRITE_SIZE: Vector2 = Vector2(128.0, 128.0)
const SELECTED_TINT: Color = Color(1.0, 1.0, 1.0)
const IDLE_TINT: Color = Color(0.72, 0.72, 0.78)

@export var roster: RosterData

@onready var _screen: Control = %Screen
@onready var _title: Label = %Title
@onready var _cards: HBoxContainer = %Cards
@onready var _status: Label = %Status
@onready var _start: Button = %Start

# Ricaricare la scena azzera tutto: la scelta fatta si tiene qui, fuori dalla scena.
static var _remembered: PackedInt32Array = PackedInt32Array()
static var _ask_again: bool = true

var _buttons: Array[Button] = []
var _marks: Array[Label] = []
var _open: bool = false


func _ready() -> void:
	_title.text = "Scegli %d mostri" % roster.squad_size
	_build_cards()
	_start.pressed.connect(_confirm)
	if _remembered.size() == roster.squad_size and not _ask_again:
		# Run ricominciata con R: stessa squadra, niente schermata. Si aspetta
		# un attimo, così tutti i sistemi della scena sono pronti a sentirlo.
		_screen.visible = false
		_emit_choice.call_deferred(_remembered)
		return
	_open = true
	_screen.visible = true
	for index: int in _remembered:
		if index < _buttons.size():
			_buttons[index].set_pressed_no_signal(true)
	_refresh()


func _input(event: InputEvent) -> void:
	if not _open or not event is InputEventKey:
		return
	# Tasti 1-6: scegli o togli un mostro. Invio: parti.
	for k: int in _buttons.size():
		if event.is_action_pressed(StringName("technique_%d" % (k + 1))):
			_toggle(k)
	if event.is_action_pressed(&"ui_accept") and not event.is_action_pressed(&"focus"):
		_confirm()
	# Mentre si sceglie, nessun tasto arriva al gioco.
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not _open and event.is_action_pressed(&"change_squad"):
		_ask_again = true
		get_tree().reload_current_scene()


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


func _selected() -> PackedInt32Array:
	var picked: PackedInt32Array = PackedInt32Array()
	for k: int in _buttons.size():
		if _buttons[k].button_pressed:
			picked.append(k)
	return picked


func _confirm() -> void:
	var picked: PackedInt32Array = _selected()
	if not _open or picked.size() != roster.squad_size:
		return
	_remembered = picked
	_ask_again = false
	_open = false
	_screen.visible = false
	_emit_choice(picked)


# La squadra va sempre nell'ordine del roster, così i tasti delle tecniche
# non dipendono dall'ordine dei clic.
func _emit_choice(picked: PackedInt32Array) -> void:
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
	var ready_to_go: bool = picked == roster.squad_size
	_start.disabled = not ready_to_go
	if ready_to_go:
		_status.text = "Squadra pronta. Premi Invio o il pulsante per iniziare."
	else:
		_status.text = "Scelti %d di %d" % [picked, roster.squad_size]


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
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
		box.add_theme_constant_override(&"separation", 6)
		button.add_child(box)
		# Due fasce con i colori dei tipi: la prima, più alta, è quella dell'attacco base.
		box.add_child(_stripe(data.primary_type.color, 14.0))
		box.add_child(_stripe(data.secondary_type.color, 6.0))
		if data.sprite != null:
			box.add_child(_portrait(data.sprite))
		box.add_child(_label("[%d]" % (k + 1), 18, Color(1.0, 1.0, 1.0, 0.55)))
		box.add_child(_label(data.display_name, 34, Color.WHITE))
		box.add_child(_label("%s / %s" % [data.primary_type.display_name, data.secondary_type.display_name], 22, data.primary_type.color.lightened(0.35)))
		box.add_child(_label("Ruolo: %s" % data.role, 20, Color(1.0, 1.0, 1.0, 0.85)))
		box.add_child(_label("Zona: %s" % ZONE_NAMES[data.zone], 20, Color(1.0, 1.0, 1.0, 0.85)))
		box.add_child(_label("Tecniche:", 18, Color(1.0, 1.0, 1.0, 0.55)))
		for technique: TechniqueData in data.techniques:
			box.add_child(_label(technique.display_name, 22, technique.type.color.lightened(0.35)))
		var spacer: Control = Control.new()
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(spacer)
		var mark: Label = _label("", 22, Color(0.55, 1.0, 0.6))
		box.add_child(mark)
		_cards.add_child(button)
		_buttons.append(button)
		_marks.append(mark)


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
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
