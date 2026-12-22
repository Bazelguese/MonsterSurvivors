class_name SpriteShadeConfig
extends Resource
## Ombre a terra e luce degli effetti su mostri, nemici e domatore: è quello
## che fa sembrare le figure piatte dentro il mondo e non appoggiate sopra.
## I valori veri sono in data/config/sprite_shade.tres.

@export_group("Ombre")
## Da che parte e quanto si allunga l'ombra: di quanto si sposta sul terreno
## (x = verso destra, y = verso chi guarda) per ogni unità di altezza della figura.
@export var shadow_reach: Vector2 = Vector2.ZERO
## Colore dell'ombra; l'alfa dice quanto è scura (0 = non si vede).
@export var shadow_color: Color = Color(0.0, 0.0, 0.0, 0.3)
## A che altezza sta, in unità: un filo sopra il terreno, sotto gli effetti a terra.
@export var ground_height: float = 0.02
## Sulle colline: quanto in più sta sopra il terreno, e in quante parti si
## divide per lato per piegarsi sul pendio.
@export var hill_lift: float = 0.03
@export var hill_cuts: int = 3

@export_group("Luce degli effetti")
## Quanto la luce di uno scoppio o di un fulmine accende le figure vicine
## (0 = niente, 1 = le porta quasi al colore della luce).
@export_range(0.0, 2.0, 0.05) var light_gain: float = 0.0


## Applica ombra e inclinazione a un materiale d'ombra (shadow_cast.gdshaderinc).
func apply_shadow(material: ShaderMaterial, tilt_degrees: float) -> void:
	material.set_shader_parameter(&"shadow_reach", shadow_reach)
	material.set_shader_parameter(&"shadow_color", shadow_color)
	material.set_shader_parameter(&"ground_height", ground_height)
	set_tilt(material, tilt_degrees)


## Prepara un riquadro d'ombra alle colline: diviso in quadretti, così si piega.
func bend_shadow(quad: QuadMesh, material: ShaderMaterial, terrain: TerrainData) -> void:
	var cuts: int = hill_cuts if terrain != null else 0
	if quad.subdivide_width != cuts:
		quad.subdivide_width = cuts
		quad.subdivide_depth = cuts
	material.set_shader_parameter(&"ground_height", ground_height + (hill_lift if terrain != null else 0.0))


## Dice a un materiale d'ombra quanto è girata la figura a destra o sinistra
## (come la camera, solo nel Focus e nella raffica).
static func set_turn(material: ShaderMaterial, turn_degrees: float) -> void:
	var r: float = deg_to_rad(turn_degrees)
	material.set_shader_parameter(&"view_turn", Vector2(sin(r), cos(r)))


## Dice a un materiale d'ombra quanto è inclinata la figura (come la camera).
## Per una figura dritta in piedi: 0.
static func set_tilt(material: ShaderMaterial, tilt_degrees: float) -> void:
	var lean: float = deg_to_rad(tilt_degrees)
	material.set_shader_parameter(&"view_tilt", Vector2(sin(lean), cos(lean)))
