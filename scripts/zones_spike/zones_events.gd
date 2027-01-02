class_name ZonesEvents
extends Node
## Il regista degli eventi a sorpresa (docs/PIANO_EVENTI.md, pezzi C6 e C9): uno per atto, annunciato
## prima, uno alla volta, mai durante un guardiano. Qui ci sono orologi, scelte dei posti e chi
## vince; i corrotti li tiene ZonesWar, il guardiano ZonesGuard, la corsa ZonesRide e ZonesPack.

enum Phase { IDLE, CALLING, RUNNING }
## Com'è finita col viandante.
enum Trade { LEFT, DONE, NOTHING }


## Quello che c'è da far vedere adesso.
class Show:
	var event: ZonesEventData
	var phase: Phase = Phase.IDLE
	## Dov'è (la caccia: la roccaforte da cui viene), e da che parte rispetto al domatore.
	var at: Vector2 = Vector2.ZERO
	var side: String = ""
	## Il luogo di cui parla, se ce n'è uno (nelle frasi va col suo articolo: StrongholdData.after).
	var home: StrongholdData
	var left: float = 0.0
	var total: float = 1.0
	var count: int = 0
	var goal: int = 0
	## La luna rossa: quanti premi sono già arrivati.
	var step: int = 0
	var size: int = 0
	var reward: String = ""
	## Il tempo è fermo (la caccia, dentro casa sua).
	var held: bool = false
	## I ladri scappano col cimelio.
	var robbed: bool = false
	## Creatura rara e Colosso: la strada (from uguale a to = nessuna) e quanta vita resta.
	var from: Vector2 = Vector2.ZERO
	var to: Vector2 = Vector2.ZERO
	var life: float = 1.0
	## L'ultimo schieramento: il guardiano di questa roccaforte è già uscito.
	var fighting: bool = false
	## La guerra fra corrotti: le due roccaforti, quanti ne restano fuori casa (fighting: si
	## combattono ancora), e quanto è vicino il domatore.
	var rivals: Vector2i = Vector2i(-1, -1)
	var fielded: Vector2i = Vector2i.ZERO
	## La guerra: quanti ne ha battuti la squadra di ognuna (before: prima che cominciassero, e non
	## conta), quanti erano in tutto, quella che il domatore ha scelto di battere (0 o 1, -1 = nessuna).
	var fallen: Vector2i = Vector2i.ZERO
	var before: Vector2i = Vector2i.ZERO
	var wholes: Vector2i = Vector2i.ZERO
	var picked: int = -1
	## Il temporale: la roccaforte è abbastanza vicina da fermare le nuvole. La guerra: lo si vede.
	var close: bool = false
	## La sfida: chi combatte. I fuochi fatui: si è arrivati in fondo.
	var who: String = ""
	## Il raduno dorme ancora.
	var resting: bool = false
	## I ladri: quante volte il cimelio è caduto di bocca. Il viandante: il cimelio rubato che riporta.
	var passes: int = 0
	var gift: RelicData
	## La creatura rara: è già passata dal punto d'incontro; la si vede; le impronte bastano.
	var passed: bool = false
	var seen: bool = false
	var guided: bool = false
	## Dove portano freccia, colonna e segni, se non è dov'è l'evento (INF = lì).
	var sign: Vector2 = Vector2.INF

	func spot() -> Vector2:
		return sign if sign.is_finite() else at


signal told(what: String, more: String, color: Color)
## L'evento di adesso (null = nessuno), e se ce n'è uno: allora le attività non chiamano.
signal event_shown(show: Show)
signal event_changed(active: bool)
signal event_finished(event: ZonesEventData, won: bool)
## Per ZonesWar: nasce il gruppo dell'evento; chi resta parte come una colonna, o si disperde.
signal host_called(event: ZonesEventData, at: Vector2, size: int)
signal host_left(marches_on: bool)
## L'assalto parte: metà dell'esercito arriva da due lati.
signal host_sent
## Per l'orda: uno di quelli a terra aspetta il patto; per l'evoluzione: arriva già a questo stadio
## (da 0). Per il patto: di questo élite si sceglie anche la passiva.
signal captive_wanted(kind: EnemyData)
signal choice_granted(id: int)
signal stage_ensured(monster: int, stage: int, how: String)
## Per ZonesGuard: il guardiano di questa roccaforte esce a cercare il domatore, o torna a casa.
signal hunt_called(index: int)
signal hunt_ended(index: int)
## La grande carica: per sella, branco, orda, camera e musica; il campo da cui non si esce;
## le schermate di scelta aspettano.
signal charge_changed(active: bool)
signal fence_changed(center: Vector2, radius: float)
signal scene_held(active: bool)
signal armies_scaled(share: float)
signal army_thinned(index: int, share: float)
signal army_grown(near: Vector2, amount: int)
signal giant_wounded(notches: int)
## Il viandante: è qui vicino e si può parlargli; si apre lo scambio; senza cimeli cura tutti.
signal trader_prompt_changed(active: bool)
signal trade_wanted
signal tamer_healed(share: float)
signal squad_healed
## Il filone: tanti livelli a tutta la squadra.
signal levels_shared(levels: float)
## I ladri: si prendono un cimelio; battuti, torna indietro con un'altra scelta.
signal theft_wanted
## Uno di loro ha questo cimelio in bocca (null = non più).
signal loot_carried(relic: RelicData)
## Il viandante: dice un segreto della tana; ridà il cimelio che avevano preso i ladri.
signal secret_wanted
signal relic_brought
signal loot_won
## La luna rossa: per eserciti, orda e disegno; per quanto si moltiplicano esperienza e carica;
## il duello comincerà con l'All-Out pieno.
signal moon_changed(active: bool)
signal gain_scaled(factor: float)
signal all_out_gifted
## La luna rossa, dopo il secondo premio: arriva un élite.
signal elite_wanted(kind: EnemyData)
## Il temporale: le nuvole corrono lì e ci arrivano in tanti secondi; riprendono la loro strada.
signal storm_called(at: Vector2, seconds: float)
signal storm_released
## La nebbia è scesa, o si è alzata: per eserciti, guardiani, orda, radar e disegno.
signal fog_changed(active: bool)
## L'ultimo schieramento: gli eserciti escono e vanno alla tana, o tornano a casa.
signal muster_changed(active: bool)
## La guerra fra corrotti: questi due escono, e in tanti secondi sono qui; si combattono da tanto
## (0-1); smettono; è finita (winner: chi si prende i superstiti di loser; -1 = nessuno).
signal war_called(rivals: Vector2i, at: Vector2, seconds: float)
signal war_worn(shares: Vector2)
signal war_picked(side: int)
signal war_broken
signal war_ended(won: bool, winner: int, loser: int)
## Il boss si fa vivo (ZonesVisit): comincia; basta (at_once = sparisce tutto); ci si è riusciti.
signal visit_began(visit: BossVisitData)
signal visit_over(at_once: bool)
signal visit_won
## La camera si allontana di tante volte, per guardarla.
## I fuochi fatui (ZonesWisps), la stella (ZonesStar) e la sfida (ZonesChallenge): cominciano, finiscono.
signal wisps_called(seconds: float)
signal wisps_over(at_once: bool)
signal star_called(at: Vector2, seconds: float, goal: int)
signal star_over
signal challenge_called(at: Vector2)
signal challenge_began
signal challenge_over
signal challenge_time_over
## La sfida è persa: il cerchio si rompe, per ZonesWar.
signal ring_broken
## La notte scorsa (ZonesHaunt): aspetta qui; comincia; finita. La brughiera: si sveglia, si riaddormenta; è
## dalla parte del domatore fino alla fine.
signal haunt_called(at: Vector2)
signal haunt_began
signal haunt_over
signal moor_awake_changed(active: bool)
signal moor_tamed
signal camera_widened(multiplier: float)
## La creatura rara e il Colosso: sono vicini, l'orda li metta in campo; se ne sono andati. La
## scorta del Colosso gli sta attorno; è arrivato, e si riprende questa roccaforte.
signal rare_wanted(kind: EnemyData, at: Vector2, goal: Vector2, share: float)
signal colossus_wanted(kind: EnemyData, at: Vector2, goal: Vector2, share: float)
signal walker_dismissed
signal host_led(center: Vector2)
signal stronghold_seized(index: int, kind: EnemyData, life: float)
signal sound_wanted(sound: SoundData)
signal shaken(amount: float)

@export var config: ZonesConfig
## La forma della mappa, se ha bordo e ostacoli (vuoto = il campo aperto della brughiera).
@export var map_shape: MapShape
@export var call_sound: SoundData
@export var charge_sound: SoundData
@export var bell_sound: SoundData

