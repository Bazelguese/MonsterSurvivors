extends Node3D
## Prova della schermata e della scena degli interventi (docs/PIANO_INTERVENTI.md,
## passo N2), col duello vero: si legge tutto quello che serve per scegliere chi
## interviene, con 1, 2, 3 e 4 mostri e con tutte e 90 le mosse; l'occhio "nel
## mirino", l'attacco speciale, i due anelli sul domatore; un duello intero coi tasti.
##   tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/test_duel_help.tscn -- --quit-at-end
## --only=read|saved|guard|defences|dark|moves|scene|ring|whole ne fa un pezzo. Le scene mossa per mossa sono
## in test_duel_help_scenes.tscn.
## Con --moment=help1|help2|help3|help4|guard1-4|guardfull4|stats3|def2-4|deftwice3|defboth4|defopen4|defafter4|defhit3|tamer|many|eye|warn|special|stand|hit|sweep|swept|dark1-4|cover1-4 --shot=<file>
## fotografa quel momento (serve lo schermo: xvfb-run).

const DUEL_SCENE: PackedScene = preload("res://scenes/boss_duel.tscn")
const CONFIG: DuelConfig = preload("res://data/config/duel.tres")
const CONFIG_HUD: DuelHudConfig = preload("res://data/config/duel_hud.tres")
const SCREEN: Rect2 = Rect2(0.0, 0.0, 1920.0, 1080.0)
const SETTLE: int = 45
const SMALLEST: float = 14.0
const MONSTERS: PackedStringArray = ["medusa_ciclope", "furetto_mascherato", "tartaruga_cyborg", "lemure"]
const MOVES: Array[Array] = [
	["water/bubble_guard", "water/rogue_wave", "water/ebb_tide", "water/water_jet"],
	["fire/powder_keg", "fire/flare", "fire/flame_lance", "fire/wildfire"],
	["body/battering_ram", "metal/hedgehog", "metal/caltrops", "metal/ironclad"],
	["lightning/overclock", "lightning/quick_charge", "corruption/shadow_brood", "lightning/skybolt"],
]

