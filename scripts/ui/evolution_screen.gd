class_name EvolutionScreen
extends CanvasLayer
## La schermata dell'evoluzione: il gioco è fermo, si vede il mostro che
## cambia (sprite e nome vecchio → nuovo, come ci è arrivato, la tecnica nuova
## e il salto delle statistiche) e si sceglie la passiva fra le 2 del nuovo
## stadio, con il clic o coi tasti 1 e 2. Finché è aperta ferma tutti i tasti
## del gioco. Gira a tempo reale.

## Il giocatore ha scelto la passiva in questa posizione.
signal passive_picked(index: int)

const CARD_SIZE: Vector2 = Vector2(460.0, 215.0)
## Grandezza degli sprite (pixel): quello di prima e quello nuovo, più grande.
const OLD_SPRITE_SIZE: float = 200.0
const NEW_SPRITE_SIZE: float = 300.0
## Il mostro nuovo compare con un lampo bianco e crescendo, in tanti secondi.
const REVEAL_SECONDS: float = 0.5
## Per tanti secondi dopo l'apertura i tasti e i clic non scelgono (un tasto
## premuto per la schermata di prima non sceglie la passiva per sbaglio).
const ACCEPT_DELAY: float = 0.35

## Per scrivere di quanto salgono le statistiche.
@export var stats_config: MonsterStatsConfig

var _open: bool = false
var _count: int = 0
var _open_seconds: float = 0.0
var _screen: Control
var _title: Label
var _old_picture: TextureRect
var _new_picture: TextureRect
var _old_name: Label
var _new_name: Label
var _lines: Label
var _cards: HBoxContainer
var _color: Color = Color.WHITE


func _ready() -> void:
	layer = 116
	_build()
	_screen.visible = false


func _process(delta: float) -> void:
	if not _open:
		return
	_open_seconds += delta
	var t: float = clampf(_open_seconds / REVEAL_SECONDS, 0.0, 1.0)
	var grow: float = 0.6 + 0.4 * (1.0 - pow(1.0 - t, 3.0))
	_new_picture.scale = Vector2(grow, grow)
	_new_picture.pivot_offset = _new_picture.size * 0.5
	# Lampo bianco che si spegne mentre cresce.
	var flash: float = 1.0 + 2.5 * (1.0 - t)
	_new_picture.modulate = Color(flash, flash, flash, 1.0)


func _input(event: InputEvent) -> void:
	if not _open or not event is InputEventKey:
		return
	if _open_seconds >= ACCEPT_DELAY:
		for k: int in maxi(_count, 1):
			if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
				_pick(k)
				break
	# Mentre si sceglie, nessun tasto arriva al gioco.
	get_viewport().set_input_as_handled()


## Da collegare al segnale evolution_offered dell'evoluzione.
func on_evolution_offered(_monster: int, data: MonsterData, from_stage: int, to_stage: int, how: String) -> void:
	var color: Color = data.primary_type.color if data.primary_type != null else Color.WHITE
	_color = color
	_title.text = "Evoluzione!"
	_title.add_theme_color_override(&"font_color", color.lightened(0.45))
	_old_picture.texture = data.sprite_at(from_stage)
	_new_picture.texture = data.sprite_at(to_stage)
	_old_name.text = data.name_at(from_stage)
	_new_name.text = data.name_at(to_stage)
	_new_name.add_theme_color_override(&"font_color", color.lightened(0.45))
	var lines: PackedStringArray = PackedStringArray()
	lines.append("Come: %s" % how)
	# Arrivano solo le firme dello stadio (le altre mosse si imparano).
	var signatures: Array[TechniqueData] = data.stage_signature_moves(to_stage)
	if signatures.is_empty():
		lines.append("Firma nuova: nessuna a questo stadio")
	for technique: TechniqueData in signatures:
		var element: TypeData = technique.element_in(data, to_stage)
		lines.append("Firma nuova: %s (%s)" % [technique.display_name, element.display_name if element != null else "senza elemento"])
	if stats_config != null and stats_config.evolution_jump > 0.0:
		lines.append("Statistiche +%d%%" % roundi(stats_config.evolution_jump * 100.0))
	_lines.text = "\n".join(lines)
	for child: Node in _cards.get_children():
		child.queue_free()
	var passives: Array[PassiveData] = data.passives_at(to_stage)
	_count = passives.size()
	for k: int in passives.size():
		_cards.add_child(_build_card(k, passives[k].display_name, passives[k].description))
	if passives.is_empty():
		_cards.add_child(_build_card(0, "Continua", "Questo stadio non ha passive."))
	_open = true
	_open_seconds = 0.0
	_screen.visible = true


