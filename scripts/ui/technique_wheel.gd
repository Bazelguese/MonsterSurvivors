class_name TechniqueWheel
extends CanvasLayer
## Il menu del Focus. Era una ruota a due livelli; dal 2026-12-03 (chiesto da
## Davide: la ruota era troppo ingombrante) è una lista accanto al mostro
## inquadrato. Dal 2026-12-28 in veste smalto (passo S3): qui ci sono stato,
## tasti e quello che c'è da dire; lo disegnano la lista delle lame (FocusMoves),
## la coda in alto a destra (FocusQueue) e la squadra in basso coi comandi
## (FocusSquad). Il nome del file e della classe resta "ruota", così le scene
## restano collegate. Gira a tempo reale.
##
## Comandi (deciso da Davide il 2026-12-03):
## - il Focus si apre già sulle tecniche del primo mostro senza tecnica in coda;
## - A e D (wheel_previous, wheel_next), i tasti 1-3 (pick_1-3) o il clic su
##   un muso cambiano mostro;
## - W e S (move_up, move_down) o la rotella scorrono le tecniche; il mouse
##   sopra una riga la evidenzia;
## - Q, E, R, F (focus_technique_1-4) scelgono subito la prima, seconda, terza
##   e quarta tecnica; clic sinistro su una riga o Invio (focus_accept)
##   scelgono quella evidenziata; scelta una tecnica si passa alla mira;
## - clic destro: dalla mira torna alla lista; sulla lista toglie dalla coda
##   l'ultima tecnica confermata.
## Q, E, R e F sono sempre presi dalla lista a Focus aperto, così R (che fuori
## dal Focus ricomincia la run) non fa mai ripartire per sbaglio.
## - G (focus_swap), o la voce "Cambia" sotto le tecniche (con W/S e Invio, o
##   col clic): chi della riserva entra al posto del mostro aperto (passo R4 di
##   docs/PIANO_RISERVA.md). Si sceglie come una tecnica: Q, E, W/S e Invio, o
##   clic; G o clic destro tornano alle tecniche.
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
## Il mostro leaving va in riserva e entering prende il suo posto (lo decide il
## sistema Riserva).
signal swap_requested(leaving: int, entering: int)
## La voce "Cambia" adesso non si può usare (ricarica, poco Focus): per il suono.
signal swap_refused
## Mentre si mira Hit and Run: deve entrare un altro della riserva.
signal entrant_wanted(slot: int)
## Colpi legati: la tecnica che si stava mirando non si può più mettere in coda
## (costa di più, o non c'è più posto) e si è tornati alla lista: per il suono.
signal aim_refused
## Angelo custode: chi deve proteggere la medusa (-1 = il domatore).
signal guard_requested(who: int)
## La mossa sotto il cursore, o quella che si sta mirando (null = nessuna), e dov'è chi la lancia.
signal technique_watched(technique: TechniqueData, at: Vector2)

enum State { HIDDEN, TECHNIQUES, CHOSEN, SWAP }
## La classe: chi rientra e di quanto, e quanto vale ogni posto della coda.
var _returning: PackedInt32Array = PackedInt32Array()
var _return_bonus: float = 0.0
var _class_factors: PackedFloat32Array = PackedFloat32Array()

## Di quanto deve spostarsi chi lancia perché le reazioni si ricontino da lì.
const WATCH_STEP: float = 0.3
## Le lettere dei tasti delle tecniche, nell'ordine delle righe.
const TECHNIQUE_KEYS: PackedStringArray = ["Q", "E", "R", "F"]
const SWAP_KEY: String = "G"
const GUARD_KEY: String = "B"
## In quanti secondi veri arriva la lista, all'apertura e al cambio di mostro.
const PANEL_FADE_SECONDS: float = 0.3
## Da qui si legge quanto Focus costa una tecnica.
@export var time_config: TimeConfig
## Per sapere quante tecniche stanno in coda (queue_size).
@export var squad_config: SquadConfig
## I tipi di potenziamento delle mosse (nomi e colori dei pallini). Vuoto:
## pallini dorati, senza nomi.
@export var move_upgrades: MoveUpgradesConfig
## Quanto costa un cambio con la riserva.
@export var reserve_config: ReserveConfig
## Colpi legati: costi e posti della coda con le gemme, e la mira che si chiude se
## la tecnica non ci sta più. Vuoto: tutto come prima.
@export var links_config: LinksConfig

@onready var _canvas: Control = %Canvas

