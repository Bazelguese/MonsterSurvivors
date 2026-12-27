class_name ZonesMapHand
extends Node3D
## Il puntatore della mappa: la mano del domatore col guanto che indossa (ZonesMapGlove), con la luce della
## partita. Sta in un mondo suo, disegnato sopra a tutto; nel libro c'è solo la sua ombra. Dove puntare lo
## dice ZonesMap. Va col tempo vero.

const CONFIG: ZonesMapConfig = preload("res://data/config/zones_map.tres")

var _glove: MeshInstance3D
## La mano nel mondo del libro: lì fa solo ombra.
var _shade: MeshInstance3D
var _goal: Vector3 = Vector3.ZERO
var _at: Vector3 = Vector3.ZERO
var _follow: float = 0.0
var _lift: float = 0.0
## Quanto c'è: 0 = non ancora.
var _here: float = 0.0
var _tap: float = 0.0


## stage = il mondo del libro.
func setup(stage: Node3D) -> void:
	_glove = MeshInstance3D.new()
	_glove.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glove)
	_shade = MeshInstance3D.new()
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	stage.add_child(_shade)
	place(0.0)


## La mano di quello che il domatore ha addosso.
func dress(model: TamerModel) -> void:
	var cloth: ShaderMaterial = model.body().material_override.duplicate() as ShaderMaterial
	cloth.next_pass = null
	for tone: StringName in [&"tone_dark", &"tone_middle", &"tone_light"]:
		cloth.set_shader_parameter(tone, (cloth.get_shader_parameter(tone) as Color) * CONFIG.hand_light)
	_glove.mesh = ZonesMapGlove.of(model)
	_glove.material_override = cloth
	_shade.mesh = _glove.mesh


## Punta lì (la punta dell'indice), andandoci: è chi usa i tasti.
func point(at: Vector3, now: bool = false) -> void:
	_goal = at
	_follow = CONFIG.hand_follow
	if now:
		_at = at


## Sta sotto al mouse, come un cursore.
func lead(at: Vector3) -> void:
	_goal = at
	_follow = CONFIG.mouse_follow


## Un colpetto: ha scelto qualcosa.
func tap() -> void:
	_tap = 1.0


## Quanto c'è, da 0 a 1.
func place(share: float) -> void:
	_here = share
	_glove.visible = share > 0.0
	_shade.visible = share > 0.5


func here() -> float:
	return _here


## Per le prove: dov'è la punta dell'indice, la forma e il tessuto.
func tip() -> Vector3:
	return _glove.position


func mesh() -> Mesh:
	return _glove.mesh


func shape() -> PackedVector3Array:
	return _glove.transform * _glove.mesh.get_faces()


func cloth() -> Texture2D:
	return (_glove.material_override as ShaderMaterial).get_shader_parameter(&"cloth") as Texture2D


func advance(delta: float) -> void:
	var before: Vector3 = _at
	_at = _at.lerp(_goal, 1.0 - exp(-_follow * delta))
	# Coi tasti si alza andando da una cosa all'altra; col mouse no, se no la punta non starebbe sul puntatore.
	var speed: float = before.distance_to(_at) / maxf(delta, 0.0001) if _follow < CONFIG.mouse_follow else 0.0
	_lift = lerpf(_lift, minf(speed * CONFIG.hand_lift, CONFIG.hand_lift_most), 1.0 - exp(-10.0 * delta))
	_tap = maxf(_tap - delta / CONFIG.hand_tap_seconds, 0.0)
	_glove.basis = Basis(Vector3.UP, deg_to_rad(CONFIG.hand_turn)) * Basis(Vector3.RIGHT, deg_to_rad(CONFIG.hand_slope - 8.0 * sin(_tap * PI)))
	_glove.position = _at + Vector3.UP * _lift + _glove.basis.z * (1.0 - _here) * CONFIG.hand_away
	_shade.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(CONFIG.hand_turn)), _glove.position)
