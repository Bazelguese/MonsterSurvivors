extends SceneTree
# Bozze "le schermate nei luoghi veri": il posto fotografato nel motore, i pezzi di smalto sopra. Usa e getta.
const D = "/tmp/claude-0/s/199750628405/scratchpad/hb/"
const ALL = ["hood","raven","diver","stag","smith","miner","storm","scrap","healed","bees","straw","bell","heir"]
var E; var low; var pic; var high; var ink; var P
func _initialize(): go.call_deferred()
func ty(n): return Enamel.element(load("res://data/types/%s.tres" % n))
func V(a,b): return Vector2(a,b)
func quad(a,b,c,d): return PackedVector2Array([a,b,c,d])
func strip(x,y,w,h,c, tilt=6.0): high.flat(quad(V(x,y+tilt),V(x+w,y),V(x+w-14,y+h-tilt),V(x-10,y+h)), c)
func ln(t,s,at,c,al=0.0): Enamel.write(ink, at, t, s, c, al)
func para(t,s,at,room,c,step=0.0):
	var y = at.y
	for l in Enamel.wrapped(t,s,room): ln(l,s,V(at.x,y),c); y += (step if step>0 else s*1.22)
	return y
func open(file, r := Rect2(0,0,1920,1080), dim := Color.WHITE):
	P = Control.new(); P.size = Vector2(1920,1080); root.add_child(P)
	var bg = TextureRect.new(); bg.texture = ImageTexture.create_from_image(Image.load_from_file(D+file)); bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.position = r.position; bg.size = r.size; bg.modulate = dim; P.add_child(bg)
	low = EnamelSheet.new(); pic = Control.new(); high = EnamelSheet.new(); ink = Control.new()
	for c in [low,pic,high,ink]: c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); P.add_child(c)
	low.begin(); high.begin()
func done(file):
	low.commit(); high.commit()
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(D+"out/"+file); P.queue_free(); await process_frame
func slab(at, w, h, tones, lit):
	var b = quad(at+V(22,0), at+V(w,-10), at+V(w-20,h-6), at+V(0,h))
	high.flat(Enamel.shifted(b, V(9,11)), E.shadow)
	if lit: high.flat(quad(at+V(10,-13), at+V(w+20,-25), at+V(w-6,h+8), at+V(-18,h+14)), E.paper)
	high.plate(b, tones if lit else Enamel.dimmed(tones), 0.0 if lit else 6.0, at, at+V(w,0), h, 1.0)
func num(at, n, lit, r=34.0):
	high.gem(at, r, E.charge if lit else E.iron, 1.0, 7.0)
	ink.draw.connect(func(): ln(str(n), int(r*1.15), at+V(-1,r*0.36), E.ink if lit else E.paper, 0.5))
func go():
	root.size = Vector2i(1920,1080); E = Enamel.CONFIG
	for f in OS.get_cmdline_user_args(): await call(f)
	quit()

const M = {"fuoco":["fire","furetto_mascherato"],"buio":["corruption","tasso_occhi"],"aria":["air","colibri_vortice"],"acqua":["water","medusa_ciclope"],"fulmine":["electric","lemure"],"terra":["earth","talpa_geode"]}
func face(k, at, r, lit):
	var t = ty(M[k][0]); low.rays(Enamel.diamond(at, r+7), t if lit else Enamel.dimmed(t), at, 0.1, r, 7.0)
	var s = load("res://data/monsters/%s.tres" % M[k][1]).stages[0]
	pic.draw.connect(func(): Enamel.face(pic, s.sprite, s.face_rect, at-V(0,6), r*1.17))
func frame(title, sub, team, n):
	low.flat(quad(V(-20,-20),V(1940,-20),V(1940,70),V(-20,84)), E.ink)
	for k in 4:
		var at = V(1500+k*112, 44)
		if k<team.size(): face(team[k], at+V(0,8), 44, true)
		else: high.gem(at, 20, E.iron, 0.0, 6.0)
	ink.draw.connect(func(): ln(title,46,V(48,56),E.paper); ln(sub,30,V(48+Enamel.wide(title,46)+28,54),E.bright))
