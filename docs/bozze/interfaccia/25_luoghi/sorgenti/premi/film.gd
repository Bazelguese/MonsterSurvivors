extends "res://scripts/ui/choice_tour.gd"
# Bozza usa e getta: il premio di una roccaforte, girato accanto alla sua luce.
const LENS := 36.0
const FIRE := 0.26
const LOOP := 2.6
var _squad: Squad; var _horde: Horde; var _tamer: Tamer; var _scene: CardScene; var _prizes: ZonesPrizes; var _screen: ZonesPrizeScreen
var _board: HudPiece
var _on := false
var _to := []; var _now := []; var _vel := []; var _speed := 4.6
var _t := 0.0; var _dark := 0.0; var _dark_to := 0.72; var _dawn := 0.0; var _dawn_to := 0.0; var _shake := 0.0
var _base := 0.0; var _turn := 0.0
var _home := Vector2.ZERO; var _man := Vector2.ZERO
var _kind := 0  # 0 evolve, 1 mosse, 2 posto
var _tint := Color.WHITE
var _boxes := {}
var _pillar: MeshInstance3D; var _wide := 0.45; var _wide_to := 0.45; var _power := 0.0; var _power_to := 1.0
var _seats := PackedVector2Array(); var _at := PackedVector2Array(); var _sizes := PackedVector2Array()
var _who := -1; var _hop := PackedFloat32Array()
var _ghosts: Array[Node3D] = []; var _ghost_in := 0.0; var _ghost := -1; var _pull := 0.0; var _pull_to := 0.0
var _trying := false; var _move: TechniqueData; var _clock := -1.0; var _side := 1.0; var _a := Vector2.ZERO; var _b := Vector2.ZERO; var _land := Vector2.ZERO
var _acted := false; var _drawn := false; var _flashed := false; var _hit := []
var _near: PackedVector2Array; var _numbers: PackedInt32Array
var _shot_number := 0; var _again := 0.0; var _gesture := 0; var _shine := 0.0; var _over := -1; var _full := -1
var _film := false; var _lean := 0.0
var _ring: MeshInstance3D; var _newcomer := -1; var _ring_at := Vector2.INF

func _enter_tree() -> void:
	super()
	var draw: ZonesDraw = $Main/ZonesDraw
	draw.code = _opt("code", "LUNAAA"); draw.with_obstacles = false; draw.with_quarter = false; draw.with_storm = false
	process_priority = 500

func _opt(n: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n): return a.get_slice("=", 1)
	return d

func _tamer_at() -> Vector2: return Vector2(_tamer.global_position.x, _tamer.global_position.z)

