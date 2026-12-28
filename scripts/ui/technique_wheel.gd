class_name TechniqueWheel
extends CanvasLayer
## Il menu del Focus. Era una ruota a due livelli; dal 2026-12-03 (chiesto da
## Davide: la ruota era troppo ingombrante) è una lista accanto al mostro
## inquadrato, con in alto le schede dei mostri, sotto una riga per ogni
## tecnica del mostro scelto e in fondo i dati della tecnica evidenziata (con
## i potenziamenti presi, che nella riga sono pallini del colore del tipo:
## passo M9). Dal 2026-12-19 in veste Elettrico (ElectricUi, passo E3): il nome
## del mostro grande, le tecniche come stelle in orbita attorno a lui e come
## riquadri inclinati del colore dell'elemento, la descrizione su un foglietto
## bianco. In alto a destra la coda ("COSTELLAZIONE"): quello che partirà alla
## chiusura del Focus. Il nome del file e della classe resta "ruota", così le
## scene restano collegate. Gira a tempo reale.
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

const BOOST_SIZE: int = 15
## Di quanto deve spostarsi chi lancia perché le reazioni si ricontino da lì.
const WATCH_STEP: float = 0.3

## Le scritte di un posto della coda: nome, chi la lancia, carattere acceso o
## spento, quanti nemici prende, catena spezzata.
enum Mark { NAME, WHO, ON, OFF, REACH, BREAKS }

# Misure, in pixel dello schermo di riferimento (1920x1080). Veste Elettrico
# (passo E3, 2026-12-19): niente pannello scuro, riquadri inclinati colorati.
const PANEL_WIDTH: float = 470.0
const PAD: float = 12.0
const TAB_HEIGHT: float = 52.0
## Lo spazio del nome grande del mostro, e la sua grandezza.
const NAME_HEIGHT: float = 72.0
const NAME_SIZE: int = 64
const ROW_HEIGHT: float = 62.0
const ROW_NAME_SIZE: int = 36
## Quanto spazio al massimo prende lo stato in fondo alla riga (pixel).
const STATUS_WIDTH: float = 150.0
const FOOTER_HEIGHT: float = 86.0
## Coi colpi legati il foglietto in fondo è più alto: carattere e gemma interi
## (grandezza), poi la descrizione (grandezza e righe).
const FOOTER_NOTE_SIZE: int = 16
const FOOTER_TEXT_SIZE: int = 17
const FOOTER_TEXT_LINES: int = 2
## Il foglietto è tagliato di sbieco, e più è alto più lo sbieco è largo: il
## margine del testo a sinistra e a destra, di sempre e coi colpi legati.
const FOOTER_INSET: Vector2 = Vector2(22.0, 26.0)
const LINKS_FOOTER_INSET: Vector2 = Vector2(40.0, 28.0)
## Una riga che non si può scegliere: grigia.
const UNAVAILABLE: Color = Color(0.55, 0.55, 0.58)
## La coda, in alto a destra: distanza dal bordo destro e dall'alto, spazio del
## titolo, misure di un posto e passo fra due posti.
const QUEUE_RIGHT: float = 70.0
const QUEUE_TOP: float = 140.0
const QUEUE_TITLE: float = 12.0
const QUEUE_WIDTH: float = 400.0
const QUEUE_HEIGHT: float = 42.0
const QUEUE_STEP: float = 52.0
## Colpi legati: i posti sono un po' più alti, con una seconda riga per i
## caratteri e quanti nemici si prendono; grandezza delle scritte piccole e
## raggio del pallino acceso o spento.
const LINK_QUEUE_HEIGHT: float = 47.0
const LINK_TEXT_SIZE: int = 14
const LINK_NAME_SIZE: int = 29
const LINK_DOT: float = 4.0
const LINK_DOT_ROOM: float = 14.0
const BREAKS: Color = Color(0.82, 0.05, 0.1)
## Le tecniche come stelle in orbita attorno al mostro: raggio, schiacciamento,
## distanza fra due stelle (radianti) e quanto sta sopra i piedi il centro.
const ORBIT_RADIUS: float = 160.0
const ORBIT_SQUASH: float = 0.55
const ORBIT_SPREAD: float = 0.62
const ORBIT_LIFT: float = 70.0
## Il pannello sta fermo a destra del punto in cui la camera del Focus mette
## il mostro inquadrato (a un terzo dello schermo, vedi camera.tres): così non
## si sposta sotto il mouse mentre lo si usa. Posizione di quel punto (quota
## dello schermo) e distanza del pannello dai piedi del mostro (pixel).
const SUBJECT_SCREEN: Vector2 = Vector2(0.3, 0.5)
const ANCHOR_OFFSET: Vector2 = Vector2(190.0, -250.0)
## Margini dai bordi dello schermo; in basso lascia libere le bande.
const SCREEN_MARGIN: float = 20.0
const TOP_MARGIN: float = 130.0
const BOTTOM_MARGIN: float = 120.0
## I nomi troppo lunghi rimpiccioliscono fino a questa grandezza.
const MIN_FONT_SIZE: int = 16
## Le lettere dei tasti delle tecniche, nell'ordine delle righe.
const TECHNIQUE_KEYS: PackedStringArray = ["Q", "E", "R", "F"]
const SWAP_KEY: String = "G"
const GUARD_KEY: String = "B"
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
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData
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
var _paused: bool = false  # si sta scegliendo una carta o un'evoluzione
# Il pannello appare in dissolvenza quando si apre o si cambia mostro: mentre
# la camera scivola sul mostro nuovo, il mostro si vede attraverso.
var _panel_alpha: float = 1.0
# L'orbita delle stelle gira per portare davanti la riga evidenziata.
var _turn: float = 0.0
# Dove sono i mostri nel mondo (per mettere le stelle attorno a quello aperto).
var _monster_positions: PackedVector2Array = PackedVector2Array()
var _watched: TechniqueData
var _watched_at: Vector2 = Vector2.ZERO


