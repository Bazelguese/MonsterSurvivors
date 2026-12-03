class_name Squad
extends Node3D
## Sistema Squadra: i 3 mostri, come si muovono nella loro zona, quando
## lanciano l'attacco base, e la coda delle tecniche scelte in Focus.
## Le posizioni sono relative al domatore, perché le zone lo seguono.
##
## Coda: una tecnica confermata entra in coda (una per mostro) e il suo mostro
## resta fermo dov'è. Quando il Focus si chiude le tecniche partono in ordine,
## una ogni launch_interval secondi di gioco.

## Un mostro ha lanciato un attacco base fatto di un colpo che vola (punti e
## direzioni: x = X, y = Z del mondo). homing = true: insegue il nemico con più
## HP a schermo. max_range: quanta strada può fare.
## bounces: quante volte rimbalza su altri nemici dopo il primo; bounce_range:
## quanto lontano cerca il successivo.
signal base_attack_fired(origin: Vector2, direction: Vector2, damage: float, attack_type: TypeData, homing: bool, max_range: float, bounces: int, bounce_range: float)
## Un mostro ha lanciato un attacco base che colpisce subito un'area.
## CIRCLE: a = centro, size = raggio. CONE: a = punta, b = centro del bordo
## lontano, size = apertura in gradi.
signal base_area_attack_fired(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo)
## L'elenco delle tecniche della squadra, nell'ordine in cui compaiono a schermo:
## techniques[k] appartiene al mostro owners[k], che occupa lo slot owner_slots[k].
signal techniques_ready(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array)
## Dove sono i mostri nel mondo, uno per slot (x = X, y = Z), a ogni frame.
signal monster_positions_changed(positions: PackedVector2Array)
## Secondi di ricarica che mancano a ogni tecnica (0 = pronta), stesso ordine.
signal technique_cooldowns_changed(remaining: PackedFloat32Array)
## Le tecniche in coda, nell'ordine in cui partiranno (slot dell'elenco tecniche).
signal technique_queue_changed(slots: PackedInt32Array)
## Una tecnica è entrata in coda: il sistema Tempo ne fa pagare il costo.
signal technique_queued
## Una tecnica è stata tolta dalla coda prima di partire: il costo torna indietro.
signal technique_unqueued
## Focus regalato (o ripreso, se negativo) da un tratto firma.
signal focus_granted(amount: float)
## Una tecnica è partita. origin = dov'è il mostro. Per i cerchi a = b = centro;
## per le linee a = inizio, b = fine; senza mira a = b = origin.
## from_queue = true se arriva dalla coda del Focus, false se lanciata con un tasto.
## Un mostro in corsa ha appena toccato terra dopo un saltello: per la polvere.
signal monster_stepped(position: Vector2)
signal technique_launched(slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2, from_queue: bool)

## Sotto questa distanza un punto di arrivo si considera raggiunto.
const ARRIVE_DISTANCE: float = 0.05
## Se non c'è nessun nemico a tiro, dopo quanti secondi riprova a cercarlo.
const RETRY_INTERVAL: float = 0.1
## PLANT: quanto resta lontano dagli angoli quando sceglie dove piantarsi
## (quota della lunghezza del lato).
const PLANT_SIDE_MARGIN: float = 0.15
## All-Out: a che distanza dal domatore si raccolgono i mostri, e a che
## velocità ci corrono (unità al secondo).
const GATHER_DISTANCE: float = 1.0
const GATHER_SPEED: float = 45.0
## Con uno sprite, l'anello del secondo tipo sta a terra (altezza nella scala del mostro).
const RING_GROUND_HEIGHT: float = 0.1
## Gli sprite guardano verso dove va il mostro: la direzione cambia solo se in un
## frame si sposta in orizzontale di più di tanto (unità).
const FACING_MIN_STEP: float = 0.002
## Attacco: lo scatto arriva in fondo dopo questa quota del tempo, poi torna piano.
const STRIKE_PEAK: float = 0.25
## In attesa di lanciare: quanti tremiti per ogni respiro.
const CHARGE_SHAKES: float = 9.0

## I mostri in squadra (3 slot).
@export var monsters: Array[MonsterData] = []
## Se aspettare la schermata di scelta prima di preparare la squadra. Spento
## (scene di prova): usa subito i mostri scritti qui sopra.
@export var wait_for_choice: bool = false
## La scena segnaposto usata per disegnare ogni mostro.
@export var monster_scene: PackedScene
## Per inclinare gli sprite dei mostri come la camera (niente billboard).
@export var camera_config: CameraConfig
## Il proiettile dell'attacco base: da qui si legge la gittata.
@export var projectile_config: ProjectileConfig
## L'orda a cui chiedere qual è il nemico più vicino a un mostro.
@export var horde: Horde
## Le regole della coda delle tecniche.
@export var config: SquadConfig
## Come si muovono gli sprite (respiro, molleggio, attacco). Senza, restano fermi.
@export var anim_config: SpriteAnimConfig

