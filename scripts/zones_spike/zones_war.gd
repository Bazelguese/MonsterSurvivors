class_name ZonesWar
extends Node
## Gli eserciti della prova sulla brughiera (docs/PIANO_ZONE.md): ogni roccaforte
## ha un numero che scende solo quando la squadra batte qualcuno. In campo c'è solo
## una parte dell'esercito, e solo se il domatore è vicino: i posti vuoti si
## riempiono dal numero. Pattuglie e colonne sono bande che marciano: le pattuglie
## fanno parte dell'esercito della loro roccaforte, una colonna si aggiunge a quello
## della roccaforte in cui arriva. Chi crea, muove e conta i nemici è ZonesHorde.

## Per l'orda: nascano nemici in questi posti (rispetto al centro della banda);
## attacchino o tengano il posto; il centro di una banda in marcia; due bande unite.
signal band_wanted(band: int, center: Vector2, posts: PackedVector2Array, element: TypeData, share: float, stage_two_share: float)
signal band_ordered(band: int, attacks: bool)
signal band_moved(band: int, center: Vector2)
signal band_merged(from: int, to: int)
## Il numero di ogni esercito, nell'ordine delle roccaforti (0 = libera).
signal armies_changed(armies: PackedInt32Array)
## Si è entrati in una roccaforte ancora nemica, o se ne è usciti.
signal stronghold_entered(index: int)
signal stronghold_left(index: int)
## Il guardiano è caduto: la roccaforte è libera.
signal stronghold_freed(index: int)
## Il Colosso se l'è ripresa: ci sono tanti nemici.
signal stronghold_retaken(index: int, size: int)
## Il domatore è su terra nemica (dentro una roccaforte non libera).
signal hostile_ground_changed(hostile: bool)
## Una colonna parte dalla tana verso una roccaforte; è arrivata, e quanti erano.
signal column_departed(target: int, size: int)
signal column_arrived(target: int, size: int)
## Chi era di una roccaforte caduta passa a questi gruppi (al massimo tanti per gruppo),
## che si radunano in questi punti; una banda si disperde e basta.
signal band_routed(from: int, bands: PackedInt32Array, gathers: PackedVector2Array, sizes: PackedInt32Array)
signal band_scattered(band: int)
## I fuggiaschi partono verso queste roccaforti; un gruppo è stato fermato; è arrivato,
## e la roccaforte ha tanti nemici in più.
## (each: quanti nemici porta ogni gruppo che arriva).
signal fugitives_left(targets: PackedInt32Array, each: int)
signal fugitives_stopped(target: int)
signal alarm_raised(target: int, amount: int)
## Le bande in marcia, per la mappa: dove, quanti (dei fuggiaschi, quanti ne mancano
## per fermarli), e che cosa sono (Kind).
signal marchers_changed(centers: PackedVector2Array, sizes: PackedInt32Array, kinds: PackedByteArray)
signal told(what: String, more: String, color: Color)
## Le guardie delle attività (ZonesErrands): quante ne restano, e se combattono col domatore.
signal guards_changed(errand: int, left: int)
signal guards_alerted(errand: int, active: bool)
## Il gruppo di un evento (ZonesEvents), da contare uno per uno; durante la grande carica
## tutte le altre bande spariscono.
signal host_set(band: int)
## Il gruppo di un Raduno è tutto di una linea: quale (null = no). Arriva subito dopo host_set.
signal host_line_set(line: MonsterData)
## Il raduno: questa banda dorme; la sella l'ha svegliata. Lasciato andare, è arrivato in questa
## roccaforte. L'assalto: i più vicini di questa banda hanno lo scudo.
signal band_rested(band: int)
signal band_roused(band: int)
signal host_joined(index: int)
signal band_shielded(band: int, many: int)
signal field_cleared(but: int)
## I ladri e la luna rossa: chi è di questa banda corre così e non fa male; il gruppo si
## muove, ha raggiunto il domatore, è arrivato alla tana.
signal band_hurried(band: int, speed: float)
signal host_moved(center: Vector2)
signal host_reached
signal host_escaped
## L'ultimo schieramento: di quali roccaforti l'esercito è fuori casa (davanti alla tana, o in viaggio).
signal aways_changed(indexes: PackedInt32Array)
## La guerra fra corrotti: per l'orda, chi va a combattere, chi smette e se la prende col domatore,
## le due bande si danno un colpo e ne cadono tanti per parte; il botto; quanti ne restano fuori
## casa; quanti ne ha battuti la squadra.
signal band_warring(band: int)
signal band_settled(band: int)
signal bands_clashed(bands: Vector2i, at: Vector2, way: Vector2, falls: Vector2i)
signal clash_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: TechniqueData.Vfx)
signal warriors_changed(left: Vector2i)
signal warriors_beaten(fallen: Vector2i)
## Per l'orda: la squadra non fa più male a questa banda, combatte con lei (-1 = nessuna).
signal band_helped(band: int)
## La sfida: questa banda fa cerchio e guarda (-1 = il cerchio è rotto).
signal band_ringed(band: int)

@export var config: ZonesConfig

## RANKS: un esercito schierato davanti alla tana; LEAVERS: chi si vede uscire, o tornare a casa;
## WARRIORS: chi è uscito a combattere un altro esercito.
enum Kind { PATROL, COLUMN, FUGITIVES, SCATTERED, GUARD, HOST, AMBUSH, RANKS, LEAVERS, WARRIORS }

const FIRST_COLUMN: int = 100
## Quante volte si cerca un posto fuori dallo schermo prima di accontentarsi.
const SPOT_TRIES: int = 14
## Quanto deve stare fuori dallo schermo chi arriva (unità).
const VIEW_MARGIN: float = 2.5
## Le guardie di rincalzo nascono fino a tanto oltre il loro posto.
const GUARDS_BEYOND: float = 24.0
## Il gruppo di un evento si vede da più lontano, e i rincalzi nascono fino a tanto oltre il campo.
const HOST_WAKE: float = 14.0
const HOST_BEYOND: float = 6.0
const MARCHERS_EVERY: float = 0.25
const COLUMN_COLOR: Color = Color(1.0, 0.62, 0.3)
const FOG_COLOR: Color = Color(0.72, 0.84, 0.88)
## Un'imboscata non esce a ridosso di una roccaforte nemica.
const AMBUSH_CLEAR: float = 8.0
const BELL_COLOR: Color = Color(1.0, 0.82, 0.29)
## Lo schieramento: file di quanti, e quanto lontano dal domatore si mette in campo un posto
## (parte della distanza oltre la quale sparirebbe).
const RANK_ROWS: int = 4
const RANK_SEEN: float = 0.88
## La guerra: quante volte al secondo le file si tirano indietro e tornano addosso (in radianti),
## quanto è grande il botto, e da quanto dietro arrivano i rincalzi.
const SWAY_BEAT: float = 2.4
const CLASH_SIZE: float = 1.5
const WAR_SHOWN: float = 14.0
const WAR_BEHIND: Vector2 = Vector2(12.0, 40.0)


## Una banda in marcia.
class March:
	var band: int = 0
	var kind: Kind = Kind.PATROL
	## La roccaforte di casa (pattuglia), quella dove va (colonna, fuggiaschi) o
	## l'attività di cui è la guardia.
	var place: int = 0
	var is_column: bool:
		get:
			return kind == Kind.COLUMN
	var size: int = 0
	var field: int = 0
	var center: Vector2 = Vector2.ZERO
	var angle: float = 0.0
	var attacks: bool = false
	## Fuggiaschi: quanti erano, e se aspettano ancora di partire.
	var whole: int = 0
	var waiting: bool = false
	## Quanti ne porta se arriva: quelli che gli restano, ma almeno alarm_size (la nebbia).
	var brings_all: bool = false
	## Da che parte gira una pattuglia (1 o -1), e se la squadra ne ha già battuto qualcuno.
	var turn: float = 1.0
	var stung: bool = false
	## Una colonna chiamata dalla campana: passa prima di qui (INF = no).
	var detour: Vector2 = Vector2.INF
	## Lo schieramento: il suo pezzo di cerchio attorno alla tana (angolo in mezzo, larghezza),
	## i posti e quali sono già in campo; da dove viene e quanto passo fa; se torna a casa.
	var arc: Vector2 = Vector2.ZERO
	var posts: PackedVector2Array = PackedVector2Array()
	var taken: PackedByteArray = PackedByteArray()
	var pace: float = 0.0
	var home_bound: bool = false
	## La guerra: dove si combatte (detour), da che parte sta il nemico, quanti ne ha già persi.
	var front: Vector2 = Vector2.ZERO
	var lost: int = 0
	## Una colonna nata da un raduno lasciato andare.
	var from_rally: bool = false


