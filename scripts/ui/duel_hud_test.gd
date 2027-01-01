extends Node3D
## Prova della schermata del duello (docs/PIANO_REGIA_DUELLO.md, passo G3).
## Controlla che ogni informazione dell'elenco in
## docs/superpowers/plans/2026-12-22-regia-duello-g3.md si legga davvero: i
## pezzi della schermata annotano ogni scritta che disegnano e dove. Poi che
## niente esca dallo schermo o copra gli occhi del boss, con 1, 2, 3 e 4 mostri.
##   tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/test_duel_hud.tscn -- --quit-at-end
## --only=bars|roster|fan|moves|targets|orders|bouts|kin|troupe|shore|duet|relics|moments|alone: solo quel gruppo.
## --only=troupe, shore e duet si dividono con --part=1/3 … 3/3 (shore e duet meglio in 4).
## Ordini del domatore: --moment=owide2-4 (lui scelto nella generale), order2-4 (i
## suoi ordini), olast3 (mostri finiti), oboost3 (ordine attivo), orescue3, ogive3 (mentre lo dà).
## Cimeli della mappa delle zone: --moment=relic2-4 (la carta di una mossa e l'avviso).
## Le dieci statistiche: --moment=stats2-4 (la carta di una mossa), statsbase2-4 (l'attacco base).
## Con --moment=wide2|wide3|wide4|pick2|pick3|pick4|six|who|full|boss|close
## --shot=<file> (e --who=N, chi agisce) fotografa quel momento: wide = la vista
## generale coi nomi, pick = addosso a chi agisce (serve lo schermo: xvfb-run).

const DUEL_SCENE: PackedScene = preload("res://scenes/boss_duel.tscn")
const SQUAD: DuelSetup = preload("res://data/duel/prova_squadra.tres")
const FOURTH: MonsterData = preload("res://data/monsters/lemure.tres")
const SCREEN: Rect2 = Rect2(0.0, 0.0, 1920.0, 1080.0)
const STEP: float = 0.02
## Fotogrammi dopo cui i pezzi hanno finito di aprirsi.
const SETTLE: int = 45
const SMALLEST: float = 15.0
const STATES: PackedStringArray = ["bruciatura ×3", "corazza rotta", "rallentato (2)", "avvelenato ×2", "accecato"]
const WAITING: PackedStringArray = ["Fuoco di Sant'Elmo ×2 (3)", "Forked Lightning: scoppia al prossimo turno", "Fan the Flames: armata ×2", "all'amo", "scoperto ×2"]

