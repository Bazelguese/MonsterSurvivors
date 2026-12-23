class_name ZonesChecks
extends Node
## I controlli della prova sulla brughiera (docs/PIANO_ZONE.md, prova 1). Si lancia
## da scenes/tests/test_zones_checks.tscn, con --headless --fixed-fps 60 e, dopo --:
## --only=ground|ride|war (senza: tutti), --quit-at-end. Con uno schermo,
## --only=shots --shots=<cartella> --part=0..5 salva le schermate da guardare.

const START_KEYS: Array[Key] = [KEY_X, KEY_1, KEY_2, KEY_3, KEY_ENTER]
const EXPECTED: Dictionary[String, int] = {"ground": 9, "ride": 11, "war": 15, "shots": 0}
const MAX_SLOPE: float = 30.0
const MAX_STEP: float = 1.5

@onready var _game: Node = $Main
@onready var _tamer: Tamer = $Main/Tamer
@onready var _rig: CameraRig = $Main/CameraRig
@onready var _horde: ZonesHorde = $Main/Horde
@onready var _squad: Squad = $Main/Squad
@onready var _war: ZonesWar = $Main/ZonesWar
@onready var _ride: ZonesRide = $Main/ZonesRide
@onready var _hud: ZonesHud = $Main/ZonesHud
@onready var _moor: ZonesMoor = $Main/Moor
@onready var _config: ZonesConfig = _war.config

var _only: String = ""
var _shots: String = ""
var _part: int = 0
var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
		elif arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--part="):
			_part = int(arg.trim_prefix("--part="))
	_run.call_deferred()


func _run() -> void:
	# Il domatore non muore e nessuno prende esperienza: niente ferma la prova.
	_tamer.hp_changed.connect(func(hp: int, max_hp: int) -> void:
		if hp < max_hp * 0.6:
			_tamer.on_heal_requested.call_deferred(1.0))
	for system: Node in [$Main/ProgressionSystem, $Main/MonsterLevels]:
		for link: Dictionary in system.get_incoming_connections():
			if (link["signal"] as Signal).get_name() in [&"enemies_defeated", &"enemies_defeated_by"]:
				(link["signal"] as Signal).disconnect(link["callable"])
	await _frames(5)
	for code: Key in START_KEYS:
		await _key(code)
	await _frames(5)
	var wanted: int = 0
	for group: String in EXPECTED:
		if _only == group or (_only.is_empty() and group != "shots"):
			wanted += EXPECTED[group]
			await call("_%s_checks" % group)
	if _checks != wanted:
		_check("i controlli sono tutti", false, "%d su %d" % [_checks, wanted])
	print("PROVA BRUGHIERA: %d controlli, %d sbagliati" % [_checks, _failures])
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _failures > 0 else 0)


# --- La terra ---------------------------------------------------------------------------

func _ground_checks() -> void:
	var terrain: TerrainData = _tamer.terrain
	var arena: ArenaConfig = _tamer.arena
	var without: PackedStringArray = PackedStringArray()
	for node: Node in _game.get_children():
		if (&"terrain" in node and node.get(&"terrain") != terrain) or (&"arena" in node and node.get(&"arena") != arena):
			without.append(node.name)
	_check("tutti i sistemi hanno la brughiera e la sua misura", without.is_empty(), ", ".join(without))
	_check("il rilievo copre tutta la mappa, da 480", arena.size == 480.0 and terrain.size >= arena.size, "%s" % terrain.size)
	var steep: float = 0.0
	var side: int = int(arena.size)
	for z: int in range(-side / 2, side / 2, 2):
		for x: int in range(-side / 2, side / 2, 2):
			var at: Vector2 = Vector2(x, z)
			var here: float = terrain.height_at(at)
			steep = maxf(steep, maxf(absf(terrain.height_at(at + Vector2.RIGHT) - here), absf(terrain.height_at(at + Vector2.DOWN) - here)))
	_check("nessun pendio oltre 30 gradi", rad_to_deg(atan(steep)) <= MAX_SLOPE, "%.1f" % rad_to_deg(atan(steep)))
	var worst: float = 0.0
	for place: StrongholdData in _config.strongholds:
		for n: int in 400:
			worst = maxf(worst, absf(terrain.height_at(place.center + Vector2.from_angle(n * 2.4) * place.radius * sqrt(n / 400.0))))
	_check("le roccaforti sono quasi in piano", worst <= MAX_STEP, "%.2f" % worst)
	_check("tre roccaforti con eserciti da 600, 700 e 800", _war.army(0) == 600 and _war.army(1) == 700 and _war.army(2) == 800)
	_check("dura 20 minuti", $Main/RunSystem.wave.duration_seconds == 1200.0)
	var apart: float = 1000.0
	for a: int in 3:
		apart = minf(apart, _config.strongholds[a].center.distance_to(_config.lair))
		for b: int in a:
			apart = minf(apart, _config.strongholds[a].center.distance_to(_config.strongholds[b].center))
	_check("i luoghi non si toccano", apart > 80.0, "%.0f" % apart)
	_check("si parte al centro, lontani dai nemici", _at().length() < 1.0 and _horde._count == 0, "%d nemici" % _horde._count)
	await _put(Vector2(300.0, 0.0))
	await _walk(Vector2.RIGHT, 20)
	_check("dal bordo non si esce", _at().x <= 240.0, "%.1f" % _at().x)


