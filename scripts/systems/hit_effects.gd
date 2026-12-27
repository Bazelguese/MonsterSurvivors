class_name HitEffects
extends Node3D
## Sistema Numeri del danno: il numero salta fuori dove un nemico o il domatore
## prende un colpo, sale e poi i suoi pixel cadono via. Solo disegno: non
## cambia il gioco. (La stella dell'impatto la disegna AttackEffects.)
## Le cifre sono pixel art del forno (tools/vfx_bake.py), colorate con la scala
## dell'elemento del colpo. I numeri stanno in un pool creato all'avvio e
## riusato a giro; tutte le cifre sono disegnate da un solo MultiMesh.

## Numeri per cifra nel buffer del MultiMesh: 12 di posizione/forma + 4 di dato extra.
const STRIDE: int = 16
## Cifre al massimo per numero: oltre, si mostra 9999.
const MAX_DIGITS: int = 4

@export var config: HitEffectsConfig
@export var camera_config: CameraConfig
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData

@onready var _sprites: MultiMeshInstance3D = %Digits

# Un numero per posto, usati a giro.
var _life: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco che restano (0 = libero)
var _origin: PackedVector3Array = PackedVector3Array()
var _scale: PackedFloat32Array = PackedFloat32Array()
var _row: PackedInt32Array = PackedInt32Array()  # riga della scala di colori
var _digits: PackedInt32Array = PackedInt32Array()  # le cifre di ogni numero, MAX_DIGITS per posto
var _digit_count: PackedInt32Array = PackedInt32Array()
var _next: int = 0
var _numbers_this_frame: int = 0

var _multimesh: MultiMesh
var _buffer: PackedFloat32Array = PackedFloat32Array()
var _up: Vector3 = Vector3.UP
var _right: Vector3 = Vector3.RIGHT
var _toward: Vector3 = Vector3.BACK  # verso la camera
# Inclinazione e rotazione della camera (la rotazione solo nel Focus e nella
# raffica): gli sprite le seguono.
var _view_tilt: float = 0.0
var _view_turn: float = 0.0

var _sim_speed: float = 1.0
var _tamer_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	var pool: int = config.number_pool_size
	_life.resize(pool)
	_origin.resize(pool)
	_scale.resize(pool)
	_row.resize(pool)
	_digit_count.resize(pool)
	_digits.resize(pool * MAX_DIGITS)
	_buffer.resize(pool * MAX_DIGITS * STRIDE)
	# Cifre rivolte alla camera: stessa inclinazione e rotazione, nessun billboard.
	_view_tilt = camera_config.tilt_degrees
	_set_view()
	_multimesh = _sprites.multimesh
	_multimesh.instance_count = 0
	_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_multimesh.use_custom_data = true
	(_multimesh.mesh as PrimitiveMesh).material = config.digits.material(config.ramps, 0.0, true)
	_multimesh.instance_count = pool * MAX_DIGITS
	_multimesh.visible_instance_count = 0
	_multimesh.custom_aabb = AABB(Vector3(-1000.0, -10.0, -1000.0), Vector3(2000.0, 20.0, 2000.0))


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	_numbers_this_frame = 0
	var sheet: VfxSheet = config.digits
	var unit: float = 1.0 / sheet.pixels_per_unit
	var shown: int = 0
	for k: int in config.number_pool_size:
		if _life[k] <= 0.0:
			continue
		_life[k] -= sim_delta
		if _life[k] <= 0.0:
			continue
		var done: float = 1.0 - _life[k] / config.number_seconds  # da 0 (appena nato) a 1
		var pop: float = maxf(1.0 - done / config.number_pop_fraction, 0.0) * config.number_pop
		var keep: float = clampf((1.0 - done) / config.number_fade_fraction, 0.0, 1.0)
		var size: float = _scale[k] * (1.0 + pop)
		var wide: float = sheet.frame_size.x * unit * size
		var tall: float = sheet.frame_size.y * unit * size
		var advance: float = config.digit_advance * unit * size
		# Il punto d'appoggio della cifra è in basso al centro: il riquadro sta sopra.
		var lift: float = (sheet.origin.y - sheet.frame_size.y * 0.5) * unit * size
		# Sale a scatti di un pixel, come il resto della pixel art.
		var rise: float = snappedf(config.number_rise * done, unit)
		var count: int = _digit_count[k]
		for d: int in count:
			var across: float = (d - (count - 1) * 0.5) * advance
			var center: Vector3 = _origin[k] + _right * across + _up * (rise + lift)
			var b: int = shown * STRIDE
			_buffer[b] = _right.x * wide
			_buffer[b + 1] = _up.x * tall
			_buffer[b + 2] = _toward.x
			_buffer[b + 3] = center.x
			_buffer[b + 4] = _right.y * wide
			_buffer[b + 5] = _up.y * tall
			_buffer[b + 6] = _toward.y
			_buffer[b + 7] = center.y
			_buffer[b + 8] = _right.z * wide
			_buffer[b + 9] = _up.z * tall
			_buffer[b + 10] = _toward.z
			_buffer[b + 11] = center.z
			_buffer[b + 12] = float(_digits[k * MAX_DIGITS + d])
			_buffer[b + 13] = float(_row[k])
			_buffer[b + 14] = keep
			_buffer[b + 15] = 0.0
			shown += 1
	_multimesh.visible_instance_count = shown
	if shown > 0:
		_multimesh.buffer = _buffer


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale position_changed del domatore.
func on_tamer_position_changed(tamer_position: Vector3) -> void:
	_tamer_pos = Vector2(tamer_position.x, tamer_position.z)


## Da collegare al segnale enemies_hit dell'orda: il numero del danno su ogni
## nemico colpito, del colore dell'elemento del colpo.
func on_enemies_hit(positions: PackedVector2Array, amounts: PackedFloat32Array, colors: PackedColorArray, weak: PackedByteArray) -> void:
	for k: int in positions.size():
		_show_number(positions[k], amounts[k], colors[k], config.weak_scale if weak[k] == 1 else 1.0)


## Da collegare al segnale damaged del domatore.
func on_tamer_damaged(amount: int) -> void:
	_show_number(_tamer_pos, float(amount), config.tamer_color, config.weak_scale)


# Fa comparire il numero di un colpo sopra un punto (x = X, y = Z del mondo).
func _show_number(point: Vector2, amount: float, color: Color, size: float) -> void:
	if config.number_pool_size <= 0 or _numbers_this_frame >= config.numbers_per_frame:
		return
	_numbers_this_frame += 1
	var k: int = _next
	_next = (_next + 1) % config.number_pool_size
	var text: String = str(clampi(roundi(amount), 1, 9999))
	_digit_count[k] = text.length()
	for d: int in text.length():
		_digits[k * MAX_DIGITS + d] = text.unicode_at(d) - 48
	_life[k] = config.number_seconds
	_origin[k] = Vector3(point.x + randf_range(-1.0, 1.0) * config.number_spread, config.number_height + TerrainData.height(terrain, point), point.y)
	_scale[k] = size * config.number_scale
	_row[k] = config.ramps.row_of(color)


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
	_toward = view.z


## Da collegare al segnale staged_changed di ZonesEntrance: nelle scene del boss il gioco è fermo e quello che
## era in aria resterebbe appeso davanti alla telecamera.
func on_staged_changed(active: bool) -> void:
	visible = not active
