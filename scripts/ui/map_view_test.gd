class_name MapViewTest
extends Node3D
## La vetrina della mappa (docs/PIANO_MAPPE.md, passo M0):
## scenes/tests/test_map_view.tscn. Il canyon da solo, senza gioco, con una
## camera sua, coi numeri di quella della partita (data/config/camera.tres e
## free_camera.tres), e il filtro HD-2D.
## Aperta senza opzioni si gira a mano: WASD sposta il punto guardato (fin dove il
## domatore può stare: sulla linea su cui ci si ferma scivola, non la passa), 1/2/3
## l'atmosfera, F la vista (classica, Focus, rincorsa), Q/E tenuti premuti girano la
## camera tutto attorno, Z/X la inclinano, G le figure di prova, B le sagome di chi è
## coperto, H il filtro, T il tempo lento del Focus. Nella partita gira e inclina il mouse.
## Opzioni (dopo "--"):
##   --check         i controlli automatici. Nel pannello Output un "[ok]" o
##                   "[NO]" per controllo, poi la riga
##                   "Vetrina della mappa: tutto come previsto (N controlli)."
##                   oppure l'elenco di cosa non va. I controlli che guardano
##                   l'immagine (SCREEN_CHECKS) vogliono uno schermo: senza
##                   (--headless) scrivono "[--]" e la riga finale dice quanti
##                   ne mancano.
##   --tour=DIR      salva in DIR, per ogni atmosfera e ogni punto del giro, la
##                   vista classica e quella del Focus girata, senza e con le
##                   figure: <atmosfera>_<punto>_<vista>[_figure].png. Poi il giro
##                   della camera attorno al domatore, con le figure e nella sola
##                   atmosfera con cui si parte: partenza, guadi e un posto vicino a
##                   ogni bordo (RIM_SPOTS), otto versi (ORBIT_TURNS), due inclinazioni:
##                   <atmosfera>_giro_<punto>_verso_<dove>_<gradi>.png.
##                   E, in ogni atmosfera, le figure dietro qualcosa (COVER_SPOTS), per
##                   giudicare le sagome: <atmosfera>_sagome_<posto>_<vista>.png; se in
##                   una di queste viste nessuno è coperto, lo dice una riga "ATTENZIONE".
##                   Senza schermo, o se un'immagine non si scrive, finisce con
##                   codice 1.
##   --at=X,Z        aggiunge al giro un punto a scelta (si chiama "punto"),
##                   per guardare un posto preciso della mappa: anche il giro della
##                   camera attorno a lui, da dentro e da fuori il bordo
##   --only-at       nel giro solo il punto di --at
##   --frames=DIR    salva in DIR l'acqua che si muove, dal punto di --at (o dal primo
##                   guado): FRAME_COUNT immagini ogni FRAME_SECONDS di gioco, dalla
##                   vista classica e da quella del Focus
##   --speed=S       in --frames, la velocità del gioco (0.1 = come nel Focus)
##   --orbit-report  misura il giro della camera di --tour, negli otto versi: per ogni
##                   vista quanto cielo, quante pietre davanti, quanto è chiaro il terreno
##                   e quanto la camera sta sopra terra e rocce (MapViewReport). Non è
##                   un controllo: scrive i numeri e basta.
##   --contrast-report  misura quanto le creature risaltano in ogni punto del giro e
##                   vicino ai quattro bordi, in ogni atmosfera e negli otto versi (il
##                   controllo "risalto" guarda solo a nord). Anche questo scrive e basta.
##   --mood=N        l'atmosfera con cui si parte (e quella di --frames); con --check
##                   non conta: i controlli partono sempre da quella della mappa
##   --quit-at-end   si chiude da sola alla fine (codice 1 se qualcosa non va)

## Quanti controlli fa --check: se ne esce uno di meno, uno si è rotto a metà.
const EXPECTED_CHECKS: int = 49
## I controlli che guardano l'immagine.
const SCREEN_CHECKS: Array[String] = ["vuoto", "schermo largo", "schermo stretto",
		"tinte piatte", "scuro", "non nero", "avanti e indietro", "ritorno", "si vedono", "risalto",
		"sagoma coperta", "sagoma scoperta", "sagoma a metà", "sagoma fra figure"]
## Le finestre che non sono 16:9: anche lì non si deve vedere il vuoto.
const WIDE_SCREEN: Vector2i = Vector2i(2560, 1080)
const NARROW_SCREEN: Vector2i = Vector2i(1280, 1024)
## Di quanto può sbagliare una sonda, in unità (l'altezza è scritta a 16 bit).
const PROBE_TOLERANCE: float = 0.02
## Quante sonde scrive il forno.
const PROBE_COUNT: int = 64
## Quanti vertici del terreno si confrontano con la mappa, e di quanto possono
## scostarsi (unità).
const VERTEX_SAMPLES: int = 2000
const VERTEX_TOLERANCE: float = 0.01
const MAX_TRIANGLES: int = 400000
const MOOD_COUNT: int = 3
## Il colore che non deve mai vedersi: il vuoto oltre il terreno.
const VOID_COLOR: Color = Color(1.0, 0.0, 1.0)
## Quanti pixel quasi neri (MapViewMeasure.BLACK_LUMA) ci possono essere.
const MAX_BLACK_SHARE: float = 0.02
## Di quanto può cambiare l'immagine tornando alla stessa atmosfera (su 255).
const MAX_MOOD_DRIFT: float = 1.0
## Tinte piatte: quanti pixel dentro una sfumatura morbida
## (MapViewMeasure.count_soft) può avere un'immagine.
const MAX_SOFT_PIXELS: int = 200
## Il momento dell'acqua (secondi) in cui la si ferma per le immagini.
const STILL_WATER_SECONDS: float = 10.0
## La sequenza di --frames: quante immagini, e quanti secondi di gioco fra due.
const FRAME_COUNT: int = 8
const FRAME_SECONDS: float = 0.2
## Per essere "la parete" un ostacolo di roccia deve essere lungo almeno così.
const WALL_MIN_LENGTH: float = 8.0
## Quanto in fretta si sposta il punto guardato (unità al secondo).
const WALK_SPEED: float = 20.0
## E quanto in fretta, al massimo, la camera si alza e si riabbassa per non farsi
## coprire dal terreno (unità al secondo).
const LIFT_SPEED: float = 30.0
## Tenendo premuti Q/E e Z/X: di quanti gradi al secondo la camera gira e si inclina.
const TURN_SPEED: float = 90.0
const TILT_SPEED: float = 15.0
## Ogni quanto si riscrive la riga in alto, coi fotogrammi al secondo.
const STATUS_SECONDS: float = 0.25
## Verso dove guarda la camera, ogni 45 gradi di girata.
const COMPASS: Array[String] = ["nord", "nord-ovest", "ovest", "sud-ovest", "sud", "sud-est",
		"est", "nord-est"]
