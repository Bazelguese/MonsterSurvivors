class_name RunSystem
extends Node
## Sistema Run: l'orologio della run, le ondate, la fine (sconfitta o tempo
## scaduto) e il tasto R per ricominciare.
## Senza un file di ondate (wave) fa solo il tasto R: serve alle scene di prova.
## L'orologio segue il tempo di gioco, quindi a Focus aperto rallenta.

## Chiede all'orda di far nascere dei nemici. element è l'elemento dominante
## del momento (vuoto = nessuno), share la parte dei nemici che deve averlo,
## speed_multiplier quanto vanno veloci rispetto al normale, stage_two_share
## la parte che deve essere di stadio 2.
signal spawn_requested(amount: int, element: TypeData, share: float, speed_multiplier: float, stage_two_share: float)
## È cominciato un tratto nuovo della scaletta: il suo elemento dominante
## (vuoto = ondata mista) e la parte di nemici che lo ha.
signal wave_changed(element: TypeData, share: float)
## Tra poco comincia un tratto nuovo: il suo elemento (vuoto = ondata mista) e
## tra quanti secondi di gioco.
signal wave_announced(element: TypeData, seconds: float)
## Tra poco arriva un élite: quale (la creatura della linea dell'elemento
## dominante dell'ondata in quel momento, allo stadio 3) e tra quanti secondi
## di gioco.
signal elite_announced(kind: EnemyData, seconds: float)
## È ora: l'orda faccia arrivare questo élite.
signal elite_requested(kind: EnemyData)
## L'orologio è avanzato (secondi di gioco passati e durata totale).
signal run_clock_changed(elapsed: float, duration: float)
## La run è finita. survived = true: tempo scaduto; false: domatore KO.
signal run_ended(survived: bool, elapsed: float)
## Il tempo è scaduto e la partita finisce col duello col boss (vedi
## ends_with_boss): niente più nemici né orologio; la vittoria o la sconfitta
## le decide il duello.
signal boss_requested(elapsed: float)
## Il tempo è scaduto, ma il boss si fa vivo sulla mappa prima del duello (boss_comes_out): il
## duello comincia quando arriva on_boss_called.
signal time_ran_out
## R con asks_first: la pausa chiede conferma e risponde con restart_confirmed.
signal restart_asked

## Le ondate di questa run. Vuoto = nessuna run, solo il tasto R.
@export var wave: WaveData
## Se aspettare la schermata di scelta della squadra prima di far partire
## l'orologio e le ondate.
@export var wait_for_squad: bool = false
## Se a tempo scaduto la partita chiede il duello col boss invece di finire
## con la vittoria (docs/PIANO_BOSS.md). Acceso solo nella scena di gioco.
@export var ends_with_boss: bool = false
## Se a tempo scaduto il boss sbuca prima sulla mappa (mappa delle zone).
@export var boss_comes_out: bool = false
## Se R chiede prima conferma alla pausa (nella partita vera).
@export var asks_first: bool = false

var _sim_speed: float = 1.0
var _elapsed: float = 0.0
var _over: bool = false
var _scene: bool = false  # Focus, raffica o All-Out in corso
var _alive: int = 0
var _spawn_budget: float = 0.0
var _last_whole_second: int = -1
var _started: bool = false
# Scaletta: il tratto in corso, quando finisce, il suo elemento dominante, e
# l'elemento già scelto (e annunciato) per il tratto dopo.
var _segment: int = -1
var _segment_end: float = 0.0
var _element: TypeData
var _next_element: TypeData
var _next_announced: bool = false
# L'elemento del tratto dopo può essere scelto prima del suo annuncio, se un
# élite che arriva proprio all'inizio di quel tratto va annunciato prima.
var _next_picked: bool = false
# Élite: il prossimo della scaletta, se è già stato annunciato e quale sarà.
var _next_elite: int = 0
var _elite_announced: bool = false
var _elite_kind: EnemyData
var _duration: float = 0.0
var _held: bool = false  # l'orologio è fermo (il gigante nella tana)


