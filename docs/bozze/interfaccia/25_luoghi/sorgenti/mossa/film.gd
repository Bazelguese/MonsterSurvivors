extends "res://scripts/ui/choice_tour.gd"
# Bozza usa e getta: la mossa da imparare girata dove si gioca. Il mostro la mossa la fa.
const LENS := 38.0
var _squad: Squad; var _horde: Horde; var _tamer: Tamer; var _scene: CardScene; var _ghost: AttackEffects
var _board: HudPiece
var _i := -1
var _data: MonsterData
var _move: TechniqueData
var _on := false
var _side := 1.0
var _home := Vector2.ZERO
var _way := Vector2.RIGHT
var _a := Vector2.ZERO; var _b := Vector2.ZERO; var _land := Vector2.ZERO
var _clock := -1.0        # da quando prova la mossa
var _hit := []
var _to := []; var _now := []; var _vel := []
var _base := 0.0; var _dark := 0.0; var _t := 0.0; var _shake := 0.0
var _cfg: CardSceneConfig
var _boxes := {}
var _last := false
var _acted := false; var _drawn := false; var _flashed := false; var _back := false; var _dimmed := false
const FIRE := 0.26
const LOOP := 2.7

func _enter_tree() -> void:
	super()
	var draw: ZonesDraw = $Main/ZonesDraw
	draw.code = _opt("code", "LUNAAA"); draw.with_obstacles = false; draw.with_quarter = false; draw.with_storm = false
	process_priority = 500

func _opt(n: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n): return a.get_slice("=", 1)
	return d

func _run() -> void:
	OS.add_logger(_errors)
	RenderingServer.render_loop_enabled = false
	seed(int(_opt("seed", "5")))
	_squad = $Main/Squad; _tamer = $Main/Tamer; _horde = $Main/Horde; _scene = $Main/CardScene; _ghost = $Main/AimGhost
	_cfg = _scene.config.duplicate(); _cfg.mates_tint = Color(0.45, 0.45, 0.53)
	_scene.plays = false
	await _wait(0.6)
	for key: Key in [KEY_X, KEY_1, KEY_2, KEY_3, KEY_4, KEY_ENTER, KEY_ENTER, KEY_ENTER] as Array[Key]:
		await _key(key); await _wait(0.1)
	await _wait(1.0)
	for i in _squad.monsters.size(): print("MOSTRO ", i, " ", _squad.monsters[i].display_name, " ", _squad.monsters[i].resource_path, " HA ", (($Main/MovesSystem)._moves[i] as Array).map(func(m): return m.display_name), " liberi ", ($Main/MovesSystem)._free_slots(i))
	var war: ZonesWar = $Main/ZonesWar
	var place: StrongholdData = war.config.strongholds[int(_opt("place", "0"))]
	await _stand(place.center + place.center.direction_to(war.config.middle) * place.radius * float(_opt("deep", "0.55")))
	for link: Dictionary in _horde.tamer_hit.get_connections(): _horde.tamer_hit.disconnect(link["callable"])
	await _wait(float(_opt("fight", "8")))
	_dress()
	var film := OS.get_cmdline_user_args().has("--roll")
	print("TAGLIO inizio ", Engine.get_process_frames(), " ", place.display_name)
	if film: RenderingServer.render_loop_enabled = true; await _wait(1.6)
	for job in _opt("jobs", "furetto_mascherato:fire/flame_lance:learn").split(","):
		await _play(job, film)
	if film: await _wait(1.2)
	print("TAGLIO fine ", Engine.get_process_frames(), " errori ", _errors.count, " ", _errors.told_all())
	get_tree().quit()

func _find(name_: String) -> int:
	for i in _squad.monsters.size():
		if _squad.monsters[i].resource_path.get_file().get_basename() == name_: return i
	return 0

