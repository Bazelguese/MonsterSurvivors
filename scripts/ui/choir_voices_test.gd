extends "res://scripts/ui/duel_boss_attacks_test.gd"
## Prova di quello che il Coro manda addosso da lontano (ChoirVoices), dell'enigma e dello speciale in arrivo.
##   tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/test_choir_voices.tscn -- --boss=coro --quit-at-end
## Con --boss-torn comincia già col volto grande: vanno lanciate tutte e due. --only=echo|gaze|own|gust|stop|riddle.

const ECHO: int = ChoirVoices.Kind.ECHO
const NUMBERS: ChoirVoicesConfig = preload("res://data/config/choir_voices.tres")
## Quanto è larga e alta una faccia, volte la sua misura.
const FACE_SIZE: Vector2 = Vector2(0.78, 1.0)


func _ready() -> void:
	CONFIG.set(&"interventions", true)
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	_config = DuelStage.DEFAULT_CONFIG
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	var errors: ScriptErrors = ScriptErrors.new()
	OS.add_logger(errors)
	_check("si prova con --boss=coro", DuelGate.asked_boss() != null and DuelGate.asked_boss().display_name == "Il Coro")
	var groups: Dictionary[String, Callable] = {"echo": _check_echo, "gaze": _check_gazes, "own": _check_own, "gust": _check_gust, "stop": _check_halt, "riddle": _check_riddle}
	for title: String in groups:
		if only.is_empty() or only == title:
			await groups[title].call()
	OS.remove_logger(errors)
	_check("nessun errore in tutta la prova", errors.count == 0, errors.told())
	print("Le voci del Coro: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _fighter() -> ChoirFighter:
	return _model() as ChoirFighter


func _voices() -> ChoirVoices:
	return _fighter().voices()


func _torn() -> bool:
	return _fighter().worn_body() > 0


## Quello che si è visto in un attacco.
class Heard extends RefCounted:
	var most: Vector3i = Vector3i.ZERO
	## Quando arriva ogni colpo: quanto è lontana dal bersaglio la più vicina, e quante ce n'erano.
	var arrives: PackedFloat32Array = PackedFloat32Array()
	var counts: PackedInt32Array = PackedInt32Array()
	## Quanto si avvicinano due facce dello stesso colpo (1 = si toccano), e quanto una alla camera.
	var closest: float = INF
	var near_eye: float = INF
	var light: bool = false
	var over: Array[bool] = [false]
	var after: Vector3i = Vector3i.ZERO


func _listen(on: int) -> Heard:
	var heard: Heard = Heard.new()
	_duel.boss_attack_finished.connect(func() -> void: heard.over[0] = true, CONNECT_ONE_SHOT)
	_duel.hit_resolved.connect(func(_h: int, _r: int, _d: int) -> void:
		var least: float = INF
		var many: int = 0
		var target: Vector3 = _stage.figure_of(on).middle()
		for face: Vector4 in _voices().leaders():
			var off: float = Vector3(face.x, face.y, face.z).distance_to(target)
			least = minf(least, off)
			many += int(off < 3.0)
		heard.arrives.append(least)
		heard.counts.append(many))
	for k: int in 900:
		await get_tree().process_frame
		var now: Vector3i = _voices().shown()
		heard.most = Vector3i(maxi(heard.most.x, now.x), maxi(heard.most.y, now.y), maxi(heard.most.z, now.z))
		heard.light = heard.light or (_stage.sparks().get("_sparks") as Array).any(func(spark: DuelSparks.Spark) -> bool: return spark.on and spark.kind == DuelSparks.Kind.COMET and spark.node.visible)
		_measure(heard)
		if heard.over[0]:
			break
	for k: int in 45:
		await get_tree().process_frame
	heard.after = _voices().shown()
	return heard


# In volo, da quando si sono staccate: le facce di un colpo fra loro, viste per dritto.
func _measure(heard: Heard) -> void:
	var shots: Array = _voices().get("_shots")
	var eye: Vector3 = _stage.camera().global_position
	var faces: PackedVector4Array = _voices().leaders()
	for face: Vector4 in faces:
		heard.near_eye = minf(heard.near_eye, Vector3(face.x, face.y, face.z).distance_to(eye) / face.w)
	if shots.size() != 1 or (shots[0] as ChoirVoices.Shot).share < 0.8 or faces.size() < 2:
		return
	for a: int in faces.size():
		for b: int in a:
			var apart: float = Vector3(faces[a].x - faces[b].x, faces[a].y - faces[b].y, faces[a].z - faces[b].z).length()
			heard.closest = minf(heard.closest, apart / (faces[a].w * FACE_SIZE.x))


# --- Il Canone ---

func _check_echo() -> void:
	for count: int in [1, 2, 3, 4]:
		var on: int = count - 2
		await _reach_with(_attack_of("coro_canone"), count, on)
		await _settle(30)
		_press(&"pick_1")
		var heard: Heard = await _listen(on)
		var called: String = "Canone, %d mostri, su %d" % [count, on]
		var singers: PackedInt32Array = NUMBERS.singers_face if _torn() else NUMBERS.singers
		_check("%s: niente luce in volo" % called, not heard.light)
		_check("%s: a ogni voce cantano di più, e ci arrivano tutte" % called, heard.counts == singers, "%s, dovevano essere %s" % [heard.counts, singers])
		_check("%s: arrivano quando arriva il colpo" % called, Array(heard.arrives).all(func(off: float) -> bool: return off < 0.8), str(heard.arrives))
		_check("%s: in volo non si toccano" % called, heard.closest >= 1.0, "%.2f" % heard.closest)
		_check("%s: nessuna addosso a chi guarda" % called, heard.near_eye > 2.0, "%.2f" % heard.near_eye)
		_check("%s: poi non resta niente" % called, heard.after == Vector3i.ZERO, str(heard.after))


# --- Lo sguardo ---

func _check_gazes() -> void:
	for count: int in [1, 2, 3, 4]:
		var on: int = count - 1
		await _reach_with(_attack_of("coro_sguardo"), count, on)
		await _settle(30)
		var lit: PackedInt32Array = PackedInt32Array()
		var chips: Array[int] = [0]
		_duel.hit_resolved.connect(func(_h: int, _r: int, _d: int) -> void: chips[0] = -1, CONNECT_ONE_SHOT)
		var count_lit: Callable = func() -> void:
			lit.append(_voices().shown().y)
			if chips[0] != 0:
				chips[0] = maxi(chips[0], _body().rubble().flying())
		get_tree().process_frame.connect(count_lit)
		_press(&"pick_1")
		var heard: Heard = await _listen(on)
		get_tree().process_frame.disconnect(count_lit)
		var called: String = "Sguardo, %d mostri, su %d" % [count, on]
		var all: int = NUMBERS.gazes_face + 2 if _torn() else (_fighter().get("_choir") as ChoirModel).masks_shown()
		_check("%s: alla fine lo guardano tutte" % called, heard.most.y == all, "%d di %d" % [heard.most.y, all])
		var jump: int = 0
		for k: int in range(1, lit.size()):
			jump = maxi(jump, lit[k] - lit[k - 1])
		_check("%s: una alla volta" % called, jump <= 3, "%d insieme" % jump)
		_check("%s: niente luce in volo, né facce" % called, not heard.light and heard.most.x == 0)
		_check("%s: chi è guardato si crepa come pietra" % called, chips[0] >= NUMBERS.stone_chips, str(chips[0]))
		_check("%s: poi non resta niente" % called, heard.after == Vector3i.ZERO, str(heard.after))


# --- La tua voce ---

func _check_own() -> void:
	for count: int in [1, 3]:
		await _reach_with(_attack_of("coro_abbraccio"), count, 0)
		await _open(_squad(count))
		await _force_special()
		await _settle(30)
		_press(&"pick_1")
		var heard: Heard = await _listen(DuelStage.TAMER)
		var called: String = "La tua voce, %d mostri" % count
		_check("%s: è una sola, e arriva sul domatore" % called, heard.counts == PackedInt32Array([1]) and heard.arrives[0] < 1.5, "%s %s" % [heard.counts, heard.arrives])
		_check("%s: niente luce in volo" % called, not heard.light)
		_check("%s: non finisce addosso a chi guarda" % called, heard.near_eye > 1.2, "%.2f" % heard.near_eye)
		_check("%s: poi non resta niente" % called, heard.after == Vector3i.ZERO, str(heard.after))
	# Un turno prima: restano tutte a bocca aperta, finché non lo perde.
	await _open(_squad(3))
	var choir: ChoirModel = _fighter().get("_choir")
	_duel.special_warned.emit(DuelGate.asked_boss().special, true)
	await _settle(120)
	_check("mentre si carica sono tutte a bocca aperta", float(choir.get("_open")) >= NUMBERS.hush - 0.01, str(choir.get("_open")))
	_duel.special_warned.emit(DuelGate.asked_boss().special, false)
	await _settle(90)
	_check("se lo perde le chiudono", is_zero_approx(choir.get("_open")), str(choir.get("_open")))


# --- La Voltata ---

func _check_gust() -> void:
	for count: int in [1, 3]:
		await _reach_with(_attack_of("coro_voltata"), count, 0)
		await _settle(30)
		_press(&"pick_1")
		var heard: Heard = await _listen(0)
		var called: String = "Voltata, %d mostri" % count
		_check("%s: l'aria si vede" % called, heard.most.z > NUMBERS.slivers / 5, str(heard.most.z))
		_check("%s: niente luce in volo, facce o fili" % called, not heard.light and heard.most.x == 0 and heard.most.y == 0)
		_check("%s: poi non resta niente" % called, heard.after == Vector3i.ZERO, str(heard.after))


# --- Fermate ---

# Con ogni intervento di ogni mostro: quello che è in volo segue la sua strada, e alla fine non resta niente.
func _check_halt() -> void:
	for file: String in ["coro_canone", "coro_sguardo"]:
		for pick: int in [2, 3, 4, 5]:
			await _reach_with(_attack_of(file), 3, 1)
			await _settle(20)
			_press(StringName("pick_%d" % pick))
			var heard: Heard = await _listen(1)
			_check("%s, intervento %d: parte lo stesso, senza luce, e poi non resta niente" % [file, pick], heard.after == Vector3i.ZERO and heard.most.x + heard.most.y > 0 and not heard.light, "%s, poi %s" % [heard.most, heard.after])


# --- L'enigma ---

func _check_riddle() -> void:
	DuelGate.practice_boss = DuelGate.asked_boss()
	for count: int in [1, 2, 3, 4]:
		await _open(_squad(count))
		await _settle(40)
		var choir: ChoirModel = _fighter().get("_choir")
		var rule: DuelBossRule = _duel.get("_rule")
		_check("%d mostri: all'inizio c'è un enigma, e una faccia ne ha il colore" % count, rule.riddle != null and choir.is_marked() and choir.get("_mark") == rule.riddle.color)
		_check("%d mostri: è girata verso chi guarda" % count, choir.faces_shown(choir.marked_one()) > 0.9 if _torn() else true)
		# Si vede: nello schermo, e nessun pezzo della schermata le sta sopra.
		var on: Vector2 = _stage.camera().unproject_position(_fighter().marked_point())
		var over: PackedStringArray = PackedStringArray()
		var parts: Dictionary = _hud.part_rects()
		for name_of: String in parts:
			if (parts[name_of] as Rect2).has_point(on):
				over.append(name_of)
		_check("%d mostri: si vede nello schermo" % count, SCREEN.has_point(on) and over.is_empty(), "%s %s" % [on, over])
		var moved: Array[float] = [0.0]
		for k: int in 90:
			await get_tree().process_frame
			moved[0] = maxf(moved[0], choir.whisper)
		_check("%d mostri: muove le labbra" % count, moved[0] > 0.2, "%.2f" % moved[0])
		rule.move_done(rule.riddle)
		_check("%d mostri: risolto, torna come le altre" % count, not choir.is_marked())
	DuelGate.practice_boss = null
