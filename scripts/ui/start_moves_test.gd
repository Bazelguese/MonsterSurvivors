extends Node
## Scena di prova del passo M5 del piano delle mosse: la scelta delle 2 mosse
## d'inizio nella schermata di scelta della squadra
## (scenes/tests/test_start_moves.tscn). Apre la scena di gioco vera
## (scenes/main.tscn) e la usa come il giocatore, con tasti e clic veri
## (Input.parse_input_event e push_input), niente lasciato al caso:
## 1. per ognuna delle 8 linee (tasti 1-8): sotto la carta compaiono le firme
##    dello stadio 1 col rombo ◆ e tutte le mosse del gruppo d'inizio (3-4),
##    ognuna con nome, elemento e la riga di descrizione; già scelte le prime 2;
##    le firme non sono pulsanti e Q, E, R, F non le toccano;
## 2. squadra furetto, medusa, tartaruga: A e D cambiano mostro, Q E R F
##    prendono e lasciano le mosse, clic sulle mosse; mai più di 2 (la terza è
##    rifiutata), con meno di 2 non si parte; clic sulle firme non fa niente;
## 3. Invio: le mosse scelte arrivano alla Squadra (firme dello stadio 1 e poi
##    le scelte, nei posti), alla lista del Focus (aperta con Spazio, mostri coi
##    tasti 1-3), all'HUD e al registro di playtest;
## 4. R: la run ricomincia senza schermata, con le stesse mosse;
## 5. C: la schermata si riapre con le stesse scelte; fuori il furetto, dentro
##    il colibrì (mai toccato) e subito Invio: parte con le prime 2.
## Ogni controllo nel pannello Output: "[ok]" oppure "[NO]". Alla fine:
## "Mosse d'inizio: tutto come previsto (N controlli)." oppure cosa non va.
## Con -- --quit-at-end si chiude da sola. -- --pose=1: la schermata con la
## squadra scelta e le mosse cambiate, ferma, per guardarla; --pose=2: la
## lista del Focus aperta sulla tartaruga dopo l'avvio.

## La squadra della prova, per file (nell'ordine del roster), e le mosse da
## scegliere (indici nel gruppo d'inizio di ognuno).
const TEAM_FILES: PackedStringArray = ["furetto_mascherato.tres", "medusa_ciclope.tres", "tartaruga_cyborg.tres"]
## Il mostro mai toccato che entra dopo C, per i valori di partenza in partita.
const FRESH_FILE: String = "colibri_vortice.tres"
const KEYS_MONSTER: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8]
const KEYS_MOVE: Array[Key] = [KEY_Q, KEY_E, KEY_R, KEY_F]

@onready var _main: Node = $Main
@onready var _select: SquadSelect = $Main/SquadSelect
@onready var _squad: Squad = $Main/Squad
@onready var _wheel: TechniqueWheel = $Main/TechniqueWheel
@onready var _hud: Hud = $Main/Hud
@onready var _log: Node = $Main/PlaytestLog

# Tutto quello che deve sopravvivere al ricaricamento della scena (R e C).
static var _phase: int = 0
static var _checks: int = 0
static var _failures: PackedStringArray = PackedStringArray()
static var _quit_at_end: bool = false
static var _pose: int = 0
# Le mosse attese per ogni mostro della squadra (nomi, firme comprese) e le
# mosse d'inizio scelte (nomi), nell'ordine della squadra.
static var _expected_moves: Array = []
static var _expected_start: Array = []

var _refused: int = 0
var _changed: int = 0


func _ready() -> void:
	if _phase == 0:
		for arg: String in OS.get_cmdline_user_args():
			if arg == "--quit-at-end":
				_quit_at_end = true
			elif arg.begins_with("--pose="):
				_pose = arg.trim_prefix("--pose=").to_int()
	_select.choice_refused.connect(func() -> void: _refused += 1)
	_select.choice_changed.connect(func(_added: bool) -> void: _changed += 1)
	_run.call_deferred()


