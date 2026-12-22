extends Node3D
## La vetrina della mappa (docs/PIANO_MAPPE.md, passo M0):
## scenes/tests/test_map_view.tscn. Il canyon da solo, senza gioco, con una
## camera sua che usa i numeri di data/config/camera.tres e il filtro HD-2D.
## Opzioni (dopo "--"):
##   --check         i controlli automatici. Nel pannello Output un "[ok]" o
##                   "[NO]" per controllo, poi la riga
##                   "Vetrina della mappa: tutto come previsto (N controlli)."
##                   oppure l'elenco di cosa non va. I sette controlli che
##                   guardano l'immagine (vuoto, tinte piatte, scuro, non nero,
##                   avanti e indietro, ritorno, si vedono) vogliono uno schermo: senza (--headless)
##                   scrivono "[--]" e la riga finale dice quanti ne mancano.
##   --tour=DIR      salva in DIR, per ogni atmosfera e ogni punto del giro, la
##                   vista classica e quella del Focus girata:
##                   <atmosfera>_<punto>_<vista>.png
##   --at=X,Z        aggiunge al giro un punto a scelta (si chiama "punto"),
##                   per guardare un posto preciso della mappa
##   --frames=DIR    salva in DIR l'acqua che si muove, dal punto di --at (o dal primo
##                   guado): FRAME_COUNT immagini ogni FRAME_SECONDS di gioco, dalla
##                   vista classica e da quella del Focus
##   --speed=S       in --frames, la velocità del gioco (0.1 = come nel Focus)
##   --mood=N        l'atmosfera con cui si parte (e quella di --frames)
##   --quit-at-end   si chiude da sola alla fine (codice 1 se qualcosa non va)

## Quanti controlli fa --check: se ne esce uno di meno, uno si è rotto a metà.
const EXPECTED_CHECKS: int = 36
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
## Sotto questa luminosità un pixel conta come nero, e quanti ce ne possono essere.
const BLACK_LUMA: float = 0.02
const MAX_BLACK_SHARE: float = 0.02
## Di quanto può cambiare l'immagine tornando alla stessa atmosfera (su 255).
const MAX_MOOD_DRIFT: float = 1.0
## Tinte piatte: un pixel sta in una sfumatura morbida se, lungo la riga o lungo
## la colonna, il colore (la somma dei tre canali) continua a salire, o a
## scendere, da SOFT_GAP * 2 pixel prima a SOFT_GAP * 2 pixel dopo, di almeno
## SOFT_LEAST in tutto, senza che fra lui e i quattro vicini ci sia un salto più
## grande di un terzo di quel totale. Il bordo di una forma netta è largo un
## pixel o due, quindi o non sale così a lungo o fa un salto: non conta. Quanti
## pixel così può avere un'immagine.
const SOFT_GAP: int = 4
const SOFT_LEAST: int = 4
const MAX_SOFT_PIXELS: int = 200
## Il momento dell'acqua (secondi) in cui la si ferma per le immagini.
const STILL_WATER_SECONDS: float = 10.0
## La sequenza di --frames: quante immagini, e quanti secondi di gioco fra due.
const FRAME_COUNT: int = 8
const FRAME_SECONDS: float = 0.2
## Per essere "la parete" un ostacolo di roccia deve essere lungo almeno così.
const WALL_MIN_LENGTH: float = 8.0

enum View { CLASSIC, FOCUS, WINDUP }
const VIEW_NAMES: Array[String] = ["classica", "focus", "rincorsa"]

@export var map: MapData
@export var camera_config: CameraConfig

@onready var _terrain: MapTerrain = %Map
@onready var _props: MapProps = %Map.get_node("Props")
@onready var _camera: Camera3D = %Camera
@onready var _filter: CanvasLayer = %Hd2dFilter

var _check_mode: bool = false
var _quit_at_end: bool = false
var _tour_folder: String = ""
var _frames_folder: String = ""
var _mood: int = -1
var _frames_speed: float = 1.0
# Il punto in più chiesto con --at (x, z), se c'è.
var _extra_point: Vector2 = Vector2.INF
var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()
var _skipped: PackedStringArray = PackedStringArray()


