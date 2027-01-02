class_name CanyonChecksView
extends RefCounted
## Controlli del passo K3b di docs/PIANO_CANYON.md, compito 2: vicino a una roccia la
## telecamera si alza e continua a guardare lo stesso punto; lontano è quella di sempre.
## Li lancia scripts/ui/canyon_game_test.gd, a partita cominciata.
## Quasi tutto si prova con telecamere fatte qui, fuori dalla partita, mandate avanti a passi
## uguali: accanto a quella vera una gemella che non si alza mai dice dove starebbe. In fondo
## la telecamera della partita, con una raffica vera accanto alla parete e nel Focus.

## Quanti sono: li somma expected() di canyon_game_test.gd.
const CHECKS: int = 21
const FRAME: float = 1.0 / 60.0
const VIEWS: int = 8
## Il giro attorno a una roccia: chi si guarda cammina alla velocità del domatore, tenendosi
## alla pietra, e intanto la telecamera gli gira attorno di tanti gradi al secondo (600 pixel
## di mouse al secondo; nella raffica il mouse non la gira: qui è apposta più severo).
const ORBIT: float = 90.0
const HUG: float = 0.3
## Quanto l'occhio può cambiare quota in un fotogramma di quel giro. A quella velocità, da
## 4,1 unità di distanza, fa 0,21 unità: su una falda che scende di 2 per unità sono 0,42, e
## in diagonale fra quattro punti della tabella un po' di più.
const MOST_STEP: float = 0.5
## In una raffica intera la quota cambia da sola fino a 2,8 a fotogramma: è il viaggio svelto
## dal primo piano a un'area lontana, e c'è anche senza rocce (stacchi netti non ce ne sono: lo
## stile è FOLLOW). Si guarda quanto ci mette la salita: misurato 0,126, con metà in più.
const MOST_LIFT_STEP: float = 0.19
## I colpi che si abbattono accanto a una roccia: chi lancia sta dal mezzo della roccia di tanto
## (da, a, passo), e il colpo cade al lancio, a metà del viaggio della telecamera o alla fine.
const LANDING_ROOM: Vector3 = Vector3(2.0, 7.0, 0.5)
const LANDING_DELAYS: Array[float] = [0.0, 0.15, 0.45]
const LANDING_SECONDS: float = 0.6
## La mossa attorno a chi lancia, quella che cade quando la telecamera è ancora vicina.
const AROUND: TechniqueData = preload("res://data/moves/earth/tremor.tres")
## Di quanto può cambiare in un fotogramma la salita, e l'inclinazione oltre a quella della vista
## (gradi). Misurati 0,220, nel viaggio dal primo piano all'area, e 1,73, per lo scatto; con metà in
## più. Prima che lo scatto si accorciasse erano 1,52 e 13,3.
const MOST_LANDING_LIFT: float = 0.33
const MOST_LANDING_TILT: float = 2.6
## E lo scatto stesso, dopo il fotogramma in cui il colpo si abbatte: di quanto cambia al più in un
## fotogramma l'avvicinamento, rispetto a quanto cambia senza mappa (rimisurato ogni volta: 0,232;
## quando si rifaceva da capo a ogni fotogramma arrivava a 0,995 in avanti e 1,071 indietro).
const PUNCH_OVER_PLAIN: float = 4.0 / 3.0
## Tanti nemici a terra insieme: la scossa arriva al massimo.
const MANY: int = 100
## Le tabelle della mappa sono immagini a 16 bit: di tanto due possono non essere d'accordo.
const ROUNDING: float = 0.002
## Il punto guardato resta al centro (pixel), e chi si inquadra dove starebbe senza salita: i
## piedi stanno 0,6 davanti al punto guardato, e da più in alto quel pezzo si vede più lungo.
const CENTRE_PIXELS: float = 0.5
## Nel canyon si sono misurati 17 pixel, accanto alla parete alta 8 30: a ognuno il suo limite,
## con un terzo in più.
const CANYON_PIXELS: float = 23.0
const TALL_PIXELS: float = 40.0
## Sotto questa salita la telecamera non si è alzata davvero.
const LIFTED: float = 0.05
## Quanto sta dal mezzo di una roccia chi lancia, perché nella carica l'occhio le stia sopra.
const OVER_ROCK: float = 4.5
## La parete alta fatta a mano, e quella messa sotto l'occhio nel Focus.
const TALL: float = 8.0
const FALL: float = 2.0
const CELL: float = 0.5
const TALL_LIFT: float = 3.0
## In quanti fotogrammi, dopo una salita, è di nuovo quella di sempre.
const DESCENT: int = 40
## Quanti fotogrammi a caso si confrontano fra due telecamere, per ogni coppia.
const RANDOM_FRAMES: int = 4000
const SEED: int = 7
## Le situazioni che devono capitare in quei confronti (_situations).
const SITUATIONS: int = 14
## Il margine dal terreno con cui si prova la telecamera di sempre.
const WIDE_MARGIN: float = 4.0
## Tanto sotto tutto che non costringe mai la telecamera (unità).
const SUNK: float = 1000.0
## In campo aperto: a tanto dalle rocce e dal bordo.
const OPEN_ROOM: float = 12.0
## Quanto dura al massimo una raffica qui (secondi), e quanto si aspetta che si fermi.
const BURST_SECONDS: float = 6.0
const SETTLE_SECONDS: float = 1.5
## Di quanto il punto guardato può passare il bordo nel mezzo di un passaggio (unità): si è
## misurato 0,165, con metà in più.
const CUT_CORNER: float = 0.25
## E tornando dalla raffica alla vista classica, dritta dall'area al domatore: misurato 0,608, con
## metà in più, col domatore accanto a chi lancia e un colpo lungo 14. Lo sguardo lì non si tiene
## dentro il bordo, apposta (il forno lo sa: shot_reach, in tools/map_view.py).
const RETURN_CORNER: float = 0.9
const PASSAGES: Array[String] = ["classica-mira", "mira-carica", "carica-area", "area-classica"]
## Col domatore lontano da chi lancia e dal colpo la linea dritta è più lunga e taglia di più: nei
## posti peggiori per il ritorno si sono misurati 1,18 andando verso mira, carica e area, e 5,01 nel ritorno. Con
## metà in più.
const FAR_CUT_CORNER: float = 1.8
const FAR_RETURN_CORNER: float = 7.5
const FAR: String = " da lontano"
## Il cerchio che si mira più lontano, e in quanti posti (i peggiori del bordo per il ritorno) lo si prova.
const FAR_MOVE: TechniqueData = preload("res://data/moves/signatures/heartpiercer.tres")
const FAR_PLACES: int = 6
const REACH: float = 9.0
const CURSOR_PIXELS: float = 2.0
const SAME: float = 0.002
## Quanto gli sprite della squadra possono scostarsi dalla telecamera (gradi): di più, e le
## sagome si strappano.
const SPRITE_DEGREES: float = 0.5


