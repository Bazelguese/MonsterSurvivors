class_name GroupEightLineTest
extends GroupSevenLineTest
## Quello che hanno in comune le quattro prove dell'ottavo gruppo (grillo, canocchia, casuario, diavolo
## spinoso): un elemento solo, e rimettere tutto fermo fra una parte e l'altra.


func _element_count() -> int:
	return 1


func _mate_moves() -> PackedStringArray:
	return [HIT]


func _calm() -> void:
	_horde._rivals.clear()
	_horde._bubbles.clear()
	_horde._stones.clear()
	_horde._heads.plants.clear()
	_horde._heads.thorns.clear()
	await super._calm()


## Manda in riserva il primo e fa entrare il furetto, e il contrario.
func _swap(goes_in: int, stays_out: int) -> void:
	_health.on_field_changed(PackedInt32Array([goes_in, JELLY_HERE]), PackedInt32Array([stays_out]))
	_squad.on_field_changed(PackedInt32Array([goes_in, JELLY_HERE]), PackedInt32Array([stays_out]))


func _all_in() -> void:
	_squad.on_field_changed(PackedInt32Array([0, 1, 2]), PackedInt32Array())
	_health.on_field_changed(PackedInt32Array([0, 1, 2]), PackedInt32Array())
	await _frames(4)


## Un colpo della mossa o dell'attacco di source sul nemico i, dell'elemento element, senza passare dal lancio.
func _strike_with(i: int, source: int, name: String, knockback: float = 0.0) -> void:
	var move: TechniqueData = _file(name)
	var blow: AttackInfo = AttackInfo.new(1.0, move.type, false)
	blow.source = source
	blow.technique = move
	blow.can_react = true
	blow.knockback = knockback
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 0.2, blow)


func _index(uid: int) -> int:
	var i: int = _horde._uid.find(uid)
	return i if i < _horde._count else -1
