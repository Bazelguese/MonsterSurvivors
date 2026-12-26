extends Node
## Scena di prova del passo R1 (docs/PIANO_RISERVA.md): quanti mostri porta
## ogni classe e quanto danno fanno (scenes/tests/test_class_squads.tscn).
## Apre la scena di gioco vera e la usa coi tasti, una partita per classe
## (C ricarica la scena e riapre la scelta):
## 1. la schermata chiede il numero di mostri della classe; uno in più è
##    rifiutato; passando a una classe con meno posti resta fuori l'ultimo
##    scelto; con meno mostri del dovuto non si parte;
## 2. in partita: mostri, caselle dell'HUD, schede del Focus coi tasti 1-4,
##    danno degli attacchi base, delle mosse e della fotografia per il duello.
## Con -- --quit-at-end si chiude da sola. Per guardare: -- --pose=select o
## --pose=hud o --pose=focus, con --class=specialista (o stratega, cacciatore);
## --others = nella scelta gli ultimi mostri del roster; --shot=<file> salva la foto.

const KEYS_MONSTER: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8]
const KEYS_CLASS: Array[Key] = [KEY_Z, KEY_X, KEY_C]
const CLASS_FILES: PackedStringArray = ["specialista", "stratega", "cacciatore"]
## Quello che dice il piano, nell'ordine delle classi del roster.
const FIELD: PackedInt32Array = [3, 4, 2]
const DAMAGE: PackedFloat32Array = [1.0, 1.0, 1.0]
const TOLERANCE: float = 0.001

@onready var _select: SquadSelect = $Main/SquadSelect
@onready var _squad: Squad = $Main/Squad
@onready var _wheel: TechniqueWheel = $Main/TechniqueWheel
@onready var _hud: Hud = $Main/Hud
@onready var _gate: DuelGate = $Main/DuelGate

# Quello che deve sopravvivere al ricaricamento della scena.
static var _phase: int = 0
static var _checks: int = 0
static var _failures: int = 0
static var _pose: String = ""
static var _pose_class: int = 0

var _refused: int = 0


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pose="):
			_pose = arg.trim_prefix("--pose=")
		elif arg.begins_with("--class="):
			_pose_class = maxi(CLASS_FILES.find(arg.trim_prefix("--class=")), 0)
	_select.choice_refused.connect(func() -> void: _refused += 1)
	_run.call_deferred()