## Quello che si è visto, fotogramma per fotogramma.
class Seen:
	var frames: int = 0
	var lifted: int = 0
	var most_lift: float = 0.0
	var steepest: float = 0.0
	var least_room: float = INF
	var centre: float = 0.0  # pixel fra il punto guardato e il centro
	var subject: float = 0.0  # pixel fra i piedi del soggetto e dove starebbero
	var step: float = 0.0
	var plain_step: float = 0.0  # il passo più lungo della gemella che non si alza
	var lift_step: float = 0.0  # di quanto cambia al più la salita in un fotogramma
	var fall: float = 0.0  # la falda del pavimento dell'occhio, dove la telecamera può tremare
	var told: float = 0.0  # gradi fra l'inclinazione mandata e quella vera
	var where: String = ""
	var _height: float = NAN
	var _plain: float = 0.0
	var _lift: float = 0.0

	func cut() -> void:
		_height = NAN

	func look(rig: CameraRig, twin: CameraRig, shape: MapShape, feet: Vector3, sent: Array[float]) -> void:
		frames += 1
		var eye: Vector3 = rig.global_position
		var room: float = CanyonChecksView._room_of(rig, shape, fall)
		if room < least_room:
			least_room = room
			where = "%s girata %.0f" % [Vector2(feet.x, feet.z), fposmod(rig.rotation_degrees.y, 360.0)]
		var lift: float = CanyonChecksView._lift_of(rig)
		lifted += int(lift > LIFTED)
		most_lift = maxf(most_lift, lift)
		steepest = maxf(steepest, -rig.rotation_degrees.x)
		var middle: Vector2 = rig.get_viewport().get_visible_rect().size * 0.5
		centre = maxf(centre, rig.unproject_position(CanyonChecksView._looked(twin)).distance_to(middle))
		subject = maxf(subject, rig.unproject_position(feet).distance_to(twin.unproject_position(feet)))
		if not is_nan(_height):
			step = maxf(step, absf(eye.y - _height))
			plain_step = maxf(plain_step, absf(twin.global_position.y - _plain))
			lift_step = maxf(lift_step, absf(lift - _lift))
		_height = eye.y
		_plain = twin.global_position.y
		_lift = lift
		if not sent.is_empty():
			told = maxf(told, absf(sent[0] + rig.rotation_degrees.x))

	func text() -> String:
		return "%d fotogrammi, alzata in %d, al più di %.2f (inclinata fino a %.1f); spazio sul tetto, senza la scossa, %.3f, da %s" % [
				frames, lifted, most_lift, steepest, least_room, where]


## I colpi che si abbattono accanto alle rocce (_landing_checks).
class Landings:
	var count: int = 0
	var lifted: int = 0
	var most := Vector2.ZERO  # al più in un fotogramma: la salita, e i gradi in più della vista
	# Di quanto cambia al più in un fotogramma l'avvicinamento dello scatto: in avanti e indietro.
	var nearer: float = 0.0
	var farther: float = 0.0
	var where: Array[String] = ["", "", ""]
	var room: float = INF  # spazio sul tetto
	var spare: float = INF  # e oltre a quello che la scossa di quel fotogramma può usare
	var _margin: float
	var _fall: float
	var _last: Vector2 = Vector2.INF
	var _last_push: float = 0.0

	func _init(margin: float, fall: float) -> void:
		_margin = margin
		_fall = fall

	func cut() -> void:
		_last = Vector2.INF

	# `strikes`: è il fotogramma in cui il colpo si abbatte, e lì lo scatto deve arrivare di colpo.
	func look(rig: CameraRig, shape: MapShape, when: String, strikes: bool = false) -> void:
		var now := Vector2(CanyonChecksView._lift_of(rig), -rig.rotation_degrees.x - rig._tilt)
		if _last != Vector2.INF:
			var step: Vector2 = (now - _last).abs()
			for k: int in 2:
				if step[k] > most[k]:
					most[k] = step[k]
					where[k] = when
			var push: float = CanyonChecksView._push_of(rig) - _last_push
			if not strikes:
				if absf(push) > maxf(nearer, farther):
					where[2] = when
				nearer = maxf(nearer, push)
				farther = maxf(farther, -push)
		_last = now
		_last_push = CanyonChecksView._push_of(rig)
		lifted += int(now.x > LIFTED)
		var eye: Vector3 = rig.global_position
		var here: float = eye.y - shape.roof_at(Vector2(eye.x, eye.z))
		room = minf(room, here)
		spare = minf(spare, CanyonChecksView._room_of(rig, shape, _fall) - _margin)

	func is_smooth() -> bool:
		return lifted > 0 and most.x <= MOST_LANDING_LIFT and most.y <= MOST_LANDING_TILT

	func push_text() -> String:
		return "in un fotogramma al più %.3f in avanti e %.3f indietro (%s)" % [nearer, farther, where[2]]

	func text() -> String:
		return "%d colpi, alzata in %d fotogrammi; in un fotogramma la salita cambia al più di %.3f (%s) e l'inclinazione di %.2f gradi oltre la vista (%s); spazio sul tetto %.3f" % [
				count, lifted, most.x, where[0], most.y, where[1], room]


static func run(test: CanyonGameTest) -> void:
	RenderingServer.render_loop_enabled = false
	var shape: MapShape = test._terrain.shape
	var given: MapShape = test._rig.get(&"map_shape")
	test._check("la telecamera conosce la mappa, e ha già letto il pavimento dell'occhio", given == shape and not shape._eye_floors.is_empty())
	_round_checks(test, "accanto a parete e massi", shape, test._terrain, CANYON_PIXELS)
	_round_checks(test, "accanto a una parete alta 8", _tall_wall(PackedVector2Array([Vector2(-7.0, 0.0), Vector2(7.0, 0.0)]), 0.0, TALL), null, TALL_PIXELS)
	_soft_check(test)
	_sprites_check(test, shape)
	_burst_checks(test, shape)
	_landing_checks(test, shape)
	_open_checks(test, shape)
	_today_check(test, shape)
	_inside_check(test, shape)
	await _game_burst_check(test, shape)
	await _game_focus_check(test)
	RenderingServer.render_loop_enabled = true


# --- Telecamere fatte qui ------------------------------------------------------------

# Una telecamera come quella della partita, che nessuno muove. Senza `lifts` tiene la mappa ma
# non si alza mai; con `low` la rincorsa è già vicina quanto lo sarebbe con lo scatto del colpo
# finale, la vista più bassa che c'è (lo scatto vero, accanto a una roccia, si accorcia).
static func _camera(test: CanyonGameTest, shape: MapShape, terrain: TerrainData, lifts: bool = true, low: bool = false) -> CameraRig:
	var rig := CameraRig.new()
	rig.config = test._rig.config
	if low:
		rig.config = rig.config.duplicate()
		rig.config.windup_distance *= 1.0 - rig.config.finale_punch
	rig.free_config = test._rig.free_config
	if not lifts:
		rig.free_config = rig.free_config.duplicate()
		rig.free_config.ground_margin = -1000.0
	rig.terrain = terrain
	rig.set(&"map_shape", shape)
	test.add_child(rig)
	rig.set_process(false)
	return rig


# Vero se le due telecamere stanno nello stesso punto e guardano dalla stessa parte. Le
# girate si leggono come sono state scritte: la base si porta dietro gli arrotondamenti di
# tutte quelle di prima.
static func _alike(cameras: Array[CameraRig]) -> bool:
	return cameras[0].global_position == cameras[1].global_position and cameras[0].rotation_degrees == cameras[1].rotation_degrees


# Il punto guardato adesso, scossa esclusa.
static func _looked(rig: CameraRig) -> Vector3:
	return Vector3(rig._tamer.x + rig._offset.x, rig._lift, rig._tamer.y + rig._offset.y)


# Quanto sta l'occhio sopra il tetto, più ciò che la scossa di adesso può togliergli (falda per
# scossa): così il limite è sempre ground_margin intero.
static func _room_of(rig: CameraRig, shape: MapShape, fall: float) -> float:
	var eye: Vector3 = rig.global_position
	return eye.y - shape.roof_at(Vector2(eye.x, eye.z)) + fall * _shaken(rig).length()


# Di quanto l'occhio sta più in alto di dove lo metterebbe la vista, a quella distanza dal punto
# guardato: si misura da dove sta, scatto e scossa del colpo compresi.
static func _lift_of(rig: CameraRig) -> float:
	var away: Vector3 = rig.global_position - _looked(rig) - _shaken(rig)
	return away.y - Vector2(away.x, away.z).length() * tan(deg_to_rad(rig._tilt))


# Di quanto lo scatto del colpo avvicina l'occhio al punto guardato, lungo la vista (salita e scossa
# escluse).
static func _push_of(rig: CameraRig) -> float:
	var away: Vector3 = rig.global_position - _looked(rig) - _shaken(rig)
	return rig._distance - Vector2(away.x, away.z).length() / cos(deg_to_rad(rig._tilt))


static func _face(rig: CameraRig, degrees: float) -> void:
	rig._look_turn = degrees
	rig._turn = degrees


# Quanto è girata la telecamera che guarda da quella parte.
static func _facing(way: Vector2) -> float:
	return rad_to_deg(atan2(-way.x, -way.y))


