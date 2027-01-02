class_name ChoiceKey
extends HudPiece
## Un comando piccolo di una schermata di scelta (smalto, passo S4): il tasto in giallo e cosa fa, su una
## scheggia nera ("4 Rimescola", "Esc Indietro"). Si accende sotto il mouse. Il clic arriva anche se è spento:
## decide chi lo usa. Tempo reale.

signal pressed

const KEY: int = 48
const TEXT: int = 36
const TALL: float = 74.0
const PAD: float = 34.0

var enabled: bool = true
## Il comando che chiude la scelta sta su una lama di smalto di questi colori; null = la scheggia nera.
var plate: EnamelTones
var _key: String = ""
var _text: String = ""
var _hot: bool = false


func _init() -> void:
	super()
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func() -> void: _hot = true)
	mouse_exited.connect(func() -> void: _hot = false)


## Il tasto e cosa fa; la grandezza si adatta.
func setup(key: String, text: String, can_pick: bool = true) -> void:
	_key = key
	_text = text
	enabled = can_pick
	size = Vector2(PAD * 2.0 + Enamel.wide(key, KEY) + 16.0 + Enamel.wide(text, TEXT), TALL)


func shown() -> String:
	return "%s %s" % [_key, _text]


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()


func _signature() -> String:
	return "%s %s %s %s" % [_key, _text, enabled, _hot]


func _carve() -> void:
	if plate != null:
		if _hot and enabled:
			_sheet.flat(Enamel.blade(Vector2(-8.0, -6.0), size + Vector2(16.0, 12.0), 0.0, 32.0, 16.0), Enamel.CONFIG.paper)
		_sheet.plate(Enamel.blade(Vector2.ZERO, size, 0.0, 26.0, 12.0), plate if enabled else Enamel.dimmed(plate), 9.0, Vector2.ZERO, Vector2(size.x, 0.0), size.y - 6.0, EnamelSheet.FULL, 0.0, null, null, enabled)
		return
	if _hot and enabled:
		_sheet.flat(_shard(8.0), Enamel.CONFIG.paper)
	_sheet.flat(_shard(0.0), Enamel.CONFIG.ink)


func _shard(by: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-by, 12.0 - by), Vector2(size.x * 0.4, -by), Vector2(size.x + by, 4.0 - by), Vector2(size.x - 8.0 + by, size.y - 4.0 + by), Vector2(size.x * 0.3, size.y + by), Vector2(8.0 - by, size.y - 8.0 + by)])


func _write() -> void:
	var alpha: float = 1.0 if enabled else 0.45
	Enamel.write(_ink, Vector2(PAD, TALL * 0.5 + KEY * 0.32), _key, KEY, Color(Enamel.CONFIG.bright if plate == null else Enamel.CONFIG.paper, alpha))
	Enamel.write(_ink, Vector2(PAD + Enamel.wide(_key, KEY) + 16.0, TALL * 0.5 + TEXT * 0.34), _text, TEXT, Color(Enamel.CONFIG.paper, alpha))