func _run() -> void:
	OS.add_logger(_errors)
	RenderingServer.render_loop_enabled = false
	seed(int(_opt("seed", "5")))
	_squad = $Main/Squad; _tamer = $Main/Tamer; _horde = $Main/Horde; _scene = $Main/CardScene; _prizes = $Main/ZonesPrizes; _screen = $Main/ZonesPrizeScreen
	_scene.plays = false
	_horde.crowd_told.connect(func(p, n) -> void: _near = p; _numbers = n)
	await _wait(0.6)
	await SquadKeys.play(self, START_KEYS if _opt("kind","0") != "2" else [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER])
	await _wait(1.2)
	var places: Array = _prizes.config.strongholds
	for k in places.size(): print("LUOGO ", k, " ", places[k].display_name, " ", places[k].center)
	_film = OS.get_cmdline_user_args().has("--roll")
	_kind = int(_opt("kind", "0"))
	var place := int(_opt("place", "0"))
	places[place].prize = load("res://data/zones_spike/prize_%s.tres" % ["evolution", "moves", "place"][_kind])
	_tint = places[place].prize.color
	($Main/ZonesObstacles as ZonesObstacles).on_stronghold_freed(place)
	$Main/ZonesWar._free(place)
	($Main/ZonesPrizeView as ZonesPrizeView).on_run_drawn(_prizes.config)
	_home = _prizes.spot(place)
	await _stand(_home + Vector2(0, 2.2))
	for link: Dictionary in _horde.tamer_hit.get_connections(): _horde.tamer_hit.disconnect(link["callable"])
	_prizes._states[place] = ZonesPrizes.State.DARK; _prizes.on_guardian_settled(place)
	await _wait(float(_opt("fight", "4")))
	await _through_due()
	# la riserva, per il posto in più
	if _kind == 2:
		for q in 2: await _key(KEY_F8); await _wait(0.6); await _through_due()
	if _opt("scout", "") != "": await _scout(); return
	print("TAGLIO inizio ", Engine.get_process_frames())
	if _film:
		RenderingServer.render_loop_enabled = true
		RenderingServer.frame_post_draw.connect(func() -> void: get_viewport().get_texture().get_image().save_jpg(_opt("frames", "") + "/%05d.jpg" % _shot_number, 0.93); _shot_number += 1)
		await _wait(1.0)
	await _key(KEY_E)
	await _wait(0.05)
	print("SCELTE ", _screen.choice_count(), " ", _screen.page())
	_screen.visible = false
	_dress()
	_open()
	if _kind == 1:
		var put := 0
		for i in _horde._count:
			if _horde._elite_id[i] < 0 and put < 9:
				_horde._pos[i] = _p(5.2 + (put % 3) * 1.1, -1.6 - (put / 3) * 1.15); put += 1
		print("NEMICI ", put)
	await _play()
	print("TAGLIO fine ", Engine.get_process_frames(), " errori ", _errors.count, " ", _errors.told_all())
	get_tree().quit()

func _scout() -> void:
	_dress(); _open(); _board.shown = false
	for q in 12:
		_turn = q * 30.0; _lay_out(); _look_at_one(0, true); _vel = [Vector3.ZERO, 0.0, 0.0, 0.0, 0.0]; _now = _to.duplicate()
		await _wait(0.9); await _shoot("giro_%02d" % q)
	get_tree().quit()

func _dress() -> void:
	_board = load(get_script().resource_path.get_base_dir() + "/board.gd").new()
	var layer := CanvasLayer.new(); layer.layer = 121; add_child(layer); layer.add_child(_board)
	var tube := CylinderMesh.new(); tube.top_radius = 1.0; tube.bottom_radius = 1.0; tube.height = 9.0; tube.cap_top = false; tube.cap_bottom = false
	_pillar = MeshInstance3D.new(); _pillar.mesh = tube
	var paint := ShaderMaterial.new(); paint.shader = _shader("beam"); paint.set_shader_parameter(&"tint", _tint); _pillar.material_override = paint
	add_child(_pillar)
	_ring = MeshInstance3D.new(); var torus := TorusMesh.new(); torus.inner_radius = 0.62; torus.outer_radius = 0.68; _ring.mesh = torus
	var flat := StandardMaterial3D.new(); flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; flat.albedo_color = _tint; _ring.material_override = flat; _ring.visible = false; add_child(_ring)

func _shader(n: String) -> Shader:
	var one := Shader.new(); one.code = FileAccess.get_file_as_string(get_script().resource_path.get_base_dir() + "/%s.gdshader.txt" % n); return one

func _sec(film: float, name_: String) -> void:
	if _film: await _wait(film)
	else: await _wait(minf(film, 1.7)); await _shoot(name_)

func _free() -> Array:
	return range(_squad.monsters.size()).filter(func(i: int) -> bool: return not _squad._is_out(i))

