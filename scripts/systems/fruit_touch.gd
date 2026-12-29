class_name FruitTouch
extends RefCounted
## Quello che i colpi dei frutti fanno partire toccando qualcuno (scoppi, fulmini, ricariche) e quello
## che lasciano dove finiscono (chiodi, muretti); più i disegni di ciò che l'orda tiene addosso ai
## nemici: semi, bocche, danno che passa. È un pezzo di FruitShots: i segnali sono i suoi.

## Un disegno che si vede una volta sola.
class Flash:
	var sheet: VfxSheet
	var at: Vector2 = Vector2.ZERO
	## Una striscia arriva fin qui (INF = sta in piedi in at).
	var to: Vector2 = Vector2.INF
	var age: float = 0.0
	var seconds: float = 0.0
	var row: int = 0
	var grow: float = 1.0


var _shots: FruitShots
var _flashes: Array[Flash] = []
var _kinds: PackedByteArray = PackedByteArray()
var _places: PackedVector2Array = PackedVector2Array()
var _ages: PackedFloat32Array = PackedFloat32Array()
var _rows: PackedInt32Array = PackedInt32Array()
## Per mostro, quanti secondi di ricarica ha appena ridato: si svuota di un massimo al secondo, se
## no chi non smette mai di colpire (scia, raggio, tanti acini) ricomincerebbe a ogni pezzo.
var _refunds: Dictionary[int, float] = {}
var _refund_rates: Dictionary[int, float] = {}


func _init(shots: FruitShots) -> void:
	_shots = shots


func clear() -> void:
	_flashes.clear()
	_kinds.clear()
	_refunds.clear()


func flashes() -> Array[Flash]:
	return _flashes


## Il colpo attack di volley ha preso qualcuno in places.
func struck(volley: FruitShots.Volley, attack: AttackInfo, places: PackedVector2Array) -> void:
	var recipe: FruitRecipe = volley.recipe
	if recipe.recharge > 0.0:
		_recharge(volley, places.size())
	if recipe.blast_radius > 0.0:
		_blast(volley, places)
	if recipe.bolts > 0:
		_bolt(volley, attack, places)


# Un colpo che nasce da questo e porta solo gli stati: niente strade, niente altri scoppi.
func _bare(volley: FruitShots.Volley, share: float, trace: AttackInfo.Trace) -> AttackInfo:
	var hit: AttackInfo = FruitShots.nth(volley.attack, 1, _shots.config.copy_elite_share)
	hit.damage = (volley.per_second * _shots.config.beam_split_seconds if volley.per_second > 0.0 else volley.whole_damage()) * share
	hit.trace = trace
	trace.runs = false
	return hit


# Ogni toccato scoppia. Gli scoppi di un attacco prendono ognuno una volta sola.
func _blast(volley: FruitShots.Volley, places: PackedVector2Array) -> void:
	if volley.blasted == null:
		volley.blasted = AttackInfo.Trace.new()
	var hit: AttackInfo = _bare(volley, volley.recipe.blast_share, volley.blasted)
	var radius: float = volley.recipe.blast_radius * minf((1.0 + volley.recipe.size) * 0.5, _shots.config.size_most) * volley.area
	var row: int = _shots.row_of(volley, 0)
	for place: Vector2 in places:
		if volley.blasts >= _shots.config.bursts_most:
			return
		volley.blasts += 1
		flash(_shots.config.blast_sheet, place, row, radius / _shots.config.blast_sheet.radius)
		_shots.shot_moved.emit(place, radius, 0.0, hit)


# Da ogni toccato un fulmine sui vicini che non hanno ancora preso niente.
func _bolt(volley: FruitShots.Volley, attack: AttackInfo, places: PackedVector2Array) -> void:
	var left: int = _shots.config.bursts_most - volley.bolted
	if left <= 0:
		return
	if volley.struck_by_bolts == null:
		volley.struck_by_bolts = AttackInfo.Trace.new()
		volley.struck_by_bolts.tint = volley.recipe.bolt_tint
	volley.struck_by_bolts.touched.merge(attack.trace.touched)
	var from: PackedVector2Array = places.slice(0, left)
	volley.bolted += from.size()
	_shots.bolts_wanted.emit(from, volley.recipe.bolts, _bare(volley, volley.recipe.bolt_share, volley.struck_by_bolts))


