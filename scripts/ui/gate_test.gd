class_name GateTest
extends CanvasLayer
## Test del gate della fase 0: porta a schermo i nemici richiesti, li tiene
## lì rimpiazzando quelli sconfitti, misura gli fps per qualche secondo e
## dice se il gate è superato. Gira a tempo reale, come tutta l'interfaccia.

enum State { PREPARING, MEASURING, DONE }

@export var config: GateTestConfig
## L'orda a cui far nascere i nemici del test.
@export var horde: Horde

@onready var _label: Label = %GateText

var _state: State = State.PREPARING
var _alive: int = 0
var _on_screen: int = 0
var _wanted_alive: int = 0
var _settled_for: float = 0.0
var _refill_timer: float = 0.0
var _previous_vsync: DisplayServer.VSyncMode = DisplayServer.VSYNC_ENABLED

# Dati della misura.
var _elapsed: float = 0.0
var _frames: int = 0
var _second_time: float = 0.0
var _second_frames: int = 0
var _worst_second_fps: float = INF
var _min_on_screen: int = 0
var _max_on_screen: int = 0


func _ready() -> void:
	_wanted_alive = config.target_on_screen + config.reserve
	# Senza il blocco dello schermo gli fps mostrano il margine vero.
	_previous_vsync = DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)


func _exit_tree() -> void:
	DisplayServer.window_set_vsync_mode(_previous_vsync)


func _process(delta: float) -> void:
	match _state:
		State.PREPARING:
			_refill(delta)
			_prepare(delta)
		State.MEASURING:
			_refill(delta)
			_measure(delta)


## Da collegare al segnale enemy_count_changed dell'orda.
func on_enemy_count_changed(count: int) -> void:
	_alive = count


## Da collegare al segnale on_screen_count_changed dell'orda.
func on_screen_count_changed(count: int) -> void:
	_on_screen = count


# Tiene in campo abbastanza nemici, rimpiazzando quelli sconfitti.
func _refill(delta: float) -> void:
	_refill_timer -= delta
	if _refill_timer > 0.0:
		return
	_refill_timer = 0.5
	if _alive < _wanted_alive:
		horde.spawn(_wanted_alive - _alive)


func _prepare(delta: float) -> void:
	if _on_screen >= config.target_on_screen:
		_settled_for += delta
	else:
		_settled_for = 0.0
	_label.text = "TEST DEL GATE — preparazione: %d / %d nemici a schermo" % [_on_screen, config.target_on_screen]
	if _settled_for >= config.settle_seconds:
		_state = State.MEASURING
		_min_on_screen = _on_screen
		_max_on_screen = _on_screen


func _measure(delta: float) -> void:
	_elapsed += delta
	_frames += 1
	_second_time += delta
	_second_frames += 1
	if _second_time >= 1.0:
		_worst_second_fps = minf(_worst_second_fps, _second_frames / _second_time)
		_second_time = 0.0
		_second_frames = 0
	_min_on_screen = mini(_min_on_screen, _on_screen)
	_max_on_screen = maxi(_max_on_screen, _on_screen)
	_label.text = "TEST DEL GATE — misura: %d s di %d" % [int(_elapsed), int(config.measure_seconds)]
	if _elapsed >= config.measure_seconds:
		_finish()


func _finish() -> void:
	_state = State.DONE
	DisplayServer.window_set_vsync_mode(_previous_vsync)
	var average_fps: float = _frames / _elapsed
	var needed_fps: float = config.target_fps * (1.0 - config.fps_tolerance)
	var fps_ok: bool = average_fps >= needed_fps and _worst_second_fps >= needed_fps
	var crowd_ok: bool = _min_on_screen >= config.target_on_screen
	var verdict: String = "GATE SUPERATO" if fps_ok and crowd_ok else "GATE NON SUPERATO"
	if fps_ok and not crowd_ok:
		verdict = "MISURA DA RIPETERE: troppo pochi nemici a schermo"
	var report: String = "%s\nfps medi: %.0f   secondo peggiore: %.0f   (servono %.0f)\nnemici a schermo: da %d a %d   (ne servono %d)\nR: ripete il test" % [
		verdict, average_fps, _worst_second_fps, config.target_fps,
		_min_on_screen, _max_on_screen, config.target_on_screen,
	]
	_label.text = report
	_label.add_theme_color_override(&"font_color", Color(0.5, 1.0, 0.5) if fps_ok and crowd_ok else Color(1.0, 0.6, 0.3))
	# Anche nel pannello Output di Godot, così si può copiare.
	print("--- Test del gate ---\n", report.replace("\nR: ripete il test", ""))