static func _stand(rig: CameraRig, at: Vector2) -> void:
	rig.on_monster_positions_changed(PackedVector2Array([at]))
	rig.follow_target(TerrainData.ground(rig.terrain, at))


# In coda la mossa del mostro in `from`, e chiuso il Focus: comincia la carica.
static func _load_burst(rig: CameraRig, move: TechniqueData, from: Vector2, a: Vector2, b: Vector2) -> void:
	rig.on_techniques_ready([move] as Array[TechniqueData], [] as Array[MonsterData], PackedInt32Array([0]))
	_stand(rig, from)
	rig.on_technique_confirmed(0, a, b)
	rig.on_technique_queue_changed(PackedInt32Array([0]))
	rig.on_focus_changed(false)


# Il giro attorno a ogni roccia nella vista più bassa: la carica, finita la spinta, e in più da
# vicino come con lo scatto del colpo finale.
static func _round_checks(test: CanyonGameTest, place: String, shape: MapShape, terrain: TerrainData, most_pixels: float) -> void:
	var seen := Seen.new()
	var cameras: Array[CameraRig] = [_camera(test, shape, terrain, true, true), _camera(test, shape, terrain, false, true)]
	var sent: Array[float] = [NAN]
	cameras[0].tilt_changed.connect(func(tilt: float) -> void: sent[0] = tilt)
	var speed: float = test._tamer.data.move_speed
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.ROCK:
			continue
		var line: PackedVector2Array = obstacle.points
		var around: float = TAU * (obstacle.radius + shape.rock_room)
		for k: int in line.size() - 1:
			around += 2.0 * line[k].distance_to(line[k + 1])
		for view: int in VIEWS:
			var at: Vector2 = shape.nearest_free(line[0] + (line[0] - line[1]) * 0.01, false)
			for rig: CameraRig in cameras:
				_load_burst(rig, CanyonChecksMoves.RAILSHOT, at, at, at + Vector2.RIGHT)
				_face(rig, 360.0 / VIEWS * view)
				rig._phase_time = rig.config.windup_push_seconds
				rig._snap = true
			seen.cut()
			for n: int in ceili(around / speed / FRAME):
				var away: Vector2 = MapShape.nearest_on(at, line).direction_to(at)
				at = shape.stepped(at, at + (away.orthogonal() - away * HUG).normalized() * speed * FRAME, false)
				for rig: CameraRig in cameras:
					_face(rig, rig._turn + ORBIT * FRAME * (1.0 if view % 2 == 0 else -1.0))
					_stand(rig, at)
					rig._process(FRAME)
				seen.look(cameras[0], cameras[1], shape, TerrainData.ground(terrain, at), sent)
			for rig: CameraRig in cameras:
				rig.on_technique_queue_changed(PackedInt32Array())
				rig._set_mode(CameraRig.Mode.CLASSIC)
	for rig: CameraRig in cameras:
		rig.free()
	var margin: float = test._rig.free_config.ground_margin
	test._check(place + ", nella vista più bassa: l'occhio sta sempre sopra il tetto", seen.lifted > 0 and seen.least_room >= margin - ROUNDING, seen.text())
	test._check(place + ": chi si guarda resta dov'era sullo schermo, e l'inclinazione mandata è quella vera",
			seen.lifted > 0 and seen.centre < CENTRE_PIXELS and seen.subject < most_pixels and seen.told <= CameraRig.SNAP_DEGREES,
			"dal centro %.2f pixel, i piedi %.1f, inclinazione %.4f gradi" % [seen.centre, seen.subject, seen.told])
	test._check(place + ": l'occhio sale e scende senza gradini", seen.lifted > 0 and seen.step <= MOST_STEP, "al più %.3f a fotogramma" % seen.step)


# Verso una vista che starà sopra la parete la telecamera comincia ad alzarsi subito, quando
# dov'è adesso non serve ancora; e quando la parete non c'è più scende piano, fino in fondo.
static func _soft_check(test: CanyonGameTest) -> void:
	var wall: MapShape = _tall_wall(PackedVector2Array([Vector2(-7.0, 0.0), Vector2(7.0, 0.0)]), 0.0, TALL)
	var cameras: Array[CameraRig] = [_camera(test, wall, null), _camera(test, wall, null, false)]
	var at: Vector2 = Vector2.DOWN * OVER_ROCK
	for rig: CameraRig in cameras:
		_face(rig, _facing(Vector2.DOWN))
		_stand(rig, at)
		rig._snap = true
		rig._process(FRAME)
	var lift: Callable = func() -> float: return cameras[0].global_position.y - cameras[1].global_position.y
	var before: float = lift.call()
	for rig: CameraRig in cameras:
		_load_burst(rig, CanyonChecksMoves.RAILSHOT, at, at, at + Vector2.DOWN)
	_play(cameras, FRAME, func() -> void: pass)
	var began: float = lift.call()
	var eye: Vector3 = cameras[1].global_position
	var needed: bool = wall.roof_at(Vector2(eye.x, eye.z)) + test._rig.free_config.ground_margin > eye.y
	_play(cameras, 1.0, func() -> void: pass)
	var full: float = lift.call()
	# La stessa parete, ma tutta molto più in basso.
	cameras[0].set(&"map_shape", _tall_wall(PackedVector2Array([Vector2(-7.0, 0.0), Vector2(7.0, 0.0)]), -3.0 * TALL, -2.0 * TALL))
	_play(cameras, FRAME, func() -> void: pass)
	var first: float = full - lift.call()
	_play(cameras, 1.5, func() -> void: pass)
	var left: float = lift.call()
	# Con roof_follow a zero la salita è subito quella che serve, e se ne va subito.
	cameras[0].free_config = cameras[0].free_config.duplicate()
	cameras[0].free_config.roof_follow = 0.0
	cameras[0].set(&"map_shape", wall)
	_play(cameras, FRAME, func() -> void: pass)
	var at_once: float = lift.call()
	cameras[0].set(&"map_shape", _tall_wall(PackedVector2Array([Vector2(-7.0, 0.0), Vector2(7.0, 0.0)]), -3.0 * TALL, -2.0 * TALL))
	_play(cameras, FRAME, func() -> void: pass)
	var gone: float = lift.call()
	for rig: CameraRig in cameras:
		rig.free()
	test._check("la salita comincia prima che serva e finisce piano; con roof_follow a zero va subito", at_once > 1.0 and gone == 0.0 and before == 0.0 and not needed and began > LIFTED and full > 1.0
			and first > 0.0 and first < full * 0.2 and left == 0.0,
			"da %.2f a %.2f nel primo fotogramma, poi %.2f; scende di %.2f nel primo, ne resta %.2f; con zero %.2f e poi %.2f" % [before, began, full, first, left, at_once, gone])


# Gli sprite della squadra vera seguono la telecamera alzata nello stesso istante: si guardano
# appena si muove, dopo ognuna delle due chiamate di un fotogramma, senza aspettare niente.
static func _sprites_check(test: CanyonGameTest, shape: MapShape) -> void:
	var squad: Squad = test._squad
	var rig: CameraRig = _camera(test, shape, test._terrain, true, true)
	rig.tilt_changed.connect(squad.on_camera_tilt_changed)
	rig.turn_changed.connect(squad.on_camera_turn_changed)
	var speed: float = test._tamer.data.move_speed
	var looks: int = 0
	var lifted: int = 0
	var worst: float = 0.0
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.ROCK:
			continue
		var line: PackedVector2Array = obstacle.points
		var at: Vector2 = shape.nearest_free(line[0] + (line[0] - line[1]) * 0.01, false)
		_load_burst(rig, CanyonChecksMoves.RAILSHOT, at, at, at + Vector2.RIGHT)
		rig._phase_time = rig.config.windup_push_seconds
		rig._snap = true
		rig._process(FRAME)
		for n: int in roundi(360.0 / ORBIT / FRAME):
			var away: Vector2 = MapShape.nearest_on(at, line).direction_to(at)
			at = shape.stepped(at, at + (away.orthogonal() - away * HUG).normalized() * speed * FRAME, false)
			_face(rig, rig._turn + ORBIT * FRAME)
			for move: Callable in [_stand.bind(rig, at), rig._process.bind(FRAME)] as Array[Callable]:
				move.call()
				looks += 1
				lifted += int(-rig.rotation_degrees.x - rig._tilt > 1.0)
				for sprite: Sprite3D in squad._view_sprites:
					worst = maxf(worst, rad_to_deg(sprite.global_basis.z.angle_to(rig.global_basis.z)))
					worst = maxf(worst, absf(sprite.rotation_degrees.x - rig.rotation_degrees.x))
		rig.on_technique_queue_changed(PackedInt32Array())
		rig._set_mode(CameraRig.Mode.CLASSIC)
	rig.free()
	# Gli sprite tornano a guardare la telecamera della partita.
	squad.on_camera_tilt_changed(-test._rig.rotation_degrees.x)
	squad.on_camera_turn_changed(test._rig.rotation_degrees.y)
	test._check("girando accanto a una roccia gli sprite della squadra hanno l'inclinazione della telecamera nello stesso fotogramma",
			lifted > 0 and worst < SPRITE_DEGREES, "%d sguardi, %d con la telecamera alzata, scarto al più %.4f gradi" % [looks, lifted, worst])