func _run() -> void:
	await _frames(3)
	match _phase:
		0:
			if _pose == 0:
				await _check_lines()
			await _choose_team()
		1:
			await _after_restart()
		_:
			await _after_change_squad()


# --- 1. Le 8 linee ------------------------------------------------------------

func _check_lines() -> void:
	var roster: RosterData = _select.roster
	_check("schermata", "la schermata di scelta è aperta", _select._open and _select._screen.visible, "")
	for k: int in roster.monsters.size():
		var data: MonsterData = roster.monsters[k]
		var who: String = data.name_at(0)
		await _key(KEYS_MONSTER[k])
		var shown: bool = _select._selected().has(k) and _select.current_monster() == k and not _select.move_tiles().is_empty()
		_check(who, "con il tasto %d entra in squadra e compaiono le sue mosse" % (k + 1), shown, "")
		if not shown:
			continue
		var choices: Array[TechniqueData] = data.start_move_choices()
		var rows: int = 0
		for entry: MoveEntry in data.start_moves:
			if entry != null:
				rows += 1
		_check(who, "gruppo d'inizio di 3-4 mosse, tutte con un file (%d)" % choices.size(), choices.size() >= 3 and choices.size() <= 4 and choices.size() == rows, "%d con file su %d righe" % [choices.size(), rows])
		var buttons: Array[ChoiceTile] = _move_buttons(k)
		_check(who, "un pulsante per ogni mossa del gruppo d'inizio", buttons.size() == choices.size(), "%d pulsanti" % buttons.size())
		var described: bool = buttons.size() == choices.size()
		var bad: String = ""
		for c: int in mini(buttons.size(), choices.size()):
			var text: String = _text_of(buttons[c])
			var move: TechniqueData = choices[c]
			# L'elemento lo dice il colore della casella; la descrizione c'è tutta,
			# coi numeri davanti.
			var complete: bool = text.contains(move.display_name) and buttons[c].accent.is_equal_approx(ElectricUi.vivid(move.element_in(data, 0).color))
			for piece: String in TechniqueInfo.describe(move, move.element_in(data, 0)).split(" · "):
				complete = complete and text.to_lower().contains(piece.to_lower())
			for measured: Array in buttons[c].measured_texts():
				complete = complete and float(measured[2]) <= float(measured[3]) + 0.5
			if not complete:
				described = false
				bad = text
		_check(who, "ogni mossa con nome, colore dell'elemento e descrizione intera, dentro la casella", described, bad)
		# Le firme: scritte col rombo, mai su un pulsante.
		var head: String = _head_text(k)
		var signatures_ok: bool = true
		for move: TechniqueData in data.signature_moves_at(0):
			if not head.contains("◆ %s" % move.display_name):
				signatures_ok = false
			for button: ChoiceTile in buttons:
				if _text_of(button).contains(move.display_name):
					signatures_ok = false
		if data.signature_moves_at(0).is_empty():
			# Una linea senza firme col file allo stadio 1 (dal passo M11 non ce ne sono più: era il lemure).
			_check(who, "nessuna firma con un file allo stadio 1: si scelgono solo le 2 mosse", not head.contains("◆") and head.contains("2 mosse"), head)
		else:
			_check(who, "firme dello stadio 1 col rombo e senza pulsante: %s" % _names(data.signature_moves_at(0)), signatures_ok, head)
		# Valori di partenza: le prime 2, accese.
		var first: Array[TechniqueData] = data.first_start_moves(2)
		_check(who, "già scelte le prime 2: %s" % _names(first), _select.moves_for(k) == first and _pressed(buttons) == PackedInt32Array([0, 1]), "%s, accese %s" % [_names(_select.moves_for(k)), _pressed(buttons)])
		_check(who, "è il mostro dei tasti Q E R F e i tasti sono scritti sulle mosse", _select.current_monster() == k and buttons[0].key_text == "Q", "")
		# Q E R F toccano solo il gruppo d'inizio: le firme restano.
		await _key(KEY_Q)
		var after_q: Array[TechniqueData] = _select.moves_for(k)
		await _key(KEY_Q)
		_check(who, "Q lascia e riprende la prima mossa, le firme restano scritte", after_q.size() == 1 and after_q[0] == choices[1] and _select.moves_for(k) == first and _head_text(k) == head, _names(after_q))
		await _key(KEYS_MONSTER[k])
		_check(who, "con il tasto %d esce dalla squadra" % (k + 1), not _select._selected().has(k) and _select.current_monster() != k, "")


