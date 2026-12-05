class_name EvolutionScreen
extends CanvasLayer
## La schermata dell'evoluzione: il gioco è fermo, si vede il mostro che
## cambia (sprite e nome vecchio → nuovo, come ci è arrivato, la tecnica nuova
## e il salto delle statistiche) e si sceglie la passiva fra le 2 del nuovo
## stadio, con il clic o coi tasti 1 e 2. Se la firma del nuovo stadio
## arriva coi posti pieni (piano delle mosse, M6), dopo la passiva una seconda
## pagina chiede quale mossa di catalogo le lascia il posto (tasti 1-4 o clic;
## le firme non si scelgono; Esc torna alle passive). Finché è aperta ferma
## tutti i tasti del gioco. Gira a tempo reale.

## Il giocatore ha scelto la passiva in questa posizione.
signal passive_picked(index: int)
## Firma coi posti pieni (piano delle mosse, M6): la firma signature che sta
## arrivando al mostro monster prenderà il posto della mossa di catalogo
## dropped. Arriva prima di passive_picked.
signal signature_drop_picked(monster: int, signature: TechniqueData, dropped: TechniqueData)
## Una scelta che non si può fare (una firma nella pagina della firma): per il suono.
signal choice_refused

const CARD_SIZE: Vector2 = Vector2(460.0, 215.0)
## Le carte dei posti nella pagina della firma (fino a 4 in fila).
const SLOT_CARD_SIZE: Vector2 = Vector2(400.0, 215.0)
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
## I posti delle mosse (move_slots): con una firma che arriva coi posti pieni,
## dopo la passiva si sceglie quale mossa di catalogo lascia il posto. Vuoto,
## o senza i segnali delle mosse della squadra: nessuna scelta (la Squadra
## toglie l'ultima).
@export var squad_config: SquadConfig

var _open: bool = false
var _count: int = 0
var _open_seconds: float = 0.0
var _page_seconds: float = 0.0  # secondi dall'ultima pagina mostrata (per ACCEPT_DELAY)
var _screen: Control
var _title: Label
var _old_picture: TextureRect
var _new_picture: TextureRect
var _old_name: Label
var _new_name: Label
var _lines: Label
var _cards: HBoxContainer
var _color: Color = Color.WHITE
# Le mosse di ogni slot della squadra (i file, in ordine), dai segnali della
# squadra; vuoto finché non arrivano.
var _squad_moves: Dictionary = {}
var _moves_known: bool = false
# L'evoluzione aperta: il mostro, la linea, lo stadio nuovo.
var _monster: int = -1
var _data: MonsterData
var _to_stage: int = 0
# Pagina della firma: la passiva scelta, le firme che non entrano (in ordine)
# e le mosse scelte per lasciare il posto.
var _signature_page: bool = false
var _passive_index: int = 0
var _waiting_signatures: Array[TechniqueData] = []
var _drops: Array[TechniqueData] = []
var _slot_moves: Array[TechniqueData] = []
var _slot_buttons: Array[Button] = []
var _passive_title: Label
var _help: Label


func _ready() -> void:
	layer = 116
	_build()
	_screen.visible = false


func _process(delta: float) -> void:
	if not _open:
		return
	_open_seconds += delta
	_page_seconds += delta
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
	if _page_seconds >= ACCEPT_DELAY:
		var done: bool = false
		for k: int in maxi(_count, 1):
			if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
				_pick(k)
				done = true
				break
		if not done and _signature_page and event.is_action_pressed(&"pact_back"):
			_show_passives()
	# Mentre si sceglie, nessun tasto arriva al gioco.
	get_viewport().set_input_as_handled()