func _run() -> void:
	await _frames(3)
	if _pose != "":
		await _show_pose()
		return
	if _phase == 0:
		await _check_screen()
	await _check_class(_phase)
	_phase += 1
	if _phase < FIELD.size():
		# C chiede conferma: giù sul sì e Invio. La scena si ricarica: dopo, questo nodo non c'è più.
		for code: Key in [KEY_C, KEY_S, KEY_ENTER]:
			_tap(code)
		return
	print("Mostri per classe: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


# --- 1. La schermata --------------------------------------------------------------

func _check_screen() -> void:
	for k: int in 3:
		await _key(KEYS_MONSTER[k])
	await _key(KEY_4)
	_check("senza classe se ne scelgono 3, il quarto è rifiutato", _select._selected() == PackedInt32Array([0, 1, 2]) and _refused == 1)
	await _key(KEY_X)
	_check("Stratega: 3 su 4, non si parte ancora", not _select.can_start() and _select.status_text().contains("3 di 4"), _select.status_text())
	await _key(KEY_ENTER)
	_check("e Invio non fa niente", _select._open)
	await _key(KEY_8)
	_check("col quarto si parte", _select._selected().size() == 4 and _select.can_start())
	# Il primo del roster tolto e rimesso: adesso è l'ultimo scelto.
	await _key(KEY_1)
	await _key(KEY_1)
	await _check_fits([0, 1, 2, 7])
	for k: int in [0, 1, 2, 7, 3, 4, 5, 6]:
		await _key(KEYS_MONSTER[k])
	await _check_fits([3, 4, 5, 6])
	for k: int in [3, 4, 5, 6, 1, 2, 7, 0]:
		await _key(KEYS_MONSTER[k])
	await _key(KEY_Z)
	_check("Specialista: resta fuori l'ultimo scelto (il furetto)", _select._selected() == PackedInt32Array([1, 2, 7]), str(_select._selected()))
	await _key(KEY_C)
	_check("Cacciatore: ne restano 2, i primi scelti", _select._selected() == PackedInt32Array([1, 2]) and _select.can_start(), str(_select._selected()))
	await _key(KEY_1)
	_check("il terzo è rifiutato", _select._selected().size() == 2 and _refused == 2)
	await _key(KEY_X)
	_check("tornando allo Stratega ne mancano 2", _select._selected().size() == 2 and not _select.can_start())
	for k: int in FIELD.size():
		var text: String = _select.class_text(k)
		_check("la carta della classe dice \"%d mostri\"" % FIELD[k], text.to_lower().contains("%d mostri" % FIELD[k]), text)


# Con 4 mostri linguette, passive e mosse stanno nello schermo, sopra le
# classi, e le scritte nelle caselle. Passive e mosse si vedono di un mostro
# alla volta: si guardano tutti.
func _check_fits(team: Array[int]) -> void:
	await _frames(3)
	_check("scelti %s" % str(team), _select._selected() == PackedInt32Array(team), str(_select._selected()))
	var row: Rect2 = Rect2()
	var out: PackedStringArray = PackedStringArray()
	for k: int in team:
		_select.look_at(k)
		await _frames(2)
		var tiles: Array[ChoiceTile] = []
		tiles.append_array(_select.tab_tiles())
		tiles.append_array(_select.passive_tiles())
		tiles.append_array(_select.move_tiles())
		for tile: ChoiceTile in tiles:
			var rect: Rect2 = tile.get_global_rect()
			row = rect if row.size == Vector2.ZERO else row.merge(rect)
			for text: Array in tile.measured_texts():
				if float(text[2]) > float(text[3]) + 0.5:
					out.append(str(text[0]))
	_check("4 mostri: quattro linguette, una per mostro", _select.tab_tiles().size() == 4, str(_select.tab_tiles().size()))
	_check("4 mostri: passive e mosse stanno nello schermo", row.position.x >= 0.0 and row.end.x <= 1920.0, str(row))
	_check("4 mostri: la fila non arriva alle classi", row.end.y <= _select.class_tiles()[0].get_global_rect().position.y, "%s" % row.end.y)
	_check("4 mostri: le scritte stanno nelle caselle", out.is_empty(), " | ".join(out))


# --- 2. In partita ----------------------------------------------------------------

func _check_class(index: int) -> void:
	await _start_with(index)
	var who: String = CLASS_FILES[index]
	var count: int = FIELD[index]
	_check("%s: in campo %d mostri" % [who, count], _squad.monsters.size() == count, "%d" % _squad.monsters.size())
	_check("%s: %d caselle nell'HUD" % [who, count], _panels() == count, "%d" % _panels())
	for i: int in _squad.monsters.size():
		var data: MonsterData = _squad.monsters[i]
		var plain: float = _squad.stats_config.scale_multipliers[data.stat_value(MonsterData.Stat.POWER)]
		var expected: float = plain * DAMAGE[index]
		_check("%s, %s: attacco base x%s" % [who, data.name_at(0), DAMAGE[index]], absf(_squad._base_damage(i) - data.base_damage * expected) < TOLERANCE)
		for slot: int in _squad._techniques.size():
			if _squad._technique_owner[slot] == i:
				var file: TechniqueData = _squad._technique_sources[slot]
				_check("%s, %s: danno x%s" % [who, file.display_name, DAMAGE[index]], absf(_squad._techniques[slot].damage - file.damage * expected) < TOLERANCE, "%s" % _squad._techniques[slot].damage)
	var fighters: Array[DuelFighter] = _gate.snapshot().fighters
	_check("%s: nel duello entrano %d mostri" % [who, count], fighters.size() == count)
	_check("%s: col loro danno" % who, absf(fighters[0].power_multiplier - _squad._stat_multiplier(0, MonsterData.Stat.POWER)) < TOLERANCE)
	await _key(KEY_SPACE)
	await _frames(3)
	for i: int in count:
		await _key(KEYS_MONSTER[i])
		await _frames(2)
		var shown: Dictionary = _wheel.shown()
		_check("%s: nel Focus il tasto %d apre il suo mostro" % [who, i + 1], shown["visible"] and shown["monster"] == i, str(shown))
	var last: Rect2 = _wheel._tab_rect(count - 1)
	_check("%s: le schede stanno nella lista" % who, last.end.x <= _wheel._origin().x + TechniqueWheel.PANEL_WIDTH + 0.5)
	await _key(KEY_SPACE)
	await _frames(3)
	await _check_pact(who, count)


# La pagina "chi lasci?" del patto, aperta da sola: una carta per mostro, tutte
# nello schermo, e il tasto dell'ultimo mostro lo sceglie davvero.
func _check_pact(who: String, count: int) -> void:
	var screen: PactScreen = $Main/PactScreen
	var picked: Array[int] = []
	var note: Callable = func(slot: int) -> void: picked.append(slot)
	screen.slot_picked.connect(note)
	screen.on_pact_changed(true)
	screen.on_replacement_asked(0, load("res://data/enemies/fire_elite.tres") as EnemyData, PactOfferData.new())
	await get_tree().create_timer(PactScreen.ACCEPT_DELAY + 0.1).timeout
	_check("%s: il patto mostra %d mostri" % [who, count], screen._card_buttons.size() == count, "%d" % screen._card_buttons.size())
	var first: Rect2 = screen._card_buttons[0].get_global_rect()
	var end: Rect2 = screen._card_buttons[count - 1].get_global_rect()
	_check("%s: le carte del patto stanno nello schermo" % who, first.position.x >= 0.0 and end.end.x <= 1920.0, "%s - %s" % [first, end])
	await _key(KEYS_MONSTER[count - 1])
	_check("%s: il tasto %d sceglie l'ultimo" % [who, count], picked == [count - 1], str(picked))
	_check("%s: \"Indietro\" dice il tasto giusto" % who, screen.back_key().contains("4") == (count < 4) and screen._back_button.key_text == screen.back_key(), screen.back_key())
	screen.on_pact_changed(false)
	screen.slot_picked.disconnect(note)


# Sceglie la classe e tanti mostri quanti ne vuole, poi Invio.
func _start_with(index: int) -> void:
	await _key(KEYS_CLASS[index])
	for k: int in _select.roster.monsters.size():
		if _select._selected().size() < FIELD[index] and not _select._selected().has(k):
			await _key(KEYS_MONSTER[k])
	if _pose == "select":
		return
	await _key(KEY_ENTER)
	await _frames(5)


func _panels() -> int:
	var count: int = 0
	for child: Node in _hud._slots.get_children():
		if not child.is_queued_for_deletion():
			count += 1
	return count


func _show_pose() -> void:
	await _start_with(_pose_class)
	if _pose == "focus":
		await _key(KEY_SPACE)
		await _frames(3)
		await _key(KEYS_MONSTER[FIELD[_pose_class] - 1])
	elif _pose == "select" and OS.get_cmdline_user_args().has("--others"):
		for k: int in 8:
			if _select._selected().has(k):
				await _key(KEYS_MONSTER[k])
		for k: int in range(4, 4 + FIELD[_pose_class]):
			await _key(KEYS_MONSTER[k])
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			await get_tree().create_timer(2.0).timeout
			get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--shot="))
			get_tree().quit()


# --- Aiuti ------------------------------------------------------------------------

func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if ok or detail == "" else " — " + detail])


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _send(code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		_send(code, pressed)
		await _frames(2)


func _tap(code: Key) -> void:
	_send(code, true)
	_send(code, false)