func _play() -> void:
	_board.shown = false; _look_at_one(0, true)
	if not _film: await _wait(0.5); await _shoot("0_arriva")
	await _wait(0.9)
	_board.shown = true
	match _kind:
		0:
			_who_page(0); await _sec(3.0, "1_chi_a")
			for k in [1, 2, 3]: _who_page(k); await _sec(2.2, "1_chi_%s" % "abcd"[k])
			_who_page(1); await _sec(1.8, "1_chi_e")
			_board.flash_color = _tint; _board.flash = 1.0; _board.shown = false; _pull_to = 1.0; _shake = 0.6; _dawn_to = 1.0; _dark_to = 0.15
			if not _film: await _wait(0.25); await _shoot("2_entra")
			await _wait(0.15); _fill(1)
			if not _film: await _wait(0.1)
			await _sec(0.35 if _film else 0.1, "2_dentro")
			_board.flash_color = Color(1.0, 0.93, 0.7); _board.flash = 3.0; await _wait(0.25)
		1:
			_who_page(0); await _sec(2.6, "1_chi_a")
			_who_page(2); await _sec(2.2, "1_chi_c")
			_board.flash_color = _tint; _board.flash = 0.7
			_moves(0); await _sec(4.2, "") if _film else await _stills("2_mosse_a")
			for k in [1, 2]: _moves(k); await _sec(3.4, "") if _film else await _stills("2_mosse_%s" % "abc"[k])
			_undraw(); _move = null; _trying = false; _look_at_one(_who); await _wait(0.5)
			_board.flash = 1.0; _board.shown = false; _fill(_who); await _wait(2.0)
		2:
			_place_page(0); await _sec(3.4, "1_campo")
			_place_page(1); await _sec(3.0, "1_riserva")
			_place_page(0); await _sec(2.0, "1_campo_b")
			_board.flash_color = _tint; _board.flash = 1.0; _board.shown = false; _fill(_who); await _wait(2.0)

func _stills(n: String) -> void:
	await _until(func() -> bool: return _clock >= 0.0)
	for k in 2:
		await _until(func() -> bool: return _clock >= [0.45, 1.1][k])
		await _shoot("%s_%d" % [n, k])

# --- In scena ---
func _open() -> void:
	_boxes = _scene._boxes
	_man = _tamer_at()
	var cam: Camera3D = $Main/CameraRig
	_base = cam.rotation_degrees.y
	_turn = _base + float(_opt("turn", "0"))
	var mid := TerrainData.ground(_scene.terrain, _home, 0.6)
	var d := cam.global_position.distance_to(mid)
	_now = [cam.global_position - cam.global_basis.z * d, -cam.rotation_degrees.x, _base, d, cam.fov]
	_vel = [Vector3.ZERO, 0.0, 0.0, 0.0, 0.0]
	_scene.staged_changed.emit(true); _scene.framing_changed.emit(true)
	($Main/HudCurtain).on_menu_shown_changed(true)
	_scene.trial_changed.emit(true, 2.2, 0.62)
	for n in ["EliteReturn", "EliteBars", "EliteBones"]:
		if has_node("Main/" + n): get_node("Main/" + n).set("visible", false)
	_scene.trial_wanted.emit(-1, _scene.config)
	var n := _squad.monsters.size()
	_at.resize(n); _hop.resize(n); _sizes.resize(n)
	for i in n: _at[i] = _squad._world_positions[i]; _sizes[i] = _squad._cards._size(i)
	_lay_out()
	_on = true
	_tamer.on_watching(TerrainData.ground(_scene.terrain, _home, 0.9), _man - _tamer_at())
	_tamer._model.act_until(TamerModel.STOOP, 0.4, 1.1)

func _p(x: float, z: float) -> Vector2: return _home + CameraConfig.turn_ground(Vector2(x, z), _turn)

