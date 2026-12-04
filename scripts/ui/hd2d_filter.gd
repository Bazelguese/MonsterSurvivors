class_name Hd2dFilter
extends CanvasLayer
## Il filtro sullo schermo in stile HD-2D (vedi Hd2dConfig): sta sotto tutta
## l'interfaccia, quindi cambia solo il mondo 3D. In Focus si fa più forte e
## accende una pozza di luce sul mostro scelto nella ruota; durante i cut-in
## resta come in Focus. Gira a tempo reale. Solo disegno.

@export var config: Hd2dConfig

@onready var _rect: ColorRect = %Screen

var _material: ShaderMaterial
var _focus_target: float = 0.0
var _focus: float = 0.0  # 0 = gioco, 1 = Focus, in mezzo durante i passaggi
var _focus_open: bool = false
var _cut_in: bool = false
var _spotlight: int = -1
var _reach: float = 0.0
var _monster_positions: PackedVector2Array = PackedVector2Array()
# Ultima posizione della luce, per tenerla ferma mentre si spegne.
var _spot_uv: Vector2 = Vector2(0.5, 0.5)
var _spot_radius: float = 0.2
# Fotogramma d'impatto: secondi veri che restano e colore del colpo.
var _impact_left: float = 0.0
var _impact_color: Color = Color.WHITE


func _ready() -> void:
	_material = _rect.material as ShaderMaterial
	_rect.visible = config.enabled
	_apply(0.0)


func _process(delta: float) -> void:
	if not config.enabled:
		return
	_focus = lerpf(_focus, _focus_target, 1.0 - exp(-config.transition_speed * delta))
	if absf(_focus - _focus_target) < 0.002:
		_focus = _focus_target
	_update_spot()
	_impact_left = maxf(_impact_left - delta, 0.0)
	_apply(_focus)


## Da collegare al segnale focus_changed del sistema Tempo.
func on_focus_changed(active: bool) -> void:
	_focus_open = active
	_refresh_target()


## Da collegare al segnale cut_in_changed del sistema Tempo.
func on_cut_in_changed(active: bool) -> void:
	_cut_in = active
	_refresh_target()


## Da collegare al segnale technique_launched della squadra: un fotogramma
## d'impatto a due toni a ogni colpo della raffica.
func on_technique_launched(_slot: int, technique: TechniqueData, _origin: Vector2, _a: Vector2, _b: Vector2) -> void:
	_impact_left = config.impact_seconds
	_impact_color = technique.type.color


## Da collegare al segnale spotlight_changed della ruota.
func on_spotlight_changed(monster: int, reach: float) -> void:
	_spotlight = monster
	_reach = reach


## Da collegare al segnale monster_positions_changed della squadra.
func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_monster_positions = positions


func _refresh_target() -> void:
	_focus_target = 1.0 if _focus_open or _cut_in else 0.0


# Dove sta la luce sullo schermo: sul mostro in risalto; mentre si mira è
# grande quanto la gittata.
func _update_spot() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or _spotlight < 0 or _spotlight >= _monster_positions.size():
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	var monster: Vector2 = _monster_positions[_spotlight]
	var feet: Vector2 = camera.unproject_position(Vector3(monster.x, 0.0, monster.y))
	_spot_uv = feet / view - Vector2(0.0, config.spot_lift)
	_spot_radius = config.spot_radius
	if _reach > 0.0:
		var edge: Vector2 = camera.unproject_position(Vector3(monster.x + _reach, 0.0, monster.y))
		_spot_radius = maxf(_spot_radius, feet.distance_to(edge) / view.y * config.aim_spot_margin)
		_spot_uv = feet / view


func _apply(focus: float) -> void:
	_material.set_shader_parameter(&"sharp_center", lerpf(0.5, _spot_uv.y, focus))
	_material.set_shader_parameter(&"sharp_half_height", config.sharp_half_height)
	_material.set_shader_parameter(&"blur_ramp", config.blur_ramp)
	_material.set_shader_parameter(&"blur_pixels", lerpf(config.blur_pixels, config.focus_blur_pixels, focus))
	_material.set_shader_parameter(&"bloom_threshold", config.bloom_threshold)
	_material.set_shader_parameter(&"bloom_strength", lerpf(config.bloom_strength, config.focus_bloom_strength, focus))
	_material.set_shader_parameter(&"bloom_pixels", config.bloom_pixels)
	var tint: Color = config.tint.lerp(config.focus_tint, focus)
	_material.set_shader_parameter(&"tint", Vector3(tint.r, tint.g, tint.b))
	_material.set_shader_parameter(&"impact", 1.0 if _impact_left > 0.0 else 0.0)
	_material.set_shader_parameter(&"impact_color", Vector3(_impact_color.r, _impact_color.g, _impact_color.b))
	_material.set_shader_parameter(&"impact_threshold", config.impact_threshold)
	_material.set_shader_parameter(&"saturation", config.saturation)
	_material.set_shader_parameter(&"contrast", config.contrast)
	_material.set_shader_parameter(&"vignette", lerpf(config.vignette, config.focus_vignette, focus))
	_material.set_shader_parameter(&"spot_center", _spot_uv)
	_material.set_shader_parameter(&"spot_radius", _spot_radius)
	_material.set_shader_parameter(&"spot_amount", focus if _spotlight >= 0 or _cut_in else 0.0)
	_material.set_shader_parameter(&"spot_dim", config.spot_dim)
	_material.set_shader_parameter(&"spot_desaturate", config.spot_desaturate)
	_material.set_shader_parameter(&"spot_color", Vector3(config.spot_color.r, config.spot_color.g, config.spot_color.b))
	_material.set_shader_parameter(&"spot_warmth", config.spot_warmth)
