class_name CameraLook
extends Node
## Il mouse che gira la telecamera (passo C1 di docs/PIANO_RILIEVO.md). Mentre
## si gioca il cursore è nascosto e ogni movimento gira la camera; quando c'è
## da scegliere (Focus, carte, patto, squadra...) il cursore torna.
## - T (camera_style): cambia maniera, mouse sempre o solo col tasto destro;
## - Esc apre la pausa (PauseMenu), che lo libera.

## Il mouse si è mosso di tanti pixel mentre girava la camera.
signal looked(pixels: Vector2)
## La maniera attuale: true = la camera gira solo col tasto destro premuto.
signal style_changed(hold: bool)

@export var config: FreeCameraConfig

var _hold: bool = false
var _held: bool = false  # tasto destro premuto
var _pace: float = 1.0  # quanto gira in fretta (Opzioni)
var _choosing: bool = true  # finché il Tempo non dice che si gioca
var _looking: bool = false
# Si guarda una scena: niente mouse e niente cursore.
var _staged: bool = false


func _ready() -> void:
	_hold = config.hold_to_turn


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _looking:
			looked.emit((event as InputEventMouseMotion).relative * _pace)
	elif event is InputEventMouseButton:
		var click: InputEventMouseButton = event
		if click.button_index == MOUSE_BUTTON_RIGHT:
			_held = click.pressed
			_refresh()
	elif not _choosing and event.is_action_pressed(&"camera_style"):
		_hold = not _hold
		style_changed.emit(_hold)
		_refresh()


## Da collegare al segnale choosing_changed del sistema Tempo.
func on_choosing_changed(active: bool) -> void:
	_choosing = active
	# Lasciato o premuto mentre c'era una schermata, che si tiene i clic.
	_held = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	_refresh()


## Da collegare al segnale staged_changed dell'ingresso nella tana.
func on_staged_changed(active: bool) -> void:
	_staged = active
	_refresh()


## Da collegare ai segnali look_speed_changed e look_hold_changed delle Opzioni.
func on_look_speed_changed(factor: float) -> void:
	_pace = factor


func on_look_hold_changed(hold: bool) -> void:
	_hold = hold
	_refresh()


## Se adesso il mouse gira la camera (e il cursore è nascosto).
func is_looking() -> bool:
	return _looking


func _refresh() -> void:
	_looking = not _choosing and not _staged and (_held or not _hold)
	var wanted: Input.MouseMode = Input.MOUSE_MODE_CAPTURED if _looking or _staged else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != wanted:
		Input.mouse_mode = wanted
