class_name AimPreview
extends Node3D
## La mira di una tecnica scelta dalla ruota: disegna a terra la gittata
## (cerchio tratteggiato attorno al mostro) e l'area (piena, verso il cursore),
## e mostra cosa succederà. Gira a tempo reale.
##
## Anteprima chiara (chiesta da Davide il 2026-12-03):
## - l'area ha il colore dell'elemento, un bordo spesso che pulsa e, per i
##   cerchi, una linea dal mostro al punto mirato;
## - dentro l'area si ripete l'effetto vero della tecnica, mezzo trasparente
##   (lo disegna il nodo "fantasma" degli effetti, con aim_technique_changed);
## - i nemici dentro l'area lampeggiano (lo fa l'orda) e sopra quelli deboli
##   all'elemento brilla una stella dorata, sopra quelli che resistono un
##   segno grigio;
## - vicino al mostro, un riquadro con nome, elemento, danno e il conteggio;
## - un élite non va a terra con un colpo solo: per lui il riquadro dice a che
##   punto è lo Squilibrio e cosa farebbe questo colpo ("Squilibrio 1/3 → 2/3"),
##   e sotto i suoi piedi c'è la fila di gemme, con quella di questo colpo che
##   lampeggia; se la tecnica fa di più sugli élite (Colpo al cuore) lo dice.
##
## Veste smalto (passo S3, 2026-12-28): a terra resta un velo del colore
## dell'elemento; sopra, sullo schermo, il contorno netto dell'area che vola dal
## mostro al punto mirato, le gemme che ci girano attorno, la strada a rombi, la
## gittata a quadretti; i dati li mostra AimCard, sotto la coda. Dal 2026-12-19
## (Davide: "solo il cerchio") niente disegno vero della mossa a terra.
##
## Regole del design:
## - CIRCLE: l'area segue il cursore; oltre la gittata si ferma sul bordo.
## - LINE: parte dal mostro, si orienta verso il cursore, è lunga quanto la gittata.
## - NO_AIM: niente da mirare.

## L'area mirata in questo momento, per chi deve sapere chi c'è dentro.
## CIRCLE: a = centro, size = raggio. LINE: a = inizio, b = fine, size = larghezza.
## I punti sono nel mondo (x = X, y = Z). active = false: nessuna area.
## attack_type è il tipo della tecnica: serve a segnare i nemici deboli.
signal aim_area_changed(active: bool, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack_type: TypeData)
## La mossa mirata non sente la resistenza dei nemici (Eye Beam).
signal aim_full_damage_changed(full: bool)
## Di chi è la mossa mirata (-1 = nessuna): Breccia non vale per chi l'ha aperta.
signal aim_owner_changed(monster: int)
## La mossa mirata dà un colpo a testa (null = no): a chi, lo sceglie l'orda.
signal aim_picks_changed(technique: TechniqueData)
## La tecnica che si sta mirando e dove colpirebbe (null = nessuna), per il
## fantasma dell'effetto. Stessi punti di technique_confirmed.
signal aim_technique_changed(technique: TechniqueData, a: Vector2, b: Vector2)
## Il giocatore ha confermato la tecnica mirata con il clic sinistro.
## Per i cerchi a = b = centro; per le linee a = inizio, b = fine; senza mira a = b = mostro.
## Le tecniche si lanciano solo così, dal Focus (il lancio diretto non c'è più).
signal technique_confirmed(slot: int, a: Vector2, b: Vector2)
## Appena prima di technique_confirmed: quanti nemici prende il colpo
## confermato e quanti sono deboli, come si leggevano mirando (per la
## presentazione della costellazione, 2026-12-22).
signal aim_counted(slot: int, count: int, weak_count: int)
## Colpi legati: la mossa che si mira e i suoi punti, non allargati (slot -1 =
## non si mira più). Solo con links_config.
signal aim_moved(slot: int, a: Vector2, b: Vector2)
## Clic di conferma su una mira che non può colpire nessuno (contro il bordo o un
## ostacolo): non è partito technique_confirmed e la mira resta aperta.
signal aim_blocked(slot: int)
## Occhi ubbidienti: dove deve guardare il secondo occhio per la mossa slot (INF = decide da solo).
signal eye_aimed(slot: int, at: Vector2)
## Il secondo colpo della mossa mirata, dove guarda l'altro occhio: conta anche chi c'è lì.
signal aim_eye_changed(active: bool, a: Vector2, b: Vector2)
## Mentre si mira: quanti nemici hanno ogni stato? at = attorno a chi si cura (INF = il domatore).
signal interlocks_asked(active: bool, at: Vector2)
## Imboscata: da dove parte la mossa che si sta mirando (INF = da dove sta il mostro).
signal aim_start_chosen(slot: int, at: Vector2)
## Mentre si mira una mossa che strappa i rovi: quali prenderebbe (strip_told del
## combattimento risponde).
signal strip_asked(slot: int, at: Vector2, reach: float)

const FILL_ALPHA: float = 0.3
const OUTLINE_ALPHA: float = 0.95
## Le aree già in coda si vedono più tenui di quella che si sta mirando.
const QUEUED_FADE: float = 0.55
## Area mirata: il riempimento e il bordo pulsano tra questi valori, tante
## volte al secondo.
const AIM_FILL_LOW: float = 0.28
const AIM_FILL_HIGH: float = 0.45
const AIM_BORDER_LOW: float = 0.16
const AIM_BORDER_HIGH: float = 0.3
const AIM_PULSE_HZ: float = 0.9
## Il bordo delle aree in coda.
const QUEUED_BORDER: float = 0.1
## Le icone sopra i nemici: a che altezza (unità) e quanto grandi (pixel).
const MARK_HEIGHT: float = 1.5
const MARK_SIZE: float = 16.0
## Le gemme dello Squilibrio sotto i piedi degli élite mirati: grandezza e distanza (pixel).
const STAGGER_SIZE: float = 11.0
const STAGGER_GAP: float = 26.0
const STAGGER_BELOW: float = 22.0
## Sotto questa distanza la mira non si considera spostata (per il fantasma).
const MOVE_EPSILON: float = 0.01
## Una linea o un cono lunghi al più così non colpiscono nessuno (la stessa
## misura con cui l'orda scarta il colpo vero).
const NO_LENGTH: float = 0.0001
## Il cerchio attorno all'alleato che si sta per aiutare.
const STRIP_RING: float = 0.55
const ALLY_RING: float = 0.9
## Quanto ci mette la gemma a cadere sul punto mirato, e quanto velocemente l'area
## insegue la mira.
const FALL_SECONDS: float = 0.3
const FLY_SPEED: float = 10.0
## Il contorno dell'area, e quante gemme ci girano attorno.
const OUTLINE_WIDTH: float = 7.0
const RING_GEMS: int = 6
## La strada dal mostro al punto: un rombo ogni tanti pixel.
const PATH_STEP: float = 34.0
const FARTHEST_PATH: float = 3000.0
## Quanto è largo il segno di una riga tracciata nella sabbia.
const SAND_LINE_WIDTH: float = 0.5
## I colori delle righe: quello che conta, le reazioni, quello che non funziona.
const NOTE_WEAK: Color = Color(1.0, 0.8824, 0.3529)
const NOTE_REACT: Color = Color(1.0, 0.62, 0.88)
const NOTE_RESIST: Color = Color(0.72, 0.7, 0.78)

## Il fantasma dell'effetto vero della mossa dentro l'area. Spento dal
## 2026-12-19: Davide vuole solo il cerchio.
@export var show_ghost: bool = false
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData
## La forma della mappa: la mira mostra i punti veri del lancio, fermati da bordo
## e ostacoli (LaunchForecast.kept). Vuoto = quelli mirati, e niente si rifiuta.
@export var map_shape: MapShape
## L'orda, per sapere su chi va a sbattere chi carica (Hothead). Vuota = arriva fin dove si mira.
@export var horde: Horde
## Colpi legati: l'area si disegna alla misura che avrà davvero nella raffica.
## Vuoto: quella di sempre.
@export var links_config: LinksConfig
## Gli incastri fra stati e tipi di mossa (vuoto = spenti).
@export var interlocks_config: InterlockConfig

@onready var _shapes: MeshInstance3D = %Shapes
@onready var _overlay: Control = %Overlay

