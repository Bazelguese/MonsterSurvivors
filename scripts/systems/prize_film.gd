class_name PrizeFilm
extends FieldFilm
## Un premio delle roccaforti girato accanto alla sua luce: un pezzo del regista delle carte (CardScene). Il domatore
## tende la mano verso la colonna, chi si guarda viene avanti, gli altri aspettano dietro, al buio; dentro la luce si
## vede cosa darebbe il premio. Scelto chi, le mosse le prova sul campo (MoveTrial); alla fine la luce gli entra addosso.
## È solo da vedere: chi dà il premio è ZonesPrizes. Cosa si guarda lo dice la schermata con un PrizeLook.
## Progetto: docs/superpowers/specs/2027-01-02-premi-dove-si-gioca-design.md.

## ARRIVE: la telecamera ci sta andando; LOOK: si sceglie; TRY: prova una mossa; GIVE: la luce è sua; DONE: dato.
enum Beat { ARRIVE, LOOK, TRY, GIVE, DONE }

var _config: PrizeFilmConfig
var _beat: Beat = Beat.ARRIVE
var _clock: float = 0.0
var _look: PrizeLook
var _home: Vector2 = Vector2.ZERO
var _man: Vector2 = Vector2.ZERO
var _turn: float = 0.0
var _glow: PrizeGlow = PrizeGlow.new()
var _shown: float = 0.0
var _shake: float = 0.0
var _dawn: float = 0.0
var _cheered: bool = false
# La squadra: può stare in piedi attorno; quanto è grande ognuno, chi è a terra, chi passa sull'acqua, chi è in riserva,
# chi ha i posti delle mosse pieni.
var _can: bool = false
var _sizes: PackedVector2Array = PackedVector2Array()
var _down: PackedByteArray = PackedByteArray()
var _floats: PackedByteArray = PackedByteArray()
var _out: PackedByteArray = PackedByteArray()
var _full: PackedByteArray = PackedByteArray()
# Il domatore era in sella; è già tutto al suo posto vero; da quanto è stato chiamato chi si guarda.
var _rides: bool = false
var _settled: bool = false
var _veiled: bool = false
var _called_for: float = 0.0


func _init(scene: CardScene, config: PrizeFilmConfig) -> void:
	_scene = scene
	_config = config


func on_circle_told(can: bool, sizes: PackedVector2Array, down: PackedByteArray, floats: PackedByteArray, out: PackedByteArray, full: PackedByteArray, rides: bool) -> void:
	_can = can
	_rides = rides
	_sizes = sizes
	_down = down
	_floats = floats
	_out = out
	_full = full


## Falso se qui non si può girare: il domatore è in sella a un disegno.
func start(look: PrizeLook) -> bool:
	_can = false
	_scene.circle_wanted.emit(_config)
	if not _can:
		return false
	_on = true
	_look = look
	_home = look.at
	_beat = Beat.ARRIVE
	_clock = 0.0
	_shake = 0.0
	_dawn = 0.0
	_cheered = false
	_settled = false
	_glow = PrizeGlow.new()
	_glow.at = _home
	_glow.tint = look.tint
	_glow.wide = _config.thin
	_scene.hold_cast(_cast_of(look.monster))
	_find()
	_scene.circle_placed.emit(_seats(_turn), _home, _turn)
	_call()
	_offer_hand()
	_scene.prize_ready_changed.emit(false)
	return true


## Un'altra scelta, o un'altra pagina.
func watch(look: PrizeLook) -> void:
	if _beat == Beat.GIVE or _beat == Beat.DONE:
		return
	_look = look
	if look.page == PrizeLook.Page.MOVES:
		if _beat != Beat.TRY:
			_scene.circle_tried.emit(look.monster)
		_beat = Beat.TRY
		_scene.trial().watch_creature(_cast_of(look.monster), look.line, look.stage, look.move, _man)
		return
	if _beat == Beat.TRY:
		_stop_trying()
		_beat = Beat.LOOK
	_call()


