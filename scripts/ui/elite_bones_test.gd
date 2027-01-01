extends "res://scripts/ui/elite_return_test.gd"
## Prova degli élite con le ossa (scenes/tests/test_elite_bones.tscn; progetto in
## docs/superpowers/specs/2026-12-29-elite-con-le-ossa-design.md), nella partita vera.
## Aperta da sola, senza opzioni, si gioca: nell'arena passano gli élite di tutte le linee, uno alla volta, con un po' di folla e senza
## livelli da salire (F6 mette e toglie le ossa, per confronto).
## Dopo --: --quit-at-end; --in=arena|moor|canyon|wood; --line=<linea> (i nomi sono quelli di LINES; da lanciare più linee insieme); --only=<gruppi separati da virgola> fra nascita, passo, colpi,
## tacca, terra, battuto, aspetto, tasto, tanti, speciali (solo in brughiera e nel Bosco: Colosso, creatura rara, caccia, guerra), partita; con lo schermo finto --shots=<cartella> fotografa i momenti (--old
## col disegno di prima, --hour=0|1|2) e --tour gira il filmato (--write-movie; --old); --tour --lines=<linee separate da virgola>
## ne passa più d'una, col nome: cammina e fa le sue due mosse (con --falls: crolla, e battuto torna piccolo).
## --tour --specials --in=moor: la creatura rara, il Colosso, chi dà la caccia, due guardiani che si battono (le linee con --lines=).

const SEEN: Array[StringName] = [&"light_spots", &"light_glows", &"light_gain", &"burst_amount", &"focus_a", &"focus_b", &"area_radius", &"clear_radius", &"icon_radius", &"see_through_share", &"front_gap", &"icons_off"]

## Ogni linea: il passo da élite e i movimenti delle sue due mosse. Una linea nuova va aggiunta qui.
const LINES: Dictionary[String, Array] = {
	"fire": ["prowl", "leap", "tail"], "earth": ["run", "hit", "call"], "metal": ["run", "leap", "place"], "corruption": ["prowl", "hit", "cast"],
	"water": ["prowl", "call", "call"], "air": ["prowl", "cast", "hit"], "nature": ["run", "call", "cast"], "lightning": ["run", "cast", "call"],
	"falena": ["prowl", "cast", "cast"], "scarabeo": ["prowl", "cast", "leap"], "barracuda": ["prowl", "cast", "cast"], "sfinge": ["prowl", "place", "cast"],
	"coniglio": ["prowl", "cast", "cast"], "leone": ["prowl", "cast", "cast"], "lombrico": ["run", "cast", "place"], "squalo": ["prowl", "cast", "leap"],
	"agnello": ["run", "cast", "leap"], "scorpione": ["run", "cast", "hit"], "pipistrello": ["prowl", "hit", "leap"], "axolotl": ["prowl", "cast", "place"],
	"cavalluccio": ["run", "call", "cast"], "cervo": ["prowl", "cast", "call"], "scoiattolo": ["prowl", "cast", "leap"], "clamidosauro": ["go", "cast", "cast"],
	"elefante": ["run", "cast", "place"], "pescepalla": ["run", "place", "cast"], "upupa": ["prowl", "cast", "cast"], "formica": ["prowl", "hit", "place"],
	"cuculo": ["prowl", "cast", "cast"], "martin": ["prowl", "cast", "leap"], "istrice": ["prowl", "cast", "cast"], "lucciola": ["prowl", "cast", "cast"],
	"ghepardo": ["prowl", "leap", "cast"], "rana": ["run", "cast", "cast"], "gipeto": ["prowl", "cast", "cast"], "bruco": ["run", "cast", "leap"],
	"grillo": ["prowl", "cast", "hit"], "canocchia": ["prowl", "cast", "hit"], "casuario": ["run", "cast", "tail"], "diavolo": ["prowl", "cast", "tail"],
	"cactus": ["run", "cast", "call"], "calamaro": ["prowl", "cast", "cast"], "rana_pescatrice": ["run", "place", "hit"], "chitone": ["prowl", "place", "hit"],
	"vespa": ["prowl", "cast", "leap"], "planaria": ["prowl", "call", "cast"], "fregata": ["prowl", "cast", "cast"], "ragno": ["prowl", "cast", "place"],
	"megattera": ["prowl", "cast", "cast"], "granchio": ["prowl", "cast", "cast"], "ratto_canguro": ["prowl", "cast", "cast"], "serpente": ["prowl", "cast", "cast"],
	"geco": ["prowl", "place", "cast"], "stella_canestro": ["prowl", "call", "cast"],
}

## Chi di suo ha le zampe a terra ma da élite scivola sospeso.
const HOVERS: PackedStringArray = ["falena"]

var _bones: EliteBones
# La linea di cui parla la prova (--line=).
var _kin: String = "fire"
# In battaglia passano tutte, una dopo l'altra (tranne con --line=): a che punto si è.
var _turn: int = 0
var _attacks: EliteAttacks
# La scritta dei filmati.
var _told: Label


func _run() -> void:
	await _open()
	_bones = _main.get_node(^"EliteBones") as EliteBones
	if LINES.has(_element):
		_kin = _element
	_attacks = _main.get_node(^"EliteAttacks") as EliteAttacks
	if OS.get_cmdline_user_args().is_empty():
		RenderingServer.render_loop_enabled = true
		# Il domatore non muore, e l'élite ha meno vita: serve a guardarlo, non a vincere.
		var known: Dictionary[int, bool] = {}
		await _play(INF, func() -> void:
			_tamer.hp = _tamer.data.max_hp
			for i: int in _horde._count:
				if _horde._elite_id[i] >= 0 and not known.has(_horde._elite_id[i]):
					known[_horde._elite_id[i]] = true
					_horde._hp[i] *= 0.4, 5)
		return
	if not _has("--tour") and _shots.is_empty():
		# Nessuno lo colpisce e nessuno gli va addosso: i colpi li fa partire la prova.
		for named: String in ["Squad", "Projectiles"]:
			_main.get_node(named).process_mode = Node.PROCESS_MODE_DISABLED
	if _has("--tour"):
		if _has("--specials"):
			await _film_specials()
		elif _lines_asked().is_empty():
			await _film()
		else:
			await _film_lines()
	elif not _shots.is_empty():
		await _shoot()
	else:
		for group: Array in [["nascita", _birth_checks], ["passo", _walk_checks], ["colpi", _strike_checks], ["tacca", _stagger_checks], ["terra", _down_checks], ["battuto", _defeat_checks], ["aspetto", _look_checks], ["tasto", _switch_checks], ["tanti", _many_checks], ["speciali", _special_checks], ["partita", _game_checks]]:
			if _only.is_empty() or _only.has(group[0]):
				print("--- %s" % group[0])
				# Gli élite lo colpiscono per tutta la prova: non deve morire, se no la partita finisce.
				_tamer.hp = _tamer.data.max_hp
				await (group[1] as Callable).call()
		_check("nessun errore in tutta la prova, di script o del motore", _errors.count == 0 and _errors.engine == 0, _errors.told_all())
	OS.remove_logger(_errors)
	print("GLI ÉLITE CON LE OSSA (%s): %d controlli, %d sbagliati" % [_where, _checks, _wrong])
	if _has("--quit-at-end"):
		get_tree().quit(1 if _wrong > 0 else 0)