func _ready() -> void:
	_read_args()
	_camera.fov = camera_config.fov_degrees
	if map != null:
		_look(map.start, View.CLASSIC, 0.0)
	if _mood >= 0:
		_terrain.apply_mood(_mood)
	if _check_mode:
		await _run_checks()
	if not _tour_folder.is_empty():
		await _run_tour()
	if not _frames_folder.is_empty():
		await _run_frames()
	if _check_mode:
		_finish()
	elif _quit_at_end:
		get_tree().quit(0)


func _read_args() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--check":
			_check_mode = true
		elif arg == "--quit-at-end":
			_quit_at_end = true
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
func _tour_points() -> Array[Dictionary]:
	var north: int = 0 if map.fords[0].y < map.fords[1].y else 1
	var center: Vector2 = map.field.get_center()
	return [
		{"name": "partenza", "at": map.start},
		{"name": "guado_nord", "at": map.fords[north]},
		{"name": "guado_sud", "at": map.fords[1 - north]},
		{"name": "parete_bassa", "at": _rock_spot(true)},
		{"name": "massi", "at": _rock_spot(false)},
		{"name": "estremo_nord", "at": Vector2(center.x, map.field.position.y)},
		{"name": "estremo_sud", "at": Vector2(center.x, map.field.end.y)},
		{"name": "estremo_est", "at": Vector2(map.field.end.x, center.y)},
		{"name": "estremo_ovest", "at": Vector2(map.field.position.x, center.y)},
	]


## Il mezzo della parete bassa (wall) o del primo gruppo di massi.
func _rock_spot(wall: bool) -> Vector2:
	for obstacle: MapObstacle in map.obstacles:
		if obstacle.kind != MapObstacle.Kind.ROCK or obstacle.points.is_empty():
			continue
		var length: float = 0.0
		for i: int in obstacle.points.size() - 1:
			length += obstacle.points[i].distance_to(obstacle.points[i + 1])
		if (length >= WALL_MIN_LENGTH) == wall:
			return obstacle.points[obstacle.points.size() / 2]
	return map.start


## La bocca della gola da cui il torrente entra nel campo, a nord: il primo
## punto dell'acqua dentro il campo. Da lì si guarda su per la gola, dove la
## grande parete è interrotta.
func _gorge_mouth() -> Vector2:
	for obstacle: MapObstacle in map.obstacles:
		if obstacle.kind == MapObstacle.Kind.WATER:
			for point: Vector2 in obstacle.points:
				if map.field.has_point(point):
					return point
	return map.start


func _view_tilt(view: View) -> float:
	match view:
		View.FOCUS:
			return camera_config.focus_tilt_degrees
		View.WINDUP:
			return camera_config.windup_tilt_degrees
	return camera_config.tilt_degrees


func _view_distance(view: View) -> float:
	match view:
		View.FOCUS:
			return camera_config.focus_distance
		View.WINDUP:
			return camera_config.windup_distance
	return camera_config.distance


## Di quanti gradi gira la camera nel Focus e nella raffica, al massimo.
func _turn_degrees() -> float:
	return maxf(camera_config.focus_turn_degrees, camera_config.burst_turn_degrees)


## Mette la camera come quella della partita: guarda il punto `at` del
## terreno, con l'inclinazione e la distanza della vista, girata di `turn` gradi.
func _look(at: Vector2, view: View, turn: float) -> void:
	var target := Vector3(at.x, map.height_at(at), at.y)
	var tilt: float = _view_tilt(view)
	var offset: Vector3 = CameraConfig.eye_offset_for(tilt, _view_distance(view))
	_camera.global_transform = Transform3D(CameraConfig.sprite_basis(tilt, turn),
			target + offset.rotated(Vector3.UP, deg_to_rad(turn)))
	# Gli oggetti disegnati seguono la camera, come nel gioco coi suoi segnali.
	_props.on_tilt_changed(tilt)
	_props.on_turn_changed(turn)


## L'immagine dello schermo, dopo che le ultime modifiche sono state disegnate.
func _grab() -> Image:
	# Due fotogrammi: nel primo le modifiche arrivano al disegno, il secondo è finito.
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	return image


