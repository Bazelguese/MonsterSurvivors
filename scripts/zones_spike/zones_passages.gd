class_name ZonesPassages
extends Node
## I passaggi "Vai tu!" (docs/PIANO_OSTACOLI.md, sezione 4): con E un mostro adatto va da solo
## in un cunicolo, a spingere un masso o in cima a una sporgenza, e torna dopo un po' col
## premio. Va prima chi è in riserva; uno del campo lascia la squadra con uno in meno, e se
## gli altri cadono tutti torna di corsa senza premio (decisioni di Davide, 2026-12-24). Qui
## ci sono le regole, solo a segnali: chi è in campo lo sa ReserveSystem, l'attività finita
## ZonesErrands, il masso colpisce nell'orda; disegnano ZonesPassageView e ZonesPassageHud.

signal told(what: String, more: String, color: Color)
## Per la riserva: questo mostro va, e torna.
signal monster_sent(monster: int)
signal monster_returned(monster: int)
## Per DuelGate: chi del campo è via (-1 = nessuno).
signal away_changed(monster: int)
## Per ZonesErrands: chi era andato è tornato col premio.
signal passage_done(errand: int, called: String)
## A portata di E: quale passaggio, cosa succede, e se si può ("" = niente da dire).
signal prompt_changed(errand: int, text: String, can: bool)
## Quali passaggi la squadra sa fare adesso (1 per attività, 0 se no o se non è un passaggio).
signal fits_changed(fits: PackedByteArray)
## Per il disegno: chi parte, da dove, e quanti secondi ci mette ad arrivare; quanto manca al
## ritorno (0 = nessuno è via); è tornato o è stato richiamato.
signal trip_begun(errand: int, picture: Texture2D, faces_right: bool, size: float, from: Vector2, run: float)
signal trip_left(called: String, seconds: float)
signal trip_over(errand: int)
## Da che parte cadrà il masso; dov'è adesso (rolling falso = si è fermato).
signal boulder_set(errand: int, way: Vector2)
signal boulder_moved(errand: int, at: Vector2, rolling: bool)
signal guard_moved(errand: int, center: Vector2)
signal area_struck(from: Vector2, to: Vector2, radius: float, damage: float, way: Vector2, lift: float, pass_id: int)
signal strike_shown(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, color: Color, vfx: TechniqueData.Vfx, sheet: VfxSheet)
signal sound_wanted(sound: SoundData)
signal shaken(amount: float)
## I premi: la cura, la carta, e la mossa scordata con la sua schermata (ZonesPrizeScreen).
signal tamer_healed(fraction: float)
signal squad_healed
signal card_gifted
signal moves_wanted
signal choice_changed(active: bool)
signal moves_offered(prize: ZonesPrizeData, squad: Array[MonsterData], stages: PackedInt32Array, blocked: PackedStringArray, forgotten: Array, coming: Array)
signal move_gifted(monster: int, move: TechniqueData)

@export var config: ZonesConfig
@export var terrain: TerrainData
@export var arena: ArenaConfig
@export var roll_sound: SoundData

const TELL_EVERY: float = 0.15
## Le direzioni provate per il masso, e quanto lontano deve restare da luoghi, tana e bordo.
const WAYS: int = 24
const CLEAR: float = 6.0
## I colpi del masso si riconoscono da un numero loro (quelli del temporale sono negativi piccoli).
const PASS_ID: int = -1000000
const STOP_SIZE: float = 4.0


# Chi è via.
class Trip:
	var errand: int
	var monster: int
	var called: String
	var in_field: bool
	var run: float
	var clock: float = 0.0


var _started: bool = false
var _sim_speed: float = 1.0
var _tamer: Vector2 = Vector2.ZERO
var _choosing: bool = false
var _scene: bool = false
var _pact_near: bool = false
var _mounted: int = -1
var _done: PackedByteArray = PackedByteArray()
var _squad: Array[MonsterData] = []
var _stages: PackedInt32Array = PackedInt32Array()
var _down: Dictionary[int, bool] = {}
var _field: PackedInt32Array = PackedInt32Array()
var _reserve: PackedInt32Array = PackedInt32Array()
var _hurt: Dictionary[int, bool] = {}
var _tamer_hurt: bool = false
var _trip: Trip
# Il masso: da che parte cade, quali sono già caduti, e quanto ha corso quello che corre.
var _ways: Dictionary[int, Vector2] = {}
var _fallen: Dictionary[int, bool] = {}
var _rolling: int = -1
var _rolled: float = 0.0
var _tell_left: float = 0.0
var _near: int = -1
var _helper: int = -1
var _prompt: String = ""
var _fits: PackedByteArray = PackedByteArray()
# La mossa scordata: si è chiesto l'elenco, o la schermata è aperta; e quella che si impara.
var _asking: bool = false
var _teaching: Array = []


