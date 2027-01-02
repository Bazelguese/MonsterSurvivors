class_name FruitBeams
extends RefCounted
## I raggi dei frutti (Susinferno): finché il mostro ha qualcuno a tiro, al posto dei colpi c'è un
## raggio acceso. È la strada del colpo disegnata tutta insieme, e colpisce a scatti. È un pezzo di
## FruitShots; quando si accende e quando si spegne lo dice la Squadra (beam_held, beam_ended).


class Beam:
	var volley: FruitShots.Volley
	## Verso dove punta adesso.
	## A spirale: quanto sta girata perché passi sul bersaglio (_lead).
	var lead: float = 0.0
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
	## Se ha già colpito da quando il mostro l'ha rinnovato.
	var struck: bool = true
	## Da quanto è acceso.
	var age: float = 0.0
	## Chi va di nemico in nemico (BaseShotData.beam_chains): da chi passa, una fila per copia.
	var chains: Array[PackedVector2Array] = []
	## La forma di ogni copia, vista dal mostro e girata a est.
	var shapes: Array[PackedVector2Array] = []
	## Chi sparisce: su chi comincia ogni copia (INF = su nessuno).
	var starts: PackedVector2Array = PackedVector2Array()
	## Chi viene dal cielo: dove sta ogni colonna, e dove deve andare.
	var spots: PackedVector2Array = PackedVector2Array()
	var goals: PackedVector2Array = PackedVector2Array()
	## Su che gruppo sta, e quando l'ha scelto (nel conto di age).
	var drop_at: Vector2 = Vector2.INF
	var chosen: float = -INF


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
	if volley.recipe.road_of(FruitData.Road.GUARD) != null:
		# Parte dal domatore, verso chi gli è vicino.
		var foe: Vector2 = _shots.next_foe(_shots.tamer(), volley.heading, volley.shot.beam_length * volley.reach * volley.recipe.long * volley.recipe.beam_reach, 0)
		if foe.is_finite():
			volley.heading = (foe - _shots.tamer()).angle()
			volley.distance = foe.distance_to(_shots.tamer())
			if volley.recipe.sky:
				volley.drop_at = foe
	var beam: Beam = _beams.get(monster)
	var fresh: bool = beam == null
	if fresh:
		beam = Beam.new()
		beam.angle = volley.heading
		beam.split_left = _shots.config.beam_split_seconds
		beam.nail_left = _shots.config.beam_nail_seconds
		_beams[monster] = beam
	else:
		# La carica che non è ancora uscita passa avanti: con gli attacchi più svelti il raggio si
		# rinnova prima di aver colpito.
		volley.burst += beam.volley.burst
		if not beam.struck:
			# E così quello che il mostro ci mette di suo, e quello che accende un attacco.
			var waiting: AttackInfo = beam.volley.attack
			volley.attack.take_own(waiting)
			volley.attack.counts_struck = volley.attack.counts_struck or waiting.counts_struck
	beam.struck = false
	beam.volley = volley
	beam.shapes.clear()
	beam.row = _shots.row_of(volley, 0)
	while beam.hits.size() > volley.copies.size():
		beam.hits.pop_back()
	for k: int in volley.copies.size():
		var hit: AttackInfo = volley.attack if k == 0 else FruitShots.nth(volley.attack, k, 1.0 if volley.is_copy else _shots.config.copy_elite_share)
		var trace: AttackInfo.Trace = volley.mark(hit, beam.angle)
		trace.volley = null  # se lo riprende a ogni scatto
		if k < beam.hits.size():
			trace.touched = beam.hits[k].trace.touched
			beam.hits[k] = hit
		else:
			beam.hits.append(hit)
	_find_spots(beam)
	_find_starts(monster, beam)
	if _hops(volley):
		_find_chains(monster, beam)
	_trace(monster, beam)
	beam.lead = _lead(beam)
	if fresh and beam.lead != 0.0:
		beam.angle -= beam.lead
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
			beam.angle = rotate_toward(beam.angle, beam.volley.heading - beam.lead, turn)
		else:
			beam.angle = wrapf(beam.angle + turn, -PI, PI)
		for k: int in beam.spots.size():
			beam.spots[k] = beam.spots[k].move_toward(beam.goals[k], _shots.config.drop_follow * sim_delta)
		_trace(monster, beam)
		beam.split_left -= sim_delta
		beam.nail_left -= sim_delta
		beam.tick_left -= sim_delta
		if beam.tick_left <= 0.0:
			_strike(beam)
		if beam.nail_left <= 0.0:
			beam.nail_left += _shots.config.beam_nail_seconds
			for line: PackedVector2Array in beam.lines:
				_shots.touch().leave(beam.volley, _tip(line, beam.spots[0] if not beam.spots.is_empty() else _shots.home_of(monster, beam.volley.shot, beam.volley.from)), beam.angle, beam.row)
		_forget_old(beam, sim_delta)