## Il giro della camera: oltre a partenza e guadi, un posto vicino a ogni bordo (x, z).
const RIM_SPOTS: Dictionary[String, Vector2] = {"parete_nord": Vector2(-38.0, -62.0),
		"parete_est": Vector2(66.0, 0.0), "orlo_sud": Vector2(10.0, 62.0),
		"parete_ovest": Vector2(-64.0, 0.0)}
## Le girate con cui si guarda tutto attorno: una ogni 45 gradi, da nord in senso orario
## (nord, nord-est, est, ...). Le usano il giro, le misure e i controlli sull'immagine.
const ORBIT_TURNS: Array[float] = [0.0, 315.0, 270.0, 225.0, 180.0, 135.0, 90.0, 45.0]
## Dove si guardano le sagome: contro il bordo est visto da fuori, contro la parete bassa e
## contro un gruppo di massi visti da dietro. Per ogni posto la girata con cui chi sta lì
## finisce coperto, e dove stanno (x, z), contro la roccia, dove nella partita ci si ferma:
## il domatore, che è anche il punto guardato, e i tre mostri ("allies", nell'ordine delle
## figure), poi qualcuno dell'orda ("horde"). Il resto dell'orda sta attorno come sempre.
## Sono posti scelti a mano sul canyon di oggi: se la ricetta sposta una roccia, il giro
## scrive una riga "ATTENZIONE" per ogni vista in cui non è più coperto nessuno.
const COVER_SPOTS: Dictionary[String, Dictionary] = {
	"bordo_est": {"turn": 90.0,
			"allies": [Vector2(71.9, 0.0), Vector2(71.5, 3.5), Vector2(72.2, -3.0), Vector2(70.6, 6.5)],
			"horde": [Vector2(70.9, -6.0), Vector2(70.5, 9.5), Vector2(69.5, -9.0)]},
	"parete_bassa": {"turn": -5.0,
			"allies": [Vector2(45.6, -16.8), Vector2(43.6, -17.0), Vector2(48.3, -16.4), Vector2(41.0, -16.4)],
			"horde": [Vector2(38.0, -16.2), Vector2(36.0, -14.6), Vector2(50.5, -15.6)]},
	"massi": {"turn": 0.0,
			"allies": [Vector2(-45.9, -22.3), Vector2(-44.3, -21.8), Vector2(-47.4, -22.3), Vector2(-45.0, -23.6)],
			"horde": [Vector2(-43.6, -21.2), Vector2(-48.4, -21.6)]},
}
## Quanti posti o viste sbagliati scrive un controllo, al massimo.
const MAX_LISTED: int = 8

enum View { CLASSIC, FOCUS, WINDUP }
const VIEW_NAMES: Array[String] = ["classica", "focus", "rincorsa"]

@export var map: MapData
@export var camera_config: CameraConfig
## La telecamera libera della partita: da qui le inclinazioni permesse.
@export var free_camera: FreeCameraConfig
## Per il tasto T: la velocità del gioco normale e quella del Focus.
@export var time_config: TimeConfig
## Dove si torna con Esc guardando a mano: la partita, da cui la vetrina si apre
## (schermata della squadra, tasto M). Vuoto = Esc non fa niente.
@export_file("*.tscn") var exit_scene: String = "res://scenes/main.tscn"

@onready var _terrain: MapTerrain = %Map
@onready var _props: MapProps = %Map.get_node("Props")
@onready var _camera: Camera3D = %Camera
@onready var _filter: CanvasLayer = %Hd2dFilter
@onready var _figures: MapViewFigures = %Figures
@onready var _hud: CanvasLayer = %Hud
@onready var _line: Label = %Line

var _check_mode: bool = false
# Si guarda a mano: niente controlli, giro o misure in corso.
var _by_hand: bool = false
var _quit_at_end: bool = false
var _tour_folder: String = ""
var _frames_folder: String = ""
var _orbit_report: bool = false
var _contrast_report: bool = false
var _mood: int = -1
var _frames_speed: float = 1.0
# Il punto in più chiesto con --at (x, z), se c'è.
var _extra_point: Vector2 = Vector2.INF
var _only_extra: bool = false
# Quello che si è chiesto alla camera: il punto guardato, la vista, di quanto è girata.
var _spot: Vector2 = Vector2.ZERO
var _view: View = View.CLASSIC
var _turn: float = 0.0
# L'inclinazione scelta per la vista classica.
var _look_tilt: float = 0.0
# E dove è adesso: ci arriva piano, come quella della partita.
var _shown_tilt: float = 0.0
var _shown_distance: float = 0.0
var _shown_turn: float = 0.0
var _shown_ground: float = 0.0
var _shown_lift: float = 0.0
# L'inclinazione vera, con l'alzata: quella che seguono figure e oggetti.
var _eye_tilt: float = 0.0
# Chi dice di quanto alzarla perché non finisca sotto terra.
var _lifter: MapViewCamera
# La linea su cui si ferma il domatore, chiusa: coi tasti il punto guardato non la passa.
var _stop_line: PackedVector2Array = PackedVector2Array()
var _slow: bool = false
var _mood_shown: int = 0
var _status_left: float = 0.0
var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _skipped: PackedStringArray = PackedStringArray()


func _ready() -> void:
	_read_args()
	_camera.fov = camera_config.fov_degrees
	_terrain.mood_changed.connect(func(index: int) -> void: _mood_shown = index)
	var by_hand: bool = not (_check_mode or _orbit_report or _contrast_report
			or not _tour_folder.is_empty() or not _frames_folder.is_empty())
	_by_hand = by_hand
	# A mano si parte come nella partita; le prove hanno sempre l'inclinazione di camera.tres.
	_look_tilt = free_camera.tilt_start if by_hand else camera_config.tilt_degrees
	set_process(by_hand and _has_whole_map())
	_hud.visible = by_hand
	_figures.visible = by_hand
	if _has_whole_map():
		_lifter = MapViewCamera.new(map)
		_stop_line = MapChecksRocks.stop_line_of(map.shape)
		_mood_shown = map.look.default_mood
		look(map.shape.start, View.CLASSIC, 0.0)
	if _mood >= 0 and not _check_mode:
		_terrain.apply_mood(_mood)
	var saved: bool = true
	if _check_mode:
		await _run_checks()
	if not _tour_folder.is_empty():
		saved = await _run_tour() and saved
	if not _frames_folder.is_empty():
		saved = await _run_frames() and saved
	if _orbit_report:
		saved = await _run_report(MapViewReport.orbit) and saved
	if _contrast_report:
		saved = await _run_report(MapViewReport.contrast) and saved
	if _check_mode:
		_finish(saved)
	elif _quit_at_end:
		get_tree().quit(0 if saved else 1)


