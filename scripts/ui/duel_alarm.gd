class_name DuelAlarm
extends RefCounted
## L'allarme (docs/PIANO_ALLARME.md): il boss attacca e il giocatore sceglie chi
## interviene. Il boss scatta verso il bersaglio, poi il tempo rallenta di colpo e
## lui continua ad avvicinarsi sempre più piano, senza arrivare mai: per
## scegliere non c'è tempo che scade. Alla conferma il tempo riparte, il boss
## si raccoglie e colpisce; finiti i colpi torna al suo posto.
## Come DuelMoods è un pezzo del regista, non un sistema a parte: lo crea
## DuelStage. Non occupa la scena: si può scegliere anche mentre scatta.
## Il boss si sposta con DuelFigure.rush, che si somma al resto: il suo posto
## (home) non cambia. Numeri in data/config/duel_stage.tres, gruppo "Allarme".

enum Phase {
	NONE,  ## È al suo posto.
	SURGE,  ## Scatta: il tempo corre ancora.
	CREEP,  ## Il tempo è rallentato: si avvicina pianissimo.
	READY,  ## Il giocatore ha scelto: si raccoglie, e da lì colpisce.
	BACK,  ## Torna al suo posto.
}

## Di quanto si prova ad avvicinarlo di meno, se uscirebbe dall'inquadratura.
const STEP: float = 0.2
## Di quanti gradi per volta la camera guarda più in su, e stringe.
const TILT_STEP: float = 0.25
const TURN_STEP: float = 2.0
const LENS_STEP: float = 1.0

var stage: DuelStage

var _phase: Phase = Phase.NONE
## Da quanto è in questa fase (secondi veri nella scelta).
var _time: float = 0.0
## Verso chi va (lunga 1) e fin dove può arrivare senza toccare nessuno.
var _way: Vector3 = Vector3.ZERO
var _most: float = 0.0
## Vero se si può muovere (la sua regola può tenerlo piantato).
var _free: bool = true
## Al buio: sta dritto al suo posto, e i suoi occhi sono tutto quello che si vede.
var _hidden: bool = false
## A che distanza dal suo posto si raccoglie e colpisce.
var _ready_at: float = 0.0
## Quanto si era spostato all'inizio di questa fase, e dove finirà.
var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO
## Per quanto resta ancora dov'è, prima di tornare.
var _stays: float = 0.0
## Fra quanto ringhia.
var _growl: float = 0.0
## È comparso dov'è senza muoversi ("Il buio"), e allo stesso modo se ne va.
var _appeared: bool = false
var _leaving: bool = false
## Tiene qualcuno per la sciarpa (DuelLeash): sta dove gli si è detto, e non si avvicina.
var _held: bool = false
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(director: DuelStage) -> void:
	stage = director


## Un duello nuovo: niente resta di quello di prima.
func rest() -> void:
	_phase = Phase.NONE
	_stays = 0.0
	_appeared = false
	_held = false
	_dice.seed = 11


func phase() -> Phase:
	return _phase


## Quanto corre il mondo adesso (1 = normale): menu e camera non rallentano mai.
func pace() -> float:
	return stage.numbers().alarm_pace if _phase == Phase.CREEP else 1.0


## Il giocatore può scegliere chi interviene: il boss parte verso il bersaglio. hidden = al buio: resta
## dov'è, se no si vedrebbe su chi va.
func start(target: int, hidden: bool = false) -> void:
	var config: DuelStageConfig = stage.numbers()
	if not config.alarm:
		return
	if _held:
		_phase = Phase.CREEP
		_time = 0.0
		_growl = _dice.randf_range(config.alarm_growl.x, config.alarm_growl.y)
		stage.refresh_pace()
		return
	# Piantato a terra resta dov'è: rallenta solo il mondo.
	_hidden = hidden
	_free = not stage.is_planted() and not hidden and not stage.captive().is_on()
	var boss: DuelFigure = stage.boss_figure()
	var gap: Vector3 = stage.place_of(target) - boss.home
	gap.y = 0.0
	_way = gap.normalized()
	_most = _room_ahead(boss.home) if _free else 0.0
	# Gli occhi restano sotto la barra della vita, chiunque si guardi.
	for who: int in stage.standing():
		while who != DuelStage.TAMER and _most > 0.0 and not _fits(_aimed_at(who), _most, 1.0):
			_most = maxf(_most - STEP, 0.0)
	_ready_at = _seen_whole(stage.blow_views(target), minf(config.alarm_blow, _most), 0.0)
	_enter(Phase.SURGE)
	_growl = _dice.randf_range(config.alarm_growl.x, config.alarm_growl.y)
	if _free:
		stage.kick_ground(boss.home)