func _run_tour() -> void:
	if not _has_screen():
		print("Il giro vuole uno schermo: rilancia con xvfb-run.")
		return
	DirAccess.make_dir_recursive_absolute(_tour_folder)
	_filter.visible = true
	_freeze_water()
	var saved: int = 0
	var gorge: Vector2 = _gorge_mouth()
	var points: Array[Dictionary] = _tour_points()
	if _extra_point.is_finite():
		points.append({"name": "punto", "at": _extra_point})
	for mood: int in map.moods.size():
		_terrain.apply_mood(mood)
		var label: String = map.moods[mood].label
		for point: Dictionary in points:
			for view: View in [View.CLASSIC, View.FOCUS]:
				_look(point["at"], view, _turn_degrees() if view == View.FOCUS else 0.0)
				saved += await _save_shot(_tour_folder, "%s_%s_%s" % [label, point["name"], VIEW_NAMES[view]])
		# In più: su per la gola del torrente, dalla vista più bassa.
		_look(gorge, View.WINDUP, 0.0)
		saved += await _save_shot(_tour_folder, "%s_gola_%s" % [label, VIEW_NAMES[View.WINDUP]])
	_terrain.apply_mood(map.default_mood)
	_look(map.start, View.CLASSIC, 0.0)
	_terrain.on_sim_speed_changed(1.0)
	print("Giro della mappa: %d immagini %s in %s" % [saved,
			get_viewport().get_texture().get_size(), _tour_folder])


## La stessa vista in momenti vicini, per giudicare come si muove l'acqua.
func _run_frames() -> void:
	if not _has_screen():
		print("La sequenza vuole uno schermo: rilancia con xvfb-run.")
		return
	DirAccess.make_dir_recursive_absolute(_frames_folder)
	_filter.visible = true
	_freeze_water()
	var spot: Vector2 = _extra_point if _extra_point.is_finite() else map.fords[0]
	for view: View in [View.CLASSIC, View.FOCUS]:
		_look(spot, view, _turn_degrees() if view == View.FOCUS else 0.0)
		for frame: int in FRAME_COUNT:
			_terrain.set_water_time(STILL_WATER_SECONDS + frame * FRAME_SECONDS * _frames_speed)
			await _save_shot(_frames_folder, "%s_%d" % [VIEW_NAMES[view], frame])
	_terrain.on_sim_speed_changed(1.0)
	print("Sequenza dell'acqua: %d immagini per vista in %s" % [FRAME_COUNT, _frames_folder])


func _save_shot(folder: String, file_name: String) -> int:
	var image: Image = await _grab()
	var error: Error = image.save_png(folder.path_join(file_name + ".png"))
	if error != OK:
		push_error("Giro della mappa: non riesco a scrivere %s (%s)." % [file_name,
				error_string(error)])
		return 0
	return 1


# ---------------------------------------------------------------------------
# I controlli


func _has_screen() -> bool:
	return DisplayServer.get_name() != "headless"


func _run_checks() -> void:
	if map == null:
		_check("dati", false, "la scena non ha la mappa (data/maps/canyon.tres)")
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
	for result: MapChecksRocks.Result in await MapChecksWater.run(map, _terrain):
		_check(result.what, result.ok, result.detail)
	for result: MapChecksRocks.Result in MapChecksProps.run(map, _props):
		_check(result.what, result.ok, result.detail)
	if not _has_screen():
		for what: String in ["vuoto", "tinte piatte", "scuro", "non nero", "avanti e indietro",
				"ritorno", "si vedono"]:
			_skip(what)
		return
	_freeze_water()
	# La partenza pulita: l'immagine prima che qualcuno tocchi l'atmosfera.
	_filter.visible = true
	_look(map.start, View.CLASSIC, 0.0)
	var clean_start: Image = await _grab()
	await _check_void()
	await _check_flat_tones()
	await _check_dark()
	await _check_back_and_forth(clean_start)
	# L'acqua al guado, da vicino e senza filtro: deve cambiare solo lei.
	_filter.visible = false
	_look(map.fords[0], View.FOCUS, 0.0)
	var wrap: MapChecksRocks.Result = await MapChecksWater.check_wrap(_terrain, _grab)
	_check(wrap.what, wrap.ok, wrap.detail)
	# Gli oggetti disegnati, uno per uno da vicino, sempre senza filtro e ad acqua ferma.
	_freeze_water()
	var shown: MapChecksRocks.Result = await MapChecksProps.check_shown(map, _props, _camera,
			func(spot: Vector2) -> void: _look(spot, View.FOCUS, 0.0), _grab)
	_check(shown.what, shown.ok, shown.detail)
	_filter.visible = true
	_terrain.on_sim_speed_changed(1.0)