# --- La sella ---------------------------------------------------------------------------

func _ride_checks() -> void:
	var refused: Array[String] = []
	_ride.refused.connect(func(why: String) -> void: refused.append(why))
	await _put(Vector2(60.0, 60.0))
	var foot: float = await _speed(Vector2.RIGHT, 20)
	_check("a piedi va a 6", absf(foot - 6.0) < 0.2, "%.2f" % foot)
	await _mount(KEY_1)
	var first: int = _ride.mounted()
	_check("1 fa salire sul primo mostro", first == 0 and _tamer._body.position.y > 1.0, "corpo a %.2f" % _tamer._body.position.y)
	var start: float = await _speed(Vector2.LEFT, 6)
	await _walk(Vector2.LEFT, int(_config.momentum_seconds * 60.0) + 10)
	var full: float = await _speed(Vector2.LEFT, 20)
	_check("parte da 8 e arriva a 12", absf(start - 8.0) < 0.4 and absf(full - 12.0) < 0.2 and _ride.momentum() >= 1.0, "%.2f, %.2f" % [start, full])
	var beast: Vector2 = _squad._world_positions[first]
	_check("il mostro sta sotto al domatore", beast.distance_to(_at()) < 0.3, "%.2f" % beast.distance_to(_at()))
	# Chi sta davanti vola via, ed è contato come colpito dal mostro.
	var hit: Array[int] = [0]
	_horde.trampled.connect(func(count: int, _center: Vector2) -> void: hit[0] += count)
	_disarm()
	_horde.on_band_wanted(50, _at() + Vector2(-7.0, 0.0), _crowd(8, 1.2), null, 0.0, 0.0)
	await _walk(Vector2.LEFT, 50)
	_check("a slancio pieno travolge chi ha davanti", hit[0] >= 6, "%d su 8" % hit[0])
	await _frames(15)
	_check("fermandosi lo slancio finisce", _ride.momentum() == 0.0)
	await _mount(KEY_2)
	_check("2 cambia mostro", _ride.mounted() == 1)
	await _mount(KEY_2)
	_check("lo stesso tasto fa scendere", _ride.mounted() == -1 and absf(_tamer._body.position.y - 0.8) < 0.01 and absf(await _speed(Vector2.UP, 10) - 6.0) < 0.3)
	# La carica d'ingresso: si arriva al galoppo da est del Cerchio.
	var place: StrongholdData = _config.strongholds[0]
	await _put(place.center + Vector2(place.radius + 42.0, 0.0))
	await _mount(KEY_1)
	hit[0] = 0
	await _walk(Vector2.LEFT, 185)
	var before: int = hit[0]
	for k: int in 120:
		if _ride.mounted() < 0:
			break
		await _walk(Vector2.LEFT, 1)
	await _frames(2)
	_check("entrando si scende, e la carica stende chi aspettava", _ride.mounted() == -1 and hit[0] - before >= 5, "%d travolti" % (hit[0] - before))
	refused.clear()
	await _mount(KEY_1)
	_check("in terra nemica non si sale", _ride.mounted() == -1 and refused.size() == 1, ", ".join(refused))
	# Nel Focus i tasti 1-4 servono ad altro.
	await _put(Vector2(60.0, 60.0))
	_ride.on_choosing_changed(true)
	await _mount(KEY_1)
	_ride.on_choosing_changed(false)
	_check("mentre si sceglie i tasti non fanno salire", _ride.mounted() == -1)


# --- Gli eserciti --------------------------------------------------------------------------

