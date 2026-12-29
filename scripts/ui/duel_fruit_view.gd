class_name DuelFruitView
extends Node3D
## Quello che gli attacchi base coi frutti lasciano sul campo del duello: acini sul boss, chiodi
## davanti a lui, la pozza, le spine attorno a chi le ha, il colpo che se ne va e torna. È un pezzo
## del regista (DuelStage), che gli passa quello che dice il duello; non decide niente.
## I disegni sono fogli del forno (tools/vfx_fruits.py), in un gruppo pronto per ogni foglio.

const Duel = FruitData.Duel
const UPRIGHT: Shader = preload("res://shaders/vfx_upright.gdshader")
## Numeri per disegno nel buffer del MultiMesh: 12 di posizione e forma, 4 di dato extra.
const STRIDE: int = 16
## Quanti disegni dello stesso foglio insieme: quattro mostri con tre frutti non ci arrivano.
const ROOM: int = 48
## In quanto spunta una cosa appena lasciata.
const GROWS: float = 0.18
## Di un'onda che si allarga si usa questo fotogramma: un anello piccolo.
const RING_FRAME: int = 2
## Acini e scoppi stanno addosso al boss: si vedono davanti al suo corpo.
const STUCK_NEARER: float = 3.0


## Una cosa sul campo.
class Thing:
	var mark: DuelFruits.Mark
	var age: float = 0.0
	## Le spine sono sul boss: per quanto ancora non girano attorno al mostro.
	var away: float = 0.0
	## La pozza ribolle: per quanto ancora.
	var boils: float = 0.0


## Un disegno che va da un punto a un altro.
class Flight:
	var mark: DuelFruits.Mark
	var from: Vector3 = Vector3.ZERO
	var to: Vector3 = Vector3.ZERO
	var arc: float = 0.0
	var age: float = 0.0
	var seconds: float = 0.1
	var size: float = 1.0
	## Arrivato scoppia, largo così (0 = sparisce e basta).
	var pops: float = 0.0
	## Una goccia invece del colpo del mostro.
	var drop: bool = false

	## Che strada fa (NONE = dritta, con un arco).
	var way: FruitData.Road = FruitData.Road.NONE
	## Di un fantasma: si muove la sua figura.
	var ghost: int = -1


## Un picciolo teso fra due punti attorno al petto del boss.
class Band:
	var a: Vector2 = Vector2.ZERO
	var b: Vector2 = Vector2.ZERO
	var row: int = 0
	var left: float = 0.0


class Pop:
	var sheet: VfxSheet
	var at: Vector3 = Vector3.ZERO
	var row: int = 0
	var age: float = 0.0
	var size: float = 1.0


class View:
	var multimesh: MultiMesh
	var buffer: PackedFloat32Array = PackedFloat32Array()
	var count: int = 0


var speed: float = 1.0

var _stage: DuelStage
var _config: DuelStageConfig
var _things: Array[Thing] = []
var _flights: Array[Flight] = []
var _pops: Array[Pop] = []
var _bands: Array[Band] = []
## Per le prove: quanti piccioli si sono visti.
var bands_seen: int = 0
## Un fantasma per posto della squadra.
var _ghosts: Array[Sprite3D] = []
var _views: Dictionary[VfxSheet, View] = {}
var _view: Basis = Basis.IDENTITY
var _clock: float = 0.0


func setup(stage: DuelStage, config: DuelStageConfig) -> void:
	_stage = stage
	_config = config
	for sheet: VfxSheet in config.fruit_config.sheets + ([config.fruit_config.nail_sheet, config.fruit_pip_sheet, config.fruit_pop_sheet, config.fruit_pool_sheet, config.fruit_config.stem_sheet, config.fruit_config.seed_sheet, config.fruit_config.blast_sheet, config.fruit_bolt_sheet] as Array[VfxSheet]):
		if not _views.has(sheet):
			_add_view(sheet)


## Gli sprite guardano la camera.
func face(view: Basis) -> void:
	_view = view


func clear() -> void:
	_things.clear()
	_flights.clear()
	_pops.clear()
	_bands.clear()
	for ghost: Sprite3D in _ghosts:
		ghost.visible = false


# --- Quello che dice il duello ---

