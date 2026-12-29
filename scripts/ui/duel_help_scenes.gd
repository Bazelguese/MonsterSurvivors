class_name DuelHelpScenes
extends RefCounted
## Le scene degli interventi nel turno del boss (docs/PIANO_INTERVENTI.md, passo
## N3): una per etichetta. Difende: il mostro salta davanti al bersaglio, o alza
## il suo muro. Assiste: corre contro il boss, i colpi si incrociano, e finito
## l'attacco colpisce lui. Devia: un'onda sposta il colpo, che passa di lato.
## Soccorre: una luce tiene in piedi il bersaglio. Il disegno è quello che la
## mossa ha già. Come DuelMoments è un pezzo del regista, non un sistema a parte:
## lo crea DuelStage. Tempi e misure in data/config/duel_stage.tres, "Interventi".
## Dal primo all'ultimo colpo del boss la camera è ferma, o con DuelFlow gira piano:
## l'inquadratura si sceglie prima, con dentro il bersaglio, chi aiuta e il boss, e i
## colpi aspettano che ci sia arrivata.

const Style = DuelIntervention.Style
const Glow = DuelSparks.Kind
const NOBODY: int = -2
## Per una mossa senza il suo intervento, come nel duello.
const SPARE: DuelIntervention = preload("res://data/duel_moves/default_intervention.tres")
## In quanti passi si cerca da dove guardare chi aiuta, se è troppo lontano per andargli addosso.
const PASS_STEPS: int = 10

var stage: DuelStage

## Chi interviene (NOBODY = nessuno), con che mossa, e chi era il bersaglio.
var _helper: int = NOBODY
var _move: TechniqueData
var _data: DuelIntervention
var _color: Color = Color.WHITE
var _aimed: int = NOBODY
## Chi prende i colpi: il bersaglio, o chi si è messo in mezzo con una mossa di
## prima (Grapple) mentre adesso interviene un altro.
var _taker: int = NOBODY
## Al buio si è coperto quello sbagliato: chi prende i colpi davvero (NOBODY = si è coperto giusto).
var _missed: int = NOBODY
## Chi ha lasciato il suo posto per mettersi in mezzo o andare incontro al boss.
var _away: Array[int] = []
## Fino a quando dura l'ultimo disegno della mossa (nell'orologio della scena).
var _drawn_until: float = 0.0
## Il colpo di fine attacco è in viaggio: i prossimi numeri sono i suoi.
var _striking: bool = false


func _init(director: DuelStage) -> void:
	stage = director


## Un duello nuovo: niente resta di quello di prima.
func rest() -> void:
	_helper = NOBODY
	_away = []
	_data = null
	_move = null
	_striking = false


# --- Prima dei colpi ---

## Scelto l'intervento: chi aiuta si carica, da vicino; poi la camera va dove si
## vedranno i colpi, e lui parte. aimed = il bersaglio del boss.
## hit = chi prenderà i colpi: un altro, se al buio si è coperto quello sbagliato.
func begin(fighter: int, choice: int, color: Color, aimed: int, hit: int, there: bool = false) -> void:
	var config: DuelStageConfig = stage.numbers()
	var duel: DuelMoveData = DuelStageConfig.duel_of(stage.move_of(fighter, choice))
	_helper = fighter
	_move = stage.move_of(fighter, choice)
	_data = duel.intervention if duel != null and duel.intervention != null else SPARE
	_color = color
	_aimed = aimed
	_taker = aimed
	_missed = hit if hit != aimed else NOBODY
	_drawn_until = 0.0
	_striking = false
	var figure: DuelFigure = stage.figure_of(fighter)
	if stage.captive().is_on():
		pass
	elif there:
		# Il boss è già addosso a qualcuno: si va dritti dove colpirà.
		stage.look(stage.blow_view(_seen_from()), config.help_charge + config.help_move, _seen_from(), fighter)
	elif config.flow != null:
		_pass_by(fighter)
		stage.camera().steer(-1.0)
	else:
		stage.look(stage.shot_on(config.confirm_shot, fighter), config.help_charge * 0.8, fighter)
	figure.gather(config.help_charge, 0.0)
	stage.sparks().flash(Glow.DRAW, figure.middle(), color, figure.side * 1.7, config.help_charge * 1.2)
	stage.sparks().flash(Glow.RING, figure.middle(), color, figure.side * 1.4, 0.3, config.help_charge)
	stage.later(config.help_charge, _go)
	# I colpi partono quando la camera è dove si vedranno: se no correrebbe ancora mentre arrivano.
	stage.occupy(maxf(config.help_charge + config.help_move, stage.camera().time_left()))