# --- Attrezzi ---

# Un élite di quella linea col suo corpo già addosso, che non attacca finché non lo si chiede.
func _born(side: float = 3.0, ahead: float = 1.0) -> int:
	var id: int = _elite(_kin, side, ahead)
	_attacks._elites[id]["cooldown"] = INF
	_horde.enemy_types[_horde._type[_index(id)]].monster.rig_at(2)
	for n: int in 200:
		if _figure(id) != null and _figure(id).visible:
			break
		await get_tree().process_frame
	return id


func _figure(id: int) -> EliteBody:
	var figure: EliteBody = _bones.body_of(id)
	return figure if figure != null and figure.body != null else null


func _role(id: int) -> String:
	var figure: EliteBody = _figure(id)
	return "" if figure == null else String(figure.body.data.roles.find_key(String(figure.body.clip)))


# Nel riquadro dell'orda ci sono solo i segni.
func _signs_only(id: int) -> bool:
	return _horde._buffer[_index(id) * Horde.STRIDE + 13] < 0.0


# Quante volte si vede il corpo di quell'élite: deve essere sempre una.
func _drawn(id: int) -> int:
	var times: int = 0
	var i: int = _index(id)
	if i >= 0 and _horde._buffer[i * Horde.STRIDE] != 0.0 and not _signs_only(id):
		times += 1
	if _figure(id) != null and _figure(id).visible:
		times += 1
	var small: ReturnFigure = _returns.figure_of(id)
	if small != null and small.step_now() != ReturnFigure.Step.HOLD:
		times += 1
	return times


func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)


# Gli fa caricare quella mossa (0 o 1) contro il domatore, adesso.
func _attack_with(id: int, move: int) -> void:
	_attacks._elites[id]["next"] = move
	_attacks._elites[id]["cooldown"] = 0.0
	for n: int in 5:
		await get_tree().process_frame
		if _attacks._elites[id]["attack"] >= 0:
			return


# Da dove la sua prima mossa ci arriva.
func _away() -> float:
	return 3.4 if LINES[_kin][1] == "leap" else 1.8


func _wipe() -> void:
	for i: int in _horde._count:
		if _horde._hp[i] > 0.0:
			_horde._hp[i] = 0.0
			_horde._dead_pending += 1
			if _horde._elite_id[i] >= 0:
				_horde._removed_ids.append(_horde._elite_id[i])
				_horde._removed_positions.append(_horde._pos[i])
	await _clear()


func _next_kin() -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--line="):
			return _kin
		if arg.begins_with("--from=") and _turn == 0:
			_turn = arg.get_slice("=", 1).to_int()
	_turn += 1
	return LINES.keys()[(_turn - 1) % LINES.size()]


# Una battaglia che non finisce: un élite alla volta, e un po' di folla.
func _play(seconds: float, each_frame: Callable, crowd: int = 12) -> void:
	for named: String in ["Squad", "Projectiles", "CombatSystem"]:
		_main.get_node(named).process_mode = Node.PROCESS_MODE_INHERIT
	var clock: float = 0.0
	var alone: float = 2.0
	while clock < seconds and is_inside_tree():
		await get_tree().process_frame
		clock += get_process_delta_time()
		each_frame.call()
		var there: bool = false
		var others: int = 0
		for i: int in _horde._count:
			there = there or _horde._elite_id[i] >= 0
			others += int(_horde._elite_id[i] < 0)
		alone = 0.0 if there else alone + get_process_delta_time()
		if alone > 2.5:
			alone = 0.0
			_elite(_next_kin(), 7.0, 2.0)
		if others < crowd:
			_horde.spawn(1)


# --- Foto e filmato ---

# Un giro intero: cammina, i due colpi, una tacca, a terra, si rialza, battuto. Ogni voce: nome, che fare, e
# quanti fotogrammi dopo fotografare.
func _story(id: int) -> Array[Array]:
	return [
		["1_passo", func() -> void: pass, [0, 8, 16, 24]],
		["2_coda", _attack_with.bind(id, 1), [10, 40, 62, 66, 70, 76, 90]],
		["3_tacca", func() -> void: _horde._topple(_index(id)), [3, 8, 16]],
		["4_affondo", _attack_with.bind(id, 0), [10, 40, 58, 64, 70, 76, 90]],
		["5_terra", func() -> void: _horde._lay_down(_index(id)), [4, 9, 16, 60, 125, 140, 155, 166]],
		["7_segni", func() -> void: _horde._locks.give_all_states(), [3, 12]],
		["7_segni_a_terra", _lie_with_signs.bind(id), [40]],
		["8_pietra", _turn_to_stone.bind(id), [10, 30]],
		["8_raffica", _hide_scene.bind(id), [20]],
		["9_folla", _crowd.bind(id), [30, 45]],
		["9_folla_a_terra", func() -> void: _horde._lay_down(_index(id)), [40]],
		["9_coperto", _hide_behind.bind(id), [30]],
		["6_battuto", func() -> void: _defeat(id), [3, 8, 14, 20, 26, 34, 42, 52, 60, 70, 84, 95, 110]],
	]


# Nel canyon: dietro una roccia, dove si deve vedere la sagoma viola con gli occhi rossi.
func _hide_behind(id: int) -> void:
	var shape: MapShape = _bones.map_shape
	if shape == null:
		return
	for near: int in range(0, 3000):
		var p: Vector2 = _tamer_at() + Vector2.from_angle(near * 2.4) * sqrt(near) * 1.6
		var wall: float = shape.roof_at(p + Vector2(0.0, 1.6)) - shape.height_at(p)
		if shape.is_free(p, false) and wall > 1.3 and wall < 6.0 and shape.is_free(p + Vector2(0.0, 6.0), false):
			_tamer.on_start_drawn(p + Vector2(0.0, 6.0))
			await _frames(90)
			_horde._speed[_index(id)] = 0.0
			_horde._pos[_index(id)] = p
			return


func _lie_with_signs(id: int) -> void:
	_horde._locks.give_all_states()
	_horde._lay_down(_index(id))


func _turn_to_stone(id: int) -> void:
	_horde._status[_index(id)] |= Horde.STATUS_STUN
	_horde._stun_left[_index(id)] = 1.0
	_horde._stone[_index(id)] = 1
	_horde._write_look(_index(id))


