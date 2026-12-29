extends "res://scripts/ui/duel_boss_attacks_test.gd"
## Prova dell'attacco speciale con cui il Padrone si porta via il domatore (DuelCaptive).
##   tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/test_duel_captive.tscn -- --quit-at-end
## --only=turn|free|round|others, e --only=help --part=k/n (ogni intervento di otto mostri, da lanciare a pezzi insieme).
## --film=<cartella> --count=N --pick=N --step=N --from=N --frames=N: i fotogrammi di un attacco intero, dall'avviso (xvfb-run);
## --plain senza schermata, --who=N chi interviene, --look=N un set del guardaroba.
## --fruits: con quello che gli attacchi base coi frutti lasciano sul campo.
## --film= --tour: un giro con una mossa vera, da filmare con --write-movie.

const PADRONE: String = "res://data/bosses/padrone.tres"


func _ready() -> void:
	CONFIG.set(&"interventions", true)
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	_config = DuelStage.DEFAULT_CONFIG
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--look="):
			_look = TamerLook.new()
			_look.put_all(WARDROBE.sets[arg.trim_prefix("--look=").to_int()])
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--film="):
			await _film_captive(arg.trim_prefix("--film="))
			get_tree().quit()
			return
	var only: String = ""
	var part: Vector2i = Vector2i(1, 1)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
		if arg.begins_with("--part="):
			part = Vector2i(arg.trim_prefix("--part=").get_slice("/", 0).to_int(), arg.get_slice("/", 1).to_int())
	var errors: ScriptErrors = ScriptErrors.new()
	OS.add_logger(errors)
	var groups: Dictionary[String, Callable] = {"turn": _check_all_counts, "free": _check_free, "round": _check_round, "others": _check_others, "help": _check_help.bind(part)}
	for title: String in groups:
		if only.is_empty() or only == title:
			await groups[title].call()
	OS.remove_logger(errors)
	_check("nessun errore in tutta la prova", errors.count == 0, errors.told())
	print("A cuccia: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _number(title: String, otherwise: int) -> int:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % title):
			return arg.get_slice("=", 1).to_int()
	return otherwise


# Il duello col Padrone già a quattro zampe, all'inizio di un giro in cui si carica.
func _reach_warning(count: int) -> void:
	var boss: BossData = (load(PADRONE) as BossData).duplicate() as BossData
	boss.max_hp = 40000.0
	DuelGate.practice_boss = boss
	await _open(_squad(count))
	_stage.boss_figure().model().wear_body(1)
	for i: int in count:
		_duel._life[i] = 9000.0
	await _settle(10)
	# Il boss dorme il suo primo turno: al giro dopo si carica.
	_duel._special_round = 2
	_duel._sleepy = true
	_duel._end_player_turn()
	var warned: Array[bool] = [false]
	_duel.special_warned.connect(func(_a: BossAttackData, _on: bool) -> void: warned[0] = true, CONNECT_ONE_SHOT)
	while not warned[0]:
		await get_tree().process_frame


# Sul campo restano le cose dei frutti: davanti al domatore, attorno ai mostri, addosso e davanti al boss.
func _leave_fruits() -> void:
	for title: String in ["avvocado", "orbitangerino", "fantasmango", "uvalanga", "fichiodi", "susinferno", "semelone"]:
		var fruit: FruitData = load("res://data/fruits/%s.tres" % title)
		_duel._fruits._leave(0, fruit, 0.2)
	_duel._fruits.tell()


func _film_captive(folder: String) -> void:
	if not folder.is_empty():
		DirAccess.make_dir_recursive_absolute(folder)
		RenderingServer.render_loop_enabled = false
	var step: int = _number("step", 15)
	var from: int = _number("from", 0)
	var last: int = _number("frames", 1200)
	var pick: int = _number("pick", 1)
	var over: Array[int] = [0]
	await _reach_warning(_number("count", 3))
	if OS.get_cmdline_user_args().has("--fruits"):
		_leave_fruits()
	if OS.get_cmdline_user_args().has("--plain"):
		(_scene.get_node(^"Ui") as CanvasLayer).visible = false
	_duel.boss_attack_finished.connect(func() -> void: over[0] = 1)
	var acted: bool = false
	var chosen: int = 0
	for k: int in last:
		await get_tree().process_frame
		if not folder.is_empty() and k >= from and k % step == 0:
			await _photo("%s/%04d.png" % [folder, k])
		if _hud.state.picks_who() and not acted and _stage.busy_left() <= 0.0:
			acted = true
			for w: int in 50:
				await get_tree().process_frame
				if not folder.is_empty() and k >= from and w == 48:
					await _photo("%s/%04d_giro%02d.png" % [folder, k, w])
			if OS.get_cmdline_user_args().has("--tour"):
				# Prima una mossa vera, mentre lui è sotto la zampa.
				await _settle(40)
				_press(&"pick_2")
				_press(&"ui_accept")
				await _settle(80)
				_press(&"pick_1")
				await _settle(10)
				_press(&"ui_accept")
				await _settle(40)
				await _until_picking()
				await _settle(60)
			_duel._end_player_turn()
		if _hud.state.helping and over[0] == 0:
			chosen += 1
			if chosen % 25 == 0 and chosen <= 25 * _number("who", 0):
				_press(&"move_right")
			if chosen == 80:
				_press(StringName("pick_%d" % pick))
		if over[0] > 0:
			over[0] += 1
		if over[0] > 90:
			break



# --- I controlli ---

func _captive() -> DuelCaptive:
	return _stage.captive()


func _him() -> DuelTamer:
	return _stage.figure_of(DuelStage.TAMER) as DuelTamer


# Fino a quando la scena ha finito; dice quanto ci ha messo.
func _until_free(longest: float = 12.0) -> float:
	var frames: int = 0
	while _stage.busy_left() > 0.0 and frames < longest * 60.0:
		await get_tree().process_frame
		frames += 1
	return frames / 60.0


func _until_picking() -> void:
	for k: int in 900:
		if _hud.state.picks_who() and _stage.busy_left() <= 0.0:
			return
		await get_tree().process_frame
	_check("si torna a scegliere", false)


# Gli occhi del boss: quanti sono nello schermo, sotto la sua barra.
func _eyes_seen() -> int:
	var seen: int = 0
	var plate: Rect2 = _hud.part_rects().get("boss", Rect2())
	for eye: Vector3 in _model().eyes():
		var at: Vector2 = _stage.camera().unproject_position(eye)
		if Rect2(Vector2.ZERO, Vector2(1920.0, 1080.0)).has_point(at) and not plate.has_point(at) and not _stage.camera().is_position_behind(eye):
			seen += 1
	return seen


func _crown() -> Vector3:
	var bones: Skeleton3D = _him().model().skeleton()
	return bones.global_transform * bones.get_bone_global_pose(bones.find_bone("head")).origin


# Il palmo sopra la sua testa: di quanto manca, e quanto sta più in alto della cima.
func _palm_gap() -> Vector2:
	var palm: Vector3 = _model().joint("handR")
	var crown: Vector3 = _crown()
	return Vector2(Vector2(palm.x - crown.x, palm.z - crown.z).length(), palm.y - crown.y)


func _check_all_counts() -> void:
	for count: int in [1, 2, 3, 4]:
		await _turn_one(count)


func _turn_one(count: int) -> void:
	var called: String = "%d mostri" % count
	await _reach_warning(count)
	var own: Vector3 = _him().home
	await _settle(45)
	_check("%s: arriva guardando lui" % called, _boss()._watched == _him(), str(_boss()._watched))
	_check("%s: mentre arriva le cose dei frutti non si vedono" % called, not _stage.fruit_view().visible)
	var first: float = await _until_free()
	_check("%s: se lo porta via" % called, _captive().is_on() and _him().home.distance_to(_captive().place()) < 0.01)
	_check("%s: lontano dal suo posto" % called, _him().home.distance_to(own) > 3.0, str(_him().home.distance_to(own)))
	_check("%s: sotto la zampa" % called, _model().current_movement() == BossModel.UNDER, _model().current_movement())
	var gap: Vector2 = _palm_gap()
	_check("%s: la zampa è sulla testa" % called, gap.x < 0.6 and gap.y > -0.3 and gap.y < 0.75, str(gap))
	await _until_picking()
	await _settle(50)
	_reads("%s: la schermata dice che lo tiene" % called, "TIENE IL DOMATORE", "chips")
	_check("%s: nel giro sì" % called, _stage.fruit_view().visible)
	_check("%s: si vedono tutti" % called, range(-1, count).all(func(i: int) -> bool: return _stage.is_seen(i)))
	_check("%s: gli occhi del boss si vedono" % called, _eyes_seen() >= 1, str(_eyes_seen()))
	_duel._end_player_turn()
	for k: int in 900:
		await get_tree().process_frame
		if _hud.state.helping:
			break
	await _settle(40)
	_check("%s: dalla gola c'è solo lui" % called, _captive().is_on() and _stage.is_seen(DuelStage.TAMER) and range(count).all(func(i: int) -> bool: return not _stage.is_seen(i) or i == _hud.state.fighter), str(range(count).filter(func(i: int) -> bool: return _stage.is_seen(i))))
	_check("%s: e niente dei frutti" % called, not _stage.fruit_view().visible)
	var middle: Vector2 = _stage.camera().unproject_position(_him().feet + Vector3.UP * 1.0)
	var parts: Dictionary = _hud.part_rects()
	var covered: PackedStringArray = []
	for title: String in ["fan", "prey", "name", "squad", "banner", "call"]:
		if (parts.get(title, Rect2()) as Rect2).has_point(middle):
			covered.append(title)
	_check("%s: lui sta fra i denti, e niente lo copre" % called, middle.x > 600.0 and middle.x < 1200.0 and middle.y > 400.0 and middle.y < 1000.0 and covered.is_empty(), "%s %s" % [middle, covered])
	var life: int = roundi(_duel._tamer_hp)
	_press(&"pick_1")
	var struck: Array[int] = []
	var on_hit: Callable = func(_a: Variant = null, _b: Variant = null, _c: Variant = null, _d: Variant = null, _e: Variant = null) -> void: struck.append(1)
	_duel.hit_resolved.connect(on_hit)
	var bowed: bool = true
	for k: int in 900:
		await get_tree().process_frame
		if not struck.is_empty() and _captive().is_on() and not _him()._bowed:
			bowed = false
		if not _captive().is_on():
			break
	_check("%s: il morso arriva" % called, struck.size() == 1 and roundi(_duel._tamer_hp) < life, "%d, da %d a %d" % [struck.size(), life, roundi(_duel._tamer_hp)])
	_check("%s: resta piegato fino al nero" % called, bowed)
	_check("%s: poi è al suo posto" % called, not _captive().is_on() and _him().home.distance_to(own) < 0.01 and not _him()._bowed)
	await _settle(4)
	_check("%s: e il boss al suo" % called, _boss().rush.length() < 0.01, str(_boss().rush))
	_check("%s: si rivedono tutti, e le cose dei frutti" % called, _stage.fruit_view().visible and range(-1, count).all(func(i: int) -> bool: return _stage.is_seen(i)))
	# La seconda volta non lo si vede più arrivare.
	if count == 2:
		await _until_free()
		_stage.on_special_warned(_duel.boss.special, true)
		var second: float = await _until_free()
		_check("la seconda volta è più corta", second < first - 1.0, "%.1f contro %.1f" % [second, first])
		_stage.on_special_warned(_duel.boss.special, false)
		await _settle(3)
		_check("e se si spegne l'avviso è libero", not _captive().is_on())


func _is_home(called: String, own: Vector3) -> void:
	await _settle(4)
	_check("%s: il domatore è al suo posto, in piedi" % called, not _captive().is_on() and _him().home.distance_to(own) < 0.01 and not _him().under_paw and not _him()._bowed, str(_him().home))
	_check("%s: le cose dei frutti si rivedono" % called, _stage.fruit_view().visible)
	_check("%s: il boss anche" % called, _boss().rush.length() < 0.01, str(_boss().rush))


func _check_free() -> void:
	# A terra durante il giro: perde l'attacco e lui è libero.
	await _reach_warning(3)
	var own: Vector3 = _him().home
	await _until_free()
	await _until_picking()
	_duel._add_stagger(99.0)
	await _is_home("a terra", own)
	await _settle(80)
	_check("a terra: è caduto davvero", _model().is_down(), _model().current_movement())
	# A terra mentre sta ancora arrivando.
	await _reach_warning(2)
	own = _him().home
	await _settle(40)
	_duel._add_stagger(99.0)
	await _is_home("a terra mentre arriva", own)
	# Vinto mentre lo tiene.
	await _reach_warning(3)
	own = _him().home
	await _until_free()
	await _until_picking()
	_duel._end(true)
	await _is_home("vinto", own)
	await _settle(200)
	_check("vinto: muore", _model().is_dying(), _model().current_movement())
	# Il morso lo finirebbe: l'ultima salvezza, e poi perso.
	for stands: bool in [true, false]:
		await _reach_warning(2)
		own = _him().home
		await _until_free()
		await _until_picking()
		_duel._tamer_hp = 5.0
		if not stands:
			_duel._stand_used = true
		_duel._end_player_turn()
		for k: int in 900:
			await get_tree().process_frame
			if _hud.state.helping:
				break
		await _settle(30)
		_press(&"pick_1")
		await _settle(400)
		if stands:
			_check("ultima salvezza: resta in piedi", _duel._tamer_hp > 0.0 and not _him()._bowed, str(_duel._tamer_hp))
			await _is_home("ultima salvezza", own)
		else:
			_check("perso: è caduto", _him().model().current_movement() == TamerModel.DOWN, _him().model().current_movement())


# Un giro intero mentre lo tiene: ogni mostro fa una mossa, poi il domatore dà un ordine.
func _check_round() -> void:
	for count: int in [1, 2, 3, 4]:
		await _reach_warning(count)
		await _until_free()
		var at: Vector3 = _captive().place()
		var kept: bool = true
		var near: float = INF
		for turn: int in mini(count, 2) + 1:
			await _until_picking()
			await _settle(20)
			_press(StringName("pick_%d" % (count + 1 if turn == mini(count, 2) else turn + 1)))
			_press(&"ui_accept")
			await _settle(30)
			_press(&"pick_1")
			await _settle(10)
			_press(&"ui_accept")
			for k: int in 420:
				await get_tree().process_frame
				if _captive().is_on():
					kept = kept and _stage.is_seen(DuelStage.TAMER) and _him().home.distance_to(at) < 0.01
					near = minf(near, _stage.camera().global_position.distance_to(_him().feet + Vector3.UP * 0.9))
				if k > 60 and _stage.busy_left() <= 0.0 and _hud.state.picks_who():
					break
			if not _captive().is_on() or _hud.state.side == DuelSystem.Side.BOSS:
				break
		_check("%d mostri, un giro: lui resta lì e si vede sempre" % count, kept)
		_check("%d mostri, un giro: la camera non gli passa addosso" % count, near > 1.2, "%.2f" % near)


# Ogni intervento di ogni mostro: finisce, il morso arriva, tutti tornano a posto.
func _check_help(part: Vector2i) -> void:
	var n: int = 0
	for count: int in [2, 4]:
		for who: int in count:
			for pick: int in range(2, 6):
				n += 1
				if n % part.y == part.x - 1:
					await _help_one(count, who, pick)


func _help_one(count: int, who: int, pick: int) -> void:
	await _reach_warning(count)
	var own: Vector3 = _him().home
	await _until_free()
	await _until_picking()
	_duel._end_player_turn()
	for k: int in 900:
		await get_tree().process_frame
		if _hud.state.helping:
			break
	await _settle(20)
	for k: int in who:
		_press(&"move_right")
		await _settle(16)
	var rows: Array = _hud.state.help_rows
	if pick > rows.size():
		return
	_press(StringName("pick_%d" % pick))
	await _settle(3)
	var scenes: DuelHelpScenes = _stage._help_scenes
	var called: String = "%d mostri, %d, voce %d (%s, %s)" % [count, who, pick, scenes._move.display_name if scenes._move != null else "nessuna", DuelIntervention.Style.keys()[scenes._data.style] if scenes._data != null else ""]
	var shows: bool = scenes._data != null and (scenes._data.takes() or scenes._runs())
	var met: bool = false
	var hits: Array[int] = []
	_duel.hit_resolved.connect(func(_a: Variant = null, _b: Variant = null, _c: Variant = null, _d: Variant = null, _e: Variant = null) -> void: hits.append(1))
	var seconds: float = 0.0
	while _captive().is_on() and seconds < 15.0:
		await get_tree().process_frame
		seconds += 1.0 / 60.0
		if shows and _stage.is_seen(who):
			met = true
	_check("%s: si chiude" % called, seconds < 9.0 and hits.size() >= 1, "%.1f secondi, %d colpi" % [seconds, hits.size()])
	print("  %s, si butta: %s" % [called, shows])
	if shows:
		_check("%s: chi si butta in mezzo si vede" % called, met)
	await _settle(30)
	_check("%s: ognuno al suo posto" % called, _him().home.distance_to(own) < 0.01 and _boss().rush.length() < 0.01 and range(count).all(func(i: int) -> bool: return _stage.figure_of(i).home.distance_to(_stage.own_place(i)) < 0.01))


# Chi non lo sa fare (in piedi, o un altro corpo) fa lo speciale di prima.
func _check_others() -> void:
	for file: String in ["res://data/bosses/padrone.tres", "res://data/bosses/lombrico.tres"]:
		var boss: BossData = (load(file) as BossData).duplicate() as BossData
		DuelGate.practice_boss = boss
		await _open(_squad(3))
		await _settle(10)
		_stage.on_special_warned(load("res://data/bosses/attacks/cuccia.tres"), true)
		await _settle(200)
		_check("%s in piedi: non se lo porta via" % boss.title(), not _captive().is_on() and _model().current_movement() != BossModel.UNDER, _model().current_movement())
	DuelGate.practice_boss = null
