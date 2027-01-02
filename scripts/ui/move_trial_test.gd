extends "res://scripts/ui/card_scene_test.gd"
## Prova della mossa da imparare provata sul campo (scenes/tests/test_move_trial.tscn; progetto in
## docs/superpowers/specs/2026-12-29-mossa-da-imparare-dove-si-gioca-design.md): la partita vera, in mezzo all'orda.
## Dopo --: --quit-at-end; --in, --class, --squad, --stage, --place, --hour, --seed, --fight come test_card_scene;
## --only=<gruppi separati da virgola> fra prova, scelta, carte, ritorno, mosse (con --part=k/n), casi, evolve, sella
## (solo moor e wood), posti;
## con lo schermo finto --shots=<cartella>: --moves=<file delle mosse da virgole, o all> fotografa ogni mossa quando
## colpisce (--part=k/n, --who=N il mostro, --at-seconds=0.4,0.8 i momenti, --mounted in sella, --page=2 la scelta di
## chi lascia il posto, --bare senza la schermata); --tour gira il filmato (le righe TAGLIO dicono i fotogrammi).

const WATCH: int = 150

var _moves: MovesSystem
var _learn: LearnMoveScreen
var _ghost: AttackEffects
var _ghost_volumes: VolumeEffects


func _run() -> void:
	await _open()
	_moves = _main.get_node(^"MovesSystem") as MovesSystem
	_learn = _main.get_node(^"LearnMoveScreen") as LearnMoveScreen
	_ghost = _main.get_node(^"AimGhost") as AttackEffects
	_ghost_volumes = _main.get_node(^"GhostVolumes") as VolumeEffects
	if _has("--tour"):
		await _film_trial()
	elif not _shots.is_empty():
		await _shoot_moves()
	else:
		for group: Array in [["prova", _trial_checks], ["scelta", _swap_checks], ["carte", _cards_checks], ["ritorno", _back_checks], ["mosse", _all_moves_checks],
				["casi", _case_checks], ["evolve", _evolve_checks], ["posti", _spot_checks], ["sella", _ride_checks]]:
			if _only.is_empty() or _only.has(group[0]):
				print("--- %s" % group[0])
				await (group[1] as Callable).call()
		_check("nessun errore in tutta la prova, di script o del motore", _errors.count == 0 and _errors.engine == 0, _errors.told_all())
	OS.remove_logger(_errors)
	print("LA MOSSA PROVATA SUL CAMPO (%s): %d controlli, %d sbagliati" % [_where, _checks, _wrong])
	if _has("--quit-at-end"):
		get_tree().quit(1 if _wrong > 0 else 0)


# --- Le proposte ---

# Propone questa mossa da sola, come un premio: coi posti pieni si apre su "chi lascia il posto".
func _teach(i: int, move: TechniqueData) -> void:
	_moves._batch.append([i, move, false, false])
	_moves.learning_changed.emit(true)
	_moves._offer_next()


# Una mossa che il mostro i non ha: la prima che fa danno fra quelle che può imparare.
func _fresh(i: int, count: int = 1) -> Array[TechniqueData]:
	var out: Array[TechniqueData] = []
	var pool: Array[TechniqueData] = _squad.monsters[i].start_move_choices()
	for entry: MoveEntry in _squad.monsters[i].level_moves + _squad.monsters[i].stage_moves:
		pool.append(entry.move)
	pool.append_array(_squad.monsters[i].later_common_moves(99))
	for move: TechniqueData in pool:
		if not (_moves._moves[i] as Array).has(move) and not out.has(move) and out.size() < count and move.hurts():
			out.append(move)
	return out


# Riempie i posti del mostro i.
func _fill(i: int) -> void:
	for move: TechniqueData in _fresh(i, _moves._free_slots(i)):
		_moves._teach(i, move)
		await _frames(2)


func _trial() -> MoveTrial:
	return _scene.trial()


# --- Controlli ---

