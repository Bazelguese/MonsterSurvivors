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
##   punto è lo Squilibrio e cosa farebbe questo colpo ("◆ Squilibrio 1/3 → 2/3"),
##   e sotto i suoi piedi c'è la fila di rombi, col rombo di questo colpo che
##   lampeggia; se la tecnica fa di più sugli élite (Colpo al cuore) lo dice.
##
## Veste Elettrico (passo E4, 2026-12-19, deciso da Davide: "solo il cerchio
## Elettrico", niente disegno vero della mossa a terra): a terra resta solo un
## velo del colore dell'elemento; sopra, sullo schermo, il cerchio a tre anelli
## (o il contorno della linea o del cono) che vola dal mostro al punto mirato,
## la stella che ci cade dentro, la gittata a puntini e un riquadro inclinato
## col nome, con sotto un foglietto bianco coi dati e i conteggi.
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
const WEAK_COLOR: Color = Color(1.0, 0.86, 0.2)
const RESIST_COLOR: Color = Color(0.7, 0.7, 0.72)
const REACT_COLOR: Color = Color(1.0, 0.5, 0.85)
## I rombi dello Squilibrio sotto i piedi degli élite mirati: grandezza e
## distanza fra uno e l'altro (pixel), colori (tacche prese, quella di questo
## colpo, quelle che mancano).
const STAGGER_SIZE: float = 11.0
const STAGGER_GAP: float = 26.0
const STAGGER_BELOW: float = 22.0
const STAGGER_TAKEN: Color = Color(1.0, 0.86, 0.2)
const STAGGER_EMPTY: Color = Color(0.12, 0.12, 0.2, 0.85)
## Il riquadro dei dati: distanza dal bordo destro e dall'alto, in pixel.
const CARD_RIGHT: float = 90.0
const CARD_TOP: float = 360.0
## Coi colpi legati la coda può avere quattro posti: il riquadro sta più giù.
const CARD_TOP_LINKS: float = 376.0
## Sotto questa distanza la mira non si considera spostata (per il fantasma).
const MOVE_EPSILON: float = 0.01
## Una linea o un cono lunghi al più così non colpiscono nessuno (la stessa
## misura con cui l'orda scarta il colpo vero).
const NO_LENGTH: float = 0.0001
## Il cerchio attorno all'alleato che si sta per aiutare.
const STRIP_RING: float = 0.55
const ALLY_RING: float = 0.9
## Veste Elettrico: quanto ci mette la stella a cadere sul punto mirato, quanto
## velocemente il cerchio insegue la mira, larghezza del riquadro e del foglietto.
const FALL_SECONDS: float = 0.4
const FLY_SPEED: float = 10.0
const PLATE_WIDTH: float = 520.0
const PLATE_HEIGHT: float = 76.0
const NOTE_INSET: float = 26.0
## Colori leggibili sul foglietto bianco: deboli (oro scuro), reazioni, resistenze.
const NOTE_WEAK: Color = Color(0.72, 0.5, 0.0)
const NOTE_REACT: Color = Color(0.75, 0.2, 0.6)
const NOTE_RESIST: Color = Color(0.4, 0.4, 0.45)

## Il fantasma dell'effetto vero della mossa dentro l'area. Spento dal
## 2026-12-19: Davide nella veste Elettrico vuole solo il cerchio.
@export var show_ghost: bool = false
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData
## La forma della mappa: la mira mostra i punti veri del lancio, fermati da bordo
## e ostacoli (LaunchForecast.kept). Vuoto = quelli mirati, e niente si rifiuta.
@export var map_shape: MapShape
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
# Veste Elettrico: dove sta adesso il cerchio che vola verso la mira (mondo),
# da dove parte la stella che cade (schermo), quanto è caduta (0-1), quanto
# è aperto il riquadro (0-1) e da quanto si mira (secondi).
var _fly: Vector2 = Vector2.ZERO
var _fall_from: Vector2 = Vector2.ZERO
var _fall: float = 0.0
var _open: float = 0.0
var _aim_age: float = 0.0


