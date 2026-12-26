extends Node3D
## PROVA (da buttare se non piace): un mostro di oggi e lo stesso con lo scheletro, uno accanto
## all'altro nella radura del duello. A sinistra il disegno intero, mosso coi conti veri del gioco
## (DuelFigure nel duello; quando si sposta, il saltello o il galleggiamento della partita). A
## destra le ossa.
## Tasti: Tab il mostro dopo; 1 fermo, 2 si sposta, 3 attacca, 4 colpito, 5 corre (solo il
## furetto); O le ossa, T tempo lento, F da vicino o come nella partita, G il giro da solo.
## Opzioni dopo "--": --who=N il mostro (0 furetto, 1 talpa, 2 medusa, 3 lumaca); --tour il giro da
## solo (da registrare; --from=N --to=M solo un pezzo); --check controlla e si chiude;
## --sheet=<cartella> i fotogrammi di ogni movimento (--clip=<momento> uno solo; --bones le ossa;
## --plain sfondo verde e niente luci, per cercare i buchi; --big sei pose grandi invece di dodici).

enum Move { STAND, GO, HIT, HURT, RUN }

const STAGE: DuelStageConfig = preload("res://data/config/duel_stage.tres")
const ANIM: SpriteAnimConfig = preload("res://data/config/sprite_anim.tres")
## I mostri della prova. pace = quanto corre il passo visto da vicino; tall = quanto e' alto nella partita.
const CAST: Array[Dictionary] = [
	{"name": "Scintillo", "rig": preload("res://data/rig/furetto_1.tres"), "picture": preload("res://art/sprites/furetto_mascherato_1.png"), "pace": 1.35, "tall": 1.1},
	{"name": "Scavino", "rig": preload("res://data/rig/talpa_geode_2.tres"), "picture": preload("res://art/sprites/talpa_geode_2.png"), "pace": 1.1, "tall": 1.6},
	{"name": "Ciclomeda", "rig": preload("res://data/rig/medusa_ciclope_3.tres"), "picture": preload("res://art/sprites/medusa_ciclope_3.png"), "pace": 1.0, "tall": 2.2},
	{"name": "Germolo", "rig": preload("res://data/rig/lumaca_felce_1.tres"), "picture": preload("res://art/sprites/lumaca_felce_1.png"), "pace": 1.1, "tall": 1.1},
]
const TARGET: Texture2D = preload("res://art/sprites/medusa_ciclope_1.png")
const ROLES: Array[String] = ["stand", "go", "hit", "hurt", "run"]
const NAMES: Array[String] = ["fermo", "si sposta", "attacca", "colpito", "corre"]
const SIDE: float = 2.2
const APART: float = 3.0
## Mezza strada fra un estremo e l'altro quando camminano.
const TRACK: float = 4.5
const TARGET_AWAY: float = 2.3
const SLOW: float = 0.2
## Di quanti pixel del disegno un pezzo puo' andare sotto terra (il disegno stesso ci arriva a 0-2).
const UNDER_ROOM: float = 7.0
const HIT_EVERY: float = 2.2
const HURT_EVERY: float = 1.3
## Nella partita i mostri tengono il passo del domatore, in unita' al secondo.
const GAME_SPEED: float = 6.0
## Il giro da solo: movimento, secondi, tempo lento, ossa, da lontano.
const TOUR: Array[Array] = [[Move.STAND, 4.2, false, false], [Move.GO, 6.0, false, false],
	[Move.HIT, 4.6, false, false], [Move.HIT, 7.0, true, false], [Move.HURT, 2.7, false, false],
	[Move.GO, 4.0, false, true], [Move.HIT, 7.0, true, true]]