var _state: State = State.HIDDEN
var _techniques: Array[TechniqueData] = []
var _owners: Array[MonsterData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _cooldowns: PackedFloat32Array = PackedFloat32Array()
var _late_workers: PackedInt32Array = PackedInt32Array()
var _queue: PackedInt32Array = PackedInt32Array()
var _focus: float = 0.0
# I potenziamenti presi da ogni tecnica (chiave del tipo -> volte), nello
# stesso ordine dell'elenco (technique_upgrades_changed della squadra).
var _upgrades: Array = []
# Colpi legati: la gemma di ogni tecnica (vuoto = nessuna), e quanto si è
# pagata ogni tecnica in coda.
var _gems: Array[MoveGemData] = []
var _paid: PackedFloat32Array = PackedFloat32Array()
# L'ultima anteprima: le mosse in coda più quella mirata, le loro gemme,
# quanti nemici prendono e cosa fanno alla catena.
var _link_moves: Array[TechniqueData] = []
var _link_gems: Array[MoveGemData] = []
var _reach: PackedInt32Array = PackedInt32Array()
var _broken: PackedByteArray = PackedByteArray()
# I mostri della squadra, uno per slot, e le loro tecniche (slot dell'elenco tecniche).
var _monsters: Array[MonsterData] = []
var _monster_techniques: Array[PackedInt32Array] = []
var _names: PackedStringArray = PackedStringArray()  # nome dello stadio di ogni mostro
var _stages: PackedInt32Array = PackedInt32Array()  # stadio di ogni mostro (per il ritratto)
# Batteria (lemure) di ogni mostro: [carica, capienza]; capienza 0 = niente batteria.
var _battery: Array[Vector2i] = []
var _gauge_notes: Dictionary[int, String] = {}  # mostro -> quanto manca a che cambi (la luce)
var _gauges: Dictionary = {}  # mostro -> (quanta riserva ha, massimo)
var _riddles: Dictionary = {}  # mostro -> gli enigmi che fa adesso (Array[RiddleAsk])
var _ardor: Array[Vector2] = []  # per mostro: (ardore, massimo); massimo 0 = non ce l'ha
var _heartbeat: Array[Vector2] = []  # per mostro: (battito, massimo); massimo 0 = non ce l'ha
var _burrow: Array[Vector2] = []  # per mostro: (carica sotto terra, massimo); massimo 0 = non ce l'ha
var _hunger: Array[Vector2] = []  # per mostro: (fame, massimo); massimo 0 = non ce l'ha
var _current: int = 0  # il mostro aperto
# La riserva (R3): chi è in campo, posto per posto (vuoto = tutti). Schede,
# tasti 1-4 e A / D vanno per posto.
var _field: PackedInt32Array = PackedInt32Array()
# Passo R4: chi è in riserva, livello e vita di ogni mostro, e i secondi di
# gioco che mancano al prossimo cambio.
var _reserve: PackedInt32Array = PackedInt32Array()
var _levels: Dictionary = {}  # mostro -> livello
var _life: Dictionary = {}  # mostro -> Vector2(vita, massimo)
var _swap_left: float = 0.0
var _cursor: int = 0  # la riga evidenziata
var _hover_tab: int = -1
var _chosen: int = -1  # slot della tecnica in mira
## La fiamma di Pass the Torch (chi l'ha passata, -1 = nessuna) e chi è affilato.
var _flame_giver: int = -1
var _nectar_giver: int = -1
var _nectar: float = 0.0
var _sharp: PackedInt32Array = PackedInt32Array()
## Chi ha addosso un ciuffo dell'axolotl.
var _grafted: PackedInt32Array = PackedInt32Array()
var _paused: bool = false  # si sta scegliendo una carta o un'evoluzione
# Il pannello appare in dissolvenza quando si apre o si cambia mostro: mentre
# la camera scivola sul mostro nuovo, il mostro si vede attraverso.
var _panel_alpha: float = 1.0
var _list: FocusMoves = FocusMoves.new()
var _line: FocusQueue = FocusQueue.new()
var _faces: FocusSquad = FocusSquad.new()
# Dove sono i mostri: le reazioni si contano da dove sta chi lancia.
var _monster_positions: PackedVector2Array = PackedVector2Array()
var _watched: TechniqueData
var _watched_at: Vector2 = Vector2.ZERO


func _ready() -> void:
	for piece: HudPiece in [_list, _line, _faces]:
		_canvas.add_child(piece)
	_refresh()


func _process(delta: float) -> void:
	_tell_watched()
	if _state != State.HIDDEN:
		_panel_alpha = minf(_panel_alpha + delta / PANEL_FADE_SECONDS, 1.0)
		_list.set_open(_panel_alpha)
		_tell()  # le ricariche e lo stato cambiano col tempo


func _input(event: InputEvent) -> void:
	if _state == State.HIDDEN or _paused:
		return
	if event is InputEventMouseMotion and _is_list():
		var local: Vector2 = (_canvas.make_input_local(event) as InputEventMouse).position
		var row: int = _row_at(local)
		if row != -1 and row != _cursor:
			_cursor = row
			cursor_moved.emit()
		var tab: int = _tab_at(local)
		if tab != _hover_tab:
			_hover_tab = tab
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and _is_list():
		var button: MouseButton = (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_WHEEL_UP or button == MOUSE_BUTTON_WHEEL_DOWN:
			_move_cursor(-1 if button == MOUSE_BUTTON_WHEEL_UP else 1)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed(&"focus_confirm"):
		_on_click(event)
	elif event.is_action_pressed(&"focus_accept"):
		if _is_list():
			_choose_row(_cursor)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"focus_cancel"):
		_on_cancel()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"wheel_previous") or event.is_action_pressed(&"wheel_next"):
		_open_place(posmod(_team().find(_current) + (1 if event.is_action_pressed(&"wheel_next") else -1), maxi(_team().size(), 1)))
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"move_up") or event.is_action_pressed(&"move_down"):
		if _is_list():
			_move_cursor(-1 if event.is_action_pressed(&"move_up") else 1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"focus_swap"):
		if _state == State.SWAP:
			_close_swap()
		elif _state == State.CHOSEN and _chosen >= 0 and _techniques[_chosen].swaps_out:
			entrant_wanted.emit(_chosen)
		else:
			_open_swap()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"focus_guard") and _state == State.TECHNIQUES and _guard_rows() > 0:
		_guard_next()
		get_viewport().set_input_as_handled()
	else:
		for k: int in TECHNIQUE_KEYS.size():
			if event.is_action_pressed(StringName("focus_technique_%d" % (k + 1))):
				if _state == State.CHOSEN:
					_cancel_choice()
				if _state == State.SWAP or k < _row_count():
					_choose_row(k)
				get_viewport().set_input_as_handled()
				return
		for k: int in _team().size():
			if event.is_action_pressed(StringName("pick_%d" % (k + 1))):
				_open_place(k)
				get_viewport().set_input_as_handled()
				return


# Clic sinistro: su una scheda apre quel mostro, su una riga sceglie la tecnica.
# Durante la mira il clic è della mira.
func _on_click(event: InputEvent) -> void:
	if not _is_list() or not event is InputEventMouse:
		return
	var local: Vector2 = (_canvas.make_input_local(event) as InputEventMouse).position
	var tab: int = _tab_at(local)
	if tab != -1:
		_open_place(tab)
		get_viewport().set_input_as_handled()
		return
	var row: int = _row_at(local)
	if row != -1:
		_choose_row(row)
		get_viewport().set_input_as_handled()
	elif _list.whole_rect().has_point(local):
		get_viewport().set_input_as_handled()


# Clic destro: dalla mira alla lista; sulla lista toglie l'ultima dalla coda.
func _on_cancel() -> void:
	match _state:
		State.CHOSEN:
			_cancel_choice()
		State.SWAP:
			_close_swap()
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
	_watch_aim()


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


## Da collegare al segnale technique_gems_changed della squadra: cambiano i
## costi e quante tecniche stanno in coda.
func on_technique_gems_changed(gems: Array[MoveGemData]) -> void:
	_gems = gems
	_refresh()
	_watch_aim()


## Da collegare al segnale link_forecast_changed della squadra.
func on_link_forecast_changed(moves: Array[TechniqueData], gems: Array[MoveGemData], _aims: PackedVector2Array) -> void:
	_link_moves = moves
	_link_gems = gems
	_reach = PackedInt32Array()
	_broken = PackedByteArray()


## Da collegare al segnale link_preview_changed dell'orda.
func on_link_preview_changed(reach: PackedInt32Array, broken: PackedByteArray, _scales: PackedFloat32Array, _linked: PackedVector2Array) -> void:
	_reach = reach
	_broken = broken


## Cosa si scrive nel posto place della coda (vedi LinkView.marks); vuoto coi
## colpi legati spenti o se l'anteprima non parla ancora di quella mossa.
func queue_marks(place: int) -> Dictionary:
	if links_config == null or place >= _link_moves.size() or _link_moves[place].forecast.slot != _slot_at(place):
		return {}
	return LinkView.marks(_link_moves, _link_gems, place, _reach, _broken)


