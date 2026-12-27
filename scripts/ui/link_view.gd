class_name LinkView
extends CanvasLayer
## I colpi legati sullo schermo (passo L6). Nel Focus i fili fra i nemici come
## sarebbero dopo la coda e la mossa che si mira; nella raffica i fili veri, il
## lampo del colpo che li percorre, "N LEGATI" e gli scoppi di Detonatore.
## È anche chi chiede l'anteprima: alla Squadra come partirebbero le mosse, poi
## all'orda chi prenderebbero. La risposta la leggono anche la mira, la lista del
## Focus e la presentazione. Gira a tempo reale. Solo disegno, con ElectricUi.
## Con links_config vuoto non chiede e non disegna niente.

## Chiede alla Squadra come partirebbero le mosse in coda, più quella che si
## mira (slot aimed, -1 = nessuna).
signal forecast_requested(aimed: int, a: Vector2, b: Vector2)
## Chiede all'orda cosa farebbero le mosse, in ordine: due punti per mossa,
## quelli mirati e non allargati; la mossa che si mira è l'ultima. Al più una
## volta ogni links_config.preview_seconds.
signal link_preview_requested(moves: Array[TechniqueData], gems: Array[MoveGemData], aims: PackedVector2Array)

## La scritta della raffica: dal bordo destro e parte dell'altezza (in basso a
## destra non c'è altro: il nome del colpo sta a sinistra, la striscia al centro).
const POP_RIGHT: float = 80.0
const POP_HEIGHT: float = 0.82
const POP_BIG: int = 110
const POP_SIZE: int = 72
const POP_EDGE: int = 22
const POP_IN: float = 0.18
const POP_OUT: float = 0.3
## Fino a quanto fuori dallo schermo si disegna un filo (pixel).
const OFF_SCREEN: float = 600.0
## Quanto è lunga la luce che corre lungo i fili (unità).
const FLASH_LENGTH: float = 2.5

## I numeri dei colpi legati (vuoto = spenti).
@export var links_config: LinksConfig
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData

@onready var _canvas: Control = %Canvas

var _focus: bool = false
var _aimed: int = -1
var _aim_a: Vector2 = Vector2.ZERO
var _aim_b: Vector2 = Vector2.ZERO
var _since: float = 0.0
# L'ultima previsione della Squadra: mosse, gemme, punti.
var _forecast: Array = []
var _clock: float = 0.0
# Dove sono i legati: davvero, e nell'anteprima; con la loro rete.
var _real: PackedVector2Array = PackedVector2Array()
var _planned: PackedVector2Array = PackedVector2Array()
# Le mosse della raffica che non sono ancora corse lungo i fili.
var _shots: Array[LinkShot] = []
var _pop: float = 0.0
var _pop_text: String = ""
var _pop_color: Color = Color.WHITE
# Il lampo: da dove parte, da quanto (-1 = nessuno), e i fili di quel momento.
var _flash_from: Vector2 = Vector2.ZERO
var _flash_age: float = -1.0
var _flash_web: PackedVector2Array = PackedVector2Array()
# Gli scoppi: [punti, raggio, colore, età].
var _blasts: Array[Array] = []
var _drawing: bool = false


## Quello che si scrive accanto alla mossa al posto place: "characters"
## ([nome, se vale]), "text" ("prende 5", "arriva a 12", "si spezza", "" per
## chi non colpisce o se non si sa) e "broken". reach e broken sono quelli di
## link_preview_changed.
static func marks(moves: Array[TechniqueData], gems: Array[MoveGemData], place: int, reach: PackedInt32Array, broken: PackedByteArray) -> Dictionary:
	var characters: Array = []
	for item: Array in LinkRules.shown_at(moves, gems, place):
		characters.append([item[0].display_name, item[1]])
	var text: String = ""
	var breaks: bool = false
	if moves[place].strikes_at_launch() and place < reach.size():
		breaks = broken[place] == LinkRules.Chain.BREAKS
		if breaks:
			text = "si spezza"
		else:
			text = ("arriva a %d" if broken[place] == LinkRules.Chain.RUNS else "prende %d") % reach[place]
	return {"characters": characters, "text": text, "broken": breaks}


func _ready() -> void:
	_canvas.draw.connect(_draw)


