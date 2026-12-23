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
	stage.occupy(seconds)


# Il domatore alza la mano, la camera gli va addosso.
func _call(seconds: float, loud: bool) -> void:
	var config: DuelStageConfig = stage.numbers()
	var tamer: DuelFigure = stage.figure_of(DuelStage.TAMER)
	stage.order()
	tamer.set_tint(Color.WHITE)
	stage.look(config.pushed(config.order_shot, config.order_push), seconds * 0.6)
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
	stage.look(config.pushed(config.leaning(figure.home), config.rescue_push), config.close_seconds)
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


# Punta il debole: la camera corre sul boss e il mirino gli si chiude addosso.
func _mark_boss(seconds: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	var boss: DuelFigure = stage.boss_figure()
	var shut: float = seconds * 0.4
	stage.look(config.crowd_shot, config.close_seconds)
	stage.sparks().flash(Glow.TARGET, boss.middle(), CALL_COLOR, boss.side * 1.5, seconds)
	stage.later(shut, func() -> void:
		boss.flash(0.0, CALL_COLOR)
		boss.shake(config.boss_shake, 0.0)
		stage.quake(config.good_shake))


# Tutti insieme: saltano uno dopo l'altro, e la luce sale sotto a ognuno.
func _rally(can_act: PackedInt32Array, seconds: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	stage.look(config.squad_shot, config.close_seconds)
	var gap: float = minf(config.rally_gap, seconds * 0.4 / maxi(can_act.size(), 1))
	for k: int in can_act.size():
		stage.later(config.close_seconds + gap * k, _cheer.bind(can_act[k], CALL_COLOR))


# Stesso elemento: brilla chi l'ha appena usato, poi il suo colore passa a chi
# deve ancora agire.
func _pass_on(giver: int, can_act: PackedInt32Array, color: Color, seconds: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	stage.look(config.squad_shot, config.close_seconds)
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