# Il domatore a sinistra della luce, chi si guarda a destra, gli altri dietro, al buio.
func _lay_out() -> void:
	_man = _p(-1.75, 0.35)
	var who := _free(); var n := who.size()
	_seats.resize(_squad.monsters.size())
	var spread: Array = {1: [4.1], 2: [-1.3, 4.1], 3: [-4.1, -1.3, 4.1], 4: [-4.2, -1.35, 3.0, 4.5]}[clampi(n, 1, 4)]
	for q in n: _seats[who[q]] = _p(spread[q], -2.6)
	if _kind == 2:
		var out := range(_squad.monsters.size()).filter(func(i: int) -> bool: return _squad._is_out(i))
		for q in n: _seats[who[q]] = _p([-1.35, -4.2, 0.4, -3.0][q], -2.6 - 0.5 * (q % 2))
		for q in out.size(): _seats[out[q]] = _p(3.3 + q * 1.5, -3.6)
	_tamer.on_watching(TerrainData.ground(_scene.terrain, _home, 0.9), _man - _tamer_at())

func _look_at_one(i: int, first := false) -> void:
	_who = i if not first else -1
	var tall := 1.3
	if _ghost >= 0: tall = maxf(tall, _ghost_tall())
	if i >= 0: tall = maxf(tall, _sizes[i].y)
	var fit := maxf(1.0, tall / 1.75)
	var d := 5.3 * fit; var half := tan(deg_to_rad(LENS * 0.5))
	var look := TerrainData.ground(_scene.terrain, _p(0.12, 0.0), 0.95 * fit) - Vector3.UP * d * half * 2.0 * 0.175
	_go([look, 7.0, _turn + _lean, d, LENS], 4.6 if first else 3.0)
	_frame([_p(-2.2, 0.0), _p(2.4, -2.0)], 2.2)

# La luce gli entra addosso: per un attimo è tutto di luce, poi torna lui ed esulta.
func _fill(i: int) -> void:
	_shine = 1.0; _shake = 0.6; _power_to = 0.0; _ring_at = Vector2.INF
	var key := i + 10
	while _ghosts.size() <= key: _ghosts.append(null)
	_make_ghost(i, _squad._stage[i], key); _over = key; _full = i

func _ghost_tall() -> float: return _ghosts[_ghost].get_meta("tall") if _ghost < _ghosts.size() and _ghosts[_ghost] != null else 1.0

# Nella luce si vede quello che diventerà.
func _make_ghost(i: int, stage: int, key := -1) -> void:
	if key < 0: key = i
	while _ghosts.size() <= key: _ghosts.append(null)
	if _ghosts[key] != null: return
	var data: MonsterData = _squad.monsters[i]; var rig := data.rig_at(stage); var side: float = data.stages[stage].sprite_size
	var stand := Node3D.new(); add_child(stand)
	var skin := ShaderMaterial.new(); skin.shader = _shader("ghost"); skin.set_shader_parameter(&"sprite", rig.atlas); skin.set_shader_parameter(&"tint", _tint)
	var body: RigBody = EvolutionView.add_body(stand, rig, skin, null)
	body.scale = Vector3(-side, side, side); body.play(StringName(rig.roles.get("stand", "idle")), 0.0)
	stand.set_meta("tall", EvolutionCast.figure_size(rig, side).y); stand.set_meta("body", body); stand.set_meta("skin", skin)
	stand.visible = false; _ghosts[key] = stand

func _who_page(i: int) -> void:
	var all := _free()
	_board.page = 2; _board.look = i; _board.version += 1
	_board.title = ["Chi evolve subito?", "Chi impara una mossa?"][_kind]; _board.side = "Esc  più tardi: la luce resta"
	_board.items = []
	var f: ChoiceFacts = _screen.facts()[i]
	for k: int in all: _board.items.append({name = _squad.monsters[k].name_at(_squad._stage[k]), tones = Enamel.element(_squad.monsters[k].primary_type), key = str(k + 1)})
	_board.numbers = []
	for r: PackedStringArray in f.rows: _board.numbers.append([r[0].to_lower(), r[1], r[2]])
	_lean = [-7.0, -2.0, 3.0, 8.0][i]
	if _kind == 0:
		var next: int = _squad._stage[i] + 1
		_board.lines = [["Diventa %s" % _squad.monsters[i].name_at(next), Enamel.CONFIG.bright], ["Cresce senza aspettare il livello. La strada la scegli subito dopo.", Enamel.CONFIG.paper]]
		_make_ghost(i, next); _ghost = i; _ghost_in = 0.0; _wide_to = 0.9
	else:
		_board.lines = [[f.sentence, Enamel.CONFIG.paper], ["Le hai rifiutate, lasciate, o non sono ancora arrivate.", ChoiceSlab.DIM]]
		_make_ghost(i, _squad._stage[i]); _ghost = i; _ghost_in = 0.0; _wide_to = 0.9; _again = 0.5
	_look_at_one(i)

