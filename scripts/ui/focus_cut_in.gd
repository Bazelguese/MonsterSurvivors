class_name FocusCutIn
extends CanvasLayer
## I cut-in alla chiusura del Focus: ritmo alla Persona, veste alla Octopath.
## Per ogni tecnica in coda, una dopo l'altra, si apre una fascia scura con
## fili dorati, il mostro in grande tra raggi di luce e il nome della tecnica.
## Il gioco intanto è fermo (lo decide il sistema Tempo, che dice quando
## cominciano e quando finiscono). Gira a tempo reale. Solo disegno.
## Tempi e misure in data/config/focus_cut_in.tres.

## Quanti raggi di luce dietro il mostro e quante scintille sulla fascia.
const RAYS: int = 14
const SPARKS: int = 26
## Quanti raggi ha la raggiera dietro il cut-in, e quanto schiarisce il lampo
## d'entrata del mostro (modulazione sopra 1 = verso il bianco).
const BURST_RAYS: int = 28
const FLASH_GAIN: float = 6.0
## Quanto sfuma la fascia sopra e sotto, in pixel.
const FADE_HEIGHT: float = 40.0
## Il colore della fascia.
const BAND_COLOR: Color = Color(0.06, 0.08, 0.15)

## L'annuncio della raffica è comparso (per il suono).
signal announce_shown
## È comparso il cut-in numero index (per il suono).
signal cut_in_shown(index: int)

@export var config: FocusCutInConfig

@onready var _canvas: Control = %Canvas