# La camera va da chi aiuta, che si carica, a dove si vedranno i colpi, in un movimento solo. Se lui è tanto lontano
# che dovrebbe correre non gli va proprio addosso: passa un po' spostata verso i colpi, solo quanto basta.
func _pass_by(fighter: int) -> void:
	var config: DuelStageConfig = stage.numbers()
	var close: DuelShot = stage.with_face(stage.shot_on(config.confirm_shot, fighter), true)
	var goal: DuelShot = stage.blow_view(_seen_from())
	var here: DuelShot = stage.camera().place()
	var ends: float = config.help_charge + config.help_move
	var best: Array[DuelShot] = []
	var times: PackedFloat32Array = PackedFloat32Array()
	var least: float = INF
	for k: int in PASS_STEPS:
		var by: DuelShot = close
		if k > 0:
			by = DuelShot.between(close, goal, float(k) / PASS_STEPS)
			by.source = close.origin()
		var there: float = config.flow.seconds_for(here, by)
		var needs: float = config.flow.seconds_for(by, goal)
		# Lo lascia quando parte lui, o un po' prima se la strada che resta è lunga; se non basta divide
		# il tempo fra i due tratti secondo quanto sono lunghi.
		for leaves: float in [maxf(ends - needs, there), ends * there / maxf(there + needs, 0.01)]:
			var when: PackedFloat32Array = PackedFloat32Array([clampf(leaves, config.help_charge * 0.4, config.help_charge), ends])
			var haste: float = stage.camera().haste_of([by, goal], when)
			if haste < least:
				least = haste
				best = [by, goal]
				times = when
			if least <= 1.0:
				break
		if least <= 1.0:
			break
	stage.travel(best, times, _seen_from(), fighter)


## Si incassa: nessuna scena.
func nobody() -> void:
	_helper = NOBODY
	_missed = NOBODY
	_striking = false


## Il duello finisce adesso: chi è in mezzo al campo torna al suo posto.
func go_home() -> void:
	for who: int in _away.duplicate():
		_return(who)


## I colpi li prende who al posto del bersaglio: gli salta davanti, subito o
## appena finito di caricarsi.
func steps_in(who: int, aimed: int) -> void:
	if who == _helper:
		_taker = who
		return
	var config: DuelStageConfig = stage.numbers()
	# Prima si guarda chi interviene adesso, se c'è.
	var wait: float = config.help_charge if _helper != NOBODY else 0.0
	_taker = who
	stage.later(wait, func() -> void:
		stage.show_blow(aimed, who, config.help_move)
		_step_in(who, aimed))
	stage.occupy(wait + config.help_move)


func _go() -> void:
	var config: DuelStageConfig = stage.numbers()
	var figure: DuelFigure = stage.figure_of(_helper)
	if _taker == _aimed or _taker == _helper:
		# Chi resta al suo posto si fa da parte se copre qualcuno.
		stage.show_blow(_seen_from(), _helper if _data.takes() or _runs() else DuelStage.EVERYONE, config.help_move)
	if _data.takes():
		# Se il colpo prende tutti non c'è davanti a chi mettersi: si pianta dov'è, un passo avanti.
		_step_in(_helper, _helper if stage.takes_everyone() else _aimed)
	elif not _runs():
		figure.cast(config.line() * config.cast_step, 0.0, config.help_move)


# Salta davanti ad aimed, dalla parte del boss, e resta lì finché ci sono colpi.
func _step_in(who: int, aimed: int) -> void:
	var config: DuelStageConfig = stage.numbers()
	var figure: DuelFigure = stage.figure_of(who)
	stage.kick_ground(figure.home)
	_leave(who, stage.place_of(who) + _toward_boss(who) * config.brace_step if who == aimed else guard_point(aimed))
	figure.hop_home(config.help_hop, config.help_move)
	stage.later(config.help_move, func() -> void:
		stage.kick_ground(figure.home)
		stage.sparks().flash(Glow.RING, figure.middle(), stage.element_color(who), figure.side * 1.5, 0.35))


func _leave(who: int, spot: Vector3) -> void:
	_away.append(who)
	stage.figure_of(who).home = spot
	stage.refresh_target()


## Dove si mette chi difende aimed, e dove si alza il suo muro.
func guard_point(aimed: int) -> Vector3:
	return stage.place_of(aimed) + _toward_boss(aimed) * stage.numbers().guard_step


# Dove chi assiste incrocia i colpi: a metà strada, un passo di fianco.
func _cross_point() -> Vector3:
	var config: DuelStageConfig = stage.numbers()
	return stage.place_of(_aimed).lerp(stage.boss_place(), config.cross_share) + _toward_boss(_aimed).cross(Vector3.UP) * config.cross_aside


func _toward_boss(who: int) -> Vector3:
	return (stage.boss_place() - stage.place_of(who)).normalized()


# Vero se chi assiste corre contro il boss: chi lancia da lontano resta dov'è.
func _runs() -> bool:
	return _helper != NOBODY and _data.style == Style.ASSISTS and stage.numbers().act_of(_move) in [DuelMoveData.Act.ASSAULT, DuelMoveData.Act.LEAP]


## Vero se i colpi passano da un'altra parte: si è coperto quello sbagliato.
func misses() -> bool:
	return _missed != NOBODY


# Su chi si guardano i colpi: chi li prende davvero.
func _seen_from() -> int:
	return _missed if misses() else _aimed


# --- I colpi ---

## Il boss attacca: seconds = quanto manca all'ultimo colpo, wait = quanto si aspetta prima di muoversi
## (la presa è lunga: chi aiuta arriva allo schianto).
func attack_starts(seconds: float, wait: float = 0.0) -> void:
	if _helper == NOBODY:
		return
	if wait > 0.0:
		stage.later(wait, attack_starts.bind(seconds - wait))
		return
	var config: DuelStageConfig = stage.numbers()
	var target: DuelFigure = stage.figure_of(_taker)
	if misses() and _draws_near():
		# Il muro si alza davanti a chi non c'entra.
		_draw_when(seconds, guard_point(_taker) if _data.style == Style.DEFENDS else stage.place_of(_taker))
	match _data.style:
		Style.ASSISTS:
			if _runs():
				stage.kick_ground(stage.figure_of(_helper).home)
				_leave(_helper, _cross_point())
				stage.figure_of(_helper).hop_home(config.help_hop * 0.5, config.help_move)
			if not _data.strikes():
				_draw_on_boss(config.help_move * 0.5)
		Style.DEFLECTS:
			if _data.scene == DuelIntervention.Scene.BY_STYLE:
				_draw_on_boss(0.0)
		Style.RESCUES:
			stage.sparks().flash(Glow.BEAM, target.home, _color, target.side * 2.0, seconds + config.help_after)
			stage.sparks().flash(Glow.RING, target.middle(), _color, target.side * 1.5, 0.4)
			_wear(_taker)
			_wear_others(0.0)


# Un attacco che prende tutti: quello che protegge il bersaglio si vede su ognuno.
func _wear_others(wait: float) -> void:
	if stage.takes_everyone():
		for who: int in stage.standing():
			if who != _taker and stage.can_move(who):
				stage.later(wait, stage.wear.bind(who, stage.numbers().shield_sheet, _color))


## Il colpo del boss arriva intero addosso a qualcuno: nessuno lo devia, lo incrocia o
## ci mette un muro, e la mossa di chi aiuta non si disegna lì.
func lands_whole() -> bool:
	return _helper == NOBODY or misses() or _data.style == Style.RESCUES or (_data.takes() and _taker == _helper and _data.scene != DuelIntervention.Scene.ON_TARGET)


## Dove va a finire un colpo del boss diretto a target: su chi si è messo in mezzo, contro il muro,
## di fianco se viene deviato, contro chi gli salta addosso.
func blow_spot(target: int) -> Vector3:
	if lands_whole():
		return stage.place_of(target)
	match _data.style:
		Style.DEFENDS:
			return guard_point(_taker)
		Style.DEFLECTS:
			return stage.place_of(_taker) + _aside(stage.figure_of(_taker))
		Style.ASSISTS:
			return stage.place_of(_taker).lerp(stage.boss_place(), stage.numbers().cross_share)
	return stage.place_of(_taker)


## Vero se il colpo trova qualcosa di fermo sulla sua strada.
func stops_blow() -> bool:
	return not lands_whole() and _data.style != Style.DEFLECTS


## Vero se chi interviene resta col corpo fra il bersaglio e il boss (non se gli corre solo addosso).
func stands_between() -> bool:
	return _helper != NOBODY and (_data.takes() or _data.style == Style.DEFENDS)


## Vero se i colpi li prende lui al posto del bersaglio.
func takes_it() -> bool:
	return _helper != NOBODY and _data.takes() and _taker == _helper


## Un colpo del boss è in volo e arriva fra seconds secondi: bolt è la sua luce, hit il suo numero.
func hit_flies(bolt: int, seconds: float, hit: int = 0) -> void:
	if _helper == NOBODY or _data.style == Style.RESCUES:
		return
	if stage.takes_everyone() and _data.style != Style.ASSISTS:
		stage.wear(_taker, stage.numbers().shield_sheet, _color)
		_wear_others(0.0)
		return
	# L'attacco speciale resta sul domatore anche se qualcuno gli sta davanti: lì il
	# colpo solo si indebolisce, come con un muro.
	if _data.takes() and _taker == _helper:
		# Il parafulmine: il disegno cade su chi si è messo in mezzo.
		if _data.scene == DuelIntervention.Scene.ON_TARGET:
			_draw_when(seconds, stage.place_of(_taker))
		return
	var config: DuelStageConfig = stage.numbers()
	var target: DuelFigure = stage.figure_of(_taker)
	var length: float = stage.place_of(_taker).distance_to(stage.boss_place())
	# A che punto della strada lo incontra.
	var along: float = 1.0 - config.guard_step / length
	var push: Vector3 = Vector3.ZERO
	if _data.style == Style.ASSISTS:
		along = 1.0 - config.cross_share
	elif _data.style == Style.DEFLECTS:
		along = 1.0 - config.wave_step / length
		push = _aside(target)
	stage.sparks().bend(bolt, push, along, config.weak_bolt)
	var meets: float = seconds * DuelSparks.time_at(along)
	if stage.boss_figure().hits_by_hand():
		# Si incontrano dove arriva la mano, quando arriva.
		meets = maxf(seconds - 0.05, 0.0)
		stage.later(meets, func() -> void: _meet(stage.hand_point()))
	elif stage.boss_figure().uses_voice():
		var voice: DuelVoice = stage.boss_figure().voice()
		voice.bend(hit, push, along, 0.0 if _data.style == Style.DEFENDS else config.weak_bolt)
		meets = maxf(seconds - stage.boss_figure().body().voice_seconds * (1.0 - along), 0.0)
		stage.later(meets, func() -> void: _meet(voice.point_of(hit, along)))
	else:
		stage.later(meets, _meet.bind(stage.sparks().point_of(bolt, along)))
	if _away.has(_helper):
		# Chi è corso incontro al boss salta sul colpo.
		stage.later(maxf(meets - config.cross_hop_seconds * 0.5, 0.0), _jump_at)
	if _draws_near():
		_draw_when(meets, guard_point(_taker) if _data.style == Style.DEFENDS else stage.place_of(_taker))


