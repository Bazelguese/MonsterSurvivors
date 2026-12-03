class_name TechniqueWheel
extends CanvasLayer
## La ruota delle tecniche, a due livelli (deciso da Davide il 2026-12-02):
## a Focus aperto si apre sui mostri della squadra; scelto un mostro mostra le
## sue tecniche. Sta sul lato destro dello schermo, così il mostro inquadrato
## dalla camera resta libero a sinistra. Gira a tempo reale.
##
## Comandi:
## - mostri: passare col mouse su uno spicchio lo mette in evidenza; clic
##   sinistro, o i tasti 1, 2, 3, aprono le sue tecniche; A e D passano al
##   mostro accanto; clic destro toglie dalla coda l'ultima tecnica confermata.
## - tecniche: clic sinistro sceglie; A, D, 1, 2, 3 passano alle tecniche di un
##   altro mostro; clic destro torna ai mostri.
## - tecnica scelta (si mira): clic destro torna alle tecniche; A, D, 1, 2, 3
##   annullano la mira e passano a un altro mostro.

## Il giocatore ha scelto una tecnica (slot = posizione nell'elenco della squadra).
signal technique_chosen(slot: int)
## Il giocatore ha annullato la scelta, oppure il Focus si è chiuso.
signal choice_cancelled
## Il giocatore vuole togliere dalla coda l'ultima tecnica confermata.
signal unqueue_requested
## Il mostro da mettere in risalto (slot della squadra; -1 = nessuno, ruota chiusa).
## reach = quanto terreno attorno al mostro serve vedere (la gittata della
## tecnica che si sta mirando); 0 = basta il mostro, la ruota è aperta.
signal spotlight_changed(monster: int, reach: float)

enum State { HIDDEN, MONSTERS, TECHNIQUES, CHOSEN }

# Misure della ruota, in pixel dello schermo di riferimento (1920x1080).
const INNER_RADIUS: float = 110.0
const OUTER_RADIUS: float = 300.0
## Distanza del bordo della ruota dal lato destro dello schermo.
const RIGHT_MARGIN: float = 70.0
const ARC_STEPS: int = 16
## Spazio vuoto tra due spicchi, in gradi.
const SLOT_GAP_DEGREES: float = 3.0
## Tasti dei mostri: technique_1 è il primo mostro, e così via.
const MONSTER_KEYS: int = 3

## Da qui si legge quanto Focus costa una tecnica.
@export var time_config: TimeConfig

@onready var _canvas: Control = %Canvas
@onready var _hint: Label = %Hint