var _started: bool = false
var _sim_speed: float = 1.0
var _tamer: Vector2 = Vector2.ZERO
var _view: PackedVector2Array = PackedVector2Array()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _armies: PackedInt32Array = PackedInt32Array()
var _field: PackedInt32Array = PackedInt32Array()
var _freed: PackedByteArray = PackedByteArray()
# Quanti erano in tutto, all'inizio o da quando è stata ripresa.
var _full: PackedInt32Array = PackedInt32Array()
# Fra quanto gli eserciti calano ancora da soli (0 = non calano: la brughiera dorme).
var _drain_left: float = 0.0
var _attacks: PackedByteArray = PackedByteArray()
var _marches: Array[March] = []
var _inside: int = -1
var _refill_left: float = 0.0
var _wave: int = 0  # quanti per ondata nella grande carica
var _column_left: float = 0.0
var _next_band: int = FIRST_COLUMN
var _guardians: int = 0  # guardiani in campo
# Per roccaforte: i punti da cui l'orda può ancora arrivare, e la calma dopo la campana.
var _gates: Array[PackedVector2Array] = []
var _calm: PackedFloat32Array = PackedFloat32Array()
var _marchers_left: float = 0.0
# Il gruppo dell'evento di adesso, e se è la grande carica.
var _event: ZonesEventData
var _host: March
var _charging: bool = false
# I ladri scappano col cimelio; l'assalto è partito, e quanti erano nell'esercito prima.
var _robbed: bool = false
var _sent: bool = false
# Il raduno dorme ancora; il domatore è in sella.
var _resting: bool = false
var _mounted: bool = false
var _whole: int = 0
var _wave_left: float = 0.0
var _axis: float = 0.0  # da che parte arriva il primo lato
var _moon: bool = false
# I sentieri liberi; e se chi porta il domatore passa per uno di loro.
var _free_roads: Array[Vector4] = []
var _masked: bool = false
# La nebbia: nessuna banda attacca tutta insieme; fra quanto la prossima imboscata; dove il
# guardiano è stato sorpreso con l'esercito ancora intero.
var _fog: bool = false
var _ambush_left: float = 0.0
var _surprised: Dictionary[int, bool] = {}
# L'ultimo schieramento: di chi l'esercito è fuori casa, e se davanti alla tana combattono.
var _away: PackedByteArray = PackedByteArray()
var _ranks_fight: bool = false
# La guerra fra corrotti: i due eserciti, dove, se si stanno combattendo, da quanto (0-1), quando il
# prossimo colpo, quanti ne ha battuti la squadra.
var _rivals: Array[March] = []
var _war_at: Vector2 = Vector2.ZERO
var _war: bool = false
var _war_shares: Vector2 = Vector2.ZERO
var _fallen: Vector2i = Vector2i.ZERO
var _war_time: float = 0.0
var _beat_left: float = 0.0


func _ready() -> void:
	_rng.randomize()
	_column_left = config.column_every


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	for place: StrongholdData in config.strongholds:
		_armies.append(place.army)
		_full.append(place.army)
		_gates.append(place.gates)
	_field.resize(_armies.size())
	_freed.resize(_armies.size())
	_attacks.resize(_armies.size())
	_calm.resize(_armies.size())
	_away.resize(_armies.size())
	for k: int in _armies.size():
		for n: int in config.patrols_per_stronghold:
			var march: March = March.new()
			march.band = _armies.size() + k * config.patrols_per_stronghold + n
			march.place = k
			march.size = mini(config.patrol_size, _armies[k])
			march.angle = TAU * n / config.patrols_per_stronghold + k
			march.center = _on_orbit(march)
			_marches.append(march)
	# Dove è infestato attorno a una roccaforte gira il doppio delle pattuglie.
	if config.quarter != null and config.quarter.kind == ZonesQuarterData.Kind.INFESTED:
		for k: int in _armies.size():
			if not config.quarter.has(config.strongholds[k].center):
				continue
			var more: int = config.patrols_per_stronghold * (config.infested_times - 1)
			for n: int in more:
				var march: March = _new_march(Kind.PATROL, k, Vector2.ZERO)
				march.size = mini(config.patrol_size, _armies[k])
				march.angle = TAU * (n + 0.5) / more + k
				march.center = _on_orbit(march)
	for k: int in config.errands.size():
		if config.errands[k].guards > 0:
			_new_march(Kind.GUARD, k, config.errands[k].at).size = config.errands[k].guards
	armies_changed.emit(_armies.duplicate())


func _process(delta: float) -> void:
	if not _started:
		return
	var sim_delta: float = delta * _sim_speed
	if _charging:
		_run_charge(sim_delta)
		return
	_check_ground()
	_march(sim_delta)
	_drain(sim_delta)
	if _fog:
		_run_ambush(sim_delta)
	# Dalla tana non parte nessuna colonna mentre sono tutti lì davanti.
	if _away.has(1):
		_run_muster(sim_delta)
	else:
		_column_left -= sim_delta
	if _column_left <= 0.0:
		_column_left += config.column_every
		_send_column()
	for k: int in _calm.size():
		_calm[k] = maxf(_calm[k] - sim_delta, 0.0)
	_refill_left -= sim_delta
	if _refill_left <= 0.0:
		_refill_left = config.refill_seconds
		for k: int in _armies.size():
			_refill(k)
		for march: March in _marches:
			if march.kind == Kind.GUARD and march.field > 0:
				_refill_guard(march)
			elif march.kind == Kind.RANKS:
				_fill_ranks(march)
			elif march.kind == Kind.WARRIORS and march.field > 0:
				_refill_warriors(march)
	if _war:
		_run_war(sim_delta)
	_marchers_left -= delta
	if _marchers_left <= 0.0:
		_marchers_left = MARCHERS_EVERY
		_tell_marchers()


# --- Collegamenti -----------------------------------------------------------------------

func on_squad_chosen(_monsters: Array[MonsterData]) -> void:
	_started = true


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


## Da collegare al segnale ground_view_changed della camera: i rinforzi arrivano da
## dove non si vede.
func on_ground_view_changed(corners: PackedVector2Array) -> void:
	_view = PackedVector2Array()
	for corner: Vector2 in corners:
		_view.append(corner + corner.normalized() * VIEW_MARGIN)


func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_started = false


func on_boss_requested(_elapsed: float) -> void:
	_started = false


## Da ZonesGiant: chiusi nella tana, fuori non succede più niente.
func on_arena_entered(_index: int) -> void:
	_started = false
	# Davanti al gigante che si sveglia lo schieramento scappa.
	for march: March in _marches.duplicate():
		if march.kind in [Kind.RANKS, Kind.LEAVERS, Kind.WARRIORS]:
			_scatter(march)


## Da ZonesGiant: sbuca lui in mezzo alla brughiera, e davanti a lui scappano tutti.
func on_giant_surfaced(_center: Vector2) -> void:
	for march: March in _marches.duplicate():
		if march.kind != Kind.SCATTERED:
			_scatter(march)


## Dall'orda: quanti sono nati, caduti, o spariti perché lontani, banda per banda.
func on_band_born(band: int, amount: int) -> void:
	_change_field(band, amount)


func on_band_returned(band: int, amount: int) -> void:
	_change_field(band, -amount)
	var march: March = _march_of(band)
	if march != null and march.kind in [Kind.SCATTERED, Kind.AMBUSH, Kind.LEAVERS] and march.field <= 0:
		_marches.erase(march)
	elif march != null and march.kind == Kind.RANKS:
		# I posti rimasti troppo lontani si riempiono di nuovo tornando vicino.
		for n: int in march.taken.size():
			if (march.center + march.posts[n]).distance_to(_tamer) > config.forget_distance:
				march.taken[n] = 0


func on_band_lost(band: int, amount: int) -> void:
	_change_field(band, -amount)
	var place: int = band
	var march: March = _march_of(band)
	if march != null:
		march.size -= amount
		march.stung = true
		if march.kind == Kind.FUGITIVES and march.size <= march.whole * (1.0 - config.caught_share):
			_scatter(march)
			fugitives_stopped.emit(march.place)
		if (march.size <= 0 and march.kind != Kind.RANKS) or (march.kind in [Kind.SCATTERED, Kind.LEAVERS] and march.field <= 0):
			_marches.erase(march)
		if march.kind == Kind.GUARD:
			guards_changed.emit(march.place, maxi(march.size, 0))
		if march.kind == Kind.WARRIORS:
			_fallen[_rivals.find(march)] += amount
			warriors_beaten.emit(_fallen)
			_tell_warriors()
		if not march.kind in [Kind.PATROL, Kind.RANKS, Kind.LEAVERS, Kind.WARRIORS]:
			return
		place = march.place
	if place < 0 or place >= _armies.size():
		return
	_armies[place] = maxi(_armies[place] - amount, 0)
	armies_changed.emit(_armies.duplicate())


