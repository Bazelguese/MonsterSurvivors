class_name PactFilm
extends RefCounted
## Il patto girato dove si gioca: un pezzo del regista delle carte (CardScene), che gli presta telecamera e segnali.
## Il prezzo: lei e il domatore, e uno strappo che le passa dentro. Scelto il prezzo è libera; poi la passiva (se è
## rara), chi lasci, e le mosse, che prova lei (MoveTrial). È solo da vedere: le regole sono di PactSystem, e finché il
## patto non è stretto non è successo niente. Cosa si guarda lo dice la schermata con un PactLook.
## Progetto: docs/superpowers/specs/2027-01-02-patto-dove-si-gioca-design.md.

## ARRIVE: la telecamera ci sta andando; PRICE: strappata; FREE: si libera; PAGE: una pagina dopo; LEAVE: uno se ne va.
enum Beat { ARRIVE, PRICE, FREE, PAGE, LEAVE }

const SCREEN: Vector2 = Vector2(1920.0, 1080.0)

var _scene: CardScene
var _config: PactFilmConfig
var _on: bool = false
var _beat: Beat = Beat.ARRIVE
var _clock: float = 0.0
var _look: PactLook
var _cast: CardCast
var _home: Vector2 = Vector2.ZERO
var _man: Vector2 = Vector2.ZERO
# Da che parte si guarda al prezzo, e da che parte è la fila.
var _turn: float = 0.0
var _is_ready: bool = false
var _freed: bool = false
var _named: bool = false
# Lo strappo: dove passa, fin dove è sceso, quanto è già corso via, quanto pesano le tinte, quanto trema.
var _cut: float = 960.0
var _tip: float = 0.0
var _tip_to: float = 0.0
var _gone: float = 0.0
var _force: float = 0.0
var _jolt: float = 0.0
var _torn_for: float = 0.0
var _points: PackedVector2Array = PackedVector2Array()
var _eye: Vector3 = Vector3.INF
var _rim: Vector3 = Vector3.INF
var _shake: float = 0.0
var _dawn: float = 0.0
var _light: Color = Color.WHITE
var _light_share: float = 0.0
# La fila: di quanto ognuno sta di lato, quanto è alto il più alto, i loro posti.
var _can_row: bool = false
var _sides: PackedFloat32Array = PackedFloat32Array()
var _tallest: float = 1.0
var _in_row: bool = false
var _crowd: PackedVector2Array = PackedVector2Array()


func _init(scene: CardScene, config: PactFilmConfig) -> void:
	_scene = scene
	_config = config


func is_on() -> bool:
	return _on


## C'è la creatura? Si chiede prima di mettere in posa chiunque.
func finds(elite: int) -> bool:
	_cast = null
	_scene.creature_wanted.emit(elite)
	return _cast != null


## Falso se qui non si può girare: il domatore è in sella a un disegno.
func start(look: PactLook) -> bool:
	_can_row = false
	_scene.row_wanted.emit(PackedInt32Array(), _config)
	if not _can_row:
		_scene.creature_wanted.emit(-1)
		return false
	_scene.hold_cast(_cast)
	_on = true
	_look = look
	_home = _cast.at
	_freed = false
	_named = false
	_gone = 0.0
	_force = 0.0
	_dawn = 0.0
	_light = look.light
	_light_share = 0.0
	_in_row = false
	_say_ready(false)
	_find_price()
	_arrive()
	return true


## Un'altra scelta, o un'altra pagina.
func watch(look: PactLook) -> void:
	var was: PactLook = _look
	_look = look
	if look.page == PactLook.Page.PRICE:
		if was.page == PactLook.Page.PRICE:
			_show_price()
			_jolt = 1.0
		else:
			_go_back()
	elif _beat == Beat.FREE or _beat == Beat.LEAVE:
		return  # ci si arriva quando ha finito
	elif not _freed:
		_set_free()
	elif was.page == PactLook.Page.LEAVE and look.page == PactLook.Page.MOVES:
		_beat = Beat.LEAVE
		_clock = 0.0
		_say_ready(false)
		_scene.row_left.emit(was.index)
	else:
		_enter(was.page != look.page)


