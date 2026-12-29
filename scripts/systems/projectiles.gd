class_name Projectiles
extends Node3D
## Sistema Proiettili: un pool di proiettili creati all'avvio e riusati.
## Come l'orda, sono righe di dati in array disegnate da un solo MultiMesh:
## nessun nodo viene creato o distrutto quando un mostro spara.
## I proiettili attivi occupano i primi posti degli array (da 0 a _active).

signal active_count_changed(active: int, pool_size: int)

## Numeri per proiettile nel buffer del MultiMesh: 12 di posizione/forma + 4 di dato extra.
const STRIDE: int = 16
## Un colpo che insegue comincia a cercare il contatto a questa distanza dal bersaglio.
const HOMING_HIT_DISTANCE: float = 1.0
## Dopo un rimbalzo il colpo ignora i nemici per questo tratto, così non
## ricolpisce quello da cui è appena rimbalzato; e cerca il prossimo più
## lontano di così.
const BOUNCE_CLEARANCE: float = 0.7

@export var config: ProjectileConfig
@export var camera_config: CameraConfig
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData
## L'orda a cui chiedere se un proiettile ha toccato un nemico.
@export var horde: Horde
## La forma della mappa: rocce e bordo fermano i proiettili, l'acqua no (vuoto = non li
## ferma niente).
@export var map_shape: MapShape

@onready var _sprites: MultiMeshInstance3D = %Sprites

var _pos: PackedVector2Array = PackedVector2Array()  # x = X del mondo, y = Z del mondo
var _dir: PackedVector2Array = PackedVector2Array()
var _range_left: PackedFloat32Array = PackedFloat32Array()
# Il colpo di ogni proiettile: danno, elemento, chi l'ha sparato, stati.
var _attack: Array[AttackInfo] = []
var _homing: PackedByteArray = PackedByteArray()  # 1 = insegue il bersaglio
var _bounces_left: PackedInt32Array = PackedInt32Array()
var _bounce_range: PackedFloat32Array = PackedFloat32Array()
var _blind_left: PackedFloat32Array = PackedFloat32Array()  # strada da fare prima di poter colpire
var _row: PackedInt32Array = PackedInt32Array()  # riga della scala di colori del suo elemento
# Il bersaglio dei colpi che inseguono: il nemico con più HP a schermo.
var _has_target: bool = false
var _target: Vector2 = Vector2.ZERO
var _active: int = 0

var _multimesh: MultiMesh
var _buffer: PackedFloat32Array = PackedFloat32Array()
var _up: Vector3 = Vector3.UP  # il "su" degli sprite, inclinato come la camera
var _right: Vector3 = Vector3.RIGHT  # la "destra" degli sprite, girata come la camera
# Inclinazione e rotazione della camera (la rotazione solo nel Focus e nella
# raffica): gli sprite le seguono.
var _view_tilt: float = 0.0
var _view_turn: float = 0.0

var _anim_time: float = 0.0  # secondi di gioco passati, per far tremolare la coda
var _sim_speed: float = 1.0