func _play(job: String, film: bool) -> void:
	var p := job.split(":")
	var i := _find(p[0]); var moves: MovesSystem = $Main/MovesSystem
	var move: TechniqueData = load("res://data/moves/%s.tres" % p[1])
	if p[2] != "learn":
		for n in p[3].split("+"):
			var m: TechniqueData = load("res://data/moves/%s.tres" % n)
			if moves._free_slots(i) > 0: moves._teach(i, m)
		await _wait(0.2)
	moves._pending = [[i, move, false]]
	var name_: String = p[0]
	await _key(KEY_L)
	await _until(func() -> bool: return _learn.shown_page() != "")
	print("TAGLIO mossa ", Engine.get_process_frames(), " ", p[1])
	if film: await _wait(5.2 if p[2] == "learn" else 3.6)
	else: await _stills(name_ + "_1")
	if p[2] == "learn":
		_board.flash = 1.0; await _key(KEY_1)
	else:
		await _key(KEY_2); await _wait(0.05)
		_open_replace()
		for k in int(p[4]):
			if film: await _wait(2.9)
			else: await _stills("%s_2_%d" % [name_, k])
			_look(k + 1)
		if film: await _wait(2.9)
		else: await _stills("%s_2_%d" % [name_, int(p[4])])
		_board.tones = _learn._move_tones(_learn._move); _board.flash = 1.0
		await _key([KEY_1, KEY_2, KEY_3, KEY_4][_board.look])
	await _wait(0.45)
	_close()
	_scene.plays = true
	_scene.on_level_up_changed(true)
	_cards._screen.modulate.a = 1.0
	_cards._list.pointed.emit(_cards._list.cursor())
	await _wait(2.0 if film else 0.8)
	if not film: await _shoot(name_ + "_3")
	await _key(KEY_ENTER)
	await _wait(0.4)
	await _close_all()
	await _until(func() -> bool: return not _scene.is_filming())
	await _wait(1.6)
	_scene.plays = false

func _stills(n: String) -> void:
	await _until(func() -> bool: return _clock >= 0.0)
	for k in 4:
		await _until(func() -> bool: return _clock >= [0.2, 0.42, 0.75, 1.2][k])
		RenderingServer.render_loop_enabled = true
		for q in 2: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [_shots, n, k])
		RenderingServer.render_loop_enabled = false

func _dress() -> void:
	var numbers: AttackEffectsConfig = _ghost.config.duplicate()
	numbers.ghost_visibility = 1.0; numbers.ghost_pause_seconds = 60.0; numbers.ghost_max_seconds = 30.0
	($Main/GhostVolumes).on_sim_speed_changed(float(_opt("slow", "0.55"))); _ghost.config = numbers; _ghost.volume_strength_changed.emit(1.0)
	var screen: Control = _learn._screen
	for c in screen.get_children(): c.modulate.a = 0.0
	_board = load(get_script().resource_path.get_base_dir() + "/board.gd").new()
	var layer := CanvasLayer.new(); layer.layer = 121; add_child(layer); layer.add_child(_board)
	($Main/MovesSystem as MovesSystem).move_offered.connect(_offer)

func _offer(monster: int, data: MonsterData, _stage: int, move: TechniqueData, _m: Array[TechniqueData], _s: PackedByteArray, free: int, _l: int) -> void:
	_i = monster; _data = data
	_board.page = 1; _board.who = "%s può imparare" % data.name_at(_squad._stage[monster]); _board.left = _learn._left_text
	_board.facts = _learn._facts; _board.tones = _learn._move_tones(move)
	_board.owned = []
	for o: LearnBoard.Owned in _learn._owned(): _board.owned.append([o.name, "  ·  ".join(o.numbers), o.tones, o.is_signature])
	_board.places = free; _board.can = _learn.shown_choices(); _board.look = 0 if free > 0 else 1
	_board.version += 1; _board.shown = true
	_open()
	_show(move, 1.0)

func _open_replace() -> void:
	_board.page = 2; _board.who = "Quale mossa lascia il posto a %s?" % _learn._move.display_name
	_board.left = "Esc  indietro"
	_look(0)

func _look(k: int) -> void:
	_board.look = k; _board.old = _learn._slot_facts(k)
	var new: Array = _learn._numbers(_learn._move); var was: Array = _learn._numbers(_learn._moves[k])
	_board.compare = []
	for r in new:
		var w := "—"
		for q in was: if q[0] == r[0]: w = q[1]
		_board.compare.append([r[0], w, r[1]])
	_board.version += 1
	_show(_learn._moves[k], -_side)

