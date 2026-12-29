extends Node
## Prova della regia del duello (docs/PIANO_REGIA_DUELLO.md, passo G2), con la
## scena vera e il tempo della scena: nessuno cambia mai posto, chi ha la parola
## lo dicono cerchio, filo e un piccolo zoom, coi colpi in arrivo la camera è ferma, ogni azione sta
## dentro la sua durata massima, un duello intero va da solo fino in fondo.
## Opzione dopo "--": --quit-at-end (codice 1 se qualcosa non va).

const DUEL_SCENE: PackedScene = preload("res://scenes/boss_duel.tscn")
const SQUAD: DuelSetup = preload("res://data/duel/prova_famiglie.tres")
const FOURTH: MonsterData = preload("res://data/monsters/lemure.tres")
## Le durate massime della sezione 8 del piano (secondi); quelle delle mosse stanno in duel_acts_test.
const PASS_MAX: float = 0.8
const PREPARE_MAX: float = 0.6
const FRAME: float = 0.035
const NEAR: float = 0.02

const Acts = preload("res://scripts/ui/duel_acts_test.gd")

var _scene: Node3D
var _duel: DuelSystem
var _stage: DuelStage
var _camera: DuelCamera
var _clock: float = 0.0
## [nome del segnale, quando, argomenti], in ordine.
var _events: Array[Array] = []
var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	# Qui si prova la difesa di prima (parate e schivate); gli interventi li prova test_duel_interventions.
	(load("res://data/config/duel.tres") as DuelConfig).interventions = false
	(load("res://data/config/duel.tres") as DuelConfig).orders = false
	# Niente entrata del boss: la guarda test_duel_moments.
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	await _check_choice()
	await _check_action()
	await _check_boss_turn()
	await _check_knocked_out()
	await _check_mole()
	await _check_restart()
	for count: int in [2, 4]:
		await _check_whole_duel(count)
	print("La regia del duello: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _process(delta: float) -> void:
	_clock += delta


# Apre il duello con tanti mostri. targets = il boss mira a un mostro ogni
# tanti attacchi (0 = come nel gioco).
func _open(count: int, stage: int = 3, targets: int = 0) -> void:
	if _scene != null:
		_scene.queue_free()
		await get_tree().process_frame
	_scene = DUEL_SCENE.instantiate() as Node3D
	add_child(_scene)
	_duel = _scene.get_node(^"DuelSystem") as DuelSystem
	if DuelGate.practice_boss != null:
		_duel.boss = DuelGate.practice_boss
	# La regola del boss ha le sue prove (test_duel_boss_rules, test_duel_boss_attacks): qui i tempi di tutti.
	_duel.boss = _duel.boss.duplicate() as BossData
	_duel.boss.rule = null
	_stage = _scene.get_node(^"DuelStage") as DuelStage
	_events.clear()
	for signal_name: String in ["choices_offered", "action_confirmed", "action_resolved", "support_resolved", "turn_changed", "boss_target_changed", "boss_preparing", "boss_attack_started", "hit_incoming", "hit_resolved", "boss_attack_finished", "fighter_knocked_out", "duel_ended"]:
		_duel.connect(signal_name, func(...args: Array) -> void: _events.append([signal_name, _clock, args]))
	if targets > 0:
		_duel.config = _duel.config.duplicate() as DuelConfig
		_duel.config.monster_target_every = targets
	_duel.start(_squad(count, stage))
	_camera = _stage.get("_camera")


func _squad(count: int, stage: int) -> DuelSetup:
	var setup: DuelSetup = SQUAD.duplicate(true) as DuelSetup
	var fighters: Array[DuelFighter] = []
	for i: int in count:
		var fighter: DuelFighter = SQUAD.fighters[i % SQUAD.fighters.size()].duplicate() as DuelFighter
		if i >= SQUAD.fighters.size():
			fighter.monster = FOURTH
		fighter.stage = stage
		fighters.append(fighter)
	setup.fighters = fighters
	return setup


# L'inquadratura è quella dei dati, portata alle spalle di who.
func _follows(view: DuelShot, plain: DuelShot, who: int) -> bool:
	# Con un boss molto alto la camera guarda più in su e si allarga (roomy): il resto è uguale.
	var wanted: DuelShot = _stage.config.follow(plain, _stage.place_of(who), _stage.figure_of(who).side)
	return view.look_at.is_equal_approx(wanted.look_at) and is_equal_approx(view.distance, wanted.distance) and is_equal_approx(view.turn, wanted.turn) and (_stage.boss_figure().crown().x > 0.0 or is_equal_approx(view.tilt, wanted.tilt))


# Quella sempre in movimento, coi colpi in arrivo, gli gira attorno (DuelBlowViews).
func _turns_around(view: DuelShot, who: int) -> bool:
	var flow: DuelFlow = _stage.numbers().flow
	if flow == null:
		return false
	var plain: DuelShot = _stage.shot_on(_stage.config.defense_shot, who)
	return absf(view.turn - plain.turn) <= flow.blow_turn + 0.01 and view.look_at.distance_to(plain.look_at) <= flow.blow_up + 0.01


# --- La scelta ---

func _check_choice() -> void:
	await _open(3)
	await _wait_for("choices_offered", 1)
	await _pause(0.6)
	_check("cerchio e filo sono su chi sceglie per primo", _is_lit(0))
	_check("chi aspetta è più scuro, lui no", _tint(0) == Color.WHITE and _tint(1) == _stage.config.waiting_tint and _tint(2) == _stage.config.waiting_tint)
	# La vista generale: tutti, sporta verso chi si sta guardando.
	_check("generale: si vedono tutti", _all_seen())
	for who: int in 3:
		var view: DuelShot = _camera.aim()
		_check("generale: la camera si sporge verso il %d" % (who + 1), _stage.speaker() == who and view.origin() == _stage.config.wide_shot and view.look_at.distance_to(_stage.numbers().leaning(_stage.place_of(who)).look_at) < NEAR, _where())
		_duel.on_fighter_selected(1)
		await _pause(0.5)
	# Invio: addosso a lui, spariscono gli altri. Esc: tornano.
	_stage.on_overview_changed(false)
	_check("addosso: gli altri non spariscono di colpo", _stage.figure_of(1).shown > 0.5)
	await _pause(0.6)
	_check("addosso: si vede solo lui", _only_seen(0), _where())
	_stage.on_overview_changed(true)
	await _pause(0.4)
	_check("Esc: si rivedono tutti", _all_seen() and _camera.aim().origin() == _stage.config.wide_shot)
	_stage.on_overview_changed(false)
	await _pause(0.6)
	# A chi serve la voce: il boss (resta), un compagno, il domatore, tutti.
	_stage.on_choice_aims_offered(PackedInt32Array([DuelSystem.AIM_BOSS, 2, 0, DuelSystem.AIM_SQUAD, DuelSystem.AIM_BOSS]))
	_stage.on_row_watched(0)
	var before: DuelShot = _camera.aim()
	_stage.on_row_watched(4)
	_check("una voce sul boss: la camera non si muove", _camera.aim() == before)
	_stage.on_row_watched(1)
	await _pause(0.5)
	_check("una voce per il compagno: la camera va da lui", _follows(_camera.aim(), _stage.numbers().choice_shot, 1) and _only_seen(1), _where())
	# Il domatore si guarda sempre con tutti attorno (Davide, 2026-12-23).
	_stage.on_row_watched(2)
	await _pause(0.5)
	_check("una voce per il domatore: la camera va da lui, e si vedono tutti", _camera.aim().origin() == _stage.config.order_shot and _all_seen(), _where())
	_stage.on_row_watched(3)
	await _pause(0.5)
	_check("una voce per tutti: si allarga", _camera.aim().origin() == _stage.config.wide_shot and _all_seen())
	_stage.on_row_watched(0)
	await _pause(0.5)
	_check("di nuovo sul boss: torna su chi agisce", _follows(_camera.aim(), _stage.numbers().choice_shot, 0) and _only_seen(0))
	_duel.on_fighter_selected(1)
	var moved: float = 0.0
	for k: int in 60:
		await get_tree().process_frame
		moved = maxf(moved, _farthest_from_place())
	_check("cambio: nessuno si muove dal suo posto", moved < NEAR, "%.2f" % moved)
	_check("cambio: cerchio e filo vanno sul nuovo", _is_lit(1))
	for who: int in [2, 0, 1]:
		_duel.on_fighter_selected(1)
		await _pause(0.7)
		var view: DuelShot = _camera.aim()
		var plain: DuelShot = _stage.numbers().choice_shot
		_check("tocca al %d: cerchio e filo su di lui" % (who + 1), _stage.speaker() == who and _is_lit(who), _where())
		_check("tocca al %d: la camera va alle sue spalle" % (who + 1), view.origin() == plain.origin() and _follows(view, plain, who))
	_check("cambio: ora è lui quello chiaro", _tint(1) == Color.WHITE and _tint(0) == _stage.config.waiting_tint)
	# A / D a raffica.
	for k: int in 7:
		_duel.on_fighter_selected(1)
		await _pause(0.07)
	await _pause(0.7)
	_check("A / D a raffica: ognuno al suo posto, posti diversi", _all_home() and _all_apart())
	_check("e il cerchio è su chi sta scegliendo", _is_lit(_duel.get("_actor") as int))
	var still: int = 0
	var last: Transform3D = _camera.transform
	for k: int in 120:
		await get_tree().process_frame
		still += 1 if _camera.transform.is_equal_approx(last) else 0
		last = _camera.transform
	_check("mentre si sceglie la camera non è mai ferma", still == 0, "%d fotogrammi" % still)
	var off: float = 0.0
	for figure: DuelFigure in [_stage.figure_of(0), _stage.figure_of(-1), _stage.get("_boss")]:
		var foot: Vector3 = figure.global_transform * Vector3(0.0, -figure.side * 0.5, 0.0)
		off = maxf(off, foot.distance_to(figure.home))
	_check("con la camera che gira tutti restano coi piedi a terra", off < NEAR, "%.3f" % off)


func _check_action() -> void:
	await _open(3)
	await _wait_for("choices_offered", 1)
	await _pause(0.6)
	for case: Array in [["attacco base", 0, Acts.BASE_MAX], ["mossa", 1, Acts.MOVE_MAX]]:
		_events.clear()
		var who: int = _stage.speaker()
		var from: float = _clock
		_duel.on_action_chosen(case[1])
		_check("%s: il domatore dà l'ordine" % case[0], _tamer_moves() == TamerModel.ORDER)
		_check("%s: il colpo aspetta che il mostro arrivi" % case[0], _times("action_resolved") == 0)
		await _wait_for("action_resolved", 1)
		var boss: DuelFigure = _stage.get("_boss")
		# Chi fa un assalto è dal boss, chi tira da lontano è rimasto al suo posto.
		var move: TechniqueData = _stage.move_of(who, case[1])
		var runs: bool = _stage.config.act_of(move) in [DuelMoveData.Act.ASSAULT, DuelMoveData.Act.LEAP]
		var gap: float = _stage.figure_of(who).feet.distance_to(boss.home)
		_check("%s: quando il numero nasce il mostro è %s" % [case[0], "dal boss" if runs else "al suo posto"], gap < 4.5 if runs else _stage.figure_of(who).feet.distance_to(_stage.place_of(who)) < 1.2, "%.1f" % gap)
		await get_tree().process_frame
		var good: bool = _camera.aim().origin() == _stage.config.impact_shot and case[1] > 0
		var limit: float = Acts.GOOD_MAX if good else case[2]
		await _wait_for("choices_offered", 1)
		var took: float = _clock - from
		_check("%s: dura al massimo %.1f s" % [case[0], limit], took <= limit + FRAME, "%.2f" % took)
		await _pause(0.7)
		_check("%s: poi tocca al prossimo" % case[0], _stage.speaker() != who and _is_lit(_stage.speaker()) and _all_home() and _all_apart())
		_check("%s: e si rivedono tutti" % case[0], _all_seen())
		_check("%s: il domatore è di nuovo in attesa" % case[0], _tamer_moves() == TamerModel.GUARD)


# --- Il turno del boss ---

func _check_boss_turn() -> void:
	await _open(3, 3, 2)  # due attacchi per turno: uno al domatore, uno a un mostro
	var seen: Array[int] = []
	await _finish_player_turn()
	_check("passaggio al boss: al massimo %.1f s" % PASS_MAX, _when("boss_target_changed") - _when("turn_changed") <= PASS_MAX + FRAME, "%.2f" % (_when("boss_target_changed") - _when("turn_changed")))
	for attack: int in _duel.config.attacks_per_turn:
		if attack > 0:
			_events.clear()
			await _wait_for("boss_target_changed", 1)
		var target: int = _last_args("boss_target_changed")[0]
		seen.append(target)
		await _wait_for("boss_attack_started", 1)
		_check("preparazione: al massimo %.1f s" % PREPARE_MAX, _when("boss_attack_started") - _when("boss_preparing") <= PREPARE_MAX + FRAME, "%.2f" % (_when("boss_attack_started") - _when("boss_preparing")))
		_check("bersaglio %d: ha il cerchio sotto prima del primo anello" % target, _is_lit(target), _where())
		_check("bersaglio %d: la camera è alle sue spalle" % target, _camera.aim().origin() == _stage.config.defense_shot and (_follows(_camera.aim(), _stage.config.defense_shot, target) or _turns_around(_camera.aim(), target)))
		_check("bersaglio %d: il boss ha gli occhi accesi" % target, (_stage.get("_boss") as DuelFigure).material_override.get("shader_parameter/eye_glow") > _stage.corruption.eye_glow)
		# Da qui all'ultimo colpo la camera non si muove di un millimetro, neanche
		# se i colpi vanno a segno. Quella sempre in movimento ci mette un attimo a fermarsi.
		if _stage.numbers().flow != null:
			await _pause(_stage.numbers().flow.still_seconds * 3.0)
		var still: Transform3D = _camera.transform
		var moved: float = 0.0
		while _times("boss_attack_finished") == 0:
			moved = maxf(moved, _camera.transform.origin.distance_to(still.origin))
			moved = maxf(moved, _camera.transform.basis.z.distance_to(still.basis.z))
			await get_tree().process_frame
		_check("bersaglio %d: coi colpi in arrivo la camera è ferma" % target, moved == 0.0 and _times("hit_incoming") > 0, "%.4f" % moved)
		_check("bersaglio %d: ognuno in un posto suo" % target, _all_apart())
	_check("il boss ha mirato al domatore e a un mostro", seen.has(-1) and seen.max() >= 0, str(seen))
	_events.clear()
	await _wait_for("choices_offered", 1)
	await _pause(0.7)
	_check("finito il turno del boss: tutti dove erano all'inizio", _all_home() and _all_apart(), _where())


# Il bersaglio va KO: resta steso dov'è, il cerchio passa a chi viene dopo.
func _check_knocked_out() -> void:
	await _open(3, 2, 1)
	await _finish_player_turn()
	var target: int = _last_args("boss_target_changed")[0]
	await _wait_for("boss_attack_started", 1)
	_stage.on_fighter_knocked_out(target)
	await _pause(0.6)
	_check("KO: è steso", _stage.figure_of(target).fallen == 1.0)
	_stage.on_boss_target_changed((target + 1) % 3)
	await _pause(0.6)
	_check("KO: il cerchio passa al prossimo", _is_lit((target + 1) % 3) and _all_home() and _all_apart())
	_check("KO: e al suo posto resta steso e spento", _stage.figure_of(target).fallen == 1.0 and _stage.figure_of(target).lift == 0.0 and _tint(target) == DuelStage.KO_TINT)


# La talpa sottoterra: al suo posto resta il mucchietto.
func _check_mole() -> void:
	await _open(3)
	await _wait_for("choices_offered", 1)
	_stage.on_fighter_dug(0, true)
	await _pause(0.5)
	_check("sottoterra: non si vede", not _stage.figure_of(0).visible)
	var mounds: Dictionary = _stage.get("_mounds")
	_check("sottoterra: al suo posto c'è un mucchietto", mounds.has(0) and (mounds[0] as DuelFigure).home.is_equal_approx(_stage.place_of(0)))
	_duel.on_fighter_selected(1)
	await _pause(0.7)
	_check("tocca a un altro: il mucchietto resta lì", (mounds[0] as DuelFigure).feet.distance_to(_stage.config.places(3)[0]) < NEAR)
	_stage.on_fighter_dug(0, false)
	await _pause(0.5)
	_check("quando esce il mucchietto sparisce", mounds.is_empty() and _stage.figure_of(0).visible and _stage.figure_of(0).depth == 0.0)
	# Esce e agisce nello stesso istante, come fa il duello: deve rivedersi.
	for hits_boss: bool in [true, false]:
		_stage.on_fighter_dug(0, true)
		await _pause(0.5)
		_stage.on_fighter_dug(0, false)
		_stage.on_action_confirmed(0, 0, null, hits_boss)
		await _pause(0.8)
		_check("esce %s: si vede tutta" % ("e colpisce" if hits_boss else "con una mossa di sostegno"), _stage.figure_of(0).visible and _stage.figure_of(0).depth == 0.0, "sottoterra %.2f" % _stage.figure_of(0).depth)
	# Chi si rialza e subito è il bersaglio torna in piedi.
	_stage.on_fighter_knocked_out(1)
	await _pause(0.6)
	_stage.on_fighter_revived(1)
	_stage.on_boss_target_changed(1)
	await _pause(0.8)
	_check("rialzato e subito bersaglio: è in piedi", _stage.figure_of(1).fallen == 0.0, "%.2f" % _stage.figure_of(1).fallen)


# R nel mezzo di una scena: si riparte puliti.
func _check_restart() -> void:
	for moment: String in ["action_confirmed", "boss_preparing", "boss_attack_started"]:
		await _open(3)
		await _wait_for("choices_offered", 1)
		if moment == "action_confirmed":
			_duel.on_action_chosen(1)
			await _pause(0.1)
		else:
			await _finish_player_turn()
			await _wait_for(moment, 1)
			await _pause(0.1)
		_events.clear()
		_duel.start(_squad(3, 3))
		_camera = _stage.get("_camera")
		await _wait_for("choices_offered", 1)
		await _pause(0.7)
		_check("ricominciare da %s: tutto al suo posto" % moment, _is_lit(0) and _all_home() and _all_apart() and not _camera.is_held())
		_check("ricominciare da %s: niente avanza dalla scena di prima" % moment, _times("action_resolved") == 0 and _times("boss_attack_started") == 0 and _times("choices_offered") == 1)


# Un duello intero giocato a caso, coi colpi parati ogni tanto.
func _check_whole_duel(count: int) -> void:
	seed(7)
	await _open(count, 2)
	var from: float = _clock
	var lost: int = 0
	var longest: float = 0.0
	var waiting_since: float = _clock
	while _times("duel_ended") == 0 and _clock - from < 400.0:
		await get_tree().process_frame
		var offered: int = _times("choices_offered")
		if offered > 0:
			_events.clear()
			longest = maxf(longest, _clock - waiting_since)
			await _pause(0.45)
			if not (_is_lit(_stage.speaker()) and _stage.speaker() == _duel.get("_actor") as int and _all_home() and _all_apart()):
				lost += 1
				print(_where())
			_duel.on_fighter_selected([0, 1, -1].pick_random())
			_duel.on_action_chosen(randi_range(0, 4))
			_duel.on_action_chosen(0)
			for target: int in range(-1, count):
				_duel.on_support_target_chosen(target)
			# L'offerta di prima, per chi non ha potuto agire, non conta.
			if _times("action_confirmed") > 0:
				_events = _events.filter(func(event: Array) -> bool: return event[0] == "duel_ended")
			waiting_since = _clock
	_check("%d mostri, duello intero: arriva in fondo" % count, _times("duel_ended") == 1, "%.0f s" % (_clock - from))
	_check("%d mostri, duello intero: a ogni scelta ognuno è al suo posto" % count, lost == 0, "%d volte no" % lost)


# --- Attrezzi ---

# Fa agire tutti con l'attacco base, finché tocca al boss e ha scelto a chi mirare.
func _finish_player_turn() -> void:
	_events.clear()
	var from: float = _clock
	if (_duel.get("_state") as int) != 0:
		_duel.on_action_chosen(0)
	while _times("boss_target_changed") == 0 and _clock - from < 20.0:
		_duel.on_action_chosen(0)
		await get_tree().process_frame


func _wait_for(what: String, count: int, limit: float = 15.0) -> void:
	var from: float = _clock
	while _times(what) < count:
		if _clock - from > limit:
			_check("arriva %s" % what, false, "mai in %.0f s" % limit)
			return
		await get_tree().process_frame


func _pause(seconds: float) -> void:
	var from: float = _clock
	while _clock - from < seconds:
		await get_tree().process_frame


func _times(what: String) -> int:
	return _events.filter(func(event: Array) -> bool: return event[0] == what).size()


func _when(what: String) -> float:
	for event: Array in _events:
		if event[0] == what:
			return event[1]
	return INF


func _last_args(what: String) -> Array:
	for k: int in range(_events.size() - 1, -1, -1):
		if _events[k][0] == what:
			return _events[k][2]
	return [0]


# Il cerchio è sotto who, e il filo arriva al suo bordo (sotto al domatore no).
func _is_lit(who: int) -> bool:
	var front: DuelFront = _stage.get("_front")
	var place: Vector3 = _stage.place_of(who)
	var ends: float = front.thread_end().distance_to(place)
	return _stage.speaker() == who and front.spot().distance_to(place) < 0.05 and (who < 0 or absf(ends - _stage.config.front_radius) < 0.1)


# Quanto è lontano dal posto dei dati chi se n'è allontanato di più.
func _farthest_from_place() -> float:
	var places: PackedVector3Array = _stage.config.places((_stage.get("_fighters") as Array).size())
	var far: float = _stage.figure_of(-1).feet.distance_to(_stage.config.tamer_at)
	for i: int in places.size():
		var figure: DuelFigure = _stage.figure_of(i)
		far = maxf(far, maxf(figure.feet.distance_to(places[i]), figure.lift))
	return far


func _everyone() -> Array[DuelFigure]:
	var all: Array[DuelFigure] = [_stage.figure_of(-1)]
	all.append_array(_stage.get("_fighters") as Array[DuelFigure])
	return all


# Si vedono tutti; oppure solo who (l'ombra compresa, che è un pezzo di lui).
func _all_seen() -> bool:
	return _everyone().all(func(figure: DuelFigure) -> bool: return figure.shown == 1.0)


func _only_seen(who: int) -> bool:
	return range(-1, (_stage.get("_fighters") as Array).size()).all(func(i: int) -> bool: return _stage.figure_of(i).shown == (1.0 if i == who else 0.0))


# Tutti fermi al loro posto, che è ancora quello dei dati.
func _all_home() -> bool:
	return _farthest_from_place() < NEAR and _everyone().all(func(figure: DuelFigure) -> bool: return figure.feet.distance_to(figure.home) < NEAR and figure.lift < NEAR)


func _all_apart() -> bool:
	var all: Array[DuelFigure] = _everyone()
	for a: int in all.size():
		for b: int in range(a + 1, all.size()):
			if all[a].home.distance_to(all[b].home) < 1.0:
				return false
	return true


# Chi è dove, per capire cosa non va.
func _where() -> String:
	var texts: PackedStringArray = PackedStringArray(["parola a %d, sceglie %d" % [_stage.speaker(), _duel.get("_actor")]])
	for figure: DuelFigure in _everyone():
		texts.append("%s casa %s piedi %s alto %.2f" % [figure.name, figure.home, figure.feet, figure.lift])
	return " | ".join(texts)


func _tint(who: int) -> Color:
	return (_stage.figure_of(who).material_override as ShaderMaterial).get_shader_parameter(&"tint")


func _tamer_moves() -> StringName:
	return (_stage.figure_of(-1) as DuelTamer).model().current_movement()


func _sprite(who: int) -> Texture2D:
	return (_stage.figure_of(who).material_override as ShaderMaterial).get_shader_parameter(&"sprite")


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if ok or detail == "" else " — " + detail])