func _ready() -> void:
	_pos.resize(config.pool_size)
	_dir.resize(config.pool_size)
	_range_left.resize(config.pool_size)
	_attack.resize(config.pool_size)
	_homing.resize(config.pool_size)
	_bounces_left.resize(config.pool_size)
	_bounce_range.resize(config.pool_size)
	_blind_left.resize(config.pool_size)
	_row.resize(config.pool_size)
	_buffer.resize(config.pool_size * STRIDE)
	# Sprite rivolti alla camera: stessa inclinazione e rotazione, nessun billboard.
	_view_tilt = camera_config.tilt_degrees
	_set_view()
	_multimesh = _sprites.multimesh
	_multimesh.instance_count = 0
	_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_multimesh.use_colors = false
	_multimesh.use_custom_data = true
	(_multimesh.mesh as PrimitiveMesh).material = config.sheet.material(config.ramps, config.brightness)
	_multimesh.instance_count = config.pool_size
	_multimesh.visible_instance_count = 0
	_multimesh.custom_aabb = AABB(Vector3(-1000.0, -10.0, -1000.0), Vector3(2000.0, 20.0, 2000.0))
	active_count_changed.emit(_active, config.pool_size)


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	var before: int = _active
	# Passi corti: un proiettile veloce non deve scavalcare un nemico.
	var max_step: float = config.radius * 2.0
	var i: int = 0
	while i < _active:
		var move: float = minf(config.speed * sim_delta, _range_left[i])
		# Chi insegue gira verso il bersaglio e passa sopra gli altri nemici:
		# controlla i colpi solo quando gli è arrivato vicino.
		var can_hit: bool = true
		if _homing[i] == 1 and _has_target:
			var to_target: Vector2 = _target - _pos[i]
			var distance: float = to_target.length()
			if distance > 0.001:
				_dir[i] = to_target / distance
			can_hit = distance <= move + HOMING_HIT_DISTANCE
		# Passo M33b, Calamita: vicino a un nemico-magnete curva su di lui.
		if not _magnet_pos.is_empty() and _steer_to_magnet(i, sim_delta):
			can_hit = true
		if _blind_left[i] > 0.0:
			_blind_left[i] -= move
			can_hit = false
		var steps: int = maxi(ceili(move / max_step), 1)
		var step: Vector2 = _dir[i] * (move / steps)
		var hit: bool = false
		var blocked: bool = false
		for s: int in steps:
			var next: Vector2 = _pos[i] + step
			# Roccia e bordo lo fermano anche quando non può colpire, e senza rimbalzo.
			if map_shape != null:
				var end: Vector2 = map_shape.shot_end(_pos[i], next)
				if end != next:
					_pos[i] = end
					blocked = true
					break
			_pos[i] = next
			if can_hit and horde != null and horde.hit_first_enemy(_pos[i], config.radius, _attack[i]):
				hit = true
				break
		_range_left[i] -= move
		if hit and _bounces_left[i] > 0:
			# Rimbalzo: riparte verso il nemico più vicino che non sia quello appena colpito,
			# di preferenza uno che da qui può raggiungere.
			var next_target: Vector2 = horde.nearest_enemy_position(_pos[i], _bounce_range[i], BOUNCE_CLEARANCE, null, false, _pos[i])
			if next_target.is_finite():
				_bounces_left[i] -= 1
				_dir[i] = (next_target - _pos[i]).normalized()
				_range_left[i] = _bounce_range[i] + BOUNCE_CLEARANCE
				_blind_left[i] = BOUNCE_CLEARANCE
				hit = false
		if hit or blocked or _range_left[i] <= 0.0:
			_release(i)  # al posto i arriva un altro proiettile: non si avanza
		else:
			i += 1
	_anim_time += sim_delta
	_write_sprites()
	_multimesh.visible_instance_count = _active
	if _active > 0:
		_multimesh.buffer = _buffer
	if _active != before:
		active_count_changed.emit(_active, config.pool_size)


## Da collegare al segnale base_attack_fired della squadra.
## Il colpo (attack) lo riceve l'orda quando il proiettile tocca un nemico:
## così sa chi l'ha sparato. I rimbalzi usano lo stesso colpo.
func on_base_attack_fired(origin: Vector2, direction: Vector2, attack: AttackInfo, homing: bool, max_range: float, bounces: int, bounce_range: float) -> void:
	if _active >= config.pool_size:
		return  # pool esaurito: il colpo si perde, non si crea niente di nuovo
	var i: int = _active
	_active += 1
	_pos[i] = origin
	_dir[i] = direction
	_range_left[i] = max_range
	_homing[i] = 1 if homing else 0
	_bounces_left[i] = bounces
	_bounce_range[i] = bounce_range
	_blind_left[i] = 0.0
	_attack[i] = attack
	_row[i] = config.ramps.row_of(attack.attack_type.color if attack.attack_type != null else Color.WHITE)
	active_count_changed.emit(_active, config.pool_size)


## Da collegare al segnale threat_updated dell'orda: da qui arriva il bersaglio
## dei colpi che inseguono.
func on_threat_updated(_has_enemies: bool, _nearest_to_tamer: Vector2, _side_counts: PackedInt32Array, strongest_on_screen: Vector2, _densest_on_screen: Vector2) -> void:
	_has_target = strongest_on_screen.is_finite()
	if _has_target:
		_target = strongest_on_screen


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