var _scene: Node3D
var _duel: DuelSystem
var _stage: DuelStage
var _hud: DuelHud
var _rows: Array[DuelInterventions.Row] = []
var _helper: int = -1
var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	CONFIG.set(&"interventions", true)
	# Gli ordini del domatore li prova test_duel_orders.
	CONFIG.set(&"orders", false)
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	var moment: String = "help3"
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--moment="):
			moment = arg.trim_prefix("--moment=")
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
		if arg.begins_with("--shot="):
			await _take_shot(moment, arg.trim_prefix("--shot="))
			get_tree().quit()
			return
	for part: Array in [["read", _check_reading], ["saved", _check_saved], ["guard", _check_guard], ["stats", _check_stats], ["interlocks", _check_interlocks], ["defences", _check_defences], ["dark", _check_dark], ["moves", _check_all_moves], ["scene", _check_scene], ["ring", _check_rings], ["whole", _check_whole]]:
		if only.is_empty() or only == part[0]:
			await (part[1] as Callable).call()
	print("Interventi in scena: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


# --- Si legge tutto ---

# La planaria: la carta dice che resta in piedi coi suoi pezzi, e che un compagno che cade si rialza (Innesto).
func _check_saved() -> void:
	for count: int in [1, 2, 3, 4]:
		for stands: bool in [true, false]:
			if count == 1 and not stands:
				# Innesto vuole un compagno.
				continue
			var who: String = "planaria, %d mostri, %s" % [count, "sta per cadere" if stands else "cade un compagno"]
			var setup: DuelSetup = _squad(count)
			setup.fighters[0].monster = load("res://data/monsters/planaria.tres")
			setup.fighters[0].stage = 3
			setup.fighters[0].passive = load("res://data/passives/innesto.tres")
			await _open(setup)
			_duel._lines.gain(0, 5)
			_duel._life[0 if stands else 1] = 1.0
			# Il primo attacco va su chi sta per cadere.
			_duel._moves.taunt_by = 0 if stands else 1
			_duel._moves.taunt = DuelMoveEffect.new()
			_duel._moves.taunt.amount = 1.0
			_duel._end_player_turn()
			if not await _to_help():
				_check("%s: il boss attacca" % who, false)
				continue
			var end: DuelInterventions.Outcome = _rows[0].outcome
			_check("%s: la previsione lo sa" % who, end.shed.has(1) if stands else end.regrows == 1, "%s %s %d" % [end.shed, end.falls, end.regrows])
			while _hud.state.cursor != 0:
				_press(&"move_down")
			await _settle(12)
			_reads("%s: si legge" % who, "%s %s" % [_hud.state.fighter_name(0 if stands else 1), "resta in piedi" if stands else "si rialza a fine turno"], "fan")
			await _check_rows(who)

func _check_reading() -> void:
	for count: int in [1, 2, 3, 4]:
		await _open(_squad(count))
		var who: String = "%d mostri" % count
		_check("%s: nel tuo turno l'occhio è sopra chi è nel mirino" % who, _eye().size.x > 0.0 and SCREEN.encloses(_eye()), str(_eye()))
		_check("%s: l'occhio non copre quelli del boss" % who, not _on_boss_eyes(_eye()), "%s %s" % [_eye(), _eyes_now()])
		_reads("%s: nel mirino" % who, "nel mirino", "squad")
		var aimed: int = _hud.state.threat - 1
		if count > 1:
			# Da vicino a un altro: l'occhio passa nella casella di chi è nel mirino.
			_press(&"focus_accept")
			while _hud.state.fighter == aimed:
				_press(&"move_right")
			await _settle()
			var strip: DuelSquadStrip = _hud.get_node(^"Squad") as DuelSquadStrip
			_check("%s: da vicino a un altro l'occhio non è nella scena" % who, _eye().size.x == 0.0 and not _hud.state.threat_in_view)
			_check("%s: l'occhio è nella casella giusta" % who, range(count + 1).all(func(i: int) -> bool: return strip.shows_eye(i) == (i == _hud.state.threat)))
			_press(&"ui_cancel")
			await _settle()
			_check("%s: con Esc torna nella scena" % who, _eye().size.x > 0.0 and not strip.shows_eye(_hud.state.threat))
		# I colpi della squadra possono spostare il mirino: vale l'ultimo che il gioco ha detto.
		var told: Array[int] = [aimed + 1]
		_duel.threat_changed.connect(func(at: int) -> void:
			if at >= 0 and _hud.state.side == DuelSystem.Side.PLAYER:
				told[0] = at)
		await _to_help()
		aimed = told[0] - 1
		_check("%s: il boss attacca chi era nel mirino" % who, _hud.state.target == aimed, "%d %d" % [_hud.state.target, aimed])
		_check("%s: nel turno del boss l'occhio non c'è più" % who, _eye().size.x == 0.0)
		_reads("%s: il nome dell'attacco" % who, _duel.get("_attack").display_name, "banner")
		_reads("%s: chi attacca" % who, _duel.boss.title().to_upper(), "banner")
		_reads("%s: che attacca" % who, "ATTACCA!", "banner")
		_reads("%s: la domanda" % who, "CHI LO FERMA?", "call")
		_check("%s: niente Focus né All-Out, qui non servono" % who, not _seen("Focus", "meters") and not _seen("All-Out", "meters"))
		_reads("%s: quanti colpi e su chi" % who, "su %s" % _hud.state.fighter_name(aimed), "banner")
		_reads("%s: il bersaglio" % who, "bersaglio", "squad")
		for key: String in ["A / D", "W / S", "INVIO", "2-5", "chi interviene", "incassa"].filter(func(told: String) -> bool: return count > 1 or told not in ["A / D", "chi interviene"]):
			_reads("%s: tasto %s" % [who, key], key, "meters")
		_check("%s: niente parata né schivata" % who, not _seen("parata") and not _seen("schivata") and not _seen("SPAZIO"))
		var left: Array[bool] = [false]
		_hud.exit_requested.connect(func() -> void: left[0] = true)
		_press(&"ui_cancel")
		_check("%s: Esc mentre si interviene non esce dal duello" % who, not left[0] and _hud.state.helping and not _seen("ESC", "meters"))
		for i: int in count:
			_reads("%s, tocca al %d: il suo nome" % [who, i + 1], _hud.state.fighter_name(_hud.state.fighter), "name")
			_reads("%s, tocca al %d: la domanda" % [who, i + 1], "interviene?", "name")
			if count > 1:
				_reads("%s, tocca al %d: chi altro" % [who, i + 1], "fai intervenire", "name")
			await _check_rows("%s, tocca al %d" % [who, i + 1])
			_press(&"move_right")
			await _settle()
		# Interviene: si legge chi è già intervenuto, al prossimo attacco.
		var helper: int = _hud.state.fighter
		_press(&"pick_2")
		await _settle(5)
		_check("%s: scelto, il ventaglio si chiude" % who, _hud.shown_texts("fan").is_empty() and not _hud.state.helping)
		_reads("%s: è intervenuto" % who, "è intervenuto", "squad")
		_check("%s: è intervenuto chi doveva" % who, _hud.state.has_helped(helper))
		if await _to_help():
			_check("%s: al secondo attacco lui non c'è più" % who, _hud.state.fighter != helper)
			# Se intanto è andato a terra, lì c'è scritto KO.
			_reads("%s: e si legge ancora" % who, "KO" if _hud.state.knocked.has(helper) else "è intervenuto", "squad")
	# Le mosse che servono solo ad attaccare restano nel menu, spente, e dicono
	# perché; chi ha solo quelle non viene chiamato (passo N7).
	var plain: DuelSetup = _squad(3)
	for i: int in 3:
		var kept: Array[TechniqueData] = [load("res://data/moves/fire/flare.tres"), load("res://data/moves/fire/hot_breath.tres")]
		if i > 0:
			kept.append(load("res://data/moves/fire/blaze_trail.tres"))
		plain.fighters[i].moves = kept
	await _open(plain)
	await _to_help()
	_check("solo mosse d'attacco: non viene chiamato", Array(_hud.state.can_act) == [0, 1, 1])
	for row: int in range(1, _rows.size()):
		while _hud.state.cursor != row:
			_press(&"move_down")
		await _settle(12)
		_check("%s: %s" % [_hud.state.names[row], "si usa anche in difesa" if row == 3 else "non si usa in difesa, e resta spenta"], _rows[row].usable == (row == 3), _rows[row].reason)
		_read_card(_hud.state.names[row], row)
		if row < 3:
			_reads("%s: il motivo" % _hud.state.names[row], "non in difesa", "fan")
	# L'attacco speciale si annuncia.
	await _open(_squad(3))
	_duel.special_warned.emit(_duel.boss.special, true)
	await _settle(4)
	var takes: bool = _hud.state.held
	_reads("speciale: si carica", "TIENE IL DOMATORE" if takes else "SI CARICA: %s" % _duel.boss.special.display_name, "chips")
	_reads("speciale: su chi, e come toglierlo", "poi morde · atterralo e lo lascia" if takes else "sul domatore · atterralo e lo perde", "chips")
	_all_inside("speciale")
	_duel.special_warned.emit(_duel.boss.special, false)
	await _settle(4)
	_check("speciale passato: non si legge più", not _seen("SI CARICA") and not _seen("TIENE IL DOMATORE"))
	# Gli scudi che assorbono.
	_duel.soak_changed.emit(0, 25)
	_duel.soak_changed.emit(2, 17)
	await _settle(4)
	_reads("scudo del domatore", "scudo 25", "squad")
	_reads("scudo di un mostro", "scudo 17", "squad")
	_all_inside("scudi")


# Il buio del Padrone: ogni voce dice fra quanto e quanto si perde, le caselle quanto perde ognuno se è
# lui; poi chi coprire.
func _to_dark(count: int) -> void:
	DuelGate.practice_boss = load("res://data/bosses/padrone.tres")
	await _open(_squad(count))
	DuelGate.practice_boss = null
	_duel._round = 2
	_duel._rule.emit()
	_duel._emit_threat()
	await _settle()


func _go_dark() -> void:
	_duel._end_player_turn()
	await _to_help()


func _check_dark() -> void:
	for count: int in [1, 2, 3, 4]:
		await _to_dark(count)
		var who: String = "buio, %d mostri" % count
		# Prima, nel turno del giocatore: al posto dell'occhio una domanda a testa.
		var asks: int = 0
		var tags: int = 0
		for line: Dictionary in _hud.shown_texts("squad"):
			asks += int(line["text"] == "?")
			tags += int(line["text"] == "nel mirino?")
		_check("%s: nel mirino una domanda a testa" % who, asks == count + 1 and tags == asks and _eye().size.x == 0.0, "%d %d" % [asks, tags])
		for note: String in _duel._rule.notes():
			_reads("%s: il foglietto" % who, note, "chips")
		_all_inside(who)
		await _go_dark()
		_check("%s: è buio" % who, _hud.state.dark and not _rows[0].outcome.cases.is_empty())
		_reads("%s: non si sa su chi" % who, "non si vede su chi", "banner")
		_reads("%s: la domanda" % who, "CHI LO FERMA?", "call")
		_reads("%s: il riquadro" % who, "?", "prey")
		_reads("%s: il riquadro" % who, "su chi?", "prey")
		for i: int in count:
			for step: int in _hud.state.names.size():
				_press(&"move_down")
				await _settle(12)
				await _read_dark("%s, tocca al %d, %s" % [who, i + 1, _hud.state.names[_hud.state.cursor]])
			_press(&"move_right")
			await _settle(SETTLE * 2)
		var move: String = _hud.state.names[1]
		_press(&"pick_2")
		await _settle()
		_reads("%s: chi coprire" % who, "CHI COPRI?", "call")
		_reads("%s: con che mossa" % who, "con %s" % move, "call")
		_reads("%s: come tornare indietro" % who, "indietro", "meters")
		_check("%s: e non si cambia mostro" % who, not _seen("A / D"))
		_check("%s: tutti, e indietro" % who, _hud.state.names.size() == count + 2 and _hud.state.names[-1] == "Indietro", str(_hud.state.names))
		for step: int in _hud.state.names.size():
			_press(&"move_down")
			await _settle(12)
			await _read_dark("%s, copre %s" % [who, _hud.state.names[_hud.state.cursor]])
		_press(&"ui_cancel")
		await _settle()
		_check("%s: con Esc si torna alle mosse" % who, not _hud.state.covering and _hud.state.helping and _hud.state.names[1] == move)


func _read_dark(label: String) -> void:
	var state: DuelHudState = _hud.state
	var row: int = state.cursor
	_read_card(label, row)
	_check("%s: la carta avverte se poi si sceglie chi coprire" % label, _seen(DuelFan.ASKS, "fan") == _rows[row].asks)
	var end: DuelInterventions.Outcome = _rows[row].outcome
	for target: int in end.losses:
		if end.losses[target] > 0 and not end.falls.has(target):
			_reads("%s: la perdita di %s" % [label, state.target_name(target)], ("se punta qui −%d" if not end.cases.is_empty() else "−%d") % end.losses[target], "squad")
	if not end.cases.is_empty() and state.dark_span(end).y > 0:
		_reads("%s: il riquadro dice quanto" % label, "−%d" % state.dark_span(end).y, "prey")
	if _rows[row].cover >= 0:
		_reads("%s: il riquadro dice chi" % label, "se punta %s" % state.target_name(_rows[row].cover), "prey")
	_all_inside(label)
	_check_places(label)


# La guardia (docs/PIANO_CLASSI.md, sezione 2): chi ha già agito aiuta a metà, e
# si legge accanto al nome, sulla carta e nelle caselle. Tutto giocato coi tasti.
func _check_guard() -> void:
	CONFIG.set(&"orders", true)
	# La guardia si legge confrontando chi ha agito con chi no: da soli la guarda _check_guard_alone.
	for count: int in [2, 3, 4]:
		var who: String = "guardia, %d mostri" % count
		await _open(_squad(count))
		# Agisce solo il primo, poi si passa al boss.
		_press(&"focus_accept")
		await _settle()
		_press(&"pick_1")
		await _to_choice()
		_duel.on_fighter_picked(count)
		if _hud.state.picks_who():
			_press(&"focus_accept")
		await _settle()
		var rows: Array[DuelOrders.Row] = _hud.state.order_rows
		_check("%s: \"Passa al boss\" dice cosa ci si guadagna" % who, rows[-1].text.contains("Chi è rimasto fermo aiuta a forza piena"), rows[-1].text)
		while _hud.state.cursor != rows.size() - 1:
			_press(&"move_down")
		await _settle()
		_check("%s: e si legge intero" % who, _joined().contains(rows[-1].text.replace(" ", "")), _joined())
		_all_inside(who)
		_duel._end_player_turn()
		if not await _to_help():
			_check("%s: il boss attacca" % who, false)
			continue
		for k: int in count:
			var i: int = _hud.state.fighter
			var label: String = "%s, tocca al %d" % [who, i + 1]
			_reads("%s: a che forza" % label, "ha già agito: a metà forza" if i == 0 else "è rimasto fermo: a forza piena", "name")
			for row: int in range(1, _rows.size()):
				while _hud.state.cursor != row:
					_press(&"move_down")
				await _settle(12)
				_check("%s, voce %d: la frase avverte solo chi ha agito" % [label, row], _joined().contains("Metàforza.") == _rows[row].halved and (i == 0 or not _rows[row].halved), _joined())
				_read_card("%s, voce %d" % [label, row], row)
				_all_inside(label)
				_check_places(label)
			_press(&"move_right")
			# Finché la telecamera non è arrivata sul mostro nuovo.
			await _settle(SETTLE * 2)
		var full: int = 0
		for line: Dictionary in _hud.shown_texts("squad"):
			full += int((line["text"] as String).contains("forza piena"))
		_check("%s: le caselle dicono chi aiuta a forza piena" % who, full == count - 1, str(full))
	await _check_guard_alone()
	# Le frasi più lunghe, a metà forza.
	await _read_all(PackedFloat32Array(), "a metà")
	CONFIG.set(&"orders", false)


# Un mostro solo: o agisce, e aiuta a metà forza, o sta fermo e aiuta a forza piena.
func _check_guard_alone() -> void:
	for acts: bool in [true, false]:
		var who: String = "guardia da solo, %s" % ("ha agito" if acts else "è rimasto fermo")
		await _open(_squad(1))
		if acts:
			_press(&"focus_accept")
			await _settle()
			_press(&"pick_1")
		else:
			_duel._end_player_turn()
		if not await _to_help():
			_check("%s: il boss attacca" % who, false)
			continue
		# Chi si tende col collo ci mette un attimo ad arrivare nell'agguato.
		await _settle(ceili(_stage.boss_figure().model().config.poise_seconds * 60.0))
		_check("%s: non si parla di un altro da chiamare" % who, not _seen("A / D", "meters") and _seen("2-", "meters"))
		_reads(who, "ha già agito: a metà forza" if acts else "è rimasto fermo: a forza piena", "name")
		_check("%s: la previsione è a quella forza" % who, _rows.any(func(row: DuelInterventions.Row) -> bool: return row.halved) == acts)
		_all_inside(who)
		_check_places(who)


# Chi porta le sue statistiche: le stesse frasi coi suoi numeri, e a che forza le fa.
func _check_stats() -> void:
	CONFIG.set(&"orders", true)
	var values: PackedFloat32Array = []
	values.resize(MonsterData.Stat.size())
	values.fill(110.0)
	await _read_all(values, "con 110 di tutto")
	_reads("con 110 di tutto: accanto al nome", "ha già agito: forza al 68%", "name")
	CONFIG.set(&"orders", false)


# Gli incastri: le stesse carte col boss che ha addosso tutti gli stati.
func _check_interlocks() -> void:
	await _read_all(PackedFloat32Array(), "con tutti gli stati", true)


# Le difese che preparano: il foglietto sotto le voci, con ogni reazione, con due segni, con
# l'apertura; poi il boss aperto, nel turno dopo.
func _check_defences() -> void:
	CONFIG.set(&"orders", true)
	for count: int in [2, 3, 4]:
		await _open(_squad(count))
		_duel._end_player_turn()
		await _to_help()
		var smallest: float = 99.0
		for data: DuelReactionData in CONFIG.reactions.list:
			for open: bool in [false, true]:
				_defend(data, null, open)
				await _settle(4 if data != CONFIG.reactions.list[0] else 30)
				var who: String = "%d mostri, difende con %s%s" % [count, data.reaction.display_name, " e apre" if open else ""]
				_read_slip(who)
				_reads(who, "REAZIONE: %s" % data.reaction.display_name, "slip")
				if open:
					_reads("%s: come resta" % who, "BOSS DISTRATTO", "slip")
					_check("%s: e chi può chiudere" % who, _slip_text().contains("(+60%)"), _slip_text())
				for line: Dictionary in _hud.shown_texts("slip"):
					smallest = minf(smallest, line["size"])
		print("La scritta più piccola del foglietto: %.0f" % smallest)
		var longest: DuelReactionData = CONFIG.reactions.list[0]
		for data: DuelReactionData in CONFIG.reactions.list:
			if (data.help_text + data.help_price).length() > (longest.help_text + longest.help_price).length():
				longest = data
		_defend(longest, longest, true)
		await _settle(4)
		_read_slip("%d mostri, due segni" % count)
		_check("%d mostri, due segni: due reazioni" % count, _hud.shown_texts("slip").filter(func(line: Dictionary) -> bool: return (line["text"] as String).begins_with("REAZIONE")).size() == 2)
		_defend(null, null, true)
		await _settle(4)
		_read_slip("%d mostri, apre e basta" % count)
		_reads("%d mostri: come resta il boss" % count, "BOSS DISTRATTO", "slip")
		_reads("%d mostri: anche fra gli esiti" % count, "boss distratto", "fan")
		_defend(null, null, false)
		await _settle(4)
		_check("%d mostri: se non lascia niente, niente foglietto" % count, _hud.shown_texts("slip").is_empty())
		# Difeso: si legge accanto al boss, e nel turno dopo nella sua casella.
		_defend(null, null, true)
		var who_helped: int = _hud.state.fighter
		# Chi cade difendendo non lascia niente: qui devono reggere.
		_duel._life.fill(1000.0)
		_press(&"pick_2")
		for k: int in 3000:
			await get_tree().process_frame
			if _duel._moves.guarded[who_helped] != null:
				break
		if await _to_help():
			_reads("%d mostri: il boss resta così" % count, "distratto, per il tuo turno", "chips")
			_all_inside("%d mostri, boss aperto" % count)
			_press(&"pick_1")
		for k: int in 6000:
			await get_tree().process_frame
			if _hud.state.helping:
				_press(&"pick_1")
			if _hud.state.picks_who():
				break
		await _settle()
		_reads("%d mostri: nel tuo turno" % count, "distratto, per questo giro", "chips")
		_reads("%d mostri: e chi l'ha fatto" % count, "l'ha distratto", "squad")
		_check("%d mostri: che può ancora agire" % count, _hud.state.guarded.has(who_helped) and not _seen("ha agito", "squad"))
		_all_inside("%d mostri, il tuo turno" % count)
	CONFIG.set(&"orders", false)


# La voce 2 di chi interviene diventa una difesa che fa queste reazioni, e che apre il boss.
func _defend(first: DuelReactionData, second: DuelReactionData, open: bool) -> void:
	var who: int = _hud.state.fighter
	_duel._actor = who
	_duel._acted[who] = 0 if open else 1
	_duel._reactions._done.clear()
	_duel._drop_mark()
	_duel._second_mark = null
	# Il compagno ha una chiusura lunga da leggere, che vuole il boss distratto.
	for i: int in _duel._setup.fighters.size():
		if i != who:
			_duel._setup.fighters[i].moves[3] = _long_closer()
	var move: TechniqueData = load("res://data/moves/signatures/blow_a_fuse.tres").duplicate() as TechniqueData
	move.duel = move.duel.duplicate() as DuelMoveData
	move.duel.intervention = move.duel.intervention.duplicate() as DuelIntervention
	move.duel.intervention.style = DuelIntervention.Style.DEFENDS
	if first != null:
		move.type = first.reaction.element_b
		_duel._set_mark(first.reaction.element_a, 0)
		if second != null:
			_duel._second_mark = second.reaction.element_a
			_hud.on_second_mark_changed(second.reaction.element_a)
	_duel._setup.fighters[who].moves[0] = move
	_duel._offer_help()
	while _hud.state.cursor != 1:
		_press(&"move_down")


func _long_closer() -> TechniqueData:
	var best: TechniqueData = null
	var files: PackedStringArray = PackedStringArray()
	_moves_in("res://data/moves", files)
	for file: String in files:
		var move: TechniqueData = load(file)
		if move.duel != null and move.duel.role == DuelMoveData.Role.CLOSE and move.duel.opening != null and move.duel.opening.display_name == "distratto" and (best == null or move.display_name.length() > best.display_name.length()):
			best = move
	return best


func _slip_text() -> String:
	var out: String = ""
	for line: Dictionary in _hud.shown_texts("slip"):
		out += (line["text"] as String).replace(" ", "")
	return out


# Il foglietto dice tutto, ci sta, e non copre niente.
func _read_slip(who: String) -> void:
	var cards: PackedStringArray = _hud.state.help_cards(_hud.state.cursor)
	_check("%s: c'è qualcosa da dire" % who, not cards.is_empty())
	for k: int in cards.size() / 3:
		_check("%s: dice cosa succede" % who, _slip_text().contains(cards[k * 3 + 1].replace(" ", "")), _slip_text())
		_check("%s: e il prezzo" % who, cards[k * 3 + 2].is_empty() or _slip_text().contains(("Prezzo: %s." % cards[k * 3 + 2]).replace(" ", "")), _slip_text())
	var rects: Dictionary[String, Rect2] = _hud.part_rects()
	_check("%s: il foglietto è nello schermo" % who, SCREEN.encloses(rects["slip"]), str(rects["slip"]))
	_check("%s: non copre gli occhi del boss" % who, not _on_boss_eyes(rects["slip"]))
	for part: String in ["fan", "boss", "chips", "banner", "squad", "name", "meters", "prey", "call"]:
		_check("%s: non tocca \"%s\"" % [who, part], not rects["slip"].intersects(rects[part]), "%s, %s" % [rects["slip"], rects[part]])
	for line: Dictionary in _hud.shown_texts("slip"):
		_check("%s: \"%s\" ci sta e si legge" % [who, line["text"]], CONFIG_HUD.help_slip.grow(3.0).encloses(line["rect"]) and (line["size"] as float) >= SMALLEST, "%s a %.0f" % [line["rect"], line["size"]])
	_all_inside(who)


# Le carte di tutte le mosse del gioco, lette da un mostro che ha già agito.
func _read_all(values: PackedFloat32Array, how: String, laden: bool = false) -> void:
	var files: PackedStringArray = PackedStringArray()
	_moves_in("res://data/moves", files)
	files = _spread(files)
	var read: int = 0
	for start: int in range(0, files.size(), 4):
		var setup: DuelSetup = _squad(2)
		for i: int in 2:
			setup.fighters[i].moves = setup.fighters[i].moves.duplicate()
		var some: Array[TechniqueData] = []
		# L'ultimo gruppo può essere più corto: si completa con le prime, che qui non si rileggono.
		for k: int in 4:
			some.append(DuelHelpSamples.with_help(load(files[(start + k) % files.size()])))
		setup.fighters[0].moves = some
		setup.fighters[0].values = values
		await _open(setup)
		_duel._acted[0] = 1
		if laden:
			for state: int in range(1, 9):
				_duel._states.apply(state, 2)
		_duel._end_player_turn()
		if not await _to_help() or _hud.state.fighter != 0:
			_check("mosse da %d: si arriva a scegliere col primo mostro" % start, false)
			continue
		for row: int in range(1, mini(_rows.size(), files.size() - start + 1)):
			while _hud.state.cursor != row:
				_press(&"move_down")
			await _settle(9)
			read += 1
			_read_card("%s %s" % [_hud.state.names[row], how], row)
			if _rows[row].halved and not values.is_empty():
				_check("%s %s: dice a che forza" % [_hud.state.names[row], how], _joined().contains("Forzaal68%."), _joined())
	_check("lette tutte le mosse %s" % how, read == files.size(), str(read))


# Aspetta che tocchi di nuovo al giocatore, nella vista generale.
func _to_choice() -> void:
	for k: int in 2000:
		await get_tree().process_frame
		if _hud.state.picks_who():
			break
	await _settle()


# Ogni voce: numero, nome, tipo, come finirà; col cursore anche cosa fa.
func _check_rows(who: String) -> void:
	var state: DuelHudState = _hud.state
	_check("%s: incassa e una voce per mossa" % who, state.names.size() == 5 and state.names[0] == "Incassa", str(state.names))
	for step: int in state.names.size():
		_press(&"move_down")
		await _settle(12)
		var row: int = state.cursor
		var label: String = "%s, %s" % [who, state.names[row]]
		_read_card(label, row)
		for other: int in state.names.size():
			_reads("%s: si legge anche %s" % [label, state.names[other]], state.names[other], "fan")
			if other != row and _rows[other].style >= 0:
				_reads("%s: il tipo di %s" % [label, state.names[other]], state.style_text(_rows[other].style), "fan")
		# Quello che si perderebbe si legge anche nelle caselle.
		var end: DuelInterventions.Outcome = _rows[row].outcome
		for target: int in end.losses:
			if end.losses[target] > 0:
				_reads("%s: la perdita di %s" % [label, state.target_name(target)], "andrebbe KO" if end.falls.has(target) and target > 0 else "−%d" % end.losses[target], "squad")
		# E nel riquadro, per chi è nel mirino.
		_read_prey(label, end)
		_all_inside(label)
		_check_places(label)


# Il riquadro dell'allarme: chi è nel mirino e quanto perde con questa voce.
func _read_prey(label: String, end: DuelInterventions.Outcome) -> void:
	_check("%s: il riquadro è su chi è nel mirino" % label, _hud.state.prey.any(func(one: Dictionary) -> bool: return one["who"] == _hud.state.target + 1))
	for one: Dictionary in _hud.state.prey:
		var loss: int = end.losses.get(one["who"], 0)
		_reads("%s: nel riquadro c'è %s" % [label, _hud.state.target_name(one["who"])], _hud.state.target_name(one["who"]), "prey")
		_reads("%s: e quanto perde" % label, "−%d" % loss if loss > 0 else "0", "prey")
		if end.falls.has(one["who"]):
			_check("%s: e che andrebbe KO" % label, _seen("ANDREBBE KO", "prey") or _seen("KO", "prey") or _seen("CADREBBE", "prey"))


func _read_card(label: String, row: int) -> void:
	var state: DuelHudState = _hud.state
	_reads("%s: numero" % label, str(row + 1), "fan")
	_check("%s: cosa fa si legge intero" % label, _joined().contains(state.help_text(row).replace(" ", "")), _joined())
	if _rows[row].style >= 0:
		_reads("%s: il tipo" % label, state.style_text(_rows[row].style).to_upper(), "fan")
	if _rows[row].usable:
		for part: Array in state.outcome_parts(row):
			_reads("%s: come finirà" % label, part[0], "fan")
	else:
		_reads("%s: perché no" % label, _rows[row].reason, "fan")
	var card: Rect2 = (_hud.get_node(^"Fan") as DuelFan).row_rect(row).grow(6.0)
	for line: Dictionary in _hud.shown_texts("fan"):
		if line["row"] == row:
			_check("%s: \"%s\" sta nella carta" % [label, line["text"]], card.encloses(line["rect"]), "%s in %s" % [line["rect"], card])


func _check_places(who: String) -> void:
	var rects: Dictionary[String, Rect2] = _hud.part_rects()
	for part: String in ["squad", "meters", "chips", "name", "banner", "prey", "call"]:
		_check("%s: il ventaglio non tocca \"%s\"" % [who, part], not rects["fan"].intersects(rects[part]), "%s %s" % [rects["fan"], rects[part]])
	for part: String in ["squad", "meters", "chips", "name", "banner", "prey", "boss"]:
		_check("%s: \"Chi lo ferma?\" non tocca \"%s\"" % [who, part], not rects["call"].intersects(rects[part]), "%s %s" % [rects["call"], rects[part]])
	for part: String in ["squad", "name", "banner", "boss"]:
		_check("%s: il riquadro di chi è nel mirino non tocca \"%s\"" % [who, part], not rects["prey"].grow(-4.0).intersects(rects[part]), "%s %s" % [rects["prey"], rects[part]])
	for part: String in ["fan", "name", "boss", "chips", "banner", "prey", "call"]:
		_check("%s: \"%s\" non copre gli occhi del boss" % [who, part], not _on_boss_eyes(rects[part]), "%s %s" % [rects[part], _eyes_now()])
	_check("%s: il nome non tocca la squadra" % who, not rects["name"].intersects(rects["squad"]), "%s %s" % [rects["name"], rects["squad"]])
	for named: Dictionary in _hud.shown_texts("name"):
		for cell: Dictionary in _hud.shown_texts("squad"):
			if (named["rect"] as Rect2).grow(-3.0).intersects(cell["rect"]):
				_check("%s: \"%s\" non è coperto da \"%s\"" % [who, named["text"], cell["text"]], false, "%s %s" % [named["rect"], cell["rect"]])
	for part: String in ["fan", "squad", "name", "banner", "prey"]:
		var texts: Array[Dictionary] = _hud.shown_texts(part)
		for a: int in texts.size():
			for b: int in range(a + 1, texts.size()):
				# Il titolo dell'allarme è una scritta sola su due righe strette e storte:
				# si toccano i loro riquadri, non le lettere.
				if (texts[b]["text"] == "ATTACCA!" or _hud.state.alarm_black() and a == 0 and texts[a]["text"] + " " + texts[b]["text"] == _hud.state.attack_name.to_upper()) and b == a + 1:
					continue
				if (texts[a]["rect"] as Rect2).grow(-3.0).intersects((texts[b]["rect"] as Rect2).grow(-3.0)):
					_check("%s: \"%s\" e \"%s\" non si coprono" % [who, texts[a]["text"], texts[b]["text"]], false, "%s %s" % [texts[a]["rect"], texts[b]["rect"]])


# Tutte e 90: la carta si legge intera.
func _check_all_moves() -> void:
	var files: PackedStringArray = PackedStringArray()
	_moves_in("res://data/moves", files)
	files = _spread(files)
	_check("ci sono tutte le mosse", files.size() == 201, str(files.size()))
	for start: int in range(0, files.size(), 12):
		var setup: DuelSetup = _squad(3)
		for i: int in 3:
			var some: Array[TechniqueData] = []
			for k: int in 4:
				if start + i * 4 + k < files.size():
					some.append(DuelHelpSamples.with_help(load(files[start + i * 4 + k])))
			setup.fighters[i].moves = some
		await _open(setup)
		await _to_help()
		for i: int in 3:
			for row: int in range(1, _rows.size()):
				while _hud.state.cursor != row:
					_press(&"move_down")
				await _settle(9)
				_read_card(_hud.state.names[row], row)
			_press(&"move_right")
			await _settle(25)


# --- La scena ---

func _check_scene() -> void:
	await _open(_squad(3))
	await _to_help()
	var target: int = _hud.state.target
	var camera: DuelCamera = _stage.camera()
	_check("la parola va a chi può intervenire", _stage.speaker() == _helper)
	_press(&"move_right")
	await _settle(4)
	_check("A / D: la parola passa a un altro", _stage.speaker() == _helper and _hud.state.fighter == _helper)
	await _settle()
	_check("la camera è addosso a chi può intervenire", _stage.camera().aim().origin() == _stage.config.alarm_shot and _stage.camera().aim().eye().is_equal_approx(_stage.roomy(_stage.alarm().view_of(_helper)).eye()))
	_check("e si vede solo lui", range(-1, 3).all(func(i: int) -> bool: return _stage.figure_of(i).shown == (1.0 if i == _helper else 0.0)))
	_check("il bersaglio resta illuminato", (_stage.call("_tint_of", target) as Color) == Color.WHITE)
	_check("niente anelli mentre si sceglie", (_stage.get("_rings") as Array).is_empty())
	# La tartaruga si mette in mezzo.
	while _helper != 2:
		_press(&"move_right")
	var places: Array[Vector3] = []
	for i: int in 3:
		places.append(_stage.place_of(i))
	_press(&"pick_2")
	_check("Battering Ram: i colpi vanno sulla tartaruga", _hud.state.target == 2, str(_hud.state.target))
	var flew: Array[int] = [0]
	_duel.hit_launched.connect(func(_h: int, _s: float, _c: Color) -> void: flew[0] += 1)
	var state: Array[bool] = [true, false]
	_duel.boss_attack_started.connect(func(_a: BossAttackData, _i: int) -> void: state[1] = true)
	_duel.boss_attack_finished.connect(func() -> void: state[1] = false)
	for k: int in 400:
		await get_tree().process_frame
		if state[1] and not camera.is_held():
			state[0] = false
		if flew[0] > 0 and not state[1]:
			break
	while _hud.state.side == DuelSystem.Side.BOSS and not _hud.state.helping and (_hud.state.soaks.get(target + 1, 0) as int) == 0:
		await get_tree().process_frame
	_check("Battering Ram: lo scudo va a chi era il bersaglio", (_hud.state.soaks.get(target + 1, 0) as int) > 0, str(_hud.state.soaks))
	_check("e nessuna scritta \"SCUDO\" sopra il mostro sbagliato", target == 2 or not (_hud.get("_popups") as Array).any(func(popup: Dictionary) -> bool: return (popup["text"] as String).begins_with("SCUDO")), str((_hud.get("_popups") as Array).map(func(popup: Dictionary) -> String: return popup["text"])) + " bersaglio %d" % target)
	_check("e la camera è di fianco a chi era nel mirino", _beside(target))
	_check("i colpi partono, e coi colpi la camera è ferma", flew[0] > 0 and state[0], str(flew))
	_check("sui mostri nessun anello", (_stage.get("_rings") as Array).is_empty())
	_check("finiti i colpi nessuna scia resta in volo", (_stage.get("_bolts") as Dictionary).is_empty())
	for i: int in 3:
		_check("nessuno cambia posto (%d)" % i, _stage.place_of(i) == places[i])
	# Il boss si carica: gli occhi restano accesi.
	_duel.special_warned.emit(_duel.boss.special, true)
	_stage.light_eyes(1.0, 0.0)
	await _settle(4)
	var glow: float = (_stage.boss_figure().material_override as ShaderMaterial).get_shader_parameter(&"eye_glow")
	_duel.special_warned.emit(_duel.boss.special, false)
	await _settle(40)
	var after: float = (_stage.boss_figure().material_override as ShaderMaterial).get_shader_parameter(&"eye_glow")
	_check("si carica: occhi più accesi, poi come prima e mai spenti", glow > after * 1.5 and after > 0.0, "%.2f %.2f" % [glow, after])


# --- Attacco speciale e ultima salvezza: niente da premere ---

func _check_rings() -> void:
	await _open(_squad(3))
	await _force_special()
	_check("speciale: è sul domatore", _hud.state.target == -1 and _duel.is_special())
	_no_keys("speciale, mentre si sceglie")
	_press(&"pick_1")
	_check("speciale: il colpo arriva", await _wait_blow())
	_check("speciale: la camera è alle spalle del domatore, o di fianco se il boss gli balza addosso", _beside(-1) if _stage.boss_figure().body().blow_room > 1.0 else _behind(-1))
	_no_keys("speciale, mentre arriva")
	var before: int = _hud.state.tamer_hp
	_press(&"duel_parry")
	await _settle(150)
	_check("speciale: perde metà vita, anche premendo Spazio", before - _hud.state.tamer_hp == roundi(before * 0.5), str(before - _hud.state.tamer_hp))
	await _open(_squad(3))
	_leave_with(2)
	_duel.set("_boss_attack_count", CONFIG.tamer_target_every - 1)
	await _to_help()
	_check("ultima salvezza: tocca al domatore", _hud.state.target == -1, str(_hud.state.target))
	_reads("ultima salvezza: la carta lo dice", "resta con 1", "fan")
	_press(&"pick_1")
	_check("ultima salvezza: il colpo arriva", await _wait_blow())
	_no_keys("ultima salvezza")
	var titles: PackedStringArray = PackedStringArray()
	_stage.title_shown.connect(func(title: String, _s: String, _c: Color, _t: float) -> void: titles.append(title))
	await _settle(400)
	_check("ultima salvezza: resta con 1", _hud.state.tamer_hp == 1 and not _duel.is_over(), str(_hud.state.tamer_hp))
	_check("ultima salvezza: il titolo", titles.has("ANCORA IN PIEDI"), " | ".join(titles))


# Niente anello e niente tasto da nessuna parte.
func _no_keys(when: String) -> void:
	_check("%s: nessun anello e nessun tasto a tempo" % when, (_stage.get("_rings") as Array).is_empty() and not _seen("SPAZIO") and not _seen("a tempo"))


# Il domatore resta con hp vita (all'inizio il duello non lo lascia così basso).
func _leave_with(hp: int) -> void:
	_duel.set("_tamer_hp", hp)
	_duel.tamer_hp_changed.emit(hp, 100)


# Porta il duello all'attacco speciale, appena prima della scelta.
func _force_special() -> void:
	_duel.set("_special_round", _duel.get("_round"))
	_duel.call("_warn_special")
	await _to_help()


func _wait_blow() -> bool:
	for k: int in 900:
		if _duel.get("_state") == DuelSystem._State.BOSS_ATTACK:
			await _settle(3)
			return true
		await get_tree().process_frame
	return false


# --- Un duello intero, coi tasti e con la scena vera ---

# La camera è alle spalle di who, col boss davanti.
func _behind(who: int) -> bool:
	return _around(_stage.shot_on(_stage.config.defense_shot, who))


# La camera è di fianco: dentro ci sono chi era nel mirino (who), chi aiuta e il boss.
func _beside(who: int) -> bool:
	return _stage.camera().aim().origin() == _stage.config.blow_shot and _around(_stage.blow_on(who))


# La camera è lì, o (quella sempre in movimento, coi colpi in arrivo) gli gira attorno.
func _around(plain: DuelShot) -> bool:
	var view: DuelShot = _stage.camera().aim()
	var flow: DuelFlow = _stage.numbers().flow
	if flow == null:
		return view.eye().is_equal_approx(plain.eye())
	return view.origin() == plain.origin() and absf(view.turn - plain.turn) <= flow.blow_turn + 0.01 and view.look_at.distance_to(plain.look_at) <= flow.blow_up + 0.01


func _check_whole() -> void:
	for count: int in [2, 4]:
		await _open(_squad(count))
		var asked: Array[int] = [0, 0]
		_duel.interventions_offered.connect(func(_f: int, _r: Array[DuelInterventions.Row]) -> void: asked[0] += 1)
		_duel.tamer_stood.connect(func() -> void: asked[1] += 1)
		var frames: int = 0
		while not _hud.state.ended and frames < 40000:
			frames += 1
			await get_tree().process_frame
			if frames % 5 != 0:
				continue
			if _hud.state.picks_who():
				_press(&"focus_accept")
			elif _hud.state.is_choosing():
				_press(&"pick_%d" % (1 + (frames / 5) % 5))
		_check("%d mostri: il duello finisce (%s, giro %d, %d scelte d'intervento, %d ultime salvezze)" % [count, "vinto" if _hud.state.won else "perso", _hud.state.round, asked[0], asked[1]], _hud.state.ended and asked[0] > 2, str(frames))
		_check("%d mostri: alla fine niente anelli né scie" % count, (_stage.get("_rings") as Array).is_empty() and (_stage.get("_bolts") as Dictionary).is_empty())


# --- Aiuti ---

func _squad(count: int) -> DuelSetup:
	var setup: DuelSetup = DuelSetup.new()
	var fighters: Array[DuelFighter] = []
	for i: int in count:
		var fighter: DuelFighter = DuelFighter.new()
		fighter.monster = load("res://data/monsters/%s.tres" % MONSTERS[i]) as MonsterData
		fighter.stage = 2
		fighter.power_multiplier = 2.0
		var moves: Array[TechniqueData] = []
		for file: String in MOVES[i]:
			moves.append(DuelHelpSamples.move(file))
		fighter.moves = moves
		fighters.append(fighter)
	setup.fighters = fighters
	setup.tamer_hp = 100
	setup.tamer_max_hp = 100
	setup.focus = 100.0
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
	_duel.covers_offered.connect(func(_f: int, _c: int, rows: Array[DuelInterventions.Row]) -> void: _rows = rows)
	_duel.interventions_offered.connect(func(fighter: int, rows: Array[DuelInterventions.Row]) -> void:
		_helper = fighter
		_rows = rows)
	_duel.start(setup)
	await _settle()


func _settle(frames: int = SETTLE) -> void:
	for k: int in frames:
		await get_tree().process_frame


# Gioca attacchi base finché il boss non chiede chi interviene. Falso se il suo
# turno finisce prima.
func _to_help() -> bool:
	var was_boss: bool = _hud.state.side == DuelSystem.Side.BOSS
	for k: int in 4000:
		await get_tree().process_frame
		if _hud.state.helping:
			await _settle()
			return true
		if _hud.state.side == DuelSystem.Side.PLAYER:
			if was_boss:
				return false
			if _hud.state.picks_who():
				_press(&"focus_accept")
			elif _hud.state.is_choosing():
				_press(&"pick_1")
	return false


# Le mosse che servono solo ad attaccare, una ogni quattro: chi ha solo quelle non
# viene chiamato a intervenire.
func _spread(files: PackedStringArray) -> PackedStringArray:
	var help: PackedStringArray = []
	var attack: PackedStringArray = []
	for file: String in files:
		(attack if DuelHelpSamples.with_help(load(file)).duel.attack_only else help).append(file)
	var out: PackedStringArray = []
	var a: int = 0
	var h: int = 0
	while out.size() < files.size():
		# Una su quattro è solo d'attacco; due quando sono di più dei gruppi che restano, mai quattro insieme.
		var many: bool = out.size() % 4 == 2 and attack.size() - a > (files.size() - out.size()) / 4
		if a < attack.size() and (out.size() % 4 == 3 or many or h == help.size()):
			out.append(attack[a])
			a += 1
		else:
			out.append(help[h])
			h += 1
	return out


func _moves_in(folder: String, out: PackedStringArray) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.trim_suffix(".remap").ends_with(".tres") and load(folder.path_join(file.trim_suffix(".remap"))) is TechniqueData:
			out.append(folder.path_join(file.trim_suffix(".remap")))
	for under: String in DirAccess.get_directories_at(folder):
		if under == "test":
			continue
		_moves_in(folder.path_join(under), out)


func _press(action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	_hud._unhandled_input(event)


func _eye() -> Rect2:
	return _hud.part_rects()["eye"]


func _joined() -> String:
	var out: String = ""
	for line: Dictionary in _hud.shown_texts("fan"):
		out += (line["text"] as String).replace(" ", "")
	return out


func _seen(what: String, part: String = "") -> bool:
	return _hud.shown_texts(part).any(func(line: Dictionary) -> bool: return (line["text"] as String).contains(what))


func _reads(label: String, what: String, part: String = "") -> void:
	var lines: PackedStringArray = PackedStringArray()
	for line: Dictionary in _hud.shown_texts(part):
		lines.append(line["text"])
	_check("si legge: %s (\"%s\")" % [label, what], _seen(what, part), " | ".join(lines))


func _all_inside(when: String) -> void:
	var wrong: PackedStringArray = PackedStringArray()
	for line: Dictionary in _hud.shown_texts():
		if not SCREEN.encloses(line["rect"]) or (line["size"] as float) < SMALLEST:
			wrong.append("%s %s a %.0f" % [line["text"], line["rect"], line["size"]])
	_check("%s: tutte le scritte sono nello schermo e leggibili" % when, wrong.is_empty(), " | ".join(wrong))


func _on_boss_eyes(rect: Rect2) -> bool:
	return _eyes_now().any(func(eye: Rect2) -> bool: return rect.intersects(eye))


# Gli occhi del boss sullo schermo, uno per uno.
func _eyes_now() -> Array[Rect2]:
	var out: Array[Rect2] = []
	# Il boss sa dove sono i suoi; attorno a ognuno resta un po' di volto.
	for eye: Vector3 in _stage.boss_figure().model().eyes():
		var on: Vector2 = _stage.camera().unproject_position(eye)
		out.append(Rect2(on, Vector2.ZERO).grow(on.distance_to(_stage.camera().unproject_position(eye + _stage.camera().global_basis.x * _stage.boss_figure().eye_side()))))
	return out


func _take_shot(moment: String, file: String) -> void:
	var setup: DuelSetup = _squad(clampi(moment.right(1).to_int(), 1, 4) if moment.begins_with("help") or moment.begins_with("guard") or moment.begins_with("def") else 3)
	CONFIG.set(&"orders", moment.begins_with("guard") or moment.begins_with("def") or moment == "stats3")
	if moment == "stats3":
		for fighter: DuelFighter in setup.fighters:
			fighter.values.resize(MonsterData.Stat.size())
			fighter.values.fill(110.0)
	# Si disegna solo alla fine: con lo schermo finto ogni fotogramma costa.
	RenderingServer.render_loop_enabled = false
	if moment.begins_with("dark") or moment.begins_with("cover"):
		await _to_dark(moment.right(1).to_int())
		await _go_dark()
		if moment.begins_with("cover"):
			_press(&"pick_2")
			await _settle(30)
			_press(&"move_down")
		await _settle(60)
		RenderingServer.render_loop_enabled = true
		for k: int in 3:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(file)
		return
	await _open(setup)
	if moment == "stand":
		_leave_with(2)
	match moment:
		"help1", "help2", "help3", "help4":
			await _to_help()
			while _helper != mini(2, setup.fighters.size() - 1):
				_press(&"move_right")
			await _settle(60)
		"guard1", "guard2", "guard3", "guard4":
			_duel._acted[0] = 1
			_duel._end_player_turn()
			await _to_help()
			await _settle(60)
		"defhit3":
			# La reazione di un colpo dato in difesa, col suo disegno.
			_duel._end_player_turn()
			await _to_help()
			_defend(CONFIG.reactions.list[7], null, true)
			_press(&"pick_2")
			await _duel.reaction_worked
			await _settle(40)
		"def2", "def3", "def4", "deftwice3", "defboth4", "defopen4", "defafter4":
			_duel._end_player_turn()
			await _to_help()
			var first: DuelReactionData = CONFIG.reactions.list[2]
			_defend(null if moment in ["defopen4", "defafter4"] else first, CONFIG.reactions.list[4] if moment == "deftwice3" else null, moment in ["defboth4", "defopen4", "defafter4"])
			if moment == "defafter4":
				_press(&"pick_2")
				_duel._life.fill(1000.0)
				await _settle(200)
				while not _hud.state.picks_who():
					if _hud.state.helping:
						_press(&"pick_1")
					await get_tree().process_frame
			await _settle(60)
		"stats3":
			_duel._acted[0] = 1
			_duel._end_player_turn()
			await _to_help()
			while _helper != 0:
				_press(&"move_right")
			await _settle(60)
		"guardfull4":
			_duel._acted[0] = 1
			_duel._end_player_turn()
			await _to_help()
			_press(&"move_right")
			await _settle(60)
		"many":
			await _to_help()
			_press(&"pick_3")
			await _to_help()
		"tamer", "stand":
			_duel.set("_boss_attack_count", CONFIG.tamer_target_every - 1)
			await _to_help()
			if moment == "stand":
				_press(&"pick_1")
				await _duel.tamer_stood
				await _settle(25)
		"warn":
			_duel.special_warned.emit(_duel.boss.special, true)
			await _settle(14)
		"special":
			await _force_special()
			await _settle(60)
		"hit":
			await _to_help()
			while _helper != 2:
				_press(&"move_right")
			_press(&"pick_2")
			await _duel.hit_launched
			await _settle(10)
		"sweep", "swept":
			# Il Lombrico carico: la scelta, e il colpo che prende tutti.
			_duel._rule.charge = 3
			await _to_help()
			await _settle(60)
			if moment == "swept":
				_press(&"pick_1")
				await _duel.fighter_swept
	RenderingServer.render_loop_enabled = true
	await _settle(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(file)


# La furetta interviene con Powder Keg mentre il boss attacca la medusa.


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if ok or detail == "" else " — " + detail.left(500)])
