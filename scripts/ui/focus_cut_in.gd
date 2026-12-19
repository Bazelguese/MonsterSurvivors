class_name FocusCutIn
extends CanvasLayer
## La presentazione alla chiusura del Focus (ritmo alla Persona, chiesta da
## Davide il 2026-12-03): a gioco fermo, prima della raffica, si vedono le
## tecniche in coda. Dal 2026-12-19 in veste Elettrico (passo E6): la scena si
## scurisce, entra il titolo COSTELLAZIONE e una scheda inclinata del colore
## dell'elemento per tecnica, che entrano di lato una dopo l'altra, unite da
## linee che brillano. Il sistema Tempo dice quando comincia e quando finisce.
## Gira a tempo reale. Solo disegno. Tempi e misure in
## data/config/focus_cut_in.tres. (Gli stili di prima, uno alla volta, a fasce
## oblique e coi ritratti a lato, sono stati tolti con la veste Elettrico.)

## Ritardo fra una scheda e la successiva, entrata e uscita (secondi), da
## quanto lontano entrano (pixel), misure delle schede.
const ELECTRIC_STAGGER: float = 0.12
const ELECTRIC_SLIDE: float = 0.22
const ELECTRIC_LEAVE: float = 0.18
const ELECTRIC_FROM: float = 900.0
const ELECTRIC_CARD: Vector2 = Vector2(400.0, 460.0)
## Quanto schiarisce il lampo d'entrata del mostro (modulazione sopra 1 = verso il bianco).
const FLASH_GAIN: float = 6.0

## L'annuncio della raffica è comparso (per il suono): il titolo.
signal announce_shown
## È comparsa la scheda numero index (per il suono).
signal cut_in_shown(index: int)

@export var config: FocusCutInConfig

@onready var _canvas: Control = %Canvas