# La scena da vedere è dietro di lui.
func _hide_scene(id: int) -> void:
	var back: Vector2 = _horde._screen_side().orthogonal()
	if _tilted(back) < 0.0:
		back = -back
	_horde.on_shot_framed(PackedVector2Array([_horde._pos[_index(id)] + back * 3.0, _horde._pos[_index(id)] + back * 4.0]), 1.0)


# Più di zero = si allontana dalla telecamera.
func _tilted(way: Vector2) -> float:
	return -Vector3(way.x, 0.0, way.y).dot(get_viewport().get_camera_3d().global_basis.z)


func _crowd(id: int) -> void:
	_horde.on_shot_framed(PackedVector2Array(), 0.0)
	_horde.spawn(40)
	var k: int = 0
	for i: int in _horde._count:
		if _horde._elite_id[i] < 0:
			_horde._pos[i] = _horde._pos[_index(id)] + Vector2.from_angle(k * 2.4) * (1.0 + k * 0.09)
			k += 1


func _shoot() -> void:
	DirAccess.make_dir_recursive_absolute(_shots)
	_set_hour()
	_main.get_node(^"Squad").process_mode = Node.PROCESS_MODE_DISABLED
	for view: Node3D in _squad._views:
		view.scale = Vector3.ONE * 0.001
	var id: int = await _born(3.4, 0.6)
	if _has("--old"):
		await _key(KEY_F6)
	await _frames(40)
	for part: Array in _story(id):
		if not _only.is_empty() and not _only.has(part[0]) and part[0] != "6_battuto":
			continue
		# Sempre alla stessa distanza dal domatore.
		if part[0] != "6_battuto" and part[0] != "9_coperto":
			_horde._pos[_index(id)] = _tamer_at() + _horde._screen_side() * 3.0
			await _frames(8)
		await (part[1] as Callable).call()
		var clock: int = 0
		for mark: int in part[2]:
			while clock < mark:
				await get_tree().process_frame
				clock += 1
			await _shot("%s_%03d" % [part[0], mark], _index(id))
		await _frames(50)


func _film() -> void:
	_set_hour()
	# Lui e il domatore, che ogni tanto si allontana: così lo si vede anche camminare.
	_main.get_node(^"Squad").process_mode = Node.PROCESS_MODE_DISABLED
	(_main.get_node(^"Squad") as Node3D).visible = false
	var id: int = await _born(4.5, 0.6)
	if _has("--old"):
		await _key(KEY_F6)
	RenderingServer.render_loop_enabled = true
	var from: int = Engine.get_process_frames()
	await _frames(60)
	for part: Array in _story(id):
		if (part[0] as String)[0] in ["1", "7", "8", "9"]:
			continue
		if _index(id) < 0:
			break
		_horde._hp[_index(id)] = _horde._kind_max_hp[_horde._type[_index(id)]]
		await (part[1] as Callable).call()
		await _frames({"2_coda": 115, "3_tacca": 45, "4_affondo": 115, "5_terra": 200, "6_battuto": 150}[part[0]])
		if part[0] in ["2_coda", "4_affondo"]:
			Input.action_press(&"move_left")
			await _frames(35)
			Input.action_release(&"move_left")
			await _frames(75)
	print("TAGLIO %d %d" % [from, Engine.get_process_frames()])


# Una cosa dopo l'altra, col suo nome in alto.
func _film_specials() -> void:
	_set_hour()
	_main.get_node(^"Squad").process_mode = Node.PROCESS_MODE_DISABLED
	(_main.get_node(^"Squad") as Node3D).visible = false
	var told: Label = _caption()
	var moor: ZonesHorde = _horde as ZonesHorde
	var far: Vector2 = _horde._screen_side()
	var up: Vector2 = Vector2(far.y, -far.x)
	var kins: PackedStringArray = _lines_asked()
	if kins.is_empty():
		kins = ["leone", "earth", "squalo", "scorpione"]
	for kin: String in kins:
		_kind_of(kin).monster.rig_at(0)
		_kind_of(kin).monster.rig_at(2)
	for kin: String in kins:
		var rare: EnemyData = moor._rares.keys().filter(func(one: EnemyData) -> bool: return one.monster == _kind_of(kin).monster)[0]
		moor.on_rare_wanted(rare, _tamer_at() - far * 11.0 + up * 1.5, _tamer_at() + far * 60.0 + up * 1.5, 1.0)
		await _take("Creatura rara: %s" % _kind_of(kin).monster.name_at(0), 52)
		moor.on_walker_dismissed()
		await _cut()
	for kin: String in kins.slice(0, 2):
		var giant: EnemyData = moor._rares.keys().filter(func(one: EnemyData) -> bool: return one.monster == _kind_of(kin).monster)[0]
		moor.on_colossus_wanted(giant, _tamer_at() - far * 7.0 + up * 1.5, _tamer_at() + far * 60.0 + up * 1.5, 1.0)
		var id: int = _last_id()
		_attacks._elites[id]["cooldown"] = INF
		await _take("Il Colosso: %s" % _kind_of(kin).monster.name_at(2), 150)
		_attacks._elites[id]["cooldown"] = 0.0
		await _take(told.text, 100)
		_attacks._elites[id]["cooldown"] = INF
		_horde._pos[_index(id)] = _tamer_at() - far * 3.0 + up * 1.5
		await _frames(20)
		await _take(told.text, 30)
		_defeat(id)
		await _take(told.text, 130)
		await _cut()
	moor.on_guardian_wanted(0, _kind_of(kins[2]), _tamer_at() + far * 13.0 + up, 1.0)
	moor.on_hunter_wanted(0)
	_attacks._elites[_last_id()]["cooldown"] = INF
	await _take("Chi dà la caccia: %s" % _kind_of(kins[2]).monster.name_at(2), 170)
	await _cut()
	for k: int in 2:
		moor.on_guardian_wanted(k + 1, _kind_of(kins[k * 3]), _tamer_at() + far * (4.0 - 8.0 * k) + up * 2.5, 1.0)
		moor.on_duelist_wanted(k + 1, _tamer_at() + up * 2.5)
		_attacks._elites[_last_id()]["cooldown"] = INF
	await _take("Due guardiani in guerra", 260)
	print("TAGLI FINITI")


func _caption() -> Label:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 100
	var told: Label = Label.new()
	told.name = "Told"
	told.position = Vector2(60, 300)
	told.size = Vector2(700, 100)
	told.add_theme_font_size_override(&"font_size", 40)
	told.add_theme_constant_override(&"outline_size", 12)
	told.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(told)
	add_child(layer)
	_told = told
	return told


func _take(named: String, frames: int) -> void:
	_told.text = named
	RenderingServer.render_loop_enabled = true
	var from: int = Engine.get_process_frames()
	for n: int in frames:
		_tamer.hp = _tamer.data.max_hp
		await get_tree().process_frame
	print("TAGLIO %d %d" % [from, Engine.get_process_frames()])
	RenderingServer.render_loop_enabled = false


