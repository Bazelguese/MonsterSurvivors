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
## Dal 2026-12-22 (schermate di scelta, passo P4, regole decise da Davide):
## fascia "X evolve in Y" (ChoiceBand); a sinistra il cambio e un foglietto
## coi numeri (stadio, statistiche, firma nuova coi suoi numeri); a destra le
## passive come schede comuni (ChoiceCard). La pagina della firma è come quella
## della mossa da imparare: la riga "ENTRA" e una scheda per posto, con le
## carte che si perdono. Il velo lascia accesa la striscia dei mostri.

## Il giocatore ha scelto la passiva in questa posizione.
signal passive_picked(index: int)
## Firma coi posti pieni (piano delle mosse, M6): la firma signature che sta
## arrivando al mostro monster prenderà il posto della mossa di catalogo
## dropped. Arriva prima di passive_picked.
signal signature_drop_picked(monster: int, signature: TechniqueData, dropped: TechniqueData)
## Una scelta che non si può fare (una firma nella pagina della firma): per il suono.
signal choice_refused

## Grandezza degli sprite (pixel): quello di prima e quello nuovo, più grande.
const OLD_SPRITE_SIZE: float = 170.0
const NEW_SPRITE_SIZE: float = 290.0
## Il mostro nuovo compare con un lampo bianco e crescendo, in tanti secondi.
const REVEAL_SECONDS: float = 0.5
## Per tanti secondi dopo l'apertura i tasti e i clic non scelgono (un tasto
## premuto per la schermata di prima non sceglie la passiva per sbaglio).
const ACCEPT_DELAY: float = 0.35
## Dove stanno i pezzi (pixel): il blocco del cambio a sinistra (largo così),
## lo spazio fino alle schede, l'altezza a cui cominciano.
const CHANGE_WIDTH: float = 560.0
const CHANGE_GAP: float = 40.0
const CARDS_GAP: int = 28
const TOP: float = 290.0
const SIGNATURE_CARDS_TOP: float = 344.0
const ENTER_ROW_TOP: float = 262.0
const INFO_HEIGHT: float = 112.0
## Il velo scuro: colore, fin dove è pieno e dove finisce (pixel dal fondo
## dello schermo): sotto resta accesa la striscia dei mostri.
const VEIL_COLOR: Color = Color(0.03, 0.04, 0.08, 0.94)
const VEIL_FULL_ABOVE: float = 330.0
const VEIL_ENDS_ABOVE: float = 190.0
const GOLD: Color = Color(1.0, 0.8, 0.3)
const HELP_COLOR: Color = Color(1.0, 1.0, 1.0, 0.7)
const INK_GREY: Color = Color(0.32, 0.32, 0.37)
## Ritardo fra l'entrata di una scheda e la successiva (secondi).
const CARD_STAGGER: float = 0.07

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
var _veil: Control
var _band: ChoiceBand
var _change: Control
var _old_picture: TextureRect
var _new_picture: TextureRect
var _old_name: Label
var _new_name: Label
var _info: Control
var _how_label: Label
# Le righe di prima ("Come: …", "Firma nuova: …", "Statistiche +20%"): le
# leggono le prove; a schermo le stesse cose stanno nel foglietto.
var _lines: Label
var _cards: HBoxContainer
var _enter_row: Control
var _color: Color = Color.WHITE
# Le mosse di ogni slot della squadra (i file, in ordine), dai segnali della
# squadra; vuoto finché non arrivano.
var _squad_moves: Dictionary = {}
var _moves_known: bool = false
# I potenziamenti presi da ogni mossa in campo (per le carte perse).
var _squad_files: Array[TechniqueData] = []
var _squad_owner_slots: PackedInt32Array = PackedInt32Array()
var _squad_upgrades: Array = []
# L'evoluzione aperta: il mostro, la linea, lo stadio di prima e quello nuovo.
var _monster: int = -1
var _data: MonsterData
var _from_stage: int = 0
var _to_stage: int = 0
var _how: String = ""
# Pagina della firma: la passiva scelta, le firme che non entrano (in ordine)
# e le mosse scelte per lasciare il posto.
var _signature_page: bool = false
var _passive_index: int = 0
var _waiting_signatures: Array[TechniqueData] = []
var _drops: Array[TechniqueData] = []
var _slot_moves: Array[TechniqueData] = []
var _passive_title: Label
var _help: Label
# Il testo di ogni scheda a schermo, com'era sulle carte di prima (per le prove).
var _card_texts: PackedStringArray = PackedStringArray()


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
	if t < 1.0:
		_change.queue_redraw()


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
	_squad_files.clear()
	_squad_owner_slots = owner_slots.duplicate()
	_moves_known = true
	for k: int in owner_slots.size():
		if not _squad_moves.has(owner_slots[k]):
			var none: Array[TechniqueData] = []
			_squad_moves[owner_slots[k]] = none
		if k < techniques.size() and techniques[k] != null:
			(_squad_moves[owner_slots[k]] as Array[TechniqueData]).append(techniques[k].source_file())
	for technique: TechniqueData in techniques:
		_squad_files.append(technique.source_file() if technique != null else null)