func _trial_checks() -> void:
	for i: int in _squad.monsters.size():
		var move: TechniqueData = _fresh(i)[0]
		var named: String = "%s, %s" % [_squad.monsters[i].name_at(_squad._stage[i]), move.display_name]
		_teach(i, move)
		_check("%s: la schermata c'è subito, a gioco fermo, e il campo si vede" % named, _learn.shown_page() != "" and _learn.is_filmed() and _time.sim_speed == 0.0 and _scene.is_filming())
		await get_tree().process_frame
		var life: float = _life()
		var fastest: Vector2 = await _watch(WATCH)
		_check("%s: la telecamera ci va senza stacchi" % named, fastest.x < FASTEST and fastest.y < FASTEST_TURN, "%.0f al secondo, %.0f gradi" % [fastest.x, fastest.y])
		_check("%s: la prova, e il suo disegno c'è" % named, _trial().tries() == 1 and _trial().shown_move() == _learn._move and _drawn > 0, "%d volte, %d disegni" % [_trial().tries(), _drawn])
		_check("%s: i nemici presi lampeggiano (%d), e nessuno perde vita" % [named, _trial().caught().size()], _flashed == _trial().caught().size() and is_equal_approx(life, _life()), "%d su %d, vita %.0f, era %.0f" % [_flashed, _trial().caught().size(), _life(), life])
		_look_at_trial(named, i)
		await _watch(roundi(_scene.trial_config.loop_seconds * 60.0))
		_check("%s: finché non si sceglie la rifà" % named, _trial().tries() == 2, str(_trial().tries()))
		await _key(KEY_3)
		await _until_plays()
		await _frames(30)
	_check("rifiutate, si gioca", _time.sim_speed > 0.0 and not _scene.is_filming())


var _drawn: int = 0
var _flashed: int = 0

# Guarda per tanti fotogrammi: la telecamera più svelta (unità, gradi al secondo), i disegni, chi lampeggia.
func _watch(count: int) -> Vector2:
	var fastest: Vector2 = Vector2.ZERO
	var before: Transform3D = _camera.global_transform
	var lit: Dictionary[int, bool] = {}
	_drawn = 0
	for n: int in count:
		await get_tree().process_frame
		var now: Transform3D = _camera.global_transform
		fastest.x = maxf(fastest.x, now.origin.distance_to(before.origin) / STEP)
		fastest.y = maxf(fastest.y, rad_to_deg(now.basis.get_rotation_quaternion().angle_to(before.basis.get_rotation_quaternion())) / STEP)
		before = now
		_drawn = maxi(_drawn, _ghost._active + _ghost_volumes._effects)
		for i: int in _horde._count:
			if _horde._flash_left[i] > 0.0:
				lit[i] = true
	_flashed = lit.size()
	return fastest


func _life() -> float:
	var sum: float = 0.0
	for i: int in _horde._count:
		sum += _horde._hp[i]
	return sum


# Il mostro sta sopra lo strappo, intero e dalla parte da cui lancia; dove batte il colpo si vede; niente di solido davanti.
func _look_at_trial(named: String, i: int) -> void:
	var points: PackedVector2Array = _trial().aim()
	var size: Vector2 = _squad._cards._size(i)
	var feet: Vector2 = _camera.unproject_position(TerrainData.ground(_camera.terrain, points[0]))
	var head: Vector2 = _camera.unproject_position(TerrainData.ground(_camera.terrain, points[0], size.y))
	var hit: Vector2 = _camera.unproject_position(TerrainData.ground(_camera.terrain, points[1].lerp(points[2], 0.5)))
	_check("%s: sta fra la banda e lo strappo, il colpo pure" % named, head.y > LearnBoard.BAND - 40.0 and feet.y < 760.0 and feet.x > 120.0 and feet.x < 1800.0 and hit.x > 0.0 and hit.x < 1920.0 and hit.y > LearnBoard.BAND and hit.y < 780.0, "testa %s, piedi %s, colpo %s" % [head.round(), feet.round(), hit.round()])
	var covered: float = _covered(_scene.shown_cast(), _camera.global_position)
	_check("%s: niente di solido davanti a lui" % named, covered < 0.35, "%.2f" % covered)


func _man() -> Vector2:
	return Vector2(_tamer._model.global_position.x, _tamer._model.global_position.z)