func _ready() -> void:
	_canvas.draw.connect(_draw_menu)
	ElectricUi.dress_label(_hint, 24, ElectricUi.style().white)
	_refresh()


func _process(delta: float) -> void:
	_tell_watched()
	if _state != State.HIDDEN:
		_panel_alpha = minf(_panel_alpha + delta / PANEL_FADE_SECONDS, 1.0)
		_canvas.modulate.a = PANEL_FADE_FROM + (1.0 - PANEL_FADE_FROM) * _panel_alpha
		_turn = lerpf(_turn, -float(_cursor) * ORBIT_SPREAD, 1.0 - exp(-10.0 * delta))
		_canvas.queue_redraw()  # le ricariche e lo stato cambiano col tempo


func _input(event: InputEvent) -> void:
	if _state == State.HIDDEN or _paused:
		return
	if event is InputEventMouseMotion and _is_list():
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
	elif _panel_rect().has_point(local):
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
	if _flame_giver >= 0 and m != _flame_giver and not _knocked_out.has(m):
		notes.append("HA LA FIAMMA")
	if _nectar > 0.0 and m != _nectar_giver and not _knocked_out.has(m):
		notes.append("NETTARE +%d%%" % roundi(_nectar * 100.0))
	return "  ·  ".join(notes)


## Da collegare al segnale flame_changed della squadra: chi ha passato la fiamma.
func on_flame_changed(giver: int, _uses: int) -> void:
	_flame_giver = giver
	_refresh()


## Da collegare al segnale nectar_changed della squadra (Nectar Theft).
func on_nectar_changed(giver: int, bonus: float) -> void:
	_nectar_giver = giver
	_nectar = bonus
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
	return maxi(LinkRules.capacity(_queue_gems(aimed), squad_config.queue_size if squad_config != null else 3), _queue.size())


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
	if _state != State.HIDDEN and is_node_ready():
		_canvas.queue_redraw()


## Da collegare al segnale monster_names_changed della squadra: nella lista
## il nome del mostro è quello del suo stadio.
func on_monster_names_changed(names: PackedStringArray) -> void:
	_names = names
	_refresh()


## Da collegare al segnale monster_positions_changed della squadra: le stelle
## delle tecniche girano attorno al mostro aperto.
func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_monster_positions = positions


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
var _passives: Array[PassiveData] = []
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
		_canvas.queue_redraw()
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
	_canvas.queue_redraw()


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
	_hint.visible = _state != State.HIDDEN and not _paused
	var leave: String = "Spazio: esci dal Focus" if _queue.is_empty() else "Spazio: esci e lancia"
	match _state:
		State.TECHNIQUES:
			var keys: String = " ".join(TECHNIQUE_KEYS.slice(0, maxi(_row_count(), 1)))
			var unqueue: String = "     Clic destro: togli l'ultima" if not _queue.is_empty() else ""
			_hint.text = "%s o W / S + Invio: tecnica     A / D, 1-%d: mostro%s     %s" % [keys, maxi(_team().size(), 1), unqueue, leave]
			if _swap_rows() > 0:
				_hint.text = "%s: cambia     " % SWAP_KEY + _hint.text
			if _guard_rows() > 0:
				_hint.text = "%s: chi protegge     " % GUARD_KEY + _hint.text
		State.SWAP:
			_hint.text = "%s o W / S + Invio: chi entra     %s o clic destro: torna alle tecniche     %s" % [" ".join(TECHNIQUE_KEYS.slice(0, _reserve.size())), SWAP_KEY, leave]
		State.CHOSEN:
			_hint.text = "%s (%s)     Clic sinistro: conferma, costa %s     Clic destro: torna alla lista" % [
				_techniques[_chosen].display_name, _name_of_monster(_owner_slots[_chosen]), _price_text(_chosen)]
	_canvas.queue_redraw()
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
	if slot < _owner_slots.size() and (_knocked_out.has(_owner_slots[slot]) or _asleep.has(_owner_slots[slot])):
		return false
	return _cooldown_of(slot) <= 0.0 and not _queue.has(slot) and not _queue_full(slot) \
			and _affords(slot)


# Se in coda non c'è posto per questa tecnica: Quarta corda, in coda o su di
# lei, ne fa stare una in più.
func _queue_full(slot: int) -> bool:
	return squad_config != null and _queue.size() >= LinkRules.capacity(_queue_gems(slot), squad_config.queue_size)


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


func _cooldown_of(slot: int) -> float:
	return _cooldowns[slot] if slot < _cooldowns.size() else 0.0


# Perché una tecnica non si può scegliere, oppure "pronta".
func _technique_status(slot: int) -> String:
	if slot < _owner_slots.size() and _knocked_out.has(_owner_slots[slot]):
		return "a terra"
	var place: int = _queue.find(slot)
	if place != -1:
		return "in coda (%d)" % (place + 1)
	if _asleep.has(_owner_slots[slot]):
		return "dorme"
	var left: float = _cooldown_of(slot)
	if left > 0.0:
		return "%.1f s" % left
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
		if _cooldown_of(slot) <= 0.0 and not _queue.has(slot):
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


func _color_of_monster(monster: int) -> Color:
	if monster >= 0 and monster < _monsters.size() and _monsters[monster] != null and _monsters[monster].primary_type != null:
		return _monsters[monster].primary_type.color
	return ElectricUi.style().white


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
	return _canvas.get_global_transform_with_canvas() * _row_rect(k).get_center()


