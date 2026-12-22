class_name FreeCameraPlay
extends Node
## PROVA della telecamera libera nella partita vera, in piano (passo T1 di
## docs/PIANO_MAPPA3D.md): scenes/tests/test_free_camera.tscn. Il gioco è
## quello di sempre; qui si sostituiscono solo camera e domatore, e si dà il
## mouse alla camera quando non serve a scegliere.
## - T: cambia maniera (mouse sempre, o solo col tasto destro premuto).
## - Esc mentre si gioca: libera il cursore; un clic lo riprende.
## Il gioco dà per scontato in alcuni punti che "destra" sia sempre l'est: qui
## si corregge da fuori, senza toccarne i file.

enum Style { ALWAYS, HOLD }

const STYLE_TEXT: Dictionary = {
	Style.ALWAYS: "Telecamera: muovi il mouse · T: solo col tasto destro · Esc: libera il cursore",
	Style.HOLD: "Telecamera: tieni premuto il tasto destro · T: muovi il mouse e basta",
}
const MIN_STEP: float = 0.001
# Cosa si cambia nella posa dei nemici, in memoria: la destra è quella dello schermo.
const POSE_INCLUDE: String = "#include \"res://shaders/enemy_anim.gdshaderinc\""
const POSE_FILE: String = "res://shaders/enemy_anim.gdshaderinc"
const POSE_SIDE: String = "float side = toward.x >= 0.0 ? 1.0 : -1.0;"
const POSE_SIDE_FREE: String = "float side = dot(toward, view_right) >= 0.0 ? 1.0 : -1.0;"
# Il numero "specchiato" ha un nome diverso nei due shader (nemici e ombre).
const POSE_LOOKS: PackedStringArray = ["ring_color", "look"]
const POSE_LOOK: String = "%s = INSTANCE_CUSTOM;"
const POSE_LOOK_FREE: String = """%s = INSTANCE_CUSTOM;
	if (COLOR.a < 0.99) {
		vec2 free_way = tamer_position - (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz;
		float free_right = dot(free_way, view_right) > 0.0 ? 1.0 : 0.0;
		%s.r = abs(free_right - layer_right[int(floor(COLOR.a * POSE_LAYERS_SCALE + 0.5)) - 1]);
	}"""

@export var free_config: FreeCameraConfig

@onready var _rig: FreeCameraRig = $Main/CameraRig
@onready var _tamer: FreeCameraTamer = $Main/Tamer
@onready var _horde: Horde = $Main/Horde
@onready var _squad: Squad = $Main/Squad
@onready var _time: TimeSystem = $Main/TimeSystem

var style: Style = Style.ALWAYS
var _held: bool = false  # tasto destro premuto
var _released: bool = false  # cursore liberato con Esc
var _looking: bool = false
var _sent_turn: float = INF
var _sent_tilt: float = INF
var _was: PackedVector2Array = PackedVector2Array()  # dov'erano i mostri
var _hint: Label
var _shaders: Dictionary = {}  # materiale -> shader del gioco, da rimettere uscendo


func _ready() -> void:
	# Dopo tutti gli altri: gli sprite dei mostri si correggono quando la
	# squadra li ha già mossi.
	process_priority = 100
	_rig.turn_changed.connect(_tamer.on_camera_turn_changed)
	_build_hint()
	_teach_enemies()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for material: ShaderMaterial in _shaders:
		material.shader = _shaders[material]


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _looking:
			_rig.look((event as InputEventMouseMotion).relative)
	elif event is InputEventMouseButton:
		var click: InputEventMouseButton = event
		if click.button_index == MOUSE_BUTTON_RIGHT:
			_held = click.pressed
		elif click.pressed:
			_released = false
	elif event is InputEventKey and event.is_pressed() and not event.is_echo() and is_playing():
		var key: InputEventKey = event
		if key.physical_keycode == KEY_T:
			style = Style.HOLD if style == Style.ALWAYS else Style.ALWAYS
			_released = false
			_hint.text = STYLE_TEXT[style]
		elif key.physical_keycode == KEY_ESCAPE:
			_released = true


func _process(_delta: float) -> void:
	_update_mouse()
	_tell_horde()
	_face_screen()


## Se si sta giocando: niente Focus e nessuna schermata aperta. Nella raffica
## il gioco si ferma da solo fra un colpo e l'altro, ma non c'è da scegliere.
func is_playing() -> bool:
	return not (_time.focus_active or _time._duel or _time._waiting or _time._run_over or _time._paused
			or _time._evolving or _time._pact or _time._learning)


## Se adesso il mouse gira la camera (e il cursore è nascosto).
func is_looking() -> bool:
	return _looking


func _update_mouse() -> void:
	_looking = is_playing() and (_held if style == Style.HOLD else not _released)
	var wanted: Input.MouseMode = Input.MOUSE_MODE_CAPTURED if _looking else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != wanted:
		Input.mouse_mode = wanted
	_hint.visible = is_playing() and _rig.mode_now() == CameraRig.Mode.CLASSIC


