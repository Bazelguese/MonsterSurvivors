class_name DuelMoods
extends RefCounted
## La scena viva (docs/PIANO_INTERVENTI.md, sezione 6, punti 3 e 4): il boss che
## minaccia mentre si sceglie, e gli umori della squadra. Come DuelActs è un pezzo
## del regista, non un sistema a parte: lo crea DuelStage. Non occupa mai la scena
## e non sposta nessuno: gesti e umori si sommano al resto (DuelFigure).
## Gesti, forze e tempi stanno in data/config/duel_stage.tres, gruppo "Umori".

## Dopo un gesto interrotto la figura torna com'era in questi secondi.
const CALM_SECONDS: float = 0.12

var stage: DuelStage

## Fra quanto minaccia di nuovo, e quale gesto ha fatto per ultimo.
var _wait: float = 0.0
var _last: int = -1
## Il gesto in corso (null = nessuno), da quanto, verso chi, e se è già arrivato.
var _threat: DuelGesture
var _since: float = 0.0
var _toward: int = DuelStage.TAMER
var _arrived: bool = false
## La luce degli occhi a cui tornare quando finisce.
var _eyes_rest: float = 1.0
var _choosing: bool = false
## La gioia che aspetta la prossima vista d'insieme: il gesto e chi l'ha meritata.
var _joy: DuelGesture
var _joy_of: int = DuelStage.EVERYONE
## I salti già decisi: {who, left}.
var _hops: Array[Dictionary] = []
var _hop: DuelGesture
## Chi si ritrae davanti all'attacco (EVERYONE = nessuno).
var _wary: int = DuelStage.EVERYONE
## Chi è teso, pronto a intervenire (EVERYONE = nessuno).
var _braced: int = DuelStage.EVERYONE
var _down: bool = false
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(director: DuelStage) -> void:
	stage = director


## Un duello nuovo: niente resta di quello di prima.
func rest() -> void:
	_dice.seed = 7
	_last = -1
	_threat = null
	_choosing = false
	_joy = null
	_joy_of = DuelStage.EVERYONE
	_hops.clear()
	_wary = DuelStage.EVERYONE
	_braced = DuelStage.EVERYONE
	_down = false


# --- L'orologio ---

## choosing = il giocatore sta scegliendo e la scena è libera.
func advance(delta: float, choosing: bool) -> void:
	if choosing != _choosing:
		_choosing = choosing
		if choosing:
			_wait = stage.numbers().threat_first
		else:
			_stop_threat()
	for hop: Dictionary in _hops.duplicate():
		hop["left"] -= delta
		if hop["left"] <= 0.0:
			_hops.erase(hop)
			_jump(hop["who"])
	if _threat != null:
		_go_on(delta)
	elif choosing and _may_threaten():
		_wait -= delta
		if _wait <= 0.0:
			_threaten()


# --- Il boss minaccia ---

## Per le prove: il gesto in corso (null = nessuno).
func threat() -> DuelGesture:
	return _threat


# Durante l'allarme no: sta già attaccando.
func _may_threaten() -> bool:
	return not _down and not stage.captive().is_on() and stage.alarm().phase() == DuelAlarm.Phase.NONE and stage.aimed_at() != DuelStage.EVERYONE and stage.numbers().threat_strength > 0.0 and not stage.numbers().threats.is_empty()


# Un gesto diverso da quello di prima, verso chi è nel mirino.
func _threaten() -> void:
	var config: DuelStageConfig = stage.numbers()
	var pick: int = _dice.randi_range(0, config.threats.size() - 1)
	if pick == _last:
		pick = (pick + 1) % config.threats.size()
	_last = pick
	start_threat(config.threats[pick])


## Il boss fa questo gesto adesso (anche per le prove e i filmati).
func start_threat(gesture: DuelGesture) -> void:
	var config: DuelStageConfig = stage.numbers()
	_threat = gesture
	_since = 0.0
	_arrived = false
	_toward = stage.aimed_at()
	_eyes_rest = stage.resting_eyes()
	var way: Vector3 = stage.place_of(_toward) - config.boss_at
	stage.boss_figure().play(gesture, Vector3(way.x, 0.0, way.z).normalized(), config.threat_strength)
	if gesture.eyes > 1.0:
		stage.light_eyes(gesture.eyes, maxf(gesture.beat, 0.05))
	if gesture.voice == DuelGesture.Voice.GROWL:
		stage.boss_growled.emit()


