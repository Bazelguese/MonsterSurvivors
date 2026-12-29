extends "res://scripts/ui/choice_tour.gd"
# Bozza usa e getta: le carte del level-up girate dove si sta giocando. Non e' codice del gioco.
const LENS := 36.0
var _rig: CameraRig
var _squad: Squad
var _tamer: Tamer
var _filter: Node
var _horde: Node
var _on := false
var _to := []      # [guarda, inclinazione, giro, distanza]
var _now := []
var _vel := []
var _who := -1     # mostro, -2 domatore, -3 tutti
var _dark := 0.0
var _base := 0.0
var _speed := 9.0
var _cheer := -1.0
var _bars := Control.new()
var _plate := Control.new()
var _name := ""
var _info := ""
var _in := 0.0
var _swap := 1.0
var _tones: EnamelTones
var _solids := PackedVector3Array()
var _flash := 0.0
var _cut_at := Vector2.ZERO
var _cut_way := Vector2.ZERO
var _cut_wide := 1.0
var _cut := 0.0
var _pair := []
var _side := 0.0
var _t := 0.0
var _run_at := Vector2.ZERO

func _enter_tree() -> void:
	super()
	var draw: ZonesDraw = $Main/ZonesDraw
	draw.code = _opt("code", "ABCDEF"); draw.with_obstacles = false; draw.with_quarter = false; draw.with_storm = false
	process_priority = 500

func _run() -> void:
	OS.add_logger(_errors)
	RenderingServer.render_loop_enabled = false
	seed(int(_opt("seed", "7")))
	_rig = $Main/CameraRig; _squad = $Main/Squad; _tamer = $Main/Tamer; _filter = $Main/Hd2dFilter; _horde = $Main/Horde
	($Main/Moor).solids_built.connect(func(s): _solids = s)
	await _wait(0.6)
	for key: Key in [KEY_X, KEY_1, KEY_4, KEY_6, KEY_8, KEY_ENTER, KEY_ENTER, KEY_ENTER] as Array[Key]:
		await _key(key); await _wait(0.1)
	await _wait(1.0)
	var war: ZonesWar = $Main/ZonesWar
	var place: StrongholdData = war.config.strongholds[int(_opt("place", "0"))]
	var side: Vector2 = place.center.direction_to(war.config.middle)
	await _stand(place.center + side * place.radius * float(_opt("deep", "0.55")))
	# vita piena: qui si guarda e basta
	for told: Signal in [_horde.tamer_hit]:
		for link: Dictionary in told.get_connections(): told.disconnect(link["callable"])
	await _wait(float(_opt("fight", "5")))
	_dress()
	print("TAGLIO inizio ", Engine.get_process_frames())
	print("LUOGO ", place.display_name, " vivi ", _horde._count)
	if not OS.get_cmdline_user_args().has("--roll"): await _shoot("a_prima")
	var film: bool = OS.get_cmdline_user_args().has("--roll")
	if film:
		RenderingServer.render_loop_enabled = true
		await _wait(1.8)
	for turn: int in int(_opt("levels", "2")):
		await _key(KEY_L)
		await _until(func() -> bool: return not _cards.shown_cards().is_empty())
		print("TAGLIO carte ", Engine.get_process_frames(), " ", turn)
		for k: int in _cards.shown_cards().size():
			await _wait(1.9 if film and k == 0 else 1.5)
			print("CARTA ", k, " ", _name, " ", _info, " who ", _who, " turno ", _to)
			if not film: await _shoot("c%d_%d" % [turn, k])
			if k < _cards.shown_cards().size() - 1: await _key(KEY_S)
		if film and turn == 0:
			await _key(KEY_W); await _wait(1.3)
		await _take()
		print("TAGLIO presa ", Engine.get_process_frames())
		await _wait(0.5); await _close_all()
		await _wait(1.6)
	print("TAGLIO fine ", Engine.get_process_frames(), " errori ", _errors.count, " ", _errors.told_all())
	get_tree().quit()

func _opt(n: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n): return a.get_slice("=", 1)
	return d

# --- la schermata: via il velo e la scheggia; lastre a destra, bande nere, nome in basso
func _dress() -> void:
	var screen: Control = _cards._screen
	screen.get_child(screen.get_children().find(_cards._hero) - 1).visible = false
	_cards._hero.modulate.a = 0.0
	_cards._head.modulate.a = 0.0
	for c: Control in [_plate, _bars]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen.add_child(c); screen.move_child(c, 0)
	_bars.draw.connect(_draw_bars); _plate.draw.connect(_draw_plate)
	_cards._list.pointed.connect(_point)