# Cosa si inquadra, quando la camera è girata abbastanza. L'orda conta chi è a
# schermo con un riquadro dritto: le si dà quello che contiene tutto lo
# schermo (un po' più grande). I nemici invece nascono sul contorno vero.
func _tell_horde() -> void:
	if absf(_rig.free_turn - _sent_turn) < free_config.view_step and absf(_rig.free_tilt - _sent_tilt) < free_config.view_step:
		return
	_sent_turn = _rig.free_turn
	_sent_tilt = _rig.free_tilt
	tell_view(_rig.free_corners(), _horde)


## Dice all'orda cosa si inquadra a telecamera girata (anche per le colline).
static func tell_view(corners: PackedVector2Array, horde: Horde) -> void:
	var low: Vector2 = corners[0]
	var high: Vector2 = corners[0]
	var center: Vector2 = Vector2.ZERO
	for c: Vector2 in corners:
		low = low.min(c)
		high = high.max(c)
		center += c * 0.25
	# L'orda vuole un riquadro centrato di lato: si prende il lato più lontano.
	var half: float = maxf(absf(low.x), absf(high.x))
	horde.on_ground_view_changed(PackedVector2Array([Vector2(-half, low.y), Vector2(half, low.y), Vector2(half, high.y), Vector2(-half, high.y)]))
	horde._spawn_center = center
	horde._spawn_outline.clear()
	for c: Vector2 in corners:
		horde._spawn_outline.append(c + (c - center).normalized() * horde.config.spawn_margin * 2.0)


# I mostri guardano dalla parte in cui vanno sullo schermo, non a est o ovest.
func _face_screen() -> void:
	var now: PackedVector2Array = _squad._world_positions
	if _was.size() == now.size() and _time.sim_speed > 0.0:
		var right: Vector2 = _screen_right()
		for i: int in now.size():
			var sprite: Sprite3D = _squad._view_sprites[i]
			if sprite == null or not sprite.is_visible_in_tree():
				continue
			var way: Vector2 = now[i] - _was[i]
			if _squad._pop_left[i] > 0.0 and _squad._lunge_dir[i] != Vector2.ZERO:
				way = _squad._lunge_dir[i]
			var side: float = way.dot(right)
			if absf(side) <= MIN_STEP:
				# Dritto verso il fondo o verso chi guarda: resta com'era.
				sprite.flip_h = sprite.get_meta(&"free_flip", sprite.flip_h)
			else:
				sprite.flip_h = (side > 0.0) != _squad._faces_right(i)
				if side * way.x < 0.0:
					sprite.rotation.z = -sprite.rotation.z
			sprite.set_meta(&"free_flip", sprite.flip_h)
			if i < _squad._shadows.size() and _squad._shadows[i] != null:
				(_squad._shadows[i].material_override as ShaderMaterial).set_shader_parameter(&"flip", sprite.flip_h)
	_was = now.duplicate()
	for material: ShaderMaterial in _shaders:
		material.set_shader_parameter(&"view_right", _screen_right())


func _screen_right() -> Vector2:
	return CameraConfig.turn_ground(Vector2.RIGHT, _rig._turn)


# Lo stesso per i nemici, che li gira lo shader: se ne fa una copia in memoria
# con la destra dello schermo al posto dell'est.
func _teach_enemies() -> void:
	var materials: Array[ShaderMaterial] = [_horde._material, _horde._shadow_material]
	for k: int in materials.size():
		var code: String = turned_code(materials[k].shader.code, POSE_LOOKS[k])
		if code == "":
			return
		var shader: Shader = Shader.new()
		shader.code = code
		_shaders[materials[k]] = materials[k].shader
		materials[k].shader = shader
		materials[k].set_shader_parameter(&"layer_right", layer_sides(_horde))


## Il testo di uno shader dei nemici, con la destra dello schermo al posto
## dell'est ("" se lo shader del gioco è cambiato e non si sa più dove mettere mano).
static func turned_code(code: String, look_name: String) -> String:
	var pose: String = FileAccess.get_file_as_string(POSE_FILE)
	var look: String = POSE_LOOK % look_name
	if not (code.contains(POSE_INCLUDE) and code.contains(look) and pose.contains(POSE_SIDE)):
		push_error("Telecamera libera: lo shader dei nemici è cambiato, i nemici guarderanno a est e ovest.")
		return ""
	var free_pose: String = "uniform vec2 view_right = vec2(1.0, 0.0);\nuniform float layer_right[32];\n" + pose.replace(POSE_SIDE, POSE_SIDE_FREE)
	return code.replace(POSE_INCLUDE, free_pose).replace(look, POSE_LOOK_FREE % [look_name, look_name])


## Per ogni sprite della pila dei nemici: 1 se il disegno guarda a destra.
static func layer_sides(horde: Horde) -> PackedFloat32Array:
	var sides: PackedFloat32Array = PackedFloat32Array()
	sides.resize(32)
	var seen: int = 0
	for data: EnemyData in horde.enemy_types:
		if data.draw_sprite() != null and seen < sides.size():
			sides[seen] = 1.0 if data.draws_facing_right() else 0.0
			seen += 1
	return sides


func _build_hint() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_hint = Label.new()
	_hint.text = STYLE_TEXT[style]
	_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_hint.offset_top = 112.0
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_font_size_override(&"font_size", 20)
	_hint.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_hint.add_theme_constant_override(&"outline_size", 8)
	layer.add_child(_hint)