func _place_page(k: int) -> void:
	_board.page = 2; _board.look = k; _board.version += 1
	_board.title = "Un posto in più: dove?"; _board.side = "Esc  più tardi: la luce resta"
	var f: ChoiceFacts = _screen.facts()[k]
	_board.items = [{name = "In campo", tones = Enamel.tinted(_tint), key = "1"}, {name = "In riserva", tones = Enamel.tinted(Color(0.4, 0.42, 0.62)), key = "2"}]
	_board.numbers = []
	for r: PackedStringArray in f.rows: _board.numbers.append([r[0].to_lower(), r[1], r[2]])
	_board.lines = [[f.sentence, Enamel.CONFIG.paper]]
	var comes: int = _squad.monsters.find(_screen._entering) if _screen._entering != null else -1
	_ring_at = _p(1.75, 0.1) if k == 0 else _p(2.35, -2.5)
	_lean = -4.0 if k == 0 else 9.0
	_look_at_one(comes if k == 0 else -1)

# --- La prova della mossa ---
func _moves(k: int) -> void:
	_undraw(); _trying = true; _dark_to = 0.5; _ghost = -1
	var data: MonsterData = _squad.monsters[_who if _who >= 0 else 2]; var i := _who if _who >= 0 else 2; _who = i
	var choices: Array = (_screen._forgotten[i] as Array) + (_screen._coming[i] as Array)
	choices = choices.slice(0, _prizes.config.prize_moves)
	_board.page = 2; _board.look = k; _board.version += 1
	_board.title = "Quale mossa impara %s?" % data.name_at(_squad._stage[i]); _board.side = "Esc  indietro"
	_board.items = []
	for q in choices.size():
		var el: TypeData = choices[q].element_in(data, _squad._stage[i])
		_board.items.append({name = choices[q].display_name, tones = Enamel.element(el) if el != null else Enamel.CONFIG.iron, key = str(q + 1)})
	var move: TechniqueData = choices[k]; var element := move.element_in(data, _squad._stage[i])
	_board.lines = [[ChoiceFacts.without_numbers(TechniqueInfo.describe(move, element)), Enamel.CONFIG.paper], ["Non ancora arrivata", Enamel.CONFIG.bright]]
	_board.numbers = []
	for r: PackedStringArray in MoveChoice.numbers(move).slice(0, 2): _board.numbers.append([r[0].to_lower(), "", r[1]])
	_show(move, i)

