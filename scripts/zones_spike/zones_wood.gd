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
@export var shape: MapShape
@export var data: WildsLandData
@export var numbers: WildsConfig
@export var camera: Camera3D
## Fin dove, attorno al domatore, le chiome si aprono del tutto, e fin dove un po'.
@export var opening: Vector2 = Vector2(26.0, 38.0)


func _enter_tree() -> void:
	data.plant_in(shape, numbers.trunk_radius)


func _ready() -> void:
	super()
	camera.far = numbers.farthest
	land.on_air_changed(1.0)
	growth.on_air_changed(1.0)
	growth.open_around(opening)


# La terra oltre il bordo, le piante e i sassi sparsi li ha già il Bosco; gli stendardi non ci sono.
func _build_skirt() -> void:
	pass


func _scatter_rocks() -> void:
	pass


func _plant_patches() -> void:
	pass


func _plant_banners() -> void:
	pass


func on_light_changed(look: ZonesHourData) -> void:
	super(look)
	var wild: WildsHourData = look as WildsHourData
	if wild != null:
		land.light(wild)
		growth.light(wild)


func on_tamer_position_changed(at: Vector3) -> void:
	super(at)
	land.on_tamer_position_changed(at)
	growth.on_tamer_position_changed(at)


func on_tilt_changed(tilt_degrees: float) -> void:
	super(tilt_degrees)
	growth.on_tilt_changed(tilt_degrees)


func on_turn_changed(turn_degrees: float) -> void:
	super(turn_degrees)
	land.on_turn_changed(turn_degrees)
	growth.on_turn_changed(turn_degrees)


func on_sim_speed_changed(sim_speed: float) -> void:
	super(sim_speed)
	land.on_sim_speed_changed(sim_speed)
	growth.on_sim_speed_changed(sim_speed)


func _tell_places() -> void:
	super()
	var sick: Array[Vector4] = []
	for k: int in config.strongholds.size():
		var place: StrongholdData = config.strongholds[k]
		sick.append(Vector4(place.center.x, place.center.y, place.radius, HEALED if _reach[k] >= WAVE_END else _reach[k]))
	sick.resize(SICK)
	for material: ShaderMaterial in land.sick_materials() + growth.sick_materials():
		material.set_shader_parameter(&"sick", sick)
