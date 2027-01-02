class_name SquadCards
extends RefCounted
## Le carte del level-up girate dove si gioca (CardScene), la parte della Squadra: chi riceve la carta che si
## guarda, e come lo si vede finché il gioco è fermo. Chi la riceve è in luce e rivolto alle carte, chi gli sta
## davanti non si vede, gli altri si scuriscono. È solo da vedere: finita la scena ognuno è dove e come era.

## Più avanti di così (unità, verso la telecamera) un compagno copre.
const AHEAD: float = 0.35
## Da più lontano di così il secondo di una reazione non corre: ci si trova già a questa distanza.
const RUN_FROM: float = 4.5
const RUN_LEAST: float = 3.0
const RUN_SHARE: float = 7.0
const LEAST_STEP: float = 0.004
const DOWN_TALL: float = 0.45
## Mentre un mostro prova una mossa: più vicino di così alla sua strada un compagno non si vede.
const LANE: float = 1.5

var _squad: Squad
var _config: CardSceneConfig
var _cast: CardCast
var _turn: float = 0.0
var _tint: Color = Color.WHITE
var _cheering: float = -1.0
# Chi prova una mossa (-1 = nessuno), dove si vede, e la strada del colpo.
var _trier: int = -1
var _posed: Vector2 = Vector2.INF
var _lift: float = 0.0
var _looks_right: bool = true
var _lane_from: Vector2 = Vector2.INF
var _lane_to: Vector2 = Vector2.INF
# Dov'è chi corre accanto all'altro, e se è già partito.
var _runner: Vector2 = Vector2.INF
# Com'era ognuno prima: dove si vedeva, se si vedeva, il verso, il balzo in corso.
var _places: PackedVector2Array = PackedVector2Array()
var _seen: Array[bool] = []
var _flips: Array[bool] = []
var _lifts: PackedFloat32Array
var _hops: PackedFloat32Array
var _sits: PackedByteArray
var _leaps: PackedByteArray
# Nel patto sono in fila, o non si vedono; per un premio, attorno alla sua luce.
var _row: SquadRow
var _circle: SquadCircle


func _init(squad: Squad) -> void:
	_squad = squad


func is_on() -> bool:
	return _cast != null


## Chi riceve la carta, guardato da chi guarda girato di turn.
func start(card: CardData, turn: float, config: CardSceneConfig) -> CardCast:
	_config = config
	if _cast == null:
		_remember()
	_row = null
	_circle = null
	_let_try(-1)
	_cast = _cast_of(card)
	_turn = turn
	_cheering = -1.0
	_runner = Vector2.INF
	return _cast


## Il patto (PactFilm): questi in fila, da soli (nessuno = via tutti). Chi è nella bestia ne esce, così il domatore si
## vede in piedi.
func line_up(who: PackedInt32Array, film: PactFilmConfig) -> void:
	if _cast == null:
		_remember()
	_let_try(_squad._ridden)
	_circle = null
	_cast = CardCast.new()
	_row = SquadRow.new(_squad, who, film)


func row() -> SquadRow:
	return _row


## Un premio (PrizeFilm): tutti attorno alla sua luce. Anche qui chi è nella bestia ne esce.
func gather(film: PrizeFilmConfig) -> void:
	if _cast == null:
		_remember()
	_let_try(_squad._ridden)
	_row = null
	_cast = CardCast.new()
	_circle = SquadCircle.new(_squad, film)


func circle() -> SquadCircle:
	return _circle


## Alla luce di un premio: il mostro i prova le mosse, da solo (-1 = ha finito).
func try_by_light(i: int) -> void:
	_let_try(i if i >= 0 else _squad._ridden)
	_posed = Vector2.INF
	_circle.let_try(i >= 0)


## Il mostro i adesso è davvero qui: finita la scena si riparte da lì.
func put(i: int, at: Vector2) -> void:
	_squad._world_positions[i] = at
	_squad._offsets[i] = at - _squad._tamer_pos
	_squad._trail_anchor[i] = Vector2(INF, INF)
	_squad._dirt_anchor[i] = Vector2(INF, INF)
	if i < _places.size():
		_places[i] = at
	_squad._place_view(i, at)


