extends "res://scripts/ui/padrone_model_test.gd"
## Usa e getta: filma i tre caratteri di prova. --part=0 (com'è adesso), 1, 2, 3.
const TITLES: Array[String] = ["ADESSO", "A  -  LA TESTA NON SI MUOVE MAI", "B  -  UN CANE RITTO", "C  -  TI COPIA, SEMPRE PEGGIO"]
const CLIP: Array[StringName] = [&"idle", &"provaA", &"provaB", &"provaC"]
const FROM: Array[Vector4] = [Vector4(20.0, 1.0, -44.0, 5.4), Vector4(20.0, 0.5, -48.0, 5.2), Vector4(20.0, 1.0, -46.0, 5.4), Vector4(24.0, 0.5, 8.0, 5.6)]
const TO: Array[Vector4] = [Vector4(18.5, 1.0, -44.0, 5.6), Vector4(16.0, 0.5, -36.0, 6.0), Vector4(20.0, 1.0, -38.0, 6.1), Vector4(20.5, 0.5, -60.0, 6.0)]

func _ready() -> void:
	super()
	_film.call_deferred(int(_option("--part=")))

func _film(part: int) -> void:
	_automatic = true
	_help.add_theme_font_size_override(&"font_size", 40)
	_help.text = TITLES[part]
	_boss.set_form(PadroneModel.Form.UPRIGHT)
	_boss.play(CLIP[part])
	_view = FROM[part]
	_look()
	var seconds: float = 5.0 if part == 0 else 9.0
	if part == 3:
		for node: Node in _stage.find_children("*", "Node3D", true, false):
			if node is DuelFigure and not node is DuelTamer:
				(node as Node3D).visible = false
		_orders()
	if part == 3:
		await _pair()
	else:
		await _fly(TO[part], seconds)
	get_tree().quit()

func _orders() -> void:
	var last: float = 0.0
	for at: float in [0.35, 2.4]:
		await get_tree().create_timer(at - last).timeout
		last = at
		for node: Node in _stage.find_children("*", "Node3D", true, false):
			if node is DuelTamer:
				(node as DuelTamer).order()

# Prima tutti e due di profilo; dal terzo ordine, che nessuno gli ha dato, solo lui.
func _pair() -> void:
	var middle: Vector3 = (_stage.config.tamer_at - _stage.config.boss_at) * 0.5
	var gone: float = 0.0
	while gone < 9.0:
		var k: float = smoothstep(3.6, 6.4, gone)
		_aside = middle * (1.0 - k)
		_view = Vector4(24.0, 0.5, 8.0, 5.6).lerp(Vector4(21.0, 0.5, -46.0, 6.2), k)
		await get_tree().process_frame
		gone += get_process_delta_time()
