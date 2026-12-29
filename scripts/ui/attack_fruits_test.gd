extends "res://scripts/ui/tamer_model_test.gd"
## Vetrina dei frutti che cambiano l'attacco base, in 3D (passo F4): una fila per pagina del pannello
## F5, sospesi, in cui si cammina col domatore; del più vicino si leggono nome ed effetti. Li sforna
## tools/attack_fruit_model.py. Estende la vetrina del domatore: stessi tasti (WASD, Q/E, Z/X, F, O, H, T).
## Prove: -- --check --quit-at-end (con xvfb-run, o --headless senza le foto); -- --shots=<cartella>;
## -- --tour da filmare (--write-movie <file>.avi --fixed-fps 30; --part=1/3 … 3/3 a pezzi insieme).

const CONFIG: FruitConfig = preload("res://data/config/fruits.tres")
const LIGHT_SHADER: Shader = preload("res://shaders/tamer_light.gdshader")
const STEP: Vector2 = Vector2(1.9, 2.3)
const HEIGHT: float = 0.95
const SIZE: float = 1.15
const GLOW_RADIUS: float = 0.85
const GLOW: Color = Color(1.0, 0.93, 0.78, 0.30)
const MOST_TRIANGLES: int = 800
## Quanti pixel ha la foto del pannello, e quanto due foto così piccole devono essere diverse (da 0 a
## 1). Misurato sui 24 delle MT: la coppia più simile, mela e pitaya, fa 0,20.
const SMALL: int = 48
const LEAST_APART: float = 0.20

var _fruits: Array[FruitData] = []
var _models: Array[RelicModel] = []
var _spots: Array[Vector2] = []
var _discs: Array[MeshInstance3D] = []
var _touring: bool = false


func _ready() -> void:
	for fruit: FruitData in CONFIG.fruits:
		if fruit.look != &"":
			_fruits.append(fruit)
	_lay_out()
	super()
	_show_crowd(false)
	if "--tour" in OS.get_cmdline_user_args():
		_tour()


# Qui niente mostri: coprirebbero i frutti.
func _build_squad() -> void:
	pass


# Una fila per pagina; finché sono pochi, tutti in due file.
func _lay_out() -> void:
	var rows: Array[Array] = []
	if _fruits.size() <= 12:
		rows = [_fruits.slice(0, ceili(_fruits.size() / 2.0)), _fruits.slice(ceili(_fruits.size() / 2.0))]
	else:
		for page: int in FruitPanel.PAGES.size():
			rows.append(_fruits.filter(func(fruit: FruitData) -> bool: return fruit.page == page))
	for r: int in rows.size():
		for k: int in rows[r].size():
			var spot: Vector2 = Vector2((k - (rows[r].size() - 1) / 2.0) * STEP.x, -1.6 - (rows.size() - 1 - r) * STEP.y)
			_spots.append(spot)
			_models.append(_plant(rows[r][k], spot))


func _plant(fruit: FruitData, spot: Vector2) -> RelicModel:
	var look: RelicData = RelicData.new()
	look.model = fruit.model()
	look.cloth = fruit.cloth()
	var model: RelicModel = RelicModel.new()
	model.raised = HEIGHT
	model.scale = Vector3.ONE * SIZE
	model.position = Vector3(spot.x, HEIGHT, spot.y)
	add_child(model)
	model.wear(look)
	var glow: ShaderMaterial = ShaderMaterial.new()
	glow.shader = LIGHT_SHADER
	glow.set_shader_parameter(&"light_color", GLOW)
	TerrainData.teach(null, glow)
	var disc: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * GLOW_RADIUS * 2.0
	disc.mesh = plane
	disc.material_override = glow
	disc.position = Vector3(spot.x, 0.02, spot.y)
	add_child(disc)
	_discs.append(disc)
	return model


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	for model: RelicModel in _models:
		model.on_sim_speed_changed(SLOW if _slow else 1.0)


# Il frutto più vicino al domatore.
func _nearest() -> int:
	var at: Vector2 = Vector2(_tamer.position.x, _tamer.position.z)
	var best: int = 0
	for k: int in _spots.size():
		if _spots[k].distance_to(at) < _spots[best].distance_to(at):
			best = k
	return best


func _tell() -> void:
	if _fruits.is_empty():
		return
	var fruit: FruitData = _fruits[_nearest()]
	_help.text = "%s\nNell'orda, i colpi %s\nNel duello: %s" % [fruit.display_name, fruit.horde_text, fruit.duel_text]
	if not _touring:
		_help.text += "\n\nWASD cammina    Q / E gira la telecamera    Z / X la inclina    F distanza: %s\nO orda    H filtro    T tempo %s" % [VIEW_NAMES[_view], "lento" if _slow else "normale"]


