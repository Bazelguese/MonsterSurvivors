extends "res://scripts/ui/choice_tour.gd"
# Bozza usa e getta: il patto dove si è battuto l'élite. Una ripresa sola.
const LENS := 36.0
const FIRE := 0.26
const LOOP := 2.6
var _squad: Squad; var _horde: Horde; var _tamer: Tamer; var _scene: CardScene; var _pact: PactSystem; var _screen: PactScreen; var _returns: EliteReturn; var _moor: Node
var _board: HudPiece
var _fig: ReturnFigure
var _id := -1
var _kind: EnemyData
var _on := false
var _to := []; var _now := []; var _vel := []; var _speed := 4.6
var _t := 0.0; var _dark := 0.0; var _shake := 0.0; var _dark_to := 0.3; var _dawn := 0.0; var _dawn_to := 0.0
var _base := 0.0
var _home := Vector2.ZERO; var _man := Vector2.ZERO
var _lamp := Color.WHITE; var _lamp_to := Color.WHITE; var _lamp_share := 0.0
var _boxes := {}
var _row_at: PackedVector2Array = PackedVector2Array()
var _row_on := false; var _row_look := 0; var _row_turn := 0.0; var _step_in: PackedFloat32Array = PackedFloat32Array()
var _leaver := -1; var _gone := 0.0
var _move: TechniqueData; var _clock := -1.0; var _side := 1.0; var _a := Vector2.ZERO; var _b := Vector2.ZERO; var _land := Vector2.ZERO
var _acted := false; var _drawn := false; var _flashed := false; var _hit := []
var _near: PackedVector2Array; var _numbers: PackedInt32Array
var _film := false
const RIP := [Vector2(70, -10), Vector2(-14, 190), Vector2(56, 330), Vector2(-60, 540), Vector2(20, 760), Vector2(-20, 1090)]
var _tear: ShaderMaterial; var _tip := 0.0; var _tip_to := 0.0; var _gone_by := 0.0; var _gone_to := 0.0; var _cut := 900.0; var _force := 0.0; var _jolt := 0.0
var _faces_away := true; var _hides := true; var _wall: ShaderMaterial; var _wall_at: MeshInstance3D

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
	_squad = $Main/Squad; _tamer = $Main/Tamer; _horde = $Main/Horde; _scene = $Main/CardScene; _pact = $Main/PactSystem; _screen = $Main/PactScreen; _returns = $Main/EliteReturn; _moor = $Main/Moor
	_scene.plays = false
	_horde.crowd_told.connect(func(p, n) -> void: _near = p; _numbers = n)
	await _wait(0.6)
	for key: Key in START_KEYS:
		await _key(key); await _wait(0.1)
	await _wait(1.0)
	var war: ZonesWar = $Main/ZonesWar
	var place: StrongholdData = war.config.strongholds[int(_opt("place", "0"))]
	var spot := place.center + place.center.direction_to(war.config.middle) * place.radius * float(_opt("deep", "0.95"))
	await _stand(spot)
	for link: Dictionary in _horde.tamer_hit.get_connections(): _horde.tamer_hit.disconnect(link["callable"])
	await _wait(float(_opt("fight", "6")))
	_film = OS.get_cmdline_user_args().has("--roll")
	# l'élite
	for one: EnemyData in _horde.enemy_types:
		if one.elite and one.monster != null and one.resource_path.get_file() == "%s_elite.tres" % _opt("elite", "lightning"): _kind = one
	_horde.on_elite_requested(_kind)
	var i := _horde._count - 1
	var right: Vector2 = _horde._screen_side()
	_horde._pos[i] = _tamer_at() + right * 3.0 + Vector2(right.y, -right.x) * 0.6
	_id = _horde._elite_id[i]
	await _wait(0.5)
	print("TAGLIO inizio ", Engine.get_process_frames(), " ", place.display_name)
	if _film: RenderingServer.render_loop_enabled = _opt("half", "1") == "1"; await _wait(0.8)
	_horde._set_hitter(AttackInfo.SOURCE_SQUAD, null); i = _index(); _horde._apply_damage(i, _horde._hp[i] * 40.0, 0, false, 1.0, false); _horde._set_hitter(AttackInfo.SOURCE_NONE, null)
	await _until(func() -> bool: return _index() < 0 or _horde._return[_index()] == Horde.Return.DONE)
	_fig = _returns.figure_of(_id)
	_tamer.on_start_drawn(_fig.place() - right * 1.55)
	await _wait(0.7)
	_dress()
	await _play()
	print("TAGLIO fine ", Engine.get_process_frames(), " errori ", _errors.count, " ", _errors.told_all())
	get_tree().quit()

