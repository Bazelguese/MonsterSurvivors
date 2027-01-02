extends Node
## Da dove si parte e dove si torna, coi tasti veri: il gioco si apre sul titolo, e da lì si va alla
## brughiera e a ogni modalità, tornando sempre al titolo. Il duello di una partita torna alla sua partita.
## Sta alla radice, così resta viva quando le scene cambiano.
## tools/godot.sh --headless --fixed-fps 60 --path . scenes/tests/test_start_scene.tscn
## (senza opzioni: --quit-at-end chiuderebbe la vetrina e il duello di prova; si chiude da sola)
## Con --shot=<file> e lo schermo finto fotografa la schermata d'avvio e basta.

const TITLE: String = "res://scenes/title.tscn"
const MOOR: String = "res://scenes/moor.tscn"
const ARENA: String = "res://scenes/main.tscn"
const CANYON: String = "res://scenes/tests/test_canyon_game.tscn"
const SOLO: String = "res://scenes/moor_solo.tscn"
const MAP_VIEW: String = "res://scenes/tests/test_map_view.tscn"
const HUB: String = "res://scenes/hub.tscn"
const WILDS: String = "res://scenes/wilds.tscn"
const WOOD: String = "res://scenes/wood.tscn"
const PRACTICE: String = "res://scenes/tests/test_boss_duel.tscn"
const DUEL: String = "res://scenes/boss_duel_run.tscn"
## Classe, tre mostri, si parte.
const ARENA_KEYS: Array[Key] = [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER]
const LONGEST: int = 600

var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	CollectionSandbox.enter()
	LastNightSandbox.enter()
	_move_to_root.call_deferred()


func _move_to_root() -> void:
	# La scena di prova lascia il posto: lei resta attaccata alla radice.
	var root: Window = get_tree().root
	get_parent().remove_child(self)
	root.add_child(self)
	get_tree().current_scene = null
	_run()


func _run() -> void:
	_check("il gioco si apre sul titolo", str(ProjectSettings.get_setting("application/run/main_scene")) == TITLE)
	get_tree().change_scene_to_file(TITLE)
	await _arrive(TITLE)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			await _frames(30)
			get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--shot="))
			get_tree().quit()
			return
	await _round_trip("Parti: la brughiera", KEY_ENTER, MOOR)
	await _round_trip("V: l'arena da 10 minuti", KEY_V, ARENA)
	await _round_trip("N: il canyon", KEY_N, CANYON)
	await _round_trip("O: da un mostro solo, anche dalle domande", KEY_O, SOLO)
	await _round_trip("M: la vetrina", KEY_M, MAP_VIEW)
	await _round_trip("H: l'hub", KEY_H, HUB)
	await _round_trip("J: la Terra intatta", KEY_J, WILDS)
	await _round_trip("L: la notte nel Bosco", KEY_L, WOOD)
	await _round_trip("B: il duello di prova", KEY_B, PRACTICE)
	await _check_moor()

	# L'arena fino in fondo: squadra, F7, duello, e di nuovo l'arena.
	await _key(KEY_V)
	await _arrive(ARENA)
	await SquadKeys.play(self, ARENA_KEYS)
	await _frames(20)
	_check("nell'arena si gioca con tre mostri", not _select()._open and (get_tree().current_scene.get_node("Squad") as Squad).monsters.size() == 3)
	await _key(KEY_F7)
	_check("F7 apre il duello", await _arrive(DUEL))
	if _now(DUEL):
		(get_tree().current_scene.get_node("BossDuel/Ui/DuelHud") as DuelHud).exit_requested.emit()
		_check("il duello dell'arena torna nell'arena", await _arrive(ARENA))
	_check("dall'arena in corso si torna al titolo", await _leave_from_pause())
	await _check_solo()
	_finish()


