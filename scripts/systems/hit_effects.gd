class_name HitEffects
extends Node3D
## Sistema Effetti dei colpi: scintille colorate e numeri del danno, dove un
## nemico o il domatore prende un colpo. Solo disegno: non cambia il gioco.
## Scintille e numeri stanno in due pool creati all'avvio e riusati: le
## scintille sono righe di dati disegnate da un solo MultiMesh, i numeri sono
## poche etichette riciclate a giro.

## Numeri per scintilla nel buffer del MultiMesh: 12 di posizione/forma + 4 di colore.
const STRIDE: int = 16
const OUTLINE_COLOR: Color = Color(0.05, 0.05, 0.08)

@export var config: HitEffectsConfig
@export var camera_config: CameraConfig

@onready var _sparks: MultiMeshInstance3D = %Sparks

# Scintille: le attive occupano i primi posti degli array (da 0 a _active).
var _pos: PackedVector3Array = PackedVector3Array()
var _vel: PackedVector3Array = PackedVector3Array()
var _life: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco che restano
var _color: PackedColorArray = PackedColorArray()
var _active: int = 0
var _multimesh: MultiMesh
var _buffer: PackedFloat32Array = PackedFloat32Array()
var _quad_basis: Basis = Basis.IDENTITY

# Numeri: un'etichetta per posto, usate a giro.
var _labels: Array[Label3D] = []
var _label_life: PackedFloat32Array = PackedFloat32Array()  # secondi di gioco che restano (0 = libera)
var _label_origin: PackedVector3Array = PackedVector3Array()
var _label_scale: PackedFloat32Array = PackedFloat32Array()
var _label_color: PackedColorArray = PackedColorArray()
var _next_label: int = 0
var _numbers_this_frame: int = 0

var _sim_speed: float = 1.0
var _tamer_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	_pos.resize(config.spark_pool_size)
	_vel.resize(config.spark_pool_size)
	_life.resize(config.spark_pool_size)
	_color.resize(config.spark_pool_size)
	_buffer.resize(config.spark_pool_size * STRIDE)
	# Quad rivolti alla camera fissa: stessa inclinazione, nessun billboard.
	_quad_basis = Basis(Vector3.RIGHT, deg_to_rad(-camera_config.tilt_degrees))
	_multimesh = _sparks.multimesh
	_multimesh.instance_count = 0
	_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_multimesh.use_colors = true
	_multimesh.instance_count = config.spark_pool_size
	_multimesh.visible_instance_count = 0
	_multimesh.custom_aabb = AABB(Vector3(-1000.0, -10.0, -1000.0), Vector3(2000.0, 20.0, 2000.0))
	_label_life.resize(config.number_pool_size)
	_label_origin.resize(config.number_pool_size)
	_label_scale.resize(config.number_pool_size)
	_label_color.resize(config.number_pool_size)
	for k: int in config.number_pool_size:
		var label: Label3D = Label3D.new()
		label.font_size = config.number_font_size
		label.pixel_size = config.number_pixel_size
		label.outline_size = config.number_outline
		label.shaded = false
		label.no_depth_test = true
		label.render_priority = 10
		label.outline_render_priority = 9
		label.rotation_degrees = Vector3(-camera_config.tilt_degrees, 0.0, 0.0)
		label.visible = false
		add_child(label)
		_labels.append(label)


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	_numbers_this_frame = 0
	_update_sparks(sim_delta)
	_update_numbers(sim_delta)


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale position_changed del domatore.
func on_tamer_position_changed(tamer_position: Vector3) -> void:
	_tamer_pos = Vector2(tamer_position.x, tamer_position.z)


## Da collegare al segnale enemies_hit dell'orda: scintille del colore del
## colpo e numero del danno su ogni nemico colpito.
func on_enemies_hit(positions: PackedVector2Array, amounts: PackedFloat32Array, colors: PackedColorArray, weak: PackedByteArray) -> void:
	for k: int in positions.size():
		_burst(positions[k], colors[k])
		_show_number(positions[k], amounts[k], colors[k], config.weak_scale if weak[k] == 1 else 1.0)


## Da collegare al segnale damaged del domatore.
func on_tamer_damaged(amount: int) -> void:
	_burst(_tamer_pos, config.tamer_color)
	_show_number(_tamer_pos, float(amount), config.tamer_color, config.weak_scale)


