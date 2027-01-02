extends SceneTree
## Il ritratto del Cercatore, senza sfondo: lo fotografa dal modello del gioco e lo scrive in art/seeker/.
## xvfb-run -a tools/godot.sh --path . --script res://tools/seeker_portrait.gd

const OUT: String = "res://art/seeker/seeker_portrait.png"
const SIDE: int = 512
const FROM: Vector3 = Vector3(3.2, 6.6, 27.0)
const AT: Vector3 = Vector3(-0.05, 4.85, 0.0)


func _initialize() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i.ONE * SIDE * 2
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera: Camera3D = Camera3D.new()
	view.add_child(camera)
	camera.fov = 30.5
	camera.look_at_from_position(FROM, AT)
	var seeker: SeekerModel = (load("res://scenes/seeker_model.tscn") as PackedScene).instantiate()
	view.add_child(seeker)
	await process_frame
	seeker.set_process(false)
	seeker.shade(&"shadow_color", Color.TRANSPARENT)
	seeker.watch(FROM)
	for k: int in 40:
		seeker.advance(1.0 / 30.0)
	for k: int in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = view.get_texture().get_image()
	image.resize(SIDE, SIDE, Image.INTERPOLATE_LANCZOS)
	image.save_png(OUT)
	quit()
