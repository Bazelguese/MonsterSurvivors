class_name ZonesHauntView
extends Node3D
## Il domatore della notte scorsa, da vedere (ZonesHaunt dice dov'è e quanto si è formato): vestito com'era, preso
## dalla corruzione, con la foschia ai piedi. Sta fermo, non smette di guardare chi gioca, dà gli ordini ai suoi, e
## alla fine tende la mano mentre si disfa. Solo disegno.

@export var config: ZonesConfig
@export var terrain: TerrainData
@export var model_scene: PackedScene
@export var body_shader: Shader
@export var haze_shader: Shader

## Dove sono gli occhi del modello (come LakeConfig.lost_eyes), e quelli di chi guarda.
const EYES: Vector2 = Vector2(0.0335, 1.6)
const LOOK_AT: float = 1.5
const HAZE_RADIUS: float = 9.0
const HAZE_CUTS: int = 24
const FEET_COLOR: Color = Color(0.52, 0.34, 0.85, 0.34)
const FEET_RADIUS: float = 2.4
## La mano tesa: a che punto del movimento, e in quanti secondi.
const OFFERED: Vector2 = Vector2(0.4, 1.1)

var _man: TamerModel
var _haze: MeshInstance3D
var _paint: ShaderMaterial
var _clock: float = 0.0
var _there: float = 0.0
var _leaves: bool = false
var _sim_speed: float = 1.0
var _tamer: Vector3 = Vector3.ZERO
var _at: Vector2 = Vector2.ZERO
var _staged: bool = false


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	if _man == null and drawn.events.any(func(event: ZonesEventData) -> bool: return event.kind == ZonesEventData.Kind.LAST_NIGHT and event.is_haunted):
		_dress(LastNight.read())


# Si veste prima che serva: la prima volta legge i modelli, e si sentirebbe.
func _dress(night: LastNight.Night) -> void:
	if night == null:
		return
	_man = model_scene.instantiate() as TamerModel
	_man.body_shader = body_shader
	# In guardia, e basta: mai il gesto di chi si guarda attorno.
	_man.config = _man.config.duplicate()
	_man.config.resting = TamerModel.GUARD
	_man.config.gesture = TamerModel.GUARD
	_man.config.glance_after = Vector2.ZERO
	add_child(_man)
	_man.set_process(false)
	_man.set_terrain(terrain)
	var wardrobe: GearWardrobeData = _man.wardrobe
	var look: TamerLook = LastNight.look_of(night, wardrobe)
	var its_class: ClassData = LastNight.class_of(night)
	_man.wear_look(look, its_class)
	var worn: Array[GearPieceData] = _man.worn()
	var scarf: Texture2D = look.scarf(its_class, wardrobe)
	_man.paint(&"other_cloth", GearOutfit.sheet(worn, wardrobe.scarves[1] if scarf == wardrobe.scarves[0] else wardrobe.scarves[0]))
	var figure: ArrayMesh = GearOutfit.figure(worn)
	var one: Vector2 = GearOutfit.front_spot(figure, Vector2(-EYES.x, EYES.y))
	var two: Vector2 = GearOutfit.front_spot(figure, EYES)
	_man.paint(&"eye_spots", Vector4(one.x, one.y, two.x, two.y))
	_man.paint(&"sheet_pixels", Vector2(_man.cloth.get_size()))
	_man.set_feet_light(FEET_COLOR, FEET_RADIUS, 1.0)
	_man.visible = false
	_haze = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * HAZE_RADIUS * 2.0
	plane.subdivide_width = HAZE_CUTS
	plane.subdivide_depth = HAZE_CUTS
	_haze.mesh = plane
	_paint = ShaderMaterial.new()
	_paint.shader = haze_shader
	_paint.render_priority = -3
	_paint.set_shader_parameter(&"radius", HAZE_RADIUS)
	TerrainData.teach(terrain, _paint)
	_haze.material_override = _paint
	_haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_haze.extra_cull_margin = 8.0
	_haze.visible = false
	add_child(_haze)


## Da ZonesHaunt.
func on_man_told(at: Vector2, there: float, leaves: bool) -> void:
	if _man == null:
		return
	if there > 0.0 and not _man.visible:
		_man.visible = true
		_man.act(&"", 1.0)
		_man.stand()
		_man.face_now(at.direction_to(Vector2(_tamer.x, _tamer.z)))
	if leaves and not _leaves:
		_man.act_until(TamerModel.STOOP, OFFERED.x, OFFERED.y)
	_leaves = leaves
	_at = at
	_there = there
	_man.visible = there > 0.0
	_haze.visible = there > 0.0
	_man.position = TerrainData.ground(terrain, at)
	_man.paint(&"feet", _man.position.y)
	_man.paint(&"there", there)
	_man.shade(&"gone", 1.0 - there)
	_man.set_feet_light(FEET_COLOR, FEET_RADIUS * there, 1.0)
	_haze.position = Vector3(at.x, 0.0, at.y)
	_paint.set_shader_parameter(&"centre", at)
	_paint.set_shader_parameter(&"there", smoothstep(0.0, 0.6, there))


func on_ordered(toward: Vector2) -> void:
	if _man != null and _man.visible and not _leaves:
		_man.give_order(toward)


func on_light_changed(look: ZonesHourData) -> void:
	if _paint != null:
		_paint.set_shader_parameter(&"day_tint", look.tint)


## Da chi gira una scena; mai da ZonesEventScene, che è fatta per guardarlo.
func on_staged_changed(active: bool) -> void:
	visible = not active


## Da ZonesEventScene: lì il gioco è fermo, ma lui respira.
func on_scene_staged(active: bool) -> void:
	_staged = active


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = at


func man() -> TamerModel:
	return _man


func _process(delta: float) -> void:
	if _man == null or not _man.visible:
		return
	_clock += delta * (1.0 if _staged else _sim_speed)
	_man.on_sim_speed_changed(1.0 if _staged else _sim_speed)
	_man._process(delta)
	_man.look_to(_tamer + Vector3.UP * LOOK_AT)
	_man.paint(&"clock", _clock)
	_paint.set_shader_parameter(&"clock", _clock)