var _state: State = State.HIDDEN
var _techniques: Array[TechniqueData] = []
var _owners: Array[MonsterData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _cooldowns: PackedFloat32Array = PackedFloat32Array()
var _queue: PackedInt32Array = PackedInt32Array()
var _focus: float = 0.0
# I mostri della squadra, uno per slot, e le loro tecniche (slot dell'elenco tecniche).
var _monsters: Array[MonsterData] = []
var _monster_techniques: Array[PackedInt32Array] = []
var _current: int = 0  # il mostro in evidenza
var _hovered: int = -1  # spicchio sotto il mouse (mostro o tecnica, secondo lo stato)
var _chosen: int = -1


func _ready() -> void:
	_canvas.draw.connect(_draw_wheel)
	_refresh()


func _input(event: InputEvent) -> void:
	if _state == State.HIDDEN:
		return
	if event is InputEventMouse and _state != State.CHOSEN:
		var local: InputEventMouse = _canvas.make_input_local(event) as InputEventMouse
		var hovered: int = _slice_at(local.position)
		if hovered != _hovered:
			_hovered = hovered
			# Sui mostri, passarci sopra col mouse li mette già in evidenza.
			if _state == State.MONSTERS and _hovered != -1:
				_set_current(_hovered)
			_canvas.queue_redraw()
	if event.is_action_pressed(&"focus_confirm"):
		_on_confirm()
	elif event.is_action_pressed(&"focus_cancel"):
		_on_cancel()
	elif event.is_action_pressed(&"move_left"):
		_step_monster(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"move_right"):
		_step_monster(1)
		get_viewport().set_input_as_handled()
	else:
		for k: int in mini(MONSTER_KEYS, _monsters.size()):
			if event.is_action_pressed(StringName("technique_%d" % (k + 1))):
				_open_monster(k)
				get_viewport().set_input_as_handled()
				return


func _on_confirm() -> void:
	if _hovered == -1:
		return
	match _state:
		State.MONSTERS:
			_open_monster(_hovered)
			get_viewport().set_input_as_handled()
		State.TECHNIQUES:
			var slot: int = _monster_techniques[_current][_hovered]
			if _is_available(slot):
				_chosen = slot
				_state = State.CHOSEN
				_refresh()
				technique_chosen.emit(_chosen)
				get_viewport().set_input_as_handled()


func _on_cancel() -> void:
	match _state:
		State.CHOSEN:
			_cancel_choice(State.TECHNIQUES)
			get_viewport().set_input_as_handled()
		State.TECHNIQUES:
			_state = State.MONSTERS
			_hovered = -1
			_refresh()
			get_viewport().set_input_as_handled()
		State.MONSTERS:
			if not _queue.is_empty():
				unqueue_requested.emit()
				get_viewport().set_input_as_handled()


## Da collegare al segnale focus_changed del sistema Tempo.
func on_focus_changed(active: bool) -> void:
	var had_choice: bool = _state == State.CHOSEN
	_state = State.MONSTERS if active else State.HIDDEN
	_chosen = -1
	_hovered = -1
	if active:
		_current = _next_free_monster(0)
	_refresh()
	if had_choice:
		choice_cancelled.emit()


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
	_monsters.clear()
	_monster_techniques.clear()
	for slot: int in techniques.size():
		var monster: int = owner_slots[slot]
		while _monsters.size() <= monster:
			_monsters.append(null)
			_monster_techniques.append(PackedInt32Array())
		_monsters[monster] = owners[slot]
		_monster_techniques[monster].append(slot)
	_refresh()


## Da collegare al segnale technique_confirmed della mira: si torna ai mostri,
## sul prossimo che non ha ancora una tecnica in coda.
func on_technique_confirmed(_slot: int, _a: Vector2, _b: Vector2) -> void:
	if _state == State.CHOSEN:
		_chosen = -1
		_hovered = -1
		_state = State.MONSTERS
		_refresh()


## Da collegare al segnale technique_queue_changed della squadra.
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	_queue = slots
	# Appena messa in coda una tecnica, l'evidenza passa al prossimo mostro libero.
	if _state == State.MONSTERS and _monster_is_queued(_current):
		_current = _next_free_monster(_current)
	_refresh()


## Da collegare al segnale technique_cooldowns_changed della squadra.
func on_technique_cooldowns_changed(remaining: PackedFloat32Array) -> void:
	_cooldowns = remaining
	if _state != State.HIDDEN and is_node_ready():
		_canvas.queue_redraw()


# --- Stato ------------------------------------------------------------------

# Apre le tecniche di un mostro (anche annullando una mira in corso).
func _open_monster(monster: int) -> void:
	if monster < 0 or monster >= _monsters.size():
		return
	if _state == State.CHOSEN:
		_cancel_choice(State.TECHNIQUES)
	_current = monster
	_state = State.TECHNIQUES
	_hovered = -1
	_refresh()


# A e D: il mostro accanto. Nelle tecniche resta nelle tecniche.
func _step_monster(direction: int) -> void:
	if _monsters.is_empty():
		return
	var next: int = posmod(_current + direction, _monsters.size())
	if _state == State.MONSTERS:
		_hovered = -1
		_set_current(next)
	else:
		_open_monster(next)


func _cancel_choice(back_to: State) -> void:
	_chosen = -1
	_hovered = -1
	_state = back_to
	_refresh()
	choice_cancelled.emit()


func _set_current(monster: int) -> void:
	if monster == _current:
		return
	_current = monster
	_refresh()


# Il primo mostro senza tecnica in coda, a partire da from (compreso).
func _next_free_monster(from: int) -> int:
	var count: int = _monsters.size()
	for k: int in count:
		var monster: int = (from + k) % count
		if not _monster_is_queued(monster):
			return monster
	return clampi(from, 0, maxi(count - 1, 0))


func _refresh() -> void:
	if not is_node_ready():
		return
	_canvas.visible = _state == State.MONSTERS or _state == State.TECHNIQUES
	_hint.visible = _state != State.HIDDEN
	match _state:
		State.MONSTERS:
			if _queue.is_empty():
				_hint.text = "Scegli un mostro: clic, 1 2 3, A D     Spazio: esci dal Focus"
			else:
				_hint.text = "In coda: %d     Scegli un mostro: clic, 1 2 3, A D     Clic destro: togli l'ultima     Spazio: esci e lancia" % _queue.size()
		State.TECHNIQUES:
			_hint.text = "%s: scegli una tecnica     A D: altro mostro     Clic destro: torna ai mostri" % _monsters[_current].display_name
		State.CHOSEN:
			_hint.text = "%s (%s)     Clic sinistro: conferma, costa %d Focus     Clic destro: torna alle tecniche" % [
				_techniques[_chosen].display_name, _owners[_chosen].display_name, int(time_config.focus_cost_per_technique)]
	_canvas.queue_redraw()
	_emit_spotlight()


func _emit_spotlight() -> void:
	if _state == State.HIDDEN or _monsters.is_empty():
		spotlight_changed.emit(-1, 0.0)
	elif _state == State.CHOSEN:
		var technique: TechniqueData = _techniques[_chosen]
		var reach: float = technique.attack_range
		if technique.shape == TechniqueData.Shape.NO_AIM:
			reach = maxf(technique.radius, 0.0)
		spotlight_changed.emit(_owner_slots[_chosen], reach)
	else:
		spotlight_changed.emit(_current, 0.0)


# Una tecnica si può scegliere se è pronta, il suo mostro non ne ha già una in
# coda e c'è abbastanza Focus per pagarla.
func _is_available(slot: int) -> bool:
	return _cooldown_of(slot) <= 0.0 and not _monster_is_queued(_owner_slots[slot]) \
			and _focus >= time_config.focus_cost_per_technique


func _monster_is_queued(monster: int) -> bool:
	for queued: int in _queue:
		if queued < _owner_slots.size() and _owner_slots[queued] == monster:
			return true
	return false


func _cooldown_of(slot: int) -> float:
	return _cooldowns[slot] if slot < _cooldowns.size() else 0.0


# Perché una tecnica non si può scegliere, oppure "pronta".
func _technique_status(slot: int) -> String:
	var place: int = _queue.find(slot)
	if place != -1:
		return "in coda (%d)" % (place + 1)
	if _monster_is_queued(_owner_slots[slot]):
		return "mostro in attesa"
	var left: float = _cooldown_of(slot)
	if left > 0.0:
		return "%.1f s" % left
	if _focus < time_config.focus_cost_per_technique:
		return "serve %d Focus" % int(time_config.focus_cost_per_technique)
	return "pronta"


# Lo stato di un mostro: in coda, quante tecniche ha pronte.
func _monster_status(monster: int) -> String:
	for place: int in _queue.size():
		if _owner_slots[_queue[place]] == monster:
			return "in coda (%d)" % (place + 1)
	var ready: int = 0
	for slot: int in _monster_techniques[monster]:
		if _cooldown_of(slot) <= 0.0:
			ready += 1
	if ready == 0:
		return "in ricarica"
	return "%d %s" % [ready, "pronta" if ready == 1 else "pronte"]


# --- Geometria: gli spicchi partono dall'alto e girano in senso orario -------

func _center() -> Vector2:
	return Vector2(_canvas.size.x - OUTER_RADIUS - RIGHT_MARGIN, _canvas.size.y * 0.5)


func _slice_count() -> int:
	if _state == State.MONSTERS:
		return _monsters.size()
	if _state == State.TECHNIQUES and _current < _monster_techniques.size():
		return _monster_techniques[_current].size()
	return 0


# Lo spicchio sotto un punto dello schermo, o -1 se non ce n'è nessuno.
func _slice_at(point: Vector2) -> int:
	var count: int = _slice_count()
	if count == 0:
		return -1
	var from_center: Vector2 = point - _center()
	var distance: float = from_center.length()
	if distance < INNER_RADIUS or distance > OUTER_RADIUS:
		return -1
	var angle: float = fposmod(from_center.angle() + PI * 0.5, TAU)
	return mini(int(angle / (TAU / count)), count - 1)


# Punto a un certo angolo (0 = in alto, senso orario) e distanza dal centro.
func _polar(angle: float, radius: float) -> Vector2:
	return _center() + Vector2.from_angle(angle - PI * 0.5) * radius


func _draw_wheel() -> void:
	var count: int = _slice_count()
	if count == 0:
		return
	var font: Font = ThemeDB.fallback_font
	var slice_angle: float = TAU / count
	var gap: float = deg_to_rad(SLOT_GAP_DEGREES) * 0.5
	for k: int in count:
		var color: Color
		var available: bool
		var highlighted: bool
		var top_text: String
		var main_text: String
		var status: String
		if _state == State.MONSTERS:
			var monster: MonsterData = _monsters[k]
			color = monster.primary_type.color
			available = not _monster_is_queued(k)
			highlighted = k == _current
			top_text = "%d" % (k + 1)
			main_text = monster.display_name
			status = _monster_status(k)
		else:
			var slot: int = _monster_techniques[_current][k]
			var technique: TechniqueData = _techniques[slot]
			color = technique.type.color
			available = _is_available(slot)
			highlighted = k == _hovered and available
			top_text = technique.type.display_name
			main_text = technique.display_name
			status = _technique_status(slot)
		var start: float = k * slice_angle + gap
		var end: float = (k + 1) * slice_angle - gap
		# Spicchio scuro; quello in evidenza si accende del colore dell'elemento,
		# più forte verso l'esterno.
		var points: PackedVector2Array = PackedVector2Array()
		var colors: PackedColorArray = PackedColorArray()
		var inner: Color = OrnateUi.PANEL
		var outer: Color = OrnateUi.PANEL
		if highlighted:
			inner = Color(color.darkened(0.55), 0.85)
			outer = Color(color.lerp(Color.WHITE, 0.1), 0.75)
		elif not available:
			inner = Color(0.08, 0.08, 0.1, 0.8)
			outer = inner
		for step: int in ARC_STEPS + 1:
			points.append(_polar(lerpf(start, end, float(step) / ARC_STEPS), OUTER_RADIUS))
			colors.append(outer)
		for step: int in ARC_STEPS + 1:
			points.append(_polar(lerpf(end, start, float(step) / ARC_STEPS), INNER_RADIUS))
			colors.append(inner)
		_canvas.draw_polygon(points, colors)
		# Filo dorato sui due archi; quello in evidenza ha anche un alone fuori.
		var gold: Color = OrnateUi.GOLD if available else OrnateUi.GOLD_DIM * Color(1.0, 1.0, 1.0, 0.5)
		if highlighted:
			for glow: int in 3:
				_canvas.draw_arc(_center(), OUTER_RADIUS + 4.0 + glow * 4.0, start - PI * 0.5, end - PI * 0.5, ARC_STEPS, Color(color.lerp(Color.WHITE, 0.4), 0.28 - glow * 0.08), 4.0, true)
		_canvas.draw_arc(_center(), OUTER_RADIUS, start - PI * 0.5, end - PI * 0.5, ARC_STEPS, gold, 2.0, true)
		_canvas.draw_arc(_center(), OUTER_RADIUS - 6.0, start - PI * 0.5, end - PI * 0.5, ARC_STEPS, Color(gold, gold.a * 0.5), 1.0, true)
		_canvas.draw_arc(_center(), INNER_RADIUS, start - PI * 0.5, end - PI * 0.5, ARC_STEPS, Color(gold, gold.a * 0.7), 1.5, true)
		# Un rombo del colore dell'elemento in cima allo spicchio.
		OrnateUi.diamond(_canvas, _polar((start + end) * 0.5, OUTER_RADIUS), 7.0 if highlighted else 5.0, color.lerp(Color.WHITE, 0.2) if available else Color(color, 0.35))
		# Testi al centro dello spicchio.
		var middle: Vector2 = _polar((start + end) * 0.5, (INNER_RADIUS + OUTER_RADIUS) * 0.5)
		var text_color: Color = OrnateUi.TEXT if available else Color(OrnateUi.TEXT, 0.4)
		_draw_centered(font, middle + Vector2(0.0, -24.0), top_text, 16, Color(OrnateUi.GOLD, text_color.a))
		_draw_centered(font, middle + Vector2(0.0, 6.0), main_text, 24, text_color)
		var status_color: Color = Color(0.75, 0.95, 0.7) if available else Color(0.95, 0.75, 0.5, 0.85)
		_draw_centered(font, middle + Vector2(0.0, 32.0), status, 18, status_color)
	# Al centro: un disco scuro con il filo dorato e che cosa si sta scegliendo.
	_canvas.draw_circle(_center(), INNER_RADIUS - 8.0, OrnateUi.PANEL)
	_canvas.draw_arc(_center(), INNER_RADIUS - 8.0, 0.0, TAU, 48, OrnateUi.GOLD_DIM, 1.0, true)
	var title: String = "Mostro" if _state == State.MONSTERS else _monsters[_current].display_name
	_draw_centered(font, _center() + Vector2(0.0, 8.0), title, 24, OrnateUi.TEXT)
	OrnateUi.rule(_canvas, _center() + Vector2(0.0, 26.0), 60.0, OrnateUi.GOLD)


func _draw_centered(font: Font, at: Vector2, text: String, size: int, color: Color) -> void:
	var width: float = 320.0
	OrnateUi.text(_canvas, font, at - Vector2(width * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)
