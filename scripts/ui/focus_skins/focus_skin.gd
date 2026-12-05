class_name FocusSkin
extends Control
## Una "veste" del Focus da provare (2026-12-05, secondo giro: Davide voleva
## animazioni tra una fase e l'altra e uno stile solo). La veste guarda il
## Focus vero a ogni fotogramma (data, riempito da focus_skins_test.gd) e
## anima da sola i passaggi: si apre, diventa il menu, si richiude nella mira,
## manda la tecnica nella coda, si trasforma nella presentazione, accompagna
## la raffica. Solo disegno; ogni direzione è una sottoclasse.
##
## data: state ("idle", "menu", "aim", "present", "burst"), monsters (name,
## sprite, faces_right, color, element, status, can, queued, world), current,
## rows (key, name, color, element, status, available, queued, cost, info),
## cursor, queue / sequence (technique, monster, name, sprite, faces_right,
## color, element, cost), queue_size, focus, focus_max, subject_world,
## present (0-1 durante la presentazione), aim (technique, color, element,
## shape, a, b, radius, width, range, info, cost, from), burst (shot, strike,
## windup, monster, technique, color, at).

var data: Dictionary = {}
var _clock: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if not visible or data.is_empty():
		return
	_clock += delta
	advance(delta)
	queue_redraw()


func _draw() -> void:
	if data.is_empty():
		return
	draw_skin()


## Fa avanzare le animazioni (secondi veri).
func advance(_delta: float) -> void:
	pass


func draw_skin() -> void:
	pass


# --- aiuti comuni ---------------------------------------------------------------

func _camera() -> Camera3D:
	return get_viewport().get_camera_3d()


## Si avvicina a target in fretta e poi piano (passaggi morbidi).
static func approach(value: float, target: float, speed: float, delta: float) -> float:
	return lerpf(value, target, 1.0 - exp(-speed * delta))


static func approach_v(value: Vector2, target: Vector2, speed: float, delta: float) -> Vector2:
	return value.lerp(target, 1.0 - exp(-speed * delta))


static func ease_out(x: float) -> float:
	var c: float = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - c, 3.0)


static func ease_in_out(x: float) -> float:
	var c: float = clampf(x, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)


static func part(x: float, start: float, length: float) -> float:
	return clampf((x - start) / maxf(length, 0.001), 0.0, 1.0)


func _monster(k: int) -> Dictionary:
	var list: Array = data.get("monsters", [])
	return list[k] if k >= 0 and k < list.size() else {}


func _screen(world: Vector2, height: float = 0.02) -> Vector2:
	var camera: Camera3D = _camera()
	if camera == null:
		return Vector2.ZERO
	return camera.unproject_position(Vector3(world.x, height, world.y))
