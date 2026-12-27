class_name ZonesBranchView
extends Control
## Il ramo dei cimeli: ognuno pende dal suo filo e dondola. Chi si guarda scende più grande, appeso
## alla stoffa ocra, e gira su sé stesso; gli altri si stringono lungo il ramo. I cimeli sono i
## modelli veri, in un piccolo mondo a parte visto senza prospettiva: cento pixel del foglio sono
## un'unità, così filo e cimelio combaciano. Disegna e si muove solo mentre la pagina è aperta.

const FRAME: Vector2 = Vector2(1920.0, 1080.0)
const UNIT: float = 100.0
const STEP: float = 1.0 / 60.0
## Chi si guarda sta davanti agli altri.
const FRONT: float = 6.0


## Un filo, e quello che ci pende (niente = un filo vuoto).
class Hung:
	var relic: RelicData
	var is_lost: bool = false
	## Un filo vuoto che si può riempire subito: il suo altare aspetta.
	var is_ready: bool = false
	## Dove sta il filo sul ramo, quanto è lungo, quanto è grande il cimelio; e dove devono arrivare.
	var x: float = 0.0
	var length: float = 0.0
	var size: float = 0.0
	var to_x: float = 0.0
	var to_length: float = 0.0
	var to_size: float = 0.0
	## Il dondolio (radianti) e la sua velocità; com'è girato (gradi).
	var swing: float = 0.0
	var speed: float = 0.0
	var turn: float = 0.0
	var pivot: Node3D
	var model: RelicModel
	## Dove lo tengono le cordicelle sotto al nodo (vuoto = ci arriva il filo), e quanto è grande il
	## tutto, nodo compreso, in parti della sua grandezza.
	var ties: PackedVector3Array = PackedVector3Array()
	var box: Vector2 = Vector2.ONE


@export var config: ZonesBranchConfig

@onready var _threads: Control = $Threads
@onready var _glass: TextureRect = $Relics

var _world: SubViewport
var _hung: Array[Hung] = []
var _relics: int = 0
var _looked: int = -1
var _clock: float = 0.0
var _running: bool = false


func _ready() -> void:
	_world = SubViewport.new()
	_world.own_world_3d = true
	_world.transparent_bg = true
	_world.msaa_3d = Viewport.MSAA_4X
	add_child(_world)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = FRAME.y / UNIT
	camera.position.z = 20.0
	_world.add_child(camera)
	_glass.texture = _world.get_texture()
	_threads.draw.connect(_draw_threads)
	_set_running(false)


func _process(delta: float) -> void:
	# A passi piccoli: un fotogramma lento non deve far impazzire i fili.
	var left: float = minf(delta, 0.1)
	while left > 0.0:
		_advance(minf(left, STEP))
		left -= STEP
	for k: int in _hung.size():
		_place(k)
	_threads.queue_redraw()


# --- Aprire e guardare --------------------------------------------------------------------

## Appende questi cimeli (gli ultimi lost sono quelli rubati) e tanti fili vuoti, di cui i primi ready
## hanno già un altare che aspetta; looked è chi si guarda.
func open(relics: Array[RelicData], lost: int, ready: int, empties: int, looked: int) -> void:
	_clear()
	_world.size = _sharp_size()
	_relics = relics.size()
	_looked = looked if looked < _relics else -1
	for k: int in _relics + empties:
		var one: Hung = Hung.new()
		if k < _relics:
			one.relic = relics[k]
			one.is_lost = k >= _relics - lost
			_dress(one)
		one.is_ready = k >= _relics and k < _relics + ready
		one.turn = config.rest_degrees
		_hung.append(one)
	_aim()
	for k: int in _hung.size():
		# Scendono dal ramo, ognuno con la sua spinta.
		_hung[k].x = _hung[k].to_x
		_hung[k].size = _hung[k].to_size
		_hung[k].length = _hung[k].to_length * 0.35
		_hung[k].speed = (1.0 if k % 2 == 0 else -1.0) * (0.5 + 0.17 * (k % 3))
		_place(k)
	_set_running(true)


func look(looked: int) -> void:
	_looked = looked
	_aim()


## Da chiamare a pagina svanita: da qui non disegna più.
func stop() -> void:
	_set_running(false)
	_clear()


func is_running() -> bool:
	return _running


## Quanti fili ci sono in tutto, vuoti compresi.
func hung() -> Array[Hung]:
	return _hung


## Dove si vede il cimelio k adesso, in pixel del foglio.
func rect_of(k: int) -> Rect2:
	var one: Hung = _hung[k]
	var middle: Vector2 = _hook_at(one) + Vector2(-sin(one.swing), cos(one.swing)) * one.size * one.box.y * 0.5
	return Rect2(middle - one.box * one.size * 0.5, one.box * one.size)


## Il cimelio in questo punto: prima quello che si guarda, che sta davanti (-1 = nessuno).
func relic_at(point: Vector2) -> int:
	if _looked >= 0 and rect_of(_looked).has_point(point):
		return _looked
	for k: int in _relics:
		if rect_of(k).has_point(point):
			return k
	return -1