# Un raggio che gira in tondo con un tratto dritto non sta mai fermo su nessuno: lo prende una
# volta a giro, col danno di tutto il giro.
func _sweeps(volley: FruitShots.Volley) -> bool:
	return not volley.shot.beam_chases and not _hops(volley) and not _is_column(volley) and not (volley.recipe.roads.size() == 1 and volley.recipe.roads[0].kind == FruitData.Road.ORBIT)


# Chi punta il bersaglio con un raggio a spirale: di quanto girarlo perché gli passi sopra. Puntata dritta
# gli passerebbe di fianco, e chi è vicino non lo prenderebbe mai.
func _lead(beam: Beam) -> float:
	if not beam.volley.shot.beam_chases or beam.volley.recipe.road_of(FruitData.Road.SPIRAL) == null or beam.shapes.is_empty():
		return 0.0
	var best: Vector2 = Vector2.RIGHT
	for point: Vector2 in beam.shapes[0]:
		if absf(point.length() - beam.volley.distance) < absf(best.length() - beam.volley.distance):
			best = point
	return best.angle()


# Dal cielo, senza una strada: è solo la colonna.
func _is_column(volley: FruitShots.Volley) -> bool:
	return volley.recipe.sky and not _hops(volley) and not volley.recipe.roads.any(func(step: ShotRoad.Step) -> bool: return step.kind in [FruitData.Road.BACK, FruitData.Road.ORBIT, FruitData.Road.SPIRAL])


# Dove deve stare ogni colonna: ci va piano, chi si accende adesso c'è già.
func _find_spots(beam: Beam) -> void:
	beam.goals.clear()
	if beam.volley.recipe.sky:
		_keep_group(beam)
		for k: int in beam.volley.copies.size():
			beam.goals.append(_shots.sky().spot_of(beam.volley, k))
	for k: int in range(beam.spots.size(), beam.goals.size()):
		beam.spots.append(beam.goals[k])
	beam.spots.resize(beam.goals.size())
	if beam.volley.recipe.road_of(FruitData.Road.HIDE) != null:
		beam.spots = beam.goals.duplicate()  # sparisce, ed è già di là


# Il gruppo più fitto cambia di continuo: se è un altro si aspetta un po' prima di andarci.
func _keep_group(beam: Beam) -> void:
	var volley: FruitShots.Volley = beam.volley
	var config: FruitConfig = _shots.config
	var stays: bool = beam.drop_at.is_finite() and volley.recipe.road_of(FruitData.Road.GUARD) == null
	if stays and beam.drop_at.distance_to(volley.drop_at) > config.column_near:
		if beam.age - beam.chosen < config.column_stay:
			volley.drop_at = beam.drop_at
			return
		beam.chosen = beam.age
	beam.drop_at = volley.drop_at


func _column_width(volley: FruitShots.Volley) -> float:
	return _shots.sky().width_of(volley, volley.shot.beam_width * 0.5)


# Se passa da un nemico all'altro: come il lemure, o perché insegue o rimbalza.
func _hops(volley: FruitShots.Volley) -> bool:
	return volley.shot.beam_chains or volley.recipe.road_of(FruitData.Road.SEEK) != null or volley.recipe.road_of(FruitData.Road.BOUNCE) != null


func _strike(beam: Beam) -> void:
	beam.struck = true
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
	if splits:
		volley.rest()
	var radius: float = _width(volley) * 0.5
	for k: int in beam.lines.size():
		var hit: AttackInfo = beam.hits[k]
		hit.damage = volley.per_second * (TAU / spin if sweeps else tick) + (volley.burst if k == 0 else 0.0)
		if not sweeps:
			hit.trace.touched.clear()
		hit.trace.counted = false
		hit.trace.split = not splits
		hit.trace.quiet = not splits
		hit.trace.bites_left = volley.recipe.mouths
		hit.trace.volley = volley
		hit.trace.heading = beam.angle
		if k < beam.spots.size():
			_shots.shot_moved.emit(beam.spots[k], _column_width(volley), 0.0, hit)
		for point: Vector2 in beam.lines[k] if not _is_column(volley) else PackedVector2Array():
			_shots.shot_moved.emit(point, radius, 0.0, hit)
		split = split or (splits and hit.trace.split)
		hit.trace.volley = null  # se no l'attacco e il suo colpo si tengono a vicenda, in memoria
	for pair: PackedVector2Array in _stems(beam):
		var stem: AttackInfo = FruitShots.nth(volley.attack, 1, _shots.config.copy_elite_share)
		stem.damage = volley.per_second * tick * volley.recipe.tie_share
		stem.trace = AttackInfo.Trace.new()
		stem.trace.runs = false
		_shots.cut(pair[0], pair[1], stem)
	volley.burst = 0.0
	if split:
		# Il ritardo di uno scatto si recupera, quello di chi non toccava nessuno no.
		beam.split_left = _shots.config.beam_split_seconds + maxf(beam.split_left, -tick)


