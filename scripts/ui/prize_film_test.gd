extends "res://scripts/ui/card_scene_test.gd"
## Prova dei premi delle roccaforti girati accanto alla loro luce (scenes/tests/test_prize_film.tscn; progetto in
## docs/superpowers/specs/2027-01-02-premi-dove-si-gioca-design.md): la partita vera, in una roccaforte.
## Dopo --: --quit-at-end; --in=moor|wood, --class, --squad, --stage, --place, --hour, --seed, --fight, --code come
## test_card_scene; --only=<gruppi> fra evolve, mosse, pieno, posto, livelli, torna, fretta, terra, riserva, sella,
## posti, linee (con --part=k/n);
## con lo schermo finto --shots=<cartella> [--mounted] [--kinds=evolution,moves,place]; --tour da filmare.

var _prizes: ZonesPrizes
var _gifts: ZonesPrizeScreen
var _film_of: PrizeFilm
var _light: PrizeLight
var _evolutions: EvolutionScene


func _run() -> void:
	if not _options.has("in"):
		_where = "moor"
	await _open()
	_prizes = _main.get_node(^"ZonesPrizes") as ZonesPrizes
	_gifts = _main.get_node(^"ZonesPrizeScreen") as ZonesPrizeScreen
	_film_of = _scene.gift()
	_light = _main.get_node(^"PrizeLight") as PrizeLight
	_evolutions = _main.get_node(^"EvolutionScene") as EvolutionScene
	if not _shots.is_empty():
		await _shoot_prizes()
	elif _has("--tour"):
		await _film_prizes()
	else:
		for group: Array in [["evolve", _evolve_checks], ["mosse", _move_checks], ["pieno", _full_checks], ["posto", _seat_checks], ["livelli", _level_checks], ["torna", _back_checks], ["fretta", _hurry_gift_checks],
				["riserva", _reserve_checks], ["sella", _mounted_checks], ["posti", _light_spot_checks], ["linee", _line_checks], ["terra", _fallen_checks]]:
			if _only.is_empty() or _only.has(group[0]):
				print("--- %s" % group[0])
				await (group[1] as Callable).call()
		_check("nessun errore in tutta la prova, di script o del motore", _errors.count == 0 and _errors.engine == 0, _errors.told_all())
	OS.remove_logger(_errors)
	print("I PREMI ACCANTO ALLA LUCE (%s): %d controlli, %d sbagliati; errori %s" % [_where, _checks, _wrong, _errors.told_all()])
	if _has("--quit-at-end"):
		get_tree().quit(1 if _wrong > 0 else 0)


# --- Un premio acceso ---

func _here() -> Vector2:
	return Vector2(_tamer.global_position.x, _tamer.global_position.z)


# In quella roccaforte, libera, si accende quel premio; il domatore gli sta accanto.
func _light_up(kind: String, place: int, off: Vector2 = Vector2(0.0, 1.8)) -> bool:
	(_main.get_node(^"MovesSystem") as MovesSystem)._pending.clear()
	if _time.sim_speed == 0.0:
		await _through()
	var config: ZonesConfig = _prizes.config
	config.strongholds[place].prize = load("res://data/zones_spike/prize_%s.tres" % kind) as ZonesPrizeData
	(_main.get_node(^"ZonesObstacles") as ZonesObstacles).on_stronghold_freed(place)
	_prizes._states[place] = ZonesPrizes.State.DARK
	_prizes.on_guardian_settled(place)
	var at: Vector2 = _prizes.spot(place) + off
	await _stand(at if _tamer.map_shape == null else _tamer.map_shape.nearest_free(at, false))
	for n: int in 200:
		await get_tree().process_frame
		if _prizes._prompt == place:
			return true
		if _time.sim_speed == 0.0:
			await _through()
	print("niente premio: ", _prizes._prompt, " ", _prizes._scene, " ", _prizes._choosing, " ", _prizes._pact_near)
	return false


func _begin_gift(kind: String, place: int = 0) -> bool:
	if not await _light_up(kind, place):
		_check("%s: il premio si può prendere" % kind, false)
		return false
	(_main.get_node(^"MovesSystem") as MovesSystem)._pending.clear()
	await _key(KEY_E)
	return _gifts.page() != ZonesPrizeScreen.Page.CLOSED


