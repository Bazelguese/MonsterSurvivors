class_name ZonesDay
extends Node
## Il giorno che passa sulla brughiera (docs/PIANO_BRUGHIERA.md, pezzo D11): segue l'orologio
## della partita e dice a chi disegna che colori ha la luce adesso. Fra un'ora e l'altra il
## cambio è lento (hour_seconds). Solo aspetto: qui non cambia nessuna regola.
## Quando l'orologio si ferma (il gigante) si ferma anche la luce.

## I colori di adesso: già mescolati, se un'ora sta passando nell'altra.
signal light_changed(look: ZonesHourData)

@export var config: ZonesConfig

## Ogni quanti secondi di gioco si rifanno i colori mentre cambiano.
const STEP: float = 0.1

var _clock: float = 0.0
var _time: float = 0.0
var _ahead: float = 0.0  # debug: di quanto la luce corre avanti all'orologio
var _told: float = -1.0
var _shown: ZonesHourData
var _sim_speed: float = 1.0
var _moon: bool = false
var _moon_share: float = 0.0


func _process(delta: float) -> void:
	# L'orologio arriva una volta al secondo: in mezzo si va avanti da soli, senza superarlo.
	var now: float = _clock + _ahead
	_time = clampf(_time + delta * _sim_speed, now, now + 1.0)
	var share: float = move_toward(_moon_share, 1.0 if _moon else 0.0, delta / config.moon_seconds)
	if _shown == null or share != _moon_share or absf(_time - _told) >= STEP:
		_moon_share = share
		_told = _time
		var look: ZonesHourData = look_at(_time).toward(config.moon_look, share)
		if look != _shown:
			_shown = look
			light_changed.emit(look)


# Debug (Maiusc+F10): comincia subito l'ora dopo; dopo l'ultima si torna alla luce giusta.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_event") and (event as InputEventKey).shift_pressed:
		get_viewport().set_input_as_handled()
		var next: int = hour_at(_time) + 1
		_ahead = config.hours[next].from - _clock if next < config.hours.size() else 0.0


## Che ora è a quel secondo (il posto in config.hours).
func hour_at(time: float) -> int:
	var found: int = 0
	for k: int in config.hours.size():
		if time >= config.hours[k].from:
			found = k
	return found


## I colori a quel secondo della partita.
func look_at(time: float) -> ZonesHourData:
	var hour: int = hour_at(time)
	if hour == 0:
		return config.hours[0]
	return config.hours[hour - 1].toward(config.hours[hour], smoothstep(0.0, 1.0, (time - config.hours[hour].from) / config.hour_seconds))


func shown() -> ZonesHourData:
	return _shown


## Da collegare al segnale run_clock_changed di RunSystem.
func on_run_clock_changed(elapsed: float, _duration: float) -> void:
	_clock = elapsed


## Da collegare al segnale moon_changed di ZonesEvents.
func on_moon_changed(active: bool) -> void:
	_moon = active


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed
