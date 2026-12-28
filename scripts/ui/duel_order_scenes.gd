class_name DuelOrderScenes
extends RefCounted
## Le scene degli ordini del domatore (docs/PIANO_ORDINI_DOMATORE.md, passo O3):
## prima il domatore che chiama, da vicino, poi quello che l'ordine cambia. Come
## DuelMoments è un pezzo del regista, non un sistema a parte: lo crea DuelStage.
## Quale scena tocca lo dice il genere dell'ordine, mai la classe. Tempi e
## inquadrature in data/config/duel_stage.tres, "Scene degli ordini".
## L'All-Out ha già la sua (DuelMoments.all_out).

const Kind = DuelOrderData.Kind
const Glow = DuelSparks.Kind
const CALL_COLOR: Color = DuelStage.ORDER_COLOR

var stage: DuelStage
## Il cambio che si sta mostrando: chi entra, a che stadio, al posto di chi (-1 = nessuno).
var _slot: int = -1
var _comer: DuelFighter
var _comer_stage: int = 1


func _init(director: DuelStage) -> void:
	stage = director


## La scena dell'ordine. target = chi si rialza (i+1); element = l'elemento che
## l'ordine passa alla prossima mossa; giver = chi l'ha appena usato (EVERYONE =
## nessuno); can_act = chi può ancora agire. I numeri arrivano quando finisce.
func play(order: DuelOrderData, target: int, element: TypeData, giver: int, can_act: PackedInt32Array) -> void:
	var config: DuelStageConfig = stage.numbers()
	var seconds: float = config.order_seconds_of(order.kind)
	var after: float = seconds - config.order_call
	_call(config.order_call, order.kind != Kind.FOCUS)
	if stage.quiet_views().on():
		stage.quiet_views().order(order.kind, _touched(order.kind, target, giver, can_act), config.order_call, seconds)
	match order.kind:
		Kind.FOCUS:
			_breathe(seconds)
		Kind.RESCUE:
			stage.later(config.order_call, _reach_out.bind(target - 1, after))
		Kind.WEAK_NOTCHES:
			stage.later(config.order_call, _mark_boss.bind(after))
		Kind.LAST_BOOST:
			stage.later(config.order_call, _rally.bind(can_act, after))
		Kind.SAME_ELEMENT:
			stage.later(config.order_call, _pass_on.bind(giver, can_act, element.color if element != null else CALL_COLOR, after))
		Kind.SWAP:
			stage.later(config.order_call, _change.bind(after))
		Kind.PROTECT:
			stage.later(config.order_call, _shelter.bind(target, after))
	stage.occupy(seconds)


# I mostri che un ordine tocca, nell'ordine in cui rispondono (-1 = il domatore).
func _touched(kind: Kind, target: int, giver: int, can_act: PackedInt32Array) -> PackedInt32Array:
	match kind:
		Kind.RESCUE, Kind.PROTECT:
			return PackedInt32Array([target - 1])
		Kind.SWAP:
			return PackedInt32Array([_slot])
		Kind.SAME_ELEMENT:
			if giver >= 0 and stage.standing().has(giver):
				return PackedInt32Array([giver]) + can_act
	return can_act


# La camera di prima va dove serve a ogni pezzo della scena; quella sempre in movimento ha già
# la sua strada (DuelQuietViews).
func _look(shot: DuelShot, seconds: float) -> void:
	if not stage.quiet_views().on():
		stage.look(shot, seconds)


# --- Il cambio con la riserva ---

## Sta per arrivare l'ordine "Cambia": al posto slot entra comer.
func expect(slot: int, comer: DuelFighter, comer_stage: int) -> void:
	_slot = slot
	_comer = comer
	_comer_stage = comer_stage


## Lo stesso cambio senza il domatore che chiama: chi ha colpito se ne va da sé.
func slip_out() -> void:
	var config: DuelStageConfig = stage.numbers()
	var seconds: float = config.order_seconds_of(Kind.SWAP) - config.order_call
	if stage.quiet_views().on():
		stage.quiet_views().slip_out(_slot, seconds)
	_change(seconds)
	stage.occupy(seconds)


## Il cambio è fatto: se la scena non è arrivata a mostrarlo, chi entra è già al suo posto.
func arrive() -> void:
	if _slot < 0:
		return
	var figure: DuelFigure = stage.figure_of(_slot)
	if _comer != null:
		stage.dress_fighter(_slot, _comer, _comer_stage)
	figure.home = stage.own_place(_slot)
	figure.snap_home()
	figure.appear(true, 0.0)
	_slot = -1
	_comer = null


