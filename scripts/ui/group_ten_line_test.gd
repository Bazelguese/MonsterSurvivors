class_name GroupTenLineTest
extends GroupNineLineTest
## Quello che hanno in comune le quattro prove del decimo gruppo (vespa, planaria, fregata, ragno palombaro):
## rimettere tutto fermo fra una parte e l'altra.


func _calm() -> void:
	_horde._holes.clear()
	_squad._holes.reset()
	_horde._ties.clear()
	_squad._pieces.reset()
	_horde._pouch.clear()
	_horde._bell.clear()
	await super._calm()


## Un colpo della mossa name di un compagno sul nemico i, che parte da from.
func _mate_hits(i: int, source: int, name: String, from: Vector2, radius: float = 0.2) -> void:
	var move: TechniqueData = _file(name)
	var rider: HordeRiders.Rider = HordeRiders.Rider.new()
	rider.from = from
	_horde._riders.lent(move, rider)
	var blow: AttackInfo = AttackInfo.new(10.0, move.type, false)
	blow.source = source
	blow.technique = move
	blow.can_react = true
	blow.lend_state(move.type, 1.0)
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], radius, blow)


## In sella a monster (-1 = a piedi).
func _ride(monster: int) -> void:
	_squad.on_mounted_changed(monster)
	_squad.on_rider_fights_changed(monster >= 0)
	await _frames(6)


## Mira la mossa name del mostro monster in at, e aspetta che la telecamera sia arrivata.
func _settle_aim(monster: int, name: String, at: Vector2) -> void:
	await _aim_at(monster, name, at)
	await _frames(50)
	await _point_at(at)
	await _frames(4)


## Un colpo di élite sul mostro monster, che toglie share della sua vita.
func _wound(monster: int, share: float) -> void:
	var hit: float = _health.max_life_of(monster) * share / (1.0 - _health._defense_cut[monster])
	_health.on_monster_struck(monster, hit, null, true)
	_squad.on_monster_struck(monster, hit, null, true)


func _life(monster: int) -> float:
	return _health.life_of(monster) / _health.max_life_of(monster)


## Il mostro in prova allo stadio n, sano e senza niente in giro.
func _stage(n: int) -> void:
	_squad.set_stage(SELF, n)
	await _calm()
	_health.on_squad_healed()
	await _frames(3)


## Il nemico i ha addosso lo stato di quell'elemento (per esempio "water").
func _dose(i: int, element: String) -> void:
	var type: TypeData = load("res://data/types/%s.tres" % element)
	var blow: AttackInfo = AttackInfo.new(0.0, type, false)
	blow.lend_state(type, 1.0)
	_horde._apply_attack_states(i, blow)
