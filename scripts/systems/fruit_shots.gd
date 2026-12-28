class_name FruitShots
extends Node3D
## I colpi dell'attacco base cambiati dai frutti, quando si staccano dal mostro e volano: un gruppo
## creato all'avvio e riusato, disegnato con un MultiMesh per foglio. Ognuno segue la sua strada
## (ShotRoad) e ogni tanto chiede all'orda, a segnali, chi sta toccando.
## I colpi li chiede la Squadra con volley_fired; chi hanno preso lo dice l'orda con shot_struck.

## Il colpo è in at: chi tocca? hollow = il buco di un'onda (0 = pieno).
signal shot_moved(at: Vector2, radius: float, hollow: float, attack: AttackInfo)

## Numeri per colpo nel buffer del MultiMesh: 12 di posizione e forma, 4 di dato extra.
const STRIDE: int = 16
## Un mostro che in un fotogramma si sposta più di così non ha camminato: se n'è andato.
const OWNER_JUMP: float = 3.0
## Quanto è largo il bordo di un'onda, in parti del raggio del suo colpo.
const WAVE_BAND: float = 0.6

@export var config: FruitConfig
@export var camera_config: CameraConfig
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData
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
	## Il numero del mostro.
	var owner: int = -1
	## Le sue statistiche: Portata e Area.
	var reach: float = 1.0
	var area: float = 1.0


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
	## Dove ha chiesto l'ultima volta, e quanto era larga l'onda.
	var asked: float = 0.0
	var asked_swell: float = 0.0
	var lap: int = 0
	var at: Vector2 = Vector2.ZERO
	var direction: Vector2 = Vector2.RIGHT
	var swell: float = 0.0
	## Dov'è il mostro, o dov'era quando se n'è andato.
	var home: Vector2 = Vector2.ZERO
	var owner_gone: bool = false
	var is_copy: bool = false
	var is_over: bool = false
	var row: int = 0


## Un foglio e i suoi disegni di questo fotogramma.
class View:
	var sheet: VfxSheet
	var multimesh: MultiMesh
	var buffer: PackedFloat32Array = PackedFloat32Array()
	var count: int = 0


var _shots: Array[Shot] = []
var _active: int = 0
var _positions: PackedVector2Array = PackedVector2Array()
var _sim_speed: float = 1.0
var _anim_time: float = 0.0
## Quanti attacchi sono partiti: a turno prendono il colore di uno degli stati che lasciano.
var _fired: int = 0
var _views: Dictionary[VfxSheet, View] = {}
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
		_add_view(sheet, config.pool_size)


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	_anim_time += sim_delta
	if sim_delta > 0.0:
		var i: int = 0
		while i < _active:
			var one: Shot = _shots[i]
			_move(one, sim_delta)
			if one.is_over:
				_release(i)  # al posto i arriva un altro colpo: non si avanza
			else:
				i += 1
	_draw_all()


func active_count() -> int:
	return _active


## Toglie tutti i colpi (prove).
func clear() -> void:
	while _active > 0:
		_release(_active - 1)


# --- Come si muovono -----------------------------------------------------------

func _move(one: Shot, sim_delta: float) -> void:
	var before: float = one.travelled
	one.travelled += one.speed * sim_delta
	if one.travelled < 0.0:
		return
	if before < 0.0:
		one.asked = 0.0
	if not one.owner_gone and one.volley.owner >= 0 and one.volley.owner < _positions.size():
		var now: Vector2 = _positions[one.volley.owner]
		if now.is_finite() and now.distance_to(one.home) <= OWNER_JUMP:
			one.home = now
		else:
			one.owner_gone = true
	var step: float = maxf(one.radius, config.smallest_step)
	while not one.is_over and one.asked < minf(one.travelled, one.length):
		one.asked = minf(minf(one.asked + step, one.travelled), one.length)
		_ask(one)
	if one.travelled >= one.length:
		one.is_over = true


