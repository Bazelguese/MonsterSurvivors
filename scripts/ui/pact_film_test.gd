extends "res://scripts/ui/card_scene_test.gd"
## Prova del patto girato dove si gioca (scenes/tests/test_pact_film.tscn; progetto in
## docs/superpowers/specs/2027-01-02-patto-dove-si-gioca-design.md): la partita vera, in mezzo all'orda.
## Dopo --: --quit-at-end; --in, --class, --squad, --stage, --place, --hour, --seed, --fight come test_card_scene;
## --elite=<inizio del file, per esempio lightning> la creatura, --room = c'è posto in riserva;
## con lo schermo finto --shots=<cartella> [--mounted] [--pages=prezzo,libera,lascia,mosse,passiva]; --tour da filmare.

var _pact: PactSystem
var _deal: PactScreen
var _returns: EliteReturn
var _film_of: PactFilm
var _id: int = -1


func _run() -> void:
	await _open()
	_pact = _main.get_node(^"PactSystem") as PactSystem
	_deal = _main.get_node(^"PactScreen") as PactScreen
	_returns = _main.get_node(^"EliteReturn") as EliteReturn
	_film_of = _scene.film()
	if not _shots.is_empty():
		await _shoot_pact()
	elif _has("--tour"):
		await _film_pact()
	else:
		for group: Array in [["prezzo", _price_checks], ["intero", _whole_checks], ["indietro", _back_checks], ["fretta", _hurry_deal_checks], ["riserva", _reserve_checks], ["passiva", _passive_checks], ["casi", _case_checks],
				["sella", _deal_saddle_checks], ["posti", _deal_spot_checks], ["scatti", _dash_checks], ["linee", _line_checks]]:
			if _only.is_empty() or _only.has(group[0]):
				print("--- %s" % group[0])
				await (group[1] as Callable).call()
		_check("nessun errore in tutta la prova, di script o del motore", _errors.count == 0 and _errors.engine == 0, _errors.told_all())
	OS.remove_logger(_errors)
	print("IL PATTO DOVE SI GIOCA (%s): %d controlli, %d sbagliati; errori %s" % [_where, _checks, _wrong, _errors.told_all()])
	if _has("--quit-at-end"):
		get_tree().quit(1 if _wrong > 0 else 0)


# --- Una creatura battuta ---

# L'élite di quell'elemento battuto lì accanto, piccolo e in attesa; il domatore gli sta vicino.
func _beat(element: String) -> bool:
	var kind: EnemyData = load("res://data/enemies/%s_elite.tres" % element) as EnemyData
	if not _horde.enemy_types.has(kind):
		return false
	kind.monster.rig_at(0)
	# Giocando può essersi aperta una mossa da imparare.
	(_main.get_node(^"MovesSystem") as MovesSystem)._pending.clear()
	if _time.sim_speed == 0.0:
		await _through()
	_horde.on_elite_requested(kind)
	var i: int = _horde._count - 1
	var right: Vector2 = _horde._screen_side()
	_horde._pos[i] = _here() + right * 2.2 + Vector2(right.y, -right.x) * 0.5
	_id = _horde._elite_id[i]
	await _frames(3)
	i = _index()
	_horde._set_hitter(AttackInfo.SOURCE_SQUAD, null)
	_horde._apply_damage(i, _horde._hp[i] * 40.0, 0, false, 1.0, false)
	_horde._set_hitter(AttackInfo.SOURCE_NONE, null)
	for n: int in 400:
		if _index() < 0 or _horde._return[_index()] == Horde.Return.DONE:
			break
		await get_tree().process_frame
		if _time.sim_speed == 0.0:
			await _through()
	await _frames(3)
	if _returns.figure_of(_id) == null:
		return false
	_horde._defeat_left[_index()] = 60.0
	var place: Vector2 = _returns.figure_of(_id).place()
	if place.distance_to(_here()) > 1.5:
		_tamer.on_start_drawn(place + place.direction_to(_here()) * 1.4)
	# Un nemico, o un luogo che spinge, può averlo mandato via: ci si riavvicina finché non ci resta.
	var steady: int = 0
	for n: int in 120:
		await get_tree().process_frame
		steady = steady + 1 if _pact.prompt_id() == _id else 0
		if steady > 3:
			break
		if _time.sim_speed == 0.0:
			await _through()
		if n % 20 == 19 and _returns.figure_of(_id) != null:
			_tamer.on_start_drawn(_returns.figure_of(_id).place() + Vector2(0.9, 0.4))
	return _pact.prompt_id() == _id


