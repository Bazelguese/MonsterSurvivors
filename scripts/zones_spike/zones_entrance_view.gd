class_name ZonesEntranceView
extends Node3D
## Quello che si vede solo nelle scene del boss nella tana (quando entra e quando cade): la luce (luna e nebbia, un velo
## sopra il mondo), le bande nere, il nome, "INVIO salta"; e la sciarpa nella terra, che c'è già da quando la
## tana si apre. Solo disegno: i tempi li dà ZonesEntrance.

@export var config: ZonesConfig
@export var scene_config: ZonesEntranceConfig
@export var terrain: TerrainData
@export var light_shader: Shader
@export var scarf_shader: Shader
@export var name_font: Font

const LAYER: int = 60
const NAME_SIZE: int = 112
const NAME_COLOR: Color = Color(0.93, 0.89, 0.8)
const NAME_IN: float = 0.35
const NAME_HIGH: float = 0.735
const SKIP_SIZE: int = 24
const SKIP_COLOR: Color = Color(0.93, 0.89, 0.8, 0.6)
## Un velo di schermo non esce mai dall'inquadratura.
const ALWAYS_SEEN: float = 16000.0

var _light: MeshInstance3D
var _paint: ShaderMaterial = ShaderMaterial.new()
var _scarf: MeshInstance3D
var _cloth: ShaderMaterial = ShaderMaterial.new()
var _sheet: CanvasLayer
var _top: ColorRect
var _bottom: ColorRect
var _black: ColorRect
var _name: Label
var _rule: ColorRect
var _skip: Label
var _shot: ZonesShot
var _playing: bool = false
var _clock: float = 0.0
var _age: float = 0.0
var _share: float = 0.0
var _bars: float = 0.0
var _named: float = -1.0
var _torn: float = -1.0
var _eyes_lit: float = 1.0
# Quanto è nero lo schermo: per l'inquadratura, e perché lo chiede la soglia (ZonesThreshold).
var _shut: float = 0.0
var _dim: float = 0.0
# Se la sciarpa della tana c'era, prima di una scena corta.
var _scarf_was: bool = false


func _ready() -> void:
	_light = MeshInstance3D.new()
	_light.name = "Light"
	_light.mesh = QuadMesh.new()
	_paint.shader = light_shader
	_paint.render_priority = Material.RENDER_PRIORITY_MAX
	_light.material_override = _paint
	_light.extra_cull_margin = ALWAYS_SEEN
	_light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light.visible = false
	add_child(_light)
	var ribbon: PlaneMesh = PlaneMesh.new()
	ribbon.size = Vector2.ONE
	ribbon.subdivide_width = 7
	ribbon.subdivide_depth = 44
	_scarf = MeshInstance3D.new()
	_scarf.name = "Scarf"
	_scarf.mesh = ribbon
	_cloth.shader = scarf_shader
	_cloth.set_shader_parameter(&"tall", scene_config.scarf_tall)
	_cloth.set_shader_parameter(&"wide", scene_config.scarf_wide)
	_scarf.material_override = _cloth
	_scarf.custom_aabb = AABB(Vector3(-2.0, -1.0, -2.0), Vector3(4.0, 4.0, 4.0))
	_scarf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scarf.visible = false
	add_child(_scarf)
	_build_sheet()


func _process(delta: float) -> void:
	_clock += delta
	if _scarf.visible:
		_cloth.set_shader_parameter(&"clock", _clock)
		if _torn >= 0.0:
			_torn += delta
			var gone: float = clampf(_torn / scene_config.scarf_goes_in, 0.0, 1.0)
			_cloth.set_shader_parameter(&"gone", gone * gone)
			_scarf.visible = gone < 1.0
	if not _sheet.visible:
		return
	_age += delta
	_share = move_toward(_share, 1.0 if _playing else 0.0, delta / scene_config.leaves_seconds)
	_bars = move_toward(_bars, 1.0 if _playing else 0.0, delta / scene_config.bars_seconds)
	if _named >= 0.0:
		_named += delta
	_draw_all()
	if not _playing and _share <= 0.0 and _bars <= 0.0 and _dim <= 0.0:
		_sheet.visible = false
		_light.visible = false
		_named = -1.0


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_scarf.position = TerrainData.ground(terrain, config.lair)
	# Il vento viene sempre dalla stessa parte rispetto al varco, da dove la si guarda.
	_scarf.rotation.y = -config.lair.direction_to(config.middle).orthogonal().angle()


