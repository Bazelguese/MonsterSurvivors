extends RefCounted
## tools/godot.sh --headless --path . --script $PWD/tools/hub_basin.gd
var tools: Dictionary = {}
func mat(kind: int, tint := Color.WHITE, glow := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/hub_paint.gdshader")
	m.set_shader_parameter("kind", kind); m.set_shader_parameter("tint", tint); m.set_shader_parameter("glow", glow)
	return m


# --- Mucchi di triangoli, uno per materiale e per pezzo
func tri(key: String, a: Vector3, b: Vector3, c: Vector3, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO) -> void:
	if not tools.has(key):
		var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); tools[key] = t
	var s: SurfaceTool = tools[key]
	var n := (c - a).cross(b - a).normalized()
	s.set_normal(n)
	s.set_uv(ua); s.add_vertex(a); s.set_uv(ub); s.add_vertex(b); s.set_uv(uc); s.add_vertex(c)

# a b c d in senso orario visti da fuori
func quad(key: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	tri(key, a, b, c, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)); tri(key, a, c, d, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1))

func box(key: String, at: Vector3, size: Vector3, b := Basis.IDENTITY) -> void:
	var h := size * 0.5
	var p := []
	for k in 8: p.append(at + b * Vector3(h.x if k & 1 else -h.x, h.y if k & 2 else -h.y, h.z if k & 4 else -h.z))
	for f in [[6, 7, 5, 4], [3, 2, 0, 1], [7, 3, 1, 5], [2, 6, 4, 0], [2, 3, 7, 6], [4, 5, 1, 0]]:
		quad(key, p[f[0]], p[f[1]], p[f[2]], p[f[3]])

func tube(key: String, pts: Array, r: float, n := 6) -> void:
	for k in pts.size() - 1:
		var a: Vector3 = pts[k]; var c: Vector3 = pts[k + 1]
		var w := (c - a).normalized()
		var x := w.cross(Vector3.UP if absf(w.y) < 0.95 else Vector3.RIGHT).normalized(); var y := x.cross(w)
		for i in n:
			var s := TAU * i / n; var t := TAU * (i + 1) / n
			var u := (x * cos(s) + y * sin(s)) * r; var v := (x * cos(t) + y * sin(t)) * r
			quad(key, a + u, a + v, c + v, c + u)
			quad(key, a + v, a + u, c + u, c + v)

func cable(key: String, a: Vector3, b: Vector3, sag: float, r := 0.025) -> void:
	var p := []
	for k in 15:
		var t := k / 14.0
		p.append(a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t))
	tube(key, p, r, 4)

func rock(key: String, at: Vector3, size: Vector3, seed: int) -> void:
	var r := RandomNumberGenerator.new(); r.seed = seed
	var rings := []
	for j in 5:
		var ring := []
		var y := j / 4.0
		for i in 7:
			var a := TAU * (i + r.randf_range(-0.2, 0.2)) / 7.0 + j * 0.3
			var w := (1.0 - pow(y, 2.4) * 0.72) * r.randf_range(0.8, 1.1)
			ring.append(at + Vector3(cos(a) * w * size.x, (y - 0.12) * size.y * r.randf_range(0.93, 1.05), sin(a) * w * size.z))
		rings.append(ring)
	for j in 4:
		for i in 7: quad(key, rings[j + 1][i], rings[j + 1][(i + 1) % 7], rings[j][(i + 1) % 7], rings[j][i])
	var top := Vector3.ZERO
	for p in rings[4]: top += p / 7.0
	for i in 7: tri(key, rings[4][i], top + Vector3.UP * size.y * 0.05, rings[4][(i + 1) % 7])