func _ready() -> void:
	_shapes.mesh = _mesh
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
	var goal: Vector2 = a if technique.shape == TechniqueData.Shape.CIRCLE else b
	_fly = _fly.lerp(goal, 1.0 - exp(-FLY_SPEED * delta))
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			_draw_area(technique, a, b, fill, border, 1.0)
			_set_area(true, technique.shape, a, b, technique.radius)
		TechniqueData.Shape.LINE:
			_draw_area(technique, a, b, fill, border, 1.0)
			_set_area(true, technique.shape, a, b, technique.width)
		TechniqueData.Shape.CONE:
			_draw_area(technique, a, b, fill, border, 1.0)
			_set_area(true, technique.shape, a, b, technique.angle_degrees)
		_:
			_set_area(false, technique.shape, a, b, 0.0)
	_aim_ready = true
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
	for monster: int in passives.size():
		if passives[monster] != null and passives[monster].effect == PassiveData.Effect.AMBUSH:
			_ambushers[monster] = passives[monster].radius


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
	if slot == _chosen:
		_look_for_hideout(slot, cursor)
	var monster: Vector2 = _aimed_from(slot)
	if technique.helps_ally():
		_ally = AllyAim.nearest(technique.ally_target, _owner_slots[slot], cursor, _tamer_pos, _tamer_known, _monster_positions, _down, _field)
		var place: Vector2 = monster if _ally == TechniqueData.ALLY_NONE else _tamer_pos if _ally == TechniqueData.ALLY_TAMER else _monster_positions[_ally]
		return [place, place]
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			var center: Vector2 = monster + (cursor - monster).limit_length(technique.attack_range)
			if map_shape != null:
				center = _within_map(monster, center, technique.attack_range)
			return Array(_kept(slot, technique, center, center))
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			var direction: Vector2 = cursor - monster
			direction = direction.normalized() if direction.length_squared() > 0.0001 else Vector2.UP
			var end: Vector2 = monster + direction * technique.attack_range
			if map_shape != null:
				end = map_shape.clipped(monster, end)
			return Array(_kept(slot, technique, monster, end))
	return [monster, monster]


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
	_aim_ready = false
	_forget_aimed()
	if _area_active:
		_area_active = false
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
	return map_shape != null and _is_a_point(drawn_move(_chosen).shape, _aim_a, _aim_b)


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
		_draw_area(drawn_move(slot), drawn[0], drawn[1], FILL_ALPHA * QUEUED_FADE, QUEUED_BORDER, QUEUED_FADE)


func _draw_area(technique: TechniqueData, a: Vector2, b: Vector2, fill: float, border: float, strength: float) -> void:
	var color: Color = technique.type.color
	var outline: Color = Color(color.lerp(Color.WHITE, 0.35), OUTLINE_ALPHA * strength)
	var edge: PackedVector2Array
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
	# L'area mirata: a terra solo il velo; il bordo lo disegna la veste
	# Elettrico sullo schermo (_draw_electric_area).
	if strength >= 1.0:
		return
	GroundShapes.band(_mesh, edge, true, border, outline, terrain)


# --- Sopra lo schermo: la veste Elettrico, i segni sui nemici, il riquadro ------

func _draw_overlay() -> void:
	if _chosen == -1:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	_draw_electric_area(camera)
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
	_draw_card(camera)


func _project(camera: Camera3D, points: PackedVector2Array) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in points:
		out.append(camera.unproject_position(TerrainData.ground(terrain, p, 0.02)))
	return out