func _draw_bars() -> void:
	var e := 1.0 - pow(1.0 - _in, 3.0)
	var h := 92.0 * e
	_bars.draw_colored_polygon(PackedVector2Array([Vector2(-10,-10),Vector2(1930,-10),Vector2(1930,h+8),Vector2(1010,h-10),Vector2(-10,h+2)]), Color(0.02,0.018,0.03))
	_bars.draw_colored_polygon(PackedVector2Array([Vector2(-10,1090),Vector2(1930,1090),Vector2(1930,1080-h*0.95),Vector2(860,1080-h*1.12),Vector2(-10,1080-h)]), Color(0.02,0.018,0.03))
	if _flash > 0.0 and _tones != null:
		_bars.draw_rect(Rect2(0,0,1920,1080), Color(_tones.tones[3], 0.22 * _flash))

func _draw_plate() -> void:
	var e := 1.0 - pow(1.0 - clampf(_in * 1.6 - 0.6, 0.0, 1.0), 3.0)
	if e <= 0.0: return
	_plate.modulate.a = e
	Enamel.write(_plate, Vector2(54, 74), "Livello %d" % _cards._level, 84, Enamel.CONFIG.paper)
	if not _cards._list.slabs().is_empty(): Enamel.write(_plate, Vector2(1866, 1052), "4  %s" % (LevelUpScreen.REROLL_TEXT % _cards._rerolls_left), 30, ChoiceSlab.DIM, 1.0)
	var s := 1.0 - pow(1.0 - _swap, 3.0)
	var x := 54.0 - 60.0 * (1.0 - s)
	Enamel.write(_plate, Vector2(x, 1006), _name, 104, Color(Enamel.CONFIG.paper, s))
	Enamel.write(_plate, Vector2(x + 6, 1052), _info, 32, Color(Enamel.CONFIG.charge.tones[3], s))

# --- la ripresa
func _point(index: int) -> void:
	var slab: ChoiceSlab = _cards._list.slabs()[index]
	var who: PackedStringArray = LevelUpScreen._who_of(slab.facts)
	_name = who[0]; _info = who[1]; _swap = 0.0
	_tones = _cards._tones_of(slab.facts)[0]
	var card: CardData = ($Main/ProgressionSystem)._offer[index]
	_who = -3
	if slab.sprite != null and card.monster >= 0: _who = card.monster
	elif slab.sprite != null:
		for i in _squad.monsters.size():
			if _squad.monsters[i].display_name == who[0]: _who = i
	elif slab.facts.emblem.size() == 1: _who = -2
	_pair = []
	if _who == -3:
		for color: Color in slab.facts.emblem:
			for i in 4:
				if _squad.monsters[i].primary_type.color.is_equal_approx(color): _pair.append(i); break
	_side = [-9.0, 9.0, -4.0][index % 3]
	if _pair.size() == 2:
		if _squad._world_positions[_pair[1]].distance_to(_tamer_at()) < _squad._world_positions[_pair[0]].distance_to(_tamer_at()): _pair.reverse()
		var goal: Vector2 = _squad._world_positions[_pair[0]] + _right() * 1.55
		_run_at = goal + goal.direction_to(_squad._world_positions[_pair[1]]) * minf(goal.distance_to(_squad._world_positions[_pair[1]]), 4.5)
	if not _on: _open()
	_to = _shot(_who)
	var sb := _subject(_who)
	var wy := Basis(Vector3.UP, deg_to_rad(_to[2]))
	_cut_at = Vector2(sb[0].x, sb[0].z); _cut_way = Vector2(wy.z.x, wy.z.z) * _to[3] * 1.1; _cut_wide = sb[1] * 1.0 + 0.8; _cut = 0.0
	_tamer.on_watching(_subject(_who)[0] if _who >= 0 else _eye(_to), Vector2.ZERO)

func _open() -> void:
	_on = true; _in = 0.0
	_solids = ($Main/EvolutionScene)._solids
	for i in _horde._count:
		if _horde._flash_left[i] > 0.0: _horde._flash_left[i] = 0.0; _horde._write_look(i)
	_cards._list.position.y = -62.0
	var cam := _rig as Camera3D
	_base = cam.rotation_degrees.y
	var mid := TerrainData.ground(_rig.terrain, _tamer_at(), 1.0)
	var d := cam.global_position.distance_to(mid)
	_now = [cam.global_position - cam.global_basis.z * d, -cam.rotation_degrees.x, _base, d, cam.fov]
	_vel = [Vector3.ZERO, 0.0, 0.0, 0.0, 0.0]
	_curtain(true)