func _until_ready() -> void:
	for n: int in 300:
		if _gifts.is_ready_to_pick():
			return
		await get_tree().process_frame


# Fino a quando si gioca, rispondendo all'evoluzione o alla mossa che si apre.
func _finish_gift() -> void:
	await _through()


# --- Foto e filmato ---

func _shoot_prizes() -> void:
	if _has("--mounted"):
		await _mount()
	var place: int = int(_option("place", "0"))
	for i: int in _squad.monsters.size():
		_squad.set_stage(i, int(_option("stage", "0")))
	for kind: String in _option("kinds", "evolution,moves,place").split(","):
		if kind == "place" or _has("--reserve"):
			for n: int in 2:
				await _key(KEY_F8)
				await _frames(40)
				await _through()
		if not await _light_up(kind, place):
			continue
		var tag: String = "%s_%d_%s" % [_where, place, kind]
		await _frames(30)
		await _shot(tag + "_0_prima")
		(_main.get_node(^"MovesSystem") as MovesSystem)._pending.clear()
		await _key(KEY_E)
		await _frames(24)
		await _shot(tag + "_0_arriva")
		await _until_ready()
		for k: int in _gifts.choice_count():
			await _frames(75)
			await _shot("%s_1_%d" % [tag, k])
			if k < _gifts.choice_count() - 1:
				await _key(KEY_D)
		await _key(KEY_1)
		if kind == "moves":
			await _frames(5)
			for k: int in _gifts.choice_count():
				for m: int in 300:
					if _scene.trial()._clock > 0.45 and _scene.trial()._clock < 0.6:
						break
					await get_tree().process_frame
				await _shot("%s_2_%d" % [tag, k])
				if k < _gifts.choice_count() - 1:
					await _key(KEY_D)
			await _key(KEY_1)
		for k: int in 5:
			await _frames(9)
			await _shot("%s_3_%d" % [tag, k])
		await _frames(90)
		await _shot(tag + "_4_dopo")
		await _through()


func _film_prizes() -> void:
	if _has("--mounted"):
		await _mount()
	var place: int = int(_option("place", "0"))
	for i: int in _squad.monsters.size():
		_squad.set_stage(i, int(_option("stage", "0")))
	for kind: String in _option("kinds", "evolution,moves,place").split(","):
		if kind == "place" or _has("--reserve"):
			for n: int in 2:
				await _key(KEY_F8)
				await _frames(40)
				await _through()
		if not await _light_up(kind, place):
			continue
		await _frames(60)
		(_main.get_node(^"MovesSystem") as MovesSystem)._pending.clear()
		RenderingServer.render_loop_enabled = true
		var from: int = Engine.get_process_frames()
		await _seconds(0.8)
		await _key(KEY_E)
		await _until_ready()
		await _seconds(2.4)
		for k: int in _gifts.choice_count() - 1:
			await _key(KEY_D)
			await _seconds(1.9)
		await _key(KEY_2 if kind != "place" else KEY_1)
		if kind == "moves":
			await _seconds(4.0)
			for k: int in mini(_gifts.choice_count() - 1, 2):
				await _key(KEY_D)
				await _seconds(3.0)
			await _key(KEY_ENTER)
		await _seconds(7.5 if kind == "evolution" else 4.0)
		print("TAGLIO %d %d" % [from, Engine.get_process_frames()])
		RenderingServer.render_loop_enabled = false
		await _through()
		place += 1


# --- I controlli ---

# La telecamera per count fotogrammi: la più svelta (unità e gradi al secondo).
func _follow(count: int, stop: Callable = Callable()) -> Vector2:
	var out: Vector2 = Vector2.ZERO
	var before: Transform3D = _camera.global_transform
	for n: int in count:
		await get_tree().process_frame
		var now: Transform3D = _camera.global_transform
		out.x = maxf(out.x, now.origin.distance_to(before.origin) / STEP)
		out.y = maxf(out.y, rad_to_deg(now.basis.get_rotation_quaternion().angle_to(before.basis.get_rotation_quaternion())) / STEP)
		before = now
		if stop.is_valid() and stop.call():
			break
	return out


func _calm(named: String, speed: Vector2) -> void:
	_check("%s: la telecamera non fa stacchi" % named, speed.x < FASTEST and speed.y < FASTEST_TURN, "%.0f al secondo, %.0f gradi" % [speed.x, speed.y])


