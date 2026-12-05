extends CanvasLayer
## Scena di prova del passo 24: la ruota del Focus a due livelli. Dal
## 2026-12-03 la ruota è una lista in stile Octopath (chiesto da Davide): il
## Focus si apre già sulle tecniche del primo mostro libero, le schede in alto
## cambiano mostro, Q E R F scelgono una tecnica, W/S e la rotella scorrono le
## righe e Invio sceglie quella evidenziata; il clic destro sulla lista toglie
## l'ultima dalla coda; R non fa ripartire la run. La prova controlla anche questo.
## Gioca da sola premendo i tasti e cliccando come farebbe il giocatore
## (Spazio, 1-3, A e D, clic sugli spicchi, clic destro) e controlla che:
## la ruota si apra sui mostri; 1, 2, 3, A e D e il clic scelgano il mostro
## giusto; si vedano le sue tecniche (2, 3 o 4); una tecnica scelta vada in
## mira e, confermata, in coda; il clic destro torni indietro di un livello e
## sui mostri tolga l'ultima dalla coda; un mostro con una tecnica in coda non
## ne accetti un'altra; con la barra vuota non si scelga niente; fuori dal
## Focus i tasti e i clic non lancino niente; a Focus aperto A e D non muovano
## il domatore. Dal 26-quater (unito il Focus alla Persona di main) anche che
## la ruota stia sul lato destro, che la camera vada sul mostro aperto
## (spotlight_changed) e che alla chiusura passino i cut-in (gioco fermo,
## niente lanciato) e che Spazio li salti; dal 2026-12-04 che prima di ogni
## colpo della raffica ci sia la carica a gioco fermo e che dopo l'ultimo il
## gioco riparta a velocità normale.
## Due gruppi, uno dopo l'altro (la scena si ricarica da sola): Scintillo,
## Gocciolo, Ciottolo (2 tecniche a testa); Scintillo, Voltino con 3 tecniche e
## Ciottolo con 4 (mostri di prova in data/monsters/test/). Il risultato si
## legge nel pannello Output: "Ruota a due livelli: tutto come previsto".
## Da riga di comando: -- --group=2 fa solo il secondo gruppo, -- --quit-at-end
## chiude alla fine, -- --pose=0 non prova niente e lascia la ruota aperta sui
## mostri (--pose=1, 2, 3: sulle tecniche di quel mostro), per guardarla.
## Alla fine la scena resta giocabile: Spazio apre il Focus.

# Il gruppo resta tra un ricaricamento della scena e l'altro.
static var _group: int = 0
static var _args_read: bool = false
static var _single: bool = false
static var _quit_at_end: bool = false
static var _pose: int = -1
static var _results: PackedStringArray = PackedStringArray()

## Al massimo quanto può durare una raffica di 3 colpi (secondi veri): cariche,
## ralenti e colpi ne fanno circa 4-5. Solo un limite della prova.
const BURST_LIMIT: float = 12.0

## I gruppi, tre mostri l'uno, uno dopo l'altro.
@export var squads: Array[MonsterData] = []
@export var squad: Squad
@export var tamer: Tamer
@export var time_system: TimeSystem
@export var wheel: TechniqueWheel
## Dove cliccare per confermare la mira (pixel dello schermo): fuori dalla
## ruota, che sta sul lato destro.
@export var aim_point: Vector2 = Vector2(520.0, 640.0)