## Ferma l'acqua sempre nello stesso momento: le immagini si possono confrontare.
func _freeze_water() -> void:
	_terrain.on_sim_speed_changed(0.0)
	_terrain.set_water_time(STILL_WATER_SECONDS)


func _check_data() -> void:
	var field_ok: bool = (map.field.size.x >= 130.0 and map.field.size.x <= 150.0
			and map.field.size.y >= 130.0 and map.field.size.y <= 150.0)
	_check("dati", map.label == "canyon" and map.rect == Rect2(-150, -150, 300, 260)
			and map.cell == 0.5 and field_ok and map.fords.size() == 2 and map.ford_width > 0.0,
			"label %s, rect %s, cell %s, campo %s, %d guadi larghi %s" % [map.label,
			map.rect, map.cell, map.field.size, map.fords.size(), map.ford_width])


func _check_obstacles() -> void:
	var water: int = 0
	var border: int = 0
	var rocks: int = 0
	var shots_ok: bool = true
	for obstacle: MapObstacle in map.obstacles:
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
	var size: Vector2i = map.grid_size()
	var count: int = map.heights().size()
	_check("altezze", count > 0 and count == size.x * size.y,
			"%d altezze per una griglia %d x %d" % [count, size.x, size.y])


func _check_probes() -> void:
	var count: int = map.probe_points.size()
	var worst: float = 0.0
	if count == map.probe_heights.size():
		for i: int in count:
			var error: float = absf(map.height_at(map.probe_points[i]) - map.probe_heights[i])
			worst = maxf(worst, error)
	_check("sonde", count == PROBE_COUNT and map.probe_heights.size() == count
			and worst <= PROBE_TOLERANCE, "%d punti, errore massimo %.4f" % [count, worst])


## Un punto oltre il bordo vale il punto del bordo più vicino: oltre un angolo
## l'angolo, oltre un lato solo il punto di quel lato che gli sta di fronte.
func _check_outside() -> void:
	var size: Vector2i = map.grid_size()
	var heights: PackedFloat32Array = map.heights()
	if heights.size() != size.x * size.y:
		_check("fuori mappa", false, "mancano le altezze")
		return
	var far: float = 1e6
	var west: float = map.rect.position.x
	var north: float = map.rect.position.y
	var east: float = map.rect.end.x
	var south: float = map.rect.end.y
	# Un punto lungo ogni lato che non sia né un angolo né una cella intera.
	var along: Vector2 = map.rect.position + map.rect.size * Vector2(0.37, 0.61)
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
		if not is_equal_approx(map.height_at(case[0]), map.height_at(case[1])):
			wrong += 1
	# Gli angoli, letti direttamente dalla tabella.
	var corners_ok: bool = (is_equal_approx(map.height_at(Vector2(-far, -far)), heights[0])
			and is_equal_approx(map.height_at(Vector2(far, far)), heights[size.x * size.y - 1]))
	# Lungo un lato l'altezza cambia: se no il confronto qui sopra non direbbe niente.
	var varies: bool = not is_equal_approx(map.height_at(Vector2(along.x, south)),
			map.height_at(Vector2(0.0, south)))
	_check("fuori mappa", wrong == 0 and corners_ok and varies,
			"%d punti lontani (4 oltre un angolo, 5 oltre un lato solo), %d sbagliati" % [
			cases.size(), wrong])


## Con un numero che non è un numero l'altezza è quella del bordo che gli
## corrisponde: INF il bordo da quella parte, NAN il bordo nord-ovest.
func _check_not_finite() -> void:
	var west: float = map.rect.position.x
	var north: float = map.rect.position.y
	var east: float = map.rect.end.x
	var south: float = map.rect.end.y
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
		var height: float = map.height_at(case[0])
		if not is_finite(height) or not is_equal_approx(height, map.height_at(case[1])):
			wrong += 1
	_check("non finito", wrong == 0,
			"%d punti con NAN o INF, %d non valgono il bordo giusto" % [cases.size(), wrong])