# Il domatore: quanto si è spostato da place, se copre il mostro o il colpo, se è addosso alla telecamera. Vuoto = bene.
func _wrong_man(place: Vector2) -> String:
	var points: PackedVector2Array = _trial().aim()
	var wrong: PackedStringArray = PackedStringArray()
	if _man().distance_to(place) > 0.01:
		wrong.append("si è spostato di %.2f" % _man().distance_to(place))
	var eye: Vector2 = Vector2(_camera.global_position.x, _camera.global_position.z)
	var away: float = eye.distance_to(_man())
	var head: Vector3 = TerrainData.ground(_camera.terrain, _man(), 0.9)
	if not _camera.is_position_behind(head) and away < eye.distance_to(points[0]) - 0.2:
		var him: Vector2 = _camera.unproject_position(head)
		if him.x > 0.0 and him.x < 1920.0:
			if away < 1.8:
				wrong.append("è addosso alla telecamera (%.1f)" % away)
			if absf(him.x - _camera.unproject_position(TerrainData.ground(_camera.terrain, points[0], 0.5)).x) < 540.0 / away * 0.5:
				wrong.append("copre il mostro")
	return ", ".join(wrong)


# Pagina 2: quella guardata la prova. Il domatore resta dov'è: a girare è la telecamera.
func _swap_checks() -> void:
	await _fill(0)
	var fresh: TechniqueData = _fresh(0)[0]
	_teach(0, fresh)
	await _frames(40)
	_check("la prova parte dalla mossa nuova", _trial().shown_move() == fresh)
	var place: Vector2 = _man()
	await _key(KEY_2)
	var wrong: PackedStringArray = PackedStringArray()
	var fastest: Vector2 = Vector2.ZERO
	for k: int in _learn._moves.size():
		if k > 0:
			await _key(KEY_D)
		if _trial().shown_move() != _learn._moves[_learn.look()]:
			wrong.append("%s, ma si guarda %s" % [_trial().shown_move().display_name, _learn._moves[_learn.look()].display_name])
		fastest = fastest.max(await _watch(110))
		if _wrong_man(place) != "":
			wrong.append("%s: il domatore %s" % [_learn._moves[k].display_name, _wrong_man(place)])
		if _trial().tries() != 1 or _drawn == 0:
			wrong.append("%s: %d volte, %d disegni" % [_learn._moves[k].display_name, _trial().tries(), _drawn])
	_check("le mosse che ha, una per una: quella guardata la prova, e il domatore non cambia posto", wrong.is_empty(), str(wrong))
	_check("e la telecamera passa dall'una all'altra senza stacchi", fastest.x < FASTEST and fastest.y < FASTEST_TURN, "%.0f al secondo, %.0f gradi" % [fastest.x, fastest.y])
	await _key(KEY_ESCAPE)
	await _frames(3)
	_check("Esc torna alla mossa nuova, e la prova", _learn.shown_page() == "proposta" and _trial().shown_move() == fresh)
	await _frames(30)
	await _key(KEY_2)
	await _frames(30)
	var leaves: TechniqueData = _learn._moves[_learn.replaceable_positions()[0]]
	_learn.look_at_choice(_learn.replaceable_positions()[0])
	await _key(KEY_ENTER)
	_check("Invio: la mossa guardata lascia il posto", (_moves._moves[0] as Array).has(fresh) and not (_moves._moves[0] as Array).has(leaves))
	await _until_plays()


# Sopra le carte: decisa la mossa si va alle carte senza tornare su, e senza che si vedano prima.
func _cards_checks() -> void:
	await _through()
	_moves._pending.clear()
	_moves._pending.append([0, _fresh(0)[0], false])
	_moves._pending.append([1, _fresh(1)[0], false])
	_progression._pending_levels = 1
	_progression._open_if_pending()
	await _frames(2)
	_check("due mosse in attesa: si comincia dalla prima, e le carte non si vedono", _learn.is_filmed() and _trial().is_on() and _screen._screen.modulate.a == 0.0 and _screen.shown_cards().size() == 3)
	_check("la cornice delle carte non c'è, l'interfaccia nemmeno", not _screen.frame()._shown and (_main.get_node(^"HudCurtain") as HudCurtain)._menu)
	await _frames(60)
	var first: Vector2 = _trial().aim()[0]
	await _key(KEY_3)
	_check("decisa la prima, prova l'altro mostro", _trial().is_on() and _trial().shown_move() == _learn._move and _trial().aim()[0].distance_to(first) > 0.3 and _learn.shown_page() == "proposta")
	await _frames(60)
	await _key(KEY_3)
	var free: bool = false
	var fastest: Vector2 = Vector2.ZERO
	for n: int in 60:
		var before: Vector3 = _camera.global_position
		await get_tree().process_frame
		fastest.x = maxf(fastest.x, before.distance_to(_camera.global_position) / STEP)
		free = free or not _camera._directed
	_check("poi le carte, senza lasciare la telecamera in mezzo", _screen._screen.modulate.a == 1.0 and _screen.is_filmed() and _screen.frame()._shown and not free and fastest.x < FASTEST, "%.0f" % fastest.x)
	_check("e si guarda chi riceve la carta", not _trial().is_on() and _is_right(_progression._offer[_screen.highlighted()], _scene.shown_cast()))
	await _key(KEY_ENTER)
	await _through()
	_check("alla fine si gioca", _time.sim_speed > 0.0 and not _scene.is_filming() and _screen._screen.modulate.a == 1.0)