var _monsters: Array[MonsterData] = []
var _techniques: Array[TechniqueData] = []
var _owner_slots: PackedInt32Array = PackedInt32Array()
var _queue: PackedInt32Array = PackedInt32Array()
var _launched: PackedInt32Array = PackedInt32Array()
var _chosen: PackedInt32Array = PackedInt32Array()
var _selected: int = -2  # l'ultimo monster_selected della ruota
var _spotlight: int = -2  # l'ultimo mostro mandato alla camera (spotlight_changed)
var _cut_in: bool = false
# Cariche della raffica (windup_changed): quante, e a ognuna la velocità del
# gioco e quanti colpi erano già partiti.
var _windup: bool = false
var _windups: int = 0
var _windup_speeds: PackedFloat32Array = PackedFloat32Array()
var _windup_launched: PackedInt32Array = PackedInt32Array()
var _cut_ins: int = 0
var _cancelled: int = 0
var _focus: float = 0.0
var _focus_active: bool = false
var _tamer_moves: int = 0
var _problems: PackedStringArray = PackedStringArray()
var _checks: int = 0
var _label: Label


func _ready() -> void:
	if not _args_read:
		_args_read = true
		for arg: String in OS.get_cmdline_user_args():
			if arg.begins_with("--group="):
				_group = maxi(arg.trim_prefix("--group=").to_int() - 1, 0)
				_single = true
			elif arg == "--quit-at-end":
				_quit_at_end = true
			elif arg.begins_with("--pose="):
				_pose = arg.trim_prefix("--pose=").to_int()
	var groups: int = maxi(int(squads.size() / 3.0), 1)
	_group = _group % groups
	for k: int in 3:
		_monsters.append(squads[_group * 3 + k])
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.offset_right = -16.0
	_label.offset_top = 16.0
	_label.add_theme_font_size_override(&"font_size", 20)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 6)
	add_child(_label)
	squad.techniques_ready.connect(_on_techniques_ready)
	squad.technique_queue_changed.connect(func(slots: PackedInt32Array) -> void: _queue = slots.duplicate())
	squad.technique_launched.connect(func(slot: int, _t: TechniqueData, _o: Vector2, _a: Vector2, _b: Vector2) -> void: _launched.append(slot))
	wheel.technique_chosen.connect(func(slot: int) -> void: _chosen.append(slot))
	wheel.monster_selected.connect(func(monster: int) -> void: _selected = monster)
	wheel.spotlight_changed.connect(func(monster: int, _reach: float) -> void: _spotlight = monster)
	time_system.cut_in_changed.connect(func(active: bool) -> void:
		_cut_in = active
		if active:
			_cut_ins += 1)
	time_system.windup_changed.connect(_on_windup_changed)
	wheel.choice_cancelled.connect(func() -> void: _cancelled += 1)
	time_system.focus_amount_changed.connect(func(amount: float, _maximum: float) -> void: _focus = amount)
	time_system.focus_changed.connect(func(active: bool) -> void: _focus_active = active)
	tamer.position_changed.connect(func(_p: Vector3) -> void: _tamer_moves += 1)
	_focus = time_system.focus
	squad.on_squad_chosen(_monsters)
	if _pose >= 0:
		_show_pose.call_deferred()
	else:
		_run.call_deferred()


func _on_windup_changed(active: bool) -> void:
	_windup = active
	if active:
		_windups += 1
		_windup_speeds.append(time_system.sim_speed)
		_windup_launched.append(_launched.size())


func _on_techniques_ready(techniques: Array[TechniqueData], _owners: Array[MonsterData], owner_slots: PackedInt32Array) -> void:
	_techniques = techniques
	_owner_slots = owner_slots


# --- La prova -----------------------------------------------------------------

