class_name AllyAim
extends RefCounted
## Chi si prende con una mossa per un alleato (TechniqueData.ally_target): la
## stessa regola per la mira, che lo mostra, e per la squadra, che lancia.



## Il mostro (o ALLY_TAMER) più vicino al punto at fra quelli che la mossa di
## caster può aiutare; ALLY_NONE se non ce n'è.
static func nearest(target: TechniqueData.AllyTarget, caster: int, at: Vector2, tamer: Vector2, tamer_known: bool, monsters: PackedVector2Array, down: PackedByteArray, field: PackedInt32Array) -> int:
	var best: int = TechniqueData.ALLY_NONE
	var best_distance: float = INF
	for i: int in monsters.size():
		if not can_help(target, caster, i, down, field):
			continue
		var distance: float = monsters[i].distance_to(at)
		if distance < best_distance:
			best_distance = distance
			best = i
	if tamer_known and can_help(target, caster, TechniqueData.ALLY_TAMER, down, field) and tamer.distance_to(at) < best_distance:
		best = TechniqueData.ALLY_TAMER
	return best


## Se la mossa di caster può aiutare ally adesso.
static func can_help(target: TechniqueData.AllyTarget, caster: int, ally: int, down: PackedByteArray, field: PackedInt32Array) -> bool:
	if target == TechniqueData.AllyTarget.NONE or ally == TechniqueData.ALLY_NONE:
		return false
	if ally == TechniqueData.ALLY_TAMER:
		return target != TechniqueData.AllyTarget.MATE
	if ReserveSystem.is_out(field, ally) or ((target == TechniqueData.AllyTarget.MATE or target == TechniqueData.AllyTarget.OTHERS) and ally == caster):
		return false
	return target == TechniqueData.AllyTarget.HURT or ally >= down.size() or down[ally] == 0