# Tutto deve tornare com'era.
func _back_checks() -> void:
	await _through()
	await _frames(40)
	var numbers: AttackEffectsConfig = _ghost.config
	var before: Array = _state()
	var high: float = _camera._distance
	_teach(0, _fresh(0)[0])
	await _frames(100)
	var wrong: PackedStringArray = PackedStringArray()
	for named: String in HIDDEN:
		if _main.get_node(NodePath(named)).get(&"visible"):
			wrong.append(named)
	_check("effetti, barre e segni della partita non si vedono", wrong.is_empty(), str(wrong))
	await _key(KEY_3)
	_check("la schermata se ne va, il gioco aspetta la telecamera", _learn.shown_page() == "" and _time.sim_speed == 0.0)
	var early: PackedStringArray = PackedStringArray()
	var low: float = _camera._distance
	var waited: float = await _until_plays(early)
	_check("poi riparte, e solo allora tornano colpi, numeri e barre", early.is_empty() and waited < 0.4 and _camera._distance > lerpf(low, high, 0.3), "%s, %.2f s, %.1f fra %.1f e %.1f" % [early, waited, _camera._distance, low, high])
	var after: Array = _state()
	_check("ognuno è dove e com'era", _alike(before, after), "%s\n%s" % [before, after])
	_check("il fantasma della mira è quello di prima, e vuoto", _ghost.config == numbers and _ghost._usual == null and _ghost._active + _ghost_volumes._effects == 0 and _ghost_volumes._sim_speed == 1.0)
	_check("nessuno lampeggia più", range(_horde._count).all(func(i: int) -> bool: return _horde._flash_left[i] <= _horde._flash_seconds))
	await _frames(60)
	_check("telecamera e interfaccia sono tornate, la schermata non c'è più", not _camera._directed and (_main.get_node(^"Hud") as CanvasLayer).visible and not _learn.board().visible and _tamer._model.position == Vector3.ZERO)


# C'è qualcuno che la mossa prenderebbe, girando dalla parte giusta? Chi sta dietro una pietra no.
func _someone_in_reach() -> bool:
	var trial: MoveTrial = _trial()
	var near: float = 0.0
	var far: float = trial._move.attack_range * 0.9
	if trial._is_round():
		var reach: float = trial._a.distance_to(trial._home)
		if not trial._stays() and not trial._is_for_tamer():
			reach = minf(maxf(trial._move.attack_range, trial._config.reaches[0]), trial._config.reaches[-1])
			near = trial._config.reaches[0] - trial._move.radius * 0.8
		far = reach + trial._move.radius * 0.8
	var middle: Vector3 = TerrainData.ground(_camera.terrain, trial._home, 0.55)
	var boxes: Array[Transform3D] = _scene.boxes_near(middle, 14.0)
	for at: Vector2 in trial._near:
		if SightLine.boxed(middle, PackedVector3Array([TerrainData.ground(_camera.terrain, at, 0.4)]), boxes) > 0.0:
			continue
		var gap: float = at.distance_to(trial._home)
		if gap >= near and gap <= far:
			return true
	return false


