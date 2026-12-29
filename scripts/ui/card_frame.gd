class_name CardFrame
extends Control
## La cornice delle carte del level-up girate dove si gioca (CardScene): due bande nere storte, il livello in
## alto a sinistra, in basso chi riceve la carta guardata, e il lampo del suo colore quando la si prende.
## Disegna soltanto; tempo reale. Le scritte si chiedono a words() (testo, riquadro, grandezza), per le prove.

const BAND: float = 92.0
const BLACK: Color = Color(0.02, 0.018, 0.03)
const LEVEL_AT: Vector2 = Vector2(54.0, 74.0)
const LEVEL_SIZE: int = 84
const NAME_AT: Vector2 = Vector2(54.0, 1006.0)
const NAME_SIZE: int = 104
const INFO_AT: Vector2 = Vector2(60.0, 1052.0)
const INFO_SIZE: int = 32
## Il nome non arriva sotto le lastre.
const NAME_WIDE: float = 800.0
const IN_SECONDS: float = 0.45
const OUT_SECONDS: float = 0.25
const SWAP_SECONDS: float = 0.25
const SLIDE: float = 60.0
const FLASH: float = 0.22

var _shown: bool = false
var _in: float = 0.0
var _swap: float = 1.0
var _level: String = ""
var _name: String = ""
var _info: String = ""
var _tones: EnamelTones
var _flash: float = 0.0


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func show_frame(on: bool) -> void:
	_shown = on
	if on:
		visible = true


func set_level(text: String) -> void:
	_level = text


## Chi riceve la carta guardata, e i suoi colori.
func show_who(who: String, info: String, tones: EnamelTones) -> void:
	_name = who
	_info = info
	_tones = tones
	_swap = 0.0


func on_flashed(amount: float) -> void:
	_flash = amount
	queue_redraw()


## [testo, riquadro, grandezza] di ogni scritta.
func words() -> Array[Array]:
	return [_word(_level, LEVEL_AT, LEVEL_SIZE), _word(_name, NAME_AT, _name_size()), _word(_info, INFO_AT, INFO_SIZE)]


func _word(text: String, at: Vector2, tall: int) -> Array:
	return [text, Rect2(at - Vector2(0.0, tall * 0.7), Vector2(Enamel.wide(text, tall), tall * 0.9)), tall]


func _name_size() -> int:
	return mini(NAME_SIZE, floori(NAME_SIZE * NAME_WIDE / maxf(Enamel.wide(_name, NAME_SIZE), 1.0)))


func _process(delta: float) -> void:
	if not visible:
		return
	_in = move_toward(_in, 1.0 if _shown else 0.0, delta / (IN_SECONDS if _shown else OUT_SECONDS))
	_swap = minf(_swap + delta / SWAP_SECONDS, 1.0)
	visible = _shown or _in > 0.0 or _flash > 0.0
	queue_redraw()


func _draw() -> void:
	var wide: float = size.x
	var tall: float = size.y
	var band: float = BAND * (1.0 - pow(1.0 - _in, 3.0))
	if band > 0.0:
		draw_colored_polygon(PackedVector2Array([Vector2(-10.0, -10.0), Vector2(wide + 10.0, -10.0), Vector2(wide + 10.0, band + 8.0), Vector2(wide * 0.526, band - 10.0), Vector2(-10.0, band + 2.0)]), BLACK)
		draw_colored_polygon(PackedVector2Array([Vector2(-10.0, tall + 10.0), Vector2(wide + 10.0, tall + 10.0), Vector2(wide + 10.0, tall - band * 0.95), Vector2(wide * 0.448, tall - band * 1.12), Vector2(-10.0, tall - band)]), BLACK)
	if _flash > 0.0 and _tones != null:
		draw_rect(Rect2(Vector2.ZERO, size), Color(_tones.tones[3], FLASH * _flash))
	var ink: float = 1.0 - pow(1.0 - clampf(_in * 1.6 - 0.6, 0.0, 1.0), 3.0)
	if ink <= 0.0:
		return
	Enamel.write(self, LEVEL_AT, _level, LEVEL_SIZE, Color(Enamel.CONFIG.paper, ink))
	var here: float = 1.0 - pow(1.0 - _swap, 3.0)
	var back: Vector2 = Vector2(SLIDE * (1.0 - here), 0.0)
	Enamel.write(self, NAME_AT - back, _name, _name_size(), Color(Enamel.CONFIG.paper, ink * here))
	Enamel.write(self, INFO_AT - back, _info, INFO_SIZE, Color(Enamel.CONFIG.charge.tones[3], ink * here))
	draw_set_transform(Vector2.ZERO)
