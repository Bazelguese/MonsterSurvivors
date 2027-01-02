class_name FruitShots
extends Node3D
## I colpi dell'attacco base cambiati dai frutti, quando si staccano dal mostro e volano: un gruppo
## creato all'avvio e riusato, disegnato con un MultiMesh per foglio. Ognuno segue la sua strada
## (ShotRoad) e ogni tanto chiede all'orda, a segnali, chi sta toccando.
## I colpi li chiede la Squadra con volley_fired; chi hanno preso lo dice l'orda con fruit_struck.

## Il colpo è in at: chi tocca? hollow = il buco di un'onda (0 = pieno).
signal shot_moved(at: Vector2, radius: float, hollow: float, attack: AttackInfo)
## Dai nemici in from partono fulmini, su count vicini l'uno che attack non ha ancora preso.
signal bolts_wanted(from: PackedVector2Array, count: int, attack: AttackInfo)
## Le mosse di monster sono pronte seconds prima.
signal recharge_wanted(monster: int, seconds: float)
## Un muretto da alzare; oltre most dello stesso mostro sparisce il più vecchio.
signal wall_wanted(info: BarrierInfo, most: int)

## Numeri per colpo nel buffer del MultiMesh: 12 di posizione e forma, 4 di dato extra.
const STRIDE: int = 16
## Un mostro che in un fotogramma si sposta più di così non ha camminato: se n'è andato. Il secondo è
## in unità al secondo: con pochi fotogrammi una corsa fa passi più lunghi.
const OWNER_JUMP: float = 3.0
const OWNER_FASTEST: float = 150.0
## Quanto è largo il bordo di un'onda, in parti del raggio del suo colpo.
const WAVE_BAND: float = 0.6
## Quanto è largo il raggio dentro il suo disegno, in unità.
const RIBBON_DRAWN: float = 0.8
## Chi salta non torna su chi ha appena preso.
const JUMP_CLEARANCE: float = 0.7
## Quante sagome di fantasmi insieme, quanto si vedono, quanto si piegano colpendo, e quanto prima
## di colpire compaiono (secondi).
const GHOSTS: int = 10
const GHOST_TINT: Color = Color(0.82, 0.93, 1.0, 0.6)
const GHOST_SHADER: Shader = preload("res://shaders/ghost_sprite.gdshader")
const GHOST_LEAN: float = 0.21
const GHOST_COMES: float = 0.35

@export var config: FruitConfig
@export var camera_config: CameraConfig
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData
## A chi saltare (le scintille del lemure).
@export var horde: Horde
## La forma della mappa: rocce e bordo fermano i colpi, l'acqua no (vuoto = non li ferma niente).
@export var map_shape: MapShape


## Un attacco da far volare: com'è, di chi, da dove e verso dove.
class Volley:
	var recipe: FruitRecipe
	var shot: BaseShotData
	var attack: AttackInfo
	var from: Vector2 = Vector2.ZERO
	## Radianti sul terreno.
	var heading: float = 0.0
	## Quanto è lontano chi si è mirato.
	var distance: float = 0.0
	## Il numero del mostro.
	var owner: int = -1
	## Le sue statistiche: Portata e Area.
	var reach: float = 1.0
	var area: float = 1.0
	## Quanto dell'Area viene dalla riserva del mostro (il calore).
	var heat: float = 1.0
	## Quanto è più forte e più largo solo il colpo vero (la carica della talpa).
	var boost: float = 1.0
	var wider: float = 1.0
	## Raggio: danno al secondo, e quello in più del prossimo scatto. whole = il danno di un colpo
	## intero (acini e chiodi).
	var per_second: float = 0.0
	var burst: float = 0.0
	## Dove cade, chi viene dal cielo (INF = parte dal mostro).
	var drop_at: Vector2 = Vector2.INF
	var whole: float = 0.0
	## Sono gli acini di un altro attacco.
	var is_pip: bool = false
	## Non è l'attacco del mostro: è di un fantasma, o di un compagno chiamato. Non carica niente.
	var is_copy: bool = false
	## Come stanno i colpi (vuoto = si decide alla partenza).
	var copies: Array[FruitRecipe.Copy] = []
	## Un raggio dura: ogni volta che può dividersi scoppi e fulmini si contano da capo.
	func rest() -> void:
		blasts = 0
		blasted = null
		bolted = 0
		struck_by_bolts = null

	## Quanti scoppi e quanti fulmini sono già partiti (con chi hanno preso), e quanti secondi di
	## ricarica ha già dato.
	var blasts: int = 0
	var blasted: AttackInfo.Trace
	var bolted: int = 0
	var struck_by_bolts: AttackInfo.Trace
	var given: float = 0.0
	## Il mostro è uscito dal campo: i colpi già partiti arrivano, ma non fanno niente per chi prende il suo posto.
	var is_orphan: bool = false
	## Chi sparisce: i nemici che le copie hanno già scelto.
	var taken: PackedVector2Array = PackedVector2Array()

	func whole_damage() -> float:
		return whole if whole > 0.0 else attack.damage

	## Quello che un suo colpo si ricorda di chi tocca, andando verso heading.
	func mark(hit: AttackInfo, toward: float) -> AttackInfo.Trace:
		var trace: AttackInfo.Trace = AttackInfo.Trace.new()
		trace.volley = self
		trace.heading = toward
		trace.outward = shot.spreads or shot.keeps_trail
		trace.shove = recipe.shove
		trace.shove_share = recipe.shove_share
		trace.spills = recipe.spills
		trace.spill_share = recipe.spill_share
		trace.seeds = recipe.seeds > 0 and not is_orphan
		trace.bite_share = recipe.bite_share
		trace.leech_share = recipe.leech_share
		trace.leech_most = recipe.leech_most
		trace.bites_left = 0 if is_orphan else recipe.mouths
		hit.trace = trace
		return trace

	## Lo stesso attacco per una cosa che ne nasce, con un colpo suo.
	func bare() -> Volley:
		var made: Volley = Volley.new()
		made.recipe = recipe
		made.shot = shot
		made.attack = attack.with_damage(whole_damage())
		made.from = from
		made.heading = heading
		made.owner = owner
		made.reach = reach
		made.area = area
		made.heat = heat
		made.drop_at = drop_at
		return made