# Da soli: un mostro, niente offerte, e ricominciando si resta lì.
func _check_solo() -> void:
	await _key(KEY_O)
	await _arrive(SOLO)
	# Prima ci sono le domande: Invio a tutte, e si arriva alla classe.
	var questions: QuestionsScreen = get_tree().current_scene.get_node("Questions") as QuestionsScreen
	_check("da soli: prima le domande", _asks())
	for k: int in 900:
		if not questions.is_open():
			break
		await _key(KEY_ENTER)
	_check("in fondo alle domande si sceglie la classe", _select()._open and not _asks())
	await SquadKeys.play(self, [KEY_Z, KEY_ENTER])
	await _frames(20)
	var squad: Squad = get_tree().current_scene.get_node("Squad") as Squad
	_check("da soli: un mostro, e si gioca subito", not _select()._open and squad.monsters.size() == 1 and not (get_tree().current_scene.get_node("ZonesOfferScreen") as ZonesOfferScreen).page())
	var first: MonsterData = squad.monsters[0]
	(get_tree().current_scene.get_node("RunSystem") as RunSystem).restart()
	await _frames(60)
	squad = get_tree().current_scene.get_node("Squad") as Squad
	_check("ricominciando si resta da soli, con lo stesso", _now(SOLO) and squad.monsters.size() == 1 and squad.monsters[0] == first, str(squad.monsters.size()))
	_check("e dal duello si torna qui", (get_tree().current_scene.get_node("DuelGate") as DuelGate).snapshot().back_scene == SOLO)
	_select().change_squad()
	await _frames(60)
	_check("cambiando mostro si sceglie di nuovo, sempre da soli, senza rifare le domande", _now(SOLO) and _select()._open and not _asks())
	await _back_to_title()
	await _key(KEY_ENTER)
	await _arrive(MOOR)
	var moor: ZonesSquadSelect = _select() as ZonesSquadSelect
	_check("tornando alla partita di sempre la sciarpa è quella della classe", SquadSelect._look.own_scarf == null and SquadSelect._look.is_plain())
	var scarf: Texture2D = moor._look.own_scarf
	await _back_to_title()
	await _key(KEY_O)
	await _arrive(SOLO)
	_check("tornando da soli niente domande, e la sciarpa è di nuovo la sua", _select()._open and not _asks() and SquadSelect._look.own_scarf != null and scarf == null)
	await _back_to_title()
	await _key(KEY_ENTER)
	await _arrive(MOOR)
	moor = _select() as ZonesSquadSelect
	_check("nella partita di sempre si hanno tutti", moor._state().missing_lines.is_empty() and not moor.questions_first and moor.trials().is_empty() and get_tree().current_scene.get_node_or_null("Collection") == null)
	_check("la partita di sempre ha ancora la squadra offerta", moor.offers and not moor.solo and not (get_tree().current_scene.get_node("Reserve") as ReserveSystem).places_from_class and not (get_tree().current_scene.get_node("MonsterHealth") as MonsterHealth).lone_gets_up)


# Se adesso ci sono le domande dell'inizio.
func _asks() -> bool:
	var questions: QuestionsScreen = get_tree().current_scene.get_node_or_null("Questions") as QuestionsScreen
	return questions != null and questions.is_open()


func _round_trip(what: String, go: Key, there: String) -> void:
	await _key(go)
	var went: bool = await _arrive(there)
	_check("%s: si arriva, e il gioco riparte" % what, went and not get_tree().paused and not LoadingScreen.is_traveling())
	if went and there in [MOOR, ARENA, CANYON, SOLO]:
		_check("%s: lì si sceglie chi viene" % what.get_slice(":", 0), _select()._open or _asks())
	_check("%s: Esc riporta al titolo" % what.get_slice(":", 0), await _back_to_title())


# Esc, tante volte quante servono (chi è già scelto se ne va prima).
func _back_to_title() -> bool:
	for k: int in 8:
		if LoadingScreen.is_traveling():
			break
		await _key(KEY_ESCAPE)
	var returned: bool = await _arrive(TITLE)
	if not returned:
		get_tree().paused = false
		get_tree().change_scene_to_file(TITLE)
		await _arrive(TITLE)
	return returned


# In partita: Esc, Esci, "Torna al titolo", sì.
func _leave_from_pause() -> bool:
	if _select()._open:
		await SquadKeys.play(self, [KEY_ENTER])
		await _frames(30)
	var pause: PauseMenu = get_tree().current_scene.get_node("PauseMenu") as PauseMenu
	await _key(KEY_ESCAPE)
	await _key(KEY_W)
	await _key(KEY_ENTER)
	for k: int in 6:
		if pause.chosen_row().id == PauseMenu.TITLE:
			break
		await _key(KEY_S)
	await _key(KEY_ENTER)
	await _key(KEY_S)
	await _key(KEY_ENTER)
	return await _arrive(TITLE)


# Nella brughiera: il duello torna lì, dalla partita e dalla fine della partita si torna al titolo.
func _check_moor() -> void:
	await _key(KEY_ENTER)
	await _arrive(MOOR)
	(_select() as ZonesSquadSelect).offers = false
	_check("il duello della brughiera torna nella brughiera", (get_tree().current_scene.get_node("DuelGate") as DuelGate).snapshot().back_scene == MOOR)
	var canyon: Node = (load(CANYON) as PackedScene).instantiate()
	_check("quello del canyon nel canyon", (canyon.get_node("DuelGate") as DuelGate).back_scene == CANYON)
	canyon.free()
	(get_tree().current_scene.get_node("EndScreen") as EndScreen).title_wanted.emit()
	_check("dalla fine della partita si torna al titolo", await _arrive(TITLE))


func _select() -> SquadSelect:
	return get_tree().current_scene.get_node("SquadSelect") as SquadSelect


func _now(path: String) -> bool:
	return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == path


func _arrive(path: String) -> bool:
	for k: int in LONGEST:
		if _now(path) and not LoadingScreen.is_traveling():
			await _frames(10)
			return true
		await get_tree().process_frame
	return false


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _check(what: String, right: bool, detail: String = "") -> void:
	_checks += 1
	_failures += 0 if right else 1
	print("%s %s%s" % ["[ok]" if right else "[NO]", what, "" if detail.is_empty() else " (%s)" % detail])


func _finish() -> void:
	CollectionSandbox.leave()
	LastNightSandbox.leave()
	print("PARTENZA E RITORNI: %d controlli, %d sbagliati" % [_checks, _failures])
	get_tree().quit(0 if _failures == 0 else 1)
