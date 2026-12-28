class_name MenuStage
extends TextureRect
## La scena dei menu fatti di stoffa (pausa e opzioni): il domatore da vicino e le strisce della
## sua sciarpa, in un mondo loro ritagliato sopra la partita. Disegna e si muove solo mentre è
## aperta. Non decide niente: dice PauseMenu cosa c'è scritto e quale striscia è scelta.

enum Layout { FAN, SIDE }

const FRAME: Vector2 = Vector2(1920.0, 1080.0)
## Quanto sta lontana dalla striscia una mano che la vuole toccare, in mezze larghezze.
const TOUCH: float = 1.1

@export var config: MenuStageConfig
@export var scarf_shader: Shader

var _world: SubViewport
var _camera: Camera3D
var _tamer: TamerModel
var _strips: Array[ScarfStrip] = []
var _rows: Array[MenuRow] = []
var _layout: Layout = Layout.FAN
var _chosen: int = 0
var _open: bool = false
var _shown: float = 0.0
var _since: float = 0.0
var _clock: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world = SubViewport.new()
	_world.own_world_3d = true
	_world.transparent_bg = true
	_world.size = Vector2i(FRAME)
	# Un fotogramma subito, mentre si sceglie la squadra: gli shader si preparano lì.
	_world.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_world)
	_camera = Camera3D.new()
	_camera.fov = config.fov
	_world.add_child(_camera)
	_camera.transform = _view()
	_tamer = config.tamer_scene.instantiate() as TamerModel
	_world.add_child(_tamer)
	_tamer.scale = Vector3.ONE * config.tamer_size
	_tamer.feet_light().visible = false
	texture = _world.get_texture()
	_place_tamer()
	_set_running(false)


func _process(delta: float) -> void:
	_shown = move_toward(_shown, 1.0 if _open else 0.0, delta / config.fade_seconds)
	(material as ShaderMaterial).set_shader_parameter(&"shown", smoothstep(0.0, 1.0, _shown))
	if not _open and _shown <= 0.0:
		_set_running(false)
		return
	_since += delta
	_clock += delta * config.wind
	for k: int in _rows.size():
		var out: float = clampf((_since - k * config.unroll_gap) / config.unroll_seconds, 0.0, 1.0)
		_strips[k].roll = 1.0 - pow(1.0 - out, 3.0)
		_strips[k].advance(delta, config.follow, _clock)


## Quello che ha scelto nel guardaroba, sopra gli abiti della classe.
func wear(look: TamerLook, tamer_class: ClassData) -> void:
	_tamer.wear_look(look, tamer_class)


## Una pagina: le strisce si srotolano da capo. Se cambia la disposizione il domatore passa
## dall'altra parte.
func open(rows: Array[MenuRow], layout: Layout, chosen: int) -> void:
	if not _open:
		_world.size = _sharp_size()
		_shown = 0.0
	elif layout != _layout:
		_shown = 0.0
	_open = true
	_layout = layout
	_rows = rows
	_chosen = chosen
	_since = 0.0
	while _strips.size() < rows.size():
		var strip: ScarfStrip = ScarfStrip.new()
		_world.add_child(strip)
		strip.setup(scarf_shader, config.font, config.letter_share, config.letter_lift, _strips.size())
		_strips.append(strip)
	for k: int in _strips.size():
		_strips[k].visible = false
		if k < rows.size():
			_strips[k].write(rows[k].text, rows[k].value)
	_place_tamer()
	_aim(true)
	_set_running(true)


func close() -> void:
	_open = false


func choose(chosen: int) -> void:
	_chosen = chosen
	_aim(false)


## Cambia una riga senza srotolare tutto da capo.
func rewrite(index: int, row: MenuRow) -> void:
	_rows[index] = row
	_strips[index].write(row.text, row.value)
	_aim(false)


## La striscia sotto un punto dello schermo (-1 = nessuna).
func strip_at(point: Vector2) -> int:
	var best: int = -1
	var nearest: float = TOUCH
	for k: int in _rows.size():
		var hit: Vector2 = _touch(k, point)
		if hit.x < nearest:
			nearest = hit.x
			best = k
	return best