## Un colpo in volo.
class Shot:
	var attack: AttackInfo
	var volley: Volley
	var road: ShotRoad
	## Strada fatta; sotto zero aspetta ancora di partire.
	var travelled: float = 0.0
	var length: float = 0.0
	var speed: float = 0.0
	var radius: float = 0.0
	## Appena partito: quanto era largo e quanto faceva, prima di crescere toccando (eaten nemici).
	var first_radius: float = 0.0
	var first_damage: float = 0.0
	var eaten: int = 0
	## Quanti ne attraversa ancora chi si ferma sul primo.
	var pierces_left: int = 0
	## Il pezzo di strada per cui FruitSteer ha già deciso, e quanti rimbalzi gli restano.
	var leg: int = -1
	var bounces_left: int = 0
	## Dove ha guardato l'ultima volta chi colpire (chi insegue); -1 = mai.
	var looked: float = -1.0
	## Dove ha chiesto l'ultima volta, e quanto era larga l'onda.
	var asked: float = 0.0
	var asked_swell: float = 0.0
	var lap: int = 0
	var at: Vector2 = Vector2.ZERO
	var direction: Vector2 = Vector2.RIGHT
	var swell: float = 0.0
	## Il terreno sotto, e quanto sale per unità di strada.
	var floor_y: float = 0.0
	var climb: float = 0.0
	## Chi lascia una fila (BaseShotData.wake): dove ha chiesto le ultime volte, ogni quanta strada, e
	## quanta ne serve ancora, finito il viaggio, perché la fila ricada.
	var steps: PackedVector3Array = PackedVector3Array()
	var step: float = 0.0
	var tail: float = 0.0
	## Dov'era il mostro all'ultima domanda, e se l'onda cresce (1), si chiude (-1) o gira (0).
	var asked_home: Vector2 = Vector2.ZERO
	var opening: float = 0.0
	## Dov'è il mostro, o dov'era quando se n'è andato.
	var home: Vector2 = Vector2.ZERO
	var owner_gone: bool = false
	var is_copy: bool = false
	## Cambia ogni volta che il posto nel gruppo passa a un altro colpo.
	var serial: int = 0
	var is_over: bool = false
	var row: int = 0
	## Che copia è (0 = il colpo vero).
	var number: int = 0
	## Chi salta (BaseShotData.jumps): quanti salti gli restano, i nemici da cui è passato, le strade
	## che deve ancora fare, e se sta tornando.
	var jumps_left: int = 0
	var stops: PackedVector2Array = PackedVector2Array()
	var plan: Array[ShotRoad.Step] = []
	var homeward: bool = false


## Il picciolo fra due colpi (Ciliegemelle): taglia chi ci passa in mezzo.
class Stem:
	var volley: Volley
	var attack: AttackInfo
	var row: int = 0
	## I due colpi, e che posto avevano nel gruppo quando è nato; sul posto (null) sta fermo.
	var one: Shot
	var other: Shot
	var serials: Vector2i = Vector2i.ZERO
	var asked: float = -1.0
	var lap: int = 0
	var a: Vector2 = Vector2.ZERO
	var b: Vector2 = Vector2.ZERO
	var left: float = 0.0

	func holds() -> bool:
		return one != null and one.serial == serials.x and other.serial == serials.y


## Un foglio e i suoi disegni di questo fotogramma.
class View:
	var sheet: VfxSheet
	var multimesh: MultiMesh
	var buffer: PackedFloat32Array = PackedFloat32Array()
	var count: int = 0


var _nails: FruitNails = FruitNails.new(self)
var _beams: FruitBeams = FruitBeams.new(self)
var _steer: FruitSteer = FruitSteer.new(self)
var _touch: FruitTouch = FruitTouch.new(self)
var _sky: FruitSky = FruitSky.new(self)
var _shots: Array[Shot] = []
var _stems: Array[Stem] = []
var _serial: int = 0
var _active: int = 0
var _positions: PackedVector2Array = PackedVector2Array()
var _sim_speed: float = 1.0
var _anim_time: float = 0.0
var _views: Dictionary[VfxSheet, View] = {}
var _ghosts: Array[Sprite3D] = []
var _right: Vector3 = Vector3.RIGHT
var _up: Vector3 = Vector3.UP
var _view_tilt: float = 0.0
var _view_turn: float = 0.0


func _ready() -> void:
	_shots.resize(config.pool_size)
	for i: int in config.pool_size:
		_shots[i] = Shot.new()
	_view_tilt = camera_config.tilt_degrees
	_set_view()
	for sheet: VfxSheet in config.sheets:
		_add_view(sheet, config.drawn_max)
	_sky.open()
	for n: int in GHOSTS:
		var ghost: Sprite3D = new_ghost()
		add_child(ghost)
		_ghosts.append(ghost)


# I colpi e i loro attacchi si tengono a vicenda: chi è ancora in aria va staccato.
func _exit_tree() -> void:
	clear()


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	_anim_time += sim_delta
	if sim_delta > 0.0:
		_steer.watch(sim_delta, _shots, _active)
		var i: int = 0
		while i < _active:
			var one: Shot = _shots[i]
			_move(one, sim_delta)
			if one.is_over:
				_plant(one)
				_release(i)  # al posto i arriva un altro colpo: non si avanza
			else:
				i += 1
		_advance_stems(sim_delta)
		_nails.advance(sim_delta)
		_beams.advance(sim_delta)
		_touch.advance(sim_delta)
	_draw_all()


func active_count() -> int:
	return _active


func nails() -> FruitNails:
	return _nails


func beams() -> FruitBeams:
	return _beams


func touch() -> FruitTouch:
	return _touch


func sky() -> FruitSky:
	return _sky


func stems() -> Array[Stem]:
	return _stems


## Da dove partono i colpi del mostro, e dove tornano: da lui, o dal domatore per chi lo difende;
## otherwise se non si sa (un fantasma).
func home_of(monster: int, shot: BaseShotData, otherwise: Vector2) -> Vector2:
	if monster < 0 or monster >= _positions.size():
		return otherwise
	return tamer() if shot.from_tamer else _positions[monster]


func tamer() -> Vector2:
	return _steer.tamer


## Toglie tutto quello che c'è in campo (prove).
func clear() -> void:
	_nails.clear()
	_beams.clear()
	_touch.clear()
	_stems.clear()
	while _active > 0:
		_release(_active - 1)


## Da collegare al segnale fruits_left della Squadra: chi non c'è più porta via i colpi che aspettano
## attorno al domatore. Quelli già partiti finiscono la loro strada.
func on_fruits_left(monster: int) -> void:
	for k: int in range(_active - 1, -1, -1):
		if _shots[k].attack.source != monster:
			continue
		_shots[k].volley.is_orphan = true
		_shots[k].attack.trace.seeds = false
		_shots[k].attack.trace.bites_left = 0
		if _shots[k].road.piece().kind == ShotRoad.Leg.GUARD:
			_release(k)


# --- Come si muovono -----------------------------------------------------------

func _move(one: Shot, sim_delta: float) -> void:
	var before: float = one.travelled
	one.travelled += one.speed * sim_delta
	if one.travelled < 0.0:
		return
	if before < 0.0:
		one.asked = 0.0
	if not one.owner_gone and one.volley.owner >= 0 and one.volley.owner < _positions.size():
		var now: Vector2 = home_of(one.volley.owner, one.volley.shot, one.home)
		if now.is_finite() and now.distance_to(one.home) <= maxf(OWNER_JUMP, OWNER_FASTEST * sim_delta):
			one.home = now
		else:
			one.owner_gone = true
	# Una domanda ogni passo, non a ogni fotogramma: in mezzo il disegno va avanti da sé.
	while not one.is_over and one.asked < one.length and (one.travelled >= one.asked + one.step or one.travelled >= one.length):
		var from: float = one.asked
		one.asked = minf(one.asked + one.step, one.length)
		if _steer.steer(one, from):
			_ask(one)
		else:
			_stop(one)
	if one.travelled >= one.length + one.tail and not _goes_on(one):
		one.is_over = true