func _cut() -> void:
	(_horde as ZonesHorde)._dueling.clear()
	await _wipe()


func _lines_asked() -> PackedStringArray:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--lines="):
			return arg.get_slice("=", 1).split(",")
	return PackedStringArray()


# Una linea dopo l'altra: arriva camminando, fa la prima mossa, poi la seconda. In alto chi è e cosa sta facendo.
func _film_lines() -> void:
	_set_hour()
	_main.get_node(^"Squad").process_mode = Node.PROCESS_MODE_DISABLED
	(_main.get_node(^"Squad") as Node3D).visible = false
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 100
	var told: Label = Label.new()
	told.position = Vector2(60, 300)
	told.size = Vector2(520, 100)
	told.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	told.add_theme_font_size_override(&"font_size", 40)
	told.add_theme_constant_override(&"outline_size", 12)
	told.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(told)
	add_child(layer)
	for named: String in _lines_asked():
		_kin = named
		RenderingServer.render_loop_enabled = false
		var id: int = await _born(6.2, 0.4)
		_horde._pos[_index(id)] = _tamer_at() + _horde._screen_side() * 6.2
		await _frames(20)
		RenderingServer.render_loop_enabled = true
		var from: int = Engine.get_process_frames()
		var kind: EnemyData = _attacks._elites[id]["kind"]
		told.text = kind.monster.name_at(kind.stage - 1)
		if _has("--falls"):
			_horde._pos[_index(id)] = _tamer_at() + _horde._screen_side() * 3.4
			await _frames(12)
			_horde._lay_down(_index(id))
			await _frames(70)
			_defeat(id)
			await _frames(80)
			print("TAGLIO %s %d %d" % [named, from, Engine.get_process_frames()])
			RenderingServer.render_loop_enabled = false
			await _wipe()
			continue
		await _frames(105)
		for move: int in 2:
			told.text = "%s\n%s" % [kind.monster.name_at(kind.stage - 1), kind.elite_techniques[move].display_name]
			_tamer.hp = _tamer.data.max_hp
			if LINES[_kin][move + 1] != "leap":
				_horde._pos[_index(id)] = _tamer_at() + _horde._screen_side() * minf(2.6, _horde._pos[_index(id)].distance_to(_tamer_at()))
			await _attack_with(id, move)
			await _frames(135)
		print("TAGLIO %s %d %d" % [named, from, Engine.get_process_frames()])
		RenderingServer.render_loop_enabled = false
		_defeat(id)
		await _wipe()


# --- Controlli ---

func _birth_checks() -> void:
	var id: int = _elite(_kin)
	_attacks._elites[id]["cooldown"] = INF
	var always: bool = true
	var frames: int = 0
	# Lo scheletro si legge in sottofondo, a tempo vero; qui i fotogrammi volano.
	var since: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - since < 15000 and _figure(id) == null:
		await get_tree().process_frame
		frames += 1
		# Con la macchina carica l'attesa è lunga: il domatore non deve cadere intanto, se no la partita si ferma.
		_tamer.hp = _tamer.data.max_hp
		always = always and _drawn(id) == 1
	_check("il corpo arriva da solo, e intanto si vede il disegno", _figure(id) != null and always, "%d fotogrammi" % frames)
	await _frames(3)
	var figure: EliteBody = _figure(id)
	var i: int = _index(id)
	_check("adesso si vede una volta sola: il corpo, e nel riquadro solo i segni", _drawn(id) == 1 and _signs_only(id) and figure.visible)
	_check("sta dove dice l'orda", _flat(figure.global_position).distance_to(_horde._pos[i]) < 0.01, "%.3f" % _flat(figure.global_position).distance_to(_horde._pos[i]))
	_check("è grande come il disegno", absf(figure.body.scale.y - _horde._kind_draw_half[_horde._type[i]] * 2.0) < 0.001)
	_check("ha i piedi sul terreno", absf(figure.global_position.y - TerrainData.ground(_horde.terrain, _horde._pos[i]).y) < 0.01)
	# Una linea sola nell'elenco: le altre restano come prima.
	var all_lines: EliteBonesConfig = _bones.config
	_bones.config = all_lines.duplicate()
	_bones.config.lines = [_horde.enemy_types[_horde._type[i]].monster] as Array[MonsterData]
	var other: int = _elite("earth" if _kin != "earth" else "fire", -4.0)
	_bones.config = all_lines
	if other >= 0:
		await _frames(40)
		_check("chi non è nell'elenco resta un disegno intero", _bones.body_of(other) == null and not _signs_only(other) and _drawn(other) == 1)
	await _wipe()
	_check("finito, non resta nessun corpo", _bones.get_child_count() == 0 and _bones.count() == 0)


func _walk_checks() -> void:
	var id: int = await _born(9.0, 3.0)
	await _frames(50)
	var worst: float = 0.0
	var pace: Vector2 = Vector2(INF, 0.0)
	var gaits: Dictionary[StringName, int] = {}
	var changes: int = 0
	var was: StringName = &""
	for n: int in 150:
		await get_tree().process_frame
		var figure: EliteBody = _figure(id)
		worst = maxf(worst, figure.slip(figure.body.scale.y))
		pace = Vector2(minf(pace.x, figure.body.pace), maxf(pace.y, figure.body.pace))
		gaits[figure.gait()] = 1
		if figure.gait() != was:
			changes += 1
			was = figure.gait()
	_check("cammina col suo passo da élite", gaits.size() == 1 and gaits.has(_gait_clip(id, LINES[_kin][0])), str(gaits.keys()))
	_check("né al rallentatore né di corsa", pace.x > 0.7 and pace.y < 1.5, "%.2f-%.2f" % [pace.x, pace.y])
	_check("il passo copre la strada che fa", worst < 0.12, "%.2f unità al secondo" % worst)
	_horde._pos[_index(id)] = _tamer_at() + _horde._screen_side() * 9.0
	await _frames(30)
	var feet: Array = await _feet(id)
	if feet.is_empty():
		_check("sta sospeso: niente piedi a terra da guardare", HOVERS.has(_kin) or _figure(id).body.data.floats or _figure(id).body.data.legs.is_empty())
	else:
		_check("i piedi che poggiano restano dove sono", (feet[0] as float) < 0.22, "%.2f unità al secondo, %d appoggi" % feet)
	_check("non cambia passo di continuo", changes == 1, "%d" % changes)
	var figure: EliteBody = _figure(id)
	var right: bool = _horde._facing_right[_index(id)] == 1
	_check("guarda dove dice l'orda", (figure.body.scale.x < 0.0) == right)
	# Rallentato: un passo più corto, sempre senza scivolare.
	_horde._speed[_index(id)] = 0.6
	await _frames(50)
	_check("rallentato fa passi più corti o più lenti", (figure.gait() == _gait_clip(id, "go") or figure.gait() == _gait_clip(id, LINES[_kin][0])) and figure.slip(figure.body.scale.y) < 0.15, "%s, %.2f" % [figure.gait(), figure.slip(figure.body.scale.y)])
	_horde._speed[_index(id)] = 0.0
	await _frames(40)
	_check("fermo, sta fermo", _role(id) == "stand", _role(id))
	# Un contraccolpo non lo fa galoppare.
	_horde._speed[_index(id)] = 1.6
	await _frames(50)
	_horde._knock[_index(id)] = Vector2(14.0, 0.0)
	var galloped: bool = false
	for n: int in 20:
		await get_tree().process_frame
		galloped = galloped or figure.gait() == _gait_clip(id, "gallop") or (figure.gait() == _gait_clip(id, "run") and LINES[_kin][0] != "run")
	_check("spinto da un colpo non si mette a correre", not galloped)
	# A gioco fermo resta nella posa.
	_horde.on_sim_speed_changed(0.0)
	await _frames(3)
	var second: float = figure.body.clip_time
	await _frames(20)
	_check("a gioco fermo resta nella posa", figure.body.clip_time == second)
	_horde.on_sim_speed_changed(1.0)
	await _wipe()


