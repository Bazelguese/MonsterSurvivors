class_name MoveTrial
extends RefCounted
## La mossa da imparare, provata dove si sta giocando: un pezzo del regista delle carte (CardScene), che gli presta
## telecamera e segnali. Il mostro la mossa la fa, col suo gesto e il suo disegno, sui nemici che ha attorno, e la
## rifà finché non si sceglie; guardandone un'altra prova quella. Il domatore sta in un posto solo per tutta la prova:
## da una mossa all'altra girano la telecamera e la direzione del colpo, mai lui. È solo da vedere: nessuno perde vita
## e finita la scena ognuno è dov'era.
## Progetto: docs/superpowers/specs/2026-12-29-mossa-da-imparare-dove-si-gioca-design.md.

const PERSON: float = 0.7
## Fin dove si guardano i nemici, dal mostro.
const AROUND: float = 14.0
## Quanto è largo un nemico, per una linea stretta.
const ENEMY: float = 0.35
## Un nemico gli sta davanti se è più vicino alla telecamera, entro questa striscia.
const BEFORE: Vector2 = Vector2(2.5, 0.9)
## In quanti punti si guarda la strada del colpo.
const LANE_LOOKS: int = 9
## Un nemico sta dalla parte del domatore entro quest'angolo, in radianti.
const BESIDE_HIM: float = 0.9
const FASTEST_FIRE: float = 0.02
const LONGEST_DASH: float = 11.5
const TAMER_EFFECTS: Array[TechniqueData.Effect] = [TechniqueData.Effect.SHIELD, TechniqueData.Effect.HEAL_AND_SCALD, TechniqueData.Effect.REWIND, TechniqueData.Effect.WARD, TechniqueData.Effect.DASH_TO_TAMER, TechniqueData.Effect.BONES]

var _scene: CardScene
var _config: MoveTrialConfig
var _cast: CardCast
var _on: bool = false
var _monster: int = -1
var _data: MonsterData
var _stage: int = 0
var _move: TechniqueData
var _tones: EnamelTones
var _side: float = 1.0
var _home: Vector2 = Vector2.ZERO
# I due punti del colpo, dove finisce il mostro, dove si vede il domatore.
var _a: Vector2 = Vector2.ZERO
var _b: Vector2 = Vector2.ZERO
var _land: Vector2 = Vector2.ZERO
var _tamer_at: Vector2 = Vector2.ZERO
# Dove batte un colpo a testa se attorno non c'è nessuno.
var _nobody: Vector2 = Vector2.ZERO
# Il posto del domatore, lo stesso per tutte le mosse che si guardano (INF = da scegliere con la prima).
var _post: Vector2 = Vector2.INF
# Da quando è cominciata questa prova (sotto zero: la telecamera ci sta andando) e cosa è già successo.
var _clock: float = 0.0
var _acted: bool = false
var _drawn: bool = false
var _struck: bool = false
var _returned: bool = false
var _count: int = 0
var _shake: float = 0.0
var _lit: PackedInt32Array = PackedInt32Array()
# Chi è preso, e dopo quanto dal colpo lampeggia.
var _caught: PackedInt32Array = PackedInt32Array()
var _delays: PackedFloat32Array = PackedFloat32Array()
# L'orda attorno: dove sono e che numero hanno.
var _near: PackedVector2Array = PackedVector2Array()
var _numbers: PackedInt32Array = PackedInt32Array()


func _init(scene: CardScene, config: MoveTrialConfig) -> void:
	_scene = scene
	_config = config


func is_on() -> bool:
	return _on


## Per le prove: la mossa che sta provando, dove e da quale lato, quante volte l'ha fatta, chi prende.
func shown_move() -> TechniqueData:
	return _move.source_file() if _move != null else null


func aim() -> PackedVector2Array:
	return PackedVector2Array([_home, _a, _b, _land, _tamer_at])


func side() -> float:
	return _side


func tries() -> int:
	return _count


func caught() -> PackedInt32Array:
	return _caught


