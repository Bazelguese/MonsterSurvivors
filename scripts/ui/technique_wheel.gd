class_name TechniqueWheel
extends CanvasLayer
## Il menu del Focus. Era una ruota a due livelli; dal 2026-12-03 (chiesto da
## Davide: la ruota era troppo ingombrante) è una lista in stile Octopath:
## un pannello stretto accanto al mostro inquadrato, con in alto le schede dei
## mostri, sotto una riga per ogni tecnica del mostro scelto e in fondo i dati
## della tecnica evidenziata (con i potenziamenti presi, che nella riga sono
## pallini del colore del tipo: passo M9). Sotto il pannello, la striscia della coda: tre
## caselle con quello che partirà alla chiusura del Focus. Il nome del file e
## della classe resta "ruota", così le scene restano collegate. Gira a tempo reale.
##
## Comandi (deciso da Davide il 2026-12-03):
## - il Focus si apre già sulle tecniche del primo mostro senza tecnica in coda;
## - A e D (wheel_previous, wheel_next), i tasti 1-3 (pick_1-3) o il clic su
##   una scheda cambiano mostro;
## - W e S (move_up, move_down) o la rotella scorrono le tecniche; il mouse
##   sopra una riga la evidenzia;
## - Q, E, R, F (focus_technique_1-4) scelgono subito la prima, seconda, terza
##   e quarta tecnica; clic sinistro su una riga o Invio (focus_accept)
##   scelgono quella evidenziata; scelta una tecnica si passa alla mira;
## - clic destro: dalla mira torna alla lista; sulla lista toglie dalla coda
##   l'ultima tecnica confermata.
## Q, E, R e F sono sempre presi dalla lista a Focus aperto, così R (che fuori
## dal Focus ricomincia la run) non fa mai ripartire per sbaglio.
## Confermata una tecnica si torna alla lista, sul prossimo mostro senza
## tecnica in coda. Le tecniche si lanciano solo così, dalla coda del Focus.

## Il giocatore ha scelto una tecnica (slot = posizione nell'elenco della squadra).
signal technique_chosen(slot: int)
## Il giocatore ha annullato la scelta, oppure il Focus si è chiuso.
signal choice_cancelled
## Il giocatore vuole togliere dalla coda l'ultima tecnica confermata.
signal unqueue_requested
## Il mostro da mettere in risalto (slot della squadra; -1 = nessuno, menu chiuso).
## reach = quanto terreno attorno al mostro serve vedere (la gittata della
## tecnica che si sta mirando); 0 = basta il mostro, la lista è aperta.
signal spotlight_changed(monster: int, reach: float)
## La lista mostra le tecniche del mostro monster (-1 = menu chiuso).
signal monster_selected(monster: int)
## La riga evidenziata è cambiata (W/S, rotella, mouse): per il suono.
signal cursor_moved

enum State { HIDDEN, TECHNIQUES, CHOSEN }

# Misure, in pixel dello schermo di riferimento (1920x1080).
const PANEL_WIDTH: float = 470.0
const PAD: float = 12.0
const TAB_HEIGHT: float = 58.0
const ROW_HEIGHT: float = 50.0
const FOOTER_HEIGHT: float = 70.0
const QUEUE_GAP: float = 10.0
const QUEUE_TITLE: float = 24.0
const QUEUE_HEIGHT: float = 72.0
## Il pannello sta fermo a destra del punto in cui la camera del Focus mette
## il mostro inquadrato (a un terzo dello schermo, vedi camera.tres): così non
## si sposta sotto il mouse mentre lo si usa. Posizione di quel punto (quota
## dello schermo) e distanza del pannello dai piedi del mostro (pixel).
const SUBJECT_SCREEN: Vector2 = Vector2(0.3, 0.5)
const ANCHOR_OFFSET: Vector2 = Vector2(170.0, -250.0)
## Margini dai bordi dello schermo; in basso lascia libere le caselle dell'HUD.
const SCREEN_MARGIN: float = 20.0
const TOP_MARGIN: float = 90.0
const BOTTOM_MARGIN: float = 240.0
## I nomi troppo lunghi rimpiccioliscono fino a questa grandezza.
const MIN_FONT_SIZE: int = 13
## Un nome di tecnica che dovrebbe scendere sotto questa grandezza va su due righe.
const WRAP_BELOW: int = 18
## Le lettere dei tasti delle tecniche, nell'ordine delle righe.
const TECHNIQUE_KEYS: PackedStringArray = ["Q", "E", "R", "F"]
## La dissolvenza del pannello all'apertura e al cambio di mostro: da quanto
## si vede (0-1) e in quanti secondi veri arriva pieno.
const PANEL_FADE_FROM: float = 0.25
const PANEL_FADE_SECONDS: float = 0.35
## I pallini dei potenziamenti in fondo a destra di una riga: raggio, distanza
## fra due pallini e fra due tipi (pixel).
const UPGRADE_DOT_RADIUS: float = 4.5
const UPGRADE_DOT_STEP: float = 11.0
const UPGRADE_GROUP_GAP: float = 8.0

## Da qui si legge quanto Focus costa una tecnica.
@export var time_config: TimeConfig
## Per sapere quante tecniche stanno in coda (queue_size).
@export var squad_config: SquadConfig
## I tipi di potenziamento delle mosse (nomi e colori dei pallini). Vuoto:
## pallini dorati, senza nomi.
@export var move_upgrades: MoveUpgradesConfig

@onready var _canvas: Control = %Canvas
@onready var _hint: Label = %Hint