func _index() -> int:
	for i: int in _horde._count:
		if _horde._elite_id[i] == _id:
			return i
	return -1


func _here() -> Vector2:
	return Vector2(_tamer.global_position.x, _tamer.global_position.z)


func _set_room(has_room: bool) -> void:
	_pact._free = 1 if has_room else 0
	_deal._free = _pact._free


# Aspetta che le scritte ci siano.
func _until_ready() -> void:
	for n: int in 400:
		await get_tree().process_frame
		if _deal.is_ready_to_pick():
			return


# --- Il filmato ---

# Un patto intero, guardando ogni scelta; le righe TAGLIO dicono i fotogrammi buoni (con --write-movie).
func _film_pact() -> void:
	if _has("--mounted"):
		await _mount()
	for element: String in _option("elite", "lightning").split(","):
		if not await _beat(element):
			continue
		_set_room(_has("--room"))
		(_main.get_node(^"MovesSystem") as MovesSystem)._pending.clear()
		RenderingServer.render_loop_enabled = true
		var from: int = Engine.get_process_frames()
		await _seconds(0.8)
		await _key(KEY_E)
		for page: int in 4:
			if _deal.shown_page() == "":
				break
			await _until_ready()
			var is_moves: bool = _deal.shown_page() == "mosse"
			await _seconds(2.2)
			for k: int in mini(_deal.choice_count() - 1, 3 if is_moves else 4):
				await _key(KEY_D)
				await _seconds(2.0 if is_moves else 1.5)
			await _key(KEY_ENTER)
		await _seconds(2.6)
		print("TAGLIO %d %d" % [from, Engine.get_process_frames()])
		RenderingServer.render_loop_enabled = false
		await _through()


# --- Le foto ---

func _shoot_pact() -> void:
	var pages: PackedStringArray = _option("pages", "prezzo,libera,lascia,mosse").split(",")
	if _has("--mounted"):
		await _mount()
	for element: String in _option("elite", "lightning").split(","):
		if not await _beat(element):
			print("niente creatura: ", element)
			continue
		_set_room(_has("--room"))
		await _key(KEY_E)
		await _until_ready()
		if pages.has("prezzo"):
			for k: int in 3:
				await _frames(70)
				await _shot("%s_1_prezzo_%d" % [element, k])
				if k < 2:
					await _key(KEY_D)
		await _key(KEY_ENTER)
		if pages.has("libera"):
			for k: int in 5:
				await _frames(22)
				await _shot("%s_2_libera_%d" % [element, k])
		await _until_ready()
		for n: int in 3:
			var page: String = _deal.shown_page()
			if page == "":
				break
			if pages.has({"mostri": "lascia", "mosse": "mosse", "passive": "passiva"}[page]):
				for k: int in _deal.choice_count():
					if page == "mosse":
						for m: int in 300:
							if _scene.trial()._clock > 0.45 and _scene.trial()._clock < 0.6:
								break
							await get_tree().process_frame
					else:
						await _frames(60)
					await _shot("%s_3_%s_%d" % [element, page, k])
					if k < _deal.choice_count() - 1:
						await _key(KEY_D)
			await _key(KEY_ENTER)
			if page == "mostri" and pages.has("lascia"):
				await _frames(45)
				await _shot("%s_3_se_ne_va" % element)
			await _until_ready()
		await _frames(50)
		await _shot("%s_4_dopo" % element)
		await _frames(60)


# --- I controlli -----------------------------------------------------------------------------------

# Apre il patto con quella creatura. Falso se non c'è.
func _begin_deal(element: String, has_room: bool) -> bool:
	if not await _beat(element):
		_check("%s: la creatura aspetta" % element, false, _why_not())
		return false
	_set_room(has_room)
	# Chi è salito di livello combattendo avrebbe una mossa da imparare, che si aprirebbe prima (lo guarda "casi").
	(_main.get_node(^"MovesSystem") as MovesSystem)._pending.clear()
	await _key(KEY_E)
	return _pact.is_open()