# Una raffica intera accanto a ogni roccia, in otto versi: Focus, carica, viaggio, colpo
# finale, ritorno.
static func _burst_checks(test: CanyonGameTest, shape: MapShape) -> void:
	var seen := Seen.new()
	seen.fall = _steepest(shape)
	var cameras: Array[CameraRig] = [_camera(test, shape, test._terrain), _camera(test, shape, test._terrain, false)]
	var bent: float = 0.0
	var unfinished: int = 0
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.ROCK:
			continue
		for view: int in VIEWS:
			var way: Vector2 = Vector2.from_angle(TAU * view / VIEWS)
			var middle: Vector2 = obstacle.points[obstacle.points.size() / 2]
			var from: Vector2 = shape.nearest_free(middle + way * OVER_ROCK, false)
			var watch: Callable = func() -> void:
				seen.look(cameras[0], cameras[1], shape, TerrainData.ground(test._terrain, from), [])
				var eye: Vector3 = cameras[0].global_position
				bent = maxf(bent, rad_to_deg((-cameras[0].global_basis.z).angle_to(eye.direction_to(_looked(cameras[0]) + _shaken(cameras[0])))))
			var move: TechniqueData = CanyonChecksMoves.RAILSHOT
			for rig: CameraRig in cameras:
				# Guardando da oltre la roccia, un po' di sbieco.
				_face(rig, _facing(way) + 45.0 * (view % 3 - 1))
				_stand(rig, from)
				rig._snap = true
				rig._process(FRAME)
				rig.on_spotlight_changed(0, 0.0)
			# Qui le telecamere sono state messe a mano: il primo passo non conta.
			seen.cut()
			_play(cameras, 0.5, watch)
			for rig: CameraRig in cameras:
				_load_burst(rig, move, from, from, from + way * move.attack_range)
				rig.on_windup_changed(true)
				rig.on_next_shot_aimed(0, move, from, from, from + way * move.attack_range)
				rig.on_spotlight_changed(-1, 0.0)
			_play(cameras, 0.8, watch)
			for rig: CameraRig in cameras:
				rig.on_technique_launched(0, move, from, from, from + way * move.attack_range)
				rig.on_technique_queue_changed(PackedInt32Array())
				rig.on_shot_landed(0, move, from, from, from + way * move.attack_range)
			_play(cameras, BURST_SECONDS - 1.3, watch)
			unfinished += int(cameras[0].mode() != CameraRig.Mode.CLASSIC or not _alike(cameras))
	for rig: CameraRig in cameras:
		rig.free()
	test._check("in una raffica intera accanto alle rocce l'occhio resta sopra il tetto, lo sguardo sul suo punto, e alla fine la telecamera è quella di prima",
			seen.lifted > 0 and seen.least_room >= test._rig.free_config.ground_margin - ROUNDING and bent < 0.05 and unfinished == 0,
			"%s; sguardo storto di %.3f gradi, non tornate %d" % [seen.text(), bent, unfinished])
	test._check("e in quella raffica la salita non aggiunge scatti", seen.lifted > 0 and seen.lift_step <= MOST_LIFT_STEP,
			"la quota cambia al più di %.3f a fotogramma, senza salita %.3f; la salita da sola %.3f" % [seen.step, seen.plain_step, seen.lift_step])


# L'ultimo colpo si abbatte accanto a ogni roccia, da vicino e da lontano, prima, durante e dopo il
# viaggio della telecamera. Lo scatto in avanti non la fa saltare in su né inclinare di colpo; e
# mentre trema la quota resta ferma: il tremolio usa una parte del margine, mai tutto.
static func _landing_checks(test: CanyonGameTest, shape: MapShape) -> void:
	var punched: Landings = _land_all(test, shape, true, false)
	var margin: float = test._rig.free_config.ground_margin
	test._check("un colpo che si abbatte accanto a una roccia non fa saltare la telecamera, né in su né nell'inclinazione",
			punched.is_smooth() and punched.room >= margin - ROUNDING, punched.text())
	# Quello che ci sta dello scatto, intanto che la telecamera viaggia, non arriva in ritardo e non
	# torna indietro di colpo: si allontana come fa lo scatto quando si spegne senza niente attorno.
	var plain: Landings = _land_all(test, shape, true, false, false)
	test._check("e lo scatto accorciato, dopo che è arrivato, si spegne senza salti né avanti né indietro",
			plain.farther > 0.0 and maxf(punched.nearer, punched.farther) <= maxf(plain.nearer, plain.farther) * PUNCH_OVER_PLAIN,
			"%s; senza mappa: %s" % [punched.push_text(), plain.push_text()])
	var shaken: Landings = _land_all(test, shape, false, true)
	var both: Landings = _land_all(test, shape, true, true)
	var config: CameraConfig = test._rig.config
	var fall: float = _steepest(shape)
	# La scossa muove i due assi insieme: in diagonale è lunga radice di due volte tanto.
	var used: float = fall * maxf(config.shake_max, config.finale_shake) * sqrt(2.0)
	test._check("mentre il colpo la fa tremare la telecamera non va su e giù, e non entra mai nella pietra",
			shaken.is_smooth() and both.is_smooth() and used < margin
			and minf(shaken.spare, both.spare) >= -ROUNDING and minf(shaken.room, both.room) >= margin - used - ROUNDING,
			"solo la scossa: %s; con lo scatto: %s; sul tetto mai meno di %.3f (margine %.2f, falda %.3f)" % [
			shaken.text(), both.text(), margin - used, margin, fall])


# Tutti quei colpi, con o senza lo scatto in avanti e la scossa più forte, e con o senza la mappa.
static func _land_all(test: CanyonGameTest, shape: MapShape, punches: bool, shakes: bool, mapped: bool = true) -> Landings:
	var rig: CameraRig = _camera(test, shape if mapped else null, test._terrain)
	rig.config = rig.config.duplicate()
	if not punches:
		rig.config.punch = 0.0
		rig.config.finale_punch = 0.0
	if not shakes:
		rig.config.finale_shake = 0.0
		rig.config.shake_per_knockdown = 0.0
	var seen := Landings.new(rig.free_config.ground_margin, _steepest(shape))
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.ROCK:
			continue
		var middle: Vector2 = obstacle.points[obstacle.points.size() / 2]
		for n: int in roundi((LANDING_ROOM.y - LANDING_ROOM.x) / LANDING_ROOM.z) + 1:
			for view: int in VIEWS:
				var way: Vector2 = Vector2.from_angle(TAU * view / VIEWS)
				var from: Vector2 = shape.nearest_free(middle + way * (LANDING_ROOM.x + n * LANDING_ROOM.z), false)
				_face(rig, _facing(way) + 45.0 * (view % 3 - 1))
				for delay: float in LANDING_DELAYS:
					_land(rig, shape, seen, AROUND, from, from, delay)
					_land(rig, shape, seen, CanyonChecksMoves.RAILSHOT, from, from + way * CanyonChecksMoves.RAILSHOT.attack_range, delay)
	rig.free()
	return seen


