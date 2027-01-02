class_name SquadTide
extends RefCounted
## La megattera (GaugeData.Fill.TIDE): la marea che sale e scende da sola attorno a lei, e che l'orda muove
## (HordeTide). Con lei Turn the Tide, Swallow Whole, Relitti, Spiaggiati e La canzone nuova. È un pezzo della Squadra: i
## segnali sono i suoi.

const Effect := PassiveData.Effect

var _squad: Squad
## Quanti secondi di gioco mancano al prossimo giro, e il posto in campo che aveva chi la porta.
var _left: Dictionary[int, float] = {}
var _place: Dictionary[int, int] = {}
var _tended: Dictionary[int, bool] = {}
var _told: Dictionary[int, String] = {}


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.TIDE else null


func reset(m: int = -1) -> void:
	for k: int in _told.keys():
		if m == -1 or k == m:
			_squad.gauge_note_changed.emit(k, "")
			_told.erase(k)
	for k: int in _tended.keys():
		if m == -1 or k == m:
			_drop(k)
	for memory: Dictionary in [_left, _place]:
		for k: int in memory.keys():
			if m == -1 or k == m:
				memory.erase(k)


func _drop(m: int) -> void:
	if _tended.erase(m):
		_squad.tide_dropped.emit(m)
		_squad.sights.tides.erase(m)


func is_rising(m: int) -> bool:
	return gauge_of(m) != null and _squad._gauges.value(m) > 0.5


func advance(sim_delta: float) -> void:
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null:
			continue
		if not _left.has(m):
			_left[m] = gauge.seconds_each
		var at: Vector2 = _centre(m)
		if not at.is_finite():
			_drop(m)
			continue
		_left[m] -= sim_delta
		if _left[m] <= 0.0:
			turn(m)
		else:
			_tend(m, at)
		var note: String = "ancora %d s" % ceili(_left[m])
		if _told.get(m, "") != note:
			_told[m] = note
			_squad.gauge_note_changed.emit(m, note)


# Attorno a chi sta la marea di m: a lei, o con La canzone nuova a chi ha preso il suo posto (INF = si ferma).
func _centre(m: int) -> Vector2:
	if _squad._stands(m):
		_place[m] = _squad._place_of(m)
		return _squad._world_positions[m]
	if not _squad._is_out(m) or _squad._is_down(m) or not _tended.has(m) or not _squad._inborn.has(m, Effect.NEW_SONG):
		return Vector2.INF
	var place: int = _place.get(m, -1)
	var heir: int = _squad._team[place] if place >= 0 and place < _squad._team.size() else -1
	return _squad._world_positions[heir] if heir >= 0 and heir != m and not _squad._is_down(heir) else Vector2.INF


func _tend(m: int, at: Vector2) -> void:
	var gauge: GaugeData = gauge_of(m)
	var tide: HordeTide.Tide = HordeTide.Tide.new()
	tide.at = at
	tide.radius = gauge.radius_at(_squad._stage[m]) * _squad._stat_multiplier(m, MonsterData.Stat.AREA)
	tide.rising = is_rising(m)
	tide.push = gauge.push_speed
	tide.pull = gauge.pull_speed
	tide.reach = gauge.reach
	tide.crowd = gauge.turn_crowd
	tide.big = gauge.big_crowd
	tide.element = _squad.monsters[m].primary_type
	tide.affinity = _squad._stat_multiplier(m, MonsterData.Stat.AFFINITY)
	tide.strands = _squad._inborn.has(m, Effect.STRANDED)
	_tended[m] = true
	_squad.tide_tended.emit(m, tide)
	var share: float = clampf(1.0 - _left[m] / maxf(gauge.seconds_each, 0.01), 0.0, 1.0)
	_squad.sights.tides[m] = [at, tide.radius, tide.rising, share]


## La marea di m si gira, e il tempo ricomincia. Relitti: porta con sé le cose a terra.
func turn(m: int) -> void:
	var at: Vector2 = _centre(m)
	_left[m] = gauge_of(m).seconds_each
	_squad._gauges._put(m, 0.0 if is_rising(m) else 1.0)
	if not at.is_finite():
		return
	_tend(m, at)
	var wrecks: PassiveData = _squad._inborn.with(m, Effect.FLOTSAM_TIDE)
	if wrecks != null:
		_squad.things_washed.emit(at, float(_squad.sights.tides[m][1]), wrecks.radius, is_rising(m))


# --- Le mosse -----------------------------------------------------------------

## La mossa del mostro m sta per partire: Turn the Tide gira la marea, Swallow Whole chiude il suo anello in a.
func lend(m: int, move: TechniqueData, from: Vector2, a: Vector2) -> void:
	move.tide_rises = is_rising(m)
	if move.effect == TechniqueData.Effect.TIDE and gauge_of(m) != null:
		turn(m)
	if move.swallow_seconds > 0.0:
		var radius: float = move.radius * wider(m, move, move.tide_rises)
		_squad.bubbles_blown.emit(m, a, radius, move.landing_seconds(from, a), move)
		SquadSights.note(_squad.sights.bubbles, [a, radius, move.landing_seconds(from, a)])


## Quanto è più largo l'anello con quella marea.
func wider(m: int, move: TechniqueData, rising: bool) -> float:
	return move.tide_wide if gauge_of(m) != null and not rising else 1.0


## Come sarà la marea di m quando tocca a questa mossa; tides ricorda quelle prima.
func foreseen(m: int, move: TechniqueData, tides: Dictionary) -> bool:
	var rising: bool = tides.get(m, is_rising(m))
	if move.effect == TechniqueData.Effect.TIDE:
		tides[m] = not rising
	return rising


func note_for(m: int, move: TechniqueData, rising: bool) -> String:
	if gauge_of(m) == null:
		return ""
	if move.effect == TechniqueData.Effect.TIDE:
		return "la marea scende: li raccoglie attorno a lei" if rising else "la marea sale: li spinge via"
	if move.tide_wide > 1.0:
		return "con l'alta marea poi cura il %d%%" % roundi(move.tide_heal * 100.0) if rising else "con la bassa marea l'anello è più largo"
	return ""