func g(x, z): return HubGround.height(x, z)
func put(world):
	# fuoco: la buca calda fra le pietre, con le braci
	var c := Vector2(6.7, 6.9)
	for k in 9:
		var a := deg_to_rad(-60 + k * 26.0); var d := Vector2(cos(a), sin(a)) * (1.75 + 0.25*(k%2)); var p := c + d
		rock("hot", Vector3(p.x, g(p.x,p.y)-0.15, p.y), Vector3(0.62,1.5+0.8*sin(k*1.3)*0.6+ (0.9 if k in [3,4,5] else 0.0),0.62), 300+k)
	for k in 30:
		var a := k*2.4; var r := 0.22*sqrt(k); var p := c + Vector2(cos(a),sin(a))*r + Vector2(0.15,0.15)
		rock("ember" if k%3 else "coal", Vector3(p.x, g(p.x,p.y)+0.0, p.y), Vector3.ONE*(0.10+0.05*(k%3)), 400+k)
	# metallo: il mucchio di ferri mezzo affondato sulla riva
	var hub := Vector3(-7.9,0.75,5.3); var ax := Vector3(0.86,0.25,-0.44).normalized(); var ux := ax.cross(Vector3.UP).normalized(); var uy := ux.cross(ax)
	var ring := []
	for k in 25: ring.append(hub + (ux*cos(TAU*k/24.0)+uy*sin(TAU*k/24.0))*1.45)
	tube("rust", ring, 0.17, 6)
	for k in 14:
		var d := ux*cos(TAU*k/14.0)+uy*sin(TAU*k/14.0); box("rust", hub+d*1.68, Vector3(0.3,0.3,0.26), Basis(ux.rotated(ax,TAU*k/14.0),uy.rotated(ax,TAU*k/14.0),ax))
		if k%2==0: tube("iron", [hub, hub+d*1.4], 0.08, 5)
	tube("iron", [hub-ax*0.3,hub+ax*0.35], 0.3, 8)
	for k in 12:
		var q := Vector3(-7.0-0.35*(k%4), 0.25+0.18*(k%3), 3.5+0.36*k); if k in [4,5]: q.y -= 0.2
		var b := Basis.from_euler(Vector3(0.35*sin(k*1.7), k*1.3, 0.55*cos(k*2.3)))
		if k%3==0: tube("iron" if k%2 else "rust", [q-b.x*0.9, q+b.x*0.9], 0.13, 8)
		else: box("sheet" if k%3==1 else "iron", q, Vector3(1.0,0.05,0.8) if k%3==1 else Vector3(0.45,0.4,0.55), b)
	tube("rust", [Vector3(-8.0,0.1,7.2),Vector3(-7.6,2.0,7.0),Vector3(-7.0,2.35,6.6),Vector3(-6.3,2.3,6.5)], 0.17, 8)
	# terra: la buca col mucchio di terra smossa e i cristalli
	c = Vector2(-11.9, 3.4)
	for k in 14:
		var a := k*0.52-0.6; var p := c + Vector2(cos(a),sin(a))*(1.25+0.35*(k%3)); rock("soil", Vector3(p.x,g(p.x,p.y)-0.1,p.y), Vector3(0.5,0.35+0.12*(k%4),0.45), 500+k)
	for k in 11:
		var p := c + Vector2(-1.3-0.3*(k%3), -1.6+0.32*k); var base := Vector3(p.x,g(p.x,p.y)-0.1,p.y); var ax2 := Vector3(0.3*sin(k*2.0),1,0.3*cos(k*3.0)).normalized(); var h := 0.8+0.45*(k%3); var x := ax2.cross(Vector3.FORWARD).normalized(); var y := x.cross(ax2); var r := 0.11+0.05*(k%2)
		for i in 6:
			var u := (x*cos(TAU*i/6.0)+y*sin(TAU*i/6.0))*r; var v := (x*cos(TAU*(i+1)/6.0)+y*sin(TAU*(i+1)/6.0))*r
			for f in [[base+u,base+v,base+v+ax2*h],[base+u,base+v+ax2*h,base+u+ax2*h],[base+u+ax2*h,base+v+ax2*h,base+ax2*(h+0.35)]]: tri("gem" if i%2 else "gemb",f[0],f[2],f[1]); tri("gem" if i%2 else "gemb",f[0],f[1],f[2])
	# buio: la tana sotto le radici
	c = Vector2(8.9, -5.6)
	for k in 7:
		var a := deg_to_rad(-120 + k*40.0); var p := c + Vector2(cos(a),sin(a)).rotated(-0.55)*1.75; rock("rock", Vector3(p.x,g(p.x,p.y)-0.2,p.y), Vector3(0.8,1.6+0.5*(k%2),0.8), 600+k)
	rock("rock", Vector3(9.6,1.75,-6.2), Vector3(2.1,1.1,1.9), 640)
	for k in 7:
		var s := -1.5+0.5*k; var side := Vector3(0.55,0,0.83)*s; var f := Vector3(8.35,0,-5.0)
		tube("root", [f+side*0.7+Vector3(0.7,2.35,-0.6), f+side*0.9+Vector3(0.0,1.9+0.2*sin(k*2.0),0.1), f+side*1.1+Vector3(-0.35,1.0 if absf(s)>0.7 else 1.55,0.35), f+side*1.25+Vector3(-0.5,-0.2 if absf(s)>0.7 else 1.15,0.5)], 0.075, 5)
	# aria: lo sperone in cima, accanto alla cascata
	rock("rock", Vector3(-3.9,11.2,-15.4), Vector3(1.3,1.5,1.2), 700)
	# acqua: la pietra piatta nello stagno
	rock("wet", Vector3(4.4,-0.35,2.2), Vector3(1.25,0.62,1.0), 800); rock("wet", Vector3(5.6,-0.3,1.0), Vector3(0.6,0.5,0.6), 801)
	var M := {"hot":mat(0,Color("5a4038")),"ember":mat(8,Color("ff4a10"),0.25),"coal":mat(12,Color("1c1412")),"rust":mat(12,Color("5e2f1c")),"iron":mat(10),"soil":mat(12,Color("5d3f28")),"gem":mat(12,Color("a890ff"),0.1),"gemb":mat(12,Color("6f58c8"),0.1),"sheet":mat(3),"rock":mat(0),"root":mat(6),"wet":mat(0)}
	var mesh := ArrayMesh.new()
	for key in tools: tools[key].commit(mesh); mesh.surface_set_material(mesh.get_surface_count()-1, M[key])
	var n := MeshInstance3D.new(); n.mesh = mesh; world.add_child(n)
	for d in [[6.6,6.7,2.0,"2a1d1a"],[-6.6,5.1,2.0,"3a2c24"],[-11.7,3.3,1.7,"4a3222"],[8.8,-5.5,1.7,"1d1620"]]: disc(world,d)
	strip(world)
	print("quota cima ", g(-4.3,-15.8))

