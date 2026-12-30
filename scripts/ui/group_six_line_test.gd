class_name GroupSixLineTest
extends GroupFiveLineTest
## Quello che hanno in comune le quattro prove del sesto gruppo (cuculo, martin pescatore, istrice,
## lucciola): aspettare che una mossa sia pronta e rimettere tutto fermo.


func _calm() -> void:
	_horde._wiles.clear()
	_horde._quills.clear()
	_horde._shoal.clear()
	_squad._nest.reset()
	_squad._shoal.reset()
	_squad._quills.reset()
	await super._calm()


func _way(i: int) -> int:
	return _horde._wiles.ways[i]


## Un colpo di source sul nemico i, come una mossa qualunque di quell'elemento.
func _hit_with(i: int, source: int, damage: float, element: String = "", launch: int = 0) -> void:
	var blow: AttackInfo = AttackInfo.new(damage, load("res://data/types/%s.tres" % element) if element != "" else null, false)
	blow.source = source
	blow.launch = launch
	blow.can_react = launch != 0
	blow.leaves_mark = false
	if launch != 0:
		blow.technique = _live(FERRET_HERE, HIT)
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 0.05, blow)


func _has_bait(kind: HordeWiles.Bait) -> bool:
	return _horde._wiles.lures.any(func(lure: HordeWiles.Lure) -> bool: return lure.kind == kind)


## Il mostro in prova va in riserva (out) o rientra.
func _bench(out: bool) -> void:
	var field: PackedInt32Array = PackedInt32Array([1, 2]) if out else PackedInt32Array([0, 1, 2])
	var reserve: PackedInt32Array = PackedInt32Array([0]) if out else PackedInt32Array()
	_squad.on_field_changed(field, reserve)


# Quanti segni si vedono sul campo (WileView).
func _signs() -> int:
	return _squad._wile_view.shown() if _squad._wile_view != null else 0
