extends SceneTree
# Bozza: le scritte di smalto della conferma della tana, su fondo trasparente. Usa e getta.
const D = "/tmp/claude-0/s/199750628405/scratchpad/tana/"
const HX = 0.42
var E; var low; var pic; var high; var ink; var P
func _initialize(): go.call_deferred()
func ty(n): return Enamel.element(load("res://data/types/%s.tres" % n))
func V(a,b): return Vector2(a,b)
func quad(a,b,c,d): return PackedVector2Array([a,b,c,d])
func ln(t,s,at,c,al=0.0): Enamel.write(ink, at, t, s, c, al)
func para(t,s,at,room,c,step=0.0):
	var y = at.y
	for l in Enamel.wrapped(t,s,room): ln(l,s,V(at.x,y),c); y += (step if step>0 else s*1.22)
	return y
func open():
	P = Control.new(); P.size = Vector2(1920,1080); root.add_child(P)
	low = EnamelSheet.new(); pic = Control.new(); high = EnamelSheet.new(); ink = Control.new()
	for c in [low,pic,high,ink]: c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); P.add_child(c)
	low.begin(); high.begin()
func done(file):
	low.commit(); high.commit()
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(D+file); P.queue_free(); await process_frame
func strip(x,y,w,h,c,tilt=6.0): high.flat(quad(V(x,y+tilt),V(x+w,y),V(x+w-14,y+h-tilt),V(x-10,y+h)), c)
func lama(at, w, h, tones, n, name):
	high.flat(Enamel.shifted(quad(V(22,0),V(w,-10),V(w-24,h-6),V(0,h)), at+V(9,11)), E.shadow)
	high.flat(quad(at+V(10,-13),at+V(w+20,-25),at+V(w-10,h+8),at+V(-18,h+14)), E.paper)
	high.plate(quad(at+V(22,0),at+V(w,-10),at+V(w-24,h-6),at+V(0,h)), tones, 0.0, at, at+V(w,0), h, 1.0)
	high.gem(at+V(14,h*0.48), 52, E.charge, 1.0, 8.0)
	ink.draw.connect(func():
		ln(str(n),60,at+V(13,h*0.48+19),E.dark_ink,0.5)
		ln(name,82,at+V(96,h*0.5+26),E.paper))
func small(at, n, name, tones):
	var w = Enamel.wide(name,44)+120
	high.flat(quad(at+V(12,2),at+V(w,-4),at+V(w-14,70),at+V(0,74)), E.ink)
	high.gem(at+V(16,36), 34, E.iron, 1.0, 6.0)
	ink.draw.connect(func(): ln(str(n),40,at+V(15,49),E.paper,0.5); ln(name,44,at+V(68,50),Color(0.8,0.78,0.84)))
func top(ask):
	high.flat(quad(V(-20,-20),V(700,-20),V(664,104),V(-20,118)), E.ink)
	ink.draw.connect(func(): ln("La tana del boss",64,V(56,82),E.paper))
func band():
	low.flat(quad(V(-20,846),V(1940,812),V(1940,1100),V(-20,1100)), E.ink)
	low.flat(quad(V(-20,840),V(1940,806),V(1940,812),V(-20,846)), E.paper)
func numbers(x, rows, c):
	ink.draw.connect(func():
		var y = 940.0
		for r in rows:
			ln(r[0],32,V(x,y-6),Color(0.72,0.7,0.78))
			if r[1] != "":
				ln(r[1],52,V(x+118,y),Color(0.62,0.6,0.68)); ln("›",60,V(x+134+Enamel.wide(r[1],52),y),E.bright)
				ln(r[2],92,V(x+186+Enamel.wide(r[1],52),y),c)
			else: ln(r[2],92,V(x+118,y),c)
			y += 88)
