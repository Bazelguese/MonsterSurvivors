extends Node
## Prova della soglia della tana (ZonesThreshold, ZonesLairScreen, ZonesLairBoard) nella partita vera.
## tools/godot.sh --headless --fixed-fps 60 --path . scenes/tests/test_lair_threshold.tscn -- --quit-at-end
## Con xvfb-run al posto di --headless guarda anche che la telecamera non entri nei massi (34 controlli, 32 senza).
## Opzioni: --in=moor|wood, --lair=0|1|2 (nel Bosco 0|1), --class=0|1|2 (due mostri, tre, quattro), --lone (uno solo),
## --boss=<file>. Con xvfb-run: --shots=<cartella>, --hour=0|1|2; --tour (con --fixed-fps 30 e --write-movie) da filmare.

const KEYS: Array = [[KEY_C, KEY_1, KEY_2], [KEY_Z, KEY_1, KEY_2, KEY_3], [KEY_X, KEY_1, KEY_2, KEY_3, KEY_4]]
## Da dove si chiede di entrare: dentro la tana e di lato (contato come le inquadrature).
const ASKED_FROM: Vector2 = Vector2(9.0, 8.0)
const EYE_ROOM: float = 0.35

var _options: Dictionary[String, String] = {}
var _errors: ScriptErrors = ScriptErrors.new()
var _checks: int = 0
var _wrong: int = 0
var _game: Node
var _tamer: Tamer
var _squad: Squad
var _horde: ZonesHorde
var _rig: CameraRig
var _lair: ZonesLair
var _screen: ZonesLairScreen
var _threshold: ZonesThreshold
var _view: ZonesEntranceView
var _giant: ZonesGiant
var _time: TimeSystem
var _config: ZonesConfig
# I massi della tana vicini alla soglia: i piani delle facce, nel mondo.
var _rocks: Array[PackedVector4Array] = []


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		_options[arg.trim_prefix("--").get_slice("=", 0)] = arg.get_slice("=", 1) if arg.contains("=") else ""
	OS.add_logger(_errors)
	# Si disegna solo quando si fotografa o si filma: vuole --fixed-fps.
	RenderingServer.render_loop_enabled = _options.has("tour")
	await _start()
	if _options.has("shots"):
		await _shoot()
	elif _options.has("tour"):
		await _tour()
	else:
		await _look_checks()
		await _leave_checks()
		await _saddle_checks()
		await _seed_checks()
		await _enter_checks()
		OS.remove_logger(_errors)
		_check(_errors.count == 0 and _errors.engine == 0, "nessun errore di script o del motore", _errors.told_all())
		print("SOGLIA: %d controlli, %d sbagliati" % [_checks, _wrong])
	if _options.has("quit-at-end") or _options.has("shots") or _options.has("tour"):
		get_tree().quit(1 if _wrong > 0 else 0)


func _start() -> void:
	_game = (load("res://scenes/wood.tscn" if _options.get("in", "") == "wood" else "res://scenes/moor.tscn") as PackedScene).instantiate()
	_game.get_node("SquadSelect").offers = false
	(_game.get_node("EvolutionScene") as EvolutionScene).plays = false
	var draw: ZonesDraw = _game.get_node("ZonesDraw")
	draw.code = "PROVA2"
	draw.with_events = false
	draw.with_storm = false
	draw.with_quarter = false
	draw.with_errands = false
	draw.only_places = PackedInt32Array([0, 1, 2, 3, 4])
	draw.only_lair = int(_options.get("lair", "0"))
	draw.only_boss = load("res://data/bosses/%s.tres" % _options.get("boss", "padrone")) as BossData
	add_child(_game)
	_tamer = _game.get_node("Tamer")
	_squad = _game.get_node("Squad")
	_horde = _game.get_node("Horde")
	_rig = _game.get_node("CameraRig")
	_lair = _game.get_node("ZonesLair")
	_screen = _game.get_node("ZonesLairScreen")
	_threshold = _game.get_node("ZonesThreshold")
	_view = _game.get_node("ZonesEntranceView")
	_giant = _game.get_node("ZonesGiant")
	_time = _game.get_node("TimeSystem")
	(_game.get_node("ZonesEntrance") as ZonesEntrance).plays = _options.has("tour")
	await _frames(5)
	for code: Key in KEYS[int(_options.get("class", "2"))] + [KEY_ENTER, KEY_ENTER, KEY_ENTER, KEY_ENTER]:
		await _key(code)
	await _frames(5)
	_config = _lair.config
	var hour: int = int(_options.get("hour", "0"))
	if hour > 0:
		(_game.get_node("ZonesDay") as ZonesDay)._ahead = _config.hours[hour].from + _config.hour_seconds
	if _options.has("lone"):
		_screen.on_alone_changed(true)
	# Nessuno si fa male né attacca mentre si prova.
	for told: Signal in [_horde.tamer_hit, _squad.base_attack_fired, _squad.base_area_attack_fired]:
		for link: Dictionary in told.get_connections():
			told.disconnect(link["callable"])
	for k: int in 2:
		(_game.get_node("ZonesWar") as ZonesWar).stronghold_freed.emit(k)
	await _put(_ground(ASKED_FROM))
	await _frames(170)
	_find_rocks()