var _state: State = State.HIDDEN
var _techniques: Array[TechniqueData] = []
var _owners: Array[MonsterData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _cooldowns: PackedFloat32Array = PackedFloat32Array()
var _queue: PackedInt32Array = PackedInt32Array()
var _focus: float = 0.0
# I potenziamenti presi da ogni tecnica (chiave del tipo -> volte), nello
# stesso ordine dell'elenco (technique_upgrades_changed della squadra).
var _upgrades: Array = []
# I mostri della squadra, uno per slot, e le loro tecniche (slot dell'elenco tecniche).
var _monsters: Array[MonsterData] = []
var _monster_techniques: Array[PackedInt32Array] = []
var _names: PackedStringArray = PackedStringArray()  # nome dello stadio di ogni mostro
var _stages: PackedInt32Array = PackedInt32Array()  # stadio di ogni mostro (per il ritratto)
# Batteria (lemure) di ogni mostro: [carica, capienza]; capienza 0 = niente batteria.
var _battery: Array[Vector2i] = []
var _ardor: Array[Vector2] = []  # per mostro: (ardore, massimo); massimo 0 = non ce l'ha
var _heartbeat: Array[Vector2] = []  # per mostro: (battito, massimo); massimo 0 = non ce l'ha
var _burrow: Array[Vector2] = []  # per mostro: (carica sotto terra, massimo); massimo 0 = non ce l'ha
var _hunger: Array[Vector2] = []  # per mostro: (fame, massimo); massimo 0 = non ce l'ha
var _current: int = 0  # il mostro aperto
var _cursor: int = 0  # la riga evidenziata
var _hover_tab: int = -1
var _chosen: int = -1  # slot della tecnica in mira
var _paused: bool = false  # si sta scegliendo una carta o un'evoluzione
# Il pannello appare in dissolvenza quando si apre o si cambia mostro: mentre
# la camera scivola sul mostro nuovo, il mostro si vede attraverso.
var _panel_alpha: float = 1.0


func _ready() -> void:
	_canvas.draw.connect(_draw_menu)
	_refresh()


func _process(delta: float) -> void:
	if _state != State.HIDDEN:
		_panel_alpha = minf(_panel_alpha + delta / PANEL_FADE_SECONDS, 1.0)
		_canvas.modulate.a = PANEL_FADE_FROM + (1.0 - PANEL_FADE_FROM) * _panel_alpha
		_canvas.queue_redraw()  # le ricariche e lo stato cambiano col tempo


func _input(event: InputEvent) -> void:
	if _state == State.HIDDEN or _paused:
		return
	if event is InputEventMouseMotion and _state == State.TECHNIQUES:
		var local: Vector2 = (_canvas.make_input_local(event) as InputEventMouse).position
		var row: int = _row_at(local)
		if row != -1 and row != _cursor:
			_cursor = row
			cursor_moved.emit()
			_canvas.queue_redraw()
		var tab: int = _tab_at(local)
		if tab != _hover_tab:
			_hover_tab = tab
			_canvas.queue_redraw()
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and _state == State.TECHNIQUES:
		var button: MouseButton = (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_WHEEL_UP or button == MOUSE_BUTTON_WHEEL_DOWN:
			_move_cursor(-1 if button == MOUSE_BUTTON_WHEEL_UP else 1)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed(&"focus_confirm"):
		_on_click(event)
	elif event.is_action_pressed(&"focus_accept"):
		if _state == State.TECHNIQUES:
			_choose_row(_cursor)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"focus_cancel"):
		_on_cancel()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"wheel_previous") or event.is_action_pressed(&"wheel_next"):
		_open_monster(posmod(_current + (1 if event.is_action_pressed(&"wheel_next") else -1), maxi(_monsters.size(), 1)))
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"move_up") or event.is_action_pressed(&"move_down"):
		if _state == State.TECHNIQUES:
			_move_cursor(-1 if event.is_action_pressed(&"move_up") else 1)
		get_viewport().set_input_as_handled()
	else:
		for k: int in TECHNIQUE_KEYS.size():
			if event.is_action_pressed(StringName("focus_technique_%d" % (k + 1))):
				if _state == State.CHOSEN:
					_cancel_choice()
				_choose_row(k)
				get_viewport().set_input_as_handled()
				return
		for k: int in _monsters.size():
			if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
				_open_monster(k)
				get_viewport().set_input_as_handled()
				return


# Clic sinistro: su una scheda apre quel mostro, su una riga sceglie la tecnica.
# Durante la mira il clic è della mira.
func _on_click(event: InputEvent) -> void:
	if _state != State.TECHNIQUES or not event is InputEventMouse:
		return
	var local: Vector2 = (_canvas.make_input_local(event) as InputEventMouse).position
	var tab: int = _tab_at(local)
	if tab != -1:
		_open_monster(tab)
		get_viewport().set_input_as_handled()
		return
	var row: int = _row_at(local)
	if row != -1:
		_choose_row(row)
		get_viewport().set_input_as_handled()
	elif _panel_rect().has_point(local):
		get_viewport().set_input_as_handled()


# Clic destro: dalla mira alla lista; sulla lista toglie l'ultima dalla coda.
func _on_cancel() -> void:
	match _state:
		State.CHOSEN:
			_cancel_choice()
		State.TECHNIQUES:
			if not _queue.is_empty():
				unqueue_requested.emit()


## Da collegare al segnale focus_changed del sistema Tempo.
func on_focus_changed(active: bool) -> void:
	var had_choice: bool = _state == State.CHOSEN
	var was_open: bool = _state != State.HIDDEN
	_chosen = -1
	_hover_tab = -1
	if active:
		_state = State.TECHNIQUES
		_panel_alpha = 0.0
		_current = _next_free_monster(0)
		_cursor = _first_available_row(_current)
	else:
		_state = State.HIDDEN
	_refresh()
	if had_choice:
		choice_cancelled.emit()
	if active and not _monsters.is_empty():
		monster_selected.emit(_current)
	elif was_open:
		monster_selected.emit(-1)


