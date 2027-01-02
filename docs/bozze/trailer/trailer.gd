extends Node
## Il regista del trailer: una "ripresa" (--take=nome) per lancio, con la telecamera sua.
## --stills=cartella --every=N fotografa un fotogramma ogni N invece di filmare. Le righe TAGLIO dicono i fotogrammi buoni.

const KEEP: Array[String] = ["Hd2dFilter", "ZonesFogView", "ZonesStormView", "ZonesEventView", "ZonesEntranceView", "Sparkles", "ZonesTrickView"]
var _view_: Callable = Callable()
var _tt: float = 0.0
var _rolling: bool = false
var _pics: String = ""
var _step_: int = 15
var _nn: int = 0
var _show_ui: bool = false
var _what: String = ""
var _hidden: Array[String] = ["EliteBars", "MonsterBars", "TargetMarks", "HitEffects"]
var _alone: bool = false
var _hud_on: bool = false
var _solo: int = -1
var _mark: Vector2 = Vector2.INF
var _bnd: int = 900
var _seen_tilt: float = 0.0


@onready var _game: Node = $Main
@onready var _tamer: Tamer = $Main/Tamer
@onready var _rig: CameraRig = $Main/CameraRig
@onready var _horde: ZonesHorde = $Main/Horde
@onready var _squad: Squad = $Main/Squad
@onready var _war: ZonesWar = $Main/ZonesWar
@onready var _guard: ZonesGuard = $Main/ZonesGuard
@onready var _ride: ZonesRide = $Main/ZonesRide
@onready var _hud: ZonesHud = $Main/ZonesHud
@onready var _moor: ZonesMoor = $Main/Moor
@onready var _draw: ZonesDraw = $Main/ZonesDraw
@onready var _prizes: ZonesPrizes = $Main/ZonesPrizes
@onready var _screen: ZonesPrizeScreen = $Main/ZonesPrizeScreen
@onready var _lair: ZonesLair = $Main/ZonesLair
@onready var _lair_screen: ZonesLairScreen = $Main/ZonesLairScreen
@onready var _tricks: ZonesTricks = $Main/ZonesTricks
@onready var _giant: ZonesGiant = $Main/ZonesGiant
@onready var _giant_view: ZonesGiantView = $Main/ZonesGiantView
@onready var _giant_hud: ZonesGiantHud = $Main/ZonesGiantHud
@onready var _errands: ZonesErrands = $Main/ZonesErrands
@onready var _errand_hud: ZonesErrandHud = $Main/ZonesErrandHud
@onready var _pack: ZonesPack = $Main/Summons
@onready var _trick_view: ZonesTrickView = $Main/ZonesTrickView
@onready var _run_system: RunSystem = $Main/RunSystem
@onready var _gate: DuelGate = $Main/DuelGate
@onready var _time: TimeSystem = $Main/TimeSystem
@onready var _health: MonsterHealth = $Main/MonsterHealth
@onready var _evolution: EvolutionSystem = $Main/EvolutionSystem
@onready var _moves: MovesSystem = $Main/MovesSystem
@onready var _levels: MonsterLevels = $Main/MonsterLevels
@onready var _relics: ZonesRelics = $Main/ZonesRelics
@onready var _altars: ZonesAltars = $Main/ZonesAltars
@onready var _altar_view: ZonesAltarView = $Main/ZonesAltarView
@onready var _relic_screen: ZonesRelicScreen = $Main/ZonesRelicScreen
@onready var _map: ZonesMap = $Main/ZonesMap
@onready var _branch: ZonesBranch = $Main/ZonesBranch
@onready var _events: ZonesEvents = $Main/ZonesEvents
@onready var _event_hud: ZonesEventHud = $Main/ZonesEventHud
@onready var _event_view: ZonesEventView = $Main/ZonesEventView
@onready var _obstacles: ZonesObstacles = $Main/ZonesObstacles
@onready var _passages: ZonesPassages = $Main/ZonesPassages
@onready var _passage_hud: ZonesPassageHud = $Main/ZonesPassageHud
@onready var _passage_view: ZonesPassageView = $Main/ZonesPassageView
@onready var _obstacle_view: ZonesObstacleView = $Main/ZonesObstacleView
@onready var _obstacle_hud: ZonesObstacleHud = $Main/ZonesObstacleHud
@onready var _storm: ZonesStorm = $Main/ZonesStorm
@onready var _storm_view: ZonesStormView = $Main/ZonesStormView
@onready var _day: ZonesDay = $Main/ZonesDay
@onready var _quarter: ZonesQuarter = $Main/ZonesQuarter
@onready var _pact: PactSystem = $Main/PactSystem
@onready var _pact_screen: PactScreen = $Main/PactScreen
@onready var _evolution_screen: EvolutionScreen = $Main/EvolutionScreen
@onready var _all_out: AllOutSystem = $Main/AllOutSystem
@onready var _reserve: ReserveSystem = $Main/Reserve
@onready var _monster_bars: MonsterBars = $Main/MonsterBars
@onready var _entrance: ZonesEntrance = $Main/ZonesEntrance
@onready var _entrance_view: ZonesEntranceView = $Main/ZonesEntranceView
@onready var _config: ZonesConfig = _war.config
var _errors: ScriptErrors = ScriptErrors.new()
const OLD_PLACES: PackedInt32Array = [0, 1, 2]


func _ready() -> void:
	_run.call_deferred()


func _enter_tree() -> void:
	OS.add_logger(_errors)
	($Main/SquadSelect as ZonesSquadSelect).offers = false
	process_priority = -2000


func _opt(n: String, d: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n):
			return a.get_slice("=", 1)
	return d


func _process(delta: float) -> void:
	if not _show_ui and not _what in ["play", "gait", "deal", "first", "react", "focus2"] and not _hud_on:
		for one: Node in _game.get_children():
			if one is CanvasLayer and not KEEP.has(String(one.name)) and not (_what in ["focus", "focus2", "allout", "react"] and String(one.name) in FOCUS_UI):
				(one as CanvasLayer).visible = false
	for name_: String in _hidden:
		var node: Node = _game.get_node_or_null(NodePath(name_))
		if node is Node3D:
			(node as Node3D).visible = false
	if _horde._material != null:
		_horde._material.set_shader_parameter(&"icons_off", 1.0)
	if not _show_ui:
		for view: Node3D in _squad._views:
			(view.get_node("Halo") as Node3D).visible = false
	if not _show_ui:
		for label: Node in _squad._level_labels:
			(label as Node3D).visible = false
	if _alone:
		for k: int in _squad._views.size():
			if k != 1 or _squad._views[1].global_position.distance_to(g(_mark)) > 2.5:
				_squad._views[k].visible = false
	if _solo >= 0:
		for k: int in _squad._views.size():
			_squad._views[k].visible = k == _solo or ("," + _opt("mates", "")).contains(",%d:" % k)
	if _view_.is_valid():
		var a: Array = _view_.call(_tt)
		_rig.on_directed(a[0], a[1], a[2], a[3], a[4], a[5] if a.size() > 5 else 0.0)
	_tt += delta


