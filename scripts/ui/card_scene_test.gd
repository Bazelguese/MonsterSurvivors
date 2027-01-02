extends Node
## Prova delle carte del level-up girate dove si gioca (scenes/tests/test_card_scene.tscn; progetto in
## docs/superpowers/specs/2026-12-29-carte-dove-si-gioca-design.md): la partita vera, in mezzo all'orda.
## Dopo --: --quit-at-end; --in=arena|moor|canyon|wood; --class=0|1|2 (4, 2 o 3 mostri);
## --squad=<quattro nomi di mostri, da virgole> e --stage=0|1|2; --only=<gruppi separati da virgola> fra viste,
## ritorno, fretta, livelli, rimescola, altre, mossa, terra, sella (solo moor e wood), posti, boss
## (solo moor e wood: nella tana, attorno al gigante; --boss=<nome>, --free = come se il regista non sapesse che c'è);
## con lo schermo finto --shots=<cartella> fotografa ogni carta (--place=N il luogo della brughiera o del bosco, --at=x,z un punto, --mounted in
## sella, --hour=0|1|2), --tour gira il filmato (con --write-movie; le righe TAGLIO dicono i fotogrammi).

const SCENES: Dictionary[String, String] = {"arena": "res://scenes/main.tscn", "moor": "res://scenes/moor.tscn", "canyon": "res://scenes/tests/test_canyon_game.tscn", "wood": "res://scenes/wood.tscn"}
## I nodi che nella scena non si devono vedere.
const HIDDEN: PackedStringArray = ["MonsterBars", "TargetMarks", "AttackEffects", "VolumeEffects", "Projectiles", "HitEffects", "Pickups", "BrambleView", "BarrierView", "Summons", "LinkView", "EliteReturn"]
# Chi manda le cose solide che si aprono davanti a chi si guarda (parted_way).
const OPENING: PackedStringArray = ["Moor", "ZonesObstacleView"]
const STEP: float = 1.0 / 60.0
## Quanto si aspetta per vedere la telecamera arrivata.
const SETTLED: int = 80
## La telecamera non va più svelta di così (unità al secondo, gradi al secondo): di più sarebbe uno stacco.
const FASTEST: float = 75.0
const FASTEST_TURN: float = 420.0

var _main: Node
var _where: String = "arena"
var _only: PackedStringArray = PackedStringArray()
var _shots: String = ""
var _spot: String = ""
var _options: Dictionary[String, String] = {}
var _checks: int = 0
var _wrong: int = 0
var _errors: ScriptErrors = ScriptErrors.new()

var _tamer: Tamer
var _squad: Squad
var _time: TimeSystem
var _horde: Horde
var _camera: CameraRig
var _progression: ProgressionSystem
var _scene: CardScene
var _screen: LevelUpScreen
var _picked: Array[int] = []


