class_name HordeSeeds
extends RefCounted
## I semi e i denti di leone (la meccanica del leone, docs/nuovo_sistema/gli_altri_mostri.md).
## Un seme si posa su un nemico; dopo un po', o appena quello cade, germoglia: lo ferisce e lì
## spunta un fiore, che alla fine soffia altri semi sui vicini. I fiori nati da quei semi non
## soffiano più. È un pezzo dell'orda: i segnali sono i suoi, i numeri in SeedData.

class Flower:
	var at: Vector2
	var left: float = 0.0
	var source: int = -1
	## Nato da un seme della criniera: può soffiare.
	var blows: bool = false
	## Basta un soffio: l'ultimo lancio che l'ha fatto soffiare.
	var blown_by: int = 0


## Un mostro con la criniera: i suoi numeri, quanti semi ha, quanto vale il suo danno.
class Mane:
	var seeds: SeedData
	var held: int = 0
	var strength: float = 1.0
	var affinity: float = 1.0


var flowers: Array[Flower] = []
## Basta un soffio: chi ce l'ha.
var breathers: Dictionary[int, PassiveData] = {}
var _horde: Horde
var _manes: Dictionary[int, Mane] = {}
## Per nemico: fra quanto germoglia (0 = niente seme), di chi è, se il fiore potrà soffiare, e
## l'ultimo lancio che gliene ha dato uno.
var _left: PackedFloat32Array = PackedFloat32Array()
var _source: PackedInt32Array = PackedInt32Array()
var _first: PackedByteArray = PackedByteArray()
var _launch: PackedInt64Array = PackedInt64Array()
## Vero da quando c'è stato almeno un seme: prima non si guarda niente.
var _any: bool = false
var _changed: bool = false


func _init(horde: Horde, capacity: int) -> void:
	_horde = horde
	_left.resize(capacity)
	_source.resize(capacity)
	_first.resize(capacity)
	_launch.resize(capacity)


func born(i: int) -> void:
	_left[i] = 0.0
	_launch[i] = 0


func copied(i: int, last: int) -> void:
	_left[i] = _left[last]
	_source[i] = _source[last]
	_first[i] = _first[last]
	_launch[i] = _launch[last]


func has(i: int) -> bool:
	return _left[i] > 0.0


## Il mostro source ha held semi (seeds vuoto = non ne ha più una).
func told(source: int, held: int, seeds: SeedData, strength: float, affinity: float) -> void:
	if seeds == null:
		_manes.erase(source)
		return
	var mane: Mane = _manes.get(source)
	if mane == null:
		mane = Mane.new()
		_manes[source] = mane
	mane.seeds = seeds
	mane.held = held
	mane.strength = strength
	mane.affinity = affinity


## Il colpo attack ha preso il nemico i, che è ancora vivo: se è dell'elemento giusto e nella
## criniera c'è ancora un seme, glielo lascia. Make a Wish i suoi li ha già spesi tutti.
func struck(i: int, attack: AttackInfo) -> void:
	var mane: Mane = _manes.get(attack.source)
	if mane == null or attack.technique == null or _left[i] > 0.0:
		return
	var paid: bool = attack.technique.plants_seeds
	if not paid and (mane.held <= 0 or attack.attack_type != mane.seeds.sowing_element or (attack.launch != 0 and _launch[i] == attack.launch)):
		return
	_launch[i] = attack.launch
	_plant(i, attack.source, true)
	if not paid:
		mane.held -= 1
		_horde.seed_sown.emit(attack.source)


func _plant(i: int, source: int, first: bool) -> void:
	_left[i] = _manes[source].seeds.sprout_seconds
	_source[i] = source
	_first[i] = 1 if first else 0
	_any = true
	_horde._notes.count(&"SEEDS_SOWN", source)
	_horde._write_look(i)


## Il nemico i è appena caduto: il seme che aveva germoglia lì.
func died(i: int) -> void:
	if _left[i] > 0.0:
		_left[i] = 0.0
		_grow(_horde._pos[i], _source[i], _first[i] == 1)


func advance(sim_delta: float) -> void:
	if not _any or sim_delta <= 0.0:
		return
	var due: PackedVector2Array = PackedVector2Array()
	var owners: PackedInt32Array = PackedInt32Array()
	for i: int in _horde._count:
		if _left[i] <= 0.0 or _horde._hp[i] <= 0.0:
			continue
		_left[i] -= sim_delta
		if _left[i] > 0.0:
			continue
		_left[i] = 0.0
		_horde._write_look(i)
		if not _manes.has(_source[i]):
			continue
		due.append(_horde._pos[i])
		owners.append(_source[i])
		_grow(_horde._pos[i], _source[i], _first[i] == 1)
	for k: int in due.size():
		_sprout(due[k], _manes[owners[k]], owners[k])
	var k: int = 0
	while k < flowers.size():
		var flower: Flower = flowers[k]
		flower.left -= sim_delta
		if flower.left > 0.0:
			k += 1
			continue
		flowers.remove_at(k)
		_changed = true
		if flower.blows:
			blow(flower)
	tell()


