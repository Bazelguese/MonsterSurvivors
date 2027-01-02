extends "res://scripts/ui/choice_tour.gd"
# Bozza usa e getta: il cimelio scelto davanti all'altare (kind 0) e dal viandante (kind 1).
const LENS := 34.0
var _squad: Squad; var _horde: Horde; var _tamer: Tamer; var _scene: CardScene; var _altars: ZonesAltars; var _screen: ZonesRelicScreen
var _board: HudPiece
var _on := false
var _to := []; var _now := []; var _vel := []; var _speed := 3.6
var _t := 0.0; var _dark := 0.0; var _dark_to := 0.93; var _dawn := 0.0; var _dawn_to := 0.0; var _shake := 0.0
var _base := 0.0; var _turn := 0.0; var _home := Vector2.ZERO; var _man := Vector2.ZERO
var _kind := 0
var _relics: Array = []; var _models: Array = []; var _out_at := PackedFloat32Array(); var _sink := PackedFloat32Array()
var _spin := PackedFloat32Array(); var _look := 0; var _ring_turn := 0.0; var _ring_to := 0.0; var _taken := -1; var _take := 0.0; var _gone := false
var _tint := Color.WHITE; var _tint_to := Color.WHITE; var _glow := 0.0; var _glow_to := 0.7
var _wave: MeshInstance3D; var _wave_t := -1.0
var _seats := PackedVector2Array(); var _at := PackedVector2Array()
var _film := false; var _shot_number := 0
var _pick: RelicData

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
	_squad = $Main/Squad; _tamer = $Main/Tamer; _horde = $Main/Horde; _scene = $Main/CardScene; _altars = $Main/ZonesAltars; _screen = $Main/ZonesRelicScreen
	_scene.plays = false
	await _wait(0.6)
	await SquadKeys.play(self, START_KEYS)
	await _wait(1.2)
	_film = OS.get_cmdline_user_args().has("--roll")
	_kind = int(_opt("kind", "0"))
	var place := int(_opt("place", "0"))
	for link: Dictionary in _horde.tamer_hit.get_connections(): _horde.tamer_hit.disconnect(link["callable"])
	for one in _opt("relics", "comet,seed,bell").split(","): _relics.append(load("res://data/zones_spike/relic_%s.tres" % one))
	$Main/ZonesWar._free(place)
	($Main/ZonesGuard as ZonesGuard).guardian_settled.emit(place)
	await _until(func() -> bool: return not _altars.altars().is_empty() and _altars.altars()[0].state == ZonesAltars.State.WAITING)
	_home = _altars.altars()[0].at
	await _stand(_home + Vector2(1.5, 1.2))
	await _wait(float(_opt("fight", "3")))
	await _through_due()
	_dress()
	if _kind == 1:
		# Al posto dell'altare, il viandante.
		for stone in ($Main/ZonesAltarView as ZonesAltarView).stones(): stone.root.visible = false
		_trader = Sprite3D.new(); _trader.texture = load("res://art/moor/trader.png"); _trader.pixel_size = 2.3 / 256.0; add_child(_trader)
		var ink := ShaderMaterial.new(); ink.shader = Shader.new(); ink.set_shader_parameter(&"picture", _trader.texture)
		ink.shader.code = "shader_type spatial; render_mode unshaded, cull_disabled; uniform sampler2D picture : source_color, filter_nearest; void fragment(){ vec4 c = texture(picture, UV); if (c.a < 0.5) discard; float lamp = step(0.85, c.r) * step(0.75, c.g) * step(c.b, 0.85) * step(UV.x, 0.5) * step(UV.y, 0.42); ALBEDO = mix(c.rgb * vec3(0.13, 0.12, 0.17), c.rgb * 1.1, lamp); }"
		_trader.material_override = ink
	if _opt("scout", "") != "":
		_open(); _board.shown = false
		for q in 12:
			_turn = q * 30.0; _lay_out(); _aim(true); _vel = [Vector3.ZERO, 0.0, 0.0, 0.0, 0.0]; _now = _to.duplicate()
			await _wait(1.6 if q == 0 else 0.7); await _shoot("giro_%02d" % q)
		print("errori ", _errors.count, " ", _errors.told_all()); get_tree().quit(); return
	if _film:
		RenderingServer.render_loop_enabled = true
		RenderingServer.frame_post_draw.connect(func() -> void: get_viewport().get_texture().get_image().save_jpg(_opt("frames", "") + "/%05d.jpg" % _shot_number, 0.93); _shot_number += 1)
		await _wait(0.9)
	_open()
	await _play()
	print("errori ", _errors.count, " ", _errors.told_all())
	get_tree().quit()