func _process(delta: float) -> void:
	orbit(held_orbit(), delta)
	advance(Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down"), delta)
	_status_left -= delta
	if _status_left <= 0.0:
		_status_left = STATUS_SECONDS
		_line.text = _status_line()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_ESCAPE:
			if _by_hand and not exit_scene.is_empty():
				get_viewport().set_input_as_handled()
				get_tree().change_scene_to_file(exit_scene)
				return
		KEY_1, KEY_2, KEY_3:
			_terrain.apply_mood(key.physical_keycode - KEY_1)
		KEY_F:
			_view = ((_view + 1) % View.size()) as View
		KEY_G:
			_figures.visible = not _figures.visible
		KEY_B:
			_figures.show_silhouettes(not _figures.silhouettes_shown())
		KEY_H:
			_filter.visible = not _filter.visible
		KEY_T:
			_slow = not _slow
			_terrain.on_sim_speed_changed(time_config.focus_speed if _slow else time_config.normal_speed)
	_status_left = 0.0  # la riga in alto risponde subito


## Le righe in alto a sinistra: cosa si sta guardando e quanto va veloce, e i tasti.
func _status_line() -> String:
	return "%s  ·  vista %s, verso %s, inclinata %.0f°  ·  %s  ·  sagome %s  ·  %d fps\nWASD muovi   Q E gira   Z X inclina   F vista   1 2 3 atmosfera   G figure   B sagome   H filtro   T tempo   Esc torna al gioco" % [
			map.look.moods[_mood_shown].label.to_upper(), VIEW_NAMES[_view], heading(_turn),
			_view_tilt(_view), "tempo lento" if _slow else "tempo normale",
			"accese" if _figures.silhouettes_shown() else "spente",
			roundi(Engine.get_frames_per_second())]


## Verso dove guarda la camera girata di tanti gradi: "nord", "nord-ovest", ...
static func heading(turn: float) -> String:
	return COMPASS[roundi(fposmod(turn, 360.0) / 45.0) % COMPASS.size()]


## I tasti che girano e inclinano la camera, tenuti premuti adesso: x = girata (Q -1,
## E +1), y = inclinazione (Z -1: più bassa, X +1: più dall'alto).
func held_orbit() -> Vector2:
	return Vector2(float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q)),
			float(Input.is_physical_key_pressed(KEY_X)) - float(Input.is_physical_key_pressed(KEY_Z)))


func _read_args() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--check":
			_check_mode = true
		elif arg == "--quit-at-end":
			_quit_at_end = true
		elif arg == "--orbit-report":
			_orbit_report = true
		elif arg == "--contrast-report":
			_contrast_report = true
		elif arg == "--only-at":
			_only_extra = true
		elif arg.begins_with("--tour="):
			_tour_folder = arg.trim_prefix("--tour=")
		elif arg.begins_with("--frames="):
			_frames_folder = arg.trim_prefix("--frames=")
		elif arg.begins_with("--speed="):
			_frames_speed = arg.trim_prefix("--speed=").to_float()
		elif arg.begins_with("--mood="):
			_mood = arg.trim_prefix("--mood=").to_int()
		elif arg.begins_with("--at="):
			var numbers: PackedFloat64Array = arg.trim_prefix("--at=").split_floats(",")
			if numbers.size() == 2:
				_extra_point = Vector2(numbers[0], numbers[1])


# ---------------------------------------------------------------------------
# La camera e il giro


## I punti del giro: nome (per i file) e posto (x, z).
func tour_points() -> Array[Dictionary]:
	var north: int = 0 if map.shape.fords[0].y < map.shape.fords[1].y else 1
	var center: Vector2 = map.shape.field.get_center()
	return [
		{"name": "partenza", "at": map.shape.start},
		{"name": "guado_nord", "at": map.shape.fords[north]},
		{"name": "guado_sud", "at": map.shape.fords[1 - north]},
		{"name": "parete_bassa", "at": _rock_spot(true)},
		{"name": "massi", "at": _rock_spot(false)},
		{"name": "estremo_nord", "at": Vector2(center.x, map.shape.field.position.y)},
		{"name": "estremo_sud", "at": Vector2(center.x, map.shape.field.end.y)},
		{"name": "estremo_est", "at": Vector2(map.shape.field.end.x, center.y)},
		{"name": "estremo_ovest", "at": Vector2(map.shape.field.position.x, center.y)},
	]


## Le viste del giro della camera: posto (nome e x, z), girata, inclinazione. La più
## bassa che il giocatore può scegliere, e quella con cui comincia la partita. Col punto
## di --at anche attorno a lui, e con --only-at solo lì.
func orbit_shots() -> Array[Dictionary]:
	var spots: Dictionary[String, Vector2] = {}
	if not _only_extra:
		for point: Dictionary in tour_points().slice(0, 3):  # la partenza e i due guadi
			spots[point["name"]] = point["at"]
		spots.merge(RIM_SPOTS)
	if _extra_point.is_finite():
		spots["punto"] = _extra_point
	var shots: Array[Dictionary] = []
	for spot_name: String in spots:
		for tilt: float in [free_camera.tilt_min, free_camera.tilt_start]:
			for turn: float in ORBIT_TURNS:
				shots.append({"name": spot_name, "at": spots[spot_name], "turn": turn, "tilt": tilt})
	return shots


## Mette la camera su una vista del giro.
func look_orbit(shot: Dictionary) -> void:
	_look_tilt = shot["tilt"]
	look(shot["at"], View.CLASSIC, shot["turn"])


## Mette la camera su una delle viste di game_views(), girata di `turn` gradi. Chi la usa
## rimette poi l'inclinazione di sempre (look_orbit).
func look_from(at: Vector2, shot: Array, turn: float) -> void:
	_look_tilt = shot[2]
	look(at, shot[1], turn)


## Come look_from, ma solo la camera (vedi aim).
func aim_from(at: Vector2, shot: Array, turn: float) -> void:
	_look_tilt = shot[2]
	aim(at, shot[1], turn)


## Le viste della partita che la vetrina sa prendere: nome (per i file e i messaggi),
## vista, inclinazione della vista classica. La classica con l'inclinazione con cui si
## parte e con la più bassa che il giocatore può scegliere, il Focus e la rincorsa. Da
## qui si guardano le sagome (COVER_SPOTS) e fanno il giro i controlli tutto attorno.
func game_views() -> Array[Array]:
	return [["classica_%.0f" % free_camera.tilt_start, View.CLASSIC, free_camera.tilt_start],
			["classica_%.0f" % free_camera.tilt_min, View.CLASSIC, free_camera.tilt_min],
			[VIEW_NAMES[View.FOCUS], View.FOCUS, camera_config.tilt_degrees],
			[VIEW_NAMES[View.WINDUP], View.WINDUP, camera_config.tilt_degrees]]


## La parete bassa (wall) o il primo gruppo di massi; null se non c'è.
func rock_obstacle(wall: bool) -> MapObstacle:
	for obstacle: MapObstacle in map.shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.ROCK or obstacle.points.is_empty():
			continue
		var length: float = 0.0
		for i: int in obstacle.points.size() - 1:
			length += obstacle.points[i].distance_to(obstacle.points[i + 1])
		if (length >= WALL_MIN_LENGTH) == wall:
			return obstacle
	return null


## Il suo mezzo.
func _rock_spot(wall: bool) -> Vector2:
	var obstacle: MapObstacle = rock_obstacle(wall)
	return obstacle.points[obstacle.points.size() / 2] if obstacle != null else map.shape.start