## Cosa resta sul campo adesso.
func on_left_changed(marks: Array[DuelFruits.Mark]) -> void:
	var before: Array[Thing] = _things
	_things = []
	for mark: DuelFruits.Mark in marks:
		var thing: Thing = null
		for one: Thing in before:
			if one.mark.id == mark.id:
				thing = one
		if thing == null:
			thing = Thing.new()
			if mark.fruit.duel == Duel.RETURN:
				_fly_off(mark)
		thing.mark = mark
		_things.append(thing)


## Queste stanno per colpire da sole. Risponde fra quanto arrivano.
func incoming(marks: Array[DuelFruits.Mark]) -> float:
	var arrives: float = 0.0
	for mark: DuelFruits.Mark in marks:
		if mark.fruit.duel == Duel.RETURN:
			_fly(mark, _far_behind(), chest(), _config.fruit_back_seconds, _config.fruit_return_size, _config.fruit_arc)
			arrives = maxf(arrives, _config.fruit_back_seconds)
		elif mark.fruit.duel == Duel.GHOST:
			var flight: Flight = _fly(mark, _ghost_place(mark.slot), chest(), _config.fruit_back_seconds, 0.0, 0.8)
			flight.ghost = mark.slot
			arrives = maxf(arrives, _config.fruit_back_seconds)
		elif mark.fruit.duel == Duel.POOL:
			var pool: Thing = _find(mark.id)
			if pool != null:
				pool.boils = _config.fruit_boil_seconds
			arrives = maxf(arrives, _config.fruit_boil_seconds)
		elif mark.fruit.duel == Duel.SEED:
			var seed: Thing = _find(mark.id)
			if seed != null:
				seed.boils = _config.fruit_swell_seconds
			arrives = maxf(arrives, _config.fruit_swell_seconds)
	return arrives


## Una di loro ha colpito: il suo scoppio, dove sta.
func struck(mark: DuelFruits.Mark) -> void:
	var row: int = _row(mark)
	match mark.fruit.duel:
		Duel.PIPS:
			_pop(_pip_place(mark.id, mark.uses - 1), row, _config.fruit_pop_size)
		Duel.TOLL:
			for k: int in _config.fruit_nails:
				_pop(_nail_place(mark.id, k) + Vector3.UP * 0.4, row, _config.fruit_pop_size * 0.8)
		Duel.POOL:
			for k: int in 3:
				_pop(_pool_place() + _view.x * (k - 1) * _stage.boss_figure().side * 0.22 + Vector3.UP * 0.5, row, _config.fruit_pop_size)
		Duel.RETURN, Duel.GHOST:
			_pop(chest(), row, _config.fruit_pop_size * 1.9)
		Duel.BURST:
			_pop(chest(), row, _config.fruit_burst_size, _config.fruit_config.blast_sheet)
		Duel.SEED:
			_pop(_seed_place(mark.id), row, _config.fruit_burst_size * 0.8, _config.fruit_config.blast_sheet)
		Duel.BOLT:
			_pop(chest(), _config.fruit_config.ramps.row_of(mark.fruit.tint.color), _config.fruit_bolt_size, _config.fruit_bolt_sheet)
		Duel.LEECH:
			for k: int in _config.fruit_drops if mark.slot >= 0 else 0:
				var drop: Flight = _fly(mark, chest() + _around(k), _stage.figure_of(mark.slot).middle(), _config.fruit_back_seconds * (0.7 + 0.15 * k), _config.fruit_pip_size, 0.8 + 0.5 * k)
				drop.drop = true
		Duel.SHIELD:
			if mark.slot >= 0 and mark.on >= 0:
				var guarded: DuelFigure = _stage.figure_of(DuelStage.TAMER if mark.on == 0 else mark.on - 1)
				_fly(mark, _stage.figure_of(mark.slot).middle(), guarded.middle(), _config.fruit_back_seconds, _config.fruit_guard_size, 0.8, _config.fruit_pop_size)
		Duel.GUARD_TAMER:
			_pop(_guard_place(mark.id), row, _config.fruit_pop_size)
		Duel.THORNS:
			var thing: Thing = _find(mark.id)
			if thing == null or mark.slot < 0:
				return
			for k: int in _config.fruit_thorns:
				_fly(mark, _thorn_place(thing, k), chest() + _around(k) * 0.5, _config.fruit_sting_seconds, _config.fruit_thorn_size, 0.6, _config.fruit_pop_size)
			thing.away = _config.fruit_sting_seconds + 0.5