# Quanta strada c'è prima di arrivare troppo vicino a qualcuno della squadra.
func _room_ahead(from: Vector3) -> float:
	var room: float = stage.numbers().alarm_room + stage.boss_figure().body().alarm_room_more
	var most: float = INF
	for who: int in stage.standing():
		var gap: Vector3 = stage.place_of(who) - from
		gap.y = 0.0
		var along: float = gap.dot(_way)
		var across: float = (gap - _way * along).length()
		if along > 0.0 and across < room:
			most = minf(most, along - sqrt(room * room - across * across))
	return maxf(most, 0.0) if most < INF else 0.0


## L'inquadratura della scelta addosso a who: guarda in su quanto basta perché gli
## occhi del boss si vedano anche quando sarà più vicino, gira attorno a who finché
## l'angolo del titolo è libero, e stringe quanto può. Col domatore sotto la zampa si guarda dalla gola.
func view_of(who: int) -> DuelShot:
	if stage.captive().is_on():
		return stage.captive().throat_view()
	if stage.leash().is_on():
		return stage.leash().fist_view()
	var config: DuelStageConfig = stage.numbers()
	var shot: DuelShot = _aimed_at(who)
	# E stringe finché ci stanno: il mostro resta grande uguale, il boss incombe.
	var wide: DuelShot = shot
	var lens: float = shot.fov
	while lens > config.alarm_lens_least:
		var closer: DuelShot = wide.duplicate() as DuelShot
		closer.source = wide.origin()
		lens = maxf(lens - LENS_STEP, config.alarm_lens_least)
		closer.distance *= tan(deg_to_rad(closer.fov) * 0.5) / tan(deg_to_rad(lens) * 0.5)
		closer.fov = lens
		if not _fits(closer, _most, 1.0) or (_in_frame(shot) and not _in_frame(closer)) or not _clears_title(closer) or not _clears_chips(closer) or (_clears_monster(shot, who) and not _clears_monster(closer, who)) or (_clears_call(shot) and not _clears_call(closer)):
			break
		shot = closer
	return shot


# Com'è girata e inclinata, prima di stringere.
func _aimed_at(who: int) -> DuelShot:
	var config: DuelStageConfig = stage.numbers()
	var around: float = 0.0
	var more: float = 0.0
	var shot: DuelShot = _looking_up(who, more, around)
	while around < config.alarm_turn_most and not _clears_title(shot):
		around = minf(around + TURN_STEP, config.alarm_turn_most)
		shot = _looking_up(who, more, around)
	# Già sotto al menu da subito: gira un po' dall'altra parte, se basta a liberarli.
	if around <= 0.0 and not _clears_call(shot):
		var back: float = TURN_STEP
		while back <= config.alarm_turn_back:
			var turned: DuelShot = _looking_up(who, more, -back)
			if _clears_call(turned) and _clears_title(turned):
				around = -back
				shot = turned
				break
			back += TURN_STEP
	# O fuori dallo schermo a destra: chi allunga il collo ci arriva.
	if around <= 0.0 and not _in_frame(shot):
		var back: float = -around + TURN_STEP
		while back <= config.alarm_turn_back and not _in_frame(shot):
			var turned: DuelShot = _looking_up(who, more, -back)
			if not _clears_title(turned):
				break
			around = -back
			shot = turned
			back += TURN_STEP
	while around < config.alarm_turn_most and not _clears_monster(shot, who):
		var next: float = minf(around + TURN_STEP, config.alarm_turn_most)
		var turned: DuelShot = _looking_up(who, more, next)
		if not _clears_call(turned) or (_in_frame(shot) and not _in_frame(turned)):
			break
		around = next
		shot = turned
	var usual: float = config.alarm_tilt_most + (config.dark_tilt if _hidden else 0.0)
	var most_up: float = usual + stage.boss_figure().body().alarm_tilt_more
	while more < most_up and not (_fits(shot, _most, 1.0) and _clears_chips(shot)):
		var up: DuelShot = _looking_up(who, minf(more + TILT_STEP, most_up), around)
		# Più su del solito solo se gli occhi uscirebbero in alto. E si ferma prima che scendano sotto al menu.
		var sinks: bool = most_up > usual and _clears_call(shot) and not _clears_call(up)
		if (more >= usual and (sinks or _fits(shot, _most, 1.0))) or (sinks and _fits(shot, _most, 1.0)):
			break
		more = minf(more + TILT_STEP, most_up)
		shot = up
	# Al buio, chi sta basso va tirato su: gli occhi non devono sfiorare la domanda sopra al menu.
	while _hidden and more > -config.dark_tilt and not _clears_call(shot):
		var lower: DuelShot = _looking_up(who, more - TILT_STEP, around)
		if not _fits(lower, _most, 1.0) or not _clears_chips(lower):
			break
		more -= TILT_STEP
		shot = lower
	return shot