# --- 2. La squadra della prova --------------------------------------------------

func _choose_team() -> void:
	var roster: RosterData = _select.roster
	var team: PackedInt32Array = PackedInt32Array()
	for file: String in TEAM_FILES:
		for k: int in roster.monsters.size():
			if roster.monsters[k].resource_path.get_file() == file:
				team.append(k)
	var ferret: int = team[0]
	var medusa: int = team[1]
	var turtle: int = team[2]
	var ferret_moves: Array[TechniqueData] = roster.monsters[ferret].start_move_choices()
	var medusa_moves: Array[TechniqueData] = roster.monsters[medusa].start_move_choices()
	var turtle_moves: Array[TechniqueData] = roster.monsters[turtle].start_move_choices()
	for k: int in team:
		await _key(KEYS_MONSTER[k])
	if _pose == 0:
		_check("squadra", "tre mostri scelti, il dei tasti delle mosse è l'ultimo", _select._selected() == team and _select.current_monster() == turtle, "%s, %d" % [_select._selected(), _select.current_monster()])
		# A e D: il mostro dei tasti delle mosse, in giro.
		await _key(KEY_D)
		var after_d: int = _select.current_monster()
		await _key(KEY_A)
		var after_a: int = _select.current_monster()
		await _key(KEY_A)
		_check("tasti", "D va al primo (in giro), A torna indietro", after_d == ferret and after_a == turtle and _select.current_monster() == medusa, "%d, %d, %d" % [after_d, after_a, _select.current_monster()])
		_check("tasti", "la linguetta del mostro dei tasti è accesa, le altre no", _tab(medusa).chosen and not _tab(ferret).chosen and _tab(medusa).title == roster.monsters[medusa].name_at(0), _tab(medusa).title)
	await _key(KEY_A)  # furetto
	# Furetto, da tastiera: lascia la prima (Q), prende la terza (R).
	var refused: int = _refused
	await _key(KEY_Q)
	if _pose == 0:
		_check("furetto", "con una mossa sola non si parte", not _select.can_start() and _select.status_text().contains(roster.monsters[ferret].name_at(0)), _select.status_text())
	await _key(KEY_R)
	if _pose == 0:
		_check("furetto", "Q lascia la prima e R prende la terza: %s" % _names([ferret_moves[1], ferret_moves[2]]), _select.moves_for(ferret) == [ferret_moves[1], ferret_moves[2]], _names(_select.moves_for(ferret)))
		await _key(KEY_Q)
		_check("furetto", "con 2 mosse la terza (Q) è rifiutata", _select.moves_for(ferret) == [ferret_moves[1], ferret_moves[2]] and _refused == refused + 1, "%s, rifiuti %d" % [_names(_select.moves_for(ferret)), _refused - refused])
	# Medusa, col mouse: clic sulla sua linguetta, poi lascia la prima e prende
	# l'ultima.
	var medusa_last: int = medusa_moves.size() - 1
	await _click(_tab(medusa))
	if _pose == 0:
		_check("medusa", "il clic sulla linguetta la fa diventare il mostro dei tasti", _select.current_monster() == medusa, "%d" % _select.current_monster())
	await _click(_move_buttons(medusa)[0])
	await _click(_move_buttons(medusa)[medusa_last])
	if _pose == 0:
		_check("medusa", "clic: lascia la prima, prende l'ultima: %s" % _names([medusa_moves[1], medusa_moves[medusa_last]]), _select.moves_for(medusa) == [medusa_moves[1], medusa_moves[medusa_last]], _names(_select.moves_for(medusa)))
		_check("medusa", "resta lei il mostro dei tasti", _select.current_monster() == medusa, "%d" % _select.current_monster())
		refused = _refused
		await _click(_move_buttons(medusa)[0])
		_check("medusa", "con 2 mosse il clic sulla terza è rifiutato", _select.moves_for(medusa) == [medusa_moves[1], medusa_moves[medusa_last]] and _refused == refused + 1 and not _move_buttons(medusa)[0].chosen, "%s" % _names(_select.moves_for(medusa)))
	# Tartaruga: clic sulle firme (non succede niente), poi le mosse 2 e 3.
	await _click(_tab(turtle))
	var before: Array[TechniqueData] = _select.moves_for(turtle)
	var changes: int = _changed
	await _click_at(_select.head_point())
	if _pose == 0:
		_check("tartaruga", "clic sulle firme: non cambia niente", _select.moves_for(turtle) == before and _changed == changes and _head_text(turtle).contains("◆"), _names(_select.moves_for(turtle)))
	await _click(_move_buttons(turtle)[0])
	await _click(_move_buttons(turtle)[1])
	await _click(_move_buttons(turtle)[2])
	await _click(_move_buttons(turtle)[3])
	if _pose == 0:
		_check("tartaruga", "clic: %s" % _names([turtle_moves[2], turtle_moves[3]]), _select.moves_for(turtle) == [turtle_moves[2], turtle_moves[3]], _names(_select.moves_for(turtle)))
	await _key(KEY_Z)
	if _pose == 1:
		print("Posa: schermata di scelta con le mosse cambiate.")
		return
	_check("squadra", "tutto pronto: il pulsante si può premere", _select.can_start(), _select.status_text())
	_expected_moves.clear()
	_expected_start.clear()
	for k: int in team:
		var data: MonsterData = roster.monsters[k]
		var names: PackedStringArray = _name_list(data.signature_moves_at(0))
		names.append_array(_name_list(_select.moves_for(k)))
		_expected_moves.append(names)
		_expected_start.append(_name_list(_select.moves_for(k)))
	await _key(KEY_ENTER)
	await _frames(3)
	_check("avvio", "Invio: la schermata si chiude e la run parte", not _select._open and not _select._screen.visible and _squad.monsters.size() == 3, "")
	await _check_in_game("avvio")
	# Il registro di playtest.
	var logged: PackedStringArray = _log._start_moves
	var log_ok: bool = logged.size() == 3
	for i: int in mini(logged.size(), 3):
		log_ok = log_ok and logged[i] == ", ".join(_expected_start[i])
	_check("registro", "il registro di playtest scrive le mosse d'inizio: %s" % "; ".join(logged), log_ok, "")
	var report: String = _log._build_report(false, 10.0)
	_check("registro", "nel riepilogo c'è la riga \"Mosse d'inizio\"", report.contains("Mosse d'inizio: %s (%s)" % [", ".join(_expected_start[0]), roster.monsters[ferret].name_at(0)]), report)
	if _pose == 2:
		await _open_focus_on(2)
		print("Posa: lista del Focus sulla tartaruga.")
		return
	_phase = 1
	_tap_yes(KEY_R)  # la scena si ricarica: dopo, questo nodo non c'è più


