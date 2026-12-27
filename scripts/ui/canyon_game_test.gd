extends Node
class_name CanyonGameTest
## Controlli del passo K2 di docs/PIANO_CANYON.md: la partita intera sul terreno del
## canyon (scenes/tests/test_canyon_game.tscn, che eredita scenes/main.tscn).
## La scena si gioca dal gioco: tasto N nella schermata della squadra.
## Si lancia da scenes/tests/test_canyon_checks.tscn, con --fixed-fps 60 e uno schermo.
## Con -- --quit-at-end si chiude da sola; --shots=<cartella> salva le schermate
## (cinque posti, dalla vista classica e nel Focus). --only=silhouette (o border, aim, blocks,
## squad, things, moves, view, shots) fa un gruppo solo: così si lanciano insieme.

## Quanti controlli ci sono: se uno script si interrompe a metà, ne mancano.
const EXPECTED_CHECKS: int = (
	29
	+ CanyonChecksAim.CHECKS
	+ CanyonChecksBlocks.CHECKS
	+ CanyonChecksSquad.CHECKS
	+ CanyonChecksThings.CHECKS
	+ CanyonChecksMoves.CHECKS
	+ CanyonChecksLeaps.CHECKS
	+ CanyonChecksView.CHECKS
	+ CanyonChecksSilhouette.CHECKS
	+ CanyonChecksShots.CHECKS
)
const GAME: String = "res://scenes/main.tscn"
const MAP: String = "res://scenes/map.tscn"
const START_KEYS: Array[Key] = [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER]
const MIN_GIVEN: int = 20
const PLAY_SECONDS: float = 5.0
const FEET_NEAR: float = 0.01
const MONSTER_NEAR: float = 0.05
## Per quanti secondi si guarda l'acqua, e di quanto può sbagliare la sua velocità.
const WATER_SECONDS: float = 1.0
const RATE_NEAR: float = 0.005
const QUARTER: float = 90.0
## Per le schermate: quanti nemici in più in ogni posto.
const FEW: int = 30

@onready var _rig: CameraRig = get_node_or_null(^"Main/CameraRig")
@onready var _tamer: Tamer = get_node_or_null(^"Main/Tamer")
@onready var _horde: Horde = get_node_or_null(^"Main/Horde")
@onready var _squad: Squad = get_node_or_null(^"Main/Squad")
@onready var _arena: Arena = get_node_or_null(^"Main/Arena")
@onready var _time: TimeSystem = get_node_or_null(^"Main/TimeSystem")
@onready var _map: MapTerrain = get_node_or_null(^"Main/Map")
@onready var _props: MapProps = get_node_or_null(^"Main/Map/Props")
@onready var _terrain: TerrainData = _tamer.terrain if _tamer != null else null

var _checks: int = 0
var _failures: int = 0
var _shots_folder: String = ""
var _only: String = ""
# Secondi veri passati, e secondi visti dall'acqua.
var _clock: float = 0.0
var _water_clock: float = 0.0
var _water_last: float = 0.0
# Guardati a ogni fotogramma, dopo tutti gli altri.
var _watching: bool = false
var _monsters_off: float = 0.0
var _monsters_seen: int = 0