# La mira nella veste Elettrico: la gittata a puntini, poi per i cerchi i tre
# anelli che volano dal mostro al punto mirato col filo che li lega, per linee
# e coni il contorno che brilla e le frecce che corrono; la stella cade sul punto.
func _draw_electric_area(camera: Camera3D) -> void:
	var technique: TechniqueData = drawn_move(_chosen)
	var drawn: PackedVector2Array = _drawn_points(_chosen, _aim_a, _aim_b)
	var start: Vector2 = drawn[0] if technique.pounce_range > 0.0 else _aim_a
	var end: Vector2 = drawn[1]
	var tint: Color = ElectricUi.vivid(technique.type.color)
	var monster: Vector2 = _aimed_from(_chosen)
	var grow: float = 1.0 - pow(1.0 - minf(_aim_age / 0.3, 1.0), 3.0)
	if technique.helps_ally():
		if _ally != TechniqueData.ALLY_NONE:
			ElectricUi.link(_overlay, camera.unproject_position(TerrainData.ground(terrain, monster)), camera.unproject_position(TerrainData.ground(terrain, _fly)), tint, 3.0, 0.9)
			ElectricUi.ground_rings(_overlay, camera, _fly, ALLY_RING, tint, grow, -_aim_age * 0.8, 1.0, terrain)
		return
	if _start_of(_chosen).is_finite():
		# Non parte da dove sta: il punto, e la strada per arrivarci.
		var home: Vector2 = _monster_positions[_owner_slots[_chosen]]
		ElectricUi.link(_overlay, camera.unproject_position(TerrainData.ground(terrain, home)), camera.unproject_position(TerrainData.ground(terrain, monster)), tint, 3.0, 0.9)
		ElectricUi.ground_rings(_overlay, camera, monster, ALLY_RING, tint, grow, -_aim_age * 0.8, 1.0, terrain)
	if technique.shape == TechniqueData.Shape.NO_AIM:
		# Senza mira ma con un raggio (colpisce attorno al mostro): i tre anelli lì.
		if technique.radius > 0.0:
			ElectricUi.ground_rings(_overlay, camera, monster, technique.radius, tint, grow, -_aim_age * 0.8, 1.0, terrain)
		if technique.strips_brambles:
			# I rovi che strapperebbe si accendono.
			for spot: Vector2 in _strip_spots:
				ElectricUi.trace(_overlay, ElectricUi.ground_arc(camera, spot, STRIP_RING, 0.0, grow, terrain), tint.lightened(0.35), 2.5, 0.8)
		return
	var reach: PackedVector2Array = ElectricUi.ground_circle(camera, monster, technique.attack_range, 120, terrain)
	for k: int in range(0, reach.size(), 3):
		_overlay.draw_rect(Rect2(reach[k] - Vector2.ONE * 1.5, Vector2(3.0, 3.0)), Color(tint, 0.7 * grow))
	var from: Vector2 = camera.unproject_position(TerrainData.ground(terrain, monster))
	var target: Vector2 = camera.unproject_position(TerrainData.ground(terrain, _fly))
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			ElectricUi.link(_overlay, from, target, tint, 3.0, 0.9)
			ElectricUi.ground_rings(_overlay, camera, _fly, technique.radius, tint, grow, -_aim_age * 0.8, 1.0, terrain)
			if technique.center_bonus > 0.0:
				# Il mezzo, dove il colpo pesa di più.
				ElectricUi.ground_rings(_overlay, camera, _fly, technique.radius * technique.center_share, tint, grow, _aim_age * 1.2, 1.0, terrain)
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
				ElectricUi.trace(_overlay, screen, tint, 3.0)
			# Frecce che corrono dal mostro verso la fine, nel verso del colpo.
			var side: Vector2 = direction.orthogonal() * minf(technique.width if technique.shape == TechniqueData.Shape.LINE else 1.0, 1.2) * 0.35
			for n: int in 3:
				var u: float = fposmod(_aim_age * 0.8 + n / 3.0, 1.0)
				var tip: Vector2 = start + direction * length * u
				var back: Vector2 = tip - direction * 0.45
				var alpha: float = sin(u * PI)
				var chevron: PackedVector2Array = _project(camera, PackedVector2Array([back + side, tip, back - side]))
				ElectricUi.trace(_overlay, chevron, ElectricUi.style().white, 2.5, alpha)
	# La stella che cade sul punto mirato, con una scia breve.
	var t: float = _fall * _fall * (3.0 - 2.0 * _fall)
	var top: Vector2 = (_fall_from + target) * 0.5 + Vector2(0.0, -160.0)
	if _fall < 1.0:
		for k: int in 6:
			var s: float = maxf(t - k * 0.04, 0.0)
			_overlay.draw_circle(_fall_from.lerp(top, s).lerp(top.lerp(target, s), s), 4.0 - k * 0.5, Color(tint, 0.9 - k * 0.14))
	ElectricUi.star(_overlay, _fall_from.lerp(top, t).lerp(top.lerp(target, t), t), 7.0, tint, 1.0, true)


func _mark_on_screen(camera: Camera3D, p: Vector2) -> Vector2:
	return camera.unproject_position(TerrainData.ground(terrain, p, MARK_HEIGHT))


func _mark_visible(camera: Camera3D, p: Vector2, view: Rect2) -> bool:
	var world: Vector3 = TerrainData.ground(terrain, p, MARK_HEIGHT)
	return not camera.is_position_behind(world) and view.has_point(camera.unproject_position(world))


# Debole: una stella a quattro punte che brilla d'oro (questa tecnica lo manda a terra).
func _draw_hooked_mark(at: Vector2, times: float) -> void:
	var said: String = "x%s" % _number(times)
	var width: float = ElectricUi.text_width(ElectricUi.title_font(), said, 30)
	ElectricUi.say(_overlay, at + Vector2(-width * 0.5, -MARK_SIZE * 1.6), said, 30, ElectricUi.style().white, NOTE_WEAK, 0.0, 2.0)