const WON_COLOR: Color = Color(0.45, 0.92, 0.55)
const LOST_COLOR: Color = Color(1.0, 0.62, 0.3)
## Quanto deve stare lontano da un'attività il posto di un raduno, e quanto dal domatore il
## campo della carica (oltre al suo raggio).
const APART: float = 22.0
const PLAIN_AWAY: float = 12.0
## Il viandante sta fuori dai luoghi almeno di tanto. I ladri vogliono la tana almeno a tanto.
const TRADER_CLEAR: float = 8.0
const ROAD_STEP: float = 6.0
const THIEF_LAIR: float = 70.0
## La strada della creatura rara: quante se ne provano, ogni quanto si guarda se passa in un luogo
## (e quanto alla larga deve starne), quanta ne vuole almeno prima e dopo il punto d'incontro, e
## quanto vicino alla fine è uscita.
const ROAD_TRIES: int = 60
const ROAD_CLEAR: float = 4.0
const ROAD_BEFORE: float = 130.0
const ROAD_AFTER: float = 110.0
const ROAD_END: float = 3.0
## La strada del Colosso: quante direzioni si provano, e quanto pesa allontanarsi dalla tana (per
## radiante).
const MARCH_TRIES: int = 48
const MARCH_ASIDE: float = 8.0
## Il posto della guerra: quanto alla larga dai luoghi, quanti se ne provano e ogni quanto; quanto
## pesa la distanza fra le due roccaforti rispetto a quella dal domatore.
const WAR_CLEAR: float = 26.0
const WAR_TRIES: int = 31
const WAR_STEP: float = 6.0
const WAR_APART: float = 0.5
## Come arriva chi stringe il patto già cresciuto, per stadio.
const GROWN: Dictionary[int, String] = {1: "dal raduno", 2: "patto col Colosso"}

var _phase: Phase = Phase.IDLE
var _show: Show = Show.new()
# Il prossimo di F10, e gli atti che hanno già avuto il loro.
var _next: int = 0
var _acted: Dictionary[int, bool] = {}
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
# Di quali élite il patto porta un mostro già cresciuto, e a che stadio; le roccaforti libere.
var _grown: Dictionary[int, int] = {}
var _freed: Dictionary[int, bool] = {}
# I cimeli che si hanno; il viandante a portata di mano, e un patto lì vicino che passa prima;
# i ladri l'hanno preso; quanti ne sono caduti in tutto, e quanti quando è nata la luna.
var _relics: Array[RelicData] = []
var _altars: Array[ZonesAltars.Altar] = []
var _prompt: bool = false
var _pact_near: bool = false
var _stolen: RelicData
var _defeated: int = 0
var _defeated_from: int = 0
# La creatura rara o il Colosso sono nell'orda (se no li porta avanti qui).
var _walker_seen: bool = false
var _wide: bool = false
# Il filone: chi è appena caduto (fra quanto non conta più, quanti). La guerra: a che punto si era
# quando il domatore ha scelto. La luna: fra quanto arriva il prossimo élite. I cartelli già detti.
var _gush: Array[Vector2] = []
var _worn_at: float = 0.0
var _elite_left: float = 0.0
var _hinted: bool = false
# Il cimelio che i ladri si sono portati via, fra quanto il viandante lo riporta, e se sta venendo per
# quello. La roccaforte in cui è finito l'ultimo raduno lasciato andare (-1 = nessuna). Dove passa la
# creatura rara, e dov'è già passata.
var _owed: RelicData
var _owed_left: float = 0.0
var _gift: RelicData
var _joined: int = -1
var _cross: Vector2 = Vector2.ZERO
var _steps: PackedVector2Array = PackedVector2Array()
# Quando è finito l'ultimo evento, e quanti mostri ci sono in campo.
var _ended_at: float = -INF
var _team_size: int = 0
# I posti liberi in squadra, e se qualcuno in campo può portare il domatore.
var _room: int = 0
var _has_steed: bool = true
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func _unhandled_input(event: InputEvent) -> void:
	# Debug (F10): il prossimo evento, subito. Finiti, ricomincia dal primo. Premuto mentre uno
	# sta per arrivare, lo salta.
	if event.is_action_pressed(&"debug_event") and not (event as InputEventKey).shift_pressed and _started and _phase != Phase.RUNNING and not config.events.is_empty():
		get_viewport().set_input_as_handled()
		_halt()
		_next = _next % config.events.size()
		var why: String = why_not(config.events[_next])
		if why.is_empty():
			_hurried = true
		else:
			told.emit("%s non può uscire" % config.events[_next].display_name, why, LOST_COLOR)
			_next += 1
	elif _prompt and not _choosing and event.is_action_pressed(&"pact"):
		get_viewport().set_input_as_handled()
		_deal()


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	if not _started or sim_delta <= 0.0:
		return
	match _phase:
		Phase.IDLE:
			_consider(sim_delta)
			_owe(sim_delta)
		Phase.CALLING:
			_show.left -= sim_delta
			_run_call()
		Phase.RUNNING:
			_run(sim_delta)
	_check_prompt()
	if _phase != Phase.IDLE:
		_show.phase = _phase
		_show.side = ZonesErrands.side_of(_tamer, _show.at)
		event_shown.emit(_show)


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_next = 0
	_acted.clear()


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


func on_field_changed(field: PackedInt32Array, _reserve: PackedInt32Array) -> void:
	_team_size = Array(field).filter(func(monster: int) -> bool: return monster >= 0).size()


## Da ZonesVisit: a che punto si è col boss che si fa vivo, e com'è finita.
func on_visit_progressed(count: int, goal: int, at: Vector2, left: float, seen: bool) -> void:
	if _phase == Phase.RUNNING and _show.event.kind == ZonesEventData.Kind.VISIT:
		_show.seen = seen
		_show.count = count
		_show.goal = goal
		_show.at = at
		_show.left = maxf(left, 0.5)  # quando finisce lo dice lei


func on_visit_ended(won: bool) -> void:
	if _phase == Phase.RUNNING and _show.event.kind == ZonesEventData.Kind.VISIT:
		_finish(won)


## Dalla riserva: quanti posti liberi ci sono. Dalla sella: se qualcuno può portare il domatore.
func on_room_changed(free: int, _next_monster: int) -> void:
	_room = free


func on_steeds_changed(any: bool) -> void:
	_has_steed = any


func _plays(kind: ZonesEventData.Kind, phase_wanted: Phase = Phase.RUNNING) -> bool:
	return _phase == phase_wanted and _show.event.kind == kind


## Da ZonesWisps: il domatore è alla prima fiammella; a che punto è, e se si è perso; com'è finita.
func on_trail_entered() -> void:
	if _plays(ZonesEventData.Kind.WISPS, Phase.CALLING):
		_begin()


func on_wisps_progressed(at: Vector2, left: float, strayed: bool, found: bool) -> void:
	if _phase == Phase.IDLE or _show.event.kind != ZonesEventData.Kind.WISPS:
		return
	_show.at = at
	if _phase != Phase.RUNNING:
		return
	if found and not _show.resting:
		_show.total = left
	_show.resting = found
	_show.close = strayed
	_show.left = maxf(left, 0.5)  # quando finisce lo dice lui


func on_trail_ended(won: bool) -> void:
	if _phase != Phase.IDLE and _show.event.kind == ZonesEventData.Kind.WISPS:
		_finish(won)


## Da ZonesStar: quanti ce ne sono nell'ombra; è caduta.
func on_star_progressed(count: int, left: float) -> void:
	if _plays(ZonesEventData.Kind.STAR):
		_show.count = count
		_show.left = maxf(left, 0.05)


func on_star_landed(count: int) -> void:
	if _plays(ZonesEventData.Kind.STAR):
		_show.count = count
		_finish(count >= _show.goal)


## Da ZonesChallenge: chi combatte e quanta vita resta allo sfidante; com'è finita.
func on_challenge_progressed(champion_life: float, who: String) -> void:
	if _plays(ZonesEventData.Kind.CHALLENGE):
		_show.life = champion_life
		_show.who = who


func on_challenge_ended(won: bool, why: String) -> void:
	if _plays(ZonesEventData.Kind.CHALLENGE):
		_show.who = why
		_finish(won)


## Da ZonesHaunt: quanti dei suoi mostri sono a terra; com'è finita, e con quanti si può fare il patto.
func on_haunt_progressed(fallen: int, total: int) -> void:
	if _phase != Phase.IDLE and _show.event.kind == ZonesEventData.Kind.LAST_NIGHT:
		_show.count = fallen
		_show.goal = total


func on_haunt_ended(won: bool, waiting: int) -> void:
	if _plays(ZonesEventData.Kind.LAST_NIGHT):
		_show.size = waiting
		_finish(won)


## Dall'orda: quanti ne hanno battuti i luoghi da quando la brughiera è sveglia.
func on_moor_beaten(total: int) -> void:
	if _plays(ZonesEventData.Kind.AWAKENING):
		_show.count = total
		if total >= _show.goal:
			_finish(true)


func on_choosing_changed(active: bool) -> void:
	_choosing = active


func on_scene_changed(active: bool) -> void:
	_busy = active


func on_armies_changed(armies: PackedInt32Array) -> void:
	_armies = armies


func on_guardian_called(index: int) -> void:
	_guarded[index] = true
	if _phase == Phase.RUNNING and _show.event.kind == ZonesEventData.Kind.FOG and _show.count == 0:
		_aim_fog(index)
		_show.count = 1


func on_guardian_settled(index: int) -> void:
	_guarded.erase(index)


func on_stronghold_freed(index: int) -> void:
	_freed[index] = true
	# Il cimelio rubato è già tornato da solo: il viandante non ha più niente da ridare.
	_owed = null
	if _phase != Phase.IDLE and _show.gift != null:
		_halt()
		return
	if _phase == Phase.RUNNING and _show.event.kind == ZonesEventData.Kind.MUSTER:
		_show.count += 1


