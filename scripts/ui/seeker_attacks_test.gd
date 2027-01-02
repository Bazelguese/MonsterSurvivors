extends "res://scripts/ui/duel_boss_attacks_test.gd"
## Prova di quello che solo il Cercatore fa nel duello: "Dentro" e "Sei tu?" (chi è preso finisce nella pancia e ne esce),
## la spazzata di testa vista da dietro la squadra, e "Torna a cercare" (la testa che rientra dopo lo speciale).
##   tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/test_seeker_attacks.tscn -- --boss=cercatore --quit-at-end
## --only=inside|special|helped|sweep|search|water: solo quel gruppo. --part=1/4: un pezzo di inside o helped. --tell: le misure.
## --reel=0..5: un pezzo da filmare con --write-movie (scrive i fotogrammi da tenere, TAGLIO).

const INSIDE_NEAR: float = 0.75
## Quanto può correre la camera in questi viaggi (unità al secondo) e girare (gradi al secondo).
const FASTEST: float = 30.0
const SPINS: float = 150.0

var _tells: bool = false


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
		_tells = _tells or arg == "--tell"
		if arg.begins_with("--reel="):
			await _reel(arg.trim_prefix("--reel=").to_int())
			get_tree().quit()
			return
	var errors: ScriptErrors = ScriptErrors.new()
	OS.add_logger(errors)
	var groups: Dictionary[String, Callable] = {"inside": _check_inside.bind(part), "special": _check_special, "helped": _check_helped.bind(part), "sweep": _check_sweep, "search": _check_search, "water": _check_water}
	for title: String in groups:
		if only.is_empty() or only == title:
			await groups[title].call()
	OS.remove_logger(errors)
	_check("nessun errore in tutta la prova", errors.count == 0, errors.told())
	print("Il Cercatore attacca: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _fighter() -> SeekerFighter:
	return _model() as SeekerFighter


## Quello che si è visto mentre teneva qualcuno.
class Meal extends RefCounted:
	var seen: Seen
	var held: DuelFigure
	## Quando l'ha preso e quando l'ha lasciato, quanto è arrivato vicino alla pancia e quanto in alto, quanto è sparito.
	var took: float = -1.0
	var freed: float = -1.0
	var nearest: float = INF
	var highest: float = 0.0
	var least: float = 1.0
	var least_at: float = 0.0
	## Il salto più lungo fra un fotogramma e l'altro di chi è preso, e la camera: corsa, giro, stacchi.
	var leap: float = 0.0
	var leap_at: float = 0.0
	var fastest: float = 0.0
	var spins: float = 0.0
	## Per quanti fotogrammi, mentre era dentro, la pancia stava nello schermo.
	var inside: int = 0
	var framed: int = 0
	## Di quanto si sono mossi i piedi del boss mentre teneva qualcuno.
	var slid: float = 0.0


# Gioca l'attacco fino alla fine, guardando chi viene preso.
func _dine(pick: int) -> Meal:
	var meal: Meal = Meal.new()
	meal.seen = _watch()
	var grab: DuelGrab = _stage.get("_grab")
	var last: Vector3 = Vector3.INF
	var camera_was: Vector3 = _stage.camera().global_position
	var turned_was: Vector3 = -_stage.camera().global_basis.z
	var stood: Vector3 = Vector3.INF
	_press(StringName("pick_%d" % pick))
	for k: int in 1100:
		await get_tree().process_frame
		var camera: Camera3D = _stage.camera()
		var ran: float = camera.global_position.distance_to(camera_was) * 60.0
		# Uno stacco è voluto: lo copre il nero.
		if ran < 200.0 and grab.is_holding():
			meal.fastest = maxf(meal.fastest, ran)
			meal.spins = maxf(meal.spins, rad_to_deg(turned_was.angle_to(-camera.global_basis.z)) * 60.0)
		camera_was = camera.global_position
		turned_was = -camera.global_basis.z
		if grab.is_holding():
			if meal.held == null:
				meal.held = grab.get("_victim")
				meal.took = _clock
				stood = _fighter().get("_leap")
			var held: DuelFigure = meal.held
			var gut: Vector3 = _fighter().joint("gut")
			var at: Vector3 = held.held.origin
			var away: float = at.distance_to(gut) / _fighter().config.size
			meal.nearest = minf(meal.nearest, away)
			meal.highest = maxf(meal.highest, at.y)
			if held.squeezed.y < meal.least:
				meal.least = held.squeezed.y
				meal.least_at = _clock - meal.took
			meal.slid = maxf(meal.slid, (_fighter().get("_leap") as Vector3).distance_to(stood))
			if away < INSIDE_NEAR:
				meal.inside += 1
				meal.framed += int(not camera.is_position_behind(gut) and SCREEN.has_point(camera.unproject_position(gut)))
			if last.is_finite() and held.squeezed.y > 0.25 and at.distance_to(last) > meal.leap:
				meal.leap = at.distance_to(last)
				meal.leap_at = _clock - meal.took
			last = at if held.squeezed.y > 0.25 else Vector3.INF
			meal.freed = _clock
		if meal.seen.over[0]:
			break
	if _tells:
		print("   preso %.2f-%.2f, colpo %s, vicino %.2f, alto %.1f, piccolo %.2f a %.2f, salto %.2f a %.2f, camera %.0f u/s %.0f gradi/s, pancia %d su %d, piedi %.2f" % [0.0, meal.freed - meal.took, meal.seen.hits[0] - meal.took if not meal.seen.hits.is_empty() else -1.0, meal.nearest, meal.highest, meal.least, meal.least_at, meal.leap, meal.leap_at, meal.fastest, meal.spins, meal.framed, meal.inside, meal.slid])
	return meal


func _judge(called: String, meal: Meal, by_neck: bool) -> void:
	_check("%s: qualcuno finisce nella pancia" % called, meal.held != null and meal.nearest < INSIDE_NEAR, "%.2f" % meal.nearest)
	if meal.held == null:
		return
	_check("%s: un colpo solo, quando ricade" % called, meal.seen.hits.size() == 1 and meal.seen.lands.size() == 1 and absf(meal.seen.hits[0] - meal.seen.lands[0]) <= LATE_GRAB, "%s %s" % [meal.seen.hits, meal.seen.lands])
	_check("%s: non salta da un punto all'altro" % called, meal.leap < 1.3, "%.2f dopo %.2f secondi" % [meal.leap, meal.leap_at])
	_check("%s: %s" % [called, "nel collo sparisce" if by_neck else "si vede sempre"], (meal.least < 0.1) == by_neck, "%.2f" % meal.least)
	_check("%s: mentre è dentro si guarda la pancia" % called, meal.framed >= meal.inside * 0.9 and meal.inside > 20, "%d su %d" % [meal.framed, meal.inside])
	_check("%s: la camera non corre" % called, meal.fastest <= FASTEST and meal.spins <= SPINS, "%.0f u/s, %.0f gradi/s" % [meal.fastest, meal.spins])
	_check("%s: intanto il boss non scivola" % called, meal.slid < 0.02, "%.2f" % meal.slid)
	await _settle(90)
	_check("%s: poi è intero al suo posto" % called, meal.held.held_share == 0.0 and meal.held.squeezed.is_equal_approx(Vector2.ONE) and not _stage.get("_grab").is_holding(), "%.2f %s" % [meal.held.held_share, meal.held.squeezed])


func _wear(torn: bool) -> void:
	if torn and _fighter().worn_body() == 0:
		_fighter().wear_body(1)
		_stage.call("_fit_views")


# --- Dentro ---

func _check_inside(part: Vector2i) -> void:
	var n: int = 0
	for torn: bool in [false, true]:
		for count: int in [1, 2, 3, 4]:
			for on: int in range(-1, count):
				n += 1
				if n % part.y != part.x - 1:
					continue
				await _reach_with(_attack_of("cercatore_dentro"), count, on)
				_wear(torn)
				await _settle(30)
				await _judge("Dentro%s, %d mostri, su %d" % [" (testa fuori)" if torn else "", count, on], await _dine(1), torn)


# --- Sei tu? ---

func _check_special() -> void:
	for torn: bool in [false, true]:
		for count: int in [1, 3, 4]:
			await _open(_squad(count))
			await _force_special()
			_wear(torn)
			await _settle(30)
			var called: String = "Sei tu?%s, %d mostri" % [" (testa fuori)" if torn else "", count]
			_check("%s: aspetta con la sua posa" % called, _fighter().real_movement() == (&"ready_out_clasp" if torn else &"ready_clasp") or torn, str(_fighter().real_movement()))
			await _judge(called, await _dine(1), torn)


# --- Qualcuno interviene ---

func _check_helped(part: Vector2i) -> void:
	var n: int = 0
	for torn: bool in [false, true]:
		for count: int in [1, 3]:
			await _reach_with(_attack_of("cercatore_dentro"), count, count - 1)
			for pick: int in range(2, _rows.size() + 1):
				n += 1
				if n % part.y != part.x - 1:
					continue
				await _reach_with(_attack_of("cercatore_dentro"), count, count - 1)
				_wear(torn)
				await _settle(30)
				var called: String = "Dentro%s, %d mostri, voce %d" % [" (testa fuori)" if torn else "", count, pick]
				var meal: Meal = await _dine(pick)
				_check("%s: il colpo arriva a tempo" % called, meal.seen.hits.size() >= 1 and meal.seen.lands.size() == 1 and absf(meal.seen.hits[0] - meal.seen.lands[0]) <= LATE_GRAB, "%s %s" % [meal.seen.hits, meal.seen.lands])
				await _settle(100)
				var whole: bool = true
				for who: int in range(-1, count):
					var figure: DuelFigure = _stage.figure_of(who)
					whole = whole and figure.held_share == 0.0 and figure.squeezed.is_equal_approx(Vector2.ONE)
				_check("%s: poi sono tutti interi, al loro posto" % called, whole and not _stage.get("_grab").is_holding())


# --- La spazzata di testa ---

func _check_sweep() -> void:
	for count: int in [1, 2, 3, 4]:
		await _reach_mode("cercatore_rovista", count, 0, "all")
		_wear(true)
		await _settle(30)
		var near: float = INF
		var through: float = INF
		var tamer: DuelFigure = _stage.figure_of(-1)
		var seen: Seen = _watch()
		_press(&"pick_1")
		for k: int in 600:
			await get_tree().process_frame
			var eye: Vector3 = _stage.camera().global_position
			if _model().is_striking():
				near = minf(near, eye.distance_to(_fighter().palm("")))
				if _stage.is_seen(-1):
					through = minf(through, eye.distance_to(tamer.middle()))
			if seen.over[0]:
				break
		_check("%d mostri: la testa passa vicinissima alla camera" % count, near < 3.8, "%.1f" % near)
		_check("%d mostri: la camera non attraversa il domatore" % count, through > 0.9, "%.1f" % through)
		await _settle(60)
		_check("%d mostri: poi il domatore si rivede" % count, _stage.is_seen(-1))


# --- Torna a cercare ---

func _check_search() -> void:
	for torn: bool in [false, true]:
		await _reach_with(_attack_of("cercatore_tastoni"), 3, 0)
		_wear(torn)
		await _settle(30)
		var called: String = "testa fuori" if torn else "testa dentro"
		var seen: Seen = _watch()
		_press(&"pick_1")
		await _play_out(seen)
		_stage.on_boss_rule_worked(DuelBossRule.Event.STUCK, "", null)
		for k: int in 420:
			await get_tree().process_frame
			if _fighter().worn_body() == 0 and _fighter().current_movement() == BossModel.STUCK:
				break
		_check("%s: torna a cercare, la testa è nella pancia" % called, _fighter().worn_body() == 0 and _fighter().face_gap() < 0.05, "%.2f" % _fighter().face_gap())
		_check("%s: e non guarda più nessuno" % called, _fighter().gaze_target() == Vector3.INF)
		await _until_helping()
		await _settle(20)
		seen = _watch()
		_press(&"pick_1")
		await _play_out(seen)
		_check("%s: intanto colpisce con la mano, a tempo" % called, seen.lands.size() == 1 and absf(seen.hits[0] - seen.lands[0]) <= LATE and not _fighter().bites(), "%s %s" % [seen.hits, seen.lands])
		_stage.on_boss_rule_worked(DuelBossRule.Event.FREED, "", null)
		for k: int in 420:
			await get_tree().process_frame
			if _fighter().worn_body() == int(torn) and _fighter().current_movement() == BossModel.IDLE:
				break
		_check("%s: poi %s" % [called, "la tira di nuovo fuori" if torn else "resta dentro: metà vita non è passata"], _fighter().worn_body() == int(torn) and (_fighter().face_gap() > 0.5) == torn, "%.2f" % _fighter().face_gap())
	await _search_for_real()


# Nel duello vero: dopo lo speciale la scena aspetta che la testa sia rientrata, per un giro cerca, poi la tira fuori.
func _search_for_real() -> void:
	DuelGate.practice_boss = DuelGate.asked_boss()
	await _open(_squad(3))
	await _force_special()
	_wear(true)
	await _settle(20)
	_press(&"pick_1")
	var turns: PackedInt32Array = PackedInt32Array()
	var choosing: bool = false
	var freed: bool = false
	for k: int in 9000:
		await get_tree().process_frame
		if _hud.state.is_choosing() and not _hud.state.helping:
			if not choosing:
				turns.append(_fighter().worn_body())
			choosing = true
			_press(&"focus_accept" if _hud.state.picks_who() else &"pick_1")
		elif _hud.state.helping:
			choosing = false
			_press(&"pick_1")
		if turns.size() > 0 and turns[0] == 0 and _fighter().worn_body() == 1 and _fighter().current_movement() == BossModel.IDLE:
			freed = true
			break
	_check("duello vero: quando tocca a te la testa è già nella pancia", not turns.is_empty() and turns[0] == 0, str(turns))
	_check("duello vero: dopo un giro la tira fuori", freed)


# --- L'acqua nera ---

# Dove stanno in media le gocce in volo.
func _stream() -> Vector3:
	var at: Vector3 = Vector3.ZERO
	var count: int = 0
	var water: SeekerWater = _fighter().get("_seeker").water()
	for one: Object in water.get("_drops"):
		if one.get("left") > 0.0 and one.get("wait") <= 0.0:
			at += water.to_global(one.get("at"))
			count += 1
	return at / count if count > 0 else Vector3.INF


func _check_water() -> void:
	await _reach_with(_attack_of("cercatore_acqua"), 1, 0)
	# Di quanto è spostata la legge dalla strada della luce, anche se quella esce dalla bocca che si muove.
	var sparks: DuelSparks = _stage.sparks()
	for push: Vector3 in [Vector3.ZERO, Vector3(1.2, 0.0, 2.0)] as Array[Vector3]:
		var bolt: int = sparks.fly(Vector3(6.0, 3.0, -2.0), Vector3(-4.0, 0.5, 1.0), Color.WHITE, 0.1, 5.0, 1.5, true, true)
		sparks.pull(bolt, Vector3(4.0, 6.0, -1.0))
		sparks.bend(bolt, push, 0.8, 0.5)
		_fighter().shoot(0, func(along: float) -> Vector3: return sparks.point_of(bolt, along), Callable(), Color.WHITE)
		var read: Vector3 = _fighter().call("_pushed", 0)
		_check("spostata di %s: la strada lo dice" % push, read.distance_to(push) < 0.02, str(read))
		sparks.stop(bolt)
	var styles: Dictionary[int, bool] = {}
	for torn: bool in [false, true]:
		await _reach_with(_attack_of("cercatore_acqua"), 4, 1)
		for pick: int in range(1, _rows.size() + 1):
			await _reach_with(_attack_of("cercatore_acqua"), 4, 1)
			_wear(torn)
			await _settle(30)
			var seen: Seen = _watch()
			_press(StringName("pick_%d" % pick))
			var scenes: DuelHelpScenes = _stage.get("_help_scenes")
			var last: Vector3 = Vector3.INF
			var place: Vector3 = _stage.place_of(1)
			var goal: Vector3 = place
			var push: Vector3 = Vector3.ZERO
			for k: int in 900:
				await get_tree().process_frame
				if _model().is_striking():
					goal = scenes.blow_spot(1)
					push = push if not push.is_zero_approx() else _fighter().get("_seeker").water().push
				if seen.hits.size() == 1 and last == Vector3.INF:
					last = _stream()
				if seen.over[0]:
					break
			var data: DuelIntervention = scenes.get("_data")
			var called: String = "Acqua%s, voce %d" % [" (testa fuori)" if torn else "", pick]
			var deflects: bool = data != null and pick > 1 and data.style == DuelIntervention.Style.DEFLECTS
			if data != null and pick > 1:
				styles[data.style] = true
			_check("%s: tutti i getti arrivano a tempo" % called, seen.hits.size() == seen.lands.size() and not seen.hits.is_empty(), "%s %s" % [seen.hits, seen.lands])
			_check("%s: %s" % [called, "viene spostata di lato" if deflects else "va dritta"], deflects == (push.length() > 0.2), "%.2f" % push.length())
			if last.is_finite():
				_check("%s: le gocce vanno dove va il colpo" % called, Vector2(last.x - goal.x, last.z - goal.z).length() < 3.2, "%.1f" % Vector2(last.x - goal.x, last.z - goal.z).length())
			await _settle(40)
	print("   interventi provati: ", styles.keys())


# --- Da filmare ---

# Attacco (vuoto = quello speciale), mostri, su chi, cosa si sceglie, metà vita passata, su tutti.
const REEL: Array[Array] = [
	["cercatore_dentro", 3, 1, 1, false, ""], ["", 3, 0, 1, false, ""], ["cercatore_rovista", 4, 0, 1, true, "all"],
	["cercatore_dentro", 3, 0, 3, true, ""], ["", 3, 0, 1, true, ""], ["cercatore_acqua", 3, 1, 3, true, ""],
]


func _reel(k: int) -> void:
	var act: Array = REEL[k]
	RenderingServer.render_loop_enabled = false
	if act[0] == "":
		DuelGate.practice_boss = DuelGate.asked_boss()
		await _open(_squad(act[1]))
		await _force_special()
	else:
		await _reach_mode(act[0], act[1], act[2], act[5])
	_wear(act[4])
	await _settle(30)
	RenderingServer.render_loop_enabled = true
	var from: int = Engine.get_process_frames()
	await _settle(40)
	var seen: Seen = _watch()
	_press(StringName("pick_%d" % act[3]))
	await _play_out(seen)
	# Dopo lo speciale si guarda la testa che rientra.
	await _settle(130 if act[0] == "" and act[4] else 30)
	print("TAGLIO %d %d %d" % [k, from, Engine.get_process_frames()])