func _ready() -> void:
	process_priority = 200
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots_folder = arg.trim_prefix("--shots=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	# Senza scena, o senza mappa, si dice e ci si chiude: non si resta appesi.
	if _map == null or _terrain == null:
		set_process(false)
		_check("la partita ha il terreno e la mappa", false)
		_finish()
		return
	_run.call_deferred()


func _process(delta: float) -> void:
	_clock += delta
	if _map.water_period() > 0.0:
		_water_clock += fposmod(_map.water_time() - _water_last, _map.water_period())
		_water_last = _map.water_time()
	if not _watching:
		return
	_monsters_seen = _squad._views.size()
	for view: Node3D in _squad._views:
		var ground: float = _terrain.height_at(_flat(view.global_position))
		_monsters_off = maxf(_monsters_off, absf(view.global_position.y - ground))


func _run() -> void:
	_tamer.hp_changed.connect(func(hp: int, max_hp: int) -> void:
		if hp < max_hp * 0.6:
			_tamer.on_heal_requested.call_deferred(1.0))
	# Niente esperienza: una schermata di livello aperta a caso fermerebbe la prova.
	for system: Node in [$Main/ProgressionSystem, $Main/MonsterLevels]:
		for link: Dictionary in system.get_incoming_connections():
			if (link["signal"] as Signal).get_name() in [&"enemies_defeated", &"enemies_defeated_by"]:
				(link["signal"] as Signal).disconnect(link["callable"])
	_terrain_checks()
	_ground_checks()
	_start_checks()
	_game_checks()
	await _frames(5)
	for code: Key in START_KEYS:
		await _key(code)
	await _play_checks()
	await _water_checks()
	await _turn_checks()
	if _wants("border"):
		await CanyonChecksBorder.run(self)
	if _wants("aim"):
		await CanyonChecksAim.run(self)
	if _wants("blocks"):
		await CanyonChecksBlocks.run(self)
	if _wants("squad"):
		await CanyonChecksSquad.run(self)
	if _wants("things"):
		await CanyonChecksThings.run(self)
	if _wants("moves"):
		await CanyonChecksMoves.run(self)
	if _wants("view"):
		await CanyonChecksView.run(self)
	if _wants("silhouette"):
		await CanyonChecksSilhouette.run(self)
	# Per ultimi: i controlli dei proiettili lasciano l'orda vuota.
	if _wants("shots"):
		await CanyonChecksShots.run(self)
	if not _shots_folder.is_empty():
		await _take_shots()
	_finish()


func _wants(group: String) -> bool:
	return _only.is_empty() or _only == group


# Tutti sullo stesso terreno, quello di una mappa.
func _terrain_checks() -> void:
	var given: int = 0
	var without: PackedStringArray = PackedStringArray()
	for node: Node in $Main.get_children():
		if &"terrain" in node:
			if node.get(&"terrain") == _terrain:
				given += 1
			else:
				without.append(node.name)
	_check("tutti i sistemi hanno lo stesso rilievo", given > MIN_GIVEN and without.is_empty(),
			"%d; senza: %s" % [given, ", ".join(without)])
	_check("il rilievo è quello della mappa disegnata", _terrain != null and _terrain.shape != null
			and _terrain.shape == _map.map.shape)


# Pavimento e cielo li porta la mappa, il sole resta quello dell'arena.
func _ground_checks() -> void:
	# Il bivacco della pausa ha un cielo suo, in un mondo a parte: qui conta quello della partita.
	var skies: Array[Node] = $Main.find_children("*", "WorldEnvironment", true, false).filter(func(sky: Node) -> bool: return sky.get_viewport() == get_viewport())
	_check("un cielo solo, quello della mappa", skies.size() == 1 and _map.is_ancestor_of(skies[0]), "%d" % skies.size())
	var tiles: int = int(_arena.mesh is PlaneMesh)
	for child: Node in _arena.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).mesh is PlaneMesh:
			tiles += 1
	_check("il pavimento a griglia non c'è", tiles == 0, "%d lastre" % tiles)
	_check("il terreno della mappa c'è", _map.triangle_count() > 0, "%d triangoli" % _map.triangle_count())
	_check("il sole c'è ancora", _arena.find_children("*", "DirectionalLight3D", true, false).size() == 1)


func _start_checks() -> void:
	var start: Vector2 = _terrain.shape.start
	var ground: float = _terrain.height_at(start)
	_check("il domatore parte dove dice la mappa", _flat(_tamer.global_position).distance_to(start) < FEET_NEAR,
			"%s" % _tamer.global_position)
	_check("coi piedi sul terreno, sotto lo zero", absf(_tamer.global_position.y - ground) < FEET_NEAR and ground < 0.0,
			"%.3f, terreno %.3f" % [_tamer.global_position.y, ground])


# La partita vera non sa niente della mappa.
func _game_checks() -> void:
	var state: SceneState = (load(GAME) as PackedScene).get_state()
	var found: int = 0
	for i: int in state.get_node_count():
		var inside: PackedScene = state.get_node_instance(i)
		if state.get_node_name(i) == &"Map" or (inside != null and inside.resource_path == MAP):
			found += 1
	_check("la partita vera non ha la mappa", state.get_node_count() > 0 and found == 0)


func _play_checks() -> void:
	_watching = true
	await _seconds(PLAY_SECONDS)
	_watching = false
	_check("i mostri hanno i piedi sul terreno", _monsters_seen > 0 and _monsters_off < MONSTER_NEAR,
			"%d mostri, scarto massimo %.3f" % [_monsters_seen, _monsters_off])
	_check("i nemici arrivano", _horde._count > 0, "%d vivi" % _horde._count)