## La bocca della gola da cui il torrente entra nel campo, a nord: il primo
## punto dell'acqua dentro il campo. Da lì si guarda su per la gola, dove la
## grande parete è interrotta.
func _gorge_mouth() -> Vector2:
	for obstacle: MapObstacle in map.shape.obstacles:
		if obstacle.kind == MapObstacle.Kind.WATER:
			for point: Vector2 in obstacle.points:
				if map.shape.field.has_point(point):
					return point
	return map.shape.start


func _view_tilt(view: View) -> float:
	match view:
		View.FOCUS:
			return camera_config.focus_tilt_degrees
		View.WINDUP:
			return camera_config.windup_tilt_degrees
	return _look_tilt


func _view_distance(view: View) -> float:
	match view:
		View.FOCUS:
			return camera_config.focus_distance
		View.WINDUP:
			return camera_config.windup_distance
	return camera_config.distance


## Mette la camera: guarda il punto `at` del terreno, con l'inclinazione e la distanza
## della vista, girata di `turn` gradi (0 = verso nord, 90 = ovest, 180 = sud).
## Subito, senza passaggi; le figure le vanno attorno.
func look(at: Vector2, view: View, turn: float) -> void:
	aim(at, view, turn)
	_figures.place_at(_spot)
	_tell_turned()


## Solo la camera: figure e oggetti restano come sono (per le prove che ne guardano tante).
func aim(at: Vector2, view: View, turn: float) -> void:
	_spot = at
	_view = view
	_turn = turn
	_settle_camera()


## Finisce subito il passaggio della camera e delle figure.
func settle() -> void:
	look(_spot, _view, _turn)


## Sposta il punto guardato per `delta` secondi: `direction` è come la si vede sullo
## schermo (x = destra, y = in giù). Camminando non si passa la linea su cui si ferma il
## domatore: spinti di sbieco ci si scivola lungo. Camera e figure gli vanno dietro.
## (look e aim invece mettono il punto dove gli si dice, anche oltre il bordo: servono
## al giro e a --at.)
func advance(direction: Vector2, delta: float) -> void:
	_spot = _walked(_spot, CameraConfig.turn_ground(direction, _turn) * WALK_SPEED * delta)
	var share: float = 1.0 - exp(-camera_config.transition_speed * delta)
	_shown_tilt = lerpf(_shown_tilt, _view_tilt(_view), share)
	_shown_distance = lerpf(_shown_distance, _view_distance(_view), share)
	_shown_turn = lerpf(_shown_turn, _turn, share)
	_shown_ground = lerpf(_shown_ground, map.shape.height_at(_spot), share)
	_place_camera(share, LIFT_SPEED * delta)
	_figures.follow(_spot, delta)
	_tell_turned()


# Dove arriva chi parte da `from` e fa il passo `step`. Un passo lungo si fa a pezzi di
# una cella: a ogni pezzo chi esce dalla linea torna sul suo punto più vicino, e così
# le scivola lungo.
func _walked(from: Vector2, step: Vector2) -> Vector2:
	if step.is_zero_approx():
		return from
	if _stop_line.is_empty():  # una mappa senza bordo: resta il riquadro del campo
		return (from + step).clamp(map.shape.field.position, map.shape.field.end)
	var pieces: int = ceili(step.length() / map.shape.cell)
	var at: Vector2 = from
	for i: int in pieces:
		at += step / pieces
		if not Geometry2D.is_point_in_polygon(at, _stop_line):
			at = MapChecksRocks.nearest_on(at, _stop_line)
	return at


## Gira e inclina la camera per `delta` secondi (vedi held_orbit). Gira senza fine;
## l'inclinazione sta fra quelle permesse nella partita, e vale per la vista classica.
func orbit(direction: Vector2, delta: float) -> void:
	_turn += direction.x * TURN_SPEED * delta
	if direction.y != 0.0:
		_look_tilt = clampf(_look_tilt + direction.y * TILT_SPEED * delta, free_camera.tilt_min,
				free_camera.tilt_max)


func spot() -> Vector2:
	return _spot


func current_view() -> View:
	return _view


func eye() -> Vector3:
	return _camera.global_position


func shown_tilt() -> float:
	return _eye_tilt


func shown_lift() -> float:
	return _shown_lift


func camera() -> Camera3D:
	return _camera


func figures() -> MapViewFigures:
	return _figures


func filter() -> CanvasLayer:
	return _filter


func terrain() -> MapTerrain:
	return _terrain


## Di quanti gradi sono girate le viste di fianco dei controlli: quanto girava la camera
## nel Focus e nella raffica prima della telecamera libera.
func turn_degrees() -> float:
	return maxf(camera_config.focus_turn_degrees, camera_config.burst_turn_degrees)


func _settle_camera() -> void:
	_shown_tilt = _view_tilt(_view)
	_shown_distance = _view_distance(_view)
	_shown_turn = _turn
	_shown_ground = map.shape.height_at(_spot)
	_place_camera(1.0)


# Mette la camera dov'è arrivata, alzandola di quanto serve: `share` è quanta strada fa
# adesso verso l'alzata giusta, e `most` al massimo quante unità. Mai però sotto quella che la tiene fuori da terra.
# Alzata, continua a guardare lo stesso punto: si inclina di più.
func _place_camera(share: float, most: float = INF) -> void:
	var offset: Vector3 = CameraConfig.eye_offset_for(_shown_tilt, _shown_distance)
	# L'altezza del punto guardato arriva in ritardo: la differenza conta come alzata.
	var late: float = map.shape.height_at(_spot) - _shown_ground
	var needed: Vector2 = (_lifter.lift_for(_spot, _shown_tilt, _shown_distance, _shown_turn)
			+ Vector2.ONE * late).max(Vector2.ZERO)
	var step: float = clampf((needed.y - _shown_lift) * share, -most, most)
	_shown_lift = maxf(_shown_lift + step, needed.x)
	offset.y += _shown_lift
	_eye_tilt = rad_to_deg(atan2(offset.y, offset.z))
	_camera.global_transform = Transform3D(CameraConfig.sprite_basis(_eye_tilt, _shown_turn),
			Vector3(_spot.x, _shown_ground, _spot.y) + offset.rotated(Vector3.UP, deg_to_rad(_shown_turn)))


# Oggetti e figure disegnati seguono la camera, come nel gioco coi suoi segnali.
func _tell_turned() -> void:
	var tilt: float = shown_tilt()
	for drawn: Node in [_props, _figures]:
		drawn.call(&"on_tilt_changed", tilt)
		drawn.call(&"on_turn_changed", _shown_turn)


## L'immagine dello schermo, dopo che le ultime modifiche sono state disegnate.
func _grab() -> Image:
	return await MapViewMeasure.grab(get_viewport())