## Da ZonesGuard: il guardiano sta per uscire (occupa un posto in campo), è caduto
## (la roccaforte è libera e chi resta si raduna fuori), i superstiti scappano.
func on_guardian_called(_index: int) -> void:
	_guardians += 1


func on_guardian_fell(index: int) -> void:
	_guardians -= 1
	_free(index)


## Senza più guardiano (la caccia vinta) e con pochi dentro: è libera e basta.
func on_stronghold_emptied(index: int) -> void:
	_free(index)


func _free(index: int) -> void:
	_freed[index] = 1
	var left: int = _armies[index]
	var many: bool = _surprised.has(index) and left > _full[index] * config.guardian_share
	if many:
		left = ceili(left * config.fog_keeps)
	_armies[index] = 0
	armies_changed.emit(_armies.duplicate())
	_call_patrols(index)
	for march: March in _marches.duplicate():
		if march.kind in [Kind.LEAVERS, Kind.WARRIORS] and march.place == index:
			_scatter(march)
	_rout(index, left, many)
	if _away[index] == 1:
		_away[index] = 0
		_tell_aways()
	stronghold_freed.emit(index)
	_check_ground()


func on_escape_started(_index: int) -> void:
	var targets: PackedInt32Array = PackedInt32Array()
	var each: int = 0
	for march: March in _marches:
		if march.kind == Kind.FUGITIVES and march.waiting:
			march.waiting = false
			targets.append(march.place)
			each = maxi(each, _brought(march))
	if not targets.is_empty():
		fugitives_left.emit(targets, each)


## Da ZonesTricks: la campana di questa roccaforte ne chiama tanti insieme, poi calma.
func on_crowd_called(index: int) -> void:
	var place: StrongholdData = config.strongholds[index]
	var amount: int = mini(mini(_spare(index), place.trick.call_size), config.max_alive - _alive())
	if amount <= 0:
		told.emit("Non risponde nessuno", "L'esercito è quasi finito" if _away[index] == 0 else "Sono tutti davanti alla tana", BELL_COLOR)
		return
	_calm[index] = place.trick.calm
	var posts: PackedVector2Array = PackedVector2Array()
	for n: int in amount:
		posts.append(_hidden_post(index))
	band_wanted.emit(index, place.center, posts, place.element, config.element_share, _stage_two())
	told.emit("%d in arrivo!" % amount, "Poi %d secondi di calma" % roundi(place.trick.calm), BELL_COLOR)


## La campana di un luogo che non è nemico: la colonna più vicina passa di qui.
func on_column_called(at: Vector2) -> void:
	var best: March = null
	for march: March in _marches:
		if march.is_column and (best == null or march.center.distance_to(at) < best.center.distance_to(at)):
			best = march
	if best == null:
		told.emit("Nessuna colonna in marcia", "Quando ce n'è una, la campana la chiama qui", BELL_COLOR)
		return
	best.detour = at
	told.emit("La colonna ti ha sentito", "%d nemici vengono qui" % best.size, BELL_COLOR)


## Da ZonesTricks: da dove può ancora uscire l'orda di una roccaforte.
func on_gates_changed(index: int, gates: PackedVector2Array) -> void:
	_gates[index] = gates


## Un luogo che non è nemico ha colpito: chi ci marcia dentro, lontano dal domatore, paga.
func on_place_passed(place: StrongholdData, toll: int) -> void:
	for march: March in _marches.duplicate():
		if march.is_column and march.field == 0 and place.depth(march.center) <= 0.0:
			march.size -= toll
			if march.size <= 0:
				_marches.erase(march)


## Da ZonesErrands: dove sta adesso il gruppo di guardia; non serve più, e si disperde.
func on_guard_moved(errand: int, center: Vector2) -> void:
	var march: March = guard_of(errand)
	if march != null:
		march.center = center


func on_guards_dismissed(errand: int) -> void:
	var march: March = guard_of(errand)
	if march != null:
		_scatter(march)


## Un élite vagante è in campo, o non c'è più: conta fra i vivi.
func on_roamer_born(_id: int, _errand: int) -> void:
	_guardians += 1


func on_roamer_gone(_errand: int) -> void:
	_guardians -= 1


## Da ZonesGuard: un guardiano esce a caccia; cade, e metà dei suoi si disperde; se n'è andato
## (o è caduto il primo di due).
func on_hunter_called(_index: int) -> void:
	_guardians += 1


func on_hunter_fell(index: int) -> void:
	_guardians -= 1
	_armies[index] = ceili(_armies[index] * config.hunt_keeps)
	armies_changed.emit(_armies.duplicate())


func on_guard_left(_index: int) -> void:
	_guardians -= 1


## Da ZonesEvents: il gruppo dell'evento; poi chi resta marcia verso l'esercito più vicino, o
## si disperde.
func on_host_called(event: ZonesEventData, at: Vector2, size: int) -> void:
	_event = event
	_host = _new_march(Kind.HOST, -1, at)
	_host.size = size
	_robbed = false
	_sent = false
	_resting = event.kind == ZonesEventData.Kind.RALLY
	host_set.emit(_host.band)
	host_line_set.emit(event.line.monster if event.kind == ZonesEventData.Kind.RALLY else null)
	if _resting:
		band_rested.emit(_host.band)
	if event.kind == ZonesEventData.Kind.CHALLENGE:
		band_ringed.emit(_host.band)
	if event.kind == ZonesEventData.Kind.THIEVES:
		band_hurried.emit(_host.band, config.thief_speed.x)
	elif event.kind == ZonesEventData.Kind.ASSAULT:
		_host.place = _nearest_standing(at)
		_whole = _armies[_host.place]
		_armies[_host.place] -= size
		armies_changed.emit(_armies.duplicate())


## L'assalto parte: le ondate arrivano da due lati opposti.
func on_host_sent() -> void:
	_sent = true
	_wave_left = 0.0


## Dall'orda: il raduno si è svegliato, e ce l'ha col domatore.
func on_host_woken() -> void:
	_resting = false
	if _host != null and _event.kind == ZonesEventData.Kind.RALLY and _host.field > 0:
		_host.attacks = true
		band_ordered.emit(_host.band, true)


func on_mounted_changed(monster: int) -> void:
	_mounted = monster >= 0


func on_host_left(marches_on: bool) -> void:
	if _resting and _host != null:
		band_roused.emit(_host.band)
	_resting = false
	if _host != null and _event.kind == ZonesEventData.Kind.CHALLENGE:
		band_ringed.emit(-1)
	var march: March = _host
	_host = null
	host_set.emit(-1)
	if march == null or not _marches.has(march):
		return
	if _event.kind == ZonesEventData.Kind.ASSAULT:
		# Chi rientra torna nel numero, ma stanco; chi ha perso si disperde.
		if marches_on and _freed[march.place] == 0:
			_armies[march.place] = mini(_armies[march.place] + march.size, ceili(_whole * config.assault_keeps))
			armies_changed.emit(_armies.duplicate())
		_scatter(march)
		return
	march.place = _nearest_standing(march.center)
	if not marches_on or march.place < 0:
		_scatter(march)
		return
	march.kind = Kind.COLUMN
	march.from_rally = _event.kind == ZonesEventData.Kind.RALLY
	march.attacks = false
	band_ordered.emit(march.band, false)
	column_departed.emit(march.place, march.size)


## Da ZonesEvents: la sfida è persa. Il cerchio si rompe e attaccano tutti.
func on_ring_broken() -> void:
	var march: March = _host
	if march == null:
		return
	band_ringed.emit(-1)
	_host = null
	host_set.emit(-1)
	march.kind = Kind.AMBUSH
	march.attacks = true
	band_ordered.emit(march.band, true)


## Da ZonesEvents: la scorta sta attorno al Colosso.
func on_host_led(center: Vector2) -> void:
	if _host == null:
		return
	_host.center = center
	if _host.field > 0:
		band_moved.emit(_host.band, center)


## Il Colosso è arrivato: la roccaforte è di nuovo nemica, e la sua scorta fa parte dell'esercito.
func on_stronghold_seized(index: int, _kind: EnemyData, _life: float) -> void:
	_freed[index] = 0
	_surprised.erase(index)
	_attacks[index] = 0
	band_ordered.emit(index, false)
	_calm[index] = 0.0
	_field[index] = 0
	_armies[index] = config.colossus_army
	_full[index] = config.colossus_army
	var march: March = _host
	_host = null
	host_set.emit(-1)
	if march != null and _marches.has(march):
		_marches.erase(march)
		_field[index] = march.field
		band_merged.emit(march.band, index)
	armies_changed.emit(_armies.duplicate())
	stronghold_retaken.emit(index, config.colossus_army)
	_check_ground()