## Scelto: la luce gli entra addosso. Chi ha i posti delle mosse pieni deve prima dire quale lascia.
func give() -> void:
	if _beat == Beat.TRY:
		_stop_trying()
	_beat = Beat.GIVE
	# Chi è appena stato chiamato sta ancora arrivando.
	_clock = minf(_called_for - _config.walk_seconds, 0.0)
	_shown = 0.0
	if _look.page == PrizeLook.Page.MOVES and _full[_look.monster] == 1:
		_end_giving()
		return
	_shake = 1.0
	_scene.sound_wanted.emit(_config.give_sound)
	_scene.go_to(_view(_turn), _config.near_speed)
	# Provando una mossa la folla era tornata.
	_open_view()


## Non si aspetta.
func hurry() -> void:
	if _beat == Beat.ARRIVE:
		_begin_looking()
	elif _beat == Beat.GIVE:
		_end_giving()


## Finito. Telecamera e squadra le rimette a posto il regista.
func stop() -> void:
	if not _on:
		return
	_on = false
	if _scene.trial().is_on():
		_scene.end_trial_look()
	_scene.prize_lit.emit(null)
	settle()
	_scene.hand_offered.emit(false)
	_scene.tamer_lit.emit(Color.WHITE, 0.0)


## Domatore e mostri sono davvero dove li si vede: quando si torna a giocare, o comincia un'altra scena, niente salta.
func settle() -> void:
	if _settled:
		return
	_settled = true
	if not _rides:
		_scene.tamer_put.emit(_man)
	_scene.circle_settled.emit()


# --- Per le prove ---

func beat() -> Beat:
	return _beat


func man() -> Vector2:
	return _man


func home() -> Vector2:
	return _home


func glow() -> PrizeGlow:
	return _glow


func shown_look() -> PrizeLook:
	return _look


## Dove viene avanti il mostro monster.
func front_of(monster: int) -> Vector2:
	return _spot(_front(monster), _turn)


# --- I momenti ------------------------------------------------------------------------------------

func _begin_looking() -> void:
	_beat = Beat.LOOK
	_scene.prize_ready_changed.emit(true)


# Chi si guarda viene avanti, e nella luce compare cosa gli darebbe.
func _call() -> void:
	_scene.circle_called.emit(_look.monster, front_of(_look.monster), _look.can)
	_shown = 0.0
	_called_for = 0.0
	_scene.go_to(_view(_turn), _config.speed if _beat == Beat.ARRIVE else _config.near_speed)
	_open_view()


# La folla e le piante davanti alla luce non si vedono.
func _open_view() -> void:
	_frame(PackedVector2Array([_spot(Vector2(-2.2, 0.0), _turn), _spot(Vector2(2.4, -2.0), _turn)]), 2.2, _config.clear, _config.front_gap, _config.part_radius)


func _stop_trying() -> void:
	_scene.end_trial_look()
	_scene.circle_tried.emit(-1)
	_offer_hand()


func _offer_hand() -> void:
	_scene.watch_wanted.emit(_ground(_home, 0.9), _man - _scene.tamer_spot())
	_scene.hand_offered.emit(true)


func _veil(active: bool) -> void:
	if _veiled != active:
		_veiled = active
		_scene.circle_veiled.emit(active)


func _end_giving() -> void:
	_veil(false)
	_beat = Beat.DONE
	_scene.hand_prize()


# --- Il tempo ---------------------------------------------------------------------------------------

func advance(delta: float) -> void:
	_clock += delta
	_called_for += delta
	if _beat == Beat.ARRIVE and _clock >= _config.arrive_seconds:
		_begin_looking()
	_shown = move_toward(_shown, 1.0, delta / _config.figure_seconds)
	_shake = maxf(_shake - delta / _config.shake_seconds, 0.0)
	_dawn = move_toward(_dawn, _config.dawn if _beat == Beat.GIVE else 0.0, delta / 0.4)
	_glow.ring = Vector2.INF
	_glow.ring_power = 0.0
	_glow.gestures = [] as Array[TechniqueData]
	if _beat == Beat.GIVE:
		_step_giving()
		if not _on:
			return
	else:
		_step_light(delta)
	_scene.tamer_lit.emit(_look.tint, _config.tamer_light)
	_scene.prize_lit.emit(_glow)


