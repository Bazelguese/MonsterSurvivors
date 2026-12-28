extends "res://scripts/ui/padrone_model_test.gd"
## Usa e getta: filma i gesti da padrone. --part=0..4.
const TITLES: Array[String] = ["FERMO", "VIENI QUI", "GIÙ!", "LO SCHIAFFO", "A PASSEGGIO"]
const CLIP: Array[StringName] = [&"gFermo", &"gChiama", &"gGiu", &"gSchiaffo", &"gPasso"]
const SECONDS: Array[float] = [6.0, 7.7, 6.6, 6.4, 4.8]
const FROM: Array[Vector4] = [Vector4(23.0, 0.5, -44.0, 6.0), Vector4(25.0, 0.5, -34.0, 5.6), Vector4(25.0, 0.5, -48.0, 6.6), Vector4(23.0, 0.5, -52.0, 5.9), Vector4(23.0, 1.0, -20.0, 6.0)]
const TO: Array[Vector4] = [Vector4(22.0, 0.5, -42.0, 5.8), Vector4(24.0, 0.5, -38.0, 5.6), Vector4(24.0, 0.5, -44.0, 6.0), Vector4(22.0, 0.5, -48.0, 5.8), Vector4(21.0, 0.5, -40.0, 5.8)]

func _ready() -> void:
	super()
	_film.call_deferred(int(_option("--part=")))

func _film(part: int) -> void:
	_automatic = true
	_help.add_theme_font_size_override(&"font_size", 40)
	_help.text = TITLES[part]
	for node: Node in _stage.find_children("*", "Node3D", true, false):
		if node is DuelFigure:
			(node as Node3D).visible = false
	_boss.set_form(PadroneModel.Form.UPRIGHT)
	_boss.play(CLIP[part])
	if part == 4:
		_travel(-6.0, 0.0, _boss.walk_speed())
	if part == 1:
		_aside = -_stage.config.line() * 3.0
	_view = FROM[part]
	_look()
	await _fly(TO[part], SECONDS[part])
	get_tree().quit()