func _open() -> void:
	_boxes = _scene._boxes
	var cam: Camera3D = $Main/CameraRig
	_base = cam.rotation_degrees.y
	var mid := TerrainData.ground(_scene.terrain, _squad._world_positions[_i], 0.7)
	var d := cam.global_position.distance_to(mid)
	_now = [cam.global_position - cam.global_basis.z * d, -cam.rotation_degrees.x, _base, d, cam.fov]
	_vel = [Vector3.ZERO, 0.0, 0.0, 0.0, 0.0]
	_scene.staged_changed.emit(true); _scene.framing_changed.emit(true)
	($Main/HudCurtain).on_menu_shown_changed(true)
	_on = true; _dark = 0.0; _cards._screen.modulate.a = 0.0
	var card := CardData.new(); card.kind = CardData.Kind.TECHNIQUE; card.monster = _i
	_squad.on_cast_wanted(card, _base, _cfg)
	_home = _squad._cards._cast.at

# La mossa guardata: si sceglie da che parte lanciarla (dove ci sono più nemici e niente in mezzo) e la telecamera ci va.
func _show(move: TechniqueData, side: float) -> void:
	_ghost.on_aim_technique_changed(null, Vector2.ZERO, Vector2.ZERO)
	_side = side
	_move = move.fitted_to(_data, _squad._stage[_i])
	var stays := _move.helps_ally() or _move.shape == TechniqueData.Shape.NO_AIM
	var circle := _move.shape == TechniqueData.Shape.CIRCLE or stays
	var reach := 0.0 if stays else minf(_move.attack_range, 6.5)
	if circle and not stays: reach = minf(maxf(_move.attack_range, 2.5), 5.0)
	var best := 0.0; var most := -INF; var far_at := reach
	var solids := SightLine.around(_home, 10.0, PackedVector3Array(), _scene.terrain, _scene.map_shape)
	var mid := TerrainData.ground(_scene.terrain, _home, 0.6)
	var boxes: Array[Transform3D] = []
	for from in _boxes: boxes.append_array(SightLine.near_boxes(mid, 10.0, _boxes[from]))
	var reaches := [reach] if not circle or stays else [2.6, 3.4, 4.2, 5.0, 5.8]
	for n in 31:
		var off := 12.0 * ceili(n * 0.5) * (1.0 if n % 2 == 0 else -1.0)
		var turn: float = _now[2] + off
		for r: float in reaches:
			if r > maxf(_move.attack_range, 2.7): continue
			var pts := _points(turn, r, circle)
			var score := minf(_caught(pts[0], pts[1]).size(), 8) * 0.42 - absf(off) * 0.005
			if score < most: continue
			var eye := _eye(_view(turn, r, circle))
			var toward := (Vector2(eye.x, eye.z) - _home).normalized()
			for e in _horde._count:
				var o: Vector2 = _horde._pos[e] - _home
				if o.length() < 2.5 and o.dot(toward) > 0.1 and absf(o.cross(toward)) < 0.9: score -= 0.35
			score -= SightLine.hidden(eye, mid, _scene.terrain, _scene.map_shape, solids) * 1.5
			var far := TerrainData.ground(_scene.terrain, _home + _home.direction_to(pts[1]) * minf(r, 5.5) if not stays else _home, 0.4)
			var seen := PackedVector3Array([mid, mid + Vector3.UP * 0.6, mid - Vector3.UP * 0.4])
			for q in 4: seen.append(mid.lerp(far, 0.25 * (q + 1)))
			score -= SightLine.boxed(eye, seen, boxes) * 0.9 + (0.0 if stays else SightLine.boxed(mid, PackedVector3Array([far, far - Vector3.UP * 0.2]), boxes) * 1.2)
			if score > most: most = score; best = turn; far_at = r
	reach = far_at
	_to = _view(best, reach, circle)
	var p := _points(best, reach, circle)
	_a = p[0]; _b = p[1]
	_way = CameraConfig.turn_ground(Vector2(_side, 0), best)
	_land = LaunchForecast.home_after(_move, _home, _a, _b)
	print("PROVA ", move.display_name, " forma ", _move.shape, " effetto ", _move.effect, " raggio ", _move.radius, " gittata ", _move.attack_range, " presi ", _caught(_a, _b).size(), " giro ", best - _base, " voto ", most)
	_squad.on_cast_seen(best, _cfg.mates_tint)
	_scene.shot_framed.emit(PackedVector2Array([_home]), 0.6)
	_horde._material.set_shader_parameter(&"front_gap", 0.25); _horde._material.set_shader_parameter(&"clear_radius", 0.75)
	($Main/Hd2dFilter).on_shot_framed(PackedVector2Array([_home, _home.lerp(_a if circle else _b, 0.8)]), 2.2)
	var w := Basis(Vector3.UP, deg_to_rad(best))
	_scene.grass_parted.emit(_home, Vector2(w.z.x, w.z.z) * _to[3] * 1.1, 2.4, 1.0)
	_tamer.on_watching(TerrainData.ground(_scene.terrain, _home, 0.6), _aside(best))
	_clock = -0.55 if _board.page == 1 else -0.3
	_acted = false; _drawn = false; _flashed = false; _back = false; _dimmed = false

