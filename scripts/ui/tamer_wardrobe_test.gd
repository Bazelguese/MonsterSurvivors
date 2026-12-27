extends "res://scripts/ui/tamer_model_test.gd"
## Il camerino del domatore (docs/superpowers/specs/2026-12-26-set-domatore-design.md, passo V1): si prova ogni
## set, o un pezzo per volta, fermo, in corsa, mentre ordina e in mezzo all'orda. Il gioco vero non usa
## ancora questi pezzi. Terreno, folla, telecamera e movimenti sono quelli della vetrina del domatore.
## V il set intero; J la testa, K le mani, L il vestito; P la sciarpa; N a caso.
## Prove: -- --check --quit-at-end (--part=0 i pezzi, 1-6 la stoffa di un vestito per volta);
## -- --shots=<cartella>; -- --tour il giro da filmare con --write-movie (--tour=1 un set solo).

@export var wardrobe: TamerWardrobeData

const PIECE_KEYS: Array[Key] = [KEY_J, KEY_K, KEY_L]
const SCARF_NAMES: Array[String] = ["ocra", "ruggine", "petrolio"]
## I set che Davide non ha ancora visto: gli altri sono il domatore di sempre.
const NEW_FROM: int = 3

# Che set indossa in ogni pezzo: testa, mani, vestito.
var _worn: Array[int] = [NEW_FROM, NEW_FROM, NEW_FROM]
var _scarf: int = 0


func _ready() -> void:
	super()
	_dress_up()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var count: int = wardrobe.sets.size()
	match key.physical_keycode:
		KEY_V:
			# Dai pezzi mescolati si torna al set della testa.
			_wear((_worn[0] + 1) % count if _is_whole() else _worn[0])
		KEY_P:
			_scarf = (_scarf + 1) % wardrobe.scarves.size()
			_dress_up()
		KEY_N:
			for k: int in _worn.size():
				_worn[k] = _rng.randi_range(0, count - 1)
			_dress_up()
		KEY_J, KEY_K, KEY_L:
			var slot: int = PIECE_KEYS.find(key.physical_keycode)
			_worn[slot] = (_worn[slot] + 1) % count
			_dress_up()
		_:
			super(event)


func _wear(look: int) -> void:
	_worn = [look, look, look]
	_dress_up()


# Nei vestiti nuovi la falda (Palombaro) o il mantello chiuso (Corvo, Cervo) stanno più larghi: la piega dell'anca
# di chi è in ginocchio o seduto arriva un po' più in là che nel cappotto di sempre.
func _fold() -> float:
	return FOLD + (0.0 if _worn[2] < NEW_FROM else 0.04)


func _look_name(look: int) -> String:
	return wardrobe.sets[look].title


func _is_whole() -> bool:
	return _worn[0] == _worn[1] and _worn[1] == _worn[2]


func _dress_up() -> void:
	_tamer.wear_pieces(wardrobe.body, wardrobe.scarves[_scarf], _pieces())
	_apply_outline()
	_tell()


func _pieces() -> Array[TamerPieceData]:
	return [wardrobe.sets[_worn[0]].head, wardrobe.sets[_worn[1]].hands, wardrobe.sets[_worn[2]].dress]


func _tell() -> void:
	if _worn.is_empty() or _photo:
		return
	var names: Array[String] = []
	for k: int in _worn:
		names.append(wardrobe.sets[k].title)
	_help.text = "Il camerino del domatore    V set intero    N a caso\nJ testa: %s    K mani: %s    L vestito: %s    P sciarpa: %s\nWASD cammina    %s\nQ / E gira la telecamera    Z / X la inclina    F distanza: %s    O folla    H filtro    T tempo %s" % [
			names[0], names[1], names[2], SCARF_NAMES[_scarf], "    ".join(MOVES), VIEW_NAMES[_view], "lento" if _slow else "normale"]


