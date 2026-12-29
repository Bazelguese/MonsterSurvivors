extends "/tmp/claude-0/s/199750628405/scratchpad/tana/base.gd"
# Bozza usa e getta: fotografa la soglia della tana con le inquadrature scritte in un file.
func _film_checks() -> void:
	_disarm()
	RenderingServer.render_loop_enabled = false
	for told: Signal in [_giant.tamer_struck, _giant.monster_struck, _horde.tamer_hit]:
		for link: Dictionary in told.get_connections():
			told.disconnect(link["callable"])
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var rows: PackedStringArray = FileAccess.get_file_as_string(args[args.size() - 1]).strip_edges().split("\n")
	_lair._open_up()
	await _put(_config.lair + _config.lair.direction_to(_config.middle) * (_config.lair_radius + 3.0))
	_look(-_config.lair.direction_to(_config.middle))
	await _frames(200)
	var scene: ZonesEntranceConfig = _entrance.config.duplicate()
	scene.shots = [] as Array[ZonesShot]
	var names: PackedStringArray = []
	for row: String in rows:
		if row.begins_with("#"): continue
		var shot: ZonesShot = ZonesShot.new()
		shot.boss_seen = false
		shot.skip_shown = false
		shot.crowd_stares_at = -1.0
		shot.seconds = 1.6
		for part: String in row.split(";"):
			var pair: PackedStringArray = part.split("=")
			if pair[0] == "n": names.append(pair[1])
			else: shot.set(pair[0], str_to_var(pair[1]))
		scene.shots.append(shot)
	_entrance.config = scene
	_entrance._body = null
	_entrance.on_entrance_wanted(_config.lair)
	print("QUOTE ", TerrainData.height(_entrance.terrain, _config.lair), " ", TerrainData.height(_entrance.terrain, _entrance._ground(Vector2(0, 25))))
	($Main/EvolutionScene as EvolutionScene).grass_parted.emit(_entrance._ground(Vector2(0.0, 23.5)), Vector2.RIGHT, 9.0, 1.0)
	if args.has("--roll"):
		RenderingServer.render_loop_enabled = true
		var from: int = Engine.get_process_frames()
		await _until(func() -> bool: return not _entrance.is_playing() or _entrance.shot_index() == scene.shots.size() - 1 and _entrance._at > scene.shots[-1].seconds - 0.1)
		print("fatto TAGLIO ", from, " ", Engine.get_process_frames())
		get_tree().quit()
		return
	for index: int in scene.shots.size():
		for part: float in [0.04, 0.5, 0.96]:
			if part < 0.9 and args.has("--one"): continue
			await _until(func() -> bool: return _entrance.shot_index() == index and _entrance._at >= scene.shots[index].seconds * part or _entrance.shot_index() > index)
			await _still("%s_%d" % [names[index], roundi(part * 10.0)])
			print("fatto ", names[index])
	get_tree().quit()