## A che punto della striscia (0-1) sta un punto dello schermo.
func share_at(index: int, point: Vector2) -> float:
	return _touch(index, point).y


## Il punto dello schermo a quella parte della striscia (per le prove).
func point_of(index: int, share: float) -> Vector2:
	var spine: PackedVector3Array = _strips[index].spine()
	return _on_screen(spine[roundi(share * (spine.size() - 1))]) if not spine.is_empty() else Vector2.ZERO


## Quanta parte di un nome sta sotto un'altra striscia, da 0 a 1 (per le prove).
func name_covered(index: int) -> float:
	var strip: ScarfStrip = _strips[index]
	var span: Vector2 = strip.name_span()
	var spine: PackedVector3Array = strip.spine()
	var under: int = 0
	var points: int = 0
	for along: int in 13:
		var k: int = clampi(roundi(lerpf(span.x, span.y, 0.05 + 0.9 * along / 12.0) / strip.length * (spine.size() - 1)), 1, spine.size() - 1)
		var side: Vector3 = (spine[k] - spine[k - 1]).normalized().rotated(Vector3.BACK, PI * 0.5)
		for up: float in [-0.3, 0.0, 0.3]:
			points += 1
			var place: Vector3 = spine[k] + side * up * strip.letter
			for other: int in _rows.size():
				var hit: Vector2 = _touch(other, _on_screen(place)) if other != index else Vector2.INF
				if hit.x < 1.0 and _strips[other].spine()[roundi(hit.y * (spine.size() - 1))].z > place.z:
					under += 1
					break
	return float(under) / points


func strips() -> Array[ScarfStrip]:
	return _strips.slice(0, _rows.size())


func tamer() -> TamerModel:
	return _tamer


func is_running() -> bool:
	return is_processing()


# Quanto è lontano (in mezze larghezze) e a che punto della striscia.
func _touch(index: int, point: Vector2) -> Vector2:
	var strip: ScarfStrip = _strips[index]
	var spine: PackedVector3Array = strip.spine()
	var best: Vector2 = Vector2(INF, 0.0)
	var near: float = INF
	for k: int in range(1, spine.size()):
		var from: Vector2 = _on_screen(spine[k - 1])
		var to: Vector2 = _on_screen(spine[k])
		var on: Vector2 = Geometry2D.get_closest_point_to_segment(point, from, to)
		var gap: float = on.distance_to(point)
		if gap < near:
			near = gap
			var share: float = (k - 1 + from.distance_to(on) / maxf(from.distance_to(to), 0.001)) / (spine.size() - 1)
			var half: float = lerpf(strip.root_width, strip.width, smoothstep(0.0, 0.35, share)) * 0.5
			var unit: float = _on_screen(spine[k]).distance_to(_on_screen(spine[k] + _camera.basis.y))
			best = Vector2(gap / maxf(half * unit, 0.001), share)
	return best


func _on_screen(place: Vector3) -> Vector2:
	return _camera.unproject_position(place) * FRAME / Vector2(_world.size)