func _why_not() -> String:
	var i: int = _index()
	return "élite %d al posto %d, figura %s, tempo %.2f, patto %d, domatore %s, %s, mossa \"%s\", evoluzione \"%s\", carte %d" % [_id, i, _returns.figure_of(_id) != null, _time.sim_speed, _pact.prompt_id(), _here().round(), _horde._pos[i].round() if i >= 0 else Vector2.INF,
			(_main.get_node(^"LearnMoveScreen") as LearnMoveScreen).shown_page(), (_main.get_node(^"EvolutionScreen") as EvolutionScreen).shown_page(), _screen.shown_cards().size()]


# La telecamera per count fotogrammi: la più svelta (unità e gradi al secondo).
func _follow(count: int, until_ready: bool = false) -> Vector2:
	var out: Vector2 = Vector2.ZERO
	var before: Transform3D = _camera.global_transform
	for n: int in count:
		await get_tree().process_frame
		var now: Transform3D = _camera.global_transform
		out.x = maxf(out.x, now.origin.distance_to(before.origin) / STEP)
		out.y = maxf(out.y, rad_to_deg(now.basis.get_rotation_quaternion().angle_to(before.basis.get_rotation_quaternion())) / STEP)
		before = now
		if until_ready and _deal.is_ready_to_pick():
			break
	return out


func _calm(named: String, speed: Vector2) -> void:
	_check("%s: la telecamera non fa stacchi" % named, speed.x < FASTEST and speed.y < FASTEST_TURN, "%.0f al secondo, %.0f gradi" % [speed.x, speed.y])


func _screen_of(at: Vector2, high: float = 0.0) -> Vector2:
	return _camera.unproject_position(TerrainData.ground(_camera.terrain, at, high)) / get_viewport().get_visible_rect().size * PactFilm.SCREEN


# Lo strappo passa dentro di lei, appena oltre l'occhio; lui è dall'altra parte; niente davanti a nessuno dei due.
func _look_at_price(named: String) -> void:
	var figure: ReturnFigure = _returns.figure_of(_id)
	var points: PackedVector2Array = _film_of.tear_points()
	_check("%s: lo schermo è strappato, fino in fondo" % named, points.size() == 6 and _film_of.tip() == 1.0 and (_main.get_node(^"PactTear") as PactTear).is_torn())
	if points.size() != 6:
		return
	var eye: Vector2 = _film_of.eye_on_screen()
	var cut: float = points[0].x - PactBackdrop.RIP[0].x + PactBackdrop.bend(eye.y)
	var size: Vector2 = _scene.shown_cast().size
	var right: Vector3 = _camera.global_basis.x
	var middle: Vector3 = TerrainData.ground(_camera.terrain, figure.place(), size.y * 0.5)
	var scale_now: Vector2 = PactFilm.SCREEN / get_viewport().get_visible_rect().size
	var left_end: float = _camera.unproject_position(middle - right * size.x * 0.5).x * scale_now.x
	var right_end: float = _camera.unproject_position(middle + right * size.x * 0.5).x * scale_now.x
	_check("%s: il suo occhio più grande è ancora rosso, e si vede" % named, eye.x < cut - 4.0 and eye.x > 30.0 and eye.y > FieldBoard.BAND and eye.y < 700.0, "occhio %s, strappo %.0f" % [eye.round(), cut])
	_check("%s: un pezzo di lei è già libero" % named, right_end - cut > 24.0 and cut > left_end, "da %.0f a %.0f, strappo %.0f" % [left_end, right_end, cut])
	var feet: Vector2 = _screen_of(_film_of.man())
	var head: Vector2 = _screen_of(_film_of.man(), 1.45)
	_check("%s: il domatore è dalla parte libera, intero" % named, feet.x > cut + 60.0 and feet.x < 1750.0 and head.y > 30.0 and feet.y < 800.0, "piedi %s, testa %s, strappo %.0f" % [feet.round(), head.round(), cut])
	_check("%s: è corrotta, con gli occhi aperti" % named, not figure.is_free() and figure.visible)
	_check("%s: la squadra non si vede" % named, _squad._views.all(func(view: Node3D) -> bool: return not view.visible))


func _blocked_now(at: Vector2, size: Vector2) -> float:
	var cast: CardCast = CardCast.new()
	cast.at = at
	cast.size = size
	return _covered(cast, CardScene.eye_of(_scene.goal()))


