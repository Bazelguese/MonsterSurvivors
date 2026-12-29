class_name DuelLeash
extends RefCounted
## "Al guinzaglio" (docs/superpowers/specs/2026-12-29-padrone-guinzaglio-design.md), l'attacco di chi prende qualcuno per
## la sciarpa e lo tira a sé: vista dal regista. Prima gli arriva addosso e prende la stoffa; poi, con un battito di
## palpebre, sta già lontano con la stoffa tesa sul pugno, e si sceglie chi interviene guardando da lì. A ogni colpo che
## va a segno chi è preso striscia verso di lui. Finito l'attacco molla, e nel nero sono tutti e due di nuovo al loro
## posto. Al buio la stoffa compare solo quando torna la luce: prima direbbe chi ha preso.
## Un mostro la sciarpa non ce l'ha: gli mette al collo la sua, che era del suo padrone (data/config/necks.tres).
## Come DuelCaptive è un pezzo del regista, non un sistema a parte. Vale per ogni attacco col gesto LEASH e ogni corpo che
## lo sa fare (BossModel.leashes). Numeri in data/config/duel_stage.tres, gruppo "Al guinzaglio"; le inquadrature sono
## contate da chi è preso, col boss davanti (look_at: di lato, in alto, verso il boss; turn: 0 = di fianco). Dove ci sono
## due inquadrature, la seconda è per chi sta a quattro zampe.

const NOBODY: int = -2
const TAMER: int = DuelStage.TAMER

## A che altezza sta il collo del domatore, e di quanto la stoffa parte davanti a lui (o dietro, quando la prende).
const NECK_UP: float = 0.05
const NECK_AHEAD: float = 0.13

var stage: DuelStage

var _on: bool = false
var _who: int = NOBODY
## Il posto di chi è preso, da lì verso il boss, e dove il boss sta piantato.
var _own: Vector3 = Vector3.ZERO
var _way: Vector3 = Vector3.FORWARD
var _spot: Vector3 = Vector3.ZERO
## Vero da quando le dita (o i denti) si sono chiuse sulla stoffa.
var _held: bool = false
## Quando arriva ogni strattone, quanti ne sono arrivati, di quanto lo trascina il prossimo, e fin dove la camera pensava di trovarlo.
var _impacts: PackedFloat32Array = PackedFloat32Array()
var _hits: int = 0
var _step: float = 0.0
var _planned: float = 0.0
## Sta ancora prendendola: la stoffa parte da dietro la nuca.
var _taking: bool = false
## Di quanto è stato trascinato, da dove e fin dove sta andando, e da quanto.
var _dragged: float = 0.0
var _from: float = 0.0
var _to: float = 0.0
var _since: float = INF
var _yanks: int = 0
## Quanto è molle la stoffa adesso e quanto deve esserlo, e quanto è sparita dopo che l'ha mollata.
var _sag: float = 0.0
var _sag_wanted: float = 0.0
var _gone: float = 0.0
var _let_go: bool = false
var _cloth: LeashCloth
var _neck: Vector4 = Vector4(0.5, 0.5, 0.3, 0.0)
var _bone: int = 0
## L'inquadratura dal pugno: si prende una volta, se no respirerebbe con lui.
var _fist: DuelShot
var _scene: int = 0


func _init(director: DuelStage) -> void:
	stage = director


## Un duello nuovo: niente resta di quello di prima.
func rest() -> void:
	_on = false
	_who = NOBODY
	_held = false
	_let_go = false
	_fist = null
	_cloth = null
	_scene += 1


## Vero se quest'attacco si fa così, con questo corpo.
func takes(attack: BossAttackData) -> bool:
	return attack != null and attack.gesture == BossAttackData.Gesture.LEASH and stage.boss_figure().model().leashes() and not stage.captive().is_on() and not stage.is_planted()


## Vero da quando prende qualcuno a quando è di nuovo al suo posto.
func is_on() -> bool:
	return _on


## Chi è preso (-1 = il domatore).
func who() -> int:
	return _who


## Di quanto è stato trascinato, in unità (per le prove).
func dragged() -> float:
	return _dragged


func cloth() -> LeashCloth:
	return _cloth