var _who: int = 0
var _rig: RigData
var _picture: Texture2D
var _old: DuelFigure
var _new: RigFigure
var _targets: Array[DuelFigure] = []
var _camera: Camera3D
var _scenery: DuelScenery
var _move: Move = Move.STAND
var _middle: Vector3
var _along: float = 0.0
var _way: float = 1.0
var _again: float = 0.0
var _hop: float = 0.0
var _slow: bool = false
var _far_view: bool = false
var _bones: MeshInstance3D
var _show_bones: bool = false
var _title: Label
var _tour_step: int = -1
var _tour_left: float = 0.0
var _by_hand: bool = false
var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	_middle = STAGE.middle() + Vector3(0.0, 0.0, 0.8)
	_camera = Camera3D.new()
	_camera.far = 300.0
	add_child(_camera)
	_camera.current = true
	_scenery = DuelScenery.new()
	add_child(_scenery)
	_scenery.build(STAGE)
	for i: int in 2:
		var target: DuelFigure = DuelFigure.new()
		add_child(target)
		target.setup(TARGET, SIDE, _middle, false, STAGE)
		target.set_tint(Color(0.62, 0.42, 0.85))
		_targets.append(target)
	_bones = MeshInstance3D.new()
	_bones.mesh = ImmediateMesh.new()
	var ink: StandardMaterial3D = StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo = true
	ink.no_depth_test = true
	ink.render_priority = 10
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	_bones.material_override = ink
	add_child(_bones)
	_build_words()
	_cast(_option("--who=", 0))
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--tour":
			_start_tour()
		elif arg == "--check":
			_by_hand = true
			_check_all.call_deferred()
		elif arg.begins_with("--sheet="):
			_by_hand = true
			_shoot_sheets.call_deferred(arg.get_slice("=", 1))


# Mette in scena un mostro: quello di oggi e quello con le ossa.
func _cast(who: int) -> void:
	_who = posmod(who, CAST.size())
	_rig = CAST[_who]["rig"]
	_picture = CAST[_who]["picture"]
	if _old != null:
		_old.queue_free()
		_new.queue_free()
	_old = DuelFigure.new()
	add_child(_old)
	_old.setup(_picture, SIDE, _middle, true, STAGE)
	_new = RigFigure.new()
	add_child(_new)
	_new.dress(_rig, _picture, SIDE, _middle, true, STAGE)
	if _rig.floats:
		for figure: DuelFigure in [_old, _new]:
			figure.fly_to(ANIM.float_height * SIDE, 0.0)
	_look()
	_start(Move.STAND)


func _build_words() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	_title = Label.new()
	_title.position = Vector2(40.0, 28.0)
	_title.add_theme_font_size_override(&"font_size", 34)
	_title.add_theme_constant_override(&"outline_size", 10)
	_title.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.1))
	layer.add_child(_title)
	for i: int in 2:
		var label: Label = Label.new()
		label.text = ["OGGI", "CON LE OSSA"][i]
		label.name = ["Old", "New"][i]
		label.add_theme_font_size_override(&"font_size", 28)
		label.add_theme_constant_override(&"outline_size", 10)
		label.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.1))
		layer.add_child(label)
	_title.get_parent().name = "Words"


func _process(delta: float) -> void:
	if not _by_hand:
		_step(delta)


func _step(delta: float) -> void:
	var pace: float = SLOW if _slow else 1.0
	for figure: DuelFigure in [_old, _new, _targets[0], _targets[1]]:
		figure.speed = pace
	var sim: float = delta * pace
	if _tour_step >= 0:
		_tour_left -= delta
		if _tour_left <= 0.0:
			_next_in_tour()
	match _move:
		Move.GO, Move.RUN:
			_travel(sim)
		Move.HIT, Move.HURT:
			_again -= sim
			if _again <= 0.0:
				_strike()
	_look()
	_draw_bones()
	_tell()


# --- Movimenti ---

func _start(move: Move) -> void:
	_move = move
	_again = 0.25
	_hop = 0.0
	_along = 0.0
	_old.lift = 0.0
	_old.lean = 0.0
	_old.squash = Vector2.ONE
	_way = 1.0
	for target: DuelFigure in _targets:
		target.visible = move == Move.HIT
	_new.body.pace = 1.0
	_new.lift = 0.0
	_put()
	_new.turn_round(true)
	_old.show_sprite(_picture, SIDE, true)
	match move:
		Move.GO, Move.RUN:
			var clip: StringName = _new.move_name(ROLES[move])
			_new.body.play(clip, 0.15)
			# Da lontano va veloce come nella partita, se ha una corsa per farlo.
			_new.body.pace = GAME_SPEED * SIDE / (CAST[_who]["tall"] as float) / _new.body.ground_speed(clip, SIDE) \
				if _far_view and move == Move.RUN else (CAST[_who]["pace"] as float)
		_:
			_new.body.play(_new.move_name("stand"), 0.15)


func _speed() -> float:
	return _new.body.ground_speed(_new.move_name(ROLES[_move]), SIDE) * _new.body.pace


