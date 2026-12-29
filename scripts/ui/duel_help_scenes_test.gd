extends "res://scripts/ui/duel_help_test.gd"
## Prova delle scene degli interventi (docs/PIANO_INTERVENTI.md, passo N3), col
## duello vero: con tutte e 90 le mosse, su ogni bersaglio e con 1, 2, 3 e 4 mostri,
## chi aiuta si vede e fa la sua parte, la camera è ferma, i numeri arrivano col
## colpo e tutti tornano al loro posto; le inquadrature; chi va KO in mezzo;
## l'attacco speciale.
##   tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/test_duel_help_scenes.tscn -- --quit-at-end
## --only=moves|roads|views|cases|special ne fa un pezzo; con moves e roads, --part=1/4 un quarto
## (--tell scrive quanto corre la camera).
## Con --film=<cartella> --names=fire/flare,... [--who=1 --on=0] fotografa gli
## interventi di quelle mosse in cinque momenti: chi interviene e chi è il bersaglio
## (-1 = il domatore). Con --movie, insieme a --write-movie, li gioca uno dopo
## l'altro senza foto, per farne un video. "special" e "special_help" sono l'attacco speciale,
## "attack0" ... "attack3" gli attacchi del boss senza interventi (--boss=<nome>). Serve lo
## schermo (xvfb-run).

const Style = DuelIntervention.Style
const TAMER: int = -1
## Da quando si conferma a quando si va avanti, oltre ai secondi dei colpi.
const LONGEST: float = 3.4
## Coi colpi in arrivo la camera sempre in movimento va al più così svelta (unità al
## secondo), e sposta il bersaglio di così poco (1 = mezza altezza dello schermo).
const GLIDE: float = 6.0
const DRIFT: float = 1.0
## Prima dei colpi, andando da chi aiuta a dove si vedranno, non corre di più (docs/superpowers/specs/
## 2026-12-28-camera-duello-design.md); e chi aiuta, quando si è caricato, ha nello schermo almeno questa parte
## (un po' meno se si sceglie con la camera ancora lontana da lui: gli passa accanto).
const RUN: float = 30.0
const IN_VIEW: float = 0.8
const IN_VIEW_HASTY: float = 0.7

var _movie: bool = false


