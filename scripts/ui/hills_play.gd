class_name HillsPlay
extends Node3D
## PROVA delle colline (docs/PIANO_MAPPA3D.md, passo T3), da buttare se non
## piace: scenes/tests/test_hills.tscn. Domatore, 3 mostri che lo seguono e
## l'orda vera del gioco che lo insegue, su un terreno con colline e altopiani.
## Niente mosse, danni, Focus o schermate. L'orda fa i suoi conti in piano, come
## sempre: qui la si tiene fuori dalle pareti e la si disegna alla quota giusta.
## - Mouse, T, Esc: la telecamera, come in test_free_camera.tscn.
## - 1 e 2: cento nemici in meno o in più.

const HINT: String = "Mouse: telecamera (T: solo col tasto destro, Esc: libera il cursore) · WASD: cammina · 1 / 2: 100 nemici in meno / in più"
const TRAIL_STEP: float = 0.15
const MIN_STEP: float = 0.001
const FPS_WINDOW: float = 5.0  # secondi su cui si cerca il fotogramma peggiore
# Cosa si aggiunge in memoria agli shader del gioco.
const HEIGHT_INCLUDE: String = "#include \"res://shaders/hills_height.gdshaderinc\"\n"
const CAST_INCLUDE: String = "#include \"res://shaders/shadow_cast.gdshaderinc\""
const CAST_FILE: String = "res://shaders/shadow_cast.gdshaderinc"
const CAST_CHANGES: Dictionary = {
	"max(world.y, 0.0)": "max(world.y - lifted, 0.0)",
	"return vec3(": "vec3 fallen = vec3(",
	"shadow_reach.y * high);\n}": "shadow_reach.y * high);\n\tfallen.y += ground_at(fallen.xz);\n\treturn fallen;\n}",
}
const SPRITE_ANCHOR: String = "corruption_anchor = base.xz;"
const SPRITE_LIFT: String = """corruption_anchor = base.xz;
	vec2 hill_feet = (MODEL_MATRIX * vec4(0.0, -0.5, 0.0, 1.0)).xz;
	float hill = ground_at(hill_feet);
	vec4 hill_seen = PROJECTION_MATRIX * VIEW_MATRIX * (MODEL_MATRIX * vec4(VERTEX, 1.0) + vec4(0.0, hill, 0.0, 0.0));
	// Conta come se fosse dritto in piedi: una parete dietro non gli taglia la testa.
	vec4 hill_straight = PROJECTION_MATRIX * VIEW_MATRIX * vec4(hill_feet.x, hill + (VERTEX.y + 0.5) * quad_side, hill_feet.y, 1.0);
	hill_seen.z = hill_straight.z / hill_straight.w * hill_seen.w;
	POSITION = hill_seen;"""
const SHADOW_GROUND: float = 0.05
const SHADOW_CUTS: int = 3  # l'ombra è tagliata in quadretti, per piegarsi sul pendio

@export var config: HillsConfig
@export var free_config: FreeCameraConfig
@export var shade_config: SpriteShadeConfig

@onready var terrain: HillsTerrain = $Terrain
@onready var _rig: HillsCameraRig = $CameraRig
@onready var _tamer: HillsTamer = $Tamer
@onready var _horde: Horde = $Horde

var hold: bool = false  # la telecamera gira solo col tasto destro
var _held: bool = false
var _released: bool = false
var _looking: bool = false
var _sent_turn: float = INF
var _sent_tilt: float = INF
var _on_screen: int = 0
var _trail: PackedVector2Array = PackedVector2Array()  # dalla più recente
var _at: PackedVector2Array = PackedVector2Array()  # dove sono i mostri
var _views: Array[MeshInstance3D] = []
var _shadows: Array[ShaderMaterial] = []
var _tamer_shadow: ShaderMaterial
var _ghost: MeshInstance3D  # il domatore visto attraverso il terreno
var _ghost_shader: Shader
var _sprite_shader: Shader
var _info: Label
var _slowest: Array[Vector2] = []  # [quando, millisecondi]
var _clock: float = 0.0