func _curtain(on: bool) -> void:
	($Main/HudCurtain).on_menu_shown_changed(on)
	for n in ["ZonesTrickView", "ZonesPrizeView", "ZonesErrandView"]:
		if $Main.has_node(n): $Main.get_node(n).visible = not on
	for i in 4:
		_squad._views[i].visible = true
		(_squad._views[i].get_node("Halo") as Node3D).visible = not on
		(_squad._views[i].get_node("Ring") as Node3D).visible = not on and _squad.monsters[i].secondary_type != null
	_horde._material.set_shader_parameter(&"icons_off", 1.0 if on else 0.0)
	for n in ["MonsterBars","TargetMarks","AttackEffects","VolumeEffects","Projectiles","HitEffects","Pickups","LinkView","EliteReturn","BrambleView","BarrierView","Summons"]:
		if $Main.has_node(n): $Main.get_node(n).on_staged_changed(on)

func _tamer_at() -> Vector2: return Vector2(_tamer.global_position.x, _tamer.global_position.z)

# [meta' del corpo, larghezza, altezza]
func _subject(who: int) -> Array:
	if who == -2: return [_tamer.global_position + Vector3.UP * 0.95, 1.1, 1.9]
	if who == -3 and _pair.size() == 2:
		var at: Vector2 = _squad._world_positions[_pair[0]] + _right() * 0.78
		return [TerrainData.ground(_rig.terrain, at, 0.62), 3.0, 1.6]
	if who == -3:
		var c := _tamer_at(); for p in _squad._world_positions.slice(0, 4): c += p
		return [TerrainData.ground(_rig.terrain, c / 5.0, 0.7), 6.0, 3.6]
	var m := _squad.monsters[who]; var st: int = _squad._stage[who]
	var size := EvolutionCast.figure_size(m.rig_at(st), m.stages[st].sprite_size)
	return [TerrainData.ground(_rig.terrain, _squad._world_positions[who], size.y * 0.5), size.x, size.y]

func _shot(who: int) -> Array:
	var s := _subject(who)
	var half := tan(deg_to_rad(LENS * 0.5))
	var share := 0.52 if who != -3 else 0.42
	var wide := 0.40
	var d: float = maxf(s[2] / (2.0 * half * share), s[1] / (2.0 * half * wide * 16.0 / 9.0))
	d = maxf(d, 3.3)
	var tilt := float(_opt("tilt", "6")) + absf(_side) * 0.3 if who != -3 else 11.0
	var best := 0.0; var least := INF
	var around := SightLine.around(Vector2(s[0].x, s[0].z), d, _solids, _rig.terrain, _rig.map_shape)
	for n in 13:
		var t := 11.0 * ceili(n * 0.5) * (1.0 if n % 2 == 0 else -1.0)
		var way := Basis(Vector3.UP, deg_to_rad(_base + _side + t))
		var eye: Vector3 = s[0] + way * CameraConfig.eye_offset_for(tilt, d)
		var h := absf(t) * 0.012 + SightLine.hidden(eye, s[0], _rig.terrain, _rig.map_shape, around)
		if who != -3: h += _people(who, s, way, d)
		elif _pair.size() == 2: h += _people(who, s, way, d)
		if h < least - 0.001: least = h; best = t
	var turn := _base + _side + best
	var way := Basis(Vector3.UP, deg_to_rad(turn))
	# il soggetto a sinistra (0,27 dello schermo), i piedi sopra il nome
	var w := 2.0 * d * half * 16.0 / 9.0
	var look: Vector3 = s[0] + way.x * w * (0.5 - (0.245 if who != -3 else 0.235)) - Vector3.UP * (d * half * 2.0) * 0.045
	return [look, tilt, turn, d, LENS]

func _people(who: int, s: Array, way: Basis, d: float) -> float:
	var toward := Vector2(way.z.x, way.z.z); var at := Vector2(s[0].x, s[0].z); var sum := 0.0
	var ps: Array = []
	if who != -2: ps.append(_tamer_at())
	for i in 4: if i != who and not i in _pair: ps.append(_squad._world_positions[i])
	for p: Vector2 in ps:
		var off := p - at; var ahead := off.dot(toward)
		if ahead < 0.15 or ahead > d: continue
		var beside := absf(off.cross(toward))
		if beside < s[1] * 0.5 + 0.6: sum += 1.2
		elif ahead > d * 0.45: sum += 0.5
	return sum

func _take() -> void:
	# presa: esulta, un lampo del suo colore, poi si torna a giocare
	var time := $Main/TimeSystem
	time.on_staged_changed(true)
	_flash = 1.0
	if _who >= 0 and _squad._bones_of(_who) != null: _squad._bones[_who].cheer(); _cheer = 0.0
	elif _pair.size() == 2:
		for i in _pair: _squad._bones[i].cheer()
		_cheer = 0.0
	elif _who == -2: _tamer._model.act(&"order", 1.0)
	await _key(KEY_ENTER)
	_cards._screen.visible = true
	await _wait(0.5)
	_on = false
	_rig.on_released(_base, false)
	_filter.on_shot_framed(PackedVector2Array(), 0.0); _filter.on_darkened(0.0, 0.0); _horde.on_stage_framed(PackedVector2Array(), 0.0)
	_tamer.on_watching(Vector3.INF, Vector2.ZERO)
	_curtain(false); _cheer = -1.0
	await _wait(0.25)
	time.on_staged_changed(false)
	_cards._screen.visible = false