## Da collegare al segnale technique_upgrades_changed della squadra: per dire
## quante carte si perdono lasciando una mossa.
func on_technique_upgrades_changed(upgrades: Array) -> void:
	_squad_upgrades = upgrades.duplicate(true)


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
	texts.append_array(_card_texts)
	return texts


## Per le prove: le schede a schermo, nell'ordine.
func shown_choice_cards() -> Array[ChoiceCard]:
	var list: Array[ChoiceCard] = []
	for child: Node in _cards.get_children():
		if child is ChoiceCard and not child.is_queued_for_deletion():
			list.append(child as ChoiceCard)
	return list


## Per le prove: le righe del foglietto sotto il cambio ([etichetta, valore]).
func info_rows() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	if _data == null:
		return rows
	rows.append(PackedStringArray(["STADIO", "%d → %d" % [_from_stage + 1, _to_stage + 1]]))
	if stats_config != null and stats_config.evolution_jump > 0.0:
		rows.append(PackedStringArray(["STATISTICHE", "+%d%%" % roundi(stats_config.evolution_jump * 100.0)]))
	var signatures: Array[TechniqueData] = _data.stage_signature_moves(_to_stage)
	if signatures.is_empty():
		rows.append(PackedStringArray(["FIRMA NUOVA", "nessuna a questo stadio"]))
	for technique: TechniqueData in signatures:
		var numbers: String = MoveChoice.numbers_line(technique).to_lower()
		rows.append(PackedStringArray(["FIRMA NUOVA", technique.display_name + (" · " + numbers if numbers != "" else "")]))
	return rows


## Per le prove: dove cliccare la carta k della pagina aperta.
func click_point(k: int) -> Vector2:
	return shown_choice_cards()[k].get_global_rect().get_center()


## Da collegare al segnale evolution_offered dell'evoluzione.
func on_evolution_offered(monster: int, data: MonsterData, from_stage: int, to_stage: int, how: String) -> void:
	_monster = monster
	_data = data
	_from_stage = from_stage
	_to_stage = to_stage
	_how = how
	var color: Color = data.primary_type.color if data.primary_type != null else Color.WHITE
	_color = color
	_old_picture.texture = data.sprite_at(from_stage)
	_new_picture.texture = data.sprite_at(to_stage)
	_old_name.text = data.name_at(from_stage)
	_new_name.text = data.name_at(to_stage)
	_new_name.add_theme_color_override(&"font_color", ElectricUi.vivid(color).lightened(0.45))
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
	_how_label.text = "Come ci è arrivato: %s" % how
	_open = true
	_open_seconds = 0.0
	_show_passives()
	_screen.visible = true
	_info.queue_redraw()
	_change.queue_redraw()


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


# I potenziamenti presi dalla mossa del mostro che evolve ({tipo: volte}).
func _taken(move: TechniqueData) -> Dictionary:
	for k: int in _squad_files.size():
		if _squad_files[k] == move and k < _squad_owner_slots.size() and _squad_owner_slots[k] == _monster and k < _squad_upgrades.size():
			return _squad_upgrades[k]
	return {}


func _upgrades() -> MoveUpgradesConfig:
	return squad_config.move_upgrades if squad_config != null else null


func _clear_cards() -> void:
	for child: Node in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	_card_texts.clear()