## L'ultimo schieramento: tutti gli eserciti escono e si mettono attorno alla tana; poi tornano.
func on_muster_changed(active: bool) -> void:
	if active:
		_muster()
		return
	for march: March in _marches.duplicate():
		if march.kind == Kind.LEAVERS:
			march.home_bound = true
		if march.kind == Kind.RANKS:
			march.home_bound = true
			march.pace = march.center.distance_to(config.strongholds[march.place].center) / config.muster_seconds
			_send_leavers(march.band, march.place, march.center, march.field, true)
			march.field = 0


func on_charge_changed(active: bool) -> void:
	_charging = active
	if active and _host != null:
		field_cleared.emit(_host.band)
		band_ordered.emit(_host.band, true)
		_refill_left = config.charge_wave_seconds
		_wave = ceili((_host.size - _host.field) / float(config.charge_waves))


## Luna rossa: chi arriva è tutto allo stadio 2.
func on_moon_changed(active: bool) -> void:
	_moon = active


## La nebbia: chi sta attaccando perde il domatore e torna al suo posto; quando si alza, chi
## ce l'ha in casa lo vede (_check_ground).
func on_fog_changed(active: bool) -> void:
	_fog = active
	_ambush_left = config.fog_ambush_every * 0.5
	if not active:
		return
	for k: int in _attacks.size():
		if _attacks[k] == 1:
			_attacks[k] = 0
			band_ordered.emit(k, false)
	for march: March in _marches:
		if march.attacks and not march.kind in [Kind.HOST, Kind.AMBUSH]:
			march.attacks = false
			band_ordered.emit(march.band, false)
			if march.kind == Kind.GUARD:
				guards_alerted.emit(march.place, false)


## Da ZonesGuard: arrivati al guardiano senza consumare il suo esercito.
func on_guardian_surprised(index: int) -> void:
	_surprised[index] = true


## L'esercito di una roccaforte ancora in piedi si riduce a questa parte.
func on_army_thinned(index: int, share: float) -> void:
	if _freed[index] == 0:
		_armies[index] = ceili(_armies[index] * share)
		armies_changed.emit(_armies.duplicate())


## La brughiera è dalla parte del domatore: da adesso ogni esercito in piedi cala da solo, fin qui e non oltre.
func on_moor_tamed() -> void:
	_drain_left = config.awake_every


func _drain(sim_delta: float) -> void:
	if _drain_left <= 0.0:
		return
	_drain_left -= sim_delta
	if _drain_left > 0.0:
		return
	_drain_left = config.awake_every
	for k: int in _armies.size():
		if _freed[k] == 0:
			_armies[k] = mini(_armies[k], maxi(_armies[k] - config.awake_toll, ceili(_full[k] * config.awake_keeps)))
	armies_changed.emit(_armies.duplicate())


func on_armies_scaled(share: float) -> void:
	for k: int in _armies.size():
		if _freed[k] == 0:
			_armies[k] = ceili(_armies[k] * share)
	armies_changed.emit(_armies.duplicate())


func on_army_grown(near: Vector2, amount: int) -> void:
	var k: int = _nearest_standing(near)
	if k < 0:
		return
	_armies[k] += amount
	armies_changed.emit(_armies.duplicate())
	told.emit("%s: +%d" % [config.strongholds[k].display_name, amount], "Il fronte ha tenuto", COLUMN_COLOR)


## Le guardie di un'attività (null = non ce ne sono più).
func guard_of(errand: int) -> March:
	for march: March in _marches:
		if march.kind == Kind.GUARD and march.place == errand:
			return march
	return null


## Il numero di un esercito, quanti dei suoi sono in campo, quante roccaforti
## libere (per le prove e per chi deve saperlo una volta sola).
func army(index: int) -> int:
	return _armies[index]


func in_field(index: int) -> int:
	return _field[index]


func freed_count() -> int:
	return _freed.count(1)


func is_free(index: int) -> bool:
	return _freed[index] == 1


func marches() -> Array[March]:
	return _marches


## Solo per le prove: cambia un esercito, o manda subito una colonna.
func debug_set_army(index: int, amount: int) -> void:
	_armies[index] = amount
	armies_changed.emit(_armies.duplicate())


func debug_send_column() -> void:
	_send_column()


# --- Roccaforti ---------------------------------------------------------------------------

func _check_ground() -> void:
	var now: int = -1
	for k: int in _armies.size():
		var place: StrongholdData = config.strongholds[k]
		var depth: float = place.depth(_tamer)
		if _freed[k] == 0 and depth <= 0.0:
			now = k
		if _freed[k] == 0 and _attacks[k] == 0 and depth <= 0.0 and not _fog:
			_attacks[k] = 1
			band_ordered.emit(k, true)
			if _away[k] == 0:
				_call_patrols(k)
		elif _attacks[k] == 1 and depth > config.chase_beyond:
			_attacks[k] = 0
			band_ordered.emit(k, false)
	if now == _inside:
		return
	var before: int = _inside
	_inside = now
	if before >= 0:
		stronghold_left.emit(before)
	if now >= 0:
		stronghold_entered.emit(now)
	if (before >= 0) != (now >= 0):
		hostile_ground_changed.emit(now >= 0)


# Entrati: le pattuglie di quel luogo tornano a difenderlo.
func _call_patrols(place: int) -> void:
	for march: March in _marches.duplicate():
		if march.kind != Kind.PATROL or march.place != place:
			continue
		if march.field > 0:
			_field[place] += march.field
			band_merged.emit(march.band, place)
		_marches.erase(march)


# Quanti nemici di una roccaforte non scendono in campo: i superstiti di dopo.
func _kept_back() -> int:
	return config.fugitive_group * maxi(_freed.count(0) - 1, 0)


# I superstiti: un gruppo per ogni roccaforte rimasta, dalla parte in cui andrà. Se
# era l'ultima, si disperdono.
func _rout(index: int, left: int, many: bool) -> void:
	var home: StrongholdData = config.strongholds[index]
	var groups: Array[March] = []
	# Se erano davanti alla tana, scappano da lì.
	var ranks: March = _ranks_of(index)
	if ranks != null:
		_marches.erase(ranks)
		_field[index] = ranks.field
	for k: int in _armies.size():
		if _freed[k] == 0:
			var from: Vector2 = _gather(home, config.strongholds[k].center)
			if ranks != null:
				from = ranks.center + ranks.center.direction_to(config.strongholds[k].center) * config.gather_beyond
			groups.append(_new_march(Kind.FUGITIVES, k, from))
	var bands: PackedInt32Array = PackedInt32Array()
	var gathers: PackedVector2Array = PackedVector2Array()
	var sizes: PackedInt32Array = PackedInt32Array()
	for march: March in groups:
		march.size = maxi(left / groups.size(), 1)
		march.whole = march.size
		march.waiting = true
		march.brings_all = many
	if groups.is_empty() and _field[index] > 0:
		groups.append(_new_march(Kind.SCATTERED, -1, home.center if ranks == null else ranks.center))
		groups[0].size = _field[index]
	for march: March in groups:
		bands.append(march.band)
		gathers.append(march.center)
		sizes.append(march.size)
	_field[index] = 0
	band_routed.emit(index if ranks == null else ranks.band, bands, gathers, sizes)
	for march: March in groups:
		if march.kind == Kind.SCATTERED:
			band_scattered.emit(march.band)
			if march.field <= 0:
				_marches.erase(march)
		elif march.field < march.size and march.center.distance_to(_tamer) < config.band_wake:
			_wake(march)


func _brought(march: March) -> int:
	return maxi(march.size, config.alarm_size) if march.brings_all else config.alarm_size


# Fuori dal bordo, dalla parte in cui andranno.
func _gather(home: StrongholdData, to: Vector2) -> Vector2:
	var way: Vector2 = home.center.direction_to(to)
	return home.center + home.rim(way.angle()) + way * config.gather_beyond


func _new_march(kind: Kind, place: int, center: Vector2) -> March:
	var march: March = March.new()
	march.band = _next_band
	_next_band += 1
	march.kind = kind
	march.place = place
	march.center = center
	_marches.append(march)
	return march


func _scatter(march: March) -> void:
	march.kind = Kind.SCATTERED
	band_scattered.emit(march.band)
	if march.field <= 0:
		_marches.erase(march)