func _ready() -> void:
	_started = not wait_for_squad
	if wave != null:
		_duration = wave.total_seconds()


func _process(delta: float) -> void:
	if wave == null or _over or not _started or _held:
		return
	var sim_delta: float = delta * _sim_speed
	_elapsed = minf(_elapsed + sim_delta, _duration)
	if int(_elapsed) != _last_whole_second:
		_last_whole_second = int(_elapsed)
		run_clock_changed.emit(_elapsed, _duration)
	if not wave.segments.is_empty():
		_update_segment()
	if not wave.elite_seconds.is_empty():
		_update_elites()
	_spawn(sim_delta)
	# Una raffica in corso si guarda fino in fondo, poi finisce la partita.
	if _elapsed >= _duration and not _scene:
		if ends_with_boss and boss_comes_out:
			_held = true
			time_ran_out.emit()
		elif ends_with_boss:
			_request_boss()
		else:
			_end(true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"restart_run"):
		if asks_first:
			restart_asked.emit()
		else:
			restart()
	# Debug: va subito al boss, senza far passare il resto della partita
	# (niente élite né ondate che scattano tutte insieme).
	elif event.is_action_pressed(&"debug_boss"):
		on_boss_called()


## La partita da capo. Da collegare al segnale restart_confirmed della pausa.
func restart() -> void:
	get_tree().reload_current_scene()


## Subito al boss. Da collegare al segnale boss_called della tana (mappa delle zone).
func on_boss_called() -> void:
	if ends_with_boss and _started and not _over and wave != null:
		_request_boss()


## Da collegare al segnale clock_held del gigante (mappa delle zone): mentre lo si
## affronta il tempo non scade.
func on_clock_held(held: bool) -> void:
	_held = held


## Solo per provare: l'orologio salta a tanti secondi dalla fine.
func on_clock_skipped(left: float) -> void:
	_elapsed = maxf(_elapsed, _duration - left)