var _views: Array[Node3D] = []
var _view_sprites: Array[Sprite3D] = []
var _offsets: PackedVector2Array = PackedVector2Array()  # posizione rispetto al domatore
var _world_positions: PackedVector2Array = PackedVector2Array()  # posizione nel mondo
var _waypoints: PackedVector2Array = PackedVector2Array()  # ZIGZAG: punto d'arrivo
var _heading_right: PackedByteArray = PackedByteArray()  # ZIGZAG: 1 = verso destra
var _loop_pos: PackedFloat32Array = PackedFloat32Array()  # PATROL_EDGE: strada fatta lungo l'anello
var _target_side: PackedInt32Array = PackedInt32Array()  # PATROL_EDGE: lato scelto
var _check_timer: PackedFloat32Array = PackedFloat32Array()  # PATROL_EDGE: secondi al prossimo controllo
var _attack_timer: PackedFloat32Array = PackedFloat32Array()  # secondi al prossimo attacco base
var _orbit_angle: PackedFloat32Array = PackedFloat32Array()  # ORBIT: a che punto del giro è
var _counter_timer: PackedFloat32Array = PackedFloat32Array()  # secondi al prossimo contrattacco possibile
# Animazione degli sprite, tutta in secondi di gioco.
var _breath_time: PackedFloat32Array = PackedFloat32Array()  # a che punto del respiro è
var _hop_phase: PackedFloat32Array = PackedFloat32Array()  # a che punto del saltello è (0-1)
var _move_blend: PackedFloat32Array = PackedFloat32Array()  # 0 = fermo, 1 = in cammino
var _pop_left: PackedFloat32Array = PackedFloat32Array()  # secondi che restano del gonfiarsi d'attacco
var _lunge_dir: PackedVector2Array = PackedVector2Array()  # verso dove scatta attaccando (zero = salta sul posto)
var _bob_time: PackedFloat32Array = PackedFloat32Array()  # chi fluttua: a che punto dell'ondeggiata è
var _lean: PackedFloat32Array = PackedFloat32Array()  # quanto è piegato di lato adesso (segue la corsa)

# Le tecniche di tutta la squadra, in fila: prima quelle del primo mostro, ecc.
var _techniques: Array[TechniqueData] = []
var _technique_owner: PackedInt32Array = PackedInt32Array()  # indice del mostro che la possiede
var _technique_sources: Array[TechniqueData] = []  # i file da cui vengono le copie, nello stesso ordine
var _cooldown_left: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco alla prossima

# La coda: tre array con lo stesso ordine, dalla prima che partirà all'ultima.
var _queue_slots: PackedInt32Array = PackedInt32Array()
var _queue_a: PackedVector2Array = PackedVector2Array()
var _queue_b: PackedVector2Array = PackedVector2Array()
var _queue_bonus: PackedFloat32Array = PackedFloat32Array()  # Focus regalato quando è entrata
var _focus_active: bool = false
var _run_over: bool = false
var _launch_timer: float = 0.0
# Mostri fermi perché hanno una tecnica in coda: 1 = fermo, e dove (nel mondo).
var _held: PackedByteArray = PackedByteArray()
var _hold_position: PackedVector2Array = PackedVector2Array()
# Mostri che stanno percorrendo la linea di uno scatto: fin dove e a che velocità.
var _dashing: PackedByteArray = PackedByteArray()
var _dash_target: PackedVector2Array = PackedVector2Array()
var _dash_speed: PackedFloat32Array = PackedFloat32Array()

var _sim_speed: float = 1.0
var _tamer_pos: Vector2 = Vector2.ZERO
var _camera_tilt: float = -1.0  # inclinazione della camera; -1 = quella della vista classica

# Forme delle zone, ricevute dal sistema delle zone.
var _is_set_up: bool = false
var _gather_left: float = 0.0  # secondi di gioco in cui la squadra resta raccolta al centro
var _layout_ready: bool = false
var _needs_placement: bool = false
var _around_radius: float = 0.0
var _field: PackedVector2Array = PackedVector2Array()
var _loop: PackedVector2Array = PackedVector2Array()  # linea al centro della fascia del Perimetro
var _loop_starts: PackedFloat32Array = PackedFloat32Array()  # distanza a cui inizia ogni lato
var _loop_length: float = 0.0

# Dove sono i nemici, ricevuto dall'orda.
var _has_enemies: bool = false
var _nearest_enemy: Vector2 = Vector2.ZERO
var _side_counts: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
var _strongest_enemy: Vector2 = Vector2(INF, INF)
var _densest_group: Vector2 = Vector2(INF, INF)


func _ready() -> void:
	if not wait_for_choice:
		_setup()


## Da collegare al segnale squad_chosen della schermata di scelta: la squadra
## diventa quella scelta dal giocatore.
func on_squad_chosen(chosen: Array[MonsterData]) -> void:
	if _is_set_up:
		return
	monsters = chosen
	_setup()


# Prepara mostri, tecniche e memoria per la squadra che c'è in monsters.
func _setup() -> void:
	var count: int = monsters.size()
	_offsets.resize(count)
	_world_positions.resize(count)
	_waypoints.resize(count)
	_heading_right.resize(count)
	_loop_pos.resize(count)
	_target_side.resize(count)
	_check_timer.resize(count)
	_attack_timer.resize(count)
	_orbit_angle.resize(count)
	_counter_timer.resize(count)
	_breath_time.resize(count)
	_hop_phase.resize(count)
	_move_blend.resize(count)
	_pop_left.resize(count)
	_lunge_dir.resize(count)
	_lean.resize(count)
	_bob_time.resize(count)
	for i: int in count:
		# Sfasati: i mostri non respirano all'unisono.
		_breath_time[i] = float(i) / maxf(float(count), 1.0)
	_held.resize(count)
	_hold_position.resize(count)
	_dashing.resize(count)
	_dash_target.resize(count)
	_dash_speed.resize(count)
	var owners: Array[MonsterData] = []
	for i: int in count:
		var data: MonsterData = monsters[i]
		_views.append(_build_view(data))
		_view_sprites.append(_views[i].get_node(^"Sprite") as Sprite3D)
		for technique: TechniqueData in data.techniques:
			# Una copia per questa run: le carte di level-up la cambiano senza
			# toccare il file della tecnica.
			_techniques.append(technique.duplicate() as TechniqueData)
			_technique_sources.append(technique)
			_technique_owner.append(i)
			owners.append(data)
	_cooldown_left.resize(_techniques.size())
	_cooldown_left.fill(0.0)
	_is_set_up = true
	_needs_placement = true
	techniques_ready.emit(_techniques, owners, _technique_owner)
	technique_cooldowns_changed.emit(_cooldown_left)