var _scene: Node3D
var _duel: DuelSystem
var _stage: DuelStage
var _hud: DuelHud
var _offer: Array = []
var _marks: Array = []
var _taking: bool = false
var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	# Qui si prova la difesa di prima (parate e schivate); gli interventi li prova test_duel_interventions.
	(load("res://data/config/duel.tres") as DuelConfig).interventions = false
	(load("res://data/config/duel.tres") as DuelConfig).orders = false
	# Niente entrata del boss: la guarda test_duel_moments.
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	var moment: String = "pick3"
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--moment="):
			moment = arg.trim_prefix("--moment=")
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
		if arg.begins_with("--shot="):
			await _take_shots(moment, arg.trim_prefix("--shot="))
			get_tree().quit()
			return
	var groups: Dictionary[String, Callable] = {"bars": _check_bars, "roster": _check_roster, "fan": _check_fan, "moves": _check_all_moves, "targets": _check_targets, "orders": _check_orders, "swaps": _check_swaps, "passives": _check_passives, "fruits": _check_fruits, "mixed": _check_mixed, "interlocks": _check_interlocks, "riddles": _check_riddles, "bouts": _check_bouts, "kin": _check_kin, "troupe": _check_troupe, "shore": _check_shore, "duet": _check_duet, "reactions": _check_reactions, "relics": _check_relics, "rules": _check_rules, "preparations": _check_preparations, "classes": _check_classes, "stats": _check_stats, "moments": _check_moments, "real": _check_real, "alone": _check_alone}
	for title: String in groups:
		if only.is_empty() or title in only.split(","):
			await groups[title].call()
	print("Schermata del duello: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


func _squad(count: int) -> DuelSetup:
	var setup: DuelSetup = SQUAD.duplicate(true) as DuelSetup
	var fighters: Array[DuelFighter] = []
	for i: int in count:
		var fighter: DuelFighter = SQUAD.fighters[i % SQUAD.fighters.size()].duplicate() as DuelFighter
		if i >= SQUAD.fighters.size():
			fighter.monster = FOURTH
		fighter.stage = 3
		fighters.append(fighter)
	# Per fotografare i bordi degli altri elementi: --with=medusa,lumaca,...
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--with="):
			var files: PackedStringArray = arg.trim_prefix("--with=").split(",")
			for i: int in mini(count, files.size()):
				fighters[i].monster = load("res://data/monsters/%s.tres" % files[i]) as MonsterData
	setup.fighters = fighters
	return setup


func _open(setup: DuelSetup) -> void:
	if _scene != null:
		_scene.queue_free()
		await get_tree().process_frame
	_scene = DUEL_SCENE.instantiate() as Node3D
	add_child(_scene)
	_duel = _scene.get_node(^"DuelSystem") as DuelSystem
	if DuelGate.practice_boss != null:
		_duel.boss = DuelGate.practice_boss
	_stage = _scene.get_node(^"DuelStage") as DuelStage
	_hud = _scene.get_node(^"Ui/DuelHud") as DuelHud
	_duel.set_process(false)
	_duel.waits_for_scene = false
	_duel.choice_marks_offered.connect(func(roles: PackedInt32Array, closes: PackedByteArray) -> void: _marks = [roles, closes])
	_duel.choices_offered.connect(func(f: int, n: PackedStringArray, e: Array[TypeData], c: PackedFloat32Array, d: PackedInt32Array, m: PackedInt32Array, a: PackedByteArray, r: PackedStringArray, no: PackedStringArray) -> void: _offer = [f, n, e, c, d, m, a, r, no])
	_duel.start(setup)
	await _settle()


func _settle(frames: int = SETTLE) -> void:
	# Una foto si fa a pochi fotogrammi al secondo (--fixed-fps 15): ne bastano meno.
	for k: int in (ceili(frames / 4.0) if _taking else frames):
		await get_tree().process_frame


# --- Barre, targa, squadra (passo 1) ---

func _check_bars() -> void:
	for count: int in [1, 2, 3, 4]:
		var setup: DuelSetup = _squad(count)
		await _open(setup)
		var who: String = "%d mostri" % count
		var boss: BossData = _duel.boss
		_reads("%s: nome del boss" % who, boss.title())
		_reads("%s: vita del boss" % who, "%d / %d" % [roundi(boss.max_hp), roundi(boss.max_hp)])
		_reads("%s: Squilibrio" % who, "Squilibrio")
		for type: TypeData in boss.types:
			_reads("%s: elemento del boss" % who, type.display_name)
		_reads("%s: giro" % who, "Giro 1")
		_reads("%s: domatore" % who, "Domatore")
		_reads("%s: vita del domatore" % who, "100 / 100")
		_reads("%s: Focus" % who, "Focus")
		_reads("%s: All-Out" % who, "60 / 100")
		for key: String in ["A / D", "INVIO", "Q", "ESC", "esci"]:
			_reads("%s, vista generale: tasto %s" % [who, key], key, "meters")
		await _go_near()
		for key: String in ["A / D", "W / S", "INVIO", "1-", "Q", "ESC", "vedi tutti"]:
			_reads("%s, da vicino: tasto %s" % [who, key], key, "meters")
		for i: int in count:
			var fighter: DuelFighter = setup.fighters[i]
			_reads("%s: nome del mostro %d" % [who, i + 1], fighter.monster.name_at(2), "squad")
			_hud.on_fighter_life_changed(i, 41.0 + i, 90.0)
			_hud.on_fighter_line_changed(i, "tacca%d" % i, 2, 5)
		await _settle(3)
		for i: int in count:
			_reads("%s: vita del mostro %d" % [who, i + 1], "%d / 90" % (41 + i), "squad")
			_reads("%s: contatore del mostro %d" % [who, i + 1], "tacca%d" % i, "squad")
		var cells: Array[Rect2] = _hud.cell_rects()
		_check("%s: una casella per mostro e una per il domatore" % who, cells.size() == count + 1, str(cells.size()))
		for i: int in cells.size():
			_check("%s: la casella %d è nello schermo" % [who, i + 1], SCREEN.encloses(cells[i]), str(cells[i]))
			for k: int in range(i + 1, cells.size()):
				_check("%s: le caselle %d e %d non si toccano" % [who, i + 1, k + 1], not cells[i].intersects(cells[k]))
		_check("%s: la squadra non tocca Focus e All-Out" % who, not _hud.part_rects()["squad"].intersects(_hud.part_rects()["meters"]), str(_hud.part_rects()))
		_all_inside(who)
	# Tutto quello che può succedere a squadra, domatore e boss.
	_fill_squad()
	await _settle(3)
	_reads("scudo di un mostro", "scudo", "squad")
	_reads("sottoterra", "sotto", "squad")
	_reads("KO", "KO", "squad")
	_reads("ha già agito", "ha agito", "squad")
	_reads("scudo del domatore", "annulla un colpo", "squad")
	_reads("barriera", "barriera 37", "squad")
	_reads("squadra potenziata", "squadra potenziata", "squad")
	_reads("Focus coi numeri", "63 / 120")
	_reads("All-Out pieno", "LANCIA")
	_check("Squilibrio: due tacche piene su sette", _hud.state.stagger == 2 and _hud.state.stagger_max == 7)
	_all_inside("tutto acceso")
	# Boss a terra; segno, stati e cose in attesa: ci sono tutti, sopra il ventaglio.
	var states: PackedStringArray = STATES
	var waiting: PackedStringArray = WAITING
	_fill_boss()
	await _settle(3)
	_reads("boss a terra", "A TERRA", "boss")
	_reads("segno", "segno: %s" % _longest_type().display_name, "chips")
	_hud.on_mark_depth_changed(2)
	await _settle(2)
	_reads("segno per due reazioni", "segno: %s ×2" % _longest_type().display_name, "chips")
	for what: String in states + waiting + PackedStringArray(["vulnerabile", "brucia (2)", "frastornato", "resta (3)", "in campo"]):
		_reads("boss: %s" % what, what, "chips")
	_all_inside("boss pieno di stati")
	var column: Rect2 = Rect2(_hud.config.chips_corner - Vector2(_hud.config.chips_width, 0.0), Vector2(_hud.config.chips_width, SCREEN.size.y))
	for line: Dictionary in _hud.shown_texts("chips"):
		_check("il foglietto \"%s\" sta nella sua colonna" % line["text"], column.encloses(line["rect"]), str(line["rect"]))
	_apart("squad")
	var chips: Rect2 = _hud.part_rects()["chips"]
	_check("i foglietti del boss restano sopra il ventaglio", chips.end.y <= _hud.config.fan_room.position.y, str(chips))
	_check("i foglietti del boss non coprono i suoi occhi", not _covers_eyes(chips), "%s, testa %s" % [chips, _head()])
	_check("la targa del boss non copre i suoi occhi", not _covers_eyes(_hud.part_rects()["boss"]))
	# Il turno del boss.
	_hud.on_turn_changed(DuelSystem.Side.BOSS, 4)
	await _settle(3)
	_reads("il boss a terra salta il turno", "salta il turno")
	_check("il boss salta il turno: nessuno è segnato come bersaglio", not _seen("bersaglio", "squad"))
	_hud.on_boss_downed(false)
	_hud.on_boss_target_changed(0)
	_hud.on_boss_attack_started(_duel.boss.attacks[0], 0)
	await _settle(3)
	_reads("nome dell'attacco", _duel.boss.attacks[0].display_name)
	_reads("bersaglio", "bersaglio", "squad")
	for key: String in ["SPAZIO", "parata", "ricarica il Focus", "D / SHIFT", "schivata", "ESC"]:
		_reads("turno del boss: %s" % key, key)
	_all_inside("turno del boss")


# Dalla vista generale si va addosso a chi è scelto, col tasto vero.
func _go_near() -> void:
	if _hud.state.picks_who():
		_press(&"focus_accept")
	await _settle()


# --- La vista generale: chi agisce (docs/PIANO_ORDINI_DOMATORE.md, passo O1) ---

func _check_roster() -> void:
	for count: int in [1, 2, 3, 4]:
		var setup: DuelSetup = _squad(count)
		await _open(setup)
		var who: String = "generale, %d mostri" % count
		_check("%s: niente ventaglio né nome da vicino" % who, _hud.shown_texts("fan").is_empty() and _hud.shown_texts("name").is_empty())
		for i: int in count:
			_hud.on_fighter_line_changed(i, "tacche", 3, 5)
			while _hud.state.fighter != i:
				_press(&"move_right")
			await _settle()
			var label: String = "%s, sul %d" % [who, i + 1]
			for k: int in count:
				_reads("%s: nome %d" % [label, k + 1], setup.fighters[k].monster.name_at(2), "roster")
				_reads("%s: numero %d" % [label, k + 1], str(k + 1), "roster")
			_reads("%s: le sue tacche" % label, "tacche", "roster")
			_reads("%s: il tasto per scegliere" % label, "INVIO", "roster")
			for promise: Array in _hud.state.promises():
				_reads("%s: cosa promette" % label, promise[0], "roster")
			_all_inside(label)
			_apart("roster", label)
			var rects: Dictionary[String, Rect2] = _hud.part_rects()
			_check("%s: i nomi sono nello schermo" % label, SCREEN.encloses(rects["roster"]), str(rects["roster"]))
			for part: String in ["squad", "meters", "chips", "boss"]:
				_check("%s: i nomi non toccano \"%s\"" % [label, part], not rects["roster"].intersects(rects[part]), "%s, %s" % [rects["roster"], rects[part]])
			_check("%s: i nomi non coprono gli occhi del boss" % label, not _covers_eyes(rects["roster"]), "%s, testa %s" % [rects["roster"], _head()])
			# Nessuno della squadra finisce sotto ai nomi, né fuori dallo schermo.
			for k: int in range(-1, count):
				var at: Vector2 = (_stage.get("_camera") as Camera3D).unproject_position(_stage.figure_of(k).middle())
				_check("%s: %s si vede" % [label, "il domatore" if k < 0 else "il mostro %d" % (k + 1)], _stage.is_seen(k) and SCREEN.has_point(at) and not rects["roster"].has_point(at), str(at))
	# Le mosse promettono cose diverse: le più belle si leggono già da qui.
	_give_six()
	await _settle(3)
	for promise: String in ["può CHIUDERE!", "reazione", "DEBOLE!"]:
		_reads("generale: %s" % promise, promise, "roster")
	_all_inside("generale, con le promesse")
	# Chi non può agire è grigio, e si dice perché.
	_duel.on_action_chosen(0)
	_wait_offer()
	_hud.on_fighter_knocked_out(2)
	_hud.on_who_can_act_changed(PackedByteArray([1, 1, 0, 0]), 0)
	await _settle()
	_check("dopo un'azione si torna alla vista generale", _hud.state.picks_who())
	_reads("generale: chi ha agito", "ha agito", "roster")
	_reads("generale: chi è a terra", "a terra", "roster")
	# I tasti: Invio entra, Esc torna; il numero entra proprio su quel mostro.
	await _open(_squad(4))
	var left: Array[int] = []
	_hud.exit_requested.connect(func() -> void: left.append(1))
	_press(&"focus_accept")
	_check("Invio: si va addosso", _hud.state.picks_what() and left.is_empty())
	_press(&"move_right")
	_check("A / D da vicino: si passa a un altro, restando vicini", _hud.state.picks_what() and _hud.state.fighter == 1, str(_hud.state.fighter))
	_press(&"ui_cancel")
	_check("Esc da vicino: si torna a vedere tutti, senza uscire", _hud.state.picks_who() and left.is_empty())
	_press(&"pick_4")
	_check("il numero 4: addosso al quarto", _hud.state.picks_what() and _hud.state.fighter == 3, str(_hud.state.fighter))
	_press(&"ui_cancel")
	_press(&"move_down")
	_check("S nella vista generale: il prossimo", _hud.state.picks_who() and _hud.state.fighter == 0, str(_hud.state.fighter))
	_press(&"focus_accept")
	var targets: Array[int] = []
	_hud.target_chosen.connect(func(target: int) -> void: targets.append(target))
	_hud.on_support_targets_offered(0, 1, PackedStringArray(["Domatore", "Ciclomeda", "Indietro"]), PackedByteArray([1, 1, 1]))
	_press(&"ui_cancel")
	_check("Esc su \"su chi?\": indietro", targets == [2] and left.is_empty(), str(targets))
	_hud.on_choices_offered.callv(_offer)
	_press(&"ui_cancel")
	_press(&"ui_cancel")
	_check("Esc dalla vista generale: si esce", left == [1], str(left))


# --- Il ventaglio e il nome da vicino (passo 2) ---

func _check_fan() -> void:
	for count: int in [1, 2, 3, 4]:
		var setup: DuelSetup = _squad(count)
		await _open(setup)
		await _go_near()
		for i: int in count:
			var who: String = "%d mostri, tocca al %d" % [count, i + 1]
			_hud.on_fighter_line_changed(i, "tacche", 3, 5)
			while _hud.state.fighter != i:
				_press(&"move_right")
			await _settle()
			_reads("%s: nome ai piedi" % who, setup.fighters[i].monster.name_at(2), "name")
			_reads("%s: contatore ai piedi" % who, "tacche", "name")
			if count > 1:
				_reads("%s: chi altro può agire" % who, "fai agire", "name")
			await _check_rows(who)
			_check_places(who)
	# Sei voci, con ogni segno possibile.
	_give_six()
	await _settle()
	var wanted: Array[int] = [DuelHudState.Sign.WEAK, DuelHudState.Sign.CLOSES, DuelHudState.Sign.REACTION, DuelHudState.Sign.REST, DuelHudState.Sign.FOCUS, DuelHudState.Sign.RESIST]
	for row: int in 6:
		_check("segno della voce %d: il più importante" % (row + 1), _hud.state.sign_of(row) == wanted[row], str(_hud.state.sign_of(row)))
	await _check_rows("sei voci")
	_check_places("sei voci")
	# Quattro segni insieme sulla stessa voce, con la reazione dal nome più lungo.
	_hud.on_choice_boosts_offered(PackedStringArray(["", "enigma +1", "", "", "", ""]))
	_hud.state.reactions[1] = "Corrente ascensionale"
	_hud.state.matchups[1] = 1
	await _settle()
	_check("quattro segni: ci sono tutti", _hud.state.signs_of(1).size() == 4, str(_hud.state.signs_of(1)))
	await _check_rows("quattro segni")
	_give_six()
	await _settle()
	# In fretta: due passi giù e subito il tasto 6, a ventaglio che si muove.
	var chosen: Array[int] = []
	_hud.action_chosen.connect(func(choice: int) -> void: chosen.append(choice))
	_press(&"move_down")
	_press(&"move_down")
	_press(&"pick_6")
	_press(&"move_up")
	_press(&"focus_accept")
	_check("i tasti lanciano la voce col loro numero, Invio quella col cursore", chosen == [5, 4], str(chosen))
	# Senza scena: nome e ventaglio stanno comunque dove si leggono.
	var lone: DuelHud = DuelHud.new()
	lone.config = _hud.config
	add_child(lone)
	lone.size = SCREEN.size
	lone.on_duel_started(_squad(3), _duel.boss)
	lone.on_choices_offered(0, _offer[1], _offer[2], _offer[3], _offer[4], _offer[5], _offer[6], _offer[7], _offer[8])
	lone._set_overview(false)
	await _settle()
	var fan: Rect2 = lone.part_rects()["fan"]
	_check("senza scena: il ventaglio si vede tutto", SCREEN.encloses(fan) and fan.size.x > 400.0, str(fan))
	lone.queue_free()


func _give_six() -> void:
	var water: TypeData = load("res://data/types/water.tres") as TypeData
	var six: Array[TypeData] = [water, water, water, water, water, water]
	_hud.on_focus_changed(20.0, 100.0)
	_hud.on_choice_marks_offered(PackedInt32Array([-1, 2, 1, 0, 0, 1]), PackedByteArray([0, 1, 0, 0, 0, 0]))
	_hud.on_choices_offered(3, PackedStringArray(["Attacco base", "Forked Lightning", "Fan the Flames", "Mossa stanca", "Mossa cara", "Scava"]), six,
			PackedFloat32Array([0.0, 15.0, 15.0, 10.0, 40.0, 0.0]), PackedInt32Array([27, 135, 44, 32, 0, 0]), PackedInt32Array([1, 1, 1, 0, 0, -1]),
			PackedByteArray([1, 1, 1, 0, 0, 1]), PackedStringArray(["", "Corrente ascensionale", "Vapore", "", "", ""]),
			PackedStringArray(["+6 Focus", "CHIUDE! x2 sul boss a terra · consuma il segno", "scoperto: +50% alla mossa di un altro · vale per 2 mosse", DuelSystem.REST_NOTE, "mancano 20 Focus · annulla un colpo su chi scegli", "+2 carica · il boss non può mirarla"]))


# Ogni voce: numero, nome, danno e costo si leggono sempre; col cursore sopra
# anche elemento, ruolo, tutti i segni e la nota intera.
func _check_rows(who: String) -> void:
	var state: DuelHudState = _hud.state
	var count: int = state.names.size()
	for row: int in count:
		_reads("%s, voce %d: numero" % [who, row + 1], str(row + 1), "fan")
		_reads("%s, voce %d: nome" % [who, row + 1], state.names[row], "fan")
		if state.damages[row] > 0:
			_reads("%s, voce %d: danno" % [who, row + 1], str(state.damages[row]), "fan")
		_reads("%s, voce %d: costo" % [who, row + 1], state.cost_text(row), "fan")
		if row != state.cursor and state.sign_of(row) != DuelHudState.Sign.NONE:
			_reads("%s, voce %d: segno" % [who, row + 1], state.sign_text(row, state.sign_of(row), false), "fan")
	for step: int in count:
		_press(&"move_down")
		await _settle(12)
		var row: int = state.cursor
		var label: String = "%s, sulla voce %d" % [who, row + 1]
		_reads("%s: elemento" % label, state.element_label(row), "fan")
		if state.role_text(row) != "" and not state.is_lit(row):
			_reads("%s: ruolo" % label, state.role_text(row), "fan")
		for sign: DuelHudState.Sign in state.signs_of(row):
			# La reazione può perdere la parola "reazione:", mai il nome.
			_reads("%s: segno" % label, state.reactions[row] if sign == DuelHudState.Sign.REACTION else state.sign_text(row, sign, true), "fan")
		_check("%s: la nota si legge intera" % label, _has_note(row), "%s in %s" % [state.note_text(row), _joined("fan")])
		_all_inside(label)
		var card: Rect2 = _fan().row_rect(row)
		for line: Dictionary in _hud.shown_texts("fan"):
			if line.get("row", -1) == row:
				_check("%s: \"%s\" sta dentro la voce" % [label, line["text"]], card.grow(6.0).encloses(line["rect"]), "%s in %s" % [line["rect"], card])


# Il ventaglio sta sotto gli occhi del boss, sopra la squadra, a destra di chi è
# in punta; le voci non si coprono; il nome non finisce sul ventaglio.
func _check_places(who: String) -> void:
	var rects: Dictionary[String, Rect2] = _hud.part_rects()
	_check("%s: il ventaglio è nello schermo" % who, SCREEN.encloses(rects["fan"]), str(rects["fan"]))
	for part: String in ["fan", "name", "boss", "chips", "banner"]:
		_check("%s: \"%s\" non copre gli occhi del boss" % [who, part], not _covers_eyes(rects[part]), "%s, testa %s" % [rects[part], _head()])
	for part: String in ["squad", "meters", "chips", "name"]:
		_check("%s: il ventaglio non tocca \"%s\"" % [who, part], not rects["fan"].intersects(rects[part]), "%s, %s" % [rects["fan"], rects[part]])
	_check("%s: il nome non tocca la squadra" % who, not rects["name"].intersects(rects["squad"]), "%s, %s" % [rects["name"], rects["squad"]])
	var front: DuelFigure = _stage.figure_of(_hud.state.fighter)
	var middle: Vector2 = (_stage.get("_camera") as Camera3D).unproject_position(front.middle())
	_check("%s: chi ha la parola non è coperto" % who, not rects["fan"].has_point(middle) and not rects["name"].has_point(middle), str(middle))
	_apart("fan", who)


# Le scritte di un pezzo non si coprono fra loro.
func _apart(part: String, who: String = "tutto acceso") -> void:
	var texts: Array[Dictionary] = _hud.shown_texts(part)
	for a: int in texts.size():
		for b: int in range(a + 1, texts.size()):
			if (texts[a]["rect"] as Rect2).grow(-3.0).intersects((texts[b]["rect"] as Rect2).grow(-3.0)):
				_check("%s: \"%s\" e \"%s\" non si coprono" % [who, texts[a]["text"], texts[b]["text"]], false, "%s %s" % [texts[a]["rect"], texts[b]["rect"]])


# Le mosse vere, tutte: nome e nota stanno nella carta e si leggono.
func _check_all_moves(laden: bool = false) -> void:
	var files: PackedStringArray = PackedStringArray()
	_moves_in("res://data/moves", files)
	_check("ci sono tutte le mosse", files.size() >= 90, str(files.size()))
	for start: int in range(0, files.size(), 12):
		var setup: DuelSetup = _squad(3)
		for i: int in 3:
			var some: Array[TechniqueData] = []
			for k: int in 4:
				if start + i * 4 + k < files.size():
					some.append(load(files[start + i * 4 + k]) as TechniqueData)
			setup.fighters[i].moves = some
		await _open(setup)
		if laden:
			_lade()
		await _go_near()
		_hud.on_mark_changed(_longest_type())
		for i: int in 3:
			while _hud.state.fighter != i:
				_press(&"move_right")
			# Il ventaglio nuovo esce dai piedi del mostro: si legge quando è al suo posto.
			await _settle(20)
			for step: int in _hud.state.names.size():
				_press(&"move_down")
				await _settle(10)
				var row: int = _hud.state.cursor
				var title: String = "%s: " % _hud.state.names[row]
				var small: Array[Dictionary] = _hud.shown_texts("fan").filter(func(line: Dictionary) -> bool: return (line["size"] as float) < SMALLEST or (line.get("row", -1) == row and not _fan().row_rect(row).grow(6.0).encloses(line["rect"])))
				_check(title + "si legge intera nella sua carta", small.is_empty() and _has_note(row), str(small) + _hud.state.note_text(row))
				if laden and row > 0 and row <= setup.fighters[i].moves.size():
					var move: TechniqueData = setup.fighters[i].moves[row - 1]
					var locks: Array[InterlockData] = _duel._interlocks.of_move(i, move, move.duel)
					var told: int = _joined_fan().count("Incastro:")
					_check(title + "dice i suoi incastri (%d)" % locks.size(), told == locks.size() or not _hud.state.note_text(row).contains("Incastro:"), "%d %s" % [told, _hud.state.note_text(row)])


# Il boss ha addosso tutti gli stati, e la scelta è ricominciata.
func _lade() -> void:
	for state: int in range(1, 9):
		_duel._states.apply(state, 2)
	_duel._emit_states()
	_duel._offer()


# Le scritte del ventaglio, senza spazi e a capo.
func _joined_fan() -> String:
	return "".join(_hud.shown_texts("fan").map(func(line: Dictionary) -> String: return str(line["text"]))).replace(" ", "")


# Gli incastri: tutte le carte con tutti gli stati sul boss, e la scritta di ognuno.
func _check_interlocks() -> void:
	_orders_on(true)
	await _check_all_moves(true)
	for count: int in [2, 3, 4]:
		await _open(_squad(count))
		await _go_near()
		for lock: InterlockData in _duel.config.interlocks.list:
			_duel.interlock_worked.emit(lock)
			await _settle(8)
			_check("%d mostri: la scritta di \"%s\"" % [count, lock.display_name], _hud._popups.any(func(popup: Dictionary) -> bool: return popup["text"] == "INCASTRO: %s" % lock.display_name))
			for box: Rect2 in _hud.popup_rects():
				_check("%d mostri: sta nello schermo" % count, SCREEN.encloses(box), str(box))
			await _settle(90)


# La sfinge al primo posto, con le sue mosse; gli altri sono quelli di sempre.
func _with_sphinx(count: int, twice: bool) -> DuelSetup:
	var setup: DuelSetup = _squad(count)
	var line: MonsterData = load("res://data/monsters/sfinge.tres")
	var moves: Array[TechniqueData] = []
	for file: String in ["signatures/gatekeeper", "signatures/khamsin", "earth/tremor", "earth/rampart"]:
		moves.append(load("res://data/moves/%s.tres" % file) as TechniqueData)
	setup.fighters[0].monster = line
	setup.fighters[0].stage = 3
	setup.fighters[0].moves = moves
	setup.fighters[0].passive = load("res://data/passives/domanda_doppia.tres") if twice else null
	return setup


# Gli enigmi della sfinge: la domanda si legge accanto al boss, la carta giusta lo dice, e
# risolto c'è la scritta. Ogni domanda, da sola e con quella difficile, anche col boss Sfinge.
func _check_riddles() -> void:
	var before: BossData = DuelGate.practice_boss
	_orders_on(true)
	var config: RiddleConfig = load("res://data/config/riddles.tres")
	var water: TypeData = load("res://data/types/lightning.tres")
	for count: int in [1, 2, 3, 4]:
		DuelGate.practice_boss = load("res://data/bosses/%s.tres" % ("sfinge" if count == 3 else "lombrico"))
		await _open(_with_sphinx(count, true))
		var hard: RiddleAsk = RiddleAsk.new(config.list.filter(func(one: RiddleData) -> bool: return one.kind == RiddleData.Kind.STAGGER)[0], 2)
		for one: RiddleData in config.list:
			if not one.in_duel:
				continue
			var who: String = "enigma \"%s\", %d mostri" % [one.short_text, count]
			var ask: RiddleAsk = RiddleAsk.new(one, 1, water)
			_duel._riddles._asks[0] = [ask, hard]
			_duel._riddles._tell(0)
			await _settle()
			_reads(who, "Domanda: %s" % ask.short_text(), "chips")
			_reads("%s: la seconda" % who, "oppure: %s" % hard.short_text(), "chips")
			_all_inside(who)
			_check_places(who)
			_apart("chips", who)
		_duel._riddles._asks[0] = [RiddleAsk.new(config.list.filter(func(one: RiddleData) -> bool: return one.kind == RiddleData.Kind.HARMLESS)[0], 1)]
		_duel._riddles._tell(0)
		_duel.on_fighter_picked(0)
		await _go_near()
		_press(&"move_down")
		_duel._offer()
		await _settle()
		_reads("%d mostri: la carta di Gatekeeper lo dice" % count, "risponde a Erosfinge: +1", "fan")
		_all_inside("%d mostri, la carta" % count)
		_duel.riddle_solved.emit(0, 2)
		await _settle(8)
		_check("%d mostri: la scritta quando è risolto" % count, _hud._popups.any(func(popup: Dictionary) -> bool: return popup["text"] == "ENIGMA RISOLTO: +2 sigilli"))
		for box: Rect2 in _hud.popup_rects():
			_check("%d mostri: sta nello schermo" % count, SCREEN.encloses(box), str(box))
	_orders_on(false)
	DuelGate.practice_boss = before


# Una squadra dell'ottavo gruppo, first per primo; le passive sono quelle che si leggono.
func _with_bouts(count: int, first: int) -> DuelSetup:
	return _with_lines(count, first, [["canocchia", "due_colori", ["signatures/punch_drunk", "signatures/burst_your_bubble", "water/water_jet", "body/pinpoint"]],
			["diavolo", "polline", ["signatures/thorn_in_the_side", "signatures/heads_or_tails", "water/ripple", "body/chomp"]],
			["casuario", "assist", ["signatures/break_new_ground", "signatures/no_stone_unturned", "earth/tremor", "body/battering_ram"]],
			["grillo", "cambio", ["signatures/ringside", "signatures/face_the_music", "fire/flare", "body/chomp"]]])


# Ogni riga: mostro, passiva, mosse.
func _with_lines(count: int, first: int, lines: Array) -> DuelSetup:
	var setup: DuelSetup = _squad(count)
	for i: int in count:
		var line: Array = lines[(first + i) % lines.size()]
		var fighter: DuelFighter = setup.fighters[i]
		fighter.monster = load("res://data/monsters/%s.tres" % line[0])
		fighter.stage = 3
		fighter.moves = [] as Array[TechniqueData]
		for file: String in line[2]:
			fighter.moves.append(load("res://data/moves/%s.tres" % file) as TechniqueData)
		fighter.passive = load("res://data/passives/%s.tres" % line[1])
	return setup


# L'ottavo gruppo: bolle coi colori, testa finta e cactus accanto al boss, la carta di ogni
# mossa con le tacche vuote e piene, chi non è guardato sulla sua casella, le scritte.
func _check_bouts() -> void:
	_orders_on(true)
	for count: int in [1, 2, 3, 4]:
		for first: int in 4:
			var who: String = "ottavo gruppo, primo %d, %d mostri" % [first + 1, count]
			await _open(_with_bouts(count, first))
			await _go_near()
			await _check_rows(who)
			var bouts: DuelBouts = _duel._bouts
			for i: int in count:
				_duel._lines.gain(i, 9)
				_duel._lines.changed.emit(i)
			var bubbles: int = (4 - first) % 4
			if bubbles < count:
				var kinds: Array = [_longest_type(), load("res://data/types/water.tres"), load("res://data/types/metal.tres"), load("res://data/types/fire.tres"), load("res://data/types/nature.tres")]
				var set_: Array = []
				for k: int in 5:
					set_.append([kinds[k], kinds[(k + 1) % 5]])
				bouts._bubbles[_duel._setup.fighters[bubbles]] = set_
			for k: int in 2:
				var cactus: DuelBouts.Cactus = DuelBouts.Cactus.new()
				cactus.author = _duel._setup.fighters[0]
				cactus.damage = 6
				bouts.cacti.append(cactus)
			_duel._states.apply(TypeData.ElementState.CONFUSED, 1)
			_duel._emit_states()
			_duel._moves.emit_waiting()
			_duel._offer()
			await _settle()
			if bubbles < count:
				_reads("%s: le bolle" % who, "bolle: ", "chips")
				_reads("%s: più colori di quanti ce ne stanno" % who, " e altre", "chips")
			if (5 - first) % 4 < count:
				_reads("%s: la testa finta" % who, "testa finta: il primo attacco −50%", "chips")
			_reads("%s: i cactus" % who, "cactus ×2: pungono a ogni attacco", "chips")
			await _check_rows("%s, tacche piene" % who)
			_all_inside(who)
			_check_places(who)
			_apart("chips", who)
			bouts._hiding = _duel._setup.fighters[0]
			_duel._passives.tell_tags()
			await _settle()
			_reads("%s: chi il boss non guarda" % who, "non la guarda", "squad")
			_apart("squad", who)
			for text: String in ["il prossimo attacco va su un altro", "come su una debolezza", "ritrova le sue vittorie", "il boss si rialza confuso"]:
				_duel._passives._tell(0, text)
				await _settle(8)
				for box: Rect2 in _hud.popup_rects():
					_check("%s: \"%s\" sta nello schermo" % [who, text], SCREEN.encloses(box), str(box))
	_orders_on(false)


# Una squadra del nono gruppo, first per primo; le passive sono quelle che si leggono.
func _with_kin(count: int, first: int) -> DuelSetup:
	return _with_lines(count, first, [["cactus", "babysitter", ["signatures/family_ties", "signatures/chip_off_the_old_block", "nature/thorn_volley", "body/tail_sweep"]],
			["calamaro", "vento_in_poppa", ["signatures/fly_by_night", "signatures/perfect_storm", "air/wind_shear", "body/wing_buffet"]],
			["rana_pescatrice", "presa_di_corrente", ["signatures/hook_line_and_sinker", "signatures/bigger_fish_to_fry", "lightning/static_pulse", "body/chomp"]],
			["chitone", "mano_di_lima", ["signatures/scratch_the_surface", "signatures/get_the_ball_rolling", "metal/can_opener", "body/battering_ram"]]])


# Il nono gruppo: figli, elementi nudi, esca, presa di corrente e nuvola nera accanto al boss, la carta
# di ogni mossa con le tacche vuote e piene, chi è al filo o ha un figlio in spalla, le scritte.
func _check_kin() -> void:
	_orders_on(true)
	for count: int in [1, 2, 3, 4]:
		for first: int in 4:
			var who: String = "nono gruppo, primo %d, %d mostri" % [first + 1, count]
			await _open(_with_kin(count, first))
			await _go_near()
			await _check_rows(who)
			var kin: DuelKin = _duel._kin
			for i: int in count:
				_duel._lines.gain(i, 9)
				_duel._lines.changed.emit(i)
			kin.bare = [_longest_type(), load("res://data/types/nature.tres")] as Array[TypeData]
			kin._cloud = 0.33
			# Chi parla agisce dopo tutti gli altri: due elementi, il vento, il filo, la lima.
			for i: int in range(1, count):
				_duel._setup.fighters[i].passive = load("res://data/passives/%s.tres" % ["vento_in_poppa", "mano_di_lima", "presa_di_corrente"][(first + i) % 3])
				kin.action_done(i, 1)
			var hook: int = (6 - first) % 4
			if hook < count and count > 1:
				kin.set_snag(_duel._moves._place(_duel._moves.version_of(_duel._setup.fighters[hook].moves[0]).effects[0], hook, 1))
			_duel._states.apply(TypeData.ElementState.CHARGED, 1)
			_duel._emit_states()
			_duel._moves.emit_waiting()
			_duel._offer()
			await _settle()
			if (4 - first) % 4 < count:
				_reads("%s: i figli" % who, "5 figli: i suoi attacchi −15%", "chips")
			_reads("%s: gli elementi nudi" % who, "nudo: non resiste a ", "chips")
			_reads("%s: la nuvola" % who, "nuvola nera: il primo attacco −33%", "chips")
			if hook < count and count > 1:
				_reads("%s: l'esca" % who, "esca: chi lo colpisce fa scattare una scossa", "chips")
			if kin._socket != null:
				_reads("%s: la presa" % who, "presa di corrente: la prossima mossa lo carica", "chips")
			await _check_rows("%s, tacche piene" % who)
			_all_inside(who)
			_check_places(who)
			_apart("chips", who)
			kin._ward = _duel._setup.fighters[0]
			_duel._passives.tell_tags()
			await _settle()
			_reads("%s: il figlio in spalla" % who, "figlio in spalla", "squad")
			_apart("squad", who)
			for text: String in ["mettono radici", "lascia una nuvola nera", "torna nel suo buco", "una scaglia in meno", "il boss resta carico", "corto circuito", "lo prende il figlio", "diviso fra tutti"]:
				_duel._passives._tell(0, text)
				await _settle(8)
				for box: Rect2 in _hud.popup_rects():
					_check("%s: \"%s\" sta nello schermo" % [who, text], SCREEN.encloses(box), str(box))
	_orders_on(false)


# Una squadra del decimo gruppo, first per primo; le passive sono quelle che si leggono.
func _with_troupe(count: int, first: int) -> DuelSetup:
	return _with_lines(count, first, [["vespa", "a_catena", ["signatures/lead_by_the_nose", "signatures/straight_to_the_point", "body/pinpoint", "metal/tripwire"]],
			["planaria", "quale_sono_io", ["signatures/joined_at_the_hip", "signatures/off_with_her_head", "body/eye_beam", "corruption/bloodletting"]],
			["fregata", "passamano", ["signatures/daylight_robbery", "signatures/cough_it_up", "body/whiplash", "fire/fan_the_flames"]],
			["ragno", "aria_buona", ["signatures/in_over_your_head", "signatures/take_the_plunge", "body/grapple", "water/bubble_guard"]]])


# Il decimo gruppo: foro, campana, boss legato e menato per il naso accanto al boss, la
# carta di ogni mossa con le tacche vuote e piene, i cartellini, le scritte.
func _check_troupe() -> void:
	_orders_on(true)
	var part: PackedInt32Array = PackedInt32Array([1, 1])
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--part="):
			part = PackedInt32Array(Array(arg.trim_prefix("--part=").split("/")).map(func(text: String) -> int: return int(text)))
	for count: int in [1, 2, 3, 4]:
		for first: int in 4:
			if (count + first) % part[1] != part[0] - 1:
				continue
			var who: String = "decimo gruppo, primo %d, %d mostri" % [first + 1, count]
			await _open(_with_troupe(count, first))
			await _go_near()
			await _check_rows(who)
			var troupe: DuelTroupe = _duel._troupe
			_duel._states.apply(TypeData.ElementState.CONFUSED, 1)
			_duel._emit_states()
			_duel._states.consume(TypeData.ElementState.CONFUSED)
			for i: int in count:
				_duel._lines.gain(i, 9)
				_duel._lines.changed.emit(i)
			_duel._states.apply(TypeData.ElementState.SLOW, 1)
			_duel._states.apply(TypeData.ElementState.CORRUPTED, 1)
			_duel._set_mark(load("res://data/types/water.tres"))
			_duel._emit_states()
			troupe.lead()
			troupe.tie(0.33, _duel._setup.fighters[0], _duel._setup.fighters[0].moves[0])
			# Chi parla agisce subito dopo una mossa che ha lasciato uno stato, e un ragno conduce.
			if count > 1:
				troupe._handed_by = _duel._setup.fighters[1]
			if count > 2:
				_duel._setup.fighters[2].passive = load("res://data/passives/buon_conduttore.tres")
			_duel._moves.emit_waiting()
			_duel._offer()
			await _settle()
			if (4 - first) % 4 < count:
				_reads("%s: il foro" % who, "foro 5: la prossima mossa di un compagno entra", "chips")
			if (7 - first) % 4 < count:
				_reads("%s: la campana" % who, "senz'aria: perde un attacco", "chips")
			_reads("%s: dove lo mena la vespa" % who, "per il naso: primo attacco su ", "chips")
			_reads("%s: a chi è legato" % who, "legato: gli torna il 33% dei colpi ai mostri", "chips")
			await _check_rows("%s, tacche piene" % who)
			_all_inside(who)
			_check_places(who)
			_apart("chips", who)
			for tag: String in ["un pezzo davanti", "ripara il domatore", "si rialza a fine turno"]:
				_duel.passive_tags_changed.emit({1: tag} as Dictionary[int, String])
				await _settle()
				_reads("%s: il cartellino" % who, tag, "squad")
				_apart("squad", who)
			for text: String in ["gli stati durano di più", "lascia lì l'ago", "la campana resta", "punge subito dopo", "ha preso un pezzo", "un pezzo per Colosso", "trabocca: brucia", "lo prende da Colosso", "armatura rotta dura di più", "il colpo passa nella campana"]:
				_duel._passives._tell(0, text)
				await _settle(8)
				for box: Rect2 in _hud.popup_rects():
					_check("%s: \"%s\" sta nello schermo" % [who, text], SCREEN.encloses(box), str(box))
			for text: String in ["resta senz'aria: perde un attacco", "%s: i pezzi la tengono in piedi" % _duel.fighter_title(0), "%s entra nel foro" % _duel.fighter_title(0)]:
				_duel.trap_told.emit(text)
				await _settle(8)
				for box: Rect2 in _hud.popup_rects():
					_check("%s: \"%s\" sta nello schermo" % [who, text], SCREEN.encloses(box), str(box))
	_orders_on(false)


# Una squadra dell'undicesimo gruppo, first per primo; le passive sono quelle che si leggono.
func _with_shore(count: int, first: int) -> DuelSetup:
	return _with_lines(count, first, [["megattera", "relitti", ["signatures/turn_the_tide", "signatures/swallow_whole", "body/shriek", "water/bubble_guard"]],
			["granchio", "il_ritratto", ["signatures/a_line_in_the_sand", "signatures/castles_in_the_air", "body/battering_ram", "body/bodyguard"]],
			["ratto_canguro", "tamburo", ["signatures/bite_the_dust", "signatures/by_leaps_and_bounds", "body/whiplash", "earth/crystal_shower"]],
			["serpente", "sa_di_te", ["signatures/pearls_before_swine", "signatures/come_full_circle", "body/hoist", "air/headwind"]]])


# L'undicesimo gruppo: marea, castello, ritratto, riga e tamburo accanto al boss, la carta di ogni mossa con
# l'alta e con la bassa, le tacche vuote e piene, i cartellini, le scritte.
func _check_shore() -> void:
	_orders_on(true)
	var part: PackedInt32Array = PackedInt32Array([1, 1])
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--part="):
			part = PackedInt32Array(Array(arg.trim_prefix("--part=").split("/")).map(func(text: String) -> int: return int(text)))
	for count: int in [1, 2, 3, 4]:
		for first: int in 4:
			if (count + first) % part[1] != part[0] - 1:
				continue
			var who: String = "undicesimo gruppo, primo %d, %d mostri" % [first + 1, count]
			await _open(_with_shore(count, first))
			await _go_near()
			await _check_rows(who)
			# I posti della megattera, del granchio, del ratto e del serpente (oltre count = non c'è).
			var places: Array = range(4).map(func(k: int) -> int: return (k + 4 - first) % 4)
			if places[0] < count:
				_reads("%s: l'alta" % who, "alta marea: primo attacco −25%", "chips")
				_reads("%s: la marea sulla casella" % who, "marea alta", "squad")
				_duel._lines.take(places[0], 1)
			for i: int in count:
				if i != places[0]:
					_duel._lines.gain(i, 9)
				_duel._lines.changed.emit(i)
			_duel._states.apply(TypeData.ElementState.CONFUSED, 1)
			_duel._states.apply(TypeData.ElementState.SLOW, 1)
			_duel._set_mark(load("res://data/types/water.tres"))
			_duel._emit_states()
			if count > 1:
				# Chi parla agisce subito dopo un compagno.
				_duel._kin.action_done(1, 1)
				_duel._shore._last = _duel._setup.fighters[1]
				_duel._passives.tell_tags()
				if places[0] < count and places[3] < count:
					# Con l'alta, sulla stessa carta: resta di più, e il segno del compagno.
					_duel._lines.gain(places[0], 1)
					_duel._offer()
					await _settle()
					await _check_rows("%s, due passive insieme" % who)
					_duel._lines.take(places[0], 1)
			if places[1] < count:
				_duel._moves._apply(_duel._setup.fighters[places[1]].moves[0].duel.effects[0], places[1], 1, -1)
			_duel._moves.emit_waiting()
			_duel._offer()
			await _settle()
			if places[0] < count:
				_reads("%s: la bassa" % who, "bassa marea: prima mossa pesante, +1 Squilibrio", "chips")
				_reads("%s: la marea sulla casella" % who, "marea bassa", "squad")
			if places[1] < count:
				_reads("%s: il castello" % who, "castello di 5 piani: attacchi al domatore −20%", "chips")
				_reads("%s: il ritratto" % who, "il ritratto è pronto: perde un attacco", "chips")
				_reads("%s: la riga" % who, "A Line in the Sand: armata", "chips")
			if places[2] < count:
				_reads("%s: il tamburo" % who, "tamburo: primo attacco a chi è fermo −25%", "chips")
			if places[3] < count and count > 1:
				_reads("%s: di chi è la perla" % who, "ha la perla", "squad")
			await _check_rows("%s, tacche piene" % who)
			_all_inside(who)
			_check_places(who)
			_apart("chips", who)
			for tag: String in ["mossa −5 Focus", "schiva il primo"]:
				_duel.passive_tags_changed.emit({1: tag} as Dictionary[int, String])
				await _settle()
				_reads("%s: il cartellino" % who, tag, "squad")
				_apart("squad", who)
			for text: String in ["la marea lo tiene a galla", "il boss è sbilanciato", "sabbia bagnata: un piano", "recupera i pezzi", "si guarda: perde un attacco", "vetro tagliente", "batte il piede: attenti", "rimbalza su Colosso", "non è più lì", "si ricorda di Colosso", "la prende al volo", "piove: il boss è bagnato"]:
				_duel._passives._tell(0, text)
				await _settle(8)
				for box: Rect2 in _hud.popup_rects():
					_check("%s: \"%s\" sta nello schermo" % [who, text], SCREEN.encloses(box), str(box))
			for text: String in ["alta marea: attacco −25%", "bassa marea: perde l'appoggio", "A Line in the Sand: la passa, e vacilla", "crolla un piano", "%s torna a terra" % _duel.fighter_title(0), "la perla cade: 1 carica in meno"]:
				_duel.trap_told.emit(text)
				await _settle(8)
				for box: Rect2 in _hud.popup_rects():
					_check("%s: \"%s\" sta nello schermo" % [who, text], SCREEN.encloses(box), str(box))
	_orders_on(false)


# Il geco e la stella canestro, con due mostri del gruppo prima; first per primo.
func _with_duet(count: int, first: int) -> DuelSetup:
	return _with_lines(count, first, [["geco", "stesso_segno", ["signatures/high_five", "signatures/opposites_attract", "body/whiplash", "lightning/live_wire"]],
			["stella_canestro", "la_quarta_bocca", ["signatures/with_open_arms", "signatures/bite_off_more_than_you_can_chew", "corruption/miasma", "corruption/wither"]],
			["serpente", "sa_di_te", ["signatures/pearls_before_swine", "signatures/come_full_circle", "body/hoist", "air/headwind"]],
			["megattera", "relitti", ["signatures/turn_the_tide", "signatures/swallow_whole", "body/shriek", "water/bubble_guard"]]])


# Il dodicesimo gruppo: la fame e i regali, il cinque che aspetta, lo stesso segno e il morso allo speciale accanto al
# boss, la carta di ogni mossa con le tacche vuote e piene, il cartellino della coda, le scritte.
func _check_duet() -> void:
	_orders_on(true)
	var part: PackedInt32Array = PackedInt32Array([1, 1])
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--part="):
			part = PackedInt32Array(Array(arg.trim_prefix("--part=").split("/")).map(func(text: String) -> int: return int(text)))
	for count: int in [1, 2, 3, 4]:
		for first: int in 4:
			if (count + first) % part[1] != part[0] - 1:
				continue
			var who: String = "dodicesimo gruppo, primo %d, %d mostri" % [first + 1, count]
			await _open(_with_duet(count, first))
			await _go_near()
			await _check_rows(who)
			# I posti del geco e della stella (oltre count = non c'è).
			var gecko: int = (4 - first) % 4
			var star: int = (5 - first) % 4
			if star < count:
				_reads("%s: la fame" % who, "ha fame: a fine giro morde %s" % ("sé stessa" if count == 1 else ""), "chips")
			for i: int in count:
				_duel._lines.gain(i, 9)
				_duel._lines.changed.emit(i)
			_duel._states.apply(TypeData.ElementState.CHARGED, 2)
			_duel._states.apply(TypeData.ElementState.CORRUPTED, 1)
			_duel._set_mark(load("res://data/types/water.tres"))
			_duel._emit_states()
			if gecko < count and count > 1:
				_duel._moves._apply(_duel._setup.fighters[gecko].moves[0].duel.effects[0], gecko, 1, -1)
			_duel._special_round = _duel._round + 1
			_duel._moves.emit_waiting()
			_duel._offer()
			await _settle()
			if star < count:
				for gift: int in 3:
					_duel._duet._given[_duel._setup.fighters[star]] = gift
					_duel._moves.emit_waiting()
					await _settle()
					_reads("%s: il regalo" % who, "a fine giro un regalo: %s" % ["cura del ", "+8 Focus", "scudo del "][gift], "chips")
				_reads("%s: la quarta bocca" % who, "quarta bocca: morderà prima dello speciale", "chips")
			if gecko < count:
				_reads("%s: lo stesso segno" % who, "stesso segno: primo attacco al domatore −30%", "chips")
				if count > 1:
					_reads("%s: il cinque" % who, "High Five: il prossimo compagno lascia carico", "chips")
			await _check_rows("%s, tacche piene" % who)
			_all_inside(who)
			_check_places(who)
			_apart("chips", who)
			if star < count:
				_duel._special_warned = true
				_duel._duet._bitten[_duel._setup.fighters[star]] = true
				_duel._duet._muzzle = 0.3
				_duel._moves.emit_waiting()
				await _settle()
				_reads("%s: lo speciale morso" % who, "morso: attacco speciale −30%", "chips")
				_apart("chips", who)
			if gecko < count and count > 1:
				# Le altre due del geco: la coda sulla casella, e la riga sulla carta di un compagno.
				_duel._setup.fighters[gecko].passive = load("res://data/passives/lascia_la_coda.tres")
				_duel._passives.tell_tags()
				await _settle()
				_reads("%s: la coda" % who, "ha ancora la coda", "squad")
				_apart("squad", who)
				_duel._setup.fighters[gecko].passive = load("res://data/passives/appiccicoso.tres")
				_duel._passives.tell_tags()
				_duel._offer()
				await _settle()
				await _check_rows("%s, appiccicoso" % who)
			for text: String in ["lascia la coda", "sbilanciato: resta attaccato", "stesso segno: lo respinge", "Colosso si arrabbia", "morde prima lei"]:
				_duel._passives._tell(0, text)
				await _settle(8)
				for box: Rect2 in _hud.popup_rects():
					_check("%s: \"%s\" sta nello schermo" % [who, text], SCREEN.encloses(box), str(box))
			for text: String in ["regalo scelto: scudo del 9%", "regalo: cura del 6%", "regalo: +8 Focus", "ha fame: morde %s" % _duel.fighter_title(count - 1)]:
				_duel.trap_told.emit(text)
				await _settle(8)
				for box: Rect2 in _hud.popup_rects():
					_check("%s: \"%s\" sta nello schermo" % [who, text], SCREEN.encloses(box), str(box))
	_orders_on(false)


# Le 28 reazioni: il foglietto dice nome, cosa succede e prezzo, con uno e con due segni sul
# boss, e quando la reazione scatta la scritta sta nello schermo.
func _check_reactions() -> void:
	_orders_on(true)
	var most: int = 0
	for count: int in [2, 3, 4]:
		await _open(_squad(count))
		await _go_near()
		_check("%d mostri: senza segno niente foglietto" % count, _hud.shown_texts("slip").is_empty())
		for data: DuelReactionData in _duel.config.reactions.list:
			var who: String = "%d mostri, %s" % [count, data.reaction.display_name]
			_give_reaction(data)
			# La prima volta il foglietto si sta ancora aprendo.
			await _settle(30 if data == _duel.config.reactions.list[0] else 4)
			_reads(who, "REAZIONE: %s" % data.reaction.display_name, "slip")
			var card: PackedStringArray = _hud.state.reaction_card(_hud.state.cursor)
			_check("%s: dice cosa succede" % who, _joined("slip").contains(_flat(card[1])), _joined("slip"))
			_check("%s: e il prezzo" % who, card[2].is_empty() or _joined("slip").contains(_flat("Prezzo: %s" % card[2])), _joined("slip"))
			_check_slip(who)
			most = maxi(most, _hud.shown_texts("slip").size())
			_duel.reaction_triggered.emit(data.reaction, 120, 0)
			_duel.reaction_worked.emit(data, data.told, false)
			await _settle(6)
			for box: Rect2 in _hud.popup_rects():
				_check("%s: la scritta sta nello schermo" % who, SCREEN.encloses(box), str(box))
		# Due segni: due foglietti, uno sotto l'altro.
		_give_reaction(_wordiest())
		_hud.on_choice_reactions_offered(_doubled_cards())
		await _settle(60)
		_check("%d mostri, due segni: due reazioni" % count, _hud.shown_texts("slip").filter(func(line: Dictionary) -> bool: return str(line["text"]).begins_with("REAZIONE")).size() == 2)
		_check_slip("%d mostri, due segni" % count)
		# Mentre si gioca e nella vista generale non c'è.
		_press(&"ui_cancel")
		await _settle()
		_check("%d mostri: nella vista generale niente foglietto" % count, _hud.shown_texts("slip").is_empty())
	print("Il foglietto più lungo ha %d righe" % most)


# Il boss ha il segno del primo elemento, e la mossa sotto il cursore è del secondo.
func _give_reaction(data: DuelReactionData) -> void:
	var fighter: DuelFighter = _duel._setup.fighters[_hud.state.fighter]
	var move: TechniqueData = fighter.moves[0].duplicate() as TechniqueData
	move.type = data.reaction.element_b
	fighter.moves[0] = move
	_duel._reactions._done.clear()
	_duel._set_mark(data.reaction.element_a, 0)
	_duel._actor = _hud.state.fighter
	_duel._offer()
	while _hud.state.cursor != 1:
		_press(&"move_down")


# Quella col testo più lungo.
func _wordiest() -> DuelReactionData:
	var best: DuelReactionData = null
	for data: DuelReactionData in _duel.config.reactions.list:
		if best == null or (data.text + data.price).length() > (best.text + best.price).length():
			best = data
	return best


func _doubled_cards() -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	for card: PackedStringArray in _hud.state.reaction_cards:
		out.append(card + card)
	return out


func _check_slip(who: String) -> void:
	var rects: Dictionary[String, Rect2] = _hud.part_rects()
	_check("%s: il foglietto è nello schermo" % who, SCREEN.encloses(rects["slip"]), str(rects["slip"]))
	_check("%s: non copre gli occhi del boss" % who, not _covers_eyes(rects["slip"]), "%s, testa %s" % [rects["slip"], _head()])
	for part: String in ["fan", "boss", "chips", "banner", "squad", "name", "meters"]:
		_check("%s: non tocca \"%s\"" % [who, part], not rects["slip"].intersects(rects[part]), "%s, %s" % [rects["slip"], rects[part]])
	for line: Dictionary in _hud.shown_texts("slip"):
		_check("%s: \"%s\" sta nel foglietto e si legge" % [who, line["text"]], rects["slip"].grow(4.0).encloses(line["rect"]) and (line["size"] as float) >= SMALLEST, "%s a %.0f in %s" % [line["rect"], line["size"], rects["slip"]])
	_apart("slip", who)


func _moves_in(folder: String, out: PackedStringArray) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.trim_suffix(".remap").ends_with(".tres") and load(folder.path_join(file.trim_suffix(".remap"))) is TechniqueData:
			out.append(folder.path_join(file.trim_suffix(".remap")))
	for under: String in DirAccess.get_directories_at(folder):
		_moves_in(folder.path_join(under), out)


# "Su chi?": lo stesso ventaglio coi bersagli.
func _check_targets() -> void:
	await _open(_squad(4))
	await _go_near()
	_hud.on_tamer_hp_changed(40, 100)
	_hud.on_fighter_life_changed(0, 12.0, 90.0)
	_hud.on_fighter_life_changed(1, 90.0, 90.0)
	_hud.on_support_targets_offered(0, 1, PackedStringArray(["Domatore", "Ciclomeda", "Fioretto", "Fortezzuga (KO)", "Lampuro", "Indietro"]), PackedByteArray([1, 1, 0, 1, 1, 1]))
	await _settle()
	_reads("su chi: la domanda", "su chi?", "name")
	_reads("su chi: con quale mossa", _offer[1][1], "name")
	for name_now: String in ["Domatore", "Ciclomeda", "Fioretto", "Fortezzuga (KO)", "Lampuro", "Indietro"]:
		_reads("su chi: %s" % name_now, name_now, "fan")
	_check("su chi: niente danni né costi", not _joined("fan").contains("danno") and not _joined("fan").contains("gratis"), _joined("fan"))
	_reads("su chi: la vita di chi si guarda", "vita 40 / 100", "fan")
	_press(&"move_down")
	_press(&"move_down")
	await _settle(12)
	_reads("su chi: perché non si può", "non gli serve", "fan")
	_check_places("su chi")
	var chosen: Array[int] = []
	_hud.target_chosen.connect(func(target: int) -> void: chosen.append(target))
	_press(&"pick_5")
	_check("su chi: il tasto 5 sceglie il quinto", chosen == [4], str(chosen))


# --- Chi prepara non chiude (docs/PIANO_CLASSI.md, sezione 2) ---

const PREPARING: Array[Array] = [["signatures/maelstrom", "signatures/transfix"], ["signatures/fleche", "fire/blaze_trail"], ["signatures/clamp_down", "metal/bayonet_charge", "metal/railshot"], ["signatures/undermine", "earth/tremor"]]


func _with_openings(count: int) -> DuelSetup:
	var setup: DuelSetup = _squad(count)
	for i: int in count:
		var moves: Array[TechniqueData] = []
		for path: String in PREPARING[i]:
			moves.append(load("res://data/moves/%s.tres" % path) as TechniqueData)
		setup.fighters[i].moves = moves
	setup.focus = 100.0
	return setup


# Il mostro who usa la voce choice, e la scelta torna.
func _acts(who: int, choice: int) -> void:
	_duel.on_fighter_picked(who)
	_duel.on_action_chosen(choice)
	_wait_offer()
	await _settle()


func _check_preparations() -> void:
	_orders_on(true)
	# Uno prepara, un altro chiude: da soli li guarda _check_alone.
	for count: int in [2, 3, 4]:
		var who: String = "preparazioni, %d mostri" % count
		await _open(_with_openings(count))
		_duel.on_fighter_picked(0)
		await _go_near()
		_reads("%s: cosa lascia" % who, "prepara: spiazzato", "fan")
		_check("%s: cosa apre" % who, _joined("fan").contains(_flat("apre Flèche")), _joined("fan"))
		_check_places(who)
		_duel.on_fighter_picked(1)
		await _go_near()
		_reads("%s: cosa vuole" % who, "chiude se è spiazzato", "fan")
		_check("%s: cosa serve" % who, _joined("fan").contains(_flat("+60% se un compagno lo lascia spiazzato")), _joined("fan"))
		_check("%s: non è ancora accesa" % who, not _hud.state.is_lit(1))
		await _acts(0, 1)
		_reads("%s: chi ha preparato" % who, "l'ha spiazzato", "squad")
		_reads("%s: com'è il boss" % who, "spiazzato, per questo giro", "chips")
		_duel.on_fighter_picked(1)
		await _go_near()
		_reads("%s: si accende" % who, "CHIUDE!", "fan")
		_check("%s: e dice perché" % who, _joined("fan").contains(_flat("+60%: è spiazzato")), _joined("fan"))
		_check_places(who)
		_all_inside(who)
		_apart("squad", who)
		_apart("chips", who)
		_duel._end_player_turn()
		await _settle()
		_check("%s: nel turno del boss è finito tutto" % who, not _seen("l'ha spiazzato") and not _seen("spiazzato, per questo giro"))
	await _check_long_promises()
	# Tutti e tre gli stati insieme, con lo stato pieno: niente si copre.
	await _open(_with_openings(4))
	_fill_all()
	_hud.on_preparations_changed([load("res://data/duel_openings/spiazzato.tres"), load("res://data/duel_openings/distratto.tres"), load("res://data/duel_openings/logorato.tres"), null] as Array[DuelOpeningData])
	await _settle()
	for text: String in ["spiazzato, per questo giro", "distratto, per questo giro", "logorato, per questo giro"]:
		_reads("tutto acceso", text, "chips")
	_all_inside("tutto acceso, con le preparazioni")
	_apart("chips")
	_check("i foglietti non coprono gli occhi del boss", not _covers_eyes(_hud.part_rects()["chips"]), str(_hud.part_rects()["chips"]))
	_orders_on(false)


# --- Un mostro solo ---

# Quello che vuole un compagno lo dice, e non lascia bloccati.
func _check_alone() -> void:
	_orders_on(true)
	await _open(_with_openings(1))
	await _go_near()
	_check("da solo: chi prepara dice che non serve", _joined("fan").contains(_flat("inutile: nessun altro in piedi")), _joined("fan"))
	_check_places("da solo, chi prepara")
	_all_inside("da solo, chi prepara")
	# Col Focus da recuperare resta un ordine da dare: il turno non passa da sé.
	_duel.set("_focus", 40.0)
	await _acts(0, 0)
	_check("da solo: fatta la sua mossa tocca al domatore", _hud.state.side == DuelSystem.Side.PLAYER and _hud.state.is_tamer_picked(), str(_hud.state.fighter))
	await _go_near()
	for text: String in ["Concentrati", "Passa al boss"]:
		_reads("da solo, dopo la mossa: \"%s\"" % text, text, "fan")
	_check_places("da solo, gli ordini che restano")
	_all_inside("da solo, gli ordini che restano")
	var setup: DuelSetup = _squad(1)
	var moves: Array[TechniqueData] = []
	for file: String in ["body/hit_and_run", "metal/whetstone", "fire/pass_the_torch"]:
		moves.append(load("res://data/moves/%s.tres" % file) as TechniqueData)
	setup.fighters[0].moves = moves
	for k: int in moves.size():
		await _open(setup)
		await _go_near()
		await _check_rows("da solo, %s" % moves[k].display_name)
		_press(StringName("pick_%d" % (k + 2)))
		_wait_offer()
		await _settle()
		_check("da solo: %s non chiede niente e non blocca" % moves[k].display_name, not _hud.state.targeting and (_hud.state.side != DuelSystem.Side.PLAYER or _hud.state.is_tamer_picked() or not _hud.state.names.is_empty()), "%s %s" % [_hud.state.names, _hud.state.side])
	_orders_on(false)


# --- Le classi (docs/PIANO_CLASSI.md, sezioni 3 e 4) ---

func _of_class(count: int, title: String) -> DuelSetup:
	var setup: DuelSetup = _with_openings(count)
	setup.tamer_class = load("res://data/classes/%s.tres" % title) as ClassData
	return setup


# Le dieci statistiche: colpi dell'attacco base, chi apre il giro, pesante rifatta, tacca a
# metà. Mostri con tanto di tutto: le note sono le più lunghe che ci possono essere.
func _check_stats() -> void:
	_orders_on(true)
	for count: int in [1, 2, 3, 4]:
		var who: String = "statistiche, %d mostri" % count
		await _open(_of_high(count))
		_hud.on_stagger_part_changed(0.5)
		await _settle()
		_check("%s: la barra del boss è più lunga e ha mezza tacca" % who, _hud.state.stagger_max == _duel.boss.stagger_hits + _duel.config.stagger_more and is_equal_approx(_hud.state.stagger_part, 0.5))
		_all_inside(who)
		for k: int in count:
			_duel.on_fighter_picked(k)
			await _settle()
			await _go_near()
			while _hud.state.cursor != 0:
				_press(&"move_down")
			await _settle()
			_check("%s, %d: quanti colpi dà l'attacco base" % [who, k + 1], _joined("fan").contains("4colpi"), _joined("fan"))
			_check("%s, %d: chi apre il giro lo legge" % [who, k + 1], _joined("fan").contains(_flat("apre il giro: +")), _joined("fan"))
			await _check_rows("%s, tocca al %d" % [who, k + 1])
			_check_places(who)
			_press(&"focus_back")
			await _settle()
	_orders_on(false)


func _of_high(count: int) -> DuelSetup:
	var setup: DuelSetup = _with_openings(count)
	var values: PackedFloat32Array = []
	values.resize(MonsterData.Stat.size())
	values.fill(160.0)
	for fighter: DuelFighter in setup.fighters:
		fighter.values = values
	return setup


# Il giocatore passa, il boss gioca, e si torna a scegliere.
func _whole_round() -> void:
	var round: int = _duel._round
	_duel._end_player_turn()
	var guard: int = 0
	while not (_duel._state == DuelSystem._State.CHOOSING and _duel._round > round) and not _duel.is_over() and guard < 6000:
		_duel.advance(0.05)
		guard += 1
	await _settle()


func _floors_boss() -> void:
	_duel._down = true
	_duel._rises_on_own_turn = false
	_duel.boss_downed.emit(true)
	_duel._offer()


func _check_classes() -> void:
	_orders_on(true)
	# Cacciatore: il boss a terra.
	for count: int in [2, 4]:
		var hunter: String = "Cacciatore, %d mostri" % count
		await _open(_of_class(count, "cacciatore"))
		_check("%s: in piedi non si promette niente" % hunter, not _seen("+50%"))
		_floors_boss()
		await _settle()
		_reads("%s: la targa del boss" % hunter, "A TERRA! +50%", "boss")
		await _go_near()
		_check("%s: la carta dice perché" % hunter, _joined("fan").contains(_flat("a terra: +50%")), _joined("fan"))
		_all_inside(hunter)
		_apart("boss", hunter)
	await _open(_of_class(3, "specialista"))
	_floors_boss()
	await _settle()
	_check("con le altre classi la targa dice solo A TERRA!", _seen("A TERRA!") and not _seen("+50%"))
	# Specialista: chi rientra. (Da solo, chi sta fermo non lascia agire nessuno al suo posto.)
	for count: int in [2, 3, 4]:
		var who: String = "Specialista, %d mostri" % count
		await _open(_of_class(count, "specialista"))
		_check("%s: al primo giro non rientra nessuno" % who, not _seen("RIENTRA"))
		await _acts(0, 0)
		_press(&"move_left")
		while not _hud.state.is_tamer_picked():
			_press(&"move_right")
		await _go_near()
		while _hud.state.order_rows[_hud.state.cursor].order != null:
			_press(&"move_down")
			await _settle(3)
		await _settle()
		_check("%s: \"Passa al boss\" dice che uno rientra" % who, _joined("fan").contains(_flat("rientra a +40%")), _joined("fan"))
		_check_places(who)
		await _whole_round()
		_check("%s: rientra chi è rimasto fermo" % who, _hud.shown_texts("squad").filter(func(line: Dictionary) -> bool: return line["text"] == "RIENTRA +40%").size() == count - 1, _joined("squad"))
		_all_inside(who)
		_apart("squad", who)
		_duel.on_fighter_picked(1)
		await _settle()
		_reads("%s, vista generale" % who, "RIENTRA +40%", "roster")
		_apart("roster", who)
		await _go_near()
		_reads("%s, accanto al nome" % who, "RIENTRA +40%", "name")
		_check("%s: la carta dice perché" % who, _joined("fan").contains(_flat("rientra: +40%")), _joined("fan"))
		_check_places(who)
		_apart("name", who)
		_hud.on_actions_changed(0, 3)
		await _settle(3)
		_check("%s: finite le azioni non lo promette più" % who, not _seen("RIENTRA"))
		_hud.on_actions_changed(3, 3)
		await _acts(1, 0)
		_check("%s: preso da uno, agli altri sparisce" % who, not _seen("RIENTRA"))
	# Stratega: le preparazioni in più.
	await _open(_of_class(4, "stratega"))
	await _acts(0, 1)
	_duel.on_fighter_picked(2)
	await _go_near()
	_check("Stratega: la chiusura dice che può crescere", _joined("fan").contains(_flat("+60%: è spiazzato, +180% se prepara un altro")), _joined("fan"))
	_check_places("Stratega, una preparazione")
	_duel.on_fighter_picked(3)
	await _go_near()
	while _hud.state.cursor != 2:
		_press(&"move_down")
	await _settle()
	_check("Stratega: chi prepara dice cosa rinforza", _joined("fan").contains(_flat("rinforza")), _joined("fan"))
	await _acts(3, 2)
	_duel.on_fighter_picked(1)
	await _go_near()
	_check("Stratega: due preparazioni", _joined("fan").contains(_flat("+180%: 2 preparazioni")), _joined("fan"))
	_check_places("Stratega, due preparazioni")
	_all_inside("Stratega, due preparazioni")
	await _check_class_notes()
	_orders_on(false)


# Le note più lunghe: ogni mossa di chi rientra, e col boss a terra.
func _check_class_notes() -> void:
	var files: PackedStringArray = PackedStringArray()
	_moves_in("res://data/moves", files)
	var bad: PackedStringArray = PackedStringArray()
	var told: int = 0
	for title: String in ["specialista", "cacciatore"]:
		for start: int in range(0, files.size(), 12):
			var setup: DuelSetup = _of_class(3, title)
			for i: int in 3:
				var some: Array[TechniqueData] = []
				for k: int in 4:
					if start + i * 4 + k < files.size():
						some.append(load(files[start + i * 4 + k]) as TechniqueData)
				setup.fighters[i].moves = some
			await _open(setup)
			if title == "specialista":
				await _whole_round()
			else:
				_floors_boss()
			for i: int in 3:
				_duel.on_fighter_picked(i)
				await _go_near()
				await _settle(20)
				for step: int in _hud.state.names.size():
					_press(&"move_down")
					await _settle(8)
					var row: int = _hud.state.cursor
					var note: String = _hud.state.note_text(row)
					told += int(note.contains("rientra: ") or note.contains("a terra: "))
					var tight: Array[Dictionary] = _hud.shown_texts("fan").filter(func(line: Dictionary) -> bool: return line.get("row", -1) == row and ((line["size"] as float) < SMALLEST or not _fan().row_rect(row).grow(6.0).encloses(line["rect"])))
					if (not note.is_empty() and not _joined("fan").contains(_flat(note))) or not tight.is_empty():
						bad.append("%s: %s %s" % [_hud.state.names[row], note, tight])
	# Stratega: ogni chiusura già aperta, che può ancora crescere.
	for path: String in files:
		var move: TechniqueData = load(path) as TechniqueData
		if move.duel == null or not move.duel.closes_with_companion():
			continue
		var setup: DuelSetup = _of_class(4, "stratega")
		setup.fighters[0].moves = [move] as Array[TechniqueData]
		await _open(setup)
		_duel._moves.prepared[1] = move.duel.opening
		_duel._acted[1] = 1
		# Doomlight vuole dei presagi: li ha la falena.
		if move.fulfils_omens:
			_duel._lines.hold(0, [(load("res://data/monsters/falena.tres") as MonsterData).duel_line, 3, 0, 0, 0])
		# E Lion's Tooth dei denti di leone.
		_duel._moves.flowers = 2
		_duel.on_fighter_picked(0)
		_duel._offer()
		await _go_near()
		while _hud.state.cursor != 1:
			_press(&"move_down")
		await _settle()
		var note: String = _hud.state.note_text(1)
		told += 1
		if not note.contains("se prepara un altro") or not _joined("fan").contains(_flat(note)):
			bad.append("%s: %s" % [move.display_name, note])
	_check("le note coi bonus di classe si leggono intere (%d)" % told, bad.is_empty() and told > 100, " | ".join(bad))


# Ogni mossa che prepara, con poco Focus e tante chiusure da aprire ("apre X e
# altre 5, ma poi mancano 35 Focus"): la frase si legge intera, senza coprirsi.
func _check_long_promises() -> void:
	var prepare: Array[TechniqueData] = []
	var closing: Array[TechniqueData] = []
	for folder: String in DirAccess.get_directories_at("res://data/moves"):
		for file: String in DirAccess.get_files_at("res://data/moves/" + folder):
			var move: TechniqueData = load("res://data/moves/%s/%s" % [folder, file]) as TechniqueData
			if move != null and move.duel != null and move.duel.role == DuelMoveData.Role.PREPARE:
				prepare.append(move)
			elif move != null and move.duel != null and move.duel.closes_with_companion():
				closing.append(move)
	closing.sort_custom(func(a: TechniqueData, b: TechniqueData) -> bool: return a.display_name.length() > b.display_name.length())
	var bad: PackedStringArray = PackedStringArray()
	var short: int = 0
	for from: int in range(0, prepare.size(), 6):
		var setup: DuelSetup = _squad(4)
		setup.focus = 41.0
		setup.fighters[0].moves = prepare.slice(from, from + 6)
		for i: int in range(1, 4):
			setup.fighters[i].moves = closing.slice((i - 1) * 6, i * 6)
		await _open(setup)
		_duel.on_fighter_picked(0)
		await _go_near()
		for row: int in range(1, setup.fighters[0].moves.size() + 1):
			while _hud.state.cursor != row:
				_press(&"move_down")
			await _settle()
			var note: String = _hud.state.note_text(row)
			short += int(note.contains("ma poi manc"))
			if not _joined("fan").contains(_flat(note)):
				bad.append("%s: %s" % [_hud.state.names[row], note])
			_apart("fan", _hud.state.names[row])
	_check("le promesse lunghe si leggono intere (%d dicono quanto Focus mancherà)" % short, bad.is_empty() and short > 5, " | ".join(bad))


# --- Gli ordini del domatore (docs/PIANO_ORDINI_DOMATORE.md, passo O2) ---

func _orders_on(on: bool) -> void:
	(load("res://data/config/duel.tres") as DuelConfig).orders = on


func _with_class(count: int, title: String, charge: float = 60.0) -> DuelSetup:
	var setup: DuelSetup = _squad(count)
	setup.tamer_class = load("res://data/classes/%s.tres" % title) as ClassData
	setup.focus = 75.0
	setup.all_out_charge = charge
	return setup


func _check_orders() -> void:
	_orders_on(true)
	var classes: PackedStringArray = PackedStringArray(["cacciatore", "specialista", "stratega"])
	for count: int in [1, 2, 3, 4]:
		var setup: DuelSetup = _with_class(count, classes[count - 2], 100.0)
		await _open(setup)
		var who: String = "ordini, %d mostri" % count
		_press(&"move_left")
		await _settle()
		_check("%s: A dal primo mostro va al domatore" % who, _hud.state.is_tamer_picked() and _hud.state.picks_who())
		for text: String in ["Domatore", str(count + 1), "3 azioni, un ordine a round", "scegli l'ordine", "ALL-OUT!"]:
			_reads("%s, generale" % who, text, "roster")
		_reads("%s: le azioni vicino al domatore" % who, "azioni", "squad")
		_check("%s: tre segni accesi" % who, _hud.state.actions_left == 3 and _hud.state.actions_total == 3)
		_hud.on_barrier_changed(37)
		_hud.on_shield_changed(true)
		await _settle(3)
		_reads("%s: la barriera si legge lo stesso" % who, "barriera 37", "squad")
		_all_inside("%s, con la barriera" % who)
		_apart("squad", "%s, con la barriera" % who)
		_hud.on_barrier_changed(0)
		_hud.on_shield_changed(false)
		for k: int in count:
			_reads("%s, generale: nome %d" % [who, k + 1], setup.fighters[k].monster.name_at(2), "roster")
		_all_inside(who)
		_apart("roster", who)
		for i: int in count + 1:
			while _hud.state.fighter != i:
				_press(&"move_right")
			await _settle()
			var label: String = "%s, generale, sul %d" % [who, i + 1]
			var rects: Dictionary[String, Rect2] = _hud.part_rects()
			_check("%s: i nomi sono nello schermo e non coprono gli occhi" % label, SCREEN.encloses(rects["roster"]) and not _covers_eyes(rects["roster"]), "%s, testa %s" % [rects["roster"], _head()])
			for part: String in ["squad", "meters", "chips", "boss"]:
				_check("%s: i nomi non toccano \"%s\"" % [label, part], not rects["roster"].intersects(rects[part]), "%s, %s" % [rects["roster"], rects[part]])
			for k: int in range(-1, count):
				var at: Vector2 = (_stage.get("_camera") as Camera3D).unproject_position(_stage.figure_of(k).middle())
				_check("%s: si vede %d" % [label, k], SCREEN.has_point(at) and not rects["roster"].has_point(at), str(at))
		await _go_near()
		_check("%s: la camera va dal domatore" % who, _stage.speaker() == DuelStage.TAMER and (_stage.get("_camera") as DuelCamera).aim().origin() == _stage.config.order_shot)
		# Nessuno sparisce quando si usa il domatore (Davide, 2026-12-23).
		var near: Dictionary[String, Rect2] = _hud.part_rects()
		for k: int in range(-1, count):
			var at: Vector2 = (_stage.get("_camera") as Camera3D).unproject_position(_stage.figure_of(k).middle())
			_check("%s: da vicino si vede %d" % [who, k], _stage.is_seen(k) and SCREEN.has_point(at) and not near["fan"].has_point(at), "%s, menu %s" % [at, near["fan"]])
		_check("%s: gli occhi del boss sono liberi" % who, near.values().all(func(rect: Rect2) -> bool: return not _covers_eyes(rect)), str(_head()))
		for text: String in ["Domatore", "che ordine dà?", "fai agire"]:
			_reads("%s, da vicino" % who, text, "name")
		_reads("%s: il tasto degli ordini" % who, "che ordine", "meters")
		await _check_order_rows(who)
		_check_places(who)
	await _check_order_flow()
	_orders_on(false)


# Ogni voce, col cursore sopra: cosa fa, cosa succederà o perché non si può.
func _check_order_rows(who: String) -> void:
	for row: int in _hud.state.names.size():
		while _hud.state.cursor != row:
			_press(&"move_down")
		await _settle(12)
		var order: DuelOrders.Row = _hud.state.order_rows[row]
		var label: String = "%s, %s" % [who, order.title]
		_reads("%s: nome" % label, order.title, "fan")
		_check("%s: la frase intera" % label, _joined("fan").contains(_flat(order.text)), _joined("fan"))
		if order.usable and order.order != null and not order.goes_back:
			_check("%s: cosa succederà" % label, _seen(order.effect if order.damage == 0 else str(order.damage), "fan"), order.effect)
		elif not order.usable:
			_reads("%s: perché no" % label, order.reason, "fan")
		_all_inside(label)
		_apart("fan", label)


func _check_order_flow() -> void:
	# Specialista con tre mostri: ordine attivo, cartellino, All-Out ancora pronto.
	await _open(_with_class(3, "specialista", 100.0))
	_reads("carica piena: Q lancia", "Q: LANCIA", "meters")
	_press(&"pick_4")
	_check("il numero dopo l'ultimo mostro va addosso al domatore", _hud.state.is_tamer_picked() and _hud.state.picks_what())
	_press(&"ui_cancel")
	_check("Esc: si torna a vedere tutti", _hud.state.picks_who())
	# Prima agisce un mostro: "Stesso elemento" passa il suo.
	_duel.on_fighter_picked(0)
	_duel.on_action_chosen(1)
	_wait_offer()
	_press(&"pick_4")
	_press(&"pick_2")
	await _settle(3)
	_check("dato l'ordine, il ventaglio non c'è più", _hud.shown_texts("fan").is_empty())
	_wait_offer()
	await _settle()
	_check("poi si sceglie ancora un mostro, nella vista generale", _hud.state.picks_who() and _hud.state.fighter == 1)
	_reads("l'ordine attivo si legge vicino al domatore", "Stesso elemento", "squad")
	_check("dopo un ordine Q resta promesso", _seen("Q: LANCIA"))
	_all_inside("ordine attivo")
	_press(&"move_left")
	await _settle()
	_check("il domatore si può ancora scegliere", _hud.state.is_tamer_picked())
	_reads("l'ultima azione, e l'ordine è dato", "1 azione, ordine dato", "roster")
	_apart("squad", "ordine attivo")
	_press(&"move_right")
	await _go_near()
	_reads("la mossa dice cosa le dà l'ordine", "ordine: gratis, +20%", "fan")
	await _check_rows("con l'ordine")
	_check_places("con l'ordine")
	# Quattro mostri: tre hanno agito e l'All-Out è pronto. Il quarto è fermo.
	await _open(_with_class(4, "stratega", 100.0))
	for k: int in 3:
		_duel.on_fighter_picked(k)
		_duel.on_action_chosen(0)
		_wait_offer()
	await _settle()
	_reads("il quarto non ha agito, e si dice perché è fermo", "azioni finite", "roster")
	_reads("gli altri sì", "ha agito", "roster")
	_check("e il quarto non è segnato come se avesse agito", not _hud.state.has_acted(3) and _hud.state.has_acted(2))
	_check("i tre segni sono spenti", _hud.state.actions_left == 0 and _hud.state.actions_total == 3)
	_all_inside("azioni finite")
	_apart("roster", "azioni finite")
	await _go_near()
	_reads("si può passare", "Passa al boss", "fan")
	await _check_order_rows("azioni finite")
	_check_places("azioni finite")
	# L'All-Out di mezzo lascia scegliere ancora.
	await _open(_with_class(4, "stratega", 100.0))
	_press(&"all_out")
	_wait_offer()
	await _settle()
	_check("dopo l'All-Out si sceglie ancora chi agisce, senza bande", _hud.state.picks_who() and _hud.bands() == 0.0 and _hud.state.actions_left == 3)
	await _check_pass_by_mistake()
	# I due mostri hanno finito e un'azione resta: tocca al domatore, che può passare.
	await _open(_with_class(2, "cacciatore"))
	for k: int in 2:
		_duel.on_fighter_picked(k)
		_duel.on_action_chosen(0)
		_wait_offer()
	await _settle()
	_check("finiti i mostri, il cursore è sul domatore", _hud.state.is_tamer_picked() and _hud.state.picks_who())
	await _go_near()
	_reads("si può passare", "Passa al boss", "fan")
	await _check_order_rows("mostri finiti")
	_check_places("mostri finiti")
	# Due a terra: si sceglie chi rialzare.
	await _open(_with_class(3, "specialista"))
	_duel._fighter_down[0] = 1
	_duel._fighter_down[2] = 1
	_hud.on_fighter_knocked_out(0)
	_hud.on_fighter_knocked_out(2)
	_duel._offer_orders()
	await _go_near()
	var rescue: int = _hud.state.names.find("Soccorri")
	_duel.on_action_chosen(rescue)
	await _settle()
	_reads("Soccorri: la domanda", "chi rialzi?", "name")
	_reads("Soccorri: con quanta vita", "si rialza con", "fan")
	_check_places("chi rialzi")
	_press(&"ui_cancel")
	_check("Esc: si torna agli ordini", _hud.state.is_tamer_picked() and not _hud.state.targeting and _hud.state.ordering)
	# L'elemento che passa può avere un nome lungo.
	_hud.on_order_active_changed("Stesso elemento: %s" % _longest_type().display_name)
	await _settle(3)
	_reads("Stesso elemento: quale", _longest_type().display_name, "squad")
	_all_inside("ordine col nome lungo")


# --- Le passive dei mostri (docs/PIANO_PASSIVE.md) ---

func _with_passive(count: int, names: PackedStringArray, effects: Array) -> DuelSetup:
	var setup: DuelSetup = _with_class(count, ["cacciatore", "specialista", "stratega"][maxi(count - 2, 0)])
	for k: int in names.size():
		var fighter: DuelFighter = setup.fighters[k].duplicate() as DuelFighter
		fighter.monster = load("res://data/monsters/%s.tres" % names[k]) as MonsterData
		fighter.stage = 3
		for passive: PassiveData in fighter.monster.all_passives():
			if passive.effect == effects[k]:
				fighter.passive = passive
		setup.fighters[k] = fighter
	return setup


func _check_passives() -> void:
	const Effect = PassiveData.Effect
	_orders_on(true)
	# Queste due passive vogliono un compagno: da soli non ci sono.
	for count: int in [2, 3, 4]:
		var who: String = "passive, %d mostri" % count
		await _open(_with_passive(count, ["medusa_ciclope", "talpa_geode"], [Effect.GUARDIAN_ANGEL, Effect.SHARED_BURROW]))
		_reads("%s: chi è protetto" % who, "protetto", "squad")
		await _go_near()
		_reads("%s: il nome della passiva" % who, "passiva: Angelo custode", "name")
		_check_places("%s, da vicino" % who)
		_press(&"ui_cancel")
		await _settle()
		# L'ordine in più.
		_press(&"move_left")
		await _settle()
		await _go_near()
		_reads("%s: fra gli ordini" % who, "Angelo custode", "fan")
		await _check_order_rows(who)
		_check_places("%s, ordini" % who)
		_press(StringName("pick_%d" % (_hud.state.names.find("Angelo custode") + 1)))
		await _settle()
		_reads("%s: la domanda" % who, "chi protegge?", "name")
		_press(&"pick_3")
		_wait_offer()
		await _settle()
		_check("%s: adesso protegge la talpa" % who, _hud.state.passive_tags.get(2, "") == "protetto" and not _hud.state.passive_tags.has(0), str(_hud.state.passive_tags))
		_reads("%s: e si legge" % who, "protetto", "squad")
		_apart("squad", "%s, protetta" % who)
		_check("%s: l'ordine del giro si può ancora dare" % who, not _hud.state.order_done)
		# Scavare in due.
		_duel.on_fighter_picked(1)
		await _settle()
		await _go_near()
		_press(StringName("pick_%d" % (_hud.state.names.find("Scava") + 1)))
		await _settle()
		_reads("%s: scavando" % who, "chi porta giù?", "name")
		for i: int in count:
			while _hud.state.targeting and _hud.state.cursor != i + 1:
				_press(&"move_down")
			await _settle(12 if i != 1 else SETTLE)
			_reads("%s: %d si legge" % [who, i + 1], "scende", "fan")
			# Come per le cure: la camera va su chi si guarda, quindi si misura sulla talpa.
			if i == 1:
				_check_places("%s, chi porta giù" % who)
		_press(&"ui_cancel")
		await _settle()
	# Le altre cose che si leggono: chi dorme, chi si è preso il giro, i colpi contati, i due segni.
	await _open(_with_passive(3, ["lemure", "furetto_mascherato", "colibri_vortice"], [Effect.SLEEPER, Effect.SOLO, Effect.STUBBORN]))
	_duel._passives._of(2).hits = 3
	_duel._passives.tell_tags()
	await _settle(3)
	_reads("puntiglio: si conta", "3 colpi su 6", "squad")
	_duel._passives._of(0).last_round = _duel._round - 1
	_duel._passives.tell_tags()
	_duel._offer()
	await _settle()
	_reads("chi dorme", "dorme", "squad")
	_check("e il perché", _hud.state.idle_reason(0) == "dorme", _hud.state.idle_reason(0))
	for time: int in 2:
		_duel.on_fighter_picked(1)
		_duel.on_action_chosen(0)
		_wait_offer()
	await _settle()
	_check("assolo: gli altri sanno perché", _hud.state.idle_reason(2) == "agisce solo un altro", _hud.state.idle_reason(2))
	_check_places("assolo")
	_all_inside("assolo")
	_hud.on_mark_changed(load("res://data/types/lightning.tres"))
	_hud.on_second_mark_changed(load("res://data/types/water.tres"))
	await _settle(3)
	_reads("i due segni", "Fulmine", "chips")
	_reads("i due segni insieme", "Acqua", "chips")
	_all_inside("due segni")
	for passive: PassiveData in _every_passive():
		_hud.on_passive_worked(0, passive, "impigliato: attacco −30%")
		await _settle(2)
		for box: Rect2 in _hud.popup_rects():
			_check("l'avviso di %s sta nello schermo" % passive.display_name, SCREEN.encloses(box), str(box))
		await _settle(8)
	_orders_on(false)


# --- I frutti dell'attacco base ---

# La squadra, coi frutti names (maturi) mangiati dal primo.
func _with_fruits(count: int, names: Array, monster: String = "") -> DuelSetup:
	var setup: DuelSetup = _with_class(count, ["cacciatore", "specialista", "stratega"][maxi(count - 2, 0)])
	var fighter: DuelFighter = setup.fighters[0].duplicate() as DuelFighter
	if monster != "":
		fighter.monster = load("res://data/monsters/%s.tres" % monster)
	fighter.stage = 3
	fighter.life = -1.0
	fighter.fruits = []
	for name: String in names:
		fighter.fruits.append(load("res://data/fruits/%s.tres" % name))
	fighter.ripe = fighter.fruits.duplicate()
	setup.fighters[0] = fighter
	return setup


# Le frasi più lunghe che tre frutti possono scrivere sulla carta dell'attacco base.
const LONG_FRUITS: Array = [["cocomerone", "pomodorosso", "boomerancia"], ["uvalanga", "fichiodi", "susinferno"], ["orbitangerino", "pomodorosso", "cocomerone"], ["mirtilotto", "ciliegemelle", "concedro"], ["avvocado", "fantasmango", "mangostanco"], ["kumquattro", "trottoliva", "carambolata"], ["pompelmotore", "fragolosa", "pesca_grossa"], ["dattilografo", "ventananas", "avvocado"],
	["nocciolo_duro", "ribrezzo", "inchiodurian"], ["limalimone", "tamarapido", "dominespola"], ["lamponembo", "melagranata", "corazzucca"], ["semelone", "succhiamora", "scivolanana"], ["trapera", "coccolpo", "fiacco_india"], ["melontano", "camamelonte", "macedonia"]]
## Quello che esce dalla Macedonia matura: le due frasi più lunghe.
const LONG_SURPRISES: Array = ["trapera", "nocciolo_duro"]


func _check_fruits() -> void:
	_orders_on(true)
	# --part=k/n ne fa una parte: insieme, in quattro, ci stanno in un minuto.
	var part_of: PackedStringArray = PackedStringArray(["1", "1"])
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--part="):
			part_of = option.trim_prefix("--part=").split("/")
	for case: int in range(part_of[0].to_int() - 1, LONG_FRUITS.size() * 4, part_of[1].to_int()):
		for count: int in [case % 4 + 1]:
			var names: Array = LONG_FRUITS[case / 4]
			var who: String = "%s, %d mostri" % [", ".join(names), count]
			await _open(_with_fruits(count, names))
			# Col boss messo male e il mostro ferito scrivono tutto quello che possono.
			_duel._states.apply(TypeData.ElementState.WEAKENED)
			_duel._down = names.has("coccolpo")
			if names.has("succhiamora"):
				_duel._life[0] *= 0.5
			if names.has("macedonia"):
				_duel._fruits._surprises[_duel._setup.fighters[0]] = LONG_SURPRISES.map(func(name: String) -> FruitData: return load("res://data/fruits/%s.tres" % name))
			_duel._offer()
			await _settle(3)
			await _go_near()
			while _hud.state.cursor != 1:
				_press(&"move_down")
			await _settle()
			_reads("%s, voce non scelta" % who, "frutti", "fan")
			_check_places("%s, voce non scelta" % who)
			while _hud.state.cursor != 0:
				_press(&"move_up")
			await _settle()
			for part: String in _duel._fruits.note(0).split(" · "):
				_reads(who, part, "fan")
			_check_places(who)
			_all_inside(who)
	if part_of[0] != part_of[1]:
		_orders_on(false)
		return
	# Quello che hanno fatto al boss si legge nei suoi foglietti.
	await _open(_with_fruits(3, ["nocciolo_duro", "inchiodurian"]))
	_duel._fruits._tally(0).attacks = 1
	_duel._fruits.struck(0, 10, true)
	await _settle(3)
	_reads("Nocciolo duro", "2 colpi in meno", "chips")
	_reads("Inchiodurian", "attacca solo Ciclomeda", "chips")
	_all_inside("i foglietti dei frutti")
	# Chi scrive sulla carta anche la meccanica della sua linea.
	for monster: String in ["talpa_geode", "lumaca_felce", "lemure", "tartaruga_cyborg", "tasso_occhi"]:
		await _open(_with_fruits(3, LONG_FRUITS[0], monster))
		await _go_near()
		while _hud.state.cursor != 0:
			_press(&"move_up")
		await _settle()
		for part: String in _duel._fruits.note(0).split(" · "):
			_reads(monster, part, "fan")
		_check_places(monster)
		_all_inside(monster)
	_hud.on_fruit_worked(0, load("res://data/fruits/pomodorosso.tres"), "bruciatura")
	await _settle(2)
	_all_inside("l'avviso di un frutto")
	_orders_on(false)


func _every_passive() -> Array[PassiveData]:
	var out: Array[PassiveData] = []
	for file: String in RosterLines.files():
		out.append_array((load("res://data/monsters/%s.tres" % file) as MonsterData).all_passives())
	return out


# --- Il cambio con la riserva (docs/PIANO_CAMBIO_DUELLO.md) ---

const BENCHED: PackedStringArray = ["talpa_geode", "colibri_vortice"]


func _with_bench(count: int) -> DuelSetup:
	var setup: DuelSetup = _with_class(count, ["cacciatore", "specialista", "stratega"][maxi(count - 2, 0)])
	var bench: Array[DuelFighter] = []
	for file: String in BENCHED:
		var fighter: DuelFighter = SQUAD.fighters[0].duplicate() as DuelFighter
		fighter.monster = load("res://data/monsters/%s.tres" % file) as MonsterData
		fighter.stage = 3
		bench.append(fighter)
	setup.reserve = bench
	return setup


# Le mosse a due scheletri: chi entra dopo Hit and Run, chi è affilato, la fiamma che aspetta e il filo teso.
func _check_mixed() -> void:
	_orders_on(true)
	# Fiamma e lama passano da un compagno: da soli li guarda _check_alone.
	for count: int in [2, 3, 4]:
		var who: String = "due scheletri, %d mostri" % count
		var setup: DuelSetup = _with_bench(count)
		var moves: Array[TechniqueData] = []
		for file: String in ["body/hit_and_run", "metal/whetstone", "fire/pass_the_torch", "lightning/live_wire"]:
			moves.append(load("res://data/moves/%s.tres" % file) as TechniqueData)
		for fighter: DuelFighter in setup.fighters:
			fighter.moves = moves
		await _open(setup)
		await _go_near()
		await _check_rows(who)
		var both: Array[String] = [setup.reserve[0].monster.name_at(2), setup.reserve[1].monster.name_at(2)]
		var actor: int = _hud.state.fighter
		_press(&"pick_2")
		await _settle()
		_reads("%s: Hit and Run chiede chi entra" % who, "chi entra?", "name")
		_check("%s: i due della riserva e Indietro" % who, _hud.state.names == PackedStringArray([both[0], both[1], "Indietro"]), str(_hud.state.names))
		await _check_order_rows("%s, chi entra" % who)
		_check_places("%s, chi entra" % who)
		_press(&"ui_cancel")
		await _settle()
		_check("%s: Esc torna alle sue mosse" % who, _hud.state.fighter == actor and not _hud.state.ordering and _hud.state.names.has("Hit and Run"), str(_hud.state.names))
		_press(&"pick_3")
		await _settle()
		_reads("%s: Whetstone chiede su chi" % who, "su chi?", "name")
		_press(StringName("pick_%d" % ((actor + 1) % count + 2)))
		_wait_offer()
		await _settle()
		_reads("%s: chi è affilato" % who, "affilato", "squad")
		_apart("squad", "%s, affilato" % who)
		_reads("%s: la riserva resta scritta" % who, both[0], "bench")
		await _go_near()
		_press(&"pick_4")
		_wait_offer()
		await _settle()
		_reads("%s: la fiamma aspetta un compagno" % who, "il prossimo compagno lascia", "chips")
		_check_places("%s, fiamma" % who)
		_apart("chips", "%s, fiamma" % who)
	await _check_mixed_two()


# La seconda serie: le voci con e senza quello che chiedono, "su chi?", e cosa resta in attesa.
func _check_mixed_two() -> void:
	for count: int in [2, 3, 4]:
		for files: Array in [["water/flash_flood", "nature/nectar_theft", "metal/shrapnel", "lightning/jump_start"], ["earth/mud_pack", "air/crosswind", "corruption/scapegoat", "fire/backdraft"], ["body/chomp", "earth/boulder_toss", "body/battering_ram", "body/eye_beam"]]:
			var who: String = "%s e compagne, %d mostri" % [(files[0] as String).get_file(), count]
			var setup: DuelSetup = _with_bench(count)
			var moves: Array[TechniqueData] = []
			for file: String in files:
				moves.append(load("res://data/moves/%s.tres" % file) as TechniqueData)
			for fighter: DuelFighter in setup.fighters:
				fighter.moves = moves
				fighter.life = fighter.max_life * 0.5
			await _open(setup)
			await _go_near()
			await _check_rows(who)
			for state: int in [TypeData.ElementState.WEAKENED, TypeData.ElementState.ARMOR_BROKEN, TypeData.ElementState.CHARGED, TypeData.ElementState.UNBALANCED, TypeData.ElementState.SLOW]:
				_duel._states.apply(state, 3 if state == TypeData.ElementState.CHARGED else 1)
			_duel._emit_states()
			_duel._offer()
			await _settle()
			await _check_rows("%s, con gli stati" % who)
			_check_places("%s, con gli stati" % who)
			_apart("chips", "%s, con gli stati" % who)
			if files[0] == "water/flash_flood":
				_press(&"pick_2")
				_wait_offer()
				await _settle()
				_reads("%s: la pozza" % who, "il segno torna", "chips")
				await _go_near()
				_press(&"pick_3")
				_wait_offer()
				await _settle()
				_reads("%s: il nettare" % who, "la prossima mossa di un compagno", "chips")
				_check_places("%s, in attesa" % who)
				_apart("chips", "%s, in attesa" % who)
			elif files[0] == "earth/mud_pack":
				var actor: int = _hud.state.fighter
				var mate: int = (actor + 1) % count
				_press(&"pick_4")
				await _settle()
				_reads("%s: Scapegoat chiede su chi" % who, "su chi?", "name")
				for title: String in _hud.state.names:
					_reads("%s, su chi" % who, title, "fan")
				_apart("fan", "%s, su chi" % who)
				_apart("name", "%s, su chi" % who)
				_check("%s, su chi: il ventaglio è nello schermo e non copre gli occhi del boss" % who, SCREEN.encloses(_hud.part_rects()["fan"]) and not _covers_eyes(_hud.part_rects()["fan"]))
				# La telecamera va sul compagno col cursore: è lui che si deve vedere.
				var eyed: Vector2 = (_stage.get("_camera") as Camera3D).unproject_position(_stage.figure_of(mate).middle())
				_check("%s, su chi: chi si sceglie si vede" % who, SCREEN.has_point(eyed) and not _hud.part_rects()["fan"].has_point(eyed), str(eyed))
				_press(&"ui_cancel")
				await _settle()
				_press(&"pick_2")
				await _settle()
				_reads("%s: anche Mud Pack" % who, "su chi?", "name")
				_press(StringName("pick_%d" % (mate + 2)))
				_wait_offer()
				await _settle()
				_reads("%s: la crosta aspetta" % who, "prossimo attacco −", "chips")
				_check_places("%s, crosta" % who)
				_apart("chips", "%s, crosta" % who)


# La riserva sta nello schermo, si legge, e non tocca niente: nemmeno i tasti in basso.
func _check_bench(who: String, bench: Array[String]) -> void:
	var area: Rect2 = _hud.part_rects()["bench"]
	_check("%s: la riserva è nello schermo" % who, SCREEN.encloses(area) and area.size.x > 0.0, str(area))
	_reads(who, "Riserva", "bench")
	for title: String in bench:
		_reads("%s: chi c'è in riserva" % who, title, "bench")
	for part: String in ["squad", "fan", "name", "roster", "boss", "chips"]:
		_check("%s: la riserva non tocca \"%s\"" % [who, part], not area.intersects(_hud.part_rects()[part]), "%s, %s" % [area, _hud.part_rects()[part]])
	for line: Dictionary in _hud.shown_texts("meters"):
		_check("%s: la riserva non tocca \"%s\"" % [who, line["text"]], not area.intersects(line["rect"]), "%s, %s" % [area, line["rect"]])
	_apart("bench", who)
	_all_inside(who)


func _check_swaps() -> void:
	_orders_on(true)
	await _open(_with_class(3, "specialista"))
	_check("senza riserva non c'è niente da leggere", _hud.shown_texts("bench").is_empty() and not _hud.part_rects()["bench"].has_area())
	for count: int in [1, 2, 3, 4]:
		var setup: DuelSetup = _with_bench(count)
		await _open(setup)
		var who: String = "cambio, %d mostri" % count
		var comer: MonsterData = setup.reserve[1].monster
		var both: Array[String] = [setup.reserve[0].monster.name_at(2), comer.name_at(2)]
		_check_bench("%s, dall'inizio" % who, both)
		_reads("%s: la vita di chi è in riserva" % who, "%d / %d" % [roundi(_duel._bench.seats[1].life), roundi(_duel._bench.seats[1].max_life)], "bench")
		_press(&"move_left")
		await _settle()
		await _go_near()
		_reads("%s: fra gli ordini" % who, "Cambia", "fan")
		await _check_order_rows(who)
		_check_places(who)
		_check_bench("%s, scegliendo l'ordine" % who, both)
		# Chi entra?
		_press(StringName("pick_%d" % (_hud.state.names.find("Cambia") + 1)))
		await _settle()
		_reads("%s: la prima domanda" % who, "chi entra?", "name")
		_reads("%s: il tasto" % who, "chi entra", "meters")
		_check("%s: due mostri e Indietro" % who, _hud.state.names == PackedStringArray([both[0], both[1], "Indietro"]), str(_hud.state.names))
		_check("%s: ognuno del suo colore" % who, _hud.state.row_color(0) == ElectricUi.vivid(setup.reserve[0].monster.primary_type.color) and _hud.state.row_color(1) == ElectricUi.vivid(comer.primary_type.color))
		await _check_order_rows("%s, chi entra" % who)
		_check_places("%s, chi entra" % who)
		_check_bench("%s, chi entra" % who, both)
		_press(&"ui_cancel")
		await _settle()
		_check("%s: Esc torna agli ordini, da vicino" % who, _hud.state.names.has("Cambia") and _hud.state.picks_what() and _hud.state.ordering and not _hud.state.asks_who_enters())
		# Al posto di chi?
		_press(StringName("pick_%d" % (_hud.state.names.find("Cambia") + 1)))
		await _settle()
		_press(&"pick_2")
		await _settle()
		_reads("%s: la seconda domanda" % who, "al posto di chi?", "name")
		_reads("%s: chi entra resta scritto" % who, comer.name_at(2), "name")
		_check("%s: in riserva è acceso chi entra" % who, _hud.state.entering_seat() == 1)
		for i: int in count:
			while _hud.state.targeting and _hud.state.cursor != i + 1:
				_press(&"move_down")
			await _settle(12)
			_reads("%s: %d torna in riserva" % [who, i + 1], "torna in riserva", "fan")
			_check("%s, al posto di %d: non si parla di rialzarsi" % [who, i + 1], not _seen("si rialza", "fan"))
		_check_places("%s, al posto di chi" % who)
		_check_bench("%s, al posto di chi" % who, both)
		_press(&"ui_cancel")
		await _settle()
		_check("%s: Esc torna indietro" % who, not _hud.state.targeting and _hud.state.ordering)
		# Si fa: la casella dell'ultimo è di chi entra, e non trema come per un colpo.
		var last: int = count - 1
		var leaver: String = _hud.state.fighter_name(last)
		_hud.on_fighter_shield_changed(last, true)
		_duel._life[last] = _duel._max_life[last]
		_duel.fighter_life_changed.emit(last, _duel._life[last], _duel._max_life[last])
		_duel._bench.seats[1].life = 10.0
		if not _hud.state.asks_who_enters():
			_press(StringName("pick_%d" % (_hud.state.names.find("Cambia") + 1)))
			await _settle(6)
		_press(&"pick_2")
		await _settle(6)
		_press(StringName("pick_%d" % (last + 2)))
		_wait_offer()
		var shaken: Array = (_hud.get("_parts")["squad"] as DuelSquadStrip).get("_shake")
		_check("%s: la casella non trema" % who, is_zero_approx(shaken[last]), str(shaken))
		await _settle()
		_check("%s: la casella è di chi è entrato" % who, _hud.state.fighter_name(last) == comer.name_at(2) and not _hud.state.shielded.has(last), _hud.state.fighter_name(last))
		_reads("%s: il suo nome nella squadra" % who, comer.name_at(2), "squad")
		_reads("%s: la sua vita nella squadra" % who, "10 / ", "squad")
		_check("%s: può agire subito, e si parte da lui" % who, _hud.state.picks_who() and _hud.state.fighter == last)
		_check_bench("%s, fatto" % who, [both[0], leaver])
		_apart("squad", "%s, fatto" % who)
		await _go_near()
		await _check_rows("%s, le mosse di chi è entrato" % who)
		_check_places("%s, le mosse di chi è entrato" % who)
	# Se ne può entrare uno solo la prima domanda non c'è: si chiede subito al posto di chi.
	var tired: DuelSetup = _with_bench(3)
	tired.reserve[0].life = 0.0
	await _open(tired)
	_reads("in riserva a terra", "a terra", "bench")
	_press(&"move_left")
	await _settle()
	await _go_near()
	_press(StringName("pick_%d" % (_hud.state.names.find("Cambia") + 1)))
	await _settle()
	_reads("uno solo può entrare: si chiede al posto di chi", "al posto di chi?", "name")
	_reads("e si legge chi entra", tired.reserve[1].monster.name_at(2), "name")
	_check_places("uno a terra in riserva")
	_press(&"ui_cancel")
	await _settle()
	_check("Esc torna agli ordini", _hud.state.names.has("Cambia") and _hud.state.picks_what() and not _hud.state.targeting)
	await _check_order_rows("uno a terra in riserva")
	_check_bench("uno a terra in riserva", [tired.reserve[0].monster.name_at(2)] as Array[String])
	_orders_on(false)


# Finché un mostro può agire il giro non si butta via premendo due volte lo
# stesso tasto: "Passa al boss" va scelto apposta.
func _check_pass_by_mistake() -> void:
	for count: int in [1, 2, 3, 4]:
		var who: String = "%d mostri, tasti premuti due volte" % count
		await _open(_with_class(count, ["cacciatore", "specialista", "stratega"][maxi(count - 2, 0)]))
		# Focus pieno, nessuno a terra, carica a metà: per lo Stratega nessun ordine serve.
		_duel._focus = _duel._focus_max
		_duel.on_fighter_picked(count)
		await _go_near()
		_check("%s: il cursore non parte da \"Passa al boss\"" % who, _hud.state.order_rows[_hud.state.cursor].order != null, _hud.state.names[_hud.state.cursor])
		var last: int = _hud.state.names.size() - 1
		_press(DuelHud.PICK_ACTIONS[last])
		_check("%s: il numero ci porta solo il cursore" % who, _hud.state.cursor == last and _hud.state.side == DuelSystem.Side.PLAYER and _duel._actions_left == 3)
		_press(&"ui_cancel")
		_press(&"focus_accept")
		await _settle(3)
	# Dato un ordine, si torna dal domatore: Invio non passa.
	await _open(_with_class(3, "stratega"))
	_duel._focus = 40.0
	_duel.on_fighter_picked(3)
	_duel.on_action_chosen(_hud.state.names.find("Concentrati"))
	_wait_offer()
	_duel.on_fighter_picked(3)
	await _go_near()
	_press(&"focus_accept")
	_check("ordine già dato: Invio dal domatore non butta il giro", _hud.state.side == DuelSystem.Side.PLAYER and _duel._actions_left == 2, "%d" % _duel._actions_left)
	# Scelto apposta, si passa.
	for k: int in _hud.state.names.size() - 1 - _hud.state.cursor:
		_press(&"move_down")
	_press(&"focus_accept")
	_check("scelto apposta con Invio, si passa al boss", _hud.state.side == DuelSystem.Side.BOSS)


# --- I cimeli (mappa delle zone, DuelRelics) ---

# Tutti i cimeli insieme, dopo un intervento: è la carta con più scritte.
func _with_relics(count: int) -> DuelSetup:
	var setup: DuelSetup = _with_class(count, ["cacciatore", "specialista", "stratega"][maxi(count - 2, 0)], 100.0)
	setup.relics = []
	for file: String in DirAccess.get_files_at("res://data/zones_spike"):
		if file.begins_with("relic_"):
			setup.relics.append(load("res://data/zones_spike/" + file.trim_suffix(".remap")))
	return setup


func _check_relics() -> void:
	_orders_on(true)
	for count: int in [1, 2, 3, 4]:
		await _open(_with_relics(count))
		var who: String = "cimeli, %d mostri" % count
		_duel._relics._strong = true
		_duel._relics._moves_done = mini(count, 3) - 1
		_duel._relics._rung = true
		_duel._actor = 0
		_duel._offer()
		await _go_near()
		_press(&"move_down")
		await _settle()
		_reads("%s: la carta dice cosa cambia" % who, "cimelio: gratis, +40%, si ripete" if count > 1 else "cimelio: gratis, +40%", "fan")
		await _check_rows(who)
		_check_places(who)
		_all_inside(who)
		_duel.relic_worked.emit(load("res://data/zones_spike/relic_mortar.tres"), "prova")
		_hud.state.setup.boss_bare_to = load("res://data/types/metal.tres")
		_hud.state.setup.boss_stays_calm = true
		_hud.state.sleepy = true
		_hud._changed()
		await _settle()
		for note: String in ["dorme: salta un turno", "non resiste a Metallo", "senza collera"]:
			_reads("%s: vene spezzate" % who, note, "chips")
		_all_inside("%s: vene spezzate" % who)
		_check("%s: l'avviso si legge" % who, _hud._popups.any(func(popup: Dictionary) -> bool: return popup["text"] == "Mortaio d'ossidiana: prova"))
		_duel.boss_shaken.emit(2)
		_check("%s: quanto è già scosso si legge" % who, _hud._popups.any(func(popup: Dictionary) -> bool: return popup["text"] == "GIÀ SCOSSO: Squilibrio +2"))
	_orders_on(false)


# Il Padrone: i foglietti dicono quando sarà buio (la domanda nel mirino è in test_duel_help).
func _check_dark(who: String) -> void:
	_duel._round = 2
	_duel._rule.emit()
	await _settle(60)
	for note: String in _duel._rule.notes():
		_reads("%s: il buio sul foglietto" % who, note, "chips")
	_all_inside("%s: buio" % who)
	_check_places("%s: buio" % who)


# La regola di ogni boss (docs/PIANO_BOSS_SORTEGGIO.md): foglietti, carta, avviso.
func _check_rules() -> void:
	var before: BossData = DuelGate.practice_boss
	_orders_on(true)
	for boss: String in ["lombrico", "squalo", "sfinge", "padrone", "coro"]:
		DuelGate.practice_boss = (load("res://data/bosses/%s.tres" % boss) as BossData).duplicate() as BossData
		for count: int in [1, 2, 3, 4]:
			await _open(_squad(count))
			var who: String = "%s, %d mostri" % [boss, count]
			_hud._changed()
			await _settle()
			for note: String in _duel._rule.notes():
				_reads("%s: la sua regola" % who, note, "chips")
			_all_inside(who)
			_check_places(who)
			match boss:
				"lombrico":
					_duel._rule.charge = 3
					_duel._rule.emit()
					await _settle()
					_reads("%s: carico" % who, "CARICO: colpirà tutti", "chips")
					_all_inside("%s: carico" % who)
					_hud.on_fighter_swept(count - 1, 12)
					_check("%s: quanto prende ognuno" % who, _hud._popups.any(func(popup: Dictionary) -> bool: return popup["text"] == "-12"))
				"squalo":
					_duel._rule.stuck_round = _duel._round
					_duel._rule.emit()
					await _settle()
					_reads("%s: piantato" % who, "PIANTATO: un attacco in meno", "chips")
				"sfinge", "coro":
					await _go_near()
					for choice: int in range(1, _hud.state.names.size()):
						if _hud.state.elements[choice] != null:
							_duel._rule.riddle = _hud.state.elements[choice]
							_duel._offer()
							for k: int in choice:
								_press(&"move_down")
							break
					await _settle()
					_reads("%s: la carta giusta lo dice" % who, "enigma +1", "fan")
					_all_inside("%s: enigma" % who)
				"padrone":
					await _check_dark(who)
			_duel.boss_rule_worked.emit(DuelBossRule.Event.FULL, "prova", null)
			_check("%s: l'avviso si legge" % who, _hud._popups.any(func(popup: Dictionary) -> bool: return popup["text"] == "prova"))
	_orders_on(false)
	DuelGate.practice_boss = before


# --- I momenti (passo 3) ---

func _check_moments() -> void:
	await _open(_squad(3))
	var names: PackedStringArray = PackedStringArray()
	for i: int in 3:
		names.append(_hud.state.fighter_name(i))
	# Una mossa qualunque: la schermata se ne va tutta, e intanto la vita persa aspetta.
	_check("prima della mossa è tutto al suo posto", _hud.is_home())
	_duel.on_action_chosen(0)
	await _settle(40)
	_check("mentre la mossa si gioca la schermata è via", _hud.is_away(), str(_hud.state.gone))
	_check("mentre la mossa si gioca il ventaglio e il nome non ci sono", _hud.shown_texts("fan").is_empty() and _hud.shown_texts("name").is_empty())
	for part: String in ["chips", "banner"]:
		_check("mentre la mossa si gioca \"%s\" non c'è" % part, _hud.shown_texts(part).is_empty())
	_check("mentre la mossa si gioca niente Focus e All-Out", not _seen("Focus") and not _seen("All-Out"))
	for part: String in ["boss", "squad", "meters", "eye"]:
		_check("mentre la mossa si gioca \"%s\" non si legge" % part, _hud.shown_texts(part).is_empty(), _joined(part))
	_check("la mossa di un mostro: morbida, senza bande", not _hud.state.blades and _hud.bands() == 0.0, str(_hud.bands()))
	_hud.on_fighter_life_changed(1, 20.0, 90.0)
	_check("i tasti delle voci, a ventaglio chiuso, non lanciano niente", _picks_nothing())
	# Tocca al prossimo: torna tutto, e solo allora si vede chi ha perso vita.
	_wait_offer()
	var strip: DuelSquadStrip = _hud.get("_parts")["squad"]
	var early: bool = false
	for k: int in 200:
		early = early or strip.gone() > 0.0 and strip.get("_shake")[1] > 0.0
		if _hud.is_home():
			break
		await get_tree().process_frame
	_check("alla scelta dopo la schermata è tornata", _hud.is_home(), str(_hud.state.gone))
	_check("la casella di chi è stato colpito trema quando è tornata, non prima", strip.get("_shake")[1] > 0.0 and not early)
	_check("e la vita persa si vede calare", strip.get("_trail")[1] > 20.0 / 90.0 + 0.05, str(strip.get("_trail")))
	await _settle()
	for part: String in ["boss", "squad", "meters", "banner"]:
		_check("poi \"%s\" è dov'era" % part, (_hud.get("_parts")[part] as Control).position == Vector2.ZERO and not _hud.shown_texts(part).is_empty())
	_reads("poi tornano i nomi", names[1], "roster")
	await _go_near()
	_reads("e da vicino il ventaglio", _hud.state.names[0], "fan")
	_reads("e il Focus", "Focus", "meters")
	# Dopo un attacco del boss il titolo dell'allarme non torna.
	_hud.on_alarm_changed(true, true)
	_hud._send_away(true, true)
	_hud.on_alarm_changed(false, false)
	var red: DuelBanner = _hud.get("_parts")["banner"]
	await _settle(40)
	_check("quando ci si difende: a lame, con le bande", _hud.is_away() and _hud.state.blades and _hud.bands() == 1.0, str(_hud.state.gone))
	_check("mentre se ne va il titolo resta quello dell'allarme", red.get("_leaves_red"))
	_hud.on_boss_attack_finished()
	_check("e al ritorno non c'è più", not red.get("_leaves_red"))
	await _settle(80)
	_check("e torna tutto al suo posto, senza bande", _hud.is_home() and _hud.bands() == 0.0 and _hud.get("_parts").values().all(func(part: DuelHudPart) -> bool: return part.leave_slot < 0 or part.position == Vector2.ZERO), "%s, bande %.1f, %s" % [_hud.state.gone, _hud.bands(), _hud.get("_parts").values().map(func(part: DuelHudPart) -> Vector2: return part.position)])
	# Una mossa che chiude: le bande, fino alla scelta dopo.
	_hud.on_choice_marks_offered(PackedInt32Array([-1, 2, 1, 0, 0]), PackedByteArray([0, 1, 0, 0, 0]))
	_duel.on_action_chosen(1)
	await _settle()
	_check("una mossa che chiude: bande", _hud.bands() == 1.0, str(_hud.bands()))
	# Le scritte del colpo salgono, ma non finiscono sulla targa del boss.
	await _settle(90)  # quelle del colpo di prima se ne vanno
	_hud.on_anchors_changed(Vector2(0.61, 0.2), Vector2(0.3, 0.5))
	_hud.on_action_resolved(0, 1, null, 28, 1)
	_hud.on_move_closed(0, 1, "CHIUDE! x2 sul boss a terra")
	for k: int in 6:
		await _settle(10)
		var written: Array[Rect2] = _hud.popup_rects()
		for a: int in written.size():
			_check("la scritta %d non copre la targa (%d)" % [a + 1, k], not written[a].intersects(_hud.part_rects()["boss"]) and SCREEN.encloses(written[a]), str(written[a]))
			for b: int in range(a + 1, written.size()):
				_check("le scritte %d e %d non si coprono (%d)" % [a + 1, b + 1, k], not written[a].intersects(written[b]), "%s %s" % [written[a], written[b]])
	_wait_offer()
	await _settle()
	_check("alla scelta dopo le bande non ci sono più", _hud.bands() == 0.0, str(_hud.bands()))
	_hud.on_counter_resolved(0, null, 40, 0)
	await _settle()
	_check("contrattacco: bande", _hud.bands() == 1.0)
	_hud.on_boss_target_changed(-1)
	await _settle()
	_check("l'attacco dopo comincia senza bande", _hud.bands() == 0.0)
	# All-Out, e R prima che sia finito: si ricomincia puliti.
	_hud.on_shield_changed(true)
	_hud.on_mark_changed(_longest_type())
	_hud.on_fighter_knocked_out(1)
	_hud.on_all_out_resolved(300)
	await _settle()
	_check("All-Out: bande, e il ventaglio sparisce", _hud.bands() == 1.0 and _hud.shown_texts("fan").is_empty() and _hud.shown_texts("roster").is_empty())
	_duel.start(_squad(3))
	await _settle()
	_check("R a metà: niente bande", _hud.bands() == 0.0)
	_check("R a metà: niente scudo, segno o KO di prima", not _seen("annulla un colpo") and not _seen("segno") and not _seen("KO"))
	_reads("R a metà: i nomi ci sono", names[0], "roster")
	# Il turno del boss, giocato davvero.
	for k: int in 3:
		_duel.on_action_chosen(0)
		_wait_offer()
	for k: int in 4000:
		if _hud.state.attack_name != "":
			break
		_duel.advance(STEP)
	await _settle()
	_reads("turno del boss: nome dell'attacco", _hud.state.attack_name, "banner")
	_reads("turno del boss: Focus", "Focus", "meters")
	_check("turno del boss: nessuno risulta \"ha agito\"", not _seen("ha agito", "squad"))
	await _check_stale()
	# Fine: niente ventaglio, tasti per ricominciare e uscire.
	_hud.on_duel_ended(true)
	await _settle()
	_reads("fine: ricomincia", "ricomincia", "meters")
	_check("fine: niente ventaglio né turno", _hud.shown_texts("fan").is_empty() and _hud.shown_texts("banner").is_empty())


# Fra un turno e l'altro non resta scritto quello del turno prima.
func _check_stale() -> void:
	# Cade nel suo turno, mentre attacca: si rialza al prossimo, e attacca.
	_hud.on_boss_target_changed(1)
	_hud.on_boss_downed(true)
	_hud.on_turn_changed(DuelSystem.Side.PLAYER, 5)
	_hud.on_who_can_act_changed(PackedByteArray([0, 0, 0]), 2)
	await _settle(3)
	_reads("chi ha agito si legge", "ha agito", "squad")
	_hud.on_turn_changed(DuelSystem.Side.BOSS, 5)
	await _settle(3)
	_check("caduto nel suo turno: non si dice che salta il prossimo", not _seen("salta il turno"))
	_check("comincia il turno del boss: ancora nessun bersaglio", not _seen("bersaglio", "squad"))
	_hud.on_boss_downed(false)
	_hud.on_boss_target_changed(-1)
	_hud.on_boss_attack_started(_duel.boss.attacks[0], 0)
	await _settle(3)
	_reads("il domatore è il bersaglio", "bersaglio", "squad")
	_hud.on_boss_attack_skipped()
	await _settle(3)
	_check("attacco perso: nessun bersaglio", not _seen("bersaglio", "squad"))
	_hud.on_turn_changed(DuelSystem.Side.PLAYER, 6)
	await _settle(3)
	_check("comincia il tuo turno: nessuno risulta aver già agito", not _seen("ha agito", "squad"))
	_check("comincia il tuo turno: nessuno è ancora di turno", _hud.state.fighter == -1)
	# Cade nel turno del giocatore: il prossimo lo salta davvero.
	_hud.on_boss_downed(true)
	_hud.on_turn_changed(DuelSystem.Side.BOSS, 6)
	await _settle(3)
	_reads("caduto nel tuo turno: salta il suo", "salta il turno")


func _wait_offer() -> void:
	_offer = []
	for k: int in 400:
		if not _offer.is_empty() or _hud.state.side == DuelSystem.Side.BOSS:
			return
		_duel.advance(STEP)


func _picks_nothing() -> bool:
	var chosen: Array[int] = []
	var note: Callable = func(choice: int) -> void: chosen.append(choice)
	_hud.action_chosen.connect(note)
	_press(&"pick_1")
	_press(&"focus_accept")
	_hud.action_chosen.disconnect(note)
	return chosen.is_empty()


# --- Aiuti ---

func _fill_all() -> void:
	_fill_squad()
	_fill_boss()


func _fill_squad() -> void:
	_hud.on_fighter_shield_changed(0, true)
	_hud.on_fighter_dug(1, true)
	_hud.on_choices_offered.callv(_offer)
	_hud.on_fighter_knocked_out(2)
	_hud.on_who_can_act_changed(PackedByteArray([0, 1, 0, 1]), 1)
	_hud.on_shield_changed(true)
	_hud.on_barrier_changed(37)
	_hud.on_boost_changed(true)
	_hud.on_focus_changed(63.0, 120.0)
	_hud.on_all_out_changed(100.0, 100.0)
	_hud.on_stagger_changed(2, 7)


func _fill_boss() -> void:
	_hud.on_boss_downed(true)
	_hud.on_mark_changed(_longest_type())
	_hud.on_boss_status_changed(true, 2, true)
	_hud.on_linger_changed(3)
	_hud.on_boss_states_changed(STATES)
	_hud.on_waiting_changed(WAITING)


func _fan() -> DuelFan:
	return _hud.get_node(^"Fan") as DuelFan


func _press(action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	_hud._unhandled_input(event)


# Le scritte di un pezzo di fila, senza spazi: così una nota andata a capo si
# riconosce intera.
func _joined(part: String) -> String:
	var out: String = ""
	for line: Dictionary in _hud.shown_texts(part):
		out += _flat(line["text"])
	return out


func _has_note(row: int) -> bool:
	var note: String = _flat(_hud.state.note_text(row))
	return note.is_empty() or _joined("fan").contains(note)


func _flat(text: String) -> String:
	return text.replace(" ", "")


# Vero se la scritta si legge, in un pezzo o in tutta la schermata.
func _seen(what: String, part: String = "") -> bool:
	for line: Dictionary in _hud.shown_texts(part):
		if (line["text"] as String).contains(what):
			return true
	return false


func _reads(label: String, what: String, part: String = "") -> void:
	var lines: PackedStringArray = PackedStringArray()
	for line: Dictionary in _hud.shown_texts(part):
		lines.append(line["text"])
	_check("si legge: %s (\"%s\")" % [label, what], _seen(what, part), " | ".join(lines))


# Ogni scritta è dentro lo schermo e abbastanza grande.
func _all_inside(when: String) -> void:
	var wrong: PackedStringArray = PackedStringArray()
	for line: Dictionary in _hud.shown_texts():
		if not SCREEN.encloses(line["rect"]) or (line["size"] as float) < SMALLEST:
			wrong.append("%s %s a %.0f" % [line["text"], line["rect"], line["size"]])
	_check("%s: tutte le scritte sono nello schermo e leggibili" % when, wrong.is_empty() and not _hud.shown_texts().is_empty(), " | ".join(wrong))


# Vero se il rettangolo tocca la testa del boss (la metà alta del suo disegno,
# dove stanno gli occhi), con la camera com'è adesso.
func _covers_eyes(rect: Rect2) -> bool:
	return _head().any(func(eye: Rect2) -> bool: return rect.intersects(eye))


func _head() -> Array[Rect2]:
	var boss: DuelFigure = _stage.boss_figure()
	var side: Vector2 = (boss.mesh as QuadMesh).size
	var out: Array[Rect2] = []
	for box: Rect2 in _stage.eyes_boxes():
		var a: Vector2 = _stage.camera().unproject_position(boss.global_transform * Vector3(side.x * (box.position.x - 0.5), side.y * (0.5 - box.position.y), 0.0))
		var b: Vector2 = _stage.camera().unproject_position(boss.global_transform * Vector3(side.x * (box.end.x - 0.5), side.y * (0.5 - box.end.y), 0.0))
		out.append(Rect2(a, b - a).abs())
	return out


func _longest_type() -> TypeData:
	return load("res://data/types/corruption.tres") as TypeData


# Un momento della schermata, fotografato: scelta con 2, 3 o 4 mostri, sei voci,
# "su chi?", boss pieno di stati, turno del boss, mossa che chiude.
func _save(file: String) -> void:
	RenderingServer.render_loop_enabled = true
	for k: int in 2:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(file)
	RenderingServer.render_loop_enabled = false


func _take_shots(moment: String, file: String) -> void:
	_taking = true
	if moment.begins_with("relic"):
		_orders_on(true)
		await _open(_with_relics(moment.right(1).to_int()))
		_duel._relics._strong = true
		_duel._relics._moves_done = mini(moment.right(1).to_int(), 3) - 1
		_duel._relics._rung = true
		_duel._actor = 0
		_duel._offer()
		await _go_near()
		_press(&"move_down")
		await _settle()
		_hud.on_relic_worked(load("res://data/zones_spike/relic_glass.tres"), "scoppia due volte")
		_hud.on_relic_worked(load("res://data/zones_spike/relic_strings.tres"), "+15 Focus")
		await _settle(12)
		get_viewport().get_texture().get_image().save_png(file)
		return
	if moment.begins_with("rule") or moment.begins_with("stuck"):
		# La regola del boss scritto con --boss=: la scelta, o piantato.
		await _open(_squad(moment.right(1).to_int()))
		if _duel._rule.riddle != null:
			_duel._rule.riddle = _duel._choice_element(_duel._setup.fighters[0], 1)
			_duel._rule.emit()
			_duel._offer()
			await _go_near()
			_press(&"move_down")
		if _duel._rule._is(BossRuleData.Kind.DARK):
			_duel._round = 2
			_duel._rule.emit()
			_duel._emit_threat()
		await _settle(60)
		if moment.begins_with("stuck"):
			_duel._rule.attack_over(true)
			await _settle(60)
		await _save(file)
		return
	if moment.begins_with("prep") or moment.begins_with("open"):
		# prep3: la carta di chi prepara; open3: quella che un compagno ha aperto.
		RenderingServer.render_loop_enabled = false
		_orders_on(true)
		await _open(_with_openings(moment.right(1).to_int()))
		_duel.on_fighter_picked(0)
		if moment.begins_with("open"):
			await _acts(0, 1)
			_duel.on_fighter_picked(1)
		await _settle(60)
		await _go_near()
		await _settle(60)
		await _save(file)
		return
	if moment.begins_with("riddle"):
		# riddle3: la carta di Gatekeeper da vicino; riddlewide3: la vista generale.
		RenderingServer.render_loop_enabled = false
		_orders_on(true)
		await _open(_with_sphinx(moment.right(1).to_int(), true))
		if not moment.begins_with("riddlewide"):
			_duel.on_fighter_picked(0)
			await _go_near()
			_press(&"move_down")
		await _settle(60)
		await _save(file)
		return
	if moment.begins_with("lock"):
		# lock3: la carta di una mossa con due incastri; lockpop3: la scritta quando scatta.
		RenderingServer.render_loop_enabled = false
		_orders_on(true)
		var locked: DuelSetup = _squad(moment.right(1).to_int())
		locked.fighters[0].moves = [load("res://data/moves/body/battering_ram.tres"), load("res://data/moves/common/riparo.tres"), load("res://data/moves/nature/spore_burst.tres"), load("res://data/moves/water/hot_spring.tres")] as Array[TechniqueData]
		await _open(locked)
		for state: int in [1, 3, 4, 7]:
			_duel._states.apply(state, 1)
		_duel._emit_states()
		_duel._offer()
		await _go_near()
		while _hud.state.cursor != 1:
			_press(&"move_down")
			await _settle(3)
		await _settle(60)
		if moment.begins_with("lockpop"):
			_duel.interlock_worked.emit(_duel.config.interlocks.list[0])
			await _settle(14)
		await _save(file)
		return
	if moment.begins_with("react"):
		# react3: la carta di una mossa che fa reazione; reactdouble3: con due segni;
		# reactpop3: la scritta quando scatta. --reaction=N sceglie quale (da 0).
		RenderingServer.render_loop_enabled = false
		_orders_on(true)
		await _open(_squad(moment.right(1).to_int()))
		await _go_near()
		var which: DuelReactionData = _wordiest()
		for arg: String in OS.get_cmdline_user_args():
			if arg.begins_with("--reaction="):
				which = _duel.config.reactions.list[arg.trim_prefix("--reaction=").to_int()]
		_give_reaction(which)
		if moment.begins_with("reactdouble"):
			_hud.on_choice_reactions_offered(_doubled_cards())
		await _settle(60)
		if moment.begins_with("reactpop"):
			_duel.reaction_worked.emit(which, which.told, false)
			await _settle(14)
		await _save(file)
		return
	if moment.begins_with("fruit"):
		# fruit1 … fruit4: la carta dell'attacco base di chi ha mangiato tre frutti.
		_orders_on(true)
		await _open(_with_fruits(moment.right(1).to_int(), LONG_FRUITS[0]))
		await _go_near()
		while _hud.state.cursor != 0:
			_press(&"move_up")
		await _settle(60)
		get_viewport().get_texture().get_image().save_png(file)
		return
	if moment.begins_with("pas"):
		# pasnear, pasdig, pasguard, passolo e il numero di mostri.
		await _take_passive(moment.left(-1), moment.right(1).to_int())
		get_viewport().get_texture().get_image().save_png(file)
		return
	if moment.begins_with("class"):
		# class2: Cacciatore col boss a terra; class3 e class3near: Specialista, chi
		# rientra; class4: Stratega, due preparazioni.
		RenderingServer.render_loop_enabled = false
		_orders_on(true)
		var count: int = moment.substr(5, 1).to_int()
		await _open(_of_class(count, ["cacciatore", "specialista", "stratega"][maxi(count - 2, 0)]))
		if count == 2:
			_floors_boss()
		elif count == 3:
			await _acts(0, 1)
			await _whole_round()
			_duel.on_fighter_picked(1)
		else:
			await _acts(0, 1)
			await _acts(3, 2)
			_duel.on_fighter_picked(1)
		await _settle(60)
		if moment != "class3":
			await _go_near()
			await _settle(60)
		await _save(file)
		return
	if moment.begins_with("stats"):
		# Il duello di prova (tasto B), coi mostri veri del suo livello: il primo da vicino.
		var many: int = moment.right(1).to_int()
		var tamer: ClassData = load("res://data/classes/%s.tres" % ["cacciatore", "specialista", "stratega"][many - 2])
		await _open((load("res://data/duel/prova_classi.tres") as DuelSetup).for_class(tamer).grown(load("res://data/config/monster_stats_wide.tres")))
		_hud.on_stagger_part_changed(0.5)
		_duel.on_fighter_picked(1)
		await _go_near()
		if moment.begins_with("statsbase"):
			while _hud.state.cursor != 0:
				_press(&"move_down")
				await _settle(3)
		await _settle(60)
		await _save(file)
		return
	if moment.begins_with("bolt"):
		# Il fulmine del Parafulmine: subito, dal disegno al danno.
		var struck: DuelSetup = _squad(moment.right(1).to_int())
		var rod: RelicData = load("res://data/zones_spike/relic_rod.tres")
		struck.relics = [rod]
		await _open(struck)
		await _settle(60)
		_stage.on_bolt_incoming(rod.element)
		await _settle(16)
		_duel._fall_bolt(rod)
		await _settle(8)
		get_viewport().get_texture().get_image().save_png(file)
		return
	if moment.begins_with("vein") or moment.begins_with("sleep"):
		# Le vene spezzate della brughiera: i foglietti, e il turno che salta.
		var setup: DuelSetup = _squad(moment.right(1).to_int())
		setup.boss_bare_to = load("res://data/types/metal.tres")
		setup.boss_stays_calm = true
		setup.boss_sleeps = true
		await _open(setup)
		if moment.begins_with("sleep"):
			_duel.waits_for_scene = true
			_duel.set_process(true)
			_duel._end_player_turn()
			for k: int in 120:
				await get_tree().process_frame
				if _hud.state.sleeping:
					break
			for k: int in 8:
				await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(file)
		return
	if moment.begins_with("o"):
		await _take_order(moment, file)
		return
	await _open(_squad(clampi(moment.right(1).to_int(), 1, 4) if moment.begins_with("pick") or moment.begins_with("wide") else 4))
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--who="):
			_duel.on_fighter_picked(arg.trim_prefix("--who=").to_int())
	if moment not in ["boss", "close"] and not moment.begins_with("wide"):
		await _go_near()
	_duel.set_process(true)
	_duel.waits_for_scene = true
	match moment:
		"six":
			_give_six()
		"who":
			_hud.on_tamer_hp_changed(40, 100)
			_hud.on_support_targets_offered(0, 4, PackedStringArray(["Domatore", "Ciclomeda", "Fioretto", "Fortezzuga (KO)", "Lampuro", "Indietro"]), PackedByteArray([1, 1, 0, 1, 1, 1]))
		"full":
			_fill_all()
		"boss":
			_duel.set_process(false)
			_hud.on_turn_changed(DuelSystem.Side.BOSS, 2)
			_stage.on_side_changed(DuelSystem.Side.BOSS, 2)
			_stage.on_boss_target_changed(1)
			_hud.on_boss_target_changed(1)
			_stage.on_boss_preparing(null, 0)
			await _settle(20)
			_hud.on_boss_attack_started(_duel.boss.attacks[0], 0)
			_stage.on_hit_incoming(0, 2.0, Color.RED)
		"close":
			_hud.on_choice_marks_offered(PackedInt32Array([-1, 2, 1, 0, 0]), PackedByteArray([0, 1, 0, 0, 0]))
			_duel.on_action_chosen(1)
			_hud.on_move_closed(0, 1, "CHIUDE! x2 sul boss a terra")
	await _settle(16)
	get_viewport().get_texture().get_image().save_png(file)


func _take_passive(what: String, count: int) -> void:
	const Effect = PassiveData.Effect
	_orders_on(true)
	if what == "passolo":
		await _open(_with_passive(count, ["lemure", "furetto_mascherato", "colibri_vortice"].slice(0, count), [Effect.SLEEPER, Effect.SOLO, Effect.STUBBORN]))
		_duel._passives._of(0).last_round = _duel._round - 1
		_hud.on_mark_changed(load("res://data/types/lightning.tres"))
		_hud.on_second_mark_changed(load("res://data/types/water.tres"))
		for time: int in 2:
			_duel.on_fighter_picked(1)
			_duel.on_action_chosen(0)
			_wait_offer()
		await _settle(20)
		return
	await _open(_with_passive(count, ["medusa_ciclope", "talpa_geode"], [Effect.GUARDIAN_ANGEL, Effect.SHARED_BURROW]))
	_duel.on_fighter_picked({"pasnear": 0, "pasdig": 1, "pasguard": count}[what])
	await _settle(60)
	await _go_near()
	if what != "pasnear":
		_duel.on_action_chosen(_hud.state.names.find("Scava" if what == "pasdig" else "Angelo custode"))
	await _settle(60)


func _take_order(moment: String, file: String) -> void:
	_orders_on(true)
	var count: int = moment.right(1).to_int()
	await _open(_with_class(count, ["cacciatore", "specialista", "stratega"][maxi(count - 2, 0)], 100.0 if count == 3 and moment != "olast3" else 60.0))
	match moment.left(-1):
		"olast":
			for k: int in count:
				_duel.on_fighter_picked(k)
				_duel.on_action_chosen(0)
				_wait_offer()
		"oboost":
			_duel.on_fighter_picked(count)
			_duel.on_action_chosen(1)
			_wait_offer()
			for k: int in count - 1:
				_duel.on_fighter_picked(k)
				_duel.on_action_chosen(1)
				_wait_offer()
		"ogive":
			_duel.waits_for_scene = true
			_duel.set_process(true)
			_duel.on_fighter_picked(count)
			await _settle(60)
			await _go_near()
			await _settle(60)
			_duel.on_action_chosen(1)
			await _settle(20)
			get_viewport().get_texture().get_image().save_png(file)
			return
		"oswap", "oswho":
			await _open(_with_bench(count))
			_duel.on_fighter_picked(count)
			await _settle(60)
			await _go_near()
			_duel.on_action_chosen(_hud.state.names.find("Cambia"))
			await _settle(60)
			if moment.begins_with("oswho"):
				_duel.on_action_chosen(1)
				await _settle(60)
			get_viewport().get_texture().get_image().save_png(file)
			return
		"orescue":
			for k: int in [0, 2]:
				_duel._fighter_down[k] = 1
				_hud.on_fighter_knocked_out(k)
				_stage.on_fighter_knocked_out(k)
			_duel._offer_orders()
			_duel.on_action_chosen(3)
		_:
			_duel.on_fighter_picked(count)
	if moment.begins_with("owide"):
		await _settle(90)
	else:
		await _settle(60)
		await _go_near()
	await _settle(40)
	get_viewport().get_texture().get_image().save_png(file)


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if ok or detail == "" else " — " + detail.left(400)])


