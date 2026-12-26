extends "res://scripts/ui/tamer_model_test.gd"
## Vetrina degli 8 alberi dei tipi (PROVA, fuori dal gioco): uno per tipo, piantati a terra attorno al
## domatore e ai mostri, col terreno, la luce e la telecamera del gioco. Li sforna tools/tree_model.py.
## Estende la vetrina del domatore: stessi tasti (WASD, Q/E, Z/X, F, O, H, T).
## Prove: -- --check --quit-at-end (con xvfb-run); -- --shots=<cartella>.

# Nome del file, che albero è, tipo, dove sta.
const TREES: Array[Array] = [
	[&"banana", "Banano", "fire", Vector2(-7.6, -3.6)],
	[&"apple", "Melo", "water", Vector2(-2.6, -3.4)],
	[&"fig", "Fico", "earth", Vector2(2.7, -3.4)],
	[&"cherry", "Ciliegio", "nature", Vector2(7.7, -3.6)],
	[&"carambola", "Carambolo", "air", Vector2(-5.2, -8.2)],
	[&"cacao", "Cacao", "lightning", Vector2(0.0, -8.0)],
	[&"palm", "Palma da cocco", "metal", Vector2(5.2, -8.2)],
	[&"peach", "Pesco", "corruption", Vector2(-10.4, -8.2)],
]
const FOLDER: String = "res://art/trees/"
const MOST_TRIANGLES: int = 2400

var _trees: Array[RelicModel] = []


func _ready() -> void:
	for tree: Array in TREES:
		_trees.append(_plant(tree))
	super()
	_show_crowd(false)


func _plant(tree: Array) -> RelicModel:
	var look: RelicData = RelicData.new()
	look.model = load(FOLDER + "%s.glb" % tree[0])
	look.cloth = load(FOLDER + "%s_cloth.png" % tree[0])
	var view: RelicModel = RelicModel.new()
	view.raised = 0.001
	view.position = Vector3(tree[3].x, 0.0, tree[3].y)
	add_child(view)
	view.wear(look)
	# Un albero non gira e non sta sospeso.
	view.hold(0.0)
	return view


func _tell() -> void:
	_help.text = "Gli alberi dei tipi (prova)\nWASD cammina    Q / E gira la telecamera    Z / X la inclina    F distanza: %s\nO orda    H filtro    T tempo %s" % [VIEW_NAMES[_view], "lento" if _slow else "normale"]


# --- Foto e controlli ------------------------------------------------------------------------------
func _take_shots(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	_help.visible = false
	_photo = true
	# Dove sta il domatore, inclinazione, distanza (VIEWS), folla.
	for shot: Array in [["bosco", Vector2(0.0, -2.2), 45.0, 0, false], ["sinistra", Vector2(-5.2, -2.6), 35.0, 0, false], ["destra", Vector2(5.2, -2.6), 35.0, 0, false], ["fondo", Vector2(-1.5, -6.4), 35.0, 0, false], ["fondo2", Vector2(3.5, -6.4), 35.0, 0, false], ["folla", Vector2(0.0, -1.0), 45.0, 0, true]]:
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
	for k: int in TREES.size():
		_expect(_trees[k]._mesh != null and _trees[k].triangles() <= MOST_TRIANGLES, "%s: %d triangoli (al massimo %d)" % [TREES[k][1], _trees[k].triangles(), MOST_TRIANGLES])
	await _wait(0.5)
	await _drawn()
	_expect(_trees.all(func(tree: RelicModel) -> bool: return is_zero_approx(tree.turned()) and is_zero_approx(tree.position.y)), "gli alberi stanno fermi, piantati a terra")
	OS.remove_logger(errors)
	_expect(errors.count + errors.engine == 0, "nessun errore in tutta la prova %s" % errors.told_all())
	print("Alberi dei tipi: %d sbagliati su %d" % [_wrong, _done])
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _wrong > 0 else 0)