func _index() -> int:
	for i in _horde._count: if _horde._elite_id[i] == _id: return i
	return -1

func _dress() -> void:
	_board = load(get_script().resource_path.get_base_dir() + "/board.gd").new()
	var layer := CanvasLayer.new(); layer.layer = 121; add_child(layer); layer.add_child(_board)
	var dir: String = get_script().resource_path.get_base_dir()
	var under := CanvasLayer.new(); under.layer = 116; add_child(under)
	var sheet := ColorRect.new(); sheet.set_anchors_preset(Control.PRESET_FULL_RECT); sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE; under.add_child(sheet)
	_tear = ShaderMaterial.new(); _tear.shader = Shader.new(); _tear.shader.code = FileAccess.get_file_as_string(dir + "/tear.gdshader"); sheet.material = _tear
	var skin := Shader.new(); skin.code = FileAccess.get_file_as_string(dir + "/skin.gdshader")
	for one in _fig._skins: one.shader = skin
	_wall = ShaderMaterial.new(); _wall.shader = Shader.new(); _wall.shader.code = FileAccess.get_file_as_string(dir + "/wall.gdshader")
	_wall_at = MeshInstance3D.new(); var quad := QuadMesh.new(); quad.size = Vector2(60, 24); quad.center_offset = Vector3(0, 11.6, 0); _wall_at.mesh = quad; _wall_at.material_override = _wall; add_child(_wall_at)
	var crowd := Shader.new(); var code: String = _horde._material.shader.code
	var cut_code := "uniform vec2 torn[6];\nuniform float tip = 0.0;\nfloat rip_x(float y) { for (int k = 0; k < 5; k++) { if (y <= torn[k + 1].y) { return mix(torn[k].x, torn[k + 1].x, clamp((y - torn[k].y) / (torn[k + 1].y - torn[k].y), 0.0, 1.0)); } } return torn[5].x; }\n"
	code = code.replace("void fragment() {", cut_code + "void fragment() {\n\tif (SCREEN_UV.y * 1080.0 < tip * 1200.0 && SCREEN_UV.x * 1920.0 > rip_x(SCREEN_UV.y * 1080.0)) { discard; }")
	crowd.code = code; _horde._material.shader = crowd
	_set_tear()

func _sec(film: float, name_: String) -> void:
	if _film: await _wait(film)
	else: await _wait(minf(film, 1.7)); await _shoot(name_)