func _screen_of(at: Vector2, high: float = 0.0) -> Vector2:
	return _camera.unproject_position(TerrainData.ground(_camera.terrain, at, high)) / get_viewport().get_visible_rect().size * PactFilm.SCREEN


func _seen_at(i: int) -> Vector2:
	return Vector2(_squad._views[i].global_position.x, _squad._views[i].global_position.z)


func _man_now() -> Vector2:
	return Vector2(_tamer._model.global_position.x, _tamer._model.global_position.z)


func _solid_before(at: Vector2, size: Vector2) -> float:
	var cast: CardCast = CardCast.new()
	cast.at = at
	cast.size = size
	return _covered(cast, CardScene.eye_of(_scene.goal()))


# Chi si guarda è davanti, intero e in luce; il domatore a sinistra; gli altri dietro, al buio; niente in mezzo. Quello
# che non va (vuoto = tutto bene).
func _wrong_now() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var look: PrizeLook = _film_of.shown_look()
	var home: Vector2 = _screen_of(_film_of.home())
	var man: Vector2 = _screen_of(_film_of.man())
	var head: Vector2 = _screen_of(_film_of.man(), 1.5)
	if _man_now().distance_to(_film_of.man()) > 0.05:
		out.append("il domatore non è al suo posto")
	if man.x < 60.0 or man.x > home.x - 120.0 or man.y > 830.0 or head.y < 90.0:
		out.append("il domatore esce (%s, testa %s, luce %s)" % [man.round(), head.round(), home.round()])
	if home.x < 500.0 or home.x > 1250.0:
		out.append("la luce è a %.0f" % home.x)
	if look.monster >= 0:
		var i: int = look.monster
		var size: Vector2 = _squad._cards._size(i)
		var feet: Vector2 = _screen_of(_seen_at(i))
		var top: Vector2 = _screen_of(_seen_at(i), size.y)
		var right: Vector3 = _camera.global_basis.x
		var side: float = _camera.unproject_position(TerrainData.ground(_camera.terrain, _seen_at(i), size.y * 0.5) - right * size.x * 0.5).x / get_viewport().get_visible_rect().size.x * 1920.0
		if _seen_at(i).distance_to(_film_of.front_of(i)) > 0.05:
			out.append("%d non è davanti (%.1f)" % [i, _seen_at(i).distance_to(_film_of.front_of(i))])
		if side < home.x or feet.x > 1900.0 or feet.y > 800.0 or top.y < 84.0:
			out.append("%d esce (%s, testa %s, da %.0f)" % [i, feet.round(), top.round(), side])
		if not _squad._views[i].visible or (look.can and _squad._view_sprites[i].modulate.r < 0.95) or (not look.can and _squad._view_sprites[i].modulate.r > 0.7):
			out.append("%d non è in luce come deve (%s)" % [i, _squad._view_sprites[i].modulate])
		if _solid_before(_seen_at(i), size) > 0.3:
			out.append("qualcosa davanti a %d (%.2f)" % [i, _solid_before(_seen_at(i), size)])
	if _solid_before(_film_of.man(), Vector2(0.7, 1.6)) > 0.34:
		out.append("qualcosa davanti al domatore (%.2f)" % _solid_before(_film_of.man(), Vector2(0.7, 1.6)))
	var toward: Vector2 = CameraConfig.turn_ground(Vector2.DOWN, _scene.goal().turn)
	for i: int in _squad.monsters.size():
		if i != look.monster and ((_seen_at(i) - _film_of.home()).dot(toward) > -1.5 or not _squad._views[i].visible or _squad._view_sprites[i].modulate.r > 0.5):
			out.append("%d non aspetta dietro" % i)
	return out


func _words_wrong() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var texts: Array[Array] = _gifts.board().texts()
	for k: int in texts.size():
		var rect: Rect2 = EnamelBoard.text_rect(texts[k])
		if texts[k][1] < Enamel.CONFIG.smallest or not Rect2(20.0, 600.0, 1880.0, 474.0).encloses(rect):
			out.append("\"%s\" %d %s" % [texts[k][0], texts[k][1], rect])
		for n: int in k:
			if EnamelBoard.text_rect(texts[n]).grow(-3.0).intersects(rect.grow(-3.0)):
				out.append("\"%s\" sopra \"%s\"" % [texts[k][0], texts[n][0]])
	return out