## Il centro della scheda del posto m sullo schermo (per le scene di prova).
func tab_center(m: int) -> Vector2:
	return _canvas.get_global_transform_with_canvas() * _tab_rect(m).get_center()


# --- Geometria ----------------------------------------------------------------

# L'angolo in alto a sinistra della lista: a destra del punto in cui la
# camera del Focus mette il mostro, dentro lo schermo.
func _origin() -> Vector2:
	var view: Vector2 = _canvas.size
	var top_left: Vector2 = view * SUBJECT_SCREEN + ANCHOR_OFFSET
	top_left.x = clampf(top_left.x, SCREEN_MARGIN, view.x - PANEL_WIDTH - SCREEN_MARGIN - 40.0)
	top_left.y = clampf(top_left.y, TOP_MARGIN, maxf(view.y - _total_height() - BOTTOM_MARGIN, TOP_MARGIN))
	return top_left


func _rows_height() -> float:
	return ROW_HEIGHT * maxi(maxi(_row_count() + _swap_rows() + _guard_rows(), _reserve.size()), 1)


func _panel_rect() -> Rect2:
	return Rect2(_origin() - Vector2(20.0, 0.0), Vector2(PANEL_WIDTH + 70.0, _total_height()))


func _total_height() -> float:
	return TAB_HEIGHT + PAD + NAME_HEIGHT + _rows_height() + PAD + _footer_height()


func _tab_rect(m: int) -> Rect2:
	var count: int = maxi(_team().size(), 1)
	var width: float = (PANEL_WIDTH - PAD * (count - 1)) / count
	return Rect2(_origin() + Vector2(m * (width + PAD), 0.0), Vector2(width, TAB_HEIGHT))


func _name_top() -> float:
	return _origin().y + TAB_HEIGHT + PAD


func _row_rect(k: int) -> Rect2:
	var top: float = _name_top() + NAME_HEIGHT + k * ROW_HEIGHT
	return Rect2(Vector2(_origin().x, top), Vector2(PANEL_WIDTH, ROW_HEIGHT - 12.0))


func _footer_rect() -> Rect2:
	var top: float = _name_top() + NAME_HEIGHT + _rows_height() + PAD
	return Rect2(Vector2(_origin().x, top), Vector2(PANEL_WIDTH + 30.0, _footer_height()))


# L'altezza del foglietto: quella di sempre, o quanto serve alla mossa più
# "lunga" del mostro aperto (così non cambia scorrendo le sue mosse).
func _footer_height() -> float:
	var height: float = FOOTER_HEIGHT
	if links_config == null or _state == State.SWAP or _current >= _monster_techniques.size():
		return height
	for slot: int in _monster_techniques[_current]:
		var note: float = _footer_note_height(slot)
		if note > 0.0:
			height = maxf(height, 40.0 + note + 4.0 + ElectricUi.small_font().get_height(FOOTER_TEXT_SIZE) * FOOTER_TEXT_LINES + 8.0)
	return ceilf(height)


func _footer_inset() -> Vector2:
	return LINKS_FOOTER_INSET if _footer_height() > FOOTER_HEIGHT else FOOTER_INSET


# Quanto sono alti carattere e gemma di una tecnica sul foglietto (0 = niente).
func _footer_note_height(slot: int) -> float:
	var line: String = MoveChoice.character_line(_techniques[slot], links_config, _gem_of(slot))
	if line == "":
		return 0.0
	return ElectricUi.small_font().get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, PANEL_WIDTH + 30.0 - LINKS_FOOTER_INSET.x - LINKS_FOOTER_INSET.y, FOOTER_NOTE_SIZE).y


## Le frasi del foglietto della tecnica evidenziata, come si disegnano: [testo,
## carattere, grandezza, riquadro]: coi colpi legati carattere e gemma, poi la
## descrizione. Per il disegno e le prove.
func footer_texts() -> Array[Array]:
	var pieces: Array[Array] = []
	if _state == State.SWAP or _current >= _monster_techniques.size() or _cursor >= _row_count():
		return pieces
	var slot: int = _monster_techniques[_current][_cursor]
	var technique: TechniqueData = _techniques[slot]
	var rect: Rect2 = _footer_rect()
	var small: Font = ElectricUi.small_font()
	var top: float = rect.position.y + 52.0 - small.get_ascent(FOOTER_TEXT_SIZE)
	var note: float = _footer_note_height(slot)
	var inset: Vector2 = _footer_inset()
	var width: float = rect.size.x - inset.x - inset.y
	if note > 0.0:
		pieces.append([MoveChoice.character_line(technique, links_config, _gem_of(slot)), small, FOOTER_NOTE_SIZE, Rect2(rect.position.x + inset.x, top, width, note)])
		top += note + 4.0
	var bottom: float = minf(top + small.get_height(FOOTER_TEXT_SIZE) * FOOTER_TEXT_LINES, rect.end.y)
	pieces.append([TechniqueInfo.describe(technique, null, _gem_of(slot)), small, FOOTER_TEXT_SIZE, Rect2(rect.position.x + inset.x, top, width, bottom - top)])
	return pieces


# La coda, in alto a destra (in alto a sinistra c'è l'overlay di debug): un
# riquadro per posto, nell'ordine in cui partiranno.
func _queue_rect(place: int) -> Rect2:
	var view: Vector2 = _canvas.size
	return Rect2(Vector2(view.x - QUEUE_WIDTH - QUEUE_RIGHT, QUEUE_TOP + QUEUE_TITLE + place * QUEUE_STEP), Vector2(QUEUE_WIDTH, QUEUE_HEIGHT if links_config == null else LINK_QUEUE_HEIGHT))


func _row_at(point: Vector2) -> int:
	if not _is_list():
		return -1
	for k: int in _line_count():
		if _row_rect(k).grow_individual(20.0, 6.0, 20.0, 6.0).has_point(point):
			return k
	return -1