func scelta():
	open("c1.png"); frame("Chi ti segue?","Posto 2 di 4",["terra"],1)
	low.flat(quad(V(-20,1002),V(1940,986),V(1940,1100),V(-20,1100)), E.ink)
	var T = ty("fire"); var m = load("res://data/monsters/furetto_mascherato.tres"); var p = m.passives[0]
	slab(V(850,232), 1120, 176, T, true)
	high.flat(quad(V(906,470),V(1940,446),V(1940,690),V(888,708)), E.ink)
	high.flat(quad(V(1010,752),V(1940,736),V(1940,868),V(990,880)), E.ink)
	face("buio", V(470,905), 58, false); face("fuoco", V(640,888), 88, true); face("aria", V(810,905), 58, false)
	high.gem(V(640,984), 16, E.charge, 1.0, 6.0)
	ink.draw.connect(func():
		ln("Scintillo",132,V(912,352),E.paper)
		ln("Fuoco, campo",40,V(1560,346),E.paper)
		var y = para("Combatte così: "+m.pitch,32,V(930,524),940,E.paper)
		y = para(p.display_name+": "+p.description,30,V(926,y+14),940,E.paper)
		para("Forte contro Natura, Aria, Metallo. Debole a Acqua, Terra.",30,V(922,y+14),940,E.bright)
		ln("Poi scegli 2 mosse fra 6",32,V(1040,800),E.bright); ln("Le vedi provare qui, una per una",30,V(1036,842),E.paper)
		ln("A D  vai da un altro     Invio  viene con te     4  cambia tutte e tre     Esc  cambia il primo",28,V(60,1052),E.bright))
	await done("scelta.png")
func mosse(bg, cur, what, lines, file):
	open(bg); frame("Le mosse di Gocciolo","Scegline 2",["terra","acqua"],2)
	low.flat(quad(V(-20,884),V(1940,862),V(1940,1100),V(-20,1100)), E.ink)
	var N = ["Bubble Guard","Ripple","Sea Spray","Water Jet","Assalto","Stuzzica"]; var K = ["Q","E","R","F","T","Y"]; var got = [0]
	var T = ty("water"); var y = 150.0; var at = []
	for k in 6:
		var on = k==cur; var h = 128.0 if on else 70.0; var x = 1200.0-k*14.0-(90 if on else 0)
		at.append(V(x,y)); slab(V(x,y), 1960-x, h, T if (on or k in got) else E.iron, on)
		high.gem(V(x+14,y+h*0.5-3), 46 if on else 32, E.charge if (on or k in got) else E.iron, 1.0, 6.0); y += h+ (40 if on else 24)
	ink.draw.connect(func():
		for k in 6:
			var on = k==cur; ln(K[k],52 if on else 36,at[k]+V(13,(78 if on else 45)),E.ink if (on or k in got) else E.paper,0.5)
			ln(N[k],70 if on else 38,at[k]+V(82 if on else 62,74 if on else 47),E.paper)
			if on: ln(what,30,at[k]+V(84,108),E.paper)
			if k in got and not on: ln("presa",30,at[k]+V(480,46),E.bright)
		var yy = 926.0
		for l in lines: ln(l[0],30,V(60,yy),E.bright if l[1] else E.paper); yy += 38
		ln("W S  guardala provare     Q E R F T Y  prendila o lasciala     Invio  entra     Esc  torna a scegliere",28,V(60,1056),E.bright))
	await done(file)
func m1(): await mosse("c2.png",1,"danno 5     ricarica 7 s",[["Un anello d'acqua tutto attorno a sé. Il segno vale per due reazioni, la seconda a metà.",false],["Nel duello: un colpo piccolo che bagna a fondo.",true]],"mosse_1.png")
func m2(): await mosse("c3.png",3,"danno 8     ricarica 6 s",[["Un getto lungo e dritto: molto più forte su chi è rallentato o stordito.",false],["Nel duello: se il boss è già rallentato fa molto più male.",true]],"mosse_2.png")