func _show(move: TechniqueData, i: int) -> void:
	_move = move.fitted_to(_squad.monsters[i], _squad._stage[i])
	_scene.crowd_wanted.emit()
	var home := _p(1.75, 0.1); _side = 1.0
	var stays := _move.helps_ally() or _move.shape == TechniqueData.Shape.NO_AIM
	var circle := _move.shape == TechniqueData.Shape.CIRCLE or stays
	var best: float = _now[2]; var most := -INF; var far_at := 0.0
	var reaches: Array = [0.0] if stays else ([2.6, 3.4, 4.2] if circle else [minf(_move.attack_range, 6.5)])
	for n in 15:
		var off := 8.0 * ceili(n * 0.5) * (1.0 if n % 2 == 0 else -1.0)
		for r: float in reaches:
			if circle and not stays and r > maxf(_move.attack_range, 2.7): continue
			var pts := _points(home, _turn + off, r, circle)
			var hits := _caught(pts[0], pts[1]).size()
			var score := minf(hits, 8) * 0.42 + (1.6 if hits > 0 else 0.0) - absf(off) * 0.02
			if score > most: most = score; best = _turn + off; far_at = r
	var p := _points(home, best, far_at, circle)
	_a = p[0]; _b = p[1]; _land = LaunchForecast.home_after(_move, home, _a, _b)
	var wide := clampf(far_at + (_move.radius if circle else 0.6), 2.4, 7.5); var s := (wide - 2.4) / 5.1
	var d := lerpf(6.2, 9.4, s); var half := tan(deg_to_rad(LENS * 0.5)); var way := Basis(Vector3.UP, deg_to_rad(best))
	_go([TerrainData.ground(_scene.terrain, home, 0.7) + way.x * 2.0 * d * half * 16.0 / 9.0 * 0.06 - Vector3.UP * d * half * 2.0 * 0.09, lerpf(11.0, 19.0, s), best, d, LENS], 4.0)
	_frame([home, _land], 0.9)
	_clock = -0.7; _acted = false; _drawn = false; _flashed = false

func _points(home: Vector2, turn: float, reach: float, circle: bool) -> PackedVector2Array:
	var angle := deg_to_rad(34.0)
	var way := CameraConfig.turn_ground(Vector2(cos(angle), -sin(angle)), turn)
	if circle: return PackedVector2Array([home + way * reach, home + way * reach])
	return PackedVector2Array([home, home + way * _move.attack_range])

func _caught(a: Vector2, b: Vector2) -> PackedInt32Array:
	var out := PackedInt32Array()
	for k in _near.size():
		var p := _near[k]; var hit := false
		if _move.shape == TechniqueData.Shape.CIRCLE or _move.shape == TechniqueData.Shape.NO_AIM: hit = p.distance_to(a) <= _move.radius
		elif _move.shape == TechniqueData.Shape.CONE: hit = p.distance_to(a) <= _move.attack_range and absf((b - a).angle_to(p - a)) <= deg_to_rad(_move.angle_degrees * 0.5)
		else: hit = Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) <= maxf(_move.width, 0.6) * 0.5 + 0.35
		if hit: out.append(_numbers[k])
	return out

func _undraw() -> void:
	_scene.trial_drawn.emit(null, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, PackedVector2Array())
	_scene.crowd_flashed.emit(PackedInt32Array())

# --- Telecamera ---
func _go(v: Array, speed: float) -> void:
	_to = v; _speed = speed
	_to[2] = _now[2] + rad_to_deg(angle_difference(deg_to_rad(_now[2]), deg_to_rad(v[2])))

func _frame(points: Array, pad: float) -> void:
	_scene.trial_framed.emit(PackedVector2Array(points), pad)
	var w := Basis(Vector3.UP, deg_to_rad(_to[2]))
	var mid: Vector2 = (points[0] as Vector2).lerp(points[-1], 0.5)
	_scene.grass_parted.emit(mid, Vector2(w.z.x, w.z.z) * _to[3] * 1.1, 2.4 + (points[0] as Vector2).distance_to(points[-1]) * 0.4, 1.0)