# Ogni scelta della pagina "chi": chi viene avanti, chi si vede nella luce.
func _look_at_all(named: String) -> void:
	# Si comincia dal primo che si può scegliere.
	var first: int = _gifts.look()
	for n: int in _gifts.choice_count():
		var k: int = posmod(first + n, _gifts.choice_count())
		if n > 0:
			await _key(KEY_D)
		_calm("%s, %d" % [named, k + 1], await _follow(70))
		var look: PrizeLook = _film_of.shown_look()
		var wrong: PackedStringArray = _wrong_now()
		_check("%s, %d: tutto al suo posto" % [named, k + 1], _gifts.look() == k and wrong.is_empty(), "; ".join(wrong))
		_check("%s, %d: si legge tutto" % [named, k + 1], _words_wrong().is_empty(), "; ".join(_words_wrong()))
		if look.ghost_stage >= 0:
			_check("%s, %d: nella luce si vede lui%s" % [named, k + 1, " com'è dopo" if look.ghost_stage > look.stage else ""], _light.shown_rig() == look.line.rig_at(look.ghost_stage) and _light.shown_size().y < 2.6, "%s %s" % [_light.shown_rig(), _light.shown_size()])
		else:
			_check("%s, %d: nella luce non c'è nessuno" % [named, k + 1], _light.shown_rig() == null)


func _evolve_checks() -> void:
	if not await _light_up("evolution", 0):
		return
	(_main.get_node(^"MovesSystem") as MovesSystem)._pending.clear()
	var base: float = _camera._turn
	await _key(KEY_E)
	_check("le scritte aspettano la scena, a gioco fermo", _gifts.page() == ZonesPrizeScreen.Page.WHO and not _gifts.is_ready_to_pick() and not _gifts.board().visible and _time.sim_speed == 0.0)
	_calm("si arriva", await _follow(200, _gifts.is_ready_to_pick))
	_check("l'interfaccia non si vede", not (_main.get_node(^"Hud") as CanvasLayer).visible)
	await _look_at_all("chi evolve")
	await _key(KEY_2)
	_check("scelto: le scritte se ne vanno, la luce va da lui e il premio non è ancora dato", _gifts.page() == ZonesPrizeScreen.Page.CLOSED and _gifts.is_giving() and _film_of.beat() == PrizeFilm.Beat.GIVE and _prizes.state_of(0) == ZonesPrizes.State.LIT)
	_calm("la luce va da lui", await _follow(200, func() -> bool: return _evolutions.is_playing()))
	var at: Vector2 = _film_of.front_of(1)
	_check("l'evoluzione comincia da lì, lo stesso mostro, e il premio è preso", _evolutions.is_playing() and not _scene.is_filming() and _evolutions._cast.monster == 1 and _evolutions._cast.at.distance_to(at) < 0.3 and _prizes.state_of(0) == ZonesPrizes.State.TAKEN, "%s %s" % [_evolutions.is_playing(), _evolutions._cast.at - at if _evolutions._cast != null else Vector2.INF])
	_check("il domatore è rimasto dov'era", _here().distance_to(_film_of.man()) < 0.3 and _man_now().distance_to(_film_of.man()) < 0.3, "%s %s" % [_here() - _film_of.man(), _man_now() - _film_of.man()])
	_check("niente luci in giro", not _light.visible and not (_main.get_node(^"ZonesPrizeView") as Node3D).visible)
	_calm("comincia l'evoluzione", await _follow(60))
	await _finish_gift()
	await _frames(150)
	_check("è cresciuto, e si gioca", _squad._stage[1] == 1 and _time.sim_speed > 0.0)
	_check("si guarda dalla parte di prima", absf(angle_difference(deg_to_rad(base), deg_to_rad(_camera._turn))) < 0.05, "da %.0f a %.0f" % [base, _camera._turn])
	_back_to_play()