var _techniques: Array[TechniqueData] = []
var _owners: Array[MonsterData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _names: PackedStringArray = PackedStringArray()  # nome dello stadio di ogni mostro
var _monster_positions: PackedVector2Array = PackedVector2Array()
# Chi fluttua (vuoto = camminano tutti).
var _floats: PackedByteArray = PackedByteArray()
# Colpi legati: i mostri che lanceranno da un punto diverso da dove si vedono
# (a metà di un salto oltre un ostacolo) -> quel punto.
var _launch_from: Dictionary[int, Vector2] = {}
# Le passive che spostano la partenza: da dove parte ogni mossa (Battistrada e quelle già
# in coda; INF = dal suo mostro), i nascondigli e chi li usa (Imboscata), e quello scelto.
var _starts: PackedVector2Array = PackedVector2Array()
var _hideouts: PackedVector2Array = PackedVector2Array()
var _ambushers: Dictionary[int, float] = {}
var _hideout: Vector2 = Vector2.INF
# Dov'è il domatore, da quando qualcuno l'ha detto: serve a chi torna da lui.
var _tamer_pos: Vector2 = Vector2.ZERO
var _tamer_known: bool = false
# Mosse per un alleato: chi è a terra, chi è in campo, e chi si prende adesso.
var _down: PackedByteArray = PackedByteArray()
var _field: PackedInt32Array = PackedInt32Array()
var _ally: int = TechniqueData.ALLY_NONE
var _chosen: int = -1
var _mouse_position: Vector2 = Vector2.ZERO
var _area_active: bool = false
## La mossa mirata, se dà un colpo a testa (l'ultima detta all'orda).
var _scattered: TechniqueData
var _enemy_count: int = 0
var _weak_count: int = 0
var _resist_count: int = 0
var _reaction_count: int = 0
var _hints: Array[HordeHints.Hint] = []
var _weak_marks: PackedVector2Array = PackedVector2Array()
# I rovi che la mossa strapperebbe, i nemici all'amo sotto la mira, quelli terrorizzati.
var _strip_spots: PackedVector2Array = PackedVector2Array()
var _strip_growth: float = 0.0
var _hooked: PackedVector2Array = PackedVector2Array()
# Quanti nemici hanno ogni stato, per gli incastri; e se lo si sta chiedendo.
var _states: PackedInt32Array = PackedInt32Array()
var _asking: bool = false
var _prey: PackedVector2Array = PackedVector2Array()
var _resist_marks: PackedVector2Array = PackedVector2Array()
# Gli élite dentro l'area mirata (vedi on_aim_elites_changed).
var _elite_positions: PackedVector2Array = PackedVector2Array()
var _elite_staggers: PackedInt32Array = PackedInt32Array()
var _elite_maxes: PackedInt32Array = PackedInt32Array()
var _elite_weak: PackedByteArray = PackedByteArray()
var _mesh: ImmediateMesh = ImmediateMesh.new()
# L'ultima area calcolata per la tecnica scelta: è quella che il clic conferma.
var _aim_ready: bool = false
var _aim_a: Vector2 = Vector2.ZERO
var _aim_b: Vector2 = Vector2.ZERO
# Quella mandata al fantasma.
var _ghost_sent: bool = false
var _ghost_a: Vector2 = Vector2.ZERO
var _ghost_b: Vector2 = Vector2.ZERO
# Colpi legati: la gemma di ogni tecnica (vuoto = nessuna).
var _gems: Array[MoveGemData] = []
# Colpi legati: le mosse in coda e quella mirata come partirebbero (slot ->
# copia della Squadra), e le stesse alla misura vera (slot -> copia cresciuta).
var _planned: Dictionary = {}
var _grown: Dictionary = {}
# A quanti nemici arriva ognuna, fili compresi (slot -> numero; solo chi colpisce).
var _reach: Dictionary = {}
# Aree delle tecniche in coda (tecnica -> [a, b]). Si segnano alla conferma, ma
# cosa è in coda lo dice solo la squadra (technique_queue_changed): l'area di una
# conferma che lei rifiuta si butta subito (_forget_unqueued). La chiave è la
# tecnica, non il suo posto nell'elenco: quando la squadra toglie delle mosse le
# altre scalano di posto, e la coda arriva coi numeri nuovi.
var _queued: Dictionary = {}
# La coda, in ordine, come l'ha detta la squadra l'ultima volta.
var _queue: PackedInt32Array = PackedInt32Array()
# Dove sta adesso il cerchio che vola verso la mira (mondo),
# da dove parte la gemma che cade (schermo), quanto è caduta (0-1), quanto
# è aperto il riquadro (0-1) e da quanto si mira (secondi).
var _fly: Vector2 = Vector2.ZERO
var _fall_from: Vector2 = Vector2.ZERO
var _fall: float = 0.0
var _open: float = 0.0
var _aim_age: float = 0.0
# Chi brucia, e quanto (Heatseeker).
var _fires: PackedVector2Array = PackedVector2Array()
## I denti di leone sul campo: si accendono quando si mira Lion's Tooth.
var _flowers: PackedVector2Array = PackedVector2Array()
var _quilled: PackedVector2Array = PackedVector2Array()
## Chi ha una bolla, e i sassi di ogni casuario.
var _bubbled: PackedVector2Array = PackedVector2Array()
var _pebbles: Dictionary[int, PackedVector2Array] = {}
## Quanti nemici al più unisce la linea della saetta: oltre è solo un groviglio.
const CHAIN_DRAWN: int = 40
var _heats: PackedFloat32Array = PackedFloat32Array()
# Quanti nemici hanno il presagio della falena.
var _omened: int = 0
var _card: AimCard = AimCard.new()


func _ready() -> void:
	_shapes.mesh = _mesh
	_card.visible = false
	_overlay.add_child(_card)
	_overlay.draw.connect(_draw_overlay)
	_mouse_position = get_viewport().get_mouse_position()


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse_position = (event as InputEventMouse).position


func _unhandled_input(event: InputEvent) -> void:
	# Il clic che sceglie lo spicchio lo consuma la ruota: qui arriva solo quello
	# fatto dopo, a tecnica già scelta.
	if event.is_action_pressed(&"focus_confirm") and _chosen != -1 and _aim_ready:
		var slot: int = _chosen
		if _aims_at_nobody():
			# Prima di technique_confirmed: chi lo sente (la camera) aspetterebbe
			# una mossa che non parte.
			get_viewport().set_input_as_handled()
			aim_blocked.emit(slot)
			return
		if _first.is_empty() and _wants_two(slot):
			# Il primo punto è scelto: adesso il secondo.
			_first = [_aim_a, _aim_b]
			_aim_age = 0.0
			get_viewport().set_input_as_handled()
			return
		_queued[_techniques[slot]] = [_aim_a, _aim_b]
		var counted: Vector2i = Vector2i(_enemy_count, _weak_count)
		_stop_aiming()
		aim_counted.emit(slot, counted.x, counted.y)
		technique_confirmed.emit(slot, _aim_a, _aim_b)
		# Qui la squadra ha già risposto, in qualunque ordine sia collegata: se ha
		# rifiutato la conferma (mostro a terra o ancora fermo per uno scatto, mossa
		# in ricarica, coda piena) la mossa non è nella sua coda, e l'area si butta.
		_forget_unqueued()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_mesh.clear_surfaces()
	_forget_unqueued()
	_draw_queued()
	_overlay.queue_redraw()
	if _chosen == -1:
		_open = 0.0
		_card.show_aim("", Enamel.CONFIG.off, [])
		if _asking:
			_asking = false
			_states = PackedInt32Array()
			interlocks_asked.emit(false, Vector2.ZERO)
		return
	if interlocks_config != null:
		_asking = true
		interlocks_asked.emit(true, _monster_positions[_ally] if _ally >= 0 and _ally < _monster_positions.size() else Vector2.INF)
	var technique: TechniqueData = drawn_move(_chosen)
	var target: Array = _target_for(_chosen)
	_aim_a = target[0]
	_aim_b = target[1]
	if links_config != null:
		aim_moved.emit(_chosen, _aim_a, _aim_b)
	if technique.strips_brambles:
		strip_asked.emit(_chosen, _aim_a, technique.radius)
	var drawn: PackedVector2Array = _drawn_points(_chosen, _aim_a, _aim_b)
	var a: Vector2 = drawn[0]
	var b: Vector2 = drawn[1]
	var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * TAU * AIM_PULSE_HZ)
	var fill: float = lerpf(AIM_FILL_LOW, AIM_FILL_HIGH, pulse)
	var border: float = lerpf(AIM_BORDER_LOW, AIM_BORDER_HIGH, pulse)
	_aim_age += delta
	_fall = minf(_fall + delta / FALL_SECONDS, 1.0)
	_open = minf(_open + delta / 0.35, 1.0)
	var goal: Vector2 = a if technique.shape == TechniqueData.Shape.CIRCLE and _first.is_empty() else b
	if technique.second_eye:
		var second: PackedVector2Array = _eye_piece(technique, a, b)
		aim_eye_changed.emit(not second.is_empty(), second[0] if not second.is_empty() else a, second[1] if not second.is_empty() else a)
	_fly = _fly.lerp(goal, 1.0 - exp(-FLY_SPEED * delta))
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			_draw_area(technique, a, b, fill, border, 1.0, _aimed_from(_chosen))
			_set_area(true, technique.shape, a, b, technique.radius)
		TechniqueData.Shape.LINE:
			_draw_area(technique, a, b, fill, border, 1.0, _aimed_from(_chosen))
			_set_area(true, technique.shape, a, b, technique.width)
		TechniqueData.Shape.CONE:
			_draw_area(technique, a, b, fill, border, 1.0, _aimed_from(_chosen))
			_set_area(true, technique.shape, a, b, technique.angle_degrees)
		_ when technique.goes_to_eye() and a.distance_squared_to(_aimed_from(_chosen)) > 0.0001:
			_set_area(true, TechniqueData.Shape.CIRCLE, a, a, technique.radius)
		_ when technique.effect == TechniqueData.Effect.CIRCUIT:
			_set_area(true, TechniqueData.Shape.CIRCLE, a, a, technique.radius)
		_ when technique.effect == TechniqueData.Effect.WARD or technique.effect == TechniqueData.Effect.SCATTER:
			# Il cerchio attorno al domatore: chi c'è dentro adesso si conta e si segna.
			var middle: Vector2 = a if technique.picks in [TechniqueData.Picks.NEAR_CASTER, TechniqueData.Picks.DAZZLED] and technique.effect == TechniqueData.Effect.SCATTER else _tamer_pos
			_set_area(true, TechniqueData.Shape.CIRCLE, middle, middle, technique.radius)
		_:
			_set_area(false, technique.shape, a, b, 0.0)
	_aim_ready = true
	_card.show_aim(technique.display_name, Enamel.element(technique.type), card_lines())
	_card.set_open(_open)
	if show_ghost:
		_send_ghost(technique, a, b)