# Il viaggio finisce qui; una fila prima ricade.
func _stop(one: Shot) -> void:
	if one.tail > 0.0:
		one.length = one.asked
	else:
		one.is_over = true


# Porta il colpo dove ha fatto one.asked di strada e chiede all'orda chi tocca.
func _ask(one: Shot) -> void:
	var road: ShotRoad = one.road
	road.go(one.asked, one.home)
	var trace: AttackInfo.Trace = one.attack.trace
	if road.now_lap != one.lap:
		one.lap = road.now_lap
		trace.touched.clear()
	var next: Vector2 = road.now_at
	var swell: float = road.now_swell
	var drills: bool = one.volley.recipe.drills
	trace.single = one.bounces_left > 0 or (not one.volley.shot.pierces and not (drills and one.volley.shot.jumps == 0) and road.now_leg != ShotRoad.Leg.HOME)
	if road.now_leg == ShotRoad.Leg.HIDE or road.now_leg == ShotRoad.Leg.FALL:
		one.steps.clear()
		return
	if map_shape != null and not drills and swell <= 0.0 and road.now_leg in [ShotRoad.Leg.OUT, ShotRoad.Leg.SEEK, ShotRoad.Leg.BOUNCE]:
		var end: Vector2 = map_shape.shot_end(one.at, next)
		if not end.is_equal_approx(next):
			if _steer.bounce_back(one, end):
				return
			one.at = end
			if not _turn(one):
				_stop(one)
			return
	if next.distance_squared_to(one.at) > 0.000001:
		one.direction = (next - one.at).normalized()
		if trace.shove > 0.0:
			trace.heading = one.direction.angle()
	one.at = next
	feel_ground(one)
	if one.tail > 0.0:
		one.steps.append(Vector3(next.x, one.floor_y, next.y))
		if one.steps.size() > one.tail / one.step + 1.5:
			one.steps.remove_at(0)
	one.asked_home = one.home
	one.swell = swell
	if road.now_leg == ShotRoad.Leg.GUARD:
		one.opening = 0.0
		return
	if swell > 0.0 or one.asked_swell > 0.0:
		# Un'onda prende chi sta fra dov'era il suo bordo e dov'è adesso.
		one.opening = 1.0 if road.now_leg == ShotRoad.Leg.OUT else -1.0
		var inner: float = minf(swell, one.asked_swell) - one.radius * WAVE_BAND
		var outer: float = maxf(swell, one.asked_swell)
		one.asked_swell = swell
		shot_moved.emit(next, outer, maxf(inner, 0.0), one.attack)
	else:
		one.opening = 0.0
		shot_moved.emit(next, one.radius, 0.0, one.attack)


# La pendenza si guarda a ogni domanda: chiederla per ogni colpo a ogni fotogramma costa.
func feel_ground(one: Shot) -> void:
	if terrain == null or one.volley.shot.sheet.flat:
		return
	one.floor_y = terrain.height_at(one.at)
	one.climb = (terrain.height_at(one.at + one.direction * 0.5) - one.floor_y) * 2.0


# Torna indietro da dov'è, se sa farlo.
func _turn(one: Shot) -> bool:
	if one.volley.shot.jumps > 0:
		return _go_home(one)
	if not one.road.turn_back(one.asked):
		return false
	one.length = one.road.length()
	one.travelled = minf(one.travelled, one.asked)
	# Chi l'ha fermato l'ha già preso: tornando non lo riprende.
	one.road.go(one.asked + 0.001, one.home)
	one.lap = one.road.now_lap
	return true


# --- Chi salta ------------------------------------------------------------------
# Le sue strade si fanno una alla volta: avanti fino al primo nemico (o in giro, e il primo è chi
# tocca), un salto dopo l'altro, e con Boomerancia indietro ripassando da tutti.

# Comincia dalla prossima strada che ha mangiato.
func set_out(one: Shot, heading: float, phase: float = 0.0) -> void:
	var steps: Array[ShotRoad.Step] = []
	if not one.plan.is_empty() and one.plan[0].kind != FruitData.Road.BACK:
		steps.append(one.plan.pop_front())
	one.jumps_left = one.volley.shot.jumps + one.volley.recipe.pierces
	one.stops.clear()
	one.homeward = false
	_take_road(one, ShotRoad.make(steps, one.at, heading, one.volley.shot, phase, one.volley.reach))


func _take_road(one: Shot, road: ShotRoad) -> void:
	one.road = road
	one.length = road.length()
	one.travelled = 0.0
	one.asked = 0.0
	one.lap = 0
	one.leg = -1
	one.bounces_left = 0


# Ha preso qualcuno in place: salta al prossimo. Falso = non può più.
func _jump(one: Shot, place: Vector2) -> bool:
	one.stops.append(place)
	if one.jumps_left <= 0:
		return false
	var far: float = one.volley.shot.jump_range * one.volley.reach
	var next: Vector2 = next_foe(place, one.direction.angle(), far, one.number)
	if not next.is_finite():
		return false
	one.jumps_left -= 1
	var trace: AttackInfo.Trace = one.attack.trace
	var last: int = trace.touched.keys()[-1]
	trace.touched = {last: true}
	trace.split = false
	_take_road(one, ShotRoad.straight(one.at, (next - one.at).angle(), far + JUMP_CLEARANCE))
	return true


## Il nemico su cui saltare da place, arrivandoci verso heading. Le copie guardano prima di lato, una
## di qua e una di là: così non vanno tutte dallo stesso.
func next_foe(place: Vector2, heading: float, far: float, number: int) -> Vector2:
	if horde == null:
		return Vector2.INF
	if number > 0:
		var aside: Vector2 = place + Vector2.from_angle(heading + PI * (0.35 if number % 2 == 1 else -0.35)) * far * 0.5
		var other: Vector2 = horde.nearest_enemy_position(aside, far * 0.5)
		if other.is_finite() and other.distance_to(place) > JUMP_CLEARANCE:
			return other
	return horde.nearest_enemy_position(place, far, JUMP_CLEARANCE)


## Il prossimo nemico da at, andando verso toward, saltando quelli da cui si è già passati (seen);
## INF = non ce n'è un altro.
func fresh_foe(at: Vector2, toward: float, far: float, number: int, seen: PackedVector2Array) -> Vector2:
	var next: Vector2 = next_foe(at, toward, far, number)
	if next.is_finite() and not is_near(next, seen):
		return next
	if horde == null:
		return Vector2.INF
	# Il più vicino c'è già: si cerca davanti e ai due lati, e si tiene il migliore.
	var best: Vector2 = Vector2.INF
	for turn: float in [0.0, 0.5, -0.5]:
		next = horde.nearest_enemy_position(at + Vector2.from_angle(toward + PI * turn) * (far * 0.5 + JUMP_CLEARANCE), far * 0.5)
		if next.is_finite() and not is_near(next, seen) and next.distance_to(at) < best.distance_to(at):
			best = next
	return best