func _tab_at(point: Vector2) -> int:
	if not _is_list():
		return -1
	for m: int in _team().size():
		if _tab_rect(m).has_point(point):
			return m
	return -1


# Dove sta il mostro aperto sullo schermo, un po' sopra i piedi (centro delle
# stelle in orbita); se la squadra non l'ha ancora detto, il punto in cui la
# camera del Focus mette il mostro.
func _subject_screen() -> Vector2:
	var fallback: Vector2 = _canvas.size * SUBJECT_SCREEN + Vector2(0.0, -ORBIT_LIFT)
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or _current >= _monster_positions.size():
		return fallback
	var at: Vector2 = _monster_positions[_current]
	return camera.unproject_position(TerrainData.ground(terrain, at)) + Vector2(0.0, -ORBIT_LIFT)


# --- Disegno (veste Elettrico, passo E3, 2026-12-19) ------------------------------

func _draw_menu() -> void:
	if _state == State.HIDDEN or _monsters.is_empty():
		return
	if _is_list():
		var grow: float = _ease(_panel_alpha)
		_draw_orbit(grow)
		for place: int in _team().size():
			_draw_tab(place)
		_draw_name(grow)
		if _state == State.SWAP:
			for k: int in _reserve.size():
				_draw_reserve_row(k)
		else:
			for k: int in _row_count():
				_draw_row(k, grow)
			if _swap_rows() > 0:
				_draw_swap_row()
			if _guard_rows() > 0:
				_draw_line(_row_count() + _swap_rows(), ElectricUi.style().white, GUARD_KEY, "Protegge", _guard_status())
		_draw_footer(grow)
	_draw_queue()


static func _ease(x: float) -> float:
	var c: float = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - c, 3.0)


# Le tecniche come stelle in orbita attorno al mostro; dalla stella un raggio
# va al suo riquadro. L'orbita gira per portare davanti la riga evidenziata.
func _draw_orbit(grow: float) -> void:
	var center: Vector2 = _subject_screen()
	var accent: Color = ElectricUi.vivid(_color_of_monster(_current))
	ElectricUi.trace(_canvas, _ellipse(center, ORBIT_RADIUS * grow), accent, 1.2, 0.35 * grow)
	for k: int in (0 if _state == State.SWAP else _row_count()):
		var slot: int = _monster_techniques[_current][k]
		var tint: Color = ElectricUi.vivid(_techniques[slot].type.color)
		var selected: bool = k == _cursor
		var star: Vector2 = _orbit_point(center, (k * ORBIT_SPREAD + _turn) * grow, grow)
		var rect: Rect2 = _row_rect(k)
		var target: Vector2 = Vector2(rect.position.x - 22.0, rect.get_center().y)
		var path: PackedVector2Array = PackedVector2Array([star, Vector2(lerpf(star.x, target.x, 0.5), target.y), target])
		var share: float = _ease(clampf(_panel_alpha * 1.6 - k * 0.15, 0.0, 1.0) / 0.45)
		ElectricUi.trace(_canvas, ElectricUi.partial(path, share), tint if selected else ElectricUi.style().white, 3.0 if selected else 1.5, 0.9 if selected else 0.4)
		var alpha: float = grow * (1.0 if _is_available(slot) else 0.45)
		ElectricUi.star(_canvas, star, 6.0 if selected else 4.5, tint, alpha, selected)
		if _queue.has(slot):
			_canvas.draw_arc(star, 16.0, 0.0, TAU, 24, Color(ElectricUi.style().white, alpha), 1.5, true)


func _orbit_point(center: Vector2, angle: float, grow: float) -> Vector2:
	return center + Vector2(cos(angle), sin(angle) * ORBIT_SQUASH) * ORBIT_RADIUS * grow


