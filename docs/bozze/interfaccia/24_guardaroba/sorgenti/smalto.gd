extends SceneTree
# Bozza 3: smalto. Usa e getta.
const S = "/tmp/claude-0/s/199750628405/scratchpad/gb/"
const ALL = ["hood","raven","diver","stag","smith","miner","storm","scrap","healed","bees","straw","bell","heir"]
func _initialize(): go.call_deferred()
func ln(ink, t, size, at, col, turn := 0.0): Enamel.write(ink, at, t, size, col)
func go():
	root.size = Vector2i(1920,1080)
	for v in [["c1.png",0,1,[1,1,1],"s_fig_corvo_i"],["c2.png",1,2,[2,3,1],"s_fig_misto_i"]]:
		await one(v[0],v[1],v[2],v[3],v[4])
	quit()
func one(file, tab, cur, worn, fig):
	var P = Control.new(); P.size = Vector2(1920,1080); root.add_child(P)
	var E = Enamel.CONFIG
	var sets = ALL.map(func(i): return load("res://data/tamer/sets/%s.tres" % i))
	var hues = {"raven":Color("2f8fe0"),"diver":Color("12a58a"),"stag":Color("6fb52a"),"smith":Color("f0521c"),"miner":Color("e8921e"),"storm":Color("f2c81e"),"scrap":Color("c8452a"),"healed":Color("b9b2d0"),"bees":Color("ffab1a"),"straw":Color("d8a83a"),"bell":Color("c06a2c"),"heir":Color("e0b020"),"hood":Color("7d8a9c")}
	var T = ALL.map(func(i): return Enamel.tinted(hues[i]))
	var low = EnamelSheet.new(); var pic = Control.new(); var high = EnamelSheet.new(); var faces = Control.new(); var top = EnamelSheet.new(); var ink = Control.new()
	for c in [low,pic,high,faces,top,ink]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); P.add_child(c)
	var t = T[cur]
	low.begin()
	low.flat(PackedVector2Array([Vector2(-20,-20),Vector2(1940,-20),Vector2(1940,1100),Vector2(-20,1100)]), E.ink)
	low.flat(PackedVector2Array([Vector2(-20,-20),Vector2(1240,-20),Vector2(1010,420),Vector2(1070,452),Vector2(870,860),Vector2(-20,900)]), E.paper)
	low.rays(PackedVector2Array([Vector2(-60,-60),Vector2(1216,-60),Vector2(984,424),Vector2(1044,456),Vector2(852,842),Vector2(-60,880)]), t, Vector2(500,440), 0.08, 900.0, 0.0)
	low.commit()
	var tex = ImageTexture.create_from_image(Image.load_from_file(S+"c/"+fig+".png"))
	pic.draw.connect(func():
		var h = 1220.0; var w = h*tex.get_width()/tex.get_height()
		pic.draw_texture_rect(tex, Rect2(500-w*0.5+18, 40+18, w, h), false, Color(0.03,0.02,0.06,1.0))
		pic.draw_texture_rect(tex, Rect2(500-w*0.5, 40, w, h), false))
	# in basso: tutti i set, una fila di rombi coi ritratti
	high.begin()
	high.flat(PackedVector2Array([Vector2(-20,838),Vector2(1940,790),Vector2(1940,1100),Vector2(-20,1100)]), E.paper)
	high.flat(PackedVector2Array([Vector2(-20,852),Vector2(1940,804),Vector2(1940,1100),Vector2(-20,1100)]), E.ink)
	var spots = []
	var x = 78.0
	for k in 13:
		var lit = k == cur; var r = 112.0 if lit else 66.0
		if lit: x += 40
		spots.append([Vector2(x, 926.0 - x*0.0245 + (-14 if lit else 14)), r])
		x += 136.0 + (40 if lit else 0)
	for pass_ in 2:
		for k in 13:
			if (k==cur) != (pass_==1): continue
			var at = spots[k][0]; var r = spots[k][1]
			high.rays(Enamel.diamond(at+Vector2(6,8), r+9), Enamel.dimmed(T[k]), at, 0.1, 1.0, 0.0)
			high.rays(Enamel.diamond(at, r+7), T[k] if k==cur else Enamel.dimmed(T[k]), at, 0.1, r, 7.0)
	high.commit()
	faces.draw.connect(func():
		for pass_ in 2:
			for k in 13:
				if (k==cur) != (pass_==1): continue
				var at = spots[k][0]; var r = spots[k][1]; var s = r*1.72
				var R2 = Rect2(at.x-s*0.5, at.y-s*0.66, s, s); var q = r-3.0
				var poly = PackedVector2Array([Vector2(at.x-q,R2.position.y),Vector2(at.x+q,R2.position.y),Vector2(at.x+q,at.y),Vector2(at.x,at.y+q),Vector2(at.x-q,at.y)])
				var uv = PackedVector2Array()
				for p in poly: uv.append((p-R2.position)/R2.size)
				faces.draw_colored_polygon(poly, Color.WHITE if k==cur else Color(0.62,0.62,0.7), uv, sets[k].face))
	# a destra: cosa indossa, pezzo per pezzo
	top.begin()
	var rows = ["Tutto","Testa","Mani","Vestito"]
	var ry = [250.0, 368.0, 486.0, 604.0]
	for k in 4:
		var on = k == tab; var at = Vector2(1200 - k*50.0 + (-22 if on else 0), ry[k])
		var len = 1920 - at.x + 40
		var body = PackedVector2Array([at+Vector2(24,0), at+Vector2(len,-14), at+Vector2(len,86), at+Vector2(0,96)])
		var tone = T[cur] if k==0 else T[worn[k-1]]
		if k==0 and tab!=0: tone = Enamel.dimmed(T[0])
		top.flat(Enamel.shifted(body, Vector2(9,11)), E.shadow)
		if on: top.flat(PackedVector2Array([at+Vector2(8,-14), at+Vector2(len,-30), at+Vector2(len,102), at+Vector2(-18,110)]), E.paper)
		top.plate(body, tone if on or k>0 else Enamel.dimmed(T[0]), 0.0 if on else 6.0, at, at+Vector2(len,0), 96.0, 1.0)
		top.flat(PackedVector2Array([at+Vector2(24+18,8), at+Vector2(232,2), at+Vector2(212,88), at+Vector2(20,89)]), E.ink)
	for k in 13:
		if k in worn and k != cur:
			top.gem(spots[k][0]+Vector2(0,-74), 15, E.charge, 1.0, 5.0)
	top.gem(spots[cur][0]+Vector2(0,-118), 19, E.charge, 1.0, 6.0)
	top.commit()
	ink.draw.connect(func():
		ln(ink,"Cosa ti metti?",82,Vector2(1300,128),E.paper)
		for k in 4:
			var on = k == tab; var at = Vector2(1200 - k*50.0 + (-22 if on else 0), ry[k])
			ln(ink,rows[k],40,at+Vector2(48,60),E.bright if on else E.paper)
			var what = ("Mescolato" if worn[0]!=worn[1] or worn[1]!=worn[2] else sets[worn[0]].title) if k==0 else sets[worn[k-1]].title
			ln(ink,what,60 if on else 46,at+Vector2(262,68 if on else 62),E.paper)
		var phrase = sets[cur].phrase
		var y = 760.0
		for l in Enamel.wrapped(phrase, 32, 900): ln(ink,l,32,Vector2(980,y-6),E.paper); y += 36
		ln(ink,"W S  tutto o un pezzo     A D  quale     N  a caso     Invio  va bene così",30,Vector2(60,1058),E.bright))
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(S+file)
	P.queue_free(); await process_frame
