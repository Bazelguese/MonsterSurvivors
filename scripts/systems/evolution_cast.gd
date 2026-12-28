class_name EvolutionCast
extends RefCounted
## Chi recita la scena dell'evoluzione: lo compone EvolutionScene e lo passa a chi disegna (EvolutionView).

var monster: int = -1
var data: MonsterData
var from_stage: int = 0
var to_stage: int = 0
var timing: EvolutionTiming
var shell: EvolutionShellData
## Dove sta, sul terreno, e da che parte guarda sullo schermo.
var at: Vector2 = Vector2.ZERO
var place: Vector3 = Vector3.ZERO
var looks_right: bool = false
## I due corpi, il lato del loro disegno e quanto è grande davvero la figura (unità).
var old_rig: RigData
var new_rig: RigData
var old_side: float = 1.0
var new_side: float = 1.0
var old_size: Vector2 = Vector2.ONE
var new_size: Vector2 = Vector2.ONE


func new_name() -> String:
	return data.name_at(to_stage)


func new_stage() -> StageData:
	return data.stages[to_stage]


## Quanto è grande la figura dentro il suo disegno (larga, alta), con i piedi in fondo.
static func figure_size(rig: RigData, side: float) -> Vector2:
	var left: float = INF
	var right: float = -INF
	var top: float = INF
	for point: Vector3 in rig.points:
		left = minf(left, point.x)
		right = maxf(right, point.x)
		top = minf(top, point.y)
	return Vector2(right - left, rig.picture_size - top) / rig.picture_size * side
