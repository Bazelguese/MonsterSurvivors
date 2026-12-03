class_name FocusCutIn
extends CanvasLayer
## I cut-in alla chiusura del Focus, in stile Persona: per ogni tecnica in
## coda, una dopo l'altra, una fascia diagonale nel colore dell'elemento
## attraversa lo schermo, con il mostro in grande e il nome della tecnica.
## Il gioco intanto è fermo (lo decide il sistema Tempo, che dice quando
## cominciano e quando finiscono). Gira a tempo reale. Solo disegno.
## Tempi e misure in data/config/focus_cut_in.tres.

## Quante strisce di velocità passano sulla fascia.
const SPEED_LINES: int = 14
## Il nero dietro la fascia sporge di tanto (pixel), il bianco del bordo è spesso tanto.
const SHADOW_OFFSET: float = 26.0
const EDGE_WIDTH: float = 7.0
## Inclinazione delle scritte (spostamento orizzontale per pixel di altezza).
const TEXT_SKEW: float = -0.22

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


func _ready() -> void:
	_canvas.draw.connect(_draw_cut_ins)
	_canvas.visible = false


func _process(delta: float) -> void:
	if not _active:
		return
	_time += delta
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
	if active:
		_shown = _queue.duplicate()
	_canvas.visible = active
	_canvas.queue_redraw()


func _draw_cut_ins() -> void:
	if not _active or _shown.is_empty():
		return
	var view: Vector2 = _canvas.size
	_canvas.draw_rect(Rect2(Vector2.ZERO, view), Color(0.0, 0.0, 0.0, config.dim_alpha))
	var index: int = mini(int(_time / config.seconds_each), _shown.size() - 1)
	var local: float = _time - index * config.seconds_each
	var slot: int = _shown[index]
	if slot >= _techniques.size():
		return
	var stage: int = 0
	if slot < _owner_slots.size() and _owner_slots[slot] < _stages.size():
		stage = _stages[_owner_slots[slot]]
	_draw_one(view, _techniques[slot], _owners[slot], stage, local, index)


# Un cut-in, a "t" secondi dal suo inizio.
func _draw_one(view: Vector2, technique: TechniqueData, owner: MonsterData, stage: int, t: float, index: int) -> void:
	var slide: float = config.slide_seconds
	var enter: float = _ease_out(clampf(t / slide, 0.0, 1.0))
	var leave: float = clampf((t - (config.seconds_each - slide)) / slide, 0.0, 1.0)
	leave = leave * leave
	# A cut-in pari la fascia entra da sinistra, a cut-in dispari da destra.
	var side: float = -1.0 if index % 2 == 0 else 1.0
	var shift: float = (1.0 - enter) * side * view.x + leave * -side * view.x
	var color: Color = technique.type.color
	var center: Vector2 = view * 0.5 + Vector2(shift, 0.0)
	var angle: float = deg_to_rad(config.band_angle_degrees)
	var half: float = config.band_height * 0.5
	var length: float = view.length() * 1.5
	# Ombra nera, fascia, bordi bianchi.
	_canvas.draw_set_transform(center + Vector2(0.0, SHADOW_OFFSET), angle, Vector2.ONE)
	_canvas.draw_rect(Rect2(-length * 0.5, -half, length, config.band_height), Color(0.02, 0.02, 0.04, 0.95))
	_canvas.draw_set_transform(center, angle, Vector2.ONE)
	_canvas.draw_rect(Rect2(-length * 0.5, -half, length, config.band_height), color.darkened(0.15))
	_canvas.draw_rect(Rect2(-length * 0.5, -half - EDGE_WIDTH, length, EDGE_WIDTH), Color.WHITE)
	_canvas.draw_rect(Rect2(-length * 0.5, half, length, EDGE_WIDTH), Color.WHITE)
	# Strisce di velocità che scorrono sulla fascia.
	for k: int in SPEED_LINES:
		var row: float = -half + config.band_height * (k + 0.5) / SPEED_LINES
		var run: float = fposmod(_time * 2600.0 * (1.0 + 0.37 * (k % 3)) + k * 397.0, length) - length * 0.5
		var streak: float = 120.0 + 90.0 * (k % 4)
		_canvas.draw_rect(Rect2(run * -side, row, streak, 3.0), Color(1.0, 1.0, 1.0, 0.22))
	_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Il mostro in grande, dal lato da cui entra la fascia, che arriva un
	# attimo dopo e sborda sopra la fascia.
	var portrait_enter: float = _ease_out(clampf((t - slide * 0.4) / slide, 0.0, 1.0))
	var portrait_x: float = view.x * (0.5 + 0.27 * side) + (1.0 - portrait_enter) * side * view.x * 0.5 + shift
	_draw_portrait(owner, stage, Vector2(portrait_x, view.y * 0.5 + config.band_height * 0.45), side)
	# Le scritte, inclinate, dal lato opposto.
	var font: Font = ThemeDB.fallback_font
	var text_x: float = view.x * (0.5 - 0.06 * side) + shift - (1.0 - portrait_enter) * side * 300.0
	var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_RIGHT if side > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	var box: float = view.x * 0.55
	var left: float = text_x - box if side > 0.0 else text_x
	_skewed_text(font, Vector2(left, view.y * 0.5 - 18.0), box, align, technique.display_name, config.title_size, Color.WHITE, 12)
	var subtitle: String = "%s  ·  %s" % [owner.name_at(stage).to_upper(), technique.type.display_name.to_upper()]
	_skewed_text(font, Vector2(left, view.y * 0.5 + 44.0), box, align, subtitle, int(config.title_size * 0.42), Color(0.05, 0.05, 0.08), 0)


# Lo sprite del mostro, alto quanto il ritratto, con i piedi in "feet",
# girato verso il centro dello schermo. Senza sprite: un cerchio del suo colore.
func _draw_portrait(owner: MonsterData, stage: int, feet: Vector2, side: float) -> void:
	var tall: float = config.portrait_height
	var texture: Texture2D = owner.sprite_at(stage)
	if texture == null:
		_canvas.draw_circle(feet - Vector2(0.0, tall * 0.4), tall * 0.35, owner.primary_type.color)
		return
	var faces_right: bool = owner.sprite_faces_right
	if not owner.stages.is_empty():
		faces_right = owner.stages[clampi(stage, 0, owner.stages.size() - 1)].sprite_faces_right
	var wide: float = tall * texture.get_width() / texture.get_height()
	# Guarda verso il centro: chi entra da sinistra guarda a destra.
	var look_right: bool = side < 0.0
	var flip: float = 1.0 if look_right == faces_right else -1.0
	_canvas.draw_set_transform(feet, 0.0, Vector2(flip, 1.0))
	var rect: Rect2 = Rect2(-wide * 0.5, -tall, wide, tall)
	# Sagoma nera dietro, spostata: lo stacca dalla fascia.
	_canvas.draw_texture_rect(texture, Rect2(rect.position + Vector2(14.0 * flip, 10.0), rect.size), false, Color(0.0, 0.0, 0.0, 0.85))
	_canvas.draw_texture_rect(texture, rect, false)
	_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _skewed_text(font: Font, at: Vector2, width: float, align: HorizontalAlignment, text: String, size: int, color: Color, outline: int) -> void:
	_canvas.draw_set_transform_matrix(Transform2D(Vector2(1.0, 0.0), Vector2(TEXT_SKEW, 1.0), at))
	if outline > 0:
		_canvas.draw_string_outline(font, Vector2.ZERO, text, align, width, size, outline, Color.BLACK)
	_canvas.draw_string(font, Vector2.ZERO, text, align, width, size, color)
	_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)
