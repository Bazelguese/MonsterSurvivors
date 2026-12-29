class_name ZonesWood
extends ZonesMoor
## Il Bosco vecchio di notte da vedere (docs/superpowers/specs/2026-12-28-notte-nel-bosco-design.md). La terra, gli
## alberi e le piante sono quelli della Terra intatta (WildsLand, WildsGrowth); della brughiera restano le
## costruzioni dei luoghi e della tana. Le roccaforti sono malate, e liberate guariscono. Qui si
## aggiungono anche i tronchi alla forma, prima che gli altri sistemi la leggano.

## Quante terre malate si disegnano insieme, come in wilds.gdshaderinc.
const SICK: int = 5
## Finita l'onda non resta più niente di malato, nemmeno gli alberi attorno.
const HEALED: float = 999.0

@export var land: WildsLand
@export var growth: WildsGrowth
@export var glimmer: WildsGlimmer
@export var shape: MapShape
@export var data: WildsLandData
@export var numbers: WildsConfig
@export var camera: Camera3D
## Fin dove, attorno al domatore, le chiome si aprono del tutto, e fin dove un po'.
@export var opening: Vector2 = Vector2(26.0, 38.0)

## I varchi chiusi di notte: x, z e a che distanza dal loro centro passa la linea dove ci si ferma (come
## wood_walk di tools/wilds_bake.py).
@export var shut: PackedVector3Array = PackedVector3Array([Vector3(-460.0, 380.0, 48.0)])

## La frana di un varco: ogni quante unità un masso, quanto in là dalla linea, e i rami che la chiudono.
const SHUT_STEP: float = 2.3
const SHUT_BACK: float = 2.6
const SHUT_BRANCHES: int = 2

var _look: ZonesHourData


func _enter_tree() -> void:
	data.plant_in(shape, numbers.trunk_radius, true)


func _ready() -> void:
	super()
	camera.far = numbers.farthest
	_catch_up.call_deferred()


# La terra è pronta dopo di noi: quello che si è detto finora non l'ha sentito.
func _catch_up() -> void:
	_tell_pools()
	_tell_places()
	if _look != null:
		on_light_changed(_look)
	land.on_air_changed(1.0)
	growth.on_air_changed(1.0)
	growth.open_around(opening)


# La terra oltre il bordo, le piante e i sassi sparsi li ha già il Bosco; gli stendardi non ci sono.
func _build_skirt() -> void:
	pass


func _scatter_rocks() -> void:
	for gate: Vector3 in shut:
		_close(gate)


func _plant_patches() -> void:
	pass


func _plant_banners() -> void:
	pass


# L'Albero padre no: è troppo grande e antico, non brucia e non si infesta.
func _changing() -> Array[ShaderMaterial]:
	return land.grounds() + growth.sick_materials()


func _grounds_shown() -> Array[ShaderMaterial]:
	return land.grounds()


func on_light_changed(look: ZonesHourData) -> void:
	super(look)
	var wild: WildsHourData = look as WildsHourData
	_look = look
	if wild != null:
		land.light(wild)
		growth.light(wild)
		glimmer.light(wild)


func on_tamer_position_changed(at: Vector3) -> void:
	super(at)
	land.on_tamer_position_changed(at)
	growth.on_tamer_position_changed(at)
	glimmer.on_tamer_position_changed(at)


func on_tilt_changed(tilt_degrees: float) -> void:
	super(tilt_degrees)
	growth.on_tilt_changed(tilt_degrees)
	glimmer.on_tilt_changed(tilt_degrees)


func on_turn_changed(turn_degrees: float) -> void:
	super(turn_degrees)
	land.on_turn_changed(turn_degrees)
	growth.on_turn_changed(turn_degrees)
	glimmer.on_turn_changed(turn_degrees)


func on_sim_speed_changed(sim_speed: float) -> void:
	super(sim_speed)
	land.on_sim_speed_changed(sim_speed)
	growth.on_sim_speed_changed(sim_speed)
	glimmer.on_sim_speed_changed(sim_speed)


## Anche tronchi, chiome e piante si aprono davanti a chi si guarda in una scena.
func on_grass_parted(at: Vector2, way: Vector2, radius: float, amount: float) -> void:
	super(at, way, radius, amount)
	var heart: Vector3 = TerrainData.ground(terrain, at, 0.7)
	growth.on_grass_parted(heart, way, radius, amount)
	# L'Albero padre è della terra, non della crescita.
	land.tree_material.set_shader_parameter(&"parted_at", heart)
	land.tree_material.set_shader_parameter(&"parted_wide", radius * 0.75 * amount)


func on_storm_moved(center: Vector2, radius: float, strength: float) -> void:
	super(center, radius, strength)
	_tell_wild(&"storm", Vector4(center.x, center.y, radius, strength) if strength > 0.0 else Vector4.ZERO)


func on_flash_changed(light: float) -> void:
	if light != _flash:
		_tell_wild(&"storm_flash", light)
	super(light)


# A tutto quello che è della Terra intatta: terra, acqua, pietre, alberi e piante.
func _tell_wild(name_: StringName, value: Variant) -> void:
	for material: ShaderMaterial in land.all_materials() + growth.sick_materials() + glimmer.materials():
		material.set_shader_parameter(name_, value)


func _tell_pools() -> void:
	super()
	for material: ShaderMaterial in land.sick_materials() + growth.sick_materials():
		material.set_shader_parameter(&"pools", _pools)


func _tell_places() -> void:
	super()
	var sick: Array[Vector4] = []
	for k: int in config.strongholds.size():
		var place: StrongholdData = config.strongholds[k]
		sick.append(Vector4(place.center.x, place.center.y, place.radius, HEALED if _reach[k] >= WAVE_END else _reach[k]))
	sick.resize(SICK)
	for material: ShaderMaterial in land.sick_materials() + growth.sick_materials() + glimmer.materials():
		material.set_shader_parameter(&"sick", sick)


# Massi in tre file e rami intrecciati, dove il bordo di notte taglia la strada.
func _close(gate: Vector3) -> void:
	var middle: Vector2 = Vector2(gate.x, gate.y)
	var line: PackedVector2Array = shape.stop_line()
	for k: int in line.size() - 1:
		var from: Vector2 = line[k]
		var to: Vector2 = line[k + 1]
		if absf(from.distance_to(middle) - gate.z) > 3.0 or absf(to.distance_to(middle) - gate.z) > 3.0:
			continue
		var count: int = maxi(roundi(from.distance_to(to) / SHUT_STEP), 1)
		for n: int in count:
			var at: Vector2 = from.lerp(to, float(n) / count)
			var back: Vector2 = at.direction_to(middle)
			for row: int in 3:
				var spot: Vector2 = at + back * (SHUT_BACK + row * 2.4) + back.orthogonal() * _rng.randf_range(-0.9, 0.9)
				rock(boulder_shapes[_rng.randi() % boulder_shapes.size()], spot, _rng.randf() * TAU, Vector3(1.7, 1.5 + row * 0.8, 1.7) * _rng.randf_range(0.8, 1.25))
			for b: int in SHUT_BRANCHES:
				var tilt: Basis = Basis.from_euler(Vector3(_rng.randf_range(0.5, 1.2) * (1.0 if b == 0 else -1.0), _rng.randf() * TAU, 0.0))
				piece(branch, at + back * _rng.randf_range(1.4, 4.0), 1.5, tilt.scaled_local(Vector3(0.55, _rng.randf_range(4.0, 6.5), 0.55)), false)
