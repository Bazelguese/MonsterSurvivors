extends Node
## Da dove si parte e dove si torna, coi tasti veri: il gioco si apre sulla brughiera, e
## da lì si va all'arena, al canyon, alla vetrina e al duello di prova, tornando sempre
## alla brughiera (docs/PIANO_PARTITA_VERA.md). Il duello dell'arena torna all'arena.
## Sta alla radice, così resta viva quando le scene cambiano.
## tools/godot.sh --headless --fixed-fps 60 --path . scenes/tests/test_start_scene.tscn
## (senza opzioni: --quit-at-end chiuderebbe la vetrina e il duello di prova; si chiude da sola)
## Con --shot=<file> e lo schermo finto fotografa la schermata d'avvio e basta.

const MOOR: String = "res://scenes/moor.tscn"
const ARENA: String = "res://scenes/main.tscn"
const CANYON: String = "res://scenes/tests/test_canyon_game.tscn"
const MAP_VIEW: String = "res://scenes/tests/test_map_view.tscn"
const PRACTICE: String = "res://scenes/tests/test_boss_duel.tscn"
const DUEL: String = "res://scenes/boss_duel_run.tscn"
## Classe, tre mostri, si parte.
const ARENA_KEYS: Array[Key] = [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER]
const LONGEST: int = 600

var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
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
	var keys: PackedStringArray = PackedStringArray()
	for mini: ChoiceMini in select.commands():
		keys.append(mini.key_text)
	_check("in alto i quattro comandi", keys == PackedStringArray(["B", "M", "N", "V"]), ", ".join(keys))
	_check("si leggono e non si coprono", _apart(select))

	await _round_trip("V: l'arena da 10 minuti, e da lì V torna", KEY_V, ARENA, KEY_V)
	await _round_trip("N: il canyon, e da lì V torna", KEY_N, CANYON, KEY_V)
	await _round_trip("M: la vetrina, ed Esc torna", KEY_M, MAP_VIEW, KEY_ESCAPE)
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
	_finish()


func _round_trip(what: String, go: Key, there: String, back: Key) -> void:
	await _key(go)
	var went: bool = await _arrive(there)
	if went and there != MAP_VIEW and there != PRACTICE:
		_check("%s: lì la squadra si sceglie di nuovo" % what.left(1), _select()._open)
	await _key(back)
	var returned: bool = await _arrive(MOOR)
	_check(what, went and returned and _select()._open, "andata %s, ritorno %s" % [went, returned])
	if not returned:
		get_tree().change_scene_to_file(MOOR)
		await _arrive(MOOR)


# I comandi stanno nello schermo, non si coprono fra loro e non coprono il titolo.
func _apart(select: SquadSelect) -> bool:
	var header: ChoiceHeader = select.header()
	var view: Vector2 = get_viewport().get_visible_rect().size
	# Il titolo comincia sotto la prima riga di comandi.
	var title_top: float = ChoiceHeader.TITLE_BASE + (SquadSelect.HEADER_SIZE - ChoiceHeader.NORMAL_SIZE) * 0.66 - SquadSelect.HEADER_SIZE * 0.75
	var title_left: float = view.x * 0.5 + ChoiceHeader.RIGHT - ElectricUi.text_width(ElectricUi.title_font(), header.shown_title(), SquadSelect.HEADER_SIZE, 3.0)
	var minis: Array[ChoiceMini] = select.commands()
	for k: int in minis.size():
		var box: Rect2 = minis[k].get_global_rect()
		if box.position.x < 0.0 or box.position.y < 0.0 or box.end.x > view.x or (box.end.x > title_left and box.end.y > title_top):
			return false
		for other: int in range(k + 1, minis.size()):
			if box.intersects(minis[other].get_global_rect()):
				return false
		for tile: ChoiceTile in select.roster_tiles():
			if box.intersects(tile.get_global_rect()):
				return false
	return true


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
	print("PARTENZA E RITORNI: %d controlli, %d sbagliati" % [_checks, _failures])
	get_tree().quit(0 if _failures == 0 else 1)