## Il mostro monster (di linea data, allo stadio stage) prova questa mossa. Falso se qui non si può vedere.
func watch(monster: int, data: MonsterData, stage: int, move: TechniqueData) -> bool:
	_clear()
	_cast = null
	_scene.trial_wanted.emit(monster, _scene.config)
	if _cast == null or _cast.kind != CardCast.Kind.MONSTER:
		return false
	if not _on or monster != _monster:
		_post = Vector2.INF
	_take(monster, data, stage, move)
	return true


## Nel patto: la mossa la prova la creatura, che non è ancora della squadra, e il domatore resta dov'è (man).
func watch_creature(cast: CardCast, data: MonsterData, stage: int, move: TechniqueData, man: Vector2) -> void:
	_clear()
	_cast = cast
	_post = man
	_take(-1, data, stage, move)


func _take(monster: int, data: MonsterData, stage: int, move: TechniqueData) -> void:
	var is_new: bool = not _on or monster != _monster
	_monster = monster
	_data = data
	_stage = stage
	_move = move.fitted_to(data, stage)
	if _move.attack_range > LONGEST_DASH and LaunchForecast.home_after(_move, Vector2.ZERO, Vector2.ZERO, Vector2.ONE) != Vector2.ZERO:
		# Uno scatto lunghissimo qui si ferma prima: lui deve restare vicino a chi guarda.
		var shorter: TechniqueData = _move.duplicate()
		shorter.origin = _move.source_file()
		shorter.attack_range = LONGEST_DASH
		_move = shorter
	var element: TypeData = move.element_in(data, stage)
	_tones = Enamel.element(element) if element != null else Enamel.CONFIG.off
	_home = _cast.at
	if not _on:
		_on = true
		_scene.trial_changed.emit(true, (_config.loop_seconds - _config.act_seconds.x) * _config.effect_pace, _config.effect_pace)
	_count = 0
	# A gioco fermo la bestia da cui è uscito deve potersi fare da parte.
	_scene.steed_paced.emit(1.0)
	_clock = -(_config.first_wait if is_new else _config.next_wait)
	_aim(1.0 if is_new else _side)


func on_cast_told(cast: CardCast) -> void:
	_cast = cast


func on_crowd_told(places: PackedVector2Array, numbers: PackedInt32Array) -> void:
	_near.clear()
	_numbers.clear()
	for k: int in places.size():
		if places[k].distance_squared_to(_home) < AROUND * AROUND:
			_near.append(places[k])
			_numbers.append(numbers[k])


## Finita: spegne disegni e lampi. Il resto lo rimette a posto il regista.
func stop() -> void:
	if not _on:
		return
	_clear()
	_on = false
	_move = null
	_scene.trial_changed.emit(false, 0.0, 1.0)


func _clear() -> void:
	_scene.trial_drawn.emit(null, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, PackedVector2Array())
	_flash(PackedInt32Array())
	_acted = false
	_drawn = false
	_struck = false
	_returned = false


# --- Da che parte ---

func _stays() -> bool:
	return _move.helps_ally() or _move.shape == TechniqueData.Shape.NO_AIM


func _is_round() -> bool:
	return _stays() or _move.shape == TechniqueData.Shape.CIRCLE


# La mossa è per il domatore, o parte da lui: allora si guardano tutti e due, col domatore davanti al mostro.
func _is_for_tamer() -> bool:
	return not _cast.tamer_rides and (_move.helps_ally() or _move.from_tamer or _move.follows_tamer or _move.effect in TAMER_EFFECTS)