## Da collegare al segnale returning_changed del combattimento.
func on_returning_changed(monsters: PackedInt32Array, bonus: float) -> void:
	_returning = monsters
	_return_bonus = bonus
	_refresh()


## Da collegare al segnale class_forecast_changed del combattimento.
func on_class_forecast_changed(factors: PackedFloat32Array) -> void:
	_class_factors = factors
	_refresh()


## Il foglietto sopra la scheda del mostro m ("" = niente).
func tab_note(m: int) -> String:
	var notes: PackedStringArray = PackedStringArray()
	if _returning.has(m):
		notes.append(ClassData.return_text(_return_bonus))
	if _sharp.has(m):
		notes.append("AFFILATO")
	if _grafted.has(m):
		notes.append("HA IL CIUFFO")
	if _flame_giver >= 0 and m != _flame_giver and not _knocked_out.has(m):
		notes.append("HA LA FIAMMA")
	if _nectar > 0.0 and m != _nectar_giver and not _knocked_out.has(m):
		notes.append("NETTARE +%d%%" % roundi(_nectar * 100.0))
	if _riddles.has(m):
		for ask: RiddleAsk in _riddles[m]:
			notes.append("%s%s" % [ask.short_text(), " " + ask.progress() if ask.progress() != "" else ""])
	return "  ·  ".join(notes)


## Da collegare al segnale riddles_changed della squadra: cosa chiede la sfinge.
func on_riddles_changed(monster: int, asks: Array[RiddleAsk], _left: float, _total: float) -> void:
	if asks.is_empty():
		_riddles.erase(monster)
	else:
		_riddles[monster] = asks


## Da collegare al segnale flame_changed della squadra: chi ha passato la fiamma.
func on_flame_changed(giver: int, _uses: int) -> void:
	_flame_giver = giver
	_refresh()


## Da collegare al segnale monster_positions_changed della squadra.
func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_monster_positions = positions


## Da collegare al segnale nectar_changed della squadra (Nectar Theft).
func on_nectar_changed(giver: int, bonus: float) -> void:
	_nectar_giver = giver
	_nectar = bonus
	_refresh()


## Da collegare al segnale grafts_changed della squadra (Trapianto).
func on_grafts_changed(monsters: PackedInt32Array, _element: TypeData) -> void:
	_grafted = monsters
	_refresh()


## Da collegare al segnale sharpened_changed della squadra.
func on_sharpened_changed(monsters: PackedInt32Array) -> void:
	_sharp = monsters
	_refresh()


## Quanto danno in più dà la classe al posto place della coda ("" = niente).
func boost_text(place: int) -> String:
	if place >= _queue.size() or place >= _class_factors.size() or _class_factors[place] <= 1.0:
		return ""
	# Una mossa che non fa danno non ci guadagna niente.
	var technique: TechniqueData = _techniques[_queue[place]]
	if technique.damage <= 0.0 and technique.damage_per_second <= 0.0:
		return ""
	return ClassData.percent(_class_factors[place] - 1.0)


## Quanti posti ha la coda.
func queue_places() -> int:
	var aimed: int = _chosen if _state == State.CHOSEN else -1
	return maxi(LinkRules.capacity(_queue_gems(aimed), squad_config.queue_size if squad_config != null else 3) + _quick_place(aimed), _queue.size())


# La tecnica al posto place della coda; dopo l'ultima, coi colpi legati, quella
# che si sta mirando (-1 = posto libero).
func _slot_at(place: int) -> int:
	if place < _queue.size():
		return _queue[place]
	return _chosen if links_config != null and _state == State.CHOSEN and place == _queue.size() else -1


## Da collegare al segnale queue_paid_changed del sistema Tempo: il costo delle
## tecniche in coda è quello pagato davvero.
func on_queue_paid_changed(paid: PackedFloat32Array) -> void:
	_paid = paid


## Da collegare al segnale monster_names_changed della squadra: nella lista
## il nome del mostro è quello del suo stadio.
func on_monster_names_changed(names: PackedStringArray) -> void:
	_names = names
	_refresh()


## Da collegare al segnale monster_stages_changed della squadra: il ritratto
## nella coda e nella squadra è quello dello stadio.
func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	_stages = stages


## Da collegare al segnale battery_changed della squadra (lemure).
func on_battery_changed(monster: int, charge: int, capacity: int) -> void:
	while _battery.size() <= monster:
		_battery.append(Vector2i.ZERO)
	_battery[monster] = Vector2i(charge, capacity)


## Da collegare al segnale ardor_changed della squadra (furetto).
func on_ardor_changed(monster: int, ardor: float, maximum: float) -> void:
	while _ardor.size() <= monster:
		_ardor.append(Vector2.ZERO)
	_ardor[monster] = Vector2(ardor, maximum)


## Da collegare al segnale heartbeat_changed della squadra (colibrì).
func on_heartbeat_changed(monster: int, beat: float, maximum: float) -> void:
	while _heartbeat.size() <= monster:
		_heartbeat.append(Vector2.ZERO)
	_heartbeat[monster] = Vector2(beat, maximum)


## Da collegare al segnale burrow_charge_changed della squadra (talpa).
func on_burrow_charge_changed(monster: int, charge: float, maximum: float) -> void:
	while _burrow.size() <= monster:
		_burrow.append(Vector2.ZERO)
	_burrow[monster] = Vector2(charge, maximum)


## Da collegare al segnale hunger_changed della squadra (tasso).
func on_hunger_changed(monster: int, hunger: float, maximum: float) -> void:
	while _hunger.size() <= monster:
		_hunger.append(Vector2.ZERO)
	_hunger[monster] = Vector2(hunger, maximum)


## Da collegare al segnale gauge_changed della squadra (calore, anelli, sigilli).
func on_gauge_changed(monster: int, value: float, maximum: float) -> void:
	_gauges[monster] = Vector2(value, maximum)


## Da collegare al segnale gauge_note_changed della squadra (lucciola: quanto manca).
func on_gauge_note_changed(monster: int, note: String) -> void:
	_gauge_notes[monster] = note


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
	if _gauges.has(m) and _gauges[m].y > 0.0:
		for k: int in _owners.size():
			if _owner_slots[k] == m and _owners[k].gauge != null:
				var line: String = "%s %s" % [_owners[k].gauge.display_name.to_lower(), _owners[k].gauge.told(_gauges[m].x, _gauges[m].y)]
				return "%s, %s" % [line, _gauge_notes[m]] if _gauge_notes.get(m, "") != "" else line
	return _monster_status(m)[0]


