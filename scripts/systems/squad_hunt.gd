class_name SquadHunt
extends RefCounted
## Le prede del pipistrello (GaugeData.Fill.PREY): quando ne va a prendere un'altra, cosa ne fanno
## Talon Drop e Grim Visage, e il compagno che si porta via dai guai (Salta su!). I nemici presi li
## tiene l'orda (HordePrey). È un pezzo della Squadra: i segnali sono i suoi.

const Effect := PassiveData.Effect
## Se non c'era nessuno da prendere, riprova dopo tanto.
const RETRY_SECONDS: float = 0.3
## In sella prende solo chi è così vicino.
const RIDDEN_REACH: float = 2.6
## Salta su!: quanto corrono, quanto si alzano, e quanto restano fuori prima di tornare.
const HOP_SPEED: float = 15.0
const HOP_HEIGHT: float = 1.5
const HOP_STAY: float = 0.7
## Quanto dopo il colpo di Talon Drop cadono le prede.
const DROP_LATE: float = 0.07

var _squad: Squad
var _wait: Dictionary[int, float] = {}
## Dove l'orda ha visto chi prendere (risposta a prey_sought).
var _seen: Vector2 = Vector2.INF
## Coi frutti: chi deve andare a prenderne una e aspetta di finire la picchiata.
var _ready: Dictionary[int, bool] = {}
## Chi sta piombando con le prede: [secondi che mancano, dove, raggio, colpo che prendono]. Cadono
## un attimo dopo il colpo, che se no le prenderebbe anche lui.
var _falling: Dictionary[int, Array] = {}
var _told: bool = false


func _init(squad: Squad) -> void:
	_squad = squad


func _gauge(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.PREY else null


## Il mostro m non è più quello, è a terra o esce: le lascia lì.
func reset(m: int) -> void:
	_falling.erase(m)
	_wait.erase(m)
	_ready.erase(m)
	if _gauge(m) != null or _squad._gauges.value(m) > 0.0:
		_squad.prey_let_go.emit(m)


func advance(sim_delta: float) -> void:
	var sizes: PackedFloat32Array = PackedFloat32Array()
	var hunts: bool = false
	for m: int in _squad.monsters.size():
		sizes.append(_squad.monsters[m].stages[_squad._stage[m]].sprite_size if not _squad.monsters[m].stages.is_empty() else 1.0)
		hunts = hunts or _gauge(m) != null
	if not hunts and not _told:
		return
	_told = hunts
	_squad.claws_moved.emit(_squad._world_positions, sizes)
	if sim_delta <= 0.0:
		return
	for m: int in _falling.keys():
		_falling[m][0] -= sim_delta
		if _falling[m][0] <= 0.0:
			_squad.prey_dropped.emit(m, _falling[m][1], _falling[m][2], _falling[m][3], _squad._inborn.with(m, Effect.SPOILED) != null)
			_falling.erase(m)
	for m: int in _squad.monsters.size():
		_ready.erase(m)
		var gauge: GaugeData = _gauge(m)
		if gauge == null or _squad._gauges.is_full(m) or _falling.has(m):
			_wait.erase(m)
			continue
		_wait[m] = _wait.get(m, gauge.seconds_each) - sim_delta
		if _wait[m] > 0.0:
			continue
		var ridden: bool = m == _squad._ridden and not _squad._is_down(m)
		if not ridden and _squad._fruits.recipe(m) != null and _squad._charges.is_loose(m) and _squad._charges.is_butting(m):
			_ready[m] = true
			continue
		_wait[m] = RETRY_SECONDS
		if not ridden and (not _squad._charges.is_loose(m) or _squad._charges.is_butting(m)):
			continue
		_seen = Vector2.INF
		_squad.prey_sought.emit(m, _squad._tamer_pos, RIDDEN_REACH if ridden else gauge.radius, _takes_big(m))
		if not _seen.is_finite():
			continue
		_wait[m] = gauge.seconds_each
		if ridden:
			pounced(m, _seen)
		else:
			_squad._charges.swoop(m, _seen)


## Se il mostro m ha una preda da andare a prendere appena finisce la picchiata.
func is_waiting(m: int) -> bool:
	return _ready.has(m)


func _takes_big(m: int) -> bool:
	return _squad._inborn.with(m, Effect.BIG_GAME) != null and _squad._gauges.value(m) < 0.5


func seen(at: Vector2) -> void:
	_seen = at


## È arrivato addosso a chi aveva visto.
func pounced(m: int, at: Vector2) -> void:
	if _gauge(m) != null:
		_squad.prey_grabbed.emit(m, at, _gauge(m).hold_seconds, _takes_big(m))


## La mossa move del mostro m, che aveva held prede, è partita da from verso to. over = sono più di
## quante ne tiene.
func launched(m: int, move: TechniqueData, held: float, over: bool, from: Vector2, to: Vector2) -> void:
	if _gauge(m) == null or held < 0.5:
		return
	if move.prey_focus > 0.0:
		_squad.prey_devoured.emit(m, move)
	elif move.prey_damage > 0.0:
		var blow: AttackInfo = AttackInfo.new(move.damage * _squad._gauges.worth(m, move, held, over) * move.prey_damage, move.type, false)
		blow.source = m
		blow.technique = move
		blow.can_react = false
		move.fill_states(blow, 1.0)
		blow.affinity = _squad._stat_multiplier(m, MonsterData.Stat.AFFINITY)
		# La mossa in campo ha già dentro le statistiche di chi la usa. Lo stesso conto del combattimento: quando arriva il colpo.
		var flight: float = from.distance_to(to) / move.dash_speed if move.dash_speed > 0.0 else 0.0
		_falling[m] = [flight + DROP_LATE, to, move.radius, blow]


## Salta su!: il mostro carrier porta mate fuori dall'attacco di un élite, in to.
func hop(carrier: int, mate: int, to: Vector2) -> void:
	for m: int in [mate, carrier] as Array[int]:
		if m == _squad._ridden or _squad._dashing[m] == 1 or _squad._is_out(m) or _squad._is_down(m):
			continue
		var from: Vector2 = _squad._world_positions[m]
		_squad._hold_position[m] = from
		_squad._start_dash(m, to + (Vector2.ZERO if m == mate else Vector2(0.5, -0.3)), maxf(HOP_SPEED, from.distance_to(to) / 0.3), true)
		_squad._leap_from[m] = from
		_squad._leap_height[m] = HOP_HEIGHT
		_squad._begin_arc(m, from, _squad._dash_target[m])
		_squad._stay_left[m] = HOP_STAY
