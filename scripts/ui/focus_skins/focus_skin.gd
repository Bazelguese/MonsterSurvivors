class_name FocusSkin
extends Control
## Una "veste" del Focus da provare (2026-12-05): disegna da sola entrata,
## lista con la coda, mira e presentazione, coi dati che le passa la scena di
## prova (focus_skins_test.gd). Solo disegno; ogni direzione estetica è una
## sottoclasse. moment dice quale momento; time quanti secondi ne sono passati.

enum Moment { ENTRY, LIST, AIM, PRESENT }

var moment: Moment = Moment.LIST
var time: float = 0.0
## I dati del Focus in questo momento (vedi focus_skins_test.gd, _data()):
## monsters (name, sprite, faces_right, color, element, status, queued),
## current, rows (key, name, color, element, status, available, cost, info),
## cursor, queue (technique, monster, sprite, faces_right, color, cost),
## queue_size, focus, focus_max, subject (mostro in risalto: punto sullo
## schermo dei piedi), aim (technique, color, shape, a, b, radius, width, info).
var data: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	if data.is_empty():
		return
	match moment:
		Moment.ENTRY:
			draw_entry(time)
		Moment.LIST:
			draw_list(time)
		Moment.AIM:
			draw_aim(time)
		Moment.PRESENT:
			draw_present(time)


func draw_entry(_t: float) -> void:
	pass


func draw_list(_t: float) -> void:
	pass


func draw_aim(_t: float) -> void:
	pass


func draw_present(_t: float) -> void:
	pass


# --- aiuti comuni ---------------------------------------------------------------

func _camera() -> Camera3D:
	return get_viewport().get_camera_3d()


func _ease_out(x: float) -> float:
	var c: float = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - c, 3.0)


func _ease_back(x: float) -> float:
	# Esce un po' oltre e torna (per le cose che "sbattono" al loro posto).
	var c: float = clampf(x, 0.0, 1.0)
	var s: float = 1.70158
	return 1.0 + (s + 1.0) * pow(c - 1.0, 3.0) + s * pow(c - 1.0, 2.0)


func _phase(t: float, start: float, length: float) -> float:
	return clampf((t - start) / maxf(length, 0.001), 0.0, 1.0)


func _monster(k: int) -> Dictionary:
	var list: Array = data.get("monsters", [])
	return list[k] if k >= 0 and k < list.size() else {}