func _process(delta: float) -> void:
	if not _layout_ready or not _is_set_up:
		return
	if _needs_placement:
		_needs_placement = false
		_place_all()
	var sim_delta: float = delta * _sim_speed
	_update_cooldowns(sim_delta)
	_update_queue(sim_delta)
	if _gather_left > 0.0:
		_gather_left -= sim_delta
	for i: int in monsters.size():
		var data: MonsterData = monsters[i]
		if _gather_left > 0.0 and _held[i] == 0:
			# All-Out: tutti attorno al domatore, a cerchio; niente attacchi base intanto.
			var spot: Vector2 = Vector2.from_angle(TAU * i / monsters.size() - PI * 0.5) * GATHER_DISTANCE
			_offsets[i] = _offsets[i].move_toward(spot, GATHER_SPEED * sim_delta)
			var gathered: Vector2 = _tamer_pos + _offsets[i]
			_views[i].global_position = Vector3(gathered.x, 0.0, gathered.y)
			_animate(i, data, gathered - _world_positions[i], sim_delta)
			_world_positions[i] = gathered
			continue
		if _held[i] == 1:
			if _dashing[i] == 1:
				# Scatto: percorre la linea fino in fondo, poi torna libero.
				_hold_position[i] = _hold_position[i].move_toward(_dash_target[i], _dash_speed[i] * sim_delta)
				if _hold_position[i].distance_to(_dash_target[i]) <= ARRIVE_DISTANCE:
					_dashing[i] = 0
					_held[i] = 0
			# Fermo nel mondo finché non lancia: la gittata vista in Focus resta vera.
			_offsets[i] = _hold_position[i] - _tamer_pos
		else:
			match data.behavior:
				MonsterData.Behavior.GUARD:
					_update_guard(i, data, sim_delta)
				MonsterData.Behavior.ZIGZAG:
					_update_zigzag(i, data, sim_delta)
				MonsterData.Behavior.PATROL_EDGE:
					_update_patrol(i, data, sim_delta)
				MonsterData.Behavior.ORBIT:
					_update_orbit(i, data, sim_delta)
				MonsterData.Behavior.PLANT:
					_update_plant(i, data, sim_delta)
				MonsterData.Behavior.LUNGE:
					_update_lunge(i, data, sim_delta)
		var world: Vector2 = _tamer_pos + _offsets[i]
		_views[i].global_position = Vector3(world.x, 0.0, world.y)
		# Lo sprite guarda dalla parte verso cui il mostro si sta spostando.
		var step_x: float = world.x - _world_positions[i].x
		if absf(step_x) > FACING_MIN_STEP:
			_view_sprites[i].flip_h = (step_x > 0.0) != data.sprite_faces_right
		_animate(i, data, world - _world_positions[i], sim_delta)
		_world_positions[i] = world
		_update_base_attack(i, data, world, sim_delta)
	monster_positions_changed.emit(_world_positions)


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale tilt_changed della camera: gli sprite dei mostri
## restano rivolti alla camera anche quando in Focus si abbassa.
func on_camera_tilt_changed(tilt_degrees: float) -> void:
	_camera_tilt = tilt_degrees
	for sprite: Sprite3D in _view_sprites:
		sprite.rotation.x = deg_to_rad(-tilt_degrees)


# L'inclinazione della camera in questo momento (prima del primo segnale, quella classica).
func _current_tilt() -> float:
	return _camera_tilt if _camera_tilt >= 0.0 else camera_config.tilt_degrees


## Da collegare al segnale focus_changed del sistema Tempo.
func on_focus_changed(active: bool) -> void:
	_focus_active = active
	if not active:
		_launch_timer = 0.0  # la prima della coda parte subito


## Da collegare al segnale technique_confirmed della mira: mette in coda.
func on_technique_confirmed(slot: int, a: Vector2, b: Vector2) -> void:
	var monster: int = _technique_owner[slot]
	if _run_over or _queue_slots.size() >= config.queue_size or _held[monster] == 1 or _cooldown_left[slot] > 0.0:
		return
	# Tratto firma dell'Ondina: ogni tecnica messa in coda dopo una delle sue
	# ricarica un po' di Focus (una volta sola, anche se in coda ce ne sono due).
	var bonus: float = 0.0
	for queued: int in _queue_slots:
		bonus = maxf(bonus, monsters[_technique_owner[queued]].focus_per_later_technique)
	_queue_slots.append(slot)
	_queue_a.append(a)
	_queue_b.append(b)
	_queue_bonus.append(bonus)
	_held[monster] = 1
	_hold_position[monster] = _world_positions[monster]
	technique_queued.emit()
	if bonus > 0.0:
		focus_granted.emit(bonus)
	technique_queue_changed.emit(_queue_slots)


## Da collegare al segnale technique_cast_requested della mira: lancio diretto
## fuori dal Focus. Parte subito, senza coda e senza costo, se la tecnica è
## pronta e il suo mostro non sta aspettando di lanciarne un'altra.
func on_technique_cast_requested(slot: int, a: Vector2, b: Vector2) -> void:
	var monster: int = _technique_owner[slot]
	if _run_over or _focus_active or _held[monster] == 1 or _cooldown_left[slot] > 0.0:
		return
	_hold_position[monster] = _world_positions[monster]
	_launch(slot, a, b, false)


