class_name RunSystem
extends Node
## Sistema Run: l'orologio della run, le ondate, la fine (sconfitta o tempo
## scaduto) e il tasto R per ricominciare.
## Senza un file di ondate (wave) fa solo il tasto R: serve alle scene di prova.
## L'orologio segue il tempo di gioco, quindi a Focus aperto rallenta.

## Chiede all'orda di far nascere dei nemici.
signal spawn_requested(amount: int)
## L'orologio è avanzato (secondi di gioco passati e durata totale).
signal run_clock_changed(elapsed: float, duration: float)
## La run è finita. survived = true: tempo scaduto; false: domatore KO.
signal run_ended(survived: bool, elapsed: float)

## Le ondate di questa run. Vuoto = nessuna run, solo il tasto R.
@export var wave: WaveData
## Se aspettare la schermata di scelta della squadra prima di far partire
## l'orologio e le ondate.
@export var wait_for_squad: bool = false

var _sim_speed: float = 1.0
var _elapsed: float = 0.0
var _over: bool = false
var _alive: int = 0
var _spawn_budget: float = 0.0
var _last_whole_second: int = -1
var _started: bool = false


func _ready() -> void:
	_started = not wait_for_squad


func _process(delta: float) -> void:
	if wave == null or _over or not _started:
		return
	var sim_delta: float = delta * _sim_speed
	_elapsed = minf(_elapsed + sim_delta, wave.duration_seconds)
	if int(_elapsed) != _last_whole_second:
		_last_whole_second = int(_elapsed)
		run_clock_changed.emit(_elapsed, wave.duration_seconds)
	_spawn(sim_delta)
	if _elapsed >= wave.duration_seconds:
		_end(true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"restart_run"):
		get_tree().reload_current_scene()


## Da collegare al segnale squad_chosen della schermata di scelta: la run parte.
func on_squad_chosen(_monsters: Array[MonsterData]) -> void:
	_started = true


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale enemy_count_changed dell'orda.
func on_enemy_count_changed(count: int) -> void:
	_alive = count


## Da collegare al segnale died del domatore.
func on_tamer_died() -> void:
	if wave != null:
		_end(false)


# I nemici nascono di continuo: pochi all'inizio, sempre di più verso la fine.
func _spawn(sim_delta: float) -> void:
	var progress: float = _elapsed / wave.duration_seconds
	var rate: float = lerpf(wave.spawn_per_second_start, wave.spawn_per_second_end, progress)
	_spawn_budget += rate * sim_delta
	var amount: int = int(_spawn_budget)
	if amount <= 0:
		return
	_spawn_budget -= amount
	amount = mini(amount, wave.max_alive - _alive)
	if amount > 0:
		_alive += amount
		spawn_requested.emit(amount)


func _end(survived: bool) -> void:
	if _over:
		return
	_over = true
	run_clock_changed.emit(_elapsed, wave.duration_seconds)
	run_ended.emit(survived, _elapsed)