## Da collegare ai segnali level_up_changed della progressione ed
## evolution_changed dell'evoluzione: mentre si sceglie una carta (o la
## passiva di un'evoluzione) il menu si nasconde e non prende né clic né tasti.
func on_level_up_changed(active: bool) -> void:
	_paused = active
	_refresh()


## Da collegare al segnale focus_amount_changed del sistema Tempo.
func on_focus_amount_changed(amount: float, _maximum: float) -> void:
	_focus = amount
	if _state != State.HIDDEN and is_node_ready():
		_canvas.queue_redraw()


## Da collegare ai segnali techniques_ready e techniques_changed della squadra:
## le mosse dei posti di ogni mostro (fino a 4; cambiano quando arriva una firma).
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
	_cursor = clampi(_cursor, 0, maxi(_row_count() - 1, 0))
	_refresh()


## Da collegare al segnale technique_upgrades_changed della squadra: i
## pallini dei potenziamenti nelle righe.
func on_technique_upgrades_changed(upgrades: Array) -> void:
	_upgrades = upgrades.duplicate(true)
	if _state != State.HIDDEN and is_node_ready():
		_canvas.queue_redraw()


## Da collegare al segnale monster_names_changed della squadra: nella lista
## il nome del mostro è quello del suo stadio.
func on_monster_names_changed(names: PackedStringArray) -> void:
	_names = names
	_refresh()


## Da collegare al segnale monster_stages_changed della squadra: il ritratto
## nella striscia della coda è quello dello stadio.
func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	_stages = stages


## Da collegare al segnale battery_changed della squadra (lemure).
func on_battery_changed(monster: int, charge: int, capacity: int) -> void:
	while _battery.size() <= monster:
		_battery.append(Vector2i.ZERO)
	_battery[monster] = Vector2i(charge, capacity)
	if _state != State.HIDDEN and is_node_ready():
		_canvas.queue_redraw()


## Da collegare al segnale ardor_changed della squadra (furetto).
func on_ardor_changed(monster: int, ardor: float, maximum: float) -> void:
	while _ardor.size() <= monster:
		_ardor.append(Vector2.ZERO)
	_ardor[monster] = Vector2(ardor, maximum)
	if _state != State.HIDDEN and is_node_ready():
		_canvas.queue_redraw()


## Da collegare al segnale heartbeat_changed della squadra (colibrì).
func on_heartbeat_changed(monster: int, beat: float, maximum: float) -> void:
	while _heartbeat.size() <= monster:
		_heartbeat.append(Vector2.ZERO)
	_heartbeat[monster] = Vector2(beat, maximum)
	if _state != State.HIDDEN and is_node_ready():
		_canvas.queue_redraw()


## Da collegare al segnale burrow_charge_changed della squadra (talpa).
func on_burrow_charge_changed(monster: int, charge: float, maximum: float) -> void:
	while _burrow.size() <= monster:
		_burrow.append(Vector2.ZERO)
	_burrow[monster] = Vector2(charge, maximum)
	if _state != State.HIDDEN and is_node_ready():
		_canvas.queue_redraw()


## Da collegare al segnale hunger_changed della squadra (tasso).
func on_hunger_changed(monster: int, hunger: float, maximum: float) -> void:
	while _hunger.size() <= monster:
		_hunger.append(Vector2.ZERO)
	_hunger[monster] = Vector2(hunger, maximum)
	if _state != State.HIDDEN and is_node_ready():
		_canvas.queue_redraw()


## La riga sotto il nome nella scheda del mostro m: la batteria (lemure),
## l'ardore (furetto), il battito (colibrì), la carica sotto terra (talpa,
## dallo stadio 2), la fame (tasso), altrimenti se è pronto o in coda. Per le prove.
func tab_line(m: int) -> String:
	if m < _battery.size() and _battery[m].y > 0:
		return "batteria %d/%d" % [_battery[m].x, _battery[m].y]
	if m < _ardor.size() and _ardor[m].y > 0.0:
		return "ardore %d/%d" % [floori(_ardor[m].x + 0.001), roundi(_ardor[m].y)]
	if m < _heartbeat.size() and _heartbeat[m].y > 0.0:
		return "battito %d/%d" % [floori(_heartbeat[m].x + 0.001), roundi(_heartbeat[m].y)]
	if m < _burrow.size() and _burrow[m].y > 0.0:
		return "carica %d/%d" % [floori(_burrow[m].x + 0.001), roundi(_burrow[m].y)]
	if m < _hunger.size() and _hunger[m].y > 0.0:
		return "fame %d/%d" % [floori(_hunger[m].x + 0.001), roundi(_hunger[m].y)]
	return _monster_status(m)[0]


## Da collegare al segnale technique_confirmed della mira: si torna alla
## lista, sul prossimo mostro che non ha ancora una tecnica in coda.
func on_technique_confirmed(slot: int, _a: Vector2, _b: Vector2) -> void:
	if _state != State.CHOSEN:
		return
	_chosen = -1
	_state = State.TECHNIQUES
	var used: int = _owner_slots[slot] if slot < _owner_slots.size() else _current
	_current = _next_free_monster((used + 1) % maxi(_monsters.size(), 1), used)
	_panel_alpha = 0.0
	_cursor = _first_available_row(_current)
	_refresh()
	monster_selected.emit(_current)


