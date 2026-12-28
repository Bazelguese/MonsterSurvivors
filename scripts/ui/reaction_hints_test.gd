class_name ReactionHintsTest
extends InterlocksTest
## Le reazioni che si vedono prima, nell'orda (docs/DESIGN.md, "Le reazioni si vedono prima"):
## il segno di una mossa dura più di quello di un attacco base, e nel Focus, scorrendo le mosse
## o mirando, sopra i nemici c'è il nome della reazione e su quanti.
## Scena: scenes/tests/test_reaction_hints.tscn. Dopo "--":
##   --quit-at-end   fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --shots=<cartella> fotografa (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

const CHART: TypeChart = preload("res://data/types/chart.tres")
const HINT_EXPECTED: int = 24


func _run() -> void:
	OS.add_logger(_errors)
	_squad = _game.get_node("Squad")
	_horde = _game.get_node("Horde")
	_tamer = _game.get_node("Tamer")
	_health = _game.get_node("MonsterHealth")
	_aim = _game.get_node("AimPreview")
	_wheel = _game.get_node("TechniqueWheel")
	_time = _game.get_node("TimeSystem")
	_combat = _game.get_node("CombatSystem")
	await _frames(5)
	for code: Key in START_KEYS:
		await _key(code)
	await _frames(10)
	_game.get_node("RunSystem").process_mode = Node.PROCESS_MODE_DISABLED
	_health.set_process(false)
	for name: String in [LICK, "fire/flare", "fire/wildfire"]:
		if not _squad._has_move(FERRET, _file(name)):
			_squad._add_technique(FERRET, _file(name))
	_squad.techniques_changed.emit(_squad._techniques, _squad._technique_owners(), _squad._technique_owner)
	await _clear()
	_test_segno()
	await _clear()
	await _test_lista()
	OS.remove_logger(_errors)
	_check(_errors.count == 0, "nessun errore di script", _errors.told())
	if _checks != HINT_EXPECTED:
		_failed += 1
		print("[NO] controlli fatti: %d, attesi: %d" % [_checks, HINT_EXPECTED])
	print("Le reazioni viste prima: %s (%d controlli, %d sbagliati)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _element(name: String) -> TypeData:
	return load("res://data/types/%s.tres" % name)


func _mark(i: int, name: String) -> void:
	_horde._mark[i] = 0
	_horde._set_mark(i, _horde._type_index[_element(name)], 1.0, 1.0, 1, true)


func _struck(i: int, name: String, technique: TechniqueData) -> float:
	var hit: AttackInfo = AttackInfo.new(1.0, _element(name))
	hit.technique = technique
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 0.3, hit)
	return _horde._mark_left[i]


# --- Quanto dura il segno ---

func _test_segno() -> void:
	var i: int = _place(_at(FERRET) + Vector2(3.0, 0.0))
	_check(CHART.mark_seconds == 4.0 and CHART.move_mark_seconds == 8.0, "4 secondi l'attacco base, 8 una mossa", [CHART.mark_seconds, CHART.move_mark_seconds])
	_check(is_equal_approx(_struck(i, "fire", null), 4.0), "un attacco base lascia il segno per 4 secondi", _horde._mark_left[i])
	_check(is_equal_approx(_struck(i, "fire", _file("fire/flare")), 8.0), "una mossa per 8", _horde._mark_left[i])
	_check(is_equal_approx(_struck(i, "fire", null), 8.0), "un attacco base dello stesso elemento non lo accorcia", _horde._mark_left[i])
	_check(is_equal_approx(_struck(i, "water", null), 4.0), "uno di un altro elemento mette il suo", _horde._mark_left[i])


# --- La lista del Focus ---

func _hints() -> Array[HordeHints.Hint]:
	return _view()._hints


func _view() -> ReactionHints:
	return _game.get_node("ReactionHints")


func _hinted() -> Dictionary:
	var out: Dictionary = {}
	for hint: HordeHints.Hint in _hints():
		out[hint.reaction.display_name] = hint.count
	return out


# Mette il cursore della lista sulla mossa name del furetto.
func _look_at(name: String) -> void:
	_wheel._open_monster(FERRET)
	var rows: Array = _wheel._monster_techniques[FERRET]
	for k: int in rows.size():
		if (_wheel._techniques[rows[k]] as TechniqueData).source_file() == _file(name):
			_wheel._cursor = k
	await _frames(12)


