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
const TILT_STEP: float = 0.5
const LENS_STEP: float = 1.0

var stage: DuelStage

var _phase: Phase = Phase.NONE
## Da quanto è in questa fase (secondi veri nella scelta).
var _time: float = 0.0
## Verso chi va (lunga 1) e fin dove può arrivare senza toccare nessuno.
var _way: Vector3 = Vector3.ZERO
var _most: float = 0.0
## A che distanza dal suo posto si raccoglie e colpisce.
var _ready_at: float = 0.0
## Quanto si era spostato all'inizio di questa fase, e dove finirà.
var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO
## Fra quanto ringhia.
var _growl: float = 0.0
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(director: DuelStage) -> void:
	stage = director


## Un duello nuovo: niente resta di quello di prima.
func rest() -> void:
	_phase = Phase.NONE
	_dice.seed = 11


func phase() -> Phase:
	return _phase


## Quanto corre il mondo adesso (1 = normale): menu e camera non rallentano mai.
func pace() -> float:
	return stage.numbers().alarm_pace if _phase == Phase.CREEP else 1.0


## Il giocatore può scegliere chi interviene: il boss parte verso il bersaglio.
func start(target: int) -> void:
	var config: DuelStageConfig = stage.numbers()
	if not config.alarm or stage.is_planted():
		return
	var boss: DuelFigure = stage.boss_figure()
	var gap: Vector3 = stage.place_of(target) - boss.home
	gap.y = 0.0
	_way = gap.normalized()
	_most = _room_ahead(boss.home)
	# Gli occhi restano sotto la barra della vita, chiunque si guardi.
	var views: Array[DuelShot] = []
	for who: int in stage.standing():
		if who != DuelStage.TAMER:
			views.append(_looking_up(who, config.alarm_tilt_most))
	_most = _seen_whole(views, _most, 1.0)
	_ready_at = _seen_whole([stage.blow_on(target), stage.shot_on(config.defense_shot, target)] as Array[DuelShot], minf(config.alarm_blow, _most), 0.0)
	_enter(Phase.SURGE)
	_growl = _dice.randf_range(config.alarm_growl.x, config.alarm_growl.y)
	stage.kick_ground(boss.home)


# Quanta strada c'è prima di arrivare troppo vicino a qualcuno della squadra.
func _room_ahead(from: Vector3) -> float:
	var room: float = stage.numbers().alarm_room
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
## occhi del boss si vedano anche quando sarà più vicino, e stringe quanto può.
func view_of(who: int) -> DuelShot:
	var config: DuelStageConfig = stage.numbers()
	var more: float = 0.0
	var shot: DuelShot = _looking_up(who, more)
	while more < config.alarm_tilt_most and not _fits(shot, _most, 1.0):
		more = minf(more + TILT_STEP, config.alarm_tilt_most)
		shot = _looking_up(who, more)
	# E stringe finché ci stanno: il mostro resta grande uguale, il boss incombe.
	var lens: float = shot.fov
	while lens > config.alarm_lens_least:
		var closer: DuelShot = _looking_up(who, more)
		lens = maxf(lens - LENS_STEP, config.alarm_lens_least)
		closer.distance *= tan(deg_to_rad(closer.fov) * 0.5) / tan(deg_to_rad(lens) * 0.5)
		closer.fov = lens
		if not _fits(closer, _most, 1.0):
			break
		shot = closer
	return shot


func _looking_up(who: int, more: float) -> DuelShot:
	var shot: DuelShot = stage.shot_on(stage.numbers().alarm_shot, who)
	shot.tilt -= more
	return shot


# Vero se in quest'inquadratura, col boss avanti di far, gli occhi stanno sotto la
# barra della vita. effort = quanto è slanciato.
func _fits(shot: DuelShot, far: float, effort: float) -> bool:
	var config: DuelStageConfig = stage.numbers()
	var boss: DuelFigure = stage.boss_figure()
	return stage.eyes_height(shot, boss.home + _way * far, config.alarm_lift * boss.side * effort, config.alarm_lean * effort) >= config.alarm_eyes_top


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
	_enter(Phase.READY)
	_to = _way * _ready_at
	stage.refresh_pace()


## Finiti i colpi, o finito tutto: torna al suo posto.
func go_home() -> void:
	if _phase == Phase.NONE or _phase == Phase.BACK:
		return
	_enter(Phase.BACK)
	_to = Vector3.ZERO
	stage.refresh_pace()


func _enter(next: Phase) -> void:
	_phase = next
	_time = 0.0
	_from = stage.boss_figure().rush


## Dove sarà il boss alla fine di quello che sta facendo: lì si mettono camera e
## scritte.
func place() -> Vector3:
	var boss: DuelFigure = stage.boss_figure()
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
				stage.quake(config.alarm_shake)
				stage.refresh_pace()
		Phase.CREEP:
			var near: float = 1.0 - exp(-_time / maxf(config.alarm_creep, 0.01))
			_show(_way * _most * lerpf(config.alarm_surge, 1.0, near), 1.0)
			_growl -= delta
			if _growl <= 0.0:
				_growl = _dice.randf_range(config.alarm_growl.x, config.alarm_growl.y)
				stage.boss_growled.emit()
		Phase.READY:
			var share: float = minf(_time / maxf(config.help_charge, 0.01), 1.0)
			_pull(smoothstep(0.0, 1.0, share), 1.0 - share)
		Phase.BACK:
			var share: float = minf(_time / maxf(config.alarm_back, 0.01), 1.0)
			_pull(smoothstep(0.0, 1.0, share), 0.0)
			stage.boss_figure().rush.y += config.back_hop * 4.0 * share * (1.0 - share)
			if share >= 1.0:
				stage.boss_figure().rush = Vector3.ZERO
				_phase = Phase.NONE


# Da dov'era a dove deve andare; effort = quanto è ancora slanciato.
func _pull(share: float, effort: float) -> void:
	_show(Vector3(_from.x, 0.0, _from.z).lerp(_to, share), effort)


# Il boss spostato di step, staccato da terra e buttato in avanti quanto effort (0-1).
func _show(step: Vector3, effort: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	var boss: DuelFigure = stage.boss_figure()
	boss.rush = step + Vector3.UP * config.alarm_lift * boss.side * effort
	boss.rush_effort = effort