func _aside(turn: float) -> Vector2:
	var back := CameraConfig.turn_ground(Vector2(-_side * 1.7, -0.4), turn)
	return _home + back - Vector2(_tamer.global_position.x, _tamer.global_position.z)

func _points(turn: float, reach: float, circle: bool) -> PackedVector2Array:
	var angle := deg_to_rad(float(_opt("angle", "34")))
	var way := CameraConfig.turn_ground(Vector2(_side * cos(angle), -sin(angle)), turn)
	var far := _home + way * reach
	if circle: return PackedVector2Array([far, far])
	return PackedVector2Array([_home, _home + way * _move.attack_range])

# [guarda, inclinazione, giro, distanza, lente]
func _view(turn: float, reach: float, circle: bool) -> Array:
	var wide := clampf(reach + (_move.radius if circle else 0.6), 2.4, 7.5)
	var d := lerpf(4.6, 8.4, (wide - 2.4) / 5.1)
	var tilt := lerpf(11.0, 19.0, (wide - 2.4) / 5.1)
	var way := Basis(Vector3.UP, deg_to_rad(turn))
	var half := tan(deg_to_rad(LENS * 0.5))
	var w := 2.0 * d * half * 16.0 / 9.0
	var side_x := lerpf(0.30, 0.21, (wide - 2.4) / 5.1)
	if reach < 0.1: side_x = 0.42
	var look := TerrainData.ground(_scene.terrain, _home, 0.55) + way.x * w * (0.5 - side_x) * _side - Vector3.UP * d * half * 2.0 * 0.075
	return [look, tilt, turn, d, LENS]

func _eye(v: Array) -> Vector3: return v[0] + Basis(Vector3.UP, deg_to_rad(v[2])) * CameraConfig.eye_offset_for(v[1], v[3])

func _caught(a: Vector2, b: Vector2) -> PackedInt32Array:
	var out := PackedInt32Array()
	for k in _horde._count:
		var p: Vector2 = _horde._pos[k]
		var hit := false
		if _move.shape == TechniqueData.Shape.CIRCLE or _move.shape == TechniqueData.Shape.NO_AIM: hit = p.distance_to(a) <= _move.radius
		elif _move.shape == TechniqueData.Shape.CONE: hit = p.distance_to(a) <= _move.attack_range and absf((b - a).angle_to(p - a)) <= deg_to_rad(_move.angle_degrees * 0.5)
		else: hit = Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) <= maxf(_move.width, 0.6) * 0.5 + 0.35
		if hit: out.append(k)
	return out

func _close() -> void:
	_on = false; _board.shown = false
	_ghost.on_aim_technique_changed(null, Vector2.ZERO, Vector2.ZERO)
	_dim_hits()
	_scene.shot_framed.emit(PackedVector2Array(), 0.0); _scene.darkened.emit(0.0, 0.0)
	_scene.grass_parted.emit(Vector2.ZERO, Vector2.ZERO, 0.0, 0.0); _tamer.on_watching(Vector3.INF, Vector2.ZERO)
	_squad.on_cast_released(); _scene.framing_changed.emit(false)

func _dim_hits() -> void:
	for k: int in _hit:
		if k < _horde._count: _horde._flash_left[k] = 0.0; _horde._write_look(k)
	_hit = []