func _sec(film: float, name_: String) -> void:
	if _film: await _wait(film)
	else: await _wait(minf(film, 1.5)); await _shoot(name_)

func _play() -> void:
	_aim(true)
	if not _film: await _wait(0.7); await _shoot("0_escono")
	await _wait(1.7 if _film else 0.9)
	_board.shown = true
	_page(0); await _sec(3.4, "1_a")
	_page(1); await _sec(3.0, "1_b")
	_page(2); await _sec(3.0, "1_c")
	_page(1); await _sec(1.6, "1_d")
	_board.shown = false
	# Preso: gli altri due tornano nella pietra, lui va al suo posto e la luce attraversa il campo.
	_taken = _look; _scene.hand_offered.emit(false)
	await _wait(0.5)
	if not _film: await _shoot("2_preso")
	await _wait(0.45)
	_wave_t = 0.0; _shake = 1.0; _dawn_to = 0.55; _dark_to = 0.5; _glow_to = 1.5; _board.flash_color = _tint; _board.flash = 0.8
	for i: int in _free():
		if _squad._bones_of(i) != null: _squad._bones_of(i).cheer()
	if not _film: await _wait(0.3); await _shoot("3_onda")
	await _wait(1.7)
	_gone = true; _on = false
	_scene.staged_changed.emit(false); _scene.framing_changed.emit(false)
	_finish()
	await _wait(0.1)

func _finish() -> void: pass

func _dress() -> void:
	_board = load(get_script().resource_path.get_base_dir() + "/board.gd").new()
	var layer := CanvasLayer.new(); layer.layer = 121; add_child(layer); layer.add_child(_board)
	for relic: RelicData in _relics:
		var model := RelicModel.new(); add_child(model); model.wear(relic); model.visible = false; _models.append(model)
	_out_at.resize(_relics.size()); _spin.resize(_relics.size()); _sink.resize(_relics.size())
	_wave = MeshInstance3D.new(); var torus := TorusMesh.new(); torus.inner_radius = 0.97; torus.outer_radius = 1.0; torus.rings = 64; _wave.mesh = torus
	var flat := StandardMaterial3D.new(); flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; flat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; flat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_wave.material_override = flat; _wave.visible = false; add_child(_wave)

func _free() -> Array:
	return range(_squad.monsters.size()).filter(func(i: int) -> bool: return not _squad._is_out(i))

func _open() -> void:
	_man = _tamer_at()
	var cam: Camera3D = $Main/CameraRig
	_base = cam.rotation_degrees.y; _turn = _base + float(_opt("turn", "0"))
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
	_at.resize(_squad.monsters.size())
	for i in _squad.monsters.size(): _at[i] = _squad._world_positions[i]
	for k in _relics.size(): _out_at[k] = -0.55 - 0.16 * k
	_tint = _relics[0].color; _tint_to = _tint
	_lay_out()
	for i: int in _free(): _at[i] = _seats[i]
	_on = true
	_tamer._model.act_until(TamerModel.STOOP, 0.4, 1.1)

func _p(x: float, z: float) -> Vector2: return _home + CameraConfig.turn_ground(Vector2(x, z), _turn)

const MAN := Vector2(0.98, -0.55)
func _lay_out() -> void:
	_man = _p(MAN.x, MAN.y)
	var who := _free(); var n := who.size()
	_seats.resize(_squad.monsters.size())
	var spread: Array = [[-2.5, -2.6], [2.9, -2.5], [-4.2, -3.6], [4.6, -3.4]]
	for q in n: _seats[who[q]] = _p(spread[q][0], spread[q][1])

func _aim(first := false) -> void:
	var half := tan(deg_to_rad(LENS * 0.5)); var d := 4.05
	var lean: float = [-5.0, 0.0, 5.0][_look % 3]
	var look := TerrainData.ground(_scene.terrain, _p(0.12, 0.0), 1.22) - Vector3.UP * d * half * 2.0 * 0.13
	_go([look, 5.0, _turn + lean, d, LENS], 3.4 if first else 2.6)
	_scene.trial_framed.emit(PackedVector2Array([_p(-0.5 if _kind == 0 else -1.0, 0.0), _p(0.9, 0.0)]), 0.9)
	_scene.front_cleared.emit(0.0, 1.0)
	var w := Basis(Vector3.UP, deg_to_rad(_to[2]))
	_scene.grass_parted.emit(_home, Vector2(w.z.x, w.z.z) * d * 1.1, 2.6, 1.0)