func _back_to_play() -> void:
	_check("tutto com'era: squadra, domatore, interfaccia", range(_squad.monsters.size()).all(func(i: int) -> bool: return _squad._is_out(i) != _squad._views[i].visible or i == _squad._in_steed or _squad._underground[i] == 1 or _squad._arriving[i] == 1) and (_man_now().distance_to(_here()) < 0.05 or _tamer._model.is_seated()) and (_main.get_node(^"Hud") as CanvasLayer).visible and not _light.visible and _squad._cards.circle() == null)


# Il posto per una mossa in più: se ne toglie una a chi li ha pieni.
func _make_room(i: int, room: bool) -> void:
	var moves: MovesSystem = _main.get_node(^"MovesSystem") as MovesSystem
	for n: int in 8:
		if room or moves._free_slots(i) <= 0:
			break
		moves.on_gift_moves_wanted()
		var next: Array = []
		moves.gift_moves_listed.connect(func(lost: Array, coming: Array) -> void: next.assign((lost[i] as Array) + (coming[i] as Array)), CONNECT_ONE_SHOT)
		moves.on_gift_moves_wanted()
		if next.is_empty():
			break
		moves.on_move_gifted(i, next[0])
		await _frames(3)
	moves._pending.clear()


func _move_checks() -> void:
	if not await _begin_gift("moves", 1):
		return
	await _until_ready()
	await _look_at_all("chi impara")
	await _key(KEY_1)
	_check("scelto chi, le sue mosse", _gifts.page() == ZonesPrizeScreen.Page.MOVE and _film_of.beat() == PrizeFilm.Beat.TRY and _gifts.choice_count() > 1)
	var man: Vector2 = _film_of.man()
	for k: int in _gifts.choice_count():
		if k > 0:
			await _key(KEY_D)
		_calm("mossa %d" % (k + 1), await _follow(70))
		var aim: PackedVector2Array = _scene.trial().aim()
		_check("mossa %d: la prova lui, accanto alla luce, e gli altri non si vedono" % (k + 1), _scene.trial().shown_move() == _gifts.moves()[k] and aim[0].distance_to(_film_of.front_of(0)) < 0.01 and _squad._views[0].visible and range(1, _squad.monsters.size()).all(func(i: int) -> bool: return not _squad._views[i].visible))
		_check("mossa %d: niente riempie lo schermo" % (k + 1), _walled() < 0.35, "%.2f" % _walled())
		_check("mossa %d: il domatore non si è mosso, e si legge tutto" % (k + 1), _man_now().distance_to(man) < 0.01 and _words_wrong().is_empty(), "%s; %s" % [_man_now() - man, "; ".join(_words_wrong())])
	await _key(KEY_ESCAPE)
	_calm("indietro", await _follow(80))
	var wrong: PackedStringArray = _wrong_now()
	_check("Esc torna a chi, e ci sono di nuovo tutti", _gifts.page() == ZonesPrizeScreen.Page.WHO and wrong.is_empty() and not _scene.trial().is_on(), "; ".join(wrong))
	await _key(KEY_1)
	await _frames(40)
	var move: TechniqueData = _gifts.moves()[0]
	await _key(KEY_1)
	_check("la luce va da lui", _film_of.beat() == PrizeFilm.Beat.GIVE and not _scene.trial().is_on())
	_calm("la luce va da lui", await _follow(300, func() -> bool: return not _scene.is_filming()))
	_check("la mossa è sua e il premio è preso", (_main.get_node(^"MovesSystem") as MovesSystem)._moves[0].has(move) and _prizes.state_of(1) == ZonesPrizes.State.TAKEN)
	_check("il gioco riparte subito", await _until_plays() < 0.4)
	await _frames(100)
	_back_to_play()