func _run() -> void:
	_what = _opt("take", "back")
	_pics = _opt("stills", "")
	_step_ = int(_opt("every", "15"))
	RenderingServer.render_loop_enabled = false
	seed(int(_opt("seed", "11")))
	_tamer.hp_changed.connect(func(hp: int, max_hp: int) -> void:
		if hp < max_hp * 0.9:
			_tamer.on_heal_requested.call_deferred(1.0))
	for link: Dictionary in _horde.tamer_hit.get_connections():
		_horde.tamer_hit.disconnect(link["callable"])
	for system: Node in [$Main/ProgressionSystem, $Main/MonsterLevels]:
		for link: Dictionary in system.get_incoming_connections():
			if (link["signal"] as Signal).get_name() in [&"enemies_defeated", &"enemies_defeated_by"]:
				(link["signal"] as Signal).disconnect(link["callable"])
	_draw.code = _opt("code", "PROVA2")
	_draw.with_events = false
	_draw.with_storm = _what == "storm"
	_draw.with_obstacles = false
	_draw.with_errands = false
	_draw.with_quarter = false
	_draw.with_relics = false
	($Main/ZonesThreshold as ZonesThreshold).plays = false
	($Main/EvolutionScene as EvolutionScene).plays = _what.begins_with("evo")
	_entrance.plays = false
	await _frames(5)
	if _what == "first":
		await take_first()
		get_tree().quit()
		return
	if not _opt("team", "").is_empty():
		_pick_team()
	else:
		var keys: Array[Key] = [KEY_X]
		for c: String in _opt("squad", "1256"):
			keys.append((KEY_0 + int(c)) as Key)
		for code: Key in keys + ([KEY_ENTER, KEY_ENTER, KEY_ENTER] as Array[Key]):
			await _key(code)
	await _frames(8)
	_config = _war.config
	_war.process_mode = Node.PROCESS_MODE_DISABLED
	_guard.process_mode = Node.PROCESS_MODE_DISABLED
	_horde._count = 0
	var hour: int = int(_opt("hour", "0"))
	if hour > 0:
		_day._ahead = _config.hours[mini(hour, _config.hours.size() - 1)].from + _config.hour_seconds
	var stage: int = int(_opt("stage", "0"))
	if stage > 0:
		for i: int in _squad.monsters.size():
			_squad.set_stage(i, stage)
	await _frames(4)
	await call("take_" + _what)
	print("TRAILER fine, errori ", _errors.count, " ", _errors.told_all())
	get_tree().quit()


func roll(seconds: float) -> void:
	_rolling = true
	var from: int = Engine.get_process_frames()
	if _pics.is_empty():
		RenderingServer.render_loop_enabled = true
	var fps: float = 1.0 / get_process_delta_time()
	var total: int = roundi(seconds * float(_opt("fps", "60")))
	for k: int in total:
		if not _pics.is_empty() and k % _step_ == 0:
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [_pics, _opt("as", _what), _nn], 0.85)
			_nn += 1
			RenderingServer.render_loop_enabled = false
		await get_tree().process_frame
	print("TAGLIO ", _what, " ", from + 2, " ", Engine.get_process_frames())
	RenderingServer.render_loop_enabled = false
	_rolling = false


# --- Attrezzi ---

func g(at: Vector2, up: float = 0.0) -> Vector3:
	return TerrainData.ground(_tamer.terrain, at) + Vector3.UP * up


func spot() -> Vector2:
	var s: String = _opt("at", "")
	if not s.is_empty():
		return Vector2(float(s.get_slice(",", 0)), float(s.get_slice(",", 1)))
	var place: StrongholdData = _config.strongholds[int(_opt("place", "0"))]
	return place.center + place.center.direction_to(_config.middle) * place.radius * float(_opt("deep", "0.3"))


func band(at: Vector2, posts: PackedVector2Array, attacks: bool, two: float = 0.3) -> int:
	_bnd += 1
	_horde.on_band_wanted(_bnd, at, posts, null, 0.0, two)
	_horde.on_band_ordered(_bnd, attacks)
	return _bnd


func disc(n: int, gap: float = 1.1) -> PackedVector2Array:
	var p: PackedVector2Array = PackedVector2Array()
	for i: int in n:
		p.append(Vector2.from_angle(i * 2.39996) * sqrt(i + 0.5) * gap * 0.6)
	return p


# Una folla in un settore ad anello: da una parte del domatore, fra due distanze.
func sector(n: int, way: Vector2, wide: float, near: float, far: float) -> PackedVector2Array:
	var p: PackedVector2Array = PackedVector2Array()
	for i: int in n:
		var r: float = sqrt(lerpf(near * near, far * far, fmod(i * 0.6180339, 1.0)))
		var a: float = (fmod(i * 0.7548776, 1.0) - 0.5) * deg_to_rad(wide)
		p.append(way.rotated(a) * r)
	return p


# Il giro (gradi) della telecamera perché guardi da quella parte.
func toward(way: Vector2) -> float:
	return rad_to_deg(-Vector2.UP.angle_to(way))


func ease_(a: float, b: float, t: float, s: float) -> float:
	return lerpf(a, b, smoothstep(0.0, 1.0, clampf(t / s, 0.0, 1.0)))


func go(way: Vector2) -> void:
	for act: StringName in [&"move_up", &"move_down", &"move_left", &"move_right"]:
		Input.action_release(act)
	if way == Vector2.ZERO:
		return
	var v: Vector2 = CameraConfig.turn_ground(way.normalized(), -_tamer._view_turn)
	if v.x > 0.01: Input.action_press(&"move_right", v.x)
	if v.x < -0.01: Input.action_press(&"move_left", -v.x)
	if v.y > 0.01: Input.action_press(&"move_down", v.y)
	if v.y < -0.01: Input.action_press(&"move_up", -v.y)


# --- Riprese ---