static func is_near(place: Vector2, seen: PackedVector2Array) -> bool:
	for point: Vector2 in seen:
		if point.distance_to(place) <= JUMP_CLEARANCE:
			return true
	return false


# Con Boomerancia ripassa da tutti quelli che ha preso, l'ultimo per primo, e torna dal mostro.
func _go_home(one: Shot) -> bool:
	if one.homeward or one.plan.is_empty() or one.plan[0].kind != FruitData.Road.BACK:
		return false
	one.plan.pop_front()
	one.homeward = true
	one.stops.reverse()
	_take_road(one, ShotRoad.back_through(one.at, one.stops, one.home))
	var touched: Dictionary[int, bool] = one.attack.trace.touched
	if not touched.is_empty():
		one.attack.trace.touched = {touched.keys()[-1]: true}
	return true


# Finita una strada: c'è altro da fare?
func _goes_on(one: Shot) -> bool:
	if one.volley.shot.jumps <= 0:
		return false
	var ringed: bool = one.road.now_leg >= ShotRoad.Leg.RING or one.road.piece().appears
	if not ringed and _go_home(one):
		return true
	if one.plan.is_empty():
		return false
	one.attack.trace.touched.clear()
	one.attack.trace.split = one.homeward and one.attack.trace.split
	set_out(one, one.direction.angle() if ringed else one.volley.heading)
	return true


## Da collegare al segnale volley_fired della Squadra.
func on_volley_fired(volley: Volley) -> void:
	if volley.copies.is_empty():
		volley.copies = volley.recipe.arrange(config.stem_lane, config.wave_most)
	var sent: Array[Shot] = []
	if volley.recipe.touch_growth > 0.0 and volley.whole <= 0.0:
		volley.whole = volley.attack.damage  # il colpo cresce, i suoi acini no
	for k: int in volley.copies.size():
		sent.append(_launch(volley, k))
	for k: int in sent.size():
		var tied_to: int = volley.copies[k].tied_to
		if tied_to > k and sent[k] != null and sent[tied_to] != null:
			_tie(volley, sent[k], sent[tied_to])


## Di quanto sta di lato una copia, sul terreno.
static func sideways(volley: Volley, copy: FruitRecipe.Copy) -> Vector2:
	return Vector2.from_angle(volley.heading + copy.turn).orthogonal() * (copy.side + copy.aside) * volley.shot.copy_gap * volley.recipe.size


## Da dove nasce un'onda, contato dal mostro: chi sta in un ventaglio, o uno per lato, si sposta da
## quella parte.
static func wave_start(volley: Volley, copy: FruitRecipe.Copy, with: FruitConfig) -> Vector2:
	var start: Vector2 = Vector2.from_angle(volley.heading).orthogonal() * copy.aside * with.wave_aside
	if copy.leans:
		start += Vector2.from_angle(volley.heading + copy.turn + copy.fanned * (with.wave_fan - 1.0)) * with.wave_aside
	return start


# Il colpo numero k: il primo è quello del mostro, gli altri sono copie. Null se non c'è posto.
func _launch(volley: Volley, k: int) -> Shot:
	var recipe: FruitRecipe = volley.recipe
	var shot: BaseShotData = volley.shot
	var copy: FruitRecipe.Copy = volley.copies[k]
	var from: Vector2 = volley.from
	var stretch: float = recipe.long * volley.area
	var wait: float = 0.0
	var phase: float = TAU * k / volley.copies.size()
	if shot.spreads:
		wait = config.wave_gap_seconds * copy.order
		stretch *= pow(config.wave_growth, copy.order)
	else:
		from += sideways(volley, copy)
	if recipe.sky:
		from = _sky.spot_of(volley, k)
	var road: ShotRoad = ShotRoad.make(recipe.roads, from, volley.heading + copy.turn, shot, phase - copy.turn, volley.reach, stretch)
	if shot.spreads:
		road.beside = wave_start(volley, copy, config)
	var high: float = maxf(shot.speed * recipe.pace, 0.001) * config.drop_seconds
	if recipe.sky:
		road.fall_first(high, from, recipe.roads.is_empty() and not shot.spreads)
	var hit: AttackInfo = nth(volley.attack, 1, 1.0) if volley.is_copy else nth(volley.attack, k, config.copy_elite_share)
	if k == 0 and volley.boost != 1.0:
		var counts: bool = hit.counts_struck
		hit = hit.with_damage(hit.damage * volley.boost)
		hit.counts_struck = counts
	var one: Shot = _send(volley, hit, road, from, k > 0 or volley.is_copy, k)
	if one != null:
		one.travelled = -wait * one.speed
		if k == 0:
			one.radius *= volley.wider
			one.first_radius = one.radius
		if recipe.sky:
			# Da qui in poi il suo centro è dove cade, non il mostro.
			one.owner_gone = true
			one.home = from
			if shot.jumps > 0:
				_take_road(one, ShotRoad.falling(from, volley.heading + copy.turn, high))
		elif shot.jumps > 0:
			set_out(one, volley.heading + copy.turn, phase - copy.turn)
	return one


# --- Il picciolo -------------------------------------------------------------------

func _tie(volley: Volley, one: Shot, other: Shot) -> void:
	var stem: Stem = _new_stem(volley.bare(), one.row)
	stem.one = one
	stem.other = other
	stem.serials = Vector2i(one.serial, other.serial)


func _new_stem(volley: Volley, row: int) -> Stem:
	var stem: Stem = Stem.new()
	stem.volley = volley
	stem.row = row
	stem.attack = nth(volley.attack, 1, config.copy_elite_share)
	stem.attack.damage *= volley.recipe.tie_share
	stem.attack.trace = AttackInfo.Trace.new()
	stem.attack.trace.runs = false
	_stems.append(stem)
	return stem


## Da collegare al segnale stem_wanted della Squadra: due colpi sul posto legati, da a a b.
func on_stem_wanted(volley: Volley, a: Vector2, b: Vector2) -> void:
	var stem: Stem = _new_stem(volley, row_of(volley, 0))
	stem.a = a
	stem.b = b
	stem.left = config.stem_seconds
	cut(a, b, stem.attack)


## Il picciolo non segue più i suoi due colpi: resta un attimo teso fra a e b.
func pin_stem(stem: Stem, a: Vector2, b: Vector2) -> void:
	stem.one = null
	stem.a = a
	stem.b = b
	stem.left = config.stem_seconds
	cut(a, b, stem.attack)


