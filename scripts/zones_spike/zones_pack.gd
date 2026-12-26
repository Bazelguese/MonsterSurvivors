class_name ZonesPack
extends SummonSystem
## Le creature evocate, più i branchi della brughiera (docs/PIANO_ZONE.md, pezzo C4): prima
## corrono in cerchio davanti agli inseguitori e non mordono; salvate, seguono il domatore
## (anche al galoppo) e mordono chi gli sta vicino finché cadono: ogni morso costa vita a
## chi lo dà. Quando e dove lo dice ZonesErrands.

## Quante creature dei branchi salvati combattono ancora.
signal pack_changed(count: int)
signal told(what: String, more: String, color: Color)
## La grande carica: chi sta davanti a una creatura del branco vola via, come con la sella.
signal trample_requested(center: Vector2, way: Vector2, radius: float, damage: float, source: int)

@export var zones: ZonesConfig

const COLOR: Color = Color(1.0, 0.86, 0.5)
## Corrono al loro posto un po' più in fretta di chi le guida, e di più se restano indietro.
const CALM_HURRY: float = 1.6
const CATCH_UP: float = 1.5
## Fin dove stanno attorno a chi le guida.
const CALM_SPREAD: float = 1.5
## Il cuneo della carica: quanto più indietro e più in fuori sta ogni fila, quanto corrono per
## tenere il posto, e ogni quanti fotogrammi travolge ognuna.
const WEDGE: Vector2 = Vector2(1.5, 1.35)
const WEDGE_SPEED: float = 26.0
const WEDGE_TURNS: int = 3

## Le creature di una strada libera: quanto corrono in più per arrivare al loro posto (per unità
## di ritardo), quanto davanti a dietro si sparpagliano, quanto si allargano andandosene, e per
## quanti secondi si vedono ancora.
const RUN_CATCH: float = 2.2
const RUN_LONG: Vector2 = Vector2(-3.0, 4.0)
const RUN_APART: float = 24.0
const RUN_GOODBYE: float = 1.6

var _packs: Dictionary[int, SummonGroup] = {}
var _calm: Dictionary[SummonGroup, bool] = {}
# Quante creature aveva ogni branco (nel quarto infestato sono il doppio).
var _born: Dictionary[SummonGroup, int] = {}
# Quanti morsi può ancora dare ogni creatura (parallelo agli altri array; 0 = non è del branco).
var _bites: PackedInt32Array = PackedInt32Array()
var _told_count: int = 0
# Corno d'ambra: mordere non costa più vita.
var _stays: bool = false
var _charging: bool = false
var _way: Vector2 = Vector2.UP
var _before: Vector2 = Vector2.ZERO
var _turn: int = 0
# Le creature accanto: il gruppo, i posti (x = quanto avanti, y = quanto di lato), la loro
# direzione e la velocità del domatore; quanto manca a chi se ne sta andando.
var _runners: SummonGroup
var _places: PackedVector2Array = PackedVector2Array()
var _run_way: Vector2 = Vector2.UP
var _run_speed: float = 0.0
var _run_before: Vector2 = Vector2.ZERO
var _goodbye: float = 0.0


func on_run_drawn(drawn: ZonesConfig) -> void:
	zones = drawn


func on_relics_changed(owned: Array[RelicData]) -> void:
	_stays = RelicData.find(owned, RelicData.Kind.HORN) != null


func on_pack_wanted(errand: int, monster: MonsterData, at: Vector2) -> void:
	var stage: StageData = monster.stages[0] if not monster.stages.is_empty() else null
	var technique: TechniqueData = zones.pack_bite.duplicate()
	technique.type = monster.primary_type
	technique.summon_count = zones.pack_size * (2 if zones.errands[errand].is_double else 1)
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
	_born[group] = technique.summon_count
	for i: int in _pos.size():
		if _group[i] == group:
			_bites[i] = zones.pack_bites
			_spot[i] = Vector2.from_angle(TAU * i / technique.summon_count) * CALM_SPREAD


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
			_spot[i] = Vector2.from_angle(TAU * i / _born[group]) * group.radius * config.spawn_spread
			summon_born.emit(_pos[i], group.size * config.puff_size, group.color)


## Da ZonesEvents: nella grande carica il branco corre a cuneo dietro al domatore.
func on_charge_changed(active: bool) -> void:
	_charging = active
	if active:
		_before = _tamer_pos
		return
	for i: int in _pos.size():
		if _leads(i):
			_spot[i] = Vector2.from_angle(TAU * i / _born[_group[i]]) * _group[i].radius * config.spawn_spread


func _leads(i: int) -> bool:
	return _bites[i] > 0 and _gone[i] < 0.0 and not _calm.has(_group[i])