func _run() -> void:
	var counts: PackedStringArray = PackedStringArray()
	for m: int in 3:
		counts.append("%s %d" % [_monsters[m].display_name, _slots_of(m).size()])
	print("Ruota a due livelli: gruppo %d di %d: %s tecniche." % [_group + 1, int(squads.size() / 3.0), ", ".join(counts)])
	await _wait(0.5)

	# 1. Fuori dal Focus i tasti non lanciano niente.
	await _no_launch_outside_focus("all'inizio")

	# Controllo della prova stessa: fuori dal Focus D tenuto premuto muove il
	# domatore (così il controllo "non lo muove" del punto 3 vale qualcosa).
	var moves_out: int = _tamer_moves
	await _hold(KEY_D, 0.3)
	_check("Fuori dal Focus D tenuto premuto muove il domatore (come sempre)", _tamer_moves > moves_out, "nessuno spostamento")

	# 2. Spazio: la lista si apre già sulle tecniche del primo mostro libero.
	await _key(KEY_SPACE)
	await _wait(0.4)  # il pannello raggiunge il suo posto accanto al mostro
	var shown: Dictionary = wheel.shown()
	_check_monster("Spazio apre il Focus e la lista sulle tecniche del primo mostro", 0)
	_check("La lista ha una scheda per mostro e la coda vuota", (shown.tabs as PackedStringArray).size() == 3 and (shown.queue as PackedStringArray).is_empty(), "schede %s, coda %s" % [shown.tabs, shown.queue])
	var view_width: float = get_viewport().get_visible_rect().size.x
	_check("La lista sta a destra del mostro inquadrato, non al centro", wheel.sector_center(0).x > view_width * 0.3, "righe a x %.0f" % wheel.sector_center(0).x)

	# 3. A Focus aperto D (tenuto premuto) passa al mostro dopo e non muove il domatore.
	var moves: int = _tamer_moves
	await _hold(KEY_D, 0.5)
	_check_monster("D passa al mostro dopo", 1)
	_check("A Focus aperto D tenuto premuto non muove il domatore", _tamer_moves == moves, "%d spostamenti" % (_tamer_moves - moves))
	moves = _tamer_moves
	await _hold(KEY_A, 0.5)
	_check_monster("A torna al mostro prima", 0)
	_check("A Focus aperto A tenuto premuto non muove il domatore", _tamer_moves == moves, "%d spostamenti" % (_tamer_moves - moves))

	# 4. Tasti 1, 2, 3: ogni mostro con le sue tecniche.
	for m: int in 3:
		await _key(KEY_1 + m)
		_check_monster("Tasto %d: %s" % [m + 1, _monsters[m].display_name], m)
	# 5. A e D passano al mostro accanto, girando.
	await _key(KEY_D)
	_check_monster("D dal terzo torna al primo", 0)
	await _key(KEY_D)
	_check_monster("D dal primo al secondo", 1)
	await _key(KEY_A)
	_check_monster("A dal secondo al primo", 0)
	await _key(KEY_A)
	_check_monster("A dal primo al terzo", 2)

	# 6. Clic destro con la coda vuota: la lista resta dov'è.
	await _right_click()
	_check_monster("Clic destro con la coda vuota non cambia niente", 2)

	# 7. Clic sulle schede dei mostri.
	for m: int in 3:
		await _click(wheel.tab_center(m))
		_check_monster("Clic sulla scheda di %s" % _monsters[m].display_name, m)

	# 7b. Tasti della lista: Q ed E scelgono la prima e la seconda tecnica; S e W
	# (e la rotella) spostano la riga evidenziata e Invio la sceglie; R non fa
	# ripartire la run.
	await _key(KEY_1)
	var first: PackedInt32Array = _slots_of(0)
	for j: int in mini(first.size(), 2):
		var before_key: int = _chosen.size()
		await _key([KEY_Q, KEY_E][j])
		shown = wheel.shown()
		_check("%s: il tasto %s sceglie %s e va in mira" % [_monsters[0].display_name, ["Q", "E"][j], _techniques[first[j]].display_name], _chosen.size() == before_key + 1 and _chosen[-1] == first[j] and shown.level == "aiming", "scelte %s, menu %s" % [_chosen, shown.level])
		await _right_click()
	var row: int = wheel.shown().cursor
	await _key(KEY_S)
	_check("S sposta la riga evidenziata in giù", wheel.shown().cursor == (row + 1) % first.size(), "riga %d dopo %d" % [wheel.shown().cursor, row])
	await _key(KEY_W)
	_check("W la riporta su", wheel.shown().cursor == row, "riga %d invece di %d" % [wheel.shown().cursor, row])
	await _wheel_scroll(MOUSE_BUTTON_WHEEL_DOWN)
	_check("La rotella in giù sposta la riga evidenziata", wheel.shown().cursor == (row + 1) % first.size(), "riga %d dopo %d" % [wheel.shown().cursor, row])
	var before_enter: int = _chosen.size()
	await _key(KEY_ENTER)
	_check("Invio sceglie la riga evidenziata", _chosen.size() == before_enter + 1 and _chosen[-1] == first[(row + 1) % first.size()] and wheel.shown().level == "aiming", "scelte %s" % _chosen)
	await _right_click()
	if first.size() < 3:
		var before_r: int = _chosen.size()
		await _key(KEY_R)
		await _wait(0.3)
		_check("R senza terza tecnica: niente scelto e la run non riparte", _chosen.size() == before_r and _focus_active and wheel.shown().level == "techniques" and is_inside_tree(), "scelte %s, Focus %s" % [_chosen, _focus_active])

	# 8. Clic su ogni tecnica: va in mira; clic destro torna alle tecniche.
	for m: int in 3:
		await _key(KEY_1 + m)
		var slots: PackedInt32Array = _slots_of(m)
		for j: int in slots.size():
			var before: int = _chosen.size()
			await _click(wheel.sector_center(j))
			shown = wheel.shown()
			var ok: bool = _chosen.size() == before + 1 and _chosen[-1] == slots[j] and shown.level == "aiming" and not shown.visible
			_check("%s: clic sullo spicchio %d sceglie %s e va in mira" % [_monsters[m].display_name, j + 1, _techniques[slots[j]].display_name], ok, "scelte %s, ruota %s" % [_chosen, shown.level])
			var cancelled: int = _cancelled
			await _right_click()
			shown = wheel.shown()
			_check("%s: clic destro dalla mira torna alle sue tecniche" % _monsters[m].display_name, shown.level == "techniques" and shown.monster == m and _cancelled == cancelled + 1, "ruota %s, mostro %d" % [shown.level, shown.monster])

	# 9. Conferma: in coda, costa Focus, la ruota torna ai mostri.
	var last: int = 2
	var last_slots: PackedInt32Array = _slots_of(last)
	var focus_before: float = _focus
	await _key(KEY_1 + last)
	await _queue_technique(last, last_slots.size() - 1)
	shown = wheel.shown()
	_check("Confermata: %s in coda" % _techniques[last_slots[-1]].display_name, _queue == PackedInt32Array([last_slots[-1]]), "coda %s" % _queue)
	_check("Confermata: costa %d Focus" % int(time_system.config.focus_cost_per_technique), absf(focus_before - _focus - time_system.config.focus_cost_per_technique) < 1.0, "Focus da %.1f a %.1f" % [focus_before, _focus])
	_check("Confermata: la lista passa al prossimo mostro libero, %s in coda" % _monsters[last].display_name, shown.level == "techniques" and shown.monster == 0 and (shown.tabs[last] as String).contains("in coda") and (shown.queue as PackedStringArray).size() == 1, "menu %s, mostro %d, schede %s, coda %s" % [shown.level, shown.monster, shown.tabs, shown.queue])

	# 10. Sequenze (Davide, 2026-12-05): lo stesso mostro può mettere in coda
	# un'altra tecnica, diversa, che costa di più; la stessa no.
	await _key(KEY_1 + last)
	shown = wheel.shown()
	var queued_row: int = last_slots.size() - 1
	_check("%s con una tecnica in coda: quella non si può scegliere di nuovo" % _monsters[last].display_name, shown.level == "techniques" and not shown.available[queued_row], "%s" % shown.status)
	var chosen_before: int = _chosen.size()
	await _click(wheel.sector_center(queued_row))
	_check("%s: il clic sulla tecnica già in coda non sceglie niente" % _monsters[last].display_name, _chosen.size() == chosen_before and wheel.shown().level == "techniques", "scelte %s" % _chosen)
	if last_slots.size() > 1:
		var repeat_cost: float = time_system.config.focus_cost_per_technique + time_system.config.focus_cost_repeat
		_check("%s: le altre sue tecniche si possono scegliere e costano %d" % [_monsters[last].display_name, int(repeat_cost)], shown.available[0] and (shown.status[0] as String).contains("%d" % int(repeat_cost)), "%s" % shown.status)
		focus_before = _focus
		await _queue_technique(last, 0)
		_check("Seconda tecnica dello stesso mostro in coda", _queue == PackedInt32Array([last_slots[-1], last_slots[0]]), "coda %s" % _queue)
		_check("La seconda tecnica dello stesso mostro costa %d Focus" % int(repeat_cost), absf(focus_before - _focus - repeat_cost) < 1.0, "Focus da %.1f a %.1f" % [focus_before, _focus])
		focus_before = _focus
		await _right_click()
		_check("Tolta la seconda: tornano %d Focus" % int(repeat_cost), _queue == PackedInt32Array([last_slots[-1]]) and absf(_focus - focus_before - repeat_cost) < 1.0, "coda %s, Focus da %.1f a %.1f" % [_queue, focus_before, _focus])

	# 11. Clic destro sulla lista: toglie l'ultima dalla coda e restituisce il Focus.
	focus_before = _focus
	await _right_click()
	_check("Clic destro sulla lista toglie l'ultima dalla coda", _queue.is_empty() and wheel.shown().level == "techniques" and (wheel.shown().queue as PackedStringArray).is_empty(), "coda %s" % _queue)
	_check("Tolta dalla coda: il Focus torna", absf(_focus - focus_before - time_system.config.focus_cost_per_technique) < 1.0, "Focus da %.1f a %.1f" % [focus_before, _focus])

	# 12. Una raffica: una tecnica per mostro (la seconda dal mostro accanto con D),
	# poi Spazio e partono nell'ordine della coda.
	var expected: PackedInt32Array = PackedInt32Array()
	await _key(KEY_1)
	await _queue_technique(0, 0)
	expected.append(_slots_of(0)[0])
	_check_monster("Dopo una conferma la lista passa da sola al mostro dopo", 1)
	await _queue_technique(1, _slots_of(1).size() - 1)
	expected.append(_slots_of(1)[-1])
	await _key(KEY_3)
	await _queue_technique(2, _slots_of(2).size() - 1)
	expected.append(_slots_of(2)[-1])
	shown = wheel.shown()
	_check("Coda di 3, una per mostro: piena, niente si può più scegliere", _queue == expected and not shown.available.has(true), "coda %s, mostri %s" % [_queue, shown.status])
	_launched.clear()
	var cut_ins: int = _cut_ins
	await _key(KEY_SPACE)
	await _wait(0.2)
	_check("Spazio chiude il Focus: partono i cut-in, gioco fermo, niente lanciato", not _focus_active and _cut_in and _cut_ins == cut_ins + 1 and time_system.sim_speed == 0.0 and _launched.is_empty(), "cut-in %s, velocità %.2f, partite %s" % [_cut_in, time_system.sim_speed, _launched])
	var windups: int = _windups
	await _key(KEY_SPACE)
	# Dal 2026-12-04 (regia della raffica) prima di ogni colpo c'è una carica:
	# gioco fermo, camera sul mostro; poi il colpo, col ralenti.
	_check("Spazio salta i cut-in: parte la carica del primo colpo, gioco fermo, niente lanciato", not _cut_in and not _focus_active and _windups == windups + 1 and _windup_speeds[_windups - 1] == 0.0 and _windup_launched[_windups - 1] == 0, "cut-in %s, cariche %d, Focus %s" % [_cut_in, _windups - windups, _focus_active])
	await _until(func() -> bool: return _launched.size() >= expected.size(), BURST_LIMIT)
	_check("Dopo i cut-in le 3 tecniche partono in ordine", _launched == expected and _queue.is_empty(), "partite %s invece di %s" % [_launched, expected])
	var each: bool = _windups == windups + expected.size()
	for k: int in expected.size():
		each = each and _windup_launched[windups + k] == k
	_check("Una carica prima di ogni colpo, a gioco fermo", each and _windup_speeds.slice(windups).count(0.0) == expected.size(), "cariche %d, colpi già partiti a ogni carica %s" % [_windups - windups, _windup_launched.slice(windups)])
	# Finito il ralenti dell'ultimo colpo il gioco riparte a velocità normale.
	await _until(func() -> bool: return is_equal_approx(time_system.sim_speed, time_system.config.normal_speed), BURST_LIMIT)
	_check("Dopo la raffica il gioco riparte a velocità normale", is_equal_approx(time_system.sim_speed, time_system.config.normal_speed) and not _windup and not _focus_active, "velocità %.2f" % time_system.sim_speed)
	# Finita la raffica, la camera torna classica e il Focus si riapre dopo un attimo.
	await _wait(time_system.config.focus_reopen_delay + 0.2)

	# 13. Di nuovo fuori dal Focus: tasti e clic non lanciano niente.
	await _no_launch_outside_focus("dopo la raffica")

	# 14. Con la barra del Focus vuota non si sceglie nessuna tecnica.
	time_system.on_focus_granted(-time_system.config.focus_max)
	await _key(KEY_SPACE)
	shown = wheel.shown()
	_check("Barra vuota: nessuna tecnica si può scegliere", shown.level == "techniques" and not shown.available.has(true), "%s" % shown.status)
	await _key(KEY_3)
	var ready_sector: int = -1
	for j: int in _slots_of(2).size():
		if (wheel.shown().status[j] as String).begins_with("serve"):
			ready_sector = j
			break
	chosen_before = _chosen.size()
	if ready_sector != -1:
		await _click(wheel.sector_center(ready_sector))
	_check("Barra vuota: la tecnica pronta dice \"serve %d Focus\" e il clic non la sceglie" % int(time_system.config.focus_cost_per_technique), ready_sector != -1 and _chosen.size() == chosen_before, "stato %s" % wheel.shown().status)
	await _key(KEY_SPACE)
	time_system.on_focus_granted(time_system.config.focus_max)
	_finish()


