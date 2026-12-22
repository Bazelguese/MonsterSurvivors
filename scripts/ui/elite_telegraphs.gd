class_name EliteTelegraphs
extends Node3D
## Le aree segnate a terra degli attacchi degli élite (fase 3, passo E3): un
## fondo rosso-viola tenue, il bordo, e dentro una parte più forte che si
## riempie mentre il colpo si carica (i cerchi dal centro verso il bordo,
## linee e coni dall'élite in avanti); verso la fine il bordo lampeggia.
## Quando il colpo parte o si perde, l'area sparisce (l'effetto del colpo lo
## disegna AttackEffects). Tutto arriva dal sistema EliteAttacks coi suoi
## segnali. Le aree stanno sul terreno, nel mondo: restano al loro posto
## qualunque sia l'inclinazione della camera. La carica scorre in secondi di
## gioco: in Focus rallenta come tutto il resto.

@export var config: EliteAttacksConfig
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData

@onready var _shapes: MeshInstance3D = %Shapes

var _mesh: ImmediateMesh
var _sim_speed: float = 1.0
## numero dell'attacco -> {shape, a, b, size, seconds, age}
var _areas: Dictionary = {}
var _drawn_empty: bool = true


func _ready() -> void:
	_mesh = ImmediateMesh.new()
	_shapes.mesh = _mesh


func _process(delta: float) -> void:
	if _areas.is_empty():
		if not _drawn_empty:
			_mesh.clear_surfaces()
			_drawn_empty = true
		return
	var sim_delta: float = delta * _sim_speed
	_mesh.clear_surfaces()
	for area: Dictionary in _areas.values():
		area["age"] = minf(area["age"] + sim_delta, area["seconds"])
		_draw_area(area)
	_drawn_empty = false


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale attack_telegraphed di EliteAttacks.
func on_attack_telegraphed(attack: int, _elite: int, _technique: TechniqueData, shape: TechniqueData.Shape, a: PackedVector2Array, b: PackedVector2Array, size: float, seconds: float) -> void:
	_areas[attack] = {"shape": shape, "a": a, "b": b, "size": size, "seconds": maxf(seconds, 0.001), "age": 0.0}


## Da collegare al segnale attack_landed di EliteAttacks.
func on_attack_landed(attack: int, _elite: int, _technique: TechniqueData, _shape: TechniqueData.Shape, _a: PackedVector2Array, _b: PackedVector2Array, _size: float, _color: Color, _hit_tamer: bool) -> void:
	_areas.erase(attack)


## Da collegare al segnale attack_cancelled di EliteAttacks.
func on_attack_cancelled(attack: int, _elite: int) -> void:
	_areas.erase(attack)


## Le aree segnate adesso, per le scene di prova: numero dell'attacco, forma,
## punti, grandezza e quanto è carica (da 0 a 1).
func shown_areas() -> Array[Dictionary]:
	var shown: Array[Dictionary] = []
	for attack: int in _areas:
		var area: Dictionary = _areas[attack]
		shown.append({"attack": attack, "shape": area["shape"], "a": area["a"], "b": area["b"], "size": area["size"], "progress": area["age"] / area["seconds"]})
	return shown


## I punti disegnati adesso (per le scene di prova: devono stare tutti sul terreno).
func drawn_points() -> PackedVector3Array:
	var points: PackedVector3Array = PackedVector3Array()
	for surface: int in _mesh.get_surface_count():
		var arrays: Array = _mesh.surface_get_arrays(surface)
		points.append_array(arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	return points


func _draw_area(area: Dictionary) -> void:
	var color: Color = config.telegraph_color
	var progress: float = area["age"] / area["seconds"]
	var border: float = config.telegraph_border_alpha
	if progress >= config.telegraph_blink_from and config.telegraph_blink_hz > 0.0:
		# Sta per partire: il bordo lampeggia.
		border *= 0.55 + 0.45 * cos(area["age"] * TAU * config.telegraph_blink_hz)
	var a: PackedVector2Array = area["a"]
	var b: PackedVector2Array = area["b"]
	var size: float = area["size"]
	for k: int in a.size():
		var edge: PackedVector2Array
		match area["shape"]:
			TechniqueData.Shape.LINE:
				GroundShapes.strip(_mesh, a[k], b[k], size, color, config.telegraph_base_alpha, 0.0, terrain)
				if progress > 0.0:
					GroundShapes.strip(_mesh, a[k], a[k].lerp(b[k], progress), size, color, config.telegraph_fill_alpha, 0.0, terrain)
				edge = GroundShapes.strip_points(a[k], b[k], size)
			TechniqueData.Shape.CONE:
				var reach: float = a[k].distance_to(b[k])
				var direction: Vector2 = (b[k] - a[k]).normalized()
				GroundShapes.sector(_mesh, a[k], direction, reach, size, color, config.telegraph_base_alpha, 0.0, terrain)
				if progress > 0.0:
					GroundShapes.sector(_mesh, a[k], direction, reach * progress, size, color, config.telegraph_fill_alpha, 0.0, terrain)
				edge = GroundShapes.sector_points(a[k], direction, reach, size)
			_:
				GroundShapes.circle(_mesh, a[k], size, color, config.telegraph_base_alpha, 0.0, terrain)
				if progress > 0.0:
					GroundShapes.circle(_mesh, a[k], size * progress, color, config.telegraph_fill_alpha, 0.0, terrain)
				edge = GroundShapes.circle_points(a[k], size)
		GroundShapes.band(_mesh, edge, true, config.telegraph_border_width, Color(color.lerp(Color.WHITE, 0.25), border), terrain)
