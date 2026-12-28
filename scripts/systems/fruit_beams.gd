class_name FruitBeams
extends RefCounted
## I raggi dei frutti (Susinferno): finché il mostro ha qualcuno a tiro, al posto dei colpi c'è un
## raggio acceso. È la strada del colpo disegnata tutta insieme, e colpisce a scatti. È un pezzo di
## FruitShots; quando si accende e quando si spegne lo dice la Squadra (beam_held, beam_ended).


class Beam:
	var volley: FruitShots.Volley
	## Verso dove punta adesso.
	var angle: float = 0.0
	var tick_left: float = 0.0
	var split_left: float = 0.0
	var nail_left: float = 0.0
	## Raggio che spazza: quanto manca a scordarsi di chi ha preso mezzo giro fa, e chi erano.
	var forget_left: float = 0.0
	var earlier: Array[PackedInt32Array] = []
	## Uno per copia: il colpo e la linea (i suoi pezzi staccati non si uniscono).
	var hits: Array[AttackInfo] = []
	var lines: Array[PackedVector2Array] = []
	var row: int = 0
	## Da quanto è acceso.
	var age: float = 0.0


var _shots: FruitShots
var _beams: Dictionary[int, Beam] = {}
## La scheda del colpo, letta come raggio.
var _as_beam: Dictionary[BaseShotData, BaseShotData] = {}


func _init(shots: FruitShots) -> void:
	_shots = shots


func is_lit(monster: int) -> bool:
	return _beams.has(monster)


func lines(monster: int) -> Array[PackedVector2Array]:
	return _beams[monster].lines if _beams.has(monster) else ([] as Array[PackedVector2Array])


func clear() -> void:
	_beams.clear()


## Il mostro tiene acceso il raggio: volley dice com'è e verso chi. Arriva a ogni scatto.
func hold(monster: int, volley: FruitShots.Volley) -> void:
	var beam: Beam = _beams.get(monster)
	if beam == null:
		beam = Beam.new()
		beam.angle = volley.heading
		beam.split_left = _shots.config.beam_split_seconds
		beam.nail_left = _shots.config.beam_nail_seconds
		_beams[monster] = beam
	beam.volley = volley
	beam.row = _shots.row_of(volley, 0)
	while beam.hits.size() > volley.recipe.copies:
		beam.hits.pop_back()
	for k: int in volley.recipe.copies:
		var hit: AttackInfo = volley.attack if k == 0 else FruitShots.nth(volley.attack, k, _shots.config.copy_elite_share)
		hit.trace = beam.hits[k].trace if k < beam.hits.size() else AttackInfo.Trace.new()
		if k < beam.hits.size():
			beam.hits[k] = hit
		else:
			beam.hits.append(hit)
	_trace(monster, beam)


func douse(monster: int) -> void:
	_beams.erase(monster)


func advance(sim_delta: float) -> void:
	for monster: int in _beams:
		var beam: Beam = _beams[monster]
		var shot: BaseShotData = beam.volley.shot
		var turn: float = deg_to_rad(shot.beam_spin) * sim_delta
		beam.age += sim_delta
		if shot.beam_chases:
			beam.angle = rotate_toward(beam.angle, beam.volley.heading, turn)
		else:
			beam.angle = wrapf(beam.angle + turn, -PI, PI)
		_trace(monster, beam)
		beam.split_left -= sim_delta
		beam.nail_left -= sim_delta
		beam.tick_left -= sim_delta
		if beam.tick_left <= 0.0:
			_strike(beam)
		if beam.nail_left <= 0.0:
			beam.nail_left += _shots.config.beam_nail_seconds
			for line: PackedVector2Array in beam.lines:
				_shots.nails().plant(beam.volley, _tip(line, _shots.home_of(monster, beam.volley.from)), beam.row)
		_forget_old(beam, sim_delta)


# Un raggio che gira in tondo con un tratto dritto non sta mai fermo su nessuno: lo prende una
# volta a giro, col danno di tutto il giro.
func _sweeps(volley: FruitShots.Volley) -> bool:
	return not volley.shot.beam_chases and not (volley.recipe.roads.size() == 1 and volley.recipe.roads[0].kind == FruitData.Road.ORBIT)