func _draw_weak_mark(at: Vector2) -> void:
	# Ogni stella brilla col suo tempo, dato da dove sta.
	var twinkle: float = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.008 + at.x * 0.05)
	ElectricUi.star(_overlay, at, MARK_SIZE * 0.5 * twinkle, WEAK_COLOR)


# Lo Squilibrio di un élite mirato: un rombo per colpo che serve, pieni quelli
# già presi; quello che questo colpo aggiungerebbe lampeggia.
func _draw_stagger_row(center: Vector2, taken: int, needed: int, adds: bool) -> void:
	if needed <= 0:
		return
	var blink: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)
	var left: float = center.x - STAGGER_GAP * (needed - 1) * 0.5
	for n: int in needed:
		var at: Vector2 = Vector2(left + STAGGER_GAP * n, center.y)
		var fill: Color = STAGGER_EMPTY
		if n < taken:
			fill = STAGGER_TAKEN
		elif n == taken and adds:
			fill = STAGGER_EMPTY.lerp(Color.WHITE, blink)
		var s: float = STAGGER_SIZE
		var rhomb: PackedVector2Array = PackedVector2Array([at + Vector2(0.0, -s), at + Vector2(s, 0.0), at + Vector2(0.0, s), at + Vector2(-s, 0.0)])
		_overlay.draw_colored_polygon(rhomb, fill)
		rhomb.append(rhomb[0])
		_overlay.draw_polyline(rhomb, ElectricUi.style().white, 2.0, true)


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
			lines.append(["◆ Squilibrio %d/%d → a terra!" % [taken, needed], 24, NOTE_WEAK])
		elif _elite_weak[k] == 1:
			lines.append(["◆ Squilibrio %d/%d → %d/%d" % [taken, needed, taken + 1, needed], 24, NOTE_WEAK])
		else:
			lines.append(["◇ Squilibrio %d/%d: non debole" % [taken, needed], 22, NOTE_RESIST])
	if not _elite_positions.is_empty() and not is_equal_approx(technique.elite_damage_multiplier, 1.0):
		lines.append(["Danno x%s sull'élite" % _number(technique.elite_damage_multiplier), 22, NOTE_WEAK])
	return lines


# Resiste: cerchietto grigio con una barra.
func _draw_resist_mark(at: Vector2) -> void:
	var s: float = MARK_SIZE * 0.7
	_overlay.draw_circle(at, s, RESIST_COLOR)
	_overlay.draw_arc(at, s, 0.0, TAU, 20, Color.BLACK, 2.0, true)
	_overlay.draw_line(at + Vector2(-s * 0.55, 0.0), at + Vector2(s * 0.55, 0.0), Color.BLACK, 3.0)


## Quanto sta in basso il riquadro della mira.
func card_top() -> float:
	return CARD_TOP_LINKS if links_config != null else CARD_TOP


