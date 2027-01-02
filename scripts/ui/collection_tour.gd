extends Node
## Il giro intero della collezione, nelle scene vere e coi tasti veri: si parte con l'unico che si ha, patto
## con la creatura vicina, il domatore cade, "Cambia squadra", e si riparte con quella presa; poi il gioco si
## chiude e si riapre. Quello che succede solo nella prima schermata lo prova test_collection.
## tools/godot.sh --headless --fixed-fps 60 --path . scenes/tests/test_collection_tour.tscn -- --quit-at-end
## Con --tour va piano, da filmare con --write-movie; con --shots=<cartella> e lo schermo finto fotografa.

const SOLO: String = "res://scenes/moor_solo.tscn"
const FERRET: MonsterData = preload("res://data/monsters/furetto_mascherato.tres")
const QUESTIONS: QuestionsConfig = preload("res://data/config/questions.tres")
const LONGEST: int = 1800

var _checks: int = 0
var _failures: int = 0
var _slow: bool = false
var _shots: String = ""
var _errors: ScriptErrors = ScriptErrors.new()


func _ready() -> void:
	OS.add_logger(_errors)
	CollectionSandbox.enter()
	_slow = OS.get_cmdline_user_args().has("--tour")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
			RenderingServer.render_loop_enabled = false
	_begin.call_deferred()


func _begin() -> void:
	# La scena di prova lascia il posto: lei resta attaccata alla radice.
	var root: Window = get_tree().root
	get_parent().remove_child(self)
	root.add_child(self)
	get_tree().current_scene = null
	# Chi ha già risposto alle domande: Scintillo e la sciarpa ocra.
	var saved: CollectionSystem = CollectionSystem.new()
	saved.roster = load("res://data/config/roster.tres")
	saved.questions = QUESTIONS
	add_child(saved)
	saved.on_questions_answered(FERRET, QUESTIONS.scarves[0].cloth)
	saved.queue_free()
	await _run()
	CollectionSandbox.leave()
	OS.remove_logger(_errors)
	_check("nessun errore in tutta la prova, di script", _errors.count == 0, _errors.told())
	print("COLLEZIONE, IL GIRO INTERO: %d controlli, %d sbagliati" % [_checks, _failures])
	get_tree().quit(0 if _failures == 0 else 1)