## Se sta fermo al suo posto (dondolio a parte).
func is_settled(k: int) -> bool:
	return absf(_hung[k].x - _hung[k].to_x) < 2.0 and absf(_hung[k].length - _hung[k].to_length) < 4.0


## Per le prove: tutti subito al loro posto, fermi.
func settle() -> void:
	for k: int in _hung.size():
		var one: Hung = _hung[k]
		one.x = one.to_x
		one.length = one.to_length
		one.size = one.to_size
		one.swing = 0.0
		one.speed = 0.0
		_place(k)


## Fin dove scende un filo.
func thread_end(k: int) -> Vector2:
	return _hook_at(_hung[k])


## L'altezza del ramo in questo punto: x del foglio → il suo centro, e quanto è grosso.
func branch_at(x: float) -> Vector2:
	var spine: PackedVector3Array = config.spine
	for k: int in range(1, spine.size()):
		if spine[k].x >= x:
			var share: float = clampf(inverse_lerp(spine[k - 1].x, spine[k].x, x), 0.0, 1.0)
			return Vector2(lerpf(spine[k - 1].y, spine[k].y, share), lerpf(spine[k - 1].z, spine[k].z, share))
	return Vector2(spine[-1].y, spine[-1].z)


# --- Posti -----------------------------------------------------------------------------------

# A ognuno il suo posto lungo il ramo: chi si guarda ne prende di più, i fili vuoti vengono dopo.
func _aim() -> void:
	var empties: int = _hung.size() - _relics
	var first_empty: float = config.threads_to_x - config.empty_step * (empties - 1)
	var end: float = config.relics_to_x if empties == 0 else minf(config.relics_to_x, first_empty - config.empty_gap)
	var shares: float = 0.0
	for k: int in _relics:
		shares += config.share_looked if k == _looked else 1.0
	var room: float = minf((end - config.from_x) / maxf(shares, 1.0), config.size * config.room)
	var at: float = config.from_x + (end - config.from_x - room * shares) * 0.5
	for k: int in _relics:
		var one: Hung = _hung[k]
		var mine: float = room * (config.share_looked if k == _looked else 1.0)
		one.to_x = at + mine * 0.5
		at += mine
		one.to_size = minf(mine * config.fill, config.size_looked if k == _looked else config.size)
		one.to_length = config.length_looked if k == _looked else config.lengths[k % config.lengths.size()]
		if one.is_lost:
			one.to_length = maxf(one.to_length, config.length_lost)
	for k: int in empties:
		var one: Hung = _hung[_relics + k]
		# Senza cimeli si spargono lungo tutto il ramo.
		one.to_x = first_empty + config.empty_step * k if _relics > 0 else lerpf(config.from_x + 130.0, config.threads_to_x, (k + 0.5) / empties)
		one.to_length = config.empty_lengths[k % config.empty_lengths.size()]


func _advance(step: float) -> void:
	_clock += step
	var near: float = 1.0 - exp(-config.follow * step)
	for k: int in _hung.size():
		var one: Hung = _hung[k]
		var before: float = one.x
		one.x = lerpf(one.x, one.to_x, near)
		one.length = lerpf(one.length, one.to_length, near)
		one.size = lerpf(one.size, one.to_size, near)
		# Il filo che scorre lascia indietro il cimelio; il vento lo muove sempre un poco.
		var push: float = -(one.x - before) / step * config.swing_push * config.swing_pull * 0.1
		push += config.wind * sin(TAU * _clock / config.wind_seconds + k * 1.9) + config.wind * 0.5 * sin(TAU * _clock / config.wind_seconds * 2.3 + k * 4.1)
		one.speed += (push - config.swing_pull * one.swing - config.swing_drag * one.speed) * step
		one.swing = clampf(one.swing + one.speed * step, -config.swing_most, config.swing_most)
		if k == _looked:
			one.turn += config.turn_degrees * step
		else:
			var rest: float = config.rest_degrees + config.rest_sway * sin(TAU * _clock / config.rest_seconds + k * 2.4)
			one.turn = rad_to_deg(lerp_angle(deg_to_rad(one.turn), deg_to_rad(rest), 1.0 - exp(-3.0 * step)))


# Dove il filo tocca il cimelio.
func _hook_at(one: Hung) -> Vector2:
	var branch: Vector2 = branch_at(one.x)
	return Vector2(one.x, branch.x) + Vector2(-sin(one.swing), cos(one.swing)) * (branch.y * 0.5 + one.length)


func _place(k: int) -> void:
	var one: Hung = _hung[k]
	if one.pivot == null:
		return
	var hook: Vector2 = _hook_at(one)
	var tilted: Basis = Basis(Vector3.BACK, -one.swing) * Basis(Vector3.RIGHT, deg_to_rad(config.tilt_degrees)) * Basis(Vector3.UP, deg_to_rad(one.turn))
	one.pivot.transform = Transform3D(tilted.scaled(Vector3.ONE * one.size / UNIT), Vector3((hook.x - FRAME.x * 0.5) / UNIT, (FRAME.y * 0.5 - hook.y) / UNIT, FRONT if k == _looked else 0.0))


