class_name TechniqueWheel
extends CanvasLayer
## La ruota del Focus, a due livelli (deciso da Davide il 2026-12-02):
## a Focus aperto si apre sui mostri della squadra; scelto un mostro mostra le
## sue tecniche (da 1 a 4: 2, 3 o 4 a seconda dello stadio). Sta sul lato
## destro dello schermo, così il mostro inquadrato dalla camera resta libero a
## sinistra. Gira a tempo reale.
##
## Comandi:
## - mostri: passare col mouse su uno spicchio lo mette in evidenza (la camera
##   ci va sopra); clic sinistro, i tasti 1, 2, 3 (azioni pick_1-3) o A e D
##   (wheel_previous e wheel_next) aprono le tecniche di un mostro; A e D
##   partono dall'ultimo mostro aperto (all'apertura del Focus D apre il primo
##   e A l'ultimo); clic destro toglie dalla coda l'ultima tecnica confermata.
## - tecniche: clic sinistro sceglie e si passa alla mira; A, D, 1, 2, 3
##   passano alle tecniche di un altro mostro; clic destro torna ai mostri.
## - tecnica scelta (si mira): clic destro torna alle tecniche; A, D, 1, 2, 3
##   annullano la mira e passano a un altro mostro.
## Confermata una tecnica si torna ai mostri, sul prossimo senza tecnica in coda.
## Le tecniche si lanciano solo così, dalla coda del Focus.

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
## La ruota mostra le tecniche del mostro monster (-1 = è tornata sui mostri
## o si è chiusa).
signal monster_selected(monster: int)

enum State { HIDDEN, MONSTERS, TECHNIQUES, CHOSEN }

# Misure della ruota, in pixel dello schermo di riferimento (1920x1080).
const INNER_RADIUS: float = 110.0
const OUTER_RADIUS: float = 300.0
## Distanza del bordo della ruota dal lato destro dello schermo.
const RIGHT_MARGIN: float = 70.0
## Il centro della ruota sta un po' sopra il centro dello schermo, per non
## coprire le caselle dei mostri dell'HUD in basso.
const CENTER_RAISE: float = 60.0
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
var _cooldowns: PackedFloat32Array = PackedFloat32Array()
var _queue: PackedInt32Array = PackedInt32Array()
var _focus: float = 0.0
# I mostri della squadra, uno per slot, e le loro tecniche (slot dell'elenco tecniche).
var _monsters: Array[MonsterData] = []
var _monster_techniques: Array[PackedInt32Array] = []
var _names: PackedStringArray = PackedStringArray()  # nome dello stadio di ogni mostro
# Batteria (lemure) di ogni mostro: [carica, capienza]; capienza 0 = niente batteria.
var _battery: Array[Vector2i] = []
var _current: int = 0  # il mostro in evidenza (sui mostri) o aperto (tecniche e mira)
var _last_opened: int = -1  # l'ultimo mostro aperto in questo Focus, per A e D
var _hovered: int = -1  # spicchio sotto il mouse (mostro o tecnica, secondo lo stato)
var _chosen: int = -1  # slot della tecnica in mira
var _paused: bool = false  # si sta scegliendo una carta o un'evoluzione


func _ready() -> void:
	_canvas.draw.connect(_draw_wheel)
	_refresh()


func _input(event: InputEvent) -> void:
	if _state == State.HIDDEN or _paused:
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
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"wheel_previous") or event.is_action_pressed(&"wheel_next"):
		_step_monster(1 if event.is_action_pressed(&"wheel_next") else -1)
		get_viewport().set_input_as_handled()
	else:
		for k: int in _monsters.size():
			if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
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
				_hovered = -1
				_refresh()
				technique_chosen.emit(_chosen)
			get_viewport().set_input_as_handled()


# Clic destro: dalla mira alle tecniche, dalle tecniche ai mostri; sui mostri
# toglie dalla coda l'ultima tecnica.
func _on_cancel() -> void:
	match _state:
		State.CHOSEN:
			_cancel_choice(State.TECHNIQUES)
		State.TECHNIQUES:
			_state = State.MONSTERS
			_hovered = -1
			_refresh()
			monster_selected.emit(-1)
		State.MONSTERS:
			if not _queue.is_empty():
				unqueue_requested.emit()