# Addosso a who, più in su di more gradi e girata attorno a lui di around.
func _looking_up(who: int, more: float, around: float) -> DuelShot:
	var shot: DuelShot = stage.shot_on(stage.numbers().alarm_shot, who)
	var place: Vector3 = stage.own_place(who)
	shot.look_at = place + (shot.look_at - place).rotated(Vector3.UP, deg_to_rad(around))
	shot.turn += around
	shot.tilt -= more
	return shot


func _eyes(shot: DuelShot, far: float, effort: float) -> Rect2:
	var config: DuelStageConfig = stage.numbers()
	var boss: DuelFigure = stage.boss_figure()
	if not _free:
		effort = 0.0
	return stage.eyes_seen(shot, boss.home + _way * far, config.alarm_lean * effort)


# Vero se in quest'inquadratura, col boss avanti di far, gli occhi stanno sotto la
# barra della vita. effort = quanto è slanciato.
func _fits(shot: DuelShot, far: float, effort: float) -> bool:
	return _eyes(shot, far, effort).position.y >= stage.numbers().alarm_eyes_top + (stage.numbers().dark_eyes_lower if _hidden else 0.0)


# Vero se, col boss più vicino che può, gli occhi non stanno nell'angolo dei suoi foglietti. Qui
# rimedia solo la camera: il boss non si tira indietro.
func _clears_chips(shot: DuelShot) -> bool:
	var corner: Vector2 = stage.numbers().alarm_eyes_corner
	var eyes: Rect2 = _eyes(shot, _most, 1.0)
	return eyes.end.x <= corner.x or eyes.position.y >= corner.y


# Vero se gli occhi stanno a destra del titolo dell'allarme, da quando si ferma
# lo scatto a quando è più vicino.
func _clears_title(shot: DuelShot) -> bool:
	var config: DuelStageConfig = stage.numbers()
	return minf(_eyes(shot, _most * config.alarm_surge, 1.0).position.x, _eyes(shot, _most, 1.0).position.x) >= config.alarm_eyes_left


# Vero se gli occhi non escono a destra.
func _in_frame(shot: DuelShot) -> bool:
	return _eyes(shot, _most, 1.0).end.x <= 1.0


# Vero se gli occhi non finiscono sotto "CHI LO FERMA?" e il menu.
func _clears_call(shot: DuelShot) -> bool:
	var corner: Vector2 = stage.numbers().alarm_eyes_menu - (stage.numbers().dark_eyes_room if _hidden else Vector2.ZERO)
	var eyes: Rect2 = _eyes(shot, _most, 1.0)
	return eyes.end.x <= corner.x or eyes.end.y <= corner.y


# Vero se chi si sta guardando non copre gli occhi del boss (chi tiene la testa bassa ci finirebbe dietro).
func _clears_monster(shot: DuelShot, who: int) -> bool:
	if who == DuelStage.TAMER:
		return true
	# Dalle misure dell'inquadratura (mezze altezze, da in mezzo) alle parti dello schermo.
	var body: Rect2 = stage.seen_in(shot, who)
	var middle: Vector2 = body.get_center().rotated(-deg_to_rad(shot.roll))
	var tall: Vector2 = Vector2(0.5 / stage.screen_shape(), 0.5)
	var half: Vector2 = body.size * 0.5 * tall
	var box: Rect2 = Rect2(Vector2(0.5 + middle.x * tall.x, 0.5 - middle.y * tall.y) - half, half * 2.0)
	return not _eyes(shot, _most, 1.0).grow(stage.numbers().alarm_eyes_beside).intersects(box)


# Fin dove può farsi avanti (al massimo most) senza che in queste inquadrature gli
# occhi finiscano troppo in alto.
func _seen_whole(views: Array[DuelShot], most: float, effort: float) -> float:
	var far: float = most
	while far > 0.0 and not views.all(func(shot: DuelShot) -> bool: return _fits(shot, far, effort)):
		far -= STEP
	return maxf(far, 0.0)