func _check_start() -> void:
	var height: float = map.height_at(map.start)
	_check("partenza", is_finite(height) and map.field.has_point(map.start),
			"in %s, alta %.2f" % [map.start, height])


func _check_moods() -> void:
	var labels: Dictionary[String, bool] = {}
	for mood: MapMood in map.moods:
		if mood != null and not mood.label.is_empty():
			labels[mood.label] = true
	_check("atmosfere", map.moods.size() == MOOD_COUNT and labels.size() == MOOD_COUNT
			and map.default_mood >= 0 and map.default_mood < map.moods.size(),
			"%d atmosfere (%s), si parte dalla %d" % [map.moods.size(),
			", ".join(labels.keys()), map.default_mood])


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
		worst = maxf(worst, absf(vertex.y - map.height_at(spot)))
		if not map.rect.grow(0.001).has_point(spot):
			outside += 1
	_check("terreno", vertices.size() == VERTEX_SAMPLES and worst <= VERTEX_TOLERANCE
			and outside == 0, "%d vertici, scarto massimo dalla mappa %.4f, %d fuori mappa" % [
			vertices.size(), worst, outside])


## Da nessuna vista si deve vedere dove finisce il terreno: fondo magenta,
## niente foschia, niente filtro, e nessun pixel deve restare magenta.
func _check_void() -> void:
	if map.moods.is_empty():
		_check("vuoto", false, "senza atmosfere non c'è niente da disegnare")
		return
	var plain: MapMood = map.moods[0].duplicate()
	plain.sky_color = VOID_COLOR
	plain.fog_density = 0.0
	_terrain.show_mood(plain)
	_filter.visible = false
	# La controprova: guardando in su, lontano dal terreno, tutto deve essere
	# vuoto. Se no il fondo magenta non c'è e contare i pixel non direbbe niente.
	_camera.global_transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0),
			Vector3(0.0, map.height_max + 1.0, 0.0))
	var sky: Image = await _grab()
	var sky_pixels: int = _count_void(sky)
	if sky_pixels != sky.get_width() * sky.get_height():
		_filter.visible = true
		_terrain.apply_mood(map.default_mood)
		_check("vuoto", false, "guardando il cielo solo %d pixel su %d sono del colore del vuoto: la prova non vale" % [
				sky_pixels, sky.get_width() * sky.get_height()])
		return
	var points: Array[Dictionary] = _tour_points()
	points.append({"name": "gola", "at": _gorge_mouth()})
	var turn: float = _turn_degrees()
	var shots: int = 0
	var holes: PackedStringArray = PackedStringArray()
	for point: Dictionary in points:
		for view: View in [View.CLASSIC, View.FOCUS, View.WINDUP]:
			for side: float in [-1.0, 0.0, 1.0]:
				_look(point["at"], view, side * turn)
				var pixels: int = _count_void(await _grab())
				shots += 1
				if pixels > 0:
					holes.append("%s %s %+d° (%d pixel)" % [point["name"], VIEW_NAMES[view],
							roundi(side * turn), pixels])
	_filter.visible = true
	_terrain.apply_mood(map.default_mood)
	_check("vuoto", holes.is_empty(), "%d viste (%d punti, 3 viste, girata -%d, 0, +%d): %s" % [
			shots, points.size(), roundi(turn), roundi(turn),
			"nessun pixel di vuoto" if holes.is_empty() else "vuoto in " + ", ".join(holes)])


func _count_void(image: Image) -> int:
	var bytes: PackedByteArray = image.get_data()
	var count: int = 0
	# Il verde a zero è raro: si guardano rosso e blu solo lì.
	for at: int in range(1, bytes.size(), 3):
		if bytes[at] == 0 and bytes[at - 1] == 255 and bytes[at + 1] == 255:
			count += 1
	return count