# R e C chiedono conferma nella pausa: giù sul sì e Invio. Subito dopo un Focus la pausa
# non si apre ancora: può aprirsi una carta.
func _tap_yes(code: Key) -> void:
	await _frames(120)
	for each: Key in [code, KEY_S, KEY_ENTER]:
		_tap(each)


# Un tasto premuto e lasciato senza aspettare: per R e C, che ricaricano la
# scena (dopo non si può più aspettare niente qui).
func _tap(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)


# --- 3. In partita ----------------------------------------------------------------

func _check_in_game(when: String) -> void:
	for i: int in 3:
		var data: MonsterData = _squad.monsters[i]
		var who: String = "%s (%s)" % [data.name_at(0), when]
		var expected: PackedStringArray = _expected_moves[i]
		var moves: PackedStringArray = _name_list(_squad.moves_of(i))
		_check(who, "nei posti: %s" % ", ".join(expected), moves == expected, ", ".join(moves))
		_check(who, "le firme sono segnate come firme", _squad.signatures_of(i) == data.signature_moves_at(0), _names(_squad.signatures_of(i)))
		_check(who, "mai più di 4 mosse", moves.size() <= _squad.config.move_slots, "%d" % moves.size())
		# HUD: una riga per mossa, col nome, nella casella del mostro.
		var hud_names: PackedStringArray = PackedStringArray()
		for k: int in _hud._techniques.size():
			if _hud._owner_slots[k] == i and _hud._cooldown_labels[k] != null:
				var row: Node = _hud._cooldown_labels[k].get_parent()
				hud_names.append((row.get_child(1) as Label).text)
		_check(who, "nell'HUD le stesse mosse", hud_names == expected, ", ".join(hud_names))
	var turtle: int = 2
	_check("tartaruga (%s)" % when, "con le 2 firme e le 2 mosse ha i 4 posti pieni", _squad.moves_of(turtle).size() == 4, "%d" % _squad.moves_of(turtle).size())
	# La lista del Focus vera: Spazio, poi i tasti 1-3.
	for i: int in 3:
		var shown: Dictionary = await _open_focus_on(i)
		var expected: PackedStringArray = _expected_moves[i]
		_check("%s (%s)" % [_squad.monsters[i].name_at(0), when], "lista del Focus (Spazio, tasto %d): %s" % [i + 1, ", ".join(expected)], shown["visible"] and shown["monster"] == i and shown["sectors"] == expected, "%s" % shown)
		await _key(KEY_SPACE)
		await _frames(2)