func _price_checks() -> void:
	if not await _begin_deal("lightning", false):
		return
	_check("le scritte aspettano la scena", not _deal.is_ready_to_pick() and _deal.shown_page() == "offerte" and _time.sim_speed == 0.0 and not _deal.board().visible)
	_check("la folla si vede ancora dappertutto", _film_of.tear_points().is_empty())
	_calm("si arriva", await _follow(200, true))
	_check("poi si strappa e si può scegliere", _film_of.beat() == PactFilm.Beat.PRICE and _deal.is_ready_to_pick())
	_calm("strappato", await _follow(60))
	_look_at_price("il primo prezzo")
	var hidden: PackedStringArray = PackedStringArray()
	for named: String in HIDDEN + PackedStringArray(["EliteBars"]):
		if named != "EliteReturn" and _main.get_node(NodePath(named)).get(&"visible"):
			hidden.append(named)
	_check("effetti, barre e segni non si vedono, e l'interfaccia nemmeno", hidden.is_empty() and not (_main.get_node(^"Hud") as CanvasLayer).visible, str(hidden))
	_check("il domatore tende la mano", _tamer._model.current_movement() == TamerModel.STOOP if _tamer._model.has_method(&"current_movement") else true)
	for k: int in 2:
		await _key(KEY_D)
		_calm("il prezzo %d" % (k + 2), await _follow(60))
		_look_at_price("il prezzo %d" % (k + 2))
	_check("si guarda il terzo", _deal.look() == 2 and _film_of.shown_look().index == 2)
	await _leave_deal()


# Rifiuta, o stringe: fino a quando si gioca.
func _leave_deal() -> void:
	for n: int in 6:
		if _deal.shown_page() in ["", "offerte"]:
			break
		await _key(KEY_ESCAPE)
		await _until_ready()
	if _deal.shown_page() != "":
		await _until_ready()
		await _key(KEY_ESCAPE)
	await _until_plays()
	await _gone()


# La creatura di prima se ne va, o arriva.
func _gone() -> void:
	if _index() >= 0 and _horde._purifying[_index()] == 0:
		_horde._defeat_left[_index()] = 0.01
	for n: int in 500:
		await get_tree().process_frame
		if _index() < 0 and _returns.leaving().is_empty() and _returns._figures.is_empty():
			break
	await _frames(20)


func _whole_checks() -> void:
	await _frames(40)
	var before: Array = _state()
	if not await _begin_deal("lightning", false):
		return
	before[3] = _here()
	await _until_ready()
	await _frames(40)
	var place: Vector2 = _returns.figure_of(_id).place()
	await _key(KEY_ENTER)
	var figure: ReturnFigure = _returns.figure_of(_id)
	_check("scelto il prezzo le scritte se ne vanno e lei si libera", not _deal.is_ready_to_pick() and figure.is_free() and _film_of.beat() == PactFilm.Beat.FREE and _deal.shown_page() == "mostri")
	_calm("si libera", await _follow(75))
	_check("compare il suo nome, e lo strappo se n'è andato", _deal.board().shown_word() == "Voltino" and _film_of.tear_points().is_empty(), _deal.board().shown_word())
	var out: PackedStringArray = PackedStringArray()
	for room: Rect2 in _deal.board().word_rooms():
		if not Rect2(0.0, 90.0, 1920.0, 900.0).encloses(room):
			out.append(str(room))
	_check("il nome sta nello schermo", out.is_empty(), str(out))
	_calm("si va dalla fila", await _follow(300, true))
	await _row_look(_deal.choice_count())
	await _key(KEY_D)
	await _follow(50)
	await _row_look(_deal.choice_count())
	await _key(KEY_ENTER)
	_check("chi si lascia se ne va nel buio, prima delle mosse", _film_of.beat() == PactFilm.Beat.LEAVE and _deal.shown_page() == "mosse" and not _deal.is_ready_to_pick())
	_calm("se ne va", await _follow(300, true))
	await _moves_look(place)
	await _key(KEY_ENTER)
	_check("stretto il patto la schermata se ne va", _deal.shown_page() == "" and not _pact.is_open() and not _scene.is_filming())
	var early: PackedStringArray = PackedStringArray()
	var waited: float = await _until_plays(early)
	_check("la telecamera torna e il gioco riparte", waited < 0.4 and _time.sim_speed > 0.0, "%.2f" % waited)
	_check("lei è rimasta libera", not is_instance_valid(figure) or figure.is_free())
	await _gone()
	await _frames(60)
	_check("è in squadra, al posto di chi è andato via", _squad.monsters[1].name_at(0) == "Voltino", _squad.monsters[1].name_at(0))
	_back_as_before(before)