func _process(delta: float) -> void:
	if not _on: return
	_t += delta
	for k in 5:
		var gap = _to[k] - _now[k]
		_vel[k] += (gap * _speed * _speed - _vel[k] * 2.0 * _speed) * delta; _now[k] += _vel[k] * delta
	_dark = move_toward(_dark, _dark_to, delta / 0.6); _dawn = move_toward(_dawn, _dawn_to, delta / 0.5); _shake = maxf(_shake - delta / 0.4, 0.0)
	var shake := Vector3(sin(_t * 71.0), sin(_t * 83.0 + 1.0), 0.0) * 0.06 * _shake * _shake
	_scene.framed.emit(_now[0] + shake, _now[1] + sin(_t * 0.7) * 0.4, _now[2] + sin(_t * 0.45) * 1.6, _now[3], _now[4])
	_scene.darkened.emit(_dark, _dawn)
	_tamer._model.tint_light(_tint, 0.9)
	# la luce del premio
	_power = move_toward(_power, _power_to * (1.0 - _pull), delta / 0.5); _wide = lerpf(_wide, _wide_to, 1.0 - exp(-7.0 * delta)); _shine = maxf(_shine - delta / 0.9, 0.0); _pull = move_toward(_pull, _pull_to, delta / 0.4)
	_pillar.global_position = TerrainData.ground(_scene.terrain, _home, 4.4); _pillar.scale = Vector3(_wide * (1.0 - _pull * 0.9), 1.0, _wide * (1.0 - _pull * 0.9))
	var paint: ShaderMaterial = _pillar.material_override; paint.set_shader_parameter(&"clock", _t); paint.set_shader_parameter(&"strength", _power)
	var spots := PackedVector3Array(); var glows := PackedVector3Array(); spots.resize(8); glows.resize(8)
	spots[0] = Vector3(_home.x, _home.y, 6.0); glows[0] = Vector3(_tint.r, _tint.g, _tint.b) * 0.55
	_scene.lit.emit(spots, glows)

	_draw_squad(delta); _draw_ghosts(delta)
	_ring.visible = _kind == 2 and _ring_at.is_finite()
	if _ring.visible: _ring.global_position = TerrainData.ground(_scene.terrain, _ring_at, 0.04); _ring.scale = Vector3.ONE * (1.0 + 0.05 * sin(_t * 4.0))
	if _move != null: _try(delta)

func _draw_ghosts(delta: float) -> void:
	_ghost_in = move_toward(_ghost_in, 1.0, delta / 0.45)
	for i in _ghosts.size():
		if _ghosts[i] == null: continue
		if i == _over:
			_ghosts[i].visible = _shine > 0.0
			var cover := CameraConfig.sprite_basis(_now[1], _now[2])
			_ghosts[i].global_transform = Transform3D(cover, TerrainData.ground(_scene.terrain, _at[_full]) + cover.z * 0.12)
			(_ghosts[i].get_meta("body") as RigBody).move_on(delta)
			(_ghosts[i].get_meta("skin") as ShaderMaterial).set_shader_parameter(&"shown", minf(_shine * 1.6, 1.0)); (_ghosts[i].get_meta("skin") as ShaderMaterial).set_shader_parameter(&"clock", _t)
			if _shine <= 0.0: _squad._bones_of(_full).cheer(); _over = -1; _ghosts[i].visible = false
			continue
		_ghosts[i].visible = i == _ghost and _pull < 1.0
		if not _ghosts[i].visible: continue
		var s := smoothstep(0.0, 1.0, _ghost_in)
		var at := _p(0.05, -0.35).lerp(_at[i], _pull * _pull)
		_ghosts[i].global_transform = Transform3D(CameraConfig.sprite_basis(_now[1], _now[2]).scaled_local(Vector3.ONE * (1.0 - 0.35 * _pull)), TerrainData.ground(_scene.terrain, at, 0.08 + 0.05 * sin(_t * 1.6)))
		(_ghosts[i].get_meta("body") as RigBody).move_on(delta)
		var skin: ShaderMaterial = _ghosts[i].get_meta("skin"); skin.set_shader_parameter(&"clock", _t); skin.set_shader_parameter(&"shown", s)
		if _kind == 1:
			# Si rivede mentre fa una mossa che non ha.
			_again -= delta
			if _again <= 0.0:
				_again = 1.5; _gesture += 1
				var all: Array = (_screen._forgotten[i] as Array) + (_screen._coming[i] as Array)
				var role: String = _squad.bones_config.role_of(all[_gesture % all.size()])
				var ghost: RigBody = _ghosts[i].get_meta("body")
				if ghost.data.roles.has(role): ghost.play_to(StringName(ghost.data.roles[role]), PackedFloat32Array([0.0, 0.26, 0.25, 0.5]), 0.1)