# Apre il Focus con Spazio e sceglie il mostro col suo tasto: quello che la lista mostra.
func _open_focus_on(monster: int) -> Dictionary:
	if _wheel.shown()["level"] == "hidden":
		await _key(KEY_SPACE)
		await _frames(2)
	await _key(KEYS_MONSTER[monster])
	await _frames(2)
	return _wheel.shown()


# --- 4. R e C -------------------------------------------------------------------

func _after_restart() -> void:
	_check("R", "la run ricomincia senza schermata", not _select._open and not _select._screen.visible, "")
	_check("R", "la squadra è la stessa", _squad.monsters.size() == 3 and _squad.monsters[0].resource_path.get_file() == TEAM_FILES[0] and _squad.monsters[2].resource_path.get_file() == TEAM_FILES[2], "")
	await _check_in_game("dopo R")
	_phase = 2
	_tap_yes(KEY_C)


func _after_change_squad() -> void:
	var roster: RosterData = _select.roster
	_check("C", "C riapre la schermata", _select._open and _select._screen.visible, "")
	var picked: PackedInt32Array = _select._selected()
	_check("C", "la squadra è ancora scelta", picked.size() == 3 and roster.monsters[picked[0]].resource_path.get_file() == TEAM_FILES[0], "%s" % picked)
	for i: int in mini(picked.size(), 3):
		var k: int = picked[i]
		var who: String = "%s (C)" % roster.monsters[k].name_at(0)
		var expected: PackedStringArray = _expected_start[i]
		var lit: PackedStringArray = PackedStringArray()
		var buttons: Array[ChoiceTile] = _move_buttons(k)
		var choices: Array[TechniqueData] = roster.monsters[k].start_move_choices()
		for c: int in _pressed(buttons):
			lit.append(choices[c].display_name)
		_check(who, "le mosse scelte sono ancora quelle: %s" % ", ".join(expected), _name_list(_select.moves_for(k)) == expected and lit == expected, ", ".join(lit))
	# Valori di partenza fino in partita: fuori il furetto, dentro un mostro
	# mai toccato, e subito Invio.
	var fresh: int = -1
	for k: int in roster.monsters.size():
		if roster.monsters[k].resource_path.get_file() == FRESH_FILE:
			fresh = k
	await _key(KEYS_MONSTER[picked[0]])
	await _key(KEYS_MONSTER[fresh])
	await _key(KEY_ENTER)
	await _frames(3)
	var data: MonsterData = roster.monsters[fresh]
	var slot: int = _squad.monsters.find(data)
	var expected_moves: PackedStringArray = _name_list(data.signature_moves_at(0))
	expected_moves.append_array(_name_list(data.first_start_moves(2)))
	_check("%s (Invio subito)" % data.name_at(0), "parte con le firme e le prime 2 mosse: %s" % ", ".join(expected_moves), slot != -1 and _name_list(_squad.moves_of(slot)) == expected_moves, _names(_squad.moves_of(slot)) if slot != -1 else "non in squadra")
	var others_ok: bool = _squad.monsters.size() == 3
	for i: int in _squad.monsters.size():
		var k: int = roster.monsters.find(_squad.monsters[i])
		var index: int = picked.find(k)
		if index != -1:
			var expected: PackedStringArray = _name_list(_squad.monsters[i].signature_moves_at(0))
			expected.append_array(_expected_start[index])
			others_ok = others_ok and _name_list(_squad.moves_of(i)) == expected
	_check("C", "gli altri due ripartono con le mosse scelte prima", others_ok, "")
	_finish()