# I clic che nessun pannello ha preso.
var _clicks: int = 0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		_clicks += 1


func _back_as_before(before: Array) -> void:
	_check("il domatore è dov'era, e la squadra si vede", (_state()[3] as Vector2).distance_to(before[3]) < 0.2 and (_tamer._model.position.length() < 0.05 or _tamer._model.is_seated()) and range(_squad.monsters.size()).all(func(i: int) -> bool: return _squad._is_out(i) or i == _squad._in_steed or _squad._views[i].visible or _squad._underground[i] == 1), str(_tamer._model.position))
	_check("orda, strappo e bande com'erano", float(_horde._material.get_shader_parameter(&"torn_tip")) == 0.0 and not (_main.get_node(^"PactTear") as PactTear).is_torn() and float(_horde._material.get_shader_parameter(&"icons_off")) == 0.0)
	# Un pannello rimasto aperto, anche se non si vede, si mangerebbe i clic della mira.
	_clicks = 0
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = get_viewport().get_visible_rect().size * 0.5
		get_viewport().push_input(click, true)
	_check("il mouse arriva al gioco: niente di invisibile davanti", _clicks == 1, str(_clicks))
	_check("l'interfaccia è tornata", (_main.get_node(^"Hud") as CanvasLayer).visible and (_main.get_node(^"EliteBars") as Node3D).visible)


# La fila: ognuno al suo posto, quello guardato in luce e intero, nessuno sopra un altro.
func _row_look(count: int) -> void:
	await _frames(50)
	var row: SquadRow = _squad._cards.row()
	var k: int = _deal.look()
	var who: PackedInt32Array = _film_of.shown_look().monsters
	_check("in fila ci sono tutti (%d), e si guarda %d" % [count, k + 1], row != null and row.spots().size() == count and row.lit() == k and who.size() == count)
	if row == null:
		return
	var i: int = who[k]
	var size: Vector2 = _squad._cards._size(i)
	var at: Vector2 = Vector2(_squad._views[i].global_position.x, _squad._views[i].global_position.z)
	var feet: Vector2 = _screen_of(at)
	var top: Vector2 = _screen_of(at, size.y)
	_check("quello guardato si vede intero", feet.x > 120.0 and feet.x < 1800.0 and top.y > 60.0 and feet.y < 790.0 and _squad._view_sprites[i].modulate.r > 0.9, "piedi %s, testa %s" % [feet.round(), top.round()])
	_check("gli altri sono al buio", range(count).all(func(n: int) -> bool: return n == k or _squad._view_sprites[who[n]].modulate.r < 0.5))
	var close: float = INF
	for n: int in count - 1:
		var gap: float = row.spots()[n].distance_to(row.spots()[n + 1]) - (_squad._cards._size(who[n]).x + _squad._cards._size(who[n + 1]).x) * 0.5
		close = minf(close, gap)
	_check("nessuno sta addosso a un altro", close > 0.2 or count < 2, "%.2f" % close)
	_check("la creatura non si vede, e il domatore nemmeno", not _returns.figure_of(_id).visible and _camera.is_position_behind(_tamer._model.global_position + Vector3.UP))
	_check("niente di solido davanti a lui", _blocked_now(at, size) < 0.3, "%.2f" % _blocked_now(at, size))


# Le mosse: le prova lei, col suo disegno, e prendendone altre prova quelle.
func _moves_look(place: Vector2) -> void:
	var figure: ReturnFigure = _returns.figure_of(_id)
	var seen: Dictionary[TechniqueData, bool] = {}
	var man: Vector2 = _scene.film().man()
	var moved: PackedStringArray = PackedStringArray()
	for k: int in _deal.choice_count():
		for n: int in 70:
			await get_tree().process_frame
			var off: float = Vector2(_tamer._model.global_position.x, _tamer._model.global_position.z).distance_to(man)
			if n > 20 and off > 0.01:
				moved.append("%s: di %.2f" % [_scene.trial().shown_move().display_name, off])
				break
		seen[_scene.trial().shown_move()] = true
		if k == 0:
			_check("la mossa la fa lei, dov'è", _scene.trial().is_on() and figure.visible and figure.is_free() and _scene.trial().aim()[0].distance_to(place) < 0.01)
		if k < _deal.choice_count() - 1:
			await _key(KEY_D)
	_check("il domatore resta dov'era, da una mossa all'altra", moved.is_empty(), str(moved))
	_check("si provano tutte le mosse d'inizio", seen.size() == _deal.choice_count() and seen.keys() == _deal.move_choices(), str(seen.size()))
	var ghost: AttackEffects = _main.get_node(^"AimGhost") as AttackEffects
	_check("il disegno della mossa si vede", ghost.visible)