func _strike(beam: Beam) -> void:
	var volley: FruitShots.Volley = beam.volley
	var sweeps: bool = _sweeps(volley)
	var spin: float = deg_to_rad(volley.shot.beam_spin)
	var tick: float = _shots.config.beam_tick
	if sweeps:
		# Così fitto che la punta non scavalca nessuno.
		tick = minf(tick, volley.shot.beam_width / (volley.shot.beam_length * spin))
	beam.tick_left += tick
	# Passato il suo tempo si divide al primo che tocca: il raggio che gira può non toccare nessuno a lungo.
	var splits: bool = beam.split_left <= 0.0
	var split: bool = false
	var radius: float = _width(volley) * 0.5
	for k: int in beam.lines.size():
		var hit: AttackInfo = beam.hits[k]
		hit.damage = volley.per_second * (TAU / spin if sweeps else tick) + (volley.burst if k == 0 else 0.0)
		if not sweeps:
			hit.trace.touched.clear()
		hit.trace.counted = false
		hit.trace.split = not splits
		hit.trace.volley = volley
		hit.trace.heading = beam.angle
		for point: Vector2 in beam.lines[k]:
			_shots.shot_moved.emit(point, radius, 0.0, hit)
		split = split or (splits and hit.trace.split)
		hit.trace.volley = null  # se no l'attacco e il suo colpo si tengono a vicenda, in memoria
	volley.burst = 0.0
	if split:
		# Il ritardo di uno scatto si recupera, quello di chi non toccava nessuno no.
		beam.split_left = _shots.config.beam_split_seconds + maxf(beam.split_left, -tick)


# Chi è stato preso si può riprendere dopo mezzo giro o poco più, prima che il raggio ripassi.
func _forget_old(beam: Beam, sim_delta: float) -> void:
	if not _sweeps(beam.volley):
		return
	beam.forget_left -= sim_delta
	if beam.forget_left > 0.0:
		return
	beam.forget_left = PI / deg_to_rad(beam.volley.shot.beam_spin)
	beam.earlier.resize(beam.hits.size())
	for k: int in beam.hits.size():
		var touched: Dictionary[int, bool] = beam.hits[k].trace.touched
		for who: int in beam.earlier[k]:
			touched.erase(who)
		beam.earlier[k] = PackedInt32Array(touched.keys())


func _width(volley: FruitShots.Volley) -> float:
	return volley.shot.beam_width * volley.recipe.size * volley.area


# Le linee del raggio, una per copia, affiancate.
func _trace(monster: int, beam: Beam) -> void:
	var volley: FruitShots.Volley = beam.volley
	var recipe: FruitRecipe = volley.recipe
	var owner: Vector2 = _shots.home_of(monster, volley.from)
	var width: float = _width(volley)
	var roads: Array[ShotRoad.Step] = []
	var circles: bool = false
	for step: ShotRoad.Step in recipe.roads:
		circles = circles or step.kind == FruitData.Road.ORBIT
		roads.append(ShotRoad.Step.new(step.kind, 1))
	# Una strada matura non fa rifare il giro al raggio: lo fa più grande.
	var grown: float = _shots.config.beam_ripe_road if recipe.ripe_road else 1.0
	var road: ShotRoad = ShotRoad.make(roads, owner, beam.angle, _beam_shot(volley.shot), 0.0, volley.reach * recipe.long * recipe.beam_reach * grown)
	road.widen(grown)
	beam.lines.clear()
	for k: int in recipe.copies:
		var side: float = FruitRecipe.lane(k, recipe.copies) * (width + _shots.config.beam_gap)
		var line: PackedVector2Array = road.traced(maxf(width, _shots.config.smallest_step), owner, side, width)
		beam.lines.append(line if circles else _cut(line))


# La roccia ferma un raggio dritto: oltre non c'è (un cerchio invece la passa, come i colpi in giro).
func _cut(line: PackedVector2Array) -> PackedVector2Array:
	if _shots.map_shape == null:
		return line
	for k: int in range(1, line.size()):
		var end: Vector2 = _shots.map_shape.shot_end(line[k - 1], line[k])
		if not end.is_equal_approx(line[k]):
			var short: PackedVector2Array = line.slice(0, k)
			short.append(end)
			return short
	return line


func _beam_shot(shot: BaseShotData) -> BaseShotData:
	if not _as_beam.has(shot):
		var made: BaseShotData = shot.duplicate()
		made.reach = shot.beam_length
		made.spreads = false
		_as_beam[shot] = made
	return _as_beam[shot]


# La punta: il punto più lontano dal mostro.
func _tip(line: PackedVector2Array, owner: Vector2) -> Vector2:
	var best: Vector2 = line[0]
	for point: Vector2 in line:
		if point.distance_squared_to(owner) > best.distance_squared_to(owner):
			best = point
	return best


func draw() -> void:
	for beam: Beam in _beams.values():
		var shot: BaseShotData = beam.volley.shot
		for line: PackedVector2Array in beam.lines:
			if not shot.beam_stands:
				_shots.draw_ribbon(shot.beam_sheet, line, _width(beam.volley), beam.row)
				continue
			# In piedi un pezzo grosso il doppio sarebbe anche alto il doppio: cresce di metà.
			for k: int in range(1, line.size()):
				_shots.draw_standing(shot.beam_sheet, line[k], beam.age + k * 0.13, beam.row, lerpf(1.0, _width(beam.volley) / shot.beam_width, 0.5))