# Ognuno al suo posto nel cuneo; un terzo per volta travolge chi ha davanti.
func _charge() -> void:
	var moved: Vector2 = _tamer_pos - _before
	_before = _tamer_pos
	if moved.length() > TURN_MIN_STEP:
		_way = moved.normalized()
	_turn = (_turn + 1) % WEDGE_TURNS
	var n: int = 0
	for i: int in _pos.size():
		if not _leads(i):
			continue
		var row: float = floorf(n * 0.5) + 1.0
		_spot[i] = -_way * row * WEDGE.x + _way.orthogonal() * (1.0 if n % 2 == 0 else -1.0) * row * WEDGE.y
		_target[i] = NO_ENEMY
		_group[i].speed = WEDGE_SPEED
		if n % WEDGE_TURNS == _turn and moved != Vector2.ZERO:
			trample_requested.emit(_pos[i], _way, zones.charge_pack_trample, zones.trample_damage, AttackInfo.SOURCE_SQUAD)
		n += 1


## Da ZonesRoads: creature sane di questa linea arrivano da dietro e corrono accanto. Non combattono.
func on_runners_wanted(monster: MonsterData) -> void:
	if _runners != null:
		return
	var stage: StageData = monster.stages[0] if not monster.stages.is_empty() else null
	var technique: TechniqueData = zones.pack_bite.duplicate()
	technique.type = monster.primary_type
	technique.summon_count = zones.runner_count
	technique.summon_sprite = monster.sprite_at(0)
	technique.summon_faces_right = stage.sprite_faces_right if stage != null and stage.sprite != null else monster.sprite_faces_right
	on_summon_requested(technique, AttackInfo.new(), AttackInfo.SOURCE_NONE, _tamer_pos, _tamer_pos, technique.radius)
	_runners = _groups[-1]
	_runners.color = COLOR
	_calm[_runners] = true
	_goodbye = 0.0
	_places.clear()
	var n: int = 0
	for i: int in _pos.size():
		if _group[i] != _runners:
			continue
		var side: float = 1.0 if n % 2 == 0 else -1.0
		var share: float = float(n) / maxi(zones.runner_count - 1, 1)
		_places.append(Vector2(lerpf(RUN_LONG.y, RUN_LONG.x, share), side * lerpf(zones.runner_wide.x, zones.runner_wide.y, fposmod(n * 0.38, 1.0))))
		_pos[i] = _tamer_pos + (-_run_way + _run_way.orthogonal() * side * 0.9).normalized() * (zones.runner_from + n)
		n += 1


func on_runners_dismissed() -> void:
	if _runners != null and _goodbye <= 0.0:
		_goodbye = RUN_GOODBYE


## Dove sono le creature che corrono accanto (per le prove).
func runner_spots() -> PackedVector2Array:
	var found: PackedVector2Array = PackedVector2Array()
	for i: int in _pos.size():
		if _runners != null and _group[i] == _runners and _gone[i] < 0.0:
			found.append(_pos[i])
	return found


# Ognuna al suo posto accanto al domatore; quando se ne vanno si aprono a ventaglio.
func _run_beside(sim_delta: float) -> void:
	var moved: Vector2 = _tamer_pos - _run_before
	_run_before = _tamer_pos
	if sim_delta > 0.0 and moved.length() > TURN_MIN_STEP:
		_run_way = (_run_way + moved.normalized() * 0.15).normalized() if _run_way.dot(moved) > -0.9 * moved.length() else moved.normalized()
		_run_speed = moved.length() / sim_delta
	if _runners == null:
		return
	if _goodbye > 0.0:
		_goodbye -= sim_delta
		if _goodbye <= 0.0:
			_runners.ended = true
			_calm.erase(_runners)
			_runners = null
			return
	var n: int = 0
	var behind: float = 0.0
	for i: int in _pos.size():
		if _group[i] != _runners:
			continue
		var place: Vector2 = _places[n]
		if _goodbye > 0.0:
			place += Vector2(0.4, signf(place.y)) * RUN_APART * (1.0 - _goodbye / RUN_GOODBYE)
		_spot[i] = _run_way * (place.x + _run_speed / RUN_CATCH) + _run_way.orthogonal() * place.y
		behind = maxf(behind, _pos[i].distance_to(_tamer_pos + _spot[i]))
		n += 1
	_runners.home = _tamer_pos
	_runners.speed = maxf(behind * RUN_CATCH, 2.0)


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
	if _charging and sim_delta > 0.0:
		_charge()
	_run_beside(sim_delta)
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
	_born.clear()
	_runners = null
	super()


func _find_prey(group: SummonGroup, at: Vector2) -> Vector2:
	return NO_ENEMY if _calm.has(group) or _charging else super(group, at)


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