func _go_on(delta: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	_since += delta
	if not _arrived and _since >= _threat.beat:
		_arrived = true
		if _threat.quake > 0.0:
			stage.quake(_threat.quake * config.threat_strength)
		if _threat.dust:
			stage.kick_ground(config.boss_at - config.line() * config.hit_before_boss * 0.5)
		if _threat.voice == DuelGesture.Voice.STOMP:
			stage.boss_stomped.emit()
		flinch(_toward)
	if _since >= _threat.seconds():
		_end_threat(config.dim_seconds)


# Il giocatore ha scelto, o il boss è caduto: il gesto finisce qui.
func _stop_threat() -> void:
	if _threat != null:
		stage.boss_figure().calm(CALM_SECONDS)
		_end_threat(CALM_SECONDS)


func _end_threat(seconds: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	if _threat.eyes > 1.0:
		stage.light_eyes(_eyes_rest, seconds)
	_threat = null
	_wait = _dice.randf_range(config.threat_every.x, config.threat_every.y) * (config.threat_rush if stage.is_enraged() else 1.0)


## Il boss va a terra: non minaccia più. Si rialza: ricomincia.
func boss_down(down: bool) -> void:
	_down = down
	if down:
		_stop_threat()
	_wait = stage.numbers().threat_first


# --- La squadra ---

## Quanta vita ha chi è who, da 0 a 1: sotto un terzo sta curvo e ansima.
func feels(who: int, life: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	stage.figure_of(who).tire(config.tired_strength if life > 0.0 and life <= config.tired_life else 0.0)


## Il boss lo ha nel mirino per tutto l'attacco: si ritrae e resta così, finché
## qualcuno interviene o partono i colpi.
func shrink(who: int) -> void:
	relax()
	_wary = who
	stage.figure_of(who).cower(stage.numbers().wary_strength)


func relax() -> void:
	brace(DuelStage.EVERYONE)
	if _wary != DuelStage.EVERYONE:
		stage.figure_of(_wary).cower(0.0)
	_wary = DuelStage.EVERYONE


## Può intervenire: si abbassa e si tende in avanti, pronto a scattare, finché la
## parola non passa a un altro. Chi è anche nel mirino smette di ritrarsi.
func brace(who: int) -> void:
	if who == _braced:
		return
	if _braced != DuelStage.EVERYONE:
		stage.figure_of(_braced).brace(0.0)
	_braced = who
	if who != DuelStage.EVERYONE:
		stage.figure_of(who).brace(stage.numbers().ready_strength)


## Un sussulto: il boss lo ha appena puntato, o minacciato.
func flinch(who: int) -> void:
	var config: DuelStageConfig = stage.numbers()
	if who != DuelStage.EVERYONE and stage.can_move(who) and config.flinch != null and config.wary_strength > 0.0:
		stage.figure_of(who).play(config.flinch, config.line(), config.wary_strength)


## who ha colpito la debolezza, o ha chiuso (great): la squadra esulta appena la
## camera torna a guardarla.
func please(who: int, great: bool) -> void:
	var config: DuelStageConfig = stage.numbers()
	if great or _joy == null:
		_joy = config.great_joy if great else config.joy
	_joy_of = who


## La camera guarda di nuovo tutti: chi è contento salta, uno dopo l'altro,
## prima chi se l'è meritato.
func gather() -> void:
	if _joy == null:
		return
	var config: DuelStageConfig = stage.numbers()
	_hop = _joy
	_joy = null
	_hops.clear()
	if config.joy_strength <= 0.0:
		return
	var order: Array[int] = [_joy_of]
	for who: int in stage.standing():
		if who != DuelStage.TAMER and who != _joy_of:
			order.append(who)
	for k: int in order.size():
		_hops.append({"who": order[k], "left": config.joy_delay + config.joy_stagger * k})


## Niente salti in sospeso: comincia qualcosa di più importante.
func hush() -> void:
	_hops.clear()
	_joy = null


func _jump(who: int) -> void:
	var config: DuelStageConfig = stage.numbers()
	if who == DuelStage.EVERYONE or not stage.can_move(who):
		return
	# Chi è stanco salta meno.
	var figure: DuelFigure = stage.figure_of(who)
	figure.play(_hop, config.line(), config.joy_strength * (config.tired_joy if figure.is_tired() else 1.0))