var _techniques: Array[TechniqueData] = []
var _owners: Array[MonsterData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
# Lo stadio di ogni mostro (uno per slot della squadra): sprite e nome sono i suoi.
var _stages: PackedInt32Array = PackedInt32Array()
var _queue: PackedInt32Array = PackedInt32Array()
# La coda fotografata alla chiusura del Focus: è quella che viene annunciata.
var _shown: PackedInt32Array = PackedInt32Array()
var _time: float = 0.0
var _active: bool = false
var _last_shown: int = -2  # l'ultimo pezzo annunciato col segnale (-1 = annuncio)


func _ready() -> void:
	_canvas.draw.connect(_draw_cut_ins)
	_canvas.visible = false


func _process(delta: float) -> void:
	if not _active:
		return
	_time += delta
	# Quale pezzo si vede adesso: -1 l'annuncio, poi i cut-in.
	var piece: int = -1
	if _time >= config.announce_seconds or config.announce_seconds <= 0.0:
		piece = mini(int((_time - config.announce_seconds) / config.seconds_each), _shown.size() - 1)
	if piece != _last_shown:
		_last_shown = piece
		if piece == -1:
			announce_shown.emit()
		else:
			cut_in_shown.emit(piece)
	_canvas.queue_redraw()


## Da collegare ai segnali techniques_ready e techniques_changed della squadra.
func on_techniques_ready(techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owners = owners
	_owner_slots = owner_slots


## Da collegare al segnale monster_stages_changed della squadra.
func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	_stages = stages


## Da collegare al segnale technique_queue_changed della squadra.
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	_queue = slots


## Da collegare al segnale cut_in_changed del sistema Tempo.
func on_cut_in_changed(active: bool) -> void:
	_active = active
	_time = 0.0
	_last_shown = -2
	if active:
		_shown = _queue.duplicate()
	_canvas.visible = active
	_canvas.queue_redraw()


func _draw_cut_ins() -> void:
	if not _active or _shown.is_empty():
		return
	var view: Vector2 = _canvas.size
	_canvas.draw_rect(Rect2(Vector2.ZERO, view), Color(0.0, 0.0, 0.0, config.dim_alpha))
	# Prima l'annuncio della raffica, poi un cut-in per tecnica.
	if _time < config.announce_seconds:
		_draw_announce(view, _time)
		return
	var after: float = _time - config.announce_seconds
	var index: int = mini(int(after / config.seconds_each), _shown.size() - 1)
	var local: float = after - index * config.seconds_each
	var slot: int = _shown[index]
	if slot >= _techniques.size():
		return
	var stage: int = 0
	if slot < _owner_slots.size() and _owner_slots[slot] < _stages.size():
		stage = _stages[_owner_slots[slot]]
	_draw_one(view, _techniques[slot], _owners[slot], stage, local, index)


# Un cut-in, a "t" secondi dal suo inizio. Ritmo alla Persona, veste alla
# Octopath (chiesto da Davide il 2026-12-03): la fascia scura si apre come un
# sipario, dietro il mostro si accendono raggi di luce, scintille passano sulla
# fascia, il nome compare tra due fili dorati.
func _draw_one(view: Vector2, technique: TechniqueData, owner: MonsterData, stage: int, t: float, index: int) -> void:
	var slide: float = config.slide_seconds
	var enter: float = _ease_out(clampf(t / slide, 0.0, 1.0))
	var leave: float = clampf((t - (config.seconds_each - slide)) / slide, 0.0, 1.0)
	var shown: float = enter * (1.0 - leave)
	# A cut-in pari il mostro sta a sinistra, a cut-in dispari a destra.
	var side: float = -1.0 if index % 2 == 0 else 1.0
	var color: Color = technique.type.color
	var light: Color = color.lerp(Color.WHITE, 0.55)
	var middle: float = view.y * 0.5
	var half: float = config.band_height * 0.5 * enter
	# Dietro tutto, una raggiera del colore dell'elemento che parte dal mostro e
	# copre lo schermo (cut-in teatrale, 2026-12-04).
	var burst_center: Vector2 = Vector2(view.x * (0.5 + 0.26 * side), middle)
	for k: int in BURST_RAYS:
		var turn: float = TAU * k / BURST_RAYS + _time * 0.15 * side
		var reach: float = view.length()
		var spread: float = 0.06 if k % 2 == 0 else 0.035
		_canvas.draw_polygon(PackedVector2Array([burst_center, burst_center + Vector2.from_angle(turn - spread) * reach, burst_center + Vector2.from_angle(turn + spread) * reach]),
				PackedColorArray([Color(color, config.burst_alpha * shown), Color(color, 0.0), Color(color, 0.0)]))
	_canvas.draw_set_transform(view * 0.5, deg_to_rad(config.band_angle_degrees), Vector2.ONE)
	var left: float = -view.x
	var right: float = view.x
	# La fascia: blu notte, un po' più chiara al centro, sfuma sopra e sotto.
	var edge: Color = Color(BAND_COLOR, 0.95 * (1.0 - leave))
	var core: Color = Color(BAND_COLOR.lightened(0.12), 0.95 * (1.0 - leave))
	_band(left, right, -half, 0.0, edge, core)
	_band(left, right, 0.0, half, core, edge)
	_band(left, right, -half - FADE_HEIGHT, -half, Color(BAND_COLOR, 0.0), edge)
	_band(left, right, half, half + FADE_HEIGHT, edge, Color(BAND_COLOR, 0.0))
	# Un velo del colore dell'elemento dal lato del mostro verso il centro.
	var veil: PackedVector2Array = PackedVector2Array([Vector2(side * view.x, -half), Vector2(0.0, -half), Vector2(0.0, half), Vector2(side * view.x, half)])
	_canvas.draw_polygon(veil, PackedColorArray([Color(color, 0.6 * shown), Color(color, 0.0), Color(color, 0.0), Color(color, 0.6 * shown)]))
	# Fili dorati sopra e sotto.
	OrnateUi.rule(_canvas, Vector2(0.0, -half), view.x * 0.48, Color(OrnateUi.GOLD, shown))
	OrnateUi.rule(_canvas, Vector2(0.0, half), view.x * 0.48, Color(OrnateUi.GOLD, shown))
	_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Raggi di luce che girano piano dietro il mostro.
	var portrait_enter: float = _ease_out(clampf((t - slide * 0.3) / slide, 0.0, 1.0))
	var portrait_x: float = view.x * (0.5 + 0.26 * side) + (1.0 - portrait_enter) * side * 140.0
	var heart: Vector2 = Vector2(portrait_x, middle - config.portrait_height * 0.1)
	for k: int in RAYS:
		var angle: float = TAU * k / RAYS + _time * 0.35 * -side
		var long: float = config.portrait_height * (0.9 if k % 2 == 0 else 0.6)
		var spread: float = 0.05 if k % 2 == 0 else 0.03
		var tip_a: Vector2 = heart + Vector2.from_angle(angle - spread) * long
		var tip_b: Vector2 = heart + Vector2.from_angle(angle + spread) * long
		_canvas.draw_polygon(PackedVector2Array([heart, tip_a, tip_b]), PackedColorArray([Color(light, 0.32 * shown), Color(light, 0.0), Color(light, 0.0)]))
	OrnateUi.halo(_canvas, heart, config.portrait_height * 0.45, Color(light, 0.9 * shown))
	# Il mostro entra con un lampo e poi si avvicina piano.
	var zoom: float = 1.0 + config.portrait_zoom * clampf(t / config.seconds_each, 0.0, 1.0)
	var flash: float = clampf(1.0 - t / maxf(config.flash_seconds, 0.001), 0.0, 1.0)
	_draw_portrait(owner, stage, Vector2(portrait_x, middle + config.band_height * 0.42), side, color, portrait_enter * (1.0 - leave), zoom, flash)
	# Scintille che passano sulla fascia.
	for k: int in SPARKS:
		var phase: float = float(k) * 12.9898
		var run: float = fposmod(_time * (90.0 + fmod(phase, 70.0)) + fmod(phase * 37.0, view.x), view.x)
		var x: float = run if side > 0.0 else view.x - run
		var y: float = middle + (fmod(phase * 7.3, 2.0) - 1.0) * half * 0.9
		var twinkle: float = 0.5 + 0.5 * sin(_time * 8.0 + phase)
		var spark: Color = Color(OrnateUi.GOLD.lerp(Color.WHITE, 0.4), twinkle * shown)
		_canvas.draw_circle(Vector2(x, y), 6.0, Color(spark, spark.a * 0.2))
		_canvas.draw_circle(Vector2(x, y), 1.8, spark)
	# Le scritte, dal lato opposto: compaiono salendo un poco.
	var font: Font = ThemeDB.fallback_font
	var text_alpha: float = clampf((t - slide * 0.5) / slide, 0.0, 1.0) * (1.0 - leave)
	var rise: float = (1.0 - text_alpha) * 14.0
	var box: float = view.x * 0.5
	var text_center: float = view.x * (0.5 - 0.2 * side)
	var x_left: float = text_center - box * 0.5
	var title_size: int = OrnateUi.fit_size(font, technique.display_name, config.title_size, box)
	# Il nome si scrive lettera per lettera.
	var typed: float = clampf((t - slide * 0.5) / maxf(config.type_seconds, 0.001), 0.0, 1.0)
	var shown_name: String = technique.display_name.substr(0, ceili(technique.display_name.length() * typed))
	var full_width: float = font.get_string_size(technique.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
	var name_left: float = text_center - full_width * 0.5
	OrnateUi.text(_canvas, font, Vector2(name_left, middle - 8.0 + rise), shown_name, HORIZONTAL_ALIGNMENT_LEFT, full_width + 10.0, title_size, Color(OrnateUi.TEXT, text_alpha))
	OrnateUi.rule(_canvas, Vector2(text_center, middle + 18.0 + rise), box * 0.36, Color(OrnateUi.GOLD, text_alpha))
	var subtitle: String = "%s  ·  %s" % [owner.name_at(stage), technique.type.display_name]
	OrnateUi.text(_canvas, font, Vector2(x_left, middle + 58.0 + rise), subtitle, HORIZONTAL_ALIGNMENT_CENTER, box, int(config.title_size * 0.36), Color(OrnateUi.GOLD, text_alpha))


# Un rettangolo da left a right e da top a bottom (coordinate della fascia),
# con un colore in alto e uno in basso.
func _band(left: float, right: float, top: float, bottom: float, top_color: Color, bottom_color: Color = Color(0, 0, 0, -1)) -> void:
	var low: Color = top_color if bottom_color.a < 0.0 else bottom_color
	_canvas.draw_polygon(PackedVector2Array([Vector2(left, top), Vector2(right, top), Vector2(right, bottom), Vector2(left, bottom)]),
			PackedColorArray([top_color, top_color, low, low]))


# Lo sprite del mostro, alto quanto il ritratto, con i piedi in "feet",
# girato verso il centro dello schermo, con un alone del colore
# dell'elemento. Senza sprite: un cerchio del suo colore.
func _draw_portrait(owner: MonsterData, stage: int, feet: Vector2, side: float, color: Color, alpha: float, zoom: float = 1.0, flash: float = 0.0) -> void:
	var tall: float = config.portrait_height * zoom
	var texture: Texture2D = owner.sprite_at(stage)
	if texture == null:
		_canvas.draw_circle(feet - Vector2(0.0, tall * 0.4), tall * 0.35, Color(owner.primary_type.color, alpha))
		return
	var faces_right: bool = owner.sprite_faces_right
	if not owner.stages.is_empty():
		faces_right = owner.stages[clampi(stage, 0, owner.stages.size() - 1)].sprite_faces_right
	var wide: float = tall * texture.get_width() / texture.get_height()
	# Guarda verso il centro: chi sta a sinistra guarda a destra.
	var look_right: bool = side < 0.0
	var flip: float = 1.0 if look_right == faces_right else -1.0
	_canvas.draw_set_transform(feet, 0.0, Vector2(flip, 1.0))
	var rect: Rect2 = Rect2(-wide * 0.5, -tall, wide, tall)
	# Alone: la sagoma più grande, del colore dell'elemento, trasparente.
	for k: int in 3:
		var grow: float = 1.0 + 0.025 * (k + 1)
		var halo_rect: Rect2 = Rect2(-wide * 0.5 * grow, -tall * grow, wide * grow, tall * grow)
		_canvas.draw_texture_rect(texture, halo_rect, false, Color(color.lerp(Color.WHITE, 0.5), 0.22 * alpha))
	_canvas.draw_texture_rect(texture, rect, false, Color(1.0, 1.0, 1.0, alpha))
	# Il lampo d'entrata: la sagoma bianca sopra lo sprite, che svanisce.
	if flash > 0.0:
		_canvas.draw_texture_rect(texture, rect, false, Color(FLASH_GAIN, FLASH_GAIN, FLASH_GAIN, alpha * flash))
	_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# L'annuncio della raffica (2026-12-04), prima dei cut-in: una scritta grande
# al centro che entra ingrandita, con il numero di tecniche, tra fili dorati.
func _draw_announce(view: Vector2, t: float) -> void:
	var share: float = clampf(t / config.announce_seconds, 0.0, 1.0)
	var enter: float = _ease_out(clampf(t / 0.15, 0.0, 1.0))
	var fade: float = 1.0 if share < 0.8 else 1.0 - (share - 0.8) / 0.2
	var middle: Vector2 = view * 0.5
	# Fascia scura che si apre al centro.
	var half: float = 130.0 * enter
	_band(0.0, view.x, middle.y - half, middle.y + half, Color(BAND_COLOR, 0.92 * fade))
	OrnateUi.rule(_canvas, Vector2(middle.x, middle.y - half), view.x * 0.42, Color(OrnateUi.GOLD, fade))
	OrnateUi.rule(_canvas, Vector2(middle.x, middle.y + half), view.x * 0.42, Color(OrnateUi.GOLD, fade))
	# Lampo all'inizio.
	if t < 0.1:
		_canvas.draw_rect(Rect2(Vector2.ZERO, view), Color(1.0, 1.0, 1.0, 0.5 * (1.0 - t / 0.1)))
	var font: Font = ThemeDB.fallback_font
	var text: String = config.announce_text
	var size: int = config.announce_size
	var grow: float = 1.0 + 0.6 * (1.0 - enter) + 0.05 * share
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_canvas.draw_set_transform_matrix(Transform2D(Vector2(grow, 0.0), Vector2(-0.18 * grow, grow), middle + Vector2(0.0, -12.0)))
	_canvas.draw_string_outline(font, Vector2(-width * 0.5, size * 0.3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 12, Color(0.0, 0.0, 0.0, fade))
	_canvas.draw_string(font, Vector2(-width * 0.5, size * 0.3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(OrnateUi.GOLD.lerp(Color.WHITE, 0.3), fade))
	_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var count: String = "×%d" % _shown.size()
	OrnateUi.text(_canvas, font, Vector2(middle.x - 200.0, middle.y + half - 14.0), count, HORIZONTAL_ALIGNMENT_CENTER, 400.0, int(size * 0.32), Color(OrnateUi.TEXT, fade))


func _ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)