func _aim(at_once: bool) -> void:
	var angles: PackedFloat32Array = _fan_angles()
	var thin: float = minf(1.0, _fan_tight() / config.fan_snug)
	var snug: float = _side_tight()
	for k: int in _rows.size():
		var on: bool = k == _chosen
		var goal: Dictionary[StringName, Variant] = {
			&"lit": config.chosen_lit if on else config.fan_lit if _layout == Layout.FAN else config.side_lit,
			&"chosen": 1.0 if on else 0.0,
			&"dyed": _rows[k].share,
			&"fold": config.fold_chosen if on else config.fold,
		}
		var front: float = config.forward if on else -0.02 * absf(k - (_rows.size() - 1) * 0.5)
		if _layout == Layout.FAN:
			goal[&"root"] = config.neck + Vector3(0.0, -0.012 * k, front)
			goal[&"angle"] = deg_to_rad(angles[k])
			goal[&"length"] = config.fan_length_chosen if on else config.fan_length + 0.12 * sin(k * 2.0)
			goal[&"root_width"] = config.fan_root_width
			goal[&"width"] = config.fan_width_chosen if on else config.fan_width * thin
			var fit: Vector2 = _strips[k].fitted(config.fan_name_at_chosen if on else config.fan_name_at + (1.0 - thin) * config.fan_name_out, goal[&"width"], goal[&"length"], config.fan_tip, config.fan_name_earliest)
			goal[&"name_at"] = fit.x
			goal[&"letter"] = fit.y
		else:
			goal[&"root"] = config.side_from + Vector3(0.05 * sin(k * 3.0), -config.side_step * snug * k, front * 0.4)
			goal[&"angle"] = deg_to_rad(config.side_angle)
			goal[&"length"] = config.side_length_chosen if on else config.side_length
			goal[&"root_width"] = (config.side_width_chosen if on else config.side_width) * snug
			goal[&"width"] = goal[&"root_width"]
			# Tutte alte uguali: il nome più lungo deve lasciare posto al valore.
			goal[&"letter"] = config.side_letter * snug
			goal[&"name_at"] = config.side_name_at
			goal[&"value_end"] = config.side_value_end
		_strips[k].aim(goal, at_once)


# Ogni striscia prende il suo spicchio; quella scelta, più larga, ne prende di più. Se in tutto
# non ci stanno, gli spicchi si stringono.
func _fan_angles() -> PackedFloat32Array:
	var halves: PackedFloat32Array = PackedFloat32Array()
	var total: float = 0.0
	for k: int in _rows.size():
		halves.append(config.fan_step_chosen if k == _chosen else config.fan_step)
		total += halves[k] * 2.0
	var tight: float = _fan_tight()
	var at: float = config.fan_middle + total * tight * 0.5
	var angles: PackedFloat32Array = PackedFloat32Array()
	for half: float in halves:
		angles.append(at - half * tight)
		at -= half * 2.0 * tight
	return angles


# Quanto si stringono le strisce in fila (1 = ci stanno tutte).
func _side_tight() -> float:
	return minf(1.0, config.side_tallest / maxf(config.side_step * (_rows.size() - 1), 0.001))


## Fin dove arriva in basso una striscia sullo schermo (per le prove: sotto ci sono le istruzioni).
func bottom_of(index: int) -> float:
	var strip: ScarfStrip = _strips[index]
	var low: float = 0.0
	for place: Vector3 in strip.spine():
		low = maxf(low, _on_screen(place - Vector3(0.0, strip.width * 0.5, 0.0)).y)
	return low


# Quanto si stringono gli spicchi (1 = ci stanno tutti).
func _fan_tight() -> float:
	return minf(1.0, config.fan_widest / maxf(2.0 * (config.fan_step_chosen + config.fan_step * (_rows.size() - 1)), 0.001))


func _place_tamer() -> void:
	var fan: bool = _layout == Layout.FAN
	_tamer.position = config.fan_place if fan else config.side_place
	_tamer.face_now(config.fan_way if fan else config.side_way)
	_tamer.stand()


func _view() -> Transform3D:
	var tilted: Basis = Basis(Vector3.RIGHT, deg_to_rad(-config.tilt))
	return Transform3D(tilted, config.look_at + tilted.z * config.distance)


# Quanti punti ha davvero lo schermo, così le scritte restano nitide su uno più grande.
func _sharp_size() -> Vector2i:
	var window: Vector2 = Vector2(get_window().size)
	var fit: float = minf(window.x / FRAME.x, window.y / FRAME.y)
	return Vector2i(FRAME * clampf(fit, 0.5, 2.0))


func _set_running(active: bool) -> void:
	set_process(active)
	visible = active
	_tamer.set_process(active)
	if active:
		_world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	elif _since > 0.0:
		_world.render_target_update_mode = SubViewport.UPDATE_DISABLED