# --- Foto e filmato --------------------------------------------------------------------------------
func _take_shots(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	_help.visible = false
	_photo = true
	for model: RelicModel in _models:
		model.hold(18.0)
	# Dove sta il domatore, inclinazione, distanza (VIEWS), folla.
	for shot: Array in [["tutti", Vector2(0.0, 0.3), 45.0, 0, false], ["vicino_a", Vector2(-2.6, -1.0), 24.0, 1, false], ["vicino_b", Vector2(2.6, -1.0), 24.0, 1, false], ["folla", Vector2(0.0, 0.3), 45.0, 0, true]]:
		_tamer.position = Vector3(shot[1].x, 0.0, shot[1].y)
		_tilt = shot[2]
		_view = shot[3]
		_show_crowd(shot[4])
		_follow()
		await _wait(0.4)
		await _drawn()
		get_viewport().get_texture().get_image().save_png(folder.path_join("%s.png" % shot[0]))
	get_tree().quit()


# Uno alla volta, da vicino, mentre girano: il domatore accanto dice quanto sono grandi.
func _tour() -> void:
	_touring = true
	_photo = true
	_tilt = 16.0
	_view = 2
	_help.add_theme_font_size_override(&"font_size", 30)
	# --part=1/3 … 3/3: un pezzo del filmato, da registrare insieme agli altri.
	var part: PackedStringArray = _option("--part=", "1/1").split("/")
	var each: int = ceili(_fruits.size() / float(part[1].to_int()))
	for k: int in range((part[0].to_int() - 1) * each, mini(part[0].to_int() * each, _fruits.size())):
		for other: int in _models.size():
			_models[other].visible = other == k
			_discs[other].visible = other == k
		_models[k]._seconds = 0.0  # tutti cominciano dal davanti
		_tamer.position = Vector3(_spots[k].x - 0.75, 0.0, _spots[k].y + 0.1)
		_tell()
		var left: float = 4.2 if _fruits.size() <= 12 else 2.6  # tutti e 45 insieme: due minuti
		while left > 0.0:
			left -= get_process_delta_time()
			_follow()
			await get_tree().process_frame
	get_tree().quit()


func _option(name: String, normal: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(name):
			return arg.trim_prefix(name)
	return normal


# --- Controlli -------------------------------------------------------------------------------------
func _check() -> void:
	var errors: ScriptErrors = ScriptErrors.new()
	OS.add_logger(errors)
	var without_model: Array = CONFIG.fruits.filter(func(fruit: FruitData) -> bool: return fruit.look == &"").map(func(fruit: FruitData) -> String: return fruit.display_name)
	_expect(without_model.is_empty(), "tutti hanno il modello (%d su %d), mancano %s" % [_fruits.size(), CONFIG.fruits.size(), without_model])
	for k: int in _fruits.size():
		var fruit: FruitData = _fruits[k]
		_expect(fruit.model() != null and fruit.cloth() != null and fruit.photo() != null, "%s: modello, tessuto e foto" % fruit.display_name)
		_expect(_models[k].triangles() <= MOST_TRIANGLES, "%s: %d triangoli (al massimo %d)" % [fruit.display_name, _models[k].triangles(), MOST_TRIANGLES])
		var middle: Vector3 = _models[k].bounds().get_center()
		_expect(Vector2(middle.x, middle.z).length() < 0.12, "%s: gira attorno al suo centro" % fruit.display_name)
	_expect(CONFIG.fruits.all(func(fruit: FruitData) -> bool: return fruit.look == &"" or fruit.look == StringName(fruit.resource_path.get_file().get_basename())), "il modello ha il nome del suo file")
	# I dati da soli non devono tirarsi dietro i modelli: si leggono solo quando servono.
	var heavy: Array[String] = []
	for fruit: FruitData in CONFIG.fruits:
		for needed: String in ResourceLoader.get_dependencies(fruit.resource_path):
			if needed.contains("attack_fruits"):
				heavy.append(needed)
	_expect(heavy.is_empty(), "i dati non caricano i modelli %s" % [heavy])
	var without: FruitData = FruitData.new()
	_expect(without.model() == null and without.cloth() == null and without.photo() == null, "chi non ha ancora il modello non dà errore")
	_check_apart()
	await _wait(0.5)
	OS.remove_logger(errors)
	_expect(errors.count + errors.engine == 0, "nessun errore in tutta la prova %s" % errors.told_all())
	print("Frutti dell'attacco base in 3D: %d sbagliati su %d" % [_wrong, _done])
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _wrong > 0 else 0)


# Nel pannello la foto è piccola: nessuno si deve scambiare con un altro.
func _check_apart() -> void:
	var small: Array[Image] = []
	for fruit: FruitData in _fruits:
		var image: Image = fruit.photo().get_image()
		image.convert(Image.FORMAT_RGBA8)
		image.resize(SMALL, SMALL, Image.INTERPOLATE_LANCZOS)
		small.append(image)
	var closest: float = INF
	var pair: String = ""
	for a: int in small.size():
		for b: int in range(a + 1, small.size()):
			var apart: float = _apart(small[a], small[b])
			if apart < closest:
				closest = apart
				pair = "%s e %s" % [_fruits[a].display_name, _fruits[b].display_name]
	_expect(closest >= LEAST_APART, "anche piccoli si distinguono: i più simili sono %s (%.2f, almeno %.2f)" % [pair, closest, LEAST_APART])


# Quanto sono diverse due foto: colore e sagoma, punto per punto, dove c'è almeno uno dei due.
func _apart(a: Image, b: Image) -> float:
	var sum: float = 0.0
	var counted: int = 0
	for y: int in SMALL:
		for x: int in SMALL:
			var one: Color = a.get_pixel(x, y)
			var two: Color = b.get_pixel(x, y)
			if maxf(one.a, two.a) < 0.2:
				continue
			counted += 1
			sum += (absf(one.r * one.a - two.r * two.a) + absf(one.g * one.a - two.g * two.a) + absf(one.b * one.a - two.b * two.a)) / 3.0
	return sum / maxi(counted, 1)