# Un colpo solo: la carica già finita, il lancio, e dopo `delay` secondi si abbatte.
static func _land(rig: CameraRig, shape: MapShape, seen: Landings, move: TechniqueData, from: Vector2, to: Vector2, delay: float) -> void:
	_load_burst(rig, move, from, from, to)
	rig._phase_time = rig.config.windup_push_seconds
	rig._snap = true
	rig._process(FRAME)
	seen.cut()
	seen.look(rig, shape, "")
	rig.on_technique_launched(0, move, from, from, to)
	rig.on_technique_queue_changed(PackedInt32Array())
	for frame: int in roundi((delay + LANDING_SECONDS) / FRAME):
		if frame == roundi(delay / FRAME):
			rig.on_shot_landed(0, move, from, from, to)
			rig.on_enemies_knocked_down(MANY)
		rig._process(FRAME)
		seen.look(rig, shape, "%s da %s girata %.0f, si abbatte a %.2f, fotogramma %d" % [move.display_name, from, rig._turn, delay, frame], frame == roundi(delay / FRAME))
	seen.count += 1
	rig._set_mode(CameraRig.Mode.CLASSIC)
	rig._punch = 0.0
	rig._shake_left = 0.0


# Di quanto cambia al più il pavimento dell'occhio fra due punti vicini, per unità.
static func _steepest(shape: MapShape) -> float:
	var columns: int = shape.grid_size().x
	var most: float = 0.0
	for i: int in shape._eye_floors.size():
		if i % columns > 0:
			most = maxf(most, absf(shape._eye_floors[i] - shape._eye_floors[i - 1]))
		if i >= columns:
			most = maxf(most, absf(shape._eye_floors[i] - shape._eye_floors[i - columns]))
	return most / shape.cell


static func _shaken(rig: CameraRig) -> Vector3:
	if rig._shake_left <= 0.0:
		return Vector3.ZERO
	var amount: float = rig._shake * minf(rig._shake_left / rig.config.shake_seconds, 1.0)
	return Vector3(sin(rig._shake_time * 61.0), 0.0, cos(rig._shake_time * 47.0)) * amount


static func _play(cameras: Array[CameraRig], seconds: float, watch: Callable) -> void:
	for n: int in roundi(seconds / FRAME):
		for rig: CameraRig in cameras:
			rig._process(FRAME)
		watch.call()


# --- La telecamera di sempre ---------------------------------------------------------

# In campo aperto e sopra l'acqua la telecamera con la mappa e quella senza fanno gli stessi
# numeri, in tutte le viste e i passaggi. Restano fuori i fotogrammi in cui già quella senza
# mappa sta sul suo minimo dal terreno (lì chi ha la mappa guarda anche lo stesso punto) e
# quelli subito dopo, in cui l'altra scende con dolcezza.
static func _open_checks(test: CanyonGameTest, shape: MapShape) -> void:
	var cameras: Array[CameraRig] = [_camera(test, shape, test._terrain), _camera(test, null, test._terrain)]
	var counts: Array[int] = [0, 0, 0]  # uguali, diversi, sul minimo
	var after: Array[int] = [0]  # fotogrammi di discesa che restano
	var places: Array[int] = [0, 0]  # all'asciutto, sull'acqua
	var worst: Array[String] = [""]
	for at: Vector2 in _open_places(shape):
		places[int(not shape.is_free(at, false))] += 1
		var watch: Callable = func() -> void:
			after[0] = DESCENT if _on_least(cameras[1]) else maxi(after[0] - 1, 0)
			if after[0] > 0:
				counts[2] += 1
			elif _alike(cameras):
				counts[0] += 1
			else:
				counts[1] += 1
				worst[0] = "%s: %s e %s" % [at, cameras[0].global_transform, cameras[1].global_transform]
		_tour(cameras, at, watch)
	for rig: CameraRig in cameras:
		rig.free()
	test._check("in campo aperto e sopra l'acqua la telecamera è quella senza mappa, numero per numero",
			places[0] > 5 and places[1] > 2 and counts[1] == 0 and counts[0] > counts[2] * 10,
			"%s posti, %d fotogrammi uguali, %d diversi, %d sul minimo %s" % [places, counts[0], counts[1], counts[2], worst[0]])


# Senza mappa la telecamera non sa niente delle rocce: lo dicono coppie di telecamere del gioco, a
# cui capitano le stesse cose a caso, girando per tutto il campo, con quello che chiede loro la
# brughiera (_happen). Devono essere uguali numero per numero e segnale per segnale (tutti e sei):
# senza mappa e con una mappa che non la costringe mai (il pavimento dell'occhio sotto tutto, nessun
# bordo; lì nemmeno il terreno la alza, se no una sola delle due guarderebbe lo stesso punto);
# senza mappa e con una senza la tabella; e, senza la telecamera del giocatore come nelle altre scene
# di prova, senza mappa e con la mappa intera. Chi non sta sopra le rocce, in più, non si alza e non
# si inclina oltre la vista. Un cambio uguale per tutte e due qui NON si vede.
static func _today_check(test: CanyonGameTest, shape: MapShape) -> void:
	var sunk: MapShape = _tall_wall(PackedVector2Array([Vector2(-7.0, 0.0), Vector2(7.0, 0.0)]), -SUNK - TALL, -SUNK)
	var bare: MapShape = shape.duplicate()
	bare.eye_floor_image = null
	var loose: FreeCameraConfig = test._rig.free_config.duplicate()
	loose.ground_margin = -SUNK
	# Un margine largo: così il minimo dal terreno si vede agire.
	var wide: FreeCameraConfig = test._rig.free_config.duplicate()
	wide.ground_margin = WIDE_MARGIN
	var counts: Array[int] = [0, 0, 0]  # fotogrammi, alzate senza mappa, segnali
	var different: Dictionary[String, int] = {}
	var met: Dictionary[String, int] = {}
	var silent: bool = false
	for given: Array in [["una mappa che non costringe", sunk, loose, false], ["una mappa senza la tabella", bare, wide, true], ["la mappa, senza la telecamera del giocatore", shape, null, true]]:
		var cameras: Array[CameraRig] = [CameraRig.new(), CameraRig.new()]
		var said: Array[Array] = [[], []]
		var wrong: int = 0
		for k: int in cameras.size():
			var rig: CameraRig = cameras[k]
			rig.config = test._rig.config
			rig.free_config = given[2]
			rig.terrain = test._terrain
			rig.map_shape = given[1] if k == 1 else null
			for heard: Signal in [rig.tilt_changed, rig.turn_changed, rig.view_mode_changed, rig.travel_requested, rig.ground_view_changed]:
				heard.connect(func(value: Variant) -> void: said[k].append([heard.get_name(), value]))
			rig.shot_framed.connect(func(points: PackedVector2Array, pad: float) -> void: said[k].append([points, pad]))
			test.add_child(rig)
			rig.set_process(false)
			rig.on_techniques_ready([CanyonChecksMoves.RAILSHOT] as Array[TechniqueData], [] as Array[MonsterData], PackedInt32Array([0]))
		var chance := RandomNumberGenerator.new()
		chance.seed = SEED
		var at: Vector2 = shape.start
		for n: int in RANDOM_FRAMES:
			var way := Vector2(chance.randf_range(-20.0, 20.0), chance.randf_range(-20.0, 20.0))
			at = (at + way * 0.05).clamp(shape.bounds().position, shape.bounds().end)
			var what: int = chance.randi_range(0, 200)
			var share: float = chance.randf()
			for rig: CameraRig in cameras:
				_stand(rig, at)
				_happen(rig, what, at, way, share)
				rig._process(FRAME)
				# In una scena (l'ingresso nella tana) l'inclinazione è quella vera, e la decide lei.
				counts[1] += int(not rig._directed and (rig._rise != 0.0 or rig._eye_tilt != rig._tilt))
			counts[0] += 1
			# Posizione e girate sono sempre le stesse all'ultima cifra. La base no, nella prima coppia:
			# senza mappa la posizione si scrive una volta in più, e il motore rifà i conti della base.
			var bases_alike: bool = cameras[0].global_basis == cameras[1].global_basis if given[3] else cameras[0].global_basis.is_equal_approx(cameras[1].global_basis)
			wrong += int(not _alike(cameras) or not bases_alike)
			for name: String in _situations(cameras[0]):
				met[name] = met.get(name, 0) + 1
		wrong += int(said[0] != said[1])
		different[given[0]] = wrong
		silent = silent or said[0].is_empty()
		counts[2] += said[0].size()
		for rig: CameraRig in cameras:
			rig.free()
	var all_met: bool = met.size() == SITUATIONS and met.values().min() > RANDOM_FRAMES / 100
	test._check("senza mappa la telecamera non sa niente delle rocce: è quella con una mappa che non la costringe, numero per numero in ogni vista",
			different.values().max() == 0 and counts[1] == 0 and all_met and not silent,
			"%d fotogrammi, diversi da quella con %s, %d alzate o inclinate senza motivo, %d segnali; %s" % [counts[0], different, counts[1], counts[2], met])


