class_name DuelActs
extends RefCounted
## Le coreografie del duello (docs/PIANO_REGIA_DUELLO.md, sezione 5): come si
## gioca l'azione di un mostro. Ce ne sono sei (DuelMoveData.Act) e la sceglie
## il gesto della mossa; i tempi stanno in data/config/duel_stage.tres.
## È un pezzo del regista, non un sistema a parte: lo crea DuelStage, di cui usa
## figure, camera, bagliori e orologio.
## Un'azione ha due tempi: begin (la conferma: carica e viaggio, la scena resta
## occupata fino all'impatto) e land (l'impatto: il duello ha appena detto i
## numeri). Così numeri, barre e suoni nascono insieme al colpo.
## A colpire è il disegno della mossa, o il mostro in persona: niente sfere di
## luce in più che volano sul boss (Davide, 2026-12-23).

const Act = DuelMoveData.Act
const Kind = DuelSparks.Kind
const NOBODY: int = -2

var stage: DuelStage

## Chi sta agendo (NOBODY = nessuno), con che coreografia e che tempi.
var _fighter: int = NOBODY
## Chi ha dato l'ultimo colpo (DuelStage.EVERYONE = nessuno in particolare).
var _striker: int = DuelStage.EVERYONE
var _act: Act = Act.ASSAULT
var _numbers: DuelAct
var _good: bool = false
var _is_base: bool = false
## Vero se l'ultimo impatto era un colpo sul boss.
var _strikes: bool = false
## La mossa dell'ultimo impatto, se ha il suo colpo disegnato per il duello.
var _hit: DuelMoveData
## Il colpo dell'attacco base in corso (null = la corsa e il lampo bianco).
var _base_hit: DuelMoveData
## Come lo cambiano i frutti di chi attacca (null = nessun frutto).
var _look: FruitRecipe
## Su chi va una mossa di sostegno (-1 = il domatore), e il bersaglio scelto.
var _receivers: PackedInt32Array = PackedInt32Array()
var _aimed: int = NOBODY
## Con DuelFlow: la mossa chiude (c'è il taglio a tutto schermo), e in quale modo la si riprende.
var _closing: bool = false
var _way: int = -1


func _init(director: DuelStage) -> void:
	stage = director


## Vero se è il mostro di cui è stata confermata l'azione.
func is_acting(fighter: int) -> bool:
	return fighter == _fighter


## Vero se l'ultimo impatto aveva il suo colpo disegnato per il duello.
func drew_hit() -> bool:
	return _hit != null


## Vero se l'ultimo impatto era un colpo sul boss.
func strikes() -> bool:
	return _strikes


## Il mostro su cui si vede scudo o cura (-1 = nessuno: è il domatore, che quei
## disegni li ha già attorno, o tutta la squadra).
func wearer() -> int:
	return _receivers[0] if _act == Act.SUPPORT and _receivers.size() == 1 else -1


## Per le prove: su chi è andata la luce dell'ultima mossa di sostegno.
func receivers() -> PackedInt32Array:
	return _receivers


## Il bersaglio scelto per scudi, cure e protezioni (-1 = il domatore).
func aim_support(who: int) -> void:
	_aimed = who


## Come sarà il prossimo attacco base (null = senza frutti).
func dress_base(look: FruitRecipe) -> void:
	_look = look


## Nessuno sta agendo.
func rest() -> void:
	_fighter = NOBODY
	_good = false
	_strikes = false
	_hit = null


## Fra quanto arriva il colpo appena confermato (si chiede subito dopo begin).
func time_to_impact() -> float:
	return _numbers.impact() if _numbers != null else 0.0


