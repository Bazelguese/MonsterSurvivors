extends SceneTree
## Il ritratto del Coro, senza sfondo: lo fotografa dal modello del gioco e lo scrive in art/choir/.
## xvfb-run -a tools/godot.sh --path . --script res://tools/choir_portrait.gd

const OUT: String = "res://art/choir/choir_portrait.png"
const SIDE: int = 512
const FROM: Vector3 = Vector3(0.6, 4.6, 17.0)
const AT: Vector3 = Vector3(0.0, 3.6, 0.0)


func _initialize() -> void:
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i.ONE * SIDE * 2
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera: Camera3D = Camera3D.new()
	view.add_child(camera)
	camera.fov = 41.0
	camera.look_at_from_position(FROM, AT)
	var choir: ChoirModel = (load("res://scenes/choir_model.tscn") as PackedScene).instantiate()
	view.add_child(choir)
	await process_frame
	choir.set_process(false)
	choir.shade(&"shadow_color", Color.TRANSPARENT)
	choir.see_from(FROM)
	choir.reset()
	for k: int in 90:
		choir.advance(1.0 / 30.0)
	for k: int in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = view.get_texture().get_image()
	image.resize(SIDE, SIDE, Image.INTERPOLATE_LANCZOS)
	image.save_png(OUT)
	quit()