## Vero se tutte le immagini sono state scritte.
func _run_tour() -> bool:
	if not _has_screen():
		push_error("Il giro vuole uno schermo: rilancia con xvfb-run.")
		return false
	DirAccess.make_dir_recursive_absolute(_tour_folder)
	_filter.visible = true
	_freeze_water()
	# Ogni vista del giro: nome, punto, vista, girata.
	var shots: Array[Array] = []
	var points: Array[Dictionary] = tour_points()
	if _only_extra:
		points.clear()
	if _extra_point.is_finite():
		points.append({"name": "punto", "at": _extra_point})
	for point: Dictionary in points:
		shots.append([point["name"], point["at"], View.CLASSIC, 0.0])
		shots.append([point["name"], point["at"], View.FOCUS, turn_degrees()])
	if not _only_extra:
		# In più: su per la gola del torrente, dalla vista più bassa.
		shots.append(["gola", _gorge_mouth(), View.WINDUP, 0.0])
	var saved: int = 0
	for mood: int in map.look.moods.size():
		_terrain.apply_mood(mood)
		for shot: Array in shots:
			look(shot[1], shot[2], shot[3])
			var file_name: String = "%s_%s_%s" % [map.look.moods[mood].label, shot[0], VIEW_NAMES[shot[2]]]
			for with_figures: bool in [false, true]:
				_figures.visible = with_figures
				if await _save_shot(_tour_folder, file_name + ("_figure" if with_figures else "")):
					saved += 1
		if not _only_extra:
			saved += await _save_cover_shots(mood)
	var wanted: int = map.look.moods.size() * shots.size() * 2
	if not _only_extra:
		wanted += map.look.moods.size() * COVER_SPOTS.size() * game_views().size() * 2
	var first: int = first_mood()
	_terrain.apply_mood(first)
	_figures.visible = true
	for shot: Dictionary in orbit_shots():
		look_orbit(shot)
		wanted += 1
		if await _save_shot(_tour_folder, "%s_giro_%s_verso_%s_%.0f" % [map.look.moods[first].label,
				shot["name"], heading(shot["turn"]), shot["tilt"]]):
			saved += 1
	_look_tilt = camera_config.tilt_degrees
	_figures.visible = false
	_terrain.apply_mood(map.look.default_mood)
	look(map.shape.start, View.CLASSIC, 0.0)
	_terrain.on_sim_speed_changed(1.0)
	print("Giro della mappa: %d immagini su %d, %s, in %s" % [saved, wanted,
			get_viewport().get_texture().get_size(), _tour_folder])
	return saved == wanted


## Le figure dietro il bordo, la parete bassa e un masso (COVER_SPOTS), nell'atmosfera
## di adesso: ogni vista con le sagome e, col nome che finisce in "_spente", senza. Dice
## quante immagini ha scritto, e avvisa se in una vista le sagome non cambiano niente.
func _save_cover_shots(mood: int) -> int:
	var saved: int = 0
	_figures.visible = true
	var was_on: bool = _figures.silhouettes_shown()
	for place: String in COVER_SPOTS:
		var spot: Dictionary = COVER_SPOTS[place]
		var allies: Array = spot["allies"]
		var horde: Array = spot["horde"]
		for view: Array in game_views():
			look_from(allies[0], view, spot["turn"])
			var standing: Array[Node3D] = _figures.tamers() + _figures.monsters()
			for i: int in mini(allies.size(), standing.size()):
				_figures.stand_at(standing[i], allies[i])
			for i: int in mini(horde.size(), _figures.horde().size()):
				_figures.stand_at(_figures.horde()[i], horde[i])
			var file_name: String = "%s_sagome_%s_%s" % [map.look.moods[mood].label, place, view[0]]
			_figures.show_silhouettes(false)
			var plain: Image = await _grab()
			_figures.show_silhouettes(true)
			var shown: Image = await _grab()
			for shot: Array in [[plain, file_name + "_spente"], [shown, file_name]]:
				if _write_shot(shot[0], _tour_folder, shot[1]):
					saved += 1
			if MapViewMeasure.mean_difference(plain, shown) == 0.0:
				print("ATTENZIONE: in %s le sagome non cambiano niente: lì nessuno è coperto (COVER_SPOTS va rivisto, la roccia non è più dov'era)." % file_name)
	_figures.show_silhouettes(was_on)
	_look_tilt = camera_config.tilt_degrees
	return saved


## La stessa vista in momenti vicini, per giudicare come si muove l'acqua. Vero se
## tutte le immagini sono state scritte.
func _run_frames() -> bool:
	if not _has_screen():
		push_error("La sequenza vuole uno schermo: rilancia con xvfb-run.")
		return false
	DirAccess.make_dir_recursive_absolute(_frames_folder)
	_filter.visible = true
	_freeze_water()
	var place: Vector2 = _extra_point if _extra_point.is_finite() else map.shape.fords[0]
	var all_saved: bool = true
	for view: View in [View.CLASSIC, View.FOCUS]:
		look(place, view, turn_degrees() if view == View.FOCUS else 0.0)
		for frame: int in FRAME_COUNT:
			_terrain.set_water_time(STILL_WATER_SECONDS + frame * FRAME_SECONDS * _frames_speed)
			all_saved = await _save_shot(_frames_folder, "%s_%d" % [VIEW_NAMES[view], frame]) and all_saved
	_terrain.on_sim_speed_changed(1.0)
	print("Sequenza dell'acqua: %d immagini per vista in %s" % [FRAME_COUNT, _frames_folder])
	return all_saved


## L'atmosfera con cui si parte: quella chiesta con --mood, o quella della mappa.
func first_mood() -> int:
	return _mood if _mood >= 0 and _mood < map.look.moods.size() else map.look.default_mood


## Una misura di MapViewReport, ad acqua ferma. Falso senza schermo.
func _run_report(report: Callable) -> bool:
	if not _has_screen():
		push_error("Le misure vogliono uno schermo: rilancia con xvfb-run.")
		return false
	_freeze_water()
	_filter.visible = true
	await report.call(self, _grab)
	return true


func _save_shot(folder: String, file_name: String) -> bool:
	return _write_shot(await _grab(), folder, file_name)


func _write_shot(image: Image, folder: String, file_name: String) -> bool:
	var error: Error = image.save_png(folder.path_join(file_name + ".png"))
	if error != OK:
		push_error("Giro della mappa: non riesco a scrivere %s (%s)." % [file_name,
				error_string(error)])
	return error == OK


# ---------------------------------------------------------------------------
# I controlli


func _has_screen() -> bool:
	return DisplayServer.get_name() != "headless"


