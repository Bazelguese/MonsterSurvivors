extends "res://scripts/ui/tamer_model_test.gd"
## Vetrina dei 24 frutti dei tipi (PROVA, fuori dal gioco): tre per tipo, sospesi in un frutteto in
## cui si cammina, col terreno, la luce e la telecamera del gioco. Li sforna tools/fruit_model.py.
## Estende la vetrina del domatore: stessi tasti (WASD, Q/E, Z/X, F, O, H, T).
## Prove: -- --check --quit-at-end (con xvfb-run); -- --shots=<cartella>.

# Nome del file, che frutto è, tipo.
const FRUITS: Array[Array] = [
	[&"pineapple", "Ananas", "fire"],
	[&"bananas", "Banane", "fire"],
	[&"pear", "Pera", "fire"],
	[&"apple", "Mela", "water"],
	[&"strawberry", "Fragola", "water"],
	[&"dragonfruit", "Pitaya", "water"],
	[&"grapes", "Uva", "earth"],
	[&"pomegranate", "Melagrana", "earth"],
	[&"fig", "Fico", "earth"],
	[&"cherries", "Ciliegie", "nature"],
	[&"pumpkin", "Zucca", "nature"],
	[&"blackberry", "Mora", "nature"],
	[&"starfruit", "Carambola", "air"],
	[&"physalis", "Alchechengi", "air"],
	[&"watermelon", "Anguria", "air"],
	[&"rambutan", "Rambutan", "lightning"],
	[&"cherimoya", "Annona", "lightning"],
	[&"cacao", "Cacao", "lightning"],
	[&"durian", "Durian", "metal"],
	[&"coconut", "Cocco", "metal"],
	[&"lemon", "Limone", "metal"],
	[&"avocado", "Avocado", "corruption"],
	[&"mangosteen", "Mangostano", "corruption"],
	[&"peach", "Pesca", "corruption"],
]
const FOLDER: String = "res://art/fruits/"
const LIGHT_SHADER: Shader = preload("res://shaders/tamer_light.gdshader")
const ROW: int = 3
const STEP: Vector2 = Vector2(1.9, 2.1)
const HEIGHT: float = 0.95
const SIZE: float = 1.15
const GLOW_RADIUS: float = 0.85
const MOST_TRIANGLES: int = 800

var _fruits: Array[RelicModel] = []


func _ready() -> void:
	for k: int in FRUITS.size():
		_fruits.append(_plant(k))
	super()
	_show_crowd(false)


# Qui niente mostri: coprirebbero i frutti.
func _build_squad() -> void:
	pass


# Un tipo per colonna, il domatore davanti.
func _plant(k: int) -> RelicModel:
	var look: RelicData = RelicData.new()
	look.model = load(FOLDER + "%s.glb" % FRUITS[k][0])
	look.cloth = load(FOLDER + "%s_cloth.png" % FRUITS[k][0])
	var fruit: RelicModel = RelicModel.new()
	fruit.raised = HEIGHT
	fruit.scale = Vector3.ONE * SIZE
	fruit.position = Vector3((k / ROW - 3.5) * STEP.x, HEIGHT, -1.6 - (ROW - 1 - k % ROW) * STEP.y)
	add_child(fruit)
	fruit.wear(look)
	var glow: ShaderMaterial = ShaderMaterial.new()
	glow.shader = LIGHT_SHADER
	glow.set_shader_parameter(&"light_color", Color((load("res://data/types/%s.tres" % FRUITS[k][2]) as TypeData).color, 0.4))
	TerrainData.teach(null, glow)
	var disc: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * GLOW_RADIUS * 2.0
	disc.mesh = plane
	disc.material_override = glow
	disc.position = Vector3(fruit.position.x, 0.02, fruit.position.z)
	add_child(disc)
	return fruit


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	for fruit: RelicModel in _fruits:
		fruit.on_sim_speed_changed(SLOW if _slow else 1.0)


func _tell() -> void:
	_help.text = "I frutti dei tipi (prova)\nWASD cammina    Q / E gira la telecamera    Z / X la inclina    F distanza: %s\nO orda    H filtro    T tempo %s" % [VIEW_NAMES[_view], "lento" if _slow else "normale"]


# --- Foto e controlli ------------------------------------------------------------------------------
func _take_shots(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	_help.visible = false
	_photo = true
	for fruit: RelicModel in _fruits:
		fruit.hold(18.0)
	# Dove sta il domatore, inclinazione, distanza (VIEWS), folla.
	for shot: Array in [["frutteto", Vector2(0.0, 0.0), 45.0, 0, false], ["caldi", Vector2(-3.8, -0.4), 30.0, 1, false], ["freddi", Vector2(3.8, -0.4), 30.0, 1, false], ["folla", Vector2(0.0, -1.0), 45.0, 0, true]]:
		_tamer.position = Vector3(shot[1].x, 0.0, shot[1].y)
		_tilt = shot[2]
		_view = shot[3]
		_show_crowd(shot[4])
		_follow()
		await _wait(0.4)
		await _drawn()
		get_viewport().get_texture().get_image().save_png(folder.path_join("%s.png" % shot[0]))
	get_tree().quit()


func _check() -> void:
	var errors: ScriptErrors = ScriptErrors.new()
	OS.add_logger(errors)
	for k: int in FRUITS.size():
		_expect(_fruits[k]._mesh != null and _fruits[k].triangles() <= MOST_TRIANGLES, "%s: %d triangoli (al massimo %d)" % [FRUITS[k][1], _fruits[k].triangles(), MOST_TRIANGLES])
	await _wait(0.5)
	await _drawn()
	OS.remove_logger(errors)
	_expect(errors.count + errors.engine == 0, "nessun errore in tutta la prova %s" % errors.told_all())
	print("Frutti dei tipi: %d sbagliati su %d" % [_wrong, _done])
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _wrong > 0 else 0)
