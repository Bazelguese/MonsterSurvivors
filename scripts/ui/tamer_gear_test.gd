extends "res://scripts/ui/tamer_model_test.gd"
## Il camerino dei pezzi (docs/superpowers/plans/2026-12-28-equipaggiamento-e5-nel-gioco.md, passo E5a): il
## domatore si veste un pezzo per volta, cinque posti sopra il corpo base. La partita non li usa ancora.
## Terreno, folla, telecamera e movimenti sono quelli della vetrina del domatore, che questa scena estende.
## J testa, K spalle, L busto, U braccia, I gambe; V il set intero; P la sciarpa; N a caso.
## Prove: -- --check --quit-at-end con --headless --fixed-fps 60, a pezzi da lanciare insieme:
## --part=0 i pezzi e il confronto col forno, --part=1..4 tutte le combinazioni (un quarto ciascuna),
## --part=cloth --slice=1/8 la stoffa in ogni movimento (una fetta delle figure; --acts= come nella vetrina).
## -- --shots=<cartella>; -- --tour il giro da filmare con --write-movie (--half=1 e --half=2).

@export var gear: GearWardrobeData

const PIECE_KEYS: Array[Key] = [KEY_J, KEY_K, KEY_L, KEY_U, KEY_I]
const SLOT_NAMES: Array[String] = ["testa", "spalle", "busto", "braccia", "gambe"]
const SCARF_NAMES: Array[String] = ["ocra", "ruggine", "petrolio", "muschio", "notte", "osso", "rosa", "sole", "nera"]
## I vestiti interi: per ogni posto il set. I primi tre sono le classi (vuoto = capo scoperto).
const WHOLE: Array[Array] = [[&"hat", &"hat", &"hat", &"hat", &"hat"], [&"", &"hat", &"hat", &"hat", &"hat"], [&"hood", &"hood", &"hat", &"hat", &"hat"],
	[&"raven", &"raven", &"raven", &"raven", &"raven"], [&"diver", &"diver", &"diver", &"diver", &"diver"], [&"stag", &"stag", &"stag", &"stag", &"stag"]]
const WHOLE_NAMES: Array[String] = ["Cacciatore", "Specialista", "Stratega", "Corvo", "Palombaro", "Cervo"]
const MARKS: String = "res://art/tamer/gear/checks.json"
## Quanti triangoli può avere vestito di tutto punto, e quante combinazioni ci sono (ogni posto è pieno, tranne la testa).
const MOST_TRIANGLES: int = 11000
const COMBINATIONS: int = 1920
## Il primo movimento dopo la caduta, nell'elenco di _check_coat.
const AFTER_FALL: int = 10

# Cosa indossa in ogni posto: il nome del set (vuoto = niente).
var _worn: Array[StringName] = [&"hat", &"hat", &"hat", &"hat", &"hat"]
var _scarf: int = 0
var _mixed: Array[StringName] = []


func _ready() -> void:
	super()
	_dress_up()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_V:
			_wear((WHOLE.find(_worn) + 1) % WHOLE.size())
		KEY_P:
			_scarf = (_scarf + 1) % gear.scarves.size()
			_dress_up()
		KEY_N:
			_shuffle()
			_dress_up()
		KEY_J, KEY_K, KEY_L, KEY_U, KEY_I:
			var slot: int = PIECE_KEYS.find(key.physical_keycode)
			var names: Array[StringName] = _choices(slot)
			_worn[slot] = names[(names.find(_worn[slot]) + 1) % names.size()]
			_dress_up()
		_:
			super(event)


# Chi può stare in un posto; solo la testa può restare scoperta.
func _choices(slot: int) -> Array[StringName]:
	var out: Array[StringName] = []
	if slot == GearPieceData.Slot.HEAD:
		out.append(&"")
	for piece: GearPieceData in gear.of_slot(slot):
		out.append(piece.family)
	return out


func _shuffle() -> void:
	for slot: int in _worn.size():
		var names: Array[StringName] = _choices(slot)
		_worn[slot] = names[_rng.randi_range(0, names.size() - 1)]


