class_name FocusCinema
extends CanvasLayer
## La regia del Focus e della raffica (chiesta da Davide il 2026-12-04: la
## scena mancava di pathos, nei JRPG questi momenti sono molto enfatizzati).
## Sta sopra il mondo e sotto l'HUD, così barra del Focus, ALL-OUT e comandi
## restano leggibili sopra le bande. Disegna:
## - le bande nere cinematografiche, finché la camera non è tornata classica;
## - l'entrata nel Focus: lampo, onda di luce dal domatore, linee di velocità;
## - le scritte sui colpi della raffica: DEBOLE!, A TERRA ×n, la reazione,
##   quanti colpiti (contati nei primi istanti dopo ogni colpo);
## - il lampo bianco del colpo finale.
## Gira a tempo reale. Solo disegno. Numeri in data/config/focus_cinema.tres.

@export var config: FocusCinemaConfig

@onready var _canvas: Control = %Canvas

var _bands: float = 0.0  # 0 = bande via, 1 = bande dentro
var _bands_wanted: bool = false
var _entry_age: float = -1.0  # secondi dall'entrata nel Focus (-1 = niente)
var _flash_age: float = -1.0  # secondi dal colpo finale (-1 = niente)
var _tamer: Vector3 = Vector3.ZERO
var _queue_size: int = 0
var _time: float = 0.0
# Colpi della raffica appena partiti, di cui si contano gli effetti: dove
# (nel mondo), età, colpiti, deboli, a terra, nomi delle reazioni.
var _shots: Array[Dictionary] = []
# Scritte a schermo: testo, grandezza, colore, punto nel mondo, ordine nella pila, età.
var _callouts: Array[Dictionary] = []


func _ready() -> void:
	_canvas.draw.connect(_draw)


func _process(delta: float) -> void:
	_time += delta
	var step: float = delta / maxf(config.band_seconds, 0.01)
	_bands = move_toward(_bands, 1.0 if _bands_wanted else 0.0, step)
	if _entry_age >= 0.0:
		_entry_age += delta
		if _entry_age > maxf(config.wave_seconds, config.speed_lines_seconds):
			_entry_age = -1.0
	if _flash_age >= 0.0:
		_flash_age += delta
		if _flash_age > config.finale_flash_seconds:
			_flash_age = -1.0
	var k: int = 0
	while k < _shots.size():
		_shots[k].age += delta
		if _shots[k].age >= config.count_window:
			_announce(_shots[k])
			_shots.remove_at(k)
		else:
			k += 1
	k = 0
	while k < _callouts.size():
		_callouts[k].age += delta
		if _callouts[k].age >= config.callout_seconds:
			_callouts.remove_at(k)
		else:
			k += 1
	_canvas.queue_redraw()


## Da collegare al segnale focus_changed del sistema Tempo: entrando nel Focus
## arrivano le bande e parte l'onda di luce.
func on_focus_changed(active: bool) -> void:
	if active:
		_bands_wanted = true
		_entry_age = 0.0


## Da collegare al segnale view_mode_changed della camera: le bande restano
## finché la camera non è tornata alla vista classica.
func on_view_mode_changed(mode: int) -> void:
	_bands_wanted = mode != CameraRig.Mode.CLASSIC


## Da collegare al segnale position_changed del domatore.
func on_tamer_position_changed(tamer_position: Vector3) -> void:
	_tamer = tamer_position


## Da collegare al segnale technique_queue_changed della squadra.
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	_queue_size = slots.size()


