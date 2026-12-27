extends Node
const DUEL: PackedScene = preload("res://scenes/boss_duel.tscn")
const SQUAD: DuelSetup = preload("res://data/duel/prova_classi.tres")
const DIR: String = "/tmp/claude-0/s/030121839073/scratchpad/boss/"
var _scene: Node3D
var _stage: DuelStage
var _body: MeshInstance3D
var _old: Array[Node] = []

func _ready() -> void:
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	RenderingServer.render_loop_enabled = false
	var wanted: PackedStringArray = OS.get_cmdline_user_args()
	_scene = DUEL.instantiate() as Node3D
	add_child(_scene)
	var duel: DuelSystem = _scene.get_node(^"DuelSystem") as DuelSystem
	_stage = _scene.get_node(^"DuelStage") as DuelStage
	duel.start(SQUAD.for_class(load("res://data/classes/specialista.tres")))
	(_scene.get_node(^"Ui") as CanvasLayer).visible = false
	await get_tree().create_timer(0.6).timeout
	var boss: DuelFigure = _stage.boss_figure()
	boss.visible = false
	var c: DuelStageConfig = _stage.config
	for job: String in wanted:
		var p: PackedStringArray = job.split(":")  # nome:posa:giro del corpo:x,y,z:distanza:tilt:turn:fov:squadra
		_dress(p[1], c.boss_at, p[2].to_float())
		var shot: DuelShot = DuelShot.new()
		if p[3] == "wide":
			shot = c.wide_shot
		else:
			var at: PackedFloat64Array = p[3].split_floats(",")
			shot.look_at = c.boss_at + Vector3(at[0], at[1], at[2])
			shot.distance = p[4].to_float(); shot.tilt = p[5].to_float(); shot.turn = p[6].to_float(); shot.fov = p[7].to_float()
			for k: int in 3:
				_stage.figure_of(k).appear(p[8] == "1", 0.05)
			_stage.figure_of(DuelStage.TAMER).appear(p[8] == "1", 0.05)
		_stage.look(shot, 0.1)
		await get_tree().create_timer(0.6).timeout
		(_scene.get_node(^"Ui") as CanvasLayer).visible = false
		RenderingServer.render_loop_enabled = true
		for k: int in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(DIR + "f_" + p[0] + ".png")
		RenderingServer.render_loop_enabled = false
	get_tree().quit()

func _dress(pose: String, at: Vector3, turned: float) -> void:
	for one: Node in _old:
		one.queue_free()
	var doc: GLTFDocument = GLTFDocument.new()
	var state: GLTFState = GLTFState.new()
	doc.append_from_file(DIR + pose + ".glb", state)
	var root: Node3D = doc.generate_scene(state) as Node3D
	_scene.add_child(root)
	_body = root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = load("res://_bozza/boss.gdshader")
	var image: Image = Image.load_from_file(DIR + pose + ".png")
	image.generate_mipmaps()
	paint.set_shader_parameter(&"cloth", ImageTexture.create_from_image(image))
	paint.set_shader_parameter(&"moon_direction", _stage.config.moon_direction)
	_body.material_override = paint
	var shade: MeshInstance3D = MeshInstance3D.new()
	var disc: PlaneMesh = PlaneMesh.new()
	disc.size = Vector2(11.0, 9.0)
	shade.mesh = disc
	var dark: ShaderMaterial = ShaderMaterial.new()
	dark.shader = Shader.new()
	dark.shader.code = "shader_type spatial; render_mode unshaded, depth_draw_never; void fragment(){ ALBEDO = vec3(0.0,0.0,0.02); ALPHA = 0.62 * smoothstep(0.5, 0.05, length(UV-vec2(0.5))); }"
	shade.material_override = dark
	var way: Vector3 = -_stage.config.line()
	root.global_transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z) + deg_to_rad(turned)).scaled(Vector3.ONE * 2.85), at)
	_scene.add_child(shade)
	shade.global_position = at + Vector3(0.0, 0.05, 0.0)
	_old = [root, shade]