# --- Foto ------------------------------------------------------------------------------------------
func _take_shots(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	_help.visible = false
	var only: int = _number("--set=", -1)
	for look: int in wardrobe.sets.size():
		if only >= 0 and look != only:
			continue
		_wear(look)
		for shot: Array in SHOTS:
			await _pose(shot)
			get_viewport().get_texture().get_image().save_png(folder.path_join("%d_%s.png" % [look, shot[0]]))
	get_tree().quit()


func _number(option: String, usual: int) -> int:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(option):
			return arg.get_slice("=", 1).to_int()
	return usual


# --- Il giro da filmare ------------------------------------------------------------------------------
# Per ogni set: secondi, movimento (come i tasti, da 0; -1 = come sta), vista, inclinazione, telecamera (dove
# parte e giro al secondo), velocità, giro della corsa al secondo (radianti), folla.
const SET_TOUR: Array[Array] = [
	[6.0, -1, 3, 14.0, 0.0, 60.0, Vector2.ZERO, 0.0, false], [1.8, 2, 2, 14.0, 0.0, 0.0, Vector2.ZERO, 0.0, false],
	[4.2, -1, 2, 22.0, 0.0, 0.0, Vector2(6.0, 0.0), 1.5, false], [3.6, -1, 1, 45.0, 0.0, 0.0, Vector2(6.0, 0.0), 1.2, true],
	[3.0, -1, 0, 45.0, 0.0, 0.0, Vector2(6.0, 0.0), 0.8, true],
]
# Pezzi mescolati: testa, mani, vestito, sciarpa.
const MIXES: Array[Array] = [[14, 9, 5, 2], [13, 12, 14, 1], [12, 7, 13, 0], [3, 14, 12, 1], [10, 13, 14, 2], [14, 8, 3, 0]]


func _tour() -> void:
	_photo = true
	_help.add_theme_font_size_override(&"font_size", 40)
	for view: Node3D in _squad_views:
		view.visible = false
	var only: int = _number("--set=", -1)
	for look: int in range(NEW_FROM, wardrobe.sets.size()):
		if only >= 0 and look != only:
			continue
		_wear(look)
		_help.text = wardrobe.sets[look].title
		for part: Array in SET_TOUR:
			await _film(part)
	if only < 0 or only == wardrobe.sets.size():
		for mix: Array in MIXES:
			_worn.assign(mix.slice(0, 3))
			_scarf = mix[3]
			_dress_up()
			var names: PackedStringArray = []
			for k: int in _worn:
				names.append(wardrobe.sets[k].title.replace("Di sempre: ", ""))
			_help.text = "Mescolati: %s" % " + ".join(names)
			await _film([2.6, -1, 3, 14.0, -40.0, 45.0, Vector2.ZERO, 0.0, false])
	get_tree().quit()


func _film(part: Array) -> void:
	_view = part[2]
	_tilt = part[3]
	_turn = part[4]
	var going: Vector2 = part[6]
	_tamer.face_now(Vector2(0.35, 1.0) if going == Vector2.ZERO else going)
	_tamer.on_moved(Vector2.ZERO)
	_show_crowd(part[8])
	if part[1] == 2:
		_tamer.give_order(Vector2(1.0, 0.6))
	var left: float = part[0]
	while left > 0.0:
		await get_tree().process_frame
		var delta: float = get_process_delta_time()
		left -= delta
		_anim_time += delta
		for material: ShaderMaterial in _timed:
			material.set_shader_parameter(&"anim_time", _anim_time)
		_turn += float(part[5]) * delta
		going = going.rotated(float(part[7]) * delta)
		_tamer.position += Vector3(going.x, 0.0, going.y) * delta
		_tamer.on_moved(going)
		_follow()
		_update_crowd(delta)


# --- Controlli -------------------------------------------------------------------------------------
## Quanti triangoli può avere vestito di tutto punto.
const MOST_TRIANGLES: int = 6000


func _check() -> void:
	var errors: ScriptErrors = ScriptErrors.new()
	OS.add_logger(errors)
	_photo = true
	var part: int = _number("--part=", -1)
	if part <= 0:
		_check_pieces()
	for look: int in wardrobe.sets.size():
		if part < 0 or part == look + 1:
			_check_coat(look)
	if part <= 0 and DisplayServer.get_name() != "headless":
		await _check_outlines()
	OS.remove_logger(errors)
	_expect(errors.count + errors.engine == 0, "nessun errore in tutta la prova %s" % errors.told_all())
	print("Camerino del domatore: %d sbagliati su %d" % [_wrong, _done])
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _wrong > 0 else 0)


# Ogni pezzo c'è, è al suo posto e ha le ossa del corpo; ogni testa, mani e vestito vanno insieme.
func _check_pieces() -> void:
	var body: MeshInstance3D = _mesh_of(wardrobe.body)
	for set_data: TamerSetData in wardrobe.sets:
		var pieces: Array[TamerPieceData] = set_data.pieces()
		var right: bool = true
		for k: int in pieces.size():
			var mesh: MeshInstance3D = _mesh_of(pieces[k].model)
			right = right and pieces[k].slot == k and mesh.skin.get_bind_count() == body.skin.get_bind_count()
			for bind: int in mesh.skin.get_bind_count():
				right = right and mesh.skin.get_bind_name(bind) == body.skin.get_bind_name(bind)
			mesh.free()
		_expect(right, "%s: tre pezzi al loro posto, con le ossa del corpo" % set_data.title)
	body.free()
	var most: int = 0
	var longest: float = 0.0
	var gaps: Array[String] = []
	for head: int in wardrobe.sets.size():
		for hands: int in wardrobe.sets.size():
			for dress: int in wardrobe.sets.size():
				# Tutti gli incontri fra due pezzi, non tutti i 216 aspetti.
				if head != hands and hands != dress and head != dress and head != 0:
					continue
				_worn = [head, hands, dress]
				var start: int = Time.get_ticks_usec()
				_dress_up()
				longest = maxf(longest, (Time.get_ticks_usec() - start) / 1000.0)
				most = maxi(most, _tamer.triangles())
				gaps.append_array(_gaps())
	_expect(most <= MOST_TRIANGLES, "al più %d triangoli (il limite è %d)" % [most, MOST_TRIANGLES])
	_expect(gaps.is_empty(), "polsi e collo chiusi con ogni pezzo %s" % ", ".join(gaps.slice(0, 4)))
	print("Vestirsi: al più %.1f ms" % longest)
	_wear(NEW_FROM)
	_expect(_tamer.movements().size() >= 12, "il corpo a pezzi ha tutti i movimenti")