# Scrive nel buffer lo sprite di ogni proiettile attivo: sta davanti alla
# camera, girato verso dove vola, e la coda tremola col tempo di gioco.
func _write_sprites() -> void:
	var sheet: VfxSheet = config.sheet
	var unit: float = config.sprite_scale / sheet.pixels_per_unit
	var wide: float = sheet.frame_size.x * unit
	var tall: float = sheet.frame_size.y * unit
	# Di quanto il centro dello sprite sta dietro la testa del proiettile.
	var back: float = (sheet.frame_size.x * 0.5 - sheet.origin.x) * unit
	var frame: float = floorf(_anim_time * sheet.fps)
	for i: int in _active:
		# La direzione a terra, vista sul piano dello sprite.
		var ground: Vector3 = Vector3(_dir[i].x, 0.0, _dir[i].y)
		var floor_y: float = 0.0
		if terrain != null:
			# Vola alla stessa altezza dal terreno: sale e scende col pendio.
			floor_y = terrain.height_at(_pos[i])
			ground.y = (terrain.height_at(_pos[i] + _dir[i] * 0.5) - floor_y) * 2.0
		var seen: Vector2 = Vector2(ground.dot(_right), ground.dot(_up))
		seen = seen.normalized() if seen.length_squared() > 0.000001 else Vector2.RIGHT
		var x_axis: Vector3 = _right * seen.x + _up * seen.y
		var y_axis: Vector3 = _right * -seen.y + _up * seen.x
		var center: Vector3 = Vector3(_pos[i].x, config.flight_height + floor_y, _pos[i].y) + x_axis * back
		var b: int = i * STRIDE
		_buffer[b] = x_axis.x * wide
		_buffer[b + 1] = y_axis.x * tall
		_buffer[b + 2] = 0.0
		_buffer[b + 3] = center.x
		_buffer[b + 4] = x_axis.y * wide
		_buffer[b + 5] = y_axis.y * tall
		_buffer[b + 6] = 0.0
		_buffer[b + 7] = center.y
		_buffer[b + 8] = x_axis.z * wide
		_buffer[b + 9] = y_axis.z * tall
		_buffer[b + 10] = 1.0
		_buffer[b + 11] = center.z
		# Ognuno parte da un fotogramma diverso, per non tremolare all'unisono.
		_buffer[b + 12] = fposmod(frame + i * 3.0, sheet.frame_count)
		_buffer[b + 13] = float(_row[i])
		_buffer[b + 14] = 1.0
		_buffer[b + 15] = 0.0


# Rimette il proiettile i nel pool: l'ultimo attivo prende il suo posto.
func _release(i: int) -> void:
	_active -= 1
	if i == _active:
		_attack[i] = null
		return
	_pos[i] = _pos[_active]
	_dir[i] = _dir[_active]
	_range_left[i] = _range_left[_active]
	_attack[i] = _attack[_active]
	_homing[i] = _homing[_active]
	_bounces_left[i] = _bounces_left[_active]
	_bounce_range[i] = _bounce_range[_active]
	_blind_left[i] = _blind_left[_active]
	_row[i] = _row[_active]


## Da collegare al segnale tilt_changed della camera: gli sprite restano
## rivolti alla camera anche quando in Focus si abbassa.
func on_camera_tilt_changed(tilt_degrees: float) -> void:
	_view_tilt = tilt_degrees
	_set_view()

## Da collegare al segnale turn_changed della camera: nel Focus e nella raffica
## la camera gira a destra o sinistra, e gli sprite con lei.
func on_camera_turn_changed(turn_degrees: float) -> void:
	_view_turn = turn_degrees
	_set_view()


func _set_view() -> void:
	var view: Basis = CameraConfig.sprite_basis(_view_tilt, _view_turn)
	_right = view.x
	_up = view.y


# --- Passo M33b: Calamita ---------------------------------------------------------

# I nemici-magnete di adesso (dall'orda): dove sono, entro che raggio
# attirano, quanti gradi al secondo di gioco fanno girare al massimo.
var _magnet_pos: PackedVector2Array = PackedVector2Array()
var _magnet_radius: PackedFloat32Array = PackedFloat32Array()
var _magnet_turn: PackedFloat32Array = PackedFloat32Array()


## Da collegare al segnale magnets_changed dell'orda (Calamita, Fulmine +
## Metallo): i proiettili dei mostri che passano vicino a un magnete curvano
## su di lui.
func on_magnets_changed(positions: PackedVector2Array, radii: PackedFloat32Array, turn_degrees: PackedFloat32Array) -> void:
	_magnet_pos = positions
	_magnet_radius = radii
	_magnet_turn = turn_degrees


# Il proiettile i, se è entro il raggio di un magnete (il più vicino), gira
# verso di lui di quanto può in sim_delta secondi di gioco. Risponde se c'era
# un magnete (allora il proiettile può colpire, anche se insegue).
func _steer_to_magnet(i: int, sim_delta: float) -> bool:
	var best: int = -1
	var best_sq: float = INF
	for k: int in _magnet_pos.size():
		var dist_sq: float = _pos[i].distance_squared_to(_magnet_pos[k])
		if dist_sq <= _magnet_radius[k] * _magnet_radius[k] and dist_sq < best_sq:
			best = k
			best_sq = dist_sq
	if best == -1:
		return false
	var to_magnet: Vector2 = _magnet_pos[best] - _pos[i]
	if to_magnet.length_squared() > 0.000001:
		var turn: float = _dir[i].angle_to(to_magnet)
		var most: float = deg_to_rad(_magnet_turn[best]) * sim_delta
		_dir[i] = _dir[i].rotated(clampf(turn, -most, most)).normalized()
	return true


## Da collegare al segnale staged_changed di ZonesEntrance: nelle scene del boss il gioco è fermo e quello che
## era in aria resterebbe appeso davanti alla telecamera.
func on_staged_changed(active: bool) -> void:
	visible = not active