## Da collegare al segnale technique_queue_changed della squadra.
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	_queue = slots
	# Appena messa in coda una tecnica, si passa al prossimo mostro libero.
	if _state == State.TECHNIQUES and _monster_is_queued(_current):
		var next: int = _next_free_monster((_current + 1) % maxi(_monsters.size(), 1), _current)
		if next != _current:
			_current = next
			_panel_alpha = 0.0
			_cursor = _first_available_row(_current)
			monster_selected.emit(_current)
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
	var changed: bool = monster != _current or _state != State.TECHNIQUES
	if monster != _current:
		_panel_alpha = 0.0
	_current = monster
	_state = State.TECHNIQUES
	if changed:
		_cursor = _first_available_row(monster)
	_refresh()
	monster_selected.emit(monster)


# Sceglie la tecnica della riga k del mostro aperto, se si può: si passa alla mira.
func _choose_row(k: int) -> void:
	if k < 0 or k >= _row_count():
		return
	var slot: int = _monster_techniques[_current][k]
	_cursor = k
	if not _is_available(slot):
		_canvas.queue_redraw()
		return
	_chosen = slot
	_state = State.CHOSEN
	_refresh()
	technique_chosen.emit(_chosen)


func _move_cursor(step: int) -> void:
	var count: int = _row_count()
	if count == 0:
		return
	_cursor = posmod(_cursor + step, count)
	cursor_moved.emit()
	_canvas.queue_redraw()


func _cancel_choice() -> void:
	_chosen = -1
	_state = State.TECHNIQUES
	_refresh()
	choice_cancelled.emit()


# Il primo mostro senza tecnica in coda, a partire da from (compreso); se sono
# tutti in coda, fallback.
func _next_free_monster(from: int, fallback: int = -1) -> int:
	var count: int = _monsters.size()
	for k: int in count:
		var monster: int = (from + k) % count
		if not _monster_is_queued(monster):
			return monster
	return fallback if fallback != -1 else clampi(from, 0, maxi(count - 1, 0))


# La prima riga che si può scegliere (0 se nessuna).
func _first_available_row(monster: int) -> int:
	if monster < 0 or monster >= _monster_techniques.size():
		return 0
	var slots: PackedInt32Array = _monster_techniques[monster]
	for k: int in slots.size():
		if _is_available(slots[k]):
			return k
	return 0


func _grow_to(count: int) -> void:
	while _monsters.size() < count:
		_monsters.append(null)
		_monster_techniques.append(PackedInt32Array())


func _row_count() -> int:
	return _monster_techniques[_current].size() if _current < _monster_techniques.size() else 0


func _refresh() -> void:
	if not is_node_ready():
		return
	_canvas.visible = _state != State.HIDDEN and not _paused
	_hint.visible = _state != State.HIDDEN and not _paused
	var leave: String = "Spazio: esci dal Focus" if _queue.is_empty() else "Spazio: esci e lancia"
	match _state:
		State.TECHNIQUES:
			var keys: String = " ".join(TECHNIQUE_KEYS.slice(0, maxi(_row_count(), 1)))
			var unqueue: String = "     Clic destro: togli l'ultima" if not _queue.is_empty() else ""
			_hint.text = "%s o W / S + Invio: tecnica     A / D, 1-%d: mostro%s     %s" % [keys, maxi(_monsters.size(), 1), unqueue, leave]
		State.CHOSEN:
			_hint.text = "%s (%s)     Clic sinistro: conferma, costa %d Focus     Clic destro: torna alla lista" % [
				_techniques[_chosen].display_name, _name_of_monster(_owner_slots[_chosen]), int(_cost_of(_chosen))]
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


# Una tecnica si può scegliere se è pronta, non è già in coda, la coda non è
# piena e c'è abbastanza Focus per pagarla. Dal 2026-12-05 (sequenze) lo
# stesso mostro può mettere in coda più tecniche, ognuna in più costa di più.
func _is_available(slot: int) -> bool:
	return _cooldown_of(slot) <= 0.0 and not _queue.has(slot) and not _queue_full() \
			and _focus >= _cost_of(slot)


func _queue_full() -> bool:
	return squad_config != null and _queue.size() >= squad_config.queue_size


# Quante tecniche di questo mostro sono già in coda.
func _queued_count(monster: int) -> int:
	var count: int = 0
	for queued: int in _queue:
		if queued < _owner_slots.size() and _owner_slots[queued] == monster:
			count += 1
	return count


# Quanto costerebbe adesso mettere in coda questa tecnica: il costo di base
# (con lo sconto dell'Affilatura) più il supplemento per ogni tecnica dello
# stesso mostro già in coda. Una tecnica già in coda: quanto costa la sua.
func _cost_of(slot: int) -> float:
	var monster: int = _owner_slots[slot] if slot < _owner_slots.size() else -1
	var repeat: int = _queued_count(monster)
	if _queue.has(slot):
		repeat = 0
		for queued: int in _queue:
			if queued == slot:
				break
			if queued < _owner_slots.size() and _owner_slots[queued] == monster:
				repeat += 1
	var base: float = time_config.focus_cost_per_technique
	var share: float = _cost() / base if base > 0.0 else 1.0
	return (base + time_config.focus_cost_repeat * repeat) * share


func _monster_is_queued(monster: int) -> bool:
	return _queue_place_of(monster) != -1


# A che posto della coda sta la tecnica del mostro (-1 = non è in coda).
func _queue_place_of(monster: int) -> int:
	for place: int in _queue.size():
		if _queue[place] < _owner_slots.size() and _owner_slots[_queue[place]] == monster:
			return place
	return -1


func _cooldown_of(slot: int) -> float:
	return _cooldowns[slot] if slot < _cooldowns.size() else 0.0