# Tornando al prezzo non è successo niente; e rifiutando lei resta dov'era, ancora corrotta.
func _back_checks() -> void:
	if not await _begin_deal("fire", true):
		return
	var life: float = _horde._defeat_left[_index()]
	await _until_ready()
	await _key(KEY_2)
	_check("con un posto libero si passa alle mosse", _deal.shown_page() == "mosse")
	await _until_ready()
	await _frames(60)
	await _key(KEY_ESCAPE)
	_check("si torna al prezzo: è di nuovo corrotta", _deal.shown_page() == "offerte" and not _returns.figure_of(_id).is_free() and not _scene.trial().is_on())
	await _until_ready()
	await _frames(40)
	_look_at_price("tornando")
	await _key(KEY_ESCAPE)
	_check("rifiutato, la schermata se ne va", _deal.shown_page() == "")
	await _until_plays()
	var figure: ReturnFigure = _returns.figure_of(_id)
	_check("lei aspetta ancora, corrotta, col tempo che aveva", figure != null and figure.step_now() == ReturnFigure.Step.WAIT and not figure.is_free() and absf(_horde._defeat_left[_index()] - life) < 0.5, "%.1f e %.1f" % [life, _horde._defeat_left[_index()]])
	await _frames(40)
	_check("e si può riprovare", _pact.prompt_id() == _id)
	_back_as_before([null, null, null, _here()])
	await _gone()


# Chi ha fretta: ogni tasto fa finire la scena, e nessuno sceglie per sbaglio.
func _hurry_deal_checks() -> void:
	if not await _begin_deal("metal", false):
		return
	await _frames(20)
	await _key(KEY_1)
	_check("il primo tasto fa solo comparire le scritte", _deal.shown_page() == "offerte" and _deal.is_ready_to_pick() and _film_of.beat() == PactFilm.Beat.PRICE)
	await _key(KEY_1)
	_check("il secondo sceglie", _deal.shown_page() == "mostri")
	await _key(KEY_3)
	_check("mentre si libera un tasto fa solo finire", _deal.shown_page() == "mostri" and _deal.is_ready_to_pick() and _deal.board().shown_word() == "" and _returns.figure_of(_id).freed() == 1.0)
	await _frames(4)
	await _key(KEY_3)
	await _key(KEY_ENTER)
	_check("e così mentre quello se ne va", _deal.shown_page() == "mosse" and _deal.is_ready_to_pick())
	await _key(KEY_ENTER)
	_check("poi Invio stringe il patto", _deal.shown_page() == "" and not _pact.is_open())
	_calm("chi ha fretta", await _follow(60))
	_check("si gioca", _time.sim_speed > 0.0)
	await _gone()


# Con un posto in riserva il patto si stringe senza lasciare nessuno: a piedi, in sella, e salendo proprio allora.
func _reserve_checks() -> void:
	for way: String in ["a piedi", "in sella", "salendo", "scendendo"]:
		if way != "a piedi" and not _has_places():
			continue
		if way == "in sella":
			await _mount()
		if way == "salendo" or way == "scendendo":
			(_main.get_node(^"ZonesRide") as ZonesRide).dismount()
			if not await _beat("lightning"):
				continue
			_set_room(true)
			(_main.get_node(^"ZonesRide") as ZonesRide)._choose(1)
			await _frames(6)
			if way == "scendendo":
				# In terra nemica all'ultimo la salita si annulla: l'armatura l'aveva già raccolto, e lo sta posando.
				var ride: ZonesRide = _main.get_node(^"ZonesRide") as ZonesRide
				while ride._wanted >= 0:
					ride._hostile = true
					await get_tree().process_frame
				ride._hostile = false
				await _frames(int(_option("falling", "8")))
			(_main.get_node(^"MovesSystem") as MovesSystem)._pending.clear()
			await _key(KEY_E)
			_check("%s: il patto si apre" % way, _pact.is_open())
		elif not await _begin_deal("lightning", true):
			return
		var before: Array = [null, null, null, _here()]
		await _until_ready()
		await _key(KEY_1)
		await _until_ready()
		await _frames(90)
		await _key(KEY_ENTER)
		await _until_plays()
		_check("%s: con un posto in riserva il patto è stretto" % way, not _pact.is_open() and not _scene.is_filming())
		await _frames(90)
		_back_as_before(before)
		await _gone()