## Per le prove: dove si vede adesso ogni disegno di questo frutto.
func places(kind: Duel) -> PackedVector3Array:
	var spots: PackedVector3Array = PackedVector3Array()
	for thing: Thing in _things:
		if thing.mark.fruit.duel != kind:
			continue
		match kind:
			Duel.PIPS:
				for k: int in thing.mark.uses:
					spots.append(_pip_place(thing.mark.id, k))
			Duel.TOLL:
				for k: int in _config.fruit_nails:
					spots.append(_nail_place(thing.mark.id, k))
			Duel.POOL:
				spots.append(_pool_place())
			Duel.SEED:
				spots.append(_seed_place(thing.mark.id))
			Duel.THORNS:
				if _spins(thing):
					for k: int in _config.fruit_thorns:
						spots.append(_thorn_place(thing, k))
			Duel.GHOST:
				if _haunts(thing):
					spots.append(_ghost_place(thing.mark.slot))
			Duel.GUARD_TAMER:
				if _stage.figure_of(DuelStage.TAMER).shown > 0.5:
					spots.append(_guard_place(thing.mark.id))
	return spots


func ghosts_shown() -> int:
	return _ghosts.filter(func(ghost: Sprite3D) -> bool: return ghost.visible).size()


# --- Il colpo che arriva ---

## Vero se questa strada nel duello si vede arrivare.
func has_way(road: FruitData.Road) -> bool:
	return road in [FruitData.Road.SEEK, FruitData.Road.SPIRAL, FruitData.Road.BOUNCE, FruitData.Road.HIDE]


## Il colpo di shot cade dal cielo sul petto del boss.
func drop_in(shot: BaseShotData, color: Color, seconds: float) -> void:
	_fly(_mark_of(shot, color), chest() + Vector3.UP * _config.fruit_drop_high, chest(), maxf(seconds, 0.05), _config.fruit_road_size, 0.0)


## Il colpo di shot arriva sul petto del boss per la sua strada, in tanti secondi.
func approach(road: FruitData.Road, shot: BaseShotData, color: Color, seconds: float) -> void:
	_fly(_mark_of(shot, color), chest(), chest(), maxf(seconds, 0.05), _config.fruit_road_size, 0.0).way = road


func _mark_of(shot: BaseShotData, color: Color) -> DuelFruits.Mark:
	var mark: DuelFruits.Mark = DuelFruits.Mark.new()
	mark.shot = shot
	mark.element = TypeData.new()
	mark.element.color = color
	return mark


## Un picciolo fra due colpi: dove stanno, di lato e in alto dal petto del boss.
func tie(a: Vector2, b: Vector2, color: Color) -> void:
	var band: Band = Band.new()
	band.a = a
	band.b = b
	band.row = _config.fruit_config.ramps.row_of(color)
	band.left = _config.fruit_stem_seconds
	_bands.append(band)
	bands_seen += 1


# Dove passa un colpo per la sua strada, contato dal petto del boss.
func _way(road: FruitData.Road, share: float) -> Vector3:
	var far: float = _config.fruit_road_far
	var left: float = 1.0 - share
	match road:
		FruitData.Road.SEEK:
			# Da un lato, e curva all'ultimo.
			return _view.x * far * left + _view.y * far * 0.45 * sin(share * PI) * left
		FruitData.Road.SPIRAL:
			var angle: float = TAU * 1.5 * left
			return (_view.x * cos(angle) + _view.y * sin(angle) * 0.6) * far * 0.6 * left
		FruitData.Road.BOUNCE:
			var stops: Array[Vector2] = [Vector2(-0.7, -0.15), Vector2(-0.35, 0.6), Vector2(0.55, 0.1), Vector2.ZERO]
			var k: int = mini(floori(share * 3.0), 2)
			var spot: Vector2 = stops[k].lerp(stops[k + 1], share * 3.0 - k) * far
			return _view.x * spot.x + _view.y * spot.y
	# Da dietro le sue spalle.
	return _config.line() * far * 0.5 * left + _view.y * (far * 0.6 * left + 0.8 * sin(share * PI))