func _ready() -> void:
	# Dopo l'orda: si corregge dove ha messo i nemici.
	process_priority = 100
	_rig.turn_changed.connect(_tamer.on_camera_turn_changed)
	_rig.turn_changed.connect(_horde.on_camera_turn_changed)
	_rig.tilt_changed.connect(_horde.on_camera_tilt_changed)
	_rig.ground_view_changed.connect(_horde.on_ground_view_changed)
	_tamer.position_changed.connect(_rig.follow_target)
	_tamer.position_changed.connect(_horde.on_tamer_position_changed)
	_horde.on_screen_count_changed.connect(func(count: int) -> void: _on_screen = count)
	_raise_enemies()
	_raise_tamer()
	_build_monsters()
	_build_labels()
	FreeCameraPlay.tell_view(_rig.free_corners(), _horde)
	_horde.spawn(config.enemy_count)


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# Materiale e riquadro dei nemici sono gli stessi del gioco: si rimettono com'erano.
	_horde._material.shader = load("res://shaders/enemy_disc.gdshader") as Shader
	(_horde._multimesh.mesh as QuadMesh).subdivide_width = 0
	(_horde._multimesh.mesh as QuadMesh).subdivide_depth = 0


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
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		match (event as InputEventKey).physical_keycode:
			KEY_T:
				hold = not hold
				_released = false
			KEY_ESCAPE:
				_released = true
			KEY_1:
				change_enemies(-config.enemy_step)
			KEY_2:
				change_enemies(config.enemy_step)


func _process(delta: float) -> void:
	_clock += delta
	_looking = _held if hold else not _released
	var wanted: Input.MouseMode = Input.MOUSE_MODE_CAPTURED if _looking else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != wanted:
		Input.mouse_mode = wanted
	if absf(_rig.free_turn - _sent_turn) >= free_config.view_step or absf(_rig.free_tilt - _sent_tilt) >= free_config.view_step:
		_sent_turn = _rig.free_turn
		_sent_tilt = _rig.free_tilt
		FreeCameraPlay.tell_view(_rig.free_corners(), _horde)
	_keep_enemies_out()
	_move_monsters(delta)
	_draw_figures()
	_write_info(delta)


## Aggiunge o toglie nemici.
func change_enemies(amount: int) -> void:
	if amount > 0:
		_horde.spawn(amount)
		return
	# Si tolgono gli ultimi arrivati: nessuno li ha sconfitti, spariscono.
	_horde._count = maxi(_horde._count + amount, 0)


func enemies_alive() -> int:
	return _horde._count


func monsters_at() -> PackedVector2Array:
	return _at


# --- Nemici ---------------------------------------------------------------------

# Chi è finito su una parete torna dov'era libero. Il resto del passo rimane:
# è così che ci scivolano lungo.
func _keep_enemies_out() -> void:
	var places: PackedVector2Array = _horde._pos
	var changed: bool = false
	for i: int in _horde._count:
		var free: Vector2 = terrain.keep_out(places[i])
		if free != places[i]:
			places[i] = free
			changed = true
	if changed:
		_horde._pos = places


# Gli shader dei nemici e delle loro ombre, con in più la quota del terreno
# (e la destra dello schermo, come nella prova della telecamera). In memoria:
# i file del gioco restano com'erano.
func _raise_enemies() -> void:
	var body: String = FreeCameraPlay.turned_code(_horde._material.shader.code, "ring_color")
	var shade: String = FreeCameraPlay.turned_code(_horde._shadow_material.shader.code, "look")
	if not body.contains(SPRITE_ANCHOR):
		push_error("Colline: lo shader dei nemici è cambiato, resteranno in piano.")
		return
	_give(_horde._material, _with_height(body).replace(SPRITE_ANCHOR, SPRITE_LIFT))
	_give(_horde._shadow_material, _cast_on_hills(shade))
	for material: ShaderMaterial in [_horde._material, _horde._shadow_material]:
		material.set_shader_parameter(&"layer_right", FreeCameraPlay.layer_sides(_horde))
	_horde._shadow_material.set_shader_parameter(&"ground_height", SHADOW_GROUND)
	_cut(_horde._multimesh.mesh as QuadMesh)


