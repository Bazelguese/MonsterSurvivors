extends "res://scripts/ui/duel_alarm_test.gd"
## Prova degli attacchi del boss col corpo in 3D (DuelBoss.attack): ogni attacco ha il suo gesto,
## la mano arriva quando arriva il colpo, nelle raffiche le mani si danno il cambio, un colpo fermato
## la fa rimbalzare; l'allarme lo fa correre e restare sospeso; piantato ha una mano a terra.
##   tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/test_duel_boss_attacks.tscn -- --quit-at-end
## --only=times|alarm|stop|rules|hand|grab|breaks|all|pounds|wait|gaze|dark|camera: solo quel gruppo. --part=1/4: un pezzo di times, wait, gaze, dark o camera.
## dark: Il Padrone attacca al buio, dallo sguardo ai colpi. Con --film fotografa il giro --act=0|1|2;
## --tour-dark=1/3 li filma.
## camera: come si muove la camera mentre il boss colpisce (DuelBlowViews); --tell scrive le misure.
## --film=<cartella> --attack=zampata,... --count=N --on=N --pick=N: i fotogrammi di un attacco, da
## quando si conferma (vuole xvfb-run; --step=N uno ogni N; --mode=special|stuck|all: lo speciale, da piantato, il colpo su tutti).
## --look=N: il domatore ha addosso il set N del guardaroba (1-3), o --look=mix.
## --tour=1/4: un pezzo del giro da filmare con --write-movie; scrive i fotogrammi da tenere (TAGLIO). --own: gli attacchi
## del boss chiesto con --boss, con la sua regola e il suo speciale.
## Con --acts=latrato,3,1,1/... solo quelli (attacco, mostri, su chi, scelta).

const EVERY_ATTACK: PackedStringArray = ["artigliata", "colpo_ala", "crollo", "fauci", "finta", "frustata", "fulmine_fossile", "getti", "guinzaglio", "maglio", "morsi", "morso_pietra", "picchiata_acciaio", "pinnata", "presa", "pugni", "raffica_sabbia", "scosse", "sguardo_pietra", "tempesta_deserto", "testata", "vampata", "zampata"]
const Gesture = BossAttackData.Gesture
## Tre fotogrammi.
const LATE: float = 0.051
## Nella presa lui si muove prima degli altri (DuelBoss.moves_first): un fotogramma in più.
const LATE_GRAB: float = LATE + 0.0167

const WARDROBE: GearWardrobeData = preload("res://data/tamer/gear_wardrobe.tres")

var _clock: float = 0.0
var _look: TamerLook
## Al buio il Padrone fa solo questo attacco (null = quelli che ha).
var _dark_attack: BossAttackData


func _process(delta: float) -> void:
	_clock += delta