# Il figlio di un modello, staccato: chi lo chiede lo libera.
func _mesh_of(model: PackedScene) -> MeshInstance3D:
	var root: Node = model.instantiate()
	var mesh: MeshInstance3D = root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	mesh.owner = null
	mesh.get_parent().remove_child(mesh)
	root.free()
	return mesh


# Guardando di lato al polso e al collo, dal mezzo in fuori, c'è sempre qualcosa addosso.
func _gaps() -> Array[String]:
	var arrays: Array = _tamer.body().mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var found: Array[String] = []
	var down: Vector3 = Vector3(0.6, -0.8, 0.0)
	var shoulder: Vector3 = Vector3(0.176, 1.314, -0.005)
	for spot: Array in [["polso sinistro", shoulder + down * 0.36, down], ["polso sinistro", shoulder + down * 0.44, down], ["polso sinistro", shoulder + down * 0.50, down],
			["collo", Vector3(0.0, 1.42, -0.01), Vector3.DOWN], ["collo", Vector3(0.0, 1.54, -0.005), Vector3.DOWN]]:
		for mirror: int in [1, -1]:
			var flip: Vector3 = Vector3(mirror, 1.0, 1.0)
			var from: Vector3 = (spot[1] as Vector3) * flip
			var along: Vector3 = (spot[2] as Vector3) * flip
			var side: Vector3 = along.cross(Vector3.BACK).normalized()
			# Un po' storto: dritto passerebbe giusto sul filo fra due facce.
			side = side.rotated(along.normalized(), 0.2)
			for way: Vector3 in [side, -side, side.cross(along), along.cross(side)] as Array[Vector3]:
				if not _hits(points, index, from, way):
					found.append("%s di %s" % [spot[0], str(_worn)])
	return found


func _hits(points: PackedVector3Array, index: PackedInt32Array, from: Vector3, way: Vector3) -> bool:
	for t: int in range(0, index.size(), 3):
		var a: Vector3 = points[index[t]]
		if a.distance_squared_to(from) < 0.09 and Geometry3D.ray_intersects_triangle(from, way, a, points[index[t + 1]], points[index[t + 2]]) != null:
			return true
	return false


# Le sagome alla distanza della partita: quanto due set si sovrappongono (1 = uguali). I tre aspetti di sempre,
# che Davide distingue, fanno da metro: un set nuovo deve somigliare agli altri meno di quanto si somigliano loro.
func _check_outlines() -> void:
	($Hd2dFilter as CanvasLayer).visible = false
	($Sparkles as CanvasLayer).visible = false
	_tamer.feet_light().visible = false
	for view: Node3D in _squad_views:
		view.visible = false
	var shapes: Array[PackedByteArray] = []
	for look: int in wardrobe.sets.size():
		_wear(look)
		_tamer.shade(&"shadow_color", Color(0.0, 0.0, 0.0, 0.0))
		var shape: PackedByteArray = PackedByteArray()
		for turn: int in [0, 90, 200]:
			await _pose(["", &"idle", 0.0, Vector2(0.0, 1.0), float(turn), 45.0, 0, false])
			var there: Image = get_viewport().get_texture().get_image()
			_tamer.visible = false
			await _drawn()
			var gone: Image = get_viewport().get_texture().get_image()
			_tamer.visible = true
			for y: int in range(400, 660):
				for x: int in range(860, 1060):
					shape.append(1 if there.get_pixel(x, y) != gone.get_pixel(x, y) else 0)
		shapes.append(shape)
	var usual: float = 0.0
	for a: int in NEW_FROM:
		for b: int in range(a + 1, NEW_FROM):
			usual = maxf(usual, _alike(shapes[a], shapes[b]))
	for a: int in shapes.size():
		for b: int in range(maxi(a + 1, NEW_FROM), shapes.size()):
			var alike: float = _alike(shapes[a], shapes[b])
			_expect(shapes[b].count(1) > 6000 and alike < usual, "%s e %s hanno sagome diverse (uguali al %d%%; quelli di sempre fra loro %d%%)" % [_look_name(a), _look_name(b), roundi(100.0 * alike), roundi(100.0 * usual)])


func _alike(one: PackedByteArray, other: PackedByteArray) -> float:
	var both: int = 0
	var any: int = 0
	for k: int in one.size():
		both += one[k] & other[k]
		any += one[k] | other[k]
	return float(both) / any
