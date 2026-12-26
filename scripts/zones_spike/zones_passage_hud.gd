class_name ZonesPassageHud
extends CanvasLayer
## Le scritte dei passaggi "Vai tu!": il tasto E con chi va, o perché non va nessuno, e fra
## quanto torna chi è via. Simbolo, nome e premio li scrive ZonesErrandHud. Solo disegno.

@export var config: ZonesConfig

const LAYER: int = 52
## Quanto sopra il bordo in basso sta il tasto: sotto al domatore, sopra la striscia dei mostri.
const PROMPT_UP: float = 300.0
const BACK_AT: Vector2 = Vector2(46.0, 374.0)

var _sheet: Control
var _errand: ZonesErrandData
var _prompt: String = ""
var _can: bool = false
var _called: String = ""
var _left: float = 0.0
var _hidden: Dictionary[StringName, bool] = {}


func _ready() -> void:
	layer = LAYER
	add_to_group(HudCurtain.IN_FOCUS)
	add_to_group(HudCurtain.IN_BURST)
	_sheet = Control.new()
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.draw.connect(_draw_sheet)
	add_child(_sheet)


func _process(_delta: float) -> void:
	_sheet.queue_redraw()


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn


func on_prompt_changed(errand: int, text: String, can: bool) -> void:
	_errand = config.errands[errand] if errand >= 0 else null
	_prompt = text
	_can = can


func on_trip_left(called: String, seconds: float) -> void:
	_called = called
	_left = seconds


func on_choosing_changed(active: bool) -> void:
	_hidden[&"choosing"] = active


func on_focus_changed(active: bool) -> void:
	_hidden[&"focus"] = active


func on_map_toggled(is_open: bool) -> void:
	_hidden[&"map"] = is_open


## Da ZonesEvents: nella grande carica in alto c'è il numero.
func on_charge_changed(active: bool) -> void:
	_hidden[&"charge"] = active


## Per le prove.
func prompt_line() -> String:
	return _prompt


func more_line() -> String:
	return "" if _prompt.is_empty() else _more()


func back_line() -> String:
	return "%s torna fra %d s" % [_called, ceili(_left)] if _left > 0.0 else ""


func _draw_sheet() -> void:
	if _hidden.values().has(true):
		return
	if _left > 0.0:
		_sheet.draw_circle(BACK_AT, 13.0, Color(0.0, 0.0, 0.0, 0.7))
		_sheet.draw_arc(BACK_AT, 11.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(_left / config.passage_seconds, 0.0, 1.0), 24, ZonesErrandHud.FULL, 5.0, true)
		ZonesHud.small(_sheet, BACK_AT + Vector2(26.0, 9.0), back_line(), 25, ElectricUi.style().white, 0.0)
	if _prompt.is_empty():
		return
	var spot: Vector2 = Vector2(_sheet.size.x * 0.5, _sheet.size.y - PROMPT_UP)
	if _can:
		var half: float = ElectricUi.text_width(ElectricUi.small_font(), _prompt, 32, 0.6) * 0.5
		ElectricUi.key(_sheet, spot + Vector2(-half - 32.0, -11.0), "E", ZonesErrandHud.FULL, 40.0)
	ZonesHud.small(_sheet, spot, _prompt, 32, ElectricUi.style().white if _can else ZonesErrandHud.REFUSED)
	ZonesHud.small(_sheet, spot + Vector2(0.0, 34.0), _more(), 24, _errand.shade().lightened(0.5))


# Sotto: cosa c'è dentro; se non può andare nessuno, chi servirebbe.
func _more() -> String:
	return "%s: %s" % [_errand.title(), _errand.gift().to_lower()] if _can else _errand.passage.who