func _process(delta: float) -> void:
	if not _started:
		return
	var sim_delta: float = delta * _sim_speed
	if _rolling >= 0 and sim_delta > 0.0:
		_roll(sim_delta)
	if _trip != null and sim_delta > 0.0:
		_run_trip(sim_delta)
	_tell_left -= delta
	if _tell_left <= 0.0:
		_tell_left = TELL_EVERY
		_tell_fits()
		_tell_prompt()


func _unhandled_input(event: InputEvent) -> void:
	if _near >= 0 and not _choosing and not _scene and event.is_action_pressed(&"pact"):
		get_viewport().set_input_as_handled()
		_send(_near)


## Chi andrebbe adesso (-1 = nessuno).
func helper_for(errand: int) -> int:
	var passage: ZonesPassageData = config.errands[errand].passage
	for monster: int in _reserve:
		if _is_able(passage, monster):
			return monster
	var best: int = -1
	for monster: int in _field:
		# Chi porta il domatore, solo se non c'è nessun altro.
		if _is_able(passage, monster) and _standing() > 1 and (best < 0 or best == _mounted):
			best = monster
	return best


## Se adesso si può mandare qualcuno, e serve (per le prove e la partita automatica).
func can_send(errand: int) -> bool:
	return _is_open(errand) and _trip == null and helper_for(errand) >= 0 and not _is_wasted(errand)


## Chi è via (-1 = nessuno), e la direzione del masso (per le prove).
func away() -> int:
	return _trip.monster if _trip != null else -1


func way_of(errand: int) -> Vector2:
	return _ways.get(errand, Vector2.ZERO)


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_done.resize(config.errands.size())
	_ways.clear()
	_fallen.clear()
	for k: int in config.errands.size():
		var passage: ZonesPassageData = config.errands[k].passage
		if passage != null and passage.kind == ZonesPassageData.Kind.BOULDER:
			_ways[k] = _downhill(config.errands[k].at)
			boulder_set.emit(k, _ways[k])


func on_squad_chosen(_monsters: Array[MonsterData]) -> void:
	_started = true
	for k: int in _ways:
		guard_moved.emit(k, config.errands[k].at + _ways[k] * config.boulder_guards_at)


func on_errand_states_changed(done: PackedByteArray) -> void:
	_done = done


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)


func on_choosing_changed(active: bool) -> void:
	_choosing = active


func on_scene_changed(active: bool) -> void:
	_scene = active


func on_pact_prompt_changed(elite_id: int) -> void:
	_pact_near = elite_id >= 0


func on_mounted_changed(monster: int) -> void:
	_mounted = monster


