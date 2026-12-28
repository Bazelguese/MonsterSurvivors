extends Node
## Da dove si parte e dove si torna, coi tasti veri: il gioco si apre sulla brughiera, e
## da lì si va all'arena, al canyon, alla vetrina, all'hub, alla Terra intatta e al duello di prova, tornando sempre
## alla brughiera (docs/PIANO_PARTITA_VERA.md). Il duello dell'arena torna all'arena.
## Sta alla radice, così resta viva quando le scene cambiano.
## tools/godot.sh --headless --fixed-fps 60 --path . scenes/tests/test_start_scene.tscn
## (senza opzioni: --quit-at-end chiuderebbe la vetrina e il duello di prova; si chiude da sola)
## Con --shot=<file> e lo schermo finto fotografa la schermata d'avvio e basta.

const MOOR: String = "res://scenes/moor.tscn"
const ARENA: String = "res://scenes/main.tscn"
const CANYON: String = "res://scenes/tests/test_canyon_game.tscn"
const SOLO: String = "res://scenes/moor_solo.tscn"
const MAP_VIEW: String = "res://scenes/tests/test_map_view.tscn"
const HUB: String = "res://scenes/hub.tscn"
const WILDS: String = "res://scenes/wilds.tscn"
const PRACTICE: String = "res://scenes/tests/test_boss_duel.tscn"
const DUEL: String = "res://scenes/boss_duel_run.tscn"
## Classe, tre mostri, si parte.
const ARENA_KEYS: Array[Key] = [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER]
const LONGEST: int = 600

var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	CollectionSandbox.enter()
	_move_to_root.call_deferred()


func _move_to_root() -> void:
	# La scena di prova lascia il posto: lei resta attaccata alla radice.
	var root: Window = get_tree().root
	get_parent().remove_child(self)
	root.add_child(self)
	get_tree().current_scene = null
	_run()


func _run() -> void:
	_check("il gioco si apre sulla brughiera", str(ProjectSettings.get_setting("application/run/main_scene")) == MOOR)
	get_tree().change_scene_to_file(MOOR)
	await _arrive(MOOR)
	var select: SquadSelect = _select()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			await _frames(30)
			get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--shot="))
			get_tree().quit()
			return
	await _key(KEY_P)
	var keys: Array = select.trials().map(func(row: PackedStringArray) -> String: return row[1])
	_check("P apre le sette prove", keys == ["B", "M", "N", "V", "O", "H", "J"] and select.page().spots(&"trial") == 7 and select.page().told().contains("l'arena da 10 minuti"), ", ".join(keys))

	await _round_trip("V: l'arena da 10 minuti, e da lì V torna", KEY_V, ARENA, KEY_V)
	await _round_trip("N: il canyon, e da lì V torna", KEY_N, CANYON, KEY_V)
	await _round_trip("O: da soli, e da lì V torna", KEY_O, SOLO, KEY_V)
	await _round_trip("M: la vetrina, ed Esc torna", KEY_M, MAP_VIEW, KEY_ESCAPE)
	await _round_trip("H: l'hub, ed Esc torna", KEY_H, HUB, KEY_ESCAPE)
	await _round_trip("J: la Terra intatta, ed Esc torna", KEY_J, WILDS, KEY_ESCAPE)
	await _round_trip("B: il duello di prova, ed Esc torna", KEY_B, PRACTICE, KEY_ESCAPE)

	_check("il duello della brughiera torna nella brughiera", (get_tree().current_scene.get_node("DuelGate") as DuelGate).snapshot().back_scene == MOOR)
	var canyon: Node = (load(CANYON) as PackedScene).instantiate()
	_check("quello del canyon anche", (canyon.get_node("DuelGate") as DuelGate).back_scene == MOOR)
	canyon.free()

	# L'arena fino in fondo: squadra, F7, duello, e di nuovo l'arena.
	await _key(KEY_V)
	await _arrive(ARENA)
	for code: Key in ARENA_KEYS:
		await _key(code)
	await _frames(20)
	_check("nell'arena si gioca con tre mostri", not _select()._open and (get_tree().current_scene.get_node("Squad") as Squad).monsters.size() == 3)
	await _key(KEY_F7)
	_check("F7 apre il duello", await _arrive(DUEL))
	if _now(DUEL):
		(get_tree().current_scene.get_node("BossDuel/Ui/DuelHud") as DuelHud).exit_requested.emit()
		_check("il duello dell'arena torna nell'arena", await _arrive(ARENA))
	_select().change_squad()
	await _frames(60)
	await _key(KEY_V)
	await _arrive(MOOR)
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
	for code: Key in [KEY_Z, KEY_ENTER]:
		await _key(code)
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
	await _key(KEY_V)
	await _arrive(MOOR)
	var moor: ZonesSquadSelect = _select() as ZonesSquadSelect
	_check("tornando alla partita di sempre la sciarpa è quella della classe", SquadSelect._look.own_scarf == null and SquadSelect._look.is_plain())
	var scarf: Texture2D = moor._look.own_scarf
	await _key(KEY_O)
	await _arrive(SOLO)
	_check("tornando da soli niente domande, e la sciarpa è di nuovo la sua", _select()._open and not _asks() and SquadSelect._look.own_scarf != null and scarf == null)
	await _key(KEY_V)
	await _arrive(MOOR)
	moor = _select() as ZonesSquadSelect
	_check("nella partita di sempre si hanno tutti", moor._state().missing_lines.is_empty() and not moor.questions_first and moor.trials().size() == 7 and get_tree().current_scene.get_node_or_null("Collection") == null)
	_check("la partita di sempre ha ancora la squadra offerta", moor.offers and not moor.solo and not (get_tree().current_scene.get_node("Reserve") as ReserveSystem).places_from_class and not (get_tree().current_scene.get_node("MonsterHealth") as MonsterHealth).lone_gets_up)


# Se adesso ci sono le domande dell'inizio.
func _asks() -> bool:
	var questions: QuestionsScreen = get_tree().current_scene.get_node_or_null("Questions") as QuestionsScreen
	return questions != null and questions.is_open()


func _round_trip(what: String, go: Key, there: String, back: Key) -> void:
	await _key(go)
	var went: bool = await _arrive(there)
	if went and there != MAP_VIEW and there != PRACTICE and there != HUB and there != WILDS:
		_check("%s: lì la squadra si sceglie di nuovo" % what.left(1), _select()._open or _asks())
	await _key(back)
	var returned: bool = await _arrive(MOOR)
	_check(what, went and returned and _select()._open, "andata %s, ritorno %s" % [went, returned])
	if not returned:
		get_tree().change_scene_to_file(MOOR)
		await _arrive(MOOR)


func _select() -> SquadSelect:
	return get_tree().current_scene.get_node("SquadSelect") as SquadSelect


func _now(path: String) -> bool:
	return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == path


func _arrive(path: String) -> bool:
	for k: int in LONGEST:
		if _now(path):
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
	print("PARTENZA E RITORNI: %d controlli, %d sbagliati" % [_checks, _failures])
	get_tree().quit(0 if _failures == 0 else 1)