func _play() -> void:
	# Tre prezzi scelti per la bozza; riserva piena.
	_pact._free = 0
	await _key(KEY_E)
	await _until(func() -> bool: return _pact.is_open())
	_pact._offers.assign([load("res://data/pact/patto_del_sangue.tres"), load("res://data/pact/patto_della_mente.tres"), load("res://data/pact/patto_della_furia.tres")])
	_screen._free = 0
	_pact.offers_shown.emit(_id, _kind, _pact._offers)
	_open()
	_offers(0); _board.shown = false
	await _wait(1.15)
	if not _film: await _shoot("1_prima")
	_tip_to = 1.0; _shake = 0.7; _board.shown = true
	if not _film: await _wait(0.1); await _shoot("1_taglio")
	await _sec(4.2, "1_prezzo_a")
	_offers(1); _jolt = 1.0; await _sec(2.4, "1_prezzo_b")
	_offers(2); _jolt = 1.0; await _sec(2.0, "1_prezzo_c")
	_offers(0); _jolt = 1.0; await _sec(1.8, "1_prezzo_d")
	_board.flash_color = _lamp_to; _board.flash = 1.0; _board.shown = false
	await _key(KEY_1)
	_gone_to = 1.0; _shake = 0.8; _fig.greet()
	if not _film: await _wait(0.12); await _shoot("2_corre_via")
	await _wait(0.5)
	_faces_away = false; _fig._look_at(_man); _free_view(); await _wait(0.35)
	_board.say(_kind.monster.name_at(0), _screen._tones(_kind.monster))
	_lamp_to = _screen._tones(_kind.monster).tones[3]; _lamp_share = 0.5; _dark_to = 0.0; _dawn_to = 1.0
	await _sec(2.0, "2_nome")
	if OS.get_cmdline_user_args().has("--short"): return
	_board.say("", _board.word_tones); _dark_to = 0.5; _dawn_to = 0.0
	print("TAGLIO meta ", Engine.get_process_frames())
	if _film and _opt("half", "1") == "1": get_tree().quit(); return
	if _film: RenderingServer.render_loop_enabled = true
	_board.shown = true
	_hides = false; _leave(0); await _sec(3.4, "3_lascia_a")
	for k in [1, 2]: _leave(k); await _sec(2.2, "3_lascia_%s" % ["a", "b", "c"][k])
	_leaver = _row_look; _gone = 0.0; _board.shown = false
	_scene.trial_leapt.emit(0.0)
	await _wait(0.85)
	if not _film: await _shoot("3_va_via")
	await _wait(0.6)
	await _key([KEY_1, KEY_2, KEY_3, KEY_4][_leaver])
	_row_off()
	_moves(0); await _sec(4.0, "4_mosse_a") if _film else await _stills("4_mosse_a")
	for k in ([1, 2, 3] if not _film else [2, 3]): _moves(k); await _sec(3.2, "") if _film else await _stills("4_mosse_%s" % ["a", "b", "c", "d"][k])
	_board.flash_color = _board.items[_board.look].tones.tones[3]; _board.flash = 1.0; _board.shown = false
	_undraw(); _move = null
	await _key(KEY_ENTER)
	_close()
	await _wait(2.4)

func _stills(n: String) -> void:
	await _until(func() -> bool: return _clock >= 0.0)
	for k in 3:
		await _until(func() -> bool: return _clock >= [0.4, 0.62, 1.1][k])
		await _shoot("%s_%d" % [n, k])

# --- Lo strappo ---
func _set_tear() -> void:
	var pts := PackedVector2Array()
	for p: Vector2 in RIP: pts.append(Vector2(_cut + p.x * (1.0 + _jolt * 0.9) - _gone_by * _gone_by * 2300.0, p.y))
	for m: ShaderMaterial in [_tear] + _fig._skins:
		m.set_shader_parameter(&"torn", pts); m.set_shader_parameter(&"tip", _tip)
	_tear.set_shader_parameter(&"light", _screen._tones(_kind.monster).tones[3] if _kind.monster.primary_type != null else Color.WHITE)
	_tear.set_shader_parameter(&"force", _force); _tear.set_shader_parameter(&"clock", _t)
	var known := _screen._tones(_kind.monster).tones
	for pair: Array in [[&"torn", pts], [&"tip", _tip], [&"force", _force], [&"deep", known[1]], [&"mid", known[2]], [&"light", known[3]], [&"heart", Vector2(_cut, 430.0)], [&"clock", _t]]: _wall.set_shader_parameter(pair[0], pair[1])
	_wall_at.visible = _tip > 0.0 and _force > 0.0
	if not _now.is_empty():
		var back := -Basis(Vector3.UP, deg_to_rad(_now[2])).z
		_wall_at.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(_now[2])), TerrainData.ground(_scene.terrain, _home) + back * 1.5)
	_horde._material.set_shader_parameter(&"torn", pts); _horde._material.set_shader_parameter(&"tip", _tip if _hides else 0.0)
	_tear.set_shader_parameter(&"deep", _screen._tones(_kind.monster).tones[1])
	var cam: Camera3D = $Main/CameraRig
	var feet := cam.unproject_position(_fig.global_position); var top := cam.unproject_position(_fig.global_position + _fig.global_basis.y * _fig.tall())
	_tear.set_shader_parameter(&"body", feet.lerp(top, 0.45)); _tear.set_shader_parameter(&"body_size", feet.distance_to(top) * 0.85)
	_tear.set_shader_parameter(&"heart", Vector2(_cut, 430.0))

