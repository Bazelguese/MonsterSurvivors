class_name ZonesPack
extends SummonSystem
## Le creature evocate, più i branchi della brughiera (docs/PIANO_ZONE.md, pezzo C4): prima
## corrono in cerchio davanti agli inseguitori e non mordono; salvate, seguono il domatore
## (anche al galoppo) e mordono chi gli sta vicino finché cadono: ogni morso costa vita a
## chi lo dà. Quando e dove lo dice ZonesErrands.

## Quante creature dei branchi salvati combattono ancora.
signal pack_changed(count: int)
signal told(what: String, more: String, color: Color)

@export var zones: ZonesConfig

const COLOR: Color = Color(1.0, 0.86, 0.5)
## Corrono al loro posto un po' più in fretta di chi le guida, e di più se restano indietro.
const CALM_HURRY: float = 1.6
const CATCH_UP: float = 1.5
## Fin dove stanno attorno a chi le guida.
const CALM_SPREAD: float = 1.5

var _packs: Dictionary[int, SummonGroup] = {}
var _calm: Dictionary[SummonGroup, bool] = {}
# Quanti morsi può ancora dare ogni creatura (parallelo agli altri array; 0 = non è del branco).
var _bites: PackedInt32Array = PackedInt32Array()
var _told_count: int = 0
# Corno d'ambra: mordere non costa più vita.
var _stays: bool = false


func on_run_drawn(drawn: ZonesConfig) -> void:
	zones = drawn


func on_relics_changed(owned: Array[RelicData]) -> void:
	_stays = RelicData.find(owned, RelicData.Kind.HORN) != null


func on_pack_wanted(errand: int, monster: MonsterData, at: Vector2) -> void:
	var stage: StageData = monster.stages[0] if not monster.stages.is_empty() else null
	var technique: TechniqueData = zones.pack_bite.duplicate()
	technique.type = monster.primary_type
	technique.summon_count = zones.pack_size
	technique.summon_sprite = monster.sprite_at(0)
	technique.summon_faces_right = stage.sprite_faces_right if stage != null and stage.sprite != null else monster.sprite_faces_right
	var bite: AttackInfo = AttackInfo.new(technique.damage, technique.type)
	bite.leaves_mark = false
	bite.vfx_sheet = technique.vfx_sheet
	on_summon_requested(technique, bite, AttackInfo.SOURCE_NONE, at, at, technique.radius)
	var group: SummonGroup = _groups[-1]
	group.first_bite_done = true
	group.color = COLOR
	_packs[errand] = group
	_calm[group] = true
	for i: int in _pos.size():
		if _group[i] == group:
			_bites[i] = zones.pack_bites
			_spot[i] = Vector2.from_angle(TAU * i / zones.pack_size) * CALM_SPREAD


func on_pack_led(errand: int, at: Vector2) -> void:
	if _packs.has(errand):
		_packs[errand].home = at


func on_pack_freed(errand: int) -> void:
	var group: SummonGroup = _packs.get(errand)
	if group == null:
		return
	_packs.erase(errand)
	_calm.erase(group)
	group.follows_tamer = true
	for i: int in _pos.size():
		if _group[i] == group:
			_spot[i] = Vector2.from_angle(TAU * i / zones.pack_size) * group.radius * config.spawn_spread
			summon_born.emit(_pos[i], group.size * config.puff_size, group.color)


## Quante creature dei branchi salvati combattono ancora.
func fighting() -> int:
	var count: int = 0
	for i: int in _pos.size():
		if _bites[i] > 0 and _gone[i] < 0.0 and not _calm.has(_group[i]):
			count += 1
	return count


## Dove sono le creature di un branco non ancora salvo (per le prove).
func calm_spots(errand: int) -> PackedVector2Array:
	var found: PackedVector2Array = PackedVector2Array()
	for i: int in _pos.size():
		if _group[i] == _packs.get(errand):
			found.append(_pos[i])
	return found


func step(sim_delta: float) -> void:
	# Il branco tiene il passo di chi segue.
	var behind: Dictionary[SummonGroup, float] = {}
	for i: int in _pos.size():
		if _bites[i] > 0:
			behind[_group[i]] = maxf(behind.get(_group[i], 0.0), _pos[i].distance_to(_group[i].home))
	for group: SummonGroup in behind:
		var pace: float = zones.pack_speed * CALM_HURRY if _calm.has(group) else group.technique.summon_speed
		group.speed = maxf(pace, (behind[group] - group.radius * 0.5) * CATCH_UP)
	super(sim_delta)
	for group: SummonGroup in behind:
		if not group.ended and _alive_in(group) == 0:
			group.ended = true
			told.emit("Il branco è caduto", "", COLOR)
	var now: int = fighting()
	if now != _told_count:
		_told_count = now
		pack_changed.emit(now)


func clear() -> void:
	_bites.clear()
	_packs.clear()
	_calm.clear()
	super()


func _find_prey(group: SummonGroup, at: Vector2) -> Vector2:
	return NO_ENEMY if _calm.has(group) else super(group, at)


func _bite(i: int, group: SummonGroup) -> bool:
	if not super(i, group):
		return false
	if _bites[i] > 0 and not _stays:
		_bites[i] -= 1
		if _bites[i] == 0:
			summon_born.emit(_pos[i], group.size * config.puff_size, group.color)
			_vanish(i)
	return true


func _spawn(group: SummonGroup, at: Vector2, spot: Vector2) -> void:
	super(group, at, spot)
	_bites.resize(_pos.size())


func _remove(i: int) -> void:
	_bites.remove_at(i)
	super(i)