# Riempie i posti vuoti attorno a una roccaforte, se il domatore è vicino.
func _refill(k: int) -> void:
	var place: StrongholdData = config.strongholds[k]
	if _freed[k] == 1 or place.depth(_tamer) > config.wake_distance:
		return
	var most: int = place.field if place.trick.crowd <= 0 else mini(place.field, place.trick.crowd)
	var missing: int = mini(mini(_spare(k), most - _field[k]), config.max_alive - _alive())
	# Nella nebbia nessuno chiama rinforzi.
	if missing <= 0 or _calm[k] > 0.0 or (_fog and _field[k] > 0):
		return
	var posts: PackedVector2Array = PackedVector2Array()
	if _field[k] == 0 and _attacks[k] == 0:
		# Tutti insieme, mentre si è ancora lontani: una parte aspetta davanti.
		var front: float = (_tamer - place.center).angle()
		var spread: float = deg_to_rad(config.front_degrees)
		for n: int in missing:
			if n < missing * config.front_share and not _fog:
				posts.append(place.rim(front + _rng.randf_range(-spread, spread)) * _rng.randf_range(0.6, 0.96))
			else:
				posts.append(place.spread(_rng.randf() * TAU, _rng.randf()) * 0.95)
	else:
		for n: int in mini(missing, config.refill_amount):
			posts.append(_hidden_post(k))
	band_wanted.emit(k, place.center, posts, place.element, config.element_share, _stage_two())


# Quanti di un esercito possono ancora scendere in campo.
func _spare(k: int) -> int:
	if _away[k] == 1:
		return 0
	var ready: int = _armies[k] - _field[k] - _kept_back()
	for march: March in _marches:
		if march.place == k and march.kind in [Kind.PATROL, Kind.WARRIORS]:
			ready -= march.size
		elif march.place == k and march.kind == Kind.LEAVERS:
			ready -= march.field
	return ready


# Un punto a caso dentro un cerchio, distribuito in modo uguale.
func _somewhere(radius: float) -> Vector2:
	return Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * radius


# Un posto della roccaforte da cui si arriva senza farsi vedere; se non se ne trovano, il più lontano.
func _hidden_post(k: int) -> Vector2:
	var place: StrongholdData = config.strongholds[k]
	var best: Vector2 = Vector2.ZERO
	var best_far: float = -1.0
	for n: int in SPOT_TRIES:
		var post: Vector2 = _arrival(k, float(n) / SPOT_TRIES)
		var from_tamer: Vector2 = place.center + post - _tamer
		if place.gates_in_sight or _view.size() < 3 or not Geometry2D.is_point_in_polygon(from_tamer, _view):
			return post
		if from_tamer.length() > best_far:
			best_far = from_tamer.length()
			best = post
	return best


# Da dove arriva uno: da ogni lato, o da uno dei punti del luogo. Se da lì lo si vedrebbe
# nascere si prova via via più in là (back: 0-1), tranne dove è giusto vederlo.
func _arrival(k: int, back: float) -> Vector2:
	var place: StrongholdData = config.strongholds[k]
	if _gates[k].is_empty():
		return place.spread(_rng.randf() * TAU, _rng.randf()) * (1.0 + 4.0 / place.radius)
	var gate: Vector2 = _gates[k][_rng.randi() % _gates[k].size()]
	if not place.gates_in_sight:
		gate += gate.normalized() * config.gate_back * back
	return gate + _somewhere(place.gate_spread)


func _stage_two() -> float:
	return 1.0 if _moon else minf(config.stage_two_start + config.stage_two_per_freed * freed_count(), config.stage_two_max)


func _alive() -> int:
	var total: int = _guardians
	for amount: int in _field:
		total += amount
	for march: March in _marches:
		total += march.field
	return total


func _change_field(band: int, amount: int) -> void:
	var march: March = _march_of(band)
	if march != null:
		march.field += amount
	elif band >= 0 and band < _field.size():
		_field[band] += amount


# --- Pattuglie e colonne --------------------------------------------------------------------

func _march_of(band: int) -> March:
	for march: March in _marches:
		if march.band == band:
			return march
	return null


func _on_orbit(march: March) -> Vector2:
	return config.strongholds[march.place].center + Vector2.from_angle(march.angle) * config.patrol_orbit


func _march(sim_delta: float) -> void:
	for march: March in _marches.duplicate():
		var far: float = march.center.distance_to(_tamer)
		if march.kind in [Kind.SCATTERED, Kind.AMBUSH, Kind.RANKS]:
			continue
		if march.kind == Kind.PATROL and _away[march.place] == 1:
			continue  # è davanti alla tana con gli altri
		if march.kind == Kind.LEAVERS:
			_run_off(march, sim_delta)
			continue
		if march.kind == Kind.WARRIORS:
			_run_warriors(march, far, sim_delta)
			continue
		if march.kind == Kind.FUGITIVES:
			_run_away(march, far, sim_delta)
			continue
		if march.kind == Kind.GUARD:
			_keep_watch(march, far)
			continue
		if march.kind == Kind.HOST:
			_keep_host(march, far, sim_delta)
			continue
		if march.field > 0 and not march.attacks and far < config.band_notice and not _fog and (march.stung or not _masked):
			march.attacks = true
			band_ordered.emit(march.band, true)
		elif march.attacks and (far > config.band_give_up or march.field == 0):
			march.attacks = false
			band_ordered.emit(march.band, false)
		if march.attacks:
			continue  # combatte: il gruppo non va avanti
		if march.is_column:
			_move_column(march, sim_delta)
		else:
			march.angle += _patrol_turn(march) * config.march_speed * sim_delta / config.patrol_orbit
			march.center = _on_orbit(march)
		if march.field > 0:
			band_moved.emit(march.band, march.center)
		elif far < config.band_wake and _marches.has(march):
			_wake(march)


# Le pattuglie stanno alla larga dalle strade libere: davanti a una tornano indietro.
func _patrol_turn(march: March) -> float:
	for road: Vector4 in _free_roads:
		if ZonesRoads.far_from(march.center, road) < config.road_keep:
			var ahead: Vector2 = config.strongholds[march.place].center + Vector2.from_angle(march.angle + march.turn * 0.05) * config.patrol_orbit
			if ZonesRoads.far_from(ahead, road) < ZonesRoads.far_from(march.center, road):
				march.turn = -march.turn
			break
	return march.turn


## Da ZonesRoads: i sentieri liberi.
func on_roads_changed(roads: Array[Vector4]) -> void:
	_free_roads = roads


## Dalla sella: pattuglie e colonne prendono chi passa per uno di loro.
func on_mask_changed(active: bool) -> void:
	_masked = active


# Le guardie di un'attività: ferme attorno al posto, o dietro a chi lo dice ZonesErrands.
func _keep_watch(march: March, far: float) -> void:
	var now: bool = march.attacks
	if march.field > 0 and far < config.errands[march.place].notice and not _fog:
		now = true
	elif far > config.band_give_up or march.field <= 0:
		now = false
	if now != march.attacks:
		march.attacks = now
		band_ordered.emit(march.band, now)
		guards_alerted.emit(march.place, now)
	if march.field > 0:
		band_moved.emit(march.band, march.center)
	elif far < config.band_wake:
		_wake(march)


# Il gruppo di un evento: aspetta schierato, poi si accorge del domatore.
func _keep_host(march: March, far: float, sim_delta: float) -> void:
	if _event.kind == ZonesEventData.Kind.THIEVES:
		_run_thieves(march, far, sim_delta)
		return
	if _event.kind == ZonesEventData.Kind.ASSAULT:
		_run_assault(march, sim_delta)
		return
	if _event.kind == ZonesEventData.Kind.CHALLENGE and march.field > 0:
		return
	if _event.kind == ZonesEventData.Kind.STAR and march.attacks and march.field > 0:
		# Ne arrivano altri finché non cade: se no la squadra li batte prima lei.
		_fill_host(mini(march.size, _event.field) - march.field)
	if _resting and march.field > 0:
		if _mounted and not _masked and far < config.band_notice + _event.spread * 0.5:
			band_roused.emit(march.band)
		return
	if march.field <= 0:
		if far < config.band_wake + HOST_WAKE:
			_fill_host(roundi(march.size * config.charge_first) if _event.kind == ZonesEventData.Kind.CHARGE else mini(march.size, _event.field))
	elif not march.attacks and far < config.band_notice + _event.spread * 0.5 and _event.kind != ZonesEventData.Kind.CHARGE:
		march.attacks = true
		band_ordered.emit(march.band, true)
	elif march.attacks and far > config.band_give_up:
		march.attacks = false
		band_ordered.emit(march.band, false)


# I ladri: dritti al domatore, poi alla tana col cimelio.
func _run_thieves(march: March, far: float, sim_delta: float) -> void:
	if not _robbed and march.field > 0 and far < config.thief_reach:
		_robbed = true
		band_hurried.emit(march.band, config.thief_speed.y)
		host_reached.emit()
	march.center = march.center.move_toward(config.lair if _robbed else _tamer, (config.thief_speed.y if _robbed else config.thief_speed.x) * sim_delta)
	if march.field > 0:
		band_moved.emit(march.band, march.center)
	elif far < config.band_wake + HOST_WAKE:
		_fill_host(march.size)
	host_moved.emit(march.center)
	if _robbed and march.center.distance_to(config.lair) < 1.0:
		host_escaped.emit()