# Ogni mossa del gioco, provata: qualcosa si vede, e il lampo arriva col disegno.
func _all_moves_checks() -> void:
	var who: int = 0
	_teach(who, _fresh(who)[0])
	await _frames(60)
	var part: PackedStringArray = _option("part", "1/1").split("/")
	var all: Array[TechniqueData] = _every_move()
	var empty: PackedStringArray = PackedStringArray()
	var off: PackedStringArray = PackedStringArray()
	var slow: float = 0.0
	var count: int = 0
	var missed: PackedStringArray = PackedStringArray()
	var could: int = 0
	var place: Vector2 = _man()
	var moved: PackedStringArray = PackedStringArray()
	for k: int in range(int(part[0]) - 1, all.size(), int(part[1])):
		var began: int = Time.get_ticks_usec()
		_scene.on_move_watched(who, _squad.monsters[who], _squad._stage[who], all[k])
		slow = maxf(slow, (Time.get_ticks_usec() - began) / 1000.0)
		count += 1
		await _watch(100)
		if _wrong_man(place) != "":
			moved.append("%s %s" % [all[k].display_name, _wrong_man(place)])
		if _drawn == 0:
			empty.append(all[k].display_name)
		if all[k].hurts() and _someone_in_reach():
			could += 1
			if _trial().caught().is_empty():
				missed.append(all[k].display_name)
		if _flashed != _trial().caught().size():
			off.append("%s %d/%d" % [all[k].display_name, _flashed, _trial().caught().size()])
		var points: PackedVector2Array = _trial().aim()
		if points.has(Vector2.INF) or not points[3].is_finite() or points[0].distance_to(points[3]) > 12.0:
			off.append("%s va in %s" % [all[k].display_name, points[3]])
	_check("%d mosse del gioco, provate: di ognuna si vede il disegno" % count, empty.is_empty(), str(empty))
	_check("e chi è preso lampeggia", off.is_empty(), str(off.slice(0, 8)))
	_check("il domatore resta al suo posto, e non copre chi la prova", moved.is_empty(), str(moved))
	_check("quasi mai a vuoto, se attorno c'è qualcuno", missed.size() <= could / 8, "%d su %d %s" % [missed.size(), could, missed])
	_check("scegliere da che parte lanciarla costa meno di 60 millesimi", slow < 60.0, "%.0f" % slow)
	await _key(KEY_3)
	await _until_plays()


func _every_move() -> Array[TechniqueData]:
	var out: Array[TechniqueData] = []
	for folder: String in DirAccess.get_directories_at("res://data/moves"):
		if folder == "test":
			continue
		for file: String in DirAccess.get_files_at("res://data/moves/" + folder):
			out.append(load("res://data/moves/%s/%s" % [folder, file.trim_suffix(".remap")]) as TechniqueData)
	return out


# Chi è a terra, chi è in riserva, il boss che chiama.
func _case_checks() -> void:
	await _through()
	var health: MonsterHealth = _main.get_node(^"MonsterHealth") as MonsterHealth
	health._knock_out(1)
	await _frames(40)
	_check("il mostro è a terra", _squad._is_down(1))
	_teach(1, _fresh(1)[0])
	await _watch(WATCH)
	_check("chi è a terra resta steso, ma la mossa si vede", _learn.is_filmed() and _drawn > 0 and _squad._is_down(1) and _trial().aim()[3] == _trial().aim()[0])
	await _key(KEY_3)
	await _until_plays()
	await _frames(30)
	# Un colpo a testa, e attorno nessuno: si vede lo stesso dove batte.
	_teach(0, _fresh(0)[0])
	var far: float = _scene.trial_config.longest
	_scene.trial_config.longest = 0.01
	_scene.on_move_watched(0, _squad.monsters[0], _squad._stage[0], load("res://data/moves/signatures/hair_trigger.tres") as TechniqueData)
	await _watch(100)
	_scene.trial_config.longest = far
	_check("un colpo a testa si vede anche se attorno non c'è nessuno", _trial().caught().is_empty() and _drawn > 0, str(_drawn))
	await _key(KEY_3)
	await _until_plays()
	await _frames(30)
	# In riserva: la schermata coi raggi, e il campo non si gira.
	await _key(KEY_F8)
	await _frames(10)
	var last: int = _squad.monsters.size() - 1
	_check("c'è un mostro in riserva", _squad._is_out(last))
	_teach(last, _fresh(last)[0])
	await _frames(20)
	_check("per chi è in riserva la schermata è coi raggi e lui grande, e la telecamera resta dov'è", _learn.shown_page() != "" and not _learn.is_filmed() and _learn.hero().visible and not _scene.is_filming() and not _camera._directed and not _trial().is_on())
	await _key(KEY_3)
	await _until_plays()
	_check("e poi si gioca", _time.sim_speed > 0.0 and not _learn.board().visible)
	_check("e la squadra è libera: nessuno resta fermo in posa", not _squad._cards.is_on())
	# Prima uno in campo, poi quello in riserva: dal campo ai raggi.
	_teach(0, _fresh(0)[0])
	_moves._batch.append([last, _fresh(last)[0], false, false])
	await _frames(60)
	await _key(KEY_3)
	await _frames(30)
	_check("dopo uno in campo, quello in riserva: dal campo ai raggi", _learn._monster == last and not _learn.is_filmed() and _learn.hero().visible and not _camera._directed, str(_learn._monster))
	await _key(KEY_3)
	await _until_plays()
	_scene.on_boss_requested()
	_teach(0, _fresh(0)[0])
	await _frames(20)
	_check("se il boss sta chiamando, niente scena", not _learn.is_filmed() and not _scene.is_filming(), "%s %s, %s" % [_learn.is_filmed(), _scene.is_filming(), _learn.shown_title()])
	await _key(KEY_3)
	await _until_plays()
	_scene._boss_called = false