func _ready() -> void:
	CONFIG.set(&"interventions", true)
	CONFIG.set(&"orders", false)
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	var only: String = ""
	var part: Vector2i = Vector2i(1, 1)
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--movie":
			_movie = true
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
		if arg.begins_with("--part="):
			var pair: PackedStringArray = arg.trim_prefix("--part=").split("/")
			part = Vector2i(pair[0].to_int(), pair[1].to_int())
		if arg.begins_with("--film=") or arg == "--movie":
			await _take_film(arg.trim_prefix("--film="))
			get_tree().quit()
			return
	for piece: Array in [["moves", _check_moves.bind(part)], ["roads", _check_roads.bind(part)], ["views", _check_views], ["cases", _check_cases], ["special", _check_special]]:
		if only.is_empty() or only == piece[0]:
			await (piece[1] as Callable).call()
	print("Scene degli interventi: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


# --- Tutte le mosse ---

func _check_moves(part: Vector2i) -> void:
	var files: PackedStringArray = PackedStringArray()
	_moves_in("res://data/moves", files)
	files.sort()
	_check("ci sono tutte le mosse", files.size() == 116, str(files.size()))
	for n: int in files.size():
		if n % part.y != part.x - 1:
			continue
		var count: int = 2 + n % 3
		var who: int = n % count
		# Ogni bersaglio a turno, domatore compreso: anche chi aiuta sé stesso.
		# Chi serve solo ad attaccare non interviene (passo N7); gli interventi tolti
		# da parte si guardano ancora, perché provano i pezzi delle scene.
		var move: TechniqueData = DuelHelpSamples.with_help(load(files[n]))
		if move.duel.attack_only:
			continue
		await _play(move, count, who, (n / count) % (count + 1) - 1)


# Ognuno aiuta ognuno, con la camera già arrivata da chi si sceglie: di solito si gioca così. In "moves" invece
# mossa e mostro si scelgono nello stesso istante, con la camera ancora lontana.
func _check_roads(part: Vector2i) -> void:
	var n: int = 0
	for count: int in [1, 2, 3, 4]:
		for who: int in count:
			for on: int in range(-1, count):
				n += 1
				if n % part.y == part.x - 1:
					await _play(DuelHelpSamples.move("fire/flare"), count, who, on, 60)


## Quello che si è visto di un attacco.
class Seen extends RefCounted:
	var started: bool = false
	var finished: bool = false
	var struck_late: bool = true
	var strikes: int = 0
	var moved: bool = false
	var fastest: float = 0.0
	var drifted: float = 0.0
	var rushed: float = 0.0
	var helper_seen: float = 0.0
	var shown: bool = true
	var in_place: bool = true
	var hits: int = 0
	var frames: int = 0
	var over_at: int = 0
	var nearest: float = INF


func _with(count: int, who: int, move: TechniqueData) -> DuelSetup:
	var setup: DuelSetup = _squad(count)
	for fighter: DuelFighter in setup.fighters:
		fighter.max_life = 900.0
	setup.tamer_hp = 900
	setup.tamer_max_hp = 900
	if move != null:
		setup.fighters[who].moves = [move] as Array[TechniqueData]
	return setup


# Il boss sta per attaccare on (-1 = il domatore), e tocca a who scegliere.
func _aim(who: int, on: int) -> void:
	await _to_help()
	if _hud.state.target != on:
		_duel.set("_target", on)
		_duel.get("_help").call("begin_attack", on + 1)
		_duel.boss_target_changed.emit(on)
		_duel.call("_offer_help")
	for k: int in 8:
		if _helper == who:
			return
		_press(&"move_right")
	_check("il mostro %d può intervenire" % who, false)


# waits = per quanti fotogrammi si guarda chi aiuta prima di confermare.
func _play(move: TechniqueData, count: int, who: int, on: int, waits: int = 0) -> void:
	var called: String = "%s (%d mostri, %d aiuta %d)" % [move.resource_path.get_file().get_basename(), count, who, on]
	await _open(_with(count, who, move))
	await _aim(who, on)
	if _rows.size() < 2 or not _rows[1].usable:
		_check("%s: si può scegliere, o c'è scritto perché no" % called, _rows.size() > 1 and not _rows[1].reason.is_empty())
		return
	var help: DuelIntervention = move.duel.intervention
	var life: int = _duel.get("_boss_hp")
	var foretold: bool = _rows[1].outcome.boss_damage > 0
	var runs: bool = help.style == Style.ASSISTS and _stage.config.act_of(move) in [DuelMoveData.Act.ASSAULT, DuelMoveData.Act.LEAP]
	var seen: Seen = Seen.new()
	var camera: DuelCamera = _stage.camera()
	var eye: Array[Vector3] = [Vector3.INF]
	var last: Vector3 = Vector3.INF
	var before: Vector3 = Vector3.INF
	var first: Vector2 = Vector2.ZERO
	_duel.boss_attack_started.connect(func(_a: BossAttackData, _i: int) -> void:
		seen.started = true
		eye[0] = Vector3.INF)
	_duel.boss_attack_finished.connect(func() -> void:
		seen.finished = true
		seen.over_at = seen.frames)
	_duel.hit_resolved.connect(func(_h: int, _r: int, _d: int) -> void:
		seen.hits += 1
		var helper: Vector3 = _stage.place_of(who)
		if help.takes():
			seen.in_place = seen.in_place and helper.distance_to(_stage.config.boss_at) < _stage.own_place(on).distance_to(_stage.config.boss_at) - 0.4
		elif runs:
			seen.in_place = seen.in_place and helper.distance_to(_stage.own_place(who)) > 0.5
		else:
			seen.in_place = seen.in_place and helper == _stage.own_place(who))
	_duel.intervention_struck.connect(func(_f: int, _c: int, _e: TypeData, _d: int, _m: int) -> void:
		seen.strikes += 1
		if seen.finished and seen.frames - seen.over_at < roundi(_stage.config.help_dash * 60.0) - 2:
			seen.struck_late = false)
	await _settle(waits)
	_press(&"pick_2")
	var ring: bool = false
	var idle: int = 0
	while seen.frames < 900:
		await get_tree().process_frame
		seen.frames += 1
		if not seen.started and _stage.numbers().flow != null:
			var way: DuelShot = camera.place()
			if before != Vector3.INF:
				seen.rushed = maxf(seen.rushed, way.eye().distance_to(before) * 60.0)
			before = way.eye()
			if seen.frames == roundi(_stage.numbers().help_charge * 60.0):
				seen.helper_seen = _part_seen(who)
		ring = ring or not (_stage.get("_rings") as Array).is_empty()
		if seen.started and not seen.finished:
			if eye[0] == Vector3.INF:
				eye[0] = camera.global_position
			if _stage.numbers().flow == null:
				seen.moved = seen.moved or not camera.global_position.is_equal_approx(eye[0]) or not camera.is_held()
			else:
				# Sempre in movimento: gira piano attorno a chi prende il colpo, che si sposta poco sullo schermo.
				var place: DuelShot = camera.place()
				var spot: Vector2 = place.seen(_stage.own_place(on), _stage.figure_of(on).side, 0.84).get_center()
				if last != Vector3.INF:
					seen.fastest = maxf(seen.fastest, place.eye().distance_to(last) * 60.0)
					seen.drifted = maxf(seen.drifted, spot.distance_to(first))
				else:
					first = spot
				last = place.eye()
			# Chi aiuta da lontano può farsi da parte: si è visto mentre si caricava.
			seen.shown = seen.shown and _stage.is_seen(on) and (_stage.is_seen(who) or not (runs or help.takes()))
		# Un attimo di quiete fra i colpi e quello che succede dopo non è la fine.
		idle = idle + 1 if seen.finished and _stage.busy_for() <= 0.0 else 0
		if idle >= 5:
			break
	# Fin qui niente tasti, e il conto dei secondi si ferma.
	var attack: float = 0.0
	for delay: float in (_stage.get("_attack") as BossAttackData).hit_delays:
		attack += delay
	var long: float = seen.frames / 60.0 - attack
	_check("%s: l'attacco si gioca" % called, seen.started and seen.finished and seen.hits > 0, str(seen.hits))
	if _stage.numbers().flow == null:
		_check("%s: coi colpi la camera è ferma" % called, not seen.moved)
	else:
		_check("%s: coi colpi la camera gira piano" % called, seen.fastest > 0.05 and seen.fastest < GLIDE and seen.drifted < DRIFT, "%.1f unità/s, bersaglio spostato di %.2f" % [seen.fastest, seen.drifted])
		_check("%s: prima dei colpi la camera non corre" % called, seen.rushed <= RUN, "%.1f unità/s" % seen.rushed)
		_check("%s: chi aiuta si vede mentre si carica" % called, seen.helper_seen >= (IN_VIEW if waits > 0 else IN_VIEW_HASTY), "%.2f" % seen.helper_seen)
	if OS.get_cmdline_user_args().has("--tell"):
		print("%d mostri, %d aiuta %d: prima %.1f, coi colpi %.1f, spostato %.2f, si vede %.2f, dura %.2f" % [count, who, on, seen.rushed, seen.fastest, seen.drifted, seen.helper_seen, long])
	_check("%s: si vedono chi aiuta e il bersaglio" % called, seen.shown)
	_check("%s: chi aiuta è dove deve essere quando arrivano i colpi" % called, seen.in_place)
	_check("%s: nessun anello" % called, not ring)
	_check("%s: i numeri arrivano col colpo, non prima" % called, seen.struck_late)
	_check("%s: colpisce il boss solo se lo dice" % called, (_duel.get("_boss_hp") < life) == foretold, str(life - _duel.get("_boss_hp")))
	_check("%s: dura il giusto" % called, long < LONGEST, "%.2f" % long)
	await _settle(30)
	for i: int in range(-1, count):
		var figure: DuelFigure = _stage.figure_of(i)
		_check("%s: %d è al suo posto" % [called, i], figure.home == _stage.own_place(i) and (i < 0 or _stage.own_place(i) == _stage.config.places(count)[i]))


# Quanta parte del corpo di who sta nello schermo.
func _part_seen(who: int) -> float:
	var body: Rect2 = _box(_stage.figure_of(who))
	return body.intersection(SCREEN).get_area() / body.get_area() if body.has_area() else 0.0


# --- Le inquadrature: chi è dentro, chi copre chi ---

func _check_views() -> void:
	for count: int in [1, 2, 3, 4]:
		for on: int in range(-1, count):
			for stage: int in [1, 3]:
				await _view_of(count, on, stage)


func _view_of(count: int, on: int, stage: int) -> void:
	var called: String = "%d mostri allo stadio %d, colpi su %d" % [count, stage, on]
	var setup: DuelSetup = _with(count, 0, null)
	for fighter: DuelFighter in setup.fighters:
		fighter.stage = stage
	await _open(setup)
	await _to_help()
	var helper: int = 0 if on != 0 else 1
	# Il boss, partito verso on, si raccoglie per colpire: è lì che sarà.
	_stage.alarm().start(on)
	_stage.alarm().release()
	_stage.show_blow(on, DuelStage.EVERYONE, 0.0)
	var scenes: DuelHelpScenes = _stage.get("_help_scenes")
	var guard: DuelFigure = _stage.figure_of(helper)
	# Come alla conferma: chi è puntato non si ritrae più.
	_stage.moods().relax()
	await _settle(20)
	var boss: Rect2 = _box(_stage.boss_figure())
	var eyes: Rect2 = _boss_eyes()
	_check("%s: gli occhi del boss sono nello schermo" % called, SCREEN.encloses(eyes), str(eyes))
	for part: String in ["boss", "chips"]:
		var rect: Rect2 = _hud.part_rects().get(part, Rect2())
		_check("%s: niente cartellini sugli occhi del boss (%s)" % [called, part], not rect.intersects(eyes), "%s su %s" % [rect, eyes])
	for i: int in range(-1, count):
		if _stage.is_seen(i):
			_check("%s: %d non copre gli occhi del boss" % [called, i], not _box(_stage.figure_of(i)).intersects(eyes), str(_box(_stage.figure_of(i))))
	var target: Rect2 = _box(_stage.figure_of(on))
	_check("%s: il bersaglio è nello schermo" % called, SCREEN.encloses(target), str(target))
	# Chi si mette davanti si vede, e lascia vedere il bersaglio.
	guard.home = scenes.guard_point(on)
	guard.snap_home()
	_stage.show_blow(on, helper, 0.0)
	await _settle(2)
	var body: Rect2 = _box(guard)
	_check("%s: chi si mette davanti è nello schermo" % called, SCREEN.encloses(body), str(body))
	_check("%s: è fra il bersaglio e il boss" % called, target.get_center().x < body.get_center().x and body.get_center().x < boss.get_center().x)
	_check("%s: e non nasconde il bersaglio" % called, target.intersection(body).get_area() < target.get_area() * 0.45, "%s %s" % [target, body])
	_check("%s: né gli occhi del boss" % called, not body.intersects(eyes))


# Dove sono sullo schermo gli occhi rossi del boss.
func _boss_eyes() -> Rect2:
	var eyes: Array[Rect2] = _eyes_now()
	return eyes[0].merge(eyes[1])


func _box(figure: DuelFigure) -> Rect2:
	var half: Vector2 = (figure.mesh as QuadMesh).size * 0.42
	if figure == _stage.figure_of(TAMER):
		half.x *= 0.5
	var a: Vector2 = _stage.camera().unproject_position(figure.global_transform * Vector3(-half.x, half.y, 0.0))
	var b: Vector2 = _stage.camera().unproject_position(figure.global_transform * Vector3(half.x, -half.y, 0.0))
	return Rect2(a, b - a).abs()


# --- I casi difficili ---

func _check_cases() -> void:
	# Chi si mette in mezzo va KO: resta a terra al suo posto, non in mezzo al campo.
	var guard: TechniqueData = DuelHelpSamples.with_help(load("res://data/moves/body/battering_ram.tres") as TechniqueData)
	var setup: DuelSetup = _with(3, 2, guard)
	setup.fighters[2].life = 1.0
	await _open(setup)
	await _aim(2, 0)
	var fell: Array[bool] = [false]
	_duel.fighter_knocked_out.connect(func(who: int) -> void: fell[0] = fell[0] or who == 2)
	_press(&"pick_2")
	for k: int in 600:
		await get_tree().process_frame
		if fell[0] and _stage.busy_for() <= 0.0:
			break
	await _settle(30)
	_check("chi difende va KO", fell[0])
	_check("e cade al suo posto", _stage.figure_of(2).home == _stage.own_place(2) and _flat_gap(2) < 0.6, "%.2f" % _flat_gap(2))

	# Chi colpisce i mostri mentre un altro difende: nessuno resta fuori posto per
	# tutto il turno del boss, anche con più interventi di fila.
	await _open(_squad(4))
	var turns: int = 0
	for k: int in 8:
		if not await _to_help():
			continue
		turns += 1
		_press(&"pick_2")
		await _settle(3)
	_check("più interventi nello stesso duello", turns >= 3, str(turns))
	for k: int in 900:
		await get_tree().process_frame
		if _hud.state.side == DuelSystem.Side.PLAYER:
			break
	await _settle(40)
	for i: int in 4:
		_check("alla fine %d è al suo posto" % i, _stage.figure_of(i).home == _stage.own_place(i))
	# Un duello nuovo a metà di un intervento.
	await _open(_with(3, 2, guard))
	await _aim(2, 0)
	_press(&"pick_2")
	await _settle(40)
	_duel.start(_squad(2))
	await _settle(80)
	for i: int in 2:
		_check("un duello nuovo comincia coi mostri al loro posto (%d)" % i, _stage.figure_of(i).home == _stage.config.places(2)[i])


func _flat_gap(who: int) -> float:
	var figure: DuelFigure = _stage.figure_of(who)
	var gap: Vector3 = figure.feet - _stage.own_place(who)
	return Vector2(gap.x, gap.z).length()


# --- L'attacco speciale ---

func _check_special() -> void:
	var scenery: DuelScenery = _stage_scenery()
	# Il turno in cui si carica: prima la scena, poi si sceglie.
	await _open(_with(3, 0, null))
	scenery = _stage_scenery()
	_check("all'inizio il cielo è chiaro", scenery.dark() == 0.0)
	_duel.set("_special_round", 2)
	var warned: Array[bool] = [false]
	var chose_early: Array[bool] = [false]
	_duel.special_warned.connect(func(_a: BossAttackData, on: bool) -> void: warned[0] = on)
	for k: int in 6000:
		await get_tree().process_frame
		if warned[0]:
			chose_early[0] = _hud.state.picks_who()
			break
		if _hud.state.helping:
			_press(&"pick_1")
		elif _hud.state.picks_who():
			_press(&"focus_accept")
		elif _hud.state.is_choosing():
			_press(&"pick_1")
	_check("al secondo giro si carica", warned[0])
	_check("e mentre si carica non si sceglie ancora", not chose_early[0])
	var glow_before: float = _glow()
	for k: int in 400:
		await get_tree().process_frame
		if _hud.state.picks_who():
			break
	_check("poi tocca al giocatore", _hud.state.picks_who())
	_check("il cielo resta scuro per tutto il turno", is_equal_approx(scenery.dark(), _stage.config.special_dark), str(scenery.dark()))
	_check("e gli occhi del boss sono più accesi", _glow() > glow_before * 1.3, "%.2f %.2f" % [glow_before, _glow()])
	# Lo si butta a terra: il cielo torna chiaro.
	_duel.special_warned.emit(_duel.boss.special, false)
	await _settle(60)
	_check("se lo perde il cielo torna chiaro", is_zero_approx(scenery.dark()), str(scenery.dark()))

	# L'attacco, dall'inizio alla fine.
	await _open(_with(3, 0, null))
	scenery = _stage_scenery()
	await _force_special()
	_check("quando sta per attaccare è buio", scenery.dark() > 0.9, str(scenery.dark()))
	var drawn: Array[int] = [0]
	_stage.area_shown.connect(func(_s: int, _o: Vector2, _t: Vector2, _z: float, _c: Color, _v: int, sheet: VfxSheet) -> void:
		if sheet == _duel.boss.special.hit_sheet:
			drawn[0] += 1)
	var hits: Array[int] = [0]
	_duel.hit_launched.connect(func(_h: int, _s: float, _c: Color) -> void: hits[0] += 1)
	_press(&"pick_1")
	_check("arriva l'anello", await _wait_ring())
	# La camera sempre in movimento ci mette un attimo a fermarsi, senza strappo.
	if _stage.numbers().flow != null:
		await get_tree().create_timer(_stage.numbers().flow.still_seconds + 0.04).timeout
	var eye: Vector3 = _stage.camera().global_position
	var still: bool = true
	while _hud.state.ring >= 0:
		await get_tree().process_frame
		if _hud.state.ring >= 0:
			still = still and _stage.camera().global_position.is_equal_approx(eye)
		if hits[0] > 1:
			break
	_check("mentre l'anello si stringe la camera è ferma", still)
	# Il corpo in 3D colpisce con la mano: nessun disegno, a meno che non tiri da lontano.
	var sheets: int = 0 if _stage.boss_figure().hits_by_hand() or _stage.boss_figure().shoots() else 1
	_check("il disegno del colpo si chiude una volta sola (con la mano, mai)", drawn[0] == sheets, str(drawn[0]))
	await _settle(150)
	_check("poi il cielo torna chiaro", is_zero_approx(scenery.dark()), str(scenery.dark()))


func _glow() -> float:
	return (_stage.boss_figure().material_override as ShaderMaterial).get_shader_parameter(&"eye_glow")


func _stage_scenery() -> DuelScenery:
	return _stage.get("_scenery") as DuelScenery if _stage != null else null


# --- Le foto ---

func _take_film(folder: String) -> void:
	var names: PackedStringArray = PackedStringArray()
	var who: int = 1
	var on: int = 0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--names="):
			names = arg.trim_prefix("--names=").split(",")
		if arg.begins_with("--who="):
			who = arg.trim_prefix("--who=").to_int()
		if arg.begins_with("--on="):
			on = arg.trim_prefix("--on=").to_int()
	RenderingServer.render_loop_enabled = false
	for title: String in names:
		await _film_one(folder, title, who, on)


# Un intervento in cinque momenti: si carica, il boss attacca, il colpo incontra
# l'aiuto, il colpo arriva, quello che succede dopo. "special" = l'attacco speciale.
func _film_one(folder: String, title: String, who: int, on: int) -> void:
	var setup: DuelSetup = _squad(maxi(who, on) + 1 if maxi(who, on) > 1 else 3)
	var special: bool = title.begins_with("special")
	RenderingServer.render_loop_enabled = _movie and special
	var plain: bool = title.begins_with("attack")
	if not special and not plain:
		setup.fighters[who].moves = [DuelHelpSamples.move(title)] as Array[TechniqueData]
	await _open(setup)
	var file: String = folder.path_join(title.replace("/", "_"))
	if special:
		_duel.set("_special_round", _duel.get("_round"))
		_duel.call("_begin_player_turn")
		for k: int in 3:
			await _settle(24)
			await _snap("%s_w%d" % [file, k])
		await _to_help()
	else:
		if plain:
			_duel.set("_attack_cursor", title.right(1).to_int())
		if on < 0:
			_duel.set("_boss_attack_count", CONFIG.tamer_target_every - 1)
		await _to_help()
		if on >= 0 and _hud.state.target != on:
			_duel.set("_target", on)
			_duel.get("_help").call("begin_attack", on + 1)
			_duel.boss_target_changed.emit(on)
			_duel.call("_offer_help")
	while _helper != who:
		_press(&"move_right")
	if _movie and not special:
		RenderingServer.render_loop_enabled = true
		await _settle(30)
	_cut("da")
	var log_of: Dictionary[String, int] = {}
	_duel.boss_attack_started.connect(func(_a: BossAttackData, _i: int) -> void: log_of["start"] = 0)
	_duel.hit_launched.connect(func(_h: int, seconds: float, _c: Color) -> void:
		if not log_of.has("meet"):
			log_of["meet"] = roundi(seconds * 60.0 * 0.92))
	_duel.hit_resolved.connect(func(_h: int, _r: int, _d: int) -> void:
		if not log_of.has("hit"):
			log_of["hit"] = 2)
	_duel.boss_attack_finished.connect(func() -> void: log_of["over"] = 34)
	_duel.intervention_struck.connect(func(_f: int, _c: int, _e: TypeData, _d: int, _m: int) -> void: log_of["over"] = 6)
	_press(&"pick_1" if plain or special and not title.ends_with("help") else &"pick_2")
	await _settle(15)
	await _snap(file + "_0")
	var taken: Array[String] = []
	var order: Array[String] = ["start", "meet", "hit", "over"]
	for k: int in 600:
		await get_tree().process_frame
		for what: String in order:
			if log_of.has(what) and not taken.has(what):
				if log_of[what] <= 0:
					taken.append(what)
					await _snap("%s_%d" % [file, order.find(what) + 1])
				log_of[what] -= 1
		if taken.size() == order.size():
			break
	if _movie:
		await _settle(24)
		_cut("a")


# Per montare il video: da che fotogramma a che fotogramma si vede l'intervento.
func _cut(word: String) -> void:
	if _movie:
		print("TAGLIO %s %d" % [word, Engine.get_process_frames()])


func _snap(file: String) -> void:
	if _movie:
		return
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(file + ".png")
	RenderingServer.render_loop_enabled = false
