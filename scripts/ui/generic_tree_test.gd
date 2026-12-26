extends "res://scripts/ui/tamer_model_test.gd"
## Vetrina degli alberi generici (PROVA, fuori dal gioco): sei alberi dai colori naturali, due copie di
## ognuno, coi frutti dei tipi appesi a caso: il caso sceglie giro, misura, frutto e punti; i tipi che
## un albero può dare stanno nel suo file in data/trees/ (tools/tree_generic.py).
## R rimescola; G frutti misti (deciso da Davide) o uno solo per albero, per confronto. Gli altri tasti sono quelli della vetrina del
## domatore (WASD, Q/E, Z/X, F, O, H, T).
## Prove: -- --check --quit-at-end (con xvfb-run); -- --shots=<cartella>.

const FRUITS: Array[Array] = preload("res://scripts/ui/fruit_model_test.gd").FRUITS
const FRUIT_FOLDER: String = "res://art/fruits/"
const TREES: Array[TreeData] = [
	preload("res://data/trees/round.tres"),
	preload("res://data/trees/umbrella.tres"),
	preload("res://data/trees/willow.tres"),
	preload("res://data/trees/gnarled.tres"),
	preload("res://data/trees/tall.tres"),
	preload("res://data/trees/bushy.tres"),
]
const PLACES: Array[Vector2] = [
	Vector2(-7.8, -3.4), Vector2(-2.7, -3.2), Vector2(2.7, -3.4), Vector2(7.8, -3.2), Vector2(-5.2, -7.6), Vector2(0.2, -7.8),
	Vector2(5.4, -7.6), Vector2(-10.8, -7.8), Vector2(10.8, -7.8), Vector2(-7.8, -12.2), Vector2(-2.6, -12.4), Vector2(3.2, -12.2),
]
const MOST_TRIANGLES: int = 2400
const FRUIT_SIZE: Vector2 = Vector2(0.50, 0.60)
const TREE_SIZE: Vector2 = Vector2(0.88, 1.12)
# Il picciolo entra un po' nella chioma.
const TUCKED: float = 0.06

var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
## Frutti diversi sullo stesso albero: deciso da Davide il 2026-12-26.
var _mixed: bool = true
var _trees: Array[RelicModel] = []
# Per ogni albero, i suoi frutti: [numero in FRUITS, punto dell'albero].
var _grown: Array[Array] = []
var _hung: Array[RelicModel] = []
var _looks: Dictionary[StringName, RelicData] = {}


func _ready() -> void:
	_dice.seed = 26
	for k: int in PLACES.size():
		var look: RelicData = RelicData.new()
		look.model = TREES[k % TREES.size()].model
		look.cloth = TREES[k % TREES.size()].cloth
		var view: RelicModel = RelicModel.new()
		view.raised = 0.001
		view.position = Vector3(PLACES[k].x, 0.0, PLACES[k].y)
		add_child(view)
		view.wear(look)
		_trees.append(view)
	_grow()
	super()
	_show_crowd(false)


# Rimescola: ogni albero ha un giro, una misura e i suoi frutti.
func _grow() -> void:
	for fruit: RelicModel in _hung:
		fruit.queue_free()
	_hung.clear()
	_grown.clear()
	for k: int in _trees.size():
		var tree: TreeData = TREES[k % TREES.size()]
		_trees[k].scale = Vector3.ONE * _dice.randf_range(TREE_SIZE.x, TREE_SIZE.y)
		_trees[k].rotation.y = _dice.randf_range(0.0, TAU)
		# Un albero generico non gira e non sta sospeso.
		_trees[k].hold(0.0)
		var could: Array[int] = _could_give(tree)
		var one: int = could[_dice.randi_range(0, could.size() - 1)]
		var free: Array = range(tree.spots.size())
		var mine: Array = []
		for n: int in _dice.randi_range(tree.fruits_least, tree.fruits_most):
			var spot: int = free.pop_at(_dice.randi_range(0, free.size() - 1))
			var which: int = could[_dice.randi_range(0, could.size() - 1)] if _mixed else one
			mine.append([which, spot])
			_hang(which, _trees[k].transform * tree.spots[spot])
		_grown.append(mine)


# I frutti dei tipi di questo albero, come numeri in FRUITS.
func _could_give(tree: TreeData) -> Array[int]:
	var out: Array[int] = []
	for k: int in FRUITS.size():
		if tree.types.has(load("res://data/types/%s.tres" % FRUITS[k][2])):
			out.append(k)
	return out


