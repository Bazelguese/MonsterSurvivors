class_name SquadQuills
extends RefCounted
## L'istrice (GaugeData.Fill.QUILLS): dov'è lui, quanto pungono i suoi aculei e quanti ce ne sono in giro.
## Li tiene l'orda (HordeQuills). È un pezzo della Squadra: i segnali sono i suoi.

var _squad: Squad
var _held: Dictionary[int, bool] = {}


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.QUILLS else null


func reset(m: int = -1) -> void:
	for k: int in _held.keys():
		if m == -1 or k == m:
			_held.erase(k)
			_squad.quills_lost.emit(k)


func advance() -> void:
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null:
			continue
		# Gli aculei già piantati restano: pungono anche se lui è a terra o in riserva.
		var stands: bool = _squad._stands(m)
		if not stands and not _held.has(m):
			continue
		_held[m] = true
		_squad.quills_held.emit(m, _squad._world_positions[m] if stands else Vector2.INF, gauge, _squad._base_damage(m) * gauge.weight_damage)


func told(m: int, count: int) -> void:
	if gauge_of(m) != null:
		_squad._gauges.carry(m, count)