func _check(good: bool, called: String, told: String = "") -> void:
	_checks += 1
	_wrong += int(not good)
	print("[%s] %s%s" % ["si" if good else "NO", called, "" if told.is_empty() else ": " + told])


# --- I controlli -----------------------------------------------------------------------------

# Si chiede, si guarda di qua e di là a scatti, e la telecamera non deve mai saltare né entrare in qualcosa.
func _look_checks() -> void:
	_check(_giant._alive > 60, "l'orda aspetta nella tana", str(_giant._alive))
	await _key(KEY_E)
	_check(_screen.is_open() and not _screen.board().is_out() and _threshold.is_playing() and _time.sim_speed == 0.0, "E: il gioco è fermo e prima si guarda")
	await _until(func() -> bool: return _threshold.step == ZonesThreshold.Step.HERE)
	await _frames(1)
	_check(_view.light_share() == 1.0 and not (_game.get_node("Hud") as CanvasLayer).visible or _view.shown_black() > 0.0, "la luce è quella della scena d'ingresso")
	var worst: Dictionary = {"step": 0.0, "turn": 0.0, "rock": INF, "tamer": INF, "monster": INF, "ground": INF, "in": ""}
	var words: float = INF
	for n: int in 60 * 14:
		if n == 60 * 5:
			_screen.look_at_choice(1)
		elif n == 60 * 8:
			_screen.look_at_choice(0)
		elif n == 60 * 8 + 25:
			_screen.look_at_choice(1)
		elif n == 60 * 11:
			_screen.look_at_choice(0)
		await _measure(worst)
		if _screen.board().is_out():
			words = minf(words, n / 60.0)
	_check(words > 1.5 and words < 3.5, "le scritte entrano da sole", "%.1f secondi" % words)
	_say_view(worst, "guardando di qua e di là")
	_check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE or DisplayServer.get_name() == "headless", "il cursore c'è")
	var spots: Array[Vector2] = []
	for k: int in _squad.monsters.size():
		if not _squad._is_out(k):
			spots.append(_squad._world_positions[k])
	_check(range(spots.size()).all(func(k: int) -> bool: return spots[k].distance_to(_ground(_threshold.config.enter.monsters[k])) < 1.5), "i %d mostri sono accanto a lui" % spots.size())


	if not _rocks.is_empty():
		var buried: Array = range(_config_spots().size()).map(func(k: int) -> float: return _rock_gap(TerrainData.ground(_threshold.terrain, _config_spots()[k], 0.7)))
		_check(buried.min() > 0.5, "nessuno dei quattro posti è dentro un masso", str(buried.map(func(gap: float) -> float: return snappedf(gap, 0.1))))


func _config_spots() -> Array:
	return Array(_threshold.config.enter.monsters).map(_ground)


# Quanto è lontano un punto dal masso più vicino (sotto zero = dentro).
func _rock_gap(at: Vector3) -> float:
	var least: float = INF
	for planes: PackedVector4Array in _rocks:
		var out: float = -INF
		for plane: Vector4 in planes:
			out = maxf(out, at.x * plane.x + at.y * plane.y + at.z * plane.z - plane.w)
		least = minf(least, out)
	return least