func _across() -> Vector3:
	return CameraConfig.sprite_basis(0.0, STAGE.choice_shot.turn).x


# I due posti: quello di oggi a sinistra, quello con le ossa a destra.
func _put() -> void:
	var middle: Vector3 = _middle + _across() * _along
	var gap: float = APART if _move == Move.HIT else APART * 0.75
	_old.feet = middle - _across() * gap - _across() * (1.1 if _move == Move.HIT else 0.0)
	_new.feet = middle + _across() * gap - _across() * (1.1 if _move == Move.HIT else 0.0)
	for figure: DuelFigure in [_old, _new]:
		figure.home = figure.feet
	for i: int in 2:
		# Un filo piu' in la' dalla camera: chi morde gli resta davanti.
		_targets[i].feet = [_old, _new][i].feet + _across() * TARGET_AWAY - CameraConfig.sprite_basis(0.0, STAGE.choice_shot.turn).z * 0.5
		_targets[i].home = _targets[i].feet


func _travel(delta: float) -> void:
	var moved: float = _speed() * delta
	_along += moved * _way
	var track: float = TRACK * (2.0 if _far_view else 1.0)
	if absf(_along) > track:
		_along = track * _way
		_way = -_way
		_new.turn_round(_way > 0.0)
		_old.show_sprite(_picture, SIDE, _way > 0.0)
	_put()
	if _rig.floats:
		return
	# Il saltello di oggi, coi conti di Squad._animate.
	_hop = fposmod(_hop + moved / (ANIM.hop_length * SIDE / (CAST[_who]["tall"] as float)), 1.0)
	var hop: float = sin(PI * _hop)
	var landing: float = maxf(0.0, 1.0 - minf(_hop, 1.0 - _hop) * 8.0) * ANIM.landing_squash
	_old.lift = hop * ANIM.hop_height * SIDE
	_old.squash = Vector2(1.0 - hop * ANIM.hop_stretch * 0.5 + landing * 0.6, 1.0 + hop * ANIM.hop_stretch - landing)
	_old.lean = -rad_to_deg(atan(ANIM.run_lean)) * _way


func _strike() -> void:
	if _move == Move.HIT:
		_again = HIT_EVERY
		var reach: Vector3 = _across() * (TARGET_AWAY - SIDE * 0.62)
		_old.strike(_old.home + reach, 0.34, 0.12, STAGE.back_seconds)
		var wait: float = _new.attack(_new.home + reach)
		for target: DuelFigure in _targets:
			target.recoil(_across() * 0.4, wait)
			target.flash(wait)
		get_tree().create_timer((_new.body.clip_seconds(_new.move_name("hit")) - 0.05) / _new.speed, false).timeout.connect(_rest)
	else:
		_again = HURT_EVERY
		_old.recoil(-_across() * STAGE.recoil_distance)
		_old.flash(0.0)
		_new.hurt(-_across() * STAGE.recoil_distance * 0.5)
		_new.flash(0.0)
		get_tree().create_timer(0.62 / _new.speed, false).timeout.connect(_rest)


# Finito un gesto si torna fermi.
func _rest() -> void:
	if (_move == Move.HIT or _move == Move.HURT) and _new.body.clip != _new.move_name("stand"):
		_new.body.play(_new.move_name("stand"), 0.2)


# --- Vista e scritte ---

func _look() -> void:
	var tilt: float = 45.0 if _far_view else 9.0
	var turn: float = STAGE.choice_shot.turn
	var view: Basis = CameraConfig.sprite_basis(tilt, turn)
	_camera.fov = 40.0
	# Nella partita il furetto è alto 1,1 e la camera sta a 18,5: qui è alto il doppio.
	var away: float = 37.0 if _far_view else (9.8 if _move == Move.HIT else 8.4)
	var at: Vector3 = _middle + _across() * _along + Vector3.UP * (0.5 if _far_view else 1.15)
	_camera.global_transform = Transform3D(view, at + view.z * away)
	_scenery.face(turn)
	for figure: DuelFigure in [_old, _new, _targets[0], _targets[1]]:
		figure.face(tilt, turn)


