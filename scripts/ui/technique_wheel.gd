class_name TechniqueWheel
extends CanvasLayer
## La ruota delle tecniche: compare a Focus aperto, attorno al centro dello
## schermo, con uno spicchio per ogni tecnica della squadra.
## Clic sinistro su uno spicchio: sceglie la tecnica. Clic destro a tecnica
## scelta: torna alla ruota. Clic destro a ruota aperta: toglie dalla coda
## l'ultima tecnica confermata. Gira a tempo reale.

## Il giocatore ha scelto una tecnica (slot = posizione nell'elenco della squadra).
signal technique_chosen(slot: int)
## Il giocatore ha annullato la scelta, oppure il Focus si è chiuso.
signal choice_cancelled
## Il giocatore vuole togliere dalla coda l'ultima tecnica confermata.
signal unqueue_requested

enum State { HIDDEN, CHOOSING, CHOSEN }

# Misure della ruota, in pixel dello schermo di riferimento (1920x1080).
const INNER_RADIUS: float = 120.0
const OUTER_RADIUS: float = 330.0
const ARC_STEPS: int = 16
## Spazio vuoto tra due spicchi e tra due mostri, in gradi.
const SLOT_GAP_DEGREES: float = 1.5
const OWNER_GAP_DEGREES: float = 5.0
## I nomi troppo lunghi per lo spicchio rimpiccioliscono fino a questa grandezza.
const MIN_FONT_SIZE: int = 14

## Da qui si legge quanto Focus costa una tecnica.
@export var time_config: TimeConfig

@onready var _canvas: Control = %Canvas
@onready var _hint: Label = %Hint

var _state: State = State.HIDDEN
var _techniques: Array[TechniqueData] = []
var _owners: Array[MonsterData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _names: PackedStringArray = PackedStringArray()  # nome dello stadio di ogni mostro
var _cooldowns: PackedFloat32Array = PackedFloat32Array()
var _queue: PackedInt32Array = PackedInt32Array()
var _focus: float = 0.0
var _hovered: int = -1
var _chosen: int = -1


func _ready() -> void:
	_canvas.draw.connect(_draw_wheel)
	_refresh()


func _input(event: InputEvent) -> void:
	if _state == State.HIDDEN:
		return
	if event is InputEventMouse:
		var local: InputEventMouse = _canvas.make_input_local(event) as InputEventMouse
		var hovered: int = _slot_at(local.position) if _state == State.CHOOSING else -1
		if hovered != _hovered:
			_hovered = hovered
			_canvas.queue_redraw()
	if event.is_action_pressed(&"focus_confirm"):
		if _state == State.CHOOSING and _hovered != -1 and _is_available(_hovered):
			_chosen = _hovered
			_state = State.CHOSEN
			_refresh()
			technique_chosen.emit(_chosen)
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"focus_cancel"):
		if _state == State.CHOSEN:
			_chosen = -1
			_state = State.CHOOSING
			_refresh()
			choice_cancelled.emit()
			get_viewport().set_input_as_handled()
		elif _state == State.CHOOSING and not _queue.is_empty():
			unqueue_requested.emit()
			get_viewport().set_input_as_handled()


## Da collegare al segnale focus_changed del sistema Tempo.
func on_focus_changed(active: bool) -> void:
	var had_choice: bool = _state == State.CHOSEN
	_state = State.CHOOSING if active else State.HIDDEN
	_chosen = -1
	_hovered = -1
	_refresh()
	if had_choice:
		choice_cancelled.emit()


## Da collegare al segnale focus_amount_changed del sistema Tempo.
func on_focus_amount_changed(amount: float, _maximum: float) -> void:
	_focus = amount
	if _state == State.CHOOSING and is_node_ready():
		_canvas.queue_redraw()