var _techniques: Array[TechniqueData] = []
var _owners: Array[MonsterData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
# Lo stadio di ogni mostro (uno per slot della squadra): sprite e nome sono i suoi.
var _stages: PackedInt32Array = PackedInt32Array()
var _queue: PackedInt32Array = PackedInt32Array()
# La coda fotografata alla chiusura del Focus: è quella che viene presentata.
var _shown: PackedInt32Array = PackedInt32Array()
var _time: float = 0.0
var _active: bool = false
var _last_shown: int = -2  # l'ultimo pezzo annunciato col segnale (-1 = titolo)


func _ready() -> void:
	_canvas.draw.connect(_draw_cut_ins)
	_canvas.visible = false


func _process(delta: float) -> void:
	if _active:
		_time += delta
		var piece: int = _current_piece()
		# Un segnale per ogni pezzo nuovo, anche se ne sono entrati più insieme.
		while _last_shown < piece:
			_last_shown += 1
			if _last_shown == -1:
				announce_shown.emit()
			elif _last_shown >= 0:
				cut_in_shown.emit(_last_shown)
	_canvas.visible = _active
	if _canvas.visible:
		_canvas.queue_redraw()


# Quale pezzo si vede adesso: -1 il titolo, poi le schede (l'ultima entrata).
func _current_piece() -> int:
	if _time < ELECTRIC_STAGGER * 0.5:
		return -1
	return mini(int(_time / ELECTRIC_STAGGER), _shown.size() - 1)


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


## Da collegare al segnale technique_launched della squadra. Con gli stili di
## prima entravano i ritratti a lato; oggi non serve (resta per i collegamenti).
func on_technique_launched(_slot: int, _technique: TechniqueData, _origin: Vector2, _a: Vector2, _b: Vector2) -> void:
	pass


func _stage_of(slot: int) -> int:
	if slot < _owner_slots.size() and _owner_slots[slot] < _stages.size():
		return _stages[_owner_slots[slot]]
	return 0


func _draw_cut_ins() -> void:
	if _active and not _shown.is_empty():
		_draw_electric(_canvas.size, _time)


# Veste Elettrico (2026-12-19): la scena si scurisce, in alto entra il titolo
# COSTELLAZIONE, poi una scheda inclinata per tecnica, del colore del suo
# elemento, che entra da destra con le righe veloci; dentro il mostro (con il
# lampo d'entrata), il nome della tecnica e chi la lancia, in alto il numero.
# Le schede sono unite da linee che brillano. Alla fine tutto esce a sinistra.
func _draw_electric(view: Vector2, t: float) -> void:
	var total: float = config.pause_seconds(_shown.size())
	var leave: float = _ease_in(clampf((t - (total - ELECTRIC_LEAVE)) / ELECTRIC_LEAVE, 0.0, 1.0))
	var dim: float = clampf(t / 0.1, 0.0, 1.0) * (1.0 - leave)
	_canvas.draw_rect(Rect2(Vector2.ZERO, view), Color(0.02, 0.02, 0.04, config.dim_alpha * dim))
	if t < 0.08:
		_canvas.draw_rect(Rect2(Vector2.ZERO, view), Color(1.0, 1.0, 1.0, 0.35 * (1.0 - t / 0.08)))
	var n: int = _shown.size()
	var white: Color = ElectricUi.style().white
	var room: float = view.x / n
	var card_size: Vector2 = Vector2(minf(ELECTRIC_CARD.x, room - 120.0), ELECTRIC_CARD.y)
	var centers: Array[Vector2] = []
	var enters: Array[float] = []
	for k: int in n:
		var u: float = (k + 0.5) / n
		var enter: float = _ease_out(clampf((t - 0.08 - k * ELECTRIC_STAGGER) / ELECTRIC_SLIDE, 0.0, 1.0))
		var spot: Vector2 = Vector2(view.x * (0.12 + 0.76 * u), view.y * (0.55 - 0.04 * sin(u * PI * 1.3 + 0.3)))
		centers.append(spot + Vector2((1.0 - enter) * ELECTRIC_FROM - leave * view.x * 0.6, 0.0))
		enters.append(enter)
	# Il titolo in alto, che entra ingrandito.
	var word: float = _ease_out(clampf(t / 0.2, 0.0, 1.0))
	var accent: Color = ElectricUi.vivid(_techniques[_shown[0]].type.color) if _shown[0] < _techniques.size() else white
	var bump: float = 1.0 + 0.3 * (1.0 - word)
	_canvas.draw_set_transform(Vector2(view.x * 0.5, view.y * 0.17 - leave * 120.0), 0.0, Vector2(bump, bump))
	ElectricUi.say(_canvas, Vector2.ZERO, "COSTELLAZIONE", 104, white, accent, 0.5, 6.0, word * (1.0 - leave))
	_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Le linee fra una scheda e l'altra, quando sono entrate tutte e due.
	for k: int in range(1, n):
		if _shown[k] >= _techniques.size():
			continue
		var share: float = minf(enters[k - 1], enters[k])
		ElectricUi.link(_canvas, centers[k - 1], centers[k - 1].lerp(centers[k], share), ElectricUi.vivid(_techniques[_shown[k]].type.color), 5.0, 1.0 - leave)
	for k: int in n:
		var slot: int = _shown[k]
		if slot >= _techniques.size() or enters[k] <= 0.0:
			continue
		var technique: TechniqueData = _techniques[slot]
		var owner: MonsterData = _owners[slot]
		var tint: Color = ElectricUi.vivid(technique.type.color)
		var rect: Rect2 = Rect2(centers[k] - card_size * Vector2(0.5, 0.55), card_size)
		var alpha: float = 1.0 - leave
		ElectricUi.panel(_canvas, rect, tint, true, alpha)
		# Righe veloci dietro la scheda mentre entra.
		var speed: float = 1.0 - enters[k]
		for r: int in 6:
			var y: float = rect.position.y + 40.0 + fposmod(sin(k * 7.0 + r) * 43758.5, 1.0) * (rect.size.y - 80.0)
			var x: float = rect.end.x + 30.0 + fposmod(sin(r * 3.3 + k) * 43758.5, 1.0) * 80.0
			_canvas.draw_line(Vector2(x, y), Vector2(x + 140.0 + speed * 500.0, y), Color(tint.lightened(0.5), 0.6 * alpha), 2.0)
		var local: float = t - 0.08 - k * ELECTRIC_STAGGER
		var flash: float = clampf(1.0 - local / maxf(config.flash_seconds, 0.001), 0.0, 1.0)
		var tall: float = rect.size.y * 0.58
		var side: float = -1.0 if k % 2 == 0 else 1.0
		_draw_portrait(owner, _stage_of(slot), rect.position + Vector2(rect.size.x * 0.5, rect.size.y * 0.68), side, tint, alpha, tall / config.portrait_height, flash)
		var label: String = technique.display_name.to_upper()
		var size: int = ElectricUi.fit(ElectricUi.title_font(), label, 62, rect.size.x + 10.0, 1.0, 24)
		ElectricUi.say(_canvas, Vector2(rect.position.x + rect.size.x * 0.5 - 30.0, rect.end.y - 46.0), label, size, white, tint, 0.5, 1.0, alpha)
		var who: String = "%s  ·  %s" % [owner.name_at(_stage_of(slot)).to_upper(), technique.type.display_name.to_upper()]
		ElectricUi.write(_canvas, Vector2(rect.position.x + rect.size.x * 0.5 - 40.0, rect.end.y - 14.0), who, 19, Color(ElectricUi.ink_on(tint), alpha), 0.5, 3.0)
		ElectricUi.say(_canvas, rect.position + Vector2(44.0, 78.0), "%02d" % (k + 1), 72, ElectricUi.ink_on(tint), tint, 0.0, 1.0, alpha)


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


func _ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


func _ease_in(x: float) -> float:
	return x * x * x