# Coi posti pieni: niente luce, si chiede quale lascia restando lì; e se rifiuta la luce resta accesa.
func _full_checks() -> void:
	if not await _light_up("moves", 2):
		return
	await _make_room(1, false)
	await _through()
	await _frames(60)
	for refuses: bool in [true, false]:
		if not await _begin_gift("moves", 2):
			return
		await _until_ready()
		await _key(KEY_2)
		await _frames(40)
		var move: TechniqueData = _gifts.moves()[0]
		var at: Vector2 = _film_of.front_of(1)
		await _key(KEY_1)
		var learn: LearnMoveScreen = _main.get_node(^"LearnMoveScreen") as LearnMoveScreen
		_calm("si passa a quale lascia", await _follow(60))
		_check("si chiede quale lascia, e la prova lì dov'è", learn.shown_page() != "" and _scene.trial().is_on() and _scene.trial().aim()[0].distance_to(at) < 0.3 and not _film_of.is_on() and not _light.visible, "%s %s" % [learn.shown_page(), _scene.trial().aim()[0] - at])
		_check("il premio non è ancora preso", _prizes.state_of(2) == ZonesPrizes.State.LIT)
		var moves: MovesSystem = _main.get_node(^"MovesSystem") as MovesSystem
		if refuses:
			moves.on_refuse_chosen()
		else:
			moves.on_replace_chosen((moves._moves[1] as Array).filter(func(one: TechniqueData) -> bool: return not _squad.monsters[1].is_signature(one))[0])
		_calm("si torna", await _follow(60))
		_check("rifiutata: la luce resta" if refuses else "presa: la mossa è sua", (_prizes.state_of(2) == ZonesPrizes.State.LIT) == refuses and (moves._moves[1] as Array).has(move) != refuses)
		await _through()
		await _frames(60)
		_back_to_play()


func _seat_checks() -> void:
	var reserve: ReserveSystem = _main.get_node(^"Reserve") as ReserveSystem
	if reserve._field_places >= 4:
		print("(qui in campo sono già in quattro: la prova è con --class=1)")
	await _key(KEY_F8)
	await _frames(60)
	await _through()
	var newest: int = _squad.monsters.size() - 1
	if not await _begin_gift("place", 0):
		return
	await _until_ready()
	for k: int in 2:
		if k > 0:
			await _key(KEY_D)
		_calm("posto %d" % (k + 1), await _follow(70))
		var wrong: PackedStringArray = _wrong_now()
		_check("posto %d: tutto al suo posto, e si legge" % (k + 1), wrong.is_empty() and _words_wrong().is_empty(), "; ".join(wrong + _words_wrong()))
		var ring: Vector2 = _screen_of(_film_of.glow().ring)
		_check("posto %d: il cerchio si vede" % (k + 1), ring.x > 900.0 and ring.x < 1860.0 and ring.y < 800.0 and _light._ring.visible, str(ring.round()))
	if not _gifts.can_pick(0):
		await _key(KEY_1)
		_check("in campo non si può più: non si prende", _gifts.page() == ZonesPrizeScreen.Page.PLACE)
		await _key(KEY_2)
		await _follow(200, func() -> bool: return not _scene.is_filming())
		_check("il posto è in riserva", reserve._places == 2 and _prizes.state_of(0) == ZonesPrizes.State.TAKEN)
	else:
		await _key(KEY_1)
		var front: Vector2 = _film_of.front_of(newest)
		_calm("entra", await _follow(300, func() -> bool: return not _scene.is_filming()))
		_check("il primo della riserva è in campo, dov'era il cerchio", reserve._field.has(newest) and _squad._views[newest].visible and _squad._world_positions[newest].distance_to(front) < 0.3, "%s" % [_squad._world_positions[newest] - front])
	await _until_plays()
	await _frames(100)
	_back_to_play()


# Sono già tutti all'ultimo stadio: due livelli a uno.
func _level_checks() -> void:
	if not await _light_up("evolution", 1):
		return
	_prizes.on_monster_stages_changed(PackedInt32Array(range(_squad.monsters.size()).map(func(_i: int) -> int: return 2)))
	await _key(KEY_E)
	await _until_ready()
	await _frames(60)
	_check("nessuno nella luce: si danno livelli", _light.shown_rig() == null and _gifts.facts()[0].sentence.contains("livelli"), _gifts.facts()[0].sentence)
	var gifted: Array = []
	_prizes.levels_gifted.connect(func(monster: int, count: int) -> void: gifted.append([monster, count]), CONNECT_ONE_SHOT)
	await _key(KEY_1)
	_calm("la luce va da lui", await _follow(300, func() -> bool: return not _scene.is_filming()))
	_check("i livelli sono suoi", gifted == [[0, _prizes.config.spare_levels]], str(gifted))
	_prizes.on_monster_stages_changed(_squad._stage)
	await _through()
	await _frames(60)
	_back_to_play()


