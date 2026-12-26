extends "res://scripts/ui/duel_alarm_test.gd"
## Prova degli attacchi del boss col corpo in 3D (DuelBossBody.attack): ogni attacco ha il suo gesto,
## la mano arriva quando arriva il colpo, nelle raffiche le mani si danno il cambio, un colpo fermato
## la fa rimbalzare; l'allarme lo fa correre e restare sospeso; piantato ha una mano a terra.
##   tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/test_duel_boss_attacks.tscn -- --quit-at-end
## --only=times|alarm|stop|rules|hand|grab|breaks: solo quel gruppo. --part=1/4: un pezzo di times.
## --film=<cartella> --attack=zampata,... --count=N --on=N --pick=N: i fotogrammi di un attacco, da
## quando si conferma (vuole xvfb-run; --step=N uno ogni N; --mode=special|stuck|all: lo speciale, da piantato, il colpo su tutti).
## --tour=1/4: un pezzo del giro da filmare con --write-movie; scrive i fotogrammi da tenere (TAGLIO).

const ATTACKS: PackedStringArray = ["artigliata", "colpo_ala", "crollo", "fauci", "finta", "frustata", "fulmine_fossile", "getti", "maglio", "morsi", "morso_pietra", "picchiata_acciaio", "pinnata", "presa", "raffica_sabbia", "scosse", "sguardo_pietra", "tempesta_deserto", "testata", "vampata", "zampata"]
const Gesture = BossAttackData.Gesture
## Tre fotogrammi.
const LATE: float = 0.051
## Nella presa lui si muove prima degli altri (DuelBoss.moves_first): un fotogramma in più.
const LATE_GRAB: float = LATE + 0.0167

var _clock: float = 0.0


func _process(delta: float) -> void:
	_clock += delta