# "Non ancora": tutti dov'erano, e si gioca.
func _leave_checks() -> void:
	await _key(KEY_ESCAPE)
	await _until(func() -> bool: return not _threshold.is_playing())
	await _frames(1)
	_check(not _screen.is_open() and _time.sim_speed == 1.0 and _lair.is_open(), "Esc: si torna a giocare")
	_check(_at().distance_to(_ground(ASKED_FROM)) < 0.6, "il domatore dov'era", "%.2f" % _at().distance_to(_ground(ASKED_FROM)))
	await _frames(50)
	_check(_view.shown_black() == 0.0 and _view.light_share() == 0.0 and not _rig._directed, "lo schermo si riaccende e la telecamera è quella di sempre")
	_check(_view.has_scarf(), "la sciarpa è ancora nella terra")
	var before: Dictionary = await _snapshot()
	await _key(KEY_E)
	await _until(func() -> bool: return _threshold.step == ZonesThreshold.Step.HERE)
	await _frames(20)
	await _key(KEY_SPACE)
	_check(_screen.board().is_out() and _screen.is_open(), "un tasto subito: compaiono le scritte, e basta")
	await _frames(25)
	await _key(KEY_D)
	await _key(KEY_ENTER)
	await _until(func() -> bool: return not _threshold.is_playing())
	var after: Dictionary = await _snapshot()
	var moved: float = 0.0
	for id: int in before.horde.size():
		if id < after.horde.size():
			moved = maxf(moved, before.horde[id].distance_to(after.horde[id]))
	_check(before.horde.size() == after.horde.size() and moved < 2.5, "l'orda è rimasta dov'era", "%d e %d nemici, al più %.2f" % [before.horde.size(), after.horde.size(), moved])
	var strayed: float = 0.0
	for k: int in before.squad.size():
		strayed = maxf(strayed, before.squad[k].distance_to(after.squad[k]))
	_check(strayed < 3.0, "e i mostri anche", "%.2f" % strayed)
	_check(absf(angle_difference(before.turn, after.turn)) < 0.05, "la telecamera guarda dalla stessa parte")
	await _until(func() -> bool: return _lair._prompt)
	_check(_lair._prompt, "e si può richiedere")


# Chi arriva in sella scende.
func _saddle_checks() -> void:
	var ride: ZonesRide = _game.get_node("ZonesRide")
	await _key(KEY_1)
	await _frames(int(_config.mount_seconds * 60.0) + 8)
	var rode: bool = ride.mounted() >= 0
	await _key(KEY_E)
	await _until(func() -> bool: return _threshold.step == ZonesThreshold.Step.HERE)
	await _frames(3)
	_check(rode and ride.mounted() < 0 and not _tamer._model.is_seated(), "in sella: si scende", "prima %s" % rode)
	await _frames(20)


# Col Seme testardo: la telecamera va alla sciarpa, Esc torna indietro.
func _seed_checks() -> void:
	var seeds: Array[TypeData] = []
	for monster: MonsterData in _squad.monsters:
		seeds.append(monster.primary_type)
	_screen.on_seed_elements_changed(seeds)
	await _until(func() -> bool: return _screen.is_ready_to_pick())
	await _key(KEY_1)
	_check(_screen.is_marking() and not _screen.board().is_out() and _threshold.step == ZonesThreshold.Step.HERE, "Entra col Seme: si va a scegliere il segno")
	var worst: Dictionary = {"step": 0.0, "turn": 0.0, "rock": INF, "tamer": INF, "monster": INF, "ground": INF, "in": ""}
	for n: int in 60 * 4:
		await _measure(worst)
	_say_view(worst, "andando alla sciarpa")
	_check(_screen.is_ready_to_pick(), "le scritte del segno sono entrate")
	await _key(KEY_ESCAPE)
	_check(_screen.is_open() and not _screen.is_marking(), "Esc: di nuovo la conferma")
	worst = {"step": 0.0, "turn": 0.0, "rock": INF, "tamer": INF, "monster": INF, "ground": INF, "in": ""}
	for n: int in 60 * 4:
		await _measure(worst)
	_say_view(worst, "tornando indietro")