## Non si aspetta: quello che si stava guardando finisce adesso.
func hurry() -> void:
	match _beat:
		Beat.ARRIVE:
			_rip()
		Beat.FREE:
			_scene.creature_freed.emit(true, true)
			_end_free()
		Beat.LEAVE:
			_enter(true)


## Il patto è stretto, o rifiutato. Telecamera, squadra e domatore li rimette a posto il regista.
func stop() -> void:
	if not _on:
		return
	_on = false
	_points = PackedVector2Array()
	_scene.torn.emit(_points, 0.0, 0.0, _look.tones, 0.0)
	_scene.pact_named.emit("", _look.tones)
	_scene.hand_offered.emit(false)
	_scene.tamer_lit.emit(Color.WHITE, 0.0)
	_scene.creature_wanted.emit(-1)


func on_creature_told(cast: CardCast) -> void:
	_cast = cast


func on_eye_told(eye: Vector3, rim: Vector3) -> void:
	_eye = eye
	_rim = rim


func on_row_told(can: bool, sides: PackedFloat32Array, tallest: float) -> void:
	_can_row = can
	_sides = sides
	_tallest = tallest


func on_crowd_told(places: PackedVector2Array) -> void:
	_crowd = places


# --- Per le prove ---

func beat() -> Beat:
	return _beat


func is_freed() -> bool:
	return _freed


## I sei punti dello strappo (vuoto = non c'è), e fin dove è sceso.
func tear_points() -> PackedVector2Array:
	return _points


func tip() -> float:
	return _tip


func eye_on_screen() -> Vector2:
	return _on_screen(_eye)


func man() -> Vector2:
	return _man


func shown_look() -> PactLook:
	return _look


# --- I momenti ------------------------------------------------------------------------------------

func _arrive() -> void:
	_beat = Beat.ARRIVE
	_clock = 0.0
	_tip = 0.0
	_tip_to = 0.0
	_torn_for = 0.0
	_scene.creature_led.emit(_home + (_home - _man), true)
	_show_price()
	_scene.watch_wanted.emit(TerrainData.ground(_scene.terrain, _home, 0.5), _man - _scene.tamer_spot())
	_scene.hand_offered.emit(true)


# Si strappa, e adesso si può leggere.
func _rip() -> void:
	_beat = Beat.PRICE
	_tip_to = 1.0
	_gone = 0.0
	_shake = 1.0
	_scene.sound_wanted.emit(_config.tear_sound)
	_say_ready(true)


# Si torna al prezzo: è di nuovo corrotta, e lo strappo ricompare.
func _go_back() -> void:
	_leave_page()
	_say_ready(false)
	if _named:
		_scene.pact_named.emit("", _look.tones)
	_freed = false
	_named = false
	_scene.creature_freed.emit(false, true)
	_arrive()


func _set_free() -> void:
	_beat = Beat.FREE
	_clock = 0.0
	_freed = true
	_named = false
	_shake = 1.0
	_say_ready(false)
	_scene.creature_freed.emit(true, false)


func _end_free() -> void:
	_named = false
	_gone = 1.0
	_scene.pact_named.emit("", _look.tones)
	_enter(true)


# La pagina dopo: la passiva, chi lasci, le mosse.
func _enter(is_new: bool) -> void:
	_beat = Beat.PAGE
	if is_new:
		_leave_page()
		_scene.creature_led.emit(_man, false)
	match _look.page:
		PactLook.Page.PASSIVE:
			_scene.go_to(_close_view(_turn + _pick(_config.passive_turns, _look.index), _config.passive_x, _config.look_up), _config.near_speed)
		PactLook.Page.LEAVE:
			if is_new:
				_line_up()
			_scene.row_lit.emit(_look.index)
			_scene.go_to(_row_view(_turn, _sides[_look.index]), _config.near_speed)
		PactLook.Page.MOVES:
			_scene.trial().watch_creature(_cast, _look.line, _cast.stage, _look.move, _man)
	_say_ready(true)


