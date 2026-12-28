extends SceneTree
func _initialize(): go.call_deferred()
func go():
	root.size = Vector2i(1920,1080)
	var r = ColorRect.new(); r.size = Vector2(1920,1080); root.add_child(r)
	var m = ShaderMaterial.new(); m.shader = load("res://shaders/dusk_sky.gdshader"); r.material = m
	m.set_shader_parameter("sun", Vector2(1210,372)); m.set_shader_parameter("radius", 318.0); m.set_shader_parameter("ground", 818.0)
	for i in 40: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/claude-0/s/199750628405/scratchpad/gb/r/cielo.png")
	quit()
