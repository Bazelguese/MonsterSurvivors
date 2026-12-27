class_name DuelAnnounce
extends CanvasLayer
## Il passaggio dalla partita al duello (docs/PIANO_REGIA_DUELLO.md, sezione 3):
## lo schermo va al nero, e il duello riparte dal nero sugli occhi del boss
## (DuelCut). Il nome del boss lo dice la sua entrata, una volta sola.

const VEIL: Color = Color(0.0, 0.0, 0.0)

var _canvas: ColorRect
var _seconds: float = 0.0
var _age: float = -1.0


func _ready() -> void:
	layer = 110
	_canvas = ColorRect.new()
	_canvas.color = Color(VEIL, 0.0)
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)


func _process(delta: float) -> void:
	if _age < 0.0:
		return
	_age += delta
	_canvas.color = Color(VEIL, veil_alpha(_age / _seconds))


## Da collegare al segnale duel_announced del passaggio al duello.
func on_duel_announced(seconds: float) -> void:
	# Si passa subito, dall'ultimo fotogramma: niente nero.
	if seconds < DuelGate.AT_ONCE:
		return
	_seconds = maxf(seconds, 0.01)
	_age = 0.0


## Quanto è nero lo schermo a questa quota della dissolvenza (da 0 a 1): è
## tutto nero un po' prima della fine.
static func veil_alpha(share: float) -> float:
	return smoothstep(0.0, 1.0, clampf(share / 0.85, 0.0, 1.0))