func _leave_page() -> void:
	if _scene.trial().is_on():
		_scene.end_trial_look()
	if _in_row:
		_in_row = false
		_scene.row_wanted.emit(PackedInt32Array(), _config)
		_scene.creature_shown.emit(true)
		_find_price()
	_scene.creature_led.emit(_man, false)
	_scene.watch_wanted.emit(TerrainData.ground(_scene.terrain, _home, 0.5), _man - _scene.tamer_spot())
	_frame(PackedVector2Array([_home, _home]), 0.6, 1.4, -1.0)


func _say_ready(ready: bool) -> void:
	if ready or _is_ready or _beat == Beat.ARRIVE:
		_is_ready = ready
		_scene.pact_ready_changed.emit(ready)


# --- Il tempo ---------------------------------------------------------------------------------------

## Un passo, a tempo vero, prima che la telecamera si muova.
func advance(delta: float) -> void:
	_clock += delta
	match _beat:
		Beat.ARRIVE:
			if _clock >= _config.arrive_seconds:
				_rip()
		Beat.FREE:
			if not _named and _clock >= _config.name_after:
				_named = true
				_scene.pact_named.emit(_look.name, _look.tones)
			if _clock - delta < _config.gone_seconds * 0.4 and _clock >= _config.gone_seconds * 0.4:
				_scene.creature_led.emit(_man, false)
				_scene.go_to(_close_view(_turn, _config.free_x, 0.0), _config.speed)
				_frame(PackedVector2Array([_home, _home]), 0.6, 1.4, -1.0)
			if _clock >= _config.free_seconds:
				_end_free()
		Beat.LEAVE:
			if _clock >= _config.leave_seconds:
				_enter(true)
	var wants_dawn: bool = _beat == Beat.FREE and _named
	_dawn = move_toward(_dawn, 1.0 if wants_dawn else 0.0, delta / _config.dawn_seconds)
	_shake = maxf(_shake - delta / _config.shake_seconds, 0.0)
	_light = _light.lerp(_look.light, 1.0 - exp(-6.0 * delta))
	var share: float = {Beat.FREE: 0.0, Beat.LEAVE: 0.0}.get(_beat, _config.price_light if _look.page == PactLook.Page.PRICE else _config.row_light)
	_light_share = move_toward(_light_share, share, delta / 0.3)
	_scene.tamer_lit.emit(_light, _light_share)
	_step_tear(delta)


func darkness() -> float:
	if _scene.trial().is_on():
		return _scene.trial_config.darkness
	if _beat == Beat.FREE:
		return 0.0
	return _config.price_dark if _look.page == PactLook.Page.PRICE else _config.page_dark


func dawn() -> float:
	return _dawn


func jolt(seconds: float) -> Vector3:
	return Vector3(sin(seconds * 71.0), sin(seconds * 83.0 + 1.0), 0.0) * _config.shake * _shake * _shake


func shine(spots: PackedVector3Array, glows: PackedVector3Array) -> void:
	spots[0] = Vector3(_home.x, _home.y, _config.glow_reach)
	glows[0] = Vector3(_light.r, _light.g, _light.b) * _config.glow * _light_share


# --- Lo strappo -------------------------------------------------------------------------------------

func _step_tear(delta: float) -> void:
	_tip = move_toward(_tip, _tip_to, delta / _config.tear_seconds)
	if _freed:
		_gone = move_toward(_gone, 1.0, delta / _config.gone_seconds)
	_force = move_toward(_force, 1.0 if _tip > 0.0 and _gone < 1.0 else 0.0, delta / _config.force_seconds)
	_jolt = maxf(_jolt - delta / _config.jolt_seconds, 0.0)
	_torn_for += delta
	# Passa dove deve prima ancora di vedersi, poi la segue piano.
	var wanted: float = _find_cut()
	_cut = wanted if _tip <= 0.0 else lerpf(_cut, wanted, 1.0 - exp(-_config.follow * delta))