func _recharge(volley: FruitShots.Volley, count: int) -> void:
	var source: int = volley.attack.source
	var spent: float = _refunds.get(source, 0.0)
	var most: float = volley.recipe.recharge_most
	var seconds: float = minf(volley.recipe.recharge * count, most - maxf(volley.given, spent))
	if seconds > 0.0 and source >= 0 and not volley.is_orphan:
		volley.given += seconds
		_refunds[source] = spent + seconds
		_refund_rates[source] = most
		_shots.recharge_wanted.emit(source, seconds)


## Un seme si apre in place: tanti colpi piccoli tutto attorno, che non ne piantano altri.
func bloom(volley: FruitShots.Volley, place: Vector2, bearer: int) -> void:
	if volley == null:
		return
	flash(_shots.config.blast_sheet, place, _shots.row_of(volley, 0), 0.5)
	_shots.split(volley, FruitRecipe.Maker.SEED, volley.recipe.seeds, {bearer: true}, place, randf() * TAU, true)


## Un colpo finisce in place, andando verso heading.
func leave(volley: FruitShots.Volley, place: Vector2, heading: float, row: int) -> void:
	if volley.recipe.nail_share > 0.0:
		_shots.nails().plant(volley, place, row)
	_wall(volley, place, heading)


## Un'onda finita: i chiodi in giro sul bordo, il muretto in un punto solo.
func leave_around(volley: FruitShots.Volley, center: Vector2, radius: float, row: int) -> void:
	if volley.recipe.nail_share > 0.0:
		_shots.nails().plant_around(volley, center, radius, row)
	if volley.recipe.wall_width > 0.0:
		_wall(volley, center + Vector2.from_angle(volley.heading) * radius, volley.heading)


func _wall(volley: FruitShots.Volley, place: Vector2, heading: float) -> void:
	if volley.recipe.wall_width <= 0.0:
		return
	var info: BarrierInfo = BarrierInfo.new()
	info.center = place
	# Di traverso a chi arrivava.
	info.direction = Vector2.from_angle(heading).orthogonal()
	info.half_length = volley.recipe.wall_width * 0.5 * minf(volley.recipe.size, _shots.config.size_most)
	info.thickness = _shots.config.wall_thickness
	info.color = volley.attack.attack_type.color
	info.source = volley.attack.source
	info.life = INF
	info.seconds = volley.recipe.wall_seconds
	_shots.wall_wanted.emit(info, _shots.config.walls_most)


# --- Cosa si vede ---------------------------------------------------------------

## Un disegno che si vede una volta sola in at (o una striscia fino a to).
func flash(sheet: VfxSheet, at: Vector2, row: int, grow: float, to: Vector2 = Vector2.INF) -> void:
	var one: Flash = Flash.new()
	one.sheet = sheet
	one.at = at
	one.to = to
	one.row = row
	one.grow = grow
	one.seconds = _shots.config.spill_seconds if to.is_finite() else sheet.frame_count / sheet.fps
	_flashes.append(one)


func show_spill(from: Vector2, to: Vector2, attack: AttackInfo) -> void:
	var element: TypeData = attack.trace.tint if attack.trace != null and attack.trace.tint != null else attack.attack_type
	flash(_shots.config.spill_sheet, from, _shots.config.ramps.row_of(element.color if element != null else Color.WHITE), 1.0, to)


func show_clinging(kinds: PackedByteArray, places: PackedVector2Array, ages: PackedFloat32Array, volleys: Array[RefCounted]) -> void:
	_kinds = kinds
	_places = places
	_ages = ages
	_rows.resize(volleys.size())
	for k: int in volleys.size():
		_rows[k] = _shots.row_of(volleys[k] as FruitShots.Volley, 0)


func advance(sim_delta: float) -> void:
	for source: int in _refunds:
		_refunds[source] = maxf(_refunds[source] - _refund_rates[source] * sim_delta, 0.0)
	for one: Flash in _flashes:
		one.age += sim_delta
	_flashes = _flashes.filter(func(one: Flash) -> bool: return one.age < one.seconds)


func draw() -> void:
	for one: Flash in _flashes:
		if one.to.is_finite():
			_shots.draw_ribbon(one.sheet, PackedVector2Array([one.at, one.to]), 0.5 * (1.0 - one.age / one.seconds), one.row, true)
		else:
			_shots.draw_standing(one.sheet, one.at, one.age, one.row, one.grow)
	for k: int in _kinds.size():
		_shots.draw_standing(_shots.config.seed_sheet if _kinds[k] == HordeFruits.SEED else _shots.config.mouth_sheet, _places[k], _ages[k], _rows[k], 1.0, _shots.config.cling_height)
