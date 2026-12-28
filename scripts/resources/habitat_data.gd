class_name HabitatData
extends Resource
## Il posto dove vive una creatura, uno per elemento (scelto da Davide il 2026-12-28: "un habitat per tipo, non a
## testa"): il modello (tools/habitat_model.py), le luci, la sua giornata e da dove la telecamera ci arriva. Li
## scrive tools/habitat_days.py: si cambiano lì.

@export var element: TypeData
## Il percorso, non il modello: si legge solo quando serve.
@export_file("*.glb") var model: String = ""
@export_group("Il terreno")
@export var ground_from: Vector2 = Vector2.ZERO
@export var ground_step: float = 0.5
@export var ground_wide: int = 0
@export var ground: PackedFloat32Array = PackedFloat32Array()
@export_group("L'aria e la luce")
@export var sky: Color = Color.BLACK
@export var ambient: Color = Color.WHITE
@export var ambient_energy: float = 1.0
@export var fog: Color = Color.BLACK
@export var fog_density: float = 0.01
@export var lights: Array[HabitatLight] = []
@export var glows: Array[HabitatGlow] = []
@export var motes: Array[HabitatMotes] = []
## La luna: dove, e quanto è grande (0 = non si vede).
@export var moon: Vector3 = Vector3.ZERO
@export var moon_size: float = 0.0
@export var moon_color: Color = Color.WHITE
@export_group("L'acqua")
@export var has_water: bool = false
@export var has_fall: bool = false
@export var fall: Vector2 = Vector2.ZERO
@export_group("La giornata")
@export var day: Array[HabitatStep] = []
## Quello che salta via quando mangia o scava.
@export var crumbs: Color = Color(0.35, 0.27, 0.22)
## Il suo letto.
@export var nest: Vector3 = Vector3.ZERO
## Dove si mette a provare le mosse.
@export var stand: Vector3 = Vector3.ZERO
@export_group("La ripresa")
@export var arrive_eye: Vector3 = Vector3(0.0, 2.6, 8.4)
@export var arrive_look: Vector3 = Vector3(0.0, 2.0, -3.0)
@export var arrive_fov: float = 50.0
## Quanto sta lontana da lei mentre la segue, e quanto più in alto.
@export var near: float = 4.0
@export var rise: float = 0.5
@export_group("Il suono")
@export var sound: SoundData
@export var sound_level: float = 0.0


## La quota del terreno in quel punto.
func ground_at(x: float, z: float) -> float:
	if ground_wide < 2:
		return 0.0
	var tall: int = ground.size() / ground_wide
	var across: float = clampf((x - ground_from.x) / ground_step, 0.0, ground_wide - 1.001)
	var along: float = clampf((z - ground_from.y) / ground_step, 0.0, tall - 1.001)
	var i: int = int(across)
	var j: int = int(along)
	var near_row: float = lerpf(ground[j * ground_wide + i], ground[j * ground_wide + i + 1], across - i)
	var far_row: float = lerpf(ground[(j + 1) * ground_wide + i], ground[(j + 1) * ground_wide + i + 1], across - i)
	return lerpf(near_row, far_row, along - j)


## Quel posto, coi piedi per terra (se non ha già una quota sua).
func planted(at: Vector3) -> Vector3:
	return at if absf(at.y) > 0.001 else Vector3(at.x, ground_at(at.x, at.z), at.z)