## Dopo che la telecamera si è mossa: i punti di adesso, a tutti quelli che ne hanno bisogno.
func tear() -> void:
	_scene.eye_wanted.emit()
	if _tip <= 0.0 or (_gone >= 1.0 and _force <= 0.0):
		if not _points.is_empty():
			_points = PackedVector2Array()
			_scene.torn.emit(_points, 0.0, 0.0, _look.tones, 0.0)
		return
	_points = PackedVector2Array()
	for point: Vector2 in PactBackdrop.RIP:
		_points.append(Vector2(_cut + point.x * (1.0 + _jolt * 0.9) - _gone * _gone * 2300.0, point.y))
	_scene.torn.emit(_points, _tip, _force, _look.tones, _torn_for)
	var way: Basis = Basis(Vector3.UP, deg_to_rad(_scene.shown_turn()))
	_scene.wall_placed.emit(Transform3D(way, TerrainData.ground(_scene.terrain, _home)))


# Appena oltre il suo occhio più grande, che così resta rosso.
func _find_cut() -> float:
	if not _eye.is_finite():
		return _cut
	var at: Vector2 = _on_screen(_eye)
	var wide: float = at.distance_to(_on_screen(_rim))
	# Un occhio enorme si prende quasi tutta la faccia: lo strappo gli passa più vicino.
	return clampf(at.x + wide + _config.eye_room * clampf(1.6 - wide / 60.0, 0.2, 1.0) - PactBackdrop.bend(at.y), _config.cut_least, _config.cut_most)


func _on_screen(at: Vector3) -> Vector2:
	var camera: Camera3D = _scene.get_viewport().get_camera_3d()
	if camera == null or not at.is_finite():
		return Vector2.ZERO
	return camera.unproject_position(at) / _scene.get_viewport().get_visible_rect().size * SCREEN


# --- Le viste ---------------------------------------------------------------------------------------

# Da che parte guardarli: lei a sinistra e lui a destra, senza niente davanti, e con la folla dietro di lei.
func _find_price() -> void:
	_scene.crowd_wanted.emit()
	var from: float = _scene.shown_turn()
	var boxes: Array[Transform3D] = _scene.boxes_near(TerrainData.ground(_scene.terrain, _home, 0.6), 12.0)
	var solids: PackedVector3Array = SightLine.around(_home, 10.0, PackedVector3Array(), _scene.terrain, _scene.map_shape)
	var least: float = INF
	for n: int in _config.ways:
		var off: float = _config.way_step * ceili(n * 0.5) * (1.0 if n % 2 == 0 else -1.0)
		var cost: float = absf(off) * _config.turn_weight
		if cost >= least:
			continue
		var turn: float = from + off
		var at: Vector2 = _man_at(turn)
		cost += _stuck(at, boxes) + absf(_rise(at)) * _config.steep_weight
		var eye: Vector3 = CardScene.eye_of(_price_view(turn, at, 0.0))
		var middle: Vector3 = TerrainData.ground(_scene.terrain, _home, maxf(_cast.size.y * 0.5, 0.5))
		var points: PackedVector3Array = PackedVector3Array([middle, TerrainData.ground(_scene.terrain, _home, 0.2)])
		for high: float in [0.3, 1.0, 1.7] as Array[float]:
			points.append(TerrainData.ground(_scene.terrain, at, high))
		cost += SightLine.boxed(eye, points, boxes) * _config.solid_weight + SightLine.hidden(eye, middle, _scene.terrain, _scene.map_shape, solids) * _config.hidden_weight
		# Dietro ci deve essere posto: una pietra addosso coprirebbe il fondale, e la folla.
		var far: Vector2 = CameraConfig.turn_ground(Vector2(0.0, -4.5), turn)
		for from_at: Vector2 in [_home, at, _home.lerp(at, 0.5), _home * 2.0 - at] as Array[Vector2]:
			cost += SightLine.boxed(TerrainData.ground(_scene.terrain, from_at, 1.0), PackedVector3Array([TerrainData.ground(_scene.terrain, from_at + far, 1.0)]), boxes) * _config.backed_weight
		cost += MoveTrial.toward(_home, at, _crowd, _config.crowd_near) * _config.crowd_side_weight - _behind(turn) * 0.05
		if cost < least:
			least = cost
			_turn = turn
			_man = at


