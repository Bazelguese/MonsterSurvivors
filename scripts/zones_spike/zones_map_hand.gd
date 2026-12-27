class_name ZonesMapHand
extends Node3D
## Le mani del domatore sul libro della mappa: l'indice della destra è il puntatore, col braccio che
## esce sempre dal basso; la sinistra regge il libro da sotto, col pollice sulla pagina. Sono proprio
## le sue, prese dal modello della partita (ZonesMapArm), con la stessa luce. La destra sta in un mondo
## suo, disegnato sopra ai cartellini: nel libro c'è solo la sua ombra. La sinistra sta nel libro, che la copre. Dove puntare lo dice ZonesMap. Va col tempo vero.

const CONFIG: ZonesMapConfig = preload("res://data/config/zones_map.tres")

var _right: MeshInstance3D
var _left: MeshInstance3D
## La destra nel mondo del libro: lì fa solo ombra.
var _shade: MeshInstance3D
var _goal: Vector3 = Vector3.ZERO
var _at: Vector3 = Vector3.ZERO
var _lift: float = 0.0
## Quanto sono sulla pagina: 0 = fuori, sotto lo schermo.
var _here: float = 0.0
var _tap: float = 0.0
var _clock: float = 0.0


## stage = il mondo del libro.
func setup(stage: Node3D) -> void:
	_right = MeshInstance3D.new()
	_right.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_right)
	_shade = MeshInstance3D.new()
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	stage.add_child(_shade)
	_left = MeshInstance3D.new()
	stage.add_child(_left)
	place(0.0)


## Le mani di quello che il domatore ha addosso.
func dress(model: TamerModel) -> void:
	var cloth: ShaderMaterial = model.body().material_override.duplicate() as ShaderMaterial
	cloth.next_pass = null
	for tone: StringName in [&"tone_dark", &"tone_middle", &"tone_light"]:
		cloth.set_shader_parameter(tone, (cloth.get_shader_parameter(tone) as Color) * CONFIG.arm_light)
	_right.mesh = ZonesMapArm.of(model, "R", true)
	_left.mesh = ZonesMapArm.of(model, "L", false)
	_shade.mesh = ZonesMapArm.of(model, "R", true, false)
	_right.material_override = cloth
	_left.material_override = cloth


## Punta lì (la punta dell'indice). now = subito, senza andarci.
func point(at: Vector3, now: bool = false) -> void:
	_goal = at
	if now:
		_at = at


## Un colpetto: ha scelto qualcosa.
func tap() -> void:
	_tap = 1.0


## Quanto sono sulla pagina, da 0 (fuori) a 1.
func place(share: float) -> void:
	_here = share
	for view: MeshInstance3D in [_right, _left, _shade]:
		view.visible = share > 0.0


## Per le prove: dov'è la punta dell'indice, e fin dove arriva il braccio.
func tip() -> Vector3:
	return _right.position


func shoulder() -> Vector3:
	return _right.transform * Vector3(0.0, 0.0, _right.mesh.get_aabb().end.z)


func meshes() -> Array[Mesh]:
	return [_right.mesh, _left.mesh]


func left_points() -> PackedVector3Array:
	return _left.transform * _left.mesh.get_faces()


func cloth() -> Texture2D:
	return (_right.material_override as ShaderMaterial).get_shader_parameter(&"cloth") as Texture2D


func advance(delta: float) -> void:
	_clock += delta
	var before: Vector3 = _at
	_at = _at.lerp(_goal, 1.0 - exp(-CONFIG.hand_follow * delta))
	# Più va in fretta più si alza, e poi si riposa sulla pagina.
	var speed: float = before.distance_to(_at) / maxf(delta, 0.0001)
	_lift = lerpf(_lift, minf(speed * CONFIG.hand_lift, CONFIG.hand_lift_most), 1.0 - exp(-10.0 * delta))
	_tap = maxf(_tap - delta / CONFIG.hand_tap_seconds, 0.0)
	var away: float = 1.0 - _here
	var from: Vector3 = Vector3(CONFIG.shoulder.x, 0.0, CONFIG.shoulder.y)
	var spot: Vector3 = _at + Vector3(0.0, _lift + 0.008 * sin(_clock * 1.6), 0.0)
	var way: Vector3 = (from - spot) * Vector3(1.0, 0.0, 1.0)
	var slope: float = CONFIG.hand_slope + 8.0 * sin(_tap * PI)
	_right.basis = Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.RIGHT, -deg_to_rad(slope))
	_right.position = spot + way.normalized() * away * CONFIG.hand_away + Vector3.UP * away
	_shade.transform = _right.transform
	# Il palmo in su: gira attorno alle dita.
	_left.basis = Basis(Vector3.UP, deg_to_rad(CONFIG.left_turn)) * Basis(Vector3.RIGHT, deg_to_rad(CONFIG.left_slope)) * Basis(Vector3.BACK, PI)
	_left.position = CONFIG.left_at + Vector3(-1.0, -0.6, 1.0) * away * 2.5