## La tecnica coi numeri che avrà nella raffica: quella in campo, o coi colpi
## legati la copia cresciuta.
func drawn_move(slot: int) -> TechniqueData:
	return _grown.get(slot, _techniques[slot]) if links_config != null else _techniques[slot]


# Dove finisce il disegno di una tecnica mirata da a a b: linee e coni cresciuti
# arrivano più lontano.
func _drawn_end(slot: int, a: Vector2, b: Vector2) -> Vector2:
	if links_config == null or not _grown.has(slot):
		return b
	return (_planned[slot] as TechniqueData).forecast.far_end(_planned[slot], _grown[slot], a, b)


# I due punti del disegno di una tecnica mirata da a a b: quelli del lancio vero.
func _drawn_points(slot: int, a: Vector2, b: Vector2) -> PackedVector2Array:
	var move: TechniqueData = drawn_move(slot)
	var end: Vector2 = _drawn_end(slot, a, b)
	if move.pounce_range > 0.0:
		# Ravage: il disegno sta dove salterà.
		var leap: PackedVector2Array = LaunchForecast.pounced(move, a, a, end, _prey)
		return _kept(slot, move, leap[0], leap[1])
	if move.goes_to_eye() and move.eye_at.is_finite():
		return PackedVector2Array([move.eye_at, move.eye_at])
	if move.charges and horde != null:
		# Hothead: il disegno sta addosso al primo che incontra.
		a = LaunchForecast.first_on_way(horde, _launch_place(slot), a)
		end = a
	return _kept(slot, move, a, end)


# I punti di una mossa tenuti nella mappa, con la regola del lancio.
func _kept(slot: int, move: TechniqueData, a: Vector2, b: Vector2) -> PackedVector2Array:
	if map_shape == null:
		return PackedVector2Array([a, b])
	return LaunchForecast.kept(move, _launch_place(slot), a, b, map_shape, _is_floating(slot))


## Da collegare al segnale aim_starts_changed della squadra.
func on_aim_starts_changed(starts: PackedVector2Array) -> void:
	_starts = starts


## Da collegare al segnale hideouts_changed del combattimento.
func on_hideouts_changed(spots: PackedVector2Array) -> void:
	_hideouts = spots


## Da collegare al segnale active_passives_changed della squadra: chi sa nascondersi, e fin
## dove.
func on_passives_changed(passives: Array[PassiveData]) -> void:
	_ambushers.clear()
	_obedient.clear()
	for monster: int in passives.size():
		if passives[monster] != null and passives[monster].effect == PassiveData.Effect.AMBUSH:
			_ambushers[monster] = passives[monster].radius
		if passives[monster] != null and passives[monster].effect == PassiveData.Effect.OBEDIENT_EYES:
			_obedient[monster] = true


# Da dove parte la mossa slot, se non dal suo mostro (INF).
func _start_of(slot: int) -> Vector2:
	if slot == _chosen and _hideout.is_finite():
		return _hideout
	return _starts[slot] if slot < _starts.size() else Vector2.INF


# Il punto da cui si mira la mossa slot: dove sta il mostro, o dove si troverà.
func _aimed_from(slot: int) -> Vector2:
	var start: Vector2 = _start_of(slot)
	return start if start.is_finite() else _monster_positions[_owner_slots[slot]]


# Imboscata: il nascondiglio più vicino al cursore, se è più vicino del mostro.
func _look_for_hideout(slot: int, cursor: Vector2) -> void:
	var best: Vector2 = Vector2.INF
	var owner: int = _owner_slots[slot]
	if _ambushers.has(owner) and not _techniques[slot].helps_ally():
		var monster: Vector2 = _monster_positions[owner]
		var nearest: float = cursor.distance_to(monster)
		for spot: Vector2 in _hideouts:
			if spot.distance_to(monster) <= _ambushers[owner] and spot.distance_to(cursor) < nearest:
				nearest = spot.distance_to(cursor)
				best = spot
	if best != _hideout:
		_hideout = best
		aim_start_chosen.emit(slot, best)


# Da dove partirà il mostro di una mossa: dove si vede, o dove atterra se sta
# saltando un ostacolo, e poi dove lo lasciano le sue mosse che in coda vengono
# prima. Riposte torna dal domatore: se la mira non sa dov'è, per lei il mostro resta fermo.
func _launch_place(slot: int) -> Vector2:
	var owner: int = _owner_slots[slot]
	if _start_of(slot).is_finite():
		return _start_of(slot)
	var at: Vector2 = _launch_from.get(owner, _monster_positions[owner])
	# Solo quelle che la squadra ha davvero, nell'ordine in cui partono.
	var areas: Dictionary = _queued_now(true)
	for earlier: int in areas:
		if earlier == slot:
			break
		if _owner_slots[earlier] != owner:
			continue
		var move: TechniqueData = drawn_move(earlier)
		var a: Vector2 = areas[earlier][0]
		var points := PackedVector2Array([a, _drawn_end(earlier, a, areas[earlier][1])])
		if _tamer_known:
			# Il lampo a catena non sposta chi lancia.
			points = LaunchForecast.launch_points(move, at, _tamer_pos, points[0], points[1], null, _prey)
		points = LaunchForecast.kept(move, at, points[0], points[1], map_shape, _is_floating(earlier))
		at = LaunchForecast.home_after(move, at, points[0], points[1])
	return at


func _is_floating(slot: int) -> bool:
	return _owner_slots[slot] < _floats.size() and _floats[_owner_slots[slot]] == 1


# Dove colpirebbe adesso una tecnica, con il cursore dov'è: [a, b].
# CIRCLE: a = b = centro, dentro la gittata. LINE e CONE: a = mostro, b = punto
# alla gittata verso il cursore. Senza mira: a = b = mostro.
# Con una mappa niente esce dal suo bordo: il centro del cerchio va nel punto più
# vicino della linea, la linea e il cono finiscono dove la incontrano. Poi vale la
# regola del lancio: uno scatto si ferma contro un ostacolo, chi salta e quello che
# si posa vanno sul punto libero più vicino.
func _target_for(slot: int) -> Array:
	var technique: TechniqueData = _techniques[slot]
	var cursor: Vector2 = _cursor_on_ground()
	if slot == _chosen and not _first.is_empty():
		return _second_for(slot, technique, cursor)
	if slot == _chosen:
		_look_for_hideout(slot, cursor)
	var monster: Vector2 = _aimed_from(slot)
	if technique.helps_ally():
		_ally = AllyAim.nearest(technique.ally_target, _owner_slots[slot], cursor, _tamer_pos, _tamer_known, _monster_positions, _down, _field)
		var place: Vector2 = monster if _ally == TechniqueData.ALLY_NONE else _tamer_pos if _ally == TechniqueData.ALLY_TAMER else _monster_positions[_ally]
		return [place, place]
	if technique.seeks_burning > 0.0:
		# Sceglie da sola: va su chi brucia di più.
		var hot: Vector2 = HordeHeat.hottest(_fires, _heats, monster, _tamer_pos, technique.seeks_burning)
		return Array(_kept(slot, technique, hot, hot)) if hot.is_finite() else [monster, monster]
	if technique.wall_in_person and _tamer_known:
		var front: Vector2 = LaunchForecast.launch_points(technique, monster, _tamer_pos, cursor, cursor, null)[0]
		return Array(_kept(slot, technique, front, front))
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			var center: Vector2 = monster + (cursor - monster).limit_length(technique.attack_range)
			if map_shape != null:
				center = _within_map(monster, center, technique.attack_range)
			return Array(_kept(slot, technique, center, center))
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			var direction: Vector2 = cursor - monster
			direction = direction.normalized() if direction.length_squared() > 0.0001 else Vector2.UP
			if technique.blows_behind:
				direction = LaunchForecast.behind(monster, _tamer_pos, cursor)
			var end: Vector2 = monster + direction * technique.attack_range
			if map_shape != null:
				end = map_shape.clipped(monster, end)
			return Array(_kept(slot, technique, monster, end))
	return [monster, monster]


# Le mosse che si mirano due volte: Hoist (chi, poi dove) e, con Occhi ubbidienti, quelle coi due
# occhi. _first = quello che si è scelto col primo clic (vuoto = si sta scegliendo quello).
var _first: Array = []
var _obedient: Dictionary[int, bool] = {}


func _wants_two(slot: int) -> bool:
	return _second_reach(_techniques[slot]) > 0.0 or _techniques[slot].second_eye and _obedient.has(_owner_slots[slot])


# Fin dove può essere il secondo punto dal primo: chi si lancia (Hoist), o dove va chi è menato per il naso.
static func _second_reach(technique: TechniqueData) -> float:
	return maxf(technique.hurl_range, technique.lead_range)


## Si sta scegliendo il secondo punto.
func is_on_second() -> bool:
	return not _first.is_empty()


# Il colpo del secondo occhio della mossa mirata da a a b: [inizio, fine] (vuoto = non guarda nessuno).
func _eye_piece(technique: TechniqueData, a: Vector2, b: Vector2) -> PackedVector2Array:
	if not technique.second_eye or not technique.eye_at.is_finite():
		return PackedVector2Array()
	if technique.shape == TechniqueData.Shape.LINE:
		var lines: PackedVector2Array = technique.line_pieces(a, b, technique.width)
		return lines.slice(2, 4) if lines.size() >= 4 else PackedVector2Array()
	var points: PackedVector2Array = technique.strike_points(_aimed_from(_chosen), a, technique.radius)
	return PackedVector2Array([points[1], points[1]]) if points.size() > 1 else PackedVector2Array()


