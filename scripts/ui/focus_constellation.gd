class_name FocusConstellation
extends CanvasLayer
## La costellazione sul campo (veste Elettrico, passo E5, 2026-12-19): ogni
## tecnica messa in coda nel Focus lascia una stella numerata nel punto mirato
## e una linea colorata la lega alla stella prima, così la sequenza si vede sul
## terreno. Una tecnica tolta dalla coda o lanciata toglie la sua stella. Nella
## raffica (passo E7) una cometa percorre le linee. Gira a tempo reale. Solo
## disegno; disegna con ElectricUi.

## Quanto in alto sopra il terreno stanno le stelle (unità del mondo).
const STAR_HEIGHT: float = 0.4
## Grandezza delle stelle, del numero e spessore delle linee (pixel).
const STAR_RADIUS: float = 6.0
const NUMBER_SIZE: int = 30
const LINE_WIDTH: float = 3.0
## Quanto ci mette una linea a tirarsi verso la stella nuova, e il lampo
## (un anello che si allarga) quando la stella arriva (secondi).
const LINE_SECONDS: float = 0.5
const FLASH_SECONDS: float = 0.4

@onready var _canvas: Control = %Canvas

var _techniques: Array[TechniqueData] = []
# Le stelle, nell'ordine della coda: slot della tecnica, punto (mondo), colore, età.
var _stars: Array[Dictionary] = []


func _ready() -> void:
	_canvas.draw.connect(_draw)


func _process(delta: float) -> void:
	for star: Dictionary in _stars:
		star.age += delta
	_canvas.queue_redraw()


## Da collegare ai segnali techniques_ready e techniques_changed della squadra.
func on_techniques_ready(techniques: Array[TechniqueData], _owners: Array[MonsterData], _owner_slots: PackedInt32Array) -> void:
	_techniques = techniques


## Da collegare al segnale technique_confirmed della mira: una stella nuova nel
## punto mirato (per linee e coni la loro fine, per i cerchi il centro).
func on_technique_confirmed(slot: int, a: Vector2, b: Vector2) -> void:
	if slot < 0 or slot >= _techniques.size():
		return
	var technique: TechniqueData = _techniques[slot]
	var at: Vector2 = b if technique.shape == TechniqueData.Shape.LINE or technique.shape == TechniqueData.Shape.CONE else a
	for star: Dictionary in _stars:
		if star.slot == slot:
			_stars.erase(star)
			break
	_stars.append({"slot": slot, "at": at, "color": ElectricUi.vivid(technique.type.color), "age": 0.0})


## Da collegare al segnale technique_queue_changed della squadra: restano solo
## le stelle delle tecniche ancora in coda, nell'ordine della coda.
func on_technique_queue_changed(slots: PackedInt32Array) -> void:
	var kept: Array[Dictionary] = []
	for slot: int in slots:
		for star: Dictionary in _stars:
			if star.slot == slot:
				kept.append(star)
				break
	_stars = kept


## Per le prove: gli slot delle stelle, nell'ordine.
func shown() -> PackedInt32Array:
	var slots: PackedInt32Array = PackedInt32Array()
	for star: Dictionary in _stars:
		slots.append(star.slot)
	return slots


func _draw() -> void:
	if _stars.is_empty():
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var points: Array[Vector2] = []
	for star: Dictionary in _stars:
		var world: Vector3 = Vector3(star.at.x, STAR_HEIGHT, star.at.y)
		points.append(Vector2(-10000.0, -10000.0) if camera.is_position_behind(world) else camera.unproject_position(world))
	for k: int in range(1, points.size()):
		var share: float = 1.0 - pow(1.0 - clampf(_stars[k].age / LINE_SECONDS, 0.0, 1.0), 3.0)
		ElectricUi.link(_canvas, points[k - 1], points[k - 1].lerp(points[k], share), _stars[k].color, LINE_WIDTH, 0.95)
	var white: Color = ElectricUi.style().white
	for k: int in points.size():
		var star: Dictionary = _stars[k]
		var flash: float = 1.0 - clampf(star.age / FLASH_SECONDS, 0.0, 1.0)
		if flash > 0.0:
			_canvas.draw_arc(points[k], 16.0 + 80.0 * (1.0 - flash), 0.0, TAU, 32, Color(star.color, flash), 4.0, true)
		ElectricUi.star(_canvas, points[k], STAR_RADIUS + 5.0 * flash, star.color)
		ElectricUi.say(_canvas, points[k] + Vector2(18.0, -14.0), "%02d" % (k + 1), NUMBER_SIZE, white, star.color, 0.0, 1.0)