func on_stronghold_retaken(index: int, _size: int) -> void:
	_freed.erase(index)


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
	if _show.event.kind == ZonesEventData.Kind.GUSHER and _phase == Phase.RUNNING:
		_raise_gusher(total - before)
	if _show.event.kind == ZonesEventData.Kind.RALLY and total >= _show.goal:
		_show.resting = false
		captive_wanted.emit(_show.event.line)
		_finish(true)
	elif _show.event.kind == ZonesEventData.Kind.CHARGE and _phase == Phase.RUNNING:
		if before < _show.goal and total >= _show.goal:
			told.emit("Sfondati!", "Continua: %d secondi di galoppo" % ceili(_show.left), WON_COLOR)
			shaken.emit(config.giant_shake.x)
		if total >= _show.size:
			_finish(true)
	elif _show.event.kind in [ZonesEventData.Kind.GUSHER, ZonesEventData.Kind.THIEVES, ZonesEventData.Kind.ASSAULT] and total >= _show.goal:
		_finish(true)


## Da ZonesWar: la guerra fra corrotti, quanti ne restano fuori casa e quanti ne ha battuti la squadra.
func on_warriors_changed(left: Vector2i) -> void:
	_show.fielded = left


func on_warriors_beaten(fallen: Vector2i) -> void:
	if _show != null and _show.event.kind == ZonesEventData.Kind.WAR:
		_show.fallen = fallen
		_show.count = fallen.x + fallen.y


## Dall'orda: tutti i battuti. La luna rossa li conta ovunque.
func on_enemies_defeated(total: int) -> void:
	_defeated = total
	if _phase != Phase.RUNNING or _show.event.kind != ZonesEventData.Kind.MOON:
		return
	_show.count = total - _defeated_from
	while _show.step < config.moon_goals.size() and _show.count >= config.moon_goals[_show.step]:
		_moon_prize(_show.step)
		_show.step += 1
		_show.goal = config.moon_goals[mini(_show.step, config.moon_goals.size() - 1)]


func on_relics_changed(owned: Array[RelicData]) -> void:
	_relics = owned


func on_altars_changed(altars: Array[ZonesAltars.Altar]) -> void:
	_altars = altars


func on_pact_prompt_changed(elite_id: int) -> void:
	_pact_near = elite_id >= 0


## Da ZonesRelics: com'è finita col viandante (Trade).
func on_trade_ended(how: Trade) -> void:
	if _phase == Phase.IDLE or _show.event.kind != ZonesEventData.Kind.TRADER or how == Trade.LEFT:
		return
	if how == Trade.NOTHING:
		_cure("Non ha cimeli che ti servano: vi rimette in sesto")
		secret_wanted.emit()
	_finish(true)


## Da ZonesRelics: quale cimelio hanno preso i ladri (null = non ce n'erano).
func on_relic_stolen(relic: RelicData) -> void:
	_stolen = relic
	if relic != null:
		loot_carried.emit(relic)
		told.emit("Ti hanno rubato %s!" % relic.display_name, "Ferma chi ce l'ha in bocca: se cade lo prende un altro", LOST_COLOR)
		sound_wanted.emit(call_sound)


## Dall'orda: chi aveva il cimelio è caduto; dov'è chi ce l'ha adesso.
func on_loot_passed(times: int) -> void:
	if _phase != Phase.RUNNING or _show.event.kind != ZonesEventData.Kind.THIEVES:
		return
	_show.passes = times
	if times >= config.loot_passes:
		_finish(true)
	else:
		told.emit("È caduto!", "L'ha preso un altro: ancora %d e torna a te" % (config.loot_passes - times), WON_COLOR)


func on_bearer_moved(at: Vector2, _tall: float) -> void:
	if _phase == Phase.RUNNING and _show.event.kind == ZonesEventData.Kind.THIEVES:
		_show.sign = at


## Dall'orda: il raduno si è svegliato.
func on_host_woken() -> void:
	if _phase != Phase.IDLE and _show.event.kind == ZonesEventData.Kind.RALLY and _show.resting:
		_show.resting = false
		told.emit("Si sono svegliati!", "Mandane a terra %d" % _show.goal, _show.event.color)


## Da ZonesWar: il raduno lasciato andare è arrivato in questa roccaforte.
func on_host_joined(index: int) -> void:
	_joined = index


## Da ZonesWar: dov'è il gruppo dell'evento; ha raggiunto il domatore; è arrivato alla tana.
func on_host_moved(center: Vector2) -> void:
	if _phase == Phase.RUNNING:
		_show.at = center


func on_host_reached() -> void:
	if _phase == Phase.RUNNING:
		_show.robbed = true
		theft_wanted.emit()


func on_host_escaped() -> void:
	if _phase == Phase.RUNNING:
		_finish(false)


## Dall'orda: chi, col patto, arriva già cresciuto. Il patto fatto: lo si dice all'evoluzione.
func on_captive_born(id: int, stage: int) -> void:
	_grown[id] = stage


func on_pact_accepted(id: int, _kind: EnemyData, _offer: PactOfferData, slot: int) -> void:
	if _grown.has(id):
		# Un attimo dopo: prima il mostro nuovo prende il suo posto in squadra.
		stage_ensured.emit.call_deferred(slot, _grown[id], GROWN[_grown[id]])
		_grown.erase(id)


## Dall'orda: la creatura rara (o il Colosso) è qui, con questa vita; è troppo lontana per vederla;
## è a terra.
func on_walker_moved(at: Vector2, share: float) -> void:
	if _phase == Phase.RUNNING and _show.event.walks():
		_walker_seen = true
		_show.at = at
		_show.life = share


func on_walker_left() -> void:
	_walker_seen = false


func on_walker_fell(id: int) -> void:
	_walker_seen = false
	if _phase == Phase.RUNNING and _show.event.walks():
		if _show.event.kind == ZonesEventData.Kind.RARE:
			choice_granted.emit(id)
		_show.life = 0.0
		_finish(true)


## Dall'orda: un luogo ha colpito il guardiano che insegue; il pestone del Colosso ha preso i suoi.
func on_hunter_struck() -> void:
	_hint("Il luogo lo ferisce!", "Mentre ti insegue, i colpi dei luoghi gli fanno il triplo")


func on_crushed(_count: int) -> void:
	if _phase == Phase.RUNNING and _show.event.kind == ZonesEventData.Kind.COLOSSUS:
		_hint("Ha schiacciato i suoi!", "Fagli pestare dove sono di più")


# Una volta per evento.
func _hint(what: String, more: String) -> void:
	if _phase == Phase.RUNNING and not _hinted:
		_hinted = true
		told.emit(what, more, WON_COLOR)


## Da ZonesGuard: il guardiano che era uscito a caccia è caduto.
func on_hunter_fell(index: int) -> void:
	told.emit("Il guardiano è caduto!", "%s: per %d secondi non lo difende nessuno" % [config.strongholds[index].display_name, roundi(config.empty_seconds)], WON_COLOR)
	if _phase == Phase.RUNNING and _show.event.kind == ZonesEventData.Kind.HUNT:
		_finish(true, false)


func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_stop()


func on_boss_requested(_elapsed: float) -> void:
	_stop()


## Chiusi col gigante: fuori non succede più niente.
func on_arena_entered(_index: int) -> void:
	_stop()


# Chi era ancora tenuto fermo dal boss è libero, anche a visita finita.
func _stop() -> void:
	_halt()
	_started = false
	visit_over.emit(true)


## Per le prove e la partita automatica.
func phase() -> Phase:
	return _phase


func current() -> Show:
	return _show if _phase != Phase.IDLE else null


# --- La regia -----------------------------------------------------------------------------

# È ora? Aspetta la fine di un guardiano e delle scene; dentro una roccaforte un po' di meno.
func _consider(sim_delta: float) -> void:
	var event: ZonesEventData = config.events[_next] if _hurried else due()
	if event == null:
		return
	if not _guarded.is_empty() or _busy or _choosing:
		return
	if _inside >= 0 and not _hurried:
		_waited += sim_delta
		if _waited < config.event_patience:
			return
	_waited = 0.0
	if _hurried:
		_next += 1
	_hurried = false
	_acted[event.act] = true
	_call(event)


## L'evento che tocca adesso (null = nessuno): degli atti cominciati e senza ancora il loro, il
## primo del mazzo che ha senso. Se non ne ha nessuno si aspetta.
func due() -> ZonesEventData:
	for event: ZonesEventData in config.events:
		if not _acted.has(event.act) and _is_time(event) and why_not(event).is_empty():
			return event
	return null


# È cominciato il suo atto? Il boss si fa vivo in un momento libero: passato un po' dall'ultimo evento, e
# non a ridosso del prossimo.
func _is_time(event: ZonesEventData) -> bool:
	if event.kind != ZonesEventData.Kind.VISIT:
		return event.act < config.event_times.size() and _clock >= config.event_times[event.act]
	if _clock < config.visit_window.x or _clock > config.visit_window.y or _clock < _ended_at + config.visit_apart:
		return false
	for act: int in config.event_times.size():
		if _acted.has(act) or _clock <= config.event_times[act] - config.visit_apart:
			continue
		# È il momento di un altro: se però di quell'atto non può uscire niente, non lo si aspetta.
		if _clock < config.event_times[act] or config.events.any(func(other: ZonesEventData) -> bool: return other.act == act and other != event and why_not(other).is_empty()):
			return false
	return true