## Il giocatore ha scelto: il tempo riparte e il boss si raccoglie per colpire.
func release() -> void:
	if _phase != Phase.SURGE and _phase != Phase.CREEP:
		return
	if _held:
		_phase = Phase.READY
		_time = INF
		stage.refresh_pace()
		return
	_enter(Phase.READY)
	_to = _way * _ready_at
	stage.refresh_pace()


## Il giocatore ha scelto al buio: quando torna la luce è già addosso a target, pronto a colpire, senza aver
## fatto un passo.
func appear(target: int) -> void:
	if _phase != Phase.SURGE and _phase != Phase.CREEP:
		return
	_hidden = false
	if stage.is_planted():
		release()
		return
	_free = true
	_appeared = true
	_phase = Phase.READY
	_time = INF
	_to = _beside(target) - stage.boss_figure().home
	_from = _to
	_way = (stage.place_of(target) - stage.boss_figure().home - _to).normalized()
	_show(_to, 0.0)
	stage.boss_lurks()
	stage.refresh_pace()


## Il boss è in spot, senza averci messo un passo, e ci resta finché non finisce l'attacco: poi se ne va nel nero.
func hold_at(spot: Vector3) -> void:
	_hidden = false
	_held = true
	_appeared = true
	_free = true
	_phase = Phase.READY
	_time = INF
	_to = (spot - stage.boss_figure().home) * Vector3(1.0, 0.0, 1.0)
	_from = _to
	_way = stage.boss_figure().home.direction_to(spot)
	_show(_to, 0.0)
	stage.refresh_pace()


# Il posto più vicino a target dove non tocca nessuno, da dove lo ha davanti e gli occhi si vedranno mentre
# colpisce.
func _beside(target: int) -> Vector3:
	var config: DuelStageConfig = stage.numbers()
	var home: Vector3 = stage.boss_figure().home
	var place: Vector3 = stage.place_of(target)
	var back: Vector3 = place.direction_to(home)
	for sees: bool in [true, false]:
		var far: float = config.dark_near
		while far < place.distance_to(home):
			var around: float = 0.0
			while around <= config.dark_around:
				for side: float in [1.0, -1.0]:
					var spot: Vector3 = place + back.rotated(Vector3.UP, deg_to_rad(around * side)) * far
					if _is_clear(spot, target) and (not sees or _is_seen(spot, target)):
						return spot
				around += TURN_STEP * 2.0
			far += STEP
	return home


func _is_clear(spot: Vector3, target: int) -> bool:
	for who: int in stage.standing():
		if who != target and stage.place_of(who).distance_to(spot) < stage.numbers().dark_room:
			return false
	return true


func _is_seen(spot: Vector3, target: int) -> bool:
	return stage.blow_views(target).all(func(shot: DuelShot) -> bool:
		# In agguato la testa cambia posto.
		var eyes: Rect2 = stage.eyes_seen(shot, spot, 0.0).merge(stage.eyes_seen(shot, spot, stage.numbers().alarm_lean))
		return eyes.has_area() and eyes.position.y >= stage.numbers().alarm_eyes_top and eyes.position.x >= 0.03 and eyes.end.x <= 0.97)


## Finiti i colpi, o finito tutto (at_once): torna al suo posto.
func go_home(at_once: bool = false) -> void:
	if _phase == Phase.NONE or _phase == Phase.BACK:
		return
	if _appeared:
		_phase = Phase.BACK
		_stays = 0.0 if at_once else stage.numbers().dark_linger
		_leaving = false
		_time = 0.0
		if not at_once:
			stage.occupy(_stays + stage.numbers().dark_leave)
		else:
			_go_dark()
		return
	_stays = stage.boss_figure().recover_seconds()
	_enter(Phase.BACK, _stays <= 0.0)
	_to = Vector3.ZERO
	if stage.boss_figure().back_seconds() > 0.0 and _free and not at_once:
		stage.occupy(_stays + stage.boss_figure().back_seconds())
	stage.refresh_pace()


# moves = lo si dice al boss, che si muove di conseguenza.
func _enter(next: Phase, moves: bool = true) -> void:
	_phase = next
	_time = 0.0
	_from = stage.boss_figure().rush
	if _free and moves:
		stage.boss_figure().alarm_moves(next, _ground_speed(next))