## La mossa da imparare (MoveTrial): il mostro i la proverà qui. Se è quello cavalcato esce dalla bestia.
func start_trial(i: int, config: CardSceneConfig) -> CardCast:
	_config = config
	if _cast == null:
		_remember()
	_row = null
	_circle = null
	_let_try(i)
	_cheering = -1.0
	_posed = Vector2.INF
	_cast = CardCast.new()
	if not _is_here(i) or (i == _squad._ridden and not _squad._steed):
		_let_try(-1)
		return _cast
	_cast.kind = CardCast.Kind.MONSTER
	_cast.who = PackedInt32Array([i])
	_cast.at = _spot(i)
	_cast.size = _size(i)
	_cast.can_act = not _squad._is_down(i)
	_cast.floats = _squad._floats(i)
	_cast.tamer_rides = _squad._ridden >= 0 and i != _squad._ridden
	return _cast


func trier() -> int:
	return _trier


func _let_try(i: int) -> void:
	if _trier == i:
		return
	_trier = i
	_squad._settle_inside()


func act(move: TechniqueData, seconds: Vector3) -> void:
	var bones: FieldBones = _squad._bones_of(_trier) if _trier >= 0 else null
	if bones != null:
		bones.act(bones.config.role_of(move), seconds)


func leap(seconds: float) -> void:
	if _trier >= 0 and _squad._bones_of(_trier) != null:
		_squad._bones[_trier].jump(seconds)


func pose(at: Vector2, lift: float, looks_right: bool) -> void:
	_posed = at
	_lift = lift
	_looks_right = looks_right


func clear_lane(from: Vector2, to: Vector2) -> void:
	_lane_from = from
	_lane_to = to


## Da che parte lo si guarda davvero.
func see(turn: float, tint: Color) -> void:
	_turn = turn
	_tint = tint
	if _cast == null or _cast.kind != CardCast.Kind.PAIR:
		return
	var goal: Vector2 = _beside()
	var from: Vector2 = _places[_cast.who[1]]
	_runner = goal + goal.direction_to(from) * minf(goal.distance_to(from), RUN_FROM)


func cheer() -> void:
	_cheering = 0.0
	for i: int in _cast.who if _cast != null else PackedInt32Array():
		if _squad._bones_of(i) != null and not _squad._is_down(i) and i != _squad._in_steed:
			_squad._bones[i].cheer()


func release() -> void:
	if _cast == null:
		return
	_cast = null
	_row = null
	_circle = null
	_show_ground(true)
	var count: int = mini(_squad.monsters.size(), _seen.size())
	for i: int in count:
		(_squad._views[i].get_node("Halo") as Node3D).visible = true
		(_squad._views[i].get_node("Ring") as Node3D).visible = _squad.monsters[i].secondary_type != null
		_squad._view_sprites[i].modulate = Color.WHITE
		_squad._view_sprites[i].flip_h = _flips[i]
		_squad._views[i].visible = _seen[i]
		_squad._leap_lift[i] = _lifts[i]
		_squad._hop_left[i] = _hops[i]
		_squad._sit_leap[i] = _sits[i]
		_squad._obstacle_leap[i] = _leaps[i]
		_squad._place_view(i, _places[i])
		if _squad._bones_of(i) != null and _squad._underground[i] == 1:
			_squad._bones[i].buried = 1.0
		if _squad._bones_of(i) != null:
			_squad._bones[i].stand_on(PackedFloat32Array(), Vector3.ZERO, 1.0)
	_let_try(-1)


func _remember() -> void:
	_places.clear()
	_seen.clear()
	_flips.clear()
	_lifts = _squad._leap_lift.duplicate()
	_hops = _squad._hop_left.duplicate()
	_sits = _squad._sit_leap.duplicate()
	_leaps = _squad._obstacle_leap.duplicate()
	_show_ground(false)
	for i: int in _squad.monsters.size():
		var view: Node3D = _squad._views[i]
		_places.append(Vector2(view.global_position.x, view.global_position.z))
		_seen.append(view.visible)
		_flips.append(_squad._view_sprites[i].flip_h)
		(view.get_node("Halo") as Node3D).visible = false
		(view.get_node("Ring") as Node3D).visible = false
		if not _is_here(i):
			continue
		# Chi è a mezz'aria sta coi piedi per terra; chi è sotto terra affiora, e non conta.
		_squad._leap_lift[i] = 0.0
		_squad._hop_left[i] = 0.0
		_squad._sit_leap[i] = 0
		_squad._obstacle_leap[i] = 0
		if _squad._bones_of(i) != null:
			_squad._bones[i].buried = 0.0


func _show_ground(on: bool) -> void:
	(_squad.get_node(^"Dirt") as Node3D).visible = on
	_squad._clods.visible = on


# Se c'è e sta per conto suo: non in riserva né in arrivo, non dentro la bestia né a mezzo tuffo.
func _is_here(i: int) -> bool:
	return i >= 0 and i < _squad.monsters.size() and not _squad._is_out(i) and _squad._arriving[i] == 0 and i != _squad._in_steed and i != _squad._diving