# Il disegno della mossa in spot, in tempo per battere fra seconds secondi. Se
# quello di prima dura ancora basta lui.
func _draw_when(seconds: float, spot: Vector3) -> void:
	var sheet: VfxSheet = _sheet()
	var starts: float = maxf(seconds - stage.numbers().lead_of_sheet(sheet), 0.0)
	if stage.clock() + starts < _drawn_until:
		return
	_drawn_until = stage.clock() + starts + (sheet.frame_count / sheet.fps if sheet != null else 0.8)
	stage.later(starts, _draw_near.bind(sheet, spot, stage.figure_of(_taker).side))


func _jump_at() -> void:
	if stage.can_move(_helper):
		stage.figure_of(_helper).hop_home(stage.numbers().cross_hop, stage.numbers().cross_hop_seconds)


# Dove passa un colpo deviato, di fianco al bersaglio.
func _aside(target: DuelFigure) -> Vector3:
	return _toward_boss(_taker).cross(Vector3.UP) * target.side * stage.numbers().miss_aside


# Vero se il disegno della mossa sta attorno al bersaglio, non sul boss.
func _draws_near() -> bool:
	return (_data.style == Style.DEFENDS and not _data.takes()) or _data.scene == DuelIntervention.Scene.ON_TARGET


func _draw_near(sheet: VfxSheet, spot: Vector3, side: float) -> void:
	if sheet == null:
		stage.wear(_taker, stage.numbers().shield_sheet if _data.style == Style.DEFENDS else null, _color)
	else:
		stage.show_sheet(sheet, spot, side * (stage.numbers().guard_size if _data.style == Style.DEFENDS else stage.numbers().around_size), _color)


# Il colpo e l'aiuto si incontrano in at.
func _meet(at: Vector3) -> void:
	var config: DuelStageConfig = stage.numbers()
	match _data.style:
		Style.ASSISTS:
			stage.sparks().flash(Glow.SLASH, at, _color, config.star_size, 0.26)
			stage.sparks().flash(Glow.STAR, at, _color, config.star_size * 0.7, 0.24)
		Style.DEFENDS:
			stage.sparks().flash(Glow.RING, at, _color, config.star_size, 0.3)
		Style.DEFLECTS:
			for k: int in 2:
				stage.sparks().flash(Glow.RING, at, _color, config.star_size * (0.9 + 0.5 * k), 0.34, 0.06 * k)
			# Il bersaglio si scansa dall'altra parte.
			if stage.can_move(_taker):
				var target: DuelFigure = stage.figure_of(_taker)
				target.lunge(-_aside(target) * config.dodge_share, config.dodge_seconds.x, config.dodge_seconds.y)


## Un colpo è arrivato: quello deviato continua oltre il bersaglio.
func hit_lands(color: Color) -> void:
	if _helper == NOBODY or misses() or _data.style != Style.DEFLECTS or stage.boss_figure().hits_by_hand() or stage.boss_figure().uses_voice() or stage.boss_figure().shoots():
		return
	var config: DuelStageConfig = stage.numbers()
	var target: DuelFigure = stage.figure_of(_taker)
	var from: Vector3 = target.middle() + _aside(target)
	stage.sparks().fly(from, from - _toward_boss(_taker) * config.miss_beyond + _aside(target) * 0.6, color, config.bolt_width * config.weak_bolt, config.miss_seconds)


## Un mostro è caduto mentre era davanti a un altro: torna steso al suo posto.
func fallen(fighter: int) -> void:
	if _away.has(fighter):
		_away.erase(fighter)
		stage.figure_of(fighter).home = stage.own_place(fighter)
		stage.refresh_target()


## Finiti i colpi: chi si era messo in mezzo torna al suo posto. Chi assiste no,
## deve ancora colpire.
func attack_over() -> void:
	var config: DuelStageConfig = stage.numbers()
	for who: int in _away.duplicate():
		if who == _helper and _runs() and _data.strikes():
			continue
		# Prima si vede il contraccolpo.
		stage.later(config.recoil_seconds, _return.bind(who))
		stage.occupy(config.recoil_seconds + config.back_seconds)


func _return(who: int) -> void:
	if _away.has(who):
		fallen(who)
		stage.figure_of(who).hop_home(stage.numbers().back_hop, stage.numbers().back_seconds)