# Di spalle, basso: lui, la squadra, e davanti il muro di occhi.
func take_back() -> void:
	var c: Vector2 = spot()
	var way: Vector2 = Vector2.UP.rotated(deg_to_rad(float(_opt("way", "0"))))
	await _put(c)
	_disarm()
	band(c, sector(420, way, 150.0, 9.0, 30.0), false)
	_view_ = func(t: float) -> Array:
		return [g(_at(), 1.5), ease_(9.0, 6.0, t, 6.0), toward(way) + ease_(-14.0, 6.0, t, 6.0), ease_(9.5, 7.0, t, 6.0), 42.0]
	go(way * 1.0)
	await _frames(6)
	go(Vector2.ZERO)
	await _frames(50)
	_tt = 0.0
	await roll(6.0)


# Dentro la folla, all'altezza degli occhi: vengono addosso.
func take_eyes() -> void:
	var c: Vector2 = spot()
	var way: Vector2 = Vector2.UP.rotated(deg_to_rad(float(_opt("way", "0"))))
	await _put(c - way * 16.0)
	_disarm()
	band(c, sector(600, way, 100.0, 6.0, 30.0), true)
	_view_ = func(t: float) -> Array:
		return [g(c + way * 2.0, 1.0), 3.0, toward(way) + ease_(-4.0, 4.0, t, 5.0), 5.0, 30.0]
	await _frames(20)
	_tt = 0.0
	await roll(5.0)


# Il cerchio che si chiude, dall'alto.
func take_ring() -> void:
	var c: Vector2 = spot()
	await _put(c)
	band(c, sector(900, Vector2.UP, 360.0, 12.0, 34.0), true)
	_view_ = func(t: float) -> Array:
		return [g(_at(), 0.5), ease_(30.0, 58.0, t, 5.0), t * 9.0, ease_(11.0, 27.0, t, 5.0), 45.0]
	await _frames(20)
	_tt = 0.0
	await roll(5.0)


# Corre verso di noi, l'orda dietro.
func take_run() -> void:
	var c: Vector2 = spot()
	var way: Vector2 = Vector2.UP.rotated(deg_to_rad(float(_opt("way", "0"))))
	await _put(c)
	_disarm()
	band(c, sector(500, -way, 120.0, 7.0, 26.0), true)
	_view_ = func(t: float) -> Array:
		return [g(_at() + way * 0.5, 1.1), 7.0, toward(-way) + ease_(-12.0, 10.0, t, 5.0), 7.5, 40.0]
	await _frames(4)
	go(way)
	await _frames(40)
	_tt = 0.0
	for n: int in 1:
		await roll(4.0)
	go(Vector2.ZERO)


# In sella, di fianco, contro l'orda.
func take_ride() -> void:
	var c: Vector2 = spot()
	var way: Vector2 = Vector2.UP.rotated(deg_to_rad(float(_opt("way", "90"))))
	await _put(c)
	var side: float = float(_opt("side", "62"))
	_view_ = func(t: float) -> Array:
		return [g(_at() + way * 1.2, 1.1), 9.0, toward(way) + ease_(side, side - 40.0, t, 4.0), 8.0, 44.0]
	await _mount(KEY_1)
	go(way)
	await _frames(100)
	for n: int in 5:
		band(_at() + way * (16.0 + n * 13.0), disc(70, 1.25), true)
	await _frames(20)
	_tt = 0.0
	await roll(4.5)
	go(Vector2.ZERO)


# --- Dalle prove della brughiera ---

func _disarm() -> void:
	_squad.base_attack_fired.get_connections().map(func(link: Dictionary) -> void: _squad.base_attack_fired.disconnect(link["callable"]))
	_squad.base_area_attack_fired.get_connections().map(func(link: Dictionary) -> void: _squad.base_area_attack_fired.disconnect(link["callable"]))


func _put(at: Vector2) -> void:
	_tamer.global_position = Vector3(at.x, 0.0, at.y)
	_tamer._stand_on_ground()
	_tamer.position_changed.emit(_tamer.global_position)
	await _frames(2)


func _mount(place: Key) -> void:
	await _key(place)
	await _frames(int(_config.mount_seconds * 60.0) + 5)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _until(done: Callable) -> void:
	for n: int in 1800:
		if done.call():
			return
		await _frames(1)


func _at() -> Vector2:
	return Vector2(_tamer.global_position.x, _tamer.global_position.z)


func _glide(to: Vector2) -> void:
	while _at().distance_to(to) > 0.2:
		var at: Vector2 = _at().move_toward(to, 7.0 * get_process_delta_time())
		_tamer.global_position = Vector3(at.x, 0.0, at.y)
		_tamer._stand_on_ground()
		_tamer.position_changed.emit(_tamer.global_position)
		await get_tree().process_frame


# --- Focus, raffica ---

const FOCUS_UI: Array[String] = ["TechniqueWheel", "FocusCutIn", "FocusConstellation", "ReactionHints", "LinkView", "AimPreview", "FocusCinema", "AllOutCut", "BurstName", "BurstBoard", "FocusQueue", "FocusSquad", "Hud"]

func teach(i: int, move: String) -> TechniqueData:
	var m: TechniqueData = load("res://data/moves/%s.tres" % move) as TechniqueData
	_moves._teach(i, m)
	return m


func press(action: StringName) -> void:
	var down: InputEventAction = InputEventAction.new()
	down.action = action
	down.pressed = true
	Input.parse_input_event(down)
	await get_tree().process_frame
	var up: InputEventAction = InputEventAction.new()
	up.action = action
	Input.parse_input_event(up)
	await get_tree().process_frame


