extends Node3D
## Prova della fluidità (scenes/tests/test_shader_warmup.tscn): gli shader si preparano tutti
## prima della partita, e le scritte misurano ogni lettera una volta sola.
## Con lo schermo finto controlla anche che la preparazione finisca e non lasci niente in giro.

const CONFIG: ShaderWarmupConfig = preload("res://data/config/shader_warmup.tres")
## Quelli del duello e della vetrina delle mappe non servono alla partita, e nemmeno la polvere in cui si
## disfa il boss: succede solo nel duello.
## Gli habitat ("habitat") sono di "Chi ti segue?", prima della partita: si preparano lì, mentre è buio.
## Il Cercatore ("seeker_") per ora si vede solo nel duello e nella vetrina: entrando nella brughiera va tolto da qui.
## I brandelli del Padrone, quando si strappa la faccia, e la stoffa con
## cui tira a sé chi prende ("leash_") solo nel duello.
const ELSEWHERE: PackedStringArray = ["duel_", "map_", "book_", "boss_dust", "rig_actor", "lake_", "seeker_", "hub_", "wilds", "habitat", "leash_"]
## Quelli del canyon che si usano solo nella sua vetrina.
const SHOWCASE: PackedStringArray = ["map_figure.gdshader", "map_measure.gdshader", "map_silhouette.gdshader"]

var _checks: int = 0
var _wrong: int = 0


func _ready() -> void:
	_check_list()
	_check_scenes()
	_check_places()
	_check_letters()
	await _check_run()
	print("FLUIDITÀ: %d controlli, %d sbagliati" % [_checks, _wrong])
	if "--quit" in OS.get_cmdline_user_args() or "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _wrong > 0 else 0)


func _check(good: bool, what: String) -> void:
	_checks += 1
	if not good:
		_wrong += 1
	print("%s  %s" % ["ok" if good else "[NO]", what])


func _check_list() -> void:
	var known: PackedStringArray = PackedStringArray()
	for shader: Shader in CONFIG.shaders:
		known.append(shader.resource_path.get_file())
	var missing: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at("res://shaders"):
		if file.ends_with(".gdshader") and not known.has(file) and not Array(ELSEWHERE).any(func(start: String) -> bool: return file.begins_with(start)):
			missing.append(file)
	_check(missing.is_empty(), "tutti gli shader della partita sono nell'elenco (mancano: %s)" % ", ".join(missing))


func _check_scenes() -> void:
	for path: String in ["res://scenes/main.tscn", "res://scenes/moor.tscn"]:
		var game: Node = (load(path) as PackedScene).instantiate()
		var warmup: ShaderWarmup = game.get_node_or_null(^"ShaderWarmup") as ShaderWarmup
		_check(warmup != null and warmup.config == CONFIG, "la preparazione c'è in %s" % path.get_file())
		game.free()


# Un posto con una terra sua prepara anche i suoi: tutti quelli dei materiali che ha in scena.
func _check_places() -> void:
	for place: Array in [["res://scenes/wood.tscn", "wilds"], ["res://scenes/tests/test_canyon_game.tscn", "map_"]]:
		var game: Node = (load(place[0]) as PackedScene).instantiate()
		var ready_ones: Array[Shader] = (game.get_node(^"ShaderWarmup") as ShaderWarmup).place_shaders
		game.free()
		var missing: PackedStringArray = PackedStringArray()
		for file: String in DirAccess.get_files_at("res://shaders"):
			if file.ends_with(".gdshader") and file.begins_with(place[1]) and not file in SHOWCASE \
					and not ready_ones.any(func(shader: Shader) -> bool: return shader.resource_path.get_file() == file):
				missing.append(file)
		_check(missing.is_empty(), "%s prepara gli shader della sua terra (mancano: %s)" % [place[0].get_file(), ", ".join(missing)])


func _check_letters() -> void:
	var wrong: int = 0
	for font: Font in [ElectricUi.title_font(), ElectricUi.body_font(), ElectricUi.small_font()]:
		for size: int in [12, 30, 77]:
			for text: String in ["Città è VIVA, già!", "", "a", "→ 12,5% Ravage"]:
				var width: float = 0.0
				for k: int in text.length():
					width += font.get_string_size(text[k], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 1.5
				# La seconda volta la misura viene dalla memoria.
				for again: int in 2:
					if not is_equal_approx(maxf(width - 1.5, 0.0), ElectricUi.text_width(font, text, size, 1.5)):
						wrong += 1
	_check(wrong == 0, "le lettere già misurate danno le stesse larghezze (%d diverse)" % wrong)


func _check_run() -> void:
	var camera: Camera3D = Camera3D.new()
	add_child(camera)
	camera.make_current()
	var warmup: ShaderWarmup = ShaderWarmup.new()
	warmup.config = CONFIG
	var done: Array[int] = []
	warmup.warmed.connect(func(count: int) -> void: done.append(count))
	add_child(warmup)
	if DisplayServer.get_name() == "headless":
		for k: int in 5:
			await get_tree().process_frame
		_check(camera.get_child_count() == 0 and done.is_empty(), "senza schermo non prepara niente")
		return
	for k: int in CONFIG.shaders.size() + CONFIG.materials.size() + 20:
		await get_tree().process_frame
	_check(done == [CONFIG.shaders.size() + CONFIG.materials.size()], "la preparazione arriva in fondo (%s)" % [done])
	_check(camera.get_child_count() == 0 and not is_instance_valid(warmup), "e non lascia puntini in giro")