# Dove passa: appena oltre l'occhio più grande, che così resta rosso.
func _find_cut() -> float:
	var stage: int = _fig.shown_stage()
	var picture: Texture2D = _kind.monster.stages[stage].sprite
	var body := _fig._body()
	var most := Vector3.ZERO
	for eye in _screen._board.EYES.eyes_for(picture): if eye.z > most.z: most = eye
	var cam: Camera3D = $Main/CameraRig
	var at := body.global_transform * Vector3(most.x - 0.5, 1.0 - most.y, 0.0)
	var edge := body.global_transform * Vector3(most.x - 0.5 + most.z, 1.0 - most.y, 0.0)
	var a := cam.unproject_position(at); var b := cam.unproject_position(edge)
	var rip := 0.0
	for k in 5: if a.y >= RIP[k].y and a.y <= RIP[k + 1].y: rip = remap(a.y, RIP[k].y, RIP[k + 1].y, RIP[k].x, RIP[k + 1].x)
	return a.x + a.distance_to(b) + 30.0 - rip

func _step_tear(delta: float) -> void:
	if _gone_to < 0.5:
		var want := _find_cut(); _cut = want if _tip <= 0.0 else lerpf(_cut, want, 1.0 - exp(-10.0 * delta))
	_tip = move_toward(_tip, _tip_to, delta / 0.2)
	_force = move_toward(_force, 0.0 if _gone_by >= 1.0 else (1.0 if _tip > 0.0 else 0.0), delta / 0.18)
	_gone_by = move_toward(_gone_by, _gone_to, delta / 0.8)
	_jolt = maxf(_jolt - delta / 0.3, 0.0)
	_set_tear()

# --- Le pagine ---
func _open() -> void:
	_boxes = _scene._boxes
	_home = _fig.place(); _man = _tamer_at()
	var cam: Camera3D = $Main/CameraRig
	_base = cam.rotation_degrees.y
	var mid := TerrainData.ground(_scene.terrain, _home.lerp(_man, 0.5), 0.6)
	var d := cam.global_position.distance_to(mid)
	_now = [cam.global_position - cam.global_basis.z * d, -cam.rotation_degrees.x, _base, d, cam.fov]
	_vel = [Vector3.ZERO, 0.0, 0.0, 0.0, 0.0]
	_scene.staged_changed.emit(true); _scene.framing_changed.emit(true)
	($Main/HudCurtain).on_menu_shown_changed(true)
	_scene.trial_changed.emit(true, 2.2, 0.62)
	_returns.visible = true
	$Main/EliteBars.set("visible", false)
	_scene.trial_wanted.emit(-1, _scene.config)
	for i in _squad.monsters.size(): _squad._views[i].visible = false
	_on = true
	_tamer.on_watching(TerrainData.ground(_scene.terrain, _home, 0.5), Vector2.ZERO)
	_tamer._model.act_until(TamerModel.STOOP, 0.4, 1.1)
	_board.shown = true

func _offers(k: int) -> void:
	_board.page = 1; _board.look = k; _board.version += 1
	_board.title = "Strappa %s alla corruzione" % _kind.monster.name_at(0); _board.side = ""
	_board.foot = "Esc  la lasci lì, ancora corrotta"
	_board.items = []
	var hues := [Color(0.86, 0.08, 0.1), Color(0.18, 0.5, 1.0), Color(1.0, 0.72, 0.1)]
	var slabs := _screen.slabs()
	for n in slabs.size(): _board.items.append({name = slabs[n].facts.title, tones = Enamel.tinted(hues[n]), key = str(n + 1)})
	var f: ChoiceFacts = slabs[k].facts
	var known: Array[Array] = _screen._creature_rows(_kind.monster)
	_board.lines = [[f.sentence, Enamel.CONFIG.paper], [known[0][0] + " · " + known[1][0], known[0][1]]] + known.slice(2)
	_board.numbers = []
	for r: PackedStringArray in f.rows: _board.numbers.append([r[0].to_lower(), r[1], r[2]])
	_lamp_to = hues[k]; _lamp_share = 0.85
	_two(k)