# I piccioli fra le punte dei raggi legati: i due capi di ognuno.
func _stems(beam: Beam) -> Array[PackedVector2Array]:
	var made: Array[PackedVector2Array] = []
	for k: int in mini(beam.lines.size(), beam.volley.copies.size()):
		var tied_to: int = beam.volley.copies[k].tied_to
		if tied_to > k and tied_to < beam.lines.size():
			made.append(PackedVector2Array([beam.lines[k][-1], beam.lines[tied_to][-1]]))
	return made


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
	var circles: bool = recipe.road_of(FruitData.Road.ORBIT) != null or recipe.road_of(FruitData.Road.SPIRAL) != null
	var chained: bool = _hops(volley) and not circles
	beam.lines.clear()
	if _is_column(volley):
		for k: int in volley.copies.size():
			beam.lines.append(PackedVector2Array([_start(monster, beam, k)]))
		return
	if chained:
		# Rimbalza a spigoli; chi insegue curva.
		var bends: bool = recipe.road_of(FruitData.Road.SEEK) != null and recipe.road_of(FruitData.Road.BOUNCE) == null
		# Tanti insieme: un punto ogni tanto basta (come in _shape).
		var step: float = maxf(_width(volley), _shots.config.smallest_step) * (_shots.config.crowd_step if volley.copies.size() > 3 else 1.0)
		for k: int in volley.copies.size():
			beam.lines.append(_cut(_linked(_start(monster, beam, k), beam.chains[k], _side(volley, k) * 0.5, recipe.road_of(FruitData.Road.BACK) != null, step, bends), recipe))
		return
	# La forma si conta una volta a ogni scatto; in mezzo si sposta e si gira tutta insieme.
	if beam.shapes.is_empty():
		_shape(beam, circles)
	for k: int in volley.copies.size():
		var line: PackedVector2Array = Transform2D(beam.angle, _start(monster, beam, k)) * beam.shapes[k]
		beam.lines.append(line if circles else _cut(line, recipe))


func _side(volley: FruitShots.Volley, k: int) -> float:
	return (volley.copies[k].side + volley.copies[k].aside * 2.0) * (_width(volley) + _shots.config.beam_gap)


# Le linee del raggio di un mostro in (0, 0) che guarda verso est.
func _shape(beam: Beam, circles: bool) -> void:
	var volley: FruitShots.Volley = beam.volley
	var recipe: FruitRecipe = volley.recipe
	var width: float = _width(volley)
	var roads: Array[ShotRoad.Step] = []
	for step: ShotRoad.Step in recipe.roads:
		# Chi sparisce e chi fa la guardia cambia solo da dove si comincia; chi insegue e chi rimbalza,
		# da chi si passa.
		if step.kind in [FruitData.Road.BACK, FruitData.Road.ORBIT, FruitData.Road.SPIRAL]:
			roads.append(ShotRoad.Step.new(step.kind, 1))
	# Tanti raggi lunghi insieme: un punto ogni tanto basta, sono più larghi di un nemico.
	var step_long: float = maxf(width, _shots.config.smallest_step) * (_shots.config.crowd_step if volley.copies.size() > 3 and circles else 1.0)
	# Una strada matura non fa rifare il giro al raggio: lo fa più grande.
	var grown: float = _shots.config.beam_ripe_road if recipe.ripe_road else 1.0
	for k: int in volley.copies.size():
		var road: ShotRoad = ShotRoad.make(roads, Vector2.ZERO, volley.copies[k].turn, _beam_shot(volley.shot), 0.0, volley.reach * recipe.long * recipe.beam_reach * grown)
		road.widen(grown)
		beam.shapes.append(road.traced(step_long, Vector2.ZERO, _side(volley, k), width))


# Da chi passa l'arco: il nemico più vicino, poi un salto dopo l'altro sempre in avanti, senza
# tornare su chi c'è già. Le copie cercano di lato.
func _find_chains(monster: int, beam: Beam) -> void:
	var volley: FruitShots.Volley = beam.volley
	var recipe: FruitRecipe = volley.recipe
	var hop: float = volley.shot.jump_range if volley.shot.beam_chains else volley.shot.beam_length * _shots.config.beam_hop
	var count: int = maxi(volley.shot.jumps + 1, 0 if volley.shot.beam_chains else _shots.config.beam_foes)
	for kind: FruitData.Road in [FruitData.Road.SEEK, FruitData.Road.BOUNCE]:
		var step: ShotRoad.Step = recipe.road_of(kind)
		if step != null:
			count = maxi(count, step.rounds + 1)
	var grown: float = volley.reach * recipe.long * recipe.beam_reach * (_shots.config.beam_ripe_road if recipe.ripe_road else 1.0)
	beam.chains.clear()
	for k: int in volley.copies.size():
		var chain: PackedVector2Array = PackedVector2Array()
		var at: Vector2 = _start(monster, beam, k)
		var toward: float = volley.heading
		for n: int in count:
			var far: float = (volley.shot.beam_length if n == 0 else hop) * grown
			var next: Vector2 = _shots.next_foe(at, toward, far, k) if n == 0 else _shots.fresh_foe(at, toward, far, k, chain)
			if not next.is_finite():
				break
			chain.append(next)
			toward = (next - at).angle()
			at = next
		beam.chains.append(chain)


