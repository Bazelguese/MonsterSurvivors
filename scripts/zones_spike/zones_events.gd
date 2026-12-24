class_name ZonesEvents
extends Node
## Il regista degli eventi a sorpresa (docs/PIANO_EVENTI.md, pezzo C6): uno per atto, annunciato
## prima, uno alla volta, mai durante un guardiano. Qui ci sono orologi, scelte dei posti e chi
## vince; i corrotti li tiene ZonesWar, il guardiano ZonesGuard, la corsa ZonesRide e ZonesPack.

enum Phase { IDLE, CALLING, RUNNING }


## Quello che c'è da far vedere adesso.
class Show:
	var event: ZonesEventData
	var phase: Phase = Phase.IDLE
	## Dov'è (la caccia: la roccaforte da cui viene), e da che parte rispetto al domatore.
	var at: Vector2 = Vector2.ZERO
	var side: String = ""
	var place: String = ""
	var left: float = 0.0
	var total: float = 1.0
	var count: int = 0
	var goal: int = 0
	var size: int = 0
	var reward: String = ""
	## Il tempo è fermo (la caccia, dentro casa sua).
	var held: bool = false


signal told(what: String, more: String, color: Color)
## L'evento di adesso (null = nessuno), e se ce n'è uno: allora le attività non chiamano.
signal event_shown(show: Show)
signal event_changed(active: bool)
signal event_finished(event: ZonesEventData, won: bool)
## Per ZonesWar: nasce il gruppo dell'evento; chi resta parte come una colonna, o si disperde.
signal host_called(event: ZonesEventData, at: Vector2, size: int)
signal host_left(marches_on: bool)
## Per l'orda: uno di quelli a terra aspetta il patto; per l'evoluzione: è già allo stadio 2.
signal captive_wanted(kind: EnemyData)
signal stage_ensured(monster: int)
## Per ZonesGuard: il guardiano di questa roccaforte esce a cercare il domatore, o torna a casa.
signal hunt_called(index: int)
signal hunt_ended(index: int)
## La grande carica: per sella, branco, orda, camera e musica; il campo da cui non si esce;
## le schermate di scelta aspettano.
signal charge_changed(active: bool)
signal fence_changed(center: Vector2, radius: float)
signal scene_held(active: bool)
signal armies_scaled(share: float)
signal army_grown(near: Vector2, amount: int)
signal giant_wounded(notches: int)
signal sound_wanted(sound: SoundData)
signal shaken(amount: float)

@export var config: ZonesConfig
@export var call_sound: SoundData
@export var charge_sound: SoundData

const WON_COLOR: Color = Color(0.45, 0.92, 0.55)
const LOST_COLOR: Color = Color(1.0, 0.62, 0.3)
## Quanto deve stare lontano da un'attività il posto di un raduno, e quanto dal domatore il
## campo della carica (oltre al suo raggio).
const APART: float = 22.0
const PLAIN_AWAY: float = 12.0

var _phase: Phase = Phase.IDLE
var _show: Show = Show.new()
var _next: int = 0
var _hurried: bool = false
var _waited: float = 0.0
var _started: bool = false
var _clock: float = 0.0
var _sim_speed: float = 1.0
var _tamer: Vector2 = Vector2.ZERO
var _inside: int = -1
var _busy: bool = false  # una schermata o una scena
var _choosing: bool = false
# Le roccaforti col guardiano in campo o il patto da decidere, quelle che ne hanno ancora uno
# che aspetta, e i numeri degli eserciti.
var _guarded: Dictionary[int, bool] = {}
var _holding: PackedInt32Array = PackedInt32Array()
var _armies: PackedInt32Array = PackedInt32Array()
var _pack: int = 0
var _target: int = -1
var _captive: int = -1
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func _unhandled_input(event: InputEvent) -> void:
	# Debug (F10): il prossimo evento, subito. Finiti, ricomincia dal primo.
	if event.is_action_pressed(&"debug_event") and _started and _phase == Phase.IDLE and not config.events.is_empty():
		get_viewport().set_input_as_handled()
		_next = _next % config.events.size()
		_hurried = true


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	if not _started or sim_delta <= 0.0:
		return
	match _phase:
		Phase.IDLE:
			_consider(sim_delta)
		Phase.CALLING:
			_show.left -= sim_delta
			_run_call()
		Phase.RUNNING:
			_run(sim_delta)
	if _phase != Phase.IDLE:
		_show.phase = _phase
		_show.side = ZonesErrands.side_of(_tamer, _show.at)
		event_shown.emit(_show)


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_next = 0


func on_squad_chosen(_monsters: Array[MonsterData]) -> void:
	_started = true


func on_run_clock_changed(elapsed: float, _duration: float) -> void:
	_clock = elapsed


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_stronghold_entered(index: int) -> void:
	_inside = index


func on_stronghold_left(index: int) -> void:
	if _inside == index:
		_inside = -1


func on_choosing_changed(active: bool) -> void:
	_choosing = active


func on_scene_changed(active: bool) -> void:
	_busy = active


