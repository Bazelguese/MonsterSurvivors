class_name TimeSystem
extends Node
## Sistema Tempo: possiede sim_speed, la velocità del tempo di gioco.
## Gli altri sistemi la ricevono dal segnale e ci moltiplicano il loro delta.
## Engine.time_scale non si tocca mai: rallenterebbe anche l'interfaccia.

signal sim_speed_changed(sim_speed: float)

@export var config: TimeConfig

var sim_speed: float = 1.0
var _slowed: bool = false


func _ready() -> void:
	_set_sim_speed(config.normal_speed)


func _unhandled_input(event: InputEvent) -> void:
	# Tasto di debug della fase 0: sarà sostituito dal Focus vero.
	if event.is_action_pressed(&"debug_toggle_slow"):
		_slowed = not _slowed
		_set_sim_speed(config.focus_speed if _slowed else config.normal_speed)


func _set_sim_speed(value: float) -> void:
	sim_speed = value
	sim_speed_changed.emit(sim_speed)
