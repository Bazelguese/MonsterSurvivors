extends SceneTree
# Bozza usa e getta: l'orda vera di notte nella Terra intatta, da più altezze. Non è nel gioco.
# xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --fixed-fps 60 --path . --script $PWD/docs/bozze/ambienti/sorgenti/notte.gd -- <cartella> [bosco|costa] [quanti nemici] [luna|tramonto]
const LOOKS := {"luna": {"sun": Color(0.50, 0.66, 0.98), "shade": Color(0.17, 0.22, 0.42), "haze": Color(0.13, 0.19, 0.34), "haze_sun": Color(0.25, 0.36, 0.58), "air": Color(0.08, 0.15, 0.22), "low": Color(0.16, 0.24, 0.40), "mid": Color(0.07, 0.11, 0.25), "high": Color(0.03, 0.04, 0.13), "cloud": Color(0.17, 0.24, 0.42), "stars": 1.0},
	"tramonto": {"sun": Color(1.08, 0.80, 0.66), "shade": Color(0.36, 0.33, 0.52), "haze": Color(0.62, 0.34, 0.34), "haze_sun": Color(1.0, 0.55, 0.30), "air": Color(0.33, 0.22, 0.26), "low": Color(0.95, 0.50, 0.28), "mid": Color(0.60, 0.28, 0.36), "high": Color(0.22, 0.14, 0.34), "cloud": Color(0.95, 0.58, 0.42), "stars": 0.1}}
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var a := OS.get_cmdline_user_args(); var folder: String = a[0]; var place: String = a[1] if a.size() > 1 else "bosco"; var many := int(a[2]) if a.size() > 2 else 300; var look: Dictionary = LOOKS[a[3] if a.size() > 3 else "luna"]
	RenderingServer.render_loop_enabled = false
	var spot := Vector2(-404, 70) if place == "bosco" else Vector2(-520, 480)
	var terrain: Resource = load("res://data/wilds/terrain.tres"); var shape: Resource = load("res://data/wilds/shape.tres"); var data: Resource = load("res://data/wilds/land.tres")
	shape.obstacles = shape.obstacles + data.trunks(shape.field.grow(4.0), 0.75); shape.start = spot
	var numbers: Resource = load("res://data/config/wilds.tres").duplicate()
	numbers.sun_color = look.sun; numbers.shade_color = look.shade; numbers.haze_color = look.haze; numbers.haze_sun = look.haze_sun; numbers.wood_air = look.air
	var wilds: Node = (load("res://scenes/wilds.tscn") as PackedScene).instantiate(); var land: Node = wilds.get_node("Land"); var growth: Node = wilds.get_node("Growth")
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	for one: Node in game.get_children():
		if "terrain" in one: one.terrain = terrain
		if "map_shape" in one: one.map_shape = shape
	game.get_node("Arena").draws_ground = false
	for one: Node in [land, growth]:
		wilds.remove_child(one); one.owner = null; one.config = numbers; game.add_child(one)
	for name_: String in ["low", "mid", "high", "cloud", "stars"]: land.sky_material.set_shader_parameter(name_, look[name_])
	root.add_child(game)
	var tamer: Node = game.get_node("Tamer"); var camera: Node = game.get_node("CameraRig")
	tamer.position_changed.connect(land.on_tamer_position_changed); tamer.position_changed.connect(growth.on_tamer_position_changed)
	camera.tilt_changed.connect(growth.on_tilt_changed); camera.turn_changed.connect(growth.on_turn_changed); camera.turn_changed.connect(land.on_turn_changed)
	for w in 20: await process_frame
	for one: Node in [land, growth]: one.on_tamer_position_changed(tamer.global_position)
	for code: int in [KEY_1, KEY_2, KEY_3, KEY_Z, KEY_ENTER, KEY_ENTER, KEY_ENTER, KEY_ENTER]:
		for down: bool in [true, false]:
			var event := InputEventKey.new(); event.physical_keycode = code; event.keycode = code; event.pressed = down; Input.parse_input_event(event); await process_frame; await process_frame
	for one: Node in [land, growth]: one.on_air_changed(1.0 if place == "bosco" else 0.0)
	var horde: Node = game.get_node("Horde"); horde.on_spawn_requested(many, null, 0.0, 1.0, 0.35)
	for w in 60 * 6: tamer.on_healed(999.0) if tamer.has_method("on_healed") else null; await process_frame
	for tilt: float in [24.0, 45.0, 60.0]:
		camera.on_released(20.0, true); camera.on_looked(Vector2(0, -9999)); camera.on_looked(Vector2(0, (tilt - camera.free_config.tilt_min) / camera.free_config.tilt_per_pixel))
		for w in 50: await process_frame
		RenderingServer.render_loop_enabled = true
		for w in 3: await process_frame
		var t := Time.get_ticks_usec()
		for w in 4: await RenderingServer.frame_post_draw
		print("%s %d gradi: %.0f ms, %d chiamate, %d triangoli, eye %.0f" % [place, tilt, (Time.get_ticks_usec() - t) / 4000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), camera.eye_tilt()])
		root.get_texture().get_image().save_png("%s/notte_%s_%s_%d.png" % [folder, place, a[3] if a.size() > 3 else "luna", tilt]); RenderingServer.render_loop_enabled = false
	quit()