# Dove ci sono più nemici da prendere, e niente in mezzo: né fra la telecamera e lui, né fra lui e il bersaglio.
# wanted = il lato di quella di prima: girare poco aiuta a capire che mostro e domatore non si sono mossi. Si passa
# dall'altro solo se così si vede meglio.
func _aim(wanted: float) -> void:
	_scene.crowd_wanted.emit()
	var reaches: PackedFloat32Array = PackedFloat32Array([minf(_move.attack_range, _config.longest)])
	if _is_for_tamer():
		reaches = PackedFloat32Array([_home.distance_to(_post) if _post.is_finite() else _config.tamer_ahead.x])
	elif _stays():
		reaches = PackedFloat32Array([0.0])
	elif _is_round():
		reaches = PackedFloat32Array()
		for reach: float in _config.reaches:
			if reach <= maxf(_move.attack_range, _config.reaches[0]):
				reaches.append(reach)
	var middle: Vector3 = TerrainData.ground(_scene.terrain, _home, _config.look_height)
	var solids: PackedVector3Array = SightLine.around(_home, 10.0, PackedVector3Array(), _scene.terrain, _scene.map_shape)
	var boxes: Array[Transform3D] = _scene.boxes_near(middle, 10.0)
	var from: float = _scene.shown_turn()
	var best: Vector3 = Vector3(from, reaches[0], wanted)
	var most: float = -INF
	for side_of: float in ([wanted, -wanted] if _post.is_finite() else [wanted]) as Array[float]:
		_side = side_of
		for off: float in _turns(from):
			for reach: float in reaches:
				var points: PackedVector2Array = _points(from + off, reach)
				var count: int = _count_inside(points)
				var score: float = mini(count, _config.most_caught) * _config.caught_weight + (_config.first_caught if count > 0 else 0.0) - absf(off) * _config.turn_weight
				if side_of != wanted:
					score -= _config.side_weight
				# Gli altri conti tolgono e basta.
				if score > most:
					score -= _cost(from + off, reach, points, middle, solids, boxes, score - most)
					if score > most:
						most = score
						best = Vector3(from + off, reach, side_of)
	_side = best.z
	_settle(best.x, best.y)