# --- Squadre vere (S6) ---

# --only=real --setup=<file.tres>,...: squadre salvate da test_zones_autoplay con
# --save-setup, con cimeli, vene, livelli e boss di quella partita. Un round intero: ogni
# carta di ogni mostro si legge, anche dopo che gli altri hanno agito. --shots=<cartella>.
func _check_real() -> void:
	var files: PackedStringArray = PackedStringArray()
	var folder: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--setup="):
			files = arg.trim_prefix("--setup=").split(",")
		if arg.begins_with("--shots="):
			folder = arg.trim_prefix("--shots=")
	if files.is_empty():
		return
	_orders_on(true)
	if not folder.is_empty():
		RenderingServer.render_loop_enabled = false
	for file: String in files:
		var called: String = file.get_file().get_basename()
		var setup: DuelSetup = load(file) as DuelSetup
		if DuelGate.practice_boss != null:
			setup.boss = DuelGate.practice_boss
		await _open(setup)
		_all_inside("%s, vista generale" % called)
		if not folder.is_empty():
			await _save("%s/%s_tutti.png" % [folder, called])
		for k: int in setup.fighters.size():
			if not _duel._can_act(k):
				continue
			_duel.on_fighter_picked(k)
			await _settle()
			await _go_near()
			var who: String = "%s, %s" % [called, setup.fighters[k].monster.name_at(setup.fighters[k].stage - 1)]
			await _check_rows(who)
			# Col boss steso (dopo il gigante) il riquadro della testa è molto più largo dei suoi
			# occhi e finisce sotto il ventaglio: lì si guarda la foto.
			if not _duel._down:
				_check_places(who)
			if not folder.is_empty():
				await _save("%s/%s_%d.png" % [folder, called, k])
			_duel.on_action_chosen(1 if _hud.state.is_usable(1) else 0)
			_wait_offer()
			await _settle()
	_orders_on(false)