func _step_light(delta: float) -> void:
	var tries: bool = _beat == Beat.TRY
	var wide: float = _config.trial_wide if tries else (_config.wide if _look.ghost_stage >= 0 else _config.thin)
	_glow.wide = lerpf(_glow.wide, wide, 1.0 - exp(-7.0 * delta))
	_glow.power = move_toward(_glow.power, _config.trial_power if tries else 1.0, delta / 0.5)
	_glow.line = null
	if tries:
		return
	if _look.page == PrizeLook.Page.PLACE:
		_glow.ring = _ring()
		_glow.ring_power = _shown if _look.can else _shown * 0.3
	elif _look.ghost_stage >= 0:
		_glow.line = _look.line
		_glow.stage = _look.ghost_stage
		_glow.figure_at = _spot(_config.figure_place, _turn)
		_glow.figure_size = 1.0
		_glow.figure_shown = smoothstep(0.0, 1.0, _shown)
		_glow.looks_right = true
		_glow.ahead = 0.0
		_glow.gestures = _look.gestures


# La luce corre da lui: prima quello che si vedeva dentro, poi lui stesso è tutto di luce, e la luce cala.
func _step_giving() -> void:
	var run: float = clampf(_clock / _config.enter_seconds, 0.0, 1.0)
	_glow.power = 1.0 - run
	_glow.wide = lerpf(_config.wide, 0.1, run)
	var left: float = 1.0 - clampf((_clock - _config.enter_seconds) / _config.filled_seconds, 0.0, 1.0)
	_glow.line = null
	if _look.page == PrizeLook.Page.PLACE:
		_glow.ring = _ring()
		_glow.ring_power = 1.0 + run * left
	if _look.monster >= 0 and run > 0.55 and left > 0.0:
		_glow.line = _look.line
		_glow.stage = _look.stage
		_glow.figure_at = front_of(_look.monster)
		_glow.figure_size = 1.0
		_glow.figure_shown = minf((run - 0.55) / 0.45, 1.0) if run < 1.0 else minf(left * 3.0, 1.0)
		_glow.looks_right = false
		_glow.ahead = 0.12
		_veil(_glow.figure_shown >= 1.0)
	elif _look.page == PrizeLook.Page.WHO and _look.ghost_stage >= 0 and run <= 0.55:
		_glow.line = _look.line
		_glow.stage = _look.ghost_stage
		_glow.figure_at = _spot(_config.figure_place, _turn).lerp(front_of(_look.monster), run * run * 2.0)
		_glow.figure_size = 1.0 - run * 0.5
		_glow.figure_shown = 1.0
	if left <= 0.0:
		_veil(false)
	if left <= 0.0 and not _cheered and _look.monster >= 0:
		_cheered = true
		_scene.circle_cheered.emit(_look.monster)
	var evolves: bool = _look.page == PrizeLook.Page.WHO and _look.ghost_stage > _look.stage
	if _clock >= (_config.evolve_at if evolves else _config.give_seconds):
		_end_giving()


func darkness() -> float:
	if _scene.trial().is_on():
		return _scene.trial_config.darkness
	return _config.dark * (1.0 - _dawn)


func dawn() -> float:
	return _dawn


func jolt(seconds: float) -> Vector3:
	return shaken(seconds, _config.shake * _shake * _shake)


func sway() -> Vector2:
	return _config.sway


func shine(spots: PackedVector3Array, glows: PackedVector3Array) -> void:
	spots[0] = Vector3(_home.x, _home.y, _config.glow_reach)
	glows[0] = Vector3(_look.tint.r, _look.tint.g, _look.tint.b) * _config.glow


# --- I posti e la vista -----------------------------------------------------------------------------

func _spot(place: Vector2, turn: float) -> Vector2:
	return _home + CameraConfig.turn_ground(place, turn)


func _size(monster: int) -> Vector2:
	return _sizes[monster] if monster >= 0 and monster < _sizes.size() else Vector2.ONE * 1.2


func _front(monster: int) -> Vector2:
	return Vector2(maxf(_config.nearest, _config.beside + _size(monster).x * 0.5), _config.front)


func _ring() -> Vector2:
	return front_of(_look.monster) if _look.in_field else _spot(_config.ring_behind, _turn)


# Un posto a testa: prima chi è in campo.
func _seats(turn: float) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	out.resize(_sizes.size())
	var large: float = _config.seat_fits
	for i: int in _sizes.size():
		if _out[i] == 0:
			large = maxf(large, minf(_sizes[i].x, _config.widest))
	var next: int = 0
	for is_out: int in 2:
		for i: int in _sizes.size():
			if _out[i] == is_out:
				var place: Vector2 = _config.seats[mini(next, _config.seats.size() - 1)]
				next += 1
				out[i] = _spot(Vector2(place.x * large / _config.seat_fits, place.y), turn)
	return out