## Da collegare al segnale evolution_changed dell'evoluzione.
func on_evolution_changed(active: bool) -> void:
	if not active:
		_open = false
		_screen.visible = false


func _pick(index: int) -> void:
	if _open and _open_seconds >= ACCEPT_DELAY:
		passive_picked.emit(index)


func _build() -> void:
	_screen = Control.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color(0.03, 0.04, 0.08, 0.94)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(backdrop)
	var layout: VBoxContainer = VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_theme_constant_override(&"separation", 22)
	_screen.add_child(layout)
	_title = _label("Evoluzione!", 56, Color.WHITE)
	layout.add_child(_title)
	# Il mostro di prima, la freccia, il mostro nuovo.
	var change: HBoxContainer = HBoxContainer.new()
	change.alignment = BoxContainer.ALIGNMENT_CENTER
	change.add_theme_constant_override(&"separation", 40)
	layout.add_child(change)
	var old_box: VBoxContainer = VBoxContainer.new()
	old_box.alignment = BoxContainer.ALIGNMENT_END
	change.add_child(old_box)
	_old_picture = _picture(OLD_SPRITE_SIZE)
	_old_picture.modulate = Color(1.0, 1.0, 1.0, 0.75)
	old_box.add_child(_old_picture)
	_old_name = _label("", 28, Color(1.0, 1.0, 1.0, 0.7))
	old_box.add_child(_old_name)
	var arrow: Label = _label("→", 72, Color(1.0, 1.0, 1.0, 0.8))
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	change.add_child(arrow)
	var new_box: VBoxContainer = VBoxContainer.new()
	new_box.alignment = BoxContainer.ALIGNMENT_END
	change.add_child(new_box)
	_new_picture = _picture(NEW_SPRITE_SIZE)
	new_box.add_child(_new_picture)
	_new_name = _label("", 40, Color.WHITE)
	new_box.add_child(_new_name)
	_lines = _label("", 24, Color(1.0, 1.0, 1.0, 0.85))
	layout.add_child(_lines)
	layout.add_child(_label("Scegli la passiva del nuovo stadio", 30, Color(0.85, 0.8, 1.0)))
	_cards = HBoxContainer.new()
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards.add_theme_constant_override(&"separation", 28)
	layout.add_child(_cards)
	layout.add_child(_label("Clic su una passiva, o tasti 1, 2. Il gioco è fermo finché non scegli.", 22, Color(1.0, 1.0, 1.0, 0.6)))


func _build_card(index: int, title: String, description: String) -> Button:
	var button: Button = Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = CARD_SIZE
	button.pressed.connect(func() -> void: _pick(index))
	# Carte piene (non trasparenti), col bordo del colore dell'elemento.
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color(0.13, 0.13, 0.2) if state == &"normal" else Color(0.2, 0.2, 0.3)
		style.border_color = _color if state == &"normal" else _color.lightened(0.4)
		style.set_border_width_all(3)
		style.set_corner_radius_all(8)
		button.add_theme_stylebox_override(state, style)
	var box: VBoxContainer = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	box.add_theme_constant_override(&"separation", 10)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	button.add_child(box)
	box.add_child(_label("[%d]" % (index + 1), 20, Color(1.0, 1.0, 1.0, 0.55)))
	box.add_child(_label(title, 32, Color(0.85, 0.8, 1.0)))
	var text: Label = _label(description, 20, Color(1.0, 1.0, 1.0, 0.85))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(text)
	return button


func _picture(size: float) -> TextureRect:
	var picture: TextureRect = TextureRect.new()
	picture.custom_minimum_size = Vector2(size, size)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return picture


func _label(text: String, size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