# Una cosa a caso fra quelle che la partita chiede alla telecamera (la maggior parte: niente).
static func _happen(rig: CameraRig, what: int, at: Vector2, way: Vector2, share: float) -> void:
	var move: TechniqueData = CanyonChecksMoves.RAILSHOT
	match what:
		0, 1, 2:
			rig.on_looked(way * 10.0)
		3:
			rig.on_spotlight_changed(0, 0.0)
		4:
			rig.on_spotlight_changed(0, 4.0 + share * REACH)
		5:
			rig.on_spotlight_changed(-1, 0.0)
		6, 7:
			_load_burst(rig, move, at, at, at + way)
			rig.on_spotlight_changed(-1, 0.0)
			rig.on_windup_changed(true)
			rig.on_next_shot_aimed(0, move, at, at, at + way)
		8, 9:
			rig.on_technique_launched(0, move, at, at, at + way)
		10, 11, 12:
			rig.on_technique_queue_changed(PackedInt32Array())
			rig.on_shot_landed(0, move, at, at, at + way)
			rig.on_technique_repeated(0, move, at, at, at + way)
		13:
			rig.on_enemies_knocked_down(5)
		14:
			rig.on_pull_changed(1.0 + share)
		15:
			rig.on_shared_changed(at + way, Vector3(32.0, 36.0, 2.0))
		16:
			rig.on_shared_changed(Vector2.INF, Vector3.ZERO)
		17, 18:
			rig.on_rush_called(at + way, 0.0, 0.0)
		19, 20:
			rig.on_rush_called(Vector2.INF, 0.0, 0.0)
		21:
			rig.on_shaken(share)
		22:
			rig.on_widened_changed(1.0 + share)
		23:
			rig.on_opened_changed(1.0 + share)
		24:
			rig.on_shake_share_changed(share)
		25:
			rig.on_directed(TerrainData.ground(rig.terrain, at, 2.0), way.x, way.y * 9.0, 5.0 + 10.0 * share, 30.0 + 20.0 * share)
		26, 27, 28:
			if rig._directed:
				rig.on_released(way.y * 9.0, share > 0.5)
		29:
			rig.on_led(22.0 + 20.0 * share, way)
		30:
			rig.on_led(0.0, Vector2.ZERO)


# In che situazioni è adesso una telecamera (SITUATIONS in tutto).
static func _situations(rig: CameraRig) -> PackedStringArray:
	var out := PackedStringArray()
	if rig._directed:
		return ["in scena"]
	match rig.mode():
		CameraRig.Mode.CLASSIC:
			out.append("classica" if rig._shared == Vector2.INF else "col gigante")
			if rig._pull != 1.0 and rig._shared == Vector2.INF:
				out.append("in sella")
			if rig._widen != 1.0 and rig._shared == Vector2.INF:
				out.append("vicino al Colosso")
			if rig._opened != 1.0 and rig._shared == Vector2.INF:
				out.append("nell'aria pulita")
			if rig._led_tilt != INF or rig._led_turn != INF:
				out.append("accompagnata")
		CameraRig.Mode.FOCUS:
			out.append("mira" if rig._reach > 0.0 else "Focus")
		CameraRig.Mode.BURST:
			out.append("area" if rig._travel_share() > 0.0 else "carica")
	if rig._shake_left > 0.0:
		out.append("scossa")
	if rig._punch > 0.0:
		out.append("scatto")
	if rig.free_config != null and _on_least(rig):
		out.append("sul minimo dal terreno")
	return out


# Se è il minimo dal terreno a decidere la quota dell'occhio.
static func _on_least(rig: CameraRig) -> bool:
	var plain: float = _looked(rig).y + CameraConfig.eye_offset_for(rig._tilt, rig._distance * (1.0 - rig._punch)).y
	return rig.terrain.height_at(Vector2(rig.global_position.x, rig.global_position.z)) + rig.free_config.ground_margin > plain


# Tutte le viste, coi passaggi: classica (col mouse), Focus, mira, carica, area, ritorno.
static func _tour(cameras: Array[CameraRig], at: Vector2, watch: Callable) -> void:
	var move: TechniqueData = CanyonChecksMoves.RAILSHOT
	var goal: Vector2 = at + Vector2.LEFT * move.attack_range
	for rig: CameraRig in cameras:
		_stand(rig, at)
		rig._snap = true
	_play(cameras, 0.1, watch)
	for pixels: Vector2 in [Vector2(300.0, 400.0), Vector2(300.0, -800.0), Vector2(200.0, 100.0)]:
		for rig: CameraRig in cameras:
			rig.on_looked(pixels)
		_play(cameras, 0.1, watch)
	for reach: float in [0.0, REACH]:
		for rig: CameraRig in cameras:
			rig.on_spotlight_changed(0, reach)
		_play(cameras, 0.6, watch)
	for rig: CameraRig in cameras:
		_load_burst(rig, move, at, at, goal)
		rig.on_spotlight_changed(-1, 0.0)
	_play(cameras, 0.8, watch)
	for rig: CameraRig in cameras:
		rig.on_technique_launched(0, move, at, at, goal)
		rig.on_technique_queue_changed(PackedInt32Array())
		rig.on_shot_landed(0, move, at, at, goal)
	_play(cameras, 4.0, watch)


# Una griglia di posti lontani da rocce e bordo; quelli nel torrente sono "sull'acqua".
static func _open_places(shape: MapShape) -> PackedVector2Array:
	var out := PackedVector2Array()
	var room: Rect2 = shape.bounds()
	var z: float = room.position.y
	while z < room.end.y:
		var x: float = room.position.x
		while x < room.end.x:
			var at := Vector2(x, z)
			if shape.nearest_inside(at) == at and MapShape.nearest_on(at, shape.stop_line()).distance_to(at) > OPEN_ROOM and _far_from_rocks(shape, at):
				out.append(at)
			x += OPEN_ROOM
		z += OPEN_ROOM
	return out


static func _far_from_rocks(shape: MapShape, at: Vector2) -> bool:
	return shape.obstacles.all(func(obstacle: MapObstacle) -> bool:
		return obstacle.kind != MapObstacle.Kind.ROCK or MapShape.nearest_on(at, obstacle.points).distance_to(at) > OPEN_ROOM)


# --- Dentro il bordo -----------------------------------------------------------------