# Dove si vede: dov'era, o sulla riva se era a mezz'aria sopra un ostacolo.
func _spot(i: int) -> Vector2:
	var at: Vector2 = _places[i] if _seen[i] else _squad._world_positions[i]
	return at if _squad.map_shape == null else _squad.map_shape.nearest_free(at, _squad._floats(i))


func _cast_of(card: CardData) -> CardCast:
	var cast: CardCast = CardCast.new()
	cast.tamer_rides = _squad._ridden >= 0
	var i: int = card.monster
	if card.kind == CardData.Kind.TAMER:
		cast.kind = CardCast.Kind.TAMER
	elif card.kind == CardData.Kind.REACTION and card.reaction != null:
		cast.who = _pair(card.reaction)
		cast.kind = [CardCast.Kind.SQUAD, CardCast.Kind.MONSTER, CardCast.Kind.PAIR][cast.who.size()]
	elif i >= 0 and (_is_here(i) or i == _squad._ridden):
		cast.kind = CardCast.Kind.MONSTER
		cast.who = PackedInt32Array([i])
	match cast.kind:
		CardCast.Kind.TAMER:
			_measure_tamer(cast)
		CardCast.Kind.MONSTER:
			_measure(cast, cast.who[0])
		CardCast.Kind.PAIR:
			_measure_pair(cast)
		CardCast.Kind.SQUAD:
			_measure_squad(cast)
	return cast


# I due di una reazione, prima il più vicino al domatore; uno solo, se ha tutti e due gli elementi.
func _pair(reaction: ReactionData) -> PackedInt32Array:
	var ready: Array[int] = []
	for i: int in _squad.monsters.size():
		if _is_here(i):
			ready.append(i)
	ready.sort_custom(func(a: int, b: int) -> bool:
		var falls: bool = _squad._is_down(a)
		if falls != _squad._is_down(b):
			return not falls
		return _squad._world_positions[a].distance_squared_to(_squad._tamer_pos) < _squad._world_positions[b].distance_squared_to(_squad._tamer_pos))
	for a: int in ready:
		for b: int in ready:
			if a != b and a != _squad._ridden and b != _squad._ridden and _covers(a, b, reaction):
				return PackedInt32Array([a, b])
	for a: int in ready:
		if _covers(a, a, reaction):
			return PackedInt32Array([a])
	return PackedInt32Array()


func _covers(a: int, b: int, reaction: ReactionData) -> bool:
	var first: Array[TypeData] = _squad.monsters[a].elements(_squad._stage[a])
	var second: Array[TypeData] = _squad.monsters[b].elements(_squad._stage[b])
	return first.has(reaction.element_a) and second.has(reaction.element_b) or first.has(reaction.element_b) and second.has(reaction.element_a)


func _size(i: int) -> Vector2:
	var data: MonsterData = _squad.monsters[i]
	var side: float = _squad._sprite_size(i)
	var rig: RigData = data.rig_at(_squad._stage[i])
	var size: Vector2 = EvolutionCast.figure_size(rig, side) if rig != null else Vector2.ONE * side
	if _squad._is_down(i):
		return Vector2(maxf(size.x, size.y), size.y * DOWN_TALL)
	return size


func _measure(cast: CardCast, i: int) -> void:
	if i == _squad._ridden:
		_measure_tamer(cast)
		return
	cast.at = _spot(i)
	cast.size = _size(i)


func _measure_tamer(cast: CardCast) -> void:
	cast.at = _squad._tamer_pos
	cast.size = _config.tamer_size
	cast.rides = _squad._ridden >= 0
	if cast.rides:
		cast.size = _config.ride_size


func _measure_pair(cast: CardCast) -> void:
	var a: Vector2 = _size(cast.who[0])
	var b: Vector2 = _size(cast.who[1])
	# Più grossi, più distanti.
	cast.gap = maxf(_config.pair_gap, (a.x + b.x) * 0.5 * _config.pair_room)
	cast.at = _spot(cast.who[0])
	cast.size = Vector2(cast.gap + (a.x + b.x) * 0.5, maxf(a.y, b.y))


func _measure_squad(cast: CardCast) -> void:
	var sum: Vector2 = _squad._tamer_pos
	var count: int = 1
	for i: int in _squad.monsters.size():
		if _is_here(i) and _spot(i).distance_to(_squad._tamer_pos) < _config.squad_size.x:
			sum += _spot(i)
			count += 1
			cast.who.append(i)
	cast.at = sum / count
	cast.size = _config.squad_size