func _ready() -> void:
	OS.add_logger(_errors)
	for arg: String in OS.get_cmdline_user_args():
		if arg.contains("="):
			_options[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	_where = _option("in", "arena")
	_shots = _option("shots", "")
	_spot = _option("at", "")
	if _options.has("only"):
		_only = _options["only"].split(",")
	_run.call_deferred()


func _run() -> void:
	await _open()
	if _has("--tour"):
		await _film()
	elif not _shots.is_empty() and not _only.has("boss"):
		await _shoot()
	else:
		for group: Array in [["viste", _view_checks], ["ritorno", _return_checks], ["fretta", _hurry_checks], ["livelli", _levels_checks], ["rimescola", _reroll_checks],
				["altre", _other_checks], ["mossa", _learn_checks], ["sella", _saddle_checks], ["posti", _place_checks], ["terra", _down_checks], ["boss", _boss_checks]]:
			if _only.is_empty() or _only.has(group[0]):
				print("--- %s" % group[0])
				await (group[1] as Callable).call()
		_check("nessun errore in tutta la prova, di script o del motore", _errors.count == 0 and _errors.engine == 0, _errors.told_all())
	OS.remove_logger(_errors)
	print("CARTE DOVE SI GIOCA (%s): %d controlli, %d sbagliati" % [_where, _checks, _wrong])
	if _has("--quit-at-end"):
		get_tree().quit(1 if _wrong > 0 else 0)


# --- La partita ---

func _open() -> void:
	seed(int(_option("seed", "7")))
	_main = (load(SCENES[_where]) as PackedScene).instantiate()
	if _has_places():
		(_main.get_node(^"SquadSelect") as ZonesSquadSelect).offers = false
		var draw: ZonesDraw = _main.get_node(^"ZonesDraw") as ZonesDraw
		draw.code = _option("code", "PROVA2")
		draw.with_events = false
		draw.with_storm = false
		draw.with_quarter = false
		draw.only_boss = load("res://data/bosses/%s.tres" % _option("boss", "coro")) as BossData
	add_child(_main)
	_tamer = _main.get_node(^"Tamer") as Tamer
	_squad = _main.get_node(^"Squad") as Squad
	_time = _main.get_node(^"TimeSystem") as TimeSystem
	_horde = _main.get_node(^"Horde") as Horde
	_camera = _main.get_node(^"CameraRig") as CameraRig
	_progression = _main.get_node(^"ProgressionSystem") as ProgressionSystem
	_scene = _main.get_node(^"CardScene") as CardScene
	_screen = _main.get_node(^"LevelUpScreen") as LevelUpScreen
	_screen.card_picked.connect(func(index: int) -> void: _picked.append(index))
	# Si disegna solo quello che serve; vuole --fixed-fps.
	RenderingServer.render_loop_enabled = false
	await _frames(5)
	var classes: Array[Key] = [KEY_X, KEY_Z, KEY_C]
	# X = Stratega, quattro mostri.
	await SquadKeys.play(self, [classes[int(_option("class", "0"))], KEY_1, KEY_4, KEY_6, KEY_8, KEY_ENTER, KEY_ENTER, KEY_ENTER])
	await _frames(20)
	if _options.has("squad"):
		var names: PackedStringArray = _options["squad"].split(",")
		for i: int in mini(names.size(), _squad.monsters.size()):
			_squad.replace_monster(i, load("res://data/monsters/%s.tres" % names[i]) as MonsterData, 1, null)
	for i: int in _squad.monsters.size():
		if _options.has("stage"):
			_squad.set_stage(i, int(_options["stage"]))
		_squad._arrive(i, Vector2.INF)
	# Qui si guarda: nessuno muore e nessun livello sale da sé.
	for told: Signal in [_horde.tamer_hit]:
		for link: Dictionary in told.get_connections():
			told.disconnect(link["callable"])
	_progression._xp_scale = 0.0
	# Chi è cresciuto di colpo avrebbe mosse da imparare, che si aprirebbero sopra le carte.
	await _frames(30)
	(_main.get_node(^"MovesSystem") as MovesSystem)._pending.clear()
	if _has_places():
		var war: ZonesWar = _main.get_node(^"ZonesWar") as ZonesWar
		await _stand(_place_spot(war, int(_option("place", "0"))) if _spot.is_empty() else Vector2(float(_spot.get_slice(",", 0)), float(_spot.get_slice(",", 1))))
		if _options.has("hour"):
			var day: ZonesDay = _main.get_node(^"ZonesDay") as ZonesDay
			day._ahead = day.config.hours[int(_options["hour"])].from + day.config.hour_seconds
	await _frames(int(_option("fight", "300")))


func _has_places() -> bool:
	return _where in ["moor", "wood"]


func _place_spot(war: ZonesWar, k: int) -> Vector2:
	var place: StrongholdData = war.config.strongholds[k]
	var at: Vector2 = place.center + place.center.direction_to(war.config.middle) * place.radius * float(_option("deep", "0.55"))
	return at if _tamer.map_shape == null else _tamer.map_shape.nearest_free(at, false)


func _stand(at: Vector2) -> void:
	_tamer.global_position = Vector3(at.x, _tamer.global_position.y, at.y)
	_tamer._stand_on_ground()
	_tamer.position_changed.emit(_tamer.global_position)
	await _frames(3)
	_squad._place_all()
	await _frames(20)


# Le carte da guardare: una per mostro, una reazione fra i due che si può, una del domatore.
func _deck() -> Array[CardData]:
	var out: Array[CardData] = []
	for i: int in _squad.monsters.size():
		if not _squad._is_out(i):
			out.append(_monster_card(i))
	var pair: CardData = _pair_card()
	if pair != null:
		out.append(pair)
	out.append(load("res://data/cards/respiro.tres") as CardData)
	return out


func _monster_card(i: int) -> CardData:
	return (load("res://data/cards/lezione.tres") as CardData).make_offer(i, _progression._monster_names[i], _progression._monster_sprites[i], 3)


func _pair_card() -> CardData:
	for file: String in DirAccess.get_files_at("res://data/cards"):
		var card: CardData = load("res://data/cards/" + file) as CardData
		if card.kind == CardData.Kind.REACTION and _squad._cards._pair(card.reaction).size() == 2:
			return card
	return null


# Propone queste carte, come farebbe un livello.
func _offer(cards: Array[CardData], levels: int = 1) -> void:
	_picked.clear()
	_progression._pending_levels = levels
	_progression._choosing = true
	_progression.level_up_changed.emit(true)
	_progression._offer = cards
	_progression._announce_offer()


# --- Controlli ---

# Ogni carta: chi la riceve sta a sinistra, intero, fra le bande nere e lontano dalle carte; e la telecamera ci
# arriva senza stacchi.
func _view_checks() -> void:
	var deck: Array[CardData] = _deck()
	var from: int = 0
	while from < deck.size():
		var hand: Array[CardData] = []
		for k: int in 3:
			hand.append(deck[(from + k) % deck.size()])
		from += 3
		var before: Transform3D = _camera.global_transform
		_offer(hand)
		_check("le carte ci sono subito, a gioco fermo", _screen.shown_cards().size() == 3 and _screen.is_filmed() and _time.sim_speed == 0.0)
		for k: int in 3:
			if k > 0:
				await _key(KEY_S)
			var fastest: float = 0.0
			var turning: float = 0.0
			for n: int in SETTLED:
				await get_tree().process_frame
				var now: Transform3D = _camera.global_transform
				fastest = maxf(fastest, now.origin.distance_to(before.origin) / STEP)
				turning = maxf(turning, rad_to_deg(now.basis.get_rotation_quaternion().angle_to(before.basis.get_rotation_quaternion())) / STEP)
				before = now
			var cast: CardCast = _scene.shown_cast()
			var named: String = "\"%s\"" % hand[k].log_name()
			_check("%s: la telecamera ci va senza stacchi" % named, fastest < FASTEST and turning < FASTEST_TURN, "%.0f al secondo, %.0f gradi" % [fastest, turning])
			# Se il giro era lungo sta ancora finendo di fermarsi.
			for n: int in 40:
				await get_tree().process_frame
				if _camera.global_position.distance_to(before.origin) < 0.002:
					break
				before = _camera.global_transform
			_check("%s: si guarda chi la riceve" % named, _is_right(hand[k], cast), "%d %s" % [cast.kind, cast.who])
			_look_over(named, cast)
		await _take()


func _is_right(card: CardData, cast: CardCast) -> bool:
	if card.kind == CardData.Kind.TAMER:
		return cast.kind == CardCast.Kind.TAMER
	if card.kind == CardData.Kind.REACTION:
		return cast.who.size() >= 1 and cast.kind != CardCast.Kind.SQUAD
	return cast.kind == CardCast.Kind.MONSTER and cast.who == PackedInt32Array([card.monster])


func _look_over(named: String, cast: CardCast) -> void:
	var right: Vector3 = _camera.global_basis.x
	var middle: Vector3 = TerrainData.ground(_camera.terrain, cast.at, cast.size.y * 0.5)
	var left_end: Vector2 = _camera.unproject_position(middle - right * cast.size.x * 0.5)
	var right_end: Vector2 = _camera.unproject_position(middle + right * cast.size.x * 0.5)
	var top: Vector2 = _camera.unproject_position(TerrainData.ground(_camera.terrain, cast.at, cast.size.y))
	var feet: Vector2 = _camera.unproject_position(TerrainData.ground(_camera.terrain, cast.at))
	_check("%s: sta a sinistra, intero, fuori dalle bande e dalle carte" % named, left_end.x > -20.0 and right_end.x < LevelUpScreen.CARDS_AT.x + 40.0 and top.y > CardFrame.BAND and feet.y < 1080.0 - CardFrame.BAND, "x %.0f-%.0f, y %.0f-%.0f, alto %.2f" % [left_end.x, right_end.x, top.y, feet.y, cast.size.y])
	var eye: Vector3 = _camera.global_position
	var covered: float = _covered(cast, eye)
	_check("%s: niente di solido davanti" % named, covered < 0.2, "%.2f" % covered)
	var blocking: PackedInt32Array = PackedInt32Array()
	var toward: Vector2 = Vector2(_camera.global_basis.z.x, _camera.global_basis.z.z).normalized()
	for i: int in _squad.monsters.size():
		if _squad._views[i].visible and i != _squad._ridden and not cast.who.has(i) and cast.kind != CardCast.Kind.SQUAD and (Vector2(_squad._views[i].global_position.x, _squad._views[i].global_position.z) - cast.at).dot(toward) > 0.55:
			blocking.append(i)
	_check("%s: nessun compagno davanti, e chi la riceve si vede" % named, blocking.is_empty() and _all_seen(cast), str(blocking))
	var low: PackedStringArray = PackedStringArray()
	var last: float = _screen.list().bottom()
	for word: Array in _screen.frame().words():
		if word[2] < Enamel.CONFIG.smallest:
			low.append("%s piccola" % word[0])
		if (word[1] as Rect2).end.x > LevelUpScreen.CARDS_AT.x - 20.0 or (word[1] as Rect2).position.x < 20.0:
			low.append("%s esce" % word[0])
	_check("%s: livello, nome e carte al loro posto" % named, low.is_empty() and last < _screen.reroll_key().position.y, "%s, carte fino a %.0f" % [low, last])


# Quanta parte del suo corpo non si vede dall'occhio (0-1), per colline, rocce, tronchi e costruzioni.
func _covered(cast: CardCast, eye: Vector3) -> float:
	var middle: Vector3 = TerrainData.ground(_camera.terrain, cast.at, cast.size.y * 0.5)
	var across: Vector3 = (middle - eye).cross(Vector3.UP).normalized()
	var points: PackedVector3Array = PackedVector3Array()
	for x: float in [0.0, -0.42, -0.2, 0.2, 0.42] as Array[float]:
		for y: float in [0.0, -0.3, 0.4] as Array[float]:
			points.append(middle + across * x * cast.size.x + Vector3.UP * y * cast.size.y)
	var boxes: Array[Transform3D] = []
	var opening: Array[Transform3D] = []
	for from: StringName in _scene._boxes:
		(opening if from in OPENING else boxes).append_array(SightLine.near_boxes(middle, eye.distance_to(middle), _scene._boxes[from]))
	# Nel Bosco i tronchi si aprono anche loro (_opens).
	var solids: PackedVector3Array = SightLine.around(cast.at, eye.distance_to(middle), PackedVector3Array(), _scene.terrain, _scene.map_shape) if _where != "wood" else PackedVector3Array()
	# Pietre, costruzioni e rovi davanti si aprono (parted_way): contano solo per i punti fuori dal varco.
	var heart: Vector3 = TerrainData.ground(_camera.terrain, cast.at, 0.7)
	var outside: PackedVector3Array = PackedVector3Array()
	for point: Vector3 in points:
		if Geometry3D.get_closest_point_to_segment_uncapped(point, eye, heart).distance_to(point) >= (cast.size.x + 0.8) * 0.75:
			outside.append(point)
	var shut: float = SightLine.boxed(eye, outside, opening) * outside.size() / points.size() if not outside.is_empty() else 0.0
	# Colline, rocce della mappa e tronchi: un punto è coperto se lo sguardo ci passa sotto o dentro.
	var buried: int = 0
	for point: Vector3 in points:
		buried += 1 if range(1, 40).any(func(k: int) -> bool: return _is_inside(eye.lerp(point, k / 40.0), solids)) else 0
	return shut + SightLine.boxed(eye, points, boxes) + float(buried) / points.size()


# Mentre si prova una mossa: quanto schermo riempie una cosa solida davanti al mostro (0-1).
func _walled() -> float:
	var view: CardScene.View = _scene.goal()
	return _scene.trial()._filled(view, _scene.boxes_near(view.look, view.distance + 2.0))


func _is_inside(at: Vector3, solids: PackedVector3Array) -> bool:
	var flat: Vector2 = Vector2(at.x, at.z)
	var high: float = TerrainData.height(_scene.terrain, flat)
	if _scene.map_shape != null and _scene.map_shape.has_eye_floor():
		high = maxf(high, _scene.map_shape.roof_at(flat))
	if at.y < high - 0.02:
		return true
	for solid: Vector3 in solids:
		if flat.distance_to(Vector2(solid.x, solid.y)) < solid.z:
			return true
	return false


func _all_seen(cast: CardCast) -> bool:
	for i: int in cast.who:
		if i != _squad._ridden and not _squad._views[i].visible:
			return false
	return true


# Tutto deve tornare com'era.
func _return_checks() -> void:
	await _frames(40)
	var before: Array = _state()
	var high: float = _camera._distance
	var deck: Array[CardData] = _deck()
	_offer(deck.slice(-3) if deck.size() >= 3 else [deck[0], deck[0], deck[-1]] as Array[CardData])
	var wrong: PackedStringArray = PackedStringArray()
	await _frames(20)
	for named: String in HIDDEN:
		if _main.get_node(NodePath(named)).get(&"visible"):
			wrong.append(named)
	_squad.on_monster_leveled_up(0, 7)
	await _frames(3)
	if _squad._level_labels[0].visible:
		wrong.append("la scritta del livello")
	_check("effetti, barre e segni non si vedono", wrong.is_empty(), str(wrong))
	var curtain: HudCurtain = _main.get_node(^"HudCurtain") as HudCurtain
	_check("l'interfaccia se n'è andata", not (_main.get_node(^"Hud") as CanvasLayer).visible, str(curtain._menu))
	for k: int in 2:
		await _key(KEY_S)
		await _frames(30)
	var low: float = _camera._distance
	await _key(KEY_ENTER)
	_check("presa la carta si guarda ancora un attimo chi la riceve", _picked == [2] and _time.sim_speed == 0.0 and _scene.is_filming() and not _screen._screen.visible, str(_picked))
	var early: PackedStringArray = PackedStringArray()
	var waited: float = await _until_plays(early)
	_check("finché la telecamera è in basso colpi, numeri e barre non tornano", early.is_empty() and _camera._distance > lerpf(low, high, 0.6), "%s, a %.1f fra %.1f e %.1f" % [early, _camera._distance, low, high])
	_check("poi il gioco riparte, dopo quanto deve (%.2f s)" % (_scene.config.cheer_seconds + _scene.config.back_seconds), absf(waited - _scene.config.cheer_seconds - _scene.config.back_seconds) < 0.08, "%.2f" % waited)
	var after: Array = _state()
	_check("ognuno è dove e com'era", _alike(before, after), "%s\n%s" % [before, after])
	await _frames(60)
	_check("la telecamera è tornata da dove si guardava", not _camera._directed and absf(angle_difference(deg_to_rad(_camera.rotation_degrees.y), deg_to_rad(before[4]))) < 0.02, "%.1f, era %.1f" % [_camera.rotation_degrees.y, before[4]])
	_check("interfaccia, effetti e barre sono tornati", (_main.get_node(^"Hud") as CanvasLayer).visible and HIDDEN.size() == Array(HIDDEN).filter(func(named: String) -> bool: return _main.get_node(NodePath(named)).get(&"visible")).size() and not _screen.is_filmed())


# Posti e aspetto di ognuno, e da che parte si guardava.
func _state() -> Array:
	var places: Array[Vector2] = []
	var looks: Array[String] = []
	for i: int in _squad.monsters.size():
		places.append(_squad._world_positions[i])
		looks.append("%s%s%s%.2f" % [_squad._views[i].visible, (_squad._views[i].get_node(^"Halo") as Node3D).visible, _squad._underground[i], _squad._leap_lift[i]])
	return [places, looks, (_squad.get_node(^"Dirt") as Node3D).visible, Vector2(_tamer.global_position.x, _tamer.global_position.z), _camera.rotation_degrees.y, _tamer._model.position]


func _alike(a: Array, b: Array) -> bool:
	for i: int in (a[0] as Array).size():
		if (a[0][i] as Vector2).distance_to(b[0][i]) > 0.25:
			return false
	return (a[1] as Array).size() == (b[1] as Array).size() and a[2] == b[2] and (a[3] as Vector2).distance_to(b[3]) < 0.2 and (a[5] as Vector3).distance_to(b[5]) < 0.01


# Chi sceglie subito non aspetta.
func _hurry_checks() -> void:
	await _frames(40)
	var deck: Array[CardData] = _deck()
	_offer([deck[0], deck[-1], deck[0]])
	await _frames(12)
	await _key(KEY_1)
	var waited: float = await _until_plays()
	_check("chi sceglie in un quinto di secondo riparte quasi subito", waited < 0.35, "%.2f" % waited)
	await _frames(60)
	_check("e la telecamera è al suo posto", not _camera._directed and not _scene.is_filming())


# Più livelli insieme: si passa dall'uno all'altro senza tornare a giocare.
func _levels_checks() -> void:
	await _frames(40)
	var deck: Array[CardData] = _deck()
	_offer([deck[0], deck[-1], deck[0]], 3)
	var played: bool = false
	for n: int in 3:
		for k: int in 40:
			await get_tree().process_frame
			played = played or _time.sim_speed > 0.0
		_check("livello %d di 3: ci sono carte nuove, e la telecamera è ancora lì" % (n + 1), _screen.shown_cards().size() > 0 and _scene.is_filming() and _camera._directed)
		await _key(KEY_1)
	_check("fra un livello e l'altro non si torna a giocare", not played)
	await _through()
	_check("alla fine si gioca", _time.sim_speed > 0.0 and not _scene.is_filming())


func _reroll_checks() -> void:
	# Giocando può essere arrivata una mossa da imparare, che si aprirebbe sopra le carte e prenderebbe i tasti.
	await _through()
	(_main.get_node(^"MovesSystem") as MovesSystem)._pending.clear()
	_progression._rerolls_left = 2
	var deck: Array[CardData] = _deck()
	_offer([deck[0], deck[-1], deck[0]])
	await _frames(30)
	await _key(KEY_4)
	await _frames(30)
	_check("rimescolate, la scena resta e le carte sono altre", _scene.is_filming() and _screen.shown_cards().size() == 3 and _progression._rerolls_left == 1, "%s, %d carte, restano %d" % [_scene.is_filming(), _screen.shown_cards().size(), _progression._rerolls_left])
	var key: ChoiceKey = _screen.reroll_key()
	_check("il tasto per rimescolare sta nella banda nera", key.position.y >= 1080.0 - CardFrame.BAND * 1.12 - 4.0 and key.position.y + key.size.y <= 1080.0, str(key.get_rect()))
	await _take()
	await _through()


# Una carta che apre un'altra scelta, o fa evolvere: una alla volta.
func _other_checks() -> void:
	await _frames(40)
	var evolution: EvolutionSystem = _main.get_node(^"EvolutionSystem") as EvolutionSystem
	var scene: EvolutionScene = _main.get_node(^"EvolutionScene") as EvolutionScene
	_squad.set_stage(0, 0)
	evolution._stage[0] = 0
	evolution._pending.clear()
	var deck: Array[CardData] = _deck()
	_offer([deck[0], deck[-1], deck[0]])
	await _frames(40)
	(_main.get_node(^"MovesSystem") as MovesSystem)._pending.clear()
	evolution.on_stage_gifted(0)
	await _frames(20)
	_check("chi deve evolvere aspetta che la scelta sia finita", not scene.is_playing() and _scene.is_filming())
	await _key(KEY_ENTER)
	var both: bool = false
	# Prima possono esserci una mossa da imparare o altre carte guadagnate giocando.
	var left: int = 1200
	while not scene.is_playing() and left > 0:
		left -= 1
		# Chi evolve può avere anche una mossa da imparare, che viene prima.
		if left % 40 == 0 and (_main.get_node(^"LearnMoveScreen") as LearnMoveScreen).shown_page() != "":
			await _key(KEY_3)
		# Se intanto la squadra ha guadagnato un altro livello, le carte restano aperte finché non si sceglie.
		elif left % 40 == 0 and (_main.get_node(^"ProgressionSystem") as ProgressionSystem)._choosing:
			await _key(KEY_ENTER)
		await get_tree().process_frame
		both = both or scene.is_playing() and _scene.is_filming()
	_check("poi evolve, e le due scene non si sovrappongono", scene.is_playing() and not both, "%d" % left)
	await _through()
	_check("finito tutto si gioca", _time.sim_speed > 0.0 and _squad._stage[0] == 1, "stadio %d" % _squad._stage[0])


# La carta "mossa nuova": sopra si apre la mossa da imparare, senza la cornice.
func _learn_checks() -> void:
	await _through()
	var learn: LearnMoveScreen = _main.get_node(^"LearnMoveScreen") as LearnMoveScreen
	var moves: MovesSystem = _main.get_node(^"MovesSystem") as MovesSystem
	var fresh: TechniqueData = null
	# Coi posti pieni: se no la impara e basta.
	var known: Array = moves._moves[1]
	var pool: Array[TechniqueData] = _squad.monsters[1].start_move_choices()
	for entry: MoveEntry in _squad.monsters[1].level_moves:
		pool.append(entry.move)
	for move: TechniqueData in pool:
		if known.has(move):
			continue
		fresh = move
		if moves._free_slots(1) <= 0:
			break
		moves._teach(1, move)
		await _frames(3)
	var card: CardData = _monster_card(1)
	card.kind = CardData.Kind.NEW_MOVE
	card.technique = fresh
	card.display_name = fresh.display_name
	# Se intanto ne è arrivata un'altra da sola, prima quella.
	await _through()
	moves._pending.clear()
	_offer([card, _monster_card(0), _monster_card(0)])
	await _frames(60)
	await _key(KEY_ENTER)
	await _frames(20)
	_check("si apre la mossa da imparare, e la cornice delle carte non c'è", learn.shown_page() != "" and not _screen.frame()._shown, learn.shown_page())
	await _frames(60)
	_check("finché non si decide il gioco è fermo, e il mostro prova la mossa (test_move_trial)", _time.sim_speed == 0.0 and learn.is_filmed())
	await _key(KEY_3)
	await _through()
	_check("deciso, si gioca", _time.sim_speed > 0.0 and learn.shown_page() == "")


func _saddle_checks() -> void:
	if not _has_places():
		return
	await _mount()
	_check("il domatore è in sella", _squad._ridden >= 0 and _tamer._model.is_seated())
	var bard: ZonesBard = _main.get_node(^"ZonesBard") as ZonesBard
	var up: bool = bard._up
	var ridden: int = _squad._ridden
	var deck: Array[CardData] = _deck()
	_offer([_monster_card(ridden), deck[-1], _monster_card((ridden + 1) % _squad.monsters.size())])
	for k: int in 3:
		if k > 0:
			await _key(KEY_S)
		await _frames(SETTLED)
		var cast: CardCast = _scene.shown_cast()
		_check("carta %d in sella: si guarda %s" % [k + 1, "un compagno" if k == 2 else "la bestia col domatore"], cast.rides == (k < 2) and _tamer._model.is_seated() and bard._up == up)
		_look_over("carta %d in sella" % (k + 1), cast)
	await _take()
	await _through()
	await _frames(20)
	_check("alla fine è ancora in sella", _squad._ridden == ridden and _tamer._model.is_seated() and bard._up == up)


func _mount() -> void:
	var ride: ZonesRide = _main.get_node(^"ZonesRide") as ZonesRide
	# Lontano dall'orda, se no scende.
	await _stand((_main.get_node(^"ZonesWar") as ZonesWar).config.start)
	Input.action_press(&"move_right")
	await _key(KEY_1)
	var left: int = 400
	while (_squad._ridden < 0 or not _tamer._model.is_seated() or ride._momentum < ride.config.full_momentum) and left > 0:
		left -= 1
		await get_tree().process_frame
	Input.action_release(&"move_right")
	await _frames(30)


# In tanti posti della mappa, da tutte le parti: non deve mai restarci una pietra davanti.
func _place_checks() -> void:
	var covered: PackedStringArray = PackedStringArray()
	var shut: PackedStringArray = PackedStringArray()
	var costs: Array[float] = []
	var count: int = 0
	var spots: PackedVector2Array = _spots()
	for at: Vector2 in spots:
		await _stand(at)
		_camera._look_turn = 47.0 * count
		_camera._turn = _camera._look_turn
		await _frames(4)
		var deck: Array[CardData] = _deck()
		_offer([deck[count % _squad.monsters.size()], deck[-1], deck[0]])
		await _frames(2)
		for k: int in 2:
			if k > 0:
				await _key(KEY_S)
			# Il varco ha il tempo di aprirsi.
			await _frames(ceili(_scene.config.part_seconds * 60.0) + 2)
			count += 1
			var cast: CardCast = _scene.shown_cast()
			var goal: CardScene.View = _scene.goal()
			var hidden: float = _covered(cast, goal.look + Basis(Vector3.UP, deg_to_rad(goal.turn)) * CameraConfig.eye_offset_for(goal.tilt, goal.distance))
			var began: int = Time.get_ticks_usec()
			_scene._clearest(_scene._base, goal.tilt, goal.distance)
			costs.append((Time.get_ticks_usec() - began) / 1000.0)
			if _has_places() and not _opens(cast):
				shut.append(str(at.round()))
			if hidden > 0.35:
				covered.append("%s carta %d %.1f" % [at.round(), k + 1, hidden])
		await _key(KEY_1)
		await _through()
	costs.sort()
	# Il terzo più lento: con la macchina carica un conto ogni tanto aspetta il suo turno.
	_check("scegliere da che parte guardare costa meno di 16 millesimi", costs[-3] < 16.0, "%.1f, in mezzo %.1f" % [costs[-3], costs[costs.size() / 2]])
	_check("pietre e rovi davanti a chi la riceve si aprono", shut.is_empty(), str(shut))
	_check("in %d posti della mappa niente copre chi riceve la carta" % spots.size(), covered.is_empty(), str(covered))


# Il varco c'è davvero, largo quanto conta _covered.
func _opens(cast: CardCast) -> bool:
	var paints: Array = [(_main.get_node(^"Moor") as ZonesMoor).rock_material]
	if _where == "wood":
		paints.append(((_main.get_node(^"Moor") as ZonesWood).growth as WildsGrowth)._near_material)
	for site: ZonesObstacleView.Site in (_main.get_node(^"ZonesObstacleView") as ZonesObstacleView)._sites:
		paints.append_array([site.body_paint, site.parts_paint])
	return paints.all(func(paint: ShaderMaterial) -> bool: return float(paint.get_shader_parameter(&"parted_wide")) > (cast.size.x + 0.8) * 0.7)


func _spots() -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	if _has_places():
		var war: ZonesWar = _main.get_node(^"ZonesWar") as ZonesWar
		for k: int in war.config.strongholds.size():
			out.append(_place_spot(war, k))
			var place: StrongholdData = war.config.strongholds[k]
			out.append(place.center)
			if place.obstacle != null:
				out.append(place.obstacle_at() + Vector2(2.5, 1.0))
		out.append(war.config.start)
	else:
		for n: int in 10:
			out.append(Vector2.from_angle(n * 2.4) * (4.0 + n * 3.6))
	var shape: MapShape = _tamer.map_shape
	for k: int in out.size() if shape != null else 0:
		out[k] = shape.nearest_free(out[k], false)
	return out


# Nella tana, con la squadra tutt'attorno al gigante: non resta mai davanti a chi riceve la carta, né addosso
# alla telecamera.
func _boss_checks() -> void:
	if not _has_places():
		return
	var view: ZonesGiantView = _main.get_node(^"ZonesGiantView") as ZonesGiantView
	var giant: ZonesGiant = _main.get_node(^"ZonesGiant") as ZonesGiant
	if _has("--free"):
		_scene.held_changed.disconnect(view.on_scene_held)
		_scene.grass_parted.disconnect(view.on_grass_parted)
	(_main.get_node(^"ZonesEntrance") as ZonesEntrance).plays = false
	var lair: ZonesLair = _main.get_node(^"ZonesLair") as ZonesLair
	lair._open_up()
	lair.on_entered()
	await _until_calm(giant)
	var covered: PackedStringArray = PackedStringArray()
	var inside: PackedStringArray = PackedStringArray()
	var brushed: int = 0
	var opened: int = 0
	var worst: float = 0.0
	for n: int in 12:
		var near: float = [3.0, 4.5, 7.0][n % 3]
		await _stand(giant.spot() + Vector2.from_angle(n * TAU / 12.0 + 0.2) * near)
		_camera._look_turn = 47.0 * n
		_camera._turn = _camera._look_turn
		await _frames(3)
		var deck: Array[CardData] = _deck()
		_offer([deck[n % _squad.monsters.size()], deck[-1], deck[0]])
		for k: int in 2:
			if k > 0:
				await _key(KEY_S)
			for frame: int in SETTLED:
				await _frames(1)
				brushed += 1 if _is_within(_camera.global_position, view.body().model().solids()) else 0
			var cast: CardCast = _scene.shown_cast()
			var middle: Vector3 = TerrainData.ground(_camera.terrain, cast.at, cast.size.y * 0.5)
			var eye: Vector3 = _camera.global_position
			var across: Vector3 = _camera.global_basis.x
			var points: PackedVector3Array = PackedVector3Array([middle])
			for x: float in [-0.35, 0.0, 0.35] as Array[float]:
				for y: float in [-0.25, 0.1, 0.35] as Array[float]:
					points.append(middle + across * x * cast.size.x + Vector3.UP * y * cast.size.y)
			var boxes: Array[Transform3D] = SightLine.near_boxes(middle, eye.distance_to(middle), view.body().model().solids())
			var hidden: float = SightLine.boxed(eye, points, boxes)
			# Chi è tanto grosso da non poterci girare attorno si apre lì davanti.
			var window: Vector4 = view.body().window()
			var is_open: bool = window.w >= cast.size.x and Vector2(window.x, window.z).distance_to(cast.at) < 0.1
			opened += 1 if is_open and hidden > 0.35 else 0
			if is_open:
				hidden = 0.0
			worst = maxf(worst, hidden)
			var told: String = "%d.%d a %.1f: %.2f, finestra larga %.1f a %.1f" % [n, k + 1, near, hidden, window.w, Vector2(window.x, window.z).distance_to(cast.at)]
			if hidden > 0.35:
				covered.append(told)
			if not is_open and _is_within(eye, view.body().model().solids()):
				inside.append(told)
			if not _shots.is_empty():
				await _shot("boss_%02d_%d" % [n, k + 1])
		# Quella del domatore: con l'esperienza si aprirebbe anche una mossa da imparare.
		await _key(KEY_2)
		await _through()
	_check("nella tana il boss non copre chi riceve la carta, in 24 viste", covered.is_empty(), "%d coperte (%s), al peggio %.2f; %d aperte a quadretti" % [covered.size(), ", ".join(covered), worst, opened])
	_check("e la telecamera non si ferma dentro di lui", inside.is_empty(), "%s; di passaggio %d fotogrammi" % [inside, brushed])


func _until_calm(giant: ZonesGiant) -> void:
	for frame: int in 3000:
		if giant.phase == ZonesGiant.Phase.CALM:
			break
		await _frames(1)
	_check("il gigante è fuori", giant.phase == ZonesGiant.Phase.CALM, str(giant.phase))


func _is_within(at: Vector3, solids: Array[Transform3D]) -> bool:
	return solids.any(func(solid: Transform3D) -> bool: return SightLine.CUBE.has_point(solid.affine_inverse() * at))


# Chi è a terra si vede steso, e non salta.
func _down_checks() -> void:
	await _frames(20)
	# Il giro dei posti sposta il domatore di colpo: chi non gli sta appiccicato (pipistrello, montone) torna a piedi.
	for wait: int in 3600:
		if _squad._world_positions[0].distance_to(Vector2(_tamer.global_position.x, _tamer.global_position.z)) < 12.0:
			break
		await _frames(1)
	var health: MonsterHealth = _main.get_node(^"MonsterHealth") as MonsterHealth
	health.monster_knocked_out.emit(0)
	_squad.on_monster_knocked_out(0)
	await _frames(60)
	_check("il primo è a terra", _squad._is_down(0))
	_offer([_monster_card(0), _monster_card(0), _monster_card(0)])
	await _frames(SETTLED)
	# Le lezioni prese nei giri prima possono avere ancora una mossa da proporre, che passa davanti alle carte: prima si risponde a quella.
	var learn: LearnMoveScreen = _main.get_node(^"LearnMoveScreen") as LearnMoveScreen
	for turn: int in 20:
		if learn.shown_page() == "":
			break
		await _key(KEY_3)
		await _frames(SETTLED)
	_look_over("a terra", _scene.shown_cast())
	_check("si vede steso", _squad._views[0].visible and (_squad._bones_of(0) == null or _squad._bones[0].is_down()))
	await _take()
	await _through()
	_check("poi si gioca, e lui è ancora a terra", _squad._is_down(0) and _time.sim_speed > 0.0)


# --- Foto e filmato ---

func _shoot() -> void:
	DirAccess.make_dir_recursive_absolute(_shots)
	if _has("--mounted"):
		await _mount()
	await _shot("%s_prima" % _where)
	var deck: Array[CardData] = _deck()
	var from: int = 0
	while from < deck.size():
		_offer([deck[from], deck[(from + 1) % deck.size()], deck[(from + 2) % deck.size()]])
		for k: int in mini(3, deck.size() - from):
			if k > 0:
				await _key(KEY_S)
			await _frames(SETTLED)
			await _shot("%s_%02d" % [_where, from + k])
		await _key(KEY_ENTER)
		await _frames(8)
		await _shot("%s_%02d_presa" % [_where, from])
		await _through()
		await _frames(50)
		from += 3
	await _shot("%s_z_dopo" % _where)


func _shot(named: String) -> void:
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, named])
	RenderingServer.render_loop_enabled = false