## Perché questo evento non può uscire adesso ("" = può).
func why_not(event: ZonesEventData) -> String:
	match event.kind:
		ZonesEventData.Kind.HUNT:
			return "" if _hunter_home() >= 0 else "Nessun guardiano può uscire a cercarti"
		ZonesEventData.Kind.THIEVES:
			if _relics.is_empty():
				return "Non hai cimeli da rubare"
			if _standing() == 0:
				return "Non ci sono più roccaforti da liberare"
			return "" if _tamer.distance_to(config.lair) > THIEF_LAIR else "Sei troppo vicino alla tana"
		ZonesEventData.Kind.ASSAULT:
			return "" if _besieger() >= 0 else "Nessun esercito è abbastanza grande"
		ZonesEventData.Kind.MOON, ZonesEventData.Kind.STORM:
			return "" if _standing() > 0 else "Non ci sono più eserciti"
		ZonesEventData.Kind.FOG:
			return "" if not _holding.is_empty() else "Nessun guardiano aspetta in casa sua"
		ZonesEventData.Kind.MUSTER:
			return "" if not _holding.is_empty() else "Nessun guardiano resterebbe in casa sua"
		ZonesEventData.Kind.WAR:
			return "" if _find_rivals().x >= 0 else "Non ci sono due eserciti abbastanza grandi, col guardiano in casa"
		ZonesEventData.Kind.COLOSSUS:
			return "" if not _freed.is_empty() else "Non hai ancora roccaforti libere"
		ZonesEventData.Kind.VISIT:
			return "" if _team_size >= 2 else "Serve almeno un compagno in campo"
		ZonesEventData.Kind.CHALLENGE:
			return "" if _team_size >= 2 else "Serve qualcuno che resti a guardare"
		ZonesEventData.Kind.WISPS:
			if _room <= 0:
				return "Non hai un posto libero in squadra"
			return "" if _has_steed else "Nessuno in campo può portarti"
		ZonesEventData.Kind.LAST_NIGHT:
			return "" if event.is_haunted else "L'ultima partita non l'hai persa: non ti aspetta nessuno"
		ZonesEventData.Kind.AWAKENING:
			return "" if _standing() > 0 else "Non ci sono più eserciti"
	return ""