## Per le prove: quanti disegni volano, e quanti scoppi si vedono.
func flying() -> int:
	return _flights.size()


func popping() -> int:
	return _pops.size()


# --- Dove stanno ---

## Il petto del boss, un passo verso la camera: lì si attaccano gli acini e arrivano i colpi. È un suo
## osso, così ci restano anche quando corre, si butta addosso a qualcuno o cade.
func chest() -> Vector3:
	var boss: DuelBoss = _stage.boss_figure()
	return boss.model().joint(boss.body().pips_bone) + Vector3.UP * boss.body().pips_up + _toward() * _config.hit_ahead


func _toward() -> Vector3:
	return Vector3(_view.z.x, 0.0, _view.z.z).normalized()


func _around(k: int) -> Vector3:
	var angle: float = 0.5 + k * TAU / 3.0
	return (_view.x * cos(angle) + _view.y * sin(angle)) * _config.fruit_pip_ring * _stage.boss_figure().side


# Se più mostri hanno lasciato la stessa cosa, ognuno ha il suo posto: in mezzo, a destra, a sinistra...
func _lane(id: int) -> float:
	var kind: Duel = _find(id).mark.fruit.duel if _find(id) != null else Duel.PIPS
	var order: int = 0
	for thing: Thing in _things:
		if thing.mark.id == id:
			break
		if thing.mark.fruit.duel == kind:
			order += 1
	return ceilf(order * 0.5) * (1.0 if order % 2 == 1 else -1.0)


func _pip_place(id: int, k: int) -> Vector3:
	return chest() + _around(k) + _view.x * _lane(id) * _config.fruit_lane * _stage.boss_figure().side


# Un po' sotto gli acini.
func _seed_place(id: int) -> Vector3:
	return chest() + (_view.x * _lane(id) * _config.fruit_lane - _view.y * _config.fruit_seed_below) * _stage.boss_figure().side


# I chiodi restano a terra dove sono: il boss ci mette la mano, non se li porta dietro.
func _nail_place(id: int, k: int) -> Vector3:
	var line: Vector3 = _config.line()
	var across: Vector3 = Vector3(-line.z, 0.0, line.x)
	return _config.boss_at - line * (_config.fruit_nail_before + absf(_lane(id)) * 0.7) + across * ((k - (_config.fruit_nails - 1) * 0.5 + _lane(id) * 0.4) * _config.fruit_nail_step)


func _pool_place() -> Vector3:
	return _config.boss_at


func _thorn_place(thing: Thing, k: int) -> Vector3:
	var figure: DuelFigure = _stage.figure_of(thing.mark.slot)
	var angle: float = _clock * _config.fruit_spin + k * TAU / _config.fruit_thorns
	var reach: float = figure.side * _config.fruit_orbit
	return figure.middle() + Vector3(cos(angle) * reach, 0.15 * figure.side * sin(angle * 2.0), sin(angle) * reach)


# Le spine girano solo attorno a chi è in campo, in piedi e si vede.
func _spins(thing: Thing) -> bool:
	var slot: int = thing.mark.slot
	return slot >= 0 and thing.away <= 0.0 and _stage.standing().has(slot) and _stage.figure_of(slot).shown > 0.5


func _far_behind() -> Vector3:
	return _config.boss_at + _config.line() * _config.fruit_far + _view.x * _config.fruit_far * 0.35 + Vector3.UP * _config.fruit_far * 0.4


# Accanto al suo mostro, un passo indietro.
func _ghost_place(slot: int) -> Vector3:
	var figure: DuelFigure = _stage.figure_of(slot)
	return figure.home + (_view.x * -_config.fruit_ghost_step.x - _toward() * _config.fruit_ghost_step.y) * figure.side


func _haunts(thing: Thing) -> bool:
	var slot: int = thing.mark.slot
	return slot >= 0 and _stage.standing().has(slot) and _stage.figure_of(slot).shown > 0.5


func _guard_place(id: int) -> Vector3:
	var tamer: DuelFigure = _stage.figure_of(DuelStage.TAMER)
	return tamer.middle() + _config.line() * tamer.side * _config.fruit_guard_ahead + Vector3.UP * (0.12 * sin(_clock * 3.0) + absf(_lane(id)) * 0.35) + _view.x * _lane(id) * 0.6