# Livelli veri, coi tasti: si combatte, sale un livello, si guardano le carte, se ne prende una, si combatte.
func _film() -> void:
	if _has("--mounted"):
		await _mount()
	RenderingServer.render_loop_enabled = true
	var from: int = Engine.get_process_frames()
	await _seconds(1.3)
	for turn: int in int(_option("levels", "2")):
		await _key(KEY_L)
		await _seconds(1.8)
		for k: int in 2:
			await _key(KEY_S)
			await _seconds(1.6)
		if turn == 0:
			await _key(KEY_W)
			await _seconds(1.3)
		await _key(KEY_ENTER)
		await _until_plays()
		await _seconds(1.7)
	print("TAGLIO %d %d" % [from, Engine.get_process_frames()])
	RenderingServer.render_loop_enabled = false


# --- Attrezzi ---

func _take() -> void:
	await _key(KEY_ENTER)
	await _until_plays()
	await _frames(40)


# Quanti secondi prima che il gioco riparta.
func _until_plays(early: PackedStringArray = PackedStringArray()) -> float:
	var passed: float = 0.0
	while _time.sim_speed == 0.0 and passed < 4.0:
		passed += STEP
		await get_tree().process_frame
		if _time.sim_speed == 0.0:
			for named: String in HIDDEN:
				if _main.get_node(NodePath(named)).get(&"visible") and not early.has(named):
					early.append(named)
	return passed


# Chiude quello che si apre dopo (mosse da imparare, evoluzioni, altre carte) finché non si gioca da un po'.
func _through() -> void:
	var calm: int = 0
	var left: int = 2400
	while calm < 50 and left > 0:
		left -= 1
		calm = calm + 1 if _time.sim_speed > 0.0 else 0
		if left % 30 == 0 and calm == 0:
			await _key(KEY_3 if (_main.get_node(^"LearnMoveScreen") as LearnMoveScreen).shown_page() != "" else KEY_1)
		await get_tree().process_frame


func _key(code: Key) -> void:
	for down: bool in [true, false] as Array[bool]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().process_frame


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


# Nel filmato: a quanti fotogrammi al secondo lo dice --fixed-fps.
func _seconds(count: float) -> void:
	await _frames(roundi(count / maxf(get_process_delta_time(), 0.001)))


func _option(named: String, fallback: String) -> String:
	return _options.get(named, fallback)


func _has(option: String) -> bool:
	return OS.get_cmdline_user_args().has(option)


func _check(what: String, good: bool, detail: String = "") -> void:
	_checks += 1
	if not good:
		_wrong += 1
	print("%s %s%s" % ["[ok]" if good else "[NO]", what, "" if detail.is_empty() else " (%s)" % detail])