func _beside() -> Vector2:
	return _spot(_cast.who[0]) + CameraConfig.turn_ground(Vector2.RIGHT, _turn) * _cast.gap


## Un fotogramma, a tempo vero: respirano, e chi serve si vede.
func advance(delta: float) -> void:
	if _row != null:
		_row.advance(delta)
		return
	if _circle != null:
		_circle.advance(delta)
		return
	if _cheering >= 0.0:
		_cheering += delta
	var toward: Vector2 = CameraConfig.turn_ground(Vector2.DOWN, _turn)
	for i: int in mini(_squad.monsters.size(), _seen.size()):
		if not _is_here(i):
			continue
		var is_cast: bool = _cast.who.has(i)
		var sprite: Sprite3D = _squad._view_sprites[i]
		var at: Vector2 = _spot(i)
		sprite.modulate = Color.WHITE
		if i == _trier:
			_try(i, delta)
		elif i == _squad._ridden:
			# Porta il domatore: si vede sempre, con lui.
			_squad._views[i].visible = true
			_squad._carry(i, _squad.monsters[i], delta)
		else:
			_squad._views[i].visible = is_cast or ((at - _cast.at).dot(toward) < AHEAD and not _is_in_lane(at))
			var step: Vector2 = Vector2.ZERO
			if _cast.kind == CardCast.Kind.PAIR and i == _cast.who[1] and _runner.is_finite():
				step = _run(delta)
				at = _runner
			_squad._place_view(i, at)
			if is_cast and _cast.kind != CardCast.Kind.SQUAD:
				# Rivolto alle carte, a destra; il secondo di una reazione guarda il primo.
				var looks_right: bool = _cast.kind != CardCast.Kind.PAIR or i == _cast.who[0]
				if step.length() > LEAST_STEP:
					looks_right = step.dot(CameraConfig.turn_ground(Vector2.RIGHT, _turn)) > 0.0
				sprite.flip_h = looks_right != _squad._faces_right(i)
			if _squad._is_down(i):
				_squad._lay_down(i, 0.0, delta)
			else:
				_squad._animate(i, _squad.monsters[i], step, delta)
				if is_cast:
					_hop(i)
		if not is_cast and _cast.kind != CardCast.Kind.SQUAD and not (i == _squad._ridden and _cast.rides):
			sprite.modulate *= _tint
		if _squad._bones_of(i) != null:
			_squad._bones[i].follow(_squad._shadow_look(i))
			if _squad._views[i].visible and i != _squad._ridden:
				_squad._bones[i].stand_on(_footing(i), _squad._views[i].global_position, _squad._sprite_size(i))


# Chi prova la mossa, dove dice il regista.
func _try(i: int, delta: float) -> void:
	var sprite: Sprite3D = _squad._view_sprites[i]
	_squad._views[i].visible = true
	_squad._place_view(i, _posed if _posed.is_finite() else _cast.at)
	sprite.flip_h = _looks_right != _squad._faces_right(i)
	if _squad._is_down(i):
		_squad._lay_down(i, 0.0, delta)
		return
	_squad._animate(i, _squad.monsters[i], Vector2.ZERO, delta)
	sprite.position.y += _lift


func _is_in_lane(at: Vector2) -> bool:
	return _trier >= 0 and _lane_from.is_finite() and Geometry2D.get_closest_point_to_segment(at, _lane_from, _lane_to).distance_to(at) < LANE


func _footing(i: int) -> PackedFloat32Array:
	var bones: FieldBones = _squad._bones[i]
	var turned: bool = _squad._view_sprites[i].flip_h
	if _squad._is_down(i):
		return Footing.of_fallen(bones.body, turned)
	return PackedFloat32Array() if _squad._floats(i) else Footing.of_picture(_squad._view_sprites[i].texture, turned)


func _run(delta: float) -> Vector2:
	var goal: Vector2 = _beside()
	var next: Vector2 = _runner.move_toward(goal, delta * maxf(RUN_LEAST, _runner.distance_to(goal) * RUN_SHARE))
	var step: Vector2 = next - _runner
	_runner = next
	return step


# Presa la carta, due saltelli.
func _hop(i: int) -> void:
	var hops: float = _cheering / Squad.CHEER_HOP
	if hops > 0.0 and hops < 2.0:
		_squad._view_sprites[i].position += _squad._view_sprites[i].basis.y.normalized() * absf(sin(PI * hops)) * Squad.CHEER_LIFT * _squad._sprite_size(i) / _squad.monsters[i].radius