# --- Cimeli e fili -----------------------------------------------------------------------------

func _dress(one: Hung) -> void:
	one.pivot = Node3D.new()
	_world.add_child(one.pivot)
	one.model = RelicModel.new()
	one.pivot.add_child(one.model)
	if not one.model.wear(one.relic):
		return
	one.model.hold(0.0)
	if one.is_lost:
		one.model.dim(config.lost_tint)
	# Il modello si riduce a un'unità, e gira attorno al suo filo.
	var box: AABB = one.model.bounds()
	var most: float = maxf(box.size.y, maxf(box.size.x, box.size.z))
	var hooks: PackedVector3Array = one.model.hooks()
	var knot: Vector3 = hooks[0]
	if hooks.size() > 1:
		knot = (hooks[0] + hooks[1]) * 0.5
		knot.y = box.end.y + most * config.tie_rise
		for hook: Vector3 in hooks:
			one.ties.append((hook - knot) / most)
	one.model.scale = Vector3.ONE / most
	one.model.position = -knot / most
	var wide: float = maxf(maxf(box.end.x - knot.x, knot.x - box.position.x), maxf(box.end.z - knot.z, knot.z - box.position.z)) * 2.0
	one.box = Vector2(minf(wide, most * 1.1), knot.y - box.position.y) / most


func _clear() -> void:
	for one: Hung in _hung:
		if one.pivot != null:
			one.pivot.queue_free()
	_hung.clear()
	_relics = 0
	_looked = -1


func _draw_threads() -> void:
	for k: int in _hung.size():
		var one: Hung = _hung[k]
		var branch: Vector2 = branch_at(one.x)
		var from: Vector2 = Vector2(one.x, branch.x)
		var to: Vector2 = _hook_at(one)
		var color: Color = config.thread_looked if k == _looked or one.is_ready else config.thread if one.relic != null else config.thread_empty
		var wide: float = config.thread_wide_looked if k == _looked else config.thread_wide
		if one.is_lost:
			_draw_thread(from, to, 0.0, config.cut.x, color, wide)
			_fray(from.lerp(to, config.cut.x), (to - from).normalized(), color, wide)
			_draw_thread(from, to, config.cut.y, 1.0, color, wide)
			_fray(from.lerp(to, config.cut.y), (from - to).normalized(), color, wide)
		else:
			_draw_thread(from, to, 0.0, 1.0, color, wide)
			if one.relic == null:
				_fray(to, (to - from).normalized(), color, wide)
		# Il nodo sul ramo: due giri di traverso; e quello sul cimelio.
		for turn: int in 2:
			var up: float = (turn - 0.5) * wide * 1.7
			_threads.draw_line(from + Vector2(up - wide * 0.5, -branch.y * 0.55), from + Vector2(up + wide * 0.5, branch.y * 0.55), color, wide, true)
		for tie: Vector3 in one.ties:
			var held: Vector3 = one.pivot.transform * tie
			_threads.draw_line(to, Vector2(FRAME.x * 0.5 + held.x * UNIT, FRAME.y * 0.5 - held.y * UNIT), color, wide * 0.7, true)
		if one.relic != null:
			_threads.draw_circle(to, wide * 1.35, color)


# Un pezzo di filo, appena curvo.
func _draw_thread(from: Vector2, to: Vector2, start: float, stop_at: float, color: Color, wide: float) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var aside: Vector2 = (to - from).orthogonal() * 0.02
	for n: int in 9:
		var share: float = lerpf(start, stop_at, n / 8.0)
		points.append(from.lerp(to, share) + aside * sin(PI * share))
	_threads.draw_polyline(points, color, wide, true)
	# Un filo di luna su un lato: si legge anche dove dietro è buio.
	_threads.draw_set_transform(Vector2(-wide * 0.4, 0.0))
	_threads.draw_polyline(points, color.lerp(config.thread_edge, 0.55), wide * 0.3, true)
	_threads.draw_set_transform(Vector2.ZERO)


# Un capo sfilacciato.
func _fray(at: Vector2, way: Vector2, color: Color, wide: float) -> void:
	for spread: float in [-0.5, 0.05, 0.55]:
		_threads.draw_line(at, at + way.rotated(spread) * (wide * 2.6 + absf(spread) * 5.0), color, wide * 0.6, true)


# Quanti punti ha davvero lo schermo, senza passare la misura del foglio.
func _sharp_size() -> Vector2i:
	var window: Vector2 = Vector2(get_window().size)
	return Vector2i(FRAME * clampf(minf(window.x / FRAME.x, window.y / FRAME.y), 0.5, 1.0))


func _set_running(active: bool) -> void:
	_running = active
	set_process(active)
	_world.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