# --- Dopo i colpi ---

## Sta per arrivare quello che fa l'intervento. Se ferisce il boss parte il colpo:
## la scena è occupata fino a quando arriva, e i numeri nascono lì.
func ending() -> void:
	if _helper == NOBODY or _data == null:
		return
	var config: DuelStageConfig = stage.numbers()
	var after: float = stage.busy_for()
	if not _data.strikes():
		if _data.style == Style.RESCUES:
			stage.later(after, _glow)
			stage.occupy(after + config.help_after * 0.6)
		return
	var sheet: VfxSheet = _sheet()
	var impact: float = maxf(config.help_dash, config.lead_of_sheet(sheet))
	stage.later(after, _strike.bind(sheet, impact))
	stage.occupy(after + impact)


func _strike(sheet: VfxSheet, impact: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	_striking = true
	_drawn_until = 0.0
	stage.later(impact - config.lead_of_sheet(sheet), _draw_on_boss.bind(0.0))
	if not stage.can_move(_helper):
		return
	var figure: DuelFigure = stage.figure_of(_helper)
	stage.light_floor(_helper, _color)
	if not _away.has(_helper):
		figure.cast(config.line() * config.cast_step, 0.0, config.back_seconds)
		return
	fallen(_helper)
	stage.kick_ground(figure.feet)
	stage.look(config.strike_shot, impact + (config.flow.settle if config.flow != null else 0.0), _helper)
	figure.strike(stage.reach_of(_helper), 0.0, impact, config.back_seconds)


# La luce del soccorso, quando i colpi sono finiti.
func _glow() -> void:
	var target: DuelFigure = stage.figure_of(_aimed)
	stage.sparks().flash(Glow.DRAW, target.middle(), _color, target.side * 1.8, stage.numbers().help_after)


## I numeri sul boss: vero se sono del colpo di fine attacco, che ha la sua scena.
func struck() -> bool:
	if not _striking:
		return false
	_striking = false
	var config: DuelStageConfig = stage.numbers()
	var duel: DuelMoveData = DuelStageConfig.duel_of(_move)
	if _sheet() != null and duel != null:
		stage.react_boss(duel, config.again_strength)
	else:
		stage.hurt_boss_view(_color, _runs())
	stage.freeze(config.hit_stop_seconds)
	stage.occupy(config.help_after)
	return true


# --- Il disegno della mossa ---

# Quello che ha per il duello; una trappola mostra il suo morso.
func _sheet() -> VfxSheet:
	var duel: DuelMoveData = DuelStageConfig.duel_of(_move)
	if duel == null:
		return null
	return duel.hit_sheet if duel.hit_sheet != null else duel.trigger_sheet


# Il disegno addosso al boss, che lo sente (un colpo di fine attacco lo sente
# quando arrivano i numeri).
func _draw_on_boss(delay: float) -> void:
	var sheet: VfxSheet = _sheet()
	if sheet == null or stage.clock() < _drawn_until:
		return
	_drawn_until = stage.clock() + sheet.frame_count / sheet.fps
	var duel: DuelMoveData = DuelStageConfig.duel_of(_move)
	if duel.hit_sheet == null:
		stage.later(delay, stage.show_trap.bind(sheet, 0.0, _color))
	else:
		stage.later(delay, stage.show_hit.bind(sheet, _color))
	if not _striking:
		stage.later(delay + stage.numbers().lead_of_sheet(sheet), stage.react_boss.bind(duel, stage.numbers().again_strength))


# Scudo, bolla o cura attorno a chi li riceve.
func _wear(who: int) -> void:
	var sheet: VfxSheet = _move.vfx_sheet if _move != null else null
	if sheet == null and _data.has(DuelInterventionPart.Kind.LOSE_HITS):
		sheet = stage.numbers().shield_sheet
	elif sheet == null and (_data.has(DuelInterventionPart.Kind.HEAL) or _data.has(DuelInterventionPart.Kind.TURN_BACK)):
		sheet = stage.numbers().heal_sheet
	stage.wear(who, sheet, _color)