# Più tardi: la luce resta, e non è cambiato niente.
func _back_checks() -> void:
	if not await _begin_gift("evolution", 1):
		return
	await _until_ready()
	await _frames(60)
	await _key(KEY_ESCAPE)
	_check("la schermata se ne va", _gifts.page() == ZonesPrizeScreen.Page.CLOSED and not _scene.is_filming() and not _light.visible)
	var early: PackedStringArray = PackedStringArray()
	_check("il gioco riparte subito", await _until_plays(early) < 0.4)
	_check("la luce resta", _prizes.state_of(1) == ZonesPrizes.State.LIT and (_main.get_node(^"ZonesPrizeView") as Node3D).visible)
	_calm("si torna su", await _follow(120))
	_back_to_play()
	_check("e si può riprendere", await _begin_gift("evolution", 1))
	await _until_ready()
	await _key(KEY_ESCAPE)
	await _through()


# Chi non vuole aspettare.
func _hurry_gift_checks() -> void:
	if not await _begin_gift("evolution", 1):
		return
	await _frames(20)
	await _key(KEY_1)
	_check("il primo tasto fa solo comparire le scritte", _gifts.is_ready_to_pick() and _gifts.page() == ZonesPrizeScreen.Page.WHO and _gifts.board().visible)
	await _key(KEY_3)
	await _frames(22)
	await _key(KEY_ENTER)
	await _frames(2)
	_check("un tasto mentre la luce va da lui la fa finire", _evolutions.is_playing() or (_main.get_node(^"EvolutionScreen") as EvolutionScreen).shown_page() != "", "dà %s, momento %d, evolve %d, in attesa %s, arriva %s, coda %s, livello %s" % [_gifts.is_giving(), _film_of.beat(), (_main.get_node(^"EvolutionSystem") as EvolutionSystem)._current, (_main.get_node(^"EvolutionSystem") as EvolutionSystem)._pending, (_main.get_node(^"EvolutionSystem") as EvolutionSystem)._traveling, (_main.get_node(^"EvolutionSystem") as EvolutionSystem)._queue_busy, (_main.get_node(^"EvolutionSystem") as EvolutionSystem)._level_up_active])
	_check("ed evolve chi si era scelto", (_main.get_node(^"EvolutionSystem") as EvolutionSystem)._current == 2)
	await _through()
	await _frames(60)
	_back_to_play()
	# Spenta: la schermata coi raggi, e le regole sono le stesse.
	_scene.plays = false
	if await _begin_gift("evolution", 2):
		await _frames(25)
		_check("senza scena ci sono i raggi, subito", _gifts.is_ready_to_pick() and not _gifts.board().is_filmed and _gifts.board().backdrop().visible and not _scene.is_filming())
		await _key(KEY_1)
		await _frames(3)
		_check("e il premio è dato subito", _gifts.page() == ZonesPrizeScreen.Page.CLOSED and not _gifts.is_giving() and _prizes.state_of(2) == ZonesPrizes.State.TAKEN)
		await _through()
	_scene.plays = true


# Con chi è in riserva: si vede anche lui, grigio, e non si prende.
func _reserve_checks() -> void:
	for n: int in 2:
		await _key(KEY_F8)
		await _frames(40)
		await _through()
	if not await _begin_gift("evolution", 3):
		return
	await _until_ready()
	await _look_at_all("con la riserva")
	var out: int = (_main.get_node(^"Reserve") as ReserveSystem)._reserve[0]
	_gifts.look_at_choice(out)
	_check("chi è in riserva lo dice", not _gifts.can_pick(out) and _gifts.items()[out].lines[0][0] == "In riserva", "%d %s" % [out, _gifts.items()[out].lines])
	await _key(KEY_ENTER)
	_check("e non si prende", _gifts.page() == ZonesPrizeScreen.Page.WHO and _gifts.is_ready_to_pick())
	await _key(KEY_ESCAPE)
	await _through()
	await _frames(40)
	_back_to_play()