## Da collegare al segnale technique_confirmed della mira: si torna alla
## lista, sul prossimo mostro che non ha ancora una tecnica in coda.
func on_technique_confirmed(slot: int, _a: Vector2, _b: Vector2) -> void:
	if _state != State.CHOSEN:
		return
	_chosen = -1
	_state = State.TECHNIQUES
	var used: int = _owner_slots[slot] if slot < _owner_slots.size() else _current
	_current = _next_free_monster(_team().find(used) + 1, used)
	_panel_alpha = 0.0
	_cursor = _first_available_row(_current)
	_refresh()
	monster_selected.emit(_current)


## Da collegare al segnale technique_queue_changed della squadra.
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	_queue = slots
	# Appena messa in coda una tecnica, si passa al prossimo mostro libero.
	if _state == State.TECHNIQUES and _monster_is_queued(_current):
		var next: int = _next_free_monster(_team().find(_current) + 1, _current)
		if next != _current:
			_current = next
			_panel_alpha = 0.0
			_cursor = _first_available_row(_current)
			monster_selected.emit(_current)
	_refresh()
	_watch_aim()


## Da collegare al segnale technique_cooldowns_changed della squadra.
## Vita dei mostri (V5): un mostro a terra è grigio e non si sceglie.
## Da collegare ai segnali monster_knocked_out e monster_revived di MonsterHealth.
var _knocked_out: Dictionary = {}


func on_monster_knocked_out(monster: int) -> void:
	_knocked_out[monster] = true
	if _canvas != null:
		_refresh()


func on_monster_revived(monster: int, _by_tamer: bool) -> void:
	_knocked_out.erase(monster)
	if _canvas != null:
		_refresh()


func on_technique_cooldowns_changed(remaining: PackedFloat32Array) -> void:
	_cooldowns = remaining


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


# --- La riserva (R4) --------------------------------------------------------------

## Da collegare al segnale swap_recharge_changed della riserva.
func on_swap_recharge_changed(left: float, _total: float) -> void:
	_swap_left = left


## Da collegare al segnale level_changed dei livelli dei mostri.
func on_monster_level_changed(monster: int, level: int, _xp: float, _needed: float) -> void:
	_levels[monster] = level


## Da collegare al segnale life_changed di MonsterHealth.
func on_monster_life_changed(monster: int, life: float, max_life: float) -> void:
	_life[monster] = Vector2(life, max_life)


# Se è aperta una lista: le tecniche, o chi entra dalla riserva.
func _is_list() -> bool:
	return _state == State.TECHNIQUES or _state == State.SWAP


# Le righe della lista aperta: chi è in riserva, o le tecniche più "Cambia".
func _line_count() -> int:
	return _reserve.size() if _state == State.SWAP else _row_count() + _swap_rows() + _guard_rows()


func _swap_rows() -> int:
	return 0 if _reserve.is_empty() else 1


# --- Le passive (Angelo custode, Dormiglione, Debito di sangue) ------------------

var _guardian: int = -1
var _guarded: int = -1
var _asleep: PackedInt32Array = PackedInt32Array()
var _seized: PackedInt32Array = PackedInt32Array()
var _seized_word: String = "preso"


## Da collegare al segnale barred_changed della sfida: chi sta fermo non è preso, guarda.
func on_barred_changed(active: bool) -> void:
	_seized_word = "guarda" if active else "preso"
var _passives: Array[PassiveData] = []
var _only: Dictionary[int, TechniqueData] = {}  # mostro -> l'unica mossa che può usare
var _spare_places: int = 0
var _tamer_hp: int = 0
var _tamer_max_hp: int = 0


## Da collegare al segnale guard_changed della squadra.
func on_guard_changed(guardian: int, guarded: int, _share: float) -> void:
	_guardian = guardian
	_guarded = guarded
	_refresh()


## Da collegare al segnale asleep_changed della squadra: chi dorme non si sceglie.
func on_asleep_changed(monsters: PackedInt32Array) -> void:
	_asleep = monsters
	_refresh()


## Da collegare al segnale seized_changed della squadra: chi è tenuto fermo dal boss non si sceglie.
func on_seized_changed(monsters: PackedInt32Array) -> void:
	_seized = monsters
	_refresh()


## Da collegare al segnale only_move_changed della squadra (Idea fissa).
func on_only_move_changed(monster: int, move: TechniqueData) -> void:
	_only[monster] = move
	_refresh()


## Da collegare al segnale spare_places_changed della squadra (Risparmiatore).
func on_spare_places_changed(count: int) -> void:
	_spare_places = count
	_refresh()


# Idea fissa: il suo mostro adesso pensa a un'altra mossa.
func _is_shut(slot: int) -> bool:
	var only: TechniqueData = _only.get(_owner_slots[slot]) if slot < _owner_slots.size() else null
	return only != null and _techniques[slot].source_file() != only


## Da collegare al segnale active_passives_changed della squadra.
func on_passives_changed(passives: Array[PassiveData]) -> void:
	_passives = passives
	_refresh()


## Da collegare al segnale hp_changed del domatore (Debito di sangue).
func on_tamer_hp_changed(hp: int, max_hp: int) -> void:
	_tamer_hp = hp
	_tamer_max_hp = max_hp


# La voce "Protegge" c'è solo sul mostro che può scegliere, se ha un compagno.
func _guard_rows() -> int:
	return 1 if _guardian >= 0 and _guardian == _current and _guard_choices().size() > 1 else 0


# Chi può proteggere: il domatore (-1) e i compagni in piedi.
func _guard_choices() -> PackedInt32Array:
	var choices: PackedInt32Array = PackedInt32Array([-1])
	for m: int in _team():
		if m != _guardian and not _knocked_out.has(m):
			choices.append(m)
	return choices


func _guard_next() -> void:
	var choices: PackedInt32Array = _guard_choices()
	guard_requested.emit(choices[(choices.find(_guarded) + 1) % choices.size()])
	cursor_moved.emit()


func _guard_status() -> String:
	return "te" if _guarded < 0 else _name_of_monster(_guarded)


# Se si può pagare la mossa: col Focus o, per chi ha il Debito di sangue, anche in vita.
func _affords(slot: int) -> bool:
	return _focus >= _cost_of(slot) or (_debt_of(slot) > 0.0 and _life_cost(slot) < _tamer_hp)


# Quanta vita del domatore vale un punto di Focus che manca (0 = non si può).
func _debt_of(slot: int) -> float:
	var owner: int = _owner_slots[slot] if slot < _owner_slots.size() else -1
	var passive: PassiveData = _passives[owner] if owner >= 0 and owner < _passives.size() else null
	return passive.heal_fraction if passive != null and passive.effect == PassiveData.Effect.BLOOD_DEBT else 0.0


# La vita che costa adesso la mossa (0 = basta il Focus).
func _life_cost(slot: int) -> int:
	return ceili(maxf(_cost_of(slot) - _focus, 0.0) * _debt_of(slot) * _tamer_max_hp)