func _call(event: ZonesEventData) -> void:
	_show = Show.new()
	_show.event = event
	_show.total = event.call_seconds
	_show.left = event.call_seconds
	_show.goal = event.goal
	_show.size = event.size
	_show.reward = event.reward
	_stolen = null
	_hinted = false
	_gush.clear()
	match event.kind:
		ZonesEventData.Kind.RALLY:
			_show.at = _rally_spot()
			_show.resting = true
			told.emit("Raduno %s" % ZonesErrands.side_of(_tamer, _show.at), "%d corrotti che dormono: vacci a piedi, in sella li svegli" % event.size, event.color)
			host_called.emit(event, _show.at, _show.size)
		ZonesEventData.Kind.HUNT:
			_target = _hunter_home()
			if _target < 0:
				return  # sono tutte libere: non ha senso
			_show.at = config.strongholds[_target].center
			_show.home = config.strongholds[_target]
			told.emit("Un guardiano ti cerca", "Lascia %s: arriva fra %d secondi" % [_show.home.after(""), roundi(event.call_seconds)], event.color)
		ZonesEventData.Kind.CHARGE:
			_show.at = _plain()
			if _pack <= 0:
				_show.size = config.charge_alone.x
				_show.goal = config.charge_alone.y
			if _standing() == 0:
				_show.reward = "Il gigante parte ferito: %d tacche su %d" % [config.charge_notches, config.giant_stagger]
			told.emit("La grande carica!", "%d corrotti %s%s" % [_show.size, ZonesErrands.side_of(_tamer, _show.at), ": il branco carica con te" if _pack > 0 else ""], event.color)
			host_called.emit(event, _show.at, _show.size)
		ZonesEventData.Kind.TRADER:
			_show.at = _roadside()
			if _gift != null:
				_show.gift = _gift
				_gift = null
				_show.reward = "Ti ridà %s" % _show.gift.display_name
				told.emit("Torna il viandante", "Ha il cimelio che ti avevano rubato: è %s" % ZonesErrands.side_of(_tamer, _show.at), event.color)
				_phase = Phase.CALLING
				_show.phase = _phase
				event_changed.emit(true)
				sound_wanted.emit(call_sound)
				return
			if _relics.is_empty():
				_show.reward = "Non hai cimeli da dare: vi cura, e dice un segreto"
			told.emit("C'è un viandante %s" % ZonesErrands.side_of(_tamer, _show.at), "Se ne va fra un minuto e mezzo", event.color)
		ZonesEventData.Kind.GUSHER:
			_show.at = _rally_spot()
			told.emit("Si apre un filone %s" % ZonesErrands.side_of(_tamer, _show.at), "Esperienza che esce da terra, con %d corrotti in mezzo" % event.size, event.color)
			host_called.emit(event, _show.at, _show.size)
		ZonesEventData.Kind.THIEVES:
			_show.at = _thieves_from()
			told.emit("Arrivano i ladri", "Vogliono un tuo cimelio: sono %d, e corrono" % event.size, event.color)
		ZonesEventData.Kind.ASSAULT:
			_target = _besieger()
			_show.at = config.strongholds[_target].center
			_show.home = config.strongholds[_target]
			_show.size = floori(_armies[_target] * config.assault_share)
			told.emit("Assalto %s!" % _show.home.after("da"), ("Ci sono anche quelli del raduno: in %d, fra %d secondi" if _target == _joined else "Escono in %d: arrivano da due lati fra %d secondi") % [_show.size, roundi(event.call_seconds)], event.color)
			_joined = -1
			host_called.emit(event, _show.at, _show.size)
		ZonesEventData.Kind.MOON:
			_show.at = _tamer
			_show.goal = config.moon_goals[0]
			told.emit("Sorge la luna rossa", "Per un minuto saranno tutti cresciuti", event.color)
		ZonesEventData.Kind.STORM:
			_aim_storm()
			told.emit("Il temporale ti segue", "Portalo su una roccaforte: fra %d secondi si ferma" % roundi(event.call_seconds), event.color)
			storm_called.emit(_tamer, event.call_seconds)
		ZonesEventData.Kind.FOG:
			_aim_fog(_closest_holding())
			told.emit("Sale la nebbia", "Avvicinati %s: fra %d secondi non ti vedranno" % [_show.home.after("a"), roundi(event.call_seconds)], event.color)
		ZonesEventData.Kind.RARE:
			_draw_road()
			_cross = _show.at
			_steps.clear()
			told.emit("Una creatura rara!", "%s passerà %s: tagliale la strada" % [event.line.monster.name_at(0), ZonesErrands.side_of(_tamer, _show.at)], event.color)
		ZonesEventData.Kind.COLOSSUS:
			_target = _closest_freed()
			_show.home = config.strongholds[_target]
			_draw_march(config.strongholds[_target].center)
			told.emit("Arriva il Colosso!", "Marcia %s con %d nemici: è %s" % [_show.home.after("su"), _show.size, ZonesErrands.side_of(_tamer, _show.at)], event.color)
		ZonesEventData.Kind.MUSTER:
			_aim_fog(_closest_holding())
			told.emit("L'ultimo schieramento", "Fra %d secondi escono tutti gli eserciti" % roundi(event.call_seconds), event.color)
		ZonesEventData.Kind.WAR:
			_show.rivals = _find_rivals()
			if _show.rivals.x < 0:
				return  # un guardiano non è ancora tornato a casa: niente guerra
			_show.at = _war_spot(_show.rivals)
			_show.wholes = Vector2i(_armies[_show.rivals.x], _armies[_show.rivals.y])
			told.emit("Guerra fra corrotti", "%s contro %s: si scontrano %s" % [_name_of(_show.rivals.x), _name_of(_show.rivals.y), ZonesErrands.side_of(_tamer, _show.at)], event.color)
			war_called.emit(_show.rivals, _show.at, event.call_seconds)
		ZonesEventData.Kind.VISIT:
			_show.at = _tamer
			told.emit(event.display_name, event.visit.call_line, event.color)
		ZonesEventData.Kind.WISPS:
			wisps_called.emit(event.seconds)
			told.emit("Fuochi fatui", "Sali in sella e seguili: ti portano da qualcuno", event.color)
		ZonesEventData.Kind.STAR:
			_show.at = _open_spot(config.star_near)
			told.emit("Cade una stella %s" % ZonesErrands.side_of(_tamer, _show.at), "Portaci sotto più corrotti che puoi, poi esci", event.color)
			host_called.emit(event, _show.at, _show.size)
		ZonesEventData.Kind.CHALLENGE:
			_show.at = _rally_spot()
			told.emit("Una sfida %s" % ZonesErrands.side_of(_tamer, _show.at), "Fanno cerchio, e non attaccano: ne vogliono uno solo", event.color)
			host_called.emit(event, _show.at, _show.size)
			challenge_called.emit(_show.at)
		ZonesEventData.Kind.LAST_NIGHT:
			_show.at = _open_spot(config.night_near)
			_show.goal = 0
			told.emit(event.display_name, "Qualcuno ti aspetta %s" % ZonesErrands.side_of(_tamer, _show.at), event.color)
			haunt_called.emit(_show.at)
		ZonesEventData.Kind.AWAKENING:
			_aim_awake()
			told.emit("La campana suona da sola", "Fra %d secondi la brughiera si sveglia: vai dove i corrotti sono tanti" % roundi(event.call_seconds), event.color)
			sound_wanted.emit(bell_sound)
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
			told.emit("Il guardiano è qui", "I colpi dei luoghi gli fanno il triplo: portacelo", _show.event.color)
		ZonesEventData.Kind.GUSHER:
			if _show.left <= 0.0 or _tamer.distance_to(_show.at) < config.gusher_opens:
				_begin()
				told.emit("Il filone è aperto!", "Battine %d prima che si svuoti" % _show.goal, _show.event.color)
		ZonesEventData.Kind.THIEVES:
			if _show.left <= 0.0:
				_begin()
				_show.at = _thieves_from()
				host_called.emit(_show.event, _show.at, _show.size)
		ZonesEventData.Kind.ASSAULT:
			if _show.left <= 0.0:
				_begin()
				_show.at = _tamer
				host_sent.emit()
				told.emit("Davanti hanno gli scudi", "Da davanti reggono: prendili di lato, spingili o buttali giù", _show.event.color)
				shaken.emit(config.giant_shake.x)
				sound_wanted.emit(charge_sound)
		ZonesEventData.Kind.MOON:
			if _show.left <= 0.0:
				_begin()
				_defeated_from = _defeated
				moon_changed.emit(true)
				gain_scaled.emit(config.moon_gain)
				_elite_left = config.moon_elite_every
				told.emit("LUNA ROSSA", "Tre premi: a %d, %d e %d battuti" % Array(config.moon_goals), _show.event.color)
				sound_wanted.emit(charge_sound)
				shaken.emit(config.giant_shake.x)
		ZonesEventData.Kind.STORM:
			_aim_storm()
			storm_called.emit(_tamer, maxf(_show.left, 0.0))
			if _show.left <= 0.0:
				_begin()
				_settle_storm()
		ZonesEventData.Kind.FOG:
			_aim_fog(_closest_holding())
			if _show.left <= 0.0:
				_begin()
				fog_changed.emit(true)
				told.emit("NEBBIA", "Ti vedono solo da vicino. Arriva al centro: %s" % _show.home.display_name, _show.event.color)
		ZonesEventData.Kind.RARE:
			if _show.left <= 0.0:
				_begin()
				_show.at = _show.from
				_show.sign = _cross
				_show.total = _show.from.distance_to(_show.to) / config.rare_speed
				_show.left = _show.total
				told.emit("Sta arrivando", "Aspettala dove passa, o segui le sue impronte: %d secondi" % roundi(_show.total), _show.event.color)
		ZonesEventData.Kind.COLOSSUS:
			if _show.left <= 0.0:
				_begin()
				_show.total = _show.from.distance_to(_show.to) / config.colossus_speed
				_show.left = _show.total
				host_called.emit(_show.event, _show.at, _show.size)
				told.emit("Il Colosso è in marcia", "Fra %d secondi è %s" % [roundi(_show.total), _show.home.after("a")], _show.event.color)
				shaken.emit(config.giant_shake.x)
				sound_wanted.emit(charge_sound)
		ZonesEventData.Kind.MUSTER:
			_aim_fog(_closest_holding())
			if _show.left <= 0.0:
				_begin()
				muster_changed.emit(true)
				told.emit("Escono tutti!", "Le roccaforti sono vuote per %s: dentro c'è solo il guardiano" % ("due minuti" if _show.left == 120.0 else "%d secondi" % roundi(_show.left)), _show.event.color)
				sound_wanted.emit(charge_sound)
				shaken.emit(config.giant_shake.x)
		ZonesEventData.Kind.WAR:
			if _show.left <= 0.0:
				_begin()
				_show.fighting = true
				_show.before = _show.fallen
				_worn_at = 0.0
				war_worn.emit(Vector2.ZERO)
				told.emit("Si scontrano!", "Battine %d di una parte sola e aiuti l'altra. O aspetta" % config.war_anger, _show.event.color)
				sound_wanted.emit(charge_sound)
				shaken.emit(config.giant_shake.x)
		ZonesEventData.Kind.VISIT:
			_show.at = _tamer
			if _show.left <= 0.0:
				_begin()
				visit_began.emit(_show.event.visit)
				_show.total = maxf(_show.left, 0.01)
				told.emit(_show.event.display_name, _show.event.visit.start_line, _show.event.color)
		ZonesEventData.Kind.WISPS:
			# Si parte quando si arriva alla prima fiammella (on_trail_entered).
			if _show.left <= 0.0:
				_finish(false)
		ZonesEventData.Kind.STAR:
			if _show.left <= 0.0:
				_begin()
				star_called.emit(_show.at, _show.left, _show.goal)
		ZonesEventData.Kind.CHALLENGE:
			if _tamer.distance_to(_show.at) < config.dare_enter:
				_begin()
				challenge_began.emit()
				told.emit("Vuole %s!" % _show.who, "Combatte uno solo, e nel Focus ci sono solo le sue mosse", _show.event.color)
				sound_wanted.emit(charge_sound)
			elif _show.left <= 0.0:
				_finish(false)
		ZonesEventData.Kind.LAST_NIGHT:
			if _tamer.distance_to(_show.at) < config.night_enter:
				_begin()
				_show.seen = true
				haunt_began.emit()
				told.emit(_show.event.display_name, "Ti presero %s" % _show.event.where if not _show.event.where.is_empty() else "Metti a terra i suoi mostri", _show.event.color)
				sound_wanted.emit(charge_sound)
			elif _show.left <= 0.0:
				_finish(false)
		ZonesEventData.Kind.AWAKENING:
			_aim_awake()
			if _show.left <= 0.0:
				_begin()
				moor_awake_changed.emit(true)
				told.emit("La brughiera è sveglia", "I luoghi colpiscono solo i corrotti: portaceli dentro", _show.event.color)
				sound_wanted.emit(bell_sound)
				shaken.emit(config.giant_shake.x)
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
	if _show.event.walks():
		_run_walker(sim_delta)
		return
	_show.left -= sim_delta
	if _show.event.kind in [ZonesEventData.Kind.WISPS, ZonesEventData.Kind.STAR]:
		_show.left = maxf(_show.left, 0.05)  # finiscono da sé
		return
	if _show.event.kind == ZonesEventData.Kind.CHALLENGE:
		if _show.left <= 0.0:
			challenge_time_over.emit()
		return
	if _show.event.kind == ZonesEventData.Kind.WAR:
		_run_war()
		return
	if _show.event.kind == ZonesEventData.Kind.AWAKENING:
		_aim_awake()
	if _show.event.kind == ZonesEventData.Kind.STORM and _target >= 0 and _inside == _target:
		_show.count = 1
	if _show.event.kind == ZonesEventData.Kind.MOON:
		_call_elites(sim_delta)
	if _show.event.kind == ZonesEventData.Kind.GUSHER:
		_forget_gush(sim_delta)
	if _show.event.kind == ZonesEventData.Kind.FOG and _show.count == 0:
		_aim_fog(_closest_holding())
	if _show.event.kind == ZonesEventData.Kind.MUSTER:
		_aim_muster()
		if _standing() == 0:
			_finish(true)
			return
	if _show.event.kind == ZonesEventData.Kind.ASSAULT and _tamer.distance_to(_show.at) > config.assault_leave:
		_finish(false)
	elif _show.left <= 0.0:
		# La luna: conta il premio per il duello, gli altri sono già arrivati.
		_finish(_show.event.kind in [ZonesEventData.Kind.CHARGE, ZonesEventData.Kind.MOON, ZonesEventData.Kind.STORM, ZonesEventData.Kind.FOG, ZonesEventData.Kind.MUSTER] and (_show.step >= 2 if _show.event.kind == ZonesEventData.Kind.MOON else _show.count >= _show.goal))


# La guerra: o si sceglie chi perde battendone un po' di una parte sola, o si aspetta che si
# consumino e si colpisce chi resta. Colpirne tanti di tutte e due le fa smettere.
func _run_war() -> void:
	var far: float = _tamer.distance_to(_show.at)
	if not _show.fighting:
		if _show.count >= _show.goal:
			_finish(true)
		elif _show.left <= 0.0:
			_finish(false)
		return
	var gone: float = clampf(1.0 - _show.left / _show.total, 0.0, 1.0)
	_widen(_show.left > 0.0 and far < config.war_watch and far > config.war_notice)
	if _show.picked >= 0:
		_run_ruin(gone)
		return
	war_worn.emit(Vector2(gone, gone))
	var fallen: Vector2i = _show.fallen - _show.before
	var least: int = mini(fallen.x, fallen.y)
	var most: int = maxi(fallen.x, fallen.y)
	if _show.left <= 0.0 or least >= config.war_anger:
		_break_war(_show.left > 0.0)
	elif most >= config.war_anger and most >= least * 2:
		_show.picked = 0 if fallen.x > fallen.y else 1
		_worn_at = gone
		war_picked.emit(_show.picked)
		told.emit("Aiuti %s" % config.strongholds[_show.rivals[1 - _show.picked]].after(""), "Combattete insieme contro %s" % config.strongholds[_show.rivals[_show.picked]].after(""), _show.event.color)
		sound_wanted.emit(call_sound)