# La pagina delle passive (la prima): a sinistra il cambio, a destra le schede.
func _show_passives() -> void:
	_signature_page = false
	_drops.clear()
	_clear_cards()
	var passives: Array[PassiveData] = []
	if _data != null:
		passives = _data.passives_at(_to_stage)
	_count = passives.size()
	for k: int in passives.size():
		_add_passive(k, passives[k].display_name, passives[k].description)
	if passives.is_empty():
		_add_passive(0, "Continua", "Questo stadio non ha passive.")
	_passive_title.text = "Scegli la passiva del nuovo stadio"
	_help.text = "Clic su una passiva, o tasti 1, 2 · il gioco è fermo finché non scegli"
	_page_seconds = 0.0
	_layout(false)
	if _data != null:
		_band.announce("%s evolve in %s" % [_data.name_at(_from_stage), _data.name_at(_to_stage)], _color)


# La pagina della firma: i posti sono pieni, quale mossa di catalogo lascia
# il posto alla firma? Una scheda per posto; le firme ci sono ma non si scelgono.
func _show_signature_page() -> void:
	_signature_page = true
	var signature: TechniqueData = _waiting_signatures[_drops.size()]
	_clear_cards()
	_slot_moves = _owned_moves()
	_count = _slot_moves.size()
	for k: int in _slot_moves.size():
		var move: TechniqueData = _slot_moves[k]
		var element: TypeData = move.element_in(_data, _to_stage)
		var element_name: String = element.display_name if element != null else ""
		var blocked: String = ""
		if _data.is_signature(move):
			blocked = "Firma ◆ · non si toglie"
			_card_texts.append("[%d] | ◆ %s | %s · Firma: non si toglie" % [k + 1, move.display_name, element_name])
		elif _drops.has(move):
			blocked = "Già scelta per un'altra firma"
			_card_texts.append("[%d] | %s | %s · Già scelta per un'altra firma" % [k + 1, move.display_name, element_name])
		else:
			_card_texts.append("\n".join(PackedStringArray(["[%d] | %s | %s · %s · Lascia il posto" % [k + 1, move.display_name, element_name, TechniqueInfo.describe(move, element)], TechniqueInfo.duel_line(move)])).strip_edges())
		var card: ChoiceCard = ChoiceCard.new()
		card.setup(str(k + 1), element.color if element != null else GOLD, null, MoveChoice.slot_facts(move, element, blocked, _taken(move), _upgrades()), k * CARD_STAGGER)
		card.enabled = blocked == ""
		card.pressed.connect(func() -> void: _pick(k))
		_cards.add_child(card)
	_passive_title.text = "Firma nuova: %s. I posti sono pieni: quale mossa lascia il posto?" % signature.display_name
	_help.text = "Clic su una mossa, o tasti 1-4 · le firme ◆ non si tolgono · Esc: torna alle passive · la mossa che lasci perde ricarica e potenziamenti"
	_page_seconds = 0.0
	_layout(true)
	_enter_row.queue_redraw()
	_band.announce("Quale mossa lascia il posto a %s?" % signature.display_name, _color)


# La scheda di una passiva: nome e cosa fa.
func _add_passive(index: int, title: String, description: String) -> void:
	var facts: ChoiceFacts = ChoiceFacts.new()
	facts.tag = "PASSIVA"
	facts.who = _data.name_at(_to_stage) if _data != null else ""
	facts.title = title
	facts.sentence = description
	var card: ChoiceCard = ChoiceCard.new()
	card.setup(str(index + 1), _color, null, facts, index * CARD_STAGGER)
	card.pressed.connect(func() -> void: _pick(index))
	_cards.add_child(card)
	_card_texts.append("[%d] | %s | %s" % [index + 1, title, description])