func _find(id: int) -> Thing:
	for thing: Thing in _things:
		if thing.mark.id == id:
			return thing
	return null


# --- Quello che si muove ---

func _fly_off(mark: DuelFruits.Mark) -> void:
	_fly(mark, chest(), _far_behind(), _config.fruit_back_seconds, _config.fruit_return_size, _config.fruit_arc)


func _fly(mark: DuelFruits.Mark, from: Vector3, to: Vector3, seconds: float, size: float, arc: float, pops: float = 0.0) -> Flight:
	var flight: Flight = Flight.new()
	flight.mark = mark
	flight.from = from
	flight.to = to
	flight.seconds = seconds
	flight.size = size
	flight.arc = arc
	flight.pops = pops
	_flights.append(flight)
	return flight


func _pop(at: Vector3, row: int, size: float, sheet: VfxSheet = _config.fruit_pop_sheet) -> void:
	var pop: Pop = Pop.new()
	pop.sheet = sheet
	pop.at = at
	pop.row = row
	pop.size = size
	_pops.append(pop)


func _row(mark: DuelFruits.Mark) -> int:
	return _config.fruit_config.ramps.row_of(mark.element.color)


func _process(delta: float) -> void:
	delta *= speed
	_clock += delta
	if _stage == null or _stage.boss_figure() == null:
		return
	for thing: Thing in _things:
		thing.age += delta
		thing.away -= delta
		thing.boils -= delta
	for flight: Flight in _flights:
		flight.age += delta
		if flight.age >= flight.seconds and flight.pops > 0.0:
			_pop(flight.to, _row(flight.mark), flight.pops)
	_flights = _flights.filter(func(flight: Flight) -> bool: return flight.age < flight.seconds)
	for band: Band in _bands:
		band.left -= delta
	_bands = _bands.filter(func(band: Band) -> bool: return band.left > 0.0)
	for pop: Pop in _pops:
		pop.age += delta
	_pops = _pops.filter(func(pop: Pop) -> bool: return pop.age < pop.sheet.seconds())
	_draw_all()


# --- Il disegno ---

func _draw_all() -> void:
	for view: View in _views.values():
		view.count = 0
	for thing: Thing in _things:
		_draw_thing(thing)
	for flight: Flight in _flights:
		var share: float = flight.age / flight.seconds
		if flight.ghost >= 0:
			continue
		if flight.drop:
			_draw_looped(_config.fruit_pip_sheet, _along(flight, share), flight.size * (1.0 - 0.4 * share), flight.age, _row(flight.mark), STUCK_NEARER)
			continue
		_draw_shot(flight.mark, _along(flight, share), _along(flight, share + 0.05) - _along(flight, share), flight.size)
	_draw_ghosts()
	for band: Band in _bands:
		_draw_band(band)
	for pop: Pop in _pops:
		_draw(pop.sheet, pop.at, Vector2.RIGHT, pop.size / pop.sheet.radius, pop.age * pop.sheet.fps, pop.row, STUCK_NEARER)
	for view: View in _views.values():
		view.multimesh.visible_instance_count = view.count
		if view.count > 0:
			view.multimesh.buffer = view.buffer


# Il fantasma è la figura del mostro, chiara: sta lì accanto, e quando colpisce si butta sul boss.
func _draw_ghosts() -> void:
	for slot: int in 4:
		var thing: Thing = null
		for one: Thing in _things:
			if one.mark.fruit.duel == Duel.GHOST and one.mark.slot == slot and _haunts(one):
				thing = one
		var flight: Flight = null
		for one: Flight in _flights:
			if one.ghost == slot:
				flight = one
		if thing == null and flight == null:
			if slot < _ghosts.size():
				_ghosts[slot].visible = false
			continue
		while _ghosts.size() <= slot:
			_ghosts.append(_new_ghost())
		var ghost: Sprite3D = _ghosts[slot]
		var picture: Dictionary = _stage.picture_of(slot)
		var texture: Texture2D = picture["face"]
		var figure: DuelFigure = _stage.figure_of(slot)
		ghost.visible = texture != null
		if texture == null:
			continue
		FruitShots.dress_ghost(ghost, texture, _config.fruit_ghost_tint, minf(thing.age / GROWS, 1.0) if thing != null else 1.0)
		ghost.pixel_size = figure.side / texture.get_height()
		ghost.offset = Vector2(0.0, texture.get_height() * 0.5)
		ghost.flip_h = picture["mirrored"]
		ghost.basis = _view
		ghost.position = _along(flight, flight.age / flight.seconds) - Vector3.UP * figure.side * 0.5 * flight.age / flight.seconds if flight != null else _ghost_place(slot) + Vector3.UP * (0.08 + 0.05 * sin(_clock * 2.2))


