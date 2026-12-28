class_name Hd2dFilter
extends CanvasLayer
## Il filtro sullo schermo in stile HD-2D (vedi Hd2dConfig): sta sotto tutta
## l'interfaccia, quindi cambia solo il mondo 3D. In Focus si fa più forte e
## accende una pozza di luce sul mostro scelto nella ruota; durante i cut-in
## resta come in Focus. Nella raffica la pozza segue il colpo inquadrato dalla
## camera (mostro e area), e il resto si scurisce. Gira a tempo reale. Solo disegno.

@export var config: Hd2dConfig
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData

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
var _spot_end: Vector2 = Vector2(0.5, 0.5)
# Il colpo inquadrato nella raffica (vuoto = nessuno) e quanto è accesa la sua luce.
var _shot_points: PackedVector2Array = PackedVector2Array()
var _shot_pad: float = 0.0
var _burst: float = 0.0
var _dark: float = 0.0
var _dawn: float = 0.0
var _dimmed: float = 0.0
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
	_burst = move_toward(_burst, 0.0 if _shot_points.is_empty() else 1.0, delta / config.burst_spot_seconds)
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


## Da collegare al segnale shot_framed della camera.
func on_shot_framed(points: PackedVector2Array, pad: float) -> void:
	if not points.is_empty():
		_shot_points = points
		_shot_pad = pad
	else:
		_shot_points = PackedVector2Array()


## Da collegare al segnale spotlight_changed della ruota.
func on_spotlight_changed(monster: int, reach: float) -> void:
	_spotlight = monster
	_reach = reach


## Da collegare al segnale monster_positions_changed della squadra.
func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_monster_positions = positions


## Da collegare al segnale darkened della scena dell'evoluzione: quanto buio in più fuori dalla pozza (0-1).
## Gli occhi rossi dell'orda restano accesi. dawn = la luce si è aperta: niente buio attorno, e tutto più chiaro.
func on_darkened(amount: float, dawn: float) -> void:
	_dark = amount
	_dawn = dawn


## Da collegare al segnale dimmed del gigante: la luna si spegne su tutto lo schermo (0-1). Restano i rossi accesi:
## gli occhi, e il bordo del cerchio da cui uscire.
func on_dimmed(amount: float) -> void:
	_dimmed = amount


func _refresh_target() -> void:
	_focus_target = 1.0 if _focus_open or _cut_in else 0.0


# Dove sta la luce sullo schermo: sul mostro in risalto; mentre si mira è
# grande quanto la gittata.
func _update_spot() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null and not _shot_points.is_empty():
		_update_shot_spot(camera)
		return
	if camera == null or _spotlight < 0 or _spotlight >= _monster_positions.size():
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	var monster: Vector2 = _monster_positions[_spotlight]
	var feet: Vector2 = camera.unproject_position(TerrainData.ground(terrain, monster))
	_spot_uv = feet / view - Vector2(0.0, config.spot_lift)
	_spot_radius = config.spot_radius
	if _reach > 0.0:
		var edge: Vector2 = camera.unproject_position(TerrainData.ground(terrain, monster) + camera.global_basis.x * _reach)
		_spot_radius = maxf(_spot_radius, feet.distance_to(edge) / view.y * config.aim_spot_margin)
		_spot_uv = feet / view
	_spot_end = _spot_uv


# Nella raffica: una pozza allungata tra i due punti più lontani del colpo
# (di solito il mostro e la fine dell'area), larga quanto l'area.
func _update_shot_spot(camera: Camera3D) -> void:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var from: Vector2 = _shot_points[0]
	var to: Vector2 = _shot_points[0]
	var longest: float = -1.0
	for p: Vector2 in _shot_points:
		for q: Vector2 in _shot_points:
			if p.distance_to(q) > longest:
				longest = p.distance_to(q)
				from = p
				to = q
	var start: Vector2 = camera.unproject_position(TerrainData.ground(terrain, from))
	var end: Vector2 = camera.unproject_position(TerrainData.ground(terrain, to))
	var middle: Vector2 = (from + to) * 0.5
	var center: Vector2 = camera.unproject_position(TerrainData.ground(terrain, middle))
	var side: Vector2 = camera.unproject_position(TerrainData.ground(terrain, middle) + camera.global_basis.x * (_shot_pad + config.burst_spot_margin))
	_spot_uv = start / view
	_spot_end = end / view
	_spot_radius = maxf(config.spot_radius, center.distance_to(side) / view.y)


func _apply(focus: float) -> void:
	# La striscia nitida segue la pozza, anche nella raffica.
	var spot_y: float = (_spot_uv.y + _spot_end.y) * 0.5
	_material.set_shader_parameter(&"sharp_center", lerpf(0.5, spot_y, maxf(focus, _burst)))
	_material.set_shader_parameter(&"sharp_half_height", config.sharp_half_height)
	_material.set_shader_parameter(&"blur_ramp", config.blur_ramp)
	_material.set_shader_parameter(&"blur_pixels", lerpf(config.blur_pixels, config.focus_blur_pixels, focus))
	_material.set_shader_parameter(&"bloom_threshold", config.bloom_threshold)
	_material.set_shader_parameter(&"bloom_strength", lerpf(config.bloom_strength, config.focus_bloom_strength, focus))
	_material.set_shader_parameter(&"bloom_pixels", config.bloom_pixels)
	var tint: Color = config.tint.lerp(config.focus_tint, focus)
	tint = tint.lerp(tint * config.dawn_tint, _dawn)
	_material.set_shader_parameter(&"tint", Vector3(tint.r, tint.g, tint.b))
	_material.set_shader_parameter(&"impact", 1.0 if _impact_left > 0.0 else 0.0)
	_material.set_shader_parameter(&"impact_color", Vector3(_impact_color.r, _impact_color.g, _impact_color.b))
	_material.set_shader_parameter(&"impact_threshold", config.impact_threshold)
	_material.set_shader_parameter(&"saturation", config.saturation)
	_material.set_shader_parameter(&"contrast", config.contrast)
	_material.set_shader_parameter(&"vignette", lerpf(config.vignette, config.focus_vignette, focus) * (1.0 - 0.5 * _dawn))
	_material.set_shader_parameter(&"spot_center", _spot_uv)
	_material.set_shader_parameter(&"spot_end", _spot_end)
	_material.set_shader_parameter(&"spot_radius", _spot_radius)
	_material.set_shader_parameter(&"spot_amount", maxf(focus if _spotlight >= 0 or _cut_in else 0.0, _burst))
	_material.set_shader_parameter(&"spot_dim", maxf(config.spot_dim, _dark) * (1.0 - _dawn))
	_material.set_shader_parameter(&"spare_red", 1.0 if _dark > 0.0 else 0.0)
	_material.set_shader_parameter(&"spot_desaturate", config.spot_desaturate * (1.0 - _dawn))
	_material.set_shader_parameter(&"spot_color", Vector3(config.spot_color.r, config.spot_color.g, config.spot_color.b))
	_material.set_shader_parameter(&"dimmed", _dimmed)
	_material.set_shader_parameter(&"spot_warmth", config.spot_warmth)