# Solo chi è stato scelto perde ancora, fino a restare in pochi.
func _run_ruin(gone: float) -> void:
	var end: float = (1.0 - config.war_ruin) / (1.0 - config.war_keeps)
	var ruin: float = lerpf(_worn_at, end, inverse_lerp(_worn_at, 1.0, gone) if _worn_at < 1.0 else 1.0)
	war_worn.emit(Vector2(ruin, _worn_at) if _show.picked == 0 else Vector2(_worn_at, ruin))
	if _show.left <= 0.0 or _armies[_show.rivals[_show.picked]] <= _ruined_army():
		_finish(true)


func _ruined_army() -> int:
	return ceili(_show.wholes[_show.picked] * config.war_ruin)


func _break_war(angry: bool) -> void:
	_widen(false)
	_show.fighting = false
	war_broken.emit()
	_show.total = config.war_after
	_show.left = config.war_after
	_show.goal = mini(_show.goal, _show.fielded.x + _show.fielded.y)
	var how: String = "Restano in %d: battine %d in %d secondi" % [_show.fielded.x + _show.fielded.y, _show.goal, roundi(config.war_after)]
	told.emit("Ce l'hanno con te!" if angry else "Sono allo stremo", how, _show.event.color)
	sound_wanted.emit(call_sound)


func _widen(wide: bool) -> void:
	if wide != _wide:
		_wide = wide
		camera_widened.emit(config.war_camera if wide else 1.0)


func _name_of(k: int) -> String:
	return config.strongholds[k].display_name


# Va per la sua strada, vista o no: chi la rallenta o la stende guadagna tempo.
func _run_walker(sim_delta: float) -> void:
	var is_rare: bool = _show.event.kind == ZonesEventData.Kind.RARE
	var speed: float = config.rare_speed if is_rare else config.colossus_speed
	if not _walker_seen:
		_show.at = _show.at.move_toward(_show.to, speed * sim_delta)
		if _tamer.distance_to(_show.at) < config.elite_wake:
			(rare_wanted if is_rare else colossus_wanted).emit(_show.event.line, _show.at, _show.to, _show.life)
	if is_rare:
		_aim_trail()
	else:
		_show.seen = _walker_seen
		host_led.emit(_show.at)
	_show.left = _show.at.distance_to(_show.to) / speed
	if _show.at.distance_to(_show.to) < ROAD_END:
		_finish(false)


# Dove portano i segni: da vicino su di lei; prima che passi, dove passerà; poi sulle sue impronte.
func _aim_trail() -> void:
	if _steps.is_empty() or _steps[-1].distance_to(_show.at) >= config.rare_step * 2.0:
		_steps.append(_show.at)
	_show.passed = _show.passed or _show.from.distance_to(_show.at) >= _show.from.distance_to(_cross)
	_show.seen = _walker_seen and _tamer.distance_to(_show.at) < config.rare_seen
	_show.guided = false
	if _show.seen:
		_show.sign = Vector2.INF
	elif not _show.passed:
		_show.sign = _cross
	else:
		var near: Vector2 = _steps[0]
		for step: Vector2 in _steps:
			if _tamer.distance_squared_to(step) < _tamer.distance_squared_to(near):
				near = step
		_show.sign = near
		_show.guided = _tamer.distance_to(near) < config.rare_trail


# I ladri sono scappati col cimelio: dopo un po' il viandante lo riporta. Non conta come evento.
func _owe(sim_delta: float) -> void:
	if _owed == null or _phase != Phase.IDLE:
		return
	_owed_left -= sim_delta
	if _owed_left > 0.0 or not _guarded.is_empty() or _busy or _choosing or _inside >= 0 or due() != null:
		return
	for event: ZonesEventData in config.events:
		if event.kind == ZonesEventData.Kind.TRADER:
			_gift = _owed
			_owed = null
			_call(event)
			return
	_owed = null


## Quanti livelli restano nel filone.
func gusher_left() -> float:
	return config.gusher_levels * maxf(_show.left / _show.total, 0.0)


# Tanti caduti insieme: il filone risale, e con lui il suo tempo.
func _raise_gusher(fallen: int) -> void:
	_gush.append(Vector2(config.gusher_together_seconds, fallen))
	var together: int = 0
	for some: Vector2 in _gush:
		together += int(some.y)
	var times: int = together / config.gusher_together
	if times <= 0:
		return
	_gush.clear()
	_gush.append(Vector2(config.gusher_together_seconds, together % config.gusher_together))
	var per_level: float = _show.total / config.gusher_levels
	_show.left = maxf(minf(_show.left + config.gusher_rise * per_level * times, config.gusher_most * per_level), _show.left)
	_hint("Il filone risale!", "Ogni %d caduti insieme ne esce un po' di più" % config.gusher_together)


func _forget_gush(sim_delta: float) -> void:
	for n: int in range(_gush.size() - 1, -1, -1):
		_gush[n].x -= sim_delta
		if _gush[n].x <= 0.0:
			_gush.remove_at(n)


# --- La luna rossa ------------------------------------------------------------------------

func _moon_prize(step: int) -> void:
	match step:
		0:
			_show.left += config.moon_more
			tamer_healed.emit(1.0)
			squad_healed.emit()
			told.emit("Tutti sani", "E la luna dura %d secondi in più" % roundi(config.moon_more), WON_COLOR)
		1:
			_show.left += config.moon_more
			all_out_gifted.emit()
			told.emit("All-Out pieno per il duello!", "Da adesso arrivano gli élite", WON_COLOR)
		2:
			levels_shared.emit(config.moon_levels)
			told.emit("%s a tutta la squadra" % levels_text(config.moon_levels), "Hai preso tutto quello che la luna aveva", WON_COLOR)
	_show.total = maxf(_show.total, _show.left)


func _call_elites(sim_delta: float) -> void:
	if _show.step < 2:
		return
	_elite_left -= sim_delta
	if _elite_left <= 0.0:
		_elite_left = config.moon_elite_every
		elite_wanted.emit(_show.event.line)


# --- La brughiera sveglia --------------------------------------------------------------------

# Il luogo con un esercito ancora in piedi più vicino: lì dentro ce ne sono tanti.
func _aim_awake() -> void:
	_target = _inside if _inside >= 0 and not _freed.has(_inside) else _closest_standing()
	_show.home = config.strongholds[_target] if _target >= 0 else null
	_show.at = _show.home.center if _show.home != null else _tamer


# --- Il temporale ---------------------------------------------------------------------------

# Dove si fermerebbero le nuvole adesso: la roccaforte più vicina, se è abbastanza vicina.
func _aim_storm() -> void:
	_target = _closest_standing()
	_show.home = config.strongholds[_target] if _target >= 0 else null
	_show.at = _show.home.center if _show.home != null else _tamer
	_show.close = _show.home != null and _show.home.depth(_tamer) < config.storm_grab


func _settle_storm() -> void:
	shaken.emit(config.giant_shake.x)
	if not _show.close:
		_target = -1
		_show.home = null
		_show.at = _tamer
		told.emit("Le nuvole si fermano qui", "Sopra di te: esperienza doppia, e fulmini", _show.event.color)
		return
	storm_called.emit(_show.at, config.storm_settle)
	army_thinned.emit(_target, config.storm_keeps)
	told.emit("Fulmini %s!" % _show.home.after("su"), "Il %d%% dell'esercito in meno: entra ora, l'esperienza è doppia" % roundi((1.0 - config.storm_keeps) * 100.0), _show.event.color)


# Il viandante a portata di mano: un patto da stringere passa prima.
func _check_prompt() -> void:
	var now: bool = _phase != Phase.IDLE and _show.event.kind == ZonesEventData.Kind.TRADER and not _choosing and not _busy \
			and not _pact_near and _tamer.distance_to(_show.at) <= config.trader_reach
	if now != _prompt:
		_prompt = now
		trader_prompt_changed.emit(now)


func _deal() -> void:
	if _show.gift != null:
		relic_brought.emit()
		_finish(true)
	elif _relics.is_empty():
		_cure("Non hai cimeli da dargli: vi rimette in sesto")
		secret_wanted.emit()
		_finish(true)
	else:
		trade_wanted.emit()


func _cure(why: String) -> void:
	tamer_healed.emit(1.0)
	squad_healed.emit()
	told.emit("Tutti sani", why, WON_COLOR)


