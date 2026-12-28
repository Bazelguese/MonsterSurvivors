extends SceneTree
# Bozze "le schermate nei luoghi veri": il posto fotografato nel motore, i pezzi di smalto sopra. Usa e getta.
const D = "/tmp/claude-0/s/199750628405/scratchpad/dk/"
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
func sartoria():
	open("r/g5.png")
	var sets = ALL.map(func(i): return load("res://data/tamer/sets/%s.tres" % i))
	var T = sets.map(func(s): return Enamel.tinted(s.color))
	var cur = 1; var ry = [262.0,376.0,490.0,604.0]; var rows = ["Tutto","Testa","Mani","Vestito"]
	for k in 4:
		var on = k==0; var at = V(1240 - k*36.0 - (26 if on else 0), ry[k]); var L = 1960-at.x
		slab(at, L, 90, T[cur], on)
		high.flat(quad(at+V(38,8), at+V(222,3), at+V(204,82), at+V(20,84)), E.ink)
	low.flat(quad(V(-20,886),V(1940,850),V(1940,1100),V(-20,1100)), E.ink)
	low.flat(quad(V(-20,880),V(1940,844),V(1940,850),V(-20,886)), E.paper)
	var spots = []; var x = 84.0
	for k in 13:
		var lit = k==cur; var r = 100.0 if lit else 60.0
		if lit: x += 40
		spots.append([V(x, 946.0 - x*0.018 + (-22 if lit else 10)), r]); x += 138.0 + (40 if lit else 0)
	for k in 13:
		low.rays(Enamel.diamond(spots[k][0], spots[k][1]+7), T[k] if k==cur else Enamel.dimmed(T[k]), spots[k][0], 0.1, spots[k][1], 7.0)
	high.gem(spots[cur][0]+V(0,-108), 18, E.charge, 1.0, 6.0)
	pic.draw.connect(func():
		for k in 13:
			var at = spots[k][0]; var r = spots[k][1]; var s = r*1.72; var R = Rect2(at.x-s*0.5, at.y-s*0.66, s, s); var q = r-3.0
			var poly = PackedVector2Array([V(at.x-q,R.position.y),V(at.x+q,R.position.y),V(at.x+q,at.y),V(at.x,at.y+q),V(at.x-q,at.y)]); var uv = PackedVector2Array()
			for p in poly: uv.append((p-R.position)/R.size)
			pic.draw_colored_polygon(poly, Color.WHITE if k==cur else Color(0.6,0.6,0.66), uv, sets[k].face))
	strip(1010, 716, 940, 104, E.ink)
	strip(1240, 44, 720, 118, E.ink)
	ink.draw.connect(func():
		ln("Cosa ti metti?",84,V(1290,130),E.paper)
		for k in 4:
			var on = k==0; var at = V(1240 - k*36.0 - (26 if on else 0), ry[k])
			ln(rows[k],38,at+V(48,58),E.bright if on else E.paper)
			ln(sets[cur].title,58 if on else 44,at+V(250,64 if on else 60),E.paper)
		para(sets[cur].phrase,32,V(1040,762),860,E.paper)
		ln("W S  tutto o un pezzo     A D  quale     N  a caso     Invio  va bene così",28,V(60,1064),E.bright))
	await done("1_guardaroba_sartoria.png")
func tag(at, n, name, what, tones, lit):
	var w = maxf(Enamel.wide(name, 62 if lit else 38), Enamel.wide(what, 28)) + (120 if lit else 92); var h = 116 if lit else 88
	if lit: slab(at, w, h, tones, true)
	else: high.flat(quad(at+V(14,4),at+V(w,0),at+V(w-16,h-4),at+V(0,h)), E.ink)
	num(at+V(6,h*0.46), n, lit, 42.0 if lit else 28.0)
	ink.draw.connect(func():
		ln(name, 62 if lit else 38, at+V(70 if lit else 52, 62 if lit else 42), E.paper)
		ln(what, 28 if lit else 26, at+V(72 if lit else 54, 100 if lit else 74), E.paper if lit else tones.tones[4]))