# Porta il colpo dove ha fatto one.asked di strada e chiede all'orda chi tocca.
func _ask(one: Shot) -> void:
	var lap: int = one.road.lap(one.asked)
	if lap != one.lap:
		one.lap = lap
		one.attack.trace.touched.clear()
	var next: Vector2 = one.road.place(one.asked, one.home)
	var swell: float = one.road.swell(one.asked)
	var turned: bool = one.road.is_returning(one.asked)
	one.attack.trace.single = not one.volley.shot.pierces and not turned
	if map_shape != null and swell <= 0.0 and not turned and not one.road.is_circling(one.asked) and one.asked > 0.0:
		var end: Vector2 = map_shape.shot_end(one.at, next)
		if not end.is_equal_approx(next):
			one.at = end
			if not _turn(one):
				one.is_over = true
			return
	if next.distance_squared_to(one.at) > 0.000001:
		one.direction = (next - one.at).normalized()
	one.at = next
	one.swell = swell
	if swell > 0.0 or one.asked_swell > 0.0:
		# Un'onda prende chi sta fra dov'era il suo bordo e dov'è adesso.
		var band: float = one.radius * WAVE_BAND
		var inner: float = minf(swell, one.asked_swell) - band
		var outer: float = maxf(swell, one.asked_swell)
		one.asked_swell = swell
		shot_moved.emit(next, outer, maxf(inner, 0.0), one.attack)
	else:
		shot_moved.emit(next, one.radius, 0.0, one.attack)


# Torna indietro da dov'è, se sa farlo.
func _turn(one: Shot) -> bool:
	if not one.road.turn_back(one.asked):
		return false
	one.length = one.road.length()
	one.travelled = minf(one.travelled, one.asked)
	# Chi l'ha fermato l'ha già preso: tornando non lo riprende.
	one.lap = one.road.lap(one.asked + 0.001)
	return true


## Da collegare al segnale volley_fired della Squadra.
func on_volley_fired(volley: Volley) -> void:
	for k: int in volley.recipe.copies:
		_launch(volley, k, volley.recipe.copies)
	_fired += 1


# Il colpo numero k di copies: il primo è quello del mostro, gli altri sono copie.
func _launch(volley: Volley, k: int, copies: int) -> void:
	var one: Shot = _take(k > 0)
	if one == null:
		return
	var recipe: FruitRecipe = volley.recipe
	var shot: BaseShotData = volley.shot
	var side: Vector2 = Vector2.from_angle(volley.heading).orthogonal()
	var from: Vector2 = volley.from
	var stretch: float = recipe.long * volley.area
	var wait: float = 0.0
	if shot.spreads:
		wait = config.wave_gap_seconds * k
		stretch *= pow(config.wave_growth, k)
	else:
		from += side * (k - (copies - 1) * 0.5) * shot.copy_gap * recipe.size
	one.attack = volley.attack if k == 0 else copy_of(volley.attack, config.copy_elite_share)
	one.attack.trace = AttackInfo.Trace.new()
	one.attack.trace.volley = volley
	one.attack.trace.flight = one
	one.volley = volley
	one.road = ShotRoad.make(recipe.roads, from, volley.heading, shot, TAU * k / copies, volley.reach, stretch)
	one.length = one.road.length()
	one.speed = maxf(shot.speed * recipe.pace, 0.001)
	one.radius = shot.radius * recipe.size * volley.area
	one.travelled = -wait * one.speed
	one.asked = 0.0
	one.asked_swell = 0.0
	one.swell = 0.0
	one.lap = 0
	one.at = from
	one.home = _positions[volley.owner] if volley.owner >= 0 and volley.owner < _positions.size() else volley.from
	one.owner_gone = false
	one.direction = Vector2.from_angle(volley.heading)
	one.is_over = false
	one.row = _row_of(volley, k)


## Una copia del colpo: tutto uguale, ma agli élite fa meno e non carica le meccaniche del mostro.
static func copy_of(attack: AttackInfo, elite_share: float) -> AttackInfo:
	var copy: AttackInfo = attack.with_damage(attack.damage)
	copy.elite_multiplier *= elite_share
	return copy


# La riga di colori: quella del mostro, a turno con quelle degli stati che lascia.
func _row_of(volley: Volley, k: int) -> int:
	var states: Array[Array] = volley.recipe.states
	var turn: int = (_fired + k) % (states.size() + 1)
	var element: TypeData = volley.attack.attack_type if turn == 0 else states[turn - 1][0]
	return config.ramps.row_of(element.color if element != null else Color.WHITE)