func _process(delta: float) -> void:
	if not _on: return
	_t += delta
	var speed := 5.2
	for k in 5:
		var gap = _to[k] - _now[k]
		_vel[k] += (gap * speed * speed - _vel[k] * 2.0 * speed) * delta; _now[k] += _vel[k] * delta
	_dark = move_toward(_dark, 0.62, delta / 0.4)
	_shake = maxf(_shake - delta / 0.3, 0.0)
	var shake := Vector3(sin(_t * 71.0), sin(_t * 83.0 + 1.0), 0.0) * 0.07 * _shake * _shake
	_scene.framed.emit(_now[0] + shake, _now[1] + sin(_t * 0.7) * 0.4, _now[2] + sin(_t * 0.5) * 1.3, _now[3] - 0.25 * _shake, _now[4])
	_scene.darkened.emit(_dark, 0.0)
	_dark = minf(_dark, 0.5)
	var c: Color = _learn._move_tones(_move).tones[2]
	var spots := PackedVector3Array(); var glows := PackedVector3Array(); spots.resize(8); glows.resize(8)
	spots[0] = Vector3(_home.x, _home.y, 7.0); glows[0] = Vector3(c.r, c.g, c.b) * 0.25
	var hot := clampf(1.0 - (_clock - FIRE) / 0.9, 0.0, 1.0) if _clock >= FIRE else 0.0
	var at2 := _a if _move.shape == TechniqueData.Shape.CIRCLE else _a.lerp(_b, 0.5)
	spots[1] = Vector3(at2.x, at2.y, 6.0); glows[1] = Vector3(c.r, c.g, c.b) * hot * 1.1
	_scene.lit.emit(spots, glows)
	_try(delta)

func _try(delta: float) -> void:
	_clock += delta
	var bones: FieldBones = _squad._bones_of(_i)
	if _clock >= 0.0 and not _acted:
		_acted = true
		bones.act(bones.config.role_of(_move), Vector3(FIRE, 0.45, 0.5))
	if _clock >= FIRE and not _drawn:
		_drawn = true
		_ghost.on_aim_technique_changed(null, Vector2.ZERO, Vector2.ZERO)
		_ghost.on_aim_technique_changed(_move, _a, _b)
	var late: float = {&"Boulder Toss": 0.45, &"Upheaval": 0.06}.get(StringName(_move.display_name), 0.1)
	if _clock >= FIRE + late and not _flashed:
		_flashed = true
		if _move.damage > 0.0:
			_hit = Array(_caught(_a, _b)); _shake = 1.0 if not _hit.is_empty() else 0.4
	# il lampo corre da chi è più vicino a chi è più lontano
	for k: int in _hit:
		if k >= _horde._count: continue
		var after: float = _clock - FIRE - late - (_horde._pos[k].distance_to(_a) if _move.shape != TechniqueData.Shape.CIRCLE else _horde._pos[k].distance_to(_a) * 0.8) * 0.055
		var lit := after >= 0.0 and after < 0.075
		if lit != (_horde._flash_left[k] > 0.0): _horde._flash_left[k] = 1.0 if lit else 0.0; _horde._write_look(k)
	# dove sta: se la mossa lo sposta va là, e poi torna con un balzo
	var at := _home; var lift := 0.0
	if _land.distance_to(_home) > 0.3:
		if _clock >= 0.1 and _clock < 1.35:
			var s := clampf((_clock - 0.1) / (FIRE + 0.02), 0.0, 1.0); at = _home.lerp(_land, s * s)
			if _move.effect != TechniqueData.Effect.DASH: lift = sin(PI * s) * 0.9
		elif _clock >= 1.35 and _clock < 1.75:
			if not _back: _back = true; bones.jump(0.4)
			var s2 := (_clock - 1.35) / 0.4; at = _land.lerp(_home, s2); lift = sin(PI * s2) * 0.7
	_squad._place_view(_i, at)
	_squad._view_sprites[_i].position.y += lift
	_squad._view_sprites[_i].flip_h = (_side > 0.0) != _squad._faces_right(_i)
	bones.follow(_squad._shadow_look(_i))
	if _clock > LOOP: _clock = 0.0; _acted = false; _drawn = false; _flashed = false; _back = false; _dimmed = false
