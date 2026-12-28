extends SceneTree
# Bozze del guardaroba: i pezzi veri dei set, su fondo trasparente. Usa e getta.
const S = "/tmp/claude-0/s/199750628405/scratchpad/gb/r/"
const SETS = ["raven","diver","stag","smith","miner","storm","scrap","healed","bees","straw","bell","heir"]
var vp: SubViewport; var cam: Camera3D; var m; var w
const LIGHTS = {
 "tram": {"tone_dark":Color(0.42,0.26,0.27),"tone_middle":Color(0.95,0.74,0.62),"tone_light":Color(1.35,1.08,0.86),"rim_color":Color(1.0,0.45,0.14),"rim_strength":1.5,"rim_from":0.45,"light_from":Vector3(0.55,0.5,0.6),"rim_direction":Vector3(0.6,0.7,-0.2)},
 "campo": {"tone_dark":Color(0.42,0.44,0.44),"tone_middle":Color(0.9,0.9,0.8),"tone_light":Color(1.45,1.38,1.1),"rim_color":Color(0.95,0.9,0.66),"rim_strength":1.3,"rim_from":0.5,"light_from":Vector3(-0.5,0.6,0.55),"rim_direction":Vector3(-0.4,0.85,-0.2)},
 "smalto": {"tone_dark":Color(0.6,0.6,0.72),"tone_middle":Color(1.2,1.16,1.1),"tone_light":Color(1.75,1.65,1.45),"rim_color":Color(1,1,1),"rim_strength":0.9,"rim_from":0.6,"light_from":Vector3(-0.45,0.6,0.65),"rim_direction":Vector3(0.5,0.8,-0.2)},
}
func _initialize(): go.call_deferred()
func setof(id): return load("res://data/tamer/sets/%s.tres" % id)
func dress(h, a, d, scarf, hide: Array, light: String):
	var pieces: Array[TamerPieceData] = [setof(h).head, setof(a).hands, setof(d).dress]
	m.process_mode = Node.PROCESS_MODE_INHERIT
	m.wear_pieces(w.body, w.scarves[scarf], pieces)
	var b: MeshInstance3D = m.body()
	var n := []
	var bm = w.body.instantiate(); n.append(bm.find_children("*","MeshInstance3D",true,false)[0].mesh.surface_get_arrays(0)[0].size()); bm.free()
	for p in pieces:
		var x = p.model.instantiate(); n.append(x.find_children("*","MeshInstance3D",true,false)[0].mesh.surface_get_arrays(0)[0].size()); x.free()
	if not hide.is_empty():
		var arr = b.mesh.surface_get_arrays(0); var v: PackedVector3Array = arr[0]; var from := 0
		for k in 4:
			if k in hide:
				for j in range(from, from+n[k]): v[j] = Vector3.ZERO
			from += n[k]
		arr[0] = v
		var am = ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mat = b.material_override; b.mesh = am; b.material_override = mat
	m.set_outline(Color.TRANSPARENT, 0.0)
	m.shade(&"shadow_color", Color.TRANSPARENT); m.set_feet_light(Color.TRANSPARENT, 0.0, 0.0)
	for k in LIGHTS[light]: m.paint(k, LIGHTS[light][k])
func swing(name, deg, axis = Vector3.BACK):
	var s: Skeleton3D = m.skeleton(); var i = s.find_bone(name); var p = s.get_bone_parent(i)
	var g = s.get_bone_global_pose(i).basis; g = Basis(axis, deg_to_rad(deg)) * g
	s.set_bone_pose_rotation(i, (s.get_bone_global_pose(p).basis.inverse() * g).get_rotation_quaternion())
func cross(arm: float, fore: float, sway := 0.0):
	m.process_mode = Node.PROCESS_MODE_DISABLED
	var s: Skeleton3D = m.skeleton(); s.reset_bone_poses(); s.force_update_all_bone_transforms()
	swing("armL", 53.0+arm); swing("armR", -53.0-arm); s.force_update_all_bone_transforms()
	swing("foreL", fore); swing("foreR", -fore); s.force_update_all_bone_transforms()
	swing("footL", 38, Vector3.RIGHT); swing("footR", 30, Vector3.RIGHT)
	for side in ["L","R"]:
		for row in 4:
			for k in 3: swing("coat%s%d%d"%[side,row,k], sway*(0.5+0.4*k)*(1.0+0.15*row)); s.force_update_all_bone_transforms()
	swing("thighL", sway*0.5); swing("thighR", sway*0.6)
func shot(file, turn, tilt, tall, mid, px=Vector2i(1500,1500), fov=0.0):
	vp.size = px
	m.rotation = Vector3.ZERO
	m.face_now(Vector2.from_angle(PI*0.5 - deg_to_rad(turn)))
	cam.basis = Basis(Vector3.RIGHT, -deg_to_rad(tilt))
	if fov > 0:
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE; cam.fov = fov
		cam.position = Vector3.UP*mid + cam.basis.z * (tall*0.5/tan(deg_to_rad(fov*0.5)))
	else:
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = tall; cam.position = Vector3.UP*mid + cam.basis.z*6.0
	for i in 3: await RenderingServer.frame_post_draw
	var im = vp.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); im.save_png(S+file+".png")