## La conferma: chi agisce si carica e il colpo parte. La scena resta occupata
## fino all'impatto. closing = la mossa chiude: fra la carica e la corsa c'è il
## taglio a tutto schermo, e dopo il colpo la scena respira.
func begin(fighter: int, choice: int, color: Color, closing: bool = false) -> void:
	var config: DuelStageConfig = stage.numbers()
	var move: TechniqueData = stage.move_of(fighter, choice)
	_fighter = fighter
	_good = false
	_is_base = move == null
	_strikes = false
	_act = config.act_of(move)
	_numbers = config.numbers_of(_act, move == null)
	if closing:
		stage.later(_numbers.charge, stage.moments().show_cut.bind(PackedInt32Array([fighter]), move.display_name if move != null else "", color))
		_numbers = _numbers.duplicate() as DuelAct
		_numbers.charge += config.cut_seconds
		_numbers.after = maxf(_numbers.after, config.closing_after)
	_receivers = _who_receives(fighter, move) if _act == Act.SUPPORT else PackedInt32Array()
	_aimed = NOBODY
	var figure: DuelFigure = stage.figure_of(fighter)
	var forward: Vector3 = config.line() * config.cast_step
	_closing = closing
	_way += 1
	if config.flow != null and not closing:
		# Lascia chi si carica insieme a lui; se la strada è tanto lunga che dovrebbe
		# correre troppo parte un po' prima, e finisce di arrivare un po' dopo.
		var ends: float = _numbers.impact() + config.flow.settle
		var needs: float = config.flow.seconds_for(_first_view(fighter), _last_view(fighter))
		var leaves: float = clampf(ends - needs, _numbers.charge * config.flow.early, _numbers.charge)
		ends = clampf(leaves + needs, ends, ends + config.flow.settle)
		# Se la mossa è scelta in fretta, con la camera ancora lontana da lui, passargli accanto
		# vorrebbe dire correre: va dritta dove arriva il colpo.
		var here: DuelShot = stage.camera().place()
		if config.flow.seconds_for(here, _first_view(fighter)) * config.flow.pass_haste > leaves:
			ends = clampf(config.flow.seconds_for(here, _last_view(fighter)), _numbers.impact(), ends + config.flow.settle)
			stage.travel([_last_view(fighter)], PackedFloat32Array([ends]), _star(fighter))
		else:
			stage.travel([_first_view(fighter), _last_view(fighter)], PackedFloat32Array([leaves, ends]), _star(fighter))
		if _act == Act.SUPPORT:
			stage.clear_way(_first_view(fighter), fighter, lerpf(_numbers.charge, ends, 0.6))
	else:
		stage.look(stage.with_face(stage.shot_on(config.confirm_shot, fighter), true), _numbers.charge - (config.cut_seconds if closing else 0.0), fighter)
	match _act:
		Act.ASSAULT:
			figure.strike(stage.reach_of(fighter), _numbers.charge, _numbers.travel, config.back_seconds)
		Act.LEAP:
			figure.leap(stage.reach_of(fighter), _numbers.charge, _numbers.travel, config.leap_height, config.back_seconds)
		Act.SHOT:
			figure.cast(forward, _numbers.charge, config.back_seconds)
		Act.PLACE:
			figure.place(forward, _numbers.charge, config.back_seconds)
		Act.SKY:
			figure.look_up(_numbers.charge, _numbers.travel + config.contact_seconds)
		Act.SUPPORT:
			figure.gather(_numbers.charge, _numbers.travel)
	# La luce che si raccoglie mentre si carica.
	stage.sparks().flash(Kind.HALO, figure.middle(), color, figure.side * 1.5, _numbers.charge * 1.3)
	stage.later(_numbers.charge, _launch.bind(fighter, choice, color))
	var lead: float = config.lead_of(move)
	var hit: VfxSheet = DuelStageConfig.hit_sheet_of(move)
	if _is_base:
		_base_hit = _base_hit_of(fighter)
		hit = _base_hit.hit_sheet if _base_hit != null else null
		lead = config.lead_of_sheet(hit)
	if _is_base and hit != null:
		_show_base(hit, color, maxf(_numbers.impact() - lead, 0.0))
	elif hit != null and not DuelMoveData.strikes_later(move):
		stage.later(maxf(_numbers.impact() - lead, 0.0), stage.show_hit.bind(hit, color))
	elif move != null and _lay_of(move) != null:
		# Quello che posa adesso: scoppierà, o scatterà, più avanti.
		lead = config.lead_of_sheet(_lay_of(move))
		stage.later(maxf(_numbers.impact() - lead, 0.0), (stage.show_hit if DuelMoveData.strikes_later(move) else stage.show_laid).bind(_lay_of(move), color))
	elif _drawn_early(move) and lead > 0.0:
		stage.later(maxf(_numbers.impact() - lead, 0.0), stage.show_move.bind(fighter, choice))
	stage.occupy(_numbers.impact())


