class_name DuelMoments
extends RefCounted
## I momenti forti del duello (docs/PIANO_REGIA_DUELLO.md, passo G5): quelli
## che si prendono la scena intera. Come DuelActs è un pezzo del regista, non un
## sistema a parte: lo crea DuelStage, di cui usa figure, camera, bagliori e
## orologio. Tempi e inquadrature stanno in data/config/duel_stage.tres.

const Kind = DuelSparks.Kind

## Quante volte si cercano i suoi occhi prima di aprirsi lì.
const EYES_ROUNDS: int = 3

var stage: DuelStage

## Quello che è successo a metà di un attacco e aspetta l'ultimo colpo per
## avere la sua scena.
var _waiting: Callable = Callable()
var _entering: bool = false


func _init(director: DuelStage) -> void:
	stage = director


## Un duello nuovo: niente resta di quello di prima.
func rest() -> void:
	_entering = false
	_waiting = Callable()


# --- L'entrata: gli occhi, il ruggito, la camera che arretra ---

func is_entering() -> bool:
	return _entering


func enter() -> void:
	var config: DuelStageConfig = stage.numbers()
	var times: Vector3 = config.entrance_times
	_entering = true
	var own: DuelShot = stage.boss_figure().body().eyes_shot
	var eyes: DuelShot = (own if own != null else config.eyes_shot).duplicate() as DuelShot
	eyes.look_at = stage.eyes_point()
	stage.boss_figure().meet_view(eyes.eye())
	eyes.look_at = stage.eyes_point()
	stage.camera().go(eyes, 0.0, 1.0)
	stage.camera().advance(0.0)
	stage.curtain_opened.emit(config.curtain_seconds)
	stage.light_eyes(config.prepare_eyes, times.x)
	stage.later(times.x, func() -> void:
		stage.look(config.roar_shot, config.roar_look_seconds)
		roar(stage.boss_name(), "", times.y + config.roar_look_seconds))
	stage.later(times.x + times.y, _step_back.bind(times.z))
	stage.occupy(times.x + times.y + times.z)


## L'entrata col boss già a terra (è appena caduto nella tana): niente ruggito, si
## vede che è steso e di chi è il primo turno.
func enter_floored() -> void:
	var config: DuelStageConfig = stage.numbers()
	var times: Vector3 = config.entrance_times
	_entering = true
	stage.look_close(0.0)
	stage.camera().advance(0.0)
	stage.curtain_opened.emit(config.curtain_seconds)
	stage.light_eyes(1.0, 0.0)
	stage.title_shown.emit("È A TERRA!", "il primo turno è tutto tuo", DuelStage.PARRY_COLOR, times.x + times.y)
	stage.later(times.x + times.y, _step_back.bind(times.z))
	stage.occupy(times.x + times.y + times.z)


## Come sopra, ma arrivando dalla scena in cui è caduto (ZonesEntrance), che finisce contro i suoi occhi: si
## riparte da lì, dall'ultimo fotogramma di prima, e la camera arretra.
func enter_on_eyes(frame: Texture2D) -> void:
	var config: DuelStageConfig = stage.numbers()
	var times: Vector3 = config.eyes_entrance_times
	_entering = true
	stage.boss_wakes(config.eyes_entrance_from)
	# Chi si sistema secondo da dove lo si guarda sposta anche gli occhi: si ripete finché stanno fermi.
	for again: int in EYES_ROUNDS:
		stage.look_in_eyes(0.0)
		stage.camera().advance(0.0)
		var shot: DuelShot = stage.camera().place()
		# Come le lascia la scena della tana, che gli arriva addosso da più lontano.
		stage.boss_figure().meet_view(shot.look_at + (shot.eye() - shot.look_at).normalized() * config.eyes_met_from)
	stage.look_in_eyes(0.0)
	stage.follow_eyes(true)
	stage.camera().advance(0.0)
	if frame != null:
		stage.frame_opened.emit(frame, config.frame_seconds)
	else:
		stage.curtain_opened.emit(config.curtain_seconds)
	stage.light_eyes(config.prepare_eyes, 0.0)
	stage.later(config.frame_seconds * 0.5, func() -> void: stage.boss_growled.emit())
	stage.later(times.x, func() -> void:
		stage.follow_eyes(false)
		stage.look_close(times.y * 0.55)
		stage.light_eyes(1.0, times.y)
		stage.title_shown.emit("È A TERRA!", "il primo turno è tutto tuo", DuelStage.PARRY_COLOR, times.y))
	stage.later(times.x + times.y, _step_back.bind(times.z))
	stage.occupy(times.x + times.y + times.z)


