class_name ZonesAltars
extends Node
## Gli altari dei cimeli (docs/superpowers/specs/2026-12-26-cimeli-3d-altare-design.md): deciso il
## patto, dove è caduto il guardiano se ne alza uno; un altro dove cade l'ultimo ladro. Con E, da
## vicino, si apre la scelta fra tre (ZonesRelics la sorteggia in quel momento); il cimelio preso
## resta lì sopra per tutta la partita. Un altare non scade e non ferma nessuno. Qui stanno posto,
## stato e tasto; parla solo a segnali.

## Si alza; aspetta che qualcuno scelga; porta il cimelio; il cimelio l'hanno i ladri (grigio);
## il cimelio non si ha più (vuoto e spento).
enum State { RISING, WAITING, HOLDING, LOST, SPENT }

## Un altare. Chi lo riceve lo legge e basta.
class Altar:
	var at: Vector2 = Vector2.ZERO
	## Da che parte guarda (radianti attorno alla verticale): verso il domatore, quando si alza.
	var turn: float = 0.0
	## Per la schermata: da dove viene il cimelio.
	var from: String = ""
	var state: State = State.RISING
	## Secondi di gioco da quando ha cominciato ad alzarsi.
	var age: float = 0.0
	var relic: RelicData

signal altars_changed(altars: Array[Altar])
## L'altare che si può usare adesso (-1 = nessuno).
signal prompt_changed(index: int)
## Si vuole scegliere: quale altare, e da dove viene.
signal opened(index: int, from: String)
signal told(what: String, more: String, color: Color)
signal strike_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: TechniqueData.Vfx, sheet: VfxSheet)
signal shaken(amount: float)
signal sound_wanted(sound: SoundData)

const COLOR: Color = Color(0.93, 0.84, 0.62)
const DUST: Color = Color(0.5, 0.47, 0.42)
## Attorno agli altri tasti E e alla tana ci vuole posto per tutti e due, più questo poco.
const ROOM: float = 0.5
## Una pietra o una vena non hanno un tasto: basta non salirci sopra.
const ERRAND_ROOM: float = 5.0
## Quanto sta dentro il bordo della mappa.
const EDGE: float = 8.0
## Come si cerca il posto: giri sempre più larghi, a passi di così, con tanti punti l'uno.
const SEARCH_STEP: float = 1.0
const SEARCH_POINTS: int = 24
const SEARCH_FAR: float = 70.0

@export var config: ZonesConfig
@export var arena: ArenaConfig
@export var rise_sound: SoundData
@export var place_sound: SoundData

var _altars: Array[Altar] = []
# Quelli da alzare: [dove è caduto, da dove viene], uno alla volta.
var _due: Array[Array] = []
var _wait: float = 0.0
# Dove è caduto l'ultimo guardiano di ogni roccaforte, e quali hanno già dato il loro (il guardiano
# può cadere due volte: la caccia). E dove è caduto l'ultimo di un evento.
var _fallen: Dictionary[int, Vector2] = {}
var _given: Dictionary[int, bool] = {}
var _host_fell: Vector2 = Vector2.INF
# Le costruzioni: dove (x, z) e quanto posto vogliono attorno.
var _solids: PackedVector3Array = PackedVector3Array()
var _trader: Vector2 = Vector2.INF
# Chi dorme in fondo ai fuochi fatui: si sceglie con E.
var _sleepers: PackedVector2Array = PackedVector2Array()
var _owned: Array[RelicData] = []
var _lost: Array[RelicData] = []
var _look_again: bool = false
var _tamer: Vector2 = Vector2.ZERO
var _prompt: int = -1
var _pact_near: bool = false
var _choosing: bool = false
var _scene: bool = false
var _over: bool = false
var _sim_speed: float = 1.0


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	if not _due.is_empty() and not _over and not _choosing and not _scene:
		_wait -= sim_delta
		if _wait <= 0.0:
			_wait = config.relic_delay
			_raise(_due.pop_front())
	for altar: Altar in _altars:
		if altar.state == State.RISING:
			altar.age += sim_delta
			if altar.age >= config.altar_rise_seconds:
				altar.state = State.WAITING
				altars_changed.emit(_altars)
	if _look_again:
		_weigh_relics()
	var now: int = -1
	if not _over and not _choosing and not _scene and not _pact_near:
		for k: int in _altars.size():
			if _altars[k].state == State.WAITING and _tamer.distance_to(_altars[k].at) <= config.altar_reach:
				now = k
	if now != _prompt:
		_prompt = now
		prompt_changed.emit(now)