# L'assalto: ondate da due lati, finché ce n'è.
func _run_assault(march: March, sim_delta: float) -> void:
	if not _sent:
		return
	march.center = _tamer
	_wave_left -= sim_delta
	if _wave_left > 0.0:
		return
	_wave_left = config.assault_wave_seconds
	var opens: bool = not march.attacks
	if opens:
		march.attacks = true
		_axis = (config.strongholds[march.place].center - _tamer).angle()
		band_ordered.emit(march.band, true)
	_fill_host(mini(config.assault_wave, mini(march.size, _event.field) - march.field))
	if opens:
		band_shielded.emit(march.band, config.assault_shields)


# Le imboscate della nebbia: solo in campo aperto, da una parte a caso, già all'attacco.
func _run_ambush(sim_delta: float) -> void:
	_ambush_left -= sim_delta
	if _ambush_left > 0.0:
		return
	for k: int in _armies.size():
		if _freed[k] == 0 and config.strongholds[k].depth(_tamer) < AMBUSH_CLEAR:
			return
	var amount: int = mini(config.fog_ambush, config.max_alive - _alive())
	if amount <= 0:
		return
	_ambush_left = config.fog_ambush_every
	_send_ambush(_tamer, amount, config.fog_ambush_from, config.fog_ambush_wide)
	told.emit("Imboscata!", "Escono dalla nebbia in %d" % amount, FOG_COLOR)


# Tanti insieme da una parte a caso, già all'attacco: da quanto lontano, larghi quanti gradi.
func _send_ambush(at: Vector2, amount: int, from: float, wide: float) -> void:
	var side: float = _rng.randf() * TAU
	var posts: PackedVector2Array = PackedVector2Array()
	for n: int in amount:
		posts.append(Vector2.from_angle(side + deg_to_rad(wide) * _rng.randf_range(-0.5, 0.5)) * (from + _rng.randf() * 4.0))
	var march: March = _new_march(Kind.AMBUSH, -1, at)
	march.size = amount
	march.attacks = true
	band_ordered.emit(march.band, true)
	band_wanted.emit(march.band, march.center, posts, null, 0.0, _stage_two())


## Da ZonesVisit: una maschera ha urlato, e arrivano in tanti.
func on_scream_heard(at: Vector2, amount: int, from: float) -> void:
	amount = mini(amount, config.max_alive - _alive())
	if amount > 0:
		_send_ambush(at, amount, from, config.fog_ambush_wide)


# La grande carica: un'ondata alla volta; il resto della brughiera aspetta.
func _run_charge(sim_delta: float) -> void:
	_refill_left -= sim_delta
	if _host == null or _refill_left > 0.0:
		return
	_refill_left = config.charge_wave_seconds
	_fill_host(mini(_host.size - _host.field, _wave))


func _fill_host(wanted: int) -> void:
	var amount: int = mini(wanted, config.max_alive - _alive())
	if amount <= 0:
		return
	var posts: PackedVector2Array = PackedVector2Array()
	var side: float = (_host.center - _tamer).angle() + _rng.randf_range(-1.0, 1.0)
	for n: int in amount:
		if _charging:
			var turn: float = side + deg_to_rad(config.charge_wave_wide) * _rng.randf_range(-0.5, 0.5)
			posts.append(Vector2.from_angle(turn) * (config.plain_radius + _rng.randf_range(-HOST_BEYOND, HOST_BEYOND)))
		elif _event.kind == ZonesEventData.Kind.ASSAULT:
			var turn: float = _axis + PI * (n % 2) + deg_to_rad(config.assault_wide) * _rng.randf_range(-0.5, 0.5)
			posts.append(Vector2.from_angle(turn) * (config.assault_from + _rng.randf() * _event.spread))
		elif _event.kind == ZonesEventData.Kind.STAR:
			# I rincalzi arrivano da fuori dallo schermo.
			var from: Vector2 = config.star_more if _host.attacks else config.star_crowd
			posts.append(Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(from.x, from.y))
		elif _event.kind == ZonesEventData.Kind.CHALLENGE:
			# Due file, sfalsate.
			posts.append(Vector2.from_angle(TAU * (n + _rng.randf_range(-0.25, 0.25)) / amount) * (config.dare_radius + 0.3 + 1.5 * (n % 2)))
		else:
			posts.append(Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf_range(0.02, 1.0)) * _event.spread)
	var element: TypeData = null
	var share: float = 0.0
	if _event.kind == ZonesEventData.Kind.RALLY:
		element = _event.line.types[0]
		share = 1.0
	elif _event.kind == ZonesEventData.Kind.ASSAULT:
		element = config.strongholds[_host.place].element
		share = config.element_share
	band_wanted.emit(_host.band, _host.center, posts, element, share, _event.stage_two)


# I posti vuoti delle guardie, da dove non si vede.
func _refill_guard(march: March) -> void:
	var errand: ZonesErrandData = config.errands[march.place]
	var missing: int = mini(mini(march.size, errand.field) - march.field, mini(config.guard_refill, config.max_alive - _alive()))
	if missing <= 0:
		return
	var posts: PackedVector2Array = PackedVector2Array()
	for n: int in missing:
		var post: Vector2 = Vector2.ZERO
		for k: int in SPOT_TRIES:
			post = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(errand.spread, errand.spread + GUARDS_BEYOND * (k + 1.0) / SPOT_TRIES)
			if _view.size() < 3 or not Geometry2D.is_point_in_polygon(march.center + post - _tamer, _view):
				break
		posts.append(post)
	band_wanted.emit(march.band, march.center, posts, errand.element, config.element_share, _stage_two())


# I fuggiaschi: fermi finché il patto non è deciso, poi dritti alla loro roccaforte.
func _run_away(march: March, far: float, sim_delta: float) -> void:
	if not march.waiting:
		if _freed[march.place] == 1:
			march.place = _nearest_standing(march.center)
			if march.place < 0:
				_scatter(march)
				return
		var place: StrongholdData = config.strongholds[march.place]
		march.center = march.center.move_toward(place.center, config.flee_speed * sim_delta)
		if place.depth(march.center) <= 0.0:
			_marches.erase(march)
			var amount: int = _brought(march)
			_armies[march.place] += amount
			_settle_in(march)
			armies_changed.emit(_armies.duplicate())
			alarm_raised.emit(march.place, amount)
			return
	if march.field > 0:
		band_moved.emit(march.band, march.center)
	elif far < config.band_wake:
		_wake(march)


func _move_column(march: March, sim_delta: float) -> void:
	if _freed[march.place] == 1:
		march.place = _nearest_standing(march.center)
		if march.place < 0:
			# Non c'è più niente da difendere: la colonna si scioglie.
			_marches.erase(march)
			band_ordered.emit(march.band, true)
			return
	if march.detour != Vector2.INF:
		march.center = march.center.move_toward(march.detour, config.march_speed * sim_delta)
		if march.center == march.detour:
			march.detour = Vector2.INF
		return
	var place: StrongholdData = config.strongholds[march.place]
	march.center = march.center.move_toward(place.center, config.march_speed * sim_delta)
	if place.depth(march.center) > -place.radius * 0.4 and march.center.distance_to(place.center) > 4.0:
		return
	_marches.erase(march)
	_armies[march.place] += march.size
	_settle_in(march)
	armies_changed.emit(_armies.duplicate())
	column_arrived.emit(march.place, march.size)
	if march.from_rally:
		host_joined.emit(march.place)


# Arrivati: chi si vede entra a far parte dell'orda di casa. Se l'esercito è alla tana ci va anche lui.
func _settle_in(march: March) -> void:
	if march.field <= 0:
		return
	if _away[march.place] == 1:
		_send_leavers(march.band, march.place, march.center, march.field, false)
		return
	_field[march.place] += march.field
	band_merged.emit(march.band, march.place)


# --- L'ultimo schieramento ------------------------------------------------------------------