func _draw_squad(delta: float) -> void:
	for i: int in (_free() if _kind != 2 else range(_squad.monsters.size())):
		var on := i == _who
		if _trying and not on:
			_squad._views[i].visible = false; continue
		var goal: Vector2 = _p(1.75, 0.1) if on else _seats[i]
		# Si gira attorno alla luce, da dietro: mai davanti.
		var here := CameraConfig.turn_ground(_at[i] - _home, -_turn); var there := CameraConfig.turn_ground(goal - _home, -_turn)
		if here.x * there.x < 0.0 and absf(here.x - there.x) > 0.5: goal = _p(here.x if here.y > -1.7 else there.x, -2.4)
		var step := (goal - _at[i]).limit_length(8.5 * delta)
		_at[i] += step
		var moving := step.length() > 0.001
		var lit := clampf(1.0 - _at[i].distance_to(_p(1.75, 0.1)) / 2.6, 0.0, 1.0)
		var at := _at[i]
		if on and _move != null: at = _trial_at; 
		_squad._views[i].visible = true
		(_squad._views[i].get_node("Halo") as Node3D).visible = false; (_squad._views[i].get_node("Ring") as Node3D).visible = false
		_squad._place_view(i, at)
		_squad._animate(i, _squad.monsters[i], step, delta)
		_squad._view_sprites[i].position.y += _trial_lift if on and _move != null else 0.0
		_squad._view_sprites[i].modulate = Color(0.3, 0.29, 0.38).lerp(Color.WHITE.lerp(_tint, 0.12), lit)
		var right := (at - _home).dot(CameraConfig.turn_ground(Vector2.RIGHT, _now[2])) < 0.0
		if on: right = _move != null
		_squad._view_sprites[i].flip_h = right != _squad._faces_right(i)
		if _squad._bones_of(i) != null:
			_squad._bones[i].follow(_squad._shadow_look(i)); _squad._bones[i].stand_on(_squad._cards._footing(i), _squad._views[i].global_position, _squad._sprite_size(i))

var _trial_at := Vector2.ZERO; var _trial_lift := 0.0
func _try(delta: float) -> void:
	_clock += delta
	var i := _who; var home := _p(1.75, 0.1)
	if _clock >= 0.0 and not _acted:
		_acted = true
		if _squad._bones_of(i) != null: _squad._bones_of(i).act(_squad.bones_config.role_of(_move), Vector3(FIRE, 0.25, 0.5))
	if _clock >= FIRE and not _drawn:
		_drawn = true; _scene.trial_drawn.emit(_move, home, _a, _b, PackedVector2Array())
	if _clock >= FIRE + 0.1 and not _flashed:
		_flashed = true
		if _move.damage > 0.0: _hit = Array(_caught(_a, _b)); _shake = 1.0 if not _hit.is_empty() else 0.3
	_scene.crowd_flashed.emit(PackedInt32Array(_hit) if _flashed and _clock < FIRE + 0.2 else PackedInt32Array())
	_trial_at = home; _trial_lift = 0.0
	if _land.distance_to(home) > 0.3:
		if _clock >= 0.1 and _clock < 1.3:
			var s := clampf((_clock - 0.1) / (FIRE + 0.02), 0.0, 1.0); _trial_at = home.lerp(_land, s * s)
			if _move.effect != TechniqueData.Effect.DASH: _trial_lift = sin(PI * s) * 0.8
		elif _clock >= 1.3 and _clock < 1.7:
			var s2 := (_clock - 1.3) / 0.4; _trial_at = _land.lerp(home, s2); _trial_lift = sin(PI * s2) * 0.6
	if _clock > LOOP: _clock = 0.0; _acted = false; _drawn = false; _flashed = false; _hit = []