func _test_lista() -> void:
	_health.on_squad_healed()
	var center: Vector2 = _at(FERRET)
	var near: Array[int] = []
	for k: int in 6:
		near.append(_place(center + Vector2.from_angle(k * 0.35 - 0.9) * (3.0 + 0.4 * (k % 2))))
	var far: int = _place(center + Vector2(30.0, 0.0))
	for k: int in 3:
		_mark(near[k], "water")
	for k: int in [3, 4]:
		_mark(near[k], "nature")
	_mark(far, "water")
	await _frames(5)
	_check(_hints().is_empty() and _view().shown_tags().is_empty(), "fuori dal Focus niente")
	await _open_focus()
	await _look_at("fire/flare")
	_check(_hinted() == {"Vapore": 3, "Incendio": 2}, "sulla mossa di Fuoco: Vapore su 3, Incendio su 2, e chi è lontano non conta", _hinted())
	await _photo("lista")
	var tags: Array[Array] = _view().shown_tags()
	_check(tags.map(func(tag: Array) -> String: return tag[0]) == ["Vapore ×3", "Incendio ×2"], "i due nomi si leggono", tags)
	_check(tags.size() == 2 and not (tags[0][1] as Rect2).intersects(tags[1][1]), "e non si coprono", tags)
	var screen: Rect2 = Rect2(Vector2.ZERO, _view()._canvas.size)
	_check(tags.all(func(tag: Array) -> bool: return screen.encloses(tag[1])), "e stanno nello schermo", tags)
	var camera: Camera3D = get_viewport().get_camera_3d()
	var over: Array = _hints().map(func(hint: HordeHints.Hint) -> bool:
		return hint.spots.has(hint.at) and hint.spots.size() == hint.count and _view()._on_screen(camera, hint.at, hint.height).is_finite())
	_check(over == [true, true], "ognuno sta sopra uno dei suoi nemici", over)
	# Una cura non fa reazioni.
	await _look_at(LICK)
	_check(_hints().is_empty() and _view().shown_tags().is_empty(), "su una cura niente", _hinted())
	await _look_at("fire/flare")
	_check(not _hints().is_empty(), "e tornando su Flare di nuovo")
	# Un segno dello stesso elemento non reagisce; chi non ha segno nemmeno.
	for i: int in near:
		_mark(i, "fire")
	await _frames(12)
	_check(_hints().is_empty(), "segni di Fuoco con una mossa di Fuoco: niente", _hinted())
	for i: int in near:
		_horde._mark[i] = 0
	_mark(near[2], "water")
	await _frames(12)
	_check(_hinted() == {"Vapore": 1} and _view().shown_tags()[0][0] == "Vapore", "su uno solo: solo il nome", _view().shown_tags())
	# Il gruppo grande di nomi: quattro reazioni vicine.
	for k: int in 6:
		_mark(near[k], ["water", "nature", "earth", "metal", "air", "lightning"][k])
	await _frames(12)
	await _photo("tante")
	tags = _view().shown_tags()
	var clear: bool = true
	for a: int in tags.size():
		for b: int in range(a + 1, tags.size()):
			clear = clear and not (tags[a][1] as Rect2).intersects(tags[b][1])
	_check(tags.size() == 6 and clear and tags.all(func(tag: Array) -> bool: return screen.encloses(tag[1])), "sei nomi insieme: tutti leggibili, nessuno sopra un altro", tags)
	# Mirando: solo chi è nell'area, e la carta dice quali.
	for k: int in 6:
		_horde._mark[near[k]] = 0
	_mark(near[0], "water")
	_mark(near[5], "nature")
	await _aim_at(FERRET, "fire/flare", _horde._pos[near[0]])
	await _frames(60)  # la telecamera arriva alla vista della mira
	await _point_at(_horde._pos[near[0]])
	await _frames(12)
	var taken: Dictionary = _hinted()
	_check(taken.has("Vapore") and not taken.has("Incendio"), "mirando conta solo chi è nell'area", taken)
	_check(_says("Reazione: Vapore"), "la carta della mira dice quale", _aim.card_lines())
	for i: int in near:
		_horde._pos[i] = _horde._pos[near[0]] + Vector2(0.15, 0.0) * near.find(i)
	_mark(near[1], "water")
	await _frames(20)
	await _photo("mira")
	_check(_says("3 reazioni: Vapore ×2, Incendio"), "e se sono di più, quali e quante", _aim.card_lines())
	await _press(&"focus_cancel")
	await _frames(12)
	_check(_hinted() == {"Vapore": 2, "Incendio": 1}, "tornati alla lista si riconta a portata", _hinted())
	# Chi cade esce dal conto.
	_horde._hp[near[5]] = 0.0
	await _frames(12)
	_check(_hinted() == {"Vapore": 2}, "chi è caduto non conta più", _hinted())
	_time._set_focus_active(false)
	await _frames(30)
	_check(_hints().is_empty() and _view().shown_tags().is_empty(), "chiuso il Focus non resta niente", _hinted())
	# Quali mosse.
	var wrong: PackedStringArray = []
	var able: int = 0
	for folder: String in ResourceLoader.list_directory("res://data/moves"):
		for file: String in ResourceLoader.list_directory("res://data/moves/" + folder):
			var move: TechniqueData = load("res://data/moves/%s%s" % [folder, file]) as TechniqueData
			if move == null or folder == "common/":
				continue
			able += int(move.can_start_reactions())
			if move.can_start_reactions() and move.helps_ally() or move.can_start_reactions() and move.full_reach() <= 0.0:
				wrong.append(file)
	_check(wrong.is_empty() and able > 60, "%d mosse possono far reazione, e di ognuna si sa fin dove arriva" % able, wrong)
	await _clear()


func _says(text: String) -> bool:
	return _aim.card_lines().any(func(line: Array) -> bool: return line[0] == text)