func _gait_clip(id: int, role: String) -> StringName:
	return StringName(_figure(id).body.data.roles[role] as String)


# Quanto si muovono davvero, sul terreno, i piedi mentre poggiano (sono in basso e il corpo gli passa sopra): la mediana, e
# quanti appoggi ha visto. Lui cammina
# di traverso allo schermo, quindi la strada è tutta lungo la destra della telecamera. Vuoto = non ha zampe che poggiano.
func _feet(id: int) -> Array:
	var body: RigBody = _figure(id).body
	var data: RigData = body.data
	var soles: Array[PackedInt32Array] = []
	for k: int in range(2, data.legs.size(), 4):
		var sole: PackedInt32Array = PackedInt32Array()
		for n: int in data.points.size():
			for j: int in range(n * 4, n * 4 + 4):
				if data.point_bones[j] == data.legs[k] and data.point_weights[j] > 0.9:
					sole.append(n)
		if not sole.is_empty():
			soles.append(sole)
	if soles.is_empty() or data.floats or HOVERS.has(_kin):
		return []
	var right: Vector3 = _horde._quad_basis.x
	var tracks: Array[PackedVector2Array] = []
	var roads: PackedFloat32Array = PackedFloat32Array()
	for sole: PackedInt32Array in soles:
		tracks.append(PackedVector2Array())
	for n: int in 150:
		await get_tree().process_frame
		var at: PackedVector2Array = body.places()
		var unit: float = body.scale.y / data.picture_size
		var along: float = _figure(id).global_position.dot(right)
		roads.append(along)
		for k: int in soles.size():
			var low: float = INF
			var middle: float = 0.0
			for point: int in soles[k]:
				low = minf(low, at[point].y)
				middle += at[point].x / soles[k].size()
			tracks[k].append(Vector2(along + (middle - data.picture_size * 0.5) * unit * signf(body.scale.x), low * unit))
	var moves: PackedFloat32Array = PackedFloat32Array()
	for track: PackedVector2Array in tracks:
		var floor_at: float = INF
		for spot: Vector2 in track:
			floor_at = minf(floor_at, spot.y)
		for n: int in range(2, track.size()):
			var road: float = roads[n] - roads[n - 2]
			var foot: float = track[n].x - track[n - 2].x
			if maxf(track[n].y, track[n - 2].y) < floor_at + 0.12 and (foot - road) * road < 0.0:
				moves.append(absf(foot) * 30.0)
	moves.sort()
	return [moves[moves.size() / 2], moves.size()] if moves.size() > 0 else [INF, 0]


func _strike_checks() -> void:
	for move: int in 2:
		# Chi salta o carica parte da lontano; gli altri devono arrivarci.
		var id: int = await _born(3.4 if LINES[_kin][move + 1] == "leap" else 1.8, 0.5)
		var technique: TechniqueData = _attacks._elites[id]["kind"].elite_techniques[move]
		var role: String = LINES[_kin][move + 1]
		await _attack_with(id, move)
		await _frames(2)
		_check("%s: carica col suo movimento" % technique.display_name, _role(id) == role and _figure(id).doing() == EliteBody.Doing.CHARGE, _role(id))
		var beats: PackedFloat32Array = _figure(id).body.data.clips[String(_figure(id).body.clip)]["beats"]
		var charged: float = 0.0
		var lost: float = 0.0
		var frames: int = 0
		while _attacks._elites[id]["attack"] >= 0 and frames < 200:
			charged = _figure(id).body.clip_time
			await get_tree().process_frame
			frames += 1
			lost = maxf(lost, _flat(_figure(id).global_position).distance_to(_shown_at(id)))
		_check("%s: colpisce nell'istante in cui il segno scatta" % technique.display_name, absf(_figure(id).body.clip_time - beats[1]) < 0.05, "a %.2f, il colpo è a %.2f (prima %.2f)" % [_figure(id).body.clip_time, beats[1], charged])
		_check("%s: per tutto il tempo sta dove dice l'orda" % technique.display_name, lost < 0.03, "%.3f" % lost)
		await _frames(45)
		_check("%s: poi torna a camminare" % technique.display_name, _figure(id).doing() == EliteBody.Doing.WALK or _role(id) == "hit", _role(id))
		await _wipe()
	# Mentre carica va a terra: niente colpo a vuoto.
	var id: int = await _born(_away())
	await _attack_with(id, 0)
	await _frames(20)
	_horde._lay_down(_index(id))
	await _frames(4)
	_check("a terra mentre carica: cade da lì", _role(id) == "fall" and _figure(id).doing() == EliteBody.Doing.LIE, _role(id))
	await _wipe()
	# E stordito: lascia perdere.
	id = await _born(2.0)
	await _attack_with(id, 1)
	await _frames(20)
	_horde._status[_index(id)] |= Horde.STATUS_STUN
	_horde._stun_left[_index(id)] = 1.0
	await _frames(4)
	_check("stordito mentre carica: il colpo si perde e smette", _attacks._elites[id]["attack"] < 0 and _figure(id).doing() == EliteBody.Doing.WALK, _role(id))
	await _frames(10)
	_check("e resta in piedi, afflosciato", _role(id) == "stand" and not _figure(id).body.moods.is_empty(), _role(id))
	await _wipe()