# Quanto costa, da scrivere: "30 Focus", "12 Focus e 9 vita".
func _price_text(slot: int) -> String:
	var life: int = 0 if _queue.has(slot) else _life_cost(slot)
	return "%d Focus" % int(_cost_of(slot)) if life <= 0 else "%d Focus e %d vita" % [int(_focus), life]


func _can_swap() -> bool:
	return not _reserve.is_empty() and _swap_left <= 0.0 and _focus >= _swap_cost()


func _swap_cost() -> float:
	return reserve_config.swap_focus_cost if reserve_config != null else 0.0


# Quello che dice la voce "Cambia" (vuoto: riserva vuota, la voce non c'è).
func _swap_status() -> String:
	if _reserve.is_empty():
		return ""
	if _swap_left > 0.0:
		return "%d s" % ceili(_swap_left)
	if _focus < _swap_cost():
		return "serve %d Focus" % int(_swap_cost())
	return "%d Focus" % int(_swap_cost())


func _open_swap() -> void:
	if _reserve.is_empty():
		return
	if not _can_swap():
		swap_refused.emit()
		return
	if _state == State.CHOSEN:
		_cancel_choice()
	_state = State.SWAP
	_cursor = 0
	cursor_moved.emit()
	_refresh()


func _close_swap() -> void:
	_state = State.TECHNIQUES
	_cursor = _row_count()
	cursor_moved.emit()
	_refresh()


# Come sta un mostro della riserva: "Liv. 5 · Vita 60/100", o a terra.
func _reserve_line(monster: int) -> String:
	var life: Vector2 = _life.get(monster, Vector2.ZERO)
	var state: String = "a terra" if _knocked_out.has(monster) else "Vita %d/%d" % [roundi(life.x), roundi(life.y)]
	return "Liv. %d · %s" % [_levels.get(monster, 1), state]


# Sceglie la riga k: una tecnica del mostro aperto, se si può (si passa alla
# mira), la voce "Cambia", o chi entra dalla riserva.
func _choose_row(k: int) -> void:
	if _state == State.SWAP:
		if k >= 0 and k < _reserve.size():
			swap_requested.emit(_current, _reserve[k])
		return
	if k == _row_count() and _swap_rows() > 0:
		_open_swap()
		return
	if k == _row_count() + _swap_rows() and _guard_rows() > 0:
		_guard_next()
		return
	if k < 0 or k >= _row_count():
		return
	var slot: int = _monster_techniques[_current][k]
	_cursor = k
	if not _is_available(slot):
		return
	_chosen = slot
	_state = State.CHOSEN
	_refresh()
	technique_chosen.emit(_chosen)


func _move_cursor(step: int) -> void:
	var count: int = _line_count()
	if count == 0:
		return
	_cursor = posmod(_cursor + step, count)
	cursor_moved.emit()


# Colpi legati: mentre si mira il prezzo può salire e i posti in coda possono
# calare (Staffetta o Quarta corda a terra). Si guarda a fine fotogramma, quando
# tutti i segnali dello stesso momento sono arrivati.
func _watch_aim() -> void:
	if links_config != null and _state == State.CHOSEN:
		_check_aim.call_deferred()


# Se la tecnica che si mira non si può più mettere in coda si torna alla lista.
# Se è andato a terra il suo mostro no: la mira resta, come sempre.
func _check_aim() -> void:
	if _state != State.CHOSEN or _knocked_out.has(_owner_slots[_chosen]):
		return
	if _queue_full(_chosen) or not _affords(_chosen):
		_cancel_choice()
		aim_refused.emit()


func _cancel_choice() -> void:
	_chosen = -1
	_state = State.TECHNIQUES
	_refresh()
	choice_cancelled.emit()


# Il primo mostro in campo senza tecnica in coda, a partire dal posto from
# (compreso); se sono tutti in coda, fallback.
func _next_free_monster(from: int, fallback: int = -1) -> int:
	var team: PackedInt32Array = _team()
	for k: int in team.size():
		var monster: int = team[(from + k) % team.size()]
		if not _monster_is_queued(monster):
			return monster
	if fallback != -1 or team.is_empty():
		return maxi(fallback, 0)
	return team[clampi(from, 0, team.size() - 1)]


# I mostri in campo, nell'ordine dei posti.
func _team() -> PackedInt32Array:
	return PackedInt32Array(range(_monsters.size())) if _field.is_empty() else _field


func _open_place(place: int) -> void:
	var team: PackedInt32Array = _team()
	if place >= 0 and place < team.size():
		_open_monster(team[place])


## Da collegare al segnale field_changed della riserva. Se il mostro aperto è
## uscito, si apre quello entrato al suo posto.
func on_field_changed(field: PackedInt32Array, reserve: PackedInt32Array) -> void:
	_reserve = reserve
	if _state == State.SWAP:
		_state = State.TECHNIQUES
	var place: int = _team().find(_current)
	_field = field
	if ReserveSystem.is_out(field, _current):
		if _state == State.CHOSEN:
			_cancel_choice()
		_current = field[clampi(place, 0, field.size() - 1)]
		_cursor = _first_available_row(_current)
		_panel_alpha = 0.0
		if _state != State.HIDDEN:
			monster_selected.emit(_current)
	_refresh()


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
	_tell()
	_emit_spotlight()


# Dice quale mossa si guarda, quando cambia o quando chi la lancia si è spostato.
func _tell_watched() -> void:
	var technique: TechniqueData = null
	var owner_slot: int = _current
	if _state == State.CHOSEN and _chosen >= 0 and _chosen < _techniques.size():
		technique = _techniques[_chosen]
		owner_slot = _owner_slots[_chosen]
	elif _state == State.TECHNIQUES and not _paused and _cursor >= 0 and _cursor < _row_count():
		technique = _techniques[_monster_techniques[_current][_cursor]]
	var at: Vector2 = _monster_positions[owner_slot] if owner_slot >= 0 and owner_slot < _monster_positions.size() else Vector2.ZERO
	if technique == _watched and (technique == null or at.distance_squared_to(_watched_at) < WATCH_STEP * WATCH_STEP):
		return
	_watched = technique
	_watched_at = at
	technique_watched.emit(technique, at)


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
	if slot < _owner_slots.size() and (_knocked_out.has(_owner_slots[slot]) or _asleep.has(_owner_slots[slot]) or _seized.has(_owner_slots[slot])):
		return false
	return _is_rested(slot) and not _queue.has(slot) and not _is_shut(slot) and not _queue_full(slot) \
			and _affords(slot)


# Se in coda non c'è posto per questa tecnica: Quarta corda, in coda o su di
# lei, ne fa stare una in più.
func _queue_full(slot: int) -> bool:
	return squad_config != null and _queue.size() >= LinkRules.capacity(_queue_gems(slot), squad_config.queue_size) + _quick_place(slot)