## Da collegare al segnale focus_changed del sistema Tempo.
func on_focus_changed(active: bool) -> void:
	var had_choice: bool = _state == State.CHOSEN
	var had_monster: bool = _state == State.TECHNIQUES or had_choice
	_state = State.MONSTERS if active else State.HIDDEN
	_chosen = -1
	_hovered = -1
	_last_opened = -1
	if active:
		_current = _next_free_monster(0)
	_refresh()
	if had_choice:
		choice_cancelled.emit()
	if had_monster:
		monster_selected.emit(-1)


## Da collegare ai segnali level_up_changed della progressione ed
## evolution_changed dell'evoluzione: mentre si sceglie una carta (o la
## passiva di un'evoluzione) la ruota si nasconde e non prende né clic né tasti.
func on_level_up_changed(active: bool) -> void:
	_paused = active
	_refresh()


## Da collegare al segnale focus_amount_changed del sistema Tempo.
func on_focus_amount_changed(amount: float, _maximum: float) -> void:
	_focus = amount
	if _state != State.HIDDEN and is_node_ready():
		_canvas.queue_redraw()


## Da collegare ai segnali techniques_ready e techniques_changed della squadra
## (un mostro evoluto passa a 3 e poi 4 tecniche).
func on_techniques_ready(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owners = owners
	_owner_slots = owner_slots
	_monsters.clear()
	_monster_techniques.clear()
	for slot: int in techniques.size():
		var monster: int = owner_slots[slot]
		_grow_to(monster + 1)
		_monsters[monster] = owners[slot]
		_monster_techniques[monster].append(slot)
	_refresh()


## Da collegare al segnale monster_names_changed della squadra: nella ruota
## il nome del mostro è quello del suo stadio.
func on_monster_names_changed(names: PackedStringArray) -> void:
	_names = names
	_refresh()


## Da collegare al segnale battery_changed della squadra (lemure).
func on_battery_changed(monster: int, charge: int, capacity: int) -> void:
	while _battery.size() <= monster:
		_battery.append(Vector2i.ZERO)
	_battery[monster] = Vector2i(charge, capacity)
	if _state != State.HIDDEN and is_node_ready():
		_canvas.queue_redraw()


## Da collegare al segnale technique_confirmed della mira: si torna ai mostri,
## sul prossimo che non ha ancora una tecnica in coda.
func on_technique_confirmed(_slot: int, _a: Vector2, _b: Vector2) -> void:
	if _state == State.CHOSEN:
		_chosen = -1
		_hovered = -1
		_state = State.MONSTERS
		_refresh()
		monster_selected.emit(-1)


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
		_chosen = -1
		choice_cancelled.emit()
	_current = monster
	_last_opened = monster
	_state = State.TECHNIQUES
	_hovered = -1
	_refresh()
	monster_selected.emit(monster)


# A e D: apre il mostro accanto all'ultimo aperto; senza un mostro di
# partenza, D apre il primo e A l'ultimo.
func _step_monster(direction: int) -> void:
	var count: int = _monsters.size()
	if count == 0:
		return
	var from: int = _current if _state != State.MONSTERS else _last_opened
	_open_monster(posmod(from + direction, count) if from != -1 else (0 if direction > 0 else count - 1))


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


func _grow_to(count: int) -> void:
	while _monsters.size() < count:
		_monsters.append(null)
		_monster_techniques.append(PackedInt32Array())


func _refresh() -> void:
	if not is_node_ready():
		return
	_canvas.visible = (_state == State.MONSTERS or _state == State.TECHNIQUES) and not _paused
	_hint.visible = _state != State.HIDDEN and not _paused
	var keys: String = "1-%d" % _monsters.size() if _monsters.size() > 1 else "1"
	match _state:
		State.MONSTERS:
			if _queue.is_empty():
				_hint.text = "Scegli un mostro: clic, tasti %s o A / D     Spazio: esci dal Focus" % keys
			else:
				_hint.text = "In coda: %d     Scegli un mostro: clic, %s o A / D     Clic destro: togli l'ultima     Spazio: esci e lancia" % [_queue.size(), keys]
		State.TECHNIQUES:
			_hint.text = "%s: clic su una tecnica     A / D: mostro accanto     Clic destro: torna ai mostri" % _name_of_monster(_current)
		State.CHOSEN:
			_hint.text = "%s (%s)     Clic sinistro: conferma, costa %d Focus     Clic destro: torna alle tecniche" % [
				_techniques[_chosen].display_name, _name_of_monster(_owner_slots[_chosen]), int(time_config.focus_cost_per_technique)]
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
		return "mostro in coda"
	var left: float = _cooldown_of(slot)
	if left > 0.0:
		return "%.1f s" % left
	if _focus < time_config.focus_cost_per_technique:
		return "serve %d Focus" % int(time_config.focus_cost_per_technique)
	return "pronta"


# Lo stato di un mostro nello spicchio dei mostri, e se ha qualcosa da lanciare.
func _monster_status(monster: int) -> Array:
	for place: int in _queue.size():
		if _owner_slots[_queue[place]] == monster:
			return ["in coda (%d)" % (place + 1), false]
	var slots: PackedInt32Array = _monster_techniques[monster]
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
	if monster >= 0 and monster < _monsters.size() and _monsters[monster] != null:
		return _monsters[monster].display_name
	return ""


## Cosa mostra la ruota adesso (serve alle scene di prova): "level" (hidden,
## monsters, techniques, aiming), "monster" aperto (-1 = nessuno), "current"
## (il mostro in evidenza, quello inquadrato dalla camera), "sectors" (la
## scritta principale di ogni spicchio: nomi dei mostri o delle tecniche),
## "available" (se ogni spicchio si può scegliere), "status" (la riga sotto)
## e "visible".
func shown() -> Dictionary:
	var names: PackedStringArray = PackedStringArray()
	var available: Array[bool] = []
	var status: PackedStringArray = PackedStringArray()
	if _state == State.MONSTERS:
		for k: int in _monsters.size():
			var info: Array = _monster_status(k)
			names.append(_name_of_monster(k))
			available.append(info[1])
			status.append(info[0])
	elif _state == State.TECHNIQUES:
		for slot: int in _monster_techniques[_current]:
			names.append(_techniques[slot].display_name)
			available.append(_is_available(slot))
			status.append(_technique_status(slot))
	var opened: int = _current if _state == State.TECHNIQUES or _state == State.CHOSEN else -1
	return {"level": ["hidden", "monsters", "techniques", "aiming"][_state], "monster": opened,
			"current": _current, "sectors": names, "available": available, "status": status,
			"visible": _canvas.visible}


## Il centro dello spicchio k sullo schermo, al livello in cui è la ruota
## (serve alle scene di prova per cliccarci sopra).
func sector_center(k: int) -> Vector2:
	var angle: float = _first_angle() + (k + 0.5) * _slice_angle()
	return _canvas.get_global_transform_with_canvas() * _polar(angle, (INNER_RADIUS + OUTER_RADIUS) * 0.5)


# --- Geometria: gli spicchi girano in senso orario; il primo sta a sinistra
# dell'alto (con 2 spicchi a sinistra, con 3 e 4 in alto a sinistra) ---------

func _center() -> Vector2:
	return Vector2(_canvas.size.x - OUTER_RADIUS - RIGHT_MARGIN, _canvas.size.y * 0.5 - CENTER_RAISE)


func _slice_count() -> int:
	if _state == State.MONSTERS:
		return _monsters.size()
	if _state == State.TECHNIQUES and _current < _monster_techniques.size():
		return _monster_techniques[_current].size()
	return 0


func _slice_angle() -> float:
	return TAU / maxi(_slice_count(), 1)


# Dove comincia il primo spicchio (0 = in alto, senso orario).
func _first_angle() -> float:
	return -_slice_angle()


# Lo spicchio sotto un punto dello schermo, o -1 se non ce n'è nessuno.
func _slice_at(point: Vector2) -> int:
	var count: int = _slice_count()
	if count == 0:
		return -1
	var from_center: Vector2 = point - _center()
	var distance: float = from_center.length()
	if distance < INNER_RADIUS or distance > OUTER_RADIUS:
		return -1
	var angle: float = fposmod(from_center.angle() + PI * 0.5 - _first_angle(), TAU)
	return mini(int(angle / _slice_angle()), count - 1)


# Punto a un certo angolo (0 = in alto, senso orario) e distanza dal centro.
func _polar(angle: float, radius: float) -> Vector2:
	return _center() + Vector2.from_angle(angle - PI * 0.5) * radius


func _draw_wheel() -> void:
	if _state == State.TECHNIQUES:
		_draw_center_title()
	var count: int = _slice_count()
	if count == 0:
		return
	var font: Font = ThemeDB.fallback_font
	var gap: float = deg_to_rad(SLOT_GAP_DEGREES) * 0.5
	for k: int in count:
		var start: float = _first_angle() + k * _slice_angle() + gap
		var end: float = _first_angle() + (k + 1) * _slice_angle() - gap
		var color: Color
		var available: bool
		var highlighted: bool
		var lines: Array = []  # [testo, grandezza, colore]
		if _state == State.MONSTERS:
			var monster: MonsterData = _monsters[k]
			color = monster.primary_type.color if monster != null and monster.primary_type != null else Color.WHITE
			var status: Array = _monster_status(k)
			available = status[1]
			highlighted = k == _current
			var text_color: Color = OrnateUi.TEXT if available else Color(OrnateUi.TEXT, 0.55)
			lines = [["[%d]" % (k + 1), 20, Color(OrnateUi.GOLD, text_color.a)],
					[_name_of_monster(k), 28, text_color],
					[status[0], 18, Color(0.6, 1.0, 0.6) if available else (Color(0.6, 0.9, 1.0) if _monster_is_queued(k) else Color(1.0, 0.75, 0.4))]]
			if k < _battery.size() and _battery[k].y > 0:
				var full: bool = _battery[k].x >= _battery[k].y
				lines.append(["Batteria %d/%d" % [_battery[k].x, _battery[k].y], 16, Color(1.0, 0.92, 0.3) if full else Color(1.0, 1.0, 1.0, 0.7)])
		else:
			var slot: int = _monster_techniques[_current][k]
			var technique: TechniqueData = _techniques[slot]
			color = technique.type.color
			available = _is_available(slot)
			highlighted = k == _hovered and available
			var text_color: Color = OrnateUi.TEXT if available else Color(OrnateUi.TEXT, 0.45)
			lines = [[technique.type.display_name, 16, Color(OrnateUi.GOLD, text_color.a)],
					[technique.display_name, 24, text_color],
					[_technique_status(slot), 18, Color(0.6, 1.0, 0.6) if available else (Color(0.6, 0.9, 1.0) if _queue.has(slot) else Color(1.0, 0.75, 0.4))]]
		# Spicchio blu notte (veste Octopath, 2026-12-03); quello in evidenza si
		# accende del colore dell'elemento, più forte verso l'esterno. Sui mostri
		# si mette in evidenza anche uno che non ha niente da lanciare (si possono
		# vedere le sue tecniche), ma più tenue.
		var points: PackedVector2Array = PackedVector2Array()
		var colors: PackedColorArray = PackedColorArray()
		var inner: Color = OrnateUi.PANEL
		var outer: Color = OrnateUi.PANEL
		if highlighted:
			var strength: float = 1.0 if available else 0.5
			inner = Color(color.darkened(0.55), 0.85)
			outer = Color(color.lerp(Color.WHITE, 0.1), 0.75 * strength)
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
		var gold: Color = OrnateUi.GOLD if available else Color(OrnateUi.GOLD_DIM, 0.4)
		if highlighted:
			for glow: int in 3:
				_canvas.draw_arc(_center(), OUTER_RADIUS + 4.0 + glow * 4.0, start - PI * 0.5, end - PI * 0.5, ARC_STEPS, Color(color.lerp(Color.WHITE, 0.4), 0.28 - glow * 0.08), 4.0, true)
		_canvas.draw_arc(_center(), OUTER_RADIUS, start - PI * 0.5, end - PI * 0.5, ARC_STEPS, gold, 2.0, true)
		_canvas.draw_arc(_center(), OUTER_RADIUS - 6.0, start - PI * 0.5, end - PI * 0.5, ARC_STEPS, Color(gold, gold.a * 0.5), 1.0, true)
		_canvas.draw_arc(_center(), INNER_RADIUS, start - PI * 0.5, end - PI * 0.5, ARC_STEPS, Color(gold, gold.a * 0.7), 1.5, true)
		# Un rombo del colore dell'elemento in cima allo spicchio.
		OrnateUi.diamond(_canvas, _polar((start + end) * 0.5, OUTER_RADIUS), 7.0 if highlighted else 5.0, color.lerp(Color.WHITE, 0.2) if available else Color(color, 0.35))
		# Testi al centro dello spicchio; i nomi lunghi rimpiccioliscono.
		var middle: Vector2 = _polar((start + end) * 0.5, (INNER_RADIUS + OUTER_RADIUS) * 0.5)
		var room: float = minf(2.0 * (INNER_RADIUS + OUTER_RADIUS) * 0.5 * sin(minf(end - start, PI) * 0.5) * 0.92, OUTER_RADIUS - INNER_RADIUS + 60.0)
		var offsets: Array[float] = [-28.0, 4.0, 32.0, 56.0]
		for line: int in lines.size():
			_draw_centered(font, middle + Vector2(0.0, offsets[line]), lines[line][0], lines[line][1], lines[line][2], room)
	if _state == State.MONSTERS:
		_canvas.draw_circle(_center(), INNER_RADIUS - 8.0, OrnateUi.PANEL)
		_canvas.draw_arc(_center(), INNER_RADIUS - 8.0, 0.0, TAU, 48, OrnateUi.GOLD_DIM, 1.0, true)
		_draw_centered(font, _center() + Vector2(0.0, 8.0), "Mostro", 24, OrnateUi.TEXT, 2.0 * INNER_RADIUS - 30.0)
		OrnateUi.rule(_canvas, _center() + Vector2(0.0, 26.0), 60.0, OrnateUi.GOLD)


# Al livello delle tecniche, nel buco della ruota: il tasto e il nome del
# mostro aperto, col colore del suo elemento.
func _draw_center_title() -> void:
	var font: Font = ThemeDB.fallback_font
	var data: MonsterData = _monsters[_current] if _current < _monsters.size() else null
	var color: Color = data.primary_type.color.lightened(0.35) if data != null and data.primary_type != null else Color.WHITE
	_canvas.draw_circle(_center(), INNER_RADIUS - 8.0, OrnateUi.PANEL)
	_canvas.draw_arc(_center(), INNER_RADIUS - 8.0, 0.0, TAU, 48, OrnateUi.GOLD, 1.5, true)
	_canvas.draw_arc(_center(), INNER_RADIUS - 14.0, 0.0, TAU, 48, Color(color, 0.7), 2.0, true)
	_draw_centered(font, _center() + Vector2(0.0, -14.0), "[%d]" % (_current + 1), 20, Color(1.0, 1.0, 1.0, 0.75), 2.0 * INNER_RADIUS - 30.0)
	_draw_centered(font, _center() + Vector2(0.0, 16.0), _name_of_monster(_current), 24, color, 2.0 * INNER_RADIUS - 30.0)
	_draw_centered(font, _center() + Vector2(0.0, 42.0), "A  <     >  D", 16, Color(1.0, 1.0, 1.0, 0.6), 2.0 * INNER_RADIUS - 30.0)


func _draw_centered(font: Font, at: Vector2, text: String, size: int, color: Color, room: float = 320.0) -> void:
	var width: float = 320.0
	while size > MIN_FONT_SIZE and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		size -= 1
	OrnateUi.text(_canvas, font, at - Vector2(width * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)