func _ready() -> void:
	BossData.bodies = true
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
	var groups: Dictionary[String, Callable] = {"times": _check_times.bind(part), "alarm": _check_alarm, "stop": _check_stop, "rules": _check_rules, "hand": _check_hand, "grab": _check_grab, "breaks": _check_breaks}
	for title: String in groups:
		if only.is_empty() or only == title:
			await groups[title].call()
	OS.remove_logger(errors)
	_check("nessun errore in tutta la prova", errors.count == 0, errors.told())
	print("Attacchi del boss in 3D: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _attack_of(file: String) -> BossAttackData:
	return load("res://data/bosses/attacks/%s.tres" % file) as BossAttackData


# Il boss fa solo quest'attacco, e punta on.
func _reach_with(attack: BossAttackData, count: int, on: int) -> void:
	var boss: BossData = (load("res://data/bosses/rampasso.tres") as BossData).duplicate() as BossData
	boss.attacks = [attack] as Array[BossAttackData]
	DuelGate.practice_boss = boss
	await _reach(count, on)


func _body() -> DuelBossBody:
	return _boss() as DuelBossBody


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
	for count: int in [2, 3, 4]:
		for on: int in range(-1, count):
			for k: int in ATTACKS.size():
				# Ogni attacco su quattro bersagli diversi.
				if k % 3 != (count + on) % 3:
					continue
				n += 1
				if n % part.y == part.x - 1:
					await _time_one(ATTACKS[k], count, on)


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
	_check("%s: i suoi occhi si vedono mentre colpisce" % called, seen.covered.is_empty(), str(seen.covered))
	var melee: bool = attack.gesture != Gesture.CAST
	var gaps: PackedFloat32Array = PackedFloat32Array()
	for k: int in many:
		gaps.append(seen.hits[k] - seen.lands[k] - (0.0 if melee else attack.ring_seconds * 0.5))
	_check("%s: %s" % [called, "la mano arriva col colpo" if melee else "il colpo scatta dalla gabbia a metà volo"], Array(gaps).all(func(gap: float) -> bool: return absf(gap) <= (LATE_GRAB if attack.gesture == Gesture.GRAB else LATE)), str(gaps))
	var named: String = ["slam", "sweep", "snap", "cast", "grab"][attack.gesture]
	_check("%s: è il suo gesto" % called, seen.moves.all(func(id: StringName) -> bool: return String(id).begins_with(named)), str(seen.moves))
	if melee:
		var swaps: bool = true
		for k: int in range(1, many):
			swaps = swaps and seen.moves[k] != seen.moves[k - 1]
		_check("%s: le mani si danno il cambio" % called, swaps, str(seen.moves))
		# O tocca il bersaglio, o batte sulla strada.
		var place: Vector3 = _stage.place_of(on)
		var boss: Vector3 = _stage.boss_place()
		for at: Vector3 in seen.places:
			var way: Vector2 = Vector2(place.x - boss.x, place.z - boss.z)
			var hand: Vector2 = Vector2(at.x - boss.x, at.z - boss.z)
			var aside: float = absf(hand.cross(way.normalized()))
			_check("%s: la mano va verso di lui" % called, aside < 1.3 and hand.dot(way.normalized()) > way.length() * 0.5 and hand.length() < way.length() + 0.6, "di lato %.2f, %.2f su %.2f" % [aside, hand.length(), way.length()])
	await _settle(70)
	_check("%s: poi torna al suo posto" % called, _boss().rush == Vector3.ZERO or _hud.state.helping)


# --- L'allarme ---

func _check_alarm() -> void:
	for count: int in [2, 3, 4]:
		await _reach_with(_attack_of("zampata"), count, count - 1)
		var called: String = "%d mostri" % count
		_check("%s: corre" % called, _model().current_movement() == BossModel.RUN, _model().current_movement())
		await _settle(ceili(_config.alarm_seconds * 60.0) + 3)
		_check("%s: resta sospeso" % called, _model().current_movement() == BossModel.LOOM, _model().current_movement())
		_check("%s: con le mani a terra, non in aria" % called, absf(_model().global_position.y) < 0.3, str(_model().global_position))
		var at: float = _model().position_in_movement()
		await _settle(30)
		_check("%s: quasi fermo" % called, absf(_model().position_in_movement() - at) < 0.2)
		var seen: Seen = _watch()
		_press(&"pick_1")
		await _play_out(seen)
		await _settle(6)
		_check("%s: la mano resta giù un attimo" % called, _model().is_striking() and _boss().rush != Vector3.ZERO, _model().current_movement())
		await _settle(20)
		_check("%s: poi torna correndo" % called, _model().current_movement() == BossModel.RUN or _boss().rush == Vector3.ZERO, _model().current_movement())


# --- Il colpo fermato ---

func _check_stop() -> void:
	for count: int in [2, 3, 4]:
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
	await _settle(40)
	_check("piantato: una mano resta a terra", _model().is_pinned() and _model().current_movement() == BossModel.STUCK, _model().current_movement())
	await _until_helping()
	await _settle(30)
	_check("piantato: l'allarme non lo muove", _boss().rush == Vector3.ZERO and _model().current_movement() == BossModel.STUCK, _model().current_movement())
	seen = _watch()
	_press(&"pick_1")
	await _play_out(seen)
	var late: float = LATE_GRAB if seen.moves.size() == 1 and String(seen.moves[0]).begins_with("grab") else LATE
	_check("piantato: colpisce lo stesso, a tempo", seen.lands.size() == 1 and absf(seen.hits[0] - seen.lands[0]) <= late, "%s %s" % [seen.hits, seen.lands])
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
	for file: String in ATTACKS:
		var attack: BossAttackData = _attack_of(file)
		var by_hand: bool = attack.gesture != Gesture.CAST
		await _reach_with(attack, 3, 1)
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
			far = minf(far, Vector2(at.x - figure.home.x, at.z - figure.home.z).length())
		_check("%s: %s" % [attack.display_name, "niente luce in volo né disegno del colpo" if by_hand else "da lontano la luce c'è"], (bolts == 0 and sheets[0] == 0) if by_hand else bolts > 0, "%d luci, %d disegni" % [bolts, sheets[0]])
		if by_hand:
			_check("%s: la mano gli arriva addosso" % attack.display_name, far < figure.side, "%.2f su %.2f" % [far, figure.side])
			_check("%s: lui incassa, e saltano schegge" % attack.display_name, moved > 0.3 and chips > 0, "%.2f, %d" % [moved, chips])


# --- La presa ---

func _check_grab() -> void:
	for on: int in [-1, 0, 1, 2]:
		for pick: int in [1, 2, 3]:
			await _grab_one(on, pick, false)
	await _grab_one(1, 1, true)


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
			highest = maxf(highest, held.carried.y)
			# A terra no: lui non va sotto il suolo, la mano sì.
			if held.carried.y > 0.5:
				var gap: float = (held.middle() + held.carried).distance_to(_model().palm(_model().striking_arm()))
				if gap > off:
					off = gap
					off_at = k
			face = Vector2(minf(face.x, _model().face_gap()), maxf(face.y, _model().face_gap()))
			if _stage.camera().global_position.distance_to(_body().eyes_point()) < nearest:
				var at: Vector2 = _stage.camera().unproject_position(_body().eyes_point())
				apart = absf(at.x - _stage.camera().unproject_position(held.middle() + held.carried).x)
				seen_face = SCREEN.has_point(at)
			nearest = minf(nearest, _stage.camera().global_position.distance_to(_body().eyes_point()))
		if seen.over[0]:
			break
	_check("%s: qualcuno finisce nella sua mano, in alto" % called, held != null and highest > 1.5, "%.2f" % highest)
	_check("%s: e ci resta" % called, off < 1.2, "%.2f al fotogramma %d" % [off, off_at])
	_check("%s: apre e chiude la maschera" % called, face.y - face.x > 0.1, "%s, prima %.2f" % [face, shut])
	_check("%s: la camera va a vedere" % called, nearest < 7.0, "%.1f" % nearest)
	_check("%s: e chi ha in mano non gli copre il volto" % called, seen_face and apart > 200.0, "%.0f" % apart)
	_check("%s: un colpo solo" % called, seen.hits.size() == 1 and seen.lands.size() == 1 and absf(seen.hits[0] - seen.lands[0]) <= LATE_GRAB, "%s %s" % [seen.hits, seen.lands])
	await _settle(60)
	_check("%s: poi torna al suo posto" % called, held != null and held.carried.length() < 0.01 and held.squeezed.is_equal_approx(Vector2.ONE) and not _stage.get("_grab").is_holding(), str(held.carried) if held != null else "")


func _until_helping() -> void:
	for k: int in 3000:
		if _hud.state.helping:
			return
		if _hud.state.picks_who():
			_press(&"focus_accept")
		elif _hud.state.is_choosing():
			_press(&"pick_1")
		await get_tree().process_frame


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
	["presa", 3, 1, 1, ""], ["zampata", 3, 0, 1, ""], ["colpo_ala", 3, 1, 1, ""], ["morsi", 4, 3, 1, ""],
	["presa", 3, -1, 1, ""], ["crollo", 3, 2, 1, ""], ["maglio", 3, -1, 3, ""], ["fauci", 3, -1, 1, "special"],
	["presa", 3, 0, 3, ""],
]


func _tour(part: int, parts: int) -> void:
	for k: int in TOUR.size():
		if k % parts != part - 1:
			continue
		var act: Array = TOUR[k]
		RenderingServer.render_loop_enabled = false
		await _reach_mode(act[0], act[1], act[2], act[4])
		RenderingServer.render_loop_enabled = true
		var from: int = Engine.get_process_frames()
		var seen: Seen = _watch()
		await _settle(38)
		_press(StringName("pick_%d" % act[3]))
		await _play_out(seen)
		await _settle(34)
		print("TAGLIO %d %d %d" % [k, from, Engine.get_process_frames()])


func _photo(path: String) -> void:
	RenderingServer.force_draw()
	get_viewport().get_texture().get_image().save_png(path)