## Da collegare al segnale damaged del domatore. Tratto firma del Golem: chi
## ha un contrattacco risponde con un'onda d'urto attorno a sé, se è pronto.
func on_tamer_damaged(_amount: int) -> void:
	if not _is_set_up or _run_over:
		return
	for i: int in monsters.size():
		var data: MonsterData = monsters[i]
		if data.counter_cooldown <= 0.0 or _counter_timer[i] > 0.0 or _gather_left > 0.0:
			continue
		_counter_timer[i] = data.counter_cooldown
		var origin: Vector2 = _world_positions[i]
		base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, origin, origin, data.counter_radius, AttackInfo.new(data.counter_damage, data.primary_type, false))


## Da collegare al segnale card_applied della progressione: una carta che
## riguarda una tecnica di questa squadra ne cambia un numero.
func on_card_applied(card: CardData) -> void:
	if card.kind != CardData.Kind.TECHNIQUE:
		return
	var slot: int = _technique_sources.find(card.technique)
	if slot == -1:
		return
	var technique: TechniqueData = _techniques[slot]
	if not card.property in technique:
		push_warning("Carta %s: la tecnica non ha un numero che si chiama %s." % [card.display_name, card.property])
		return
	technique.set(card.property, card.apply_to(technique.get(card.property)))


## Da collegare al segnale gather_requested del sistema All-Out: la squadra
## si raccoglie al centro per tanti secondi, poi ognuno torna nella sua zona.
func on_gather_requested(seconds: float) -> void:
	_gather_left = seconds


## Da collegare al segnale run_ended del sistema Run: a run finita non si lancia più.
func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_run_over = true


## Da collegare al segnale unqueue_requested della ruota: toglie l'ultima.
func on_unqueue_requested() -> void:
	if _queue_slots.is_empty():
		return
	var last: int = _queue_slots.size() - 1
	var bonus: float = _queue_bonus[last]
	_held[_technique_owner[_queue_slots[last]]] = 0
	_queue_slots.remove_at(last)
	_queue_a.remove_at(last)
	_queue_b.remove_at(last)
	_queue_bonus.remove_at(last)
	# Prima si riprende il regalo, poi torna il costo: così a Focus pieno il conto torna.
	if bonus > 0.0:
		focus_granted.emit(-bonus)
	technique_unqueued.emit()
	technique_queue_changed.emit(_queue_slots)


## Da collegare al segnale position_changed del domatore.
func on_tamer_position_changed(tamer_position: Vector3) -> void:
	_tamer_pos = Vector2(tamer_position.x, tamer_position.z)


## Da collegare al segnale layout_changed del sistema delle zone.
func on_layout_changed(around_radius: float, field: PackedVector2Array, screen: PackedVector2Array) -> void:
	_around_radius = around_radius
	_field = field
	# L'anello del Perimetro passa a metà tra il bordo del Campo e quello dello schermo.
	_loop.clear()
	for k: int in field.size():
		_loop.append((field[k] + screen[k]) * 0.5)
	_loop_starts.clear()
	_loop_length = 0.0
	for k: int in _loop.size():
		_loop_starts.append(_loop_length)
		_loop_length += _loop[k].distance_to(_loop[(k + 1) % _loop.size()])
	_layout_ready = true
	_needs_placement = true


## Da collegare al segnale threat_updated dell'orda.
func on_threat_updated(has_enemies: bool, nearest_to_tamer: Vector2, side_counts: PackedInt32Array, strongest_on_screen: Vector2, densest_on_screen: Vector2) -> void:
	_has_enemies = has_enemies
	_nearest_enemy = nearest_to_tamer
	_strongest_enemy = strongest_on_screen
	_densest_group = densest_on_screen
	for k: int in 4:
		_side_counts[k] = side_counts[k]


# --- Comportamenti ---------------------------------------------------------

# GUARD: si piazza a guard_distance dal domatore, verso il nemico più vicino.
# Senza nemici tiene la posizione che ha.
func _update_guard(i: int, data: MonsterData, sim_delta: float) -> void:
	var direction: Vector2 = _offsets[i]
	if _has_enemies:
		var to_enemy: Vector2 = _nearest_enemy - _tamer_pos
		if to_enemy.length_squared() > 0.0001:
			direction = to_enemy
	var target: Vector2 = direction.normalized() * data.guard_distance
	_offsets[i] = _offsets[i].move_toward(target, data.move_speed * sim_delta)


# ZIGZAG: va da un lato all'altro del Campo; a ogni arrivo sceglie un'altezza
# a caso sul lato opposto. Gira attorno al cerchio dell'Attorno senza entrarci.
func _update_zigzag(i: int, data: MonsterData, sim_delta: float) -> void:
	var offset: Vector2 = _offsets[i]
	var waypoint: Vector2 = _waypoints[i]
	if offset.distance_to(waypoint) <= ARRIVE_DISTANCE:
		_heading_right[i] = 1 - _heading_right[i]
		waypoint = _random_field_edge_point(_heading_right[i] == 1, data.radius)
		_waypoints[i] = waypoint
	_offsets[i] = _step_around_circle(offset, waypoint, data.move_speed * sim_delta, _around_radius + data.radius)