# Il colpo disegnato del suo attacco base, o null.
func _base_hit_of(fighter: int) -> DuelMoveData:
	var shot: BaseShotData = stage.base_shot_of(fighter)
	if shot != null and _look != null:
		# Può aver preso la forma di un compagno.
		shot = _look.shot
	return shot.duel_hit(_look != null and _look.beam) if shot != null else null


# Il colpo dell'attacco base, come lo cambiano i frutti: quanti, dove, quanto grandi, di che colore.
func _show_base(hit: VfxSheet, color: Color, delay: float) -> void:
	if _look == null:
		stage.later(delay, stage.show_hit.bind(hit, color))
		return
	var config: DuelStageConfig = stage.numbers()
	var size: float = clampf(1.0 + (_look.size - 1.0) * config.fruit_size_share, 0.4, config.fruit_size_max)
	var rooted: bool = _look.shot.duel_rooted
	var tall: float = stage.boss_figure().side
	# Cresce attorno al petto del boss, se no gli passerebbe sopra la testa.
	var sinks: float = 0.0 if rooted else (1.0 - size) * config.fruit_chest
	var copies: Array[FruitRecipe.Copy] = _look.arrange().slice(0, config.fruit_copies_most)
	var spots: Array[Vector2] = _base_spots(copies, rooted)
	var turns: int = clampi(_look.flurry, 1, maxi(config.fruit_copies_most / copies.size(), 1))
	for n: int in turns:
		# I colpetti dopo il primo cadono un po' qua e un po' là.
		var off: Vector2 = Vector2.ZERO if n == 0 else Vector2.from_angle(n * FruitSteer.GOLDEN) * config.fruit_flurry
		for k: int in copies.size():
			var tint: TypeData = _look.tint(k)
			var spot: Vector2 = spots[k] + (Vector2(off.x, 0.0) if rooted else off)
			stage.later(delay + (n * copies.size() + k) * config.fruit_copy_delay * (1.0 if turns * copies.size() <= 5 else 0.5), stage.show_hit.bind(hit, tint.color if tint != null else color, size, spot.x * tall, (spot.y + (sinks if not rooted else 0.0)) * tall))
	var row_color: Color = _look.tint(0).color if _look.tint(0) != null else color
	for k: int in copies.size():
		if copies[k].tied_to > k and copies[k].tied_to < copies.size():
			stage.later(_numbers.impact(), stage.fruit_view().tie.bind(spots[k] * tall, spots[copies[k].tied_to] * tall, row_color))
	if _look.sky:
		stage.later(maxf(_numbers.impact() - config.fruit_road_seconds, 0.0), stage.fruit_view().drop_in.bind(_look.shot, row_color, minf(_numbers.impact(), config.fruit_road_seconds)))
		return
	for step: ShotRoad.Step in _look.roads:
		if stage.fruit_view().has_way(step.kind):
			stage.later(maxf(_numbers.impact() - config.fruit_road_seconds, 0.0), stage.fruit_view().approach.bind(step.kind, _look.shot, row_color, minf(_numbers.impact(), config.fruit_road_seconds)))
			break