func _run() -> void:
	SquadSelect.ask_next()
	get_tree().change_scene_to_file(SOLO)
	await _until(func() -> bool: return _now() and _select()._open)
	await _beat(70)
	_check("si parte da chi si ha", _says("1 di %d" % RosterLines.files().size()) and _says("prendi Scintillo"))
	await _shot("1_uno")
	await _press(KEY_D, 60)
	await _shot("2_sagoma")
	await _press(KEY_ENTER, 30)
	await _press(KEY_A, 40)
	for code: Key in [KEY_ENTER, KEY_ENTER]:
		await _press(code, 26)
	await _beat(60)
	_check("in partita da soli", _part("Squad").monsters == [FERRET])

	# Tre tracce: se ne segue una, a terra, e il patto.
	var first: ZonesFirst = _part("ZonesFirst")
	var pact: PactSystem = _part("PactSystem")
	var track: ZonesFirst.Track = first.tracks()[0]
	var made: MonsterData = track.kind.monster
	_check("tre tracce, di linee che mancano", first.tracks().size() == 3 and first.tracks().all(func(one: ZonesFirst.Track) -> bool: return not one.is_known and one.kind.monster != FERRET))
	await _put(track.at + Vector2(5.0, 7.0))
	await _until(func() -> bool: return _creature() >= 0 and first.chosen() == 0)
	_check("arrivando vicino è scelta", first.chosen() == 0)
	await _beat(40)
	var horde: ZonesHorde = _part("Horde")
	horde._set_hitter(AttackInfo.SOURCE_SQUAD, null)
	horde._apply_damage(_creature(), 1000.0, 0, false, 1.0, false)
	await _beat(50)
	await _until(func() -> bool: return pact._bodies.has(track.elite))
	await _put(pact._bodies[track.elite] + Vector2(1.0, 1.0))
	await _until(func() -> bool: return pact.prompt_id() >= 0)
	await _beat(20)
	await _press(KEY_E, 60)
	_check("il patto è aperto", pact.is_open())
	# Finché la scena non ha finito un tasto la fa solo finire.
	var deal: PactScreen = _part("PactScreen")
	await _until(deal.is_ready_to_pick)
	await _frames(50)
	await _press(KEY_1, 60)
	await _until(deal.is_ready_to_pick)
	await _frames(50)
	if pact._step == PactSystem.Step.MOVES:
		await _press(KEY_ENTER, 10)
	await _until(func() -> bool: return not pact.is_open())
	await _beat(5)
	_check("il mostro nuovo è in squadra", _part("Squad").monsters == [FERRET, made])
	var notices: HudNotices = (_part("Hud") as Hud).piece(HudMessage.Zone.NOTICE)
	var kept_title: String = "%s è con te per sempre" % made.name_at(0)
	await _until(func() -> bool: return notices.shown().any(func(message: HudMessage) -> bool: return message.title == kept_title))
	_check("e si legge che resta", notices.shown().any(func(message: HudMessage) -> bool: return message.title == kept_title))
	await _beat(30)
	await _shot("3_resta")
	await _beat(80)

	# Si perde: resta lo stesso.
	(_part("Tamer") as Tamer).take_damage(99999.0)
	var end: EndScreen = _part("EndScreen")
	await _until(func() -> bool: return end.is_open())
	await _frames(60)
	await _beat(150)
	_check("persa: la riga c'è", end.story().kept == [made] and end.page().written().any(func(one: Array) -> bool: return one[0] == made.name_at(0) + " è con te per sempre."))
	await _shot("4_fine")
	await _press(KEY_C, 5)
	await _until(func() -> bool: return _now() and _part("SquadSelect") != null and _select()._open and _select()._screen.visible)
	await _beat(100)
	_check("si torna alla fila, e in luce c'è quello nuovo", _says("2 di %d" % RosterLines.files().size()) and _says("nuovo") and _says("prendi %s" % made.name_at(0)), _select().page().told().left(80))
	await _shot("5_nuovo")
	for code: Key in [KEY_ENTER, KEY_ENTER]:
		await _press(code, 40)
	await _beat(90)
	_check("e si riparte con lui", _part("Squad").monsters == [made])
	_check("fra le tre vicine ce n'è un'altra che manca", (_part("ZonesFirst") as ZonesFirst).tracks().any(func(one: ZonesFirst.Track) -> bool: return one.kind.monster not in [FERRET, made]))
	if _slow:
		return
	# Il gioco chiuso e riaperto: si passa dal titolo.
	CollectionSystem.forget()
	SquadSelect._remembered = PackedInt32Array([5])
	ZonesSquadSelect._in_trial = false
	ZonesSquadSelect._aside = []
	SquadSelect.ask_next()
	SquadSelect._look = TamerLook.new()
	get_tree().change_scene_to_file("res://scenes/title.tscn")
	await _until(func() -> bool: return _is_in("title.tscn"))
	await _press(KEY_O, 5)
	await _until(func() -> bool: return _now() and _select()._open)
	_check("riaperto il gioco ci sono tutti e due, con la sciarpa", _says("2 di %d" % RosterLines.files().size()) and not _says("nuovo") and SquadSelect._look.own_scarf == QUESTIONS.scarves[0].cloth)
	for k: int in 4:
		if not LoadingScreen.is_traveling():
			await _press(KEY_ESCAPE, 5)
	await _until(func() -> bool: return _is_in("title.tscn"))
	await _press(KEY_ENTER, 5)
	await _until(func() -> bool: return _is_in("moor.tscn") and _select()._open)
	_check("e tornando alla partita di sempre c'è chi si era lasciato lì", _select().current_monster() == 5, str(_select().current_monster()))


# --- Attrezzi ------------------------------------------------------------------------------

func _is_in(scene: String) -> bool:
	return get_tree().current_scene != null and get_tree().current_scene.scene_file_path.ends_with(scene) and not LoadingScreen.is_traveling()


func _now() -> bool:
	return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == SOLO and not LoadingScreen.is_traveling()


func _part(called: String) -> Node:
	return get_tree().current_scene.get_node(called)


func _select() -> ZonesSquadSelect:
	return _part("SquadSelect") as ZonesSquadSelect


func _says(words: String) -> bool:
	return _select().page().told().contains(words)


func _creature() -> int:
	var horde: ZonesHorde = _part("Horde")
	for i: int in horde._count:
		if horde._first_ones.has(horde._elite_id[i]) and horde._first_ones[horde._elite_id[i]].track == 0 and horde._hp[i] > 0.0:
			return i
	return -1


func _put(at: Vector2) -> void:
	var tamer: Tamer = _part("Tamer")
	tamer.global_position = Vector3(at.x, 0.0, at.y)
	tamer._stand_on_ground()
	tamer.position_changed.emit(tamer.global_position)
	await _frames(2)


func _press(code: Key, after: int) -> void:
	for down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)
	await _beat(after)


# Quanto si resta a guardare: filmando tutto, se no un attimo.
func _beat(count: int) -> void:
	await _frames(count if _slow else mini(count, 12))


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _until(done: Callable) -> void:
	for n: int in LONGEST:
		if done.call():
			return
		await get_tree().process_frame
	_check("aspettato troppo", false)


func _shot(what: String) -> void:
	if _shots.is_empty():
		return
	await _frames(60)
	RenderingServer.render_loop_enabled = true
	await _frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, what])
	RenderingServer.render_loop_enabled = false


func _check(what: String, right: bool, detail: String = "") -> void:
	_checks += 1
	_failures += 0 if right else 1
	print("%s %s%s" % ["[ok]" if right else "[NO]", what, "" if detail.is_empty() else " (%s)" % detail])