func on_opened() -> void:
	_torn = -1.0
	_cloth.set_shader_parameter(&"gone", 0.0)
	_scarf.visible = true


## Da ZonesGiant: il tempo è scaduto ed è sbucato altrove.
func on_surfaced(_center: Vector2) -> void:
	_scarf.visible = false


func on_shot_started(shot: ZonesShot, moon: Vector3, home: Vector2, way: Vector2) -> void:
	if not _playing:
		_playing = true
		_age = 0.0
		# Si apre dal nero: la luce c'è già tutta.
		_share = 1.0
		_bars = 1.0
		_named = -1.0
		_eyes_lit = 1.0
		_scarf_was = _scarf.visible
		_sheet.visible = true
		_light.visible = true
		_name.text = config.boss.title()
		_light.position = TerrainData.ground(terrain, home)
	_shot = shot
	if _torn < 0.0:
		_scarf.visible = shot.has_scarf
	_paint.set_shader_parameter(&"moon", moon)
	_paint.set_shader_parameter(&"disc", shot.moon_size)
	_paint.set_shader_parameter(&"disc_color", shot.moon_color)
	_paint.set_shader_parameter(&"mist", shot.mist)
	_paint.set_shader_parameter(&"rim", shot.rim)
	var key: Vector2 = -way.orthogonal() * shot.key_way.x + way * shot.key_way.z
	_paint.set_shader_parameter(&"key_way", Vector3(key.x, shot.key_way.y, key.y))
	_paint.set_shader_parameter(&"key_color", shot.key_color * shot.key_power)
	_paint.set_shader_parameter(&"glow_reach", shot.glow_reach)
	_paint.set_shader_parameter(&"ground_y", terrain.height_at(home) if terrain != null else 0.0)
	_draw_all()


func on_shot_moved(seconds: float) -> void:
	_shut = 0.0 if _shot.opens_in <= 0.0 else 1.0 - smoothstep(0.15, 1.0, seconds / _shot.opens_in)
	if _shot.black.y > 0.0 and seconds >= _shot.black.x and seconds < _shot.black.y:
		_shut = 1.0
	_black.color.a = maxf(_shut, _dim)
	var dimmed: float = 1.0 if _shot.dark_when.y <= 0.0 else smoothstep(_shot.dark_when.x, _shot.dark_when.y, seconds)
	_paint.set_shader_parameter(&"dark", lerpf(_shot.dark.x, _shot.dark.y, dimmed))
	_paint.set_shader_parameter(&"glow", _eyes_lit * lerpf(_shot.glow.x, _shot.glow.y, clampf(seconds / _shot.seconds, 0.0, 1.0)))
	if _shot.scarf_torn_at > 0.0 and seconds >= _shot.scarf_torn_at and _torn < 0.0:
		_torn = 0.0


## Quanto sono accesi i suoi occhi: da spenti non fanno luce.
func on_eyes_lit(lit: float) -> void:
	_eyes_lit = lit


## Dal corpo del boss: dove sono i suoi occhi, che nel buio fanno luce.
func on_eyes_moved(at: Vector3) -> void:
	_paint.set_shader_parameter(&"glow_at", at)


## Dov'è la fiamma della lanterna del domatore: il filtro la lascia accesa.
func on_lantern_moved(at: Vector3) -> void:
	_paint.set_shader_parameter(&"lamp_at", at)


func on_name_shown() -> void:
	_named = 0.0


## Da ZonesEventScene: il nome dell'evento; e la fine, con la sciarpa della tana com'era.
func on_title_shown(text: String) -> void:
	_name.text = text
	_named = 0.0


func on_scene_closed() -> void:
	var was: bool = _scarf_was
	on_closed(true)
	_scarf.visible = was