# Lui e la creatura, uno davanti all'altra. A ogni prezzo si gira un po' attorno.
func _two(k: int) -> void:
	var way := _man.direction_to(_home)
	var best := 0.0; var most := -INF
	var mid := TerrainData.ground(_scene.terrain, _man.lerp(_home, 0.55), 0.55)
	for mirror in [-1.0]:
		# giro per cui la destra dello schermo è dalla sua parte
		var t := rad_to_deg(-(way * mirror).angle())
		for off in [18.0, 30.0, 8.0, -8.0]:
			var turn: float = t + off * mirror
			var v := _two_view(turn, mirror, 0.0)
			var score := -_blocked(v, [mid, TerrainData.ground(_scene.terrain, _man, 0.9), TerrainData.ground(_scene.terrain, _home, 0.4)]) * 6.0 - absf(off - 18.0) * 0.01 - absf(wrapf(turn - _base, -180, 180)) * 0.002
			if score > most: most = score; best = turn; _side = mirror
	_go(_two_view(best + [0.0, -11.0, 9.0][k] * _side, _side, [0.0, 0.35, 0.2][k]), 4.6 if k == 0 and _t < 1.0 else 3.2)
	_frame([_home + (_home - _man) * 0.7, _man], 2.3); _horde._material.set_shader_parameter(&"front_gap", -2.6)

func _two_view(turn: float, mirror: float, closer: float) -> Array:
	var d := 3.95 - closer
	var half := tan(deg_to_rad(LENS * 0.5))
	var look := TerrainData.ground(_scene.terrain, _man.lerp(_home, 0.72), 0.66) - Vector3.UP * d * half * 2.0 * 0.125
	return [look, 7.5, turn, d, LENS]

func _blocked(v: Array, points: Array) -> float:
	var eye := _eye(v)
	var seen := PackedVector3Array(points)
	var boxes: Array[Transform3D] = []
	for from in _boxes: boxes.append_array(SightLine.near_boxes(seen[0], 10.0, _boxes[from]))
	return SightLine.boxed(eye, seen, boxes) + SightLine.hidden(eye, seen[0], _scene.terrain, _scene.map_shape, SightLine.around(_home, 10.0, PackedVector3Array(), _scene.terrain, _scene.map_shape))

# Dagli occhi della creatura: la squadra dietro di lui, in fila.
func _leave(k: int) -> void:
	var entries: Array[PactRow.Entry] = _screen.row().entries()
	if not _row_on:
		_row_on = true; _fig.visible = false
		var way := _home.direction_to(_man)
		_row_turn = rad_to_deg(-(Vector2(-way.y, way.x)).angle())
		var across := CameraConfig.turn_ground(Vector2.RIGHT, _row_turn)
		var n := entries.size()
		_row_at.clear(); _step_in.resize(n); _step_in.fill(0.0)
		for q in n:
			var x := (q - (n - 1) * 0.5) * 1.75 + (0.55 if q >= n / 2.0 else -0.55) * 0.0
			_row_at.append(_man + way * (1.5 - absf(x) * 0.12) + across * x)
	_row_look = k
	_board.page = 2; _board.look = k; _board.version += 1
	_board.title = "Chi lasci per %s?" % _kind.monster.name_at(0); _board.side = "Esc  indietro"
	_board.foot = ""
	_board.items = []; _board.numbers = []
	for e in entries: _board.items.append({name = e.name, tones = e.tones, key = e.key})
	_board.lines = entries[k].details
	_board.numbers = [["livello", "", entries[k].place.trim_prefix("Livello ")]]
	_lamp_to = entries[k].tones.tones[3]; _lamp_share = 0.35
	var way2 := _home.direction_to(_man)
	var across2 := CameraConfig.turn_ground(Vector2.RIGHT, _row_turn)
	var d := 5.0; var half := tan(deg_to_rad(LENS * 0.5))
	var x2 := (_row_at[k] - _man).dot(across2)
	var look := TerrainData.ground(_scene.terrain, _man + way2 * 1.0 + across2 * x2 * 0.45, 0.75) - Vector3.UP * d * half * 2.0 * 0.12
	_go([look, 8.0, _row_turn - x2 * 2.2, d, LENS], 3.6)
	_tamer.on_watching(TerrainData.ground(_scene.terrain, _row_at[k], 0.6), -across2 * 0.0 + CameraConfig.turn_ground(Vector2(-3.4, 0.2), _row_turn))
	_frame([_row_at[0], _row_at[-1]], 1.7); _horde._material.set_shader_parameter(&"front_gap", -1.1)