func _run_checks() -> void:
	if not _has_whole_map():
		_check("dati", false, "la scena non ha la mappa, o le manca un pezzo: forma, aspetto o limiti (data/maps/canyon.tres)")
		return
	_check_data()
	_check_obstacles()
	_check_heights()
	_check_probes()
	_check_outside()
	_check_not_finite()
	_check_start()
	_check_moods()
	_check_triangles()
	_check_terrain()
	for result: MapChecksRocks.Result in MapChecksRocks.run(map):
		_check(result.what, result.ok, result.detail)
	for result: MapChecksRocks.Result in await MapChecksWater.run(map.shape, _terrain, time_config.focus_speed):
		_check(result.what, result.ok, result.detail)
	for result: MapChecksRocks.Result in MapChecksProps.run(map, _props):
		_check(result.what, result.ok, result.detail)
	_figures.visible = true
	for result: MapChecksRocks.Result in await MapChecksView.run(self):
		_check(result.what, result.ok, result.detail)
	_figures.visible = false
	if not _has_screen():
		for what: String in SCREEN_CHECKS:
			_skip(what)
		return
	_freeze_water()
	# La partenza pulita: l'immagine prima che qualcuno tocchi l'atmosfera.
	_filter.visible = true
	look(map.shape.start, View.CLASSIC, 0.0)
	var clean_start: Image = await _grab()
	await _check_void("vuoto")
	await _check_void("schermo largo", WIDE_SCREEN)
	await _check_void("schermo stretto", NARROW_SCREEN)
	await _check_flat_tones()
	await _check_dark()
	await _check_back_and_forth(clean_start)
	var contrast: MapChecksRocks.Result = await MapChecksView.check_contrast(self, _grab)
	_check(contrast.what, contrast.ok, contrast.detail)
	for result: MapChecksRocks.Result in await MapChecksSilhouette.run(self, _grab):
		_check(result.what, result.ok, result.detail)
	_figures.visible = false
	# L'acqua al guado, da vicino e senza filtro: deve cambiare solo lei.
	_filter.visible = false
	look(map.shape.fords[0], View.FOCUS, 0.0)
	var wrap: MapChecksRocks.Result = await MapChecksWater.check_wrap(_terrain, _grab)
	_check(wrap.what, wrap.ok, wrap.detail)
	# Gli oggetti disegnati, uno per uno da vicino, sempre senza filtro e ad acqua ferma.
	_freeze_water()
	var shown: MapChecksRocks.Result = await MapChecksProps.check_shown(map, _props, _camera,
			func(place: Vector2) -> void: look(place, View.FOCUS, 0.0), _grab)
	_check(shown.what, shown.ok, shown.detail)
	_filter.visible = true
	_terrain.on_sim_speed_changed(1.0)


## Ferma l'acqua sempre nello stesso momento: le immagini si possono confrontare.
func _freeze_water() -> void:
	_terrain.on_sim_speed_changed(0.0)
	_terrain.set_water_time(STILL_WATER_SECONDS)


func _has_whole_map() -> bool:
	return map != null and map.shape != null and map.look != null and map.limits != null


func _check_data() -> void:
	var shape: MapShape = map.shape
	var field_ok: bool = (shape.field.size.x >= 130.0 and shape.field.size.x <= 150.0
			and shape.field.size.y >= 130.0 and shape.field.size.y <= 150.0)
	_check("dati", map.label == "canyon" and shape.rect == Rect2(-150, -150, 300, 260)
			and shape.cell == 0.5 and field_ok and shape.fords.size() == 2 and shape.ford_width > 0.0
			and map.limits.max_ground_luma == 0.18
			and is_equal_approx(map.limits.eye_margin, free_camera.ground_margin),
			"label %s, rect %s, cell %s, campo %s, %d guadi larghi %s, margine della camera %s (nella partita %s)" % [
			map.label, shape.rect, shape.cell, shape.field.size, shape.fords.size(), shape.ford_width,
			map.limits.eye_margin, free_camera.ground_margin])


func _check_obstacles() -> void:
	var water: int = 0
	var border: int = 0
	var rocks: int = 0
	var shots_ok: bool = true
	for obstacle: MapObstacle in map.shape.obstacles:
		match obstacle.kind:
			MapObstacle.Kind.WATER:
				water += 1
				shots_ok = shots_ok and not obstacle.stops_shots
			MapObstacle.Kind.BORDER:
				border += 1 if obstacle.closed else 0
				shots_ok = shots_ok and obstacle.stops_shots
			MapObstacle.Kind.ROCK:
				rocks += 1
				shots_ok = shots_ok and obstacle.stops_shots
	_check("ostacoli", water == 1 and border == 1 and rocks >= 5 and shots_ok,
			"%d acqua, %d bordo chiuso, %d rocce, proiettili %s" % [water, border, rocks,
			"giusti" if shots_ok else "SBAGLIATI"])


func _check_heights() -> void:
	var size: Vector2i = map.shape.grid_size()
	var count: int = map.shape.heights().size()
	_check("altezze", count > 0 and count == size.x * size.y,
			"%d altezze per una griglia %d x %d" % [count, size.x, size.y])


func _check_probes() -> void:
	var shape: MapShape = map.shape
	var count: int = shape.probe_points.size()
	var worst: float = 0.0
	if count == shape.probe_heights.size():
		for i: int in count:
			var error: float = absf(shape.height_at(shape.probe_points[i]) - shape.probe_heights[i])
			worst = maxf(worst, error)
	_check("sonde", count == PROBE_COUNT and shape.probe_heights.size() == count
			and worst <= PROBE_TOLERANCE, "%d punti, errore massimo %.4f" % [count, worst])


## Un punto oltre il bordo vale il punto del bordo più vicino: oltre un angolo
## l'angolo, oltre un lato solo il punto di quel lato che gli sta di fronte.
func _check_outside() -> void:
	var shape: MapShape = map.shape
	var size: Vector2i = shape.grid_size()
	var heights: PackedFloat32Array = shape.heights()
	if heights.size() != size.x * size.y:
		_check("fuori mappa", false, "mancano le altezze")
		return
	var far: float = 1e6
	var west: float = shape.rect.position.x
	var north: float = shape.rect.position.y
	var east: float = shape.rect.end.x
	var south: float = shape.rect.end.y
	# Un punto lungo ogni lato che non sia né un angolo né una cella intera.
	var along: Vector2 = shape.rect.position + shape.rect.size * Vector2(0.37, 0.61)
	# [punto lontano, punto del bordo che deve valere]
	var cases: Array[Array] = [
		[Vector2(-far, -far), Vector2(west, north)],
		[Vector2(far, -far), Vector2(east, north)],
		[Vector2(-far, far), Vector2(west, south)],
		[Vector2(far, far), Vector2(east, south)],
		[Vector2(along.x, -far), Vector2(along.x, north)],
		[Vector2(along.x, far), Vector2(along.x, south)],
		[Vector2(-far, along.y), Vector2(west, along.y)],
		[Vector2(far, along.y), Vector2(east, along.y)],
		[Vector2(0.0, far), Vector2(0.0, south)],
	]
	var wrong: int = 0
	for case: Array in cases:
		if not is_equal_approx(shape.height_at(case[0]), shape.height_at(case[1])):
			wrong += 1
	# Gli angoli, letti direttamente dalla tabella.
	var corners_ok: bool = (is_equal_approx(shape.height_at(Vector2(-far, -far)), heights[0])
			and is_equal_approx(shape.height_at(Vector2(far, far)), heights[size.x * size.y - 1]))
	# Lungo un lato l'altezza cambia: se no il confronto qui sopra non direbbe niente.
	var varies: bool = not is_equal_approx(shape.height_at(Vector2(along.x, south)),
			shape.height_at(Vector2(0.0, south)))
	_check("fuori mappa", wrong == 0 and corners_ok and varies,
			"%d punti lontani (4 oltre un angolo, 5 oltre un lato solo), %d sbagliati" % [
			cases.size(), wrong])