# La creatura rara: si sceglie anche la passiva.
func _passive_checks() -> void:
	# Solo la brughiera ha creature rare.
	if not _has_places() or not await _beat("air"):
		return
	_pact.on_choice_granted(_id)
	_set_room(true)
	# Chi sale di livello proprio ora proporrebbe prima la sua mossa (quel caso lo guarda "casi").
	(_main.get_node(^"MovesSystem") as MovesSystem)._pending.clear()
	await _key(KEY_E)
	await _until_ready()
	await _key(KEY_1)
	_check("dopo il prezzo la passiva", _deal.shown_page() == "passive", "pagina \"%s\", pronta %s" % [_deal.shown_page(), _deal.is_ready_to_pick()])
	await _until_ready()
	for k: int in 3:
		await _frames(50)
		var feet: Vector2 = _screen_of(_returns.figure_of(_id).place())
		var top: Vector2 = _screen_of(_returns.figure_of(_id).place(), _scene.shown_cast().size.y)
		_check("passiva %d: lei si vede, sopra le scritte" % (k + 1), feet.x > 300.0 and feet.x < 1600.0 and feet.y < 800.0 and top.y > 60.0, "%s %s" % [feet.round(), top.round()])
		if k < 2:
			await _key(KEY_D)
	await _key(KEY_ESCAPE)
	_check("Esc torna al prezzo", _deal.shown_page() == "offerte")
	await _leave_deal()


# Quello che capita insieme: una mossa da imparare già in attesa, una creatura che non c'è, la scena spenta.
func _case_checks() -> void:
	if not await _beat("nature"):
		return
	_set_room(true)
	var moves: MovesSystem = _main.get_node(^"MovesSystem") as MovesSystem
	var learn: LearnMoveScreen = _main.get_node(^"LearnMoveScreen") as LearnMoveScreen
	moves._pending.clear()
	moves._pending.append([0, load("res://data/moves/fire/flare.tres") as TechniqueData, false])
	await _key(KEY_E)
	_check("prima la mossa da imparare, e il patto aspetta sotto", learn.shown_page() != "" and _deal.shown_page() == "offerte" and not _film_of.is_on(), learn.shown_page())
	await _frames(70)
	_check("la prova chi la impara", _scene.trial().is_on() and _deal._screen.modulate.a == 0.0)
	await _key(KEY_3)
	_check("poi comincia il patto", learn.shown_page() == "" and _film_of.is_on() and _deal._screen.modulate.a == 1.0)
	_calm("dalla mossa al patto", await _follow(200, true))
	await _frames(40)
	_look_at_price("dopo la mossa")
	await _leave_deal()
	_pact.on_elite_defeated(9100, Vector2.ZERO, load("res://data/enemies/fire_elite.tres") as EnemyData, -1, 12.0)
	_pact._open(9100)
	_check("senza la creatura la schermata c'è subito, coi raggi", not _deal._filmed and _deal.board().visible and _deal.board().backdrop().visible and _deal.board().backdrop().is_torn() and not _scene.is_filming())
	await _frames(30)
	await _key(KEY_ESCAPE)
	await _frames(10)
	_check("e chiusa si gioca", _time.sim_speed > 0.0 and _deal.shown_page() == "")
	_pact.on_elite_removed(9100, Vector2.ZERO)


func _deal_saddle_checks() -> void:
	if not _has_places():
		return
	await _mount()
	var bard: ZonesBard = _main.get_node(^"ZonesBard") as ZonesBard
	var ridden: int = _squad._ridden
	if not await _begin_deal("earth", false):
		return
	await _until_ready()
	await _frames(40)
	_look_at_price("in sella")
	_check("il domatore si vede in piedi, e la bestia no", not _tamer._model.is_seated() and bard._aside)
	await _key(KEY_ENTER)
	await _until_ready()
	await _row_look(_deal.choice_count())
	await _leave_deal()
	await _frames(60)
	_check("poi è di nuovo in sella", _squad._ridden == ridden and _tamer._model.is_seated() and not bard._aside)