# --- Aiuti ----------------------------------------------------------------------

# Le caselle delle mosse d'inizio del mostro k del roster: passive e mosse si
# vedono di un mostro alla volta, quindi prima lo si guarda (vuoto se non è
# in squadra).
func _move_buttons(k: int) -> Array[ChoiceTile]:
	var list: Array[ChoiceTile] = []
	if not _select._selected().has(k):
		return list
	if _select.current_monster() != k:
		_select.look_at(k)
	list.append_array(_select.move_tiles())
	return list


# La linguetta col nome del mostro k del roster (deve essere in squadra).
func _tab(k: int) -> ChoiceTile:
	return _select.tab_tiles()[_select._selected().find(k)]


# La riga che dice cosa scegliere per il mostro k, con le sue firme.
func _head_text(k: int) -> String:
	if not _select._selected().has(k):
		return ""
	if _select.current_monster() != k:
		_select.look_at(k)
	return _select.loadout_head()


# Tutto il testo scritto su una casella.
func _text_of(button: ChoiceTile) -> String:
	return button.shown_text()


func _pressed(buttons: Array[ChoiceTile]) -> PackedInt32Array:
	var lit: PackedInt32Array = PackedInt32Array()
	for c: int in buttons.size():
		if buttons[c].chosen:
			lit.append(c)
	return lit


func _name_list(moves: Array) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for move: TechniqueData in moves:
		names.append(move.display_name)
	return names


func _names(moves: Array) -> String:
	return ", ".join(_name_list(moves))


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


# Un clic vero al centro del controllo (mouse sopra, giù, su).
func _click(control: Control) -> void:
	await _click_at(control.get_global_rect().get_center())
	# La casella cliccata rifà la schermata un attimo dopo.
	await _frames(1)


func _click_at(at: Vector2) -> void:
	await _frames(1)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_viewport().push_input(motion, true)
	await _frames(1)
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)
		await _frames(2)


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _check(group: String, what: String, ok: bool, detail: String) -> void:
	_checks += 1
	if ok:
		print("[ok] %s: %s" % [group, what])
	else:
		var line: String = "%s: %s (%s)" % [group, what, detail]
		_failures.append(line)
		print("[NO] %s" % line)


func _finish() -> void:
	if _failures.is_empty():
		print("Mosse d'inizio: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Mosse d'inizio: %d controlli su %d non vanno:" % [_failures.size(), _checks])
		for line: String in _failures:
			print("  - %s" % line)
	# La prossima volta si riparte da capo (anche la schermata di scelta).
	_phase = 0
	SquadSelect._remembered = PackedInt32Array()
	SquadSelect._remembered_class = -1
	SquadSelect._remembered_passives = {}
	SquadSelect._remembered_moves = {}
	SquadSelect._ask_again = true
	if _quit_at_end:
		# Chiudendo a run partita, a volte Godot scrive "resources still in use
		# at exit" per la musica che suona: è il noto avviso dei suoni, innocuo.
		get_tree().quit(0 if _failures.is_empty() else 1)
