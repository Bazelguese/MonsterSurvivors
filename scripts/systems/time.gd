class_name TimeSystem
extends Node
## Sistema Tempo: possiede sim_speed (la velocità del tempo di gioco) e la
## barra del Focus. Gli altri sistemi ricevono sim_speed dal segnale e ci
## moltiplicano il loro delta.
## Engine.time_scale non si tocca mai: rallenterebbe anche l'interfaccia.
##
## Focus (deciso da Davide il 2026-12-01, al posto del tasto tenuto premuto):
## il tasto Focus lo apre e lo richiude. Finché è aperto il tempo rallenta.
## Aprire e chiudere è gratis: la barra si consuma solo quando si conferma
## una tecnica. La barra si ricarica da sola con il tempo di gioco.

signal sim_speed_changed(sim_speed: float)
signal focus_changed(active: bool)
signal focus_amount_changed(amount: float, maximum: float)

@export var config: TimeConfig
## Se partire fermi, in attesa della schermata di scelta della squadra.
@export var wait_for_start: bool = false

var sim_speed: float = 1.0
var focus: float = 0.0
var focus_active: bool = false
var _run_over: bool = false
var _waiting: bool = false
# Fermo per la scelta di una carta di level-up.
var _paused: bool = false
# Fermo per la scelta della passiva di un'evoluzione.
var _evolving: bool = false


func _ready() -> void:
	# Una copia per questa run: le carte di level-up la cambiano senza toccare il file.
	config = config.duplicate() as TimeConfig
	focus = config.focus_start
	# In attesa della scelta della squadra il gioco è fermo.
	_waiting = wait_for_start
	_refresh_speed()
	focus_changed.emit(focus_active)
	focus_amount_changed.emit(focus, config.focus_max)


func _process(delta: float) -> void:
	# Ricarica in secondi di gioco: a Focus aperto sale più piano, così
	# restare al rallentatore non riempie la barra.
	var before: float = focus
	focus = minf(focus + config.focus_regen_per_second * delta * sim_speed, config.focus_max)
	if focus != before:
		focus_amount_changed.emit(focus, config.focus_max)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"focus") and not _run_over and not _waiting and not _paused and not _evolving:
		_set_focus_active(not focus_active)


## Da collegare al segnale squad_chosen della schermata di scelta: il tempo parte.
func on_squad_chosen(_monsters: Array[MonsterData]) -> void:
	if not _waiting:
		return
	_waiting = false
	_refresh_speed()


## Da collegare al segnale level_up_changed della progressione: mentre si
## sceglie una carta il gioco è fermo; poi riparte com'era (anche in Focus).
func on_level_up_changed(active: bool) -> void:
	_paused = active
	_refresh_speed()


## Da collegare al segnale evolution_changed dell'evoluzione: mentre si sceglie
## la passiva del nuovo stadio il gioco è fermo, come per le carte.
func on_evolution_changed(active: bool) -> void:
	_evolving = active
	_refresh_speed()


## Da collegare al segnale card_applied della progressione: le carte del
## domatore che riguardano il Focus (massimo, ricarica).
func on_card_applied(card: CardData) -> void:
	if card.kind != CardData.Kind.TAMER or not card.property in config:
		return
	config.set(card.property, card.apply_to(config.get(card.property)))
	focus = minf(focus, config.focus_max)
	focus_amount_changed.emit(focus, config.focus_max)


## Da collegare al segnale technique_queued della squadra: una tecnica costa Focus.
func on_technique_queued() -> void:
	focus = maxf(focus - config.focus_cost_per_technique, 0.0)
	focus_amount_changed.emit(focus, config.focus_max)


## Da collegare al segnale technique_unqueued della squadra: il costo torna indietro.
func on_technique_unqueued() -> void:
	focus = minf(focus + config.focus_cost_per_technique, config.focus_max)
	focus_amount_changed.emit(focus, config.focus_max)


## Da collegare al segnale focus_granted della squadra (batteria del lemure) e
## del sistema All-Out: Focus regalato (o ripreso, se negativo).
func on_focus_granted(amount: float) -> void:
	focus = clampf(focus + amount, 0.0, config.focus_max)
	focus_amount_changed.emit(focus, config.focus_max)


## Da collegare al segnale enemies_knocked_down dell'orda: ogni nemico mandato a
## terra ricarica il Focus.
func on_enemies_knocked_down(count: int) -> void:
	focus = minf(focus + config.focus_per_knockdown * count, config.focus_max)
	focus_amount_changed.emit(focus, config.focus_max)


## Da collegare al segnale run_ended del sistema Run: il gioco si ferma del
## tutto e il Focus non si apre più.
func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_run_over = true
	if focus_active:
		focus_active = false
		focus_changed.emit(false)
	_refresh_speed()


func _set_focus_active(active: bool) -> void:
	focus_active = active
	_refresh_speed()
	focus_changed.emit(active)


# La velocità del gioco in questo momento: fermo se si aspetta, se la run è
# finita o se si sta scegliendo una carta; altrimenti lento in Focus, normale fuori.
func _refresh_speed() -> void:
	if _waiting or _run_over or _paused or _evolving:
		_set_sim_speed(0.0)
	else:
		_set_sim_speed(config.focus_speed if focus_active else config.normal_speed)


func _set_sim_speed(value: float) -> void:
	sim_speed = value
	sim_speed_changed.emit(sim_speed)