# La camera arretra fino alla generale, il boss si ricompone.
func _step_back(seconds: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	stage.camera().go(stage.roomy(config.wide_shot), seconds, 1.0)
	stage.boss_figure().hop_home(0.0, config.dim_seconds)
	stage.light_eyes(1.0, config.dim_seconds)
	stage.later(seconds, func() -> void: _entering = false)


## Invio, o il duello che non aspetta: l'entrata finisce qui.
func skip() -> void:
	if not _entering:
		return
	_entering = false
	stage.follow_eyes(false)
	stage.drop_plans()
	stage.cut_cleared.emit()
	_step_back(stage.numbers().skip_seconds)
	stage.free_in(stage.numbers().skip_seconds)


## Il boss si alza in tutta la sua altezza e ruggisce: scossa, onde, occhi
## accesi, la squadra spinta indietro, e il titolo a tutto schermo.
func roar(title: String, subtitle: String, seconds: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	var boss: DuelFigure = stage.boss_figure()
	boss.rear_up(config.roar_look_seconds)
	stage.light_eyes(config.roar_eyes, 0.1)
	stage.boss_roared.emit()
	stage.title_shown.emit(title, subtitle, config.threat_color, seconds)
	# L'onda parte dagli occhi. A chi è molto alto coprirebbe il volto proprio mentre urla: per lui una sola, tenue e larga.
	var tall: float = stage.boss_figure().crown().x
	var from: Vector3 = stage.boss_place() + Vector3.UP * tall * 0.5 if tall > 0.0 else stage.eyes_point()
	for k: int in 3:
		if tall <= 0.0:
			stage.sparks().flash(Kind.RING, from - config.line() * 0.6, config.threat_color, boss.side * (0.9 + 0.45 * k), 0.55, 0.12 * k)
		elif k == 0:
			stage.sparks().flash(Kind.RING, from, config.threat_color.darkened(0.6), tall * 2.2, 0.45, 0.0)
		stage.later(config.shake_seconds * 0.9 * k, stage.quake.bind(config.roar_shake))
	for who: int in stage.standing():
		stage.figure_of(who).recoil(-config.line() * config.recoil_distance * 0.8, 0.1)


# --- Il taglio a tutto schermo: CHIUDE! e All-Out ---

## I musi di who a tutto schermo, col titolo.
func show_cut(who: PackedInt32Array, title: String, color: Color) -> void:
	var faces: Array[Dictionary] = []
	for fighter: int in who:
		faces.append(stage.face_of(fighter))
	stage.cut_shown.emit(faces, title, color, stage.numbers().cut_seconds)


## Una mossa che chiude è arrivata: rallentatore, lampo, due onde d'oro.
func close(color: Color, drew_hit: bool = false) -> void:
	var config: DuelStageConfig = stage.numbers()
	stage.slow(config.slow_seconds)
	stage.flash_screen(color)
	# I cerchi coprirebbero il colpo disegnato per il duello.
	if drew_hit:
		return
	for k: int in 2:
		stage.sparks().flash(Kind.RING, stage.hit_point(), DuelStage.PARRY_COLOR, config.star_size * (1.5 + 0.5 * k), 0.4, 0.1 * (k + 1))


## L'All-Out: tutti si raccolgono, i musi a tutto schermo, poi partono uno
## dopo l'altro. La scena resta occupata finché arriva l'ultimo.
func all_out() -> void:
	var config: DuelStageConfig = stage.numbers()
	var who: PackedInt32Array = stage.standing()
	who.remove_at(who.find(DuelStage.TAMER))
	stage.look(config.squad_shot, config.all_out_charge)
	stage.surface(true)
	for fighter: int in who:
		var figure: DuelFigure = stage.figure_of(fighter)
		figure.set_tint(Color.WHITE)
		figure.gather(config.all_out_charge, config.cut_seconds)
		stage.sparks().flash(Kind.HALO, figure.middle(), DuelStage.PARRY_COLOR, figure.side * 1.5, config.all_out_charge * 1.3)
	stage.later(config.all_out_charge, show_cut.bind(who, "ALL-OUT!", DuelStage.PARRY_COLOR))
	var go: float = config.all_out_charge + config.cut_seconds
	stage.later(go, stage.look_close.bind(config.quick_dash + config.all_out_stagger * who.size()))
	for k: int in who.size():
		var leaves: float = go + config.all_out_stagger * k
		stage.later(leaves, stage.dash_in.bind(who[k]))
		if k < who.size() - 1:
			# Senza lampo bianco: quello è del colpo di tutti insieme.
			stage.later(leaves + config.quick_dash, stage.hurt_boss_view.bind(stage.element_color(who[k]), true, 0.0, false))
	stage.occupy(go + config.all_out_stagger * maxi(who.size() - 1, 0) + config.quick_dash)


## L'All-Out è arrivato: tutto si ferma sul colpo di tutti insieme.
func all_out_landed() -> void:
	var config: DuelStageConfig = stage.numbers()
	stage.flash_screen(Color.WHITE)
	stage.hurt_boss_view(Color.WHITE, true)
	stage.look_close(config.impact_seconds)
	stage.slow(config.slow_seconds)
	stage.quake(config.roar_shake)
	for k: int in 3:
		stage.sparks().flash(Kind.RING, stage.hit_point(), DuelStage.PARRY_COLOR, config.star_size * (1.6 + 0.6 * k), 0.5, 0.06 * k)
	stage.sparks().flash(Kind.STAR, stage.hit_point(), Color.WHITE, config.star_size * 2.2, 0.4)
	stage.later(config.all_out_seconds, stage.surface.bind(false))
	stage.occupy(config.all_out_seconds)


# --- Il turno del boss ---

## Finiti i colpi di un attacco: la scena di chi è caduto o si è salvato,
## oppure, se l'ultimo colpo è stato parato, l'onda che torna sul boss.
func attack_over(parried_by: DuelFigure) -> void:
	if _waiting.is_valid():
		var moment: Callable = _waiting
		_waiting = Callable()
		moment.call()
	elif parried_by != null:
		_send_back(parried_by)


# La parata dell'ultimo colpo: rallentatore, e la luce torna sul boss.
func _send_back(figure: DuelFigure) -> void:
	var config: DuelStageConfig = stage.numbers()
	var gold: Color = DuelStage.PARRY_COLOR
	stage.slow(config.parry_slow)
	stage.sparks().flash(Kind.STAR, figure.middle(), Color.WHITE, config.star_size * 1.3, 0.35)
	for k: int in 2:
		stage.sparks().flash(Kind.RING, figure.middle(), gold, figure.side * (1.8 + 0.8 * k), 0.4, 0.08 * k)
	var flight: float = config.parry_seconds - config.parry_slow
	stage.later(config.parry_slow, func() -> void:
		stage.sparks().fly(figure.middle(), stage.hit_point(), gold, config.shot_width * 1.3, flight))
	stage.later(config.parry_seconds, func() -> void:
		stage.sparks().flash(Kind.HALO, stage.hit_point(), gold, config.star_size, 0.3)
		stage.boss_figure().recoil(config.line() * config.recoil_distance))
	stage.occupy(config.parry_seconds)


## Il contrattacco: quando la parata è finita il mostro si carica e scatta.
func counter(fighter: int, color: Color) -> void:
	var config: DuelStageConfig = stage.numbers()
	var after: float = stage.busy_for()
	stage.later(after, func() -> void:
		var figure: DuelFigure = stage.figure_of(fighter)
		figure.set_tint(Color.WHITE)
		figure.strike(stage.reach_of(fighter), config.counter_charge, config.quick_dash, config.back_seconds)
		stage.sparks().flash(Kind.HALO, figure.middle(), color, figure.side * 1.5, config.counter_charge * 1.5)
		stage.look(config.strike_shot, config.counter_charge + config.quick_dash)
		stage.later(config.counter_charge, stage.kick_ground.bind(figure.home)))
	stage.occupy(after + config.counter_charge + config.quick_dash)


## Un mostro è KO: è già steso, la sua scena aspetta l'ultimo colpo.
func fallen(fighter: int) -> void:
	_waiting = func() -> void:
		var config: DuelStageConfig = stage.numbers()
		stage.look(stage.shot_on(config.fallen_shot, fighter), stage.quiet_views().seconds(config.close_seconds, _flow().fall_look), fighter)
		stage.slow(config.parry_slow)
		_name_it(stage.name_of(fighter), "è a terra", config.threat_color, config.fallen_seconds)


# Il titolo di chi è caduto o si è salvato, quando la camera è quasi su di lui.
func _name_it(title: String, subtitle: String, color: Color, seconds: float) -> void:
	var wait: float = stage.quiet_views().seconds(0.0, _flow().fall_look * _flow().fall_title)
	_in(wait, func() -> void: stage.title_shown.emit(title, subtitle, color, seconds))
	stage.occupy(wait + seconds)


## L'ultima salvezza: finito l'attacco lo si guarda ancora in piedi.
func stood() -> void:
	_waiting = func() -> void:
		var config: DuelStageConfig = stage.numbers()
		stage.look(config.squad_shot, stage.quiet_views().seconds(config.close_seconds, _flow().fall_look), DuelStage.EVERYONE)
		_name_it("ANCORA IN PIEDI", "ultima salvezza: una volta per duello", DuelStage.PARRY_COLOR, config.saved_seconds)


## La medusa ha salvato sé stessa o il domatore, tornando alla prima forma
## (name = come si chiamava prima).
func saved(fighter: int, title: String, saved_tamer: bool) -> void:
	_waiting = func() -> void:
		var config: DuelStageConfig = stage.numbers()
		var figure: DuelFigure = stage.figure_of(fighter)
		stage.look(config.squad_shot if saved_tamer else stage.shot_on(config.fallen_shot, fighter), stage.quiet_views().seconds(config.close_seconds, _flow().fall_look), DuelStage.EVERYONE if saved_tamer else fighter)
		_name_it(title, "salva il domatore: torna alla prima forma" if saved_tamer else "si salva: torna alla prima forma", DuelStage.SHIELD_COLOR, config.saved_seconds)
		stage.sparks().flash(Kind.BEAM, figure.home, DuelStage.SHIELD_COLOR, config.beam_height, config.saved_seconds * 0.7)
		if saved_tamer:
			stage.sparks().flash(Kind.RING, stage.figure_of(DuelStage.TAMER).middle(), DuelStage.SHIELD_COLOR, figure.side * 2.0, 0.5, 0.15)


## Il boss va a terra: cade, e quando tocca terra trema tutto.
func downed() -> void:
	var config: DuelStageConfig = stage.numbers()
	var falls: float = stage.boss_figure().touch_down_seconds()
	stage.look_close(stage.quiet_views().seconds(config.close_seconds, _flow().down_look))
	stage.later(falls, func() -> void:
		var spot: Vector3 = config.boss_at - config.line() * config.hit_before_boss * 0.5
		stage.quake(config.down_shake)
		for k: int in 3:
			stage.kick_ground(spot + config.line().cross(Vector3.UP) * (k - 1) * 1.6)
		for k: int in 2:
			stage.sparks().flash(Kind.RING, stage.boss_figure().middle(), DuelStage.PARRY_COLOR, config.star_size * (1.8 + 0.8 * k), 0.5, 0.1 * k))
	stage.occupy(falls + config.down_seconds)


## Metà vita: il boss ruggisce e dice cosa cambia.
func enraged(attacks: int, calm: bool = false) -> void:
	var config: DuelStageConfig = stage.numbers()
	# Se si sta rialzando, prima finisce.
	var after: float = stage.boss_figure().rising_seconds()
	_in(after, func() -> void:
		var boss: DuelBoss = stage.boss_figure()
		var strong: float = boss.enrage()
		var body: BossBodyData = boss.body()
		if body.rage_road.is_empty():
			stage.look(body.rage_shot if body.rage_shot != null else config.roar_shot, stage.quiet_views().seconds(config.roar_look_seconds, _flow().roar_look))
		else:
			var times: PackedFloat32Array = body.rage_times.duplicate()
			# Se arriva da lontano, alla prima ci mette quanto serve per non correre.
			if stage.quiet_views().on():
				times[0] = maxf(times[0], _flow().seconds_for(stage.camera().place(), body.rage_road[0]))
			stage.travel(body.rage_road, times, DuelStage.EVERYONE, DuelStage.EVERYONE, body.roads_as_they_are)
		_in(strong, func() -> void:
			stage.flash_screen(config.threat_color)
			roar("SI INFURIA!", ("ma senza collera: ancora %d attacchi a turno" if calm else "da adesso attacca %d volte a turno") % attacks, config.enraged_seconds))
		stage.occupy(strong + config.enraged_seconds))
	stage.occupy(after + config.enraged_seconds)


# I numeri della camera sempre in movimento (con quella di prima non si usano).
func _flow() -> DuelFlow:
	return stage.numbers().flow if stage.numbers().flow != null else DuelFlow.new()


# Fra seconds secondi della scena, o subito.
func _in(seconds: float, what: Callable) -> void:
	if seconds > 0.0:
		stage.later(seconds, what)
	else:
		what.call()


## La vena del sonno: si affloscia, sbuffa e torna su. Niente attacchi.
func slept() -> void:
	var config: DuelStageConfig = stage.numbers()
	var boss: DuelFigure = stage.boss_figure()
	stage.look_close(stage.quiet_views().seconds(config.close_seconds, _flow().sleep_look))
	boss.settle(config.sleep_shape, config.sleep_seconds * 0.35)
	stage.kick_ground(config.boss_at - config.line() * config.hit_before_boss * 0.5)
	stage.later(config.sleep_seconds * 0.7, boss.settle.bind(Vector2.ONE, config.sleep_seconds * 0.3))
	stage.occupy(config.sleep_seconds)


# --- L'attacco speciale (docs/PIANO_INTERVENTI.md, sezione 3) ---

## Il boss si carica, un turno prima: il cielo si scurisce, la luce gli corre
## addosso. Il buio e gli occhi accesi restano finché non attacca o lo perde.
func special_charges() -> void:
	var config: DuelStageConfig = stage.numbers()
	var boss: DuelFigure = stage.boss_figure()
	if config.flow != null:
		stage.blow_scenes().special_charges(config.special_seconds)
	else:
		stage.look(config.roar_shot, config.roar_look_seconds * 1.5)
	stage.darken(config.special_dark, config.special_seconds * 0.6)
	stage.light_eyes(config.roar_eyes, config.special_seconds * 0.6)
	boss.rear_up(config.special_seconds * 0.7)
	_gather_dark(config.special_seconds * 0.8)
	stage.later(config.special_seconds * 0.8, func() -> void:
		stage.sparks().flash(Kind.RING, boss.middle(), config.threat_color, boss.side * 1.3, 0.4)
		stage.quake(config.good_shake)
		boss.hop_home(0.0, config.dim_seconds))
	stage.occupy(config.special_seconds)


func _gather_dark(seconds: float) -> void:
	var boss: DuelFigure = stage.boss_figure()
	stage.sparks().flash(Kind.DRAW, boss.middle(), stage.numbers().threat_color, boss.side * 1.7, seconds)


## Sta per attaccare: torna buio, più di prima.
func special_comes() -> void:
	var config: DuelStageConfig = stage.numbers()
	stage.darken(1.0, config.prepare_seconds)
	_gather_dark(config.prepare_seconds)


## Il colpo è in volo e arriva fra seconds secondi: il suo disegno si chiude sul
## domatore in quell'istante.
func special_flies(attack: BossAttackData, seconds: float) -> void:
	var config: DuelStageConfig = stage.numbers()
	var tamer: DuelFigure = stage.figure_of(DuelStage.TAMER)
	if attack.hit_sheet != null and not stage.boss_figure().hits_by_hand() and not stage.boss_figure().shoots():
		stage.later(maxf(seconds - config.lead_of_sheet(attack.hit_sheet), 0.0), stage.show_boss_blow.bind(attack.hit_sheet, tamer, tamer.side * config.special_size, attack.type.color))
	stage.later(seconds, stage.flash_screen.bind(config.threat_color))


## È passato: trema tutto e il cielo torna com'era.
func special_over() -> void:
	var config: DuelStageConfig = stage.numbers()
	stage.quake(config.special_shake)
	stage.kick_ground(stage.figure_of(DuelStage.TAMER).home)
	stage.darken(0.0, config.special_after)
	stage.occupy(stage.busy_for() + config.special_after)


# --- Il finale ---

## Vinto: l'ultimo colpo al rallentatore, il boss crolla, quello che ha dentro svanisce e il
## cielo si calma. Il domatore gli volta le spalle, da vicino, poi la camera si allarga sulla squadra
## che esulta.
func won() -> void:
	var config: DuelStageConfig = stage.numbers()
	var slow: float = config.finale_slow
	var boss: DuelBoss = stage.boss_figure()
	var ends: float = boss.ending_seconds()
	stage.look_close(stage.quiet_views().to_boss(config.impact_seconds))
	stage.slow(slow)
	stage.flash_screen(Color.WHITE)
	stage.darken(0.0, slow)
	stage.quake(config.roar_shake)
	stage.sparks().flash(Kind.STAR, stage.hit_point(), Color.WHITE, config.star_size * 2.2, slow)
	stage.later(slow, func() -> void:
		stage.light_eyes(config.roar_eyes, 0.1)
		stage.boss_roared.emit()
		stage.redden(0.0, ends)
		var before: float = -minf(boss.model().death_start(), 0.0)
		boss.perish()
		stage.quake(config.down_shake)
		if not boss.body().end_road.is_empty():
			_follow_end(boss.body(), before, maxf(boss.body().end_seconds - ends + before, 0.0)))
	_crumble(slow, boss.ending_beats())
	stage.later(slow + ends, func() -> void:
		stage.look(config.win_shot, config.win_look_seconds, DuelStage.TAMER)
		stage.surface(true)
		stage.tamer_wins()
		for who: int in stage.standing():
			var figure: DuelFigure = stage.figure_of(who)
			figure.set_tint(Color.WHITE, config.dim_seconds)
			if who != DuelStage.TAMER:
				stage.later(config.win_seconds + 0.12 * who, figure.hop_home.bind(figure.side * 0.3, (config.victory_seconds - config.win_seconds) * 0.6)))
	stage.later(slow + ends + config.win_seconds, func() -> void:
		stage.look(config.victory_shot, config.victory_seconds - config.win_seconds))
	stage.occupy(slow + ends + config.victory_seconds)


# Un braccio alla volta batte a terra, poi crolla: polvere e scosse, e la camera si china a guardare
# quello che esce dalla gabbia.
func _crumble(from: float, beats: PackedFloat32Array) -> void:
	var config: DuelStageConfig = stage.numbers()
	var across: Vector3 = config.line().cross(Vector3.UP)
	for k: int in beats.size():
		var last: bool = k == beats.size() - 1
		stage.later(from + beats[k], func() -> void:
			stage.quake(config.down_shake * (1.0 if last else 0.45))
			for side: int in [-1, 0, 1] if last else [-1 if k % 2 == 0 else 1]:
				stage.kick_ground(config.boss_at + across * side * 2.4 - config.line() * absf(side) * 0.8))
	if stage.boss_figure().body().end_road.is_empty():
		stage.later(from + beats[-1] + config.remains_after, func() -> void:
			stage.look(config.remains_shot, config.remains_look_seconds))


# Il viaggio della camera nella fine di chi ce n'ha uno suo. late = quanto aspetta prima di cominciare a finire,
# skipped = quanto ne ha già saltato, se era a terra.
func _follow_end(body: BossBodyData, late: float, skipped: float) -> void:
	var road: Array[DuelShot] = []
	var times: PackedFloat32Array = PackedFloat32Array()
	for k: int in body.end_road.size():
		var at: float = body.end_times[k] + late - skipped
		if at > 0.8 or k == body.end_road.size() - 1:
			road.append(body.end_road[k])
			times.append(at)
	if stage.quiet_views().on():
		times[0] = maxf(times[0], _flow().seconds_for(stage.camera().place(), road[0]))
		for k: int in range(1, times.size()):
			times[k] = maxf(times[k], times[k - 1] + 0.3)
	stage.travel(road, times, DuelStage.EVERYONE, DuelStage.EVERYONE, body.roads_as_they_are)


## Perso: il domatore cade, la camera scende su di lui, il cielo si fa rosso.
func lost() -> void:
	var config: DuelStageConfig = stage.numbers()
	stage.slow(config.finale_slow)
	var low: DuelShot = config.defeat_shot.duplicate() as DuelShot
	low.look_at += stage.figure_of(DuelStage.TAMER).home
	stage.look(low, config.defeat_seconds * 0.55)
	stage.redden(1.0, config.defeat_seconds * 0.5)
	stage.light_eyes(config.roar_eyes, config.defeat_seconds * 0.5)
	# Prima il colpo al rallentatore, poi cade, poi la polvere.
	stage.later(config.finale_slow, stage.figure_of(DuelStage.TAMER).fall)
	stage.later(config.finale_slow + stage.figure_of(DuelStage.TAMER).fall_seconds, func() -> void:
		stage.kick_ground(stage.figure_of(DuelStage.TAMER).home)
		stage.quake(config.down_shake))
	stage.occupy(config.defeat_seconds)
