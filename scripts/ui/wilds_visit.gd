class_name WildsVisit
extends Node3D
## La prova T1 della Terra intatta (docs/superpowers/specs/2026-12-28-terra-intatta-design.md): Costa dei fiori e
## Bosco vecchio di giorno, senza nemici, da attraversare in sella. Si apre dalla prima schermata col tasto J ed
## Esc torna. Qui stanno solo la partenza (chi viene, dove si è), i nomi delle regioni e i tasti: domatore,
## squadra, telecamera e sella sono quelli della partita. F1 mostra gli fps.

## Quanto si è nel bosco (0-1), per l'aria e il vento.
signal air_changed(woods: float)
signal squad_ready(monsters: Array[MonsterData])
## Si è entrati in una regione (indice in region_names).
signal region_entered(region: int)
signal level_wanted(sound: SoundData, level: float)

enum Region { COAST, WOODS }

const LANDS: Texture2D = preload("res://art/wilds/lands.png")
const TEAM: int = 3
## Da quanto dentro una regione se ne legge il nome.
const INSIDE: float = 0.6
const GOLD: Color = Color(1.0, 0.82, 0.29)

## Chi si è scelto prima di aprirla (vuoti = i primi del roster e lo Stratega di sempre).
static var team: Array[MonsterData] = []
static var tamer_class: ClassData
static var tamer_look: TamerLook

@export var config: WildsConfig
@export var data: WildsLandData
@export var shape: MapShape
@export var roster: RosterData
@export var name_tones: Array[TypeData] = []
@export_file("*.tscn") var exit_scene: String = "res://scenes/moor.tscn"

@onready var _tamer: Tamer = $Tamer
@onready var _look: CameraLook = $CameraLook
@onready var _camera: CameraRig = $CameraRig
@onready var _paper: Control = %Paper

var _lands: Image
var _word: EnamelWord
var _region: int = -1
var _woods: float = 0.0
var _name_left: float = 0.0
var _hint_left: float = 0.0
var _mounted: bool = false
var _looking_out: bool = false


func _enter_tree() -> void:
	# I tronchi fermano chi cammina: si aggiungono una volta sola alla forma sfornata.
	if not shape.has_meta(&"trunks"):
		shape.obstacles = shape.obstacles + data.trunks(shape.field.grow(4.0), config.trunk_radius)
		shape.set_meta(&"trunks", true)


func _ready() -> void:
	_lands = LANDS.get_image()
	_camera.far = config.farthest
	_word = EnamelWord.new()
	_paper.add_child(_word)
	_paper.draw.connect(_write)
	_hint_left = config.hint_seconds
	_start.call_deferred()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _start() -> void:
	if tamer_class != null:
		_tamer.on_look_chosen(tamer_look if tamer_look != null else TamerLook.new())
		_tamer.on_class_chosen(tamer_class)
	var chosen: Array[MonsterData] = team.slice(0, TEAM)
	for monster: MonsterData in roster.monsters:
		if chosen.size() < TEAM and not chosen.has(monster):
			chosen.append(monster)
	squad_ready.emit(chosen)
	_look.on_choosing_changed(false)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause_menu"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file(exit_scene)


func _process(delta: float) -> void:
	_name_left = maxf(_name_left - delta, 0.0)
	_hint_left = maxf(_hint_left - delta, 0.0)
	var here: Color = _land_at(Vector2(_tamer.global_position.x, _tamer.global_position.z))
	var region: int = Region.WOODS if here.r > INSIDE else (Region.COAST if here.g > INSIDE else _region)
	if region != _region:
		_region = region
		_name_left = config.name_seconds
		region_entered.emit(region)
	_woods = move_toward(_woods, float(_region == Region.WOODS), delta / config.air_seconds)
	air_changed.emit(smoothstep(0.0, 1.0, _woods))
	level_wanted.emit(config.wind, lerpf(config.wind_open, config.wind_woods, _woods))
	_say_name()
	_paper.queue_redraw()


## In che regione si è adesso (Region), e quanto è verde l'aria (per le prove).
func region() -> int:
	return _region


func woods() -> float:
	return _woods


## Le righe che si leggono adesso (per le prove).
func told() -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	if _name_left > 0.0 and _region >= 0:
		lines.append(config.region_names[_region])
	if not _looking_out:
		if not _mounted:
			lines.append("1, 2, 3  sali in sella")
		if _hint_left > 0.0:
			lines.append("WASD  cammina     mouse  guarda attorno     F1  fps     Esc  torna")
	return lines


func on_mounted_changed(monster: int) -> void:
	_mounted = monster >= 0


func on_lookout_opened(open: bool) -> void:
	_looking_out = open


func _land_at(p: Vector2) -> Color:
	var at: Vector2 = (p - shape.rect.position) / shape.rect.size * Vector2(_lands.get_size() - Vector2i.ONE)
	return _lands.get_pixelv(Vector2i(at.round()).clamp(Vector2i.ZERO, _lands.get_size() - Vector2i.ONE))


# Il nome della regione, grande, quando ci si entra.
func _say_name() -> void:
	_word.visible = _name_left > 0.0 and _region >= 0
	if not _word.visible:
		return
	var gone: float = config.name_seconds - _name_left
	_word.modulate.a = smoothstep(0.0, 0.5, gone) * smoothstep(0.0, 0.9, _name_left)
	var size_px: int = 96
	var text: String = config.region_names[_region]
	var room: Vector2 = _paper.size
	_word.say(text, Vector2((room.x - Enamel.wide(text, size_px)) * 0.5, room.y * 0.24), size_px, Enamel.element(name_tones[_region]), -0.03)


func _write() -> void:
	var at: Vector2 = Vector2(48.0, _paper.size.y - 44.0)
	var lines: PackedStringArray = told()
	for k: int in range(lines.size() - 1, -1, -1):
		if _region >= 0 and lines[k] == config.region_names[_region]:
			continue
		Enamel.write(_paper, at, lines[k], 28, GOLD if lines[k].begins_with("1") else Color.WHITE)
		at.y -= 40.0