func _give(material: ShaderMaterial, code: String) -> void:
	var shader: Shader = Shader.new()
	shader.code = code
	material.shader = shader
	terrain.teach(material)


# L'aggiunta va dopo la riga render_mode, la prima che finisce così.
func _with_height(code: String) -> String:
	var at: int = code.find(";", code.find("render_mode")) + 1
	return code.insert(at, "\n" + HEIGHT_INCLUDE)


func _cast_on_hills(code: String) -> String:
	var cast: String = FileAccess.get_file_as_string(CAST_FILE)
	for old: String in CAST_CHANGES:
		if not cast.contains(old):
			push_error("Colline: lo shader delle ombre è cambiato, le ombre resteranno in piano.")
			return code
		cast = cast.replace(old, CAST_CHANGES[old])
	return _with_height(code).replace(CAST_INCLUDE, "uniform float lifted = 0.0;\n" + cast)


func _cut(quad: QuadMesh) -> void:
	quad.subdivide_width = SHADOW_CUTS
	quad.subdivide_depth = SHADOW_CUTS


# --- Domatore e mostri ----------------------------------------------------------

func _raise_tamer() -> void:
	var shadow: MeshInstance3D = _tamer.get_node(^"Shadow") as MeshInstance3D
	_tamer_shadow = shadow.material_override as ShaderMaterial
	_give(_tamer_shadow, _cast_on_hills(_tamer_shadow.shader.code))
	_tamer_shadow.set_shader_parameter(&"ground_height", SHADOW_GROUND)
	_cut(shadow.mesh as QuadMesh)
	# Dietro un altopiano il domatore si vede in trasparenza.
	var body: MeshInstance3D = _tamer.get_node(^"Body") as MeshInstance3D
	_ghost = MeshInstance3D.new()
	_ghost.mesh = body.mesh
	_ghost.position = body.position
	var see_through: StandardMaterial3D = StandardMaterial3D.new()
	see_through.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	see_through.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	see_through.no_depth_test = true
	see_through.albedo_color = Color(1.0, 1.0, 1.0, 0.45)
	_ghost.material_override = see_through
	_ghost.visible = false
	_tamer.add_child(_ghost)


func _build_monsters() -> void:
	_sprite_shader = load("res://shaders/hills_sprite.gdshader") as Shader
	_ghost_shader = Shader.new()
	_ghost_shader.code = _sprite_shader.code.replace("render_mode unshaded,", "render_mode unshaded, depth_test_disabled,")
	for data: MonsterData in config.monsters:
		var texture: Texture2D = data.sprite
		var quad: QuadMesh = QuadMesh.new()
		quad.size = Vector2(config.monster_height * texture.get_width() / texture.get_height(), config.monster_height)
		quad.center_offset = Vector3(0.0, config.monster_height * 0.5, 0.0)
		_cut(quad)
		var view: MeshInstance3D = MeshInstance3D.new()
		var look: ShaderMaterial = ShaderMaterial.new()
		look.shader = _sprite_shader
		look.set_shader_parameter(&"sprite", texture)
		view.mesh = quad
		view.material_override = look
		add_child(view)
		var shadow: MeshInstance3D = MeshInstance3D.new()
		var shade: ShaderMaterial = ShaderMaterial.new()
		shade.shader = load("res://shaders/sprite_shadow.gdshader") as Shader
		shade.render_priority = -1
		shade_config.apply_shadow(shade, free_config.tilt_start)
		_give(shade, _cast_on_hills(shade.shader.code))
		shade.set_shader_parameter(&"use_sprite", true)
		shade.set_shader_parameter(&"sprite", texture)
		shade.set_shader_parameter(&"ground_height", SHADOW_GROUND)
		shadow.mesh = quad
		shadow.material_override = shade
		shadow.extra_cull_margin = 4.0
		view.add_child(shadow)
		_views.append(view)
		_shadows.append(shade)
		_at.append(Vector2.ZERO)