func _row_off() -> void:
	_row_on = false; _fig.visible = true; _horde._material.set_shader_parameter(&"front_gap", 0.0)
	_squad.on_cast_released()
	_scene.trial_wanted.emit(-1, _scene.config)
	for i in _squad.monsters.size(): _squad._views[i].visible = false

func _free_view() -> void:
	_tamer.on_watching(TerrainData.ground(_scene.terrain, _home, 0.4), Vector2.ZERO)
	var turn: float = _to[2]
	var d := 2.5; var half := tan(deg_to_rad(LENS * 0.5)); var way := Basis(Vector3.UP, deg_to_rad(turn))
	var w := 2.0 * d * half * 16.0 / 9.0
	_go([TerrainData.ground(_scene.terrain, _home, 0.55) + way.x * w * 0.12, 7.0, turn, d, LENS], 4.4)
	_frame([_home], 0.6); _lamp_share = 0.0

func _moves(k: int) -> void:
	_undraw(); _dark_to = 0.45; _dawn_to = 0.0
	var line := _kind.monster
	var choices := line.start_move_choices()
	_board.page = 3; _board.look = k; _board.version += 1; _board.shown = true
	_board.title = "%s ti segue. Con quali due mosse?" % line.name_at(0); _board.side = "Firme: sempre con sé"
	_board.foot = "Invio  Stringi il patto"
	_board.items = []
	for q in choices.size():
		var el := choices[q].element_in(line, 0)
		_board.items.append({name = choices[q].display_name, tones = Enamel.element(el) if el != null else Enamel.CONFIG.iron, key = MoveChoice.start_key_name(q), picked = q < 2})
	var move := choices[k]
	var element := move.element_in(line, 0)
	_board.lines = [[TechniqueInfo.describe(move, element), Enamel.CONFIG.paper], [MoveChoice.notes(move, _screen.links_config), _board.items[k].tones.tones[4]]]
	_board.numbers = []
	for r: PackedStringArray in MoveChoice.numbers(move): _board.numbers.append([r[0].to_lower(), "", r[1]])
	_board.numbers = _board.numbers.slice(0, 2)
	_lamp_to = _board.items[k].tones.tones[3]; _lamp_share = 0.4
	_show(move, -_side if k > 0 else _side)

# --- La prova della mossa (come nella schermata della mossa da imparare) ---
func _show(move: TechniqueData, side: float) -> void:
	_side = side
	_move = move.fitted_to(_kind.monster, 0)
	_scene.crowd_wanted.emit()
	var stays := _move.helps_ally() or _move.shape == TechniqueData.Shape.NO_AIM
	var circle := _move.shape == TechniqueData.Shape.CIRCLE or stays
	var best := 0.0; var most := -INF; var far_at := 0.0
	var mid := TerrainData.ground(_scene.terrain, _home, 0.6)
	var reaches: Array = [0.0] if stays else ([2.6, 3.4, 4.2, 5.0] if circle else [minf(_move.attack_range, 6.5)])
	for n in 31:
		var off := 12.0 * ceili(n * 0.5) * (1.0 if n % 2 == 0 else -1.0)
		var turn: float = _now[2] + off
		for r: float in reaches:
			if circle and not stays and r > maxf(_move.attack_range, 2.7): continue
			var pts := _points(turn, r, circle)
			var hits := _caught(pts[0], pts[1]).size()
			var score := minf(hits, 8) * 0.42 + (1.6 if hits > 0 else 0.0) - absf(off) * 0.005
			if score < most: continue
			var far := TerrainData.ground(_scene.terrain, pts[0] if circle else _home.lerp(pts[1], 0.8), 0.4)
			score -= _blocked(_trial_view(turn, r, circle), [mid, mid - Vector3.UP * 0.4, mid.lerp(far, 0.5), far]) * 4.0
			if score > most: most = score; best = turn; far_at = r
	_go(_trial_view(best, far_at, circle), 4.6)
	var p := _points(best, far_at, circle)
	_a = p[0]; _b = p[1]; _land = LaunchForecast.home_after(_move, _home, _a, _b)
	_frame([_home, _land], 0.7)
	_tamer.on_watching(TerrainData.ground(_scene.terrain, _home, 0.5), _home + CameraConfig.turn_ground(Vector2(-_side * 1.5, -0.4), best) - _tamer_at())
	_clock = -0.6; _acted = false; _drawn = false; _flashed = false

