class_name SquadCalm
extends RefCounted
## La rana che medita (GaugeData.Fill.CALM): la calma cresce finché nessuno ferisce il domatore, e se lo
## feriscono si dimezza. La si vede da quanto si alza da terra. Con lei Deep Breath e le passive Ninna
## nanna, Acqua cheta e Lascia correre. È un pezzo della Squadra: i segnali sono i suoi.

const Effect := PassiveData.Effect
## Quanto si alza alla calma massima, in altezze del suo disegno, e in quanto ci arriva.
const HIGH: float = 0.42
const RISE_SPEED: float = 2.5
## Il Tonfo: in quanti secondi cade, e in quanti risale.
const DROP: float = 0.12
const CLIMB: float = 0.7

var _squad: Squad
var _shown: Dictionary[int, float] = {}
## Da quanto è caduta (il Tonfo).
var _fell: Dictionary[int, float] = {}
## Quale raffica è questa, per Acqua cheta.
var _burst: int = 0
var _told: Dictionary[int, bool] = {}
var _lets: bool = false


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.CALM else null


func reset(m: int = -1) -> void:
	for memory: Dictionary in [_shown, _fell]:
		for k: int in memory.keys():
			if m == -1 or k == m:
				memory.erase(k)
	for k: int in _told.keys():
		if m == -1 or k == m:
			_told.erase(k)
			_squad.calm_lost.emit(k)


## Quanti punti interi di calma ha.
func points(m: int) -> int:
	return floori(_squad._gauges.value(m) + 0.001) if gauge_of(m) != null else 0


func advance(sim_delta: float) -> void:
	var lets: bool = false
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null:
			continue
		if not _squad._stands(m):
			_shown[m] = 0.0
			if _told.erase(m):
				_squad.calm_lost.emit(m)
			continue
		_squad._gauges.rise(m, sim_delta / gauge.seconds_each)
		_shown[m] = lerpf(_shown.get(m, 0.0), _squad._gauges.share(m), 1.0 - exp(-RISE_SPEED * sim_delta))
		_fell[m] = _fell.get(m, INF) + sim_delta
		var full: bool = _squad._gauges.is_full(m)
		lets = lets or full and _squad._inborn.with(m, Effect.LET_IT_PASS) != null
		if _squad._inborn.with(m, Effect.LULLABY) != null or _squad._inborn.with(m, Effect.STILL_WATER) != null:
			_told[m] = true
			_squad.calm_told.emit(m, _squad._world_positions[m], points(m), full, _burst)
		elif _told.erase(m):
			_squad.calm_lost.emit(m)
	if lets != _lets:
		_lets = lets
		_squad.lets_pass_changed.emit(lets)


## Quanto è sollevato da terra il disegno del mostro m.
func lift_of(m: int) -> float:
	if gauge_of(m) == null or m == _squad._ridden or _squad._is_down(m):
		return 0.0
	var since: float = _fell.get(m, INF)
	var up: float = 1.0
	if since < DROP + CLIMB:
		up = 1.0 - since / DROP if since < DROP else smoothstep(0.0, 1.0, (since - DROP) / CLIMB)
	return HIGH * _shown.get(m, 0.0) * _squad._sprite_size(m) * up


## Il Tonfo: si lascia cadere.
func thumped(m: int) -> void:
	if gauge_of(m) != null:
		_fell[m] = 0.0


## Qualcuno ha ferito il domatore: la calma di chi è in campo si dimezza.
func tamer_hurt() -> void:
	for m: int in _squad.monsters.size():
		if gauge_of(m) != null and _squad._stands(m):
			_squad._gauges._put(m, floorf(points(m) * 0.5))


## Lascia correre: il colpo è passato attraverso, e la calma è finita.
func let_pass() -> void:
	_lets = false
	for m: int in _squad.monsters.size():
		if gauge_of(m) != null and _squad._inborn.with(m, Effect.LET_IT_PASS) != null and _squad._gauges.is_full(m):
			_squad._gauges._put(m, 0.0)
			return
	_squad.lets_pass_changed.emit(false)


func open_burst() -> void:
	_burst += 1


## La mossa è partita. Deep Breath a calma piena: ognuno ha subito pronta la mossa che aspetta di più.
func launched(m: int, move: TechniqueData) -> void:
	if not move.full_readies or not _squad._gauges.is_full(m):
		return
	for mate: int in _squad.monsters.size():
		if mate != m and _squad._stands(mate):
			_squad._inborn.readies_longest(mate)
	_squad.technique_cooldowns_changed.emit(_squad._cooldown_left)
	_squad.deed_done.emit(&"DEEP_CALM", 1, m)


## Cosa promette la mossa con quella calma ("" = niente).
func note_for(m: int, move: TechniqueData) -> String:
	if move.full_readies and gauge_of(m) != null:
		return "calma piena: i compagni hanno subito pronta la mossa che aspetta di più" if _squad._gauges.is_full(m) else ""
	return ""