## Le scritte del foglietto sotto il nome: [testo, grandezza, colore].
func card_lines() -> Array:
	var technique: TechniqueData = _techniques[_chosen]
	var owner: MonsterData = _owners[_chosen]
	var tint: Color = ElectricUi.vivid(technique.type.color)
	var small: Font = ElectricUi.small_font()
	var note_width: float = PLATE_WIDTH - NOTE_INSET
	var lines: Array = []
	var owner_name: String = _names[_owner_slots[_chosen]] if _owner_slots[_chosen] < _names.size() else owner.display_name
	lines.append(["%s  ·  %s" % [owner_name.to_upper(), technique.type.display_name.to_upper()], 18, tint.darkened(0.4)])
	# La riga dei dati va a capo tra un dato e l'altro se non ci sta.
	var row: String = ""
	for part: String in _detail_of(technique).split(" · ", false):
		var longer: String = part if row == "" else row + " · " + part
		if row != "" and small.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x > note_width - 60.0:
			lines.append([row, 19, ElectricUi.style().black])
			row = part
		else:
			row = longer
	if row != "":
		lines.append([row, 19, ElectricUi.style().black])
	lines.append_array(_now_lines())
	for text: String in interlock_texts(technique):
		lines.append(["Incastro: %s" % text, 21, NOTE_REACT])
	if technique.helps_ally():
		lines.append(["Nessuno da aiutare" if _ally == TechniqueData.ALLY_NONE else "Per %s" % _ally_name(), 24, NOTE_RESIST if _ally == TechniqueData.ALLY_NONE else ElectricUi.style().black])
	elif _area_active and _aims_at_nobody():
		lines.append(["Niente da colpire qui", 24, NOTE_RESIST])
	elif _area_active:
		# Coi colpi legati lo stesso numero della coda: anche chi si prende lungo i
		# fili. Quelli nell'area, se sono un altro numero, si scrivono a parte.
		var taken: int = _reach.get(_chosen, _enemy_count) if links_config != null else _enemy_count
		lines.append(["%d colpiti" % taken, 24, ElectricUi.style().black])
		if taken != _enemy_count:
			lines.append(["%d nell'area" % _enemy_count, 20, NOTE_RESIST])
		if _weak_count > 0:
			lines.append(["✦ %d a terra (deboli)" % _weak_count, 22, NOTE_WEAK])
		lines.append_array(_elite_lines())
		if _tamer_known and technique.takes_tamer(_tamer_pos, _aim_a, _aim_b):
			lines.append(["Porta via il domatore", 22, NOTE_WEAK])
		if _reaction_count > 0:
			lines.append([_reaction_text(), 22, NOTE_REACT])
		if _resist_count > 0:
			lines.append(["%d %s" % [_resist_count, "resiste" if _resist_count == 1 else "resistono"], 20, NOTE_RESIST])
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
		out.append([forecast.note, 20, NOTE_WEAK])
	var power: float = forecast.power
	if technique.strips_brambles:
		var count: int = _strip_spots.size()
		power *= 1.0 + technique.strip_damage_bonus * _strip_growth
		out.append(["Strappa %d %s" % [count, "rovo" if count == 1 else "rovi"], 20, ElectricUi.style().black])
	if technique.spends_reserve():
		out.append(["Adesso: %d danni (x%s)" % [roundi(technique.damage * power), _number(snappedf(power, 0.1))], 24, NOTE_WEAK if power > 1.0 else ElectricUi.style().black])
	elif technique.avenge_bonus > 0.0:
		var ready: bool = forecast.avenges
		out.append(["Domatore colpito: x%s" % _number(1.0 + technique.avenge_bonus) if ready else "Domatore non colpito da poco", 22, NOTE_WEAK if ready else NOTE_RESIST])
	if forecast.leaves_zone:
		out.append(["La fame lo farà uscire dalla sua zona", 20, NOTE_RESIST])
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


# Il riquadro a destra, sotto la coda: il nome della
# tecnica in un riquadro inclinato del suo colore, sotto un foglietto bianco con
# chi la lancia, cosa fa, quanti nemici prende e gli élite.
func _draw_card(_camera: Camera3D) -> void:
	var technique: TechniqueData = _techniques[_chosen]
	var tint: Color = ElectricUi.vivid(technique.type.color)
	var small: Font = ElectricUi.small_font()
	var note_width: float = PLATE_WIDTH - NOTE_INSET
	var lines: Array = card_lines()
	for line: Array in lines:
		line[1] = ElectricUi.fit(small, line[0], line[1], note_width - 60.0, 0.5, 12)
	var note_height: float = 22.0
	for line: Array in lines:
		note_height += (line[1] as int) + 8.0
	var height: float = PLATE_HEIGHT + 10.0 + note_height
	# Fermo a destra, sotto la coda: la camera del Focus tiene il mostro a un
	# terzo dello schermo, quindi lì l'area di solito non arriva, e a sinistra
	# in sviluppo c'è l'overlay di debug.
	var view: Vector2 = _overlay.size
	var x: float = view.x - PLATE_WIDTH - CARD_RIGHT
	var y: float = minf(card_top(), view.y - height - 130.0)
	var open: float = 1.0 - pow(1.0 - _open, 3.0)
	var plate: Rect2 = Rect2(x, y, PLATE_WIDTH * open, PLATE_HEIGHT)
	ElectricUi.panel(_overlay, plate, tint, true)
	var note: Rect2 = Rect2(x + NOTE_INSET, y + PLATE_HEIGHT + 10.0, note_width * open, note_height)
	ElectricUi.note(_overlay, note, tint)
	if _open < 0.95:
		return
	var label: String = technique.display_name.to_upper()
	var size: int = ElectricUi.fit(ElectricUi.title_font(), label, 64, PLATE_WIDTH - 60.0, 2.0, 24)
	ElectricUi.say(_overlay, Vector2(x + 30.0, y + PLATE_HEIGHT * 0.5 + size * 0.3), label, size, ElectricUi.ink_on(tint), tint, 0.0, 2.0)
	var line_y: float = note.position.y + 12.0
	for line: Array in lines:
		var line_size: int = line[1]
		line_y += line_size
		ElectricUi.write(_overlay, Vector2(note.position.x + 26.0, line_y), line[0], line_size, line[2], 0.0, 0.5)
		line_y += 8.0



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