func _points(turn: float, reach: float, circle: bool) -> PackedVector2Array:
	var angle := deg_to_rad(34.0)
	var way := CameraConfig.turn_ground(Vector2(_side * cos(angle), -sin(angle)), turn)
	if circle: return PackedVector2Array([_home + way * reach, _home + way * reach])
	return PackedVector2Array([_home, _home + way * _move.attack_range])

func _trial_view(turn: float, reach: float, circle: bool) -> Array:
	var wide := clampf(reach + (_move.radius * (1.6 if reach < 0.1 else 1.0) if circle else 0.6), 2.4, 7.5)
	var s := (wide - 2.4) / 5.1
	var d := lerpf(4.6, 8.4, s); var way := Basis(Vector3.UP, deg_to_rad(turn)); var half := tan(deg_to_rad(LENS * 0.5))
	var x := lerpf(0.30, 0.21, s) if reach > 0.1 else 0.42
	return [TerrainData.ground(_scene.terrain, _home, 0.55) + way.x * 2.0 * d * half * 16.0 / 9.0 * (0.5 - x) * _side - Vector3.UP * d * half * 2.0 * 0.075, lerpf(11.0, 19.0, s), turn, d, LENS]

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

func _eye(v: Array) -> Vector3: return v[0] + Basis(Vector3.UP, deg_to_rad(v[2])) * CameraConfig.eye_offset_for(v[1], v[3])

func _frame(points: Array, pad: float) -> void:
	_scene.trial_framed.emit(PackedVector2Array(points), 2.2)
	_horde._material.set_shader_parameter(&"clear_radius", pad)
	var w := Basis(Vector3.UP, deg_to_rad(_to[2]))
	var mid: Vector2 = (points[0] as Vector2).lerp(points[-1], 0.5)
	_scene.grass_parted.emit(mid, Vector2(w.z.x, w.z.z) * _to[3] * 1.1, 2.0 + (points[0] as Vector2).distance_to(points[-1]) * 0.5, 1.0)

func _close() -> void:
	_on = false
	_scene.trial_changed.emit(false, 0.0, 1.0)
	_scene.shot_framed.emit(PackedVector2Array(), 0.0); _scene.darkened.emit(0.0, 0.0)
	_scene.grass_parted.emit(Vector2.ZERO, Vector2.ZERO, 0.0, 0.0)
	_tamer.on_watching(Vector3.INF, Vector2.ZERO); _tamer._model.tint_light(Color.WHITE, 0.0)
	_squad.on_cast_released()
	_scene.staged_changed.emit(false); _scene.framing_changed.emit(false); _scene.released.emit(_base, false)
	($Main/HudCurtain).on_menu_shown_changed(false)

func _process(delta: float) -> void:
	if not _on: return
	_t += delta
	for k in 5:
		var gap = _to[k] - _now[k]
		_vel[k] += (gap * _speed * _speed - _vel[k] * 2.0 * _speed) * delta; _now[k] += _vel[k] * delta
	_dark = move_toward(_dark, _dark_to, delta / 0.5)
	_shake = maxf(_shake - delta / 0.4, 0.0)
	var shake := Vector3(sin(_t * 71.0), sin(_t * 83.0 + 1.0), 0.0) * 0.06 * _shake * _shake
	_scene.framed.emit(_now[0] + shake, _now[1] + sin(_t * 0.7) * 0.4, _now[2] + sin(_t * 0.45) * 1.6, _now[3], _now[4])
	_dawn = move_toward(_dawn, _dawn_to, delta / 0.6)
	_scene.darkened.emit(_dark, _dawn)
	_lamp = _lamp.lerp(_lamp_to, 1.0 - exp(-6.0 * delta))
	_tamer._model.tint_light(_lamp, _lamp_share)
	var spots := PackedVector3Array(); var glows := PackedVector3Array(); spots.resize(8); glows.resize(8)
	spots[0] = Vector3(_home.x, _home.y, 5.0); glows[0] = Vector3(_lamp.r, _lamp.g, _lamp.b) * 0.3 * _lamp_share
	_scene.lit.emit(spots, glows)
	_returns.on_tilt_changed(_now[1]); _returns.on_turn_changed(_now[2])
	if _row_on: _draw_row(delta)
	if is_instance_valid(_fig): _step_tear(delta)
	if is_instance_valid(_fig):
		_fig.step(delta, _home + (_home - _man) if _faces_away and _move == null else _man if _clock < 0.0 and _move == null else _home + CameraConfig.turn_ground(Vector2(_side, 0), _now[2]))
	if _move != null: _try(delta)