func _evolve_checks() -> void:
	await _through()
	_moves._pending.clear()
	var evolution: EvolutionSystem = _main.get_node(^"EvolutionSystem") as EvolutionSystem
	var scene: EvolutionScene = _main.get_node(^"EvolutionScene") as EvolutionScene
	_squad.set_stage(0, 0)
	evolution._stage[0] = 0
	evolution._pending.clear()
	_moves._pending.append([0, _fresh(0)[0], false])
	evolution.on_stage_gifted(0)
	var left: int = 300
	while not _trial().is_on() and left > 0:
		left -= 1
		await get_tree().process_frame
	_check("chi deve evolvere ha una mossa da decidere: prima la prova", _trial().is_on() and _learn.is_filmed() and not scene.is_playing())
	await _frames(60)
	await _key(KEY_3)
	await _frames(20)
	var hidden: bool = HIDDEN.size() == Array(HIDDEN).filter(func(named: String) -> bool: return not _main.get_node(NodePath(named)).get(&"visible")).size()
	_check("poi evolve, e la telecamera è della sua scena", scene.is_playing() and not _scene.is_filming() and _camera._directed and hidden)
	await _through()
	_check("finito tutto si gioca, da grande", _time.sim_speed > 0.0 and _squad._stage[0] == 1 and (_main.get_node(^"EvolutionScreen") as EvolutionScreen)._screen.modulate.a == 1.0)


# In tanti posti: si vede chi la prova, e la scelta del lato non costa.
func _spot_checks() -> void:
	await _through()
	var covered: PackedStringArray = PackedStringArray()
	var spots: PackedVector2Array = _spots()
	var count: int = 0
	for at: Vector2 in spots:
		await _stand(at)
		_camera._look_turn = 47.0 * count
		_camera._turn = _camera._look_turn
		await _frames(4)
		var who: int = count % _squad.monsters.size()
		_teach(who, _fresh(who)[0])
		await _frames(20)
		count += 1
		var goal: CardScene.View = _scene.goal()
		var hidden: float = _covered(_scene.shown_cast(), CardScene.eye_of(goal))
		if hidden > 0.35:
			covered.append("%s %.1f" % [at.round(), hidden])
		if _walled() > 0.35:
			covered.append("%s muro %.1f" % [at.round(), _walled()])
		await _frames(10)
		await _key(KEY_3)
		await _through()
	_check("in %d posti della mappa niente copre chi prova la mossa" % spots.size(), covered.is_empty(), str(covered))