func _war_checks() -> void:
	var freed: Array[int] = []
	var kills: Array[int] = [0]
	_war.stronghold_freed.connect(func(index: int) -> void: freed.append(index))
	_horde.band_lost.connect(func(_band: int, amount: int) -> void: kills[0] += amount)
	_disarm()
	var oak: StrongholdData = _config.strongholds[1]
	await _put(oak.center + Vector2(0.0, oak.radius + 18.0))
	await _frames(60)
	_check("avvicinandosi l'esercito si schiera, ma solo una parte", _war.in_field(1) == oak.field and _war.army(1) == 700, "%d in campo, %d in tutto" % [_war.in_field(1), _war.army(1)])
	await _frames(60)
	var out: float = 0.0
	for i: int in _horde._count:
		if _horde._band[i] == 1:
			out = maxf(out, _horde._pos[i].distance_to(oak.center))
	_check("finché non si entra tengono il posto", out < oak.radius + 3.0, "il più lontano a %.1f" % out)
	kills[0] = 0
	_horde.on_trample_requested(oak.center + Vector2(0.0, 18.0), Vector2.UP, 6.0, 1000.0, 0)
	await _frames(4)
	_check("ogni battuto scala il numero", kills[0] > 5 and _war.army(1) == 700 - kills[0], "%d battuti, ne restano %d" % [kills[0], _war.army(1)])
	await _frames(150)
	_check("i posti vuoti si riempiono", _war.in_field(1) == oak.field, "%d in campo" % _war.in_field(1))
	await _put(oak.center + Vector2(0.0, oak.radius - 4.0))
	await _frames(240)
	var close: int = 0
	for i: int in _horde._count:
		if _horde._pos[i].distance_to(_at()) < 14.0:
			close += 1
	_check("entrati, attaccano", close > 60, "%d vicini" % close)
	_check("le pattuglie rientrano a difendere", _patrols(1) == 0 and _patrols(0) == _config.patrols_per_stronghold)
	_check("i conti tornano", _war._alive() == _living() and _horde.band_alive(1) == _war.in_field(1), "%d contati, %d vivi" % [_war._alive(), _living()])
	var kept: int = _war.army(1)
	kills[0] = 0
	await _put(Vector2(0.0, 0.0))
	await _frames(20)
	_check("lontani spariscono, e tornano nel numero senza contare", _war.in_field(1) == 0 and _war.army(1) == kept and kills[0] == 0 and _living() == 0, "%d" % _war.army(1))
	# Una pattuglia: compare intera, e battuta scala l'esercito di casa.
	var patrol: ZonesWar.March = _war.marches()[0]
	await _put(patrol.center + Vector2(30.0, 0.0) * signf(-patrol.center.x))
	await _frames(10)
	kills[0] = 0
	var home: int = _war.army(patrol.place)
	_horde.on_trample_requested(patrol.center, Vector2.UP, 9.0, 1000.0, 0)
	await _frames(4)
	_check("una pattuglia è parte dell'esercito", kills[0] == _config.patrol_size and _war.army(patrol.place) == home - kills[0], "%d battuti" % kills[0])
	# Una colonna parte dalla tana e arriva.
	await _put(Vector2(200.0, 200.0))
	_war.debug_send_column()
	var column: ZonesWar.March = _war.marches()[-1]
	var target: int = column.place
	var had: int = _war.army(target)
	_check("una colonna di 150 parte dalla tana", column.is_column and column.size == 150 and column.center == _config.lair)
	for n: int in 200:
		_war._march(1.0)
	_check("e rinforza la roccaforte più vicina", _war.army(target) == had + 150, "%d" % _war.army(target))
	# L'ultima parte dell'esercito: libera quando il numero è zero, una volta sola.
	var stones: StrongholdData = _config.strongholds[0]
	_war.debug_set_army(0, 80)
	await _put(stones.center + Vector2(0.0, stones.radius - 5.0))
	await _frames(90)
	for n: int in 12:
		_horde.on_trample_requested(stones.center, Vector2.UP, 60.0, 1000.0, 0)
		await _frames(30)
	_check("finito l'esercito, la roccaforte è libera", freed == [0] and _war.army(0) == 0 and _living() == 0, "%s, %d vivi" % [freed, _living()])
	_check("l'onda del verde corre", _moor.freed_reach(0) > stones.radius, "%.0f" % _moor.freed_reach(0))
	# Il caso peggiore: la Fonte (260) con pattuglie e una colonna addosso.
	var spring: StrongholdData = _config.strongholds[2]
	_war.debug_send_column()
	for march: ZonesWar.March in _war.marches():
		march.center = spring.center + Vector2(spring.radius + 20.0, 10.0)
	await _put(spring.center + Vector2(spring.radius + 24.0, 0.0))
	await _frames(90)
	_check("mai più di 300 vivi", _living() > 250 and _living() <= _config.max_alive, "%d" % _living())
	_war.debug_send_column()
	_check("le colonne vanno dove c'è ancora da difendere", _war.marches()[-1].place != 0)