# Tutti fuori: chi si vede corre via verso la tana, il resto è solo un numero in viaggio.
func _muster() -> void:
	_ranks_fight = false
	for march: March in _marches:
		if march.kind == Kind.LEAVERS:
			march.home_bound = false
	var order: Array[int] = []
	for k: int in _armies.size():
		if _freed[k] == 0:
			order.append(k)
	# In cerchio, ognuno dalla parte da cui arriva.
	order.sort_custom(func(a: int, b: int) -> bool: return (config.strongholds[a].center - config.lair).angle() < (config.strongholds[b].center - config.lair).angle())
	for n: int in order.size():
		var k: int = order[n]
		var home: StrongholdData = config.strongholds[k]
		var ranks: March = _ranks_of(k)
		if ranks == null:
			ranks = _new_march(Kind.RANKS, k, home.center)
		ranks.home_bound = false
		ranks.size = _armies[k]
		ranks.arc = Vector2((config.strongholds[order[0]].center - config.lair).angle() + TAU * n / order.size(), TAU / order.size())
		ranks.pace = ranks.center.distance_to(_rank_center(ranks)) / config.muster_seconds
		ranks.taken = PackedByteArray()
		_away[k] = 1
		_send_leavers(k, k, home.center, _field[k], false)
		_field[k] = 0
		# Chi rientrerà in casa non attacca finché non si entra di nuovo: va detto anche all'orda.
		_attacks[k] = 0
		band_ordered.emit(k, false)
		for march: March in _marches.duplicate():
			if march.kind == Kind.PATROL and march.place == k:
				_send_leavers(march.band, k, march.center, march.field, false)
				march.field = 0
				march.attacks = false
	_tell_aways()


# Dove sta il mezzo del suo pezzo di cerchio.
func _rank_center(ranks: March) -> Vector2:
	return config.lair + Vector2.from_angle(ranks.arc.x) * (config.lair_radius + (config.muster_ring.x + config.muster_ring.y) * 0.5)


# Quelli della banda from corrono via di qui, senza combattere: verso la tana, o verso casa.
func _send_leavers(from: int, place: int, center: Vector2, amount: int, homeward: bool) -> void:
	if amount <= 0:
		return
	var march: March = _new_march(Kind.LEAVERS, place, center)
	march.field = amount
	march.size = amount
	march.home_bound = homeward
	band_moved.emit(march.band, center)
	band_ordered.emit(march.band, false)
	band_merged.emit(from, march.band)
	band_hurried.emit(march.band, config.muster_run)


# Corrono via; arrivati si uniscono agli altri, alla tana o a casa.
func _run_off(march: March, sim_delta: float) -> void:
	var ranks: March = _ranks_of(march.place)
	var to: Vector2 = config.strongholds[march.place].center
	if not march.home_bound and ranks != null:
		to = _rank_center(ranks)
	march.center = march.center.move_toward(to, config.muster_run * sim_delta)
	band_moved.emit(march.band, march.center)
	if march.center != to or (march.home_bound == (_away[march.place] == 1)):
		return
	_marches.erase(march)
	if march.home_bound:
		_settle_in(march)
	elif ranks != null and ranks.center == to:
		ranks.field += march.field
		# Le file possono non avere ancora nessuno in campo: l'orda non sa dove stanno né cosa fanno.
		band_moved.emit(ranks.band, ranks.center)
		band_ordered.emit(ranks.band, _ranks_fight)
		band_merged.emit(march.band, ranks.band)
	else:
		_scatter(march)


func _run_muster(sim_delta: float) -> void:
	var edge: float = config.lair_radius + config.muster_ring.y
	var far: float = _tamer.distance_to(config.lair)
	var fight: bool = far < edge + (config.muster_notice if not _ranks_fight else config.band_give_up)
	for march: March in _marches.duplicate():
		if march.kind != Kind.RANKS:
			continue
		march.size = _armies[march.place]
		var to: Vector2 = config.strongholds[march.place].center if march.home_bound else _rank_center(march)
		if march.center != to:
			march.center = march.center.move_toward(to, march.pace * sim_delta)
		elif march.home_bound:
			_come_home(march)
		if march.field == 0:
			march.taken.fill(0)
		if fight != _ranks_fight:
			band_ordered.emit(march.band, fight)
	_ranks_fight = fight


func _come_home(ranks: March) -> void:
	_marches.erase(ranks)
	_away[ranks.place] = 0
	for march: March in _marches:
		if march.kind == Kind.PATROL and march.place == ranks.place:
			march.size = mini(march.size, _armies[ranks.place])
	_tell_aways()


# Lo schieramento in campo: prima ognuno al suo posto, a file, da fuori dallo schermo; quando
# combattono, i rincalzi arrivano da dietro.
func _fill_ranks(march: March) -> void:
	if march.home_bound or march.center != _rank_center(march):
		return
	var share: int = floori(config.muster_field * march.arc.y / TAU)
	var ready: int = mini(_armies[march.place] - _kept_back(), share) - march.field
	for other: March in _marches:
		if other.kind == Kind.LEAVERS and other.place == march.place:
			ready -= other.field
	ready = mini(ready, config.max_alive - _alive())
	if ready <= 0:
		return
	if march.taken.size() != share:
		_draw_ranks(march, share)
	var posts: PackedVector2Array = PackedVector2Array()
	var reach: float = config.forget_distance * RANK_SEEN
	if not _ranks_fight:
		for n: int in share:
			if posts.size() < ready and march.taken[n] == 0 and (march.center + march.posts[n]).distance_to(_tamer) < reach:
				march.taken[n] = 1
				posts.append(march.posts[n])
	else:
		for n: int in SPOT_TRIES * config.refill_amount:
			if posts.size() >= mini(ready, config.refill_amount):
				break
			var spot: Vector2 = config.lair + Vector2.from_angle(march.arc.x + march.arc.y * _rng.randf_range(-0.5, 0.5)) * (config.lair_radius + config.muster_ring.y + _rng.randf() * config.gate_back)
			if spot.distance_to(_tamer) < reach and (_view.size() < 3 or not Geometry2D.is_point_in_polygon(spot - _tamer, _view)):
				posts.append(spot - march.center)
	if not posts.is_empty():
		band_wanted.emit(march.band, march.center, posts, config.strongholds[march.place].element, config.element_share, _stage_two())


func _draw_ranks(march: March, share: int) -> void:
	march.taken.resize(share)
	march.taken.fill(0)
	march.posts = PackedVector2Array()
	for n: int in share:
		var row: int = n % RANK_ROWS
		var along: float = (floorf(float(n) / RANK_ROWS) + 0.5 * (row % 2) + 0.25) / ceilf(float(share) / RANK_ROWS)
		var out: float = lerpf(config.muster_ring.x, config.muster_ring.y, float(row) / (RANK_ROWS - 1))
		march.posts.append(config.lair + Vector2.from_angle(march.arc.x + march.arc.y * (along - 0.5)) * (config.lair_radius + out) - march.center)


func _ranks_of(k: int) -> March:
	for march: March in _marches:
		if march.kind == Kind.RANKS and march.place == k:
			return march
	return null


func _tell_aways() -> void:
	var indexes: PackedInt32Array = PackedInt32Array()
	for k: int in _away.size():
		if _away[k] == 1:
			indexes.append(k)
	aways_changed.emit(indexes)


# --- La guerra fra corrotti ------------------------------------------------------------------

## Da ZonesEvents: una parte di questi due eserciti esce, e in tanti secondi è qui.
func on_war_called(rivals: Vector2i, at: Vector2, seconds: float) -> void:
	_rivals = []
	_war_at = at
	_war = false
	_war_shares = Vector2.ZERO
	_war_time = 0.0
	_fallen = Vector2i.ZERO
	for k: int in [rivals.x, rivals.y]:
		var home: Vector2 = config.strongholds[k].center
		var march: March = _new_march(Kind.WARRIORS, k, home)
		march.whole = _armies[k]
		march.size = floori(_armies[k] * config.war_out)
		march.detour = at
		march.pace = home.distance_to(at) / seconds
		band_hurried.emit(march.band, maxf(march.pace, config.war_run))
		band_warring.emit(march.band)
		_rivals.append(march)
	var way: Vector2 = config.strongholds[rivals.x].center.direction_to(config.strongholds[rivals.y].center)
	_rivals[0].front = way
	_rivals[1].front = -way
	_tell_warriors()


## Si combattono da tanto (0-1, per parte): i numeri scendono un colpo alla volta.
func on_war_worn(shares: Vector2) -> void:
	if not _war:
		_war = true
		_war_time = 0.0
		_beat_left = 0.0
	_war_shares = shares


## Il domatore ha scelto chi perde (0 o 1): quelli si difendono da chi gli va vicino e i mostri li
## mirano, gli altri combattono con lui.
func on_war_picked(side: int) -> void:
	band_settled.emit(_rivals[side].band)
	band_ordered.emit(_rivals[side].band, false)
	band_helped.emit(_rivals[1 - side].band)


## Hanno visto il domatore, o sono allo stremo: smettono, e chi resta se la prende con lui.
func on_war_broken() -> void:
	if not _war:
		return
	_war = false
	band_helped.emit(-1)
	_wear_war()
	for march: March in _rivals:
		if _marches.has(march) and march.kind == Kind.WARRIORS:
			band_settled.emit(march.band)