# Lesto (falena): il posto in più della sua mossa senza danno (entering -1 = solo la coda).
func _quick_place(entering: int = -1) -> int:
	var moves: Array[TechniqueData] = []
	var owners: PackedInt32Array = PackedInt32Array()
	for slot: int in _queue + (PackedInt32Array([entering]) if entering != -1 else PackedInt32Array()):
		moves.append(_techniques[slot])
		owners.append(_owner_slots[slot])
	return LinkRules.quick_place(moves, owners, _passives, _spare_places)


# Le gemme della coda, in ordine, più quella della tecnica entering in fondo
# (-1 = solo la coda).
func _queue_gems(entering: int = -1) -> Array[MoveGemData]:
	var gems: Array[MoveGemData] = []
	for queued: int in _queue:
		gems.append(_gem_of(queued))
	if entering != -1:
		gems.append(_gem_of(entering))
	return gems


func _gem_of(slot: int) -> MoveGemData:
	return _gems[slot] if links_config != null and slot >= 0 and slot < _gems.size() else null


# Quante tecniche di questo mostro sono già in coda.
func _queued_count(monster: int) -> int:
	var count: int = 0
	for queued: int in _queue:
		if queued < _owner_slots.size() and _owner_slots[queued] == monster:
			count += 1
	return count


# Quanto costerebbe adesso mettere in coda questa tecnica: il costo di base
# (con lo sconto dell'Affilatura) più il supplemento per ogni tecnica dello
# stesso mostro già in coda, e quello che cambiano le gemme. Una tecnica già in
# coda: coi colpi legati quanto si è pagata, se no quanto costa la sua.
func _cost_of(slot: int) -> float:
	var place: int = _queue.find(slot)
	if links_config != null and place != -1 and place < _paid.size():
		return _paid[place]
	# Cimeli (mappa delle zone): la prima della coda è gratis.
	if _first_free and (place == 0 or _queue.is_empty()):
		return 0.0
	var monster: int = _owner_slots[slot] if slot < _owner_slots.size() else -1
	if place == -1 and _warm.has(monster):
		return 0.0
	var repeat: int = _queued_count(monster)
	var gems: Array[MoveGemData] = _queue_gems(slot)
	if place != -1:
		repeat = 0
		for queued: int in _queue:
			if queued == slot:
				break
			if queued < _owner_slots.size() and _owner_slots[queued] == monster:
				repeat += 1
	var base: float = time_config.focus_cost_per_technique
	var share: float = _cost() / base if base > 0.0 else 1.0
	return LinkRules.cost(base, time_config.focus_cost_repeat, share, repeat, gems, place if place != -1 else _queue.size())


func _monster_is_queued(monster: int) -> bool:
	return _queue_place_of(monster) != -1


# A che posto della coda sta la tecnica del mostro (-1 = non è in coda).
func _queue_place_of(monster: int) -> int:
	for place: int in _queue.size():
		if _queue[place] < _owner_slots.size() and _owner_slots[_queue[place]] == monster:
			return place
	return -1


# È pronta, o chi la usa fa gli straordinari.
func _is_rested(slot: int) -> bool:
	return _cooldown_of(slot) <= 0.0 or slot < _owner_slots.size() and _late_workers.has(_owner_slots[slot])


## Da collegare al segnale late_workers_changed della squadra (Straordinari).
func on_late_workers_changed(monsters: PackedInt32Array) -> void:
	_late_workers = monsters


func _cooldown_of(slot: int) -> float:
	return _cooldowns[slot] if slot < _cooldowns.size() else 0.0


# Perché una tecnica non si può scegliere, oppure "pronta".
func _technique_status(slot: int) -> String:
	if slot < _owner_slots.size() and _knocked_out.has(_owner_slots[slot]):
		return "a terra"
	var place: int = _queue.find(slot)
	if place != -1:
		return "in coda (%d)" % (place + 1)
	if _seized.has(_owner_slots[slot]):
		return _seized_word
	if _asleep.has(_owner_slots[slot]):
		return "dorme"
	if _is_shut(slot):
		return "pensa ad altro"
	var left: float = _cooldown_of(slot)
	if left > 0.0:
		return "%.1f s, o subito" % left if _is_rested(slot) else "%.1f s" % left
	if _queue_full(slot):
		return "coda piena"
	if not _affords(slot):
		return "serve %d Focus" % int(_cost_of(slot))
	if _focus < _cost_of(slot):
		return "%d vita" % _life_cost(slot)
	# Una tecnica in più dello stesso mostro, o con una gemma che cambia il
	# prezzo: si vede quanto costa.
	if _queued_count(_owner_slots[slot]) > 0 or not is_equal_approx(_cost_of(slot), _cost()):
		return "pronta · %d" % int(_cost_of(slot))
	return "pronta"


# Lo stato di un mostro nella sua scheda, e se ha qualcosa da lanciare.
func _monster_status(monster: int) -> Array:
	if _knocked_out.has(monster):
		return ["a terra", false]
	if _seized.has(monster):
		return [_seized_word, false]
	if _asleep.has(monster) and not _monster_is_queued(monster):
		return ["dorme", false]
	var slots: PackedInt32Array = _monster_techniques[monster]
	if slots.is_empty():
		return ["nessuna tecnica", false]
	var queued: int = _queued_count(monster)
	var ready_count: int = 0
	var fits: bool = false  # almeno una pronta trova posto in coda
	var affords: bool = false
	var cheapest: float = INF
	for slot: int in slots:
		if _is_rested(slot) and not _queue.has(slot) and not _is_shut(slot):
			ready_count += 1
			if not _queue_full(slot):
				fits = true
				cheapest = minf(cheapest, _cost_of(slot))
				affords = affords or _affords(slot)
	var can_add: bool = fits and affords
	if queued > 0:
		# In coda, e magari può aggiungerne ancora (costano di più).
		var place: int = _queue_place_of(monster)
		var line: String = "in coda (%d)" % (place + 1) if queued == 1 else "in coda ×%d" % queued
		return [line, can_add]
	if ready_count == 0:
		return ["in ricarica", false]
	if not fits:
		return ["coda piena", false]
	if not affords:
		return ["serve %d Focus" % int(cheapest), false]
	return ["%d di %d pronte" % [ready_count, slots.size()], true]


# Il nome del mostro: quello del suo stadio, se è arrivato.
func _name_of_monster(monster: int) -> String:
	if monster >= 0 and monster < _names.size():
		return _names[monster]
	if monster >= 0 and monster < _monsters.size() and _monsters[monster] != null:
		return _monsters[monster].display_name
	return ""


func _tones_of_monster(monster: int) -> EnamelTones:
	var data: MonsterData = _monsters[monster] if monster >= 0 and monster < _monsters.size() else null
	return Enamel.element(data.primary_type if data != null else null)