func _second_for(slot: int, technique: TechniqueData, cursor: Vector2) -> Array:
	if _second_reach(technique) > 0.0:
		var from: Vector2 = _first[0]
		var way: Vector2 = cursor - from
		if way.length() < 0.6:
			way = way.normalized() * 0.6 if way.length_squared() > 0.0001 else Vector2.DOWN
		return Array(_kept(slot, technique, from, from + way.limit_length(_second_reach(technique))))
	eye_aimed.emit(slot, cursor)
	return _first


# Il centro di un cerchio, tenuto nella mappa. Dove il bordo fa una rientranza il punto
# più vicino può essere più lontano della gittata: allora ci si ferma dove il tiro
# dritto incontra il bordo.
func _within_map(monster: Vector2, center: Vector2, reach: float) -> Vector2:
	var near: Vector2 = map_shape.nearest_inside(center)
	if near != center and near.distance_to(monster) > reach:
		return map_shape.clipped(monster, center)
	return near


## Da collegare al segnale techniques_ready della squadra.
func on_techniques_ready(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owners = owners
	_owner_slots = owner_slots


## Da collegare al segnale monster_names_changed della squadra: nel riquadro
## il nome del mostro è quello del suo stadio.
func on_monster_names_changed(names: PackedStringArray) -> void:
	_names = names


## Da collegare al segnale monster_positions_changed della squadra.
func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_monster_positions = positions


## Da collegare al segnale monster_floats_changed della squadra: chi fluttua
## passa sopra l'acqua. Senza collegamento camminano tutti.
func on_monster_floats_changed(floats: PackedByteArray) -> void:
	_floats = floats


## Da collegare al segnale position_changed del domatore, dove c'è una mappa: dopo
## Riposte la mira sa dove si ritrova il mostro. Senza collegamento fa come se restasse lì.
func on_tamer_position_changed(tamer_position: Vector3) -> void:
	_tamer_pos = Vector2(tamer_position.x, tamer_position.z)
	_tamer_known = true


## Da collegare ai segnali monster_knocked_out e monster_revived di MonsterHealth, e
## field_changed della riserva: chi si può aiutare.
func on_monster_knocked_out(monster: int) -> void:
	_set_down(monster, 1)


func on_monster_revived(monster: int, _by_tamer: bool) -> void:
	_set_down(monster, 0)


func _set_down(monster: int, value: int) -> void:
	if _down.size() <= monster:
		_down.resize(monster + 1)
	_down[monster] = value


func on_field_changed(field: PackedInt32Array, _reserve: PackedInt32Array) -> void:
	_field = field


## Per le prove: chi si prenderebbe adesso (TechniqueData.ALLY_NONE = nessuno).
func aimed_ally() -> int:
	return _ally


## Da collegare al segnale technique_chosen della ruota.
func on_technique_chosen(slot: int) -> void:
	_chosen = slot
	_first = []
	if slot >= 0 and _techniques[slot].second_eye:
		eye_aimed.emit(slot, Vector2.INF)
	_hideout = Vector2.INF
	if slot >= 0:
		aim_start_chosen.emit(slot, _hideout)
	_strip_spots = PackedVector2Array()
	_strip_growth = 0.0
	# Chi stava saltando può essere atterrato: lo ridice la previsione.
	_launch_from.clear()
	_aim_ready = false
	# Il cerchio parte dal mostro, la stella da sopra di lui.
	_aim_age = 0.0
	_fall = 0.0
	_open = 0.0
	if slot >= 0 and slot < _owner_slots.size() and _owner_slots[slot] < _monster_positions.size():
		_fly = _monster_positions[_owner_slots[slot]]
		var camera: Camera3D = get_viewport().get_camera_3d()
		if camera != null:
			_fall_from = camera.unproject_position(TerrainData.ground(terrain, _fly)) + Vector2(160.0, -150.0)


## Da collegare al segnale technique_queue_changed della squadra.
## Qui non si butta niente: se la squadra ha appena rinumerato le mosse, l'elenco
## nuovo arriva subito dopo (techniques_changed), e fino ad allora i numeri della
## coda non vanno letti con l'elenco vecchio. Ci pensa _process.
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	_queue = slots.duplicate()


# Delle aree segnate alla conferma restano solo quelle delle tecniche che la
# squadra ha davvero in coda.
func _forget_unqueued() -> void:
	_queued = _queued_now()


# Le aree delle tecniche che la squadra ha in coda: per tecnica, o per posto
# nell'elenco (by_slot).
func _queued_now(by_slot: bool = false) -> Dictionary:
	var out: Dictionary = {}
	for slot: int in _queue:
		if slot >= _techniques.size() or not _queued.has(_techniques[slot]):
			continue
		if by_slot:
			out[slot] = _queued[_techniques[slot]]
		else:
			out[_techniques[slot]] = _queued[_techniques[slot]]
	return out


## Per le prove: le aree a terra delle tecniche in coda (slot -> [a, b]).
func queued_areas() -> Dictionary:
	return _queued_now(true)


## Da collegare al segnale technique_gems_changed della squadra: danno e ricarica
## scritti nel riquadro tengono conto del prezzo della gemma.
func on_technique_gems_changed(gems: Array[MoveGemData]) -> void:
	_gems = gems


## Da collegare al segnale link_forecast_changed della squadra.
func on_link_forecast_changed(moves: Array[TechniqueData], _link_gems: Array[MoveGemData], _aims: PackedVector2Array) -> void:
	_planned.clear()
	_grown.clear()
	_reach.clear()
	_launch_from.clear()
	for move: TechniqueData in moves:
		_planned[move.forecast.slot] = move
		var monster: int = move.forecast.monster
		if monster < _monster_positions.size() and move.forecast.from != _monster_positions[monster] and not _start_of(move.forecast.slot).is_finite():
			_launch_from[monster] = move.forecast.from


## Da collegare al segnale link_preview_changed dell'orda: di quanto cresce ogni
## mossa e quanti ne prende, nell'ordine dell'ultima previsione della squadra.
func on_link_preview_changed(reach: PackedInt32Array, _broken: PackedByteArray, scales: PackedFloat32Array, _linked: PackedVector2Array) -> void:
	if links_config == null:
		return
	var slots: Array = _planned.keys()
	for k: int in mini(slots.size(), scales.size()):
		var move: TechniqueData = _planned[slots[k]]
		_grown[slots[k]] = move.forecast.grown(move, scales[k], links_config)
		if move.strikes_at_launch():
			_reach[slots[k]] = reach[k]


## Da collegare al segnale choice_cancelled della ruota.
func on_choice_cancelled() -> void:
	_stop_aiming()


## Da collegare al segnale aim_preview_count_changed dell'orda.
func on_aim_preview_count_changed(count: int, weak_count: int, resist_count: int, reaction_count: int) -> void:
	_resist_count = resist_count
	_reaction_count = reaction_count
	_enemy_count = count
	_weak_count = weak_count


## Da collegare al segnale aim_marks_changed dell'orda: dove sono i nemici
## mirati deboli all'elemento e quelli che resistono.
func on_aim_marks_changed(weak: PackedVector2Array, resist: PackedVector2Array) -> void:
	_weak_marks = weak
	_resist_marks = resist


## Da collegare al segnale aim_elites_changed dell'orda: gli élite mirati e
## il loro Squilibrio.
func on_aim_elites_changed(positions: PackedVector2Array, _heights: PackedFloat32Array, staggers: PackedInt32Array, stagger_maxes: PackedInt32Array, weak: PackedByteArray) -> void:
	_elite_positions = positions
	_elite_staggers = staggers
	_elite_maxes = stagger_maxes
	_elite_weak = weak


## Per le prove: le righe del riquadro sugli élite mirati, a capo fra una e
## l'altra ("" se non ce ne sono).
func elite_preview_text() -> String:
	var texts: PackedStringArray = PackedStringArray()
	for line: Array in _elite_lines():
		texts.append(line[0])
	return "\n".join(texts)


func _stop_aiming() -> void:
	_chosen = -1
	_first = []
	aim_eye_changed.emit(false, Vector2.ZERO, Vector2.ZERO)
	_aim_ready = false
	_forget_aimed()
	if _area_active:
		_area_active = false
		if _scattered != null:
			_scattered = null
			aim_picks_changed.emit(null)
		aim_area_changed.emit(false, TechniqueData.Shape.NO_AIM, Vector2.ZERO, Vector2.ZERO, 0.0, null)
	if links_config != null:
		aim_moved.emit(-1, Vector2.ZERO, Vector2.ZERO)
	if _ghost_sent:
		_ghost_sent = false
		aim_technique_changed.emit(null, Vector2.ZERO, Vector2.ZERO)


# Nessun nemico mirato: né conteggi né segni.
func _forget_aimed() -> void:
	_enemy_count = 0
	_weak_count = 0
	_resist_count = 0
	_reaction_count = 0
	_weak_marks = PackedVector2Array()
	_resist_marks = PackedVector2Array()
	_elite_positions = PackedVector2Array()
	_elite_staggers = PackedInt32Array()
	_elite_maxes = PackedInt32Array()
	_elite_weak = PackedByteArray()


func _set_area(active: bool, shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float) -> void:
	_area_active = active
	# Un mostro sul bordo che mira in fuori: l'area è un punto. All'orda si dice
	# che non c'è, se no senza una direzione segnerebbe tutti.
	var hits_nobody: bool = _is_a_point(shape, a, b)
	if hits_nobody:
		_forget_aimed()
	aim_full_damage_changed.emit(_chosen != -1 and (_techniques[_chosen].ignores_resistance or (_planned.has(_chosen) and (_planned[_chosen] as TechniqueData).forecast.full_damage)))
	aim_owner_changed.emit(_owner_slots[_chosen] if _chosen != -1 else -1)
	var scattered: TechniqueData = drawn_move(_chosen) if active and _chosen != -1 and (_techniques[_chosen].effect in [TechniqueData.Effect.SCATTER, TechniqueData.Effect.BALLOON, TechniqueData.Effect.CIRCUIT] or _techniques[_chosen].hurl_range > 0.0 or _techniques[_chosen].ties > 0) else null
	if scattered != _scattered:
		_scattered = scattered
		aim_picks_changed.emit(scattered)
	aim_area_changed.emit(active and not hits_nobody, shape, a, b, size, _techniques[_chosen].type if _chosen != -1 else null)


static func _is_a_point(shape: TechniqueData.Shape, a: Vector2, b: Vector2) -> bool:
	return shape in [TechniqueData.Shape.LINE, TechniqueData.Shape.CONE] and a.distance_to(b) <= NO_LENGTH


# Con una mappa, una linea, un cono o uno scatto fermati subito, o nessun alleato
# da aiutare: non si conferma.
func _aims_at_nobody() -> bool:
	if _techniques[_chosen].helps_ally():
		return _ally == TechniqueData.ALLY_NONE
	if _techniques[_chosen].swaps_out:
		# Hit and Run: se non trova un nemico, non parte.
		return _enemy_count == 0
	if _techniques[_chosen].fulfils_omens:
		return _omened == 0 and not _omens_coming()
	if _techniques[_chosen].seeks_burning > 0.0:
		return not _finds_fire() and not _fire_coming()
	if why_not() != "":
		return true
	return map_shape != null and _is_a_point(drawn_move(_chosen).shape, _aim_a, _aim_b)


## Perché la mossa scelta non può partire, da leggere ("" = può): le manca la riserva.
func why_not() -> String:
	var forecast: LaunchForecast = (_planned[_chosen] as TechniqueData).forecast if _planned.has(_chosen) else null
	return forecast.why_not if forecast != null else ""


# Heatseeker: brucia qualcuno, o brucerà per una mossa che parte prima.
func _finds_fire() -> bool:
	return HordeHeat.hottest(_fires, _heats, _tamer_pos, _tamer_pos, _techniques[_chosen].seeks_burning).is_finite()


func _fire_coming() -> bool:
	return Array(_queue).any(func(slot: int) -> bool: return _techniques[slot].element_state() == TypeData.ElementState.BURN or _techniques[slot].fulfils_omens)


## Da collegare ai segnali kids_told e wakes_told dell'orda: da dove tornano i figli del cactus, e quali scie si alzano.
func on_kids_told(kids: Array[HordeKids.Kid]) -> void:
	_kids = PackedVector2Array(kids.map(func(kid: HordeKids.Kid) -> Vector2: return kid.at))


func on_wakes_told(wakes: Array[HordeWakes.Wake], _whirls: Array[HordeWakes.Whirl], _clouds: Array[HordeWakes.Cloud]) -> void:
	_winds.clear()
	for wake: HordeWakes.Wake in wakes:
		_winds.append(PackedVector2Array([wake.a, wake.end()]))


## Da collegare al segnale holes_told dell'orda: i fori della vespa.
func on_holes_told(marks: Array[Array]) -> void:
	_holes = marks


var _holes: Array[Array] = []


# I fori in cui la mossa mirata entrerebbe: quelli nella mira, se non è la vespa a lanciarla.
func _through() -> Array[Array]:
	return _holes.filter(func(mark: Array) -> bool: return mark[6] and mark[4] > 0 and mark[3] != _owner_slots[_chosen])


var _kids: PackedVector2Array = PackedVector2Array()
var _winds: Array[PackedVector2Array] = []


## Da collegare ai segnali bubbles_told e stones_told dell'orda: Burst Your Bubble e No Stone Unturned mostrano
## da dove arrivano.
func on_bubbles_told(marks: Array[Array], _burst: Array[Array]) -> void:
	_bubbled = PackedVector2Array(marks.map(func(mark: Array) -> Vector2: return mark[0]))


func on_stones_told(marks: Array[Array]) -> void:
	_pebbles.clear()
	for mark: Array in marks:
		if not _pebbles.has(mark[5]):
			_pebbles[mark[5]] = PackedVector2Array()
		_pebbles[mark[5]].append(mark[0])


## Chi ha addosso aculei dell'istrice, in fila come li prenderebbe la saetta di Bolt from the Blue:
## prima chi ne ha di più, poi sempre il più vicino. Da collegare al segnale quills_shown dell'orda.
func on_quills_shown(marks: Array[Array]) -> void:
	_quilled = PackedVector2Array()
	var left: PackedVector2Array = PackedVector2Array()
	for mark: Array in marks:
		if mark[5]:
			_quilled.append(mark[0])
		else:
			left.append(mark[0])
	while not left.is_empty() and _quilled.size() < CHAIN_DRAWN:
		var nearest: int = 0
		for k: int in left.size():
			if left[k].distance_squared_to(_quilled[-1]) < left[nearest].distance_squared_to(_quilled[-1]):
				nearest = k
		_quilled.append(left[nearest])
		left.remove_at(nearest)


## Da collegare al segnale flowers_told dell'orda.
func on_flowers_told(points: PackedVector2Array, _lasting: PackedFloat32Array, _seeds: SeedData) -> void:
	_flowers = points


## Da collegare al segnale burning_told dell'orda.
func on_burning_told(positions: PackedVector2Array, heats: PackedFloat32Array) -> void:
	_fires = positions
	_heats = heats


# Se in coda c'è già una mossa che metterà dei presagi prima di questa.
func _omens_coming() -> bool:
	for slot: int in _queue:
		if _techniques[slot].omens > 0 or (_techniques[slot].is_glance and _owners[slot].omen_max > 0):
			return true
	return false


## Da collegare al segnale omens_changed dell'orda: quanti nemici hanno un presagio.
func on_omens_changed(enemies: int) -> void:
	_omened = enemies


# Il fantasma si aggiorna solo quando la mira si sposta davvero.
func _send_ghost(technique: TechniqueData, a: Vector2, b: Vector2) -> void:
	if _ghost_sent and a.distance_to(_ghost_a) < MOVE_EPSILON and b.distance_to(_ghost_b) < MOVE_EPSILON:
		return
	_ghost_sent = true
	_ghost_a = a
	_ghost_b = b
	aim_technique_changed.emit(technique, a, b)


# Le aree in coda restano a terra, tenui. Quando partono, l'effetto lo
# disegna il sistema AttackEffects.
func _draw_queued() -> void:
	var areas: Dictionary = _queued_now(true)
	for slot: int in areas:
		var drawn: PackedVector2Array = _drawn_points(slot, areas[slot][0], areas[slot][1])
		_draw_area(drawn_move(slot), drawn[0], drawn[1], FILL_ALPHA * QUEUED_FADE, QUEUED_BORDER, QUEUED_FADE, _aimed_from(slot))


func _draw_area(technique: TechniqueData, a: Vector2, b: Vector2, fill: float, border: float, strength: float, from: Vector2) -> void:
	var color: Color = technique.type.color
	var outline: Color = Color(color.lerp(Color.WHITE, 0.35), OUTLINE_ALPHA * strength)
	var edge: PackedVector2Array
	if technique.effect == TechniqueData.Effect.SAND_LINE:
		var ends: PackedVector2Array = technique.line_at(from, a, technique.radius)
		GroundShapes.strip(_mesh, ends[0], ends[1], SAND_LINE_WIDTH, color, fill, 0.0, terrain)
		if strength < 1.0:
			GroundShapes.band(_mesh, GroundShapes.strip_points(ends[0], ends[1], SAND_LINE_WIDTH), true, border, outline, terrain)
		return
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			GroundShapes.circle(_mesh, a, technique.radius, color, fill, 0.0, terrain)
			edge = GroundShapes.circle_points(a, technique.radius)
		TechniqueData.Shape.LINE:
			GroundShapes.strip(_mesh, a, b, technique.width, color, fill, 0.0, terrain)
			edge = GroundShapes.strip_points(a, b, technique.width)
		TechniqueData.Shape.CONE:
			var reach: float = a.distance_to(b)
			GroundShapes.sector(_mesh, a, (b - a).normalized(), reach, technique.angle_degrees, color, fill, 0.0, terrain)
			edge = GroundShapes.sector_points(a, (b - a).normalized(), reach, technique.angle_degrees)
		_:
			return
	# L'area mirata: a terra solo il velo; il bordo si disegna sullo schermo
	# (_draw_aimed_area).
	if strength >= 1.0:
		return
	GroundShapes.band(_mesh, edge, true, border, outline, terrain)


# --- Sopra lo schermo: l'area, i segni sui nemici --------------------------------

func _draw_overlay() -> void:
	if _chosen == -1:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	_draw_aimed_area(camera)
	# Solo i segni che stanno sullo schermo: per un nemico lontanissimo o
	# dietro la camera la stella verrebbe enorme e non si potrebbe disegnare.
	var view: Rect2 = Rect2(Vector2.ZERO, _overlay.size).grow(MARK_SIZE * 4.0)
	for p: Vector2 in _resist_marks:
		if _mark_visible(camera, p, view):
			_draw_resist_mark(_mark_on_screen(camera, p))
	for p: Vector2 in _weak_marks:
		if _mark_visible(camera, p, view):
			_draw_weak_mark(_mark_on_screen(camera, p))
	for k: int in _elite_positions.size():
		var feet: Vector3 = TerrainData.ground(terrain, _elite_positions[k])
		if not camera.is_position_behind(feet) and view.has_point(camera.unproject_position(feet)):
			_draw_stagger_row(camera.unproject_position(feet) + Vector2(0.0, STAGGER_BELOW), _elite_staggers[k], _elite_maxes[k], _elite_weak[k] == 1)
	if _techniques[_chosen].hooked_damage_multiplier > 1.0:
		# Clamp Down: chi è all'amo prende molto di più.
		for p: Vector2 in _hooked:
			if _mark_visible(camera, p, view):
				_draw_hooked_mark(_mark_on_screen(camera, p), _techniques[_chosen].hooked_damage_multiplier)


func _project(camera: Camera3D, points: PackedVector2Array) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in points:
		out.append(camera.unproject_position(TerrainData.ground(terrain, p, 0.02)))
	return out


# Dove ha colpito un compagno, col colore del suo elemento.
func _draw_print(camera: Camera3D, mark: PrintMark, tones: EnamelTones, grow: float) -> void:
	if mark.shape == TechniqueData.Shape.CIRCLE:
		Enamel.trail(_overlay, ElectricUi.ground_arc(camera, mark.a, mark.size, 0.0, grow, terrain), tones, 4.0)
		return
	var outline: PackedVector2Array = GroundShapes.strip_points(mark.a, mark.b, mark.size) if mark.shape == TechniqueData.Shape.LINE else GroundShapes.sector_points(mark.a, mark.b - mark.a, mark.a.distance_to(mark.b), mark.size)
	var drawn: PackedVector2Array = _project(camera, GroundShapes.denser(outline, terrain))
	if drawn.size() > 1:
		drawn.append(drawn[0])
		Enamel.trail(_overlay, drawn, tones, 4.0)


## Da collegare al segnale ash_told dell'orda: dove sono i mucchietti di cenere.
func on_ash_told(points: PackedVector2Array, _lasting: PackedFloat32Array) -> void:
	_ash = points


var _ash: PackedVector2Array = PackedVector2Array()


# La mira: la gittata a quadretti; per i cerchi il contorno che vola dal mostro al
# punto mirato, con le gemme che ci girano attorno e la strada a rombi; per linee e
# coni il contorno e le frecce che corrono nel verso del colpo.
func _draw_aimed_area(camera: Camera3D) -> void:
	var technique: TechniqueData = drawn_move(_chosen)
	var drawn: PackedVector2Array = _drawn_points(_chosen, _aim_a, _aim_b)
	var start: Vector2 = drawn[0] if technique.pounce_range > 0.0 else _aim_a
	var end: Vector2 = drawn[1]
	var tones: EnamelTones = Enamel.element(technique.type)
	var monster: Vector2 = _aimed_from(_chosen)
	var grow: float = 1.0 - pow(1.0 - minf(_aim_age / 0.3, 1.0), 3.0)
	var from: Vector2 = _ground_point(camera, monster)
	var target: Vector2 = _ground_point(camera, _fly)
	if technique.helps_ally():
		if _ally != TechniqueData.ALLY_NONE:
			_draw_path(from, target, tones)
			_draw_ring(camera, _fly, ALLY_RING, tones, grow)
		return
	if _start_of(_chosen).is_finite():
		# Non parte da dove sta: il punto, e la strada per arrivarci.
		_draw_path(_ground_point(camera, _monster_positions[_owner_slots[_chosen]]), from, tones)
		_draw_ring(camera, monster, ALLY_RING, tones, grow)
	for hole: Array in _through():
		# Da che parte esce ogni colpo.
		_draw_path(_ground_point(camera, hole[0]), _ground_point(camera, (hole[0] as Vector2) + monster.direction_to(hole[0]) * float(hole[7])), tones)
	if technique.shape == TechniqueData.Shape.NO_AIM:
		# Senza mira ma con un raggio (colpisce attorno al mostro): il cerchio lì.
		if technique.effect == TechniqueData.Effect.SCATTER and technique.picks == TechniqueData.Picks.AROUND_FLOWERS:
			for spot: Vector2 in _flowers:
				Enamel.trail(_overlay, ElectricUi.ground_arc(camera, spot, technique.hit_radius, 0.0, grow, terrain), tones, 4.0)
		elif technique.effect == TechniqueData.Effect.SCATTER and technique.picks == TechniqueData.Picks.AROUND_ASH:
			for spot: Vector2 in _ash:
				Enamel.trail(_overlay, ElectricUi.ground_arc(camera, spot, technique.hit_radius, 0.0, grow, terrain), tones, 4.0)
		elif technique.effect == TechniqueData.Effect.SCATTER and technique.picks == TechniqueData.Picks.AROUND_PRINTS:
			for mark: PrintMark in technique.prints:
				_draw_print(camera, mark, Enamel.element(mark.element), grow)
		elif technique.effect == TechniqueData.Effect.SCATTER and technique.picks == TechniqueData.Picks.QUILLED:
			for k: int in range(1, _quilled.size()):
				_draw_path(_ground_point(camera, _quilled[k - 1]), _ground_point(camera, _quilled[k]), tones)
			if not _quilled.is_empty():
				_draw_ring(camera, _quilled[0], technique.hit_radius, tones, grow)
		elif technique.effect == TechniqueData.Effect.SCATTER and technique.picks == TechniqueData.Picks.BUBBLED:
			for spot: Vector2 in _bubbled:
				Enamel.trail(_overlay, ElectricUi.ground_arc(camera, spot, technique.hit_radius, 0.0, grow, terrain), tones, 4.0)
		elif technique.effect == TechniqueData.Effect.SCATTER and technique.picks == TechniqueData.Picks.BEARING:
			for spot: Vector2 in _kids + PackedVector2Array([monster]):
				Enamel.trail(_overlay, ElectricUi.ground_arc(camera, spot, technique.hit_radius, 0.0, grow, terrain), tones, 4.0)
		elif technique.effect == TechniqueData.Effect.CIRCUIT:
			# La figura che la perla disegna.
			for k: int in technique.circuit.size():
				_draw_path(_ground_point(camera, technique.circuit[k]), _ground_point(camera, technique.circuit[(k + 1) % technique.circuit.size()]), tones)
		elif technique.effect == TechniqueData.Effect.STORM:
			for wind: PackedVector2Array in _winds:
				_draw_path(_ground_point(camera, wind[0]), _ground_point(camera, wind[1]), tones)
		elif technique.goes_to_eye():
			if technique.eye_at.is_finite():
				_draw_path(from, _ground_point(camera, technique.eye_at), tones)
				_draw_ring(camera, technique.eye_at, maxf(technique.radius, 0.9), tones, grow)
		elif technique.radius > 0.0:
			_draw_ring(camera, _tamer_pos if technique.from_tamer else monster, technique.radius, tones, grow)
		if technique.strips_brambles:
			# I rovi che strapperebbe si accendono.
			for spot: Vector2 in _strip_spots:
				Enamel.trail(_overlay, ElectricUi.ground_arc(camera, spot, STRIP_RING, 0.0, grow, terrain), tones, 4.0)
		return
	if technique.effect == TechniqueData.Effect.STONES:
		# Da dove arriva ogni sasso.
		for spot: Vector2 in _pebbles.get(_owner_slots[_chosen], PackedVector2Array()):
			_draw_path(_ground_point(camera, spot), target, tones)
	if technique.effect == TechniqueData.Effect.CALL_HOME:
		# Da dove torna ogni figlio.
		for spot: Vector2 in _kids:
			_draw_path(_ground_point(camera, spot), from, tones)
	if technique.wall_in_person:
		_draw_path(from, target, tones)
		_draw_ring(camera, _fly, technique.radius, tones, grow)
		return
	var reach: PackedVector2Array = ElectricUi.ground_circle(camera, monster, technique.attack_range, 96, terrain)
	for k: int in range(0, reach.size(), 2):
		_overlay.draw_rect(Rect2(reach[k] - Vector2.ONE * 4.0, Vector2.ONE * 8.0), Color(Enamel.CONFIG.shadow, grow))
		_overlay.draw_rect(Rect2(reach[k] - Vector2.ONE * 2.0, Vector2.ONE * 4.0), Color(tones.tones[3], grow))
	var eye: PackedVector2Array = _eye_piece(technique, _aim_a, _aim_b)
	if not eye.is_empty():
		# Dove colpisce il secondo occhio.
		if technique.shape == TechniqueData.Shape.CIRCLE:
			_draw_ring(camera, eye[0], technique.radius, tones, grow)
		else:
			var other: PackedVector2Array = _project(camera, GroundShapes.denser(GroundShapes.strip_points(eye[0], eye[0].lerp(eye[1], grow), technique.width), terrain))
			if other.size() > 1:
				other.append(other[0])
				Enamel.trail(_overlay, other, tones, OUTLINE_WIDTH)
	if _second_reach(technique) > 0.0 and is_on_second():
		# Hoist e Lead by the Nose, secondo clic: da chi si è scelto a dove va.
		_draw_ring(camera, _aim_a, technique.radius, tones, 1.0)
		_draw_path(_ground_point(camera, _aim_a), target, tones)
		_draw_ring(camera, _fly, ALLY_RING, tones, grow)
		return
	match technique.shape:
		TechniqueData.Shape.CIRCLE when technique.effect == TechniqueData.Effect.SAND_LINE:
			# Una riga di traverso, lunga quanto sarà, che si apre dal mezzo.
			_draw_path(from, target, tones)
			var ends: PackedVector2Array = technique.line_at(monster, _fly, technique.radius)
			var half: PackedVector2Array = PackedVector2Array([_fly.lerp(ends[0], grow), _fly.lerp(ends[1], grow)])
			var row: PackedVector2Array = _project(camera, GroundShapes.denser(GroundShapes.strip_points(half[0], half[1], SAND_LINE_WIDTH), terrain))
			if row.size() > 1:
				row.append(row[0])
				Enamel.trail(_overlay, row, tones, OUTLINE_WIDTH)
			for end_at: Vector2 in half:
				Enamel.pip(_overlay, _ground_point(camera, end_at), 11.0, tones)
		TechniqueData.Shape.CIRCLE:
			_draw_path(from, target, tones)
			_draw_ring(camera, _fly, technique.radius, tones, grow)
			if technique.center_bonus > 0.0:
				# Il mezzo, dove il colpo pesa di più.
				Enamel.trail(_overlay, ElectricUi.ground_arc(camera, _fly, technique.radius * technique.center_share, 0.0, grow, terrain), Enamel.CONFIG.charge, 5.0)
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			var direction: Vector2 = (end - start).normalized() if start.distance_to(end) > 0.001 else Vector2.UP
			var length: float = start.distance_to(end) * grow
			var edge: PackedVector2Array
			if technique.shape == TechniqueData.Shape.LINE:
				edge = GroundShapes.strip_points(start, start + direction * length, technique.width)
			else:
				edge = GroundShapes.sector_points(start, direction, length, technique.angle_degrees)
			var screen: PackedVector2Array = _project(camera, GroundShapes.denser(edge, terrain))
			if screen.size() > 1:
				screen.append(screen[0])
				Enamel.trail(_overlay, screen, tones, OUTLINE_WIDTH)
			if technique.shape == TechniqueData.Shape.LINE and technique.end_burst > 0.0:
				# Lo scoppio in fondo.
				_draw_ring(camera, end, technique.width * technique.end_burst, tones, grow)
			# Frecce che corrono dal mostro verso la fine, nel verso del colpo.
			var side: Vector2 = direction.orthogonal() * minf(technique.width if technique.shape == TechniqueData.Shape.LINE else 1.0, 1.2) * 0.35
			for n: int in 3:
				var u: float = fposmod(_aim_age * 0.8 + n / 3.0, 1.0)
				var tip: Vector2 = start + direction * length * u
				var back: Vector2 = tip - direction * 0.45
				if u < 0.92:
					var arrow: PackedVector2Array = _project(camera, PackedVector2Array([back + side, tip, back - side]))
					_overlay.draw_polyline(arrow, Enamel.CONFIG.shadow, 11.0)
					_overlay.draw_polyline(arrow, Enamel.CONFIG.paper, 6.0)
	# La gemma che cade sul punto mirato.
	var t: float = _fall * _fall * (3.0 - 2.0 * _fall)
	var top: Vector2 = (_fall_from + target) * 0.5 + Vector2(0.0, -160.0)
	Enamel.pip(_overlay, _fall_from.lerp(top, t).lerp(top.lerp(target, t), t), 13.0, Enamel.CONFIG.charge)


func _ground_point(camera: Camera3D, at: Vector2) -> Vector2:
	return camera.unproject_position(TerrainData.ground(terrain, at))


# Il contorno di un cerchio a terra, con le gemme che ci girano attorno.
func _draw_ring(camera: Camera3D, center: Vector2, radius: float, tones: EnamelTones, grow: float) -> void:
	Enamel.trail(_overlay, ElectricUi.ground_arc(camera, center, radius, -PI * 0.5, grow, terrain), tones, OUTLINE_WIDTH)
	for k: int in RING_GEMS:
		var angle: float = TAU * k / RING_GEMS + _aim_age * 0.5
		Enamel.pip(_overlay, _ground_point(camera, center + Vector2.from_angle(angle) * radius * grow), 8.0, tones)


# La strada: rombi che camminano da a verso b.
func _draw_path(a: Vector2, b: Vector2, tones: EnamelTones) -> void:
	var long: float = a.distance_to(b)
	if long > FARTHEST_PATH:
		return
	var along: float = fposmod(_aim_age * 60.0, PATH_STEP)
	while along < long - 12.0:
		Enamel.pip(_overlay, a.move_toward(b, along), 5.0, tones)
		along += PATH_STEP


func _mark_on_screen(camera: Camera3D, p: Vector2) -> Vector2:
	return camera.unproject_position(TerrainData.ground(terrain, p, MARK_HEIGHT))


func _mark_visible(camera: Camera3D, p: Vector2, view: Rect2) -> bool:
	var world: Vector3 = TerrainData.ground(terrain, p, MARK_HEIGHT)
	return not camera.is_position_behind(world) and view.has_point(camera.unproject_position(world))


# All'amo: quanto di più prende.
func _draw_hooked_mark(at: Vector2, times: float) -> void:
	Enamel.write(_overlay, at - Vector2(0.0, MARK_SIZE * 1.6), "x%s" % _number(times), 34, NOTE_WEAK, 0.5)


# Debole: una gemma gialla che pulsa (questa tecnica lo manda a terra).
func _draw_weak_mark(at: Vector2) -> void:
	# Ognuna col suo tempo, dato da dove sta.
	Enamel.pip(_overlay, at, MARK_SIZE * (0.62 + 0.12 * sin(Time.get_ticks_msec() * 0.008 + at.x * 0.05)), Enamel.CONFIG.charge)


# Lo Squilibrio di un élite mirato: una gemma per colpo che serve, gialle quelle già
# prese; quella che questo colpo aggiungerebbe lampeggia.
func _draw_stagger_row(center: Vector2, taken: int, needed: int, adds: bool) -> void:
	var left: float = center.x - STAGGER_GAP * (needed - 1) * 0.5
	for n: int in needed:
		var is_lit: bool = n < taken or n == taken and adds and fposmod(Time.get_ticks_msec() * 0.003, 1.0) < 0.6
		Enamel.pip(_overlay, Vector2(left + STAGGER_GAP * n, center.y), STAGGER_SIZE, Enamel.CONFIG.charge if is_lit else Enamel.CONFIG.empty)


# Le righe del riquadro sugli élite dentro l'area: [testo, grandezza, colore].
func _elite_lines() -> Array:
	var lines: Array = []
	if _chosen == -1 or not _area_active:
		return lines
	var technique: TechniqueData = _techniques[_chosen]
	for k: int in _elite_positions.size():
		var taken: int = _elite_staggers[k]
		var needed: int = _elite_maxes[k]
		if _elite_weak[k] == 1 and taken + 1 >= needed:
			lines.append(["Squilibrio %d/%d → a terra!" % [taken, needed], 28, NOTE_WEAK])
		elif _elite_weak[k] == 1:
			lines.append(["Squilibrio %d/%d → %d/%d" % [taken, needed, taken + 1, needed], 28, NOTE_WEAK])
		else:
			lines.append(["Squilibrio %d/%d: non debole" % [taken, needed], 26, NOTE_RESIST])
	if not _elite_positions.is_empty() and not is_equal_approx(technique.elite_damage_multiplier, 1.0):
		lines.append(["Danno x%s sull'élite" % _number(technique.elite_damage_multiplier), 26, NOTE_WEAK])
	return lines


# Resiste: una gemma spenta, sbarrata.
func _draw_resist_mark(at: Vector2) -> void:
	Enamel.pip(_overlay, at, MARK_SIZE * 0.6, Enamel.CONFIG.off)
	var side: Vector2 = Vector2(MARK_SIZE * 0.8, 0.0)
	_overlay.draw_line(at - side, at + side, Enamel.CONFIG.shadow, 8.0)
	_overlay.draw_line(at - side * 0.8, at + side * 0.8, Enamel.CONFIG.paper, 4.0)


## Il riquadro della mossa mirata (AimCard). Per le prove.
func card() -> AimCard:
	return _card


## Le scritte sotto il nome: [testo, grandezza, colore]. Prima quello che conta (chi si
## prende), poi quanto farebbe adesso, e in fondo cosa fa la mossa.
func card_lines() -> Array:
	var technique: TechniqueData = _techniques[_chosen]
	var white: Color = Enamel.CONFIG.paper
	var lines: Array = []
	if _wants_two(_chosen):
		var step: String = "Primo clic: chi lanciare" if technique.hurl_range > 0.0 else "Primo clic: il primo occhio"
		if is_on_second():
			step = "Secondo clic: dove lanciarlo" if technique.hurl_range > 0.0 else "Secondo clic: l'altro occhio"
		if technique.lead_range > 0.0:
			step = "Secondo clic: dove farlo andare" if is_on_second() else "Primo clic: chi menare per il naso"
		lines.append([step, 28, NOTE_WEAK])
	if technique.helps_ally():
		lines.append(["Nessuno da aiutare", 30, NOTE_RESIST] if _ally == TechniqueData.ALLY_NONE else ["Per %s" % _ally_name(), 36, NOTE_WEAK])
	elif technique.fulfils_omens:
		# Doomlight: conta chi è stato guardato, dovunque sia.
		if _aims_at_nobody():
			lines.append(["Nessuno ha il presagio", 30, NOTE_RESIST])
		elif _omened == 0:
			lines.append(["Prima i presagi, poi il fuoco", 30, NOTE_WEAK])
		else:
			lines.append(["%d %s fuoco" % [_omened, "prende" if _omened == 1 else "prendono"], AimCard.HEAD, white])
	elif technique.seeks_burning > 0.0 and not _finds_fire():
		lines.append(["Prima il fuoco, poi lui", 30, NOTE_WEAK] if _fire_coming() else ["Nessuno brucia", 30, NOTE_RESIST])
	elif why_not() != "":
		lines.append([why_not(), 30, NOTE_RESIST])
	elif _area_active and _aims_at_nobody():
		lines.append(["Niente da colpire qui", 30, NOTE_RESIST])
	elif _area_active:
		# Coi colpi legati lo stesso numero della coda: anche chi si prende lungo i
		# fili. Quelli nell'area, se sono un altro numero, si scrivono a parte.
		var taken: int = _reach.get(_chosen, _enemy_count) if links_config != null else _enemy_count
		lines.append(["%d %s" % [taken, "colpito" if taken == 1 else "colpiti"], AimCard.HEAD, white])
		if technique.drinks_burn > 0.0:
			var put_out: int = 0
			for spot: Vector2 in _fires:
				put_out += int(spot.distance_to(_aim_a) <= drawn_move(_chosen).radius)
			if put_out > 0:
				lines.append(["%d %s e lo %s" % [put_out, "si spegne" if put_out == 1 else "si spengono", "scalda" if put_out == 1 else "scaldano"], 28, NOTE_WEAK])
		if technique.is_glance and _owners[_chosen].omen_max > 0:
			lines.append(["Lascia un presagio", 26, NOTE_WEAK])
		if taken != _enemy_count:
			lines.append(["%d nell'area" % _enemy_count, 26, NOTE_RESIST])
		if _weak_count > 0:
			lines.append(["%d a terra (deboli)" % _weak_count, 30, NOTE_WEAK])
		lines.append_array(_elite_lines())
		if _tamer_known and technique.takes_tamer(_tamer_pos, _aim_a, _aim_b):
			lines.append(["Porta via il domatore", 26, NOTE_WEAK])
		if technique.effect == TechniqueData.Effect.CHASE:
			lines.append(["Adesso %d morsi" % drawn_move(_chosen).bounces, 28, NOTE_WEAK])
		if technique.effect == TechniqueData.Effect.ROLL:
			lines.append(["Fino a %d rimbalzi sui nudi" % drawn_move(_chosen).bounces, 28, NOTE_WEAK])
		if technique.effect == TechniqueData.Effect.BALLOON:
			lines.append(["Adesso %d rimbalzi" % drawn_move(_chosen).bounces, 28, NOTE_WEAK])
		var holed: int = _through().size()
		if holed > 0:
			lines.append(["%d forat%s: esce dall'altra parte" % [holed, "o" if holed == 1 else "i"], 28, NOTE_WEAK])
		if _reaction_count > 0:
			lines.append([_reaction_text(), 28, NOTE_REACT])
		if _resist_count > 0:
			lines.append(["%d %s" % [_resist_count, "resiste" if _resist_count == 1 else "resistono"], 26, NOTE_RESIST])
	lines.append_array(_now_lines())
	for text: String in interlock_texts(technique):
		lines.append(["Incastro: %s" % text, 28, NOTE_REACT])
	var owner: int = _owner_slots[_chosen]
	lines.append(["%s  ·  %s" % [_names[owner] if owner < _names.size() else _owners[_chosen].display_name, technique.type.display_name], 26, Enamel.element(technique.type).tones[4]])
	lines.append([_detail_of(technique), 26, white])
	return lines


## Gli incastri che la mossa farebbe adesso: "chi cade sbilancia i vicini".
func interlock_texts(technique: TechniqueData) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if interlocks_config == null or _states.is_empty():
		return out
	for lock: InterlockData in interlocks_config.of_move(technique):
		if _states[lock.state] > 0 and _serves(lock.state, technique):
			out.append(lock.horde_text)
	return out


# Se la mossa ha quello che serve all'incastro di questo stato.
func _serves(state: TypeData.ElementState, technique: TechniqueData) -> bool:
	match state:
		TypeData.ElementState.BURN:
			return technique.moves_enemies()
		TypeData.ElementState.SLOW:
			return technique.leaves_ground()
		TypeData.ElementState.WEAKENED:
			return not technique.helps_ally() or _ally != TechniqueData.ALLY_NONE
		TypeData.ElementState.ARMOR_BROKEN:
			return technique.leaves_other_state()
		TypeData.ElementState.CORRUPTED:
			return technique.duration > 0.0
	return true


## Da collegare al segnale aim_states_told dell'orda.
func on_aim_states_told(counts: PackedInt32Array) -> void:
	_states = counts


# Quanto farebbe la mossa adesso, con quello che il mostro ha da parte: solo per
# quelle che dipendono da una riserva (ardore, battito, batteria, carica, fame,
# rovi) o dal momento (Riposte).
func _now_lines() -> Array:
	var out: Array = []
	var forecast: LaunchForecast = (_planned[_chosen] as TechniqueData).forecast if _planned.has(_chosen) else null
	if forecast == null:
		return out
	var technique: TechniqueData = drawn_move(_chosen)
	if forecast.note != "":
		out.append([forecast.note, 26, NOTE_WEAK])
	var power: float = forecast.power
	if technique.strips_brambles:
		var count: int = _strip_spots.size()
		power *= 1.0 + technique.strip_damage_bonus * _strip_growth
		out.append(["Strappa %d %s" % [count, "rovo" if count == 1 else "rovi"], 26, Enamel.CONFIG.paper])
	if technique.spends_reserve() or forecast.swings and technique.damage > 0.0:
		out.append(["Adesso: %d danni (x%s)" % [roundi(technique.damage * power), _number(snappedf(power, 0.1))], 28, NOTE_WEAK if power > 1.0 else Enamel.CONFIG.paper])
	elif technique.avenge_bonus > 0.0:
		var ready: bool = forecast.avenges
		out.append(["Domatore colpito: x%s" % _number(1.0 + technique.avenge_bonus) if ready else "Domatore non colpito da poco", 26, NOTE_WEAK if ready else NOTE_RESIST])
	if forecast.heals > 0.0:
		out.append(["Adesso: cura il %d%%" % roundi(forecast.heals * 100.0), 28, NOTE_WEAK])
	if technique.prey_focus > 0.0:
		out.append(["Ridà %d Focus" % roundi(forecast.returns) if forecast.returns > 0.0 else "Nessuna preda da divorare", 28, NOTE_WEAK if forecast.returns > 0.0 else NOTE_RESIST])
	if forecast.leaves_zone:
		out.append(["La fame lo farà uscire dalla sua zona", 26, NOTE_RESIST])
	return out


## Da collegare al segnale strip_told del combattimento.
func on_strip_told(slot: int, spots: PackedVector2Array, growth: float) -> void:
	if slot == _chosen:
		_strip_spots = spots
		_strip_growth = growth


## Da collegare al segnale terrified_changed dell'orda.
func on_terrified_changed(positions: PackedVector2Array) -> void:
	_prey = positions


## Da collegare al segnale reaction_hints_told dell'orda: quali reazioni, non solo quante.
func on_reaction_hints_told(hints: Array[HordeHints.Hint]) -> void:
	_hints = hints


# "Reazione: Vapore" o "3 reazioni: Vapore ×2, Incendio".
func _reaction_text() -> String:
	var count: String = "%d reazioni" % _reaction_count if _reaction_count > 1 else "Reazione"
	if _hints.is_empty():
		return count if _reaction_count > 1 else "1 reazione"
	if _hints.size() == 1:
		return "%s: %s" % [count, _hints[0].reaction.display_name]
	return "%s: %s" % [count, ", ".join(_hints.map(func(hint: HordeHints.Hint) -> String: return ReactionHints.text_of(hint)))]


## Da collegare al segnale aim_hooked_changed dell'orda.
func on_aim_hooked_changed(positions: PackedVector2Array) -> void:
	_hooked = positions


func _ally_name() -> String:
	if _ally == TechniqueData.ALLY_TAMER:
		return "il domatore"
	var shown: String = _names[_ally] if _ally < _names.size() else "l'alleato"
	return "sé stesso" if _ally == _owner_slots[_chosen] else shown


# Una riga con quello che fa la tecnica (la scrive TechniqueInfo, condivisa
# con la lista del Focus); resta qui perché la usano anche le scene di prova.
func _detail_of(technique: TechniqueData) -> String:
	var slot: int = _techniques.find(technique)
	var gem: MoveGemData = _gems[slot] if links_config != null and slot >= 0 and slot < _gems.size() else null
	return TechniqueInfo.describe(technique, null, gem)


func _number(value: float) -> String:
	return TechniqueInfo._number(value)


# Il punto del terreno sotto il cursore del mouse.
func _cursor_on_ground() -> Vector2:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return Vector2.ZERO
	var origin: Vector3 = camera.project_ray_origin(_mouse_position)
	var direction: Vector3 = camera.project_ray_normal(_mouse_position)
	if direction.y > -0.001:
		return Vector2(origin.x, origin.z)
	return TerrainData.seen(terrain, origin, direction)