# A che velocità si sposta in questa fase (meno di zero = torna indietro).
func _ground_speed(phase_now: Phase) -> float:
	var config: DuelStageConfig = stage.numbers()
	if phase_now == Phase.SURGE:
		return _most * config.alarm_surge / maxf(config.alarm_seconds, 0.01)
	return -Vector2(_from.x, _from.z).length() / _back_seconds() if phase_now == Phase.BACK else 0.0


func _back_seconds() -> float:
	var own: float = stage.boss_figure().back_seconds()
	return own if own > 0.0 else maxf(stage.numbers().alarm_back, 0.01)


## Dove sarà il boss alla fine di quello che sta facendo: lì si mettono camera e
## scritte.
func place() -> Vector3:
	var boss: DuelFigure = stage.boss_figure()
	if _held:
		return boss.home + _to
	match _phase:
		Phase.SURGE, Phase.CREEP:
			return boss.home + _way * _most
		Phase.READY, Phase.BACK:
			return boss.home + _to
	return boss.home


## Verso chi si butta il boss quando partono i colpi.
func way() -> Vector3:
	return _way if _phase == Phase.READY else -stage.numbers().line()


func advance(delta: float) -> void:
	if _phase == Phase.NONE:
		return
	var config: DuelStageConfig = stage.numbers()
	_time += delta
	match _phase:
		Phase.SURGE:
			var share: float = minf(_time / maxf(config.alarm_seconds, 0.01), 1.0)
			# Parte piano e arriva di slancio: lì il tempo lo ferma.
			_show(_way * _most * config.alarm_surge * pow(share, 1.6), share)
			if share >= 1.0:
				_enter(Phase.CREEP)
				# Da dentro la gola una scossa porterebbe la camera attraverso i denti.
				if not stage.captive().is_on():
					stage.quake(config.alarm_shake)
				stage.refresh_pace()
		Phase.CREEP:
			var near: float = 1.0 - exp(-_time / maxf(config.alarm_creep, 0.01))
			if not _held:
				_show(_way * _most * lerpf(config.alarm_surge, 1.0, near), 1.0)
			_growl -= delta
			if _growl <= 0.0:
				_growl = _dice.randf_range(config.alarm_growl.x, config.alarm_growl.y)
				stage.boss_growled.emit()
		Phase.READY:
			var share: float = minf(_time / maxf(config.help_charge, 0.01), 1.0)
			_pull(smoothstep(0.0, 1.0, share), 1.0 - share)
		Phase.BACK:
			if _appeared:
				_vanish(delta)
				return
			# Prima si vede la mano che ha colpito.
			if _stays > 0.0:
				_stays -= delta
				if _stays > 0.0:
					return
				_enter(Phase.BACK)
			var share: float = minf(_time / _back_seconds(), 1.0)
			_pull(smoothstep(0.0, 1.0, share), 0.0)
			if _free and stage.boss_figure().back_seconds() <= 0.0:
				stage.boss_figure().rush.y += config.back_hop * 4.0 * share * (1.0 - share)
			if share >= 1.0:
				stage.boss_figure().rush = Vector3.ZERO
				_phase = Phase.NONE
				stage.boss_figure().alarm_moves(_phase, 0.0)


func _go_dark() -> void:
	_leaving = true
	_time = 0.0
	stage.go_black(stage.numbers().dark_leave)


# Resta su chi ha colpito finché la scena non finisce; poi un istante di nero, ed è di nuovo al suo posto.
func _vanish(delta: float) -> void:
	_stays -= delta
	if not _leaving:
		if _stays <= 0.0 and stage.busy_left() <= stage.numbers().dark_leave + 0.02:
			_go_dark()
	elif _time >= stage.numbers().dark_leave * 0.5:
		_appeared = false
		_held = false
		stage.boss_figure().rush = Vector3.ZERO
		stage.boss_figure().rush_effort = 0.0
		_phase = Phase.NONE
		stage.boss_is_back()


# Da dov'era a dove deve andare; effort = quanto è ancora slanciato.
func _pull(share: float, effort: float) -> void:
	_show(Vector3(_from.x, 0.0, _from.z).lerp(_to, share), effort)


# Il boss spostato di step, staccato da terra e buttato in avanti quanto effort (0-1).
func _show(step: Vector3, effort: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	var boss: DuelFigure = stage.boss_figure()
	if not _free:
		effort = 0.0
	boss.rush = step + Vector3.UP * config.alarm_lift * boss.side * effort
	boss.rush_effort = effort