func _process(delta: float) -> void:
	_flash = maxf(_flash - delta / 0.4, 0.0)
	_in = move_toward(_in, 1.0 if _on else 0.0, delta / (0.45 if _on else 0.25))
	_swap = minf(_swap + delta / 0.25, 1.0)
	_bars.queue_redraw(); _plate.queue_redraw()
	if not _on: return
	# molla smorzata: parte svelta e arriva morbida
	for k in 5:
		var gap = _to[k] - _now[k]
		var a = gap * _speed * _speed - _vel[k] * 2.0 * _speed
		_vel[k] += a * delta; _now[k] += _vel[k] * delta
	_dark = move_toward(_dark, float(_opt("dark", "0.7")), delta / 0.4)
	_t += delta
	_rig.on_directed(_now[0], _now[1] + sin(_t * 0.7) * 0.5, _now[2] + sin(_t * 0.55) * 1.6, _now[3], _now[4])
	_cut = move_toward(_cut, 1.0, delta / 0.2)
	($Main/Moor).on_grass_parted(_cut_at, _cut_way, _cut_wide, _cut)
	var s := _subject(_who)
	var at := PackedVector2Array([Vector2(s[0].x, s[0].z)])
	_filter.on_shot_framed(at, maxf(s[1], s[2]) * 0.55); _filter.on_darkened(_dark, 0.0)
	_horde.on_stage_framed(at, maxf(s[1], s[2]) * 0.6)
	_horde._material.set_shader_parameter(&"icon_radius", -1.0)
	if _tones != null:
		var c: Color = _tones.tones[2]; var g := float(_opt("glow", "0.3")) * (1.0 + _flash)
		var spots := PackedVector3Array(); var glows := PackedVector3Array()
		for i in 8:
			spots.append(Vector3(s[0].x, s[0].z, 7.0 if i == 0 else 0.0)); glows.append(Vector3(c.r, c.g, c.b) * (g if i == 0 else 0.0))
		_horde.on_effect_lights_changed(spots, glows)
	if _cheer >= 0.0: _cheer += delta
	for i in 4:
		if _squad._is_down(i): continue
		if _squad._underground[i] == 1: _squad._set_underground(i, false, _squad._world_positions[i], true)
		_squad._view_sprites[i].modulate = Color.WHITE if i == _who or _who == -3 and (_pair.is_empty() or i in _pair) else Color(0.5, 0.5, 0.58)
		var eye2 := Vector2(sin(deg_to_rad(_to[2])), cos(deg_to_rad(_to[2])))
		_squad._views[i].visible = i == _who or i in _pair and _who == -3 or (_squad._world_positions[i] - at[0]).dot(eye2) < 0.35
		if i == _who: _squad._view_sprites[i].flip_h = not _squad._faces_right(i)
		var step := Vector2.ZERO
		if _pair.size() == 2 and i == _pair[1] and _who == -3:
			var goal: Vector2 = _squad._world_positions[_pair[0]] + _right() * 1.55
			var next := _run_at.move_toward(goal, delta * maxf(3.0, _run_at.distance_to(goal) * 7.0))
			step = next - _run_at; _run_at = next
			_squad._place_view(i, _run_at)
			_squad._view_sprites[i].flip_h = _squad._faces_right(i)
			if step.length() > 0.004 and step.dot(_right()) > 0.0: _squad._view_sprites[i].flip_h = not _squad._faces_right(i)
		else: _squad._place_view(i, _squad._world_positions[i])
		if i == _pair_first(): _squad._view_sprites[i].flip_h = not _squad._faces_right(i)
		_squad._animate(i, _squad.monsters[i], step, delta)
		if (i == _who or _who == -3 and i in _pair) and _cheer >= 0.0:
			var hop := _cheer / 0.38
			if hop < 2.0: _squad._view_sprites[i].position += _squad._view_sprites[i].basis.y.normalized() * absf(sin(PI * hop)) * 0.13 * _squad._sprite_size(i) / _squad.monsters[i].radius
		if _squad._bones_of(i) != null: _squad._bones[i].follow(_squad._shadow_look(i))

func _eye(v: Array) -> Vector3: return v[0] + Basis(Vector3.UP, deg_to_rad(v[2])) * CameraConfig.eye_offset_for(v[1], v[3])

func _right() -> Vector2: return CameraConfig.turn_ground(Vector2.RIGHT, _to[2] if not _to.is_empty() else _base)
func _pair_first() -> int: return _pair[0] if _who == -3 and _pair.size() == 2 else -1