# Un passo verso la meta senza entrare nel cerchio dell'Attorno: se il cerchio
# è in mezzo ci scivola attorno.
func _step_around_circle(offset: Vector2, waypoint: Vector2, step: float, keep_out: float) -> Vector2:
	var from_center: float = offset.length()
	if from_center < keep_out - 0.01:
		# È dentro il cerchio (ci era entrato per l'All-Out): prima esce dritto.
		var outward: Vector2 = offset / from_center if from_center > 0.001 else Vector2.UP
		return offset + outward * minf(step, keep_out - from_center)
	var next: Vector2 = offset.move_toward(waypoint, step)
	if next.length_squared() < keep_out * keep_out:
		# Il cerchio è in mezzo: il passo viene riportato sul bordo, così scivola.
		next = next.normalized() * keep_out
		if next.distance_to(offset) < step * 0.5:
			# Arrivo quasi dritto contro il cerchio: gira dalla parte della meta.
			var radial: Vector2 = offset.normalized()
			var tangent: Vector2 = Vector2(-radial.y, radial.x)
			if tangent.dot(waypoint - offset) < 0.0:
				tangent = -tangent
			next = (offset + tangent * step).normalized() * keep_out
	return next


# LUNGE: scatta verso il gruppo di nemici più fitto a schermo, restando nel
# Campo; arrivato si ferma per una pausa, poi sceglie di nuovo.
func _update_lunge(i: int, data: MonsterData, sim_delta: float) -> void:
	var keep_out: float = _around_radius + data.radius
	if _offsets[i].distance_to(_waypoints[i]) > ARRIVE_DISTANCE:
		_offsets[i] = _step_around_circle(_offsets[i], _waypoints[i], data.move_speed * sim_delta, keep_out)
		return
	_check_timer[i] -= sim_delta
	if _check_timer[i] > 0.0 or not _densest_group.is_finite():
		return
	_check_timer[i] = data.lunge_pause
	var target: Vector2 = _clamp_to_field(_densest_group - _tamer_pos, data.radius)
	if target.length_squared() < keep_out * keep_out:
		# Il gruppo è addosso al domatore: si ferma sul bordo del cerchio, dal suo lato.
		var side: Vector2 = target if target.length_squared() > 0.0001 else _offsets[i]
		target = side.normalized() * keep_out
	_waypoints[i] = target


# Il punto del Campo più vicino a quello dato, rientrato di inset dai bordi.
func _clamp_to_field(point: Vector2, inset: float) -> Vector2:
	var top: float = _field[0].y + inset
	var bottom: float = _field[3].y - inset
	var z: float = clampf(point.y, top, bottom)
	var along: float = inverse_lerp(_field[0].y, _field[3].y, z)
	var left: float = lerpf(_field[0].x, _field[3].x, along) + inset
	var right: float = lerpf(_field[1].x, _field[2].x, along) - inset
	return Vector2(clampf(point.x, left, right), z)


# PATROL_EDGE: corre lungo l'anello del Perimetro verso il centro del lato con
# più nemici, per la strada più corta. Ricontrolla i lati a intervalli.
func _update_patrol(i: int, data: MonsterData, sim_delta: float) -> void:
	_check_timer[i] -= sim_delta
	if _check_timer[i] <= 0.0:
		_check_timer[i] = data.side_check_interval
		_target_side[i] = _busiest_side(_target_side[i])
	var side: int = _target_side[i]
	var side_length: float = _loop[side].distance_to(_loop[(side + 1) % _loop.size()])
	var target_pos: float = _loop_starts[side] + side_length * 0.5
	var diff: float = fposmod(target_pos - _loop_pos[i] + _loop_length * 0.5, _loop_length) - _loop_length * 0.5
	var step: float = data.move_speed * sim_delta
	_loop_pos[i] = fposmod(_loop_pos[i] + clampf(diff, -step, step), _loop_length)
	# Di norma sta esattamente sull'anello. Se era rimasta ferma per una tecnica
	# e il domatore si è spostato, ci rientra correndo invece di saltarci sopra.
	_offsets[i] = _offsets[i].move_toward(_point_on_loop(_loop_pos[i]), step * 3.0 + 0.001)


# ORBIT: gira in tondo attorno al domatore, alla sua distanza e alla sua velocità.
func _update_orbit(i: int, data: MonsterData, sim_delta: float) -> void:
	_orbit_angle[i] = fposmod(_orbit_angle[i] + data.move_speed / data.orbit_radius * sim_delta, TAU)
	var target: Vector2 = Vector2.from_angle(_orbit_angle[i]) * data.orbit_radius
	# Di norma sta esattamente sul giro; se era ferma per una tecnica ci rientra correndo.
	_offsets[i] = _offsets[i].move_toward(target, data.move_speed * sim_delta * 3.0 + 0.001)


# PLANT: sta ferma in un punto del Perimetro. A intervalli sceglie il lato con
# più nemici e va a piantarsi in un punto a caso di quel lato.
func _update_plant(i: int, data: MonsterData, sim_delta: float) -> void:
	_check_timer[i] -= sim_delta
	if _check_timer[i] <= 0.0:
		_check_timer[i] = data.replant_interval
		var side: int = _busiest_side(_target_side[i])
		_target_side[i] = side
		var side_length: float = _loop[side].distance_to(_loop[(side + 1) % _loop.size()])
		_loop_pos[i] = _loop_starts[side] + side_length * randf_range(PLANT_SIDE_MARGIN, 1.0 - PLANT_SIDE_MARGIN)
	_offsets[i] = _offsets[i].move_toward(_point_on_loop(_loop_pos[i]), data.move_speed * sim_delta)