# Di quanto si può girare, cominciando dal poco. Se la mossa è per il domatore, che non si sposta, solo da dove si
# vede lui davanti al mostro.
func _turns(from: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	var middle: float = 0.0
	var step: float = _config.way_step
	var count: int = _config.ways
	if _is_for_tamer() and _post.is_finite():
		var ahead: Vector2 = Vector2(_config.tamer_ahead.x * _side, _config.tamer_ahead.y)
		middle = rad_to_deg(wrapf(ahead.angle() - (_post - _home).angle() - deg_to_rad(from), -PI, PI))
		step = _config.tamer_step
		count = _config.tamer_ways
	for n: int in count:
		out.append(middle + step * ceili(n * 0.5) * (1.0 if n % 2 == 0 else -1.0))
	return out


# Oltre most non serve più sapere quanto: le cose solide, che costano tempo, si guardano per ultime.
func _cost(turn: float, reach: float, points: PackedVector2Array, middle: Vector3, solids: PackedVector3Array, boxes: Array[Transform3D], most: float) -> float:
	var view: CardScene.View = _view(turn, reach)
	var eye: Vector3 = CardScene.eye_of(view)
	var toward: Vector2 = (Vector2(eye.x, eye.z) - _home).normalized()
	var cost: float = 0.0
	for at: Vector2 in _near:
		var off: Vector2 = at - _home
		if off.length_squared() < BEFORE.x * BEFORE.x and off.dot(toward) > 0.1 and absf(off.cross(toward)) < BEFORE.y:
			cost += _config.crowd_weight
	var far_end: Vector2 = _home + _home.direction_to(points[1]) * minf(_home.distance_to(points[1]), _config.longest)
	if _post.is_finite() and not _cast.tamer_rides and not _is_for_tamer():
		cost += _in_the_way(view, points, far_end)
	if cost > most:
		return cost
	cost += SightLine.hidden(eye, middle, _scene.terrain, _scene.map_shape, solids) * _config.hidden_weight
	var far: Vector3 = TerrainData.ground(_scene.terrain, far_end, 0.4)
	var seen: PackedVector3Array = PackedVector3Array([middle, middle + Vector3.UP * 0.6, middle - Vector3.UP * 0.4])
	for k: int in range(1, 5):
		seen.append(middle.lerp(far, 0.25 * k))
	# Un'asta sottile fra due punti non si conterebbe: anche di lato, a metà strada e dove batte.
	var across: Vector3 = Vector3(-toward.y, 0.0, toward.x)
	for wide: float in [-0.9, -0.45, 0.45, 0.9] as Array[float]:
		seen.append(far + across * wide)
		seen.append(middle.lerp(far, 0.6) + across * wide)
	# E un po' oltre il bersaglio, fin verso il bordo dello schermo.
	var beyond: Vector3 = (far - middle) * Vector3(1.0, 0.0, 1.0)
	if beyond.length_squared() > 0.01:
		for more: float in [0.9, 1.8] as Array[float]:
			seen.append(far + beyond.normalized() * more + Vector3.UP * 0.4)
	cost += SightLine.boxed(eye, seen, boxes) * _config.boxed_weight
	if cost > most:
		return cost
	cost += maxf(_filled(view, boxes) - _config.filled_free, 0.0) * _config.filled_weight
	# Chi scatta su per un pendio non deve uscire dall'inquadratura.
	if _cast.can_act:
		var land: Vector2 = LaunchForecast.home_after(_move, _home, points[0], points[1])
		if land.distance_squared_to(_home) > 0.25:
			cost += _out_of_sight(view, land) * _config.away_weight
	if _is_for_tamer():
		cost += _hides_tamer(_ahead(turn), eye, boxes) * _config.tamer_weight
	if far_end.distance_squared_to(_home) > 0.01:
		cost += SightLine.boxed(middle, PackedVector3Array([far, far - Vector3.UP * 0.2]), boxes) * _config.lane_weight
	return cost


# Quanta parte dello schermo riempie una cosa solida più vicina del mostro: un tronco a un passo dalla telecamera può
# lasciar vedere lui e la strada del colpo, e coprire tutto il resto.
func _filled(view: CardScene.View, boxes: Array[Transform3D]) -> float:
	var eye: Vector3 = CardScene.eye_of(view)
	var way: Basis = Basis.looking_at(view.look - eye)
	var half: float = tan(deg_to_rad(view.lens * 0.5))
	var ends: PackedVector3Array = PackedVector3Array()
	for x: float in [0.0, -0.9, -0.6, -0.3, 0.3, 0.6, 0.9] as Array[float]:
		for y: float in [0.1, 0.6] as Array[float]:
			ends.append(eye + way * Vector3(x * half * _scene.aspect(), y * half, -1.0) * view.distance * 0.8)
	return SightLine.boxed(eye, ends, boxes)


# Il domatore non si sposta: quanto dà fastidio, visto da lì. Davanti al mostro o al colpo, sulla sua strada, o così
# vicino alla telecamera da riempire lo schermo.
func _in_the_way(view: CardScene.View, points: PackedVector2Array, far_end: Vector2) -> float:
	var eye: Vector3 = CardScene.eye_of(view)
	var way: Basis = Basis.looking_at(view.look - eye)
	var half: float = tan(deg_to_rad(view.lens * 0.5))
	var him: Vector3 = (TerrainData.ground(_scene.terrain, _post, 0.9) - eye) * way
	var cost: float = 0.0
	if -him.z < 0.3 or absf(him.x / -him.z) - 0.5 / maxf(-him.z, 0.5) > half * _scene.aspect():
		return _config.lane_man_weight * float(_on_lane(points, far_end))
	cost += clampf(1.0 - (-him.z - _config.near_man.x) / _config.near_man.y, 0.0, 1.0) * _config.near_man_weight
	# Di lato, contato in angoli: lui e quello che non deve coprire.
	var at: float = him.x / -him.z
	var wide: float = PERSON * 0.5 / -him.z
	# Sulla strada del colpo, o tagliato a metà dal bordo dello schermo: meglio comunque che lanciarla a vuoto.
	var aside: float = _config.lane_man_weight * float(_on_lane(points, far_end)) + (_config.cut_man_weight if absf(at) + wide > half * _scene.aspect() else 0.0)
	for k: int in LANE_LOOKS:
		# Un colpo a cerchio batte solo là: la strada in mezzo è libera.
		if _is_round() and k > 0 and k < LANE_LOOKS - 1:
			continue
		var spot: Vector3 = (TerrainData.ground(_scene.terrain, _home.lerp(far_end, float(k) / (LANE_LOOKS - 1)), 0.6) - eye) * way
		if spot.z < him.z - 0.05 and absf(spot.x / -spot.z - at) < wide + (_cast.size.x * 0.4 if k == 0 else 0.3) / -spot.z:
			if k == 0:
				cost += _config.before_man_weight * 1.5
			else:
				aside += _config.before_man_weight
			break
		if far_end == _home:
			break
	return cost + aside


# Il domatore sta dove passa il colpo, o dove batte. Chi colpisce tutto attorno a sé lo prende comunque dentro.
func _on_lane(points: PackedVector2Array, far_end: Vector2) -> bool:
	if far_end == _home or _stays():
		return false
	if _is_round():
		return _is_inside(_post, points)
	return Geometry2D.get_closest_point_to_segment(_post, _home, far_end).distance_to(_post) < minf(_move.width * 0.5, 1.2) + PERSON * 0.7


# Di quanto chi si ferma lì esce dal posto libero dello schermo (sopra lo strappo), contando quant'è alto.
func _out_of_sight(view: CardScene.View, at: Vector2) -> float:
	var eye: Vector3 = CardScene.eye_of(view)
	var way: Basis = Basis.looking_at(view.look - eye)
	var half: float = tan(deg_to_rad(view.lens * 0.5))
	var out: float = 0.0
	for high: float in [0.0, _cast.size.y] as Array[float]:
		var seen: Vector3 = (TerrainData.ground(_scene.terrain, at, high) - eye) * way
		var deep: float = maxf(-seen.z, 0.1) * half
		var high_on: float = seen.y / deep
		out += maxf(high_on - _config.sight.x, 0.0) + maxf(_config.sight.y - high_on, 0.0) + maxf(absf(seen.x / deep / _scene.aspect()) - _config.sight.z, 0.0)
	return minf(out, 1.0)


# Il dislivello fino a dove arriva il colpo: lo sguardo ne segue una parte.
func _slope(turn: float, reach: float) -> float:
	if _is_for_tamer() or _stays():
		return 0.0
	var end: Vector2 = _points(turn, reach)[1]
	end = _home + (end - _home).limit_length(_config.longest)
	return TerrainData.ground(_scene.terrain, end).y - TerrainData.ground(_scene.terrain, _home).y


func _settle(turn: float, reach: float) -> void:
	var points: PackedVector2Array = _points(turn, reach)
	_a = points[0]
	_b = points[1]
	if not _post.is_finite():
		_post = _tamer_spot(turn, CardScene.eye_of(_view(turn, reach)))
	_tamer_at = _home if _cast.tamer_rides else _post
	_land = LaunchForecast.home_after(_move, _home, _a, _b) if _cast.can_act else _home
	_nobody = _home + _way(turn) * _config.reaches[0]
	_caught = PackedInt32Array()
	_delays = PackedFloat32Array()
	if _move.effect == TechniqueData.Effect.SCATTER:
		# Un colpo a testa, tutti insieme.
		for at: Vector2 in _picks():
			if _near.has(at):
				_caught.append(_numbers[_near.find(at)])
				_delays.append(0.0)
	elif _move.hurts():
		for k: int in _near.size():
			if _is_inside(_near[k], points):
				_caught.append(_numbers[k])
				_delays.append(_near[k].distance_to(_a) * _config.flash_run * (0.8 if _is_round() else 1.0))
	_scene.go_to(_view(turn, reach), _config.speed)
	_scene.cast_seen.emit(turn, _config.mates_tint)
	_scene.lane_told.emit(_home, _a if _is_round() else _b)
	_scene.trial_framed.emit(PackedVector2Array([_home, _home.lerp(_a if _is_round() else _b, 0.8), _land]), _config.pad)
	var way: Basis = Basis(Vector3.UP, deg_to_rad(turn))
	# Ciò che cresce, e le bandiere, si aprono davanti a tutto quello che si guarda: da lui fin dove arriva il colpo.
	var end: Vector2 = _home + (_b - _home).limit_length(_config.longest)
	_scene.part_grass(_home.lerp(end, 0.5), Vector2(way.z.x, way.z.z) * _view(turn, reach).distance * 1.1, maxf(_config.part_radius + _home.distance_to(end) * _config.part_share, _cast.size.x + 0.8))
	var stands: bool = not _cast.tamer_rides
	_scene.watch_wanted.emit(TerrainData.ground(_scene.terrain, _home, 0.6), _tamer_at - _scene.tamer_spot() if stands else Vector2.ZERO)
	_scene.trial_tamer_moved.emit(TerrainData.ground(_scene.terrain, _tamer_at))
	_pose(0.0)


# Da che parte la lancia: di lato e verso il fondo.
func _way(turn: float) -> Vector2:
	var angle: float = deg_to_rad(_config.aim_degrees)
	return CameraConfig.turn_ground(Vector2(_side * cos(angle), -sin(angle)), turn)


func _points(turn: float, reach: float) -> PackedVector2Array:
	var tamer: Vector2 = _ahead(turn) if _is_for_tamer() else _home
	var way: Vector2 = _way(turn)
	var a: Vector2 = _home
	var b: Vector2 = _home + way * _move.attack_range
	if _move.helps_ally():
		a = tamer
		b = tamer
	elif _is_round():
		a = _home + way * (0.0 if _stays() else reach)
		b = a
	var points: PackedVector2Array = LaunchForecast.launch_points(_move, _home, tamer, a, b, null)
	return LaunchForecast.kept(_move, _home, points[0], points[1], _scene.map_shape, _cast.floats)


# Dove mettere il domatore per tutta la prova: accanto al mostro, o davanti se la prima mossa è per lui. In sella non
# si sposta: quello che è per lui si vede sul mostro.
func _tamer_spot(turn: float, eye: Vector3) -> Vector2:
	if _is_for_tamer():
		return _ahead(turn)
	var boxes: Array[Transform3D] = _scene.boxes_near(TerrainData.ground(_scene.terrain, _home, 0.6), 10.0)
	var best: Vector2 = Vector2.ZERO
	var least: float = INF
	for place: Vector2 in _config.tamer_behind:
		var at: Vector2 = _beside(place, turn)
		var cost: float = _hides_tamer(at, eye, boxes) + toward(_home, at, _near, AROUND) * _config.crowd_side_weight
		if cost < least:
			least = cost
			best = at
		if cost <= 0.0:
			break
	return best


## Quanta parte dei nemici entro reach da home sta dalla parte di at, dove si mette il domatore: da lì in poi i colpi
## non possono andarci senza passargli addosso.
static func toward(home: Vector2, at: Vector2, foes: PackedVector2Array, reach: float) -> float:
	var count: int = 0
	var all: int = 0
	for foe: Vector2 in foes:
		if foe.distance_squared_to(home) < reach * reach:
			all += 1
			count += int(absf((at - home).angle_to(foe - home)) < BESIDE_HIM)
	return float(count) / maxi(all, 1)


func _hides_tamer(at: Vector2, eye: Vector3, boxes: Array[Transform3D]) -> float:
	var points: PackedVector3Array = PackedVector3Array()
	var across: Vector3 = Vector3.UP.cross(eye - TerrainData.ground(_scene.terrain, at)).normalized() * 0.35
	for high: float in [0.2, 0.9, 1.6] as Array[float]:
		for side_of: float in [-1.0, 0.0, 1.0] as Array[float]:
			points.append(TerrainData.ground(_scene.terrain, at, high) + across * side_of)
	return SightLine.boxed(eye, points, boxes)


# Dov'è il domatore per una mossa che è per lui.
func _ahead(turn: float) -> Vector2:
	return _post if _post.is_finite() else _beside(_config.tamer_ahead, turn)


func _beside(place: Vector2, turn: float) -> Vector2:
	# Un mostro grosso lo vuole più in là.
	place.x += signf(place.x) * maxf(_cast.size.x * 0.5 - PERSON, 0.0)
	var at: Vector2 = _home + CameraConfig.turn_ground(Vector2(place.x * _side, place.y), turn)
	return at if _scene.map_shape == null else _scene.map_shape.nearest_free(at, false)


func _view(turn: float, reach: float) -> CardScene.View:
	var room: float = 0.6
	if _is_round():
		room = _move.radius * (_config.self_wide if reach < 0.1 else 1.0)
	var wide: float = clampf(reach + room, _config.wide.x, _config.wide.y)
	var share: float = inverse_lerp(_config.wide.x, _config.wide.y, wide)
	var numbers: Vector3 = _config.near_view.lerp(_config.far_view, share)
	var side_x: float = numbers.z
	if _is_for_tamer():
		side_x = _config.tamer_x
	elif reach < 0.1:
		side_x = _config.self_x
	var half: float = tan(deg_to_rad(_config.lens * 0.5))
	# Chi è alto si guarda da più lontano, e più su: deve stare intero sopra lo strappo.
	numbers.x = maxf(numbers.x, _cast.size.y / (2.0 * half * _config.tallest))
	var high: float = maxf(_config.look_height, _cast.size.y * _config.look_share) + clampf(_slope(turn, reach) * _config.slope_share, 0.0, _config.slope_most)
	var across: float = 2.0 * numbers.x * half * _scene.aspect()
	var way: Basis = Basis(Vector3.UP, deg_to_rad(turn))
	var view: CardScene.View = CardScene.View.new()
	view.look = TerrainData.ground(_scene.terrain, _home, high) + way.x * across * (0.5 - side_x) * _side - Vector3.UP * numbers.x * half * 2.0 * _config.look_up
	view.tilt = numbers.y
	view.turn = turn
	view.distance = numbers.x
	view.lens = _config.lens
	return view


func _count_inside(points: PackedVector2Array) -> int:
	var count: int = 0
	for at: Vector2 in _near:
		count += int(_is_inside(at, points))
	return count


# Se un nemico in at è nell'area del colpo.
func _is_inside(at: Vector2, points: PackedVector2Array) -> bool:
	if _is_round():
		return at.distance_to(points[0]) <= _move.radius
	if _move.shape == TechniqueData.Shape.CONE:
		return at.distance_to(points[0]) <= _move.attack_range and absf((points[1] - points[0]).angle_to(at - points[0])) <= deg_to_rad(_move.angle_degrees * 0.5)
	return Geometry2D.get_closest_point_to_segment(at, points[0], points[1]).distance_to(at) <= _move.width * 0.5 + ENEMY


# --- La prova ---

## Un passo, a tempo vero.
func advance(delta: float) -> void:
	_clock += delta
	if _clock > _config.loop_seconds:
		_clock = 0.0
		_clear()
	var fire: float = _config.act_seconds.x
	if _clock >= 0.0 and not _acted:
		_acted = true
		_count += 1
		if _cast.can_act:
			_scene.trial_acted.emit(_move, _config.act_seconds)
	if _clock >= fire and not _drawn:
		_drawn = true
		_scene.trial_drawn.emit(_move, _home, _a, _b, _picks())
		if _count == 1:
			_scene.trial_sounded.emit(-1, _move, _home, _a, _b)
	var since: float = _clock - fire - _lead()
	if since >= 0.0 and not _struck:
		_struck = true
		_shake = 1.0 if not _caught.is_empty() else 0.0
	if _struck:
		var now: PackedInt32Array = PackedInt32Array()
		for k: int in _caught.size():
			if since >= _delays[k] and since < _delays[k] + _config.flash_seconds:
				now.append(_caught[k])
		if now != _lit:
			_flash(now)
	_shake = maxf(_shake - delta / _config.shake_seconds, 0.0)
	_pose(delta)


# Dopo quanto il disegno batte: quelli con una rincorsa (un masso che cade) lo dicono nei loro dati.
func _lead() -> float:
	var k: int = _config.effects.library.find(_move.vfx_sheet) if _move.vfx_sheet != null else -1
	var volume: VfxVolume = _config.effects.library_volumes[k] if k >= 0 and k < _config.effects.library_volumes.size() else null
	return maxf(volume.light_delay / _config.effect_pace if volume != null else 0.0, _config.hit_wait)


# SCATTER: chi prende un colpo a testa. I più vicini fra quelli presi. BALLOON: dove rimbalza, cioè chi sta
# sulla strada. RALLY: la preda indicata.
func _picks() -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	if _move.effect == TechniqueData.Effect.RALLY:
		out.append(_a)
	elif _move.effect == TechniqueData.Effect.BALLOON:
		for number: int in _caught:
			out.append(_near[_numbers.find(number)])
		if out.is_empty():
			out.append(_b)
	if _move.effect != TechniqueData.Effect.SCATTER:
		return out
	var places: Array = Array(_near).filter(func(at: Vector2) -> bool: return at.distance_to(_home) < _config.longest)
	if places.is_empty():
		places.append(_nobody)
	places.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.distance_squared_to(_a) < q.distance_squared_to(_a))
	return PackedVector2Array(places.slice(0, maxi(_move.pick_count, 1)))