# Dove sta ogni colpo attorno al petto del boss: di lato e in alto, in parti della sua altezza.
func _base_spots(copies: Array[FruitRecipe.Copy], rooted: bool) -> Array[Vector2]:
	var config: DuelStageConfig = stage.numbers()
	var spots: Array[Vector2] = []
	var around: bool = copies.any(func(copy: FruitRecipe.Copy) -> bool: return absf(copy.turn) > PI * 0.5)
	for k: int in copies.size():
		var lane: float = FruitRecipe.lane(k, copies.size())
		var copy: FruitRecipe.Copy = copies[k]
		if rooted:
			# Escono da terra: stanno tutti in fila.
			spots.append(Vector2(lane * config.fruit_copy_step, 0.0))
		elif _look.beam:
			# Un raggio di lato non si vedrebbe.
			spots.append(Vector2(0.0, -lane * config.fruit_beam_rise))
		else:
			var ring: Vector2 = Vector2(sin(copy.turn), cos(copy.turn) - (0.0 if around else 1.0)) * config.fruit_ring if copy.leans else Vector2.ZERO
			spots.append(ring + Vector2(copy.side * config.fruit_copy_step + signf(copy.aside) * config.fruit_tied_step, -copy.side * config.fruit_copy_rise))
	return spots


# Il disegno del lancio di una mossa che scoppia dopo, o null.
func _lay_of(move: TechniqueData) -> VfxSheet:
	var data: DuelMoveData = DuelStageConfig.duel_of(move)
	return data.lay_sheet if data != null else null


# Linee e coni attraversano il campo, la scia di una carica corre col mostro:
# partono al lancio. Chi ha una rincorsa (lead_of) parte in tempo per battere
# all'impatto. Tutto il resto si disegna all'impatto.
func _drawn_early(move: TechniqueData) -> bool:
	if DuelMoveData.strikes_later(move):
		return false
	# Il colpo disegnato per il duello parte per conto suo: qui resta la scia.
	if DuelStageConfig.hit_sheet_of(move) != null:
		return _act == Act.ASSAULT and DuelStageConfig.is_dash(move)
	return _numbers.drawn_at_launch or (_act == Act.ASSAULT and DuelStageConfig.is_dash(move)) or stage.numbers().lead_of(move) > 0.0


# Finita la carica: la corsa, il volo, il colpo che attraversa il campo.
func _launch(fighter: int, choice: int, color: Color) -> void:
	var move: TechniqueData = stage.move_of(fighter, choice)
	if _drawn_early(move) and (stage.numbers().lead_of(move) == 0.0 or DuelStageConfig.hit_sheet_of(move) != null):
		stage.show_move(fighter, choice)
	# Il colpo è già arrivato (il duello non ha aspettato): niente viaggio.
	if not is_acting(fighter):
		return
	var config: DuelStageConfig = stage.numbers()
	var figure: DuelFigure = stage.figure_of(fighter)
	if config.flow == null:
		stage.look(_last_view(fighter), _numbers.travel + config.follow_seconds, _star(fighter))
	elif _closing:
		# Sotto al taglio a tutto schermo si è già spostata: da lì corre col colpo.
		stage.travel([_first_view(fighter), _last_view(fighter)], PackedFloat32Array([0.0, _numbers.travel + config.flow.settle]), _star(fighter))
	match _act:
		Act.ASSAULT, Act.LEAP:
			stage.kick_ground(figure.home)
		Act.SUPPORT:
			for who: int in _receivers:
				stage.sparks().flash(Kind.BEAM, stage.figure_of(who).home, color, config.beam_height, _numbers.travel + _numbers.after * 0.8)


# Da dove si vede arrivare il colpo. Chi tira da lontano resta al suo posto: deve
# vedersi anche se sta indietro.
func _last_view(fighter: int) -> DuelShot:
	var config: DuelStageConfig = stage.numbers()
	var shot: DuelShot = config.holding(_numbers.shot, stage.place_of(fighter)) if _act in [Act.SHOT, Act.SKY, Act.PLACE] else _numbers.shot
	if config.flow == null:
		return shot
	var view: DuelShot = config.flow.bent(shot, _way, true, config.flow.base_turn if _is_base else 1.0)
	# Chi ha il volto più in alto si guarda un po' più in alto, se no finisce sotto la sua barra.
	view.look_at.y += stage.boss_figure().body().blow_up * (config.flow.tall_place if _act == Act.PLACE else config.flow.tall_up)
	if _act == Act.LEAP:
		view.look_at.y += config.flow.leap_up
	return view