# Attacco base automatico: quando il tempo di ricarica è finito e c'è un
# bersaglio, il mostro attacca nel modo scritto nei suoi dati.
func _update_base_attack(i: int, data: MonsterData, origin: Vector2, sim_delta: float) -> void:
	_counter_timer[i] = maxf(_counter_timer[i] - sim_delta, 0.0)
	_attack_timer[i] -= sim_delta
	if _attack_timer[i] > 0.0 or horde == null:
		return
	var fired: bool = false
	var aim: Vector2 = Vector2.ZERO  # verso dove scatta lo sprite (zero = salta sul posto)
	match data.base_attack_kind:
		MonsterData.BaseAttack.GROUND_SLAM:
			# Colpo a terra: parte se c'è almeno un nemico dentro il raggio.
			if horde.nearest_enemy_position(origin, data.base_attack_range).is_finite():
				base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, origin, origin, data.base_attack_range, _base_attack(data))
				fired = true
		MonsterData.BaseAttack.CONE:
			var cone_target: Vector2 = horde.nearest_enemy_position(origin, data.base_attack_range)
			if cone_target.is_finite():
				var far: Vector2 = origin + _direction_to(origin, cone_target) * data.base_attack_range
				base_area_attack_fired.emit(TechniqueData.Shape.CONE, origin, far, data.base_attack_angle_degrees, _base_attack(data))
				fired = true
				aim = cone_target - origin
		MonsterData.BaseAttack.JET:
			# Getto: una linea dritta verso il nemico più vicino, colpisce tutti quelli che tocca.
			var jet_target: Vector2 = horde.nearest_enemy_position(origin, data.base_attack_range)
			if jet_target.is_finite():
				var jet_end: Vector2 = origin + _direction_to(origin, jet_target) * data.base_attack_range
				base_area_attack_fired.emit(TechniqueData.Shape.LINE, origin, jet_end, data.base_attack_width, _base_attack(data))
				fired = true
				aim = jet_target - origin
		MonsterData.BaseAttack.ROOT:
			# Radice: spunta sotto il nemico più vicino e rallenta chi tocca.
			var root_target: Vector2 = horde.nearest_enemy_position(origin, data.base_attack_range)
			if root_target.is_finite():
				base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, root_target, root_target, data.base_attack_radius, _base_attack(data))
				fired = true
				aim = root_target - origin
		MonsterData.BaseAttack.HOMING:
			if _strongest_enemy.is_finite():
				base_attack_fired.emit(origin, _direction_to(origin, _strongest_enemy), data.base_damage, data.primary_type, true, data.base_attack_range, 0, 0.0)
				fired = true
				aim = _strongest_enemy - origin
		MonsterData.BaseAttack.BOUNCING:
			var bounce_target: Vector2 = horde.nearest_enemy_position(origin, projectile_config.attack_range)
			if bounce_target.is_finite():
				base_attack_fired.emit(origin, _direction_to(origin, bounce_target), data.base_damage, data.primary_type, false, projectile_config.attack_range, data.base_attack_bounces, data.base_attack_range)
				fired = true
				aim = bounce_target - origin
		_:
			var target: Vector2 = horde.nearest_enemy_position(origin, projectile_config.attack_range)
			if target.is_finite():
				base_attack_fired.emit(origin, _direction_to(origin, target), data.base_damage, data.primary_type, false, projectile_config.attack_range, 0, 0.0)
				fired = true
				aim = target - origin
	_attack_timer[i] = data.base_attack_interval if fired else RETRY_INTERVAL
	if fired and anim_config != null:
		_start_attack_pose(i, data, aim)


# Il colpo di un attacco base ad area: non manda mai a terra, e rallenta se
# i dati del mostro lo dicono.
func _base_attack(data: MonsterData) -> AttackInfo:
	var attack: AttackInfo = AttackInfo.new(data.base_damage, data.primary_type, false)
	attack.slow_fraction = data.base_slow_fraction
	attack.slow_seconds = data.base_slow_seconds
	attack.vfx = data.base_attack_vfx
	attack.vfx_sheet = data.base_attack_vfx_sheet
	return attack


func _direction_to(from: Vector2, to: Vector2) -> Vector2:
	var direction: Vector2 = to - from
	return direction.normalized() if direction.length_squared() > 0.000001 else Vector2.UP


# Le ricariche scorrono con il tempo di gioco: in Focus rallentano anche loro.
func _update_cooldowns(sim_delta: float) -> void:
	var changed: bool = false
	for k: int in _cooldown_left.size():
		if _cooldown_left[k] > 0.0:
			_cooldown_left[k] = maxf(_cooldown_left[k] - sim_delta, 0.0)
			changed = true
	if changed:
		technique_cooldowns_changed.emit(_cooldown_left)


# A Focus chiuso la coda si svuota: la prima parte subito, le altre a intervalli.
func _update_queue(sim_delta: float) -> void:
	# A gioco fermo (cut-in, level-up) la coda aspetta.
	if _focus_active or _queue_slots.is_empty() or sim_delta <= 0.0:
		return
	_launch_timer -= sim_delta
	if _launch_timer > 0.0:
		return
	_launch_timer = config.launch_interval
	var slot: int = _queue_slots[0]
	var a: Vector2 = _queue_a[0]
	var b: Vector2 = _queue_b[0]
	_queue_slots.remove_at(0)
	_queue_a.remove_at(0)
	_queue_b.remove_at(0)
	_queue_bonus.remove_at(0)
	technique_queue_changed.emit(_queue_slots)
	_launch(slot, a, b, true)