func _new_ghost() -> Sprite3D:
	var ghost: Sprite3D = FruitShots.new_ghost()
	add_child(ghost)
	return ghost


# Un tratto lungo tutto in un pezzo stirerebbe il disegno: ogni pezzo è lungo un'unità.
func _draw_band(band: Band) -> void:
	var sheet: VfxSheet = _config.fruit_config.stem_sheet
	var long: float = band.a.distance_to(band.b)
	var count: int = maxi(ceili(long / _config.fruit_stem_width / 2.0), 1)
	var way: Vector2 = (band.b - band.a) / long
	for k: int in count:
		var spot: Vector2 = band.a.lerp(band.b, (k + 0.5) / count)
		_draw(sheet, chest() + _view.x * spot.x + _view.y * spot.y, way, long / count, _clock * sheet.fps, band.row, STUCK_NEARER)


func _along(flight: Flight, share: float) -> Vector3:
	if flight.way != FruitData.Road.NONE:
		return flight.to + _way(flight.way, minf(share, 1.0))
	return flight.from.lerp(flight.to, share) + Vector3.UP * flight.arc * 4.0 * share * (1.0 - share)


func _draw_thing(thing: Thing) -> void:
	var grown: float = minf(thing.age / GROWS, 1.0)
	var row: int = _row(thing.mark)
	match thing.mark.fruit.duel:
		Duel.PIPS:
			for k: int in thing.mark.uses:
				_draw_looped(_config.fruit_pip_sheet, _pip_place(thing.mark.id, k), grown * _config.fruit_pip_size, _clock + k * 0.27, row, STUCK_NEARER)
		Duel.TOLL:
			for k: int in _config.fruit_nails:
				_draw_looped(_config.fruit_config.nail_sheet, _nail_place(thing.mark.id, k), _config.fruit_nail_size, thing.age - k * 0.05, row)
		Duel.POOL:
			var wide: float = _config.fruit_pool_share * _stage.boss_figure().side * 0.5 * pow(0.8, absf(_lane(thing.mark.id)))
			var boils: float = 1.0 + 0.16 * sin(clampf(thing.boils / _config.fruit_boil_seconds, 0.0, 1.0) * PI)
			_draw_looped(_config.fruit_pool_sheet, _pool_place(), grown * wide * boils, _clock * (3.0 if thing.boils > 0.0 else 1.0), row)
		Duel.SEED:
			# Sta per aprirsi: si gonfia.
			var swell: float = 1.0 - clampf(thing.boils / _config.fruit_swell_seconds, 0.0, 1.0) if thing.boils > 0.0 else 0.0
			_draw_looped(_config.fruit_config.seed_sheet, _seed_place(thing.mark.id), grown * _config.fruit_seed_size * (1.0 + 0.7 * swell), thing.age, row, STUCK_NEARER)
		Duel.THORNS:
			if _spins(thing):
				for k: int in _config.fruit_thorns:
					var angle: float = _clock * _config.fruit_spin + k * TAU / _config.fruit_thorns
					_draw_shot(thing.mark, _thorn_place(thing, k), Vector3(-sin(angle), 0.0, cos(angle)), grown * _config.fruit_thorn_size)
		Duel.GUARD_TAMER when _stage.figure_of(DuelStage.TAMER).shown > 0.5:
			# Da vicino a un mostro il domatore sfuma: anche lui, o coprirebbe tutto lo schermo.
			_draw_shot(thing.mark, _guard_place(thing.mark.id), _config.line(), grown * _config.fruit_guard_size)