# Si entra: la telecamera si butta dentro, e la mano passa al gigante.
func _enter_checks() -> void:
	_screen.on_seed_elements_changed([] as Array[TypeData])
	var phases: Array[int] = []
	_lair.descended.connect(func() -> void: phases.append(_giant.phase))
	await _until(func() -> bool: return _screen.is_ready_to_pick())
	await _key(KEY_1)
	_check(_threshold.step == ZonesThreshold.Step.PLUNGING and not _screen.is_open() and phases.is_empty(), "1: ci si butta dentro")
	var frames: int = 0
	while _threshold.is_playing() and frames < 300:
		await _frames(1)
		frames += 1
	await _frames(2)
	_check(phases.size() == 1 and _giant.phase > ZonesGiant.Phase.BURIED and frames < 110, "e si scende dal gigante, una volta sola", "%d fotogrammi, fase %d" % [frames, _giant.phase])
	_check(_view.shown_black() == 0.0 and not _horde._is_posed, "niente resta nero o nascosto")


func _snapshot() -> Dictionary:
	await _frames(1)
	var horde: PackedVector2Array = PackedVector2Array()
	for i: int in _horde._count:
		if _horde._hp[i] > 0.0:
			horde.append(_horde._pos[i])
	return {"horde": horde, "squad": _squad._world_positions.duplicate(), "turn": _rig.global_rotation.y}


# Un fotogramma: quanto si sposta e gira la telecamera, e quanto è vicina a sassi, domatore, mostri e terra.
func _measure(worst: Dictionary) -> void:
	var was: Transform3D = _rig.global_transform
	var had: bool = worst.has("since")
	await _frames(1)
	worst["since"] = true
	var eye: Vector3 = _rig.global_position
	var flat: Vector2 = Vector2(eye.x, eye.z)
	if had:
		worst.step = maxf(worst.step, was.origin.distance_to(eye) * 60.0)
		worst.turn = maxf(worst.turn, rad_to_deg(was.basis.z.angle_to(_rig.global_basis.z)) * 60.0)
	var gap: float = _rock_gap(eye)
	if gap < worst.rock:
		worst.rock = gap
		worst["in"] = "%s contato dalla tana" % _from_lair(flat)
	worst.tamer = minf(worst.tamer, eye.distance_to(_tamer.global_position + Vector3.UP))
	for k: int in _squad.monsters.size():
		if not _squad._is_out(k):
			var at: Vector2 = _squad._world_positions[k]
			var room: float = eye.distance_to(TerrainData.ground(_threshold.terrain, at, 0.8))
			if room < worst.monster:
				worst.monster = room
				worst["who"] = "il %d, dalla tana lui %s e l'occhio %s" % [k + 1, _from_lair(at), _from_lair(flat)]
	worst.ground = minf(worst.ground, eye.y - TerrainData.height(_threshold.terrain, flat))


func _say_view(worst: Dictionary, when: String) -> void:
	_check(worst.step < 60.0 and worst.turn < 330.0, "la telecamera non salta, %s" % when, "%.0f unità e %.0f gradi al secondo" % [worst.step, worst.turn])
	_check(worst.rock > EYE_ROOM and worst.ground > 0.3, "né entra nei massi o sotto terra", "massi %.2f (%s), terra %.2f" % [worst.rock, worst["in"], worst.ground])
	_check(worst.tamer > 1.6 and worst.monster > 1.5, "né addosso a qualcuno", "domatore %.2f, mostri %.2f (%s)" % [worst.tamer, worst.monster, worst.get("who", "")])