func disc(world, d):
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); t.set_smooth_group(-1)
	for i in 18:
		for j in 6:
			var P := []
			for q in [[i,j],[i+1,j],[i+1,j+1],[i,j+1]]:
				var a: float = TAU*q[0]/18.0; var r: float = d[2]*q[1]/6.0*(1.0+0.12*sin(a*5.0)); var x: float = d[0]+cos(a)*r; var z: float = d[1]+sin(a)*r
				P.append(Vector3(x, HubGround.height(x,z)+0.07-0.12*float(q[1]==6)+0.03*sin(x*9.0)*cos(z*7.0), z))
			for v in [P[0],P[2],P[1],P[0],P[3],P[2]]: t.add_vertex(v)
	t.generate_normals(); var n := MeshInstance3D.new(); n.mesh = t.commit(); n.material_override = mat(12,Color(d[3])); world.add_child(n)
const CLEAR = [[6.4,6.4,2.7],[-6.0,4.6,2.6],[-11.0,3.4,2.3],[8.2,-5.0,2.2],[3.9,4.4,2.6],[5.2,5.4,1.8]]
func strip(world):
	for n in world.find_children("*","MeshInstance3D",true,false):
		if n.mesh is ArrayMesh and n.mesh.get_surface_count()>5 and n.mesh.surface_get_name(0)=="ground":
			var out := ArrayMesh.new()
			for s in n.mesh.get_surface_count():
				var name: String = n.mesh.surface_get_name(s); var arr = n.mesh.surface_get_arrays(s)
				if name in ["grass","grassb","flower","rock"]:
					var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]; var keep := PackedInt32Array()
					for i in range(0, ix.size(), 3):
						var p := v[ix[i]]; var bad := false
						for c in CLEAR:
							if Vector2(p.x-c[0],p.z-c[1]).length()<c[2]*(0.9 if name!="rock" else 1.0): bad = true; break
						if not bad: keep.append_array([ix[i],ix[i+1],ix[i+2]])
					arr[Mesh.ARRAY_INDEX] = keep
				out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); out.surface_set_material(s, n.mesh.surface_get_material(s))
			n.mesh = out