# In tanti posti della mappa: niente davanti a lei né a lui, e nessuno dentro una pietra.
func _deal_spot_checks() -> void:
	var covered: PackedStringArray = PackedStringArray()
	var spots: PackedVector2Array = _spots()
	var count: int = 0
	for at: Vector2 in spots:
		await _stand(at)
		_camera._look_turn = 53.0 * count
		_camera._turn = _camera._look_turn
		await _frames(4)
		if not await _begin_deal(["fire", "metal", "water", "earth"][count % 4], false):
			continue
		count += 1
		await _until_ready()
		await _frames(50)
		var size: Vector2 = _scene.shown_cast().size
		for one: Array in [["lei", _returns.figure_of(_id).place(), size], ["lui", _film_of.man(), Vector2(0.8, 1.7)]]:
			var share: float = _blocked_now(one[1], one[2])
			if share > 0.3:
				covered.append("%s %s %.1f" % [at.round(), one[0], share])
		await _key(KEY_ENTER)
		await _until_ready()
		await _frames(50)
		var hidden: int = 0
		for spot: Vector2 in _squad._cards.row().spots():
			hidden += 1 if _blocked_now(spot, Vector2(0.8, 0.8)) > 0.4 else 0
		if hidden > 1:
			covered.append("%s fila %d" % [at.round(), hidden])
		await _leave_deal()
	_check("in %d posti della mappa niente copre lei, lui e la fila" % count, covered.is_empty() and count > 3, str(covered))


# Chi scatta su per un pendio si deve vedere anche dove arriva: la tartaruga con Battering Ram, in tanti posti.
func _dash_checks() -> void:
	var out: PackedStringArray = PackedStringArray()
	var count: int = 0
	# --part=k/n: un pezzo dei posti.
	var part: PackedStringArray = _option("part", "1/1").split("/")
	var spots: PackedVector2Array = _spots()
	for k: int in range(int(part[0]) - 1, spots.size(), int(part[1])):
		var at: Vector2 = spots[k]
		await _stand(at)
		if not await _begin_deal("metal", true):
			continue
		await _until_ready()
		await _key(KEY_1)
		await _until_ready()
		await _frames(70)
		var aim: PackedVector2Array = _scene.trial().aim()
		var land: Vector2 = LaunchForecast.home_after(_scene.trial().shown_move(), aim[0], aim[1], aim[2])
		var feet: Vector2 = _screen_of(land)
		var head: Vector2 = _screen_of(land, _scene.shown_cast().size.y)
		count += int(land != aim[0])
		if feet.x < 20.0 or feet.x > 1900.0 or head.y < 30.0 or feet.y > 780.0:
			out.append("%s piedi %s testa %s dislivello %.1f" % [at.round(), feet.round(), head.round(), TerrainData.ground(_camera.terrain, land).y - TerrainData.ground(_camera.terrain, aim[0]).y])
		await _leave_deal()
	_check("in %d posti chi scatta si vede anche dove arriva" % count, out.is_empty() and count > 2, str(out))


# Ogni linea che in questa mappa può essere un élite (--part=k/n).
func _line_checks() -> void:
	var part: PackedStringArray = _option("part", "1/1").split("/")
	var all: PackedStringArray = PackedStringArray()
	for kind: EnemyData in _horde.enemy_types:
		if kind.elite and kind.monster != null and kind.resource_path != "" and not all.has(kind.resource_path.get_file().trim_suffix("_elite.tres")):
			all.append(kind.resource_path.get_file().trim_suffix("_elite.tres"))
	for k: int in all.size():
		if k % int(part[1]) != int(part[0]) - 1 or not await _begin_deal(all[k], true):
			continue
		await _until_ready()
		await _frames(50)
		_look_at_price(all[k])
		var wrong: PackedStringArray = _board_wrong()
		_check("%s: tutto si legge" % all[k], wrong.is_empty(), "; ".join(wrong))
		await _key(KEY_ENTER)
		await _frames(70)
		var out: bool = _deal.board().word_rooms().any(func(room: Rect2) -> bool: return not Rect2(0.0, 90.0, 1920.0, 930.0).encloses(room))
		_check("%s: il nome, \"%s\", sta nello schermo" % [all[k], _deal.board().shown_word()], not out and _deal.board().shown_word() != "")
		await _until_ready()
		await _leave_deal()


# Le scritte sono grandi abbastanza, stanno nello schermo e non si coprono.
func _board_wrong() -> PackedStringArray:
	return SlabChecks.pact_wrong(_deal)