# Coi tasti 1-6, A, D e i clic a Focus chiuso non parte niente e la ruota
# resta nascosta.
func _no_launch_outside_focus(when: String) -> void:
	var launched: int = _launched.size()
	var chosen: int = _chosen.size()
	for key: Key in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_A, KEY_D]:
		await _key(key)
	await _click(aim_point)
	await _right_click()
	await _wait(1.0)
	var shown: Dictionary = wheel.shown()
	_check("Fuori dal Focus (%s) tasti 1-6, A, D e clic non lanciano niente" % when, _launched.size() == launched and _chosen.size() == chosen and _queue.is_empty() and shown.level == "hidden" and not _focus_active, "partite %d, scelte %d, ruota %s" % [_launched.size() - launched, _chosen.size() - chosen, shown.level])


# Sceglie la tecnica j del mostro aperto (che deve essere monster) e la conferma col clic.
func _queue_technique(monster: int, j: int) -> void:
	await _click(wheel.sector_center(j))
	await _wait(0.1)  # la mira prepara l'area al frame dopo
	await _click(aim_point)
	if wheel.shown().level != "techniques" or _queue.find(_slots_of(monster)[j]) == -1:
		_problems.append("%s: la tecnica %d non è entrata in coda." % [_monsters[monster].display_name, j + 1])