# Lancia una tecnica dal punto in cui il suo mostro è fermo (_hold_position):
# parte la ricarica e il combattimento ne applica l'effetto.
func _launch(slot: int, a: Vector2, b: Vector2, from_queue: bool) -> void:
	var monster: int = _technique_owner[slot]
	var technique: TechniqueData = _techniques[slot]
	if technique.effect == TechniqueData.Effect.DASH:
		# Resta "tenuto" ancora un attimo: il tempo di percorrere la linea.
		_held[monster] = 1
		_dashing[monster] = 1
		_dash_target[monster] = b
		_dash_speed[monster] = technique.dash_speed
	else:
		_held[monster] = 0
	_start_cooldown(slot)
	if anim_config != null:
		# Scatta verso dove ha mirato; le tecniche senza mira lo fanno saltare sul posto.
		var aimed: Vector2 = (b if technique.shape != TechniqueData.Shape.CIRCLE else a) - _hold_position[monster]
		_start_attack_pose(monster, monsters[monster], aimed if technique.effect != TechniqueData.Effect.DASH else Vector2.ZERO)
	technique_launched.emit(slot, technique, _hold_position[monster], a, b, from_queue)


# Fa partire la ricarica di una tecnica appena lanciata.
func _start_cooldown(slot: int) -> void:
	_cooldown_left[slot] = _techniques[slot].cooldown
	technique_cooldowns_changed.emit(_cooldown_left)


# --- Aiuti -----------------------------------------------------------------

func _place_all() -> void:
	for i: int in monsters.size():
		var data: MonsterData = monsters[i]
		match data.behavior:
			MonsterData.Behavior.GUARD:
				_offsets[i] = Vector2(0.0, -data.guard_distance)
			MonsterData.Behavior.ZIGZAG:
				_heading_right[i] = 1
				_offsets[i] = _random_field_edge_point(false, data.radius)
				_waypoints[i] = _random_field_edge_point(true, data.radius)
			MonsterData.Behavior.PATROL_EDGE:
				_target_side[i] = 0
				_check_timer[i] = 0.0
				_loop_pos[i] = _loop_starts[0] + _loop[0].distance_to(_loop[1]) * 0.5
				_offsets[i] = _point_on_loop(_loop_pos[i])
			MonsterData.Behavior.ORBIT:
				_orbit_angle[i] = 0.0
				_offsets[i] = Vector2.from_angle(0.0) * data.orbit_radius
			MonsterData.Behavior.LUNGE:
				_check_timer[i] = 0.0
				_offsets[i] = _clamp_to_field(Vector2(0.0, -(_around_radius + data.radius + 1.0)), data.radius)
				_waypoints[i] = _offsets[i]
			MonsterData.Behavior.PLANT:
				# Timer a zero: al primo frame sceglie subito dove piantarsi.
				_target_side[i] = 0
				_check_timer[i] = 0.0
				_loop_pos[i] = _loop_starts[0] + _loop[0].distance_to(_loop[1]) * 0.5
				_offsets[i] = _point_on_loop(_loop_pos[i])


# Un punto a un'altezza a caso sul lato sinistro o destro del Campo,
# rientrato quanto basta perché il mostro resti dentro.
func _random_field_edge_point(right_side: bool, inset: float) -> Vector2:
	var top: Vector2 = _field[1] if right_side else _field[0]
	var bottom: Vector2 = _field[2] if right_side else _field[3]
	var point: Vector2 = top.lerp(bottom, randf())
	point.x += -inset if right_side else inset
	return point


# Lati: 0 = alto, 1 = destra, 2 = basso, 3 = sinistra. A parità resta dov'è.
func _busiest_side(current: int) -> int:
	var best: int = current
	for k: int in 4:
		if _side_counts[k] > _side_counts[best]:
			best = k
	return best


func _point_on_loop(distance: float) -> Vector2:
	var n: int = _loop.size()
	for k: int in range(n - 1, -1, -1):
		if distance >= _loop_starts[k]:
			var a: Vector2 = _loop[k]
			var b: Vector2 = _loop[(k + 1) % n]
			return a.move_toward(b, distance - _loop_starts[k])
	return _loop[0]


# Fa partire la posa d'attacco di un mostro: si gonfia e scatta verso "aim"
# (un vettore dal mostro al bersaglio); con aim nullo salta sul posto.
func _start_attack_pose(i: int, data: MonsterData, aim: Vector2) -> void:
	_pop_left[i] = anim_config.attack_pop_seconds
	if aim.length_squared() < 0.0001:
		_lunge_dir[i] = Vector2.ZERO
		return
	_lunge_dir[i] = aim.normalized()
	# Guarda il bersaglio mentre colpisce.
	if data.sprite != null and absf(aim.x) > FACING_MIN_STEP:
		_view_sprites[i].flip_h = (aim.x > 0.0) != data.sprite_faces_right


