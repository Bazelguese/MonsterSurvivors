class_name TechniqueWheel
extends CanvasLayer
## La ruota del Focus, a due livelli: compare a Focus aperto, attorno al
## centro dello schermo.
## 1. Si apre sui mostri della squadra, uno spicchio per mostro.
## 2. Scelto un mostro, mostra le sue tecniche (da 1 a 4), uno spicchio l'una.
## Il mostro si sceglie col clic sul suo spicchio, coi tasti 1, 2, 3 (azioni
## pick_1-3) o passando al mostro accanto con A e D (wheel_previous e
## wheel_next): i tasti valgono a ogni livello. Clic su una tecnica: la sceglie
## e si passa alla mira. Il clic destro torna indietro di un livello (dalla mira
## alle tecniche, dalle tecniche ai mostri); sui mostri toglie dalla coda
## l'ultima tecnica confermata. Confermata una tecnica si torna ai mostri.
## Gira a tempo reale.

## Il giocatore ha scelto una tecnica (slot = posizione nell'elenco della squadra).
signal technique_chosen(slot: int)
## Il giocatore ha annullato la scelta, oppure il Focus si è chiuso.
signal choice_cancelled
## Il giocatore vuole togliere dalla coda l'ultima tecnica confermata.
signal unqueue_requested
## La ruota mostra le tecniche del mostro monster (-1 = è tornata sui mostri
## o si è chiusa).
signal monster_selected(monster: int)

enum State { HIDDEN, MONSTERS, TECHNIQUES, AIMING }

# Misure della ruota, in pixel dello schermo di riferimento (1920x1080).
const INNER_RADIUS: float = 120.0
const OUTER_RADIUS: float = 330.0
## Il centro della ruota sta un po' sopra il centro dello schermo, per non
## coprire le caselle dei mostri dell'HUD in basso.
const CENTER_OFFSET: Vector2 = Vector2(0.0, -40.0)
const ARC_STEPS: int = 16
## Spazio vuoto tra due spicchi, in gradi.
const SLOT_GAP_DEGREES: float = 3.0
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
# Spicchio sotto il cursore: un mostro (livello dei mostri) o la posizione
# della tecnica fra quelle del mostro aperto (livello delle tecniche).
var _hovered: int = -1
var _chosen: int = -1  # slot della tecnica in mira
var _monster: int = -1  # mostro aperto (-1 = livello dei mostri)
var _last_monster: int = -1  # l'ultimo mostro aperto in questo Focus, per A e D
var _paused: bool = false  # si sta scegliendo una carta di level-up


func _ready() -> void:
	_canvas.draw.connect(_draw_wheel)
	_refresh()


func _input(event: InputEvent) -> void:
	if _state == State.HIDDEN or _paused:
		return
	if event is InputEventMouse:
		var local: InputEventMouse = _canvas.make_input_local(event) as InputEventMouse
		_set_hovered(_sector_at(local.position) if _state != State.AIMING else -1)
	if event.is_action_pressed(&"focus_confirm"):
		if _state == State.MONSTERS and _hovered != -1:
			_open_monster(_hovered)
			get_viewport().set_input_as_handled()
		elif _state == State.TECHNIQUES and _hovered != -1:
			var slot: int = _slots_of(_monster)[_hovered]
			if _is_available(slot):
				_chosen = slot
				_state = State.AIMING
				_hovered = -1
				_refresh()
				technique_chosen.emit(slot)
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"focus_cancel"):
		_go_back()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"wheel_previous") or event.is_action_pressed(&"wheel_next"):
		var count: int = _monster_count()
		if count > 0:
			var step: int = 1 if event.is_action_pressed(&"wheel_next") else -1
			var from: int = _monster if _monster != -1 else _last_monster
			# Senza un mostro di partenza, D apre il primo e A l'ultimo.
			var target: int = posmod(from + step, count) if from != -1 else (0 if step > 0 else count - 1)
			_open_monster(target)
		get_viewport().set_input_as_handled()
	else:
		for k: int in _monster_count():
			if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
				_open_monster(k)
				get_viewport().set_input_as_handled()
				return