# Da dove si vede chi si carica, con la camera sempre in movimento.
func _first_view(fighter: int) -> DuelShot:
	var config: DuelStageConfig = stage.numbers()
	return stage.with_face(config.flow.bent(stage.shot_on(config.confirm_shot, fighter), _way, false, config.flow.base_turn if _is_base else 1.0), _closing)


# Chi colpisce non ha compagni davanti; chi aiuta li vuole tutti in vista.
func _star(fighter: int) -> int:
	return DuelStage.EVERYONE if _act == Act.SUPPORT else fighter


## Una mossa lanciata un giro fa sta per scoppiare: la luce si raccoglie dove
## era posata e nessuno si muove, neanche se chi l'ha lanciata è KO. Se ha il suo
## disegno parte adesso, con la sua rincorsa, al posto della luce.
func begin_burst(move: TechniqueData, color: Color) -> void:
	var config: DuelStageConfig = stage.numbers()
	rest()
	stage.look(config.field_shot, config.burst_seconds)
	var hit: VfxSheet = DuelStageConfig.hit_sheet_of(move)
	if hit != null:
		var lead: float = config.lead_of_sheet(hit)
		var wait: float = maxf(config.burst_seconds, lead)
		stage.later(wait - lead, stage.show_hit.bind(hit, color))
		stage.occupy(wait)
		return
	stage.sparks().flash(Kind.HALO, stage.hit_ground() + Vector3.UP * 0.4, color, config.burst_glow, config.burst_seconds * 1.2)
	stage.occupy(config.burst_seconds)


## Il boss fa un passo e finisce nelle trappole di queste mosse: si vedono
## aperte a terra e si chiudono quando ci mette il piede. Falso se nessuna ha
## il suo disegno (allora basta il lampo).
func begin_traps(moves: Array[TechniqueData]) -> bool:
	var config: DuelStageConfig = stage.numbers()
	var bite: float = 0.0
	var shown: int = 0
	for move: TechniqueData in moves:
		var data: DuelMoveData = move.duel if move.duel != null else move.source_file().duel
		if data == null or data.trigger_sheet == null:
			continue
		# Una sola al centro; le altre di lato, una per parte.
		var aside: float = ceilf(shown * 0.5) * (1.0 if shown % 2 == 1 else -1.0) * config.trap_spread
		stage.show_trap(data.trigger_sheet, aside, move.type.color)
		bite = maxf(bite, config.sheet_leads.get(data.trigger_sheet, 0.0))
		shown += 1
	if shown == 0:
		return false
	rest()
	stage.look(config.trap_shot if config.flow == null else config.flow.lifted(config.trap_shot), bite)
	stage.boss_figure().lunge(-config.line() * config.trap_step, bite, config.trap_after)
	stage.occupy(bite)
	return true


## Il morso: il boss si scuote ma non diventa bianco, così la trappola si vede.
func land_trap() -> void:
	var config: DuelStageConfig = stage.numbers()
	stage.boss_figure().shake(config.boss_shake * 1.4, 0.0)
	stage.quake(config.good_shake)
	stage.freeze(config.hit_stop_seconds)
	stage.kick_ground(stage.boss_figure().feet)
	stage.occupy(config.trap_after)