func _wear(look: int) -> void:
	# La prova della stoffa veste da sé, sempre con l'aspetto 0: lì vale la figura che sta guardando.
	_worn.assign(WHOLE[look] if _mixed.is_empty() else _mixed)
	_dress_up()


func _dress_up() -> void:
	_tamer.wear_gear(gear, gear.scarves[_scarf], _pieces())
	_apply_outline()
	_tell()


func _pieces() -> Array[GearPieceData]:
	var out: Array[GearPieceData] = []
	for slot: int in _worn.size():
		out.append(gear.piece(_worn[slot], slot))
	return out


# Le falde del Corvo e del Cervo e i calzoni del Palombaro stanno più larghi del cappotto di sempre: come nel camerino
# dei set, la piega dell'anca di chi è in ginocchio arriva un po' più in là.
func _fold() -> float:
	return FOLD + 0.04


func _look_name(_look_index: int) -> String:
	return "/".join(_worn)


func _tell() -> void:
	if _worn.is_empty() or _photo:
		return
	var lines: PackedStringArray = []
	for slot: int in _worn.size():
		var piece: GearPieceData = gear.piece(_worn[slot], slot)
		lines.append("%s %s: %s" % [OS.get_keycode_string(PIECE_KEYS[slot]), SLOT_NAMES[slot], piece.title.get_slice(":", 0) if piece != null else "scoperta"])
	var whole: int = WHOLE.find(_worn)
	_help.text = "Il camerino dei pezzi    V set intero: %s    N a caso    P sciarpa: %s\n%s\nWASD cammina    %s\nQ / E gira la telecamera    Z / X la inclina    F distanza: %s    O folla    H filtro    T tempo %s" % [
			WHOLE_NAMES[whole] if whole >= 0 else "mescolato", SCARF_NAMES[_scarf], "    ".join(lines), "    ".join(MOVES), VIEW_NAMES[_view], "lento" if _slow else "normale"]


# --- Foto e giro da filmare --------------------------------------------------------------------------
# Figure mescolate: testa, spalle, busto, braccia, gambe, sciarpa.
const MIXES: Array[Array] = [[&"raven", &"hat", &"hat", &"stag", &"diver", 1], [&"", &"stag", &"raven", &"diver", &"hat", 0], [&"diver", &"raven", &"stag", &"hat", &"raven", 2],
	[&"hood", &"diver", &"hat", &"raven", &"stag", 0], [&"stag", &"hood", &"diver", &"stag", &"hat", 3], [&"hat", &"raven", &"diver", &"diver", &"stag", 1],
	[&"", &"diver", &"stag", &"raven", &"raven", 5], [&"raven", &"hood", &"raven", &"hat", &"diver", 0]]