func _cast_of(monster: int) -> CardCast:
	var cast: CardCast = CardCast.new()
	cast.kind = CardCast.Kind.MONSTER
	cast.at = front_of(monster)
	cast.size = _size(monster)
	if monster >= 0 and monster < _sizes.size():
		cast.who = PackedInt32Array([monster])
		cast.can_act = _down[monster] == 0
		cast.floats = _floats[monster] == 1
	return cast


# Da che parte guardare la luce: lui a sinistra e chi viene avanti a destra, senza niente davanti.
func _find() -> void:
	var from: float = _scene.shown_turn()
	var boxes: Array[Transform3D] = _scene.boxes_near(_ground(_home, 0.6), 12.0)
	var solids: PackedVector3Array = SightLine.around(_home, 10.0, PackedVector3Array(), _scene.terrain, _scene.map_shape)
	var largest: int = -1
	for i: int in _sizes.size():
		if _out[i] == 0 and (largest < 0 or _sizes[i].x > _sizes[largest].x):
			largest = i
	var least: float = INF
	for n: int in _config.ways:
		var off: float = _config.way_step * ceili(n * 0.5) * (1.0 if n % 2 == 0 else -1.0)
		var turn: float = from + off
		var him: Vector2 = _spot(_config.man, turn)
		var cost: float = absf(off) * _config.turn_weight + him.distance_to(_scene.tamer_spot()) * _config.walk_weight
		if cost >= least:
			continue
		var front: Vector2 = _spot(_front(largest), turn)
		for at: Vector2 in [him, front] as Array[Vector2]:
			cost += _stuck(at, boxes) * _config.blocked_weight + absf(_ground(at).y - _ground(_home).y) * _config.steep_weight
		for at: Vector2 in _seats(turn):
			cost += _stuck(at, boxes) * _config.seat_weight
		var eye: Vector3 = CardScene.eye_of(_view_of(turn, 0.0, largest))
		var points: PackedVector3Array = PackedVector3Array()
		for high: float in [0.25, 1.0, 1.7] as Array[float]:
			for at: Vector2 in [him, _home, front] as Array[Vector2]:
				points.append(_ground(at, high))
		cost += SightLine.boxed(eye, points, boxes) * _config.solid_weight
		cost += SightLine.hidden(eye, _ground(_home, 0.7), _scene.terrain, _scene.map_shape, solids) * _config.hidden_weight
		if cost < least:
			least = cost
			_turn = turn
			_man = him


func _view(turn: float) -> CardScene.View:
	var share: float = float(_look.index) / maxi(_look.count - 1, 1)
	return _view_of(turn, lerpf(_config.lean.x, _config.lean.y, share), _look.monster)


func _view_of(turn: float, lean: float, monster: int) -> CardScene.View:
	var size: Vector2 = _size(monster)
	var half: float = tan(deg_to_rad(_config.lens * 0.5)) * _scene.aspect()
	var right: float = _front(monster).x + minf(size.x, _config.widest) * 0.5
	var left: float = _config.man.x - 0.45
	var tall: float = size.y
	if _look.ghost_stage >= 0 and _look.line != null and _look.ghost_stage < _look.line.stages.size():
		tall = maxf(tall, minf(_look.line.stages[_look.ghost_stage].sprite_size * 0.9, _config.figure_most.y))
	var distance: float = minf(maxf(_config.distance * maxf(1.0, tall / _config.fits), (right - left) * 0.5 / half * 1.08), _config.farthest)
	var side: float = maxf(_config.look.x, (right + left) * 0.5)
	# Su un pendio si guarda a metà fra i due, se no uno dei due esce.
	var rise: float = (_ground(_spot(_config.man, turn)).y + _ground(_spot(_front(monster), turn)).y) * 0.5 - _ground(_spot(Vector2(side, 0.0), turn)).y
	return _make_view(_ground(_spot(Vector2(side, 0.0), turn), rise + _config.look.y * distance / _config.distance), _config.tilt, turn + lean, distance, _config.lens, _config.look_up)