## Da collegare al segnale focus_changed del sistema Tempo.
func on_focus_changed(active: bool) -> void:
	var had_choice: bool = _state == State.AIMING
	var had_monster: bool = _monster != -1
	_state = State.MONSTERS if active else State.HIDDEN
	_chosen = -1
	_hovered = -1
	_monster = -1
	_last_monster = -1
	_refresh()
	if had_choice:
		choice_cancelled.emit()
	if had_monster:
		monster_selected.emit(-1)


## Da collegare al segnale level_up_changed della progressione: mentre si
## sceglie una carta la ruota si nasconde e non prende né clic né tasti.
func on_level_up_changed(active: bool) -> void:
	_paused = active
	_refresh()


## Da collegare al segnale focus_amount_changed del sistema Tempo.
func on_focus_amount_changed(amount: float, _maximum: float) -> void:
	_focus = amount
	if _state != State.HIDDEN and is_node_ready():
		_canvas.queue_redraw()


## Da collegare al segnale techniques_ready della squadra.
func on_techniques_ready(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owners = owners
	_owner_slots = owner_slots
	_refresh()


## Da collegare al segnale monster_names_changed della squadra: nella ruota
## il nome del mostro è quello del suo stadio.
func on_monster_names_changed(names: PackedStringArray) -> void:
	_names = names
	_refresh()


## Da collegare al segnale technique_confirmed della mira: si torna ai mostri
## per scegliere la prossima.
func on_technique_confirmed(_slot: int, _a: Vector2, _b: Vector2) -> void:
	if _state == State.AIMING:
		_chosen = -1
		_hovered = -1
		_last_monster = _monster
		_monster = -1
		_state = State.MONSTERS
		_refresh()
		monster_selected.emit(-1)


## Da collegare al segnale technique_queue_changed della squadra.
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	_queue = slots
	_refresh()


## Da collegare al segnale technique_cooldowns_changed della squadra.
func on_technique_cooldowns_changed(remaining: PackedFloat32Array) -> void:
	_cooldowns = remaining
	if _state != State.HIDDEN and is_node_ready():
		_canvas.queue_redraw()


# Apre le tecniche del mostro monster (anche dalla mira: la scelta si annulla).
func _open_monster(monster: int) -> void:
	if _state == State.AIMING:
		_chosen = -1
		choice_cancelled.emit()
	_state = State.TECHNIQUES
	_monster = monster
	_last_monster = monster
	_hovered = -1
	_refresh()
	monster_selected.emit(monster)


# Clic destro: dalla mira alle tecniche, dalle tecniche ai mostri; sui mostri
# toglie dalla coda l'ultima tecnica.
func _go_back() -> void:
	match _state:
		State.AIMING:
			_chosen = -1
			_state = State.TECHNIQUES
			_hovered = -1
			_refresh()
			choice_cancelled.emit()
		State.TECHNIQUES:
			_monster = -1
			_state = State.MONSTERS
			_hovered = -1
			_refresh()
			monster_selected.emit(-1)
		State.MONSTERS:
			if not _queue.is_empty():
				unqueue_requested.emit()


func _set_hovered(sector: int) -> void:
	if sector != _hovered:
		_hovered = sector
		_canvas.queue_redraw()


func _refresh() -> void:
	if not is_node_ready():
		return
	_canvas.visible = (_state == State.MONSTERS or _state == State.TECHNIQUES) and not _paused
	_hint.visible = _state != State.HIDDEN and not _paused
	var keys: String = "1-%d" % _monster_count() if _monster_count() > 1 else "1"
	match _state:
		State.MONSTERS:
			if _queue.is_empty():
				_hint.text = "Scegli un mostro: clic, tasti %s o A / D     Spazio: esci dal Focus" % keys
			else:
				_hint.text = "In coda: %d     Scegli un mostro: clic, %s o A / D     Clic destro: togli l'ultima     Spazio: esci e lancia" % [_queue.size(), keys]
		State.TECHNIQUES:
			_hint.text = "%s: clic su una tecnica     A / D: mostro accanto     Clic destro: torna ai mostri" % _name_of_monster(_monster)
		State.AIMING:
			_hint.text = "%s (%s)     Clic sinistro: conferma, costa %d Focus     Clic destro: torna alle tecniche" % [
				_techniques[_chosen].display_name, _name_of_monster(_owner_slots[_chosen]), int(time_config.focus_cost_per_technique)]
	_canvas.queue_redraw()


# --- Mostri e tecniche ------------------------------------------------------

func _monster_count() -> int:
	var count: int = 0
	for who: int in _owner_slots:
		count = maxi(count, who + 1)
	return maxi(count, _names.size())


# Gli slot delle tecniche del mostro monster, nell'ordine della squadra.
func _slots_of(monster: int) -> PackedInt32Array:
	var slots: PackedInt32Array = PackedInt32Array()
	for slot: int in _owner_slots.size():
		if _owner_slots[slot] == monster:
			slots.append(slot)
	return slots


# Una tecnica si può scegliere se è pronta, il suo mostro non ne ha già una in
# coda e c'è abbastanza Focus per pagarla.
func _is_available(slot: int) -> bool:
	return _cooldown_of(slot) <= 0.0 and not _is_queued_monster(_owner_slots[slot]) \
			and _focus >= time_config.focus_cost_per_technique


func _is_queued_monster(monster: int) -> bool:
	for queued: int in _queue:
		if queued < _owner_slots.size() and _owner_slots[queued] == monster:
			return true
	return false


func _cooldown_of(slot: int) -> float:
	return _cooldowns[slot] if slot < _cooldowns.size() else 0.0


# Perché una tecnica non si può scegliere, oppure "pronta".
func _status_of(slot: int) -> String:
	var place: int = _queue.find(slot)
	if place != -1:
		return "in coda (%d)" % (place + 1)
	if _is_queued_monster(_owner_slots[slot]):
		return "mostro in coda"
	var left: float = _cooldown_of(slot)
	if left > 0.0:
		return "%.1f s" % left
	if _focus < time_config.focus_cost_per_technique:
		return "serve %d Focus" % int(time_config.focus_cost_per_technique)
	return "pronta"


# Lo stato di un mostro nello spicchio dei mostri, e se ha qualcosa da lanciare.
func _monster_status(monster: int) -> Array:
	for k: int in _queue.size():
		if _owner_slots[_queue[k]] == monster:
			return ["in coda (%d)" % (k + 1), false]
	var slots: PackedInt32Array = _slots_of(monster)
	if slots.is_empty():
		return ["nessuna tecnica", false]
	var ready_count: int = 0
	for slot: int in slots:
		if _cooldown_of(slot) <= 0.0:
			ready_count += 1
	if ready_count == 0:
		return ["in ricarica", false]
	if _focus < time_config.focus_cost_per_technique:
		return ["serve %d Focus" % int(time_config.focus_cost_per_technique), false]
	return ["%d di %d pronte" % [ready_count, slots.size()], true]


# Il nome del mostro: quello del suo stadio, se è arrivato.
func _name_of_monster(monster: int) -> String:
	if monster >= 0 and monster < _names.size():
		return _names[monster]
	for slot: int in _owner_slots.size():
		if _owner_slots[slot] == monster:
			return _owners[slot].display_name
	return ""


func _monster_data(monster: int) -> MonsterData:
	for slot: int in _owner_slots.size():
		if _owner_slots[slot] == monster:
			return _owners[slot]
	return null


# --- Geometria: gli spicchi girano in senso orario; il primo sta a sinistra
# dell'alto (con 2 spicchi a sinistra, con 3 e 4 in alto a sinistra) ---------

func _center() -> Vector2:
	return _canvas.size * 0.5 + CENTER_OFFSET


# Quanti spicchi ci sono al livello in cui è la ruota.
func _sector_count() -> int:
	if _state == State.MONSTERS:
		return _monster_count()
	if _state == State.TECHNIQUES:
		return _slots_of(_monster).size()
	return 0


func _sector_angle() -> float:
	return TAU / maxi(_sector_count(), 1)


# Dove comincia il primo spicchio (0 = in alto, senso orario).
func _first_angle() -> float:
	return -_sector_angle()


# Lo spicchio sotto un punto dello schermo, o -1 se non ce n'è nessuno.
func _sector_at(point: Vector2) -> int:
	var count: int = _sector_count()
	if count == 0:
		return -1
	var from_center: Vector2 = point - _center()
	var distance: float = from_center.length()
	if distance < INNER_RADIUS or distance > OUTER_RADIUS:
		return -1
	var angle: float = fposmod(from_center.angle() + PI * 0.5 - _first_angle(), TAU)
	return mini(int(angle / _sector_angle()), count - 1)


## Cosa mostra la ruota adesso (serve alla scena di prova): "level" (hidden,
## monsters, techniques, aiming), "monster" aperto (-1 = nessuno), "sectors"
## (la scritta principale di ogni spicchio: nomi dei mostri o delle tecniche),
## "available" (se ogni spicchio si può scegliere) e "status" (la riga sotto).
func shown() -> Dictionary:
	var names: PackedStringArray = PackedStringArray()
	var available: Array[bool] = []
	var status: PackedStringArray = PackedStringArray()
	if _state == State.MONSTERS:
		for k: int in _monster_count():
			var info: Array = _monster_status(k)
			names.append(_name_of_monster(k))
			available.append(info[1])
			status.append(info[0])
	elif _state == State.TECHNIQUES:
		for slot: int in _slots_of(_monster):
			names.append(_techniques[slot].display_name)
			available.append(_is_available(slot))
			status.append(_status_of(slot))
	return {"level": ["hidden", "monsters", "techniques", "aiming"][_state], "monster": _monster,
			"sectors": names, "available": available, "status": status, "visible": _canvas.visible}


## Il centro dello spicchio k sullo schermo, al livello in cui è la ruota
## (serve alla scena di prova per cliccarci sopra).
func sector_center(k: int) -> Vector2:
	var angle: float = _first_angle() + (k + 0.5) * _sector_angle()
	return _canvas.get_global_transform_with_canvas() * _polar(angle, (INNER_RADIUS + OUTER_RADIUS) * 0.5)


# Punto a un certo angolo (0 = in alto, senso orario) e distanza dal centro.
func _polar(angle: float, radius: float) -> Vector2:
	return _center() + Vector2.from_angle(angle - PI * 0.5) * radius


func _draw_wheel() -> void:
	var count: int = _sector_count()
	if _state == State.TECHNIQUES:
		_draw_center_title()
	if count == 0:
		return
	var font: Font = ThemeDB.fallback_font
	var slots: PackedInt32Array = _slots_of(_monster) if _state == State.TECHNIQUES else PackedInt32Array()
	for k: int in count:
		var gap: float = deg_to_rad(SLOT_GAP_DEGREES) * 0.5
		var start: float = _first_angle() + k * _sector_angle() + gap
		var end: float = _first_angle() + (k + 1) * _sector_angle() - gap
		var color: Color
		var available: bool
		var lines: Array = []  # [testo, grandezza, colore]
		if _state == State.MONSTERS:
			var data: MonsterData = _monster_data(k)
			color = data.primary_type.color if data != null and data.primary_type != null else Color.WHITE
			var status: Array = _monster_status(k)
			available = status[1]
			var text_color: Color = Color.WHITE if available else Color(1.0, 1.0, 1.0, 0.55)
			lines = [["[%d]" % (k + 1), 20, Color(text_color, text_color.a * 0.75)],
					[_name_of_monster(k), 28, text_color],
					[status[0], 18, Color(0.6, 1.0, 0.6) if available else (Color(0.6, 0.9, 1.0) if _is_queued_monster(k) else Color(1.0, 0.75, 0.4))]]
		else:
			var slot: int = slots[k]
			var technique: TechniqueData = _techniques[slot]
			color = technique.type.color
			available = _is_available(slot)
			var text_color: Color = Color.WHITE if available else Color(1.0, 1.0, 1.0, 0.45)
			lines = [[technique.type.display_name, 16, Color(text_color, text_color.a * 0.7)],
					[technique.display_name, 24, text_color],
					[_status_of(slot), 18, Color(0.6, 1.0, 0.6) if available else (Color(0.6, 0.9, 1.0) if _queue.has(slot) else Color(1.0, 0.75, 0.4))]]
		var hovered: bool = k == _hovered
		# Spicchio.
		var points: PackedVector2Array = PackedVector2Array()
		for step: int in ARC_STEPS + 1:
			points.append(_polar(lerpf(start, end, float(step) / ARC_STEPS), OUTER_RADIUS))
		for step: int in ARC_STEPS + 1:
			points.append(_polar(lerpf(end, start, float(step) / ARC_STEPS), INNER_RADIUS))
		var fill: Color = Color(0.0, 0.0, 0.0, 0.6)
		# Sui mostri si può aprire anche uno che non ha niente da lanciare
		# (per vedere le sue tecniche): si illumina, ma più tenue.
		if hovered and (available or _state == State.MONSTERS):
			fill = Color(color, 0.55 if available else 0.3)
		elif not available:
			fill = Color(0.12, 0.12, 0.12, 0.75)
		_canvas.draw_colored_polygon(points, fill)
		# Bordo esterno del colore dell'elemento.
		var edge: Color = color if available else Color(color, 0.3)
		_canvas.draw_arc(_center(), OUTER_RADIUS, start - PI * 0.5, end - PI * 0.5, ARC_STEPS, edge, 8.0 if hovered else 5.0, true)
		# Testi al centro dello spicchio; i nomi lunghi rimpiccioliscono.
		var middle: Vector2 = _polar((start + end) * 0.5, (INNER_RADIUS + OUTER_RADIUS) * 0.5)
		var room: float = minf(2.0 * (INNER_RADIUS + OUTER_RADIUS) * 0.5 * sin(minf(end - start, PI) * 0.5) * 0.92, OUTER_RADIUS - INNER_RADIUS + 60.0)
		var offsets: Array[float] = [-28.0, 4.0, 32.0]
		for line: int in lines.size():
			_draw_centered(font, middle + Vector2(0.0, offsets[line]), lines[line][0], lines[line][1], lines[line][2], room)


# Al livello delle tecniche, nel buco della ruota: il tasto e il nome del
# mostro aperto, col colore del suo elemento.
func _draw_center_title() -> void:
	var font: Font = ThemeDB.fallback_font
	var data: MonsterData = _monster_data(_monster)
	var color: Color = data.primary_type.color.lightened(0.35) if data != null and data.primary_type != null else Color.WHITE
	_canvas.draw_circle(_center(), INNER_RADIUS - 8.0, Color(0.0, 0.0, 0.0, 0.55))
	_canvas.draw_arc(_center(), INNER_RADIUS - 8.0, 0.0, TAU, 48, color, 4.0, true)
	_draw_centered(font, _center() + Vector2(0.0, -14.0), "[%d]" % (_monster + 1), 20, Color(1.0, 1.0, 1.0, 0.75), 2.0 * INNER_RADIUS - 30.0)
	_draw_centered(font, _center() + Vector2(0.0, 16.0), _name_of_monster(_monster), 24, color, 2.0 * INNER_RADIUS - 30.0)
	_draw_centered(font, _center() + Vector2(0.0, 42.0), "A  <     >  D", 16, Color(1.0, 1.0, 1.0, 0.6), 2.0 * INNER_RADIUS - 30.0)


func _draw_centered(font: Font, at: Vector2, text: String, size: int, color: Color, room: float = 320.0) -> void:
	var width: float = 320.0
	while size > MIN_FONT_SIZE and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		size -= 1
	_canvas.draw_string_outline(font, at - Vector2(width * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_CENTER, width, size, 6, Color(0.0, 0.0, 0.0, color.a))
	_canvas.draw_string(font, at - Vector2(width * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)