func on_armies_changed(armies: PackedInt32Array) -> void:
	_armies = armies


func on_guardian_called(index: int) -> void:
	_guarded[index] = true


func on_guardian_settled(index: int) -> void:
	_guarded.erase(index)


func on_holding_changed(indexes: PackedInt32Array) -> void:
	_holding = indexes


func on_pack_changed(count: int) -> void:
	_pack = count


## Dall'orda: quanti del gruppo dell'evento sono andati a terra, uno per uno.
func on_host_beaten(total: int) -> void:
	if _phase == Phase.IDLE:
		return
	var before: int = _show.count
	_show.count = total
	if _show.event.kind == ZonesEventData.Kind.RALLY and total >= _show.goal:
		captive_wanted.emit(_show.event.line)
		_finish(true)
	elif _show.event.kind == ZonesEventData.Kind.CHARGE and _phase == Phase.RUNNING:
		if before < _show.goal and total >= _show.goal:
			told.emit("Sfondati!", "Continua: %d secondi di galoppo" % ceili(_show.left), WON_COLOR)
			shaken.emit(config.giant_shake.x)
		if total >= _show.size:
			_finish(true)


## Dall'orda: chi aspetta il patto del raduno. Il patto fatto: arriva già cresciuto.
func on_captive_born(id: int) -> void:
	_captive = id


func on_pact_accepted(id: int, _kind: EnemyData, _offer: PactOfferData, slot: int) -> void:
	if id == _captive:
		_captive = -1
		# Un attimo dopo: prima il mostro nuovo prende il suo posto in squadra.
		stage_ensured.emit.call_deferred(slot)


## Da ZonesGuard: il guardiano che era uscito a caccia è caduto.
func on_hunter_fell(index: int) -> void:
	told.emit("Il guardiano è caduto!", "%s: per %d secondi non lo difende nessuno" % [config.strongholds[index].display_name, roundi(config.empty_seconds)], WON_COLOR)
	if _phase == Phase.RUNNING and _show.event.kind == ZonesEventData.Kind.HUNT:
		_finish(true, false)


func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_halt()
	_started = false


func on_boss_requested(_elapsed: float) -> void:
	_halt()
	_started = false


## Chiusi col gigante: fuori non succede più niente.
func on_arena_entered(_index: int) -> void:
	_halt()
	_started = false


## Per le prove e la partita automatica.
func phase() -> Phase:
	return _phase


func current() -> Show:
	return _show if _phase != Phase.IDLE else null


# --- La regia -----------------------------------------------------------------------------

# È ora? Aspetta la fine di un guardiano e delle scene; dentro una roccaforte un po' di meno.
func _consider(sim_delta: float) -> void:
	if _next >= config.events.size() or (not _hurried and _clock < config.event_times[config.events[_next].act]):
		return
	if not _guarded.is_empty() or _busy or _choosing:
		return
	if _inside >= 0 and not _hurried:
		_waited += sim_delta
		if _waited < config.event_patience:
			return
	_waited = 0.0
	_hurried = false
	_next += 1
	_call(config.events[_next - 1])


func _call(event: ZonesEventData) -> void:
	_show = Show.new()
	_show.event = event
	_show.total = event.call_seconds
	_show.left = event.call_seconds
	_show.goal = event.goal
	_show.size = event.size
	_show.reward = event.reward
	match event.kind:
		ZonesEventData.Kind.RALLY:
			_show.at = _rally_spot()
			told.emit("Raduno %s" % ZonesErrands.side_of(_tamer, _show.at), "%d corrotti della stessa linea: %s" % [event.size, event.line.monster.display_name], event.color)
			host_called.emit(event, _show.at, _show.size)
		ZonesEventData.Kind.HUNT:
			_target = _hunter_home()
			if _target < 0:
				return  # sono tutte libere: non ha senso
			_show.at = config.strongholds[_target].center
			_show.place = config.strongholds[_target].display_name
			told.emit("Un guardiano ti cerca", "Lascia %s: arriva fra %d secondi" % [_show.place, roundi(event.call_seconds)], event.color)
		ZonesEventData.Kind.CHARGE:
			_show.at = _plain()
			if _pack <= 0:
				_show.size = config.charge_alone.x
				_show.goal = config.charge_alone.y
			if _standing() == 0:
				_show.reward = "Il gigante parte ferito: %d tacche su %d" % [config.charge_notches, config.giant_stagger]
			told.emit("La grande carica!", "%d corrotti %s%s" % [_show.size, ZonesErrands.side_of(_tamer, _show.at), ": il branco carica con te" if _pack > 0 else ""], event.color)
			host_called.emit(event, _show.at, _show.size)
	_phase = Phase.CALLING
	_show.phase = _phase
	event_changed.emit(true)
	sound_wanted.emit(call_sound)