func segue():
	open("r/q1.png", Rect2(-60,-40,2040,1147.5))
	low.flat(quad(V(-20,800),V(1940,772),V(1940,1100),V(-20,1100)), E.ink)
	low.flat(quad(V(-20,794),V(1940,766),V(1940,772),V(-20,800)), E.paper)
	high.flat(quad(V(-20,-20),V(560,-20),V(524,122),V(-20,136)), E.ink)
	high.flat(quad(V(1610,-20),V(1940,-20),V(1940,92),V(1630,98)), E.ink)
	tag(V(210,668), 1, "Piumetea", "Aria, perimetro", ty("air"), false)
	tag(V(1440,650), 2, "Demonasso", "Corruzione, campo", ty("corruption"), false)
	tag(V(800,684), 3, "Gocciolo", "Acqua, attorno", ty("water"), true)
	var team = [["fire","furetto_mascherato"],["metal","tartaruga_cyborg"]]
	for k in 4:
		var at = V(1330+k*150, 1010)
		if k<2: low.rays(Enamel.diamond(at,58), ty(team[k][0]), at, 0.1, 58, 6.0)
		else: high.gem(at, 26, E.iron, 0.0, 6.0)
	var mates = team.map(func(t): return load("res://data/monsters/%s.tres" % t[1]))
	pic.draw.connect(func():
		for k in 2:
			var s = mates[k].stages[0]
			Enamel.face(pic, s.sprite, s.face_rect, V(1330+k*150, 1004), 68.0))
	ink.draw.connect(func():
		ln("Chi ti segue?",78,V(44,98),E.paper); ln("Posto 3 di 4",38,V(1664,58),E.bright)
		var y = para("Passiva: Angelo custode. Quando è pronta a salvare, nel Focus scegli tu chi protegge: te, o un compagno.",30,V(60,868),1000,E.paper)
		y = para("Firma: Transfix",30,V(60,y+4),1000,E.bright)
		para("Poi scegli 2 mosse fra: Bubble Guard, Ripple, Sea Spray, Water Jet, Assalto, Stuzzica.",30,V(60,y+4),1000,E.paper)
		para("Forte contro Fuoco e Metallo.",30,V(1290,852),600,E.paper); para("Debole a Terra e Fulmine.",30,V(1290,890),600,E.paper)
		ln("4  Cambiale, una volta",28,V(60,1060),E.bright))
	await done("2_chi_ti_segue_conca.png")
func titolo():
	open("r/t3.png")
	var w = EnamelWord.new(); w.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); P.add_child(w); w.say("Monster", V(1010,330), 190, ty("earth"), -0.03)
	var w2 = EnamelWord.new(); w2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); P.add_child(w2); w2.say("Survivors", V(1060,510), 190, ty("earth"), -0.03)
	var rows = ["Gioca","Entra nella cabina","Opzioni","Esci"]
	for k in 4:
		var on = k==0; var tall = 92 if on else 66; var y = [610.0,734.0,822.0,910.0][k]; var wide = Enamel.wide(rows[k], 62 if on else 42)+110
		if on: slab(V(1150,y), wide+60, tall, ty("earth"), true)
		else: strip(1150+k*8, y, wide, tall, E.ink, 4.0)
	num(V(1152,656),"",true,30.0)
	ink.draw.connect(func():
		for k in 4: ln(rows[k], 62 if k==0 else 42, V(1212+(0 if k==0 else k*8-10), [676.0,781.0,869.0,957.0][k]), E.paper))
	await done("3_titolo_conca.png")