## Con un numero che non è un numero l'altezza è quella del bordo che gli
## corrisponde: INF il bordo da quella parte, NAN il bordo nord-ovest.
func _check_not_finite() -> void:
	var shape: MapShape = map.shape
	var west: float = shape.rect.position.x
	var north: float = shape.rect.position.y
	var east: float = shape.rect.end.x
	var south: float = shape.rect.end.y
	# [punto, punto del bordo che deve valere]
	var cases: Array[Array] = [
		[Vector2(INF, -INF), Vector2(east, north)],
		[Vector2(-INF, INF), Vector2(west, south)],
		[Vector2(INF, 3.0), Vector2(east, 3.0)],
		[Vector2(-7.0, -INF), Vector2(-7.0, north)],
		[Vector2(NAN, 3.0), Vector2(west, 3.0)],
		[Vector2(-7.0, NAN), Vector2(-7.0, north)],
		[Vector2(NAN, NAN), Vector2(west, north)],
		[Vector2(NAN, INF), Vector2(west, south)],
	]
	var wrong: int = 0
	for case: Array in cases:
		var height: float = shape.height_at(case[0])
		if not is_finite(height) or not is_equal_approx(height, shape.height_at(case[1])):
			wrong += 1
	_check("non finito", wrong == 0,
			"%d punti con NAN o INF, %d non valgono il bordo giusto" % [cases.size(), wrong])


func _check_start() -> void:
	var shape: MapShape = map.shape
	var height: float = shape.height_at(shape.start)
	_check("partenza", is_finite(height) and shape.field.has_point(shape.start),
			"in %s, alta %.2f" % [shape.start, height])


func _check_moods() -> void:
	var labels: Dictionary[String, bool] = {}
	for mood: MapMood in map.look.moods:
		if mood != null and not mood.label.is_empty():
			labels[mood.label] = true
	_check("atmosfere", map.look.moods.size() == MOOD_COUNT and labels.size() == MOOD_COUNT
			and map.look.default_mood >= 0 and map.look.default_mood < map.look.moods.size(),
			"%d atmosfere (%s), si parte dalla %d" % [map.look.moods.size(),
			", ".join(labels.keys()), map.look.default_mood])


func _check_triangles() -> void:
	var count: int = _terrain.triangle_count()
	_check("triangoli", count > 0 and count <= MAX_TRIANGLES,
			"%d triangoli (al massimo %d)" % [count, MAX_TRIANGLES])


func _check_terrain() -> void:
	var vertices: PackedVector3Array = _terrain.sample_vertices(VERTEX_SAMPLES)
	var worst: float = 0.0
	var outside: int = 0
	for vertex: Vector3 in vertices:
		var spot := Vector2(vertex.x, vertex.z)
		worst = maxf(worst, absf(vertex.y - map.shape.height_at(spot)))
		if not map.shape.rect.grow(0.001).has_point(spot):
			outside += 1
	_check("terreno", vertices.size() == VERTEX_SAMPLES and worst <= VERTEX_TOLERANCE
			and outside == 0, "%d vertici, scarto massimo dalla mappa %.4f, %d fuori mappa" % [
			vertices.size(), worst, outside])


## Da nessuna vista si deve vedere dove finisce il terreno: fondo magenta,
## niente foschia, niente filtro, e nessun pixel deve restare magenta.
func _check_void(what: String, size: Vector2i = Vector2i.ZERO) -> void:
	if map.look.moods.is_empty():
		_check(what, false, "senza atmosfere non c'è niente da disegnare")
		return
	var plain: MapMood = map.look.moods[0].duplicate()
	plain.sky_color = VOID_COLOR
	plain.fog_density = 0.0
	_terrain.show_mood(plain)
	_filter.visible = false
	# Per una finestra di un'altra forma: lo stesso mondo, disegnato a parte a quella
	# misura (la finestra del gioco tiene sempre il 16:9, con le bande nere).
	var other: SubViewport = _other_screen(size) if size != Vector2i.ZERO else null
	# La controprova: guardando in su, lontano dal terreno, tutto deve essere
	# vuoto. Se no il fondo magenta non c'è e contare i pixel non direbbe niente.
	_camera.global_transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0),
			Vector3(0.0, map.shape.height_max + 1.0, 0.0))
	var sky: Image = await _grab_from(other)
	var sky_pixels: int = MapViewMeasure.count_void(sky)
	if sky_pixels != sky.get_width() * sky.get_height():
		_filter.visible = true
		_terrain.apply_mood(map.look.default_mood)
		_close_screen(other)
		_check(what, false, "guardando il cielo solo %d pixel su %d sono del colore del vuoto: la prova non vale" % [
				sky_pixels, sky.get_width() * sky.get_height()])
		return
	var points: Array[Dictionary] = tour_points()
	points.append({"name": "gola", "at": _gorge_mouth()})
	var views: Array[Array] = game_views()
	var shots: int = 0
	var holes: PackedStringArray = PackedStringArray()
	for point: Dictionary in points:
		for view: Array in views:
			for turn: float in ORBIT_TURNS:
				look_from(point["at"], view, turn)
				var pixels: int = MapViewMeasure.count_void(await _grab_from(other))
				shots += 1
				if pixels > 0:
					holes.append("%s %s verso %s (%d pixel)" % [point["name"], view[0], heading(turn), pixels])
	_look_tilt = camera_config.tilt_degrees
	_filter.visible = true
	_terrain.apply_mood(map.look.default_mood)
	_close_screen(other)
	_check(what, holes.is_empty(), "%d×%d, %d viste (%d punti, %d viste, %d versi): %s" % [
			sky.get_width(), sky.get_height(), shots, points.size(), views.size(), ORBIT_TURNS.size(),
			"nessun pixel di vuoto" if holes.is_empty() else "vuoto in %d viste: %s" % [holes.size(),
			_some(holes)]])


# Uno schermo in più, di un'altra misura, con una camera sua. Intanto la finestra non
# disegna il mondo: sarebbe lavoro doppio.
func _other_screen(size: Vector2i) -> SubViewport:
	var screen := SubViewport.new()
	screen.size = size
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var lens := Camera3D.new()
	lens.fov = _camera.fov
	screen.add_child(lens)
	add_child(screen)
	lens.current = true
	get_viewport().disable_3d = true
	return screen


func _close_screen(screen: SubViewport) -> void:
	if screen != null:
		get_viewport().disable_3d = false
		screen.queue_free()


# L'immagine di quello che guarda la camera, sulla finestra (null) o su un altro schermo.
func _grab_from(screen: SubViewport) -> Image:
	if screen == null:
		return await _grab()
	screen.get_camera_3d().global_transform = _camera.global_transform
	return await MapViewMeasure.grab(screen)