func on_closed(at_once: bool) -> void:
	_playing = false
	_scarf.visible = false
	_shut = 0.0
	if at_once:
		_share = 0.0
		_bars = 0.0
		_named = -1.0
		_sheet.visible = false
		_light.visible = false


## Da ZonesThreshold: lo schermo si fa nero (1) o torna.
func on_dimmed(amount: float) -> void:
	_dim = amount
	if amount > 0.0:
		_sheet.visible = true
	_draw_all()


## Da ZonesThreshold: la soglia non si guarda più, la sciarpa resta dov'è.
func on_threshold_closed() -> void:
	on_closed(true)
	_scarf.visible = _torn < 0.0


## Quanto è nero lo schermo (per le prove).
func shown_black() -> float:
	return maxf(_shut, _dim) if _sheet.visible else 0.0


## Quanto si vede la luce della scena, e se c'è la sciarpa (per le prove).
func light_share() -> float:
	return _share if _light.visible else 0.0


func has_scarf() -> bool:
	return _scarf.visible


func shown_name() -> String:
	return _name.text if _named >= 0.0 else ""


# --- Disegno ----------------------------------------------------------------------------

func _build_sheet() -> void:
	_sheet = CanvasLayer.new()
	_sheet.name = "EntranceSheet"
	_sheet.layer = LAYER
	_sheet.visible = false
	add_child(_sheet)
	_top = _rect(Color.BLACK)
	_bottom = _rect(Color.BLACK)
	_name = Label.new()
	_name.add_theme_font_override(&"font", name_font)
	_name.add_theme_font_size_override(&"font_size", NAME_SIZE)
	_name.add_theme_color_override(&"font_color", NAME_COLOR)
	_name.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	_name.add_theme_constant_override(&"shadow_offset_y", 4)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_name)
	_rule = _rect(Color(NAME_COLOR, 0.55))
	_black = _rect(Color(0.0, 0.0, 0.0, 0.0))
	_skip = Label.new()
	_skip.text = "INVIO  salta"
	_skip.add_theme_font_size_override(&"font_size", SKIP_SIZE)
	_skip.add_theme_color_override(&"font_color", SKIP_COLOR)
	_skip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_skip)


func _rect(color: Color) -> ColorRect:
	var rect: ColorRect = ColorRect.new()
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(rect)
	return rect


func _draw_all() -> void:
	_paint.set_shader_parameter(&"clock", _clock)
	_paint.set_shader_parameter(&"strength", smoothstep(0.0, 1.0, _share))
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var band: float = screen.y * scene_config.bars * smoothstep(0.0, 1.0, _bars)
	_top.position = Vector2.ZERO
	_top.size = Vector2(screen.x, band)
	_bottom.position = Vector2(0.0, screen.y - band)
	_bottom.size = Vector2(screen.x, band)
	_black.color.a = maxf(_shut, _dim)
	_black.position = Vector2.ZERO
	_black.size = screen
	var shown: float = 0.0 if _named < 0.0 else clampf(_named / NAME_IN, 0.0, 1.0) * clampf(_share * 3.0 - 2.0, 0.0, 1.0)
	_name.visible = shown > 0.0
	_rule.visible = shown > 0.0
	_name.modulate.a = shown
	_rule.modulate.a = shown
	_name.position = Vector2(0.0, screen.y * NAME_HIGH)
	_name.size = Vector2(screen.x, 130.0)
	var long: float = minf(screen.x * 0.36, 700.0) * (0.4 + 0.6 * ease(clampf(_named / 0.9, 0.0, 1.0), 0.35))
	_rule.position = Vector2((screen.x - long) * 0.5, _name.position.y + 134.0)
	_rule.size = Vector2(long, 2.0)
	_skip.visible = _playing and _shot.skip_shown and _age >= scene_config.skip_text_at
	_skip.modulate.a = clampf((_age - scene_config.skip_text_at) / 0.4, 0.0, 1.0)
	var wide: Vector2 = _skip.get_minimum_size()
	_skip.position = Vector2(screen.x - wide.x - 40.0, screen.y - maxf(band, wide.y) * 0.5 - wide.y * 0.5)