func _finish(won: bool, tells: bool = true) -> void:
	var event: ZonesEventData = _show.event
	var ran: bool = _phase == Phase.RUNNING
	_phase = Phase.IDLE
	_ended_at = _clock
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
		ZonesEventData.Kind.TRADER:
			if not won:
				told.emit("Il viandante se ne va", "Ha ripreso la strada" if _show.gift == null else "Il cimelio torna con una roccaforte libera", LOST_COLOR)
		ZonesEventData.Kind.GUSHER:
			host_left.emit(false)
			if won:
				told.emit("Il filone è tuo!", "%s a tutta la squadra" % levels_text(gusher_left()), WON_COLOR)
				levels_shared.emit(gusher_left())
			else:
				told.emit("Il filone si è svuotato", "Non è rimasto niente", LOST_COLOR)
		ZonesEventData.Kind.THIEVES:
			loot_carried.emit(null)
			host_left.emit(false)
			_settle_theft(won)
		ZonesEventData.Kind.ASSAULT:
			host_left.emit(not won)
			if won:
				told.emit("Assalto respinto!", "%s: resta mezza vuota" % _show.home.display_name, WON_COLOR)
			else:
				told.emit("Rientrano %s" % _show.home.after("a"), "Sono stanchi: un quarto in meno", LOST_COLOR)
		ZonesEventData.Kind.MOON:
			if ran:
				_end_moon()
			told.emit("La luna rossa tramonta", "Il duello comincerà con l'All-Out pieno" if won else "Il duello comincerà come sempre", WON_COLOR if won else LOST_COLOR)
		ZonesEventData.Kind.STORM:
			storm_released.emit()
			told.emit("Il temporale riparte", "Le nuvole riprendono la loro strada", event.color)
		ZonesEventData.Kind.FOG:
			fog_changed.emit(false)
			told.emit("La nebbia si alza", "Adesso ti vedono" if _inside >= 0 else "Le roccaforti vedono di nuovo lontano", event.color)
		ZonesEventData.Kind.MUSTER:
			if ran:
				muster_changed.emit(false)
			if _standing() > 0:
				told.emit("Gli eserciti rientrano", "Fra %d secondi le roccaforti sono di nuovo piene" % roundi(config.muster_seconds), LOST_COLOR)
		ZonesEventData.Kind.WAR:
			_end_war(won)
		ZonesEventData.Kind.VISIT:
			visit_over.emit(false)
			told.emit(event.visit.won_line if won else event.visit.lost_line, event.reward if won else event.visit.lost_more, WON_COLOR if won else LOST_COLOR)
			if won:
				visit_won.emit()
		ZonesEventData.Kind.WISPS:
			wisps_over.emit(false)
			if won:
				told.emit("Viene con te", "Le altre due si sono svegliate, e sono scappate", WON_COLOR)
			else:
				told.emit("Le luci si sono spente", "Dove portavano non lo sai", LOST_COLOR)
		ZonesEventData.Kind.STAR:
			star_over.emit()
			host_left.emit(false)
			if not ran:
				pass
			elif won:
				told.emit("%d in un colpo solo!" % _show.count, "Esperienza doppia, e il Focus è pieno", WON_COLOR)
			elif _show.count > 0:
				told.emit("%d in un colpo solo" % _show.count, "Esperienza doppia. Con %d si riempiva anche il Focus" % _show.goal, WON_COLOR)
			else:
				told.emit("È caduta", "Sotto non c'era nessuno", LOST_COLOR)
		ZonesEventData.Kind.CHALLENGE:
			challenge_over.emit()
			if won:
				host_left.emit(false)
				told.emit("%s ha vinto la sfida!" % _show.who, "Sale di %d livelli, e gli altri se ne vanno" % config.dare_levels, WON_COLOR)
			elif ran:
				ring_broken.emit()
				told.emit("La sfida è persa", "%s: il cerchio si rompe, attaccano tutti" % _show.who, LOST_COLOR)
			else:
				host_left.emit(false)
				told.emit("Il cerchio si scioglie", "Nessuno ha accettato la sfida", LOST_COLOR)
		ZonesEventData.Kind.LAST_NIGHT:
			haunt_over.emit()
			if won:
				_show.event.is_haunted = false  # battuto: non torna più
				told.emit("Sono liberi", "Uno di loro può venire con te: stringi il patto" if _show.size > 0 else "Quelle creature le hai già: %s a tutta la squadra" % ZonesMapFacts.low(levels_text(config.night_levels)), WON_COLOR)
			else:
				told.emit("Se ne va", "Tornerà, finché non lo batti o non vinci" if ran else "Non gli sei andato incontro", LOST_COLOR)
		ZonesEventData.Kind.AWAKENING:
			if ran:
				moor_awake_changed.emit(false)
			if won:
				moor_tamed.emit()
				told.emit("La brughiera è con te", "I luoghi non ti colpiscono più, e gli eserciti calano da soli", WON_COLOR)
			else:
				told.emit("La brughiera si riaddormenta", "Ne ha battuti %d su %d" % [_show.count, _show.goal], LOST_COLOR)
		ZonesEventData.Kind.RARE:
			if won:
				told.emit("%s è a terra!" % event.line.monster.name_at(0), "Stringi il patto: la passiva la scegli tu", WON_COLOR)
			else:
				_dismiss_walker()
				told.emit("La creatura rara se ne va", "È uscita dalla mappa", LOST_COLOR)
		ZonesEventData.Kind.COLOSSUS:
			if won:
				host_left.emit(false)
				told.emit("Il Colosso è a terra!", "Stringi il patto: arriva già allo stadio 3", WON_COLOR)
			else:
				_dismiss_walker()
				stronghold_seized.emit(_target, event.line, _show.life)
				shaken.emit(config.giant_shake.x)
	event_shown.emit(null)
	event_changed.emit(false)
	if _show.gift == null:
		event_finished.emit(event, won)


# Chi resta torna a casa. Lasciati stare, chi ne ha di più si prende gli altri.
func _end_war(won: bool) -> void:
	var rivals: Vector2i = _show.rivals
	if _show.picked >= 0:
		var ruined: int = rivals[_show.picked]
		var helped: int = rivals[1 - _show.picked]
		_widen(false)
		war_broken.emit()
		war_ended.emit(true, helped, -1)
		told.emit("%s: un esercito a pezzi" % _name_of(ruined), "Ne restano %d. Con te ha vinto %s" % [_armies[ruined], config.strongholds[helped].after("")], WON_COLOR)
		return
	if won:
		war_ended.emit(true, -1, -1)
		told.emit("Hanno perso tutti e due!", "%s: %d. %s: %d. I guardiani sono feriti" % [_name_of(rivals.x), _armies[rivals.x], _name_of(rivals.y), _armies[rivals.y]], WON_COLOR)
		return
	var first: bool = _show.fielded.x >= _show.fielded.y
	var winner: int = rivals.x if first else rivals.y
	var loser: int = rivals.y if first else rivals.x
	var taken: int = _show.fielded.y if first else _show.fielded.x
	war_ended.emit(false, winner, loser)
	told.emit("Ha vinto %s" % _name_of(winner), "Si prende i %d superstiti di %s" % [taken, _name_of(loser)], LOST_COLOR)


## "2,4 livelli", "un livello": come si scrive.
static func levels_text(levels: float) -> String:
	var text: String = ("%.1f" % levels).replace(".", ",").trim_suffix(",0")
	return "Un livello" if text == "1" else "%s livelli" % text


func _settle_theft(won: bool) -> void:
	if won:
		told.emit("Ladri presi!", "%s torna, e si alza un altare" % _stolen.display_name if _stolen != null else "Avevano un cimelio: si alza un altare", WON_COLOR)
		loot_won.emit()
	elif _stolen != null:
		_owed = _stolen
		_owed_left = config.trader_returns
		told.emit("Sono arrivati alla tana", "%s resta spento finché liberi una roccaforte" % _stolen.display_name, LOST_COLOR)
	else:
		told.emit("I ladri rinunciano", "Non hanno preso niente", LOST_COLOR)


func _end_moon() -> void:
	moon_changed.emit(false)
	gain_scaled.emit(1.0)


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
		if _show.event.kind == ZonesEventData.Kind.MOON and _phase == Phase.RUNNING:
			_end_moon()
		if _show.event.kind == ZonesEventData.Kind.STORM:
			storm_released.emit()
		if _show.event.kind == ZonesEventData.Kind.FOG:
			fog_changed.emit(false)
		if _show.event.kind == ZonesEventData.Kind.MUSTER and _phase == Phase.RUNNING:
			muster_changed.emit(false)
		if _show.event.kind == ZonesEventData.Kind.WAR:
			_widen(false)
			war_broken.emit()
			war_ended.emit(false, -1, -1)
		if _show.event.walks():
			_dismiss_walker()
		if _show.event.kind == ZonesEventData.Kind.VISIT:
			visit_over.emit(true)
		if _show.event.kind == ZonesEventData.Kind.WISPS:
			wisps_over.emit(true)
		if _show.event.kind == ZonesEventData.Kind.STAR:
			star_over.emit()
		if _show.event.kind == ZonesEventData.Kind.CHALLENGE:
			challenge_over.emit()
		if _show.event.kind == ZonesEventData.Kind.LAST_NIGHT:
			haunt_over.emit()
		if _show.event.kind == ZonesEventData.Kind.AWAKENING:
			moor_awake_changed.emit(false)
		if _show.event.kind != ZonesEventData.Kind.HUNT:
			host_left.emit(false)
		if _show.event.kind == ZonesEventData.Kind.THIEVES:
			loot_carried.emit(null)
		_phase = Phase.IDLE
		_ended_at = _clock
		_check_prompt()
		event_shown.emit(null)
		event_changed.emit(false)


func _dismiss_walker() -> void:
	_walker_seen = false
	walker_dismissed.emit()


# --- I posti ------------------------------------------------------------------------------

func _standing() -> int:
	var count: int = 0
	for amount: int in _armies:
		count += 1 if amount > 0 else 0
	return count


# Chi si fa la guerra: due roccaforti col guardiano in casa e abbastanza nemici, che si scontrino
# non troppo lontano dal domatore ((-1, -1) = non ci sono).
func _find_rivals() -> Vector2i:
	var best: Vector2i = Vector2i(-1, -1)
	var best_far: float = INF
	for i: int in _holding:
		for j: int in _holding:
			if i >= j or i == _inside or j == _inside or mini(_armies[i], _armies[j]) < config.war_least:
				continue
			var one: Vector2 = config.strongholds[i].center
			var other: Vector2 = config.strongholds[j].center
			var far: float = _tamer.distance_to(one.lerp(other, 0.5)) + one.distance_to(other) * WAR_APART
			if far < best_far:
				best_far = far
				best = Vector2i(i, j)
	return best