## Taglia tutto quello che sta fra a e b.
func cut(a: Vector2, b: Vector2, attack: AttackInfo) -> void:
	var count: int = clampi(ceili(a.distance_to(b) / (config.stem_width * 2.0)), 1, 16)
	for k: int in range(1, count):
		shot_moved.emit(a.lerp(b, float(k) / count), config.stem_width, 0.0, attack)


func _advance_stems(sim_delta: float) -> void:
	var k: int = 0
	while k < _stems.size():
		var stem: Stem = _stems[k]
		if stem.one == null:
			stem.left -= sim_delta
		if (stem.one == null and stem.left <= 0.0) or (stem.one != null and not stem.holds()):
			_stems.remove_at(k)
			continue
		k += 1
		if stem.one == null:
			continue
		stem.a = stem.one.at
		stem.b = stem.other.at
		if not _is_drawn(stem) or stem.one.asked == stem.asked:
			continue
		stem.asked = stem.one.asked
		if stem.one.lap != stem.lap:
			stem.lap = stem.one.lap
			stem.attack.trace.touched.clear()
		cut(stem.a, stem.b, stem.attack)


# Due colpi che le loro strade hanno portato lontano, o che non si vedono, non li lega più niente.
func _is_drawn(stem: Stem) -> bool:
	for one: Shot in [stem.one, stem.other]:
		if one.travelled < 0.0 or one.road.now_leg in [ShotRoad.Leg.HIDE, ShotRoad.Leg.GUARD, ShotRoad.Leg.FALL]:
			return false
	return stem.a.distance_to(stem.b) <= config.stem_longest


func _draw_stems() -> void:
	for stem: Stem in _stems:
		if stem.one == null or _is_drawn(stem):
			draw_ribbon(config.stem_sheet, PackedVector2Array([stem.a, stem.b]), config.stem_width * 2.0, stem.row, true)


# Mette in volo un colpo su road; null se il gruppo è pieno e questo è una copia.
func _send(volley: Volley, attack: AttackInfo, road: ShotRoad, from: Vector2, is_copy: bool, k: int) -> Shot:
	var one: Shot = _take(is_copy)
	if one == null:
		return null
	one.attack = attack
	volley.mark(attack, volley.heading).flight = one
	one.volley = volley
	one.road = road
	one.length = road.length()
	one.speed = maxf(volley.shot.speed * volley.recipe.pace, 0.001)
	one.radius = volley.shot.radius * volley.recipe.size * volley.area
	one.first_radius = one.radius
	one.first_damage = attack.damage
	one.eaten = 0
	one.pierces_left = volley.recipe.pierces
	one.step = (config.smallest_step if volley.shot.spreads else maxf(one.radius, config.smallest_step)) * (config.crowd_step if _active > config.crowd else 1.0)
	# Quella di un acino è più corta: sono piccoli e tanti.
	one.tail = one.step * ceilf(volley.shot.wake * (0.5 if volley.is_pip else 1.0))
	one.steps.clear()
	one.travelled = 0.0
	one.asked = 0.0
	one.asked_swell = 0.0
	one.swell = 0.0
	one.opening = 0.0
	one.lap = 0
	one.leg = -1
	one.bounces_left = 0
	one.at = from
	one.home = home_of(volley.owner, volley.shot, volley.from)
	one.asked_home = one.home
	one.owner_gone = false
	one.direction = Vector2.from_angle(volley.heading)
	one.is_over = false
	_serial += 1
	one.serial = _serial
	one.floor_y = 0.0
	one.climb = 0.0
	feel_ground(one)
	one.row = row_of(volley, k)
	one.stops.clear()
	one.number = k if is_copy else 0
	one.plan.clear()
	if volley.shot.jumps > 0:
		for step: ShotRoad.Step in volley.recipe.roads:
			# Un giro maturo è un giro solo più lungo; gli altri, un pezzo alla volta, si rifanno.
			var again: bool = step.kind in [FruitData.Road.BACK, FruitData.Road.HIDE, FruitData.Road.GUARD]
			for n: int in step.rounds if again else 1:
				one.plan.append(step.once() if again else step)
	return one


## Il colpo ha toccato qualcuno in place e si divide in count: tante piccole copie con tutto quello che
## ha lui, tranne quello che le fa (maker), a ventaglio; un'onda ne fa altre attorno al punto toccato.
## touched: chi non riprendono subito; around = tutto attorno invece che a ventaglio.
func split(volley: Volley, maker: FruitRecipe.Maker, count: int, touched: Dictionary[int, bool], place: Vector2, heading: float, around: bool = false) -> void:
	var recipe: FruitRecipe = volley.recipe
	var pips: Volley = Volley.new()
	pips.recipe = recipe.for_pip(maker)
	pips.shot = volley.shot
	pips.is_pip = true
	pips.owner = volley.owner
	pips.heading = heading
	pips.from = place
	pips.reach = volley.reach * config.pip_reach
	pips.area = volley.area
	pips.heat = volley.heat
	pips.attack = volley.attack
	pips.is_orphan = volley.is_orphan
	# Quelli di un raggio fanno quanto ha fatto lui da quando si è diviso l'ultima volta.
	pips.whole = volley.per_second * config.beam_split_seconds if volley.per_second > 0.0 else volley.whole_damage()
	for n: int in count:
		var hit: AttackInfo = nth(volley.attack, 1, config.copy_elite_share)
		hit.damage = pips.whole
		var turn: float = TAU * n / count
		var angle: float = heading + (deg_to_rad(config.pip_fan) * (float(n) / (count - 1) - 0.5) if count > 1 else 0.0)
		if volley.shot.keeps_trail or around:
			angle = heading + turn  # da un rovo a terra germogliano tutto attorno
		var from: Vector2 = place
		if volley.shot.spreads:
			from += Vector2.from_angle(heading + turn) * config.pip_spread
		var road: ShotRoad = ShotRoad.make(pips.recipe.roads, from, angle, volley.shot, turn, pips.reach, pips.recipe.long * volley.area)
		if volley.shot.spreads:
			road.fixed_at = from
		var pip: Shot = _send(pips, hit, road, from, true, n)
		if pip == null:
			return
		pip.direction = Vector2.from_angle(angle)
		pip.attack.trace.touched = touched.duplicate()
		if volley.shot.jumps > 0:
			pip.number = 0  # cercano solo il più vicino: sono tanti
			set_out(pip, angle, turn)


# Il colpo è finito: se lascia chiodi o un muretto, restano lì.
func _plant(one: Shot) -> void:
	if one.swell > 0.0:
		_touch.leave_around(one.volley, one.at, one.swell, one.row)
	else:
		_touch.leave(one.volley, one.at, one.direction.angle(), one.row)


## Il colpo numero k di un attacco: il primo è quello vero; gli altri sono copie, che non
## caricano le meccaniche del mostro.
static func nth(attack: AttackInfo, k: int, elite_share: float) -> AttackInfo:
	if k == 0:
		return attack
	return attack.as_copy(attack.damage, elite_share)