# Chi esce corre dal domatore e svanisce accanto a lui (se è a terra svanisce dov'è); da lì
# parte chi entra, che salta al suo posto nella luce del suo elemento.
func _change(seconds: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	var slot: int = _slot
	if _comer == null:
		return
	var figure: DuelFigure = stage.figure_of(slot)
	var place: Vector3 = stage.own_place(slot)
	var tamer: DuelFigure = stage.figure_of(DuelStage.TAMER)
	var beside: Vector3 = tamer.home.lerp(place, config.swap_beside)
	var leave: float = seconds * config.swap_leave_share
	var enter: float = seconds * config.swap_enter_share
	_look(config.pushed(config.leaning(place), config.rescue_push), config.close_seconds)
	if stage.can_move(slot):
		figure.home = beside
		figure.hop_home(figure.side * 0.18, leave)
		stage.sparks().flash(Glow.DRAW, beside + Vector3.UP * figure.side * 0.4, CALL_COLOR, figure.side * 1.2, leave)
	else:
		stage.sparks().flash(Glow.DRAW, figure.home + Vector3.UP * figure.side * 0.25, CALL_COLOR, figure.side * 1.6, leave)
	stage.later(leave * 0.45, figure.appear.bind(false, leave * 0.5))
	stage.later(leave, func() -> void:
		# Il cambio può essere già finito (arrive), se nessuno aspettava la scena.
		if _comer == null:
			return
		stage.dress_fighter(slot, _comer, _comer_stage)
		var type: TypeData = _comer.monster.primary_type
		var color: Color = type.color if type != null else CALL_COLOR
		_comer = null
		figure.home = beside
		figure.snap_home()
		figure.set_tint(Color.WHITE)
		figure.home = place
		figure.appear(true, enter * 0.35)
		figure.hop_home(figure.side * 0.45, enter)
		stage.sparks().flash(Glow.HALO, beside + Vector3.UP * figure.side * 0.5, color, figure.side * 1.3, enter)
		stage.later(enter, func() -> void:
			stage.kick_ground(place)
			figure.flash(0.0, color)
			stage.quake(config.boss_shake)
			stage.sparks().flash(Glow.RING, figure.middle(), color, figure.side * 1.9, 0.45)
			stage.sparks().flash(Glow.BEAM, place, color, figure.side * 1.7, 0.5)))


# Il domatore alza la mano, la camera gli va addosso.
func _call(seconds: float, loud: bool) -> void:
	var config: DuelStageConfig = stage.numbers()
	var tamer: DuelFigure = stage.figure_of(DuelStage.TAMER)
	stage.order()
	tamer.set_tint(Color.WHITE)
	_look(config.pushed(config.order_shot, config.order_push), seconds * 0.6)
	if not loud:
		return
	tamer.bounce()
	stage.sparks().flash(Glow.RING, tamer.middle(), CALL_COLOR, tamer.side * 1.2, 0.45)
	stage.kick_ground(tamer.home)


# Concentrati: resta su di lui, la luce gli si raccoglie addosso e poi esplode.
func _breathe(seconds: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	var tamer: DuelFigure = stage.figure_of(DuelStage.TAMER)
	var drawn: float = seconds * 0.65
	stage.rest_tamer()
	tamer.gather(drawn * 0.6, drawn * 0.4)
	stage.sparks().flash(Glow.DRAW, tamer.middle(), DuelStage.SHIELD_COLOR, tamer.side * 2.2, drawn)
	stage.later(drawn, func() -> void:
		stage.order()
		stage.kick_ground(tamer.home)
		stage.sparks().flash(Glow.BEAM, tamer.home, DuelStage.SHIELD_COLOR, config.beam_height, 0.5)
		stage.sparks().flash(Glow.RING, tamer.middle(), DuelStage.SHIELD_COLOR, tamer.side * 2.0, 0.4))


# Soccorri: la camera scende su chi è a terra, la luce lo prende. Quando la
# scena finisce il duello lo rialza (risen).
func _reach_out(fighter: int, seconds: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	var figure: DuelFigure = stage.figure_of(fighter)
	_look(config.pushed(config.leaning(figure.home), config.rescue_push), config.close_seconds)
	stage.light_floor(fighter, DuelStage.HEAL_COLOR)
	stage.sparks().flash(Glow.DRAW, figure.home + Vector3.UP * figure.side * 0.25, DuelStage.HEAL_COLOR, figure.side * 1.8, seconds)
	stage.sparks().flash(Glow.BEAM, figure.home, DuelStage.HEAL_COLOR, config.beam_height, seconds + config.risen_seconds, seconds * 0.5)


## Chi era a terra si è rialzato per l'ordine: la scena resta su di lui.
func risen(fighter: int) -> void:
	var config: DuelStageConfig = stage.numbers()
	var figure: DuelFigure = stage.figure_of(fighter)
	figure.set_tint(Color.WHITE)
	figure.flash(0.05, DuelStage.HEAL_COLOR)
	stage.kick_ground(figure.home)
	stage.sparks().flash(Glow.RING, figure.middle(), DuelStage.HEAL_COLOR, figure.side * 1.8, 0.45)
	stage.occupy(config.risen_seconds)


## Una mossa parte con l'aiuto di un ordine: la luce del domatore è con lei.
func spent(fighter: int) -> void:
	var figure: DuelFigure = stage.figure_of(fighter)
	stage.sparks().flash(Glow.RING, figure.middle(), CALL_COLOR, figure.side * 1.7, 0.45)
	stage.sparks().flash(Glow.RING, stage.figure_of(DuelStage.TAMER).middle(), CALL_COLOR, stage.figure_of(DuelStage.TAMER).side * 1.4, 0.45)


# Angelo custode: la luce dello scudo si chiude su chi sarà salvato (0 = il domatore).
func _shelter(target: int, seconds: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	var figure: DuelFigure = stage.figure_of(DuelStage.TAMER if target == 0 else target - 1)
	if target > 0:
		_look(config.pushed(config.leaning(figure.home), config.rescue_push), config.close_seconds)
		figure.set_tint(Color.WHITE)
	stage.sparks().flash(Glow.BEAM, figure.home, DuelStage.SHIELD_COLOR, config.beam_height, seconds)
	stage.sparks().flash(Glow.RING, figure.middle(), DuelStage.SHIELD_COLOR, figure.side * 1.8, seconds * 0.6, seconds * 0.3)


# Punta il debole: la camera corre sul boss e il mirino gli si chiude addosso.
func _mark_boss(seconds: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	var boss: DuelFigure = stage.boss_figure()
	var shut: float = seconds * 0.4
	_look(config.crowd_shot, config.close_seconds)
	stage.sparks().flash(Glow.TARGET, boss.middle(), CALL_COLOR, boss.side * 1.5, seconds)
	stage.later(shut, func() -> void:
		boss.flash(0.0, CALL_COLOR)
		boss.shake(config.boss_shake, 0.0)
		stage.quake(config.good_shake))


# Tutti insieme: saltano uno dopo l'altro, e la luce sale sotto a ognuno.
func _rally(can_act: PackedInt32Array, seconds: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	_look(config.squad_shot, config.close_seconds)
	var gap: float = minf(config.rally_gap, seconds * 0.4 / maxi(can_act.size(), 1))
	for k: int in can_act.size():
		stage.later(config.close_seconds + gap * k, _cheer.bind(can_act[k], CALL_COLOR))


# Stesso elemento: brilla chi l'ha appena usato, poi il suo colore passa a chi
# deve ancora agire.
func _pass_on(giver: int, can_act: PackedInt32Array, color: Color, seconds: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	_look(config.squad_shot, config.close_seconds)
	if giver >= 0 and stage.standing().has(giver):
		var from: DuelFigure = stage.figure_of(giver)
		from.set_tint(Color.WHITE, config.close_seconds)
		from.flash(config.close_seconds, color)
		stage.sparks().flash(Glow.DRAW, from.middle(), color, from.side * 1.8, seconds * 0.45)
	for who: int in can_act:
		stage.later(maxf(seconds * 0.45, config.close_seconds), _cheer.bind(who, color))


# Un mostro risponde: salta (o smuove la terra, se è sottoterra) nella luce.
func _cheer(fighter: int, color: Color) -> void:
	var config: DuelStageConfig = stage.numbers()
	var figure: DuelFigure = stage.figure_of(fighter)
	stage.kick_ground(figure.home)
	stage.sparks().flash(Glow.BEAM, figure.home, color, figure.side * 1.7, config.rally_hop * 2.0)
	if stage.is_buried(fighter):
		return
	figure.set_tint(Color.WHITE)
	figure.flash(0.0, color)
	figure.hop_home(figure.side * 0.28, config.rally_hop)