# A metà strada, o lì di lato se in mezzo c'è un luogo.
func _war_spot(rivals: Vector2i) -> Vector2:
	var one: Vector2 = config.strongholds[rivals.x].center
	var other: Vector2 = config.strongholds[rivals.y].center
	var middle: Vector2 = one.lerp(other, 0.5)
	for n: int in WAR_TRIES:
		var spot: Vector2 = middle + one.direction_to(other).orthogonal() * WAR_STEP * ceilf(n * 0.5) * (1.0 if n % 2 == 0 else -1.0)
		if spot.distance_to(config.lair) > config.lair_radius + WAR_CLEAR and config.places.all(func(place: StrongholdData) -> bool: return place.depth(spot) > WAR_CLEAR):
			return spot
	return middle


# Il guardiano più vicino che aspetta ancora in casa sua (-1 = nessuno).
func _hunter_home() -> int:
	var best: int = -1
	for k: int in _holding:
		if k != _inside and (best < 0 or _tamer.distance_to(config.strongholds[k].center) < _tamer.distance_to(config.strongholds[best].center)):
			best = k
	return best


# Come sopra, ma va bene anche quella in cui si è: per la nebbia.
func _closest_holding() -> int:
	var best: int = -1
	for k: int in _holding:
		if best < 0 or _tamer.distance_to(config.strongholds[k].center) < _tamer.distance_to(config.strongholds[best].center):
			best = k
	return best


# La roccaforte libera più vicina, dove marcia il Colosso.
func _closest_freed() -> int:
	var best: int = -1
	for k: int in _freed:
		if best < 0 or _tamer.distance_to(config.strongholds[k].center) < _tamer.distance_to(config.strongholds[best].center):
			best = k
	return best


# L'ultimo schieramento porta al guardiano già uscito, o al prossimo che aspetta.
func _aim_muster() -> void:
	_show.fighting = false
	for k: int in _guarded:
		if not _freed.has(k):
			_aim_fog(k)
			_show.fighting = true
			return
	_aim_fog(_closest_holding())


# La nebbia (e l'ultimo schieramento) porta qui (-1 = resta dov'era).
func _aim_fog(index: int) -> void:
	if index < 0:
		return
	_target = index
	_show.at = config.strongholds[index].center
	_show.home = config.strongholds[index]


# La roccaforte più vicina che ha ancora un esercito, anche quella in cui si è (-1 = nessuna).
func _closest_standing() -> int:
	var best: int = -1
	for k: int in _armies.size():
		if _armies[k] > 0 and (best < 0 or _tamer.distance_to(config.strongholds[k].center) < _tamer.distance_to(config.strongholds[best].center)):
			best = k
	return best


# L'esercito che può mandarne fuori metà (-1 = nessuno), non quello di dove si è: quello ingrossato dal
# raduno lasciato andare, se no il più vicino.
func _besieger() -> int:
	var best: int = -1
	if _joined >= 0 and _joined != _inside and _armies[_joined] * config.assault_share >= _assault_goal():
		return _joined
	for k: int in _armies.size():
		if k == _inside or _armies[k] * config.assault_share < _assault_goal():
			continue
		if best < 0 or _tamer.distance_to(config.strongholds[k].center) < _tamer.distance_to(config.strongholds[best].center):
			best = k
	return best


func _assault_goal() -> int:
	for event: ZonesEventData in config.events:
		if event.kind == ZonesEventData.Kind.ASSAULT:
			return event.goal
	return 0


# I ladri vengono dalla parte della tana, dove poi scapperanno.
func _thieves_from() -> Vector2:
	return _tamer + _tamer.direction_to(config.lair) * config.thief_from


# Un punto su un sentiero, a una distanza giusta, fuori dai luoghi e lontano dalle attività.
func _roadside() -> Vector2:
	var good: PackedVector2Array = PackedVector2Array()
	var best: Vector2 = _rally_spot()
	var best_far: float = INF
	for path: Vector4 in config.paths:
		var from: Vector2 = Vector2(path.x, path.y)
		var to: Vector2 = Vector2(path.z, path.w)
		var steps: int = maxi(floori(from.distance_to(to) / ROAD_STEP), 1)
		for n: int in range(1, steps):
			var spot: Vector2 = from.lerp(to, float(n) / steps)
			var far: float = _tamer.distance_to(spot)
			if far < config.rally_near.x or not _is_clear(spot) or _in_a_place(spot) or _by_an_altar(spot):
				continue
			if far <= config.rally_near.y:
				good.append(spot)
			if far < best_far:
				best_far = far
				best = spot
	return best if good.is_empty() else good[_rng.randi() % good.size()]


# La strada della creatura rara: dritta, da un bordo all'altro, e passa a una distanza giusta dal
# domatore (lì è l'incontro). La migliore fra tante: fuori dai luoghi, lunga il giusto, con
# abbastanza strada prima e dopo.
func _draw_road() -> void:
	var least: float = INF
	for n: int in ROAD_TRIES:
		var meet: Vector2 = _tamer + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(config.rare_near.x, config.rare_near.y)
		if not config.roam_area().has_point(meet) or (map_shape != null and not map_shape.is_free(meet, false)):
			continue
		var way: Vector2 = Vector2.from_angle(_rng.randf() * TAU)
		var from: Vector2 = _to_edge(meet, -way)
		var to: Vector2 = _to_edge(meet, way)
		var road: float = from.distance_to(to)
		var fault: float = maxf(config.rare_road.x - road, 0.0) + maxf(road - config.rare_road.y, 0.0)
		fault += maxf(ROAD_BEFORE - from.distance_to(meet), 0.0) + maxf(ROAD_AFTER - meet.distance_to(to), 0.0)
		var steps: int = ceili(road / ROAD_STEP)
		for k: int in steps + 1:
			fault += ROAD_STEP * 2.0 if _in_the_way(from.lerp(to, float(k) / steps)) else 0.0
		if fault < least:
			least = fault
			_show.at = meet
			_show.from = from
			_show.to = to


# La strada del Colosso fino a questo punto: lunga quanto dura l'evento, meglio se dalla parte della
# tana, dentro la mappa e fuori dalle roccaforti ancora in piedi.
func _draw_march(goal: Vector2) -> void:
	var home: float = (config.lair - goal).angle()
	var road: float = config.colossus_speed * _show.event.seconds
	var area: Rect2 = config.roam_area()
	var least: float = INF
	for n: int in MARCH_TRIES:
		var angle: float = home + TAU * n / MARCH_TRIES
		var from: Vector2 = goal + Vector2.from_angle(angle) * road
		var fault: float = absf(angle_difference(home, angle)) * MARCH_ASIDE
		var kept: Vector2 = from.clamp(area.position, area.end)
		fault += maxf(absf(from.x - kept.x), absf(from.y - kept.y)) * ROAD_STEP
		if map_shape != null:
			kept = map_shape.clipped(goal, kept)
			fault += (road - goal.distance_to(kept)) * ROAD_STEP
			from = kept
		var steps: int = ceili(road / ROAD_STEP)
		for k: int in steps + 1:
			fault += ROAD_STEP * 2.0 if _in_the_way(from.lerp(goal, float(k) / steps)) else 0.0
		if fault < least:
			least = fault
			_show.from = kept
	_show.at = _show.from
	_show.to = goal


func _to_edge(from: Vector2, way: Vector2) -> Vector2:
	var far: float = INF
	var area: Rect2 = config.roam_area()
	for axis: int in 2:
		if absf(way[axis]) > 0.001:
			far = minf(far, ((area.end if way[axis] > 0.0 else area.position)[axis] - from[axis]) / way[axis])
	return from + way * far if map_shape == null else map_shape.clipped(from, from + way * far)


# Dove non si può inseguirla in sella: una roccaforte ancora in piedi, o la tana.
func _in_the_way(spot: Vector2) -> bool:
	for k: int in config.strongholds.size():
		if (k >= _armies.size() or _armies[k] > 0) and config.strongholds[k].depth(spot) < ROAD_CLEAR:
			return true
	return spot.distance_to(config.lair) < config.lair_radius + ROAD_CLEAR


func _in_a_place(spot: Vector2) -> bool:
	for place: StrongholdData in config.places:
		if place.depth(spot) < TRADER_CLEAR:
			return true
	return spot.distance_to(config.lair) < config.lair_radius + TRADER_CLEAR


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


# In campo aperto, a questa distanza dal domatore: fuori dai luoghi e lontano da attività e altari.
func _open_spot(near: Vector2) -> Vector2:
	for n: int in ROAD_TRIES:
		var spot: Vector2 = _tamer + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(near.x, near.y)
		if config.roam_area().grow(-config.star_radius).has_point(spot) and not _in_a_place(spot) and _is_clear(spot) and (map_shape == null or map_shape.is_free(spot, false)):
			return spot
	return _rally_spot()


# Il viandante e un altare si usano tutti e due con E.
func _by_an_altar(spot: Vector2) -> bool:
	return _altars.any(func(altar: ZonesAltars.Altar) -> bool: return altar.at.distance_to(spot) < config.altar_room)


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