func go():
	w = load("res://data/tamer/wardrobe.tres")
	vp = SubViewport.new(); vp.own_world_3d = true; vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp)
	m = load("res://scenes/tamer_model.tscn").instantiate(); vp.add_child(m)
	cam = Camera3D.new(); vp.add_child(cam); cam.current = true
	await process_frame
	var arg = OS.get_cmdline_user_args()
	await call(arg[0])
	quit()
func prova():
	dress("raven","raven","raven",0,[],"tram"); await _stand("guard"); await shot("p_fig", 22, 6, 2.5, 1.13)
	dress("raven","raven","raven",0,[0,1,2],"tram"); cross(-6,0,6); await shot("p_filo", 12, 4, 2.4, 1.0)
	dress("raven","raven","raven",0,[0],"campo"); cross(-3,0,8); await shot("p_palo", -24, 4, 2.6, 1.1, Vector2i(1500,1500), 30)
	dress("raven","raven","raven",0,[0,2,3],"smalto"); await _stand("guard"); await shot("p_testa", 30, 4, 0.9, 1.6)
func _stand(what, wait=40):
	m.process_mode = Node.PROCESS_MODE_INHERIT
	m.act(what, 0.0)
	for i in wait: await process_frame
	m.process_mode = Node.PROCESS_MODE_DISABLED
const ALL = ["hood","raven","diver","stag","smith","miner","storm","scrap","healed","bees","straw","bell","heir"]
func tram():
	for a in [["fig_corvo","raven","raven","raven"],["fig_misto","diver","stag","raven"],["fig_miele","bees","bees","bees"]]:
		dress(a[1],a[2],a[3],0,[],"tram"); await _stand("idle"); await shot("t_"+a[0], 24, 4, 2.5, 1.13, Vector2i(1500,1500), 26)
	var k := 0
	for id in ALL:
		dress(id,id,id,0,[0,1,2],"tram"); cross([-4,-9,-6,-2][k%4],[0,-6,-3,-8][k%4],[7,4,9,5][k%4]); await shot("t_filo_"+id, [10,-8,14,-4][k%4], 2, 2.4, 1.0, Vector2i(1200,1200)); k += 1
func teste():
	for id in ALL:
		dress(id,id,id,0,[0,2,3],"tram"); await _stand("idle",3); await shot("t_testa_"+id, 26, 3, 1.1, 1.72, Vector2i(700,700))
		dress(id,id,id,0,[0,1,3],"tram"); cross(-80,-4); await shot("t_mani_"+id, 0, 0, 1.6, 0.85, Vector2i(700,700))
func campo():
	for a in [["fig_corvo","raven","raven","raven"],["fig_paglia","straw","straw","straw"]]:
		dress(a[1],a[2],a[3],0,[],"campo"); await _stand("idle"); await shot("c_"+a[0], 30, 3, 2.5, 1.13, Vector2i(1500,1500), 26)
	var k := 0
	for id in ALL:
		dress(id,id,id,0,[0],"campo"); cross([-3,-8,-5,2][k%4],[0,-14,-3,-20][k%4],[8,5,10,6][k%4]); await shot("c_palo_"+id, [-22,-30,-14,-26][k%4], 1, 2.6, 1.1, Vector2i(1500,1500), 24); k += 1
func smalto():
	for a in [["fig_corvo","raven","raven","raven"],["fig_misto","diver","stag","raven"],["fig_forno","smith","smith","smith"]]:
		dress(a[1],a[2],a[3],0,[],"smalto"); await _stand("guard"); await shot("s_"+a[0], 24, -3, 2.5, 1.1, Vector2i(2000,2000), 34)
		dress(a[1],a[2],a[3],0,[],"smalto"); await _stand("idle"); await shot("s_"+a[0]+"_i", 26, -3, 2.5, 1.1, Vector2i(2000,2000), 34)
func palo2():
	dress("raven","raven","raven",0,[0],"campo"); cross(1,-3,9); await shot("c_palo_raven", -22, 1, 2.6, 1.1, Vector2i(1500,1500), 24)
	dress("stag","stag","stag",0,[0],"campo"); cross(-1,-6,7); await shot("c_palo_stag", -26, 1, 2.6, 1.1, Vector2i(1500,1500), 24)
	dress("diver","stag","raven",0,[],"campo"); await _stand("idle"); await shot("c_fig_misto", 30, 3, 2.5, 1.13, Vector2i(1500,1500), 26)
func palo3():
	var k := 0
	for id in ALL:
		dress(id,id,id,0,[0,2,3],"campo"); cross(0,0,0); await shot("c_testa_"+id, [-22,-34,12,-26][k%4], 1, 2.6, 1.1, Vector2i(1500,1500), 24); k += 1