# Perché una tecnica non si può scegliere, oppure "pronta".
func _technique_status(slot: int) -> String:
	var place: int = _queue.find(slot)
	if place != -1:
		return "in coda (%d)" % (place + 1)
	var left: float = _cooldown_of(slot)
	if left > 0.0:
		return "%.1f s" % left
	if _queue_full():
		return "coda piena"
	if _focus < _cost_of(slot):
		return "serve %d Focus" % int(_cost_of(slot))
	# Una tecnica in più dello stesso mostro: si vede che costa di più.
	if _queued_count(_owner_slots[slot]) > 0:
		return "pronta · %d" % int(_cost_of(slot))
	return "pronta"


# Lo stato di un mostro nella sua scheda, e se ha qualcosa da lanciare.
func _monster_status(monster: int) -> Array:
	var slots: PackedInt32Array = _monster_techniques[monster]
	if slots.is_empty():
		return ["nessuna tecnica", false]
	var queued: int = _queued_count(monster)
	var ready_count: int = 0
	var cheapest: float = INF
	for slot: int in slots:
		if _cooldown_of(slot) <= 0.0 and not _queue.has(slot):
			ready_count += 1
			cheapest = minf(cheapest, _cost_of(slot))
	var can_add: bool = ready_count > 0 and not _queue_full() and _focus >= cheapest
	if queued > 0:
		# In coda, e magari può aggiungerne ancora (costano di più).
		var place: int = _queue_place_of(monster)
		var line: String = "in coda (%d)" % (place + 1) if queued == 1 else "in coda ×%d" % queued
		return [line, can_add]
	if ready_count == 0:
		return ["in ricarica", false]
	if _queue_full():
		return ["coda piena", false]
	if _focus < cheapest:
		return ["serve %d Focus" % int(cheapest), false]
	return ["%d di %d pronte" % [ready_count, slots.size()], true]


# Il nome del mostro: quello del suo stadio, se è arrivato.
func _name_of_monster(monster: int) -> String:
	if monster >= 0 and monster < _names.size():
		return _names[monster]
	if monster >= 0 and monster < _monsters.size() and _monsters[monster] != null:
		return _monsters[monster].display_name
	return ""


func _color_of_monster(monster: int) -> Color:
	if monster >= 0 and monster < _monsters.size() and _monsters[monster] != null and _monsters[monster].primary_type != null:
		return _monsters[monster].primary_type.color
	return OrnateUi.GOLD


## Cosa mostra il menu adesso (serve alle scene di prova): "level" (hidden,
## techniques, aiming), "monster" aperto (-1 = nessuno), "current" (il mostro
## aperto, quello inquadrato dalla camera), "sectors" (i nomi delle tecniche
## nelle righe), "available" (se ogni riga si può scegliere), "status" (lo
## stato di ogni riga), "cursor" (la riga evidenziata), "tabs" (nome e stato
## di ogni mostro), "queue" (le caselle della coda), "visible" (la lista),
## "upgrades" (i pallini di ogni riga, contati: "2 1" = un gruppo di 2 e uno
## di 1) e "footer" (la riga dei potenziamenti della tecnica evidenziata).
func shown() -> Dictionary:
	var names: PackedStringArray = PackedStringArray()
	var available: Array[bool] = []
	var status: PackedStringArray = PackedStringArray()
	var upgrades: PackedStringArray = PackedStringArray()
	if _state != State.HIDDEN and _current < _monster_techniques.size():
		for slot: int in _monster_techniques[_current]:
			names.append(_techniques[slot].display_name)
			available.append(_is_available(slot))
			status.append(_technique_status(slot))
			upgrades.append(MoveUpgradesConfig.dots_text(_upgrades_of(slot)))
	var tabs: PackedStringArray = PackedStringArray()
	for m: int in _monsters.size():
		tabs.append("%s: %s" % [_name_of_monster(m), _monster_status(m)[0]])
	var queue: PackedStringArray = PackedStringArray()
	for slot: int in _queue:
		queue.append("%s: %s" % [_name_of_monster(_owner_slots[slot]), _techniques[slot].display_name])
	var opened: int = _current if _state != State.HIDDEN else -1
	return {"level": ["hidden", "techniques", "aiming"][_state], "monster": opened,
			"current": _current, "sectors": names, "available": available, "status": status,
			"cursor": _cursor, "tabs": tabs, "queue": queue,
			"visible": _canvas.visible and _state == State.TECHNIQUES,
			"upgrades": upgrades, "footer": _footer_title()}


## Il centro della riga k sullo schermo (serve alle scene di prova per
## cliccarci sopra). Il nome viene dalla ruota di prima: le righe erano spicchi.
func sector_center(k: int) -> Vector2:
	return _canvas.get_global_transform_with_canvas() * _row_rect(k).get_center()


## Il centro della scheda del mostro m sullo schermo (per le scene di prova).
func tab_center(m: int) -> Vector2:
	return _canvas.get_global_transform_with_canvas() * _tab_rect(m).get_center()


# --- Geometria ----------------------------------------------------------------

# L'angolo in alto a sinistra del pannello: a destra del punto in cui la
# camera del Focus mette il mostro, dentro lo schermo.
func _origin() -> Vector2:
	var view: Vector2 = _canvas.size
	var top_left: Vector2 = view * SUBJECT_SCREEN + ANCHOR_OFFSET
	top_left.x = clampf(top_left.x, SCREEN_MARGIN, view.x - PANEL_WIDTH - SCREEN_MARGIN)
	top_left.y = clampf(top_left.y, TOP_MARGIN, maxf(view.y - _total_height() - BOTTOM_MARGIN, TOP_MARGIN))
	return top_left