# Dove stanno i pezzi nelle due pagine: nella prima il cambio a sinistra e le
# schede a destra; nella seconda la riga "ENTRA" e le schede su tutta la larghezza.
func _layout(signature_page: bool) -> void:
	_change.visible = not signature_page
	_info.visible = not signature_page
	_how_label.visible = not signature_page
	_passive_title.visible = not signature_page
	_enter_row.visible = signature_page
	var cards_width: float = ChoiceCard.CARD_SIZE.x * 2.0 + CARDS_GAP
	var total: float = CHANGE_WIDTH + CHANGE_GAP + cards_width
	if signature_page:
		_cards.offset_left = -960.0
		_cards.offset_right = 960.0
		_cards.offset_top = SIGNATURE_CARDS_TOP
		_help.offset_top = SIGNATURE_CARDS_TOP + ChoiceCard.CARD_SIZE.y + 12.0
		_help.offset_left = -960.0
		_help.offset_right = 960.0
	else:
		_cards.offset_left = total * 0.5 - cards_width
		_cards.offset_right = total * 0.5
		_cards.offset_top = TOP + 34.0
		_help.offset_top = TOP + 34.0 + ChoiceCard.CARD_SIZE.y + 12.0
		_help.offset_left = total * 0.5 - cards_width
		_help.offset_right = total * 0.5
	_cards.offset_bottom = _cards.offset_top + ChoiceCard.CARD_SIZE.y
	_help.offset_bottom = _help.offset_top + 30.0


func _build() -> void:
	_screen = Control.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.theme = ElectricUi.theme()
	add_child(_screen)
	# Il velo prende i clic (il gioco sotto non li riceve) e lascia accesa la
	# striscia dei mostri.
	_veil = Control.new()
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.draw.connect(_draw_veil)
	_screen.add_child(_veil)
	_band = ChoiceBand.new()
	_band.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(_band)
	var cards_width: float = ChoiceCard.CARD_SIZE.x * 2.0 + CARDS_GAP
	var left: float = -(CHANGE_WIDTH + CHANGE_GAP + cards_width) * 0.5
	# Il mostro di prima, la freccia, il mostro nuovo.
	_change = _block(left, TOP, CHANGE_WIDTH, 350.0)
	_change.draw.connect(_draw_change)
	_old_picture = _picture(OLD_SPRITE_SIZE, Vector2(6.0, 118.0))
	_old_picture.modulate = Color(1.0, 1.0, 1.0, 0.75)
	_change.add_child(_old_picture)
	_new_picture = _picture(NEW_SPRITE_SIZE, Vector2(258.0, 0.0))
	_change.add_child(_new_picture)
	_old_name = _label("", 28, Color(1.0, 1.0, 1.0, 0.75), true)
	_old_name.position = Vector2(-20.0, 292.0)
	_old_name.size = Vector2(OLD_SPRITE_SIZE + 52.0, 40.0)
	_change.add_child(_old_name)
	_new_name = _label("", 48, Color.WHITE, true)
	_new_name.position = Vector2(232.0, 288.0)
	_new_name.size = Vector2(NEW_SPRITE_SIZE + 52.0, 56.0)
	_change.add_child(_new_name)
	_info = _block(left, TOP + 360.0, CHANGE_WIDTH, INFO_HEIGHT)
	_info.draw.connect(_draw_info)
	_how_label = _label("", 19, GOLD, false)
	_how_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_how_label.offset_left = left
	_how_label.offset_right = left + CHANGE_WIDTH
	_how_label.offset_top = TOP + 360.0 + INFO_HEIGHT + 8.0
	_how_label.offset_bottom = _how_label.offset_top + 28.0
	_screen.add_child(_how_label)
	_lines = _label("", 20, Color.WHITE, false)
	_lines.visible = false
	_screen.add_child(_lines)
	# Sopra le schede, il titolo della scelta; la riga "ENTRA" della pagina della firma.
	_passive_title = _label("", 19, Color(1.0, 1.0, 1.0, 0.9), false)
	_passive_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_passive_title.uppercase = true
	_passive_title.add_theme_constant_override(&"line_spacing", 0)
	_passive_title.add_theme_constant_override(&"outline_size", 4)
	_passive_title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_passive_title.offset_left = -left - cards_width + 6.0
	_passive_title.offset_right = -left
	_passive_title.offset_top = TOP - 2.0
	_passive_title.offset_bottom = TOP + 26.0
	_screen.add_child(_passive_title)
	_enter_row = _block(-420.0, ENTER_ROW_TOP, 840.0, 60.0)
	_enter_row.draw.connect(func() -> void:
		if _signature_page and _drops.size() < _waiting_signatures.size() and _data != null:
			var signature: TechniqueData = _waiting_signatures[_drops.size()]
			MoveChoice.draw_enter_row(_enter_row, signature, signature.element_in(_data, _to_stage)))
	_cards = HBoxContainer.new()
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards.add_theme_constant_override(&"separation", CARDS_GAP)
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_screen.add_child(_cards)
	_help = _label("", 18, HELP_COLOR, false)
	_help.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_screen.add_child(_help)
	_layout(false)