func _take_shots(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	_help.visible = false
	for k: int in WHOLE.size() + MIXES.size():
		if k < WHOLE.size():
			_wear(k)
		else:
			_mix(MIXES[k - WHOLE.size()])
		for shot: Array in SHOTS:
			await _pose(shot)
			get_viewport().get_texture().get_image().save_png(folder.path_join("%02d_%s.png" % [k, shot[0]]))
	get_tree().quit()


func _mix(mix: Array) -> void:
	_worn.assign(mix.slice(0, 5))
	_scarf = mix[5]
	_dress_up()


# Prima si cambia un pezzo per volta, girandogli attorno; poi in corsa, a caso; poi alla distanza della partita.
func _tour() -> void:
	_photo = true
	_help.add_theme_font_size_override(&"font_size", 38)
	for view: Node3D in _squad_views:
		view.visible = false
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not "--half=2" in args:
		_wear(0)
		_caption("Il vestito di sempre")
		await _film(2.4, 3, 12.0, 0.0, 42.0, Vector2.ZERO, 0.0, false)
		for change: Array in [[0, &"raven"], [1, &"raven"], [3, &"diver"], [2, &"stag"], [4, &"raven"], [0, &"stag"], [1, &"diver"], [3, &"stag"], [2, &"raven"], [4, &"diver"], [0, &"diver"], [1, &"hood"], [2, &"hat"], [4, &"stag"], [3, &"raven"], [0, &""]]:
			_worn[change[0]] = change[1]
			_dress_up()
			var piece: GearPieceData = gear.piece(change[1], change[0])
			_caption(piece.title if piece != null else "Capo scoperto")
			await _film(1.7, 3, 12.0, _turn, 42.0, Vector2.ZERO, 0.0, false)
	if not "--half=1" in args:
		for mix: Array in MIXES:
			_mix(mix)
			_caption("Mescolati, in corsa")
			await _film(2.2, 2, 20.0, 0.0, 0.0, Vector2(6.0, 0.0), 2.2, false)
		for look: int in [3, 4, 5] as Array[int]:
			_scarf = 0
			_wear(look)
			_caption(WHOLE_NAMES[look] + ", tutti e cinque")
			await _film(3.0, 3, 12.0, 0.0, 70.0, Vector2.ZERO, 0.0, false)
		for mix: Array in MIXES.slice(0, 4):
			_mix(mix)
			_caption("Alla distanza della partita")
			await _film(2.0, 0, 45.0, 0.0, 0.0, Vector2(6.0, 0.0), 1.2, true)
	get_tree().quit()


func _caption(text: String) -> void:
	_help.text = text


func _film(seconds: float, view: int, tilt: float, from: float, spin: float, going: Vector2, bend: float, crowd: bool) -> void:
	_view = view
	_tilt = tilt
	_turn = from
	_tamer.on_moved(Vector2.ZERO)
	if going != Vector2.ZERO or from == 0.0:
		_tamer.face_now(Vector2(0.35, 1.0) if going == Vector2.ZERO else going)
	_show_crowd(crowd)
	var left: float = seconds
	while left > 0.0:
		await get_tree().process_frame
		var delta: float = get_process_delta_time()
		left -= delta
		_anim_time += delta
		for material: ShaderMaterial in _timed:
			material.set_shader_parameter(&"anim_time", _anim_time)
		_turn += spin * delta
		going = going.rotated(bend * delta)
		_tamer.position += Vector3(going.x, 0.0, going.y) * delta
		_tamer.on_moved(going)
		_follow()
		_update_crowd(delta)


# --- Controlli -------------------------------------------------------------------------------------
func _option(name_: String, usual: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(name_):
			return arg.get_slice("=", 1)
	return usual


func _check() -> void:
	var errors: ScriptErrors = ScriptErrors.new()
	OS.add_logger(errors)
	_photo = true
	var part: String = _option("--part=", "all")
	if part in ["0", "all"]:
		await _check_pieces()
	if part in ["1", "2", "3", "4", "all"]:
		await _check_every(part.to_int() - 1)
	if part in ["cloth", "all"]:
		_check_cloth()
	OS.remove_logger(errors)
	_expect(errors.count + errors.engine == 0, "nessun errore in tutta la prova %s" % errors.told_all())
	print("Camerino dei pezzi: %d sbagliati su %d" % [_wrong, _done])
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _wrong > 0 else 0)


func _check_pieces() -> void:
	var body: MeshInstance3D = _mesh_of(gear.body.model)
	var good: Array[String] = []
	for piece: GearPieceData in [gear.scarf] + gear.pieces:
		var mesh: MeshInstance3D = _mesh_of(piece.model)
		var right: bool = mesh.skin.get_bind_count() == body.skin.get_bind_count() and not piece.title.is_empty() and piece.cloth != null
		for bind: int in mesh.skin.get_bind_count():
			right = right and mesh.skin.get_bind_name(bind) == body.skin.get_bind_name(bind)
		if not right:
			good.append(piece.title)
		mesh.free()
	body.free()
	_expect(good.is_empty(), "ogni pezzo ha le ossa del corpo, un nome e il suo tessuto %s" % ", ".join(good))
	var counts: Array[int] = []
	var ways: int = 1
	for slot: int in GearPieceData.Slot.size():
		counts.append(_choices(slot).size())
		ways *= counts[-1]
	_expect(gear.pieces.size() == 22 and ways == COMBINATIONS, "22 pezzi: scelte per posto %s, %d combinazioni" % [counts, ways])
	_expect(gear.scarves.size() == SCARF_NAMES.size(), "%d colori della sciarpa" % gear.scarves.size())
	# Quello che monta il gioco è quello che il forno fa intero.
	var marks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MARKS))
	var off: Array[String] = []
	var seen: int = 0
	for key: String in marks:
		_worn.assign(Array(key.split("/")).map(func(id: String) -> StringName: return StringName(id)))
		_dress_up()
		if not _same(_mark(), marks[key]):
			off.append("%s %s invece di %s" % [key, _mark(), marks[key]])
		seen += 1
		await _rest(seen)
	_expect(marks.size() > 200 and off.is_empty(), "%d figure montate dal gioco sono quelle intere del forno %s" % [marks.size(), "; ".join(off.slice(0, 3))])
	_wear(0)
	_expect(_tamer.movements().size() >= 12, "il corpo ha tutti i movimenti (%d)" % _tamer.movements().size())
	# I colori della sciarpa cambiano solo la sciarpa.
	var first: Image = (_tamer.cloth as ImageTexture).get_image()
	_scarf = 1
	_dress_up()
	var second: Image = (_tamer.cloth as ImageTexture).get_image()
	var cell: Rect2i = Rect2i(GearOutfit.CELL * 2, 0, GearOutfit.CELL, GearOutfit.CELL)
	var changed: int = 0
	var outside: int = 0
	for y: int in range(0, first.get_height(), 3):
		for x: int in range(0, first.get_width(), 3):
			if first.get_pixel(x, y) != second.get_pixel(x, y):
				changed += 1
				outside += 0 if cell.has_point(Vector2i(x, y)) else 1
	_expect(changed > 200 and outside == 0, "un'altra sciarpa cambia solo la sciarpa (%d punti, %d fuori)" % [changed, outside])
	_scarf = 0