func _rows_height() -> float:
	return ROW_HEIGHT * maxi(_row_count(), 1)


func _panel_rect() -> Rect2:
	return Rect2(_origin(), Vector2(PANEL_WIDTH, PAD + TAB_HEIGHT + PAD + _rows_height() + PAD + FOOTER_HEIGHT + PAD))


func _total_height() -> float:
	return PAD + TAB_HEIGHT + PAD + _rows_height() + PAD + FOOTER_HEIGHT + PAD + QUEUE_GAP + QUEUE_TITLE + QUEUE_HEIGHT


func _tab_rect(m: int) -> Rect2:
	var panel: Rect2 = _panel_rect()
	var count: int = maxi(_monsters.size(), 1)
	var width: float = (PANEL_WIDTH - PAD * (count + 1)) / count
	return Rect2(panel.position + Vector2(PAD + m * (width + PAD), PAD), Vector2(width, TAB_HEIGHT))


func _row_rect(k: int) -> Rect2:
	var panel: Rect2 = _panel_rect()
	return Rect2(panel.position + Vector2(PAD, PAD + TAB_HEIGHT + PAD + k * ROW_HEIGHT), Vector2(PANEL_WIDTH - PAD * 2.0, ROW_HEIGHT - 4.0))


func _footer_rect() -> Rect2:
	var panel: Rect2 = _panel_rect()
	return Rect2(panel.position + Vector2(PAD, PAD + TAB_HEIGHT + PAD + _rows_height() + PAD), Vector2(PANEL_WIDTH - PAD * 2.0, FOOTER_HEIGHT))


func _queue_rect(place: int) -> Rect2:
	var panel: Rect2 = _panel_rect()
	var width: float = (PANEL_WIDTH - QUEUE_GAP * 2.0) / 3.0
	return Rect2(Vector2(panel.position.x + place * (width + QUEUE_GAP), panel.end.y + QUEUE_GAP + QUEUE_TITLE), Vector2(width, QUEUE_HEIGHT))


func _row_at(point: Vector2) -> int:
	if _state != State.TECHNIQUES:
		return -1
	for k: int in _row_count():
		if _row_rect(k).has_point(point):
			return k
	return -1


func _tab_at(point: Vector2) -> int:
	if _state != State.TECHNIQUES:
		return -1
	for m: int in _monsters.size():
		if _tab_rect(m).has_point(point):
			return m
	return -1


# --- Disegno ------------------------------------------------------------------

func _draw_menu() -> void:
	if _state == State.HIDDEN or _monsters.is_empty():
		return
	var font: Font = ThemeDB.fallback_font
	if _state == State.TECHNIQUES:
		OrnateUi.panel(_canvas, _panel_rect(), _color_of_monster(_current))
		for m: int in _monsters.size():
			_draw_tab(font, m)
		for k: int in _row_count():
			_draw_row(font, k)
		_draw_footer(font)
	_draw_queue(font)


# La scheda di un mostro: tasto, nome e stato; quella aperta è accesa.
func _draw_tab(font: Font, m: int) -> void:
	var rect: Rect2 = _tab_rect(m)
	var color: Color = _color_of_monster(m)
	var status: Array = _monster_status(m)
	var open: bool = m == _current
	var fill: Color = Color(color.darkened(0.45), 0.9) if open else Color(0.06, 0.07, 0.12, 0.85)
	if not open and m == _hover_tab:
		fill = Color(color.darkened(0.6), 0.85)
	_canvas.draw_rect(rect, fill)
	_canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 4.0)), color if status[1] or open else Color(color, 0.4))
	_canvas.draw_rect(rect, OrnateUi.GOLD if open else Color(OrnateUi.GOLD_DIM, 0.5), false, 2.0 if open else 1.0)
	var alpha: float = 1.0 if open or status[1] else 0.55
	var label: String = "%d  %s" % [m + 1, _name_of_monster(m)]
	var size: int = OrnateUi.fit_size(font, label, 18, rect.size.x - 12.0, MIN_FONT_SIZE)
	OrnateUi.text(_canvas, font, rect.position + Vector2(6.0, 26.0), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 12.0, size, Color(OrnateUi.TEXT, alpha))
	var line: String = tab_line(m)
	var line_color: Color = Color(0.75, 0.95, 0.7) if status[1] else (Color(0.6, 0.9, 1.0) if _monster_is_queued(m) else Color(0.95, 0.75, 0.5))
	var line_size: int = OrnateUi.fit_size(font, line, 14, rect.size.x - 12.0, 11)
	OrnateUi.text(_canvas, font, rect.position + Vector2(6.0, 48.0), line, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 12.0, line_size, Color(line_color, alpha))
	# Un rombo d'oro con il numero sopra la scheda di chi è già in coda.
	var place: int = _queue_place_of(m)
	if place != -1:
		_badge(font, rect.position + Vector2(rect.size.x - 4.0, 2.0), place + 1)