# Da dove comincia la copia k: dal mostro, dal domatore (in guardia), o da un nemico (chi sparisce).
func _start(monster: int, beam: Beam, k: int) -> Vector2:
	if k < beam.spots.size():
		return beam.spots[k]
	if k < beam.starts.size() and beam.starts[k].is_finite():
		return beam.starts[k]
	return _shots.tamer() if beam.volley.recipe.road_of(FruitData.Road.GUARD) != null else _shots.home_of(monster, beam.volley.shot, beam.volley.from)


# Chi sparisce comincia addosso a un nemico, uno diverso per copia.
func _find_starts(monster: int, beam: Beam) -> void:
	var volley: FruitShots.Volley = beam.volley
	beam.starts.clear()
	if volley.recipe.sky or volley.recipe.road_of(FruitData.Road.HIDE) == null:
		return
	var from: Vector2 = _start(monster, beam, 0)
	for k: int in volley.copies.size():
		beam.starts.append(_shots.fresh_foe(from, volley.heading, volley.shot.beam_length * volley.reach * volley.recipe.long * volley.recipe.beam_reach, k, beam.starts))


# La linea che passa da tutta la catena, un punto ogni step; closes = torna dal mostro; bends = curva
# invece di fare spigoli.
func _linked(owner: Vector2, chain: PackedVector2Array, side: float, closes: bool, step: float, bends: bool = false) -> PackedVector2Array:
	var stops: PackedVector2Array = PackedVector2Array([owner])
	stops.append_array(chain)
	if closes or chain.is_empty():
		stops.append(owner)
	var line: PackedVector2Array = PackedVector2Array([owner])
	for k: int in range(1, stops.size()):
		var count: int = maxi(ceili(stops[k - 1].distance_to(stops[k]) / step), 1)
		var across: Vector2 = stops[k - 1].direction_to(stops[k]).orthogonal() * side
		for n: int in range(1, count + 1):
			var share: float = float(n) / count
			var at: Vector2 = stops[k - 1].lerp(stops[k], share)
			if bends:
				at = stops[k - 1].cubic_interpolate(stops[k], stops[maxi(k - 2, 0)], stops[mini(k + 1, stops.size() - 1)], share)
			line.append(at + across * sin(PI * share))
	return line


# La roccia ferma un raggio dritto: oltre non c'è (un cerchio invece la passa, come i colpi in giro).
func _cut(line: PackedVector2Array, recipe: FruitRecipe) -> PackedVector2Array:
	if _shots.map_shape == null or recipe.drills:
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
		for pair: PackedVector2Array in _stems(beam):
			_shots.draw_ribbon(_shots.config.stem_sheet, pair, _shots.config.stem_width * 2.0, beam.row, true)
		for k: int in beam.spots.size():
			_shots.sky().draw_column(beam.spots[k], _column_width(beam.volley), beam.age + k * 0.13, beam.row)
		# Tanti raggi sottili e lunghi insieme: si disegnano a pezzi più lunghi, che costano meno.
		var points: int = 0
		for line: PackedVector2Array in beam.lines:
			points += line.size()
		var skip: int = ceili(float(points) / _shots.config.ribbon_most)
		for line: PackedVector2Array in beam.lines:
			if line.size() < 2:
				continue
			if not shot.beam_stands:
				_shots.draw_ribbon(shot.beam_sheet, line if skip <= 1 else _thinned(line, skip), _width(beam.volley), beam.row)
				continue
			# In piedi un pezzo grosso il doppio sarebbe anche alto il doppio: cresce di metà.
			for k: int in range(1, line.size()):
				_shots.draw_standing(shot.beam_sheet, line[k], beam.age + k * 0.13, beam.row, lerpf(1.0, _width(beam.volley) / shot.beam_width, 0.5))


# Un punto ogni tanti, coi due capi sempre.
func _thinned(line: PackedVector2Array, skip: int) -> PackedVector2Array:
	var made: PackedVector2Array = PackedVector2Array()
	for k: int in range(0, line.size() - 1, skip):
		made.append(line[k])
	made.append(line[-1])
	return made