# I massi della tana, come elenco di piani: un punto è fuori se sta davanti ad almeno uno.
func _find_rocks() -> void:
	# Senza schermo un MultiMesh non ricorda i posti: i massi si guardano solo con xvfb-run.
	if DisplayServer.get_name() == "headless":
		return
	var gate: Vector2 = _ground(Vector2(0.0, 25.0))
	for node: Node in _game.get_node("Moor").find_children("*", "MultiMeshInstance3D", true, false):
		var view: MultiMeshInstance3D = node as MultiMeshInstance3D
		if view.material_override != (_game.get_node("Moor") as ZonesMoor).rock_material:
			continue
		var faces: PackedVector3Array = view.multimesh.mesh.get_faces()
		for n: int in view.multimesh.instance_count:
			var place: Transform3D = view.global_transform * view.multimesh.get_instance_transform(n)
			if Vector2(place.origin.x, place.origin.z).distance_to(gate) > 16.0:
				continue
			var planes: PackedVector4Array = PackedVector4Array()
			var middle: Vector3 = place * view.multimesh.mesh.get_aabb().get_center()
			for f: int in range(0, faces.size(), 3):
				var a: Vector3 = place * faces[f]
				var normal: Vector3 = (place * faces[f + 1] - place * faces[f]).cross(place * faces[f + 2] - place * faces[f]).normalized()
				if normal.dot(a - middle) < 0.0:
					normal = -normal
				planes.append(Vector4(normal.x, normal.y, normal.z, normal.dot(a)))
			_rocks.append(planes)
	_check(_rocks.size() > 3, "ci sono i massi attorno al varco", "%d, tana in %s" % [_rocks.size(), _config.lair])


# --- Foto e filmato --------------------------------------------------------------------------

func _shoot() -> void:
	DirAccess.make_dir_recursive_absolute(_options["shots"])
	await _still("00_gioco")
	await _key(KEY_E)
	await _until(func() -> bool: return _threshold.step == ZonesThreshold.Step.HERE)
	for at: float in [0.6, 1.4, 2.2]:
		await _until(func() -> bool: return _threshold._age >= at)
		await _still("1_scende_%d" % roundi(at * 10.0))
	await _until(func() -> bool: return _threshold._age >= 4.0)
	await _still("2_entra")
	_screen.look_at_choice(1)
	for at: float in [0.15, 0.35, 0.5, 0.65, 0.85]:
		await _until(func() -> bool: return _threshold._turned >= at)
		await _still("3_giro_%d" % roundi(at * 100.0))
	await _frames(70)
	await _still("4_non_ancora")
	_screen.look_at_choice(0)
	await _frames(120)
	var seeds: Array[TypeData] = []
	for monster: MonsterData in _squad.monsters:
		if seeds.size() < 3:
			seeds.append(monster.primary_type)
	_screen.on_seed_elements_changed(seeds)
	await _key(KEY_1)
	for at: float in [0.2, 0.4, 0.6, 0.8]:
		await _until(func() -> bool: return _threshold._marked >= at)
		await _still("5_sciarpa_%d" % roundi(at * 100.0))
	await _frames(120)
	await _still("6_segno")


func _tour() -> void:
	await _frames(20)
	print("TAGLIO %d" % Engine.get_process_frames())
	await _key(KEY_E)
	await _seconds(6.0)
	_screen.look_at_choice(1)
	await _seconds(4.5)
	_screen.look_at_choice(0)
	await _seconds(3.0)
	await _key(KEY_1)
	await _seconds(6.0)
	print("TAGLIO %d" % Engine.get_process_frames())


func _still(called: String) -> void:
	RenderingServer.render_loop_enabled = true
	await _frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_options["shots"], called])
	RenderingServer.render_loop_enabled = false


# --- Attrezzi --------------------------------------------------------------------------------

func _ground(spot: Vector2) -> Vector2:
	return _config.lair + _way().orthogonal() * -spot.x + _way() * spot.y


func _way() -> Vector2:
	return _config.lair.direction_to(_config.middle)


func _from_lair(at: Vector2) -> Vector2:
	var off: Vector2 = at - _config.lair
	return Vector2(off.dot(-_way().orthogonal()), off.dot(_way())).snappedf(0.1)


func _at() -> Vector2:
	return Vector2(_tamer.global_position.x, _tamer.global_position.z)


func _put(at: Vector2) -> void:
	_tamer.global_position = Vector3(at.x, 0.0, at.y)
	_tamer._stand_on_ground()
	_tamer.position_changed.emit(_tamer.global_position)
	await _frames(2)


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(done: Callable) -> void:
	for n: int in 1200:
		if done.call():
			return
		await _frames(1)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)