# Contro il bordo, in otto versi, tutto il giro senza stacchi: classica, mira, carica, area di un
# colpo lungo la linea, ritorno. Mirando e nella raffica, dove la telecamera va e dove si ferma, il
# punto guardato non sta mai oltre la linea su cui ci si ferma; la gemella senza mappa dice che
# prima ci andava. Nel mezzo di un passaggio può tagliare per un attimo una rientranza del bordo:
# poco andando verso mira e raffica (CUT_CORNER), di più nel ritorno, che è una linea dritta
# dall'area al domatore (RETURN_CORNER). Tutto si rifà col domatore lontano dal colpo quanto il
# gioco permette. A mano si mettono solo dove stanno domatore e mostro, la girata e il primo
# fotogramma del giro; il resto sono i segnali della partita. Il Focus sulla lista non c'è: lì
# lo sguardo è libero.
static func _inside_check(test: CanyonGameTest, shape: MapShape) -> void:
	var cameras: Array[CameraRig] = [_camera(test, shape, test._terrain), _camera(test, null, test._terrain)]
	var out: Array[float] = [0.0, 0.0]
	var passed: Dictionary[String, int] = {}  # per passaggio: i fotogrammi in cui senza mappa si va fuori
	var crossing: Dictionary[String, float] = {}  # e quanto sta fuori, al più, nel mezzo
	for passage: String in PASSAGES:
		for name: String in [passage, passage + FAR]:
			passed[name] = 0
			crossing[name] = 0.0
	var measure: Callable = func(passage: String) -> void:
		for k: int in cameras.size():
			var target: Vector2 = cameras[k]._tamer + (cameras[k]._target()[0] as Vector2)
			var shown: Vector2 = cameras[k]._tamer + cameras[k]._offset
			var far: float = target.distance_to(shape.nearest_inside(target))
			var beyond: float = shown.distance_to(shape.nearest_inside(shown))
			if shown.distance_to(target) < CameraRig.SNAP_DISTANCE:
				far = maxf(far, beyond)
			elif k == 0:
				crossing[passage] = maxf(crossing[passage], beyond)
			out[k] = maxf(out[k], far)
			passed[passage] += int(k == 1 and far > CanyonChecksAim.ON_LINE)
	# I giri: dov'è il domatore, chi lancia, i due punti del colpo, la mossa, e come si chiama il giro.
	var rounds: Array[Array] = []
	var line: PackedVector2Array = shape.stop_line()
	var along: TechniqueData = CanyonChecksMoves.RAILSHOT
	for k: int in range(0, line.size() - 1, 12):
		var at: Vector2 = shape.nearest_inside(line[k])
		rounds.append([at, at, at, shape.nearest_inside(at + line[k].direction_to(line[k + 1]) * along.attack_range), along, ""])
	var zones: CombatZones = test.get_node(^"Main/CombatZones")
	var far_places: Array[Array] = _far_shots(shape, zones.config.perimeter_radius)
	for far: Array in far_places:
		rounds.append([far[0], far[1], far[2], far[2], FAR_MOVE, FAR])
	var played: int = 0
	var back: int = 0  # giri finiti fermi sul domatore, nella vista classica
	for given: Array in rounds:
		var move: TechniqueData = given[4]
		for view: int in VIEWS:
			for rig: CameraRig in cameras:
				_face(rig, 360.0 / VIEWS * view)
				_part(rig, given[0], given[1])
				rig._snap = true
				rig._process(FRAME)
				rig.on_spotlight_changed(0, REACH)
			_play(cameras, 1.2, measure.bind(PASSAGES[0] + given[5]))
			for rig: CameraRig in cameras:
				_load_burst(rig, move, given[1], given[2], given[3])
				_part(rig, given[0], given[1])
				rig.on_spotlight_changed(-1, 0.0)
			_play(cameras, 0.5, measure.bind(PASSAGES[1] + given[5]))
			for rig: CameraRig in cameras:
				rig.on_technique_launched(0, move, given[1], given[2], given[3])
			_play(cameras, 0.8, measure.bind(PASSAGES[2] + given[5]))
			# La coda è vuota: la sosta, poi la telecamera torna da sola.
			for rig: CameraRig in cameras:
				rig.on_technique_queue_changed(PackedInt32Array())
			_play(cameras, cameras[0].config.burst_hold_seconds + 3.0, measure.bind(PASSAGES[3] + given[5]))
			played += 1
			back += int(cameras[0].mode() == CameraRig.Mode.CLASSIC and cameras[0]._offset == Vector2.ZERO)
	for rig: CameraRig in cameras:
		rig.free()
	test._check("mirando e nella raffica la telecamera non va a guardare, e non si ferma a guardare, oltre la linea su cui ci si ferma",
			out[0] <= CanyonChecksAim.ON_LINE and passed[PASSAGES[0]] > 0 and passed[PASSAGES[1]] + passed[PASSAGES[2]] > 0,
			"fuori al più %.4f; senza mappa %.2f; fotogrammi in cui senza mappa va fuori: %s" % [out[0], out[1], passed])
	var into: Array[float] = [0.0, 0.0]
	for k: int in 3:
		into[0] = maxf(into[0], crossing[PASSAGES[k]])
		into[1] = maxf(into[1], crossing[PASSAGES[k] + FAR])
	test._check("col domatore accanto a chi lancia, nei passaggi verso mira, carica e area la passa al più di %.2f, e nel ritorno dalla raffica al più di %.2f" % [CUT_CORNER, RETURN_CORNER],
			into[0] <= CUT_CORNER and crossing[PASSAGES[3]] <= RETURN_CORNER and back == played, "%s; tornate %d su %d" % [crossing, back, played])
	test._check("e col colpo più lontano che può, nei %d posti dove il ritorno taglia di più, al più di %.1f e nel ritorno di %.1f" % [FAR_PLACES, FAR_CUT_CORNER, FAR_RETURN_CORNER],
			far_places.size() == FAR_PLACES and into[1] <= FAR_CUT_CORNER and crossing[PASSAGES[3] + FAR] > crossing[PASSAGES[3]] and crossing[PASSAGES[3] + FAR] <= FAR_RETURN_CORNER,
			"verso il colpo %.3f, ritorno %.3f; domatore, chi lancia, colpo e quanto taglia la linea: %s" % [into[1], crossing[PASSAGES[3] + FAR], far_places])


# Il domatore in un punto, il mostro in un altro.
static func _part(rig: CameraRig, tamer: Vector2, monster: Vector2) -> void:
	rig.on_monster_positions_changed(PackedVector2Array([monster]))
	rig.follow_target(TerrainData.ground(rig.terrain, tamer))


# Dove la linea dritta dal colpo al domatore taglia di più il bordo, fra i punti dove ci si ferma:
# [domatore, chi lancia, colpo, quanto taglia]. Il mostro sta al più a `leash` dal domatore, dalla
# parte del colpo, e il colpo entro la gittata della mossa.
static func _far_shots(shape: MapShape, leash: float) -> Array[Array]:
	var found: Array[Array] = []
	var line: PackedVector2Array = shape.stop_line()
	for i: int in range(0, line.size() - 1, 3):
		var tamer: Vector2 = shape.nearest_inside(line[i])
		var best: Array = []
		for j: int in range(0, line.size() - 1, 3):
			var shot: Vector2 = shape.nearest_inside(line[j])
			var monster: Vector2 = shape.nearest_inside(tamer + (shot - tamer).limit_length(leash))
			if monster.distance_to(tamer) > leash or monster.distance_to(shot) > FAR_MOVE.attack_range:
				continue
			var cut: float = 0.0
			for step: int in range(1, 6):
				var p: Vector2 = tamer.lerp(shot, step / 6.0)
				cut = maxf(cut, p.distance_to(shape.nearest_inside(p)))
			if best.is_empty() or cut > best[3]:
				best = [tamer, monster, shot, cut]
		if not best.is_empty():
			found.append(best)
	found.sort_custom(func(one: Array, other: Array) -> bool: return one[3] > other[3])
	return found.slice(0, FAR_PLACES)


# --- Una mappa fatta a mano ----------------------------------------------------------