func _unhandled_input(event: InputEvent) -> void:
	if _prompt >= 0 and event.is_action_pressed(&"pact"):
		get_viewport().set_input_as_handled()
		opened.emit(_prompt, _altars[_prompt].from)


func altars() -> Array[Altar]:
	return _altars


## Quanti aspettano ancora, compresi quelli che si stanno alzando.
static func left(all: Array[Altar]) -> int:
	return all.filter(func(altar: Altar) -> bool: return is_unused(altar)).size()


static func is_unused(altar: Altar) -> bool:
	return altar.state == State.RISING or altar.state == State.WAITING


func _raise(due: Array) -> void:
	var altar: Altar = Altar.new()
	altar.at = free_spot(due[0])
	altar.from = due[1]
	var way: Vector2 = _tamer - altar.at
	altar.turn = atan2(way.x, way.y)
	_altars.append(altar)
	altars_changed.emit(_altars)
	strike_shown.emit(TechniqueData.Shape.CIRCLE, altar.at, altar.at, config.altar_dust, DUST, TechniqueData.Vfx.CRACKS, null)
	shaken.emit(config.altar_shake)
	sound_wanted.emit(rise_sound)
	told.emit("Si alza un altare", "Scegli un cimelio quando vuoi: resta qui ad aspettarti", COLOR)


# Un cimelio può passare di mano a metà di un fotogramma (tolto, poi segnato come rubato): si guarda
# quando i segnali sono arrivati tutti.
func _weigh_relics() -> void:
	_look_again = false
	var moved: bool = false
	for altar: Altar in _altars:
		if altar.relic == null:
			continue
		var now: State = State.HOLDING if _owned.has(altar.relic) else (State.LOST if _lost.has(altar.relic) else State.SPENT)
		moved = moved or now != altar.state
		altar.state = now
		if now == State.SPENT:
			altar.relic = null
	if moved:
		altars_changed.emit(_altars)


# --- Il posto ---------------------------------------------------------------------------

## Dove si alza chi dovrebbe alzarsi qui: il punto più vicino col posto che serve. Le costruzioni
## vogliono altar_room attorno; se così finirebbe più lontano di altar_shift ci si accontenta di
## altar_near, ma i posti degli altri tasti E restano liberi sempre.
func free_spot(wanted: Vector2) -> Vector2:
	var strict: PackedVector3Array = _keys()
	for close: bool in [false, true]:
		var far: float = SEARCH_FAR if close else config.altar_shift
		var ring: float = 0.0
		while ring <= far:
			var best: Vector2 = Vector2.INF
			var best_room: float = 0.0
			for n: int in (SEARCH_POINTS if ring > 0.0 else 1):
				var spot: Vector2 = wanted + Vector2.from_angle(TAU * n / SEARCH_POINTS) * ring
				var room: float = minf(_room(spot, strict, 1.0), _room(spot, _solids, config.altar_near / config.altar_room if close else 1.0))
				if room >= 0.0 and (best == Vector2.INF or room > best_room) and _is_inside(spot):
					best = spot
					best_room = room
			if best != Vector2.INF:
				return best
			ring += SEARCH_STEP
	return wanted


# Quanto avanza oltre il posto che serve (sotto zero = troppo vicino a qualcosa).
func _room(spot: Vector2, things: PackedVector3Array, share: float) -> float:
	var least: float = INF
	for thing: Vector3 in things:
		least = minf(least, spot.distance_to(Vector2(thing.x, thing.y)) - thing.z * share)
	return least


func _is_inside(spot: Vector2) -> bool:
	return arena.holds(spot, EDGE)