## La riga di colori: dello stato che lascia, o del mostro.
func row_of(volley: Volley, k: int) -> int:
	var element: TypeData = volley.recipe.tint(k)
	if element == null:
		element = volley.attack.attack_type
	return config.ramps.row_of(element.color if element != null else Color.WHITE)


# Un posto nel gruppo. Se è pieno una copia si perde; un colpo vero prende il posto della copia
# partita da più tempo.
func _take(is_copy: bool) -> Shot:
	if is_copy and _active >= mini(config.copies_most, config.pool_size):
		return null
	if _active >= config.pool_size:
		var oldest: int = 0
		var most: float = -INF
		for i: int in _active:
			var worth: float = _shots[i].travelled + (1.0e6 if _shots[i].is_copy else 0.0)
			if worth > most:
				most = worth
				oldest = i
		_forget(_shots[oldest])
		_shots[oldest].is_copy = false
		return _shots[oldest]
	var one: Shot = _shots[_active]
	_active += 1
	one.is_copy = is_copy
	return one


# Rimette il colpo i nel gruppo: scambia di posto con l'ultimo in volo.
func _release(i: int) -> void:
	_active -= 1
	var one: Shot = _shots[i]
	_forget(one)
	_shots[i] = _shots[_active]
	_shots[_active] = one


# Il colpo e il suo attacco si tengono a vicenda: vanno staccati, o resterebbero in memoria.
func _forget(one: Shot) -> void:
	one.serial = 0
	one.attack.trace.volley = null
	one.attack.trace.flight = null
	one.attack = null
	one.volley = null
	one.road = null


# --- Chi hanno preso --------------------------------------------------------------

## Da collegare al segnale fruit_struck dell'orda.
func on_fruit_struck(attack: AttackInfo, places: PackedVector2Array) -> void:
	var trace: AttackInfo.Trace = attack.trace
	var volley: Volley = trace.volley as Volley
	if volley == null or places.is_empty():
		return
	var one: Shot = trace.flight as Shot
	if one != null and volley.recipe.touch_growth > 0.0:
		_grow(one, places.size())
	if one != null and one.road.now_leg == ShotRoad.Leg.FALL:
		one.stops = places.duplicate()  # chi poi salta va da un altro
	if not trace.quiet:
		_touch.struck(volley, attack, places)
	if not trace.split:
		trace.split = true
		if volley.recipe.pips > 0:
			split(volley, FruitRecipe.Maker.PIPS, volley.recipe.pips, trace.touched, places[0], one.direction.angle() if one != null else trace.heading, one != null and one.road.now_leg == ShotRoad.Leg.FALL)
	if one != null and _steer.bounce_off(one, places[0]):
		return
	if one == null or not trace.single or (volley.shot.jumps > 0 and _jump(one, places[0])):
		return
	if one.pierces_left > 0:
		one.pierces_left -= 1
		return
	if not _turn(one):
		_stop(one)


# Fragolosa: più ne tocca più è grosso, e più fa male a quelli dopo.
func _grow(one: Shot, count: int) -> void:
	one.eaten += count
	var grown: float = one.volley.recipe.grown(one.eaten)
	one.radius = one.first_radius * minf(grown, maxf(config.size_most / (one.volley.recipe.size * one.volley.heat), 1.0))
	one.attack.damage = one.first_damage * grown


## Da collegare al segnale base_area_attack_fired della Squadra: un colpo sul posto coi frutti è
## finito, e può lasciare chiodi.
func on_base_area_attack_fired(shape: TechniqueData.Shape, a: Vector2, b: Vector2, size: float, attack: AttackInfo) -> void:
	if attack.trace == null:
		return
	var volley: Volley = attack.trace.volley as Volley
	if volley == null:
		return
	if volley.shot.spreads:
		_touch.leave_around(volley, a, size, row_of(volley, 0))
	else:
		_touch.leave(volley, b, attack.trace.heading, row_of(volley, 0))


## Da collegare al segnale fruit_area_ended del combattimento: un pezzo di scia è appassito.
func on_fruit_area_ended(attack: AttackInfo, a: Vector2, b: Vector2) -> void:
	var volley: Volley = attack.trace.volley as Volley
	if volley != null:
		_touch.leave(volley, (a + b) * 0.5, (b - a).angle(), row_of(volley, 0))


## Da collegare ai segnali clinging_changed, seed_bloomed e damage_spilled dell'orda.
func on_clinging_changed(kinds: PackedByteArray, places: PackedVector2Array, ages: PackedFloat32Array, volleys: Array[RefCounted]) -> void:
	_touch.show_clinging(kinds, places, ages, volleys)


func on_seed_bloomed(volley: RefCounted, place: Vector2, bearer: int) -> void:
	_touch.bloom(volley as Volley, place, bearer)


func on_damage_spilled(from: Vector2, to: Vector2, attack: AttackInfo) -> void:
	_touch.show_spill(from, to, attack)


## Da collegare ai segnali beam_held e beam_ended della Squadra.
func on_beam_held(monster: int, volley: Volley) -> void:
	_beams.hold(monster, volley)


func on_beam_ended(monster: int) -> void:
	_beams.douse(monster)


# --- I fantasmi ------------------------------------------------------------------

## Da collegare al segnale ghosts_changed della Squadra: una sagoma chiara dove stava il mostro, che
## compare poco prima di colpire e si butta in avanti.
func on_ghosts_changed(echoes: Array[FruitGuests.Echo]) -> void:
	var used: int = 0
	var seen: Array[Vector2] = []
	for echo: FruitGuests.Echo in echoes:
		if used >= GHOSTS or echo.left > GHOST_COMES or echo.texture == null or seen.any(func(at: Vector2) -> bool: return at.distance_to(echo.at) < 0.3):
			continue
		seen.append(echo.at)
		var ghost: Sprite3D = _ghosts[used]
		used += 1
		ghost.visible = true
		dress_ghost(ghost, echo.texture, GHOST_TINT, 1.0 - clampf(-echo.left / FruitGuests.LINGERS, 0.0, 1.0) if echo.left <= 0.0 else 1.0 - echo.left / GHOST_COMES)
		ghost.pixel_size = echo.pixel_size
		ghost.flip_h = echo.flip
		ghost.offset = Vector2(0.0, echo.texture.get_height() * 0.5)
		var struck: float = clampf(-echo.left / FruitGuests.LINGERS, 0.0, 1.0)
		var lean: float = GHOST_LEAN * (1.0 - struck if echo.left <= 0.0 else 0.0) * (1.0 if echo.flip else -1.0)
		ghost.transform = Transform3D(Basis(_right, _up, _right.cross(_up)).rotated(_right.cross(_up), lean), TerrainData.ground(terrain, echo.at, GroundShapes.HEIGHT))
	for n: int in range(used, GHOSTS):
		_ghosts[n].visible = false


## Una sagoma di fantasma, spenta. La usa anche il duello.
static func new_ghost() -> Sprite3D:
	var ghost: Sprite3D = Sprite3D.new()
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = GHOST_SHADER
	ghost.material_override = material
	ghost.visible = false
	return ghost