# --- Schermate -------------------------------------------------------------------------------

# --part=0..5: una parte alla volta (con lo schermo finto sono lente: si lanciano insieme).
func _shots_checks() -> void:
	await _frames(10)
	if _part < 3:
		var place: StrongholdData = _config.strongholds[_part]
		var way: Vector2 = -place.center.normalized()
		await _put(place.center + way * (place.radius + 6.0))
		_look(-way)
		await _frames(40)
		await _shot("luogo_%d_arrivo" % _part)
		await _put(place.center + way * 8.0)
		_look(-way)
		await _frames(50)
		await _shot("luogo_%d_dentro" % _part)
	elif _part == 3:
		await _put(_config.lair + Vector2(0.0, 13.0))
		_look(Vector2.UP)
		await _frames(10)
		await _shot("tana")
		await _put(Vector2(0.0, 233.0))
		_look(Vector2.DOWN)
		await _frames(10)
		await _shot("bordo")
	elif _part == 4:
		await _put(Vector2(30.0, 60.0))
		await _mount(KEY_1)
		_ride._momentum = 0.9
		_horde.on_band_wanted(50, _at() + Vector2(0.0, -10.0), _crowd(40, 3.5), null, 0.0, 0.0)
		await _walk(Vector2.UP, 42, true)
		await _shot("sella")
		await _key(KEY_M)
		await _shot("mappa")
	else:
		_war.debug_set_army(2, 5)
		var spring: StrongholdData = _config.strongholds[2]
		await _put(spring.center + Vector2(14.0, 0.0))
		_look(Vector2.LEFT)
		await _frames(30)
		for n: int in 3:
			_horde.on_trample_requested(spring.center, Vector2.UP, 70.0, 1000.0, 0)
			await _frames(4)
		await _frames(25)
		await _shot("liberata_onda")
		await _frames(110)
		await _shot("liberata")


func _crowd(count: int, wide: float) -> PackedVector2Array:
	var spots: PackedVector2Array = PackedVector2Array()
	for n: int in count:
		spots.append(Vector2.from_angle(n * 2.4) * wide * sqrt(float(n) / count))
	return spots


# --- Attrezzi ----------------------------------------------------------------------------------

func _at() -> Vector2:
	return Vector2(_tamer.global_position.x, _tamer.global_position.z)


# I mostri smettono di colpire: qui si contano solo i battuti della prova.
func _disarm() -> void:
	_squad.base_attack_fired.get_connections().map(func(link: Dictionary) -> void: _squad.base_attack_fired.disconnect(link["callable"]))
	_squad.base_area_attack_fired.get_connections().map(func(link: Dictionary) -> void: _squad.base_area_attack_fired.disconnect(link["callable"]))


func _living() -> int:
	var alive: int = 0
	for i: int in _horde._count:
		if _horde._hp[i] > 0.0:
			alive += 1
	return alive


func _patrols(place: int) -> int:
	return _war.marches().filter(func(march: ZonesWar.March) -> bool: return march.place == place and not march.is_column).size()


func _put(at: Vector2) -> void:
	_tamer.global_position = Vector3(at.x, 0.0, at.y)
	_tamer._stand_on_ground()
	_tamer.position_changed.emit(_tamer.global_position)
	await _frames(2)


# Gira la camera perché guardi da quella parte.
func _look(way: Vector2) -> void:
	_rig._look_turn = rad_to_deg(-Vector2.UP.angle_to(way))
	_rig._turn = _rig._look_turn
	_rig.on_looked(Vector2.ZERO)


# Cammina per tanti fotogrammi verso un punto cardinale del mondo.
func _walk(way: Vector2, frames: int, keep: bool = false) -> void:
	_look(way)
	Input.action_press(&"move_up")
	await _frames(frames)
	if not keep:
		Input.action_release(&"move_up")
	else:
		Input.action_release.call_deferred(&"move_up")


func _speed(way: Vector2, frames: int) -> float:
	var from: Vector2 = _at()
	await _walk(way, frames)
	return from.distance_to(_at()) / (frames / 60.0)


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


func _shot(called: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_shots, called], 0.85)


func _check(what: String, good: bool, detail: String = "") -> void:
	_checks += 1
	if not good:
		_failures += 1
	print("%s %s%s" % ["ok  " if good else "NO  ", what, "" if detail.is_empty() else " (%s)" % detail])