# Dove sta il riquadro coi segni, tolto quanto è spostato in avanti.
func _shown_at(id: int) -> Vector2:
	var b: int = _index(id) * Horde.STRIDE
	var side: float = _horde._kind_draw_half[_horde._type[_index(id)]] * 2.0
	var at: Vector3 = Vector3(_horde._buffer[b + 3], _horde._buffer[b + 7], _horde._buffer[b + 11]) - _horde._quad_basis.y * side * 0.5 - _horde._quad_basis.z * side * HordeBones.SIGNS_FRONT
	return _flat(at)


func _stagger_checks() -> void:
	var id: int = await _born(4.0)
	await _frames(20)
	_horde._flash_left[_index(id)] = _horde._flash_seconds
	await _frames(3)
	_check("un colpo qualunque non lo fa trasalire", _role(id) != "hurt", _role(id))
	_horde._topple(_index(id))
	await _frames(3)
	_check("una tacca di Squilibrio sì", _role(id) == "hurt" and _figure(id).doing() == EliteBody.Doing.FLINCH, _role(id))
	await _frames(50)
	_check("poi torna a camminare", _figure(id).doing() == EliteBody.Doing.WALK)
	await _attack_with(id, 0)
	await _frames(5)
	_horde._topple(_index(id))
	await _frames(3)
	_check("ma se sta caricando continua a caricare", _figure(id).doing() == EliteBody.Doing.CHARGE, _role(id))
	await _wipe()


func _down_checks() -> void:
	var id: int = await _born(4.0)
	await _frames(20)
	_horde._lay_down(_index(id))
	await _frames(2)
	_check("va a terra col suo movimento", _role(id) == "fall")
	await _frames(70)
	var figure: EliteBody = _figure(id)
	var b: int = _index(id) * Horde.STRIDE
	_check("e resta svenuto", _role(id) == "fall" and figure.body.clip_time >= figure.body.clip_seconds(figure.body.clip) - 0.01)
	_check("i segni restano dritti sopra di lui", absf(_horde._buffer[b + 4]) < 0.001 and _horde._buffer[b + 5] > 0.0 and _signs_only(id))
	var shut: PackedStringArray = PackedStringArray()
	for k: int in figure.body.data.bone_names.size():
		if figure.body.data.bone_names[k].begins_with("lid") and figure.body.is_shown(k):
			shut.append(figure.body.data.bone_names[k])
	_check("gli occhi rossi non si chiudono mai", shut.is_empty(), ", ".join(shut))
	var flat: float = figure.body.reach().size.y / figure.body.data.picture_size
	_check("il corpo è basso, non un cartoncino in piedi", flat < 0.75, "%.2f" % flat)
	# Si rialza in tempo: quando l'orda lo fa camminare è già in piedi.
	var stood: int = -1
	var ended: int = -1
	var slid: float = 0.0
	for n: int in 200:
		await get_tree().process_frame
		if stood < 0 and _horde._state[_index(id)] != Horde.STATE_DOWNED and _horde._rise_left[_index(id)] <= 0.0:
			stood = n
		if ended < 0 and figure.doing() == EliteBody.Doing.WALK:
			ended = n
		if stood >= 0 and ended >= 0:
			break
	_check("finisce di rialzarsi quando l'orda lo rimette in piedi", stood >= 0 and absi(ended - stood) <= 4, "%d fotogrammi di differenza" % (ended - stood))
	# Il tempo a terra riparte mentre si sta rialzando.
	_horde._lay_down(_index(id))
	while _horde._down_left[_index(id)] > 0.3:
		await get_tree().process_frame
	_check("si sta rialzando", figure.doing() == EliteBody.Doing.RISE)
	_horde._down_left[_index(id)] = 2.0
	await _frames(20)
	_check("se resta a terra più a lungo torna giù", figure.doing() == EliteBody.Doing.LIE and _role(id) == "fall")
	await _wipe()


func _defeat_checks() -> void:
	for lying: bool in [false, true] as Array[bool]:
		var named: String = "già a terra" if lying else "in piedi"
		var id: int = await _born(3.0)
		await _frames(15)
		if lying:
			_horde._lay_down(_index(id))
			await _frames(80)
		var second: float = _figure(id).body.clip_time
		_defeat(id)
		var once: bool = true
		var fell_again: bool = false
		var jump: float = 0.0
		# Quanto è diverso il grosso del corpo passando di mano, e di quanto va avanti la caduta.
		var pose: float = -1.0
		var pace: float = 0.0
		var later: float = INF
		var reached: float = 0.0
		var was: Vector2 = Vector2.INF
		var bones: PackedVector2Array = PackedVector2Array()
		for n: int in 400:
			await get_tree().process_frame
			if _index(id) < 0 or _horde._return[_index(id)] == Horde.Return.DONE:
				break
			once = once and _drawn(id) == 1
			var small: ReturnFigure = _returns.figure_of(id)
			var at: Vector2 = Vector2.INF
			if _figure(id) != null and _figure(id).visible:
				if lying and _figure(id).body.clip_time < second - 0.01:
					fell_again = true
				at = _flat(_figure(id).global_position)
				var now: PackedVector2Array = _figure(id).body.places()
				pace = _apart(bones, now) if not bones.is_empty() else 0.0
				bones = now
				reached = _figure(id).body.clip_time
			elif small != null and small.step_now() == ReturnFigure.Step.CHANGE:
				at = small.place()
				if not bones.is_empty():
					var now: PackedVector2Array = small._bodies[0].places()
					pose = _apart(bones, now)
					later = small._bodies[0].clip_time - reached
					bones = PackedVector2Array()
			if was != Vector2.INF and at != Vector2.INF:
				jump = maxf(jump, was.distance_to(at))
			was = at
		_check("battuto %s: si vede sempre una volta sola" % named, once)
		_check("battuto %s: scivola dov'è il corpo senza scatti" % named, jump < 0.3 and was.distance_to(_horde._pos[_index(id)]) < 0.05, "%.2f, %.2f" % [jump, was.distance_to(_horde._pos[_index(id)])])
		_check("battuto %s: chi lo fa tornare piccolo parte dalla stessa posa" % named, pose >= 0.0 and pose < 4.0 + pace * 2.0 and later >= 0.0 and later < 0.05, "%.1f pixel del disegno (prima ne faceva %.1f), %.3f secondi" % [pose, pace, later])
		if lying:
			_check("non cade due volte", not fell_again)
		await _frames(3)
		_check("battuto %s: il piccolo è in piedi" % named, _returns.figure_of(id).step_now() == ReturnFigure.Step.WAIT)
		_horde._defeat_left[_index(id)] = 0.05
		await _clear()
	# Il corpo è pronto solo quando è già battuto (o si riaccendono le ossa in quel momento).
	var late: int = await _born(3.0)
	_bones.on_bones_toggled()
	_defeat(late)
	await _frames(20)
	_bones.on_bones_toggled()
	await _frames(1)
	if _figure(late) != null:
		_check("se compare a caduta finita è già dov'è il corpo", _flat(_figure(late).global_position).distance_to(_horde._lying_center(_index(late))) < 0.05, "%.2f" % _flat(_figure(late).global_position).distance_to(_horde._lying_center(_index(late))))
	await _returned(late)
	_horde._defeat_left[_index(late)] = 0.05
	await _clear()
	# Un colpo solo mentre carica.
	var id: int = await _born(_away())
	await _attack_with(id, 0)
	await _frames(30)
	_defeat(id)
	await _frames(5)
	_check("battuto mentre carica: cade", _role(id) == "fall", _role(id))
	await _returned(id)
	_check("e il suo corpo se n'è andato", _bones.count() == 0)
	await _clear()