## Tre toni netti, niente sfumature morbide: alla partenza, senza filtro e senza
## foschia (che sfumano apposta), l'immagine è fatta di tinte piatte coi bordi
## netti. Una macchia che sfuma, come un nastro che si spegne piano dove il
## terreno è quasi piano, lascia centinaia di pixel in fila che cambiano poco.
func _check_flat_tones() -> void:
	_filter.visible = false
	var summary: PackedStringArray = PackedStringArray()
	var worst: int = 0
	for mood: MapMood in map.moods:
		var plain: MapMood = mood.duplicate()
		plain.fog_density = 0.0
		_terrain.show_mood(plain)
		var counts: PackedStringArray = PackedStringArray()
		for view: View in [View.CLASSIC, View.FOCUS]:
			_look(map.start, view, _turn_degrees() if view == View.FOCUS else 0.0)
			var soft: int = _count_soft(await _grab())
			worst = maxi(worst, soft)
			counts.append("%s %d" % [VIEW_NAMES[view], soft])
		summary.append("%s %s" % [mood.label, ", ".join(counts)])
	_filter.visible = true
	_terrain.apply_mood(map.default_mood)
	_check("tinte piatte", not summary.is_empty() and worst <= MAX_SOFT_PIXELS,
			"pixel dentro una sfumatura, alla partenza: %s (al massimo %d)" % [
			"; ".join(summary) if not summary.is_empty() else "niente da misurare", MAX_SOFT_PIXELS])


## Quanti pixel di un'immagine stanno dentro una sfumatura morbida (vedi SOFT_GAP).
func _count_soft(image: Image) -> int:
	var width: int = image.get_width()
	var height: int = image.get_height()
	var bytes: PackedByteArray = image.get_data()
	var value := PackedInt32Array()
	value.resize(width * height)
	for i: int in value.size():
		value[i] = bytes[i * 3] + bytes[i * 3 + 1] + bytes[i * 3 + 2]
	var count: int = 0
	var margin: int = SOFT_GAP * 2
	var down: int = SOFT_GAP * width
	for y: int in range(margin, height - margin):
		for x: int in range(margin, width - margin):
			var at: int = y * width + x
			var here: int = value[at]
			# Quasi tutti i pixel si scartano qui: stanno su una tinta piatta.
			var along_row: bool = (value[at - SOFT_GAP] - here) * (here - value[at + SOFT_GAP]) > 0
			var along_column: bool = (value[at - down] - here) * (here - value[at + down]) > 0
			if ((along_row and _is_soft(value, at, 1, width))
					or (along_column and _is_soft(value, at, width, width))):
				count += 1
	return count


## Vero se il pixel `at` sta in una rampa morbida lungo `stride` (1 = la riga,
## `width` = la colonna).
func _is_soft(value: PackedInt32Array, at: int, stride: int, width: int) -> bool:
	var gap: int = SOFT_GAP * stride
	var here: int = value[at]
	var rising: int = signi(value[at + gap] - here)
	if (signi(here - value[at - gap]) != rising or signi(value[at - gap] - value[at - 2 * gap]) != rising
			or signi(value[at + 2 * gap] - value[at + gap]) != rising):
		return false
	var total: int = absi(value[at + 2 * gap] - value[at - 2 * gap])
	var jump: int = maxi(maxi(absi(value[at + 1] - here), absi(value[at - 1] - here)),
			maxi(absi(value[at + width] - here), absi(value[at - width] - here)))
	return total >= SOFT_LEAST and jump * 3 <= total


