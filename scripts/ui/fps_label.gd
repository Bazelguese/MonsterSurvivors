class_name FpsLabel
extends Label
## I fotogrammi al secondo in un angolo: nascosti all'avvio, F1 li mostra e li
## nasconde (come il pannello di debug della partita). Scrive la media degli
## ultimi due secondi e il momento peggiore: se la media è 60 ma il peggiore è
## 20, il gioco va a scatti anche se la media è buona.

const WINDOW_SECONDS: float = 2.0

var _seconds: float = 0.0
var _frames: int = 0
var _slowest: float = 0.0


func _ready() -> void:
	visible = false
	text = "fps: conto..."


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_toggle_overlay"):
		visible = not visible
		_seconds = 0.0
		_frames = 0
		_slowest = 0.0
		text = "fps: conto..."


func _process(delta: float) -> void:
	if not visible or delta <= 0.0:
		return
	_seconds += delta
	_frames += 1
	_slowest = maxf(_slowest, delta)
	if _seconds >= WINDOW_SECONDS:
		text = "fps %d   (nel momento peggiore %d)" % [roundi(_frames / _seconds), roundi(1.0 / _slowest)]
		_seconds = 0.0
		_frames = 0
		_slowest = 0.0