# I vestiti di prima si buttano a fine fotogramma: ogni tanto se ne lascia passare uno, se no riempiono la memoria.
func _rest(seen: int) -> void:
	if seen % 8 == 0:
		await get_tree().process_frame


# Come mark() di tools/gear_bake.py: quanti triangoli, e la somma dei loro angoli.
func _mark() -> Array[float]:
	var arrays: Array = _tamer.body().mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var x: float = 0.0
	var y: float = 0.0
	var z: float = 0.0
	for j: int in index:
		x += points[j].x
		y += points[j].y
		z += points[j].z
	return [index.size() / 3.0, x, y, z]


func _same(mine: Array[float], told: Array) -> bool:
	return mine[0] == told[0] and range(1, 4).all(func(k: int) -> bool: return absf(mine[k] - float(told[k])) < 0.05)


func _mesh_of(model: PackedScene) -> MeshInstance3D:
	var root: Node = model.instantiate()
	var mesh: MeshInstance3D = root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	mesh.owner = null
	mesh.get_parent().remove_child(mesh)
	root.free()
	return mesh


# Tutte le combinazioni (o un quarto): quanto pesano, quanto ci mette a cambiarsi, e niente buchi a polsi, gomiti e collo.
func _check_every(quarter: int) -> void:
	var most: int = 0
	var slowest: float = 0.0
	var total: float = 0.0
	var seen: int = 0
	var gaps: Array[String] = []
	for k: int in COMBINATIONS:
		if quarter >= 0 and k % 4 != quarter:
			continue
		var left: int = k
		for slot: int in _worn.size():
			var names: Array[StringName] = _choices(slot)
			_worn[slot] = names[left % names.size()]
			left /= names.size()
		var start: int = Time.get_ticks_usec()
		_dress_up()
		var took: float = (Time.get_ticks_usec() - start) / 1000.0
		slowest = maxf(slowest, took)
		total += took
		seen += 1
		most = maxi(most, _tamer.triangles())
		gaps.append_array(_gaps())
		await _rest(seen)
	_expect(most <= MOST_TRIANGLES, "%d combinazioni, al più %d triangoli (il limite è %d)" % [seen, most, MOST_TRIANGLES])
	_expect(gaps.is_empty(), "polsi, gomiti e collo chiusi in ogni combinazione (%d buchi) %s" % [gaps.size(), ", ".join(gaps.slice(0, 5))])
	print("Cambiarsi: %.1f ms in media, al più %.1f" % [total / seen, slowest])