func on_techniques_ready(_techniques: Array[TechniqueData], owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	for k: int in owner_slots.size():
		if _squad.size() <= owner_slots[k]:
			_squad.resize(owner_slots[k] + 1)
		_squad[owner_slots[k]] = owners[k]


func on_monster_stages_changed(stages: PackedInt32Array) -> void:
	_stages = stages


func on_field_changed(field: PackedInt32Array, reserve: PackedInt32Array) -> void:
	_field = field
	_reserve = reserve


func on_life_changed(monster: int, life: float, max_life: float) -> void:
	_hurt[monster] = life < max_life - 0.5


func on_tamer_hp_changed(hp: int, max_hp: int) -> void:
	_tamer_hurt = hp < max_hp


## Se adesso in campo non c'è più nessuno in piedi, chi è via torna di corsa: prima che
## MonsterHealth conti chi è a terra.
func on_monster_knocked_out(monster: int) -> void:
	_down[monster] = true
	if _trip != null and _trip.in_field and _standing() == 0:
		var errand: int = _trip.errand
		var called: String = _trip.called
		_end_trip()
		told.emit("%s torna di corsa!" % called, "Il premio resta lì: puoi riprovarci", config.errands[errand].shade())


func on_monster_revived(monster: int, _by_tamer: bool) -> void:
	_down.erase(monster)


func on_run_ended(_survived: bool, _elapsed: float) -> void:
	_stop()


func on_boss_requested(_elapsed: float) -> void:
	_stop()


## Chiusi col gigante: chi è via torna subito.
func on_arena_entered(_index: int) -> void:
	_stop()


## Da MovesSystem: se in campo nessuno ha scordato niente, c'è una carta al suo posto.
func on_gift_moves_listed(forgotten: Array, _coming: Array) -> void:
	if not _asking:
		return
	var blocked: PackedStringArray = PackedStringArray()
	var nothing: Array = []
	var free: int = 0
	for monster: int in _squad.size():
		blocked.append("In riserva" if ReserveSystem.is_out(_field, monster) else ("Non ha scordato niente" if (forgotten[monster] as Array).is_empty() else ""))
		nothing.append([] as Array[TechniqueData])
		free += 1 if blocked[monster].is_empty() else 0
	if free == 0:
		_asking = false
		_give_card("Nessuno ha scordato mosse")
		return
	choice_changed.emit(true)
	moves_offered.emit(_moves_prize(), _squad, _stages, blocked, forgotten, nothing)


func on_move_picked(monster: int, move: TechniqueData) -> void:
	if not _asking:
		return
	_asking = false
	choice_changed.emit(false)
	_teaching = [monster, move]
	move_gifted.emit(monster, move)


func on_choice_left() -> void:
	if _asking:
		_asking = false
		choice_changed.emit(false)
		_give_card("Niente mossa")


func on_move_learned(monster: int, move: TechniqueData, _replaced: TechniqueData) -> void:
	if not _teaching.is_empty() and _teaching[0] == monster and _teaching[1] == move:
		_teaching = []


func on_learning_changed(active: bool) -> void:
	if not active and not _teaching.is_empty():
		_teaching = []
		_give_card("Niente mossa")


# --- Chi può andare --------------------------------------------------------------------------

func _is_open(errand: int) -> bool:
	return config.errands[errand].passage != null and _done[errand] == 0


func _is_able(passage: ZonesPassageData, monster: int) -> bool:
	return monster < _squad.size() and monster < _stages.size() and not _down.has(monster) and passage.fits(_squad[monster], _stages[monster])


# Quanti in campo sono in piedi.
func _standing() -> int:
	var count: int = 0
	for monster: int in _field:
		count += 0 if _down.has(monster) else 1
	return count


# Una cura quando state tutti bene.
func _is_wasted(errand: int) -> bool:
	return config.errands[errand].hidden == ZonesErrandData.Gift.CURE and not _tamer_hurt and not _hurt.values().has(true) and not config.errands[errand].is_double


func _tell_fits() -> void:
	var fits: PackedByteArray = PackedByteArray()
	for k: int in config.errands.size():
		fits.append(1 if _is_open(k) and (_trip != null and _trip.errand == k or helper_for(k) >= 0) else 0)
	if fits != _fits:
		_fits = fits
		fits_changed.emit(fits)


func _tell_prompt() -> void:
	var near: int = -1
	var text: String = ""
	var helper: int = -1
	if not _choosing and not _scene and not _pact_near:
		for k: int in config.errands.size():
			if _is_open(k) and _tamer.distance_to(config.errands[k].at) <= config.passage_reach:
				near = k
	if near >= 0:
		helper = helper_for(near)
		if _trip != null:
			helper = -1
			text = "" if _trip.errand == near else "Aspetta che torni %s" % _trip.called
		elif helper < 0:
			text = _why_not(near)
		elif _reserve.has(helper):
			text = "Vai tu, %s! (dalla riserva)" % _name_of(helper)
		else:
			text = "Vai tu, %s! (%d secondi fuori dal campo)" % [_name_of(helper), roundi(config.passage_seconds)]
	if near == _near and helper == _helper and text == _prompt:
		return
	_near = near
	_helper = helper
	_prompt = text
	prompt_changed.emit(near, text, helper >= 0)


func _why_not(errand: int) -> String:
	for monster: int in _reserve + _field:
		if monster < _squad.size() and monster < _stages.size() and config.errands[errand].passage.fits(_squad[monster], _stages[monster]):
			return "%s è a terra" % _name_of(monster) if _down.has(monster) else "%s è l'ultimo in campo" % _name_of(monster)
	return "Nessuno dei tuoi ci riesce"


func _name_of(monster: int) -> String:
	return _squad[monster].name_at(_stages[monster])


# --- Il viaggio -------------------------------------------------------------------------------

func _send(errand: int) -> void:
	var monster: int = helper_for(errand)
	if _trip != null or monster < 0 or not _is_open(errand):
		return
	var data: ZonesErrandData = config.errands[errand]
	if _is_wasted(errand):
		told.emit("State già tutti bene", "La cura resta lì: torna quando serve", data.shade())
		return
	_trip = Trip.new()
	_trip.errand = errand
	_trip.monster = monster
	_trip.called = _name_of(monster)
	_trip.in_field = _field.has(monster)
	_trip.run = maxf(_tamer.distance_to(data.at) / config.passage_run, 0.3)
	var stage: StageData = null if _squad[monster].stages.is_empty() else _squad[monster].stages[_stages[monster]]
	trip_begun.emit(errand, _squad[monster].sprite_at(_stages[monster]), stage.sprite_faces_right if stage != null else _squad[monster].sprite_faces_right,
			stage.sprite_size if stage != null else _squad[monster].sprite_size, _tamer, _trip.run)
	if _trip.in_field:
		away_changed.emit(monster)
	monster_sent.emit(monster)
	told.emit("Vai tu, %s!" % _trip.called, "Torna fra %d secondi: %s" % [roundi(config.passage_seconds), data.gift().to_lower()], data.shade())
	trip_left.emit(_trip.called, config.passage_seconds)
	_tell_left = 0.0


func _run_trip(sim_delta: float) -> void:
	_trip.clock += sim_delta
	var errand: int = _trip.errand
	if _ways.has(errand) and not _fallen.has(errand) and _trip.clock >= _trip.run + config.boulder_wait:
		_fallen[errand] = true
		_rolling = errand
		_rolled = 0.0
		sound_wanted.emit(roll_sound)
		shaken.emit(config.giant_shake.x)
	trip_left.emit(_trip.called, maxf(config.passage_seconds - _trip.clock, 0.01))
	# Torna quando non c'è niente che copre lo schermo.
	if _trip.clock < config.passage_seconds or _choosing or _scene:
		return
	var called: String = _trip.called
	_end_trip()
	passage_done.emit(errand, called)
	_give(config.errands[errand])


func _end_trip() -> void:
	var trip: Trip = _trip
	_trip = null
	monster_returned.emit(trip.monster)
	away_changed.emit(-1)
	trip_over.emit(trip.errand)
	trip_left.emit("", 0.0)
	_tell_left = 0.0


func _stop() -> void:
	if _trip != null:
		_end_trip()
	_started = false
	_near = -1
	_prompt = ""
	prompt_changed.emit(-1, "", false)


# --- Il premio --------------------------------------------------------------------------------

func _give(errand: ZonesErrandData) -> void:
	match errand.hidden:
		ZonesErrandData.Gift.CURE:
			tamer_healed.emit(1.0)
			squad_healed.emit()
		ZonesErrandData.Gift.CARD:
			card_gifted.emit()
		ZonesErrandData.Gift.MOVE:
			_give_move()


func _give_move() -> void:
	_asking = true
	moves_wanted.emit()


func _give_card(why: String) -> void:
	told.emit(why, "Al suo posto c'è una carta", Color.WHITE)
	card_gifted.emit()


# Il premio "Mosse scordate" delle roccaforti, con la frase di qui.
func _moves_prize() -> ZonesPrizeData:
	for prize: ZonesPrizeData in config.prizes:
		if prize.kind == ZonesPrizeData.Kind.MOVES:
			var mine: ZonesPrizeData = prize.duplicate()
			mine.sentence = "Un mostro in campo riprende una mossa che aveva scordato. Con Esc prendi una carta al suo posto."
			return mine
	return null


# --- Il masso ---------------------------------------------------------------------------------

func _roll(sim_delta: float) -> void:
	var from: Vector2 = config.errands[_rolling].at
	var before: float = _rolled
	_rolled = minf(_rolled + config.boulder_speed * sim_delta, config.boulder_far)
	var way: Vector2 = _ways[_rolling]
	area_struck.emit(from + way * before, from + way * _rolled, config.boulder_width, config.boulder_damage, way, config.boulder_lift, PASS_ID - _rolling)
	var still: bool = _rolled >= config.boulder_far
	boulder_moved.emit(_rolling, from + way * _rolled, not still)
	if still:
		strike_shown.emit(TechniqueData.Shape.CIRCLE, from + way * _rolled, from + way * _rolled, STOP_SIZE, config.errands[_rolling].shade(), TechniqueData.Vfx.SHOCKWAVE, null)
		shaken.emit(config.giant_shake.x)
		_rolling = -1


# A valle: la direzione che scende di più, senza finire in un luogo, nella tana o fuori.
func _downhill(at: Vector2) -> Vector2:
	var best: Vector2 = -at.normalized()
	var least: float = INF
	for n: int in WAYS:
		var way: Vector2 = Vector2.from_angle(TAU * n / WAYS)
		var to: Vector2 = at + way * config.boulder_far
		if maxf(absf(to.x), absf(to.y)) > arena.size * 0.5 - CLEAR or not _is_clear(at, to):
			continue
		var low: float = terrain.height_at(to) + terrain.height_at(at + way * config.boulder_far * 0.5)
		if low < least:
			least = low
			best = way
	return best


func _is_clear(a: Vector2, b: Vector2) -> bool:
	for place: StrongholdData in config.places:
		if Geometry2D.get_closest_point_to_segment(place.center, a, b).distance_to(place.center) < place.radius + CLEAR:
			return false
	return Geometry2D.get_closest_point_to_segment(config.lair, a, b).distance_to(config.lair) > config.lair_radius + CLEAR