func _figure() -> DuelFigure:
	return stage.figure_of(_who)


func _low() -> bool:
	return stage.boss_figure().model().worn_body() > 0


# --- La prende ---

## Gli compare addosso, prende la stoffa, e un istante dopo è lontano, con la stoffa tesa.
func take(target: int) -> void:
	var config: DuelStageConfig = stage.numbers()
	_begin(target)
	_taking = true
	var near: Vector3 = _own + _way * _near() - _way.cross(Vector3.UP) * config.leash_beside
	_blink()
	stage.darken(config.leash_dark, 0.0)
	stage.alarm().hold_at(near)
	stage.boss_figure().leash(BossModel.GRASP, _neck_point() - _way.cross(Vector3.UP) * config.leash_beside, true)
	stage.clear_ground(target)
	var shot: DuelShot = _framed(config.leash_take_low if _low() else config.leash_take_shot)
	if target != TAMER:
		# I mostri sono bassi: la camera guarda più giù, e arretra.
		shot.look_at.y -= config.leash_take_down.x
		shot.distance *= config.leash_take_down.y
	_cut_to(shot)
	stage.look(config.pushed(shot, config.leash_push), config.leash_take * 1.2, target)
	stage.only(target, 0.0)
	_at(config.leash_grab, _grab)
	_at(config.leash_take, _stretch)
	stage.occupy(config.leash_take + config.leash_rest)


func _begin(target: int) -> void:
	_scene += 1
	_on = true
	_who = target
	_held = false
	_taking = false
	_let_go = false
	_gone = 0.0
	_dragged = 0.0
	_from = 0.0
	_to = 0.0
	_since = INF
	_yanks = 0
	_sag = 0.0
	_sag_wanted = 0.0
	_fist = null
	_own = stage.own_place(target)
	_spot = _spot_for(target)
	_way = _own.direction_to(_spot)
	if _cloth == null:
		_cloth = LeashCloth.new()
		_cloth.name = "Leash"
		stage.boss_figure().add_child(_cloth)
	_cloth.fade(0.0)
	_cloth.visible = false
	_cloth.dye(null)
	if target == TAMER:
		_cloth.dye(stage.scarf_of_tamer()[0], stage.scarf_of_tamer()[1])
	_cloth.ring_wide = 0.0
	if target != TAMER:
		_neck = stage.neck_of(target)
		_bone = stage.figure_of(target).bone_at(Vector2(_neck.x, _neck.y))


# Le dita si chiudono: da adesso la stoffa si vede.
func _grab() -> void:
	_held = true
	_cloth.visible = true
	_figure().jounce(stage.numbers().leash_nudge.x, stage.numbers().leash_nudge.y)
	stage.boss_called.emit(stage.numbers().leash_grab_sound)


# È già lontano, la stoffa tesa: si guarda dal suo pugno.
func _stretch() -> void:
	_blink()
	_stand_far()
	_cut_to(fist_view())
	stage.only(_who, 0.0)
	stage.boss_growled.emit()


func _stand_far() -> void:
	_taking = false
	_held = true
	_cloth.visible = true
	stage.alarm().hold_at(_spot)
	stage.boss_figure().leash(BossModel.LEASH_READY, _neck_point(), true)
	_lean_back(stage.numbers().leash_lean.x)
	advance(0.0)


## Al buio: quando torna la luce la stoffa è già tesa. La luce torna piano.
func appear(target: int) -> void:
	var config: DuelStageConfig = stage.numbers()
	_begin(target)
	_stand_far()
	_at(0.0, func() -> void: stage.darken(1.0, 0.0))
	_at(config.dark_shut + config.leash_unseen, func() -> void: stage.darken(config.leash_dark, config.leash_dawn))


# Da adesso, se intanto non è successo altro.
func _at(seconds: float, what: Callable) -> void:
	var scene: int = _scene
	stage.later(seconds, func() -> void:
		if scene == _scene:
			what.call())


# --- Tira ---

## Si è scelto chi interviene (o nessuno): si esce dal pugno, di fianco, dove si vedono lui e chi tiene.
func answered() -> void:
	_blink()
	_fist = null
	_cut_to(blow_view())
	stage.only(_who, 0.0)


