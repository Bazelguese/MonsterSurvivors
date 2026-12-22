class_name CameraLook
extends Node
## Il mouse che gira la telecamera (passo C1 di docs/PIANO_RILIEVO.md). Mentre
## si gioca il cursore è nascosto e ogni movimento gira la camera; quando c'è
## da scegliere (Focus, carte, patto, squadra...) il cursore torna.
## - T (camera_style): cambia maniera, mouse sempre o solo col tasto destro;
## - Esc (camera_release): libera il cursore; un clic lo riprende.

## Il mouse si è mosso di tanti pixel mentre girava la camera.
signal looked(pixels: Vector2)
## La maniera attuale: true = la camera gira solo col tasto destro premuto.
signal style_changed(hold: bool)

@export var config: FreeCameraConfig

var _hold: bool = false
var _held: bool = false  # tasto destro premuto
var _released: bool = false  # cursore liberato con Esc
var _choosing: bool = true  # finché il Tempo non dice che si gioca
var _looking: bool = false


func _ready() -> void:
	_hold = config.hold_to_turn


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _looking:
			looked.emit((event as InputEventMouseMotion).relative)
	elif event is InputEventMouseButton:
		var click: InputEventMouseButton = event
		if click.button_index == MOUSE_BUTTON_RIGHT:
			_held = click.pressed
		elif click.pressed:
			_released = false
		_refresh()
	elif not _choosing and event.is_action_pressed(&"camera_style"):
		_hold = not _hold
		_released = false
		style_changed.emit(_hold)
		_refresh()
	elif not _choosing and event.is_action_pressed(&"camera_release"):
		_released = true
		_refresh()


## Da collegare al segnale choosing_changed del sistema Tempo.
func on_choosing_changed(active: bool) -> void:
	_choosing = active
	_refresh()


## Se adesso il mouse gira la camera (e il cursore è nascosto).
func is_looking() -> bool:
	return _looking


func _refresh() -> void:
	_looking = not _choosing and (_held if _hold else not _released)
	var wanted: Input.MouseMode = Input.MOUSE_MODE_CAPTURED if _looking else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != wanted:
		Input.mouse_mode = wanted