func _run_call() -> void:
	match _show.event.kind:
		ZonesEventData.Kind.CHARGE:
			if _tamer.distance_to(_show.at) < config.plain_radius - config.charge_reach:
				_begin()
				fence_changed.emit(_show.at, config.plain_radius)
				scene_held.emit(true)
				charge_changed.emit(true)
				told.emit("CARICA!", "Travolgine %d in un minuto" % _show.goal, _show.event.color)
				sound_wanted.emit(charge_sound)
				shaken.emit(config.giant_shake.x)
			elif _show.left <= 0.0:
				_finish(false)
		ZonesEventData.Kind.HUNT:
			if _show.left > 0.0:
				return
			if not _holding.has(_target):
				_target = _hunter_home()
			if _target < 0:
				_halt()
				return
			_begin()
			hunt_called.emit(_target)
		_:
			if _show.left <= 0.0:
				_begin()


func _begin() -> void:
	_phase = Phase.RUNNING
	_show.total = _show.event.seconds
	_show.left = _show.event.seconds


func _run(sim_delta: float) -> void:
	# A casa sua il guardiano non ha fretta: lì il tempo della caccia non passa.
	_show.held = _show.event.kind == ZonesEventData.Kind.HUNT and _inside == _target
	if _show.held:
		return
	_show.left -= sim_delta
	if _show.left <= 0.0:
		_finish(_show.event.kind == ZonesEventData.Kind.CHARGE and _show.count >= _show.goal)


func _finish(won: bool, tells: bool = true) -> void:
	var event: ZonesEventData = _show.event
	var ran: bool = _phase == Phase.RUNNING
	_phase = Phase.IDLE
	match event.kind:
		ZonesEventData.Kind.RALLY:
			host_left.emit(not won)
			if won:
				told.emit("Raduno sciolto!", "Uno resta a terra: stringi il patto, è già cresciuto", WON_COLOR)
		ZonesEventData.Kind.HUNT:
			if not won:
				hunt_ended.emit(_target)
				if tells:
					told.emit("Il guardiano torna a casa", "A %s la prossima volta saranno in due" % config.strongholds[_target].display_name, LOST_COLOR)
		ZonesEventData.Kind.CHARGE:
			if ran:
				_end_charge()
			host_left.emit(false)
			_settle_charge(won)
	event_shown.emit(null)
	event_changed.emit(false)
	event_finished.emit(event, won)


# Il premio o il prezzo della carica.
func _settle_charge(won: bool) -> void:
	var standing: int = _standing()
	if won and standing > 0:
		armies_scaled.emit(config.charge_keeps)
		told.emit("Fronte sfondato!", "Tutti gli eserciti rimasti si dimezzano", WON_COLOR)
	elif won:
		giant_wounded.emit(config.charge_notches)
		told.emit("Fronte sfondato!", "Il gigante parte ferito: %d tacche su %d" % [config.charge_notches, config.giant_stagger], WON_COLOR)
	elif standing > 0:
		army_grown.emit(_show.at, config.charge_army)
	else:
		told.emit("Il fronte ha tenuto", "La carica è finita", LOST_COLOR)


func _end_charge() -> void:
	charge_changed.emit(false)
	fence_changed.emit(Vector2.ZERO, INF)
	scene_held.emit(false)


# Si chiude senza premi né prezzi.
func _halt() -> void:
	if _phase != Phase.IDLE:
		if _show.event.kind == ZonesEventData.Kind.CHARGE and _phase == Phase.RUNNING:
			_end_charge()
		if _show.event.kind != ZonesEventData.Kind.HUNT:
			host_left.emit(false)
		_phase = Phase.IDLE
		event_shown.emit(null)
		event_changed.emit(false)


# --- I posti ------------------------------------------------------------------------------

func _standing() -> int:
	var count: int = 0
	for amount: int in _armies:
		count += 1 if amount > 0 else 0
	return count


# Il guardiano più vicino che aspetta ancora in casa sua (-1 = nessuno).
func _hunter_home() -> int:
	var best: int = -1
	for k: int in _holding:
		if k != _inside and (best < 0 or _tamer.distance_to(config.strongholds[k].center) < _tamer.distance_to(config.strongholds[best].center)):
			best = k
	return best


# Un posto libero a una distanza giusta; se non ce n'è, il più vicino oltre quella minima.
func _rally_spot() -> Vector2:
	var good: PackedVector2Array = PackedVector2Array()
	var best: Vector2 = config.errand_spots[0]
	var best_far: float = INF
	for spot: Vector2 in config.errand_spots:
		var far: float = _tamer.distance_to(spot)
		if far < config.rally_near.x or not _is_clear(spot):
			continue
		if far <= config.rally_near.y:
			good.append(spot)
		if far < best_far:
			best_far = far
			best = spot
	return best if good.is_empty() else good[_rng.randi() % good.size()]


func _is_clear(spot: Vector2) -> bool:
	for errand: ZonesErrandData in config.errands:
		if errand.at.distance_to(spot) < APART:
			return false
	return true


func _plain() -> Vector2:
	var best: Vector2 = config.plains[0]
	var best_far: float = INF
	for spot: Vector2 in config.plains:
		var far: float = _tamer.distance_to(spot)
		if far >= config.plain_radius + PLAIN_AWAY and far < best_far:
			best_far = far
			best = spot
	return best