# Il disegno di un mostro al suo stadio.
func _picture_of(monster: int) -> Texture2D:
	var data: MonsterData = _monsters[monster] if monster < _monsters.size() else null
	return data.sprite_at(_stages[monster] if monster < _stages.size() else 0) if data != null else null


func _face_of(monster: int) -> Rect2:
	var picture: Texture2D = _picture_of(monster)
	return _monsters[monster].face_of(picture) if picture != null else Rect2()


## Cosa mostra il menu adesso (serve alle scene di prova): "level" (hidden,
## techniques, aiming, swap), "monster" aperto (-1 = nessuno), "current" (il mostro
## aperto, quello inquadrato dalla camera), "sectors" (i nomi delle tecniche
## nelle righe), "available" (se ogni riga si può scegliere), "status" (lo
## stato di ogni riga), "cursor" (la riga evidenziata), "tabs" (nome e stato
## di ogni mostro), "queue" (le caselle della coda), "visible" (la lista),
## "upgrades" (i pallini di ogni riga, contati: "2 1" = un gruppo di 2 e uno
## di 1), "swap" (cosa dice la voce "Cambia", "" se non c'è), "reserve" (nome,
## livello e vita di chi è in riserva) e "footer" (la riga dei potenziamenti della tecnica evidenziata).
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
	for m: int in _team():
		tabs.append("%s: %s" % [_name_of_monster(m), _monster_status(m)[0]])
	var queue: PackedStringArray = PackedStringArray()
	for slot: int in _queue:
		queue.append("%s: %s" % [_name_of_monster(_owner_slots[slot]), _techniques[slot].display_name])
	var opened: int = _current if _state != State.HIDDEN else -1
	var reserve: PackedStringArray = PackedStringArray()
	for monster: int in _reserve:
		reserve.append("%s: %s" % [_name_of_monster(monster), _reserve_line(monster)])
	return {"level": ["hidden", "techniques", "aiming", "swap"][_state], "monster": opened,
			"current": _current, "sectors": names, "available": available, "status": status,
			"cursor": _cursor, "tabs": tabs, "queue": queue,
			"visible": _canvas.visible and _is_list(),
			"swap": _swap_status(), "reserve": reserve,
			"guard": _guard_status() if _guard_rows() > 0 else "",
			"upgrades": upgrades, "footer": _footer_title()}


## Il centro della riga k sullo schermo (serve alle scene di prova per
## cliccarci sopra). Il nome viene dalla ruota di prima: le righe erano spicchi.
func sector_center(k: int) -> Vector2:
	return _canvas.get_global_transform_with_canvas() * _list.row_rect(k).get_center()


## Il centro del muso del posto m sullo schermo (per le scene di prova).
func tab_center(m: int) -> Vector2:
	return _canvas.get_global_transform_with_canvas() * _faces.face_rect(m).get_center()


## I tre pezzi che disegnano il menu. Per le prove.
func moves_piece() -> FocusMoves:
	return _list


func queue_piece() -> FocusQueue:
	return _line


func squad_piece() -> FocusSquad:
	return _faces


func _row_at(point: Vector2) -> int:
	return _list.row_at(point) if _is_list() else -1


func _tab_at(point: Vector2) -> int:
	return _faces.face_at(point) if _is_list() else -1


# --- Quello che c'è da disegnare (veste smalto, passo S3) -------------------------

# Ogni pezzo si riscolpisce da sé, e solo se è cambiato qualcosa che si vede.
func _tell() -> void:
	if _state == State.HIDDEN or _monsters.is_empty() or not is_node_ready():
		return
	_list.visible = _is_list()
	if _is_list():
		var rows: Array[FocusMoves.Row] = _reserve_rows() if _state == State.SWAP else _move_rows()
		_list.show_list(_name_of_monster(_current), rows, _cursor, footer_lines())
	_line.show_places(_queue_shown())
	_faces.show_squad(_squad_shown())
	_faces.show_keys(_keys_shown())


func _move_rows() -> Array[FocusMoves.Row]:
	var rows: Array[FocusMoves.Row] = []
	for k: int in _row_count():
		var slot: int = _monster_techniques[_current][k]
		var move: TechniqueData = _techniques[slot]
		var row: FocusMoves.Row = _new_row(TECHNIQUE_KEYS[k] if k < TECHNIQUE_KEYS.size() else "", move.display_name, Enamel.element(move.type))
		row.is_ready = _is_available(slot)
		row.cost = int(_cost_of(slot))
		row.is_alarm = row.is_ready and _focus < _cost_of(slot)
		# Una mossa pronta si vede dal colore: a destra il suo carattere.
		row.note = _technique_status(slot)
		if row.is_ready and not row.is_alarm:
			row.note = move.character.display_name if links_config != null and move.character != null else ""
		row.has_gem = _gem_of(slot) != null
		var taken: Dictionary = _upgrades_of(slot)
		for id: Variant in taken:
			var tint: Color = move_upgrades.color_of(id, move, Color.WHITE) if move_upgrades != null else Color.WHITE
			for n: int in int(taken[id]):
				row.dots.append([tint, move_upgrades != null and move_upgrades.is_alteration(id, move)])
		rows.append(row)
	if _swap_rows() > 0:
		var swap: FocusMoves.Row = _new_row(SWAP_KEY, "Cambia", Enamel.CONFIG.gold)
		swap.is_ready = _can_swap()
		swap.cost = int(_swap_cost())
		swap.note = "" if swap.is_ready else _swap_status()
		rows.append(swap)
	if _guard_rows() > 0:
		var guard: FocusMoves.Row = _new_row(GUARD_KEY, "Protegge", Enamel.CONFIG.gold)
		guard.note = _guard_status()
		rows.append(guard)
	return rows


func _reserve_rows() -> Array[FocusMoves.Row]:
	var rows: Array[FocusMoves.Row] = []
	for k: int in _reserve.size():
		var row: FocusMoves.Row = _new_row(TECHNIQUE_KEYS[k] if k < TECHNIQUE_KEYS.size() else "", _name_of_monster(_reserve[k]), _tones_of_monster(_reserve[k]))
		row.note = _reserve_line(_reserve[k])
		rows.append(row)
	return rows


static func _new_row(key: String, called: String, tones: EnamelTones) -> FocusMoves.Row:
	var row: FocusMoves.Row = FocusMoves.Row.new()
	row.key = key
	row.name = called
	row.tones = tones
	return row


func _upgrades_of(slot: int) -> Dictionary:
	return _upgrades[slot] if slot >= 0 and slot < _upgrades.size() else {}