func mouse(at: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	($Main/AimPreview as AimPreview)._input(motion)


func tick(s: float) -> void:
	await _frames(roundi(s * 60.0))


# Quella mossa di quel mostro, mirata lì (dal mostro), in tanti secondi.
func aim(monster: int, move: TechniqueData, offset: Vector2, seconds: float) -> void:
	var wheel: TechniqueWheel = $Main/TechniqueWheel
	if wheel._current != monster:
		await press(StringName("pick_%d" % (monster + 1)))
		await tick(0.45)
	var slot: int = -1
	for k: int in wheel._techniques.size():
		if wheel._owner_slots[k] == monster and wheel._techniques[k].source_file() == move.source_file():
			slot = k
	var row: int = 0
	for k: int in slot:
		if wheel._owner_slots[k] == monster:
			row += 1
	while wheel._cursor < row:
		await press(&"move_down")
		await tick(0.12)
	await tick(0.2)
	await press(&"focus_accept")
	await tick(0.3)
	var from: Vector2 = _aim_from
	var steps: int = roundi(seconds * 60.0)
	for k: int in steps:
		var share: float = smoothstep(0.0, 1.0, float(k + 1) / steps)
		mouse(get_viewport().get_camera_3d().unproject_position(g(from + offset * share)))
		await get_tree().process_frame
	await tick(0.15)
	await press(&"focus_confirm")
	print("CONFERMA ", Engine.get_process_frames(), " ", move.display_name)
	await tick(0.35)


var _aim_from: Vector2 = Vector2.ZERO

func take_focus2() -> void:
	await take_focus()


func take_focus() -> void:
	var c: Vector2 = spot()
	_aim_from = c
	await _put(c)
	_show_ui = false
	var list: PackedStringArray = _opt("moves", "fire/flare,lightning/skybolt,earth/upheaval").split(",")
	var who: PackedStringArray = _opt("who", "0,1,2").split(",")
	var learned: Array[TechniqueData] = []
	for k: int in list.size():
		learned.append(teach(int(who[k]), list[k]))
	await _frames(5)
	if _opt("hud", "0") == "0":
		_away(["Hud", "Minimap", "ReserveStrip", "ZonesHud", "CameraHint", "DebugOverlay"])
	else:
		_clean_hud()
	_show_ui = true
	_hidden = ["EliteBars", "MonsterBars", "TargetMarks"]
	band(c, sector(600, Vector2.UP, 360.0, 9.0, 26.0), true, 0.25)
	await _frames(int(_opt("wait", "80")))
	(_time as TimeSystem).focus = 100.0 if &"focus" in _time else 0.0
	var at: Array[Vector2] = [Vector2(-3.2, 0.6), Vector2(2.6, 1.0), Vector2(0.4, -3.0), Vector2(0.0, 3.0)]
	for k: int in _squad._world_positions.size():
		_squad._world_positions[k] = c + at[k]
	_landings()
	_roll_on()
	await tick(0.5)
	await press(&"focus")
	print("FOCUS ", Engine.get_process_frames())
	await tick(1.0)
	var spots: PackedStringArray = _opt("aims", "4:-3,-3:-4,3:3").split(",")
	for k: int in learned.size():
		await aim(int(who[k]), learned[k], Vector2(float(spots[k].get_slice(":", 0)), float(spots[k].get_slice(":", 1))), 0.6)
	await press(&"focus")
	print("RAFFICA ", Engine.get_process_frames())
	await tick(float(_opt("after", "7")))
	_roll_off()


var _from: int = 0

func _landings() -> void:
	_time.shot_landed.connect(func(slot: int, m: TechniqueData, _a: Vector2, _b: Vector2, _c: Vector2) -> void: print("COLPO ", Engine.get_process_frames(), " ", m.display_name))


func _roll_on() -> void:
	_from = Engine.get_process_frames()
	if _pics.is_empty():
		RenderingServer.render_loop_enabled = true
	else:
		_snap.call_deferred()


var _snapping: bool = true

func _snap() -> void:
	while _snapping:
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [_pics, _opt("as", _what), _nn], 0.85)
		_nn += 1
		RenderingServer.render_loop_enabled = false
		await _frames(_step_)


func _roll_off() -> void:
	_snapping = false
	print("TAGLIO ", _what, " ", _from + 2, " ", Engine.get_process_frames())
	RenderingServer.render_loop_enabled = false


# --- Il patto, da vicino ---