## Finita: chi resta torna a casa. Se il domatore non ha fatto la sua parte i superstiti di chi
## ha perso vanno con chi ha vinto (winner; -1 = nessuno).
func on_war_ended(_won: bool, winner: int, loser: int) -> void:
	_war = false
	for march: March in _rivals:
		if not _marches.has(march) or march.kind != Kind.WARRIORS:
			continue
		_marches.erase(march)
		if winner >= 0 and march.place == loser:
			_armies[loser] = maxi(_armies[loser] - march.size, 0)
			_armies[winner] += march.size
			march.place = winner
		_send_leavers(march.band, march.place, march.center, march.field, true)
	_rivals = []
	armies_changed.emit(_armies.duplicate())


# Un colpo: qualcuno vola via, qualcuno cade, e i numeri scendono.
func _run_war(sim_delta: float) -> void:
	_war_time += sim_delta
	_beat_left -= sim_delta
	if _beat_left > 0.0:
		return
	_beat_left += config.war_beat
	_wear_war()
	var falls: Vector2i = Vector2i.ZERO
	for n: int in 2:
		falls[n] = maxi(_rivals[n].field - _seen_warriors(_rivals[n]), 0)
	if _rivals[0].field + _rivals[1].field == 0:
		return
	var way: Vector2 = _rivals[0].front
	bands_clashed.emit(Vector2i(_rivals[0].band, _rivals[1].band), _war_at, way, falls)
	var wide: float = config.war_space * config.war_field / config.war_rows * 0.5
	var spot: Vector2 = _war_at + way.orthogonal() * _rng.randf_range(-wide, wide) + way * _rng.randf_range(-1.0, 1.0)
	var color: Color = config.strongholds[_rivals[_rng.randi() % 2].place].element.color
	clash_shown.emit(TechniqueData.Shape.CIRCLE, spot, spot, CLASH_SIZE, color, TechniqueData.Vfx.BURST)


func _wear_war() -> void:
	for n: int in _rivals.size():
		var march: March = _rivals[n]
		var lost: int = floori(march.whole * (1.0 - config.war_keeps) * _war_shares[n])
		var more: int = clampi(lost - march.lost, 0, march.size)
		march.lost = lost
		march.size -= more
		_armies[march.place] = maxi(_armies[march.place] - more, 0)
	armies_changed.emit(_armies.duplicate())
	_tell_warriors()


# Quanti se ne vedono in campo, più si combatte e meno sono.
func _seen_warriors(march: March) -> int:
	var share: float = minf(_war_shares[maxi(_rivals.find(march), 0)], 1.0)
	return mini(march.size, roundi(config.war_field * lerpf(1.0, config.war_thin, share)))


# Vanno al posto, poi si tirano indietro e tornano addosso; dopo, combattono il domatore.
func _run_warriors(march: March, far: float, sim_delta: float) -> void:
	if _war:
		var back: float = config.war_sway * (absf(sin(_war_time * SWAY_BEAT)) - 0.5)
		march.center = march.center.move_toward(march.detour - march.front * back, config.war_run * 2.0 * sim_delta)
	elif not march.attacks:
		march.center = march.center.move_toward(march.detour, maxf(march.pace, config.war_run) * sim_delta)
	if march.field > 0:
		band_moved.emit(march.band, march.center)
	elif far < config.band_wake:
		_draw_up(march)
	if _war or _war_time <= 0.0:
		return
	var now: bool = march.field > 0 and far < (config.war_notice if not march.attacks else config.band_give_up)
	if now != march.attacks:
		march.attacks = now
		band_ordered.emit(march.band, now)


# In file, faccia al nemico, tutti insieme.
func _draw_up(march: March) -> void:
	var amount: int = mini(_seen_warriors(march), config.max_alive - _alive())
	if amount <= 0:
		return
	var posts: PackedVector2Array = PackedVector2Array()
	var files: int = ceili(float(amount) / config.war_rows)
	for n: int in amount:
		var across: float = (floorf(float(n) / config.war_rows) - (files - 1) * 0.5 + _rng.randf_range(-0.3, 0.3)) * config.war_space
		var deep: float = (n % config.war_rows + 0.8 + _rng.randf_range(-0.3, 0.3)) * config.war_space
		posts.append(march.front.orthogonal() * across - march.front * deep)
	var place: StrongholdData = config.strongholds[march.place]
	band_wanted.emit(march.band, march.center, posts, place.element, config.element_share, _stage_two())


# I posti vuoti, sempre da dove non si vede: finché si combattono in coda alla schiera; quando se la
# prendono col domatore da più lontano, e di più.
func _refill_warriors(march: March) -> void:
	var most: int = mini(march.size, config.war_field) if march.attacks else _seen_warriors(march)
	var missing: int = mini(mini(most - march.field, config.refill_amount), config.max_alive - _alive())
	var wide: float = config.war_space * config.war_field / config.war_rows * 0.5
	var posts: PackedVector2Array = PackedVector2Array()
	for n: int in maxi(missing, 0) * 3:
		var post: Vector2 = march.front.orthogonal() * _rng.randf_range(-wide, wide) - march.front * config.war_space * (config.war_rows + _rng.randf() * 4.0)
		if march.attacks:
			post = -march.front.rotated(_rng.randf_range(-0.8, 0.8)) * _rng.randf_range(WAR_BEHIND.x, WAR_BEHIND.y)
		if posts.size() < missing and (_view.size() < 3 or not Geometry2D.is_point_in_polygon(march.center + post - _tamer, _view)):
			posts.append(post)
	if not posts.is_empty():
		var place: StrongholdData = config.strongholds[march.place]
		band_wanted.emit(march.band, march.center, posts, place.element, config.element_share, _stage_two())


func _tell_warriors() -> void:
	if _rivals.size() == 2:
		warriors_changed.emit(Vector2i(maxi(_rivals[0].size, 0), maxi(_rivals[1].size, 0)))


# Una banda compare tutta insieme, ancora lontana.
func _wake(march: March) -> void:
	var amount: int = mini(march.size - march.field, config.max_alive - _alive())
	if march.kind == Kind.GUARD:
		amount = mini(amount, config.errands[march.place].field)
	if amount <= 0:
		return
	if march.kind == Kind.GUARD:
		var errand: ZonesErrandData = config.errands[march.place]
		var around: PackedVector2Array = PackedVector2Array()
		for n: int in amount:
			around.append(Vector2.from_angle(_rng.randf() * TAU) * errand.spread * sqrt(_rng.randf_range(0.12, 1.0)))
		band_wanted.emit(march.band, march.center, around, errand.element, config.element_share, _stage_two())
		return
	var place: StrongholdData = config.strongholds[march.place]
	var way: Vector2 = march.center.direction_to(place.center) if march.is_column else Vector2.from_angle(march.angle + PI * 0.5)
	var posts: PackedVector2Array = PackedVector2Array()
	for n: int in amount:
		if march.is_column:
			var across: float = _rng.randf_range(-config.column_spread.x, config.column_spread.x)
			var along: float = _rng.randf_range(-config.column_spread.y, config.column_spread.y)
			posts.append(way * along + way.orthogonal() * across)
		else:
			posts.append(_somewhere(config.crowd_spread(march.size) if march.kind == Kind.FUGITIVES else config.patrol_spread))
	band_wanted.emit(march.band, march.center, posts, place.element, config.element_share, _stage_two())


func _send_column() -> void:
	var target: int = _nearest_standing(config.lair)
	if target < 0:
		return
	var march: March = _new_march(Kind.COLUMN, target, config.lair)
	march.size = config.column_size
	column_departed.emit(target, march.size)


func _nearest_standing(from: Vector2) -> int:
	var best: int = -1
	for k: int in _armies.size():
		if _freed[k] == 0 and (best < 0 or from.distance_to(config.strongholds[k].center) < from.distance_to(config.strongholds[best].center)):
			best = k
	return best


func _tell_marchers() -> void:
	var centers: PackedVector2Array = PackedVector2Array()
	var sizes: PackedInt32Array = PackedInt32Array()
	var kinds: PackedByteArray = PackedByteArray()
	for march: March in _marches:
		if march.kind in [Kind.SCATTERED, Kind.GUARD, Kind.HOST, Kind.AMBUSH, Kind.LEAVERS] or (march.kind == Kind.PATROL and _away[march.place] == 1):
			continue
		# Appena usciti, o arrivati: lì c'è già il numero della roccaforte, o il segno dell'evento.
		if march.kind == Kind.WARRIORS and (march.center.distance_to(march.detour) < config.war_notice or config.strongholds[march.place].depth(march.center) < WAR_SHOWN):
			continue
		centers.append(march.center)
		sizes.append(march.size if march.kind != Kind.FUGITIVES else march.size - floori(march.whole * (1.0 - config.caught_share)))
		kinds.append(march.kind)
	marchers_changed.emit(centers, sizes, kinds)
