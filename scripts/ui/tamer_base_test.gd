extends "res://scripts/ui/tamer_model_test.gd"
## Vetrina del corpo base del domatore (tools/tamer_base.py): chi c'è sotto l'equipaggiamento.
## V passa dal corpo con la sciarpa a quello a collo nudo e a quello vestito (lo Specialista);
## gli altri tasti sono quelli della vetrina del domatore, che questa scena estende.
## Prove: -- --check --quit-at-end (con --headless --fixed-fps 60; --part=0 forme e movimenti, --part=1 la
## sciarpa contro braccia e schiena); -- --tour i movimenti, da registrare con --write-movie (--half=1 e --half=2).

const BODIES: Array[String] = ["base", "base_no_scarf"]
const BODY_NAMES: Array[String] = ["corpo base", "corpo base, senza sciarpa", "vestito, per confronto"]
const MOST: int = 4500
# Aspetto, secondi, vista, inclinazione, telecamera (dove parte, giro al secondo), velocità, giro della
# corsa, folla, scritta, movimento da fermo.
const REEL: Array[Array] = [
	[0, 7.0, 3, 12.0, 0.0, 52.0, Vector2.ZERO, 0.0, false, "Il corpo base", &"idle"], [1, 7.0, 3, 12.0, 0.0, 52.0, Vector2.ZERO, 0.0, false, "Senza sciarpa", &"idle"],
	[0, 4.0, 2, 20.0, 0.0, 0.0, Vector2(6.0, 0.0), 1.6, false, "Corsa", &""], [0, 1.6, 2, 20.0, 0.0, 0.0, Vector2.ZERO, 0.0, false, "", &""],
	[0, 2.0, 3, 12.0, -20.0, 0.0, Vector2.ZERO, 0.0, false, "Ordine", &"order"], [0, 2.0, 3, 12.0, 20.0, 0.0, Vector2.ZERO, 0.0, false, "Colpito", &"hit"],
	[0, 2.6, 2, 16.0, 40.0, 0.0, Vector2.ZERO, 0.0, false, "A terra", &"down"], [0, 3.0, 2, 14.0, 30.0, 0.0, Vector2.ZERO, 0.0, false, "In sella", &"ride"],
	[0, 3.0, 0, 45.0, 0.0, 0.0, Vector2(6.0, 0.0), 1.2, true, "Alla distanza del gioco", &""], [2, 3.0, 0, 45.0, 0.0, 0.0, Vector2(6.0, 0.0), 1.2, true, "Per confronto: vestito", &""],
]


func _ready() -> void:
	super._ready()
	_wear(0)
	_tell()


func _wear(look: int) -> void:
	_look = look
	if look >= BODIES.size():
		super(LOOKS.find("bare"))
		_look = look
		return
	var path: String = "res://art/tamer/base/" + BODIES[look]
	_tamer.wear(load(path + ".glb") as PackedScene, load(path + ".png") as Texture2D)
	_apply_outline()


func _look_name(look: int) -> String:
	return BODY_NAMES[look]


# Qui non c'è il cappotto: resta la sciarpa.
func _cloths() -> Array[Array]:
	return CLOTHS.slice(1)


func _fold() -> float:
	return 0.0


func _tell() -> void:
	super._tell()
	_help.text = _help.text.replace("Il domatore in 3D    V aspetto: " + LOOK_NAMES[_look], "Il corpo base    V: " + BODY_NAMES[_look])


func _tour() -> void:
	_photo = true
	_help.add_theme_font_size_override(&"font_size", 40)
	for view: Node3D in _squad_views:
		view.visible = false
	var from: int = 0
	var to: int = REEL.size()
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--half=1":
			to = 2
		elif arg == "--half=2":
			from = 2
	for part: Array in REEL.slice(from, to):
		if part[9] != "":
			_wear(part[0])
			_help.text = part[9]
			_tamer.on_moved(Vector2.ZERO)
			_tamer.face_now(Vector2(0.0, 1.0) if part[6] == Vector2.ZERO else part[6] as Vector2)
		_show_movement(5 if part[10] == &"ride" else 0)
		if part[10] in [&"order", &"hit", &"down"]:
			_show_movement([&"order", &"hit", &"down"].find(part[10]) + 2)
		_view = part[2]
		_tilt = part[3]
		_turn = part[4]
		_show_crowd(part[8])
		var left: float = part[1]
		var going: Vector2 = part[6]
		while left > 0.0:
			await get_tree().process_frame
			var delta: float = get_process_delta_time()
			left -= delta
			_anim_time += delta
			for material: ShaderMaterial in _timed:
				material.set_shader_parameter(&"anim_time", _anim_time)
			_turn += float(part[5]) * delta
			going = going.rotated(float(part[7]) * delta)
			if part[10] != &"ride":
				_tamer.position += Vector3(going.x, 0.0, going.y) * delta
				_tamer.on_moved(going)
			_follow()
			_update_crowd(delta)
	get_tree().quit()


func _check_model(_part: int) -> void:
	_photo = true
	var names: PackedStringArray = _tamer.movements()
	_wear(2)
	_expect(names == _tamer.movements(), "gli stessi %d movimenti del domatore di oggi" % names.size())
	for look: int in 2:
		_wear(look)
		_expect(_tamer.triangles() <= MOST, "%s: %d triangoli (al massimo %d)" % [BODY_NAMES[look], _tamer.triangles(), MOST])
