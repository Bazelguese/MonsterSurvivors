extends CanvasLayer
## PROVA DA BUTTARE: il pannello (tasto G) dove si cambiano carattere e gemma di
## ogni mossa della squadra. Clic sinistro: il prossimo; clic destro: quello prima.

const Rules := preload("res://scripts/linked_spike/link_rules.gd")

signal closed

var links: Rules
## Focus sempre pieno (per provare senza aspettare).
static var free_focus: bool = true

var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _names: PackedStringArray = PackedStringArray()
var _rows: VBoxContainer
var _help: Label


func _ready() -> void:
	layer = 118
	visible = false
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.06, 0.9)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var frame: MarginContainer = MarginContainer.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		frame.add_theme_constant_override("margin_" + side, 50)
	frame.theme = ElectricUi.theme()
	add_child(frame)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	frame.add_child(column)
	column.add_child(_label("CARATTERI E GEMME (prova)", 44, Color.WHITE))
	column.add_child(_label("Clic: il prossimo   ·   Clic destro: quello prima   ·   G: chiudi", 20, Color(0.8, 0.8, 0.9)))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 10)
	scroll.add_child(_rows)
	_help = _label("", 24, Color(1.0, 0.86, 0.35))
	_help.custom_minimum_size.y = 40.0
	column.add_child(_help)


func on_techniques(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


func on_names(names: PackedStringArray) -> void:
	_names = names


func open() -> void:
	visible = true
	_help.text = "Passa sopra un carattere o una gemma per leggere cosa fa."
	_fill()


func close() -> void:
	visible = false
	closed.emit()


func _fill() -> void:
	for child: Node in _rows.get_children():
		child.queue_free()
	for slot: int in _techniques.size():
		var move: TechniqueData = _techniques[slot]
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		_rows.add_child(row)
		var who: String = _names[_owner_slots[slot]] if _owner_slots[slot] < _names.size() else ""
		var title: Label = _label("%s  ·  %s" % [who, move.display_name], 24, ElectricUi.vivid(move.type.color))
		title.custom_minimum_size.x = 470.0
		row.add_child(title)
		var color: Color = move.type.color
		_choice(row, _trait_text(links.trait_of(move)), color, _trait_help(links.trait_of(move)), func(step: int) -> void: links.set_trait(move, links.trait_of(move) + step))
		var gem: int = links.gem_of(move)
		_choice(row, "Gemma: %s" % Rules.GEMS[gem][0], Color(0.7, 0.4, 0.9), _gem_help(gem), func(step: int) -> void: links.set_gem(move, links.gem_of(move) + step))
		if gem == Rules.Gem.DOUBLE:
			_choice(row, "e " + _trait_text(links.second_of(move)), color, _trait_help(links.second_of(move)), func(step: int) -> void: links.set_second(move, links.second_of(move) + step))
	var last: HBoxContainer = HBoxContainer.new()
	last.add_theme_constant_override("separation", 14)
	_rows.add_child(last)
	_rows.move_child(last, 0)
	_choice(last, "Tutto a caso", Color(0.4, 0.7, 1.0), "Un carattere e una gemma a caso a ogni mossa.", func(_step: int) -> void:
		for move: TechniqueData in _techniques:
			links.set_trait(move, randi())
			links.set_second(move, randi())
			links.set_gem(move, randi()))
	_choice(last, "Come all'inizio", Color(0.4, 0.7, 1.0), "I caratteri proposti, nessuna gemma.", func(_step: int) -> void: links.reset_choices())
	_choice(last, "Colpi legati: %s" % ("SÌ" if links.enabled else "NO"), Color(1.0, 0.7, 0.2), "Spenti: il Focus è quello di sempre, per confrontare.", func(_step: int) -> void: links.enabled = not links.enabled)
	_choice(last, "Focus sempre pieno: %s" % ("SÌ" if free_focus else "NO"), Color(1.0, 0.7, 0.2), "Acceso: la barra si riempie da sola, per provare tante combinazioni.", func(_step: int) -> void: free_focus = not free_focus)


func _trait_text(which: int) -> String:
	return Rules.TRAITS[which][0]


func _trait_help(which: int) -> String:
	return "%s (%s): %s." % [Rules.TRAITS[which][0], Rules.TRAITS[which][2], Rules.TRAITS[which][3]]


func _gem_help(gem: int) -> String:
	return "Nessuna gemma." if gem == Rules.Gem.NONE else "%s: %s. Prezzo: %s." % Rules.GEMS[gem]


func _choice(row: HBoxContainer, text: String, color: Color, help: String, change: Callable) -> void:
	var button: Button = Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(290.0, 46.0)
	button.add_theme_font_size_override("font_size", 21)
	ElectricUi.dress_button(button, color)
	button.mouse_entered.connect(func() -> void: _help.text = help)
	button.gui_input.connect(func(event: InputEvent) -> void:
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click == null or not click.pressed or (click.button_index != MOUSE_BUTTON_LEFT and click.button_index != MOUSE_BUTTON_RIGHT):
			return
		change.call(1 if click.button_index == MOUSE_BUTTON_LEFT else -1)
		_fill.call_deferred())
	row.add_child(button)


func _label(text: String, size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	ElectricUi.dress_label(label, size, color)
	return label