func carte():
	open("evo/moor_2_0_scende_98.png", Rect2((0-945)*1.45+530,(0-520)*1.45+570,1920*1.45,1080*1.45), Color(0.86,0.86,0.92))
	high.flat(quad(V(1040,-20),V(1940,-20),V(1940,116),V(1066,132)), E.ink)
	high.flat(quad(V(-20,890),V(500,874),V(476,1004),V(-20,1010)), E.ink)
	var a = V(1080,196); high.flat(quad(a+V(0,-16),a+V(812,-28),a+V(790,316),a+V(-26,328)), E.paper); high.flat(quad(a+V(10,-4),a+V(800,-15),a+V(780,304),a+V(-14,315)), E.ink)
	var F = ty("fire"); high.plate(quad(a+V(24,10),a+V(786,0),a+V(772,116),a+V(8,124)),F,0.0,a,a+V(780,0),116,1.0)
	high.flat(quad(a+V(520,14),a+V(772,10),a+V(758,108),a+V(500,112)),E.ink)
	num(a+V(4,62),1,true,46.0)
	slab(V(1110,572),780,110,ty("nature"),false); num(V(1112,626),2,false)
	slab(V(1090,722),780,110,ty("water"),false); num(V(1092,776),3,false)
	ink.draw.connect(func():
		ln("Livello 4",86,V(1100,96),E.paper); ln("Mascardo",0,V(0,0),E.paper)
		ln("Scintillo",74,V(44,950),E.paper); ln("Fuoco, livello 3",30,V(48,988),E.bright)
		ln("Flame Lance",58,a+V(66,62),E.paper); ln("Più danno",30,a+V(68,100),E.paper)
		ln("17,5",38,a+V(610,86),E.paper,1.0); ln("21",68,a+V(740,88),E.bright,1.0)
		para("La lancia di fuoco fa il 20% di danno in più. È la seconda carta di questo tipo.",32,a+V(24,176),730,E.paper)
		ln("Potenziamento di Scintillo",32,a+V(24,286),E.bright)
		ln("Bramble Patch",48,V(1172,628),E.paper); ln("Germolo, dura 2 secondi in più",28,V(1174,664),E.paper)
		ln("Vita +12",48,V(1152,778),E.paper); ln("Gocciolo",28,V(1154,814),E.paper)
		ln("4  Rimescola, ne restano 2",32,V(1870,1030),E.bright,1.0))
	await done("4_carte_brughiera.png")
func tana():
	open("tana0/ingresso_02_2.jpg", Rect2(-40,-120,2000,1125))
	var C = ty("corruption")
	low.flat(quad(V(-20,790),V(1940,770),V(1940,1100),V(-20,1100)), E.ink)
	high.flat(quad(V(-20,-20),V(690,-20),V(650,128),V(-20,142)), E.ink)
	for k in 2:
		var on = k==0; var at = V(50,694) if on else V(1000,716); var w = 880 if on else 860; var h = 350 if on else 318
		if on: high.flat(quad(at+V(-8,-16),at+V(w+20,-26),at+V(w,h+8),at+V(-20,h+16)),E.paper)
		high.flat(quad(at+V(2,-4),at+V(w+8,-13),at+V(w-10,h-3),at+V(-8,h+4)),E.ink)
		high.plate(quad(at+V(16,10),at+V(w-6,2),at+V(w-16,94),at+V(6,100)),C if on else Enamel.dimmed(E.iron),0.0 if on else 6.0,at,at+V(w,0),92,1.0)
		num(at+V(4,54),k+1,on,42.0)
	ink.draw.connect(func():
		ln("La tana del boss",78,V(44,96),E.paper)
		for k in 2:
			var on = k==0; var at = V(50,694) if on else V(1000,716); var c = E.paper if on else Color(0.78,0.77,0.82)
			ln(["Entra adesso","Non ancora"][k],54,at+V(64,72),E.paper)
			ln(["Il boss adesso","Il boss alle 20:00"][k],32,at+V(836 if on else 816,64),E.paper,1.0)
			var y = para(["Lasci indietro 2 roccaforti da liberare. Prima fallo cadere nella tana, poi comincia il duello.","La squadra può ancora crescere, ma dalle 8:00 cresce anche lui."][k],30,at+V(22,150),480,c)
			if on: ln("Non si torna indietro.",32,V(at.x+22,y+10),Color(1,0.36,0.26))
			var r = at.x + (836 if on else 816)
			ln("Vita",30,V(r-290,at.y+178),c); ln(["2250","3000"][k],76,V(r,at.y+184),E.bright if on else c,1.0)
			ln("Colpi",30,V(r-290,at.y+262),c); ln(["85%","100%"][k],76,V(r,at.y+268),E.bright if on else c,1.0))
	await done("5_tana_vera.png")