## shown: quanto si vede, 0-1.
static func dress_ghost(ghost: Sprite3D, texture: Texture2D, tint: Color, shown: float) -> void:
	var material: ShaderMaterial = ghost.material_override
	if ghost.texture != texture:
		ghost.texture = texture
		material.set_shader_parameter(&"picture", texture)
	material.set_shader_parameter(&"tint", Color(tint, tint.a * shown))


# --- Collegamenti ----------------------------------------------------------------

## Da collegare al segnale monster_positions_changed della Squadra.
func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_positions = positions


## Da collegare al segnale position_changed del domatore.
func on_tamer_position_changed(at: Vector3) -> void:
	_steer.tamer = Vector2(at.x, at.z)


## Da collegare al segnale ground_view_changed della camera.
func on_ground_view_changed(corners: PackedVector2Array) -> void:
	_steer.view = corners


## Da collegare al segnale sim_speed_changed del sistema Tempo.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare ai segnali staged_changed di EvolutionScene e di ZonesEntrance.
func on_staged_changed(active: bool) -> void:
	visible = not active


## Da collegare ai segnali tilt_changed e turn_changed della camera.
func on_camera_tilt_changed(tilt_degrees: float) -> void:
	_view_tilt = tilt_degrees
	_set_view()


func on_camera_turn_changed(turn_degrees: float) -> void:
	_view_turn = turn_degrees
	_set_view()


func _set_view() -> void:
	var view: Basis = CameraConfig.sprite_basis(_view_tilt, _view_turn)
	_right = view.x
	_up = view.y


# --- Il disegno --------------------------------------------------------------------

func _add_view(sheet: VfxSheet, count: int) -> void:
	var quad: QuadMesh = QuadMesh.new()
	var material: ShaderMaterial = sheet.material(config.ramps, config.brightness)
	if sheet.flat:
		TerrainData.bend_sheet(terrain, quad, material)
	quad.material = material
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = count
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = AABB(Vector3(-1000.0, -10.0, -1000.0), Vector3(2000.0, 20.0, 2000.0))
	var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
	view.multimesh = multimesh
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	var made: View = View.new()
	made.sheet = sheet
	made.multimesh = multimesh
	made.buffer.resize(count * STRIDE)
	_views[sheet] = made


func _draw_all() -> void:
	_sky.begin()
	for view: View in _views.values():
		view.count = 0
	for i: int in _active:
		var one: Shot = _shots[i]
		if one.travelled < 0.0 or one.road.now_leg == ShotRoad.Leg.HIDE:
			continue
		if one.road.now_leg == ShotRoad.Leg.FALL and one.road.left(one.travelled) > 0.0:
			_sky.draw_fall(one, floorf(_anim_time * one.volley.shot.sheet.fps) + i * 3.0)
			continue
		var sheet: VfxSheet = one.volley.shot.sheet
		var ahead: float = one.travelled - one.asked
		if one.tail > 0.0:
			_draw_wake(sheet, one, ahead / one.step)
			continue
		# Chi gira o si allarga attorno al mostro lo segue anche fra una domanda e l'altra.
		var at: Vector2 = one.at
		if one.road.follows():
			at += one.home - one.asked_home
		var grow: float = one.radius / one.volley.shot.drawn_radius
		var high: float = config.flight_height
		if one.road.now_leg == ShotRoad.Leg.GUARD:
			grow *= config.guard_scale
			high *= config.guard_scale
		if one.volley.shot.spreads:
			_draw_ring(sheet, one, at + (one.direction * ahead if one.opening == 0.0 else Vector2.ZERO), maxf(one.swell + one.opening * ahead * one.road.stretch(), 0.05) if one.opening != 0.0 else grow * one.volley.shot.drawn_radius)
			continue
		at += one.direction * ahead
		var frame: float = floorf(_anim_time * sheet.fps) + i * 3.0
		if sheet.flat:
			_draw_flat(sheet, at, one.direction, grow, frame, one.row)
		else:
			_draw_upright(sheet, Vector3(at.x, one.floor_y + one.climb * ahead + high, at.y), Vector3(one.direction.x, one.climb, one.direction.y), grow, frame, one.row, high)
	_draw_stems()
	_nails.draw()
	_touch.draw()
	_beams.draw()
	_sky.finish()
	for view: View in _views.values():
		view.multimesh.visible_instance_count = view.count
		if view.count > 0:
			view.multimesh.buffer = view.buffer


# Un'onda o un anello: ogni fotogramma del foglio è l'anello un po' più largo, così il filo resta
# spesso uguale. Oltre l'ultimo si ingrandisce.
func _draw_ring(sheet: VfxSheet, one: Shot, at: Vector2, wide: float) -> void:
	var frame: int = clampi(roundi(wide / sheet.radius) - 1, 0, sheet.frame_count - 1)
	_draw_flat(sheet, at, Vector2.RIGHT, wide / (sheet.radius * (frame + 1)), frame, one.row)


# Steso a terra e girato verso dove va.
func _draw_flat(sheet: VfxSheet, at: Vector2, direction: Vector2, grow: float, frame: float, row: int) -> void:
	var lift: float = GroundShapes.HEIGHT + (GroundShapes.HILL_LIFT if terrain != null else 0.0)
	_write(sheet, Vector3(at.x, lift, at.y), Vector3(direction.x, 0.0, direction.y), Vector3(direction.y, 0.0, -direction.x), Vector3.UP, grow, frame, row)


# La fila: un disegno in piedi a ogni passo fatto, più vecchio quanto più è indietro. ahead: quanti
# passi sono passati dall'ultimo.
# Sono tanti disegni: quello che è uguale per tutta la fila si conta una volta sola.
func _draw_wake(sheet: VfxSheet, one: Shot, ahead: float) -> void:
	var last: int = one.steps.size() - 1
	var view: View = _views[sheet]
	var buffer: PackedFloat32Array = view.buffer
	var unit: float = one.radius / one.volley.shot.drawn_radius / sheet.pixels_per_unit
	var x: Vector3 = _right * (sheet.frame_size.x * unit)
	var y: Vector3 = _up * (sheet.frame_size.y * unit)
	var z: Vector3 = _right.cross(_up)
	var off: Vector3 = _right * ((sheet.frame_size.x * 0.5 - sheet.origin.x) * unit) + _up * ((sheet.origin.y - sheet.frame_size.y * 0.5) * unit)
	off.y += GroundShapes.HEIGHT
	var share: float = sheet.frame_count / (one.tail / one.step + 1.0)
	var row: float = float(one.row)
	var b: int = view.count * STRIDE
	for k: int in one.steps.size():
		var frame: float = floorf((last - k + ahead) * share)
		if frame >= sheet.frame_count or b >= buffer.size():
			continue
		var at: Vector3 = one.steps[k] + off
		buffer[b] = x.x
		buffer[b + 1] = y.x
		buffer[b + 2] = z.x
		buffer[b + 3] = at.x
		buffer[b + 4] = x.y
		buffer[b + 5] = y.y
		buffer[b + 6] = z.y
		buffer[b + 7] = at.y
		buffer[b + 8] = x.z
		buffer[b + 9] = y.z
		buffer[b + 10] = z.z
		buffer[b + 11] = at.z
		buffer[b + 12] = frame
		buffer[b + 13] = row
		buffer[b + 14] = 1.0
		b += STRIDE
	view.count = b / STRIDE