func _ready() -> void:
	CONFIG.set(&"interventions", true)
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	_config = DuelStage.DEFAULT_CONFIG
	var only: String = ""
	var part: Vector2i = Vector2i(1, 1)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
		if arg.begins_with("--part="):
			part = Vector2i(arg.trim_prefix("--part=").get_slice("/", 0).to_int(), arg.get_slice("/", 1).to_int())
		if arg.begins_with("--look="):
			_look = LookSamples.named(arg.trim_prefix("--look="), WARDROBE)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--tour-dark="):
			await _tour_dark(arg.trim_prefix("--tour-dark=").get_slice("/", 0).to_int(), arg.get_slice("/", 1).to_int())
			get_tree().quit()
			return
		if arg.begins_with("--film=") and only == "dark":
			await _film_dark(arg.trim_prefix("--film="))
			get_tree().quit()
			return
		if arg.begins_with("--tour="):
			await _tour(arg.trim_prefix("--tour=").get_slice("/", 0).to_int(), arg.get_slice("/", 1).to_int())
			get_tree().quit()
			return
		if arg.begins_with("--film="):
			await _film_attacks(arg.trim_prefix("--film="))
			get_tree().quit()
			return
	var errors: ScriptErrors = ScriptErrors.new()
	OS.add_logger(errors)
	var groups: Dictionary[String, Callable] = {"times": _check_times.bind(part), "alarm": _check_alarm, "stop": _check_stop, "rules": _check_rules, "hand": _check_hand, "grab": _check_grab, "breaks": _check_breaks, "all": _check_all, "pounds": _check_pounds, "wait": _check_wait.bind(part), "gaze": _check_gaze.bind(part), "dark": _check_night.bind(part), "camera": _check_camera.bind(part), "feet": _check_feet.bind(part)}
	for title: String in groups:
		if only.is_empty() or only == title:
			await groups[title].call()
	OS.remove_logger(errors)
	_check("nessun errore in tutta la prova", errors.count == 0, errors.told())
	print("Attacchi del boss in 3D: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


# Quelli che il corpo sa fare: la presa e i pugni a terra sono solo de L'ultimo domatore.
func _attacks() -> PackedStringArray:
	var boss: BossData = DuelGate.asked_boss()
	var out: PackedStringArray = EVERY_ATTACK.duplicate()
	# Chi tiene davvero al guinzaglio ha una prova sua (test_duel_leash); gli altri si chiudono come una mascella.
	if boss != null and boss.body.resource_path.get_file() == "padrone.tres":
		out.remove_at(out.find("guinzaglio"))
	if boss != null and boss.body.attacks.is_empty():
		out.remove_at(out.find("presa"))
		out.remove_at(out.find("pugni"))
	if boss != null and boss.body.resource_path.get_file() == "cercatore.tres":
		# I suoi: quando prende qualcuno lo guarda test_seeker_attacks.
		out.append_array(["cercatore_tastoni", "cercatore_acqua", "cercatore_rovista", "cercatore_dentro"])
	return out


func _attack_of(file: String) -> BossAttackData:
	return load("res://data/bosses/attacks/%s.tres" % file) as BossAttackData


func _squad(count: int) -> DuelSetup:
	var setup: DuelSetup = super(count)
	setup.tamer_look = _look
	return setup


# Il boss fa solo quest'attacco, e punta on.
func _reach_with(attack: BossAttackData, count: int, on: int) -> void:
	var boss: BossData = (load("res://data/bosses/rampasso.tres") as BossData).duplicate() as BossData
	# Con --boss=<nome> il corpo è quello di quel boss (gli attacchi restano questi).
	if DuelGate.asked_boss() != null:
		boss.body = DuelGate.asked_boss().body
		boss.special = DuelGate.asked_boss().special
	boss.attacks = [attack] as Array[BossAttackData]
	DuelGate.practice_boss = boss
	await _reach(count, on)


func _body() -> DuelBoss:
	return _boss() as DuelBoss


func _model() -> BossModel:
	return _body().model()


## Quello che si è visto in un attacco.
class Seen extends RefCounted:
	var hits: PackedFloat32Array = PackedFloat32Array()
	var lands: PackedFloat32Array = PackedFloat32Array()
	var moves: Array[StringName] = []
	var places: PackedVector3Array = PackedVector3Array()
	var over: Array[bool] = [false]
	## Cosa è passato sopra i suoi occhi.
	var covered: PackedStringArray = PackedStringArray()


func _watch() -> Seen:
	var seen: Seen = Seen.new()
	_duel.hit_resolved.connect(func(_h: int, _r: int, _d: int) -> void: seen.hits.append(_clock))
	_duel.boss_attack_finished.connect(func() -> void: seen.over[0] = true, CONNECT_ONE_SHOT)
	_model().landed.connect(func(id: StringName, at: Vector3) -> void:
		seen.lands.append(_clock)
		seen.moves.append(id)
		seen.places.append(at))
	return seen


func _play_out(seen: Seen) -> void:
	for k: int in 900:
		await get_tree().process_frame
		if seen.over[0]:
			return
		if not _model().is_striking():
			continue
		var parts: Dictionary = _hud.part_rects()
		# Mentre colpisce la schermata se n'è andata: in alto resta la banda nera.
		if _hud.is_away():
			parts = {"banda": Rect2(0.0, 0.0, SCREEN.size.x, _hud.config.band_height)}
		for eye: Vector3 in _model().eyes():
			var on: Vector2 = _stage.camera().unproject_position(eye)
			if not SCREEN.has_point(on) and not seen.covered.has("fuori"):
				seen.covered.append("fuori")
			for name_of: String in parts:
				if (parts[name_of] as Rect2).has_point(on) and not seen.covered.has(name_of):
					seen.covered.append(name_of)


# --- I tempi ---

func _check_times(part: Vector2i) -> void:
	var n: int = 0
	for count: int in [1, 2, 3, 4]:
		for on: int in range(-1, count):
			for k: int in _attacks().size():
				# Ogni attacco su quattro bersagli diversi.
				if k % 3 != (count + on) % 3:
					continue
				n += 1
				if n % part.y == part.x - 1:
					await _time_one(_attacks()[k], count, on)


func _time_one(file: String, count: int, on: int) -> void:
	var attack: BossAttackData = _attack_of(file)
	var called: String = "%s, %d mostri, su %d" % [attack.display_name, count, on]
	await _reach_with(attack, count, on)
	await _settle(30)
	var seen: Seen = _watch()
	_press(&"pick_1")
	await _play_out(seen)
	var many: int = attack.hit_delays.size()
	_check("%s: un gesto per colpo" % called, seen.hits.size() == many and seen.lands.size() == many, "%s %s" % [seen.hits, seen.lands])
	if seen.lands.size() != many or seen.hits.size() != many:
		return
	# Chi viene preso si guarda dove lo porta lui; la spazzata di testa da sopra la spalla (test_seeker_attacks).
	if not _is_behind(attack) and not (_body().will_seize(attack, false) and _model().engulfs()):
		_check("%s: i suoi occhi si vedono mentre colpisce" % called, seen.covered.is_empty(), str(seen.covered))
	var melee: bool = attack.gesture != Gesture.CAST
	var gaps: PackedFloat32Array = PackedFloat32Array()
	for k: int in many:
		gaps.append(seen.hits[k] - seen.lands[k] - _flight(attack))
	_check("%s: %s" % [called, "la mano arriva col colpo" if melee else ("la voce parte quanto basta per arrivare col colpo" if _calls(attack) else "il colpo scatta dalla gabbia a metà volo")], Array(gaps).all(func(gap: float) -> bool: return absf(gap) <= (LATE_GRAB if attack.gesture == Gesture.GRAB else LATE)), str(gaps))
	var named: String = ["slam", "sweep", "snap", "cast", "grab", "pound", "", "snap", "engulf"][attack.gesture]
	_check("%s: è il suo gesto" % called, range(many).all(func(k: int) -> bool: return String(seen.moves[k]).begins_with(named) if not _calls(attack) or k == 0 else seen.moves[k] == BossModel.AGAIN), str(seen.moves))
	if melee:
		var swaps: bool = true
		for k: int in range(1, many):
			swaps = swaps and seen.moves[k] != seen.moves[k - 1]
		# Chi colpisce con la testa ne ha una sola.
		_check("%s: le mani si danno il cambio" % called, swaps or _model().bites(), str(seen.moves))
		# O tocca il bersaglio, o batte sulla strada.
		var place: Vector3 = _stage.place_of(on)
		var boss: Vector3 = _stage.boss_place()
		# Chi ne prende più d'uno lo guardano "all" e "pounds".
		for at: Vector3 in seen.places if not attack.gesture in [Gesture.SWEEP, Gesture.POUND] else PackedVector3Array():
			var way: Vector2 = Vector2(place.x - boss.x, place.z - boss.z)
			var hand: Vector2 = Vector2(at.x - boss.x, at.z - boss.z)
			var aside: float = absf(hand.cross(way.normalized()))
			_check("%s: la mano va verso di lui" % called, aside < 1.3 and hand.dot(way.normalized()) > way.length() * 0.5 and hand.length() < way.length() + 0.6, "di lato %.2f, %.2f su %.2f" % [aside, hand.length(), way.length()])
	await _settle(70 + ceili(_body().back_seconds() * 60.0))
	_check("%s: poi torna al suo posto" % called, _boss().rush == Vector3.ZERO or _hud.state.helping)


# Quanto passa fra il gesto e il colpo: da vicino niente, da lontano mezzo volo, con la voce quanto ci mette l'onda.
func _flight(attack: BossAttackData) -> float:
	if attack.gesture != Gesture.CAST:
		return 0.0
	return _body().body().voice_seconds if _calls(attack) else attack.ring_seconds * _body().body().cast_share


# Questo boss gli attacchi da lontano li fa con la voce.
func _calls(attack: BossAttackData) -> bool:
	return _body().will_call(attack, false)


# --- L'allarme ---

func _check_alarm() -> void:
	for count: int in [1, 2, 3, 4]:
		await _reach_with(_attack_of("zampata"), count, count - 1)
		var called: String = "%d mostri" % count
		_check("%s: corre" % called, _model().current_movement() == BossModel.RUN, _model().current_movement())
		await _settle(ceili((_config.alarm_seconds + _model().config.poise_seconds) * 60.0) + 6)
		_check("%s: resta sospeso" % called, String(_model().current_movement()).begins_with("ready_slam"), _model().current_movement())
		_check("%s: con le mani a terra, non in aria" % called, absf(_model().global_position.y) < 0.3, str(_model().global_position))
		var at: float = _model().position_in_movement()
		await _settle(30)
		_check("%s: quasi fermo" % called, absf(_model().position_in_movement() - at) < 0.2)
		var seen: Seen = _watch()
		_press(&"pick_1")
		await _play_out(seen)
		await _settle(6)
		# Il più vicino (chi è solo) lo raggiunge dal suo posto: lì resta giù la mano, non il corpo.
		_check("%s: la mano resta giù un attimo" % called, _model().is_striking() and (_boss().rush != Vector3.ZERO or count == 1), "%s %s" % [_model().current_movement(), _boss().rush])
		await _settle(20)
		if _body().back_seconds() > 0.0:
			# Torna a passi mentre il colpo finisce da sé (i piedi li guarda "feet").
			await _settle(ceili((_body().back_seconds() + 0.2) * 60.0))
			_check("%s: poi torna a passi al suo posto" % called, _boss().rush == Vector3.ZERO, str(_boss().rush))
		else:
			# Chi si tende col collo, tornando indietro lo ritira soltanto.
			_check("%s: poi torna correndo" % called, _model().current_movement() == BossModel.RUN or _boss().rush == Vector3.ZERO or (_model().leans_to_target() and _model().current_movement() == BossModel.IDLE), _model().current_movement())


# --- Il colpo fermato ---

func _check_stop() -> void:
	for count: int in [1, 2, 3, 4]:
		await _reach_with(_attack_of("maglio"), count, -1)
		for pick: int in range(1, _rows.size()):
			await _reach_with(_attack_of("maglio"), count, -1)
			await _settle(20)
			var seen: Seen = _watch()
			var scenes: DuelHelpScenes = _stage.get("_help_scenes")
			_press(StringName("pick_%d" % (pick + 1)))
			await _play_out(seen)
			var called: String = "%d mostri, voce %d (%s)" % [count, pick + 1, _rows[pick].title if "title" in _rows[pick] else ""]
			_check("%s: la mano arriva lo stesso col colpo" % called, seen.lands.size() == 1 and seen.hits.size() >= 1 and absf(seen.hits[0] - seen.lands[0]) <= LATE, "%s %s" % [seen.hits, seen.lands])
			if seen.places.is_empty():
				continue
			_check("%s: rimbalza solo se qualcosa la ferma" % called, scenes.stops_blow() == (_model().get("_bounced") < 1.0), str(scenes.stops_blow()))


# --- Le regole ---

func _check_rules() -> void:
	await _reach_with(_attack_of("zampata"), 3, 0)
	var seen: Seen = _watch()
	_press(&"pick_1")
	await _play_out(seen)
	_stage.on_boss_rule_worked(DuelBossRule.Event.STUCK, "", null)
	# Chi prima finisce il colpo e rimette dentro la testa ci mette di più: la scena lo aspetta.
	await _settle(40 + ceili(_model().pin_seconds() * 60.0))
	_check("piantato: una mano resta a terra", _model().is_pinned() and _model().current_movement() == BossModel.STUCK, _model().current_movement())
	await _until_helping()
	await _settle(30)
	_check("piantato: l'allarme non lo muove", _boss().rush == Vector3.ZERO and _model().current_movement() == BossModel.STUCK, _model().current_movement())
	seen = _watch()
	_press(&"pick_1")
	await _play_out(seen)
	var late: float = LATE_GRAB if seen.moves.size() == 1 and String(seen.moves[0]).begins_with("grab") else LATE
	_check("piantato: colpisce lo stesso, a tempo", seen.lands.size() == 1 and absf(seen.hits[0] - seen.lands[0]) <= late, "%s %s" % [seen.hits, seen.lands])
	_check("piantato: usa la mano libera", not seen.moves.is_empty() and not String(seen.moves[0]).ends_with("R"), str(seen.moves))
	_stage.on_boss_rule_worked(DuelBossRule.Event.FREED, "", null)
	await _settle(10)
	_check("poi si libera", not _model().is_pinned() and _model().current_movement() != BossModel.STUCK, _model().current_movement())
	await _reach_with(_attack_of("morsi"), 3, 1)
	_stage.on_boss_rule_worked(DuelBossRule.Event.FULL, "", null)
	_check("carico: la massa resta accesa", _model().ember > 0.5)
	_stage.on_boss_rule_worked(DuelBossRule.Event.SWEEPS, "", null)
	seen = _watch()
	_press(&"pick_1")
	await _play_out(seen)
	_check("su tutti: spazza", seen.moves.all(func(id: StringName) -> bool: return String(id).begins_with("sweep")) and seen.moves.size() == 3, str(seen.moves))
	await _settle(2)
	_check("e si spegne", _model().ember == 0.0)
	_stage.on_special_warned(null, true)
	_check("speciale in arrivo: la massa si accende", _model().ember > 0.5)
	_stage.on_special_warned(null, false)
	_check("speciale passato: si spegne", _model().ember == 0.0)


# --- Colpisce lui, non un disegno ---

func _check_hand() -> void:
	for file: String in _attacks():
		var attack: BossAttackData = _attack_of(file)
		var by_hand: bool = attack.gesture != Gesture.CAST
		await _reach_with(attack, 3, 1)
		var calls: bool = _calls(attack)
		var waves: Array[Vector3] = []
		if calls:
			_body().voice().called.connect(func(_from: Vector3, to: Vector3, _seconds: float, _reach: float) -> void: waves.append(to))
		await _settle(30)
		var sheets: Array[int] = [0]
		_stage.mirror_changed.connect(func(on: bool) -> void: sheets[0] += int(on))
		var seen: Seen = _watch()
		var bolts: int = 0
		var chips: int = 0
		var far: float = INF
		var moved: float = 0.0
		var after: int = 0
		var figure: DuelFigure = _stage.figure_of(1)
		_press(&"pick_1")
		for k: int in 600:
			await get_tree().process_frame
			for spark: DuelSparks.Spark in _stage.sparks().get("_sparks"):
				bolts += int(spark.node.visible and spark.kind == DuelSparks.Kind.COMET)
			chips = maxi(chips, _body().rubble().flying())
			moved = maxf(moved, figure.knock.length() + (Vector2.ONE - figure.crush).length())
			# L'ultimo colpo si vede dopo che l'attacco è già finito.
			after += int(seen.over[0])
			if after > 25:
				break
		for at: Vector3 in seen.places:
			# La spazzata comincia dal primo della fila (il resto lo guarda "all").
			for i: int in 3 if attack.gesture == Gesture.SWEEP else 1:
				var hit: DuelFigure = _stage.figure_of(i) if attack.gesture == Gesture.SWEEP else figure
				far = minf(far, Vector2(at.x - hit.home.x, at.z - hit.home.z).length())
		# Chi da lontano colpisce a modo suo non manda la luce di tutti (test_choir_voices).
		var plain: bool = by_hand or calls or _model().shoots()
		_check("%s: %s" % [attack.display_name, "niente luce in volo né disegno del colpo" if plain else "da lontano la luce c'è"], (bolts == 0 and sheets[0] == 0) if plain else bolts > 0, "%d luci, %d disegni" % [bolts, sheets[0]])
		if calls:
			_check("%s: un latrato per colpo, e l'onda va su di lui" % attack.display_name, waves.size() == attack.hit_delays.size() and waves.all(func(to: Vector3) -> bool: return Vector2(to.x - figure.home.x, to.z - figure.home.z).length() < figure.side), str(waves))
			_check("%s: lui viene sbattuto indietro, e saltano schegge" % attack.display_name, moved > 0.3 and chips > 0, "%.2f, %d" % [moved, chips])
		if by_hand:
			# Nella spazzata conta quanto passa vicino a tutti, come in "all".
			var near: float = figure.side if attack.gesture != Gesture.SWEEP or not _boss_plants() else _row_gap()
			_check("%s: la mano gli arriva addosso" % attack.display_name, far < near, "%.2f su %.2f" % [far, near])
			_check("%s: lui incassa, e saltano schegge" % attack.display_name, moved > (0.3 if attack.gesture != Gesture.GRAB else 0.15) and chips > 0, "%.2f, %d" % [moved, chips])


# Quanto vicino a ognuno deve passare la mano in una spazzata: chi la fa coi piedi piantati non può andare da tutti.
func _row_gap() -> float:
	return 2.3 if _boss_plants() else 2.0


# --- La presa ---

func _check_grab() -> void:
	# Presa e pugni sono attacchi di un corpo solo: gli altri non li hanno, e non sanno farli.
	if not _attacks().has("presa"):
		if _model().engulfs():
			_check("chi prende a modo suo ha una prova sua (test_seeker_attacks)", true)
			return
		_check("questo corpo non ha la presa fra i suoi attacchi", DuelGate.asked_boss().attack_list().all(func(attack: BossAttackData) -> bool: return attack.gesture != BossAttackData.Gesture.GRAB))
		return
	for on: int in [-1, 0, 1, 2]:
		for pick: int in [1, 2, 3]:
			await _grab_one(on, pick, false)
	await _grab_one(1, 1, true)


# Quanto le dita (la nocca in cui girano) entrano nel corpo di chi è in mano, visto di faccia: attorno
# ai fianchi, mai dentro. E il palmo sta dietro di lui.
func _finger_gap(held: DuelFigure) -> float:
	var arm: String = _model().striking_arm()
	var to_hand: Transform3D = Transform3D(held.held.basis * _stage.boss_figure().get("_view"), held.held.origin).affine_inverse()
	var half: float = held.grip_width() * _stage.boss_figure().grip_shape().x * 0.5
	var worst: float = maxf((to_hand * _model().joint("hand" + arm)).z, 0.0)
	for finger: int in 5:
		worst = maxf(worst, half - absf((to_hand * _model().joint("f%s%db" % [arm, finger])).x))
	return worst


func _grab_one(on: int, pick: int, face_open: bool) -> void:
	var called: String = "presa su %d, scelta %d%s" % [on, pick, ", volto già aperto" if face_open else ""]
	await _reach_with(_attack_of("presa"), 3, on)
	if face_open:
		_model().split()
		await _settle(170)
	await _settle(30)
	var shut: float = _model().face_gap()
	var seen: Seen = _watch()
	_press(StringName("pick_%d" % pick))
	var held: DuelFigure = null
	var highest: float = 0.0
	var off: float = 0.0
	var off_at: int = 0
	var face: Vector2 = Vector2(INF, 0.0)
	var nearest: float = INF
	var apart: float = 0.0
	var seen_face: bool = false
	for k: int in 900:
		await get_tree().process_frame
		if _stage.get("_grab").is_holding():
			if held == null:
				held = _stage.get("_grab").get("_victim")
			highest = maxf(highest, held.held.origin.y - held.grip_point().y)
			# A terra no: lui non va sotto il suolo, la mano sì.
			if held.held_share >= 1.0:
				var gap: float = _finger_gap(held)
				if gap > off:
					off = gap
					off_at = k
			face = Vector2(minf(face.x, _model().face_gap()), maxf(face.y, _model().face_gap()))
			if _stage.camera().global_position.distance_to(_body().eyes_point()) < nearest:
				var at: Vector2 = _stage.camera().unproject_position(_body().eyes_point())
				apart = absf(at.x - _stage.camera().unproject_position(held.held.origin).x)
				seen_face = SCREEN.has_point(at)
			nearest = minf(nearest, _stage.camera().global_position.distance_to(_body().eyes_point()))
		if seen.over[0]:
			break
	_check("%s: qualcuno finisce nella sua mano, in alto" % called, held != null and highest > 1.5, "%.2f" % highest)
	_check("%s: e ci resta" % called, off < 0.15, "%.2f al fotogramma %d" % [off, off_at])
	_check("%s: apre e chiude la maschera" % called, face.y - face.x > 0.1, "%s, prima %.2f" % [face, shut])
	_check("%s: la camera va a vedere" % called, nearest < 7.0, "%.1f" % nearest)
	_check("%s: e chi ha in mano non gli copre il volto" % called, seen_face and apart > 200.0, "%.0f" % apart)
	_check("%s: un colpo solo" % called, seen.hits.size() == 1 and seen.lands.size() == 1 and absf(seen.hits[0] - seen.lands[0]) <= LATE_GRAB, "%s %s" % [seen.hits, seen.lands])
	await _settle(60)
	_check("%s: poi torna al suo posto" % called, held != null and held.held_share == 0.0 and held.squeezed.is_equal_approx(Vector2.ONE) and not _stage.get("_grab").is_holding(), str(held.held_share) if held != null else "")


# --- La camera mentre colpisce ---

## Quanto può correre e girare mentre arrivano i colpi, e quanto deve spostarsi almeno.
const RUN_MAX: float = 30.0
const TURN_MAX: float = 150.0
const TRAVELS: float = 0.6
## Quanti istanti gli occhi possono stare fuori: nella presa la camera gli passa accanto.
const EYES_OUT: int = 2
## Fin dove possono arrivare in giù i piedi di chi prende il colpo (parte dello schermo).
const LOWEST: float = 0.94


func _check_camera(part: Vector2i) -> void:
	if _config.played().flow == null:
		return
	var n: int = 0
	var wanted: PackedStringArray = PackedStringArray()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--case="):
			wanted = arg.trim_prefix("--case=").split(",")
	# --case=presa,2,-1,2: solo quello (attacco, mostri, su chi, scelta).
	if not wanted.is_empty():
		await _camera_one(wanted[0] if wanted[0] != "speciale" else "", int(wanted[1]), int(wanted[2]), int(wanted[3]))
		return
	# --count=N: solo con tanti mostri.
	var counts: Array[int] = [1, 2, 3, 4]
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--count="):
			counts = [arg.trim_prefix("--count=").to_int()]
	for count: int in counts:
		for on: int in range(-1, count):
			for k: int in _attacks().size() + 1:
				# Ogni attacco su più bersagli (da soli tutti), e in fondo quello speciale.
				if count > 1 and k % 3 != (count + on) % 3:
					continue
				n += 1
				if n % part.y == part.x - 1:
					await _camera_one(_attacks()[k] if k < _attacks().size() else "", count, on, 1 + n % 2)


# Con questo attacco la camera guarda apposta da dietro la squadra (BossBodyData.sweep_torn).
func _is_behind(attack: BossAttackData) -> bool:
	return attack.gesture == Gesture.SWEEP and _model().worn_body() > 0 and not _body().body().sweep_torn.is_empty()


func _camera_one(file: String, count: int, on: int, pick: int) -> void:
	var special: bool = file.is_empty()
	var called: String = "camera, %s, %d mostri, su %d, scelta %d" % ["speciale" if special else file, count, on, pick]
	await _reach_mode(file if not special else "zampata", count, on, "special" if special else "")
	await _settle(30)
	var attack: BossAttackData = _duel.get("_attack") if not special else DuelGate.asked_boss().special if DuelGate.asked_boss() != null else null
	# La spazzata di testa si guarda apposta da dietro la squadra, bassa: la guarda test_seeker_attacks.
	var behind: bool = not special and _is_behind(attack)
	# Chi è preso va dove lo porta lui.
	var taken: bool = attack != null and _body().will_seize(attack, false)
	var camera: DuelCamera = _stage.camera() as DuelCamera
	var watch: DuelCameraWatch = DuelCameraWatch.new(_stage, (_hud.part_rects()["boss"] as Rect2).end.y)
	var hits: DuelCameraWatch = DuelCameraWatch.new(_stage, (_hud.part_rects()["boss"] as Rect2).end.y)
	var seen: Seen = _watch()
	var lost: PackedStringArray = PackedStringArray()
	var lowest: PackedFloat32Array = PackedFloat32Array([0.0])
	_duel.hit_resolved.connect(func(hit: int, _r: int, _d: int) -> void:
		var who: int = _stage.get("_target")
		var body: Rect2 = hits.body_of(who)
		if body.intersection(SCREEN).get_area() < body.get_area() * 0.75:
			lost.append("%d su %d %s" % [hit, who, body])
		lowest[0] = maxf(lowest[0], body.end.y / SCREEN.size.y))
	_press(StringName("pick_%d" % pick))
	var from: DuelShot
	var strays: float = 0.0
	var hidden: int = 0
	var highest_eye: PackedFloat32Array = PackedFloat32Array([INF])
	for k: int in 1200:
		await get_tree().process_frame
		if _duel.get("_ring_open"):
			_press(&"focus_accept")
		watch.step(1.0 / 60.0, -2, false)
		if camera.is_held() or _stage.get("_grab").is_holding():
			if from == null:
				from = camera.place()
			hits.step(1.0 / 60.0, -2, false)
			# Quelli del volto; nella presa la camera gli passa accanto.
			# Durante i colpi la barra del boss non c'è: in alto resta la banda nera.
			var top: float = _hud.config.band_height if _hud.is_away() else (_hud.part_rects()["boss"] as Rect2).end.y
			hidden += int(not _stage.get("_grab").is_holding() and Array(_model().eyes()).any(func(eye: Vector3) -> bool:
				var seen_at: Vector2 = camera.unproject_position(eye)
				highest_eye[0] = minf(highest_eye[0], seen_at.y)
				return not SCREEN.has_point(seen_at) or seen_at.y < top))
			strays = maxf(strays, from.eye().distance_to(camera.place().eye()))
		if seen.over[0]:
			break
	if OS.get_cmdline_user_args().has("--tell"):
		print("%s: basso %.2f, %.1f unità | tutto %s | colpi %s" % [called, lowest[0], strays, watch.text(), hits.text()])
	_check("%s: la camera non corre" % called, watch.fastest <= RUN_MAX, "%.0f %s" % [watch.fastest, watch.where.get(&"fastest")])
	_check("%s: e non gira di scatto" % called, watch.fastest_turn <= TURN_MAX, "%.0f %s" % [watch.fastest_turn, watch.where.get(&"fastest_turn")])
	# Con l'anello da premere sta ferma apposta.
	_check("%s: si muove mentre arrivano i colpi" % called, strays >= TRAVELS or special, "%.1f" % strays)
	_check("%s: non stacca" % called, hits.cuts == 0, str(hits.cuts))
	if behind:
		return
	_check("%s: gli occhi del boss si vedono" % called, hidden <= EYES_OUT, "%d, il più alto a %.0f" % [hidden, highest_eye[0]])
	# Nella presa è a testa in giù sotto la mano: lo guarda --only=grab.
	_check("%s: chi prende il colpo è nello schermo" % called, lost.is_empty() or taken, str(lost))
	_check("%s: e non sta dietro le caselle" % called, lowest[0] < LOWEST or taken, "%.2f" % lowest[0])
	_check("%s: non passa addosso a nessuno" % called, watch.nearest > 1.6 and watch.lowest > 0.25, "%.1f a %d, bassa %.1f" % [watch.nearest, watch.nearest_who, watch.lowest])


# --- La posa mentre si sceglie ---

# Quello che si vede mentre si sceglie è il colpo che arriva: stesso gesto, stesso braccio, e parte da lì.
func _check_wait(part: Vector2i) -> void:
	for k: int in _attacks().size():
		if k % part.y != part.x - 1:
			continue
		var attack: BossAttackData = _attack_of(_attacks()[k])
		for on: int in [-1, 0, 2]:
			await _wait_one(attack, on)


func _wait_one(attack: BossAttackData, on: int) -> void:
	var called: String = "%s su %d" % [attack.display_name, on]
	await _reach_with(attack, 3, on)
	await _settle(ceili(_config.alarm_seconds * 60.0) + 40)
	var waits: String = _model().current_movement()
	var arm: String = _model().hand_of(StringName(waits.trim_prefix(BossModel.READY)))
	# Chi non ha mani (il Coro) minaccia con la testa: gli occhi li guarda già test_duel_alarm.
	var handless: bool = _model().config.strike_hand.is_empty()
	_check("%s: è in agguato per un colpo" % called, waits.begins_with(BossModel.READY) and (handless or not arm.is_empty()), waits)
	if arm.is_empty() and not handless:
		return
	if arm.begins_with("F"):
		_check("%s: ha già alzato quel braccio" % called, _hand_of(arm).y > 1.5, "%.2f" % _hand_of(arm).y)
	if not handless:
		_check_hand_seen(called, arm)
	_press(&"pick_1")
	var before: Vector3 = _hand_of(arm)
	var jump: float = 0.0
	var strikes: String = ""
	var jump_at: String = ""
	for k: int in 240:
		await get_tree().process_frame
		var now: Vector3 = _hand_of(arm)
		if now.distance_to(before) > jump:
			jump = now.distance_to(before)
			jump_at = "%d %s %.2f" % [k, _model().current_movement(), _model().position_in_movement()]
		before = now
		if not String(_model().current_movement()).begins_with(BossModel.READY):
			if strikes.is_empty():
				strikes = _model().current_movement()
			# L'affondo è veloce apposta: si guarda fin lì (nella presa, fino a quando afferra).
			if _model().position_in_movement() >= _model().config.grip_at.get(StringName(strikes), _model().config.strike_at.get(StringName(strikes), 0.0)) - _model().config.strike_tail:
				break
	_check("%s: e il colpo è quello, con lo stesso braccio" % called, waits == BossModel.READY + strikes, "%s, poi %s" % [waits, strikes])
	# Una testa in cima a un collo di nove unità corre più di una mano.
	_check("%s: parte da lì, senza scatti" % called, jump < (1.0 if handless else 0.6), "%.2f in un fotogramma, %s" % [jump, jump_at])


# La mano che colpirà si vede: dentro lo schermo, non dietro la barra del boss.
func _check_hand_seen(called: String, arm: String) -> void:
	# Da lontano a dirlo è la gabbia accesa, non la mano piccola.
	var place: Vector3 = _hand_of(arm) + _model().global_position if arm.begins_with("F") else _model().joint(BossModel.CAGE_BONE)
	var at: Vector2 = _stage.camera().unproject_position(place)
	var screen: Vector2 = Vector2(get_viewport().get_visible_rect().size)
	var hidden: PackedStringArray = []
	var parts: Dictionary = _hud.part_rects()
	for title: String in ["boss", "banner", "fan", "prey", "call", "name", "squad"]:
		if (parts.get(title, Rect2()) as Rect2).grow(50.0 if title == "prey" else 0.0).has_point(at):
			hidden.append(title)
	for who: int in range(-1, 3):
		if _stage.figure_of(who).visible and _stage.figure_of(who).shown > 0.5 and _figure_on_screen(who).has_point(at):
			hidden.append("mostro %d" % who)
	if at.distance_to(_stage.camera().unproject_position(_model().joint("head"))) < 90.0 and arm.begins_with("F") and not _model().bites():
		hidden.append("la testa")
	_check("%s: quello che minaccia si vede" % called, at.x > 60.0 and at.x < screen.x - 60.0 and at.y > 60.0 and hidden.is_empty(), "%s su %s, dietro a %s" % [at, screen, hidden])


func _figure_on_screen(who: int) -> Rect2:
	var figure: DuelFigure = _stage.figure_of(who)
	var half: float = figure.side * 0.35
	var a: Vector2 = _stage.camera().unproject_position(figure.global_transform * Vector3(-half, half, 0.0))
	var b: Vector2 = _stage.camera().unproject_position(figure.global_transform * Vector3(half, -half, 0.0))
	return Rect2(a, b - a).abs()


func _hand_of(arm: String) -> Vector3:
	if arm.is_empty():
		return _model().throat() - _model().global_position
	return _model().joint("hand" + (arm if not arm.ends_with(BossModel.BOTH) else "FL")) - _model().global_position


# --- La spazzata che prende tutti ---

func _check_all() -> void:
	for count: int in [1, 2, 3, 4]:
		for pick: int in [1, 2]:
			await _all_one(count, pick)


func _all_one(count: int, pick: int) -> void:
	var called: String = "spazzata, %d mostri, scelta %d" % [count, pick]
	await _reach_with(_attack_of("pinnata"), count, -1)
	for i: int in count:
		_duel._life[i] = 9000.0
	await _settle(30)
	_check("%s: nel riquadro ci sono tutti, domatore compreso" % called, _hud.state.prey.size() == count + 1, str(_hud.state.prey.size()))
	_check("%s: si legge che prende tutti, e per chi vale l'aiuto" % called, _hud.state.attack_line().contains("su tutti") and _hud.state.help_reach().contains("protegge tutti"), _hud.state.attack_line())
	_check("%s: ognuno perde qualcosa" % called, _hud.state.help_rows[0].outcome.losses.size() == count + 1, str(_hud.state.help_rows[0].outcome.losses))
	if pick == 1:
		await _read_screen(called)
	_check("%s: un cerchio rosso a testa" % called, _lit_marks() == count + 1, str(_lit_marks()))
	var seen: Seen = _watch()
	var near: PackedFloat32Array = PackedFloat32Array()
	var moved: PackedFloat32Array = PackedFloat32Array()
	near.resize(count)
	near.fill(INF)
	moved.resize(count + 1)
	_press(StringName("pick_%d" % pick))
	var after: int = 0
	var put_out: bool = false
	var wide: bool = false
	# Chi non ha mani (il Coro) li prende con una ventata: niente che passi dall'uno all'altro.
	var hands: bool = false
	# Se intanto comincia un altro attacco su tutti, i cerchi sono i suoi.
	var told: Array[bool] = [false]
	_duel.blows_told.connect(func(_s: int, _t: PackedInt32Array) -> void: told[0] = told[0] or seen.over[0])
	for k: int in 900:
		await get_tree().process_frame
		hands = hands or not _model().striking_arm().is_empty()
		if not seen.lands.is_empty():
			for i: int in count if not _model().striking_arm().is_empty() else 0:
				var place: Vector3 = _stage.place_of(i)
				var hand: Vector3 = _model().palm(_model().striking_arm())
				near[i] = minf(near[i], Vector2(hand.x - place.x, hand.z - place.z).length())
			for i: int in range(-1, count):
				var figure: DuelFigure = _stage.figure_of(i)
				moved[i + 1] = maxf(moved[i + 1], figure.knock.length() + (Vector2.ONE - figure.crush).length())
		wide = wide or (_model().is_striking() and (_stage.camera() as DuelCamera).aim().origin() == _config.wide_shot)
		after += int(seen.over[0])
		# Si guarda subito dopo: poi può già cominciare l'attacco seguente, coi suoi cerchi.
		put_out = put_out or (after > 0 and _lit_marks() == 0)
		if after > 28:
			break
	# Chi si pianta e gira il braccio non lo porta proprio sopra ognuno: non scivola da nessuna parte per arrivarci.
	var passes: float = _row_gap()
	_check("%s: la mano passa da ognuno, se ne ha" % called, not hands or Array(near).all(func(gap: float) -> bool: return gap < passes), str(near))
	_check("%s: e ognuno la sente" % called, Array(moved).all(func(much: float) -> bool: return much > 0.2), str(moved))
	if _model().worn_body() == 0 or _body().body().sweep_torn.is_empty():
		_check("%s: si vede tutta la squadra" % called, wide)
	_check("%s: poi i cerchi si spengono" % called, put_out, str(_lit_marks()))


# La schermata della scelta, con ogni voce sotto il cursore: si legge tutto e niente si copre.
func _read_screen(called: String) -> void:
	await _settle(40)
	await _check_rows(called)


func _lit_marks() -> int:
	return (_stage.get("_marks") as Array[DuelFront]).filter(func(mark: DuelFront) -> bool: return mark.wanted()[1] > 0.0).size()


# --- I pugni a terra ---

func _check_pounds() -> void:
	# Li dà solo chi ha questo attacco.
	if not _attacks().has("pugni"):
		return
	for count: int in [1, 2, 3, 4]:
		for on: int in [-1, count - 1]:
			for pick: int in [1, 3]:
				await _pounds_one(count, on, pick)


func _pounds_one(count: int, on: int, pick: int) -> void:
	var called: String = "pugni, %d mostri, due su %d, scelta %d" % [count, on, pick]
	await _reach_with(_attack_of("pugni"), count, on)
	for i: int in count:
		_duel._life[i] = 9000.0
	await _settle(30)
	var drawn: PackedInt32Array = _hud.state.drawn.duplicate()
	var his: int = drawn.count(on + 1)
	_check("%s: i bersagli si sanno prima" % called, drawn.size() == 4 and (his == 2 or count == 1 and his > 2), str(drawn))
	_check("%s: e si leggono" % called, _hud.state.attack_line().contains("%s %d" % [_hud.state.target_name(on + 1), his]) and _hud.state.help_reach().contains("solo"), "%s | %s" % [_hud.state.attack_line(), _hud.state.help_reach()])
	if pick == 1:
		await _read_screen(called)
	var many: int = 0
	for who: int in count + 1:
		many += int(drawn.has(who))
	_check("%s: un cerchio e un muso per ognuno" % called, _lit_marks() == many and _hud.state.prey.size() == many, "%d %d" % [_lit_marks(), _hud.state.prey.size()])
	var seen: Seen = _watch()
	var gaps: PackedFloat32Array = PackedFloat32Array()
	var stopped: PackedInt32Array = PackedInt32Array()
	var scenes: DuelHelpScenes = _stage.get("_help_scenes")
	var left: PackedInt32Array = PackedInt32Array()
	_model().landed.connect(func(_id: StringName, at: Vector3) -> void:
		var place: Vector3 = _stage.place_of(drawn[gaps.size()] - 1)
		gaps.append(Vector2(at.x - place.x, at.z - place.z).length()))
	_duel.hit_resolved.connect(func(hit: int, _r: int, _d: int) -> void:
		left.append(_lit_marks())
		if _model().get("_bounced") == 0.0:
			stopped.append(hit))
	var hopped: float = 0.0
	_press(StringName("pick_%d" % pick))
	for k: int in 900:
		await get_tree().process_frame
		if not seen.hits.is_empty():
			for i: int in range(-1, count):
				if i + 1 != drawn[seen.hits.size() - 1]:
					hopped = maxf(hopped, _stage.figure_of(i).lift)
		if seen.over[0]:
			break
	_check("%s: quattro pugni a tempo, uno per mano" % called, seen.lands.size() == 4 and seen.hits.size() == 4 and range(4).all(func(k: int) -> bool: return absf(seen.hits[k] - seen.lands[k]) <= LATE and (k == 0 or seen.moves[k] != seen.moves[k - 1])), "%s %s %s" % [seen.hits, seen.lands, seen.moves])
	if gaps.size() != 4 or left.size() != 4:
		return
	var free: PackedFloat32Array = PackedFloat32Array()
	for hit: int in 4:
		if drawn[hit] != on + 1 or pick == 1:
			free.append(gaps[hit])
	_check("%s: ognuno cade addosso al suo" % called, Array(free).all(func(gap: float) -> bool: return gap < 1.4), str(gaps))
	_check("%s: gli altri sobbalzano" % called, hopped > 0.2, "%.2f" % hopped)
	_check("%s: i cerchi si spengono a uno a uno" % called, left[0] == many and left[3] == 0, str(left))
	if pick > 1 and scenes.stops_blow():
		_check("%s: chi interviene ferma solo i suoi" % called, Array(stopped).all(func(hit: int) -> bool: return drawn[hit] == on + 1) and stopped.size() == his, "%s su %s" % [stopped, drawn])


func _until_helping() -> void:
	for k: int in 3000:
		if _hud.state.helping:
			return
		if _hud.state.picks_who():
			_press(&"focus_accept")
		elif _hud.state.is_choosing():
			_press(&"pick_1")
		await get_tree().process_frame


# --- Lo sguardo ---

## Di quanti gradi al massimo può sbagliare chi guarda: in agguato (fermo), e in ogni fotogramma fino al colpo.
const STARE: float = 10.0
const GLANCE: float = 20.0
## Con una spazzata su tutti lo sguardo va dal primo all'ultimo: ha più strada da fare.
const GLANCE_ALL: float = 30.0
## Negli ultimi istanti gli è già sopra: il bersaglio gli passa sotto il muso, e lì non si misura.
const UPON: float = 0.12


# Chi sa girare la testa (BossModel.watch) tiene gli occhi su chi sta per colpire, dall'agguato fino al colpo; e
# mentre si sceglie una mossa guarda chi ha la parola. Contro la spazzata guarda chi ha nel mirino.
func _check_gaze(part: Vector2i) -> void:
	var files: PackedStringArray = ["zampata", "artigliata", "fauci", "morsi", "getti", "testata", "maglio", "sguardo_pietra"]
	for k: int in files.size():
		if k % part.y == part.x - 1:
			for on: int in [-1, 0, 1, 2]:
				await _gaze_one(files[k], on)
	if part.x == 1:
		await _gaze_speakers()


func _gaze_one(file: String, on: int) -> void:
	var called: String = "%s su %d" % [file, on]
	await _reach_with(_attack_of(file), 3, on)
	if not _model() is PadroneFighter:
		return
	var him: PadroneFighter = _model()
	await _settle(ceili(_config.alarm_seconds * 60.0) + 40)
	var stares: float = _astray(him)
	_check("%s: in agguato lo guarda" % called, him.gaze() >= 1.0 and stares < STARE, "%.0f gradi, %s" % [stares, him.current_movement()])
	_press(&"pick_1")
	var worst: float = 0.0
	var at: String = ""
	var looked: int = 0
	var seen: Seen = _watch()
	for k: int in 400:
		await get_tree().process_frame
		if not seen.lands.is_empty():
			break
		var hits: float = him.config.strike_at.get(him.current_movement(), INF)
		if him.gaze() >= 1.0 and him.position_in_movement() < hits - UPON:
			looked += 1
			if _astray(him) > worst:
				worst = _astray(him)
				at = "%s %.2f" % [him.current_movement(), him.position_in_movement()]
	_check("%s: e non lo perde fino al colpo" % called, looked > 20 and worst < (GLANCE_ALL if _stage.takes_everyone() else GLANCE), "%.0f gradi, %s, %d fotogrammi" % [worst, at, looked])


func _gaze_speakers() -> void:
	await _open(_squad(3))
	if not _model() is PadroneFighter:
		return
	var him: PadroneFighter = _model()
	for k: int in 600:
		if _hud.state.is_choosing():
			break
		await get_tree().process_frame
	for who: int in [-1, 0, 1, 2]:
		_body().watch(_stage.figure_of(who))
		for k: int in 600:
			await get_tree().process_frame
			# Se si stava lisciando o grattando, si aspetta che torni a guardare.
			if k > 60 and him.gaze() >= 1.0 and him.current_movement() == BossModel.IDLE and him.position_in_movement() > 0.5:
				break
		_check("nel turno del giocatore guarda chi ha la parola (%d)" % who, him.gaze() >= 1.0 and _astray(him) < STARE, "%.0f gradi, %s, guarda %s, vuole %s, è in %s" % [_astray(him), him.current_movement(), him.gaze_way(), him.gaze_wanted(), him.position_in_movement()])


func _astray(him: PadroneFighter) -> float:
	return rad_to_deg(him.gaze_way().angle_to(him.gaze_wanted()))


# --- Quando qualcosa interrompe l'attacco ---

func _check_breaks() -> void:
	await _reach_with(_attack_of("morsi"), 3, 0)
	_press(&"pick_1")
	for k: int in 600:
		await get_tree().process_frame
		if _model().is_striking():
			break
	await _settle(10)
	_stage.on_boss_downed(true)
	await _settle(80)
	_check("a terra a metà attacco: cade, e non colpisce più", _model().is_down() and not _model().is_striking(), _model().current_movement())
	await _reach_with(_attack_of("morsi"), 3, 0)
	_press(&"pick_1")
	for k: int in 600:
		await get_tree().process_frame
		if _model().is_striking():
			break
	_stage.on_duel_ending(true)
	await _settle(120)
	_check("vinto a metà attacco: muore e basta", _model().is_dying(), _model().current_movement())
	# L'allarme spento: il boss non si sposta, i colpi arrivano a tempo.
	_config.set(&"alarm", false)
	await _reach_with(_attack_of("zampata"), 2, 0)
	var seen: Seen = _watch()
	_press(&"pick_1")
	await _play_out(seen)
	_check("senza allarme: la mano arriva col colpo", seen.lands.size() == 1 and absf(seen.hits[0] - seen.lands[0]) <= LATE, "%s %s" % [seen.hits, seen.lands])
	_config.set(&"alarm", true)


# --- I fotogrammi ---

func _film_attacks(folder: String) -> void:
	var options: Dictionary[String, String] = {"attack": "zampata", "count": "3", "on": "0", "pick": "1", "step": "4", "frames": "150", "mode": "", "from": "20"}
	for arg: String in OS.get_cmdline_user_args():
		var name_of: String = arg.trim_prefix("--").get_slice("=", 0)
		if options.has(name_of):
			options[name_of] = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(folder)
	RenderingServer.render_loop_enabled = false
	for file: String in options["attack"].split(","):
		await _reach_mode(file, int(options["count"]), int(options["on"]), options["mode"])
		await _settle(30)
		await _photo("%s/%s_000.png" % [folder, file])
		_press(StringName("pick_" + options["pick"]))
		var hits: Array[int] = [0]
		_duel.hit_resolved.connect(func(_h: int, _r: int, _d: int) -> void: hits[0] += 1)
		for k: int in int(options["frames"]):
			await get_tree().process_frame
			if k % int(options["step"]) == 0 and k > int(options["from"]):
				await _photo("%s/%s_%03d.png" % [folder, file, k + 1])


# Come _reach_with, ma anche per lo speciale, da piantato e per il colpo su tutti.
func _reach_mode(file: String, count: int, on: int, mode: String) -> void:
	await _reach_with(_attack_of(file), count, on)
	match mode:
		"special":
			await _open(_squad(count))
			await _force_special()
		"stuck":
			_stage.on_boss_rule_worked(DuelBossRule.Event.STUCK, "", null)
		"all":
			_stage.on_boss_rule_worked(DuelBossRule.Event.FULL, "", null)
			_stage.on_boss_rule_worked(DuelBossRule.Event.SWEEPS, "", null)


# Attacco, quanti mostri, su chi, cosa si sceglie, come.
const TOUR: Array[Array] = [
	["zampata", 3, 2, 1, ""], ["zampata", 3, 0, 1, ""], ["pugni", 3, 1, 1, ""], ["pinnata", 3, 1, 1, ""],
	["presa", 3, 0, 1, ""], ["crollo", 3, 0, 1, ""], ["getti", 3, 1, 1, ""], ["presa", 3, 2, 1, ""],
	["", 3, 0, 1, "special"],
]


# Per un corpo senza attacchi suoi: quelli del set.
const TOUR_SET: Array[Array] = [["zampata", 3, 1, 1, ""], ["morsi", 3, 0, 1, ""], ["finta", 3, 2, 1, ""], ["vampata", 3, 1, 1, ""]]


func _tour(part: int, parts: int) -> void:
	var list: Array[Array] = TOUR if _attacks().has("presa") else TOUR_SET
	if OS.get_cmdline_user_args().has("--own"):
		list = _own_tour()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--acts="):
			# --acts=latrato,3,1,1/latrato,2,0,2: solo questi, invece del giro di sempre.
			list = []
			for one: String in arg.trim_prefix("--acts=").split("/"):
				var bits: PackedStringArray = one.split(",")
				list.append([bits[0], int(bits[1]), int(bits[2]), int(bits[3]), ""])
	for k: int in list.size():
		if k % parts != part - 1:
			continue
		var act: Array = list[k]
		if act[4] == "special":
			await _tour_special(k, act[1])
			continue
		if act[4] == "start":
			await _tour_start(k, act[1])
			continue
		RenderingServer.render_loop_enabled = false
		await _reach_mode(act[0], act[1], act[2], act[4])
		RenderingServer.render_loop_enabled = true
		var from: int = Engine.get_process_frames()
		var seen: Seen = _watch()
		# Dove i bersagli sono tanti c'è da leggere.
		await _settle(110)
		_press(StringName("pick_%d" % act[3]))
		await _play_out(seen)
		await _settle(34)
		print("TAGLIO %d %d %d" % [k, from, Engine.get_process_frames()])


# Gli attacchi del boss chiesto con --boss, uno per mostro: l'inizio del duello con la sua regola, i quattro, lo speciale.
func _own_tour() -> Array[Array]:
	var out: Array[Array] = [["", 3, 0, 1, "start"]]
	for attack: BossAttackData in DuelGate.asked_boss().attacks:
		out.append([attack.resource_path.get_file().get_basename(), 3, (out.size() + 1) % 3, 1, ""])
	out.append(["", 3, 0, 1, "special"])
	return out


# Tocca a te: si guarda la sua regola addosso a lui, dalla vista generale e da vicino.
func _tour_start(k: int, count: int) -> void:
	DuelGate.practice_boss = DuelGate.asked_boss()
	await _open(_squad(count))
	var from: int = Engine.get_process_frames()
	await _settle(90)
	_press(&"focus_accept")
	await _settle(110)
	print("TAGLIO %d %d %d" % [k, from, Engine.get_process_frames()])


# Lo speciale si guarda da quando si carica, un turno prima: poi il colpo.
func _tour_special(k: int, count: int) -> void:
	await _open(_squad(count))
	await _settle(20)
	var from: int = Engine.get_process_frames()
	await _force_special()
	await _settle(70)
	_press(&"pick_1")
	await _duel.hit_resolved
	await _settle(80)
	print("TAGLIO %d %d %d" % [k, from, Engine.get_process_frames()])


func _photo(path: String) -> void:
	RenderingServer.force_draw()
	get_viewport().get_texture().get_image().save_png(path)


# --- Il Padrone: il buio ---

# Il secondo giro, col boss che sta per attaccare al buio, dal primo sguardo. prey = chi punta (0 = domatore).
func _reach_dark(count: int, prey: int, torn: bool = false) -> void:
	var boss: BossData = (load("res://data/bosses/padrone.tres") as BossData).duplicate() as BossData
	boss.max_hp = 40000.0
	if _dark_attack != null:
		boss.attacks = [_dark_attack] as Array[BossAttackData]
	DuelGate.practice_boss = boss
	await _open(_squad(count))
	for i: int in count:
		_duel._life[i] = 9000.0
	_duel._tamer_hp = 9000
	_duel._round = 2
	if torn:
		_duel._boss_hp = 19000
	_duel._rule.always = prey
	var told: Array[bool] = [false]
	_duel.gaze_told.connect(func(_o: PackedInt32Array, _p: int, _s: Vector2) -> void: told[0] = true)
	_duel._end_player_turn()
	for step: int in 3000:
		if told[0]:
			return
		await get_tree().process_frame


func _until_choosing() -> void:
	for step: int in 3000:
		if _hud.state.helping:
			return
		await get_tree().process_frame


func _check_night(part: Vector2i) -> void:
	var turn: int = 0
	for count: int in [1, 2, 3, 4]:
		for prey: int in count + 1:
			for right: bool in [true, false]:
				turn += 1
				if turn % part.y == part.x - 1:
					await _night_one(count, prey, right, turn % 3 == 0)


func _night_one(count: int, prey: int, right: bool, torn: bool) -> void:
	var called: String = "buio, %d mostri, punta %d%s%s" % [count, prey, "" if right else ", copre un altro", ", sotto metà vita" if torn else ""]
	await _reach_dark(count, prey, torn)
	# Lo sguardo: quanto si ferma su ognuno, e se intanto i suoi occhi si vedono.
	var dwell: Dictionary[int, int] = {}
	var frames: int = 0
	var close: Array[int] = [0, 0]
	var lost: PackedStringArray = PackedStringArray()
	while _stage.get("_scenery").dark() < 0.05 and frames < 1200:
		await get_tree().process_frame
		frames += 1
		if (_stage.get("_front") as DuelFront).wanted()[1] > 0.5:
			var who: int = _stage.speaker() + 1
			dwell[who] = dwell.get(who, 0) + 1
			# Girato verso di lui, lo si vede in mezzo allo schermo.
			if dwell[who] > roundi((_stage.numbers().gaze_turn + 0.08) * 60.0) and not MIDDLE.has_point(_seen_at(_stage.figure_of(who - 1).middle())):
				lost.append("%d a %s" % [who, _seen_at(_stage.figure_of(who - 1).middle())])
		elif dwell.is_empty() and _shade() < 0.5:
			close[0] += 1
			close[1] += int(Array(_model().eyes()).any(func(eye: Vector3) -> bool: return SCREEN.has_point(_seen_at(eye))))
	_check("%s: guarda tutti" % called, dwell.size() == count + 1, str(dwell))
	var others: Array = dwell.keys().filter(func(who: int) -> bool: return who != prey).map(func(who: int) -> int: return dwell[who])
	_check("%s: su chi punta si ferma di più, sugli altri uguale" % called, dwell.get(prey, 0) > others.max() * 1.45 and others.max() - others.min() <= 2, str(dwell))
	_check("%s: prima si vedono i suoi occhi da vicino" % called, close[0] > 20 and close[1] == close[0], str(close))
	_check("%s: poi, coi suoi occhi, chi sta guardando" % called, lost.is_empty(), str(lost.slice(0, 3)))
	var flashes: Array[int] = [0]
	_stage.screen_flashed.connect(func(_c: Color) -> void: flashes[0] += 1)
	await _until_choosing()
	await _settle(80)
	_check("%s: e nessun lampo lo rompe" % called, flashes[0] == 0)
	_check("%s: è buio" % called, _stage.get("_scenery").dark() == 1.0 and _hud.state.is_black() and _hud.state.dark)
	_check("%s: niente dice chi punta" % called, _hud.state.target == DuelHudState.NO_TARGET and _hud.state.prey.size() == 1 and _hud.state.prey[0]["who"] == DuelAlarmPrey.UNKNOWN and _lit_marks() == 0 and (_stage.get("_aim") as DuelFront).wanted()[1] == 0.0)
	_check("%s: lui non si muove" % called, _body().rush.length() < 0.01 and not _model().is_poised(), "%s %s" % [_body().rush, _model().current_movement()])
	for k: int in count:
		_read_covered("%s, tocca al %d" % [called, _hud.state.fighter + 1])
		_press(&"move_right")
		await _settle(80)
	# Chi interviene non è chi punta, se si può.
	while count > 1 and _hud.state.fighter == prey - 1:
		_press(&"move_right")
		await _settle(4)
	var seen: Seen = _watch()
	_press(&"pick_2")
	await _settle(30)
	_check("%s: poi chiede chi coprire" % called, _hud.state.covering and _hud.state.names.size() == count + 2, str(_hud.state.names))
	_read_covered("%s, chi coprire" % called)
	var cover: int = prey if right else (prey + 1) % (count + 1)
	# Da qui a quando ha finito: se cambia posto lo schermo è nero.
	var steps: PackedStringArray = PackedStringArray()
	var last: Array[Vector3] = [_body().rush]
	var stepped: Array[int] = [0]
	var follow: Callable = func() -> void:
		if _body().rush.distance_to(last[0]) > 0.01:
			stepped[0] += 1
			if _shade() < 0.99:
				steps.append("%.2f con lo schermo nero a %.2f" % [_body().rush.distance_to(last[0]), _shade()])
		last[0] = _body().rush
	_press(StringName("pick_%d" % (cover + 1)))
	get_tree().process_frame.connect(follow)
	await _settle(12)
	_check("%s: torna la luce, e si vede su chi va" % called, not _hud.state.dark and _stage.get("_scenery").dark() < 0.05 and _duel._target == prey - 1)
	_check("%s: e dice se si è indovinato" % called, _hud._popups.any(func(popup: Dictionary) -> bool: return popup["text"] == ("INDOVINATO!" if right else "BERSAGLIO SBAGLIATO!")))
	while _shade() > 0.01:
		await get_tree().process_frame
	await _settle(2)
	var gap: float = _stage.boss_place().distance_to(_stage.place_of(prey - 1))
	_check("%s: ed è già addosso a lui" % called, _body().rush.length() > 1.0 and gap <= NEAR_IN_DARK and _model().is_poised(), "a %.1f, %s" % [gap, _model().current_movement()])
	var crowded: Array = Array(_stage.standing()).filter(func(who: int) -> bool: return who != prey - 1 and _stage.place_of(who).distance_to(_stage.boss_place()) < _stage.numbers().dark_room - 0.01)
	_check("%s: senza toccare gli altri" % called, crowded.is_empty(), str(crowded))
	_check("%s: si vedono tutti e due" % called, SCREEN.has_point(_seen_at(_stage.figure_of(prey - 1).middle())) and Array(_model().eyes()).all(func(eye: Vector3) -> bool: return SCREEN.has_point(_seen_at(eye))) and _stage.is_seen(prey - 1))
	await _play_out(seen)
	for step: int in 240:
		if _body().rush.length() < 0.01:
			break
		await get_tree().process_frame
	get_tree().process_frame.disconnect(follow)
	_check("%s: non lo si vede mai spostarsi, e alla fine è al suo posto" % called, steps.is_empty() and stepped[0] == 2 and _body().rush.length() < 0.01, "%d %s" % [stepped[0], steps.slice(0, 3)])
	var attack: BossAttackData = _duel._attack
	var many: int = attack.hit_delays.size()
	_check("%s: un gesto per colpo" % called, seen.hits.size() == many and seen.lands.size() == many, "%s %s" % [seen.hits, seen.lands])
	if seen.hits.size() == many and seen.lands.size() == many:
		var wait: float = _flight(attack)
		var late: Array = range(many).map(func(hit: int) -> float: return seen.hits[hit] - seen.lands[hit] - wait)
		_check("%s: e arriva in tempo" % called, late.all(func(gap: float) -> bool: return absf(gap) <= LATE), str(late))
	_check("%s: gli occhi restano liberi" % called, seen.covered.is_empty(), str(seen.covered))


# Dove si vede un punto; fuori da tutto se è dietro la camera.
func _seen_at(point: Vector3) -> Vector2:
	return Vector2(-9999.0, -9999.0) if _stage.camera().is_position_behind(point) else _stage.camera().unproject_position(point)


# Quanto è nero lo schermo.
func _shade() -> float:
	return (_stage.get_parent().find_child("DuelCut", true, false) as DuelCut).darkness()


# I suoi occhi non finiscono fuori dallo schermo o sotto un pezzo della schermata.
func _read_covered(called: String) -> void:
	var covered: PackedStringArray = PackedStringArray()
	var parts: Dictionary = _hud.part_rects()
	for eye: Vector3 in _model().eyes():
		var on: Vector2 = _stage.camera().unproject_position(eye)
		if not SCREEN.has_point(on):
			covered.append("fuori")
		for name_of: String in parts:
			if (parts[name_of] as Rect2).grow(EYES_FREE).has_point(on):
				covered.append("%s %s %s" % [name_of, on, parts[name_of]])
	_check("%s: i suoi occhi si vedono" % called, covered.is_empty(), str(covered))


# Al buio gli occhi sono tutto quello che si vede: quanto stanno staccati dai pezzi della schermata, in pixel.
const EYES_FREE: float = 14.0
# Mentre lo guarda sta qui, sopra le caselle; e a quanto da lui può comparire, al più.
const MIDDLE: Rect2 = Rect2(560.0, 200.0, 800.0, 600.0)
const NEAR_IN_DARK: float = 8.0
# Quello che si fa in un giro al buio: [mostri, chi punta, chi si copre, sotto metà vita].
const DARK_TOUR: Array[Array] = [[3, 2, 2, false], [4, 1, 3, false], [3, 0, 0, true]]


func _dark_steps(act: Array, chosen: int) -> void:
	if chosen == 130:
		while _hud.state.fighter == (act[1] as int) - 1:
			_press(&"move_right")
	elif chosen == 200:
		_press(&"pick_2")
	elif chosen == 260 + 25 * (act[2] as int):
		_press(&"focus_accept")
	elif chosen >= 240 and chosen < 240 + 25 * (act[2] as int) and (chosen - 240) % 25 == 0:
		_press(&"move_down")


func _film_dark(folder: String) -> void:
	var every: int = 8
	var which: int = 0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--step="):
			every = arg.trim_prefix("--step=").to_int()
		if arg.begins_with("--act="):
			which = arg.trim_prefix("--act=").to_int()
	DirAccess.make_dir_recursive_absolute(folder)
	RenderingServer.render_loop_enabled = false
	var act: Array = DARK_TOUR[which]
	await _reach_dark(act[0], act[1], act[3])
	var chosen: int = 0
	for frame: int in 960:
		if frame % every == 0:
			await _photo("%s/b%d_%04d.png" % [folder, which, frame])
		await get_tree().process_frame
		if _hud.state.helping:
			chosen += 1
			_dark_steps(act, chosen)


func _tour_dark(part: int, parts: int) -> void:
	for k: int in DARK_TOUR.size():
		if k % parts != part - 1:
			continue
		RenderingServer.render_loop_enabled = false
		await _reach_dark(DARK_TOUR[k][0], DARK_TOUR[k][1], DARK_TOUR[k][3])
		RenderingServer.render_loop_enabled = true
		var from: int = Engine.get_process_frames()
		var seen: Seen = _watch()
		var chosen: int = 0
		while not seen.over[0]:
			await get_tree().process_frame
			if _hud.state.helping:
				chosen += 1
				_dark_steps(DARK_TOUR[k], chosen)
		await _settle(50)
		print("TAGLIO %d %d %d" % [k, from, Engine.get_process_frames()])


# --- I piedi ---

func _boss_plants() -> bool:
	return not _model().soles().is_empty()


## Quanto può scivolare un piede appoggiato, da quando tocca terra a quando si stacca.
const FEET_SLIDE: float = 0.6
## Attacco, quanti mostri, su chi, il colpo su tutti.
const FEET_CASES: Array[Array] = [
	["padrone_artigliata", 4, 1, "all"], ["padrone_artigliata", 3, 1, "all"], ["padrone_artigliata", 2, 0, "all"], ["padrone_artigliata", 3, 0, ""],
	["zampata", 4, 0, ""], ["zampata", 4, 3, ""], ["zampata", 3, 2, ""], ["zampata", 2, 1, ""],
	["morsi", 3, 0, ""], ["morsi", 4, 3, ""], ["morsi", 1, 0, ""], ["padrone_artigliata", 1, 0, ""],
]


# Chi si butta addosso con tutto il corpo cammina, corre o salta: un piede a terra sta fermo dov'è.
func _check_feet(part: Vector2i) -> void:
	if not _attacks().has("presa"):
		for n: int in FEET_CASES.size():
			if n % part.y == part.x - 1:
				await _feet_one(FEET_CASES[n])


func _feet_one(act: Array) -> void:
	await _reach_mode(act[0], act[1], act[2], act[3])
	for i: int in int(act[1]):
		_duel._life[i] = 9000.0
	await _settle(20)
	var told: bool = OS.get_cmdline_user_args().has("--tell")
	var seen: Seen = _watch()
	_press(&"pick_1")
	var held: Dictionary[String, Vector3] = {}
	var worst: float = 0.0
	var where: String = ""
	var after: int = 0
	var from: float = _clock
	for k: int in 900:
		await get_tree().process_frame
		var line: String = ""
		for foot: String in _model().soles():
			var at: Vector3 = _model().joint(foot)
			if at.y > _model().sole_height(foot):
				held.erase(foot)
				line += " %s su" % foot
				continue
			if not held.has(foot):
				held[foot] = at
			var slid: float = Vector2(at.x - held[foot].x, at.z - held[foot].z).length()
			line += " %s %.2f" % [foot, slid]
			if slid > worst:
				worst = slid
				where = "%s, %s a %.2f" % [foot, _model().current_movement(), _clock - from]
		if told:
			var spot: Vector3 = _model().joint("hips")
			print("PIEDI %.2f %s %.2f bacino %.1f %.1f %.1f fase %d%s" % [_clock - from, _model().current_movement(), _model()._at, spot.x, spot.y, spot.z, _stage.get("_alarm").phase(), line])
		after += int(seen.over[0])
		if after > 60:
			break
	_check("%s, %d mostri, su %d%s: i piedi appoggiati non scivolano" % [act[0], act[1], act[2], ", su tutti" if act[3] == "all" else ""], worst <= FEET_SLIDE, "%.2f: %s" % [worst, where])