func _ride_checks() -> void:
	if not _has_places():
		return
	await _through()
	await _mount()
	var bard: ZonesBard = _main.get_node(^"ZonesBard") as ZonesBard
	var ridden: int = _squad._ridden
	_check("il domatore è in sella", ridden >= 0 and _tamer._model.is_seated() and bard._up)
	_teach(ridden, _fresh(ridden)[0])
	await _watch(WATCH)
	_check("il cavalcato esce e la prova lui, il domatore gli sta accanto a piedi", _drawn > 0 and _squad._in_steed != ridden and _squad._views[ridden].visible and not _tamer._model.is_seated())
	_look_at_trial("in sella", ridden)
	await _key(KEY_3)
	await _until_plays()
	await _frames(60)
	_check("poi è di nuovo in sella", _squad._ridden == ridden and _tamer._model.is_seated() and bard._up and _squad._in_steed == ridden)
	var other: int = (ridden + 1) % _squad.monsters.size()
	_teach(other, _fresh(other)[0])
	await _watch(WATCH)
	_check("un compagno la prova mentre lui resta in sella", _drawn > 0 and _tamer._model.is_seated() and _squad._in_steed == ridden)
	await _key(KEY_3)
	await _until_plays()


# --- Foto e filmato ---

func _shoot_moves() -> void:
	if _has("--mounted"):
		await _mount()
	var who: int = int(_option("who", "0"))
	if who < 0:
		who = _squad._ridden
	var asked: String = _option("moves", "")
	var all: Array[TechniqueData] = []
	if asked == "all":
		all = _every_move()
	for named: String in asked.split(",", false) if asked != "all" else PackedStringArray():
		all.append(load("res://data/moves/%s.tres" % named) as TechniqueData)
	if all.is_empty():
		all = _fresh(who)
	if int(_option("page", "1")) == 2:
		await _fill(who)
	_teach(who, all[0])
	await _frames(40)
	if int(_option("page", "1")) == 2:
		await _key(KEY_2)
		all.assign(_learn._moves)
	if _has("--bare"):
		_learn.visible = false
	var part: PackedStringArray = _option("part", "1/1").split("/")
	var moments: PackedStringArray = _option("at-seconds", "0.45").split(",")
	for k: int in range(int(part[0]) - 1, all.size(), int(part[1])):
		if int(_option("page", "1")) == 2:
			_learn.look_at_choice(k)
		else:
			_scene.on_move_watched(who, _squad.monsters[who], _squad._stage[who], all[k])
		for moment: String in moments:
			while _trial()._clock < float(moment):
				await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			for n: int in 2:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%03d_%s_%s.jpg" % [_shots, k, all[k].source_file().resource_path.get_file().get_basename(), moment.replace(".", "")], 0.85)
			RenderingServer.render_loop_enabled = false


# Il filmato: due mosse a un livello (la prima si impara, la seconda prende il posto di un'altra), poi la carta.
# --learn=<mostro>:<mossa> e --swap=<mostro>:<mossa>:<quante se ne guardano> dicono quali.
func _film_trial() -> void:
	if _has("--mounted"):
		await _mount()
	var learn: PackedStringArray = _option("learn", "").split(":")
	var swap: PackedStringArray = _option("swap", "").split(":")
	_moves._pending.clear()
	for job: PackedStringArray in [learn, swap] as Array[PackedStringArray]:
		if job.size() < 2:
			continue
		if job == swap:
			await _fill(int(job[0]))
		_moves._pending.append([int(job[0]), load("res://data/moves/%s.tres" % job[1]) as TechniqueData, false])
	await _frames(20)
	RenderingServer.render_loop_enabled = true
	print("TAGLIO %d" % Engine.get_process_frames())
	await _seconds(1.4)
	_progression._pending_levels = 1
	_progression._open_if_pending()
	if learn.size() >= 2 and _learn._monster == int(learn[0]):
		await _seconds(6.2)
		await _key(KEY_1)
	if swap.size() >= 2:
		await _seconds(3.4)
		await _key(KEY_2)
		for k: int in int(swap[2]):
			await _seconds(2.7)
			await _key(KEY_D)
		await _seconds(2.7)
		await _key(KEY_ENTER)
	if _screen.shown_cards().size() > 0:
		await _seconds(1.8)
		await _key(KEY_S)
		await _seconds(1.6)
		await _key(KEY_ENTER)
	await _until_plays()
	await _seconds(1.6)
	print("TAGLIO %d" % Engine.get_process_frames())
	RenderingServer.render_loop_enabled = false