## Tre toni netti, niente sfumature morbide: alla partenza, senza filtro e senza
## foschia (che sfumano apposta), l'immagine è fatta di tinte piatte coi bordi
## netti. Una macchia che sfuma, come un nastro che si spegne piano dove il
## terreno è quasi piano, lascia centinaia di pixel in fila che cambiano poco.
func _check_flat_tones() -> void:
	_filter.visible = false
	var summary: PackedStringArray = PackedStringArray()
	var worst: int = 0
	for mood: MapMood in map.look.moods:
		var plain: MapMood = mood.duplicate()
		plain.fog_density = 0.0
		_terrain.show_mood(plain)
		var counts: PackedStringArray = PackedStringArray()
		for view: View in [View.CLASSIC, View.FOCUS]:
			look(map.shape.start, view, turn_degrees() if view == View.FOCUS else 0.0)
			var soft: int = MapViewMeasure.count_soft(await _grab())
			worst = maxi(worst, soft)
			counts.append("%s %d" % [VIEW_NAMES[view], soft])
		summary.append("%s %s" % [mood.label, ", ".join(counts)])
	_filter.visible = true
	_terrain.apply_mood(map.look.default_mood)
	_check("tinte piatte", not summary.is_empty() and worst <= MAX_SOFT_PIXELS,
			"pixel dentro una sfumatura, alla partenza: %s (al massimo %d)" % [
			"; ".join(summary) if not summary.is_empty() else "niente da misurare", MAX_SOFT_PIXELS])


## Lo sfondo non deve rubare la scena né diventare una macchia nera: per ogni
## atmosfera, nella vista classica di ogni punto del giro guardando negli otto versi,
## col filtro HD-2D, ogni immagine deve stare sotto i limiti della mappa.
func _check_dark() -> void:
	_filter.visible = true
	var points: Array[Dictionary] = tour_points()
	var views: int = points.size() * ORBIT_TURNS.size()
	var too_much: PackedStringArray = PackedStringArray()
	var too_black: PackedStringArray = PackedStringArray()
	var summary: PackedStringArray = PackedStringArray()
	var worst_black: float = 0.0
	var blackest: String = ""
	for mood: int in map.look.moods.size():
		_terrain.apply_mood(mood)
		var label: String = map.look.moods[mood].label
		var luma: float = 0.0
		var saturation: float = 0.0
		var top_luma: float = 0.0
		var top_saturation: float = 0.0
		var brightest: String = ""
		var most_vivid: String = ""
		for point: Dictionary in points:
			for turn: float in ORBIT_TURNS:
				look(point["at"], View.CLASSIC, turn)
				var place: String = "%s verso %s" % [point["name"], heading(turn)]
				var stats: Vector3 = MapViewMeasure.image_stats(await _grab())
				luma += stats.x / views
				saturation += stats.y / views
				if stats.x > top_luma:
					top_luma = stats.x
					brightest = place
				if stats.y > top_saturation:
					top_saturation = stats.y
					most_vivid = place
				if stats.z > worst_black:
					worst_black = stats.z
					blackest = "%s %s" % [label, place]
				if stats.x > map.limits.max_ground_luma or stats.y > map.limits.max_ground_saturation:
					too_much.append("%s %s (%.3f, %.3f)" % [label, place, stats.x, stats.y])
				if stats.z >= MAX_BLACK_SHARE:
					too_black.append("%s %s (%.1f%%)" % [label, place, stats.z * 100.0])
		summary.append("%s luminosità %.3f (la più alta %.3f, %s) saturazione %.3f (la più alta %.3f, %s)" % [
				label, luma, top_luma, brightest, saturation, top_saturation, most_vivid])
	_terrain.apply_mood(map.look.default_mood)
	var measured: bool = not summary.is_empty()
	_check("scuro", measured and too_much.is_empty(),
			"%d viste per atmosfera (%d punti, %d versi): %s; al massimo %.2f e %.2f in ogni immagine%s" % [
			views, points.size(), ORBIT_TURNS.size(), "; ".join(summary) if measured else "niente da misurare",
			map.limits.max_ground_luma, map.limits.max_ground_saturation,
			"" if too_much.is_empty() else ": troppo in %d viste: %s" % [too_much.size(), _some(too_much)]])
	_check("non nero", measured and too_black.is_empty(),
			"%d viste per atmosfera: al massimo il %.2f%% dei pixel sotto %.2f (%s; limite %.0f%%)%s" % [views,
			worst_black * 100.0, MapViewMeasure.BLACK_LUMA, blackest, MAX_BLACK_SHARE * 100.0,
			"" if too_black.is_empty() else ": troppo nero in %d viste: %s" % [too_black.size(),
			_some(too_black)]])


## Cambiare atmosfera e tornare indietro non lascia tracce: dopo tutti i
## cambi dei controlli di prima, e un altro giro qui, l'immagine è quella
## della partenza pulita.
func _check_back_and_forth(clean_start: Image) -> void:
	if map.look.moods.size() < 2:
		_check("avanti e indietro", false, "servono almeno due atmosfere")
		return
	_filter.visible = true
	look(map.shape.start, View.CLASSIC, 0.0)
	_terrain.apply_mood((map.look.default_mood + 1) % map.look.moods.size())
	var other: Image = await _grab()
	_terrain.apply_mood(map.look.default_mood)
	var back: Image = await _grab()
	var drift: float = MapViewMeasure.mean_difference(back, clean_start)
	var change: float = MapViewMeasure.mean_difference(other, clean_start)
	# Se le due atmosfere dessero la stessa immagine, tornare uguali non proverebbe niente.
	_check("avanti e indietro", drift < MAX_MOOD_DRIFT and change >= MAX_MOOD_DRIFT,
			"andata e ritorno: differenza media per canale %.3f su 255 dalla partenza pulita (meno di %.0f); l'altra atmosfera ne dista %.1f" % [
			drift, MAX_MOOD_DRIFT, change])


func _check(what: String, ok: bool, detail: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(what)
	print("[ok] " if ok else "[NO] ", what, ": ", detail)


## I primi MAX_LISTED di un elenco, e se ce ne sono altri i puntini.
func _some(listed: PackedStringArray) -> String:
	return ", ".join(listed.slice(0, MAX_LISTED)) + (", ..." if listed.size() > MAX_LISTED else "")


## Un controllo che qui non si può fare: non conta né come fatto né come passato.
func _skip(what: String) -> void:
	_skipped.append(what)
	print("[--] ", what, ": saltato, vuole uno schermo")


func _finish(saved: bool) -> void:
	var ok: bool = false
	if not _failures.is_empty():
		print("Vetrina della mappa: non va: %s." % ", ".join(_failures))
	elif _checks + _skipped.size() != EXPECTED_CHECKS:
		print("Vetrina della mappa: non va: fatti %d controlli su %d, uno si è interrotto." % [
				_checks + _skipped.size(), EXPECTED_CHECKS])
	elif not _skipped.is_empty():
		ok = true
		print("Vetrina della mappa: %d controlli come previsto, %d saltati (%s): per farli tutti serve uno schermo (xvfb-run)." % [
				_checks, _skipped.size(), ", ".join(_skipped)])
	else:
		ok = true
		print("Vetrina della mappa: tutto come previsto (%d controlli)." % _checks)
	if _quit_at_end:
		get_tree().quit(0 if ok and saved else 1)