# Quanti nemici si vedono dietro di lei, dal lato ancora corrotto (al più sei).
func _behind(turn: float) -> int:
	var count: int = 0
	for at: Vector2 in _crowd:
		var off: Vector2 = CameraConfig.turn_ground(at - _home, -turn)
		if off.y < -1.5 and off.y > -11.0 and off.x < 0.5 and off.x > off.y * 0.8 - 1.0:
			count += 1
			if count == 6:
				break
	return count


func _man_at(turn: float) -> Vector2:
	var gap: float = maxf(_config.apart, _cast.size.x * 0.5 + _config.elbow)
	return _home + CameraConfig.turn_ground(Vector2.from_angle(deg_to_rad(_config.lean)) * gap, turn)


# Di quanto il terreno sotto di lui è più alto che sotto di lei.
func _rise(at: Vector2) -> float:
	return TerrainData.ground(_scene.terrain, at).y - TerrainData.ground(_scene.terrain, _home).y


# Lì non ci può stare nessuno: dentro una pietra, o dove non si cammina.
func _stuck(at: Vector2, boxes: Array[Transform3D]) -> float:
	var feet: Vector3 = TerrainData.ground(_scene.terrain, at, 0.15)
	var cost: float = SightLine.boxed(feet + Vector3.UP * 1.7, PackedVector3Array([feet]), boxes) * _config.blocked_weight
	if _scene.map_shape != null and not _scene.map_shape.is_free(at, false):
		cost += _config.blocked_weight
	return cost


func _show_price() -> void:
	var k: int = _look.index
	_scene.go_to(_price_view(_turn + _pick(_config.price_turns, k), _man, _pick(_config.price_closer, k)), _config.speed if _beat == Beat.ARRIVE else _config.near_speed)
	_frame(PackedVector2Array([_home + (_home - _man) * 0.7, _man]), 1.2, 2.3, -2.6)


func _pick(list: PackedFloat32Array, k: int) -> float:
	return list[k % list.size()] if not list.is_empty() else 0.0


func _price_view(turn: float, at: Vector2, closer: float) -> CardScene.View:
	# Più è grossa più si sta lontani, perché ci stiano tutti e due.
	var span: float = _cast.size.x * 0.5 + _home.distance_to(at)
	var room: float = maxf(1.0, maxf(span / _config.price_fits.x, _cast.size.y / _config.price_fits.y))
	var distance: float = (_config.price_distance - closer) * room
	# Su un pendio si guarda un po' più in alto, o in basso: la testa di lui non deve uscire.
	var high: float = _config.price_look.y * lerpf(1.0, room, 0.5) + _rise(at) * (_config.price_rise + _config.price_look.x - 1.0)
	return _make_view(TerrainData.ground(_scene.terrain, at.lerp(_home, _config.price_look.x), high), _config.price_tilt, turn, distance, _config.look_up)


# Lei da vicino, in quel punto dello schermo.
func _close_view(turn: float, x: float, up: float) -> CardScene.View:
	var distance: float = _config.free_distance * maxf(1.0, maxf(_cast.size.y, _cast.size.x * 0.62) / _config.free_fits)
	if up > 0.0:
		distance *= 1.25
	var half: float = tan(deg_to_rad(_config.lens * 0.5))
	var way: Basis = Basis(Vector3.UP, deg_to_rad(turn))
	return _make_view(TerrainData.ground(_scene.terrain, _home, _cast.size.y * 0.5) + way.x * 2.0 * distance * half * _scene.aspect() * (0.5 - x), _config.free_tilt, turn, distance, up)


func _make_view(look: Vector3, tilt: float, turn: float, distance: float, up: float) -> CardScene.View:
	var view: CardScene.View = CardScene.View.new()
	view.look = look - Vector3.UP * distance * tan(deg_to_rad(_config.lens * 0.5)) * 2.0 * up
	view.tilt = tilt
	view.turn = turn
	view.distance = distance
	view.lens = _config.lens
	return view


