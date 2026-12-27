extends SceneTree
func _initialize() -> void:
	var game: Node = (load("res://scenes/moor.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for k in 3: await process_frame
	var moor = game.get_node("Moor")
	var config = moor.config.duplicate()
	config.strongholds = config.places
	config.lair = config.lairs[0]
	moor.on_run_drawn(config)
	for k in 3: await process_frame
	var f := FileAccess.open(OS.get_environment("S") + "/libro/moor.bin", FileAccess.WRITE)
	var index := []
	for node in moor.get_children():
		if not (node is MultiMeshInstance3D): continue
		var kind := String(node.material_override.resource_path).get_file().get_basename()
		var mm: MultiMesh = node.multimesh
		var faces := mm.mesh.get_faces()
		if kind in ["moor_plants", "moor_banners"]: continue
		for k in mm.instance_count:
			var t: Transform3D = mm.get_instance_transform(k)
			index.append([kind, f.get_position(), faces.size(), [t.origin.x + node.position.x, t.origin.z + node.position.z], [mm.get_instance_custom_data(k).r, mm.get_instance_custom_data(k).g, mm.get_instance_custom_data(k).b, mm.get_instance_custom_data(k).a]])
			for v in faces:
				var p: Vector3 = t * v + node.position
				f.store_float(p.x); f.store_float(p.y); f.store_float(p.z)
	var places := []
	for p in config.places: places.append({"name": p.display_name, "at": [p.center.x, p.center.y], "r": p.radius, "id": p.resource_path.get_file().get_basename()})
	var out := FileAccess.open(OS.get_environment("S") + "/libro/moor.json", FileAccess.WRITE)
	out.store_string(JSON.stringify({"parts": index, "places": places}))
	print("parti ", index.size())
	quit()