func _draw_row(delta: float) -> void:
	var cards := _screen._card_monsters
	var toward := _man.direction_to(_home)
	if _leaver >= 0: _gone += delta
	for q in cards.size():
		var i: int = cards[q]
		var on := q == _row_look
		_step_in[q] = move_toward(_step_in[q], 1.0 if on else 0.0, delta / 0.28)
		var s := smoothstep(0.0, 1.0, _step_in[q])
		var at: Vector2 = _row_at[q] + toward * s * 0.75
		var lift := sin(PI * _step_in[q]) * 0.22
		var tint := Color(0.3, 0.3, 0.38).lerp(Color.WHITE, s)
		var right := q < cards.size() / 2.0
		if q == _leaver:
			var g := maxf(_gone - 0.3, 0.0) * 0.8
			at -= toward * g * 3.4 + CameraConfig.turn_ground(Vector2(-1.0 if right else 1.0, 0), _row_turn) * g * 1.0 * -1.0
			tint = Color.WHITE.lerp(Color(0.05, 0.05, 0.08), clampf(g / 1.0, 0.0, 1.0)); lift = absf(sin(g * 9.0)) * 0.12
			if _gone > 0.35: right = not right
		_squad._views[i].visible = true; (_squad._views[i].get_node("Halo") as Node3D).visible = false; (_squad._views[i].get_node("Ring") as Node3D).visible = false
		_squad._place_view(i, at)
		_squad._animate(i, _squad.monsters[i], -toward * 3.4 * delta if q == _leaver and _gone > 0.35 else Vector2.ZERO, delta)
		_squad._view_sprites[i].position.y += lift
		_squad._view_sprites[i].modulate = tint
		_squad._view_sprites[i].flip_h = right != _squad._faces_right(i)
		if _squad._bones_of(i) != null: _squad._bones[i].follow(_squad._shadow_look(i))

func _try(delta: float) -> void:
	_clock += delta
	var body := _fig._body()
	if _clock >= 0.0 and not _acted:
		_acted = true
		var role: String = _squad.bones_config.role_of(_move)
		body.pace = 1.0; body.play(_fig._clip(role), 0.1)
	if _clock >= FIRE and not _drawn:
		_drawn = true
		_scene.trial_drawn.emit(_move, _home, _a, _b, PackedVector2Array())
	if _clock >= FIRE + 0.1 and not _flashed:
		_flashed = true
		if _move.damage > 0.0: _hit = Array(_caught(_a, _b)); _shake = 1.0 if not _hit.is_empty() else 0.3
	_scene.crowd_flashed.emit(PackedInt32Array(_hit) if _flashed and _clock < FIRE + 0.2 else PackedInt32Array())
	var at := _home; var lift := 0.0
	if _land.distance_to(_home) > 0.3:
		if _clock >= 0.1 and _clock < 1.3:
			var s := clampf((_clock - 0.1) / (FIRE + 0.02), 0.0, 1.0); at = _home.lerp(_land, s * s)
			if _move.effect != TechniqueData.Effect.DASH: lift = sin(PI * s) * 0.8
		elif _clock >= 1.3 and _clock < 1.7:
			var s2 := (_clock - 1.3) / 0.4; at = _land.lerp(_home, s2); lift = sin(PI * s2) * 0.6
	_fig._at = at; _fig.global_position = TerrainData.ground(_scene.terrain, at, lift)
	if _clock > LOOP: _clock = 0.0; _acted = false; _drawn = false; _flashed = false; _hit = []