# Una riga: tasto, rombo dell'elemento, nome, stato.
func _draw_row(font: Font, k: int) -> void:
	var rect: Rect2 = _row_rect(k)
	var slot: int = _monster_techniques[_current][k]
	var technique: TechniqueData = _techniques[slot]
	var color: Color = technique.type.color
	var available: bool = _is_available(slot)
	if k == _cursor:
		# La riga evidenziata si accende del colore dell'elemento, da sinistra.
		_canvas.draw_polygon(PackedVector2Array([rect.position, rect.position + Vector2(rect.size.x, 0.0), rect.end, rect.position + Vector2(0.0, rect.size.y)]),
				PackedColorArray([Color(color, 0.55), Color(color, 0.08), Color(color, 0.08), Color(color, 0.55)]))
		_canvas.draw_rect(rect, OrnateUi.GOLD, false, 1.5)
		OrnateUi.diamond(_canvas, rect.position + Vector2(-2.0, rect.size.y * 0.5), 6.0, OrnateUi.GOLD)
	var alpha: float = 1.0 if available else 0.45
	# Il tasto, in un riquadro dorato.
	var key_rect: Rect2 = Rect2(rect.position + Vector2(10.0, (rect.size.y - 28.0) * 0.5), Vector2(28.0, 28.0))
	_canvas.draw_rect(key_rect, Color(0.0, 0.0, 0.0, 0.5))
	_canvas.draw_rect(key_rect, Color(OrnateUi.GOLD, alpha), false, 1.5)
	if k < TECHNIQUE_KEYS.size():
		OrnateUi.text(_canvas, font, key_rect.position + Vector2(0.0, 21.0), TECHNIQUE_KEYS[k], HORIZONTAL_ALIGNMENT_CENTER, key_rect.size.x, 18, Color(OrnateUi.GOLD, alpha))
	OrnateUi.diamond(_canvas, rect.position + Vector2(54.0, rect.size.y * 0.5), 7.0, Color(color.lerp(Color.WHITE, 0.15), alpha))
	var status: String = _technique_status(slot)
	var status_width: float = 118.0
	var name_width: float = rect.size.x - 70.0 - status_width
	var name_size: int = OrnateUi.fit_size(font, technique.display_name, 22, name_width, MIN_FONT_SIZE)
	if name_size >= WRAP_BELOW:
		OrnateUi.text(_canvas, font, rect.position + Vector2(68.0, rect.size.y * 0.5 + 8.0), technique.display_name, HORIZONTAL_ALIGNMENT_LEFT, name_width, name_size, Color(OrnateUi.TEXT, alpha))
	else:
		# Un nome lungo va su due righe invece di rimpicciolire troppo.
		_wrapped(font, rect.position + Vector2(68.0, rect.size.y * 0.5 - 4.0), technique.display_name, name_width, 17, Color(OrnateUi.TEXT, alpha))
	var status_color: Color = Color(0.75, 0.95, 0.7) if available else (Color(0.6, 0.9, 1.0) if _queue.has(slot) else Color(0.95, 0.75, 0.5))
	var status_size: int = OrnateUi.fit_size(font, status, 16, status_width - 8.0, 11)
	OrnateUi.text(_canvas, font, Vector2(rect.end.x - status_width, rect.position.y + rect.size.y * 0.5 + 6.0), status, HORIZONTAL_ALIGNMENT_RIGHT, status_width - 8.0, status_size, status_color)
	_draw_upgrade_dots(rect, slot, alpha)


# I pallini dei potenziamenti presi, in fondo a destra della riga sotto lo
# stato: un gruppo per tipo (nell'ordine in cui sono stati presi), un pallino
# per volta, del colore del tipo.
func _draw_upgrade_dots(rect: Rect2, slot: int, alpha: float) -> void:
	var taken: Dictionary = _upgrades_of(slot)
	if taken.is_empty():
		return
	var ids: Array = taken.keys()
	var x: float = rect.end.x - 8.0 - UPGRADE_DOT_RADIUS
	var y: float = rect.end.y - UPGRADE_DOT_RADIUS - 3.0
	var move: TechniqueData = _techniques[slot] if slot < _techniques.size() else null
	for g: int in range(ids.size() - 1, -1, -1):
		var color: Color = move_upgrades.color_of(ids[g], move, OrnateUi.GOLD) if move_upgrades != null else OrnateUi.GOLD
		var diamond: bool = move_upgrades != null and move_upgrades.is_alteration(ids[g], move)
		for n: int in int(taken[ids[g]]):
			if diamond:
				# Un'alterazione (passo M10): un rombo del colore della famiglia.
				_canvas.draw_colored_polygon(_diamond(Vector2(x, y), UPGRADE_DOT_RADIUS + 2.0), Color(OrnateUi.SHADOW, 0.8 * alpha))
				_canvas.draw_colored_polygon(_diamond(Vector2(x, y), UPGRADE_DOT_RADIUS + 1.0), Color(color, alpha))
			else:
				_canvas.draw_circle(Vector2(x, y), UPGRADE_DOT_RADIUS + 1.0, Color(OrnateUi.SHADOW, 0.8 * alpha))
				_canvas.draw_circle(Vector2(x, y), UPGRADE_DOT_RADIUS, Color(color, alpha))
			x -= UPGRADE_DOT_STEP
		x -= UPGRADE_GROUP_GAP


# Un rombo di "raggio" radius attorno a center.
static func _diamond(center: Vector2, radius: float) -> PackedVector2Array:
	return PackedVector2Array([center + Vector2(0.0, -radius), center + Vector2(radius, 0.0), center + Vector2(0.0, radius), center + Vector2(-radius, 0.0)])


func _upgrades_of(slot: int) -> Dictionary:
	return _upgrades[slot] if slot >= 0 and slot < _upgrades.size() else {}


# La riga in alto del riquadro in fondo: elemento, costo e potenziamenti
# della tecnica evidenziata ("" se non c'è una riga evidenziata).
func _footer_title() -> String:
	if _state == State.HIDDEN or _current >= _monster_techniques.size() or _cursor >= _row_count():
		return ""
	var slot: int = _monster_techniques[_current][_cursor]
	var technique: TechniqueData = _techniques[slot]
	var title: String = "%s  ·  costa %d Focus" % [technique.type.display_name, int(_cost_of(slot))]
	var taken: Dictionary = _upgrades_of(slot)
	if not taken.is_empty() and move_upgrades != null:
		title += "  ·  " + move_upgrades.summary(taken, technique)
	return title