# Ferisce chi lo aveva addosso: un colpo piccolo, che non lascia il segno e non fa reazione.
func _sprout(at: Vector2, mane: Mane, source: int) -> void:
	var blow_: AttackInfo = AttackInfo.new(mane.seeds.sprout_damage * mane.strength, mane.seeds.sprout_element, false)
	blow_.source = source
	blow_.leaves_mark = false
	blow_.can_react = false
	blow_.single_target = true
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 0.3, blow_)


func _grow(at: Vector2, source: int, blows: bool) -> void:
	if not _manes.has(source):
		return
	var seeds: SeedData = _manes[source].seeds
	while flowers.size() >= seeds.flowers_max:
		flowers.remove_at(0)
	var flower: Flower = Flower.new()
	flower.at = at
	flower.left = seeds.flower_seconds
	flower.source = source
	flower.blows = blows
	flowers.append(flower)
	_any = true
	_changed = true
	_horde._notes.count(&"FLOWERS_GROWN", source)


## Il fiore soffia i suoi semi sui più vicini che non ne hanno.
func blow(flower: Flower) -> void:
	if not _manes.has(flower.source):
		return
	var seeds: SeedData = _manes[flower.source].seeds
	var near: Array[Vector2] = []
	for i: int in _horde._count:
		if _horde._hp[i] <= 0.0 or _left[i] > 0.0:
			continue
		var away: float = _horde._pos[i].distance_to(flower.at)
		if away <= seeds.blow_radius:
			near.append(Vector2(away, i))
	near.sort()
	for k: int in mini(near.size(), seeds.blow_count):
		_plant(int(near[k].y), flower.source, false)
	_horde.flower_blew.emit(flower.at, seeds)


## Basta un soffio: la mossa di un compagno, d'Aria o che sposta, fa soffiare subito i fiori che
## tocca. Restano lì, e possono soffiare ancora.
func fanned(shape: TechniqueData.Shape, a: Vector2, direction: Vector2, length: float, size: float, half_angle: float, attack: AttackInfo) -> void:
	if attack.technique == null or attack.launch == 0:
		return
	for flower: Flower in flowers:
		if not flower.blows or not breathers.has(flower.source) or not _manes.has(flower.source) or attack.source == flower.source or flower.blown_by == attack.launch:
			continue
		if attack.attack_type != _manes[flower.source].seeds.sowing_element and attack.technique.skeletons & TechniqueData.Skeleton.MOVE == 0:
			continue
		if covers(flower.at, shape, a, direction, length, size, half_angle):
			flower.blown_by = attack.launch
			blow(flower)


## Se l'area tocca il punto (allargato di quanto è grande un fiore).
static func covers(point: Vector2, shape: TechniqueData.Shape, a: Vector2, direction: Vector2, length: float, size: float, half_angle: float, room: float = 0.4) -> bool:
	var rel: Vector2 = point - a
	match shape:
		TechniqueData.Shape.LINE:
			var along: float = rel.dot(direction)
			return along >= -room and along <= length + room and absf(rel.dot(direction.orthogonal())) <= size * 0.5 + room
		TechniqueData.Shape.CONE:
			return rel.length() <= length + room and (rel.length() <= room or absf(rel.angle_to(direction)) <= half_angle)
	return rel.length() <= size + room


## Lion's Tooth: i fiori hanno morso, e non ci sono più.
func harvested() -> void:
	flowers.clear()
	_changed = true
	tell()


## Quanti fiori prendono il nemico i con un morso largo reach.
func biting(i: int, reach: float) -> int:
	var bites: int = 0
	for flower: Flower in flowers:
		bites += int(flower.at.distance_to(_horde._pos[i]) <= reach + _horde._radius[i])
	return bites


func spots() -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for flower: Flower in flowers:
		out.append(flower.at)
	return out


## Dice dove sono i fiori, se è cambiato qualcosa.
func tell() -> void:
	if not _changed:
		return
	_changed = false
	var lasting: PackedFloat32Array = PackedFloat32Array()
	for flower: Flower in flowers:
		lasting.append(flower.left)
	_horde.flowers_told.emit(spots(), lasting, _manes.values()[0].seeds if not _manes.is_empty() else null)


## Il campo si svuota (l'orda ricomincia).
func clear() -> void:
	_changed = _changed or not flowers.is_empty()
	flowers.clear()
	tell()
