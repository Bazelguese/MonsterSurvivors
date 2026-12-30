class_name SquadNest
extends RefCounted
## Il cuculo (GaugeData.Fill.NEST): dov'è il nido, quanti lo stanno imboccando (li tiene l'orda,
## HordeWiles), e le sue passive Genitori premurosi e L'uovo nel nido. È un pezzo della Squadra: i segnali
## sono i suoi.

const Effect := PassiveData.Effect

var _squad: Squad
## L'uovo di ogni cuculo in riserva: [dove, quanti secondi restano].
var _eggs: Dictionary[int, Array] = {}
var _kept: Dictionary[int, bool] = {}
var _ready: PackedInt32Array = PackedInt32Array()


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.NEST else null


func reset(m: int = -1) -> void:
	for k: int in _kept.keys():
		if m == -1 or k == m:
			_squad.nest_gone.emit(k)
			_kept.erase(k)
	for k: int in _eggs.keys():
		if m == -1 or k == m:
			_squad.bait_gone.emit(HordeWiles.Bait.EGG, k)
			_eggs.erase(k)


func advance(sim_delta: float) -> void:
	for k: int in _eggs.keys():
		_eggs[k][1] -= sim_delta
		if _eggs[k][1] <= 0.0:
			_eggs.erase(k)
	var parents: PackedInt32Array = PackedInt32Array()
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null:
			continue
		if not _squad._stands(m):
			if _kept.has(m):
				_squad.nest_gone.emit(m)
				_kept.erase(m)
				_squad._gauges.carry(m, 0)
			continue
		_keep(m, _squad._world_positions[m])
		var passive: PassiveData = _squad._inborn.with(m, Effect.DOTING_PARENTS)
		if passive != null and _squad._gauges.value(m) >= passive.count:
			parents.append(m)
	if parents != _ready:
		_ready = parents
		_squad.parents_ready_changed.emit(parents)


func _keep(m: int, at: Vector2) -> void:
	var gauge: GaugeData = gauge_of(m)
	_kept[m] = true
	_squad.nest_kept.emit(m, at, gauge.radius, roundi(_squad._gauges.usual(m)), gauge.hold_seconds, gauge.seconds_each)


## L'orda dice quanti ne sta ingannando adesso.
func told(m: int, fooled: int) -> void:
	if gauge_of(m) != null and _kept.has(m):
		_squad._gauges.carry(m, fooled)


## Il mostro m va in riserva da at: lascia l'uovo.
func leaves(m: int, at: Vector2) -> void:
	var passive: PassiveData = _squad._inborn._grown(m)
	if passive == null or passive.effect != Effect.EGG_IN_NEST or _squad._is_down(m) or gauge_of(m) == null:
		return
	_eggs[m] = [at, passive.seconds]
	_squad.bait_left.emit(HordeWiles.Bait.EGG, m, at, passive.radius, passive.seconds)


## Il mostro m entra in campo: se il suo uovo c'è ancora, esce da lì (INF = no).
func hatches(m: int) -> Vector2:
	if not _eggs.has(m) or gauge_of(m) == null:
		return Vector2.INF
	var at: Vector2 = _eggs[m][0]
	_eggs.erase(m)
	# Il nido è già lì: chi covava non si sveglia nel mezzo.
	_keep(m, at)
	_squad.egg_hatched.emit(m, at, gauge_of(m).hold_seconds)
	return at