# In piedi davanti alla camera, a mezz'aria, girato verso dove vola: sale e scende col pendio.
func _draw_upright(sheet: VfxSheet, at: Vector3, toward: Vector3, grow: float, frame: float, row: int, high: float = 0.0) -> void:
	var seen: Vector2 = Vector2(toward.dot(_right), toward.dot(_up))
	seen = seen.normalized() if seen.length_squared() > 0.000001 else Vector2.RIGHT
	var b: int = _views[sheet].count * STRIDE
	_write(sheet, at, _right * seen.x + _up * seen.y, _right * -seen.y + _up * seen.x, _right.cross(_up), grow, frame, row)
	if b < _views[sheet].buffer.size():
		# Quanto scende sotto il suo punto, girato com'è: un colpo grande finirebbe tagliato dal terreno.
		var low: float = maxf(sheet.origin.x * seen.y, (sheet.origin.x - sheet.frame_size.x) * seen.y) + maxf(sheet.origin.y * -seen.x, (sheet.frame_size.y - sheet.origin.y) * seen.x)
		_views[sheet].buffer[b + 15] = _clear_of_ground(Vector2(at.x, at.z), low * grow / sheet.pixels_per_unit, high)


# Di quanto portare verso la telecamera un disegno in piedi, alto high dal terreno, che scende di low.
func _clear_of_ground(at: Vector2, low: float, high: float) -> float:
	return TerrainData.nearer(terrain, at, low - high / maxf(_up.y, 0.1), Basis(_right, _up, _right.cross(_up)))


## Un colpo che viene giù, in at: la scia sopra di lui e il suo disegno a testa in giù (upside: quello
## di chi esce da terra, capovolto). high: quanto è alto dal terreno.
func draw_falling(streak: VfxSheet, sheet: VfxSheet, at: Vector3, high: float, streak_grow: float, grow: float, frame: float, row: int, upside: bool) -> void:
	var toward: Vector3 = _right.cross(_up)
	_write(streak, at, _right, _up, toward, streak_grow, floorf(_anim_time * streak.fps), row)
	if sheet.flat:
		# Il terreno a un foglio steso lo aggiunge già il suo shader.
		_write(sheet, Vector3(at.x, high, at.z), Vector3.RIGHT, Vector3.BACK, Vector3.UP, grow, frame, row)
	elif upside:
		_write(sheet, at, _right, -_up, toward, grow, sheet.frame_count * 0.35, row)
	else:
		_write(sheet, at, -_up, _right, toward, grow, frame, row)


## Un disegno dritto in piedi coi piedi in at, nato age secondi fa: prima spunta, poi si ripete.
func draw_standing(sheet: VfxSheet, at: Vector2, age: float, row: int, grow: float = 1.0, high: float = 0.0) -> void:
	var frame: float = floorf(age * sheet.fps)
	if frame >= sheet.intro_frames:
		frame = sheet.intro_frames + fposmod(frame - sheet.intro_frames, sheet.loop_frames)
	var foot: Vector3 = TerrainData.ground(terrain, at, GroundShapes.HEIGHT + high)
	_write(sheet, foot, _right, _up, _right.cross(_up), grow, frame, row)


## Un nastro a mezz'aria lungo line, largo width: un pezzo del foglio per ogni tratto.
func draw_ribbon(sheet: VfxSheet, line: PackedVector2Array, width: float, row: int, in_pieces: bool = false) -> void:
	if in_pieces:
		# Un tratto lungo tutto in un pezzo stirerebbe il disegno.
		var count: int = maxi(roundi(line[0].distance_to(line[-1])), 1)
		var cutup: PackedVector2Array = PackedVector2Array()
		for k: int in count + 1:
			cutup.append(line[0].lerp(line[-1], float(k) / count))
		line = cutup
	var view: View = _views[sheet]
	var toward: Vector3 = _right.cross(_up)
	var tall: float = sheet.frame_size.y / sheet.pixels_per_unit * width / RIBBON_DRAWN
	var frame: float = fposmod(floorf(_anim_time * sheet.fps), sheet.frame_count)
	# Il pezzo disegnato è lungo un'unità: attorno il foglio è vuoto.
	var whole: float = sheet.frame_size.x / sheet.pixels_per_unit
	var near: float = _clear_of_ground(line[0], tall * 0.5, config.flight_height)
	var before: Vector3 = TerrainData.ground(terrain, line[0], config.flight_height)
	for k: int in range(1, line.size()):
		var next: Vector3 = TerrainData.ground(terrain, line[k], config.flight_height)
		var along: Vector3 = next - before
		var b: int = view.count * STRIDE
		if b >= view.buffer.size():
			return
		if along.length_squared() > 0.000001:
			view.count += 1
			_put(view.buffer, b, along * whole, toward.cross(along).normalized() * tall, toward, (before + next) * 0.5, frame, row)
			view.buffer[b + 15] = near
		before = next


func _write(sheet: VfxSheet, at: Vector3, x_axis: Vector3, y_axis: Vector3, z_axis: Vector3, grow: float, frame: float, row: int) -> void:
	var view: View = _views[sheet]
	var b: int = view.count * STRIDE
	if b >= view.buffer.size():
		return
	view.count += 1
	var unit: float = grow / sheet.pixels_per_unit
	var wide: float = sheet.frame_size.x * unit
	var tall: float = sheet.frame_size.y * unit
	var center: Vector3 = at + x_axis * (sheet.frame_size.x * 0.5 - sheet.origin.x) * unit + y_axis * (sheet.origin.y - sheet.frame_size.y * 0.5) * unit
	_put(view.buffer, b, x_axis * wide, y_axis * tall, z_axis, center, fposmod(frame, sheet.frame_count), row)


func _put(buffer: PackedFloat32Array, b: int, x: Vector3, y: Vector3, z: Vector3, at: Vector3, frame: float, row: int) -> void:
	buffer[b] = x.x
	buffer[b + 1] = y.x
	buffer[b + 2] = z.x
	buffer[b + 3] = at.x
	buffer[b + 4] = x.y
	buffer[b + 5] = y.y
	buffer[b + 6] = z.y
	buffer[b + 7] = at.y
	buffer[b + 8] = x.z
	buffer[b + 9] = y.z
	buffer[b + 10] = z.z
	buffer[b + 11] = at.z
	buffer[b + 12] = frame
	buffer[b + 13] = float(row)
	buffer[b + 14] = 1.0
	buffer[b + 15] = 0.0
