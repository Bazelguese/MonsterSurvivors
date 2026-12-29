class_name CombatBlooms
extends RefCounted
## I fiori di Full Bloom: nascono dov'era la cenere, e chi della squadra ci passa ne coglie uno e
## recupera vita. È un pezzo del combattimento: i segnali sono i suoi.

## Quanto vicino bisogna passare.
const PICK: float = 1.0

class Bloom:
	var at: Vector2
	var left: float = 0.0
	var source: int = -1
	var technique: TechniqueData

var _combat: CombatSystem
var blooms: Array[Bloom] = []


func _init(combat: CombatSystem) -> void:
	_combat = combat


func grown(spots: PackedVector2Array, technique: TechniqueData, source: int) -> void:
	for at: Vector2 in spots:
		var bloom: Bloom = Bloom.new()
		bloom.at = at
		bloom.left = technique.bloom_seconds
		bloom.source = source
		bloom.technique = technique
		blooms.append(bloom)
	_tell()


func advance(sim_delta: float) -> void:
	if blooms.is_empty() or sim_delta <= 0.0:
		return
	var before: int = blooms.size()
	for k: int in range(blooms.size() - 1, -1, -1):
		var bloom: Bloom = blooms[k]
		bloom.left -= sim_delta
		if bloom.left <= 0.0 or _picked(bloom):
			blooms.remove_at(k)
	if blooms.size() != before:
		_tell()


func _picked(bloom: Bloom) -> bool:
	var move: TechniqueData = bloom.technique
	if _combat._tamer_life < 0.999 and _combat._tamer_pos.distance_to(bloom.at) <= PICK:
		_combat._inborn.healed(bloom.source, TechniqueData.ALLY_TAMER, move.bloom_tamer)
		_combat.tamer_heal_requested.emit(move.bloom_tamer)
		_combat.bloom_picked.emit(bloom.source, bloom.at)
		return true
	for m: int in _combat._monster_positions.size():
		if _combat._life_shares.get(m, 1.0) >= 0.999 or _combat._life_shares.get(m, 1.0) <= 0.0 or _combat._monster_positions[m].distance_to(bloom.at) > PICK:
			continue
		_combat._inborn.healed(bloom.source, m, move.bloom_monster)
		_combat.monster_heal_requested.emit(m, move.bloom_monster)
		_combat.bloom_picked.emit(bloom.source, bloom.at)
		return true
	return false


func _tell() -> void:
	var spots: PackedVector2Array = PackedVector2Array()
	var lasting: PackedFloat32Array = PackedFloat32Array()
	for bloom: Bloom in blooms:
		spots.append(bloom.at)
		lasting.append(bloom.left)
	_combat.blooms_told.emit(spots, lasting)