func _check_monster(what: String, monster: int) -> void:
	var shown: Dictionary = wheel.shown()
	var expected: PackedStringArray = PackedStringArray()
	for slot: int in _slots_of(monster):
		expected.append(_techniques[slot].display_name)
	var ok: bool = shown.level == "techniques" and shown.monster == monster and _selected == monster and shown.sectors == expected and shown.visible and _spotlight == monster
	_check("%s -> %s, %d tecniche: %s" % [what, _monsters[monster].display_name, expected.size(), ", ".join(expected)], ok, "ruota %s, mostro %d, camera su %d, spicchi %s" % [shown.level, shown.monster, _spotlight, shown.sectors])


func _check(what: String, ok: bool, detail: String) -> void:
	_checks += 1
	print("  %s %s%s" % ["ok" if ok else "NO", what, "" if ok else "  (%s)" % detail])
	if not ok:
		_problems.append("%s (%s)" % [what, detail])


func _finish() -> void:
	var verdict: String
	if _problems.is_empty():
		verdict = "Ruota a due livelli: tutto come previsto (gruppo %d, %d controlli)." % [_group + 1, _checks]
		print(verdict)
	else:
		verdict = "Ruota a due livelli: %d problemi nel gruppo %d." % [_problems.size(), _group + 1]
		for problem: String in _problems:
			push_error(problem)
		print(verdict)
	_results.append(verdict)
	_label.text = verdict + "\nSpazio: Focus   1-3, A / D: mostro   Q E R F, W / S + Invio, clic: tecnica   clic destro: indietro / togli"
	var groups: int = int(squads.size() / 3.0)
	if not _single and _group + 1 < groups:
		_group += 1
		get_tree().reload_current_scene()
		return
	if not _single:
		print("Ruota a due livelli, riassunto:")
		for line: String in _results:
			print("  " + line)
	if _quit_at_end:
		get_tree().quit()


