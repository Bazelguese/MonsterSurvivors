extends "res://scripts/ui/duel_boss_attacks_test.gd"
## Prova dell'attacco speciale con cui il Padrone si porta via il domatore (DuelCaptive).
##   tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/test_duel_captive.tscn -- --quit-at-end
## --film=<cartella> --count=N --pick=N --step=N --from=N --frames=N: i fotogrammi di un attacco intero, dall'avviso (xvfb-run).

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
	get_tree().quit()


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
			_duel._end_player_turn()
		if _hud.state.helping and over[0] == 0:
			chosen += 1
			if chosen == 60 and OS.get_cmdline_user_args().has("--throat"):
				await _try_throats(folder)
				return
			if chosen % 25 == 0 and chosen <= 25 * _number("who", 0):
				_press(&"move_right")
			if chosen == 80:
				_press(StringName("pick_%d" % pick))
		if over[0] > 0:
			over[0] += 1
		if over[0] > 90:
			break


# Usa e getta: la stessa bocca da tanti punti.
func _try_throats(folder: String) -> void:
	for y: float in [-0.2, -0.35, -0.5, -0.65]:
		for z: float in [0.1, 0.22, 0.34]:
			_stage.numbers().captive_throat = Vector3(0.0, y, z)
			_stage.captive()._throat = null
			_stage.look(_stage.captive().throat_view(), 0.0)
			_stage.only(DuelStage.TAMER, 0.0)
			for k: int in 3:
				await get_tree().process_frame
			await _photo("%s/y%.2f_z%.2f.png" % [folder, absf(y), z])