# I mostri seguono la strada fatta dal domatore, in fila: così salgono dalle
# rampe come lui e non restano mai dietro una parete.
func _move_monsters(delta: float) -> void:
	var here: Vector2 = Vector2(_tamer.global_position.x, _tamer.global_position.z)
	if _trail.is_empty() or _trail[0].distance_to(here) >= TRAIL_STEP:
		_trail.insert(0, here)
	var right: Vector2 = CameraConfig.turn_ground(Vector2.RIGHT, _rig.free_turn)
	var per_gap: int = maxi(roundi(config.monster_gap / TRAIL_STEP), 1)
	if _trail.size() > per_gap * (_at.size() + 2):
		_trail.resize(per_gap * (_at.size() + 2))
	for i: int in _at.size():
		var goal: Vector2 = _trail[mini(per_gap * (i + 1), _trail.size() - 1)]
		var next: Vector2 = terrain.keep_out(_at[i].move_toward(goal, config.monster_speed * delta))
		var side: float = (next - _at[i]).dot(right)
		if absf(side) > MIN_STEP:
			var flip: bool = (side > 0.0) != config.monsters[i].sprite_faces_right
			(_views[i].material_override as ShaderMaterial).set_shader_parameter(&"flip", flip)
			_shadows[i].set_shader_parameter(&"flip", flip)
		_at[i] = next


# Tutti rivolti alla camera e alla quota giusta; chi è coperto dal terreno si
# vede in trasparenza.
func _draw_figures() -> void:
	var eye: Vector3 = _rig.global_position
	var facing: Basis = CameraConfig.sprite_basis(_rig._tilt, _rig._turn)
	for i: int in _at.size():
		var high: float = terrain.height_at(_at[i])
		_views[i].global_transform = Transform3D(facing, Vector3(_at[i].x, high, _at[i].y))
		var hidden: bool = terrain.hides(eye, _views[i].global_position + Vector3.UP * config.monster_height * 0.4)
		var look: ShaderMaterial = _views[i].material_override as ShaderMaterial
		look.shader = _ghost_shader if hidden else _sprite_shader
		look.set_shader_parameter(&"strength", 0.6 if hidden else 1.0)
		_shadows[i].set_shader_parameter(&"lifted", high)
		SpriteShadeConfig.set_tilt(_shadows[i], _rig._tilt)
		SpriteShadeConfig.set_turn(_shadows[i], _rig._turn)
	_ghost.visible = terrain.hides(eye, _tamer.global_position + Vector3.UP * 0.8)
	_tamer_shadow.set_shader_parameter(&"lifted", _tamer.global_position.y)
	for material: ShaderMaterial in [_horde._material, _horde._shadow_material]:
		material.set_shader_parameter(&"view_right", CameraConfig.turn_ground(Vector2.RIGHT, _rig._turn))


# --- Scritte --------------------------------------------------------------------

func _write_info(delta: float) -> void:
	_slowest.append(Vector2(_clock, delta * 1000.0))
	while _slowest[0].x < _clock - FPS_WINDOW:
		_slowest.pop_front()
	var worst: float = 0.0
	for frame: Vector2 in _slowest:
		worst = maxf(worst, frame.y)
	_info.text = "%d fps  (fotogramma più lento degli ultimi 5 s: %.0f ms)\nNemici: %d a schermo su %d" % [
		Engine.get_frames_per_second(), worst, _on_screen, _horde._count]


func _build_labels() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_info = _label(layer, 30, 24.0)
	_label(layer, 20, 112.0).text = HINT


func _label(layer: CanvasLayer, font_size: int, top: float) -> Label:
	var label: Label = Label.new()
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = top
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 8)
	layer.add_child(label)
	return label