func _tell() -> void:
	_title.text = "%s: %s" % [CAST[_who]["name"], NAMES[_move]] + ("  (al rallentatore)" if _slow else "")
	if _tour_step < 0:
		_title.text += "\nTab altro mostro   1-4 movimenti (5 corre, solo Scintillo)   O ossa   T lento   F distanza   G giro"
	for i: int in 2:
		var figure: DuelFigure = [_old, _new][i]
		var label: Label = _title.get_parent().get_child(i + 1) as Label
		var at: Vector2 = _camera.unproject_position(figure.feet)
		label.position = at + Vector2(-label.size.x * 0.5, 28.0)


func _draw_bones() -> void:
	var lines: ImmediateMesh = _bones.mesh as ImmediateMesh
	lines.clear_surfaces()
	if not _show_bones:
		return
	_bones.global_transform = _new.body.global_transform
	lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in _rig.bone_names.size():
		if _rig.bone_names[i].begins_with("lid") or _rig.bone_names[i].begins_with("show"):
			continue
		var line: PackedVector3Array = _new.body.bone_line(i)
		var from: Vector3 = line[0] + Vector3.BACK * 0.1
		var to: Vector3 = line[1] + Vector3.BACK * 0.1
		var beside: Vector3 = (to - from).normalized().cross(Vector3.BACK) * 0.014
		var wide: Vector3 = from.lerp(to, 0.18)
		lines.surface_set_color(Color(1.0, 0.95, 0.55, 0.9))
		for p: Vector3 in [from, wide + beside, to, from, to, wide - beside]:
			lines.surface_add_vertex(p)
		lines.surface_set_color(Color(0.2, 0.9, 1.0))
		for p: Vector2 in [Vector2(-1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1)]:
			lines.surface_add_vertex(from + Vector3(p.x, p.y, 0.5) * 0.013)
	lines.surface_end()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			_tour_step = -1
			var move: Move = (key.physical_keycode - KEY_1) as Move
			if _rig.roles.has(ROLES[move]):
				_start(move)
		KEY_TAB:
			_tour_step = -1
			_cast(_who + 1)
		KEY_O:
			_show_bones = not _show_bones
		KEY_T:
			_slow = not _slow
		KEY_F:
			_far_view = not _far_view
			_start(_move)
		KEY_G:
			_start_tour()


func _option(named: String, otherwise: int) -> int:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(named):
			return arg.trim_prefix(named).to_int()
	return otherwise


func _start_tour() -> void:
	_tour_step = -1
	_next_in_tour()


func _next_in_tour() -> void:
	_tour_step = maxi(_tour_step + 1, _option("--from=", 0))
	if _tour_step >= mini(TOUR.size(), _option("--to=", TOUR.size())):
		if OS.get_cmdline_user_args().has("--tour"):
			get_tree().quit()
			return
		_tour_step = 0
	var step: Array = TOUR[_tour_step]
	_tour_left = step[1]
	_slow = step[2]
	_show_bones = step[3]
	_far_view = step.size() > 4
	_start(step[0])


# --- Prove ---

func _check(what: String, good: bool, detail: String = "") -> void:
	_checks += 1
	if not good:
		_failures += 1
	print("[%s] %s%s" % ["ok" if good else "NO", what, "" if detail.is_empty() else ": " + detail])


