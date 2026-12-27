class_name CameraHint
extends CanvasLayer
## La scritta che spiega come si gira la telecamera: qualche secondo quando si
## comincia a giocare e ogni volta che si cambia maniera, poi sparisce.

const TEXTS: Dictionary = {
	false: "Muovi il mouse per girare la telecamera   T: solo col tasto destro   Esc: pausa",
	true: "Tieni premuto il tasto destro per girare la telecamera   T: muovi il mouse e basta   Esc: pausa",
}
const TEXT_SIZE: int = 28
## In basso, sopra il tasto e le caselle dei mostri: in alto c'è quello che succede.
const UP: float = 444.0
const LAYER: int = 50  # come l'HUD: sopra il filtro, che altrimenti la sfoca

@export var config: FreeCameraConfig

var _label: Label
var _left: float = 0.0
var _seen: bool = false
var _hold: bool = false


func _ready() -> void:
	layer = LAYER
	_hold = config.hold_to_turn
	add_to_group(HudCurtain.IN_FOCUS)
	add_to_group(HudCurtain.IN_BURST)
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_label.offset_top = -UP
	_label.offset_bottom = -UP + 40.0
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_override(&"font", Enamel.CONFIG.font)
	_label.add_theme_font_size_override(&"font_size", TEXT_SIZE)
	_label.add_theme_color_override(&"font_color", Enamel.CONFIG.paper)
	_label.add_theme_color_override(&"font_shadow_color", Enamel.CONFIG.shadow)
	_label.add_theme_constant_override(&"shadow_offset_x", 3)
	_label.add_theme_constant_override(&"shadow_offset_y", 3)
	_label.visible = false
	add_child(_label)


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	_label.modulate.a = clampf(_left, 0.0, 1.0)
	# La scheda dei mostri (Tab) arriva fin qui: finché si guarda, la scritta le lascia il posto.
	_label.visible = _left > 0.0 and not (InputMap.has_action(Hud.DETAILS_ACTION) and Input.is_action_pressed(Hud.DETAILS_ACTION))


## Da collegare al segnale look_hold_changed delle Opzioni: la maniera scelta. Non fa comparire
## la scritta, ma se si legge già (arriva dopo, quando si riparte con R) la corregge.
func on_look_hold_changed(hold: bool) -> void:
	_hold = hold
	_label.text = TEXTS[hold]


## Da collegare al segnale style_changed di CameraLook.
func on_style_changed(hold: bool) -> void:
	_label.text = TEXTS[hold]
	_left = config.hint_seconds


## Da collegare al segnale choosing_changed del sistema Tempo: la prima volta
## che si gioca la scritta compare; se si apre qualcosa sparisce.
func on_choosing_changed(active: bool) -> void:
	if not is_node_ready():
		return  # il Tempo parla già mentre la scena si apre: non c'è niente da mostrare
	if active:
		_left = 0.0
		_label.visible = false
	elif not _seen:
		_seen = true
		on_style_changed(_hold)