# Il colpo del mostro, piccolo, girato verso dove va. size: quanto è lungo in tutto.
func _draw_shot(mark: DuelFruits.Mark, at: Vector3, toward: Vector3, size: float) -> void:
	var sheet: VfxSheet = mark.shot.sheet
	if mark.shot.spreads:
		# Un'onda: un anello che pulsa, non un disegno con una punta.
		_draw(sheet, at, Vector2.RIGHT, size * (0.32 + 0.04 * sin(_clock * 14.0)) / (sheet.radius * (RING_FRAME + 1)), RING_FRAME, _row(mark))
		return
	var seen: Vector2 = Vector2(toward.dot(_view.x), toward.dot(_view.y))
	var grow: float = size * sheet.pixels_per_unit / maxf(sheet.frame_size.x, sheet.frame_size.y)
	var frame: float = _clock * sheet.fps
	if mark.shot.wake > 0:
		# È uno di una fila: in piedi, fermo nel momento in cui è tutto fuori.
		seen = Vector2.RIGHT
		frame = sheet.frame_count * 0.35
	_draw(sheet, at, seen.normalized() if seen.length_squared() > 0.000001 else Vector2.RIGHT, grow, frame, _row(mark))


# Un foglio che spunta una volta e poi si ripete. size: il raggio, in unità.
func _draw_looped(sheet: VfxSheet, at: Vector3, size: float, age: float, row: int, nearer: float = 0.0) -> void:
	if age < 0.0:
		return
	var frame: float = floorf(age * sheet.fps)
	if frame >= sheet.intro_frames and sheet.loop_frames > 0:
		frame = sheet.intro_frames + fposmod(frame - sheet.intro_frames, sheet.loop_frames)
	_draw(sheet, at, Vector2.RIGHT, size / sheet.radius, frame, row, nearer)


# nearer: conta come se fosse di tanto più vicino alla camera, così il corpo del boss non lo copre.
func _draw(sheet: VfxSheet, at: Vector3, seen: Vector2, grow: float, frame: float, row: int, nearer: float = 0.0) -> void:
	var view: View = _views[sheet]
	var b: int = view.count * STRIDE
	if b >= view.buffer.size() or grow <= 0.0:
		return
	view.count += 1
	var x: Vector3 = _view.x * seen.x + _view.y * seen.y
	var y: Vector3 = _view.y * seen.x - _view.x * seen.y
	# Verso sinistra si specchia, invece di finire a testa in giù.
	if seen.x < 0.0:
		y = -y
	var unit: float = grow / sheet.pixels_per_unit
	var center: Vector3 = at + x * (sheet.frame_size.x * 0.5 - sheet.origin.x) * unit + y * (sheet.origin.y - sheet.frame_size.y * 0.5) * unit
	x *= sheet.frame_size.x * unit
	y *= sheet.frame_size.y * unit
	var rows: Array[Vector4] = [Vector4(x.x, y.x, _view.z.x, center.x), Vector4(x.y, y.y, _view.z.y, center.y), Vector4(x.z, y.z, _view.z.z, center.z)]
	for r: int in 3:
		for c: int in 4:
			view.buffer[b + r * 4 + c] = rows[r][c]
	view.buffer[b + 12] = fposmod(floorf(frame), sheet.frame_count)
	view.buffer[b + 13] = row
	view.buffer[b + 14] = 1.0
	view.buffer[b + 15] = nearer


func _add_view(sheet: VfxSheet) -> void:
	var view: View = View.new()
	view.buffer.resize(ROOM * STRIDE)
	view.multimesh = MultiMesh.new()
	view.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	view.multimesh.use_custom_data = true
	view.multimesh.mesh = QuadMesh.new()
	view.multimesh.instance_count = ROOM
	view.multimesh.visible_instance_count = 0
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = view.multimesh
	# Nel duello la camera è bassa: anche i fogli dell'orda stesi a terra si vedono in piedi.
	var paint: ShaderMaterial = sheet.material(_config.fruit_config.ramps, _config.fruit_config.brightness)
	paint.shader = UPRIGHT
	paint.render_priority = 1
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Il campo del duello è piccolo: non serve chiedersi se si vedono.
	node.custom_aabb = AABB(Vector3.ONE * -40.0, Vector3.ONE * 80.0)
	add_child(node)
	_views[sheet] = view