# Elemento, costo e potenziamenti della tecnica evidenziata ("" se non c'è una
# riga evidenziata). Per le prove: sullo schermo il costo è la gemma azzurra.
func _footer_title() -> String:
	if _state == State.HIDDEN or _state == State.SWAP or _current >= _monster_techniques.size() or _cursor >= _row_count():
		return ""
	var slot: int = _monster_techniques[_current][_cursor]
	var title: String = "%s  ·  costa %d Focus" % [_techniques[slot].type.display_name, int(_cost_of(slot))]
	var taken: String = _taken_line(slot)
	return title if taken == "" else title + "  ·  " + taken


func _taken_line(slot: int) -> String:
	var taken: Dictionary = _upgrades_of(slot)
	return move_upgrades.summary(taken, _techniques[slot]) if not taken.is_empty() and move_upgrades != null else ""


## Cosa fa la riga evidenziata, una frase per voce: [testo, colore]. Di una
## tecnica: elemento e potenziamenti, coi colpi legati carattere e gemma, e la
## descrizione. Per il disegno e le prove.
func footer_lines() -> Array[Array]:
	var white: Color = Enamel.CONFIG.paper
	var out: Array[Array] = []
	if _state == State.SWAP or _cursor >= _row_count():
		for line: String in _swap_lines():
			out.append([line, white if out.size() > 0 else Enamel.CONFIG.bright])
		return out
	var slot: int = _monster_techniques[_current][_cursor]
	var technique: TechniqueData = _techniques[slot]
	var taken: String = _taken_line(slot)
	out.append([technique.type.display_name + ("  ·  " + taken if taken != "" else ""), Enamel.element(technique.type).tones[4]])
	out.append([TechniqueInfo.describe(technique, null, _gem_of(slot)), white])
	var character: String = MoveChoice.character_line(technique, links_config, _gem_of(slot))
	if character != "":
		out.append([character, Enamel.CONFIG.bright])
	for asks: Array in _riddles.values():
		if asks.any(func(ask: RiddleAsk) -> bool: return ask.is_answered_by(technique)):
			out.append(["Risponde all'enigma", Enamel.CONFIG.bright])
	return out


# Per la voce "Cambia", per chi può entrare (le sue mosse) e per chi protegge.
func _swap_lines() -> PackedStringArray:
	if _cursor >= _line_count():
		return PackedStringArray()
	if _state == State.SWAP:
		var monster: int = _reserve[_cursor]
		var moves: PackedStringArray = PackedStringArray()
		for slot: int in _monster_techniques[monster] if monster < _monster_techniques.size() else PackedInt32Array():
			moves.append(_techniques[slot].display_name)
		return PackedStringArray(["Entra al posto di %s  ·  costa %d Focus" % [_name_of_monster(_current), int(_swap_cost())], "Mosse: %s" % ", ".join(moves)])
	if _cursor >= _row_count() + _swap_rows():
		return PackedStringArray(["Angelo custode  ·  protegge %s" % _guard_status(),
				"Chi protegge si salva dal colpo che lo stenderebbe, e %s torna piccola. Invio o %s: cambia chi." % [_name_of_monster(_guardian), GUARD_KEY]])
	return PackedStringArray(["Cambio con la riserva  ·  costa %d Focus" % int(_swap_cost()),
			"Un mostro della riserva prende il posto di %s, con la vita che aveva. Poi servono %d s per un altro cambio." % [_name_of_monster(_current), int(reserve_config.swap_recharge_seconds) if reserve_config != null else 0]])


func _queue_shown() -> Array[FocusQueue.Place]:
	var places: Array[FocusQueue.Place] = []
	for k: int in queue_places():
		var place: FocusQueue.Place = FocusQueue.Place.new()
		var slot: int = _slot_at(k)
		if slot != -1:
			var owner: int = _owner_slots[slot]
			place.name = _techniques[slot].display_name
			place.tones = Enamel.element(_techniques[slot].type)
			place.picture = _picture_of(owner)
			place.face = _face_of(owner)
			place.is_aimed = k >= _queue.size()
			place.cost = int(_cost_of(slot))
			place.boost = boost_text(k)
			var marks: Dictionary = queue_marks(k)
			if not marks.is_empty():
				place.reach = marks.text
				place.is_broken = marks.broken
				place.characters = marks.characters
		places.append(place)
	return places


func _squad_shown() -> Array[FocusSquad.Face]:
	var faces: Array[FocusSquad.Face] = []
	var team: PackedInt32Array = _team()
	for k: int in team.size():
		var m: int = team[k]
		var face: FocusSquad.Face = FocusSquad.Face.new()
		face.name = _name_of_monster(m)
		face.tones = _tones_of_monster(m)
		face.picture = _picture_of(m)
		face.face = _face_of(m)
		face.line = tab_line(m)
		face.tag = tab_note(m)
		face.place = _queue_place_of(m) + 1
		face.is_open = m == (_owner_slots[_chosen] if _state == State.CHOSEN else _current)
		face.is_ready = _monster_status(m)[1]
		face.is_lit = k == _hover_tab
		face.is_down = _knocked_out.has(m)
		faces.append(face)
	return faces


# I comandi che servono adesso, in basso a destra: [tasto, cosa fa]. I tasti di
# mosse e mostri si leggono già sulle loro gemme.
func _keys_shown() -> Array[Array]:
	var keys: Array[Array] = []
	match _state:
		State.TECHNIQUES:
			keys.append_array([["W S  Invio", "mossa"], ["A D", "mostro"]])
			if not _queue.is_empty():
				keys.append(["Clic destro", "togli l'ultima"])
		State.SWAP:
			keys.append_array([["W S  Invio", "chi entra"], [SWAP_KEY, "torna alle mosse"]])
		State.CHOSEN:
			keys.append_array([["Clic destro", "torna alla lista"], ["Clic", "conferma, %s" % _price_text(_chosen)]])
			return keys
	keys.append(["Spazio", "esci" if _queue.is_empty() else "lancia"])
	return keys


# --- Passo M33b: Affilatura -------------------------------------------------------

# Quanto costa adesso una tecnica, come lo dice il sistema Tempo (-1 = non
# l'ha detto: vale quello del file).
var _focus_cost: float = -1.0
var _first_free: bool = false


## Da collegare al segnale warm_changed della squadra (Sangue caldo): la prossima mossa di questi è gratis.
func on_warm_changed(monsters: PackedInt32Array) -> void:
	_warm = monsters


var _warm: PackedInt32Array = PackedInt32Array()


## Da collegare al segnale first_free_changed dei cimeli (mappa delle zone).
func on_first_free_changed(active: bool) -> void:
	_first_free = active


## Da collegare al segnale focus_cost_changed del sistema Tempo: con
## l'Affilatura le tecniche costano meno per qualche secondo.
func on_focus_cost_changed(cost: float) -> void:
	_focus_cost = cost
	_watch_aim()


# Il costo di una tecnica adesso.
func _cost() -> float:
	return _focus_cost if _focus_cost >= 0.0 else time_config.focus_cost_per_technique