## Da collegare al segnale squad_chosen della schermata di scelta: la run parte.
func on_squad_chosen(_monsters: Array[MonsterData]) -> void:
	_started = true


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale scene_changed del sistema Tempo: il boss (o la
## vittoria) aspetta che la scena sia finita.
func on_scene_changed(active: bool) -> void:
	_scene = active


## Da collegare al segnale enemy_count_changed dell'orda.
func on_enemy_count_changed(count: int) -> void:
	_alive = count


## Da collegare al segnale died del domatore.
func on_tamer_died() -> void:
	if wave != null:
		_end(false)


## Vita dei mostri (V5): tutti i mostri a terra, la partita è persa (deciso
## da Davide). Da collegare al segnale all_knocked_out di MonsterHealth.
func on_all_monsters_knocked_out() -> void:
	if wave != null:
		_end(false)


# Scaletta: passa al tratto dopo quando è ora, e lo annuncia un po' prima.
func _update_segment() -> void:
	while _segment < wave.segments.size() - 1 and _elapsed >= _segment_end:
		_segment += 1
		_segment_end += wave.segments[_segment].seconds
		# L'elemento era già stato scelto all'annuncio; il primo tratto lo sceglie ora.
		_element = _next_element if _next_picked else _pick_element(wave.segments[_segment])
		_next_announced = false
		_next_picked = false
		wave_changed.emit(_element, wave.segments[_segment].dominant_share)
	if not _next_announced and _segment < wave.segments.size() - 1 and _segment_end - _elapsed <= wave.announce_seconds:
		_next_announced = true
		_pick_next_element()
		wave_announced.emit(_next_element, _segment_end - _elapsed)


# Sceglie (una volta sola) l'elemento dominante del tratto dopo.
func _pick_next_element() -> void:
	if not _next_picked:
		_next_picked = true
		_next_element = _pick_element(wave.segments[_segment + 1])


# Élite: annuncio un po' prima, poi l'arrivo al momento giusto.
func _update_elites() -> void:
	while _next_elite < wave.elite_seconds.size():
		var at: float = wave.elite_seconds[_next_elite]
		if not _elite_announced and _elapsed >= at - wave.elite_announce_seconds:
			_elite_announced = true
			_elite_kind = _pick_elite(at)
			if _elite_kind != null:
				elite_announced.emit(_elite_kind, maxf(at - _elapsed, 0.0))
		if _elapsed < at:
			return
		_next_elite += 1
		_elite_announced = false
		if _elite_kind != null:
			elite_requested.emit(_elite_kind)
		_elite_kind = null


# L'élite che arriva al secondo "at": quello del primo elemento dominante
# dell'ondata in quel momento; se l'ondata è mista (o non c'è un élite di
# quell'elemento), uno a caso.
func _pick_elite(at: float) -> EnemyData:
	if wave.elites.is_empty():
		return null
	var element: TypeData = null
	if _segment >= 0 and not wave.segments.is_empty():
		if at < _segment_end or _segment >= wave.segments.size() - 1:
			element = _element
		elif at < _segment_end + wave.segments[_segment + 1].seconds:
			_pick_next_element()
			element = _next_element
	if element != null:
		var fitting: Array[EnemyData] = wave.elites.filter(func(kind: EnemyData) -> bool: return not kind.types.is_empty() and kind.types[0] == element)
		if not fitting.is_empty():
			return fitting[randi() % fitting.size()] if fitting.size() > 1 else fitting[0]
	return wave.elites[randi() % wave.elites.size()]


# L'elemento dominante di un tratto: uno a caso tra quelli della scaletta,
# diverso da quello in corso. Vuoto se il tratto è un'ondata mista.
func _pick_element(segment: WaveSegment) -> TypeData:
	if segment.dominant_share <= 0.0 or wave.elements.is_empty():
		return null
	var choices: Array[TypeData] = []
	for element: TypeData in wave.elements:
		if element != _element:
			choices.append(element)
	if choices.is_empty():
		return wave.elements[0]
	return choices[randi() % choices.size()]


# I nemici nascono di continuo. Con la scaletta, al ritmo del tratto in corso;
# senza, pochi all'inizio e sempre di più verso la fine.
func _spawn(sim_delta: float) -> void:
	var rate: float = 0.0
	var share: float = 0.0
	var speed_multiplier: float = 1.0
	var stage_two_share: float = 0.0
	if wave.segments.is_empty():
		rate = lerpf(wave.spawn_per_second_start, wave.spawn_per_second_end, _elapsed / _duration)
	elif _segment >= 0:
		var segment: WaveSegment = wave.segments[_segment]
		rate = segment.spawn_per_second
		share = segment.dominant_share
		speed_multiplier = segment.enemy_speed_multiplier
		stage_two_share = segment.stage_two_share
	_spawn_budget += rate * sim_delta
	var amount: int = int(_spawn_budget)
	if amount <= 0:
		return
	_spawn_budget -= amount
	amount = mini(amount, wave.max_alive - _alive)
	if amount > 0:
		_alive += amount
		spawn_requested.emit(amount, _element, share, speed_multiplier, stage_two_share)


## Da collegare al segnale duel_skipped del passaggio al duello: niente
## duello, la partita finisce con la vittoria come prima.
func on_duel_skipped() -> void:
	_over = false
	_end(true)


# La partita si ferma e chiede il duello col boss: vittoria o sconfitta le
# decide il duello.
func _request_boss() -> void:
	_over = true
	run_clock_changed.emit(_elapsed, _duration)
	boss_requested.emit(_elapsed)


func _end(survived: bool) -> void:
	if _over:
		return
	_over = true
	run_clock_changed.emit(_elapsed, _duration)
	run_ended.emit(survived, _elapsed)