## Da collegare al segnale technique_launched della squadra: si comincia a
## contare quello che fa il colpo; l'ultimo della raffica accende il lampo.
func on_technique_launched(_slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
	var at: Vector2 = origin
	match technique.shape:
		TechniqueData.Shape.CIRCLE:
			at = a
		TechniqueData.Shape.LINE, TechniqueData.Shape.CONE:
			at = a.lerp(b, 0.5)
	_shots.append({"at": at, "age": 0.0, "hits": 0, "weak": 0, "down": 0, "reactions": PackedStringArray()})
	if _queue_size == 0:
		_flash_age = 0.0


## Da collegare al segnale enemies_hit dell'orda.
func on_enemies_hit(positions: PackedVector2Array, _amounts: PackedFloat32Array, _colors: PackedColorArray, weak: PackedByteArray) -> void:
	if _shots.is_empty():
		return
	var shot: Dictionary = _shots[-1]
	shot.hits += positions.size()
	for flag: int in weak:
		if flag == 1:
			shot.weak += 1


## Da collegare al segnale enemies_knocked_down dell'orda.
func on_enemies_knocked_down(count: int) -> void:
	if not _shots.is_empty():
		_shots[-1].down += count


## Da collegare al segnale reactions_triggered dell'orda.
func on_reactions_triggered(reaction: ReactionData, _positions: PackedVector2Array, _links: PackedVector2Array, _source: int) -> void:
	if _shots.is_empty():
		return
	var names: PackedStringArray = _shots[-1].reactions
	if not names.has(reaction.display_name):
		names.append(reaction.display_name)
		_shots[-1].reactions = names


# Finito di contare un colpo: le sue scritte, una sopra l'altra.
func _announce(shot: Dictionary) -> void:
	var lines: Array = []  # [testo, grandezza, colore]
	if shot.weak > 0:
		lines.append(["DEBOLE!", config.callout_size, config.weak_color])
	if shot.down > 0:
		lines.append(["A TERRA ×%d" % shot.down, config.callout_size, config.knockdown_color])
	for reaction_name: String in shot.reactions:
		lines.append(["REAZIONE: %s" % reaction_name, config.callout_small_size, config.reaction_color])
	if shot.hits > 0:
		lines.append(["%d colpiti" % shot.hits, config.callout_small_size, Color.WHITE])
	# La prima riga (la più importante) sta in cima alla pila.
	for k: int in lines.size():
		_callouts.append({"text": lines[k][0], "size": lines[k][1], "color": lines[k][2], "at": shot.at, "row": lines.size() - 1 - k, "age": 0.0})


# --- Disegno ------------------------------------------------------------------

func _draw() -> void:
	var view: Vector2 = _canvas.size
	var camera: Camera3D = get_viewport().get_camera_3d()
	if _flash_age >= 0.0:
		var fade: float = 1.0 - _flash_age / config.finale_flash_seconds
		_canvas.draw_rect(Rect2(Vector2.ZERO, view), Color(1.0, 1.0, 1.0, config.finale_flash * fade * fade))
	if _entry_age >= 0.0 and camera != null:
		_draw_entry(view, camera)
	if camera != null:
		_draw_callouts(camera)
	if _bands > 0.0:
		var eased: float = _bands * _bands * (3.0 - 2.0 * _bands)
		_canvas.draw_rect(Rect2(0.0, 0.0, view.x, config.band_top * eased), Color.BLACK)
		var bottom: float = config.band_bottom * eased
		_canvas.draw_rect(Rect2(0.0, view.y - bottom, view.x, bottom), Color.BLACK)
		# Un filo dorato sul bordo interno delle bande.
		var gold: Color = Color(OrnateUi.GOLD_DIM, 0.6 * eased)
		_canvas.draw_line(Vector2(0.0, config.band_top * eased), Vector2(view.x, config.band_top * eased), gold, 1.0)
		_canvas.draw_line(Vector2(0.0, view.y - bottom), Vector2(view.x, view.y - bottom), gold, 1.0)


# Entrata: lampo, onda di luce che parte dal domatore, linee di velocità verso
# il centro dello schermo.
func _draw_entry(view: Vector2, camera: Camera3D) -> void:
	var t: float = _entry_age
	if config.entry_flash > 0.0 and t < 0.15:
		_canvas.draw_rect(Rect2(Vector2.ZERO, view), Color(1.0, 1.0, 1.0, config.entry_flash * (1.0 - t / 0.15)))
	var center: Vector2 = camera.unproject_position(_tamer)
	if t < config.wave_seconds:
		var share: float = t / config.wave_seconds
		var radius: float = config.wave_radius * (1.0 - pow(1.0 - share, 3.0))
		var fade: float = 1.0 - share
		for ring: int in 3:
			_canvas.draw_arc(center, radius * (1.0 - ring * 0.06), 0.0, TAU, 96, Color(config.wave_color, fade * (0.55 - ring * 0.15)), 10.0 - ring * 3.0, true)
	if t < config.speed_lines_seconds:
		var fade_lines: float = 1.0 - t / config.speed_lines_seconds
		var middle: Vector2 = view * 0.5
		var far: float = view.length() * 0.6
		for k: int in config.speed_lines:
			# Ogni linea ha la sua direzione e la sua lunghezza, sempre le stesse.
			var angle: float = TAU * k / config.speed_lines + sin(k * 12.9898) * 0.05
			var inner: float = far * (0.45 + 0.25 * fposmod(sin(k * 78.233) * 43758.5, 1.0)) * (1.0 - 0.3 * t / config.speed_lines_seconds)
			var direction: Vector2 = Vector2.from_angle(angle)
			var side: Vector2 = direction.orthogonal() * (2.0 + (k % 3) * 1.5)
			_canvas.draw_colored_polygon(PackedVector2Array([middle + direction * inner, middle + direction * far + side, middle + direction * far - side]),
					Color(1.0, 1.0, 1.0, 0.5 * fade_lines))


# Le scritte sui colpi: saltano fuori ingrandite, salgono piano e svaniscono.
func _draw_callouts(camera: Camera3D) -> void:
	var font: Font = ThemeDB.fallback_font
	for callout: Dictionary in _callouts:
		var share: float = callout.age / config.callout_seconds
		var pop: float = 1.0 + 0.5 * maxf(1.0 - callout.age / 0.12, 0.0)
		var alpha: float = 1.0 if share < 0.7 else 1.0 - (share - 0.7) / 0.3
		var at: Vector2 = camera.unproject_position(Vector3(callout.at.x, 1.5, callout.at.y))
		at.y -= config.callout_rise * share + callout.row * (config.callout_size * 0.95)
		var size: int = callout.size
		var width: float = font.get_string_size(callout.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		# Inclinate in avanti, come le scritte dei JRPG.
		_canvas.draw_set_transform_matrix(Transform2D(Vector2(pop, 0.0), Vector2(-0.2 * pop, pop), at))
		var corner: Vector2 = Vector2(-width * 0.5, size * 0.35)
		_canvas.draw_string_outline(font, corner, callout.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(size / 6, 4), Color(0.0, 0.0, 0.0, alpha))
		_canvas.draw_string(font, corner, callout.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(callout.color, alpha))
		_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