# Una roccia con le pareti a picco lungo una spezzata, da `low` a `high`, e le sue tabelle
# scritte come fa il forno: rosso il byte alto, verde quello basso.
static func _tall_wall(line: PackedVector2Array, low: float, high: float) -> MapShape:
	var shape := MapShape.new()
	var stone := MapObstacle.new()
	stone.kind = MapObstacle.Kind.ROCK
	stone.points = line
	stone.radius = 1.0
	stone.height = high - low
	shape.obstacles = [stone]
	shape.rock_room = 1.0
	shape.cell = CELL
	var room := Rect2(line[0], Vector2.ZERO)
	for p: Vector2 in line:
		room = room.expand(p)
	shape.rect = Rect2(room.position.floor(), room.size.ceil()).grow(ceilf((high - low) / FALL) + 12.0)
	shape.start = shape.rect.get_center()
	var size: Vector2i = shape.grid_size()
	var tops := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
	var floors := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
	for row: int in size.y:
		for column: int in size.x:
			var p: Vector2 = shape.rect.position + Vector2(column, row) * CELL
			var away: float = MapShape.nearest_on(p, line).distance_to(p) - stone.radius
			_write(tops, column, row, 1.0 if away <= 0.0 else 0.0)
			_write(floors, column, row, clampf(1.0 - maxf(away, 0.0) * FALL / (high - low), 0.0, 1.0))
	shape.roof_image = ImageTexture.create_from_image(tops)
	shape.eye_floor_image = ImageTexture.create_from_image(floors)
	shape.roof_min = low
	shape.eye_floor_min = low
	shape.roof_max = high
	shape.eye_floor_max = high
	return shape


static func _write(image: Image, column: int, row: int, share: float) -> void:
	var number: int = roundi(share * 65535.0)
	image.set_pixel(column, row, Color8(number >> 8, number & 255, 0))


# --- La telecamera della partita -------------------------------------------------------

# Chi disegna sprite e ha un'inclinazione diversa da quella della telecamera, adesso.
static func _leaning(test: CanyonGameTest) -> PackedStringArray:
	var main: Node = test.get_node(^"Main")
	var view: Basis = test._rig.global_basis
	var bases: Dictionary[String, Basis] = {"oggetti della mappa": test._props.prop_transform(0).basis, "orda": test._horde._quad_basis}
	for node: String in ["MonsterBars", "EliteBars", "TargetMarks"]:
		bases[node] = main.get_node(node).get(&"_basis")
	for node: String in ["Projectiles", "HitEffects", "AttackEffects", "Summons"]:
		var system: Node = main.get_node(node)
		bases[node] = Basis(system.get(&"_right"), system.get(&"_up"), view.z)
	bases["VolumeEffects"] = main.get_node(^"VolumeEffects").get(&"_view")
	var wrong := PackedStringArray()
	for title: String in bases:
		var basis: Basis = bases[title].orthonormalized()
		if basis.x.distance_to(view.x) > SAME or basis.y.distance_to(view.y) > SAME:
			wrong.append(title)
	for i: int in test._squad._view_sprites.size():
		# Lo sprite può pendere nel suo piano: conta il piano.
		if test._squad._view_sprites[i].global_basis.z.normalized().distance_to(view.z) > SAME:
			wrong.append("mostro %d" % i)
	return wrong


# Una raffica vera: il mostro accanto alla parete, la telecamera che ci sta sopra.
static func _game_burst_check(test: CanyonGameTest, shape: MapShape) -> void:
	var squad: Squad = test._squad
	var aim: AimPreview = test.get_node(^"Main/AimPreview")
	var before: Array[MonsterData] = squad.monsters.slice(0, 3)
	var turn: float = test._rig._look_turn
	var list: TechniqueWheel = test.get_node(^"Main/TechniqueWheel")
	list.hide()
	CanyonChecksMoves._give(squad, 0, "lemure", [CanyonChecksMoves.RAILSHOT])
	var slot: int = CanyonChecksMoves._slot(squad, 0, CanyonChecksMoves.RAILSHOT)
	var fall: float = _steepest(shape)
	var least: float = INF
	var steepest: float = 0.0
	var bursts: int = 0
	var frames: int = 0
	var wrong := {}
	for rock: Vector2 in CanyonChecksSquad._rocks(shape):
		var way: Vector2 = rock.direction_to(shape.nearest_free(rock, false))
		var at: Vector2 = shape.nearest_free(rock + way * OVER_ROCK, false)
		await CanyonChecksAim._open_with(test, PackedVector2Array([at, at, at]))
		# L'occhio sta oltre la roccia: si guarda dalla roccia verso il mostro.
		test._rig._look_turn = _facing(way)
		if await CanyonChecksAim._aim_at(test, aim, slot, at + way * CanyonChecksAim.WITHIN):
			CanyonChecksAim._confirm(aim)
		else:
			aim.on_choice_cancelled()
		squad.set_process(true)
		await test._key(KEY_SPACE)
		bursts += int(test._rig.mode() == CameraRig.Mode.BURST)
		var limit: float = test._clock + CanyonChecksAim.BURST_LIMIT
		while (test._time._burst_lock or test._rig.mode() != CameraRig.Mode.CLASSIC) and test._clock < limit:
			await test._frames(1)
			frames += 1
			least = minf(least, _room_of(test._rig, shape, fall))
			steepest = maxf(steepest, -test._rig.rotation_degrees.x - test._rig._tilt)
			for title: String in _leaning(test):
				wrong[title] = true
		await test._seconds(SETTLE_SECONDS)
	list.show()
	test._rig._look_turn = turn
	for i: int in before.size():
		CanyonChecksSquad._put_line(squad, i, before[i], 0)
	test._put_tamer(shape.start)
	test._rig._snap = true
	await test._frames(2)
	test._check("in partita, con raffiche vere accanto alle rocce: l'occhio fuori dalla pietra, sprite, barre, segni e oggetti inclinati come la telecamera",
			bursts == CanyonChecksSquad._rocks(shape).size() and steepest > 1.0 and least >= test._rig.free_config.ground_margin - ROUNDING and wrong.is_empty(),
			"%d raffiche, %d fotogrammi; spazio sul tetto %.3f, inclinata al più di %.1f gradi in più; storti: %s" % [bursts, frames, least, steepest, wrong.keys()])


# Nel Focus, dentro il canyon, l'occhio sta già sopra ogni roccia: qui sotto gli si mette una
# parete alta fatta a mano. Si mira, e il punto mirato sta sotto il cursore.
static func _game_focus_check(test: CanyonGameTest) -> void:
	var rig: CameraRig = test._rig
	var shape: MapShape = test._terrain.shape
	var aim: AimPreview = test.get_node(^"Main/AimPreview")
	var slot: int = CanyonChecksAim._longest(aim, TechniqueData.Shape.CIRCLE)
	await CanyonChecksAim._open_with(test, PackedVector2Array([shape.start, shape.start, shape.start]))
	rig.on_spotlight_changed(aim._owner_slots[slot], aim._techniques[slot].attack_range)
	rig._snap = true
	await test._frames(3)
	aim.on_technique_chosen(slot)
	var eye: Vector3 = rig.global_position
	var at: Vector2 = test._flat(eye)
	rig.set(&"map_shape", _tall_wall(PackedVector2Array([at, at + Vector2.RIGHT]), eye.y - 12.0, eye.y - rig.free_config.ground_margin + TALL_LIFT))
	await test._seconds(1.0)
	var lift: float = rig.global_position.y - eye.y
	var worst: float = 0.0
	var pixels: Vector2 = test.get_viewport().get_visible_rect().size
	for spot: Vector2 in [Vector2(0.5, 0.5), Vector2(0.3, 0.35), Vector2(0.7, 0.35), Vector2(0.35, 0.75), Vector2(0.65, 0.7)]:
		var motion := InputEventMouseMotion.new()
		motion.position = pixels * spot
		aim._input(motion)
		var ground: Vector2 = aim._cursor_on_ground()
		worst = maxf(worst, rig.unproject_position(TerrainData.ground(test._terrain, ground)).distance_to(motion.position))
	var wrong: PackedStringArray = _leaning(test)
	aim.on_choice_cancelled()
	rig.set(&"map_shape", shape)
	await CanyonChecksAim._launch_queue(test)
	test._check("nel Focus, con la telecamera alzata: il punto mirato sta sotto il cursore, e tutti hanno la sua inclinazione",
			lift > TALL_LIFT - 0.1 and worst < CURSOR_PIXELS and wrong.is_empty(), "alzata di %.2f, scarto %.2f pixel; storti: %s" % [lift, worst, wrong])