# In fondo al pannello: elemento e dati della tecnica evidenziata.
func _draw_footer(font: Font) -> void:
	var rect: Rect2 = _footer_rect()
	OrnateUi.rule(_canvas, Vector2(rect.get_center().x, rect.position.y - PAD * 0.5), rect.size.x * 0.45, OrnateUi.GOLD_DIM)
	if _cursor >= _row_count():
		return
	var technique: TechniqueData = _techniques[_monster_techniques[_current][_cursor]]
	var title: String = _footer_title()
	var title_size: int = OrnateUi.fit_size(font, title, 16, rect.size.x - 8.0, 11)
	OrnateUi.text(_canvas, font, rect.position + Vector2(4.0, 18.0), title, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 8.0, title_size, OrnateUi.GOLD)
	var detail: String = TechniqueInfo.describe(technique)
	_canvas.draw_multiline_string(font, rect.position + Vector2(5.0, 42.0), detail, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 8.0, 15, 2, Color(OrnateUi.SHADOW, 0.8))
	_canvas.draw_multiline_string(font, rect.position + Vector2(4.0, 40.0), detail, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 8.0, 15, 2, Color(0.88, 0.88, 0.9))


# La striscia della coda: tre caselle, nell'ordine in cui partiranno.
func _draw_queue(font: Font) -> void:
	var first: Rect2 = _queue_rect(0)
	var title: String = "Coda  %d / 3" % _queue.size()
	OrnateUi.text(_canvas, font, first.position + Vector2(2.0, -6.0), title, HORIZONTAL_ALIGNMENT_LEFT, PANEL_WIDTH, 16, OrnateUi.GOLD)
	for place: int in 3:
		var rect: Rect2 = _queue_rect(place)
		_canvas.draw_rect(rect, OrnateUi.PANEL)
		if place >= _queue.size():
			_canvas.draw_rect(rect, Color(OrnateUi.GOLD_DIM, 0.4), false, 1.0)
			OrnateUi.text(_canvas, font, rect.position + Vector2(0.0, rect.size.y * 0.5 + 7.0), "—", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 20, Color(OrnateUi.TEXT, 0.35))
			continue
		var slot: int = _queue[place]
		var technique: TechniqueData = _techniques[slot]
		var monster: int = _owner_slots[slot]
		_canvas.draw_rect(Rect2(rect.position, Vector2(5.0, rect.size.y)), technique.type.color)
		_canvas.draw_rect(rect, OrnateUi.GOLD, false, 1.5)
		# Il ritratto piccolo del mostro.
		var data: MonsterData = _monsters[monster] if monster < _monsters.size() else null
		var stage: int = _stages[monster] if monster < _stages.size() else 0
		var texture: Texture2D = data.sprite_at(stage) if data != null else null
		var face: Rect2 = Rect2(rect.position + Vector2(10.0, 8.0), Vector2(rect.size.y - 16.0, rect.size.y - 16.0))
		if texture != null:
			_canvas.draw_texture_rect(texture, face, false)
		else:
			_canvas.draw_circle(face.get_center(), face.size.x * 0.4, _color_of_monster(monster))
		var text_left: float = face.end.x + 6.0
		var width: float = rect.end.x - text_left - 4.0
		_wrapped(font, Vector2(text_left, rect.position.y + 20.0), technique.display_name, width, 15, OrnateUi.TEXT)
		OrnateUi.text(_canvas, font, Vector2(text_left, rect.end.y - 8.0), _name_of_monster(monster), HORIZONTAL_ALIGNMENT_LEFT, width, 13, Color(OrnateUi.GOLD, 0.9))
		_badge(font, rect.position + Vector2(2.0, 2.0), place + 1)


# Testo su al massimo due righe, con l'ombra morbida.
func _wrapped(font: Font, at: Vector2, value: String, width: float, size: int, color: Color) -> void:
	_canvas.draw_multiline_string(font, at + Vector2(1.5, 2.0), value, HORIZONTAL_ALIGNMENT_LEFT, width, size, 2, Color(OrnateUi.SHADOW, OrnateUi.SHADOW.a * color.a))
	_canvas.draw_multiline_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, width, size, 2, color)


# Un rombo d'oro con un numero dentro (l'ordine nella coda).
func _badge(font: Font, at: Vector2, number: int) -> void:
	var size: float = 11.0
	_canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0.0, -size), at + Vector2(size, 0.0), at + Vector2(0.0, size), at + Vector2(-size, 0.0)]), OrnateUi.GOLD)
	_canvas.draw_string(font, at + Vector2(-size, 5.0), str(number), HORIZONTAL_ALIGNMENT_CENTER, size * 2.0, 14, Color(0.08, 0.06, 0.02))


# --- Passo M33b: Affilatura -------------------------------------------------------

# Quanto costa adesso una tecnica, come lo dice il sistema Tempo (-1 = non
# l'ha detto: vale quello del file).
var _focus_cost: float = -1.0


## Da collegare al segnale focus_cost_changed del sistema Tempo: con
## l'Affilatura le tecniche costano meno per qualche secondo.
func on_focus_cost_changed(cost: float) -> void:
	_focus_cost = cost
	if _state != State.HIDDEN and is_node_ready():
		_canvas.queue_redraw()


# Il costo di una tecnica adesso.
func _cost() -> float:
	return _focus_cost if _focus_cost >= 0.0 else time_config.focus_cost_per_technique
