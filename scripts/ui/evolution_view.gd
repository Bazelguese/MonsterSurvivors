class_name EvolutionView
extends Node3D
## Quello che si vede nella scena dell'evoluzione: la controfigura (il corpo di prima e quello nuovo, con le
## loro ossa), la luce (EvolutionLight) anche sul terreno, il nome. I tempi li dà EvolutionScene; qui si
## disegna. Finita la scena il corpo nuovo resta in piedi al suo posto finché il mostro vero non torna.

## La luce della scena, per chi le sta vicino (come VolumeEffects: x, z e fin dove arriva; colore per forza).
signal lights_changed(spots: PackedVector3Array, glows: PackedVector3Array)

const SKIN: Shader = preload("res://shaders/evolve_body.gdshader")
const SHADOW: Shader = preload("res://shaders/rig_shadow.gdshader")
const GROUND: Shader = preload("res://shaders/evolve_ground.gdshader")
## Quante luci ascoltano orda e Squadra.
const LIGHTS: int = 8
## Il gesto con cui esulta.
const TRIUMPH: String = "triumph"
## Quando salta nel gesto "triumph" (secondi): stacca, tocca terra; due volte (tools/rig_moods.py).
const JUMPS: Array[Vector2] = [Vector2(0.11, 0.48), Vector2(0.56, 0.92)]
const GROUND_LIFT: float = 0.03
const LAYER: int = 112
const NAME_SIZE: int = 118
## Il nome: a che altezza dello schermo (la linea di base) e in quanti secondi arriva.
const NAME_HIGH: float = 0.86
const NAME_IN: float = 0.22
const SKIP_SIZE: int = 20

@export var config: EvolutionSceneConfig
@export var shade_config: SpriteShadeConfig
@export var terrain: TerrainData

var _cast: EvolutionCast
var _stand: Node3D
var _old: RigBody
var _new: RigBody
var _old_shade: ShaderMaterial
var _new_shade: ShaderMaterial
var _light: EvolutionLight
var _glow: ShaderMaterial
var _glow_view: MeshInstance3D
var _sheet: CanvasLayer
var _paper: Control
var _phase: int = -1
var _exulting: bool = false
var _age: float = 0.0
var _named: float = -1.0
var _tilt: float = 45.0
var _turn: float = 0.0
var _handed: bool = false


func _ready() -> void:
	_sheet = CanvasLayer.new()
	_sheet.layer = LAYER
	_sheet.visible = false
	add_child(_sheet)
	_paper = Control.new()
	_paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.draw.connect(_draw_sheet)
	_sheet.add_child(_paper)


func _process(delta: float) -> void:
	# Dietro alla schermata il corpo nuovo respira.
	if _handed and _new != null:
		_new.move_on(delta)


# --- Da EvolutionScene ---

func on_scene_started(cast: EvolutionCast) -> void:
	_clear()
	_cast = cast
	_phase = -1
	_exulting = false
	_handed = false
	_age = 0.0
	_named = -1.0
	_stand = Node3D.new()
	_stand.name = "Stand"
	add_child(_stand)
	_stand.global_position = cast.place
	_old_shade = _make_shade(cast.old_rig)
	_new_shade = _make_shade(cast.new_rig)
	_old = _make_body(cast.old_rig, cast.old_side, _old_shade)
	_new = _make_body(cast.new_rig, cast.new_side, _new_shade)
	_new.visible = false
	_light = EvolutionLight.new()
	_light.cast = cast
	_light.config = config
	_light.terrain = terrain
	_light.old_body = _old
	_light.new_body = _new
	_light.old_shade = _old_shade
	_light.new_shade = _new_shade
	_face()
	_stand.add_child(_light)
	_light.build()
	_build_glow()
	_old.play(_clip(_old, "stand"), 0.0)
	_new.play(_clip(_new, "stand"), 0.0)
	_face()
	_sheet.visible = true


func on_scene_moved(phase: EvolutionTiming.Phase, at: float, delta: float) -> void:
	_age += delta
	if phase != _phase:
		_phase = phase
		_enter(phase)
	_light.step(phase, at, clampf(at / _cast.timing.lengths()[phase], 0.0, 1.0), delta)
	if _old.visible:
		_old.move_on(delta)
	if _new.visible:
		_new.move_on(delta)
		_exult()
	if _named >= 0.0:
		_named += delta
	_tell_light(_light.light())
	_paper.queue_redraw()


