class_name FruitNails
extends RefCounted
## I chiodi lasciati dai colpi dei frutti (Fichiodi): restano a terra qualche secondo e pungono chi
## ci sta sopra. È un pezzo di FruitShots.


class Nail:
	var at: Vector2 = Vector2.ZERO
	var age: float = 0.0
	var pricks: int = 0
	var attack: AttackInfo
	var row: int = 0


var _shots: FruitShots
var _nails: Array[Nail] = []


func _init(shots: FruitShots) -> void:
	_shots = shots


func count() -> int:
	return _nails.size()


func at(k: int) -> Vector2:
	return _nails[k].at


func clear() -> void:
	_nails.clear()


## Un colpo dell'attacco volley è finito in place: se lascia chiodi, ne resta uno lì.
func plant(volley: FruitShots.Volley, place: Vector2, row: int) -> void:
	if volley.recipe.nail_share <= 0.0:
		return
	if _nails.size() >= _shots.config.nails_max:
		_nails.pop_front()
	var nail: Nail = Nail.new()
	nail.at = place
	nail.attack = FruitShots.nth(volley.attack, 1, _shots.config.copy_elite_share)
	nail.attack.damage = volley.whole_damage() * volley.recipe.nail_share
	nail.row = row
	_nails.append(nail)


## Un'onda finita: tre chiodi in punti a caso del suo bordo.
func plant_around(volley: FruitShots.Volley, center: Vector2, radius: float, row: int) -> void:
	for n: int in _shots.config.nails_per_wave:
		plant(volley, center + Vector2.from_angle(TAU * (n + randf()) / _shots.config.nails_per_wave) * radius, row)


func advance(sim_delta: float) -> void:
	var config: FruitConfig = _shots.config
	var k: int = 0
	while k < _nails.size():
		var nail: Nail = _nails[k]
		nail.age += sim_delta
		if nail.age >= (nail.pricks + 1) * config.nail_tick:
			nail.pricks += 1
			nail.attack.trace = AttackInfo.Trace.new()
			nail.attack.trace.runs = false
			_shots.shot_moved.emit(nail.at, config.nail_radius, 0.0, nail.attack)
		if nail.age >= config.nail_seconds:
			_nails.remove_at(k)
		else:
			k += 1


func draw() -> void:
	var sheet: VfxSheet = _shots.config.nail_sheet
	for nail: Nail in _nails:
		_shots.draw_standing(sheet, nail.at, nail.age, nail.row)
