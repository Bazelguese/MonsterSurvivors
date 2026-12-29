extends "res://scripts/ui/duel_boss_attacks_test.gd"
## Prova di "Al guinzaglio" (DuelLeash), l'attacco con cui il Padrone prende qualcuno per la sciarpa e lo tira a sé.
##   tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/test_duel_leash.tscn -- --quit-at-end
## --film=reel --reel: una ripresa intera, da filmare con --write-movie.
## --only=necks|turn|help|times|free|night|others; turn --part=k/n (ogni bersaglio, 1-4 mostri, in piedi e a quattro zampe), help --part=k/n (ogni
## intervento): a pezzi insieme.
## --film=<cartella> --count=N --on=N --pick=N --who=N --step=N --from=N --frames=N: i fotogrammi, da quando la prende (xvfb-run);
## --torn a quattro zampe, --plain senza schermata, --look=N un set del guardaroba, --stage=N lo stadio dei mostri,
## --lines=lemure,leone,... chi sono i mostri, --night al buio.

const PADRONE: String = "res://data/bosses/padrone.tres"
const LEASH: String = "guinzaglio"


func _number(title: String, otherwise: int) -> int:
	return int(_word(title, str(otherwise)))


func _word(title: String, otherwise: String = "") -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % title):
			return arg.get_slice("=", 1)
	return otherwise