# Guardando di lato a gomito, polso e collo, dal mezzo in fuori, c'è sempre qualcosa addosso.
func _gaps() -> Array[String]:
	var arrays: Array = _tamer.body().mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var found: Array[String] = []
	var down: Vector3 = Vector3(0.6, -0.8, 0.0)
	var shoulder: Vector3 = Vector3(0.176, 1.314, -0.005)
	for spot: Array in [["gomito", shoulder + down * 0.27, down], ["avambraccio", shoulder + down * 0.36, down], ["polso", shoulder + down * 0.44, down], ["mano", shoulder + down * 0.50, down],
			["collo", Vector3(0.0, 1.42, -0.01), Vector3.DOWN], ["collo", Vector3(0.0, 1.54, -0.005), Vector3.DOWN]]:
		for mirror: int in [1, -1]:
			var flip: Vector3 = Vector3(mirror, 1.0, 1.0)
			var from: Vector3 = (spot[1] as Vector3) * flip
			var along: Vector3 = (spot[2] as Vector3) * flip
			# Un po' storto: dritto passerebbe giusto sul filo fra due facce.
			var side: Vector3 = along.cross(Vector3.BACK).normalized().rotated(along.normalized(), 0.2)
			var near: PackedVector3Array = PackedVector3Array()
			for t: int in range(0, index.size(), 3):
				if points[index[t]].distance_squared_to(from) < 0.09:
					near.append_array([points[index[t]], points[index[t + 1]], points[index[t + 2]]])
			for way: Vector3 in [side, -side, side.cross(along), along.cross(side)] as Array[Vector3]:
				if not _hits(near, from, way):
					found.append("%s %s di %s" % [spot[0], "sinistro" if mirror > 0 else "destro", "/".join(_worn)])
	return found


func _hits(near: PackedVector3Array, from: Vector3, way: Vector3) -> bool:
	for t: int in range(0, near.size(), 3):
		if Geometry3D.ray_intersects_triangle(from, way, near[t], near[t + 1], near[t + 2]) != null:
			return true
	return false


# Le figure che insieme fanno incontrare ogni pezzo con ogni pezzo di ogni altro posto.
func _figures() -> Array[Array]:
	var out: Array[Array] = []
	var met: Dictionary[String, bool] = {}
	for whole: Array in WHOLE:
		out.append(whole)
		_meet(whole, met)
	while true:
		var best: Array = []
		var most: int = 0
		for k: int in COMBINATIONS:
			var figure: Array = []
			var left: int = k
			for slot: int in _worn.size():
				var names: Array[StringName] = _choices(slot)
				figure.append(names[left % names.size()])
				left /= names.size()
			var fresh: int = _pairs(figure).filter(func(pair: String) -> bool: return not met.has(pair)).size()
			if fresh > most:
				most = fresh
				best = figure
		if most == 0:
			return out
		out.append(best)
		_meet(best, met)
	return out


func _pairs(figure: Array) -> Array[String]:
	var out: Array[String] = []
	for a: int in figure.size():
		for b: int in range(a + 1, figure.size()):
			out.append("%d%s%d%s" % [a, figure[a], b, figure[b]])
	return out


func _meet(figure: Array, met: Dictionary[String, bool]) -> void:
	for pair: String in _pairs(figure):
		met[pair] = true


func _check_cloth() -> void:
	_read_acts()
	var only: Vector2i = _acts
	var figures: Array[Array] = _figures()
	var slice: String = _option("--slice=", "1/1")
	print("%d figure: ogni pezzo con ogni pezzo degli altri posti" % figures.size())
	for k: int in figures.size():
		if k % slice.get_slice("/", 1).to_int() == slice.get_slice("/", 0).to_int() - 1:
			_mixed.assign(figures[k])
			# Dopo la caduta riparte da in piedi: da terra nel gioco non ci si rialza di corsa.
			var groups: Array[Vector2i] = [Vector2i(0, AFTER_FALL), Vector2i(AFTER_FALL, 999)]
			if only.y < 999:
				groups = [only]
			for acts: Vector2i in groups:
				_acts = acts
				_check_coat(0)
	_mixed.clear()