# Cosa si guarda: gli altri si fanno trasparenti davanti, erba e bandiere si aprono.
func _frame(points: PackedVector2Array, pad: float, clear: float, front_gap: float) -> void:
	_scene.trial_framed.emit(points, pad)
	_scene.front_cleared.emit(clear, front_gap)
	var goal: CardScene.View = _scene.goal()
	var way: Basis = Basis(Vector3.UP, deg_to_rad(goal.turn))
	_scene.part_grass(points[0].lerp(points[-1], 0.5), Vector2(way.z.x, way.z.z) * goal.distance * 1.1, _config.part_radius + points[0].distance_to(points[-1]) * 0.5)


# --- Chi lasci --------------------------------------------------------------------------------------

# Si guarda con gli occhi di lei: la fila sta dove c'è posto per tutti.
func _line_up() -> void:
	_in_row = true
	_scene.row_wanted.emit(_look.monsters, _config)
	_scene.creature_shown.emit(false)
	var from: float = _scene.shown_turn()
	var boxes: Array[Transform3D] = _scene.boxes_near(TerrainData.ground(_scene.terrain, _home, 0.6), 14.0)
	var solids: PackedVector3Array = SightLine.around(_home, 12.0, PackedVector3Array(), _scene.terrain, _scene.map_shape)
	var least: float = INF
	for n: int in _config.ways:
		var off: float = _config.way_step * ceili(n * 0.5) * (1.0 if n % 2 == 0 else -1.0)
		var cost: float = absf(off) * _config.turn_weight
		if cost >= least:
			continue
		var eye: Vector3 = CardScene.eye_of(_row_view(from + off, 0.0))
		var heads: PackedVector3Array = PackedVector3Array()
		for at: Vector2 in _spots(from + off):
			cost += _stuck(at, boxes)
			heads.append(TerrainData.ground(_scene.terrain, at, 0.2))
			heads.append(TerrainData.ground(_scene.terrain, at, 0.8))
		cost += SightLine.boxed(eye, heads, boxes) * _config.solid_weight
		cost += SightLine.hidden(eye, TerrainData.ground(_scene.terrain, _row_middle(from + off), 0.7), _scene.terrain, _scene.map_shape, solids) * _config.hidden_weight
		if cost < least:
			least = cost
			_turn = from + off
	var spots: PackedVector2Array = _spots(_turn)
	_scene.row_placed.emit(spots, _home, _turn)
	# Il domatore sta accanto a lei: da qui non si vede.
	_scene.watch_wanted.emit(TerrainData.ground(_scene.terrain, _row_middle(_turn), 0.6), _home - _away(_turn) * (_config.row_distance + 3.0) - _scene.tamer_spot())
	_scene.go_to(_row_view(_turn, _sides[_look.index]), _config.speed)
	_frame(PackedVector2Array([spots[0], spots[-1]]), 1.0, 1.7, -1.1)


func _away(turn: float) -> Vector2:
	return CameraConfig.turn_ground(Vector2.UP, turn)


func _row_middle(turn: float) -> Vector2:
	return _home + _away(turn) * _config.row_away


func _spots(turn: float) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for side: float in _sides:
		out.append(_row_middle(turn) + CameraConfig.turn_ground(Vector2(side, absf(side) * 0.12), turn))
	return out


func _row_view(turn: float, side: float) -> CardScene.View:
	var distance: float = _config.row_distance * maxf(1.0, _tallest / _config.row_fits)
	var seen: float = side - clampf(side * 0.55, -_config.row_off, _config.row_off)
	var look: Vector2 = _row_middle(turn) + CameraConfig.turn_ground(Vector2(seen, 0.5), turn)
	return _make_view(TerrainData.ground(_scene.terrain, look, 0.75 * maxf(1.0, _tallest / _config.row_fits)), _config.row_tilt, turn - clampf(side * _config.row_turn, -9.0, 9.0), distance, _config.look_up)