func _ellipse(center: Vector2, radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in 65:
		var angle: float = TAU * k / 64.0
		points.append(center + Vector2(cos(angle), sin(angle) * ORBIT_SQUASH) * radius)
	return points


# La scheda di un mostro: un riquadro inclinato del suo colore, con numero,
# nome e la riga sotto (batteria, ardore... o lo stato); quella aperta è accesa.
func _draw_tab(tab: int) -> void:
	var rect: Rect2 = _tab_rect(tab)
	var m: int = _team()[tab]
	var tint: Color = ElectricUi.vivid(_color_of_monster(m))
	var status: Array = _monster_status(m)
	var open: bool = m == _current
	var alpha: float = 1.0 if open or status[1] or tab == _hover_tab else 0.55
	var fill: Color = tint if open else ElectricUi.dim(tint)
	if not open and tab == _hover_tab:
		fill = fill.lightened(0.15)
	ElectricUi.panel(_canvas, rect, fill, open, alpha)
	var ink: Color = ElectricUi.ink_on(fill)
	var inner: float = rect.size.x - 34.0
	var label: String = "%d  %s" % [tab + 1, _name_of_monster(m).to_upper()]
	var font: Font = ElectricUi.body_font()
	var size: int = ElectricUi.fit(font, label, 24, inner, 1.0, MIN_FONT_SIZE)
	ElectricUi.letters(_canvas, font, rect.position + Vector2(18.0, 22.0), label, size, Color(ink, alpha), 1.0)
	var line: String = tab_line(m).to_upper()
	var line_size: int = ElectricUi.fit(ElectricUi.small_font(), line, 14, inner, 1.0, 10)
	ElectricUi.write(_canvas, rect.position + Vector2(14.0, 42.0), line, line_size, Color(ink, 0.85 * alpha), 0.0, 1.0)
	if tab_note(m) != "":
		var note_width: float = ElectricUi.text_width(ElectricUi.small_font(), tab_note(m), BOOST_SIZE, 0.5) + 20.0
		_boost_note(Rect2(rect.position + Vector2(6.0, -22.0), Vector2(note_width, 21.0)), tab_note(m), tint)
	var place: int = _queue_place_of(m)
	if place != -1:
		_badge(rect.position + Vector2(rect.size.x + 4.0, 2.0), place + 1, tint)


# Il nome del mostro aperto, grande, e l'etichetta del suo elemento.
func _draw_name(grow: float) -> void:
	var data: MonsterData = _monsters[_current] if _current < _monsters.size() else null
	var tint: Color = ElectricUi.vivid(_color_of_monster(_current))
	var white: Color = ElectricUi.style().white
	var name_text: String = _name_of_monster(_current).to_upper()
	var shown_text: String = name_text.substr(0, int(ceil(name_text.length() * clampf(_panel_alpha / 0.45, 0.0, 1.0))))
	var top: float = _name_top()
	var size: int = ElectricUi.fit(ElectricUi.title_font(), name_text, NAME_SIZE, PANEL_WIDTH - 150.0, 2.0, 24)
	ElectricUi.say(_canvas, Vector2(_origin().x, top + size * 0.78), shown_text, size, white, tint, 0.0, 2.0)
	if data == null or data.primary_type == null:
		return
	var tag: String = data.primary_type.display_name.to_upper()
	var tag_w: float = ElectricUi.text_width(ElectricUi.small_font(), tag, 18, 4.0) + 30.0
	var tag_rect: Rect2 = Rect2(Vector2(_origin().x + PANEL_WIDTH - tag_w, top + 14.0), Vector2(tag_w * _ease(clampf((_panel_alpha - 0.3) / 0.3, 0.0, 1.0)), 28.0))
	ElectricUi.panel(_canvas, tag_rect, tint)
	if tag_rect.size.x > tag_w * 0.9:
		ElectricUi.write(_canvas, tag_rect.position + Vector2(15.0, 20.0), tag, 18, ElectricUi.ink_on(tint), 0.0, 4.0)


# Una riga: un riquadro inclinato del colore dell'elemento della tecnica, che
# entra da sinistra; dentro il tasto, il nome, lo stato e i pallini dei
# potenziamenti. La riga evidenziata è accesa e sporge un po'.
func _draw_row(k: int, _grow: float) -> void:
	var slot: int = _monster_techniques[_current][k]
	var technique: TechniqueData = _techniques[slot]
	var tint: Color = ElectricUi.vivid(technique.type.color)
	var available: bool = _is_available(slot)
	var selected: bool = k == _cursor
	var slide: float = _ease(clampf((_panel_alpha * 1.6 - 0.3 - k * 0.15) / 0.5, 0.0, 1.0))
	if slide <= 0.01:
		return
	var base: Rect2 = _row_rect(k)
	var rect: Rect2 = Rect2(base.position + Vector2(12.0 if selected else 0.0, 0.0), Vector2((base.size.x + (24.0 if selected else 0.0)) * slide, base.size.y))
	var fill: Color = tint if selected else ElectricUi.dim(tint)
	if not available and not _queue.has(slot):
		fill = UNAVAILABLE
	ElectricUi.panel(_canvas, rect, fill, selected)
	if slide < 0.95:
		return
	var ink: Color = ElectricUi.ink_on(fill)
	if k < TECHNIQUE_KEYS.size():
		ElectricUi.key(_canvas, rect.position + Vector2(32.0, rect.size.y * 0.5), TECHNIQUE_KEYS[k], fill, 30.0)
	for piece: Array in _row_pieces(rect, slot):
		ElectricUi.letters(_canvas, piece[1], Vector2(piece[3], piece[4]), piece[0], piece[2], ink, piece[5])
	_draw_upgrade_dots(rect, slot, 1.0)


## Le scritte della riga k della lista, come si disegnano: [scritta, carattere,
## grandezza, sinistra, linea di base, spaziatura]. Per il disegno e le prove.
func row_texts(k: int) -> Array[Array]:
	return _row_pieces(_row_rect(k), _monster_techniques[_current][k])


# Il nome, lo stato a destra e, coi colpi legati, sotto il nome il carattere e
# la gemma.
func _row_pieces(rect: Rect2, slot: int) -> Array[Array]:
	var small: Font = ElectricUi.small_font()
	var font: Font = ElectricUi.body_font()
	var middle: float = rect.position.y + rect.size.y * 0.5
	var left: float = rect.position.x + 58.0
	var status: String = _technique_status(slot).to_upper()
	var status_size: int = ElectricUi.fit(small, status, 17, STATUS_WIDTH, 1.5, 11)
	var status_width: float = ElectricUi.text_width(small, status, status_size, 1.5)
	var label: String = _techniques[slot].display_name.to_upper()
	var room: float = rect.size.x - 66.0 - maxf(status_width, 60.0) - 34.0
	var pieces: Array[Array] = [[status, small, status_size, rect.end.x - 22.0 - status_width, middle + 2.0, 1.5]]
	var below: String = _link_line(slot)
	if below == "":
		var size: int = ElectricUi.fit(font, label, ROW_NAME_SIZE, room, 1.5, MIN_FONT_SIZE)
		pieces.push_front([label, font, size, left, middle + size * 0.32, 1.5])
		return pieces
	var name_size: int = ElectricUi.fit(font, label, LINK_NAME_SIZE, room, 1.5, MIN_FONT_SIZE)
	pieces.push_front([label, font, name_size, left, middle + 3.0, 1.5])
	# In fondo a destra ci sono i pallini dei potenziamenti.
	var below_room: float = rect.end.x - 40.0 - _dots_width(slot) - left
	pieces.append([below, small, ElectricUi.fit(small, below, LINK_TEXT_SIZE, below_room, 1.5, 9), left, middle + 19.0, 1.5])
	return pieces


# Il carattere della mossa e la sua gemma ("" coi colpi legati spenti).
func _link_line(slot: int) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if links_config != null:
		if _techniques[slot].character != null:
			parts.append(_techniques[slot].character.display_name)
		var gem: MoveGemData = _gem_of(slot)
		if gem != null:
			parts.append(gem.display_name + (": " + gem.second.display_name if gem.second != null else ""))
	return "  ·  ".join(parts).to_upper()


# Quanto spazio prendono i pallini dei potenziamenti di una tecnica.
func _dots_width(slot: int) -> float:
	var width: float = 0.0
	for times: int in _upgrades_of(slot).values():
		width += UPGRADE_DOT_STEP * times + UPGRADE_GROUP_GAP
	return width


# La voce "Cambia" sotto le tecniche: bianca, per non sembrare una tecnica.
func _draw_swap_row() -> void:
	var white: Color = ElectricUi.style().white
	var fill: Color = white if _can_swap() else UNAVAILABLE
	_draw_line(_row_count(), fill, SWAP_KEY, "Cambia", _swap_status())


# Un mostro della riserva che può entrare, del colore del suo elemento.
func _draw_reserve_row(k: int) -> void:
	var monster: int = _reserve[k]
	var tint: Color = ElectricUi.vivid(_color_of_monster(monster))
	_draw_line(k, tint if k == _cursor else ElectricUi.dim(tint), TECHNIQUE_KEYS[k] if k < TECHNIQUE_KEYS.size() else "", _name_of_monster(monster), _reserve_line(monster))


# Una riga che non è una tecnica: tasto, scritta e, a destra, lo stato.
func _draw_line(k: int, fill: Color, key: String, label: String, status: String) -> void:
	var selected: bool = k == _cursor
	var base: Rect2 = _row_rect(k)
	var slide: float = _ease(clampf((_panel_alpha * 1.6 - 0.3 - k * 0.15) / 0.5, 0.0, 1.0))
	if slide <= 0.01:
		return
	var rect: Rect2 = Rect2(base.position + Vector2(12.0 if selected else 0.0, 0.0), Vector2((base.size.x + (24.0 if selected else 0.0)) * slide, base.size.y))
	ElectricUi.panel(_canvas, rect, fill, selected)
	if slide < 0.95:
		return
	var ink: Color = ElectricUi.ink_on(fill)
	if key != "":
		# Su una riga bianca la lettera prende il colore delle altre scritte.
		ElectricUi.key(_canvas, rect.position + Vector2(32.0, rect.size.y * 0.5), key, ink if ink.get_luminance() < 0.3 else fill, 30.0)
	var small: Font = ElectricUi.small_font()
	var right: String = status.to_upper()
	var right_size: int = ElectricUi.fit(small, right, 17, rect.size.x * 0.45, 1.5, 11)
	ElectricUi.write(_canvas, Vector2(rect.end.x - 22.0, rect.position.y + rect.size.y * 0.5 + 6.0), right, right_size, ink, 1.0, 1.5)
	var font: Font = ElectricUi.body_font()
	var room: float = rect.size.x - 66.0 - ElectricUi.text_width(small, right, right_size, 1.5) - 34.0
	var size: int = ElectricUi.fit(font, label.to_upper(), ROW_NAME_SIZE, room, 1.5, MIN_FONT_SIZE)
	ElectricUi.letters(_canvas, font, Vector2(rect.position.x + 58.0, rect.position.y + rect.size.y * 0.5 + size * 0.32), label.to_upper(), size, ink, 1.5)


# I pallini dei potenziamenti presi, in fondo a destra della riga sotto lo
# stato: un gruppo per tipo (nell'ordine in cui sono stati presi), un pallino
# per volta, del colore del tipo, col bordo bianco perché si veda sul riquadro.
func _draw_upgrade_dots(rect: Rect2, slot: int, alpha: float) -> void:
	var taken: Dictionary = _upgrades_of(slot)
	if taken.is_empty():
		return
	var ids: Array = taken.keys()
	var x: float = rect.end.x - 28.0 - UPGRADE_DOT_RADIUS
	var y: float = rect.end.y - UPGRADE_DOT_RADIUS - 4.0
	var move: TechniqueData = _techniques[slot] if slot < _techniques.size() else null
	var white: Color = ElectricUi.style().white
	for g: int in range(ids.size() - 1, -1, -1):
		var color: Color = move_upgrades.color_of(ids[g], move, white) if move_upgrades != null else white
		var diamond: bool = move_upgrades != null and move_upgrades.is_alteration(ids[g], move)
		for n: int in int(taken[ids[g]]):
			if diamond:
				# Un'alterazione (passo M10): un rombo del colore della famiglia.
				_canvas.draw_colored_polygon(_diamond(Vector2(x, y), UPGRADE_DOT_RADIUS + 2.0), Color(white, alpha))
				_canvas.draw_colored_polygon(_diamond(Vector2(x, y), UPGRADE_DOT_RADIUS + 0.5), Color(color, alpha))
			else:
				_canvas.draw_circle(Vector2(x, y), UPGRADE_DOT_RADIUS + 1.5, Color(white, alpha))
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
	if _state == State.HIDDEN or _state == State.SWAP or _current >= _monster_techniques.size() or _cursor >= _row_count():
		return ""
	var slot: int = _monster_techniques[_current][_cursor]
	var technique: TechniqueData = _techniques[slot]
	var title: String = "%s  ·  costa %d Focus" % [technique.type.display_name, int(_cost_of(slot))]
	var taken: Dictionary = _upgrades_of(slot)
	if not taken.is_empty() and move_upgrades != null:
		title += "  ·  " + move_upgrades.summary(taken, technique)
	return title


# Sotto le righe, un foglietto bianco: elemento, costo e potenziamenti della
# tecnica evidenziata, coi colpi legati il carattere e la gemma, e le parole che
# la descrivono.
func _draw_footer(_grow: float) -> void:
	if _state == State.SWAP or _cursor >= _row_count():
		_draw_swap_footer()
		return
	var open: float = _ease(clampf((_panel_alpha - 0.55) / 0.4, 0.0, 1.0))
	var full: Rect2 = _footer_rect()
	var rect: Rect2 = Rect2(full.position, Vector2(full.size.x * open, full.size.y))
	var technique: TechniqueData = _techniques[_monster_techniques[_current][_cursor]]
	var tint: Color = ElectricUi.vivid(technique.type.color)
	ElectricUi.note(_canvas, rect, tint)
	if open < 0.9:
		return
	var title: String = _footer_title().to_upper()
	var small: Font = ElectricUi.small_font()
	var title_size: int = ElectricUi.fit(small, title, 18, rect.size.x - 44.0, 3.0, 11)
	ElectricUi.write(_canvas, rect.position + Vector2(_footer_inset().x, 28.0), title, title_size, tint.darkened(0.4), 0.0, 3.0)
	var texts: Array[Array] = footer_texts()
	for k: int in texts.size():
		# L'ultima è la descrizione, in nero e al massimo su due righe; prima di lei
		# carattere e gemma, interi, del colore della mossa.
		var description: bool = k == texts.size() - 1
		var box: Rect2 = texts[k][3]
		_canvas.draw_multiline_string(texts[k][1], box.position + Vector2(0.0, (texts[k][1] as Font).get_ascent(texts[k][2])), texts[k][0], HORIZONTAL_ALIGNMENT_LEFT, box.size.x, texts[k][2],
				FOOTER_TEXT_LINES if description else -1, ElectricUi.style().black if description else tint.darkened(0.55))


# Il foglietto per la voce "Cambia" e per chi può entrare: le sue mosse.
func _draw_swap_footer() -> void:
	if _cursor >= _line_count():
		return
	var title: String = "Cambio con la riserva  ·  costa %d Focus" % int(_swap_cost())
	var detail: String = "Un mostro della riserva prende il posto di %s, con la vita che aveva. Poi servono %d s per un altro cambio." % [_name_of_monster(_current), int(reserve_config.swap_recharge_seconds) if reserve_config != null else 0]
	var tint: Color = ElectricUi.vivid(_color_of_monster(_current))
	if _state == State.SWAP:
		var monster: int = _reserve[_cursor]
		tint = ElectricUi.vivid(_color_of_monster(monster))
		title = "Entra al posto di %s  ·  costa %d Focus" % [_name_of_monster(_current), int(_swap_cost())]
		var moves: PackedStringArray = PackedStringArray()
		for slot: int in _monster_techniques[monster] if monster < _monster_techniques.size() else PackedInt32Array():
			moves.append(_techniques[slot].display_name)
		detail = "Mosse: %s" % ", ".join(moves)
	elif _cursor >= _row_count() + _swap_rows():
		title = "Angelo custode  ·  protegge %s" % _guard_status()
		detail = "Chi protegge si salva dal colpo che lo stenderebbe, e %s torna piccola. Invio o %s: cambia chi." % [_name_of_monster(_guardian), GUARD_KEY]
	var rect: Rect2 = _footer_rect()
	var small: Font = ElectricUi.small_font()
	ElectricUi.note(_canvas, rect, tint)
	var size: int = ElectricUi.fit(small, title.to_upper(), 18, rect.size.x - 44.0, 3.0, 11)
	ElectricUi.write(_canvas, rect.position + Vector2(22.0, 28.0), title.to_upper(), size, tint.darkened(0.4), 0.0, 3.0)
	_canvas.draw_multiline_string(small, rect.position + Vector2(22.0, 52.0), detail, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 48.0, 17, 2, ElectricUi.style().black)


# La coda, in alto a destra: il titolo e un riquadro per posto, del colore
# della tecnica, con il numero, la tecnica e chi la lancia; i posti liberi
# solo col bordo. Si vede anche durante la mira.
func _draw_queue() -> void:
	var white: Color = ElectricUi.style().white
	var first: Rect2 = _queue_rect(0)
	var accent: Color = ElectricUi.vivid(_color_of_monster(_current))
	ElectricUi.say(_canvas, Vector2(first.end.x, first.position.y - 14.0), "COSTELLAZIONE", 40, white, accent, 1.0, 2.0)
	for place: int in queue_places():
		var rect: Rect2 = _queue_rect(place)
		if _slot_at(place) == -1:
			ElectricUi.outline(_canvas, ElectricUi.shape(rect), Color(white, 0.35), 2.0)
			ElectricUi.write(_canvas, rect.position + Vector2(18.0, rect.size.y * 0.5 + 7.0), "%02d  — —" % (place + 1), 20, Color(white, 0.45), 0.0, 2.0)
			continue
		var tint: Color = ElectricUi.vivid(_techniques[_slot_at(place)].type.color)
		var ink: Color = ElectricUi.ink_on(tint)
		if place < _queue.size():
			ElectricUi.panel(_canvas, rect, tint)
		else:
			# La mossa che si sta mirando: il suo posto, ancora da confermare.
			ink = white
			_canvas.draw_colored_polygon(ElectricUi.shape(rect), Color(ElectricUi.style().black, 0.6))
			ElectricUi.outline(_canvas, ElectricUi.shape(rect), tint, 2.5)
		# Il danno in più della classe, fuori dal riquadro: a sinistra c'è il campo.
		if boost_text(place) != "":
			_boost_note(Rect2(rect.position + Vector2(-66.0, rect.size.y * 0.5 - 11.0), Vector2(58.0, 22.0)), boost_text(place), tint)
		for piece: Array in queue_texts(place):
			var color: Color = ink
			if piece[6] == Mark.WHO:
				color = Color(ink, 0.85)
			elif piece[6] == Mark.OFF:
				color = Color(ink, 0.6)
			elif piece[6] == Mark.REACH or piece[6] == Mark.BREAKS:
				# Quanti ne prende: un foglietto bianco, rosso se la catena si spezza.
				color = ElectricUi.style().black if piece[6] == Mark.REACH else BREAKS
				var width: float = ElectricUi.text_width(piece[1], piece[0], piece[2], piece[5])
				ElectricUi.note(_canvas, Rect2(piece[3] - 9.0, piece[4] - 15.0, width + 18.0, 19.0), color)
			if piece[6] == Mark.ON or piece[6] == Mark.OFF:
				var dot: Vector2 = Vector2(piece[3] - LINK_DOT_ROOM + LINK_DOT + 1.0, piece[4] - piece[2] * 0.34)
				if piece[6] == Mark.ON:
					_canvas.draw_circle(dot, LINK_DOT + 0.5, color)
				else:
					_canvas.draw_arc(dot, LINK_DOT, 0.0, TAU, 16, color, 1.5, true)
			ElectricUi.letters(_canvas, piece[1], Vector2(piece[3], piece[4]), piece[0], piece[2], color, piece[5])


## Le scritte del posto place della coda, come si disegnano: [scritta,
## carattere, grandezza, sinistra, linea di base, spaziatura, cos'è (Mark)].
func queue_texts(place: int) -> Array[Array]:
	var rect: Rect2 = _queue_rect(place)
	var slot: int = _slot_at(place)
	var small: Font = ElectricUi.small_font()
	var linked: bool = links_config != null
	var label: String = "%02d  %s" % [place + 1, _techniques[slot].display_name.to_upper()]
	var size: int = ElectricUi.fit(small, label, 20 if linked else 22, rect.size.x * 0.62, 2.0, 12)
	var who: String = "%s · %d" % [_name_of_monster(_owner_slots[slot]).to_upper(), int(_cost_of(slot))]
	# Il numero, il nome, chi e quanto costa; più in alto se sotto c'è un'altra riga.
	var base: float = rect.position.y + (21.0 if linked else rect.size.y * 0.5 + 8.0)
	var who_size: int = ElectricUi.fit(small, who, 15, rect.size.x * 0.38 - 44.0, 1.0, 9) if linked else 15
	var pieces: Array[Array] = [[label, small, size, rect.position.x + 18.0, base, 2.0, Mark.NAME],
			[who, small, who_size, rect.end.x - 20.0 - ElectricUi.text_width(small, who, who_size, 1.0), base - 2.0, 1.0, Mark.WHO]]
	var marks: Dictionary = queue_marks(place)
	if marks.is_empty():
		return pieces
	base = rect.end.y - 8.0
	var right: float = rect.end.x - 30.0
	if marks.text != "":
		var text: String = (marks.text as String).to_upper()
		right -= ElectricUi.text_width(small, text, LINK_TEXT_SIZE, 1.0)
		pieces.append([text, small, LINK_TEXT_SIZE, right, base, 1.0, Mark.BREAKS if marks.broken else Mark.REACH])
		right -= 20.0
	# I caratteri, tutti della stessa grandezza: quella che li fa stare in riga.
	var names: String = "".join(marks.characters.map(func(mark: Array) -> String: return (mark[0] as String).to_upper()))
	var x: float = rect.position.x + 16.0
	var gaps: float = (LINK_DOT_ROOM + 12.0) * marks.characters.size()
	var names_size: int = ElectricUi.fit(small, names, LINK_TEXT_SIZE, right - x - gaps, 1.0, 9)
	for mark: Array in marks.characters:
		var text: String = (mark[0] as String).to_upper()
		x += LINK_DOT_ROOM
		pieces.append([text, small, names_size, x, base, 1.0, Mark.ON if mark[1] else Mark.OFF])
		x += ElectricUi.text_width(small, text, names_size, 1.0) + 12.0
	return pieces


# Un foglietto bianco con quello che dà la classe.
func _boost_note(rect: Rect2, text: String, tint: Color) -> void:
	ElectricUi.note(_canvas, rect, tint)
	ElectricUi.write(_canvas, Vector2(rect.get_center().x, rect.end.y - 5.5), text, BOOST_SIZE, ElectricUi.style().black, 0.5, 0.5)


# Il numero del posto in coda, in un tassello bianco inclinato.
func _badge(at: Vector2, number: int, tint: Color) -> void:
	ElectricUi.key(_canvas, at, str(number), tint, 24.0)


# --- Passo M33b: Affilatura -------------------------------------------------------

# Quanto costa adesso una tecnica, come lo dice il sistema Tempo (-1 = non
# l'ha detto: vale quello del file).
var _focus_cost: float = -1.0
var _first_free: bool = false


## Da collegare al segnale first_free_changed dei cimeli (mappa delle zone).
func on_first_free_changed(active: bool) -> void:
	_first_free = active


## Da collegare al segnale focus_cost_changed del sistema Tempo: con
## l'Affilatura le tecniche costano meno per qualche secondo.
func on_focus_cost_changed(cost: float) -> void:
	_focus_cost = cost
	_watch_aim()
	if _state != State.HIDDEN and is_node_ready():
		_canvas.queue_redraw()


# Il costo di una tecnica adesso.
func _cost() -> float:
	return _focus_cost if _focus_cost >= 0.0 else time_config.focus_cost_per_technique