## Da collegare ai segnali techniques_ready e techniques_changed della
## squadra: le mosse di ogni mostro, per sapere se la firma nuova entra.
func on_techniques_ready(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_squad_moves.clear()
	_moves_known = true
	for k: int in owner_slots.size():
		if not _squad_moves.has(owner_slots[k]):
			var none: Array[TechniqueData] = []
			_squad_moves[owner_slots[k]] = none
		if k < techniques.size() and techniques[k] != null:
			(_squad_moves[owner_slots[k]] as Array[TechniqueData]).append(techniques[k].source_file())


## Per le prove e la partita automatica: la pagina aperta ("passive",
## "firma" o "").
func shown_page() -> String:
	if not _open:
		return ""
	return "firma" if _signature_page else "passive"


## Per le prove e la partita automatica: nella pagina della firma, i posti che
## si possono scegliere (0 = il primo); le firme no.
func signature_choices() -> PackedInt32Array:
	var list: PackedInt32Array = PackedInt32Array()
	if not _signature_page:
		return list
	for k: int in _slot_moves.size():
		if not _data.is_signature(_slot_moves[k]):
			list.append(k)
	return list


## Per le prove: il titolo sopra le carte e il testo di ogni carta (le righe
## unite da " | ").
func shown_cards() -> PackedStringArray:
	var texts: PackedStringArray = PackedStringArray([_passive_title.text])
	for child: Node in _cards.get_children():
		if child.is_queued_for_deletion():
			continue
		var lines: PackedStringArray = PackedStringArray()
		for label: Node in child.find_children("*", "Label", true, false):
			lines.append((label as Label).text)
		texts.append(" | ".join(lines))
	return texts


## Per le prove: dove cliccare la carta k della pagina aperta.
func click_point(k: int) -> Vector2:
	var buttons: Array[Button] = []
	for child: Node in _cards.get_children():
		if child is Button and not child.is_queued_for_deletion():
			buttons.append(child as Button)
	return buttons[k].get_global_rect().get_center()


## Da collegare al segnale evolution_offered dell'evoluzione.
func on_evolution_offered(monster: int, data: MonsterData, from_stage: int, to_stage: int, how: String) -> void:
	_monster = monster
	_data = data
	_to_stage = to_stage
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
	_open = true
	_open_seconds = 0.0
	_show_passives()
	_screen.visible = true


## Da collegare al segnale evolution_changed dell'evoluzione.
func on_evolution_changed(active: bool) -> void:
	if not active:
		_open = false
		_signature_page = false
		_screen.visible = false


func _pick(index: int) -> void:
	if not _open or _page_seconds < ACCEPT_DELAY:
		return
	if not _signature_page:
		_passive_index = index
		_drops.clear()
		_waiting_signatures = _signatures_without_room()
		if not _waiting_signatures.is_empty():
			_show_signature_page()
			return
		_finish()
		return
	# Pagina della firma: una mossa di catalogo lascia il posto.
	if index < 0 or index >= _slot_moves.size() or _data.is_signature(_slot_moves[index]) or _drops.has(_slot_moves[index]):
		choice_refused.emit()
		return
	_drops.append(_slot_moves[index])
	if _drops.size() < _waiting_signatures.size():
		_show_signature_page()
		return
	_finish()


# Manda le mosse scelte per le firme (se ce ne sono) e poi la passiva.
func _finish() -> void:
	for k: int in _drops.size():
		signature_drop_picked.emit(_monster, _waiting_signatures[k], _drops[k])
	passive_picked.emit(_passive_index)


# Le firme del nuovo stadio che non trovano un posto libero (in ordine): per
# ognuna si sceglie quale mossa di catalogo lascia il posto. Senza posti o
# senza le mosse della squadra: nessuna.
func _signatures_without_room() -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	if squad_config == null or squad_config.move_slots <= 0 or not _moves_known or _data == null:
		return list
	var owned: Array[TechniqueData] = _owned_moves()
	var free: int = squad_config.move_slots - owned.size()
	for move: TechniqueData in _data.stage_signature_moves(_to_stage):
		if owned.has(move):
			continue
		if free > 0:
			free -= 1
		else:
			list.append(move)
	return list


# Le mosse che il mostro dell'evoluzione ha adesso (i file, in ordine).
func _owned_moves() -> Array[TechniqueData]:
	var list: Array[TechniqueData] = []
	if _squad_moves.has(_monster):
		list.assign(_squad_moves[_monster])
	return list


# La pagina delle passive (la prima).
func _show_passives() -> void:
	_signature_page = false
	_drops.clear()
	for child: Node in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	var passives: Array[PassiveData] = []
	if _data != null:
		passives = _data.passives_at(_to_stage)
	_count = passives.size()
	for k: int in passives.size():
		_cards.add_child(_build_card(k, passives[k].display_name, passives[k].description))
	if passives.is_empty():
		_cards.add_child(_build_card(0, "Continua", "Questo stadio non ha passive."))
	_passive_title.text = "Scegli la passiva del nuovo stadio"
	_help.text = "Clic su una passiva, o tasti 1, 2. Il gioco è fermo finché non scegli."
	_page_seconds = 0.0


# La pagina della firma: i posti sono pieni, quale mossa di catalogo lascia
# il posto alla firma? Una carta per posto; le firme ci sono ma non si scelgono.
func _show_signature_page() -> void:
	_signature_page = true
	var signature: TechniqueData = _waiting_signatures[_drops.size()]
	for child: Node in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	_slot_moves = _owned_moves()
	_count = _slot_moves.size()
	for k: int in _slot_moves.size():
		var move: TechniqueData = _slot_moves[k]
		var element: TypeData = move.element_in(_data, _to_stage)
		var element_name: String = element.display_name if element != null else ""
		if _data.is_signature(move):
			_cards.add_child(_build_card(k, "◆ %s" % move.display_name, "%s · Firma: non si toglie" % element_name, true))
		elif _drops.has(move):
			_cards.add_child(_build_card(k, move.display_name, "%s · Già scelta per un'altra firma" % element_name, true))
		else:
			_cards.add_child(_build_card(k, move.display_name, "%s · %s · Lascia il posto" % [element_name, TechniqueInfo.describe(move, element)]))
	_passive_title.text = "Firma nuova: %s. I posti sono pieni: quale mossa lascia il posto?" % signature.display_name
	_help.text = "Clic su una mossa, o tasti 1-4. Le firme ◆ non si tolgono. Esc: torna alle passive. La mossa che lasci perde ricarica e potenziamenti."
	_page_seconds = 0.0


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
	_passive_title = _label("Scegli la passiva del nuovo stadio", 30, Color(0.85, 0.8, 1.0))
	layout.add_child(_passive_title)
	_cards = HBoxContainer.new()
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards.add_theme_constant_override(&"separation", 28)
	layout.add_child(_cards)
	_help = _label("Clic su una passiva, o tasti 1, 2. Il gioco è fermo finché non scegli.", 22, Color(1.0, 1.0, 1.0, 0.6))
	layout.add_child(_help)


func _build_card(index: int, title: String, description: String, dim: bool = false) -> Button:
	var button: Button = Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = CARD_SIZE if not _signature_page else SLOT_CARD_SIZE
	button.pressed.connect(func() -> void: _pick(index))
	# Carte piene (non trasparenti), col bordo del colore dell'elemento; le
	# firme nella pagina della firma più scure (non si scelgono).
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color(0.13, 0.13, 0.2) if state == &"normal" or dim else Color(0.2, 0.2, 0.3)
		if dim:
			style.bg_color = Color(0.07, 0.07, 0.1)
		style.border_color = _color if state == &"normal" or dim else _color.lightened(0.4)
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