# Muove lo sprite di un mostro. Da fermo respira e dondola; in corsa saltella
# piegato in avanti e si schiaccia quando tocca terra; quando attacca si
# gonfia e scatta verso il bersaglio (o salta sul posto); fermo in attesa di
# lanciare una tecnica si accuccia e trema. step = strada fatta in questo
# frame (unità, x = X e y = Z del mondo).
func _animate(i: int, data: MonsterData, step: Vector2, sim_delta: float) -> void:
	if anim_config == null or data.sprite == null or sim_delta <= 0.0:
		return
	var moved: float = step.length()
	var moving: bool = moved / sim_delta > anim_config.move_min_speed
	_move_blend[i] = move_toward(_move_blend[i], 1.0 if moving else 0.0, sim_delta / anim_config.move_blend_seconds)
	var blend: float = _move_blend[i]
	if blend <= 0.0 or data.floats:
		_hop_phase[i] = 0.0
	else:
		var phase: float = _hop_phase[i] + moved / anim_config.hop_length
		if phase >= 1.0 and blend > 0.5:
			monster_stepped.emit(_world_positions[i] + step)
		_hop_phase[i] = fposmod(phase, 1.0)
	_breath_time[i] = fposmod(_breath_time[i] + sim_delta / anim_config.breath_seconds, 1.0)
	_pop_left[i] = maxf(_pop_left[i] - sim_delta, 0.0)
	var breath: float = sin(TAU * _breath_time[i]) * anim_config.breath_amount * (1.0 - blend)
	var hop: float = sin(PI * _hop_phase[i]) * blend
	# Appena toccato terra (inizio e fine del saltello) si schiaccia un attimo.
	var landing: float = maxf(0.0, 1.0 - minf(_hop_phase[i], 1.0 - _hop_phase[i]) * 8.0) * blend * anim_config.landing_squash
	var pop: float = 0.0
	var strike: float = 0.0
	if _pop_left[i] > 0.0:
		var left_share: float = _pop_left[i] / anim_config.attack_pop_seconds
		pop = sin(PI * left_share) * anim_config.attack_pop_amount
		# Scatto veloce in avanti, ritorno lento.
		var done: float = 1.0 - left_share
		strike = sin(done / STRIKE_PEAK * PI * 0.5) if done < STRIKE_PEAK else cos((done - STRIKE_PEAK) / (1.0 - STRIKE_PEAK) * PI * 0.5)
	# In attesa di lanciare: accucciato, con un tremito.
	var charge: float = 1.0 if _held[i] == 1 and _dashing[i] == 0 else 0.0
	var shake: float = sin(TAU * _breath_time[i] * CHARGE_SHAKES) * anim_config.charge_shake * charge
	var sprite: Sprite3D = _view_sprites[i]
	# I piedi restano a terra: lo sprite si allunga e si stringe attorno ai piedi.
	var tall: float = 1.0 + breath + hop * anim_config.hop_stretch + pop - landing - anim_config.charge_squash * charge
	var wide: float = 1.0 - breath * 0.5 - hop * anim_config.hop_stretch * 0.5 + pop + landing * 0.6 + anim_config.charge_squash * 0.5 * charge
	sprite.scale = Vector3(wide, tall, 1.0)
	var lunge: Vector2 = _lunge_dir[i] * strike * anim_config.lunge_distance
	var jump: float = strike * anim_config.attack_jump_height if _lunge_dir[i] == Vector2.ZERO else 0.0
	# Le misure dello sprite sono in "raggi del mostro": la vista è già ingrandita.
	# Chi fluttua non saltella: sta sospeso e sale e scende piano, anche da fermo.
	var hover: float = 0.0
	if data.floats:
		_bob_time[i] = fposmod(_bob_time[i] + sim_delta / anim_config.float_bob_seconds, 1.0)
		hover = (anim_config.float_height + sin(TAU * _bob_time[i]) * anim_config.float_bob) * data.sprite_size
	sprite.position = Vector3(lunge.x + shake, hop * anim_config.hop_height * data.sprite_size + jump + hover, lunge.y) / data.radius
	# Piegato verso dove corre o colpisce; da fermo dondola appena.
	var run_side: float = signf(step.x) if moving and absf(step.x) > FACING_MIN_STEP else 0.0
	var target_lean: float = run_side * anim_config.run_lean * blend
	_lean[i] = move_toward(_lean[i], target_lean, sim_delta / anim_config.move_blend_seconds * anim_config.run_lean)
	var lean: float = _lean[i] + signf(_lunge_dir[i].x) * strike * anim_config.attack_lean \
			+ cos(TAU * _breath_time[i]) * anim_config.idle_sway * (1.0 - blend) * (1.0 - charge)
	sprite.rotation = Vector3(deg_to_rad(-_current_tilt()), 0.0, -atan(lean))


# Sprite del mostro (o, se manca, sfera del colore del primo tipo), anello del
# secondo tipo e alone bianco a terra, che lo distingue dall'orda.
func _build_view(data: MonsterData) -> Node3D:
	var view: Node3D = monster_scene.instantiate()
	view.name = data.display_name
	view.scale = Vector3.ONE * data.radius
	var ring: MeshInstance3D = view.get_node("Ring") as MeshInstance3D
	var ring_material: StandardMaterial3D = StandardMaterial3D.new()
	ring_material.albedo_color = data.secondary_type.color
	ring.material_override = ring_material
	var body: MeshInstance3D = view.get_node("Body") as MeshInstance3D
	if data.sprite != null:
		# Il riquadro guarda la camera fissa con la sua stessa inclinazione e
		# appoggia i piedi a terra; l'anello scende a terra attorno ai piedi.
		var sprite: Sprite3D = view.get_node("Sprite") as Sprite3D
		sprite.texture = data.sprite
		sprite.offset = Vector2(0.0, data.sprite.get_height() * 0.5)
		sprite.pixel_size = data.sprite_size / data.sprite.get_height() / data.radius
		sprite.rotation_degrees = Vector3(-_current_tilt(), 0.0, 0.0)
		sprite.visible = true
		body.visible = false
		ring.position.y = RING_GROUND_HEIGHT
	else:
		var body_material: StandardMaterial3D = StandardMaterial3D.new()
		body_material.albedo_color = data.primary_type.color
		body.material_override = body_material
	add_child(view)
	return view