## Lo sfondo non deve rubare la scena né diventare una macchia nera: per ogni
## atmosfera, nella vista classica di ogni punto del giro, col filtro HD-2D,
## ogni immagine deve stare sotto i limiti della mappa.
func _check_dark() -> void:
	_filter.visible = true
	var points: Array[Dictionary] = _tour_points()
	var too_much: PackedStringArray = PackedStringArray()
	var too_black: PackedStringArray = PackedStringArray()
	var summary: PackedStringArray = PackedStringArray()
	var worst_black: float = 0.0
	for mood: int in map.moods.size():
		_terrain.apply_mood(mood)
		var label: String = map.moods[mood].label
		var luma: float = 0.0
		var saturation: float = 0.0
		var top_luma: float = 0.0
		var top_saturation: float = 0.0
		for point: Dictionary in points:
			_look(point["at"], View.CLASSIC, 0.0)
			var stats: Vector3 = _image_stats(await _grab())
			luma += stats.x / points.size()
			saturation += stats.y / points.size()
			top_luma = maxf(top_luma, stats.x)
			top_saturation = maxf(top_saturation, stats.y)
			worst_black = maxf(worst_black, stats.z)
			if stats.x > map.max_ground_luma or stats.y > map.max_ground_saturation:
				too_much.append("%s %s (%.3f, %.3f)" % [label, point["name"], stats.x, stats.y])
			if stats.z >= MAX_BLACK_SHARE:
				too_black.append("%s %s (%.1f%%)" % [label, point["name"], stats.z * 100.0])
		summary.append("%s luminosità %.3f (la più alta %.3f) saturazione %.3f (la più alta %.3f)" % [
				label, luma, top_luma, saturation, top_saturation])
	_terrain.apply_mood(map.default_mood)
	var measured: bool = not summary.is_empty()
	_check("scuro", measured and too_much.is_empty(),
			"%s; al massimo %.2f e %.2f in ogni immagine%s" % [
			", ".join(summary) if measured else "niente da misurare",
			map.max_ground_luma, map.max_ground_saturation,
			"" if too_much.is_empty() else ": troppo in " + ", ".join(too_much)])
	_check("non nero", measured and too_black.is_empty(),
			"al massimo il %.2f%% dei pixel sotto %.2f (limite %.0f%%)%s" % [worst_black * 100.0,
			BLACK_LUMA, MAX_BLACK_SHARE * 100.0,
			"" if too_black.is_empty() else ": troppo nero in " + ", ".join(too_black)])


## Di un'immagine: luminosità media, saturazione media (quella di Color.s),
## quota dei pixel quasi neri.
func _image_stats(image: Image) -> Vector3:
	var bytes: PackedByteArray = image.get_data()
	var luma_sum: float = 0.0
	var saturation_sum: float = 0.0
	var black: int = 0
	var black_below: float = BLACK_LUMA * 255.0
	for at: int in range(0, bytes.size(), 3):
		var red: int = bytes[at]
		var green: int = bytes[at + 1]
		var blue: int = bytes[at + 2]
		var luma: float = 0.2126 * red + 0.7152 * green + 0.0722 * blue
		luma_sum += luma
		if luma < black_below:
			black += 1
		var top: int = maxi(red, maxi(green, blue))
		if top > 0:
			saturation_sum += float(top - mini(red, mini(green, blue))) / top
	var pixels: float = bytes.size() / 3.0
	return Vector3(luma_sum / 255.0 / pixels, saturation_sum / pixels, black / pixels)


## Cambiare atmosfera e tornare indietro non lascia tracce: dopo tutti i
## cambi dei controlli di prima, e un altro giro qui, l'immagine è quella
## della partenza pulita.
func _check_back_and_forth(clean_start: Image) -> void:
	if map.moods.size() < 2:
		_check("avanti e indietro", false, "servono almeno due atmosfere")
		return
	_filter.visible = true
	_look(map.start, View.CLASSIC, 0.0)
	_terrain.apply_mood((map.default_mood + 1) % map.moods.size())
	var other: Image = await _grab()
	_terrain.apply_mood(map.default_mood)
	var back: Image = await _grab()
	var drift: float = _mean_difference(back, clean_start)
	var change: float = _mean_difference(other, clean_start)
	# Se le due atmosfere dessero la stessa immagine, tornare uguali non proverebbe niente.
	_check("avanti e indietro", drift < MAX_MOOD_DRIFT and change >= MAX_MOOD_DRIFT,
			"andata e ritorno: differenza media per canale %.3f su 255 dalla partenza pulita (meno di %.0f); l'altra atmosfera ne dista %.1f" % [
			drift, MAX_MOOD_DRIFT, change])


## La differenza media fra due immagini, per canale di colore, su 255.
func _mean_difference(image: Image, other: Image) -> float:
	# compute_image_metrics fa la media su quattro canali, contando anche la
	# trasparenza, che qui è sempre uguale: si riporta ai tre del colore.
	return image.compute_image_metrics(other, false)["mean"] * 4.0 / 3.0


func _check(what: String, ok: bool, detail: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(what)
	print("[ok] " if ok else "[NO] ", what, ": ", detail)


## Un controllo che qui non si può fare: non conta né come fatto né come passato.
func _skip(what: String) -> void:
	_skipped.append(what)
	print("[--] ", what, ": saltato, vuole uno schermo")


func _finish() -> void:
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
		get_tree().quit(0 if ok else 1)