# Per guardarla: la ruota aperta sui mostri (pose 0) o sulle tecniche di un mostro.
func _show_pose() -> void:
	await _wait(1.5)
	await _key(KEY_SPACE)
	if _pose > 0:
		await _key(KEY_1 + _pose - 1)
	# Il cursore sul secondo spicchio, per vederlo illuminato.
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = wheel.sector_center(1)
	motion.global_position = motion.position
	get_viewport().push_input(motion, true)
	_label.text = "Posa %d: ruota aperta" % _pose


# --- Input simulato -------------------------------------------------------------

func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


# Tiene premuto un tasto per un po' (secondi reali).
func _hold(code: Key, seconds: float) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await _wait(seconds)
	var release: InputEventKey = InputEventKey.new()
	release.physical_keycode = code
	release.keycode = code
	release.pressed = false
	Input.parse_input_event(release)
	await _frames(2)


func _click(at: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_viewport().push_input(motion, true)
	await _frames(1)
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = button
		event.pressed = pressed
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)
		await _frames(2)


func _wheel_scroll(button: MouseButton) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	event.position = wheel.sector_center(0)
	event.global_position = event.position
	get_viewport().push_input(event, true)
	await _frames(2)


func _right_click() -> void:
	await _click(aim_point, MOUSE_BUTTON_RIGHT)


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


# Aspetta (secondi veri) finché done è vero, al massimo limit.
func _until(done: Callable, limit: float) -> void:
	var end: float = Time.get_ticks_msec() / 1000.0 + limit
	while not done.call() and Time.get_ticks_msec() / 1000.0 < end:
		await get_tree().process_frame


# --- Squadra ----------------------------------------------------------------------

func _slots_of(monster: int) -> PackedInt32Array:
	var slots: PackedInt32Array = PackedInt32Array()
	for slot: int in _owner_slots.size():
		if _owner_slots[slot] == monster:
			slots.append(slot)
	return slots


func _names() -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for data: MonsterData in _monsters:
		names.append(data.name_at(0))
	return names

