extends SceneTree
func _initialize() -> void:
	RenderingServer.render_loop_enabled = false
	var test: Node = (load("res://scenes/tests/test_wood.tscn") as PackedScene).instantiate()
	var s: Script = load(OS.get_environment("BOZ") + "/boz.gd")
	if s == null or not s.can_instantiate():
		quit(3); return
	test.set_script(s)
	root.add_child(test)