# Tutto ciò che ha un suo tasto E, o che ci si deve vedere accanto: dove, e quanto posto vuole.
func _keys() -> PackedVector3Array:
	var found: PackedVector3Array = PackedVector3Array()
	var add: Callable = func(at: Vector2, reach: float) -> void:
		found.append(Vector3(at.x, at.y, maxf(config.altar_room, reach + config.altar_reach + ROOM)))
	for altar: Altar in _altars:
		add.call(altar.at, config.altar_reach)
	for place: StrongholdData in config.strongholds:
		add.call(place.center + place.prize_spot, config.prize_reach)
		if place.obstacle != null:
			add.call(place.obstacle_at(), place.obstacle.width + config.obstacle_reach)
	for place: StrongholdData in config.places:
		if place.trick != null and place.trick.kind == ZonesTrickData.Kind.BELL:
			add.call(place.center + place.trick.spots[0], place.trick.reach)
	for errand: ZonesErrandData in config.errands:
		if errand.passage != null:
			add.call(errand.at, config.passage_reach)
		else:
			found.append(Vector3(errand.at.x, errand.at.y, ERRAND_ROOM))
	if _trader != Vector2.INF:
		add.call(_trader, config.trader_reach)
	for at: Vector2 in _sleepers:
		add.call(at, config.wisp_reach)
	add.call(config.lair, config.lair_radius + config.lair_reach)
	return found


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn


## Da ZonesMoor: le costruzioni dei luoghi (x, z, quanto posto vogliono attorno).
func on_solids_built(solids: PackedVector3Array) -> void:
	_solids = solids


## Da ZonesGuard: il guardiano di questa roccaforte è caduto qui.
func on_guardian_down(index: int, at: Vector2) -> void:
	_fallen[index] = at


## Da ZonesGuard: deciso il patto. Uno per roccaforte.
func on_guardian_settled(index: int) -> void:
	if config.relics.is_empty() or _given.has(index) or _over:
		return
	_given[index] = true
	var place: StrongholdData = config.strongholds[index]
	_call(_fallen.get(index, place.center + place.prize_spot), "Bottino: %s" % place.display_name)


## Dall'orda: l'ultimo caduto del gruppo di un evento.
func on_host_felled(at: Vector2) -> void:
	_host_fell = at


## Dagli eventi: ladri battuti.
func on_loot_won() -> void:
	if not config.relics.is_empty() and not _over:
		_call(_host_fell if _host_fell != Vector2.INF else _tamer, ZonesRelics.THIEVES)


func _call(at: Vector2, from: String) -> void:
	if _due.is_empty():
		_wait = config.relic_delay
	_due.append([at, from])


## Dagli eventi: il viandante, finché c'è.
func on_event_shown(show: ZonesEvents.Show) -> void:
	_trader = show.at if show != null and show.event.kind == ZonesEventData.Kind.TRADER else Vector2.INF


## Da ZonesWisps: le creature che dormono.
func on_guests_told(guests: Array[ZonesWisps.Guest]) -> void:
	_sleepers = PackedVector2Array()
	for guest: ZonesWisps.Guest in guests:
		if not guest.is_taken and not guest.flees:
			_sleepers.append(guest.at)


## Da ZonesRelics: il cimelio scelto a questo altare.
func on_relic_placed(index: int, relic: RelicData) -> void:
	_altars[index].relic = relic
	_altars[index].state = State.HOLDING
	sound_wanted.emit(place_sound)
	altars_changed.emit(_altars)


func on_relics_changed(owned: Array[RelicData]) -> void:
	_owned = owned
	_look_again = true


func on_relics_dimmed(lost: Array[RelicData]) -> void:
	_lost = lost
	_look_again = true


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_pact_prompt_changed(elite_id: int) -> void:
	_pact_near = elite_id >= 0


func on_choosing_changed(active: bool) -> void:
	_choosing = active


func on_scene_changed(active: bool) -> void:
	_scene = active


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_descended() -> void:
	_over = true


func on_giant_surfaced(_center: Vector2) -> void:
	_over = true


func on_boss_requested(_at: float) -> void:
	_over = true


func on_run_ended(_survived: bool, _at: float) -> void:
	_over = true