## Da collegare al segnale techniques_ready della squadra.
func on_techniques_ready(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owners = owners
	_owner_slots = owner_slots
	_refresh()


## Da collegare al segnale monster_names_changed della squadra: negli
## spicchi il nome del mostro è quello del suo stadio.
func on_monster_names_changed(names: PackedStringArray) -> void:
	_names = names
	_refresh()


## Da collegare al segnale technique_confirmed della mira: si torna alla ruota
## per scegliere la prossima.
func on_technique_confirmed(_slot: int, _a: Vector2, _b: Vector2) -> void:
	if _state == State.CHOSEN:
		_chosen = -1
		_hovered = -1
		_state = State.CHOOSING
		_refresh()


## Da collegare al segnale technique_queue_changed della squadra.
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	_queue = slots
	_refresh()


## Da collegare al segnale technique_cooldowns_changed della squadra.
func on_technique_cooldowns_changed(remaining: PackedFloat32Array) -> void:
	_cooldowns = remaining
	if _state == State.CHOOSING and is_node_ready():
		_canvas.queue_redraw()


func _refresh() -> void:
	if not is_node_ready():
		return
	_canvas.visible = _state == State.CHOOSING
	_hint.visible = _state != State.HIDDEN
	match _state:
		State.CHOOSING:
			if _queue.is_empty():
				_hint.text = "Clic sinistro: scegli una tecnica     Spazio: esci dal Focus"
			else:
				_hint.text = "In coda: %d     Clic sinistro: scegline un'altra     Clic destro: togli l'ultima     Spazio: esci e lancia" % _queue.size()
		State.CHOSEN:
			_hint.text = "%s (%s)     Clic sinistro: conferma, costa %d Focus     Clic destro: torna alla ruota" % [
				_techniques[_chosen].display_name, _monster_name(_chosen), int(time_config.focus_cost_per_technique)]
	_canvas.queue_redraw()


# Una tecnica si può scegliere se è pronta, il suo mostro non ne ha già una in
# coda e c'è abbastanza Focus per pagarla.
func _is_available(slot: int) -> bool:
	return _cooldown_of(slot) <= 0.0 and not _owner_is_queued(slot) \
			and _focus >= time_config.focus_cost_per_technique


# Il mostro di questa tecnica ha già una tecnica in coda?
func _owner_is_queued(slot: int) -> bool:
	if slot >= _owner_slots.size():
		return false
	for queued: int in _queue:
		if _owner_slots[queued] == _owner_slots[slot]:
			return true
	return false


func _cooldown_of(slot: int) -> float:
	return _cooldowns[slot] if slot < _cooldowns.size() else 0.0


# Perché una tecnica non si può scegliere, oppure "pronta".
func _status_of(slot: int) -> String:
	var place: int = _queue.find(slot)
	if place != -1:
		return "in coda (%d)" % (place + 1)
	if _owner_is_queued(slot):
		return "mostro in attesa"
	var left: float = _cooldown_of(slot)
	if left > 0.0:
		return "%.1f s" % left
	if _focus < time_config.focus_cost_per_technique:
		return "serve %d Focus" % int(time_config.focus_cost_per_technique)
	return "pronta"


# --- Geometria: gli spicchi partono dall'alto e girano in senso orario -------

func _center() -> Vector2:
	return _canvas.size * 0.5


func _slot_angle() -> float:
	return TAU / maxi(_techniques.size(), 1)


# Lo spicchio sotto un punto dello schermo, o -1 se non ce n'è nessuno.
func _slot_at(point: Vector2) -> int:
	if _techniques.is_empty():
		return -1
	var from_center: Vector2 = point - _center()
	var distance: float = from_center.length()
	if distance < INNER_RADIUS or distance > OUTER_RADIUS:
		return -1
	var angle: float = fposmod(from_center.angle() + PI * 0.5, TAU)
	return mini(int(angle / _slot_angle()), _techniques.size() - 1)


# Punto a un certo angolo (0 = in alto, senso orario) e distanza dal centro.
func _polar(angle: float, radius: float) -> Vector2:
	return _center() + Vector2.from_angle(angle - PI * 0.5) * radius


func _draw_wheel() -> void:
	var count: int = _techniques.size()
	if count == 0:
		return
	var font: Font = ThemeDB.fallback_font
	var slot_angle: float = _slot_angle()
	for slot: int in count:
		var technique: TechniqueData = _techniques[slot]
		var available: bool = _is_available(slot)
		var hovered: bool = slot == _hovered
		# Più spazio dove cambia il mostro, meno tra le due tecniche dello stesso.
		var gap_before: float = deg_to_rad(OWNER_GAP_DEGREES if _owners[slot] != _owners[(slot - 1 + count) % count] else SLOT_GAP_DEGREES) * 0.5
		var gap_after: float = deg_to_rad(OWNER_GAP_DEGREES if _owners[slot] != _owners[(slot + 1) % count] else SLOT_GAP_DEGREES) * 0.5
		var start: float = slot * slot_angle + gap_before
		var end: float = (slot + 1) * slot_angle - gap_after
		# Spicchio.
		var points: PackedVector2Array = PackedVector2Array()
		for k: int in ARC_STEPS + 1:
			points.append(_polar(lerpf(start, end, float(k) / ARC_STEPS), OUTER_RADIUS))
		for k: int in ARC_STEPS + 1:
			points.append(_polar(lerpf(end, start, float(k) / ARC_STEPS), INNER_RADIUS))
		var fill: Color = Color(0.0, 0.0, 0.0, 0.6)
		if hovered and available:
			fill = Color(technique.type.color, 0.55)
		elif not available:
			fill = Color(0.12, 0.12, 0.12, 0.75)
		_canvas.draw_colored_polygon(points, fill)
		# Bordo esterno del colore del tipo.
		var edge: Color = technique.type.color if available else Color(technique.type.color, 0.3)
		_canvas.draw_arc(_center(), OUTER_RADIUS, start - PI * 0.5, end - PI * 0.5, ARC_STEPS, edge, 8.0 if hovered and available else 5.0, true)
		# Testi al centro dello spicchio.
		var middle: Vector2 = _polar((start + end) * 0.5, (INNER_RADIUS + OUTER_RADIUS) * 0.5)
		var text_color: Color = Color.WHITE if available else Color(1.0, 1.0, 1.0, 0.45)
		# I nomi lunghi rimpiccioliscono per stare nello spicchio.
		var room: float = 2.0 * (INNER_RADIUS + OUTER_RADIUS) * 0.5 * sin((end - start) * 0.5) * 0.92
		_draw_centered(font, middle + Vector2(0.0, -22.0), _monster_name(slot), 16, Color(text_color, text_color.a * 0.7), room)
		_draw_centered(font, middle + Vector2(0.0, 6.0), technique.display_name, 24, text_color, room)
		var status_color: Color = Color(0.6, 1.0, 0.6) if available else Color(1.0, 0.75, 0.4)
		_draw_centered(font, middle + Vector2(0.0, 32.0), _status_of(slot), 18, status_color)


func _draw_centered(font: Font, at: Vector2, text: String, size: int, color: Color, room: float = 320.0) -> void:
	var width: float = 320.0
	while size > MIN_FONT_SIZE and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		size -= 1
	_canvas.draw_string_outline(font, at - Vector2(width * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_CENTER, width, size, 6, Color(0.0, 0.0, 0.0, color.a))
	_canvas.draw_string(font, at - Vector2(width * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)


# Il nome del mostro della tecnica slot: quello del suo stadio, se è arrivato.
func _monster_name(slot: int) -> String:
	if slot < _owner_slots.size() and _owner_slots[slot] < _names.size():
		return _names[_owner_slots[slot]]
	return _owners[slot].display_name