# Quanto è lontano il grosso dei punti fra una posa e l'altra (la mediana).
func _apart(before: PackedVector2Array, after: PackedVector2Array) -> float:
	var far: PackedFloat32Array = PackedFloat32Array()
	for k: int in after.size():
		far.append(after[k].distance_to(before[k]))
	far.sort()
	return far[far.size() / 2]


func _look_checks() -> void:
	var id: int = await _born(3.0)
	await _frames(10)
	var figure: EliteBody = _figure(id)
	if _where == "canyon":
		_check("dietro le rocce ha la sua sagoma", figure.body.mesh_view.material_overlay != null)
	_check("di suo ha la sua luce", absf(_painted(figure, &"light") - 1.0) < 0.01, "%.2f" % _painted(figure, &"light"))
	_horde._flash_left[_index(id)] = _horde._flash_seconds
	await _frames(1)
	_check("colpito fa il lampo", _painted(figure, &"light") > 1.6, "%.2f" % _painted(figure, &"light"))
	await _frames(40)
	_horde._lay_down(_index(id))
	await _frames(3)
	_check("a terra è scuro", absf(_painted(figure, &"light") - Horde.DOWNED_DIM) < 0.01, "%.2f" % _painted(figure, &"light"))
	_horde._down_left[_index(id)] = 0.01
	await _frames(60)
	# Di pietra: fermo com'era.
	_horde._status[_index(id)] |= Horde.STATUS_STUN
	_horde._stun_left[_index(id)] = 5.0
	_horde._stone[_index(id)] = 1
	_horde._write_look(_index(id))
	await _frames(2)
	var second: float = figure.body.clip_time
	await _frames(10)
	_check("di pietra non si muove", _painted(figure, &"petrified") == 1.0 and figure.body.clip_time == second)
	_horde._stun_left[_index(id)] = 0.01
	await _frames(5)
	_check("poi riprende", _painted(figure, &"petrified") == 0.0 and figure.body.clip_time != second)
	# Luci, raffica e bordo: gli stessi numeri dell'orda.
	_horde.on_effect_lights_changed(PackedVector3Array([Vector3(1.0, 2.0, 3.0)]), PackedVector3Array([Vector3(0.4, 0.2, 0.1)]))
	_horde.on_shot_framed(PackedVector2Array([Vector2.ZERO, Vector2(4.0, 1.0)]), 2.0)
	await _frames(10)
	var late: int = await _born(-3.0)
	await _frames(3)
	for one: int in [id, late]:
		var different: PackedStringArray = PackedStringArray()
		for named: StringName in SEEN:
			if _horde._material.get_shader_parameter(named) != _figure(one)._skin.get_shader_parameter(named):
				different.append(named)
		_check("%s: luci e raffica come l'orda" % ("chi c'era già" if one == id else "chi nasce dopo"), different.is_empty(), ", ".join(different))
	_horde.on_shot_framed(PackedVector2Array(), 0.0)
	await _wipe()


func _painted(figure: EliteBody, named: StringName) -> float:
	return figure._skin.get_shader_parameter(named)


func _switch_checks() -> void:
	var id: int = await _born(3.0)
	await _frames(5)
	var buffer: PackedFloat32Array = _horde._buffer.duplicate()
	await _key(KEY_F6)
	await _frames(2)
	_check("F6 rimette il disegno intero", _drawn(id) == 1 and not _signs_only(id) and not _figure(id).visible)
	_horde._lay_down(_index(id))
	await _frames(40)
	_check("anche se intanto va a terra", _drawn(id) == 1 and absf(_horde._buffer[_index(id) * Horde.STRIDE + 4]) > 0.5)
	await _key(KEY_F6)
	await _frames(2)
	_check("e di nuovo le ossa, svenuto", _drawn(id) == 1 and _signs_only(id) and _role(id) == "fall", _role(id))
	_bones.on_staged_changed(true)
	await _frames(2)
	_check("nelle scene della tana torna il disegno intero", _drawn(id) == 1 and not _signs_only(id))
	_bones.on_staged_changed(false)
	await _frames(2)
	_check("finita la scena tornano le ossa", _drawn(id) == 1 and _signs_only(id))
	# Battuto con le ossa spente: come prima.
	await _key(KEY_F6)
	_defeat(id)
	var once: bool = true
	for n: int in 100:
		await get_tree().process_frame
		once = once and _drawn(id) == 1
	_check("battuto con le ossa spente si vede sempre", once)
	await _returned(id)
	await _key(KEY_F6)
	await _clear()
	_check("la misura del riquadro non è cambiata", buffer.size() == _horde._buffer.size())


func _many_checks() -> void:
	var ids: PackedInt32Array = PackedInt32Array()
	for k: int in 4:
		ids.append(await _born(3.0 * (1.0 if k % 2 == 0 else -1.0), -2.0 + k * 2.0))
	_horde.spawn(60)
	await _frames(20)
	var good: bool = true
	for id: int in ids:
		good = good and _drawn(id) == 1
	_check("quattro insieme in mezzo alla folla: ognuno il suo corpo", good and _bones.count() == 4)
	# Muore qualcuno in mezzo agli elenchi: i corpi restano di chi erano.
	for i: int in 20:
		_horde._apply_damage(i + 4, 9999.0, 0, false, 1.0, false)
	_defeat(ids[1])
	await _frames(30)
	var far: float = 0.0
	for id: int in [ids[0], ids[2], ids[3]]:
		far = maxf(far, _flat(_figure(id).global_position).distance_to(_horde._pos[_index(id)]))
	_check("se gli elenchi si accorciano ognuno resta al suo posto", far < 0.05, "%.2f" % far)
	await _returned(ids[1])
	await _wipe()
	_check("alla fine non resta nessuno", _bones.count() == 0 and _bones.get_child_count() == 0)