func _process(delta: float) -> void:
	if links_config == null:
		if _drawing:
			clear()
			_real.clear()
			_planned.clear()
			_drawing = false
			_canvas.queue_redraw()
		return
	_clock += delta
	_since += delta
	_pop = maxf(_pop - delta, 0.0)
	if _flash_age >= 0.0:
		_flash_age += delta
		if _flash_age > links_config.flash_seconds:
			_flash_age = -1.0
	for blast: Array in _blasts:
		blast[3] += delta
	_blasts = _blasts.filter(func(blast: Array) -> bool: return blast[3] < links_config.blast_seconds)
	if _focus and _since >= links_config.preview_seconds:
		_ask()
	# Si ridisegna solo se c'è qualcosa, più una volta per cancellare.
	var something: bool = not threads().is_empty() or _pop > 0.0 or _flash_age >= 0.0 or not _blasts.is_empty()
	if something or _drawing:
		_canvas.queue_redraw()
	_drawing = something


# Prima la Squadra dice come partirebbero le mosse a tutti quelli che ascoltano,
# e solo dopo si chiede all'orda: così la sua risposta parla delle mosse che
# hanno tutti, qualunque sia l'ordine dei collegamenti nella scena.
func _ask() -> void:
	_since = 0.0
	_forecast.clear()
	forecast_requested.emit(_aimed, _aim_a, _aim_b)
	if not _forecast.is_empty():
		link_preview_requested.emit(_forecast[0], _forecast[1], _forecast[2])


## Da collegare al segnale link_forecast_changed della squadra: la risposta a
## forecast_requested, che arriva mentre _ask aspetta.
func on_link_forecast_changed(moves: Array[TechniqueData], gems: Array[MoveGemData], aims: PackedVector2Array) -> void:
	_forecast = [moves, gems, aims]


## Da collegare al segnale link_preview_changed dell'orda.
func on_link_preview_changed(_reach: PackedInt32Array, _broken: PackedByteArray, _scales: PackedFloat32Array, linked: PackedVector2Array) -> void:
	_planned = linked


## Da collegare al segnale aim_moved della mira: i punti non allargati della
## mossa scelta (slot -1 = non si mira).
func on_aim_moved(slot: int, a: Vector2, b: Vector2) -> void:
	_aimed = slot
	_aim_a = a
	_aim_b = b


## Da collegare al segnale focus_changed del Tempo. Alla chiusura un'ultima
## anteprima con la coda e basta: è quella che si presenta.
func on_focus_changed(active: bool) -> void:
	_focus = active
	_aimed = -1
	if links_config == null:
		return
	if active:
		_pop = 0.0
		_planned = _real
	else:
		_shots.clear()
	_ask()


## Da collegare al segnale link_positions_changed dell'orda.
func on_link_positions_changed(positions: PackedVector2Array) -> void:
	_real = positions


## Da collegare al segnale link_shot_started della squadra.
func on_link_shot_started(shot: LinkShot) -> void:
	_shots.append(shot)


## Da collegare al segnale links_hit dell'orda. La scritta e il lampo sono solo
## delle mosse, una volta ciascuna: dopo una Chiusura il segnale arriva anche
## dagli attacchi base, di continuo.
func on_links_hit(count: int, point: Vector2) -> void:
	for shot: LinkShot in _shots:
		if shot.ran:
			_shots.erase(shot)
			# Chi è preso oltre il massimo dei fili non è legato.
			_say("%d LEGATI" % mini(count, links_config.max_links), links_config.thread_color)
			_flash_from = point
			_flash_age = 0.0
			_flash_web = web(_real)
			return


## Da collegare al segnale links_broken dell'orda.
func on_links_broken() -> void:
	_say("CATENA SPEZZATA", links_config.broken_color)


## Da collegare al segnale links_burst dell'orda (Detonatore).
func on_links_burst(points: PackedVector2Array, radius: float, color: Color) -> void:
	_blasts.append([points, radius, ElectricUi.vivid(color), 0.0])


func _say(text: String, color: Color) -> void:
	_pop = links_config.pop_seconds
	_pop_text = text
	_pop_color = color


## Toglie scritta, lampo e scoppi.
func clear() -> void:
	_pop = 0.0
	_flash_age = -1.0
	_blasts.clear()


## Per le prove: i legati disegnati adesso, la scritta ("" = nessuna), da quanto
## corre il lampo (-1 = non c'è), quanti scoppi e se si sta disegnando.
func threads() -> PackedVector2Array:
	return _planned if _focus else _real


func pop_text() -> String:
	return _pop_text if _pop > 0.0 else ""


func flash_age() -> float:
	return _flash_age


func blast_count() -> int:
	var count: int = 0
	for blast: Array in _blasts:
		count += (blast[0] as PackedVector2Array).size()
	return count


func is_drawing() -> bool:
	return _drawing