## Partono gli strattoni: impacts = fra quanti secondi arriva ognuno, share = quanta parte di ognuno gli arriva. La
## camera si stringe con la distanza fra i due.
func pulls(impacts: PackedFloat32Array, share: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	if impacts.is_empty():
		return
	_impacts = impacts
	_hits = 0
	_planned = _dragged
	if config.flow == null:
		stage.camera().release()
		stage.look(_view_at(config.leash_drag * impacts.size() * share), impacts[-1], _who)
		return
	_follow(share)


# La camera va con lui: a ogni strattone che manca è dove sarà lui.
func _follow(share: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	var shots: Array[DuelShot] = []
	var times: PackedFloat32Array = PackedFloat32Array()
	var now: float = _impacts[_hits - 1] if _hits > 0 else 0.0
	_step = config.leash_drag * share
	if _hits > 0:
		shots.append(_view_at(_to))
		times.append(config.leash_drag_seconds)
	for k: int in range(_hits, _impacts.size()):
		shots.append(_view_at(_to + _step * (k - _hits + 1)))
		times.append(_impacts[k] - now + config.leash_follows)
	_planned = _to
	stage.camera().travel(shots, times, 0.0, true)


# Di fianco, quando lo ha trascinato di tanto.
func _view_at(dragged: float) -> DuelShot:
	var config: DuelStageConfig = stage.numbers()
	var near: DuelShot = _framed(config.leash_hoist_low if _low() else config.leash_hoist_shot)
	return DuelShot.between(blow_view(), near, clampf(dragged / (config.leash_drag * maxi(_impacts.size(), 1)), 0.0, 1.0))


## Uno strattone è arrivato. stopped = qualcuno l'ha fermato: la stoffa si allenta, e lui torna un po' indietro.
## share = quanta parte gliene arriva (0 = lo prende un altro).
func hit(stopped: bool, share: float) -> void:
	if not _held or _let_go:
		return
	var config: DuelStageConfig = stage.numbers()
	_from = _dragged
	_since = 0.0
	_yanked(stopped, share)
	_hits += 1
	_planned += _step
	# Non è andata come si pensava: la camera non deve correre avanti senza di lui.
	if _hits <= _impacts.size() and config.flow != null and absf(_planned - _to) > 0.05:
		_follow(0.0 if _holder() != null else share)


func _yanked(stopped: bool, share: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	if stopped:
		_to = maxf(_dragged - config.leash_slips, 0.0)
		_sag = config.leash_slack
		_sag_wanted = 0.0
		return
	_yanks += 1
	if _holder() != null or share <= 0.0:
		# Qualcuno la tiene in mezzo: lo strattone lo prende lui, chi è preso resta dov'è.
		_to = _dragged
		_cloth.hum = config.leash_hum
		_cloth.hum_time = 0.0
		stage.boss_called.emit(config.leash_yank_sound)
		return
	_to = minf(_dragged + config.leash_drag * share, _room())
	_sag_wanted = 0.0
	_cloth.hum = config.leash_hum
	_cloth.hum_time = 0.0
	stage.kick_ground(_figure().home + _figure().rush)
	stage.boss_called.emit(stage.numbers().leash_yank_sound)
	stage.circle_follows(_own + _way * _to)
	# Il collo parte per primo, poi i piedi tengono.
	_lean_back(-config.leash_jerk)
	_at(config.leash_drag_seconds * 0.4, _lean_back.bind(config.leash_lean.y if _yanks < 3 else config.leash_lean.z))


## Chi si è messo in mezzo strappa la stoffa, o va a terra chi era preso: la molla subito.
func loses(fighter: int) -> void:
	if _on and fighter == _who:
		_loosen()


## Finito l'attacco: la molla. Il resto lo fa il nero.
func over() -> void:
	if _on:
		_at(stage.numbers().leash_lets_go, _loosen)


func _loosen() -> void:
	if _let_go or not _held:
		return
	_let_go = true
	_sag_wanted = stage.numbers().leash_slack * 2.0
	_lean_back(0.0)


## È di nuovo al suo posto, e chi era preso anche.
func drop() -> void:
	if not _on:
		return
	_scene += 1
	_on = false
	_held = false
	_fist = null
	_figure().rush = Vector3.ZERO
	_lean_back(0.0)
	if _who == TAMER:
		(_figure() as DuelTamer).model().look_to(Vector3.INF)
	_cloth.points = PackedVector3Array()
	_cloth.ring_wide = 0.0
	_cloth.visible = false
	stage.boss_figure().let_captive_go()
	stage.darken(0.0, stage.numbers().leash_dawn)
	stage.only(DuelStage.EVERYONE, 0.0)
	_who = NOBODY
	stage.refresh_target()


func advance(delta: float) -> void:
	if not _on or _cloth == null:
		return
	var config: DuelStageConfig = stage.numbers()
	_since += delta
	# Lo strappo parte di colpo e poi frena, coi piedi che scavano.
	var share: float = 1.0 - pow(1.0 - clampf(_since / config.leash_drag_seconds, 0.0, 1.0), 3.0)
	_dragged = lerpf(_from, _to, share)
	_figure().rush = _way * _dragged
	stage.follow_target()
	if _who == TAMER and stage.figure_of(TAMER).fallen <= 0.0:
		(_figure() as DuelTamer).model().look_to(stage.eyes_point())
	if not _held:
		return
	_sag = lerpf(_sag, _sag_wanted, 1.0 - exp(-delta / 0.07))
	_cloth.hum = move_toward(_cloth.hum, 0.0, delta * 0.35)
	_cloth.hum_time += delta
	if _let_go:
		_gone = minf(_gone + delta / config.leash_fades, 1.0)
		_cloth.fade(_gone)
	_draw_cloth()


# La stoffa dal collo alla mano, passando per chi la tiene in mezzo.
func _draw_cloth() -> void:
	_cloth.sag = _sag
	var ends: PackedVector3Array = PackedVector3Array()
	var hand: Vector3 = stage.boss_figure().leash_point()
	if _who != TAMER:
		_place_ring()
	var neck: Vector3 = _neck_point()
	if _taking and _who == TAMER:
		neck -= _way * NECK_AHEAD * 2.0
	elif _who != TAMER:
		neck += neck.direction_to(hand) * _cloth.ring_wide * 0.35
	ends.append(neck)
	var between: DuelFigure = _holder()
	if between != null:
		ends.append(between.feet + Vector3.UP * between.side * 0.42)
	ends.append(hand)
	_cloth.points = ends
	_cloth.draw()


# Chi si è messo fra i due: la stoffa passa da lui.
func _holder() -> DuelFigure:
	if _let_go or not stage.help_scenes().stands_between():
		return null
	var from: Vector3 = _own + _figure().rush
	for fighter: int in stage.fighter_count():
		var figure: DuelFigure = stage.figure_of(fighter)
		if fighter == _who or figure.home == stage.own_place(fighter) or not stage.can_move(fighter):
			continue
		# Dove sta davvero: mentre ci salta non la tiene ancora.
		var along: float = (figure.feet - from).dot(_way)
		var aside: float = (figure.feet - from - _way * along).length()
		if along > 0.3 and along < from.distance_to(_spot) - 1.5 and aside < 0.8:
			return figure
	return null


func _place_ring() -> void:
	var figure: DuelFigure = _figure()
	var view: Basis = figure.facing_view()
	var tilt: float = deg_to_rad(-_neck.w if figure.is_mirrored() else _neck.w)
	var turned: Basis = view * Basis(Vector3.BACK, -tilt)
	_cloth.ring = Transform3D(turned, figure.point_on(_bone, Vector2(_neck.x, _neck.y)))
	_cloth.ring_wide = _neck.z * figure.side


## Dove ha il collo chi è preso, adesso.
func _neck_point() -> Vector3:
	if _who == TAMER:
		return (_figure() as DuelTamer).neck_point() + Vector3.UP * NECK_UP + _way * NECK_AHEAD
	return _figure().point_on(_bone, Vector2(_neck.x, _neck.y))


# Il corpo di chi è preso: si butta indietro (share meno di zero), o è tirato avanti.
func _lean_back(degrees: float) -> void:
	if _who == TAMER:
		var figure: DuelTamer = _figure() as DuelTamer
		var config: DuelStageConfig = stage.numbers()
		if degrees == 0.0:
			figure.tugged(0.0, config.leash_drag_seconds)
		elif _yanks >= 3 and degrees != -config.leash_jerk:
			figure.tugged(-degrees, config.leash_drag_seconds, TamerModel.STOOP, config.leash_bow)
		else:
			figure.tugged(-degrees, config.leash_drag_seconds * (0.4 if _yanks > 0 else 1.0), TamerModel.STOP, config.leash_brace)
	else:
		_figure().cower(1.0 if degrees != 0.0 else 0.0)


# --- Dove stanno ---

func _near() -> float:
	var config: DuelStageConfig = stage.numbers()
	return config.leash_near.y if _low() else config.leash_near.x


func _far() -> float:
	var config: DuelStageConfig = stage.numbers()
	return config.leash_far.y if _low() else config.leash_far.x


# Fin dove lo può tirare: mai sotto le sue zampe.
func _room() -> float:
	return maxf(_far() - stage.numbers().leash_least, 0.0)


# Dove si pianta: davanti a chi ha preso, girando attorno a lui finché la stoffa non passa attraverso nessuno.
func _spot_for(target: int) -> Vector3:
	var config: DuelStageConfig = stage.numbers()
	var from: Vector3 = stage.own_place(target)
	var line: Vector3 = (config.boss_at - from) * Vector3(1.0, 0.0, 1.0)
	line = line.normalized()
	var best: Vector3 = from + line * _far()
	var widest: float = -INF
	var around: float = 0.0
	while around <= config.leash_around:
		for side: float in [1.0, -1.0]:
			var spot: Vector3 = from + line.rotated(Vector3.UP, deg_to_rad(around * side)) * _far()
			var room: float = _lane_room(from, spot, target)
			if room >= config.leash_lane:
				return spot
			if room > widest:
				widest = room
				best = spot
		around += 4.0
	return best


func _lane_room(from: Vector3, to: Vector3, target: int) -> float:
	var least: float = INF
	for one: int in stage.standing():
		if one != target:
			var at: Vector3 = stage.own_place(one)
			least = minf(least, Geometry3D.get_closest_point_to_segment(at, from, to).distance_to(at))
	return least


# --- Da dove li si guarda ---

## Dal suo pugno (o da sopra il muso), lungo la stoffa, fino a chi è preso.
func fist_view() -> DuelShot:
	if _fist == null:
		var config: DuelStageConfig = stage.numbers()
		var eye: Vector3 = config.leash_fist_low if _low() else config.leash_fist
		var across: Vector3 = _way.cross(Vector3.UP)
		var from: Vector3 = stage.boss_figure().leash_point() + across * eye.x + Vector3.UP * eye.y + _way * eye.z
		var at: Vector3 = _own + Vector3.UP * _figure().side * config.leash_fist_aim + across * (config.leash_fist_aside.y if _low() else config.leash_fist_aside.x)
		_fist = DuelDarkScenes.seen_from(from, at, config.leash_fist_fov, config.leash_fist_roll)
	return _fist


## Gli strattoni, di fianco.
func blow_view() -> DuelShot:
	return _framed(stage.numbers().leash_blow_low if _low() else stage.numbers().leash_blow_shot)


# Un'inquadratura contata dal posto di chi è preso, col boss davanti.
func _framed(shot: DuelShot) -> DuelShot:
	var across: Vector3 = _way.cross(Vector3.UP)
	var out: DuelShot = shot.duplicate() as DuelShot
	out.source = shot
	out.look_at = _own + across * shot.look_at.x + Vector3.UP * shot.look_at.y + _way * shot.look_at.z
	out.turn = shot.turn + rad_to_deg(atan2(across.x, across.z))
	return out


# Uno stacco vero: la camera è già lì, e da lì può ripartire.
func _cut_to(shot: DuelShot) -> void:
	stage.look(shot, 0.0, _who)
	stage.camera().advance(0.0)


func _blink() -> void:
	var config: DuelStageConfig = stage.numbers()
	stage.screen_blinked.emit(config.blink_shut, config.blink_opens, false)