func _ready() -> void:
	CONFIG.set(&"interventions", true)
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	_config = DuelStage.DEFAULT_CONFIG
	# --set=leash_fist_low:0.7,0.75,1.9 prova altri numeri.
	for one: String in _word("set").split("/", false):
		var parts: PackedFloat64Array = one.get_slice(":", 1).split_floats(",")
		_config.set(one.get_slice(":", 0), parts[0] if parts.size() == 1 else Vector3(parts[0], parts[1], parts[2]) if parts.size() == 3 else Vector2(parts[0], parts[1]))
	if not _word("look").is_empty():
		_look = TamerLook.new()
		_look.put_all(WARDROBE.sets[_number("look", 0)])
	if not _word("film").is_empty():
		await _film_leash(_word("film"))
		get_tree().quit()
		return
	var part: Vector2i = Vector2i(1, 1)
	if not _word("part").is_empty():
		part = Vector2i(_word("part").get_slice("/", 0).to_int(), _word("part").get_slice("/", 1).to_int())
	var errors: ScriptErrors = ScriptErrors.new()
	OS.add_logger(errors)
	var groups: Dictionary[String, Callable] = {"necks": _check_necks, "turn": _check_turns.bind(part), "help": _check_help.bind(part), "times": _check_yanks, "free": _check_free, "night": _check_dark, "others": _check_others}
	for title: String in groups:
		if _word("only").is_empty() or _word("only") == title:
			await groups[title].call()
	OS.remove_logger(errors)
	_check("nessun errore in tutta la prova", errors.count == 0, errors.told())
	print("Al guinzaglio: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _squad(count: int) -> DuelSetup:
	var setup: DuelSetup = super(count)
	var lines: PackedStringArray = _word("lines").split(",", false)
	for i: int in setup.fighters.size():
		var fighter: DuelFighter = setup.fighters[i].duplicate() as DuelFighter
		if i < lines.size():
			fighter.monster = load("res://data/monsters/%s.tres" % lines[i])
		fighter.stage = _number("stage", fighter.stage)
		setup.fighters[i] = fighter
	return setup


# Il boss sta per prendere on, dal primo istante (began[0] = ha cominciato, began[1] = ha finito).
func _reach_leash(count: int, on: int, torn: bool) -> Array[bool]:
	var boss: BossData = (load(PADRONE) as BossData).duplicate() as BossData
	boss.max_hp = 40000.0
	boss.rule = null
	boss.attacks = [_attack_of(LEASH)] as Array[BossAttackData]
	DuelGate.practice_boss = boss
	await _open(_squad(count))
	if torn:
		_model().wear_body(1)
	var began: Array[bool] = [false, false]
	_duel.boss_target_changed.connect(func(target: int) -> void:
		if target != on:
			_duel.set("_target", on)
			_duel.get("_help").call("begin_attack", on + 1)
			_stage.on_boss_target_changed(on)
			_hud.on_boss_target_changed(on), CONNECT_ONE_SHOT)
	_duel.boss_preparing.connect(func(_a: BossAttackData, _i: int) -> void: began[0] = true, CONNECT_ONE_SHOT)
	_duel.boss_attack_finished.connect(func() -> void: began[1] = true, CONNECT_ONE_SHOT)
	await _settle(20)
	_duel._end_player_turn()
	while not began[0]:
		await get_tree().process_frame
	return began


func _film_leash(folder: String) -> void:
	if folder != "reel":
		DirAccess.make_dir_recursive_absolute(folder)
	RenderingServer.render_loop_enabled = false
	var torn: bool = OS.get_cmdline_user_args().has("--torn")
	var began: Array[bool] = [true, false]
	if OS.get_cmdline_user_args().has("--night"):
		_dark_attack = _attack_of(LEASH)
		await _reach_dark(_number("count", 3), _number("on", -1) + 1, torn)
		_duel.boss_attack_finished.connect(func() -> void: began[1] = true, CONNECT_ONE_SHOT)
	else:
		began = await _reach_leash(_number("count", 3), _number("on", -1), torn)
	if OS.get_cmdline_user_args().has("--plain"):
		(_scene.get_node(^"Ui") as CanvasLayer).visible = false
	var after: int = 0
	var chosen: int = 0
	# Da filmare con --write-movie: si disegna sempre, niente foto, e TAGLIO dice i fotogrammi buoni.
	var reel: bool = OS.get_cmdline_user_args().has("--reel")
	RenderingServer.render_loop_enabled = reel
	var from: int = Engine.get_process_frames()
	for k: int in _number("frames", 520 if not reel else 1200):
		await get_tree().process_frame
		if not reel and k % _number("step", 12) == 0 and k >= _number("from", 0):
			await _photo("%s/%04d.png" % [folder, k])
		if _hud.state.helping:
			chosen += 1
			if chosen % 25 == 0 and chosen <= 25 * _number("who", 0):
				_press(&"move_right")
			if chosen == 60 + 25 * _number("who", 0):
				_press(StringName("pick_%d" % _number("pick", 1)))
			if _number("cover", 0) > 0 and chosen == 100 + 25 * _number("who", 0):
				_press(StringName("pick_%d" % _number("cover", 1)))
		if began[1]:
			after += 1
			if after > (75 if not reel else 60):
				break
	if reel:
		print("TAGLIO 0 %d %d" % [from, Engine.get_process_frames()])


# --- I controlli ---

func _leash() -> DuelLeash:
	return _stage.leash()


func _his_neck(who: int) -> Vector3:
	return _leash()._neck_point() if _leash().who() == who else Vector3.INF


func _until(what: Callable, longest: int = 900) -> int:
	for k: int in longest:
		if what.call():
			return k
		await get_tree().process_frame
	return longest


# Un punto sullo schermo, da 0 a 1920 e da 0 a 1080, e quali pezzi della schermata ci stanno sopra.
func _over(at: Vector3, titles: Array[String]) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var on: Vector2 = _stage.camera().unproject_position(at)
	if _stage.camera().is_position_behind(at) or not SCREEN.has_point(on):
		return PackedStringArray(["fuori %s" % on])
	var parts: Dictionary = _hud.part_rects()
	for title: String in titles:
		if (parts.get(title, Rect2()) as Rect2).has_point(on):
			out.append(title)
	return out


func _check_necks() -> void:
	var missing: PackedStringArray = PackedStringArray()
	var many: int = 0
	for file: String in RosterLines.files():
		var data: MonsterData = load("res://data/monsters/%s.tres" % file) as MonsterData
		for stage: int in 3:
			many += 1
			if not DuelStage.NECKS.has_neck(data.sprite_at(stage)):
				missing.append("%s %d" % [file, stage + 1])
	_check("ogni disegno del roster ha il suo cappio (%d)" % many, missing.is_empty() and many >= 48, ", ".join(missing))
	for scarf: Texture2D in _wardrobe_scarves():
		var tones: PackedColorArray = LeashCloth.tones_of(scarf, _wardrobe_scarves()[0 if scarf != _wardrobe_scarves()[0] else 1])
		_check("%s: due toni, uno più chiaro" % scarf.resource_path.get_file(), tones[1].get_luminance() > tones[0].get_luminance() + 0.03, str(tones))


func _wardrobe_scarves() -> Array[Texture2D]:
	return WARDROBE.scarves


func _check_turns(part: Vector2i) -> void:
	var n: int = 0
	for torn: bool in [false, true]:
		for count: int in [1, 2, 3, 4]:
			for on: int in range(-1, count):
				n += 1
				if n % part.y == part.x - 1:
					await _turn_one(count, on, torn)


func _turn_one(count: int, on: int, torn: bool) -> void:
	var called: String = "%d mostri, su %d%s" % [count, on, ", a quattro zampe" if torn else ""]
	var began: Array[bool] = await _reach_leash(count, on, torn)
	var started: float = _clock
	for i: int in count:
		_duel._life[i] = 9000.0
	var him: DuelFigure = _stage.figure_of(on)
	var own: Vector3 = him.home
	await _until(func() -> bool: return _leash().cloth() != null and _leash().cloth().visible)
	await _settle(3)
	_check("%s: gli è addosso e la prende" % called, _leash().is_on() and _leash().who() == on and _stage.boss_figure().leash_point().distance_to(_his_neck(on)) < 1.9, "%.2f" % _stage.boss_figure().leash_point().distance_to(_his_neck(on)))
	_check("%s: si vede solo lui" % called, range(-1, count).all(func(i: int) -> bool: return _stage.is_seen(i) == (i == on)))
	_check("%s: gli occhi si vedono mentre la prende" % called, Array(_model().eyes()).any(func(eye: Vector3) -> bool: return _over(eye, ["boss", "banner"]).is_empty()), str(Array(_model().eyes()).map(func(eye: Vector3) -> PackedStringArray: return _over(eye, ["boss", "banner"]))))
	await _until(func() -> bool: return _hud.state.helping)
	await _settle(45)
	_check("%s: è lontano, con la stoffa tesa" % called, _boss().home.distance_to(own) > 4.0 and _model().current_movement() == BossModel.LEASH_READY, _model().current_movement())
	_check("%s: chi è preso si vede" % called, _over(him.middle(), ["fan", "prey", "name", "squad", "banner", "call"]).is_empty(), str(_over(him.middle(), ["fan", "prey", "name", "squad", "banner", "call"])))
	_check("%s: e la stoffa anche" % called, _over(_his_neck(on).lerp(_stage.boss_figure().leash_point(), 0.6), ["fan", "prey", "name", "squad", "banner"]).is_empty(), str(_over(_his_neck(on).lerp(_stage.boss_figure().leash_point(), 0.6), ["fan", "prey", "name", "squad", "banner"])))
	var boss_at: Vector3 = _stage.boss_place()
	var free: float = INF
	for i: int in range(-1, count):
		if i != on:
			var at: Vector3 = _stage.own_place(i)
			free = minf(free, Geometry3D.get_closest_point_to_segment(at, own, boss_at).distance_to(at))
	_check("%s: la stoffa non passa addosso a nessuno" % called, free > 1.2, "%.2f" % free)
	var hits: Array[int] = [0]
	_duel.hit_resolved.connect(func(_h: int, _r: int, _d: int) -> void: hits[0] += 1)
	var pulled: PackedFloat32Array = PackedFloat32Array()
	_press(&"pick_1")
	var moved: float = 0.0
	var hidden: PackedStringArray = PackedStringArray()
	var lost: PackedStringArray = PackedStringArray()
	var last: int = 0
	var nearest: float = INF
	var feet: Dictionary[String, Vector3] = {}
	for k: int in 900:
		await get_tree().process_frame
		moved = maxf(moved, _stage.boss_place().distance_to(boss_at))
		if hits[0] > last:
			last = hits[0]
			await _settle(24)
			pulled.append(_leash().dragged())
		if began[1] and pulled.size() == hits[0]:
			break
		nearest = minf(nearest, (him.home + him.rush).distance_to(_boss().home + _boss().rush))
		if _hud.state.away:
			var off: PackedStringArray = PackedStringArray()
			for eye: Vector3 in _model().eyes():
				off.append_array(_over(eye, []))
			if off.size() > 1 and hidden.size() < 3:
				hidden.append("%d %s" % [k, off])
			if not _over(him.middle(), []).is_empty() and lost.size() < 3:
				lost.append("%d %s" % [k, _over(him.middle(), [])])
	_check("%s: tre strattoni, e ogni volta è più vicino" % called, pulled.size() == 3 and pulled[0] > 0.8 and pulled[1] > pulled[0] + 0.8 and pulled[2] > pulled[1] + 0.8, str(pulled))
	_check("%s: lui resta piantato" % called, moved < 0.01, str(moved))
	_check("%s: non gli finisce fra le zampe" % called, nearest > 3.4, "%.2f" % nearest)
	_check("%s: i suoi occhi restano nello schermo" % called, hidden.is_empty(), str(hidden))
	_check("%s: e chi è preso anche" % called, lost.is_empty(), str(lost))
	var took: float = _clock - started
	await _until(func() -> bool: return not _leash().is_on())
	await _settle(4)
	await _is_over(called, own, on, count)
	if count == 2:
		print("  %s: %.1f secondi in tutto" % [called, took])


func _is_over(called: String, own: Vector3, on: int, count: int) -> void:
	var him: DuelFigure = _stage.figure_of(on)
	_check("%s: poi è al suo posto" % called, not _leash().is_on() and him.home.distance_to(own) < 0.01 and him.rush.length() < 0.01, "%s %s" % [him.home, him.rush])
	_check("%s: e il boss al suo" % called, _boss().rush.length() < 0.01, str(_boss().rush))
	_check("%s: la stoffa non c'è più, e si rivedono tutti" % called, not _leash().cloth().visible and range(-1, count).all(func(i: int) -> bool: return _stage.is_seen(i)))
	if on == DuelStage.TAMER:
		_check("%s: il domatore è libero" % called, (him as DuelTamer)._pulled == &"" and not (him as DuelTamer)._bowed)


# Ogni intervento di ogni mostro: finisce, arrivano tre colpi, tutti tornano a posto.
func _check_help(part: Vector2i) -> void:
	var n: int = 0
	for count: int in [2, 3, 4]:
		for who: int in count:
			for pick: int in range(2, 6):
				n += 1
				if n % part.y == part.x - 1:
					# Con tre mostri il bersaglio è sempre il domatore, nelle due forme.
					await _help_one(count, who, pick, (who + pick) % (count + 1) - 1 if count != 3 else -1, pick % 2 == 0 if count != 3 else (who + pick) % 2 == 1)


func _help_one(count: int, who: int, pick: int, on: int, torn: bool) -> void:
	await _reach_leash(count, on, torn)
	for i: int in count:
		_duel._life[i] = 9000.0
	var own: Vector3 = _stage.own_place(on)
	await _until(func() -> bool: return _hud.state.helping)
	await _settle(20)
	for k: int in 6:
		if _hud.state.fighter == who:
			break
		_press(&"move_right")
		await _settle(16)
	if _hud.state.fighter != who or pick > _hud.state.help_rows.size():
		return
	_press(StringName("pick_%d" % pick))
	await _settle(3)
	var scenes: DuelHelpScenes = _stage._help_scenes
	var called: String = "%d mostri, su %d, aiuta %d, voce %d (%s, %s)" % [count, on, who, pick, scenes._move.display_name if scenes._move != null else "nessuna", DuelIntervention.Style.keys()[scenes._data.style] if scenes._data != null else ""]
	var hits: Array[int] = [0]
	_duel.hit_resolved.connect(func(_h: int, _r: int, _d: int) -> void: hits[0] += 1)
	var held: bool = false
	var most: float = 0.0
	var seconds: float = 0.0
	var lost: PackedStringArray = PackedStringArray()
	var hidden: PackedStringArray = PackedStringArray()
	var fast: float = 0.0
	var turned: float = 0.0
	var watched: Array[bool] = [true, false]
	_duel.boss_attack_finished.connect(func() -> void: watched[0] = false, CONNECT_ONE_SHOT)
	# Lo stacco della conferma non conta.
	await _settle(6)
	var camera: Camera3D = _stage.camera()
	var before: Transform3D = camera.global_transform
	while _leash().is_on() and seconds < 15.0:
		await get_tree().process_frame
		seconds += 1.0 / 60.0
		if watched[0]:
			fast = maxf(fast, before.origin.distance_to(camera.global_position) * 60.0)
			turned = maxf(turned, rad_to_deg(before.basis.z.angle_to(camera.global_basis.z)) * 60.0)
			var at: Vector2 = camera.unproject_position(_stage.figure_of(on).middle())
			if not SCREEN.grow(-90.0).has_point(at) and lost.size() < 3:
				lost.append("%.2f %s" % [seconds, at.round()])
			if Array(_model().eyes()).all(func(eye: Vector3) -> bool: return not _over(eye, []).is_empty()) and hidden.size() < 3:
				hidden.append("%.2f" % seconds)
		before = camera.global_transform
		held = held or _leash()._holder() != null
		most = maxf(most, _leash().dragged())
	_check("%s: si chiude" % called, seconds < 10.0 and hits[0] >= 1, "%.1f secondi, %d colpi" % [seconds, hits[0]])
	_check("%s: chi è preso resta nello schermo" % called, lost.is_empty(), str(lost))
	_check("%s: e gli occhi del boss" % called, hidden.is_empty(), str(hidden))
	_check("%s: la camera non corre" % called, fast < 30.0 and turned < 150.0, "%.1f unità, %.0f gradi al secondo" % [fast, turned])
	if held and scenes._data != null and scenes._data.takes():
		_check("%s: chi la tiene non lo lascia andare" % called, most < 0.01, "%.2f" % most)
	await _settle(40)
	await _is_over(called, own, on, count)
	_check("%s: ognuno al suo posto" % called, range(count).all(func(i: int) -> bool: return _stage.figure_of(i).home.distance_to(_stage.own_place(i)) < 0.01))


func _check_free() -> void:
	for on: int in [-1, 1]:
		# Vinto mentre lo tiene.
		await _reach_leash(3, on, false)
		var own: Vector3 = _stage.own_place(on)
		await _until(func() -> bool: return _hud.state.helping)
		_duel._end(true)
		await _settle(30)
		await _is_over("vinto, su %d" % on, own, on, 3)
		await _settle(180)
		_check("vinto, su %d: muore" % on, _model().is_dying(), _model().current_movement())
		# A terra mentre lo tiene.
		await _reach_leash(3, on, true)
		await _until(func() -> bool: return _hud.state.helping)
		_press(&"pick_1")
		await _settle(80)
		_duel._add_stagger(99.0)
		await _until(func() -> bool: return not _leash().is_on())
		await _settle(30)
		await _is_over("a terra, su %d" % on, own, on, 3)
		_check("a terra, su %d: è caduto" % on, _model().is_down(), _model().current_movement())
	# Il mostro preso va a terra al secondo strattone.
	await _reach_leash(3, 1, false)
	var place: Vector3 = _stage.own_place(1)
	await _until(func() -> bool: return _hud.state.helping)
	_duel._life[1] = 1.0
	_press(&"pick_1")
	await _until(func() -> bool: return not _leash().is_on())
	await _settle(4)
	await _is_over("KO", place, 1, 3)
	_check("KO: è steso", _stage.figure_of(1).fallen > 0.9, str(_stage.figure_of(1).fallen))
	# Il domatore perde, o si salva per un soffio.
	for stands: bool in [true, false]:
		await _reach_leash(2, -1, false)
		place = _stage.own_place(-1)
		_duel._stand_used = not stands
		await _until(func() -> bool: return _hud.state.helping)
		_duel._tamer_hp = 3
		_press(&"pick_1")
		await _until(func() -> bool: return not _leash().is_on())
		await _settle(200 if not stands else 4)
		await _is_over("ultima salvezza" if stands else "perso", place, -1, 2)
		if not stands:
			_check("perso: è caduto", (_stage.figure_of(-1) as DuelTamer).model().current_movement() == TamerModel.DOWN, (_stage.figure_of(-1) as DuelTamer).model().current_movement())


# Al buio la stoffa non si vede finché non si è scelto: direbbe chi ha preso.
func _check_dark() -> void:
	_dark_attack = _attack_of(LEASH)
	for act: Array in [[1, 0, false], [2, 1, true], [3, 3, false], [4, 0, true], [4, 2, false]]:
		var called: String = "buio, %d mostri, su %d" % [act[0], (act[1] as int) - 1]
		await _reach_dark(act[0], act[1], act[2])
		await _until(func() -> bool: return _hud.state.helping)
		await _settle(40)
		_check("%s: mentre si sceglie non si vede la stoffa, né dove lui sta" % called, not _leash().is_on() and (_leash().cloth() == null or not _leash().cloth().visible) and _boss().rush.length() < 0.01)
		_press(&"pick_1")
		var seen: Array[bool] = [false]
		_duel.boss_attack_finished.connect(func() -> void: seen[0] = true, CONNECT_ONE_SHOT)
		await _until(func() -> bool: return _leash().is_on(), 60)
		_check("%s: tornata la luce lo tiene" % called, _leash().is_on() and _leash().who() == (act[1] as int) - 1 and _leash().cloth().visible)
		await _until(func() -> bool: return seen[0])
		await _settle(20)
		_check("%s: lo ha tirato" % called, _leash().dragged() > 2.4, "%.2f" % _leash().dragged())
		var on: int = (act[1] as int) - 1
		await _until(func() -> bool: return not _leash().is_on())
		await _settle(4)
		await _is_over(called, _stage.own_place(on), on, act[0])


# Uno strattone per colpo, nell'istante del colpo, e ogni volta un gesto diverso.
func _check_yanks() -> void:
	for torn: bool in [false, true]:
		for on: int in [-1, 0]:
			var called: String = "tempi, su %d%s" % [on, ", a quattro zampe" if torn else ""]
			await _reach_leash(2, on, torn)
			await _until(func() -> bool: return _hud.state.helping)
			await _settle(30)
			var seen: Seen = _watch()
			_press(&"pick_1")
			await _play_out(seen)
			_check("%s: tre colpi, tre strattoni" % called, seen.hits.size() == 3 and seen.lands.size() == 3, "%s %s" % [seen.hits, seen.lands])
			if seen.hits.size() == 3 and seen.lands.size() == 3:
				_check("%s: arrivano insieme" % called, range(3).all(func(k: int) -> bool: return absf(seen.hits[k] - seen.lands[k]) <= LATE), "%s %s" % [seen.hits, seen.lands])
			_check("%s: i tre gesti in fila" % called, seen.moves.size() == 3 and seen.moves[0] != seen.moves[1] and seen.moves[1] != seen.moves[2], str(seen.moves))
			_check("%s: gli occhi si vedono" % called, seen.covered.is_empty(), str(seen.covered))


# Chi non lo sa fare si chiude come una mascella.
func _check_others() -> void:
	var boss: BossData = (load("res://data/bosses/rampasso.tres") as BossData).duplicate() as BossData
	boss.attacks = [_attack_of(LEASH)] as Array[BossAttackData]
	boss.body = boss.body.duplicate() as BossBodyData
	boss.body.attacks = [] as Array[BossAttackData]
	DuelGate.practice_boss = boss
	await _reach(3, 0)
	_check("un altro corpo: non prende nessuno", not _leash().is_on())
	var seen: Seen = _watch()
	_press(&"pick_1")
	await _play_out(seen)
	_check("un altro corpo: tre morsi", seen.moves.size() == 3 and seen.moves.all(func(id: StringName) -> bool: return String(id).begins_with(BossModel.SNAP)), str(seen.moves))
	DuelGate.practice_boss = null