func _flash(numbers: PackedInt32Array) -> void:
	if not numbers.is_empty() or not _lit.is_empty():
		_lit = numbers
		_scene.crowd_flashed.emit(numbers)


# Dove si vede il mostro: se la mossa lo sposta va là, e poi torna con un balzo.
func _pose(_delta: float) -> void:
	var at: Vector2 = _home
	var lift: float = 0.0
	if _land.distance_to(_home) > 0.3 and _clock >= _config.go_at:
		var back: float = (_clock - _config.home_at) / _config.home_seconds
		if back < 0.0:
			var share: float = clampf((_clock - _config.go_at) / maxf(_config.act_seconds.x + FASTEST_FIRE - _config.go_at, 0.01), 0.0, 1.0)
			at = _home.lerp(_land, share * share)
			if not _move.effect in [TechniqueData.Effect.DASH, TechniqueData.Effect.DASH_AND_BURN]:
				lift = sin(PI * share) * _config.leap.x
		elif back < 1.0:
			if not _returned:
				_returned = true
				_scene.trial_leapt.emit(_config.home_seconds)
			at = _land.lerp(_home, back)
			lift = sin(PI * back) * _config.leap.y
	_scene.trial_posed.emit(at, lift, _side > 0.0)


## Quanto trema la telecamera adesso.
func jolt(seconds: float) -> Vector3:
	return Vector3(sin(seconds * 71.0), sin(seconds * 83.0 + 1.0), 0.0) * _config.shake * _shake * _shake


## La luce del suo colore: su di lui, e dove batte il colpo.
func shine(spots: PackedVector3Array, glows: PackedVector3Array) -> void:
	var color: Color = _tones.tones[2]
	var light: Vector3 = Vector3(color.r, color.g, color.b)
	spots[0] = Vector3(_home.x, _home.y, _config.glow_reach)
	glows[0] = light * _config.glow
	var hot: float = clampf(1.0 - (_clock - _config.act_seconds.x) / _config.hit_glow_seconds, 0.0, 1.0) if _drawn else 0.0
	var at: Vector2 = _a if _is_round() else _a.lerp(_b, 0.5)
	spots[1] = Vector3(at.x, at.y, _config.glow_reach)
	glows[1] = light * hot * _config.hit_glow