func take_pact() -> void:
	var c: Vector2 = spot()
	_mark = c
	_alone = true
	await _put(c + Vector2(float(_opt("tx", "-2.6")), float(_opt("tz", "-1.3"))))
	_disarm()
	($Main/CombatSystem as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var kind: EnemyData = null
	for one: EnemyData in _horde.enemy_types:
		if one.elite and one.resource_path.get_file() == "%s_elite.tres" % _opt("line", "fire"):
			kind = one
	_horde.on_elite_requested(kind)
	var id: int = _horde._elite_id[_horde._count - 1]
	_horde._pos[_horde._count - 1] = c
	var there: Array[Vector2] = [c]
	var lift: float = float(_opt("lift", "0.55"))
	var far: float = float(_opt("far", "4.6"))
	_view_ = func(t: float) -> Array:
		return [g(there[0], lift), 7.0, ease_(-6.0, 6.0, t, 8.0), far, 34.0]
	($Main/Moor as ZonesMoor).on_grass_parted(c, Vector2.DOWN, 4.2, 1.0)
	await _frames(6)
	_horde._pos[_index(id)] = c
	_horde._set_hitter(AttackInfo.SOURCE_SQUAD, null)
	_horde._apply_damage(_index(id), _horde._hp[_index(id)] * 40.0, 0, false, 1.0, false)
	_horde._set_hitter(AttackInfo.SOURCE_NONE, null)
	for n: int in 400:
		if _index(id) < 0 or _horde._return[_index(id)] == Horde.Return.DONE:
			break
		if n == 20:
			_tt = 0.0
			_roll_on()
		await get_tree().process_frame
	var returns: EliteReturn = $Main/EliteReturn
	there[0] = returns.figure_of(id).place()
	_mark = there[0]
	print("PICCOLO ", Engine.get_process_frames())
	_tt = 0.0
	await tick(float(_opt("wait", "2.6")))
	print("PATTO ", Engine.get_process_frames())
	_pact.on_room_changed(0, _squad.monsters.size())
	await _make_pact(id, 1)
	await tick(2.6)
	_roll_off()


func _index(id: int) -> int:
	for i: int in _horde._count:
		if _horde._elite_id[i] == id:
			return i
	return -1


# --- All-Out ---

func take_allout() -> void:
	var c: Vector2 = spot()
	await _put(c)
	band(c, sector(700, Vector2.UP, 360.0, 5.0, 24.0), true, 0.3)
	await _frames(70)
	for name_: String in ["Hud", "Minimap", "ReserveStrip", "ZonesHud", "CameraHint", "DebugOverlay", "ZonesGiantHud"]:
		var node: CanvasLayer = _game.get_node_or_null(name_) as CanvasLayer
		if node != null:
			node.offset = Vector2(0.0, 5000.0)
	_show_ui = true
	_all_out._add_charge(1000.0)
	_roll_on()
	await tick(0.4)
	await press(&"all_out")
	print("ALLOUT ", Engine.get_process_frames())
	await tick(4.0)
	_roll_off()


func _make_pact(id: int, slot: int) -> void:
	_pact._open(id)
	await _frames(3)
	# Mai il Patto puro: porta il mostro al livello 1.
	for k: int in _pact._offers.size():
		if _pact._offers[k].effect != PactOfferData.Effect.RECRUIT_LEVEL:
			_pact.on_offer_picked(k)
			break
	await _frames(3)
	if _pact._step == PactSystem.Step.REPLACEMENT:
		_pact.on_slot_picked(slot)
		await _frames(3)
	if _pact._step == PactSystem.Step.MOVES:
		var line: MonsterData = _horde.enemy_types[_horde._type[_index(id)]].monster
		var moves: Array[TechniqueData] = []
		moves.assign(line.start_move_choices().slice(0, _pact.move_pick_count(_horde.enemy_types[_horde._type[_index(id)]])))
		_pact.on_moves_picked(moves)


# --- Il secondo trailer: riprese con l'interfaccia vera -----------------------------------------

func _away(names: PackedStringArray) -> void:
	for name_: String in names:
		var node: CanvasLayer = _game.get_node_or_null(name_) as CanvasLayer
		if node != null:
			node.offset = Vector2(0.0, 5000.0)


func _clean_hud() -> void:
	_away(["CameraHint", "DebugOverlay"])
	for one: Node in _game.get_node("Hud").find_children("*", "HudPrompt", true, false):
		(one as CanvasItem).self_modulate.a = 0.0
		(one as CanvasItem).position.y += 4000.0


func _fire_line(ways: Array, seconds: float) -> void:
	for way: Vector2 in ways:
		go(way)
		await tick(seconds)
	go(Vector2.ZERO)


# La fila al tramonto: i mostri passano, sempre piu' svelti.
func take_first() -> void:
	RenderingServer.render_loop_enabled = false
	await _frames(40)
	_roll_on()
	await _frames(50)
	for k: int in int(_opt("steps", "20")):
		await _key(KEY_D)
		await _frames(maxi(44 - k * 4, 5))
	await _frames(60)
	_roll_off()


# Una partita com'e': lui corre, loro combattono.
func take_play() -> void:
	var c: Vector2 = spot()
	await _put(c)
	_show_ui = true
	_hidden = []
	_clean_hud()
	for n: int in 9:
		var out: Vector2 = Vector2.from_angle(n * TAU / 9.0 + 0.3)
		band(c + out * (13.0 + 4.0 * (n % 3)), disc(int(_opt("many", "42")), 1.7), true)
	await _frames(int(_opt("wait", "80")))
	_roll_on()
	await _fire_line([Vector2(1, -0.4), Vector2(0.4, -1), Vector2(-1, -0.5), Vector2(-0.7, 0.8)], float(_opt("leg", "1.6")))
	_roll_off()


# Una reazione: i nemici hanno gia' il segno di un elemento, la mossa e' di un altro.
func take_react() -> void:
	var c: Vector2 = spot()
	_aim_from = c
	await _put(c)
	var move: TechniqueData = teach(int(_opt("who", "0")), _opt("move", "fire/flare"))
	await _frames(5)
	_away(["Minimap", "ReserveStrip", "ZonesHud", "CameraHint", "DebugOverlay"])
	_clean_hud()
	_show_ui = true
	_hidden = ["EliteBars", "MonsterBars", "TargetMarks"]
	band(c, sector(420, Vector2.UP, 360.0, 6.0, 20.0), true, 0.25)
	await _frames(int(_opt("wait", "70")))
	_disarm()
	_squad._world_positions[int(_opt("who", "0"))] = c + Vector2(-1.6, 0.8)
	var type: TypeData = load("res://data/types/%s.tres" % _opt("mark", "nature")) as TypeData
	for i: int in _horde._count:
		_horde._mark[i] = 0
		_horde._set_mark(i, _horde._type_index[type], 1.0, 1.0, 1, true)
	_landings()
	_roll_on()
	await tick(0.3)
	await press(&"focus")
	await tick(1.1)
	var a: String = _opt("aims", "3:-2.5")
	await aim(int(_opt("who", "0")), move, Vector2(float(a.get_slice(":", 0)), float(a.get_slice(":", 1))), 0.7)
	await press(&"focus")
	print("RAFFICA ", Engine.get_process_frames())
	await tick(float(_opt("after", "3.6")))
	_roll_off()


# Il patto intero: la bestia corrotta, cade, il prezzo, i colori.
func take_deal() -> void:
	var c: Vector2 = spot()
	_mark = c
	_alone = true
	await _put(c + Vector2(float(_opt("tx", "-2.6")), float(_opt("tz", "-1.3"))))
	_disarm()
	($Main/CombatSystem as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var kind: EnemyData = null
	for one: EnemyData in _horde.enemy_types:
		if one.elite and one.resource_path.get_file() == "%s_elite.tres" % _opt("line", "earth"):
			kind = one
	_horde.on_elite_requested(kind)
	var id: int = _horde._elite_id[_horde._count - 1]
	_horde._pos[_horde._count - 1] = c
	var there: Array[Vector2] = [c]
	var closer: Array[float] = [0.0]
	_view_ = func(t: float) -> Array:
		closer[0] += (1.0 if _horde._count > 0 and there[0] != c else 0.0) / 60.0
		var k: float = smoothstep(0.0, 1.0, clampf(closer[0] / 1.2, 0.0, 1.0))
		return [g(there[0], lerpf(1.5, 0.6, k)), lerpf(5.0, 7.0, k), ease_(-8.0, 8.0, t, 9.0), lerpf(float(_opt("wide", "9.0")), float(_opt("far", "4.6")), k), 34.0]
	($Main/Moor as ZonesMoor).on_grass_parted(c, Vector2.DOWN, 5.5, 1.0)
	_show_ui = true
	_hidden = ["EliteBars", "MonsterBars", "TargetMarks", "HitEffects"]
	_away(["Hud", "Minimap", "ReserveStrip", "ZonesHud", "CameraHint", "DebugOverlay"])
	await _frames(20)
	_horde._pos[_index(id)] = c
	_tt = 0.0
	_roll_on()
	await tick(1.4)
	print("CADE ", Engine.get_process_frames())
	_horde._pos[_index(id)] = c
	_horde._set_hitter(AttackInfo.SOURCE_SQUAD, null)
	_horde._apply_damage(_index(id), _horde._hp[_index(id)] * 40.0, 0, false, 1.0, false)
	_horde._set_hitter(AttackInfo.SOURCE_NONE, null)
	for n: int in 400:
		if _index(id) < 0 or _horde._return[_index(id)] == Horde.Return.DONE:
			break
		await get_tree().process_frame
	there[0] = ($Main/EliteReturn as EliteReturn).figure_of(id).place()
	_mark = there[0]
	print("PICCOLO ", Engine.get_process_frames())
	await tick(1.5)
	print("PATTO ", Engine.get_process_frames())
	_pact.on_room_changed(int(_opt("room", "1")), _squad.monsters.size())
	_pact._open(id)
	await tick(1.5)
	for k: int in [1, 2, 0]:
		_pact_screen.look_at_choice(k)
		await tick(0.75)
	for k: int in _pact._offers.size():
		if _pact._offers[k].effect != PactOfferData.Effect.RECRUIT_LEVEL:
			_pact.on_offer_picked(k)
			break
	print("PREZZO ", Engine.get_process_frames())
	await tick(float(_opt("moves", "1.3")))
	if _pact._step == PactSystem.Step.REPLACEMENT:
		_pact.on_slot_picked(1)
		await _frames(3)
	if _pact._step == PactSystem.Step.MOVES:
		var line: MonsterData = _horde.enemy_types[_horde._type[_index(id)]].monster
		var moves: Array[TechniqueData] = []
		moves.assign(line.start_move_choices().slice(0, _pact.move_pick_count(_horde.enemy_types[_horde._type[_index(id)]])))
		_pact.on_moves_picked(moves)
	print("STRETTO ", Engine.get_process_frames())
	_tt = 4.0
	await tick(3.0)
	_roll_off()


# L'armatura si monta, lui ci si tuffa dentro, si parte. Da vicino.
func take_mount() -> void:
	var c: Vector2 = spot()
	await _put(c)
	var k: int = int(_opt("who", "0"))
	_disarm()
	($Main/Moor as ZonesMoor).on_grass_parted(c, Vector2.DOWN, 5.5, 1.0)
	_solo = k
	_squad._offsets[k] = Vector2(-3.4, 1.0)
	_squad._world_positions[k] = c + Vector2(-3.4, 1.0)
	_view_ = func(t: float) -> Array:
		return [g(_at(), 1.0), 6.0, 180.0 + float(_opt("side", "150")) + ease_(0.0, 26.0, t, 4.0), ease_(6.2, 5.2, t, 3.0), 36.0]
	go(Vector2.RIGHT)
	await _frames(16)
	go(Vector2.ZERO)
	await _frames(20)
	_tt = 0.0
	_roll_on()
	await tick(0.25)
	await _key((KEY_1 + k) as Key)
	await tick(1.5)
	go(Vector2.RIGHT)
	await tick(1.6)
	_roll_off()
	go(Vector2.ZERO)


# Al galoppo dentro l'orda con l'interfaccia, ogni elemento a modo suo.
func take_gait() -> void:
	var c: Vector2 = spot()
	await _put(c)
	_show_ui = true
	_hidden = []
	_clean_hud()
	var way: Vector2 = Vector2.UP.rotated(deg_to_rad(float(_opt("way", "90"))))
	await _mount((KEY_1 + int(_opt("who", "0"))) as Key)
	go(way)
	await _frames(110)
	for n: int in 5:
		band(_at() + way * (15.0 + n * 11.0), disc(60, 1.2), true)
	await _frames(10)
	_roll_on()
	await tick(float(_opt("secs", "3.4")))
	_roll_off()
	go(Vector2.ZERO)


# La luna rossa: lui di spalle, piccolo, e gli occhi tutto attorno.
func take_moon() -> void:
	var c: Vector2 = spot()
	var way: Vector2 = Vector2.UP.rotated(deg_to_rad(float(_opt("way", "0"))))
	await _put(c)
	_disarm()
	_day.on_moon_changed(true)
	_event_view.on_moon_changed(true)
	band(c, sector(520, way, 190.0, 9.0, 34.0), false, 0.6)
	_view_ = func(t: float) -> Array:
		return [g(_at(), 1.3), ease_(16.0, 9.0, t, 5.0), toward(way) + ease_(16.0, -8.0, t, 5.0), ease_(13.0, 8.0, t, 5.0), 42.0]
	await _frames(150)
	_tt = 0.0
	await roll(5.0)


# Sotto il temporale: pioggia e fulmini sull'orda.
func take_storm() -> void:
	var c: Vector2 = spot()
	var way: Vector2 = Vector2.UP.rotated(deg_to_rad(float(_opt("way", "0"))))
	await _put(c)
	_disarm()
	_moor.on_storm_moved(c, 70.0, 1.0)
	band(c, sector(420, way, 220.0, 8.0, 30.0), true, 0.3)
	_view_ = func(t: float) -> Array:
		return [g(_at(), 1.3), 14.0, toward(way) + ease_(-14.0, 10.0, t, 5.0), ease_(12.0, 9.0, t, 5.0), 42.0]
	_storm.debug_place(c)
	await _frames(100)
	_tt = 0.0
	_storm._next = 0.1
	await roll(5.0)


# --- Il trailer rifatto (la seconda versione) -----------------------------------------------------

# Una squadra qualunque, coi nomi dei file: --team=ghepardo,rana --passives=testimone,- --class=0|1|2
func _pick_team() -> void:
	var select: ZonesSquadSelect = $Main/SquadSelect as ZonesSquadSelect
	var team: Array[MonsterData] = []
	var passives: Array[PassiveData] = []
	var moves: Array = []
	var asked: PackedStringArray = _opt("passives", "").split(",")
	var names: PackedStringArray = _opt("team", "").split(",")
	for k: int in names.size():
		var one: MonsterData = load("res://data/monsters/%s.tres" % names[k]) as MonsterData
		team.append(one)
		var path: String = "res://data/passives/%s.tres" % (asked[k] if k < asked.size() else "-")
		passives.append(load(path) as PassiveData if ResourceLoader.exists(path) else null)
		moves.append(one.first_start_moves(2))
	select._picked_class = int(_opt("class", "1"))
	select.on_squad_ready(team, passives, moves)
	select.visible = false
	select.stage().close()  # lo schedario spegne il mondo dietro di se': qui la schermata non si chiude da sola


func _wipe() -> void:
	for n: int in range(950, _bnd + 1):
		_horde.on_band_ordered(n, false)
	_horde._count = 0


# Una mossa dietro l'altra, ognuna col suo mostro davanti e la telecamera bassa accanto a lui.
# --list=chi:mossa:distanza:verso:lato:quanto lontano,...
func take_moves() -> void:
	var c: Vector2 = spot()
	_disarm()
	_hidden = ["EliteBars", "MonsterBars", "TargetMarks"]
	if _opt("numbers", "0") == "0":
		_hidden.append("HitEffects")
	_landings()
	var k: int = 0
	for word: String in _opt("list", "").split(",", false):
		var p: PackedStringArray = word.split(":")
		var who: int = int(p[0])
		var reach: float = float(p[2])
		var way: Vector2 = Vector2.UP.rotated(deg_to_rad(float(p[3])))
		var side: float = float(p[4])
		var far: float = float(p[5])
		var at: Vector2 = c
		var up: float = float(p[6]) if p.size() > 6 else 1.0
		_wipe()
		await _put(at - way * 5.0 + way.orthogonal() * 3.0 * signf(side))
		var slot: int = -1
		teach(who, p[1])
		await _frames(2)
		for j: int in _squad._techniques.size():
			if _squad._technique_owner[j] == who and _squad._techniques[j].source_file().resource_path.ends_with(p[1] + ".tres"):
				slot = j
		var live: TechniqueData = _squad._techniques[slot]
		_solo = who if _opt("solo", "1") == "1" else -1
		_place_them(who, at)
		var mark: String = p[7] if p.size() > 7 else ""
		var bush: Vector2 = Vector2.INF
		if not _opt("bush", "").is_empty():
			bush = at + way * float(_opt("bush", "5"))
			($Main/CombatSystem as CombatSystem)._place_trap(bush, 1.0, load("res://data/moves/signatures/bear_trap.tres") as TechniqueData, AttackInfo.new(1.0, load("res://data/types/earth.tres") as TypeData, false))
		band(at, sector(int(_opt("many", "60")), way, 150.0, 2.4, maxf(reach + 5.0, 8.5)), false, 0.35)
		for i: int in _horde._count:
			if i % 3 != 0:
				_horde._hp[i] = 3.0
			if _horde._pos[i].distance_to(at) < 1.9:
				_horde._pos[i] = at + at.direction_to(_horde._pos[i]) * 2.1
		if not mark.is_empty():
			var type: TypeData = load("res://data/types/%s.tres" % mark) as TypeData
			for i: int in _horde._count:
				_horde._mark[i] = 0
				_horde._set_mark(i, _horde._type_index[type], 1.0, 1.0, 1, true)
				_horde._hp[i] = 60.0
		_view_ = func(t: float) -> Array:
			var turn: float = side + ease_(-7.0, 7.0, t, 1.6) * signf(side)
			return [g(at + way * reach * 0.4, up), float(_opt("tilt", "12")), toward(way) + turn, ease_(far * 1.06, far * 0.94, t, 1.6), 38.0, float(_opt("roll", "0")) * signf(side)]
		($Main/Moor as Node).call("on_grass_parted", at, -way.rotated(deg_to_rad(side * -1.0)), far, 1.0)
		for n: int in 14:
			_place_them(who, at)
			await _frames(1)
		_tt = 0.0
		var from: int = Engine.get_process_frames()
		_film_for.call_deferred(int(_opt("frames", "96")))
		for n: int in int(_opt("pre", "10")):
			await _frames(1)
			_place_them(who, at)
		_squad._held[who] = 0
		_squad._cooldown_left[slot] = 0.0
		_squad._launch_timer = 0.0
		if not _squad._gauges == null and _squad.monsters[who].gauge != null:
			_squad._gauges._put(who, _squad._gauges.maximum(who))
		var a: Vector2 = at
		var b: Vector2 = at
		match live.shape:
			TechniqueData.Shape.CIRCLE:
				a = at + way * reach
				b = a
			TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
				b = at + way * maxf(live.attack_range, 1.0)
		for mate: String in _opt("mates", "").split(",", false):
			_squad._held[int(mate.get_slice(":", 0))] = 0
		_squad.on_technique_confirmed(slot, a, b)
		print("MOSSA ", p[1], " ", live.display_name, " ", _squad.monsters[who].name_at(_squad._stages[who] if &"_stages" in _squad else 0), " ", Engine.get_process_frames(), " coda ", _squad._queue_slots.size())
		while Engine.get_process_frames() < from + int(_opt("frames", "96")) + 3:
			await get_tree().process_frame
			if live.effect != TechniqueData.Effect.CHAIN and _squad._dashing[who] == 0 and _opt("mates", "").is_empty() and _opt("free", "0") == "0":
				_squad._world_positions[who] = at
				_squad._hold_position[who] = at
				_squad._held[who] = 1
		print("TAGLIO %02d_%s %d %d" % [k, p[1].get_file(), from + 2, from + int(_opt("frames", "96"))])
		for n: int in 240:
			if _squad._queue_slots.is_empty() and not _time._burst_lock:
				break
			await get_tree().process_frame
		k += 1


func _place_them(who: int, at: Vector2) -> void:
	for j: int in _squad._world_positions.size():
		var here: Vector2 = at if j == who else at + Vector2(-60.0, -60.0 + j * 3.0)
		for mate: String in _opt("mates", "").split(",", false):
			if int(mate.get_slice(":", 0)) == j:
				here = at + Vector2(float(mate.get_slice(":", 1)), float(mate.get_slice(":", 2)))
		_squad._world_positions[j] = here
		_squad._hold_position[j] = here
		_squad._held[j] = 1
		_squad._attack_timer[j] = 99.0


func _film_for(count: int) -> void:
	if _pics.is_empty():
		RenderingServer.render_loop_enabled = true
		for n: int in count:
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = false
		return
	for n: int in count:
		if n % _step_ == _step_ / 2:
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [_pics, _opt("as", _what), _nn], 0.85)
			_nn += 1
			RenderingServer.render_loop_enabled = false
		await get_tree().process_frame


# Gli élite, dal basso, che vengono avanti in fila: --lines=falena,leone,rana (i nomi dei file: <linea>_elite)
func take_elites() -> void:
	var c: Vector2 = spot()
	var way: Vector2 = Vector2.UP.rotated(deg_to_rad(float(_opt("way", "0"))))
	await _put(c + way * -float(_opt("near", "7")))
	_disarm()
	_solo = 99
	($Main/EliteAttacks as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var names: PackedStringArray = _opt("lines", "falena,leone,rana").split(",")
	var ids: Array[int] = []
	for k: int in names.size():
		var kind: EnemyData = null
		for one: EnemyData in _horde.enemy_types:
			if one.elite and one.resource_path.get_file() == "%s_elite.tres" % names[k]:
				kind = one
		if kind == null:
			print("MANCA ", names[k])
			continue
		_horde.on_elite_requested(kind)
		_horde._pos[_horde._count - 1] = c + way * (3.0 + absf(k - 1) * 1.6) + way.orthogonal() * (k - (names.size() - 1) * 0.5) * float(_opt("gap", "3.4"))
		ids.append(_horde._elite_id[_horde._count - 1])
	band(c, sector(240, way, 130.0, 9.0, 24.0), true, 0.3)
	_view_ = func(t: float) -> Array:
		return [g(c + way * 1.5, 1.5), float(_opt("tilt", "5")), toward(way) + ease_(-9.0, 9.0, t, 4.0), ease_(9.5, 7.5, t, 4.0), 40.0, 2.0]
	await _frames(int(_opt("wait", "50")))
	_tt = 0.0
	await roll(float(_opt("secs", "3")))


# Nessuno resta indietro: la formica trascina dal domatore il compagno a terra.
var _seen_at: Vector2 = Vector2.INF

func take_drag() -> void:
	var c: Vector2 = spot()
	await _put(c)
	_disarm()
	var far: Vector2 = c + Vector2(float(_opt("away", "6.5")), 1.0)
	($Main/Moor as Node).call("on_grass_parted", c, Vector2.DOWN, 9.0, 1.0)
	band(c, sector(160, Vector2.UP, 190.0, 7.5, 16.0), false, 0.3)
	for k: int in _squad._world_positions.size():
		_squad._world_positions[k] = [c + Vector2(1.6, 0.6), far, c + Vector2(-1.8, 0.4)][k % 3]
		_squad._hold_position[k] = _squad._world_positions[k]
		_squad._attack_timer[k] = 99.0
		_squad._held[k] = 1
	_view_ = func(t: float) -> Array:
		var mid: Vector2 = (_squad._down_at[1] if _squad._down_at[1] != Vector2.ZERO else far).lerp(c, 0.22)
		_seen_at = mid if _seen_at == Vector2.INF else _seen_at.lerp(mid, 0.12)
		return [g(_seen_at, 0.8), float(_opt("tilt", "9")), ease_(-22.0, 12.0, t, 3.0), ease_(6.6, 5.6, t, 3.0), 38.0]
	await _frames(10)
	_squad.on_monster_knocked_out(1)
	await _frames(int(_opt("wait", "10")))
	_tt = 0.0
	await roll(float(_opt("secs", "4")))


# Salta su!: un elite sta per schiacciare un compagno, il pipistrello lo afferra e lo porta via.
func take_save() -> void:
	var c: Vector2 = spot()
	await _put(c + Vector2(-3.0, 7.0))
	_disarm()
	($Main/Moor as Node).call("on_grass_parted", c, Vector2.DOWN, 8.0, 1.0)
	var attacks: EliteAttacks = $Main/EliteAttacks
	var kind: EnemyData = null
	for one: EnemyData in _horde.enemy_types:
		if one.elite and one.resource_path.get_file() == "%s_elite.tres" % _opt("line", "elefante"):
			kind = one
	_horde.on_elite_requested(kind)
	_horde._pos[_horde._count - 1] = c + Vector2(4.4, -0.8)
	var id: int = _horde._elite_id[_horde._count - 1]
	band(c, sector(150, Vector2.UP, 170.0, 9.0, 18.0), false, 0.3)
	_place_at([c + Vector2(-2.6, 0.9), c])
	_view_ = func(t: float) -> Array:
		return [g(c + Vector2(1.0, 0.2), 1.0), float(_opt("tilt", "13")), ease_(-12.0, 4.0, t, 3.0), ease_(9.4, 8.2, t, 3.0), 38.0]
	for n: int in 45:
		_place_at([c + Vector2(-2.6, 0.9), c])
		_horde._pos[_index(id)] = c + Vector2(4.4, -0.8)
		await _frames(1)
	attacks._elites[id]["cooldown"] = INF
	_tt = 0.0
	_roll_on()
	for n: int in 20:
		_horde._pos[_index(id)] = c + Vector2(4.4, -0.8)
		await _frames(1)
	var state: Dictionary = attacks._elites[id]
	state["attack"] = 0
	state["technique"] = load("res://data/moves/earth/ground_pound.tres")
	state["dealt"] = 1.0
	state["shape"] = TechniqueData.Shape.CIRCLE
	state["a"] = PackedVector2Array([c])
	state["b"] = PackedVector2Array([c])
	state["size"] = 2.4
	state["left"] = 1.0
	print("COLPO ", Engine.get_process_frames() + 60)
	attacks.attack_telegraphed.emit(0, id, state["technique"], state["shape"], state["a"], state["b"], state["size"], 1.0)
	for n: int in 132:
		_horde._pos[_index(id)] = c + Vector2(4.4, -0.8)
		if state["left"] > float(_opt("until", "0.3")) and n < 58:
			_place_at([c + Vector2(-2.6, 0.9), c])
		elif n > 70:
			for k: int in 2:
				_squad._hold_position[k] = _squad._world_positions[k]
				_squad._held[k] = 1
		await _frames(1)
	_roll_off()


func _place_at(spots: Array) -> void:
	for k: int in _squad._world_positions.size():
		_squad._world_positions[k] = spots[k % spots.size()]
		_squad._hold_position[k] = _squad._world_positions[k]
		_squad._attack_timer[k] = 99.0
		_squad._held[k] = 1


# I luoghi, uno per volta: la costruzione in mezzo, la folla attorno, lui che ci arriva con la squadra. --list=luogo:da che parte:lontananza:altezza:inclinazione,...
func take_places() -> void:
	_disarm()
	_hidden = ["EliteBars", "MonsterBars", "TargetMarks", "HitEffects"]
	for word: String in _opt("list", "0,1,2,3,4").split(",", false):
		var p: PackedStringArray = word.split(":")
		var place: StrongholdData = _config.strongholds[int(p[0])]
		var c: Vector2 = place.center
		var way: Vector2 = Vector2.UP.rotated(deg_to_rad(float(p[1]) if p.size() > 1 else 0.0))
		var far: float = float(p[2]) if p.size() > 2 else 24.0
		var up: float = float(p[3]) if p.size() > 3 else 2.4
		var tilt: float = float(p[4]) if p.size() > 4 else 9.0
		_wipe()
		await _put(c - way * far * 0.52)
		_disarm()
		band(c, sector(int(_opt("many", "260")), way, 300.0, 6.0, 26.0), false, 0.4)
		_view_ = func(t: float) -> Array:
			return [g(c, up), tilt, toward(way) + ease_(-7.0, 9.0, t, 1.6), ease_(far, far * 0.88, t, 1.6), 42.0]
		go(way)
		await _frames(46)
		_tt = 0.0
		print("TAGLIO %s %d %d %s" % [place.display_name, Engine.get_process_frames() + 2, Engine.get_process_frames() + int(_opt("frames", "66")), place.resource_path.get_file()])
		if _pics.is_empty():
			RenderingServer.render_loop_enabled = true
			await _frames(int(_opt("frames", "66")))
			RenderingServer.render_loop_enabled = false
		else:
			await _frames(30)
			RenderingServer.render_loop_enabled = true
			await _frames(2)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [_pics, _what, _nn], 0.85)
			_nn += 1
			RenderingServer.render_loop_enabled = false
		go(Vector2.ZERO)
