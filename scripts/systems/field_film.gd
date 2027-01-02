class_name FieldFilm
extends RefCounted
## Una scelta girata dove si gioca: la parte in comune fra il patto (PactFilm) e i premi (PrizeFilm), due pezzi del
## regista delle carte (CardScene), che presta a tutti e due telecamera e segnali. Solo conti, tempo vero.

var _scene: CardScene
var _on: bool = false


func is_on() -> bool:
	return _on


## Un passo, prima che la telecamera si muova.
func advance(_delta: float) -> void:
	pass


## Quanto è buio il resto, e quanto poi si illumina tutto (0-1).
func darkness() -> float:
	return 0.0


func dawn() -> float:
	return 0.0


## Quanto trema la telecamera adesso, e quanto ondeggia (giro, inclinazione).
func jolt(_seconds: float) -> Vector3:
	return Vector3.ZERO


func sway() -> Vector2:
	return Vector2.ZERO


## Le luci, per l'orda e chi sta vicino.
func shine(_spots: PackedVector3Array, _glows: PackedVector3Array) -> void:
	pass


static func shaken(seconds: float, amount: float) -> Vector3:
	return Vector3(sin(seconds * 71.0), sin(seconds * 83.0 + 1.0), 0.0) * amount


# Il punto look sta sopra il centro di up parti dello schermo: sotto ci sono le scritte.
func _make_view(look: Vector3, tilt: float, turn: float, distance: float, lens: float, up: float) -> CardScene.View:
	var view: CardScene.View = CardScene.View.new()
	view.look = look - Vector3.UP * distance * tan(deg_to_rad(lens * 0.5)) * 2.0 * up
	view.tilt = tilt
	view.turn = turn
	view.distance = distance
	view.lens = lens
	return view


# Cosa si guarda: gli altri si fanno trasparenti davanti, erba e bandiere si aprono.
func _frame(points: PackedVector2Array, pad: float, clear: float, front_gap: float, part_radius: float) -> void:
	_scene.trial_framed.emit(points, pad)
	_scene.front_cleared.emit(clear, front_gap)
	var goal: CardScene.View = _scene.goal()
	var way: Basis = Basis(Vector3.UP, deg_to_rad(goal.turn))
	_scene.part_grass(points[0].lerp(points[-1], 0.5), Vector2(way.z.x, way.z.z) * goal.distance * 1.1, part_radius + points[0].distance_to(points[-1]) * 0.5)


# Lì non ci può stare nessuno: dentro una pietra, o dove non si cammina. 0 = ci si sta.
func _stuck(at: Vector2, boxes: Array[Transform3D]) -> float:
	var feet: Vector3 = _ground(at, 0.15)
	var cost: float = SightLine.boxed(feet + Vector3.UP * 1.7, PackedVector3Array([feet]), boxes)
	if _scene.map_shape != null and not _scene.map_shape.is_free(at, false):
		cost += 1.0
	return cost


func _ground(at: Vector2, high: float = 0.0) -> Vector3:
	return TerrainData.ground(_scene.terrain, at, high)