func entra():
	var T = Enamel.tinted(ZonesLair.COLOR); var B = load("res://data/bosses/padrone.tres")
	var Z = ZonesReveal.new(); Z.config = load("res://data/config/zones_spike.tres").duplicate(); Z.config.boss = B; Z._most = 9; Z._open = true; Z.chart = load("res://data/types/chart.tres"); Z._portrait = B.body.portrait; Z._shadow = B.body.portrait
	var W = Z.sight().weak_names(); print("DEBOLE ", W, " | ", Z.sight().element_names())
	open(); band(); top("")
	# Chi c'è dentro: il muso su un rombo, quello che si sa.
	var c = V(196,268)
	low.flat(quad(V(204,174),V(854,168),V(840,366),V(194,372)), E.ink)
	low.rays(Enamel.diamond(c,128), T, c, 0.1, 120, 8.0)
	pic.draw.connect(func():
		var tx = B.body.portrait; var s = tx.get_size(); var q = 116.0
		var h = 620.0; var w = h*s.x/s.y; var R = Rect2(c.x-w*HX, c.y-150.0, w, h)
		pic.draw_set_transform(Vector2.ZERO)
		var poly = Geometry2D.intersect_polygons(PackedVector2Array([V(c.x-q,R.position.y),V(c.x+q,R.position.y),V(c.x+q,c.y),V(c.x,c.y+q),V(c.x-q,c.y)]), PackedVector2Array([R.position,V(R.end.x,R.position.y),R.end,V(R.position.x,R.end.y)]))[0]
		var uv = PackedVector2Array()
		for p in poly: uv.append((p-R.position)/R.size)
		pic.draw_colored_polygon(poly, Color.WHITE, uv, tx))
	ink.draw.connect(func():
		ln("Il Padrone",60,V(336,238),E.paper)
		ln("Corruzione e Fuoco",32,V(338,282),T.tones[4])
		ln("Debole a " + W,30,V(338,320),E.bright)
		ln("Squilibrio già preso 1",28,V(338,356),E.paper))
	lama(V(96,764),640,116,T,1,"Entra adesso")
	small(V(1440,770),2,"Non ancora",E.iron)
	ink.draw.connect(func():
		var y = para("Prima fallo cadere nella tana, poi comincia il duello, con lui a terra.",32,V(110,942),700,E.paper,40)
		ln("Non si torna indietro.",34,V(110,y+6),E.danger)
		ln("A D  guarda     Invio  sceglie     Esc  non ancora",28,V(1852,1046),E.bright,1.0))
	numbers(1000, [["Vita","","2250"],["Colpi","","85%"]], E.bright)
	await done("ovA.png")
func aspetta():
	var T = Enamel.tinted(Color(0.36,0.62,0.9))
	open(); band(); top("")
	# Quello che resta là fuori.
	var rows = [["2 roccaforti da liberare",ty("fire")],["1 premio acceso",E.charge],["1 altare col suo cimelio",ty("air")]]
	for k in 3:
		var at = V(1390-k*14,132+k*78); strip(at.x,at.y,620,70,E.ink)
		high.gem(at+V(8,36),32,rows[k][1],1.0,6.0)
	ink.draw.connect(func():
		for k in 3: ln(rows[k][0],38,V(1448-k*14,132+k*78+48),E.paper))
	lama(V(1172,764),660,116,T,2,"Non ancora")
	small(V(96,784),1,"Entra adesso",E.iron)
	ink.draw.connect(func():
		para("La squadra può ancora crescere, ma dalle 8:00 cresce anche lui. Alle 20:00 arriva da solo.",32,V(1190,942),640,E.paper,40)
		ln("A D  guarda     Invio  sceglie     Esc  non ancora",28,V(60,1046),E.bright))
	numbers(640, [["Vita","2250","3000"],["Colpi","85%","100%"]], E.paper)
	await done("ovB.png")
func semi():
	open(); band(); top("")
	var names = ["fire","water","earth"]; var said = ["Vapore con Acqua, Lava con Terra.","",""]
	for k in 3:
		var at = V(960+(k-1)*400.0, 846); var lit = k==0
		high.gem(at, 88 if lit else 60, ty(names[k]) if lit else Enamel.dimmed(ty(names[k])), 1.0, 10.0)
	ink.draw.connect(func():
		ln("Che segno gli lasci?",64,V(1864,82),E.bright,1.0)
		for k in 3: ln(load("res://data/types/%s.tres"%names[k]).display_name,50 if k==0 else 38,V(960+(k-1)*400.0,976),E.paper if k==0 else Color(0.7,0.68,0.76),0.5)
		ln("Il boss comincia il duello col segno Fuoco.",30,V(960,1026),E.paper,0.5))
	await done("ovC.png")
func go():
	root.size = Vector2i(1920,1080); root.transparent_bg = true; E = Enamel.CONFIG
	await entra(); await aspetta(); await semi(); quit()