func _mounted_checks() -> void:
	# In terra nemica si scenderebbe.
	(_main.get_node(^"ZonesWar") as ZonesWar)._free(2)
	await _mount()
	var ridden: int = _squad._ridden
	if not await _begin_gift("evolution", 2):
		return
	await _until_ready()
	_check("il domatore è in piedi, e la bestia non c'è", not _tamer._model.is_seated() and (_main.get_node(^"ZonesBard") as ZonesBard)._aside)
	await _look_at_all("in sella")
	await _key(KEY_ESCAPE)
	await _through()
	await _frames(60)
	_check("poi è di nuovo in sella", _squad._ridden == ridden and _tamer._model.is_seated() and not (_main.get_node(^"ZonesBard") as ZonesBard)._aside)
	if not await _begin_gift("evolution", 2):
		return
	await _until_ready()
	await _key(KEY_1 + ridden)
	_calm("evolve chi si cavalca", await _follow(200, func() -> bool: return _evolutions.is_playing()))
	_check("la sua scena comincia", _evolutions.is_playing() and _evolutions._cast.monster == ridden)
	await _through()
	_check("ed è cresciuto", _squad._stage[ridden] >= 1)


# Ogni roccaforte di questa partita (con un altro --code le altre).
func _light_spot_checks() -> void:
	var before: float = 0.0
	for place: int in _prizes.config.strongholds.size():
		_camera._look_turn = before
		_camera._turn = before
		before += 67.0
		if not await _begin_gift("moves", place):
			continue
		await _until_ready()
		var named: String = _prizes.config.strongholds[place].display_name
		for k: int in mini(_gifts.choice_count(), 2):
			if k > 0:
				await _key(KEY_D)
			await _frames(70)
			var wrong: PackedStringArray = _wrong_now()
			_check("%s, %d: tutto al suo posto" % [named, k + 1], wrong.is_empty(), "; ".join(wrong))
		await _key(KEY_1)
		await _frames(40)
		_check("%s: provando la mossa niente riempie lo schermo" % named, _scene.trial().is_on() and _walled() < 0.35, "%.2f" % _walled())
		await _key(KEY_ESCAPE)
		await _frames(5)
		await _key(KEY_ESCAPE)
		await _through()


# Ogni linea, a ogni stadio: ci sta, e chi è fatto di luce è lui.
func _line_checks() -> void:
	var part: PackedStringArray = _option("part", "1/1").split("/")
	var files: PackedStringArray = RosterLines.files()
	var mine: PackedStringArray = PackedStringArray()
	for k: int in files.size():
		if k % int(part[1]) == int(part[0]) - 1:
			mine.append(files[k])
	for from: int in range(0, mine.size(), _squad.monsters.size()):
		for i: int in _squad.monsters.size():
			_squad.replace_monster(i, load("res://data/monsters/%s.tres" % mine[(from + i) % mine.size()].get_file().get_basename()) as MonsterData, 1, null)
			_squad._arrive(i, Vector2.INF)
		for stage: int in 3:
			for i: int in _squad.monsters.size():
				_squad.set_stage(i, stage)
			await _frames(30)
			if not await _begin_gift("evolution" if stage < 2 else "moves", 0):
				continue
			await _until_ready()
			for k: int in _squad.monsters.size():
				if k > 0:
					await _key(KEY_D)
				await _frames(95)
				var wrong: PackedStringArray = _wrong_now() + _words_wrong()
				var look: PrizeLook = _film_of.shown_look()
				if _light.shown_rig() != look.line.rig_at(look.ghost_stage):
					wrong.append("nella luce non c'è lui")
				_check("%s allo stadio %d" % [_squad.monsters[k].name_at(stage), stage + 1], wrong.is_empty(), "; ".join(wrong))
			await _key(KEY_ESCAPE)
			await _until_plays()
			await _frames(40)


# Chi è a terra si vede steso, e può avere il premio lo stesso.
func _fallen_checks() -> void:
	var health: MonsterHealth = _main.get_node(^"MonsterHealth") as MonsterHealth
	health.monster_knocked_out.emit(0)
	_squad.on_monster_knocked_out(0)
	await _frames(60)
	if not await _begin_gift("moves", 3):
		return
	await _until_ready()
	await _look_at_all("uno a terra")
	_check("è ancora a terra", _squad._is_down(0))
	await _key(KEY_1)
	await _frames(60)
	_check("le mosse si guardano lo stesso", _scene.trial().is_on() and _squad._views[0].visible)
	await _key(KEY_1)
	_calm("il premio è suo", await _follow(300, func() -> bool: return not _scene.is_filming()))
	_check("e resta a terra", _squad._is_down(0) and _prizes.state_of(3) == ZonesPrizes.State.TAKEN)
	await _through()