# Niente numeri rotti, zampe non stirate, niente sotto terra, piedi appoggiati che non scivolano.
func _check_all() -> void:
	var body: RigBody = _new.body
	var feet: PackedInt32Array = body.feet_bones()
	for role: String in _rig.roles:
		var clip: StringName = _new.move_name(role)
		body.play(clip, 0.0)
		var broken: bool = false
		var longest: float = 0.0
		var lowest: float = INF
		for frame: int in ceili(body.clip_seconds(clip) * 60.0):
			body.move_on(1.0 / 60.0)
			for i: int in _rig.bone_names.size():
				if not body.get_bone_pose_position(i).is_finite() or not body.get_bone_pose_rotation(i).is_finite():
					broken = true
			for leg: int in _rig.legs.size() / 4:
				longest = maxf(longest, body.get_bone_pose_scale(_rig.legs[leg * 4]).y)
			if frame % 3 == 0:
				lowest = minf(lowest, body.lowest_point())
		_check("%s: nessun osso rotto" % clip, not broken)
		if not _rig.legs.is_empty():
			_check("%s: le zampe non si stirano troppo" % clip, longest < 1.5, "al più x%.2f" % longest)
		var floor_at: float = -ANIM.float_height * _rig.picture_size if _rig.floats else -UNDER_ROOM
		_check("%s: niente finisce sotto terra" % clip, lowest > floor_at, "il punto più basso a %.0f pixel (limite %.0f)" % [lowest, floor_at])
	body.play(_new.move_name("stand"), 0.0)
	var began: int = Time.get_ticks_usec()
	var worst: float = 0.0
	for frame: int in 200:
		body.move_on(1.0 / 60.0)
		for i: int in feet:
			worst = maxf(worst, body.moved(i).length())
	print("Conti a fotogramma: %d microsecondi" % ((Time.get_ticks_usec() - began) / 200))
	if not feet.is_empty():
		_check("da fermo i piedi non si muovono mentre respira", worst < 0.01, "%.3f pixel" % worst)
		# In cammino il piede a terra va indietro esattamente quanto il corpo avanza.
		body.pace = 1.0
		var step: float = body.ground_speed(_new.move_name("go"), 1.0) * _rig.picture_size / 60.0
		for i: int in feet:
			body.play(_new.move_name("go"), 0.0)
			var slip: float = 0.0
			var grounded: int = 0
			var before: Vector2 = Vector2.INF
			for frame: int in 120:
				body.move_on(1.0 / 60.0)
				var now: Vector2 = body.moved(i)
				if before.is_finite() and before.y < 0.001 and now.y < 0.001 and now.x > before.x:
					slip = maxf(slip, absf(now.x - before.x - step))
					grounded += 1
				before = now
			_check("in cammino il piede %s a terra non scivola" % _rig.bone_names[i], slip < 0.6 and grounded > 20, "%.2f pixel a fotogramma" % slip)
	print("%s con le ossa: %s (%d controlli)" % [CAST[_who]["name"], "tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	get_tree().quit(0 if _failures == 0 else 1)


# Per ogni movimento, dodici momenti del furetto con le ossa in un foglio solo.
func _shoot_sheets(folder: String) -> void:
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--clip="):
			only = arg.get_slice("=", 1)
	_show_bones = OS.get_cmdline_user_args().has("--bones")
	(_title.get_parent() as CanvasLayer).visible = false
	var big: bool = OS.get_cmdline_user_args().has("--big")
	if OS.get_cmdline_user_args().has("--plain"):
		_scenery.visible = false
		_camera.environment = Environment.new()
		_camera.environment.background_mode = Environment.BG_COLOR
		_camera.environment.background_color = Color(0.1, 0.9, 0.2)
		_new.body.shadow_view.visible = false
	_old.visible = false
	for figure: DuelFigure in [_old, _new, _targets[0], _targets[1]]:
		figure.set_process(false)
	for role: String in _rig.roles:
		if only != "" and role != only:
			continue
		_start(Move.STAND)
		_targets[1].visible = false
		var clip: StringName = _new.move_name(role)
		_new.body.play(clip, 0.0)
		var seconds: float = _new.body.clip_seconds(clip)
		if _rig.clips[String(clip)]["loop"]:
			for i: int in 60:
				_new.body.move_on(seconds / 30.0)
			_new.body.clip_time = 0.0
		var sheet: Image
		var count: int = 6 if big else 12
		var size: Vector2i = Vector2i(900, 720) if big else Vector2i(500, 400)
		var across: int = 3 if big else 4
		for i: int in count:
			var view: Basis = CameraConfig.sprite_basis(6.0, STAGE.choice_shot.turn)
			_camera.fov = 30.0
			_camera.global_transform = Transform3D(view, _new.feet + Vector3.UP * (1.45 if _rig.floats else 1.1) + view.z * 5.6)
			_new.face(6.0, STAGE.choice_shot.turn)
			_draw_bones()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var shot: Image = get_viewport().get_texture().get_image()
			var wide: int = shot.get_height() * 5 / 4
			shot = shot.get_region(Rect2i((shot.get_width() - wide) / 2, 0, wide, shot.get_height()))
			shot.resize(size.x, size.y)
			if sheet == null:
				sheet = Image.create(size.x * across, size.y * count / across, false, shot.get_format())
			sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, size), Vector2i(i % across, i / across) * size)
			for sub: int in 4:
				_new.body.move_on(seconds / count / 4.0 * 0.999)
			_new.pose()
		sheet.save_png("%s/%d_%s.png" % [folder, _who, role])
	get_tree().quit()