func _hang(which: int, at: Vector3) -> void:
	var file: StringName = FRUITS[which][0]
	if not _looks.has(file):
		_looks[file] = RelicData.new()
		_looks[file].model = load(FRUIT_FOLDER + "%s.glb" % file)
		_looks[file].cloth = load(FRUIT_FOLDER + "%s_cloth.png" % file)
	var fruit: RelicModel = RelicModel.new()
	add_child(fruit)
	fruit.raised = at.y
	fruit.wear(_looks[file])
	fruit.hold(_dice.randf_range(0.0, 360.0))
	var size: float = _dice.randf_range(FRUIT_SIZE.x, FRUIT_SIZE.y)
	var box: AABB = fruit._mesh.get_aabb()
	fruit.scale = Vector3.ONE * size
	fruit.position = at - Vector3(0.0, box.end.y * size - TUCKED, 0.0)
	_hung.append(fruit)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if key.physical_keycode == KEY_G:
			_mixed = not _mixed
		if key.physical_keycode == KEY_G or key.physical_keycode == KEY_R:
			_grow()
	super(event)


func _tell() -> void:
	_help.text = "Gli alberi generici (prova)\nR rimescola    G frutti: %s\nWASD cammina    Q / E gira la telecamera    Z / X la inclina    F distanza: %s\nO orda    H filtro    T tempo %s" % ["misti" if _mixed else "uno solo per albero", VIEW_NAMES[_view], "lento" if _slow else "normale"]


# --- Foto e controlli ------------------------------------------------------------------------------
func _take_shots(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	_help.visible = false
	_photo = true
	for view: Node3D in _squad_views:
		view.visible = false
	# Dove sta il domatore, inclinazione, distanza (VIEWS), misti; ogni foto rimescola.
	for shot: Array in [["caso1", Vector2(0.0, -4.6), 42.0, 0, false], ["caso2", Vector2(0.0, -4.6), 42.0, 0, false], ["misti", Vector2(0.0, -4.6), 42.0, 0, true], ["vicino1", Vector2(-5.2, -2.6), 30.0, 1, false], ["vicino2", Vector2(5.2, -2.6), 30.0, 1, false], ["vicino3", Vector2(-2.5, -6.8), 30.0, 1, false]]:
		_mixed = shot[4]
		_grow()
		_tamer.position = Vector3(shot[1].x, 0.0, shot[1].y)
		_tilt = shot[2]
		_view = shot[3]
		_follow()
		for view: Node3D in _squad_views:
			view.visible = false
		await _wait(0.4)
		await _drawn()
		get_viewport().get_texture().get_image().save_png(folder.path_join("%s.png" % shot[0]))
	get_tree().quit()


func _check() -> void:
	var errors: ScriptErrors = ScriptErrors.new()
	OS.add_logger(errors)
	var givers: Dictionary[String, int] = {}
	for k: int in TREES.size():
		var tree: TreeData = TREES[k]
		_expect(_trees[k]._mesh != null and _trees[k].triangles() <= MOST_TRIANGLES, "%s: %d triangoli (al massimo %d)" % [tree.display_name, _trees[k].triangles(), MOST_TRIANGLES])
		_expect(tree.spots.size() > tree.fruits_most and tree.types.size() < 8, "%s: più posti che frutti, e certi tipi non li dà mai" % tree.display_name)
		for type: TypeData in tree.types:
			givers[type.display_name] = givers.get(type.display_name, 0) + 1
	_expect(givers.size() == 8 and givers.values().min() >= 2, "ogni tipo si trova su almeno due alberi diversi: %s" % givers)
	var wrong: int = 0
	var seen: Array[Dictionary] = []
	for k: int in TREES.size():
		seen.append({})
	for turn: int in 40:
		_mixed = turn % 2 == 1
		_grow()
		for k: int in _grown.size():
			var tree: TreeData = TREES[k % TREES.size()]
			var spots: Dictionary = {}
			var kinds: Dictionary = {}
			for fruit: Array in _grown[k]:
				spots[fruit[1]] = true
				kinds[fruit[0]] = true
				seen[k % TREES.size()][fruit[0]] = true
				if not tree.types.has(load("res://data/types/%s.tres" % FRUITS[fruit[0]][2])):
					wrong += 1
			if spots.size() != _grown[k].size() or spots.size() < tree.fruits_least or spots.size() > tree.fruits_most or (not _mixed and kinds.size() != 1):
				wrong += 1
	_expect(wrong == 0, "rimescolati 40 volte: solo i frutti dei suoi tipi, mai due nello stesso posto (%d sbagliati)" % wrong)
	_expect(seen.all(func(fruits: Dictionary) -> bool: return fruits.size() >= 10), "ogni albero dà frutti diversi da una volta all'altra")
	await _wait(0.5)
	await _drawn()
	OS.remove_logger(errors)
	_expect(errors.count + errors.engine == 0, "nessun errore in tutta la prova %s" % errors.told_all())
	print("Alberi generici: %d sbagliati su %d" % [_wrong, _done])
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _wrong > 0 else 0)