func _page(k: int) -> void:
	_look = k; var relic: RelicData = _relics[k]
	_board.page = 2; _board.look = k; _board.version += 1
	_board.title = "Un cimelio: quale prendi?" if _kind == 0 else "Quale dai al viandante?"
	_board.side = "" if _kind == 0 else "F  un segreto, invece     Esc  ci ripenso"
	_board.items = []
	for q in _relics.size(): _board.items.append({name = _relics[q].display_name, tones = Enamel.tinted(_relics[q].color), key = str(q + 1)})
	_board.lines = [[relic.sentence, Enamel.CONFIG.paper], ["Nel duello: " + relic.duel_sentence, ChoiceSlab.DIM]]
	_board.numbers = []
	_tint_to = relic.color
	var step := TAU / _relics.size()
	_ring_to += wrapf(-k * step - _ring_to, -PI, PI)
	_aim()

func _go(v: Array, speed: float) -> void:
	_to = v; _speed = speed
	_to[2] = _now[2] + rad_to_deg(angle_difference(deg_to_rad(_now[2]), deg_to_rad(v[2])))

func _process(delta: float) -> void:
	if not _on: return
	_t += delta
	for k in 5:
		var gap = _to[k] - _now[k]
		_vel[k] += (gap * _speed * _speed - _vel[k] * 2.0 * _speed) * delta; _now[k] += _vel[k] * delta
	_dark = move_toward(_dark, _dark_to, delta / 0.6); _dawn = move_toward(_dawn, _dawn_to, delta / 0.5); _shake = maxf(_shake - delta / 0.45, 0.0)
	var shake := Vector3(sin(_t * 71.0), sin(_t * 83.0 + 1.0), 0.0) * 0.05 * _shake * _shake
	_scene.framed.emit(_now[0] + shake, _now[1] + sin(_t * 0.7) * 0.3, _now[2] + sin(_t * 0.45) * 1.3, _now[3], _now[4])
	_scene.darkened.emit(_dark, _dawn)
	_tint = _tint.lerp(_tint_to, 1.0 - exp(-6.0 * delta)); _glow = move_toward(_glow, _glow_to, delta / 0.8)
	_ring_turn = lerpf(_ring_turn, _ring_to, 1.0 - exp(-5.5 * delta))
	_draw_relics(delta)
	_light_up()
	_tamer._model.tint_light(_tint, 2.2 * minf(_glow, 1.0))
	var spots := PackedVector3Array(); var glows := PackedVector3Array(); spots.resize(8); glows.resize(8)
	var f := _p(-0.2, 0.4)
	spots[0] = Vector3(f.x, f.y, 5.0 * (1.0 + _dawn)); glows[0] = Vector3(_tint.r, _tint.g, _tint.b) * 0.95 * _glow
	_scene.lit.emit(spots, glows)
	if _wave_t >= 0.0:
		_wave_t += delta; var r := 0.6 + _wave_t * 14.0
		_wave.visible = _wave_t < 0.9; _wave.global_position = TerrainData.ground(_scene.terrain, _home, 0.25); _wave.scale = Vector3(r, 2.0, r)
		(_wave.material_override as StandardMaterial3D).albedo_color = Color(_tint * (1.0 - _wave_t / 0.9), 1.0)
	if _kind == 0 or _taken < 0: _scene.watch_wanted.emit(_models[_look].global_position, _man - _scene.tamer_spot())
	_draw_squad(delta)
	var camera := get_viewport().get_camera_3d(); var view := get_viewport().get_visible_rect().size
	var glass: ShaderMaterial = $Main/Hd2dFilter._material
	var hot: Vector3 = _models[_look].global_position if _kind == 0 else TerrainData.ground(_scene.terrain, _p(-1.5, -1.0), 1.55)
	glass.set_shader_parameter(&"spot_center", camera.unproject_position(hot) / view)
	glass.set_shader_parameter(&"spot_end", camera.unproject_position(TerrainData.ground(_scene.terrain, _man, 1.1)) / view)
	glass.set_shader_parameter(&"spot_radius", (0.25 if _kind == 0 else 0.21) + 0.45 * _dawn)
	glass.set_shader_parameter(&"spot_dim", _dark * 0.94)
	glass.set_shader_parameter(&"spot_desaturate", 0.35)
	glass.set_shader_parameter(&"spot_warmth", 0.0)

# La luce viene dal cimelio: chiaroscuro del suo colore su domatore, pietra e cimeli.
func _paint(m: ShaderMaterial, from: Vector3, low: float, high: float, color: Color, rim: float) -> void:
	var g := minf(_glow / 0.7, 1.6); var c := Vector3(color.r, color.g, color.b); var w := Vector3.ONE.lerp(c * 1.25, 0.42)
	m.set_shader_parameter(&"light_from", from)
	m.set_shader_parameter(&"tone_dark", Color(0.16, 0.15, 0.24) * low * 1.6)
	var mid := w * lerpf(0.4, 0.62, g * 0.6) * high; var top := w * 1.55 * high * g
	m.set_shader_parameter(&"tone_middle", Color(mid.x, mid.y, mid.z)); m.set_shader_parameter(&"tone_light", Color(top.x, top.y, top.z))
	m.set_shader_parameter(&"rim_color", color); m.set_shader_parameter(&"rim_strength", rim); m.set_shader_parameter(&"rim_direction", from)