func on_scene_handed() -> void:
	if _cast == null:
		return
	_handed = true
	_light.finish()
	_tell_light(0.0)
	_sheet.visible = false
	if not _new.clip == _clip(_new, "stand"):
		_new.play(_clip(_new, "stand"), 0.2)


func on_scene_closed() -> void:
	if _cast != null:
		_tell_light(0.0)
	_clear()


# --- Dalla telecamera ---

func on_tilt_changed(tilt: float) -> void:
	_tilt = tilt
	_face()


func on_turn_changed(turn: float) -> void:
	_turn = turn
	_face()


# --- Per le prove ---

## La figura che si vede adesso, sullo schermo (la sagoma, finché è luce).
func figure_on_screen() -> Rect2:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var body: RigBody = _new if _new.visible else _old
	var size: Vector2 = (_cast.new_size if body == _new else _cast.old_size) * body.scale.y / (_cast.new_side if body == _new else _cast.old_side)
	var first: bool = true
	var box: Rect2 = Rect2()
	for corner: Vector2 in [Vector2(-0.5, 0.0), Vector2(0.5, 0.0), Vector2(-0.5, 1.0), Vector2(0.5, 1.0)] as Array[Vector2]:
		var seen: Vector2 = camera.unproject_position(_stand.global_transform * Vector3(corner.x * size.x, body.position.y + corner.y * size.y, 0.0))
		box = Rect2(seen, Vector2.ZERO) if first else box.expand(seen)
		first = false
	return box


func shows_new() -> bool:
	return _new != null and _new.visible


func shows_old() -> bool:
	return _old != null and _old.visible


func shown_name() -> String:
	return _cast.new_name() if _cast != null and _named >= 0.0 and _sheet.visible else ""


func has_actor() -> bool:
	return _stand != null


# --- Interno ---

func _enter(phase: int) -> void:
	match phase:
		EvolutionTiming.Phase.SHOWN:
			_new.play(_clip(_new, TRIUMPH), 0.08)
		EvolutionTiming.Phase.NAMED:
			_named = 0.0


# Esulta: due salti. Quanto si alza lo decide la scena, il corpo lo fa il gesto.
func _exult() -> void:
	if _phase < EvolutionTiming.Phase.SHOWN:
		return
	var gesture: StringName = _clip(_new, TRIUMPH)
	var lift: float = 0.0
	if _new.clip == gesture and gesture != _clip(_new, "stand"):
		for jump: Vector2 in JUMPS:
			var share: float = inverse_lerp(jump.x, jump.y, _new.clip_time)
			if share > 0.0 and share < 1.0:
				lift = 4.0 * share * (1.0 - share) * config.jump * _cast.new_size.y
		if _new.clip_time >= _new.clip_seconds(gesture) - 0.001:
			_new.play(_clip(_new, "stand"), 0.15)
	_new.position.y = lift


func _clip(body: RigBody, role: String) -> StringName:
	return StringName(body.data.roles.get(role, body.data.roles["stand"]) as String)


func _make_body(rig: RigData, side: float, shade: ShaderMaterial) -> RigBody:
	var body: RigBody = add_body(_stand, rig, make_skin(rig, config.cream, config.gold), shade)
	# Le ossa sono scritte col muso a sinistra.
	body.scale = Vector3(-side if _cast.looks_right else side, side, side)
	return body


func _make_shade(rig: RigData) -> ShaderMaterial:
	return make_shade(rig, shade_config, terrain, _tilt, _cast.place.y)


# --- In comune con chi torna piccolo (ReturnFigure) ---

## La pelle di un corpo che può diventare luce.
static func make_skin(rig: RigData, cream: Color, gold: Color) -> ShaderMaterial:
	var skin: ShaderMaterial = ShaderMaterial.new()
	skin.shader = SKIN
	skin.set_shader_parameter(&"sprite", rig.atlas)
	skin.set_shader_parameter(&"top", 1.0 - EvolutionCast.figure_size(rig, 1.0).y)
	skin.set_shader_parameter(&"cream", cream)
	skin.set_shader_parameter(&"gold", gold)
	return skin