## L'impatto di un'azione. strikes = fa danno (allora il boss lo sente).
func land(fighter: int, choice: int, color: Color, strikes: bool, matchup: int) -> void:
	var acting: bool = fighter == _fighter
	if not acting:
		# Uno scoppio in ritardo: nessuno corre.
		_act = Act.SKY
		_numbers = stage.numbers().numbers_of(Act.SKY)
		_is_base = false
		_good = false
	_striker = fighter if acting else DuelStage.EVERYONE
	_fighter = NOBODY
	_strikes = strikes
	stage.occupy(_numbers.after)
	# Una mossa che si posa adesso mostra le fiamme quando scoppia.
	var laid: bool = acting and DuelMoveData.strikes_later(stage.move_of(fighter, choice))
	var config: DuelStageConfig = stage.numbers()
	var drawn: DuelMoveData = DuelStageConfig.duel_of(stage.move_of(fighter, choice))
	if acting and _is_base:
		drawn = _base_hit
	_hit = drawn if not laid and drawn != null and drawn.hit_sheet != null else null
	if _hit != null:
		# Il disegno è già partito: alla conferma, o in begin_burst.
		pass
	elif not laid and _lay_of(stage.move_of(fighter, choice)) == null and (not acting or not _drawn_early(stage.move_of(fighter, choice))):
		stage.show_move(fighter, choice)
	if _hit != null:
		stage.react_boss(_hit, config.hit_good_strength if matchup > 0 else 1.0)
	elif strikes:
		stage.hurt_boss_view(color, _act == Act.ASSAULT)
	if strikes:
		if _act == Act.LEAP:
			stage.kick_ground(stage.reach_of(fighter))
	elif _act == Act.SUPPORT:
		for who: int in _receivers:
			var figure: DuelFigure = stage.figure_of(who)
			stage.sparks().flash(Kind.RING, figure.middle(), color, figure.side * 1.1, 0.35)
	elif _hit != null:
		# Un colpo che non fa danno ma ha il suo disegno: niente sopra.
		pass
	elif _lay_of(stage.move_of(fighter, choice)) != null:
		pass
	elif _act == Act.PLACE:
		var spot: Vector3 = stage.spot_of(fighter, choice)
		stage.sparks().flash(Kind.STAR, spot + Vector3.UP * 0.4, color, 2.0, 0.3)
		stage.kick_ground(spot)
	else:
		stage.sparks().flash(Kind.HALO, stage.hit_point(), color, 3.6, 0.5)
		stage.sparks().flash(Kind.RING, stage.hit_point(), color, 3.0, 0.4)
	if strikes and matchup > 0:
		make_good(color)


## La mossa è buona (debolezza o reazione): la camera stringe, tutto si ferma
## un attimo, la scena dura un po' di più (l'attacco base no: resta corto).
func make_good(color: Color) -> void:
	if _good or not _strikes:
		return
	_good = true
	var config: DuelStageConfig = stage.numbers()
	var flow: DuelFlow = config.flow
	var slows: float = 0.0
	if flow != null:
		# Il mondo quasi si ferma e la camera gira attorno al boss.
		slows = flow.slow_seconds * (flow.base_slow if _is_base else 1.0)
		# I compagni non ricompaiono davanti alla camera mentre gira.
		stage.look(flow.orbited(config.impact_shot), flow.orbit_seconds, _striker)
		stage.slow(slows)
		stage.occupy(_numbers.after + slows)
	else:
		stage.look(config.impact_shot, config.impact_seconds)
	stage.freeze(config.hit_stop_seconds)
	stage.quake(config.good_shake)
	# Un colpo disegnato per il duello ha già il suo lampo: niente che lo copra.
	if _hit == null:
		stage.sparks().flash(Kind.STAR, stage.hit_point(), Color.WHITE, config.star_size * 1.7, 0.34)
		stage.sparks().flash(Kind.RING, stage.hit_point(), color, config.star_size * 2.0, 0.45, 0.05)
	if not _is_base:
		stage.occupy(_numbers.after + config.good_seconds + slows)


# Su chi va la luce: il bersaglio scelto; sé stesso per le mosse che non hanno
# effetto su nessun altro; altrimenti tutta la squadra col domatore.
func _who_receives(fighter: int, move: TechniqueData) -> PackedInt32Array:
	if _aimed != NOBODY:
		return PackedInt32Array([_aimed])
	var data: DuelMoveData = null
	if move != null:
		data = move.duel if move.duel != null else move.source_file().duel
	if data != null and data.is_own_only():
		return PackedInt32Array([fighter])
	if data != null and data.is_for_tamer():
		return PackedInt32Array([DuelStage.TAMER])
	return stage.standing()
