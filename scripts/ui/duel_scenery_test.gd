extends Node3D
## Prova della radura del duello (docs/PIANO_REGIA_DUELLO.md, passo G1):
## stesso seme, stessa radura; il campo è libero; niente davanti alle figure;
## la luce degli effetti arriva a terreno e piante.
## Opzioni dopo "--":
##   --quit-at-end   si chiude dopo i controlli (codice 1 se qualcosa non va)
##   --shot=<file>   salva la schermata della radura vuota e si chiude

const CONFIG: DuelStageConfig = preload("res://data/config/duel_stage.tres")
## Quanto sono grandi le figure nelle prove di sovrapposizione (unità).
const MONSTER_SIZE: Vector2 = Vector2(2.0, 2.4)
const TAMER_SIZE: Vector2 = Vector2(1.2, 2.25)
const BOSS_SIZE: Vector2 = Vector2(5.0, 6.0)

var _checks: int = 0
var _failures: int = 0
var _camera: Camera3D


func _ready() -> void:
	# Qui si prova la difesa di prima (parate e schivate); gli interventi li prova test_duel_interventions.
	(load("res://data/config/duel.tres") as DuelConfig).interventions = false
	(load("res://data/config/duel.tres") as DuelConfig).orders = false
	# Niente entrata del boss: la guarda test_duel_moments.
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	var shot: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			shot = arg.trim_prefix("--shot=")
	_camera = Camera3D.new()
	_camera.far = 300.0
	add_child(_camera)
	_camera.current = true
	_look(CONFIG.choice_shot)
	var scenery: DuelScenery = DuelScenery.new()
	add_child(scenery)
	scenery.build(CONFIG)
	if shot != "":
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()
		return
	await _check_all(scenery)
	print("Radura del duello: %s (%d controlli)" % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _check_all(scenery: DuelScenery) -> void:
	var first: Array[Dictionary] = scenery.planted()
	var children: int = scenery.get_child_count()
	var kinds: Dictionary = {}
	for plant: Dictionary in first:
		kinds[plant["kind"]] = (kinds.get(plant["kind"], 0) as int) + 1
	_check("ci sono alberi, pietre ed erba", kinds.get("tree", 0) >= 30 and kinds.get("stone", 0) >= 4 and kinds.get("tuft", 0) >= 40, str(kinds))
	scenery.build(CONFIG)
	await get_tree().process_frame
	_check("rifarla lascia lo stesso numero di pezzi", scenery.get_child_count() == children, "%d, prima %d" % [scenery.get_child_count(), children])
	_check("stesso seme, stessa radura", scenery.planted() == first)
	var middle: Vector3 = CONFIG.middle()
	var inside: int = 0
	for plant: Dictionary in first:
		var away: Vector3 = (plant["at"] as Vector3) - middle
		if plant["kind"] != "tuft" and (Vector2(away.x, away.z) * DuelScenery.FIELD_OVAL).length() < CONFIG.field_radius:
			inside += 1
	_check("niente alberi o pietre dentro il campo", inside == 0, "%d" % inside)
	# Nessuna pianta tra la camera e le figure, in nessuna inquadratura.
	var shots: Dictionary = {"larga": CONFIG.wide_shot, "scelta": CONFIG.choice_shot, "conferma": CONFIG.confirm_shot, "colpo": CONFIG.strike_shot, "vicina": CONFIG.close_shot, "vicina in quattro": CONFIG.crowd_shot, "difesa": CONFIG.defense_shot}
	var views: Array[DuelShot] = CONFIG.views()
	for k: int in range(CONFIG.shots().size(), views.size()):
		shots["portata %d" % k] = views[k]
	for shot_name: String in shots:
		_look(shots[shot_name])
		var figures: Array = [[CONFIG.tamer_at, TAMER_SIZE], [CONFIG.boss_at, BOSS_SIZE]]
		for count: int in [2, 3, 4]:
			for place: Vector3 in CONFIG.places(count):
				figures.append([place, MONSTER_SIZE])
		var covering: PackedStringArray = PackedStringArray()
		for plant: Dictionary in first:
			var at: Vector3 = plant["at"]
			if _camera.is_position_behind(at):
				continue
			var tall: float = plant["height"]
			var rect: Rect2 = _on_screen(at, Vector2(tall * 0.5, tall))
			for figure: Array in figures:
				if _depth(at) < _depth(figure[0]) and rect.intersects(_on_screen(figure[0], figure[1])):
					covering.append("%s %s" % [plant["kind"], at])
					break
		_check("%s: niente davanti alle figure" % shot_name, covering.is_empty(), ", ".join(covering))
	# La luce degli effetti.
	var spots: PackedVector3Array = PackedVector3Array([Vector3(CONFIG.boss_at.x, CONFIG.boss_at.z, 6.0)])
	scenery.set_lights(spots, PackedVector3Array([Vector3(1.0, 0.5, 0.2)]))
	var dark: PackedStringArray = PackedStringArray()
	for material: ShaderMaterial in scenery.lit_materials():
		var lights: PackedVector4Array = material.get_shader_parameter(&"lights")
		var colors: PackedVector3Array = material.get_shader_parameter(&"light_colors")
		if lights.size() != DuelScenery.LIGHTS or not is_equal_approx(lights[0].z, 6.0) or not is_equal_approx(colors[0].x, CONFIG.light_gain) or lights[1].z != 0.0:
			dark.append(str(lights))
	_check("la luce arriva a terreno e piante", scenery.lit_materials().size() >= 9 and dark.is_empty(), "%d materiali, %s" % [scenery.lit_materials().size(), dark])


func _look(shot: DuelShot) -> void:
	_camera.fov = shot.fov
	_camera.basis = shot.view()
	_camera.position = shot.eye()


func _depth(at: Vector3) -> float:
	return -(_camera.global_transform.affine_inverse() * at).z


# Il rettangolo sullo schermo di una figura coi piedi in at.
func _on_screen(at: Vector3, figure: Vector2) -> Rect2:
	var side: Vector3 = _camera.basis.x * figure.x * 0.5
	var a: Vector2 = _camera.unproject_position(at - side + _camera.basis.y * figure.y)
	var b: Vector2 = _camera.unproject_position(at + side)
	return Rect2(a, b - a).abs()


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if ok or detail == "" else " — " + detail])