# Un posto nel gruppo. Se è pieno una copia si perde; un colpo vero prende il posto della copia
# partita da più tempo.
func _take(is_copy: bool) -> Shot:
	if _active >= config.pool_size:
		if is_copy:
			return null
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
	one.attack.trace.volley = null
	one.attack.trace.flight = null
	one.attack = null
	one.volley = null
	one.road = null


# --- Chi hanno preso --------------------------------------------------------------

## Da collegare al segnale shot_struck dell'orda.
func on_shot_struck(attack: AttackInfo, _places: PackedVector2Array) -> void:
	var one: Shot = attack.trace.flight as Shot
	if one != null and attack.trace.single and not _turn(one):
		one.is_over = true


# --- Collegamenti ----------------------------------------------------------------

## Da collegare al segnale monster_positions_changed della Squadra.
func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_positions = positions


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
	for view: View in _views.values():
		view.count = 0
	for i: int in _active:
		var one: Shot = _shots[i]
		if one.travelled < 0.0:
			continue
		var sheet: VfxSheet = one.volley.shot.sheet
		var frame: float = floorf(_anim_time * sheet.fps) + i * 3.0
		if one.volley.shot.spreads:
			_draw_ring(sheet, one)
		elif sheet.flat:
			_draw_flat(sheet, one.at, one.direction, one.radius / one.volley.shot.drawn_radius, frame, one.row)
		else:
			_draw_upright(sheet, one.at, one.direction, one.radius / one.volley.shot.drawn_radius, frame, one.row)
	for view: View in _views.values():
		view.multimesh.visible_instance_count = view.count
		if view.count > 0:
			view.multimesh.buffer = view.buffer


# Un'onda o un anello: ogni fotogramma del foglio è l'anello un po' più largo, così il filo resta
# spesso uguale. Oltre l'ultimo si ingrandisce.
func _draw_ring(sheet: VfxSheet, one: Shot) -> void:
	var wide: float = one.swell if one.swell > 0.0 else one.radius
	var frame: int = clampi(roundi(wide / sheet.radius) - 1, 0, sheet.frame_count - 1)
	_draw_flat(sheet, one.at, Vector2.RIGHT, wide / (sheet.radius * (frame + 1)), frame, one.row)


# Steso a terra e girato verso dove va.
func _draw_flat(sheet: VfxSheet, at: Vector2, direction: Vector2, grow: float, frame: float, row: int) -> void:
	var lift: float = GroundShapes.HEIGHT + (GroundShapes.HILL_LIFT if terrain != null else 0.0)
	_write(sheet, Vector3(at.x, lift, at.y), Vector3(direction.x, 0.0, direction.y), Vector3(direction.y, 0.0, -direction.x), Vector3.UP, grow, frame, row)


# In piedi davanti alla camera, a mezz'aria, girato verso dove vola: sale e scende col pendio.
func _draw_upright(sheet: VfxSheet, at: Vector2, direction: Vector2, grow: float, frame: float, row: int) -> void:
	var ground: Vector3 = Vector3(direction.x, 0.0, direction.y)
	var floor_y: float = 0.0
	if terrain != null:
		floor_y = terrain.height_at(at)
		ground.y = (terrain.height_at(at + direction * 0.5) - floor_y) * 2.0
	var seen: Vector2 = Vector2(ground.dot(_right), ground.dot(_up))
	seen = seen.normalized() if seen.length_squared() > 0.000001 else Vector2.RIGHT
	_write(sheet, Vector3(at.x, config.flight_height + floor_y, at.y), _right * seen.x + _up * seen.y, _right * -seen.y + _up * seen.x, _right.cross(_up), grow, frame, row)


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
	view.buffer[b] = x_axis.x * wide
	view.buffer[b + 1] = y_axis.x * tall
	view.buffer[b + 2] = z_axis.x
	view.buffer[b + 3] = center.x
	view.buffer[b + 4] = x_axis.y * wide
	view.buffer[b + 5] = y_axis.y * tall
	view.buffer[b + 6] = z_axis.y
	view.buffer[b + 7] = center.y
	view.buffer[b + 8] = x_axis.z * wide
	view.buffer[b + 9] = y_axis.z * tall
	view.buffer[b + 10] = z_axis.z
	view.buffer[b + 11] = center.z
	view.buffer[b + 12] = fposmod(frame, sheet.frame_count)
	view.buffer[b + 13] = float(row)
	view.buffer[b + 14] = 1.0
	view.buffer[b + 15] = 0.0