## La sua ombra (null = senza).
static func make_shade(rig: RigData, numbers: SpriteShadeConfig, hills: TerrainData, tilt: float, feet: float) -> ShaderMaterial:
	if numbers == null:
		return null
	var shade: ShaderMaterial = ShaderMaterial.new()
	shade.shader = SHADOW
	shade.render_priority = -1
	numbers.apply_shadow(shade, tilt)
	TerrainData.teach(hills, shade)
	shade.set_shader_parameter(&"ground_height", numbers.ground_height + (numbers.hill_lift if hills != null else 0.0))
	shade.set_shader_parameter(&"sprite", rig.atlas)
	shade.set_shader_parameter(&"feet_height", feet)
	return shade


static func add_body(parent: Node3D, rig: RigData, skin: ShaderMaterial, shade: ShaderMaterial) -> RigBody:
	var body: RigBody = RigBody.new()
	body.layer_gap = FieldBones.LAYER_GAP
	parent.add_child(body)
	body.build(rig, skin, shade)
	body.mesh_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if body.shadow_view != null:
		body.shadow_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return body


func _build_glow() -> void:
	_glow = ShaderMaterial.new()
	_glow.shader = GROUND
	_glow.set_shader_parameter(&"color", config.warm)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * EvolutionLight.RING_REACH * maxf(_cast.new_size.x, _cast.new_size.y) * 2.0
	_glow_view = MeshInstance3D.new()
	_glow_view.mesh = plane
	_glow_view.material_override = _glow
	_glow_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow_view)
	_glow_view.global_transform = Transform3D(TerrainData.lean(terrain, _cast.at), _cast.place + Vector3.UP * GROUND_LIFT)


func _tell_light(strength: float) -> void:
	_glow.set_shader_parameter(&"strength", strength * 0.5)
	_glow.set_shader_parameter(&"ring", _light.ring())
	_glow.set_shader_parameter(&"ring_power", _light.ring_power())
	var spots: PackedVector3Array = PackedVector3Array()
	var glows: PackedVector3Array = PackedVector3Array()
	spots.resize(LIGHTS)
	glows.resize(LIGHTS)
	if strength > 0.0:
		var color: Color = config.warm
		spots[0] = Vector3(_cast.at.x, _cast.at.y, config.light_reach * maxf(_cast.new_size.x, _cast.new_size.y))
		glows[0] = Vector3(color.r, color.g, color.b) * strength
	lights_changed.emit(spots, glows)


# Rivolto alla telecamera, come tutti gli sprite.
func _face() -> void:
	if _stand == null:
		return
	_stand.global_basis = CameraConfig.sprite_basis(_tilt, _turn)
	for shade: ShaderMaterial in [_old_shade, _new_shade] as Array[ShaderMaterial]:
		if shade != null:
			SpriteShadeConfig.set_tilt(shade, _tilt)
			SpriteShadeConfig.set_turn(shade, _turn)


func _clear() -> void:
	for node: Node in [_stand, _glow_view] as Array[Node]:
		if node != null:
			node.queue_free()
	_stand = null
	_glow_view = null
	_old = null
	_new = null
	_old_shade = null
	_new_shade = null
	_light = null
	_cast = null
	_handed = false
	_sheet.visible = false


func _draw_sheet() -> void:
	if _cast == null:
		return
	var view: Vector2 = _paper.size
	if _age >= config.skip_from and not _handed:
		var alpha: float = clampf((_age - config.skip_from) / 0.3, 0.0, 1.0) * 0.55
		ElectricUi.write(_paper, Vector2(view.x - 40.0, view.y - 34.0), config.skip_text, SKIP_SIZE, Color(0.95, 0.93, 0.88, alpha), 1.0)
	if _named < 0.0:
		return
	# Arriva di lato e si ferma, come i titoli delle schermate di scelta.
	var share: float = 1.0 - pow(1.0 - clampf(_named / NAME_IN, 0.0, 1.0), 3.0)
	var at: Vector2 = Vector2(view.x * 0.5 - (1.0 - share) * 160.0, view.y * NAME_HIGH)
	var title: String = _cast.new_name().to_upper()
	var size: int = ElectricUi.fit(ElectricUi.title_font(), title, NAME_SIZE, view.x * 0.7, 4.0)
	ElectricUi.letters(_paper, ElectricUi.title_font(), at, title, size, Color(0.02, 0.02, 0.05, 0.85 * share), 4.0, 0.5, 22)
	ElectricUi.say(_paper, at, title, size, Color.WHITE, config.gold, 0.5, 4.0, share)