# Un riquadro senza disegno suo, messo rispetto al centro dello schermo in alto.
func _block(left: float, top: float, width: float, height: float) -> Control:
	var block: Control = Control.new()
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.set_anchors_preset(Control.PRESET_CENTER_TOP)
	block.offset_left = left
	block.offset_right = left + width
	block.offset_top = top
	block.offset_bottom = top + height
	_screen.add_child(block)
	return block


# Il velo: pieno fin sopra la striscia dei mostri, poi sfuma a niente.
func _draw_veil() -> void:
	var view: Vector2 = _veil.size
	var full: float = maxf(view.y - VEIL_FULL_ABOVE, 0.0)
	var ends: float = maxf(view.y - VEIL_ENDS_ABOVE, full)
	var clear: Color = Color(VEIL_COLOR, 0.0)
	_veil.draw_rect(Rect2(0.0, 0.0, view.x, full), VEIL_COLOR)
	_veil.draw_polygon(PackedVector2Array([Vector2(0.0, full), Vector2(view.x, full), Vector2(view.x, ends), Vector2(0.0, ends)]),
			PackedColorArray([VEIL_COLOR, VEIL_COLOR, clear, clear]))


# Dietro il cambio: l'alone di luce del mostro nuovo (cresce con lui) e la freccia.
func _draw_change() -> void:
	var tint: Color = ElectricUi.vivid(_color)
	var t: float = clampf(_open_seconds / REVEAL_SECONDS, 0.0, 1.0)
	var center: Vector2 = Vector2(258.0 + NEW_SPRITE_SIZE * 0.5, NEW_SPRITE_SIZE * 0.52)
	var grow: float = 0.6 + 0.4 * t
	_change.draw_circle(center, NEW_SPRITE_SIZE * 0.52 * grow, Color(tint, 0.08))
	_change.draw_circle(center, NEW_SPRITE_SIZE * 0.4 * grow, Color(tint, 0.12))
	_change.draw_circle(center, NEW_SPRITE_SIZE * 0.27 * grow, Color(tint.lightened(0.3), 0.14))
	var white: Color = ElectricUi.style().white
	ElectricUi.letters(_change, ElectricUi.title_font(), Vector2(212.0, 228.0), "→", 84, Color(0.0, 0.0, 0.0, 0.85), 0.0, 0.5, 8)
	ElectricUi.letters(_change, ElectricUi.title_font(), Vector2(212.0, 228.0), "→", 84, white, 0.0, 0.5)


# Il foglietto coi numeri del cambio: etichetta a sinistra, valore a destra.
func _draw_info() -> void:
	var rows: Array[PackedStringArray] = info_rows()
	if rows.is_empty():
		return
	var tint: Color = ElectricUi.vivid(_color)
	var rect: Rect2 = Rect2(Vector2.ZERO, _info.size)
	ElectricUi.note(_info, rect, tint)
	var deep: Color = tint.darkened(0.5)
	var step: float = minf((rect.size.y - 16.0) / rows.size(), 32.0)
	var y: float = 8.0 + (rect.size.y - 16.0 - step * rows.size()) * 0.5
	for row: PackedStringArray in rows:
		var base: float = y + step * 0.5 + 8.0
		var label_width: float = ElectricUi.write(_info, Vector2(28.0, base - 1.0), row[0], 15, INK_GREY, 0.0, 2.5)
		var value: Array = ChoiceCard.one_line(ElectricUi.small_font(), row[1], 24, 13, rect.size.x - 28.0 - label_width - 44.0, 0.5)
		ElectricUi.write(_info, Vector2(rect.size.x - 24.0, base), value[0], value[1], deep, 1.0, 0.5)
		y += step


func _picture(side: float, at: Vector2) -> TextureRect:
	var picture: TextureRect = TextureRect.new()
	picture.position = at
	picture.size = Vector2(side, side)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture


# Una scritta al centro: title = col carattere dei titoli, in corsivo.
func _label(text: String, font_size: int, color: Color, title: bool) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ElectricUi.dress_label(label, font_size, color, title)
	return label