# L'acqua va col tempo del gioco: piena fuori dal Focus, a un decimo dentro.
func _water_checks() -> void:
	var normal: float = await _water_rate()
	await _key(KEY_SPACE)
	var slow: float = await _water_rate()
	var focused: bool = _time.focus_active
	await _key(KEY_SPACE)
	_check("l'acqua va col tempo del gioco", absf(normal - _time.config.normal_speed) < RATE_NEAR, "%.3f" % normal)
	_check("nel Focus rallenta col gioco", focused and absf(slow - _time.config.focus_speed) < RATE_NEAR, "%.3f" % slow)


func _turn_checks() -> void:
	await _seconds(1.0)
	var before: Basis = _prop_basis()
	_look_turned(QUARTER)
	await _seconds(1.0)
	var turned: float = rad_to_deg(before.x.angle_to(_prop_basis().x))
	_check("gli oggetti della mappa girano con la telecamera", absf(turned - QUARTER) < 1.0
			and _prop_basis().is_equal_approx(CameraConfig.sprite_basis(_rig._tilt, _rig._turn)), "%.1f gradi" % turned)
	_look_turned(-QUARTER)
	await _seconds(1.0)


# --- Schermate --------------------------------------------------------------------

func _take_shots() -> void:
	var spots: Dictionary[String, Vector2] = _shot_spots()
	for title: String in spots:
		_put_tamer(spots[title])
		_horde.spawn(FEW)
		await _seconds(2.0)
		print("  %s: %s, quota %.2f" % [title, spots[title], _tamer.global_position.y])
		await _shot(title + "_classica")
		await _key(KEY_SPACE)
		await _seconds(1.0)
		await _shot(title + "_focus")
		await _key(KEY_SPACE)
		await _seconds(1.0)


# I posti da guardare, cercati sulla mappa: partenza, un guado, il punto più profondo del
# letto del torrente, contro il bordo a nord, il punto di controllo più alto del campo.
func _shot_spots() -> Dictionary[String, Vector2]:
	var shape: MapShape = _terrain.shape
	var bed: Vector2 = shape.start
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.WATER:
			continue
		for p: Vector2 in obstacle.points:
			if not shape.is_outside(p) and shape.height_at(p) < shape.height_at(bed):
				bed = p
	var high: Vector2 = shape.start
	for p: Vector2 in shape.probe_points:
		if not shape.is_outside(p) and shape.height_at(p) > shape.height_at(high):
			high = p
	var edge: Vector2 = shape.nearest_inside(Vector2(shape.bounds().get_center().x, shape.bounds().position.y))
	return {"partenza": shape.start, "guado": shape.fords[0], "letto": bed, "bordo": edge, "altura": high}


func _put_tamer(at: Vector2) -> void:
	_tamer.global_position = TerrainData.ground(_terrain, at)
	_tamer._stand_on_ground()
	_tamer.position_changed.emit(_tamer.global_position)


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shots_folder.path_join(title + ".png"))


# --- Aiuti ------------------------------------------------------------------------

func _look_turned(degrees: float) -> void:
	_rig.on_looked(Vector2(-degrees / _rig.free_config.turn_per_pixel, 0.0))


# Com'è girato un oggetto della mappa: riletto da quello che si disegna, se c'è uno schermo.
func _prop_basis() -> Basis:
	if DisplayServer.get_name() == "headless":
		return _props.prop_transform(0).basis
	return _props.drawn_transform(0).basis


# Quanti secondi vede l'acqua per ogni secondo vero.
func _water_rate() -> float:
	var clock: float = _clock
	var water: float = _water_clock
	await _seconds(WATER_SECONDS)
	return (_water_clock - water) / (_clock - clock)


func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s %s" % ["ok" if ok else "NO", what, detail])


func _finish() -> void:
	var ok: bool = _failures == 0 and (_checks == EXPECTED_CHECKS or not _only.is_empty())
	if ok:
		print("Canyon nel gioco: tutto come previsto (%d controlli)." % _checks)
	elif _failures == 0:
		print("Canyon nel gioco: non va: fatti %d controlli su %d." % [_checks, EXPECTED_CHECKS])
	else:
		print("Canyon nel gioco: %d controlli, %d falliti." % [_checks, _failures])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if ok else 1)


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _seconds(seconds: float) -> void:
	var end: float = _clock + seconds
	while _clock < end:
		await get_tree().process_frame


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)