func _light_up() -> void:
	_paint(_tamer._model._body, Vector3(-0.8, 0.15, 0.55), 1.0, 1.1, _tint, 2.4)
	var stone: ZonesAltarView.Stone = ($Main/ZonesAltarView as ZonesAltarView).stones()[0]
	_paint((stone.body.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override, Vector3(-0.15, 0.95, 0.3), 1.0, 0.95, _tint, 0.8)
	if _trader != null:
		var view := CameraConfig.sprite_basis(_now[1], _now[2])
		_trader.global_transform = Transform3D(view, TerrainData.ground(_scene.terrain, _p(-1.5, -1.0)) + view.y * 1.15)

var _trader: Sprite3D
func _draw_relics(delta: float) -> void:
	if _taken >= 0: _take = move_toward(_take, 1.0, delta / 0.75)
	for k in _models.size():
		_out_at[k] += delta / 0.9
		var s := clampf(_out_at[k], 0.0, 1.0); s = 1.0 - pow(1.0 - s, 3.0)
		if _taken >= 0 and k != _taken: _sink[k] = move_toward(_sink[k], 1.0, delta / 0.55)
		var m: RelicModel = _models[k]; var a := _ring_turn + TAU * k / _models.size()
		var front := (cos(a) + 1.0) * 0.5
		var flat := (Vector2(-0.42 + 1.05 * sin(a), 0.1 + 0.95 * cos(a)) if _kind == 0 else Vector2(-0.3 + 0.55 * sin(a), 0.1 + 0.95 * cos(a))) * s
		var high := lerpf(0.9, lerpf(1.62, 1.33, front), s) ; var size := lerpf(0.42, 0.72, front * front) * s
		if k == _taken:
			var e := smoothstep(0.0, 1.0, _take); flat = flat.lerp(Vector2.ZERO if _kind == 0 else Vector2(-1.35, -0.8), e); high = lerpf(high, 1.34, e) + sin(PI * e) * 0.08; size = lerpf(size, 0.8 if _kind == 0 else 0.0, e)
		elif _sink[k] > 0.0:
			var e2 := _sink[k] * _sink[k]; flat = flat.lerp(Vector2.ZERO, e2); high = lerpf(high, 0.85, e2); size *= 1.0 - e2
		m.visible = size > 0.01
		m.global_position = TerrainData.ground(_scene.terrain, _p(flat.x, flat.y), 0.0) * Vector3(1, 0, 1) + Vector3.UP * (TerrainData.ground(_scene.terrain, _home, high).y)
		m.scale = Vector3.ONE * maxf(size, 0.01)
		var show := smoothstep(0.55, 1.0, front) if k != _taken else 1.0 - _take
		_spin[k] += delta * deg_to_rad(-42.0)
		var face := deg_to_rad(32.0 + _now[2] + 28.0 * sin(_t * 0.9 + k))
		m.hold(rad_to_deg(lerp_angle(_spin[k], face, show)))
		_paint(m._mesh.material_override, Vector3(-0.2, 0.9, 0.5), 0.55, 1.15, _relics[k].color, 1.6)
		m.dim(Color(0.05, 0.045, 0.08, lerpf(0.62, 0.0, smoothstep(0.35, 0.95, front)) if k != _taken else 0.0))

func _draw_squad(delta: float) -> void:
	for i: int in _free():
		var step := (_seats[i] - _at[i]).limit_length(8.5 * delta); _at[i] += step
		var at := _at[i]
		_squad._views[i].visible = true
		(_squad._views[i].get_node("Halo") as Node3D).visible = false; (_squad._views[i].get_node("Ring") as Node3D).visible = false
		_squad._place_view(i, at); _squad._animate(i, _squad.monsters[i], step, delta)
		_squad._view_sprites[i].modulate = Color(0.34, 0.33, 0.43).lerp(Color.WHITE.lerp(_tint, 0.2), _dawn * 1.4)
		var right := (at - _home).dot(CameraConfig.turn_ground(Vector2.RIGHT, _now[2])) < 0.0
		_squad._view_sprites[i].flip_h = right != _squad._faces_right(i)
		if _squad._bones_of(i) != null:
			_squad._bones[i].follow(_squad._shadow_look(i)); _squad._bones[i].stand_on(_squad._cards._footing(i), _squad._views[i].global_position, _squad._sprite_size(i))
