class_name TimeSystem
extends Node
## Sistema Tempo: possiede sim_speed (la velocità del tempo di gioco) e la
## barra del Focus. Gli altri sistemi ricevono sim_speed dal segnale e ci
## moltiplicano il loro delta.
## Engine.time_scale non si tocca mai: rallenterebbe anche l'interfaccia.
##
## Focus: tenendo premuto il tasto il tempo rallenta e la barra si consuma;
## rilasciandolo il tempo torna normale e la barra si ricarica piano.
## La barra si misura in secondi reali, non in secondi di gioco.

signal sim_speed_changed(sim_speed: float)
signal focus_changed(active: bool)
signal focus_amount_changed(amount: float, maximum: float)

@export var config: TimeConfig

var sim_speed: float = 1.0
var focus: float = 0.0
var focus_active: bool = false
# Quando la barra si svuota bisogna rilasciare il tasto prima di rientrare:
# così il Focus non si riaccende da solo a ogni briciola di ricarica.
var _must_release: bool = false


func _ready() -> void:
	focus = config.focus_start
	_set_sim_speed(config.normal_speed)
	focus_changed.emit(focus_active)
	focus_amount_changed.emit(focus, config.focus_max)


func _process(delta: float) -> void:
	var wanted: bool = Input.is_action_pressed(&"focus")
	if not wanted:
		_must_release = false
	var before: float = focus
	if focus_active:
		focus = maxf(focus - config.focus_drain_per_second * delta, 0.0)
		if focus <= 0.0:
			_must_release = true
		if not wanted or focus <= 0.0:
			_set_focus_active(false)
	else:
		focus = minf(focus + config.focus_regen_per_second * delta, config.focus_max)
		if wanted and not _must_release and focus > 0.0:
			_set_focus_active(true)
	if focus != before:
		focus_amount_changed.emit(focus, config.focus_max)


func _set_focus_active(active: bool) -> void:
	focus_active = active
	_set_sim_speed(config.focus_speed if active else config.normal_speed)
	focus_changed.emit(active)


func _set_sim_speed(value: float) -> void:
	sim_speed = value
	sim_speed_changed.emit(sim_speed)