# Chi non è un élite come gli altri (ZonesHorde): enorme, piccolo o velocissimo. Anche loro col corpo, uno solo, al loro posto,
# e col passo che ci vuole.
func _special_checks() -> void:
	var moor: ZonesHorde = _horde as ZonesHorde
	if moor == null:
		return
	var kind: EnemyData = null
	for one: EnemyData in moor._rares:
		if one.monster == _kind_of(_kin).monster:
			kind = one
	var far: Vector2 = _horde._screen_side()
	# La creatura rara: allo stadio 1, attraversa di corsa.
	var past: Vector2 = Vector2(far.y, -far.x) * 3.5
	moor.on_rare_wanted(kind, _tamer_at() - far * 9.0 + past, _tamer_at() + far * 60.0 + past, 1.0)
	await _look_at_special("la creatura rara", _last_id(), ["gallop", "run"], 50, 0)  # la corsa, se al galoppo andrebbe al rallentatore
	moor.on_walker_dismissed()
	await _wipe()
	# Il Colosso: enorme, e pesta a terra.
	moor.on_colossus_wanted(kind, _tamer_at() - far * 6.0, _tamer_at() + far * 60.0, 1.0)
	var id: int = _last_id()
	await _look_at_special("il Colosso", id, ["go", "prowl", "run"], 80, 2)
	_check("ed è grande quanto deve", absf(_figure(id).body.scale.y - moor.zones.colossus_size) < 0.05, "%.2f" % _figure(id).body.scale.y)
	_attacks._elites[id]["cooldown"] = 0.0
	var stomped: bool = false
	for n: int in 400:
		await get_tree().process_frame
		stomped = stomped or _figure(id).doing() == EliteBody.Doing.STRIKE
	_check("il Colosso pesta: si carica e colpisce", stomped)
	_defeat(id)
	await _frames(45)
	_check("il Colosso battuto è steso, uno solo", _drawn(id) == 1, "%d" % _drawn(id))
	await _wipe()
	# Il padrone della roccaforte, poi lo stesso guardiano che dà la caccia, e due che si battono.
	moor.on_guardian_wanted(0, _kind_of(_kin), _tamer_at() + far * 14.0, 1.0)
	moor.on_hunter_wanted(0)
	await _look_at_special("chi dà la caccia", _last_id(), ["prowl", "run", "gallop"], 25, 2)
	await _wipe()
	moor.on_guardian_wanted(1, _kind_of(_kin), _tamer_at() + far * 4.0 + Vector2(far.y, -far.x) * 4.0, 1.0)
	id = _last_id()
	moor.on_duelist_wanted(1, _tamer_at() + Vector2(far.y, -far.x) * 4.0)
	await _look_at_special("chi si batte con un altro", id, ["go", "prowl", "run", "gallop", "stand"], 60, 2)
	moor._dueling.clear()
	await _wipe()


func _kind_of(element: String) -> EnemyData:
	for one: EnemyData in _horde.enemy_types:
		if one.elite and one.resource_path.get_file() == "%s_elite.tres" % element:
			return one
	return null


func _last_id() -> int:
	return _horde._elite_id[_horde._count - 1]


# Lo guarda per tanti fotogrammi: si vede sempre una volta, al suo posto, con uno di quei passi e non al rallentatore.
func _look_at_special(named: String, id: int, roles: Array[String], frames: int, stage: int) -> void:
	if _attacks._elites.has(id):
		_attacks._elites[id]["cooldown"] = INF
	_horde.enemy_types[_horde._type[_index(id)]].monster.rig_at(stage)
	for n: int in 60:
		if _figure(id) != null and _figure(id).visible:
			break
		await get_tree().process_frame
	_check("%s ha il suo corpo" % named, _figure(id) != null and _figure(id).visible)
	if _figure(id) == null:
		return
	await _frames(12)
	var once: bool = true
	var off: float = 0.0
	var paces: Array[float] = []
	var seen: Dictionary[String, bool] = {}
	for n: int in frames:
		await get_tree().process_frame
		if _index(id) < 0 or _figure(id) == null:
			break
		once = once and _drawn(id) == 1
		off = maxf(off, _flat(_figure(id).global_position).distance_to(_shown_at(id)))
		if _figure(id).doing() == EliteBody.Doing.WALK:
			seen[_role(id)] = true
			paces.append(_figure(id).body.pace)
	paces.sort()
	_check("%s si vede una volta sola" % named, once)
	_check("%s sta dove dice l'orda" % named, off < 0.05, "%.2f" % off)
	_check("%s va col passo giusto" % named, seen.keys().all(func(role: String) -> bool: return roles.has(role)), str(seen.keys()))
	_check("%s non va al rallentatore" % named, not paces.is_empty() and paces[paces.size() / 2] > 0.35, "%.2f" % (paces[paces.size() / 2] if not paces.is_empty() else 0.0))


# Una battaglia vera, con la squadra che attacca e i colpi suoi: a ogni fotogramma ogni élite si vede una volta sola.
func _game_checks() -> void:
	var seen: Dictionary[int, bool] = {}
	var wrong: PackedStringArray = PackedStringArray()
	var doings: Dictionary[int, bool] = {}
	var far: Array[float] = [0.0]
	_heard.clear()
	# Si guarda nel momento in cui l'orda manda il disegno: fra un fotogramma e l'altro un colpo può averlo riscritto.
	var look: Callable = func(_told: Dictionary[int, ElitePose], _seconds: float) -> void:
		for i: int in _horde._count:
			var id: int = _horde._elite_id[i]
			if id < 0:
				continue
			if _drawn(id) != 1 and wrong.size() < 5:
				wrong.append("%d: %d volte, ritorno %d" % [id, _drawn(id), _horde._return[i]])
			if _figure(id) != null and _figure(id).visible:
				doings[_figure(id).doing()] = true
				if not _horde._is_defeated_elite(i) and _horde._state[i] != Horde.STATE_DOWNED:
					far[0] = maxf(far[0], _flat(_figure(id).global_position).distance_to(_shown_at(id)))
	_horde.elite_poses_told.connect(look)
	await _play(60.0, func() -> void:
		_tamer.hp = _tamer.data.max_hp
		for i: int in _horde._count:
			# Con poca vita, perché la squadra ne batta più d'uno.
			if _horde._elite_id[i] >= 0 and not seen.has(_horde._elite_id[i]):
				seen[_horde._elite_id[i]] = true
				_horde._hp[i] *= 0.2)
	_horde.elite_poses_told.disconnect(look)
	_check("in una battaglia vera ogni élite si vede sempre, e una volta sola", wrong.is_empty(), ", ".join(wrong))
	_check("e ne passano più d'uno, battuti dalla squadra", seen.size() >= 2 and not _heard_of("elite_defeated").is_empty(), "%d, %d battuti" % [seen.size(), _heard_of("elite_defeated").size()])
	_check("cammina, carica, colpisce", doings.has(EliteBody.Doing.WALK) and doings.has(EliteBody.Doing.CHARGE) and doings.has(EliteBody.Doing.STRIKE), str(doings.keys()))
	_check("sempre dove dice l'orda", far[0] < 0.05, "%.2f" % far[0])
	await _wipe()