# Fa schizzare le scintille di un colpo da un punto (x = X, y = Z del mondo).
func _burst(point: Vector2, color: Color) -> void:
	for n: int in config.sparks_per_hit:
		if _active >= config.spark_pool_size:
			return
		var i: int = _active
		var side: float = randf_range(-1.0, 1.0) * config.spark_speed
		_pos[i] = Vector3(point.x, config.spark_height, point.y)
		_vel[i] = Vector3(side, randf_range(0.4, 1.0) * config.spark_lift, randf_range(-0.3, 0.3) * config.spark_speed)
		_life[i] = config.spark_seconds * randf_range(0.6, 1.0)
		_color[i] = color
		_active += 1


# Le scintille volano, ricadono e rimpiccioliscono; quelle finite lasciano il
# posto all'ultima della lista.
func _update_sparks(sim_delta: float) -> void:
	var gravity: float = config.spark_gravity * sim_delta
	var size_scale: float = config.spark_size / config.spark_seconds
	var i: int = 0
	while i < _active:
		var life: float = _life[i] - sim_delta
		if life <= 0.0:
			_active -= 1
			_pos[i] = _pos[_active]
			_vel[i] = _vel[_active]
			_life[i] = _life[_active]
			_color[i] = _color[_active]
			continue
		_life[i] = life
		var v: Vector3 = _vel[i]
		v.y -= gravity
		_vel[i] = v
		var p: Vector3 = _pos[i] + v * sim_delta
		_pos[i] = p
		var basis: Basis = _quad_basis * (life * size_scale)
		var color: Color = _color[i]
		var b: int = i * STRIDE
		_buffer[b] = basis.x.x
		_buffer[b + 1] = basis.y.x
		_buffer[b + 2] = basis.z.x
		_buffer[b + 3] = p.x
		_buffer[b + 4] = basis.x.y
		_buffer[b + 5] = basis.y.y
		_buffer[b + 6] = basis.z.y
		_buffer[b + 7] = p.y
		_buffer[b + 8] = basis.x.z
		_buffer[b + 9] = basis.y.z
		_buffer[b + 10] = basis.z.z
		_buffer[b + 11] = p.z
		_buffer[b + 12] = color.r
		_buffer[b + 13] = color.g
		_buffer[b + 14] = color.b
		_buffer[b + 15] = 1.0
		i += 1
	_multimesh.visible_instance_count = _active
	if _active > 0:
		_multimesh.buffer = _buffer


# Fa comparire il numero di un colpo sopra un punto (x = X, y = Z del mondo).
func _show_number(point: Vector2, amount: float, color: Color, size: float) -> void:
	if config.number_pool_size <= 0 or _numbers_this_frame >= config.numbers_per_frame:
		return
	_numbers_this_frame += 1
	var k: int = _next_label
	_next_label = (_next_label + 1) % config.number_pool_size
	var label: Label3D = _labels[k]
	label.text = str(maxi(roundi(amount), 1))
	_label_life[k] = config.number_seconds
	_label_origin[k] = Vector3(point.x + randf_range(-1.0, 1.0) * config.number_spread, config.number_height, point.y)
	_label_scale[k] = size
	_label_color[k] = color
	label.visible = true
	_place_number(k)


# I numeri saltano fuori grandi, salgono e sfumano.
func _update_numbers(sim_delta: float) -> void:
	for k: int in config.number_pool_size:
		if _label_life[k] <= 0.0:
			continue
		_label_life[k] -= sim_delta
		if _label_life[k] <= 0.0:
			_labels[k].visible = false
		else:
			_place_number(k)


func _place_number(k: int) -> void:
	var label: Label3D = _labels[k]
	var done: float = 1.0 - _label_life[k] / config.number_seconds  # da 0 (appena nato) a 1
	var pop: float = maxf(1.0 - done / config.number_pop_fraction, 0.0) * config.number_pop
	var alpha: float = clampf((1.0 - done) / config.number_fade_fraction, 0.0, 1.0)
	label.position = _label_origin[k] + Vector3.UP * (config.number_rise * done)
	label.scale = Vector3.ONE * (_label_scale[k] * (1.0 + pop))
	var color: Color = _label_color[k]
	color.a = alpha
	label.modulate = color
	label.outline_modulate = Color(OUTLINE_COLOR, alpha)