## La rete più corta che tocca tutti i punti: coppie [da, a] una dopo l'altra.
static func web(points: PackedVector2Array) -> PackedVector2Array:
	var pairs: PackedVector2Array = PackedVector2Array()
	# Per ogni punto fuori dalla rete, il più vicino dentro.
	var near: PackedInt32Array = PackedInt32Array()
	var inside: PackedByteArray = PackedByteArray()
	near.resize(points.size())
	inside.resize(points.size())
	if not points.is_empty():
		inside[0] = 1
	for step: int in points.size() - 1:
		var best: int = -1
		var best_sq: float = INF
		for i: int in points.size():
			var gap: float = points[i].distance_squared_to(points[near[i]])
			if inside[i] == 0 and gap < best_sq:
				best = i
				best_sq = gap
		pairs.append_array([points[near[best]], points[best]])
		inside[best] = 1
		for i: int in points.size():
			if inside[i] == 0 and points[i].distance_squared_to(points[best]) < points[i].distance_squared_to(points[near[i]]):
				near[i] = best
	return pairs


# --- Disegno --------------------------------------------------------------------------

func _draw() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or links_config == null:
		return
	_draw_threads(camera)
	if _flash_age >= 0.0:
		_draw_flash(camera)
	for blast: Array in _blasts:
		var share: float = blast[3] / links_config.blast_seconds
		for point: Vector2 in blast[0]:
			if _visible(camera, point):
				ElectricUi.trace(_canvas, ElectricUi.ground_circle(camera, point, blast[1] * sqrt(share), 32, terrain), blast[2], 5.0, 1.0 - share)
	if _pop > 0.0:
		var age: float = links_config.pop_seconds - _pop
		var size: int = int(lerpf(POP_BIG, POP_SIZE, minf(age / POP_IN, 1.0)))
		var alpha: float = minf(_pop / POP_OUT, 1.0)
		var view: Vector2 = _canvas.size
		var at: Vector2 = Vector2(view.x - POP_RIGHT, view.y * POP_HEIGHT)
		# Sotto, un bordo scuro: si legge anche davanti a un effetto o a un mostro chiaro.
		ElectricUi.letters(_canvas, ElectricUi.title_font(), at, _pop_text, size, Color(ElectricUi.style().black, 0.8 * alpha), 3.0, 1.0, POP_EDGE)
		ElectricUi.say(_canvas, at, _pop_text, size, ElectricUi.style().white, _pop_color, 1.0, 3.0, alpha)


func _draw_threads(camera: Camera3D) -> void:
	var points: PackedVector2Array = threads()
	var pairs: PackedVector2Array = web(points)
	var pulse: float = 0.88 + 0.12 * sin(_clock * 8.0)
	for k: int in range(0, pairs.size(), 2):
		if _visible(camera, pairs[k]) and _visible(camera, pairs[k + 1]):
			ElectricUi.link(_canvas, _on_screen(camera, pairs[k]), _on_screen(camera, pairs[k + 1]), links_config.thread_color, links_config.thread_width, pulse)
	for point: Vector2 in points:
		if _visible(camera, point):
			ElectricUi.star(_canvas, _on_screen(camera, point), links_config.thread_star, links_config.thread_color)


# La luce del colpo: parte da dove ha colpito e accende ogni filo quando ci
# arriva.
func _draw_flash(camera: Camera3D) -> void:
	var front: float = _flash_age * links_config.flash_speed
	for k: int in range(0, _flash_web.size(), 2):
		var a: Vector2 = _flash_web[k]
		var b: Vector2 = _flash_web[k + 1]
		var glow: float = 1.0 - absf(((a + b) * 0.5).distance_to(_flash_from) - front) / FLASH_LENGTH
		if glow > 0.0 and _visible(camera, a) and _visible(camera, b):
			ElectricUi.link(_canvas, _on_screen(camera, a), _on_screen(camera, b), ElectricUi.style().white, links_config.thread_width * 2.5, glow)


# Un punto dietro la camera o lontanissimo non si può disegnare.
func _visible(camera: Camera3D, point: Vector2) -> bool:
	return not camera.is_position_behind(_in_world(point)) and Rect2(Vector2.ZERO, _canvas.size).grow(OFF_SCREEN).has_point(_on_screen(camera, point))


func _on_screen(camera: Camera3D, point: Vector2) -> Vector2:
	return camera.unproject_position(_in_world(point))


func _in_world(point: Vector2) -> Vector3:
	return TerrainData.ground(terrain, point, links_config.thread_height)


## Da collegare al segnale staged_changed di ZonesEntrance: nelle scene del boss il gioco è fermo e quello che
## era in aria resterebbe appeso davanti alla telecamera.
func on_staged_changed(active: bool) -> void:
	visible = not active
