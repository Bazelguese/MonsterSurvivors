extends Node
## Prova delle scelte della brughiera nella veste smalto (passo S6): il cimelio, i premi, la squadra offerta e
## la conferma della tana. Solo le schermate: la prova dà gli stessi messaggi che arrivano in partita, con ogni
## cimelio, mostro, passiva, premio, boss e vena del gioco, e controlla che tutto si legga, ci stia, non scenda
## sotto i 24 punti e non si copra; poi mouse, tasti e clic. Cosa succede dopo lo provano test_zones_checks e
## test_zones_squad.
## Scena: scenes/tests/test_moor_choices.tscn. Opzioni dopo "--": --quit-at-end; --only=relics|prizes|offers|lair;
## --shots=<cartella> (con xvfb-run e --fixed-fps 60); --tour=1|2 "Chi ti segue?" da filmare (con --write-movie).

static var LINES: PackedStringArray = RosterLines.files()
const PRIZES: PackedStringArray = ["evolution", "moves", "place"]
const BOSSES: PackedStringArray = ["rampasso", "lombrico", "squalo", "sfinge", "padrone", "coro"]
const VEINS: Array = [[], ["occhi", "cuore"], ["guscio", "collera"], ["sonno", "guscio (Natura)"]]
const VIEW: Vector2 = Vector2(1920.0, 1080.0)
## Sotto a sinistra c'è la squadra, rimpicciolita: qui niente la copre (la squadra offerta non ce l'ha ancora, sulla soglia della tana e coi premi non si vede).
const SQUAD_TOP: float = 962.0
const SQUAD_END: float = 620.0

@onready var _relics: ZonesRelicScreen = $Relics
@onready var _prizes: ZonesPrizeScreen = $Prizes
@onready var _offers: ZonesOfferScreen = $Offers
@onready var _lair: ZonesLairScreen = $Lair
@onready var _reveal: ZonesReveal = $Reveal

var _checks: int = 0
var _failed: int = 0
var _shots: String = ""
var _only: String = ""
var _got: Array = []


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	if not _shots.is_empty():
		DirAccess.make_dir_recursive_absolute(_shots)
		RenderingServer.render_loop_enabled = false
	_relics.relic_picked.connect(func(k: int) -> void: _got.append(["preso", k]))
	_relics.secret_picked.connect(func() -> void: _got.append(["segreto", 0]))
	_relics.relic_given.connect(func(k: int) -> void: _got.append(["dato", k]))
	_prizes.monster_picked.connect(func(k: int) -> void: _got.append(["mostro", k]))
	_prizes.move_picked.connect(func(k: int, move: TechniqueData) -> void: _got.append(["mossa", k, move]))
	_prizes.place_picked.connect(func(in_field: bool) -> void: _got.append(["posto", in_field]))
	_prizes.left.connect(func() -> void: _got.append(["dopo"]))
	_prizes.choice_refused.connect(func() -> void: _got.append(["no"]))
	_offers.offer_picked.connect(func(k: int) -> void: _got.append(["offerta", k]))
	_offers.reroll_asked.connect(func() -> void: _got.append(["altre"]))
	_offers.moves_picked.connect(func(moves: Array[TechniqueData]) -> void: _got.append(["mosse", moves]))
	_offers.back_asked.connect(func() -> void: _got.append(["indietro"]))
	_offers.choice_refused.connect(func() -> void: _got.append(["no"]))
	_lair.entered.connect(func() -> void: _got.append(["entra"]))
	_lair.left.connect(func() -> void: _got.append(["non ancora"]))
	_lair.mark_chosen.connect(func(element: TypeData) -> void: _got.append(["segno", element]))
	await get_tree().process_frame
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--tour="):
			await _tour(int(arg.trim_prefix("--tour=")))
			get_tree().quit()
			return
	var errors: ScriptErrors = ScriptErrors.new()
	OS.add_logger(errors)
	print("Le scelte della brughiera")
	if _only in ["", "relics"]:
		await _check_relics()
	if _only in ["", "prizes"]:
		await _check_prizes()
	if _only in ["", "offers"]:
		await _check_offers()
	if _only in ["", "lair"]:
		await _check_lair()
	OS.remove_logger(errors)
	_check(errors.count == 0, "nessun errore di script %s" % errors.told_all())
	print("Le scelte della brughiera: %s (%d controlli, %d sbagliati)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON TORNA", _checks, _failed])
	if OS.get_cmdline_user_args().has("--quit-at-end") or not _shots.is_empty():
		get_tree().quit(0 if _failed == 0 else 1)


# --- Il cimelio ---------------------------------------------------------------------------------

func _check_relics() -> void:
	var all: Array[RelicData] = []
	for file: String in DirAccess.get_files_at("res://data/zones_spike"):
		if file.begins_with("relic_"):
			all.append(load("res://data/zones_spike/" + file.trim_suffix(".remap")) as RelicData)
	var wrong: PackedStringArray = PackedStringArray()
	for k: int in all.size():
		_relics.on_relics_offered([all[k], all[(k + 1) % all.size()], all[(k + 2) % all.size()]], "Cerchio di pietre")
		wrong.append_array(_wrong(_relics, _relics.board().texts))
		wrong.append_array(_missing(_relics.board(), [all[k].display_name, all[k].sentence, all[k].duel_sentence.substr(1), RelicData.FAMILY_NAMES[all[k].family], all[(k + 1) % all.size()].display_name]))
	_check(wrong.is_empty(), "%d cimeli, tre alla volta: si legge tutto, nella partita e nel duello" % all.size(), wrong)
	for n: int in range(1, 8):
		wrong = PackedStringArray()
		for k: int in all.size():
			var owned: Array[RelicData] = []
			for j: int in n:
				owned.append(all[(k + j) % all.size()])
			_relics.on_secret_offered("la sua regola e i suoi attacchi" if k % 2 == 0 else "chi c'è nella tana")
			_relics.on_trade_offered(owned)
			wrong.append_array(_wrong(_relics, _relics.board().texts))
		_check(wrong.is_empty(), "dal viandante con %d cimeli" % n, wrong)
	_relics.on_relics_offered(all.slice(0, 3), "Cerchio di pietre")
	await _photo("cimelio_1")
	await _settle()
	await _key(KEY_ESCAPE)
	_check(_relics.is_open() and _got.is_empty(), "con Esc non si scappa")
	await _key(KEY_D)
	_check(_relics.board().cursor() == 1 and _relics.view().is_running(), "D guarda il secondo, che gira")
	await _photo("cimelio_2")
	await _click(_relics.board().rect_of(2, true).get_center())
	_check(_got == [["preso", 2]] and not _relics.is_open() and not _relics.view().is_running(), "clic sul terzo: preso, e non si disegna più", [str(_got)])
	_got.clear()
	_relics.on_trade_offered(all.slice(3, 8))
	await _photo("cimelio_viandante")
	await _settle()
	await _key(KEY_LEFT)
	await _key(KEY_ENTER)
	_check(_got == [["dato", 4]], "freccia a sinistra (fa il giro) e Invio: si dà il quinto", [str(_got)])
	_got.clear()
	_relics.on_trade_offered(all.slice(3, 5))
	await _settle()
	await _click(_relics.shown_keys()[0].get_global_rect().get_center())
	_check(_got == [["dato", -1]], "\"Ci ripenso\": niente scambio", [str(_got)])
	_got.clear()
	_relics.on_trade_offered(all.slice(3, 5))
	await _settle()
	await _key(KEY_F)
	_check(_got == [["segreto", 0]] and not _relics.is_open(), "F: un segreto al posto dello scambio", [str(_got)])
	_got.clear()
	_relics.on_secret_offered("")
	_relics.on_trade_offered(all.slice(3, 5))
	await _settle()
	await _key(KEY_F)
	_check(_got.is_empty() and _relics.is_open() and _relics.shown_keys().size() == 1, "se si sa già tutto il tasto non c'è")
	await _key(KEY_ESCAPE)
	_got.clear()


# --- I premi ------------------------------------------------------------------------------------

func _check_prizes() -> void:
	var evolution: ZonesPrizeData = load("res://data/zones_spike/prize_evolution.tres") as ZonesPrizeData
	var moves: ZonesPrizeData = load("res://data/zones_spike/prize_moves.tres") as ZonesPrizeData
	var place: ZonesPrizeData = load("res://data/zones_spike/prize_place.tres") as ZonesPrizeData
	for count: int in range(2, 7):
		var wrong: PackedStringArray = PackedStringArray()
		for from: int in LINES.size():
			var squad: Array[MonsterData] = _squad(from, count)
			var stages: PackedInt32Array = PackedInt32Array(range(count).map(func(k: int) -> int: return (k + from) % 3))
			var blocked: PackedStringArray = PackedStringArray(range(count).map(func(k: int) -> String: return "In riserva" if k >= 4 else "Già all'ultimo stadio" if stages[k] == 2 else ""))
			_prizes.on_stages_offered(evolution, squad, stages, blocked, 0)
			wrong.append_array(_wrong(_prizes, _prizes.board().texts))
			for k: int in count:
				_prizes.look_at_choice(k)
				var told: Array = [squad[k].name_at(stages[k]), "stadio %d" % (stages[k] + 1)]
				if blocked[k] == "":
					told.append_array(["Diventa %s." % squad[k].name_at(stages[k] + 1), "stadio", "%d %d" % [stages[k] + 2, stages[k] + 1], _prizes.stats_config.evolution_text(1)])
				else:
					told.append(blocked[k])
				wrong.append_array(_missing(_prizes.board(), told))
			_prizes.on_stages_offered(evolution, squad, PackedInt32Array(range(count).map(func(_k: int) -> int: return 2)), PackedStringArray(range(count).map(func(k: int) -> String: return "In riserva" if k >= 4 else "")), 2)
			wrong.append_array(_wrong(_prizes, _prizes.board().texts))
			wrong.append_array(_missing(_prizes.board(), ["livelli", "+2", "stadio 3"]))
		_check(wrong.is_empty(), "chi evolve, o sale di livello, con %d mostri" % count, wrong)
	# Le mosse scordate: ogni mossa del gioco, quattro alla volta.
	var wrong: PackedStringArray = PackedStringArray()
	var known: Array[TechniqueData] = _all_moves()
	for k: int in range(0, known.size(), 4):
		var squad: Array[MonsterData] = _squad(k / 4, 3)
		var four: Array[TechniqueData] = known.slice(k, k + 4)
		_prizes.on_moves_offered(moves, squad, PackedInt32Array([k / 4 % 3, 1, 2]), PackedStringArray(["", "", "Niente da imparare"]), [four.slice(0, 1), [], []], [four.slice(1), four, []])
		if k < 32:
			wrong.append_array(_wrong(_prizes, _prizes.board().texts))
			wrong.append_array(_missing(_prizes.board(), ["1 scordate", "%d da imparare" % (four.size() - 1)]))
		_prizes._show_moves(0)
		wrong.append_array(_wrong(_prizes, _prizes.board().texts))
		_prizes._show_moves(1)
		wrong.append_array(_wrong(_prizes, _prizes.board().texts))
		for j: int in four.size():
			_prizes.look_at_choice(j)
			wrong.append_array(_missing(_prizes.board(), [four[j].display_name, TechniqueInfo.duel_line(four[j]), TechniqueInfo.character_line(four[j])]))
	_check(wrong.is_empty(), "le mosse scordate: %d mosse, quattro alla volta" % known.size(), wrong)
	wrong = PackedStringArray()
	for file: String in LINES:
		var line: MonsterData = load("res://data/monsters/%s.tres" % file) as MonsterData
		for stage: int in 3:
			for full: int in 3:
				_prizes.on_places_offered(place, line if stage > 0 else null, stage, 3, 2, full != 1, full != 2)
				wrong.append_array(_wrong(_prizes, _prizes.board().texts))
				if full == 0:
					wrong.append_array(_missing(_prizes.board(), ["4 3 posti", "Entra subito %s." % line.name_at(stage) if stage > 0 else "Resta vuoto fino al prossimo patto."]))
	_check(wrong.is_empty(), "un posto in più, in campo o in riserva", wrong)
	await _photo("premio_posto")
	# Tasti e clic.
	var squad: Array[MonsterData] = _squad(0, 4)
	_prizes.on_stages_offered(evolution, squad, PackedInt32Array([0, 0, 1, 0]), PackedStringArray(["", "", "", "In riserva"]), 0)
	await _photo("premio_evolve_1")
	await _settle()
	await _key(KEY_D)
	await _photo("premio_evolve_2")
	await _key(KEY_4)
	await _click(_prizes.board().rect_of(3, true).get_center())
	_check(_got == [["no"], ["no"]] and _prizes.page() == ZonesPrizeScreen.Page.WHO, "chi è in riserva non si prende, né col tasto né col clic", [str(_got)])
	_prizes.look_at_choice(3)
	await _photo("premio_evolve_riserva")
	_prizes.look_at_choice(1)
	await _key(KEY_ENTER)
	_check(_got.back() == ["mostro", 1] and _prizes.page() == ZonesPrizeScreen.Page.CLOSED, "Invio prende quello guardato", [str(_got)])
	_got.clear()
	_prizes.on_moves_offered(moves, squad, PackedInt32Array([0, 0, 1, 0]), PackedStringArray(["", "", "", "In riserva"]), [known.slice(0, 1), [], [], []], [known.slice(1, 5), known.slice(5, 7), [], []])
	await _photo("premio_mosse_chi")
	await _settle()
	await _key(KEY_1)
	await _photo("premio_mosse_quale")
	await _settle()
	_check(_prizes.page() == ZonesPrizeScreen.Page.MOVE and _prizes.choice_count() == 4, "preso il mostro, quattro mosse")
	await _key(KEY_ESCAPE)
	await _settle()
	_check(_prizes.page() == ZonesPrizeScreen.Page.WHO and _prizes.choice_count() == 4, "Esc torna ai mostri")
	await _key(KEY_1)
	await _settle()
	await _key(KEY_S)
	await _click(_prizes.board().rect_of(1, true).get_center())
	_check(_got == [["mossa", 0, known[1]]], "S e clic sulla seconda: presa quella", [str(_got)])
	_got.clear()
	_prizes.on_stages_offered(evolution, squad, PackedInt32Array([0, 0, 1, 0]), PackedStringArray(["", "", "", ""]), 0)
	await _settle()
	await _click(_prizes.shown_keys()[0].get_global_rect().get_center())
	_check(_got == [["dopo"]], "\"Dopo\": il premio resta", [str(_got)])
	_got.clear()


# --- La squadra offerta -------------------------------------------------------------------------

func _check_offers() -> void:
	var notes: Dictionary[TypeData, String] = {}
	for file: String in LINES:
		notes[(load("res://data/monsters/%s.tres" % file) as MonsterData).primary_type] = "Rompe la Palude di miasmi: 2 sulla mappa"
	_offers.on_keys_changed(notes)
	for places: int in range(2, 5):
		var wrong: PackedStringArray = PackedStringArray()
		for from: int in LINES.size():
			var three: Array[MonsterData] = _squad(from, 3)
			for which: int in 3:
				var passives: Array[PassiveData] = []
				for line: MonsterData in three:
					passives.append(line.hidden_passive if which == 2 else line.passives[which])
				_offers.on_offered(three, passives, _squad(from + 3, places - 1), places, which == 0, places == 2 or which == 0)
				wrong.append_array(_wrong(_offers, _offers.board().texts))
				for k: int in 3:
					_offers.look_at_choice(k)
					var told: Array = [three[k].name_at(0), three[k].primary_type.display_name, passives[k].display_name, passives[k].description, "Rompe la Palude", TechniqueInfo.nature_line(three[k]), "Forte contro " if three[k].elements(0).any(func(one: TypeData) -> bool: return one.display_name != "Corruzione") else "Non è forte su nessuno.", "Debole a", "Posto %d di %d" % [places, places]]
					for move: TechniqueData in three[k].start_move_choices() + three[k].signature_moves_at(0):
						told.append(move.display_name)
					wrong.append_array(_missing(_offers.board(), told))
				for k: int in 3:
					_offers.on_moves_asked(three[k], passives[k], _squad(from + 3, places - 1), places)
					wrong.append_array(_wrong(_offers, _offers.board().texts))
					var choices: Array[TechniqueData] = three[k].start_move_choices()
					for j: int in choices.size():
						_offers.look_at_choice(j)
						wrong.append_array(_missing(_offers.board(), [choices[j].display_name, TechniqueInfo.duel_line(choices[j]), TechniqueInfo.character_line(choices[j]), passives[k].full_text()]))
		_check(wrong.is_empty(), "le offerte e le loro mosse, con %d posti" % places, wrong)
	await _check_places()
	await _check_visit()
	var three: Array[MonsterData] = _squad(1, 3)
	var passives: Array[PassiveData] = []
	for line: MonsterData in three:
		passives.append(line.passives[0])
	_offers._shut()
	_offers.on_offered(three, passives, _squad(0, 1), 4, true, true)
	await _photo("offerte_1", 300)
	await _settle()
	await _key(KEY_D)
	await _key(KEY_D)
	await _photo("offerte_3", 120)
	await _click(_offers.board().rect_of(1, true).get_center())
	_check(_got == [["offerta", 1]], "clic sul ritratto di mezzo: presa lei", [str(_got)])
	await _click(_offers.shown_keys()[1].get_global_rect().get_center())
	await _key(KEY_4)
	_check(_got.slice(1) == [["altre"], ["altre"]], "clic e tasto 4: altre tre", [str(_got)])
	_got.clear()
	_offers.on_offered(three, passives, _squad(0, 1), 4, false, true)
	await _settle()
	await _key(KEY_4)
	await _key(KEY_ESCAPE)
	_check(_got == [["no"], ["indietro"]] and _offers.page() == ZonesOfferScreen.Page.CLOSED, "già cambiate: il 4 è rifiutato; Esc torna al primo mostro", [str(_got)])
	_got.clear()
	_offers.on_offered(three, passives, _squad(0, 1), 4, false, true)
	_offers.on_moves_asked(three[1], passives[1], _squad(0, 1), 4)
	await _photo("offerte_mosse", 200)
	await _settle()
	var choices: Array[TechniqueData] = three[1].start_move_choices()
	_check(_offers.board().seats().filter(func(seat: ZonesOfferBoard.Seat) -> bool: return seat.picture != null).size() == 2 and _offers.slabs().size() == choices.size(), "la creatura presa è già al suo posto; una lastra per mossa")
	await _key(KEY_Q)
	await _key(KEY_ENTER)
	_check(_got == [["no"]] and _offers.shown_keys()[1].shown().contains("manca"), "con una mossa in meno Invio è rifiutato", [str(_got)])
	await _key(KEY_S)
	await _key(KEY_S)
	await _click(_offers.slab_place(2) + Vector2(400.0, 40.0))
	await _key(KEY_ENTER)
	var want: Array[TechniqueData] = [choices[1], choices[2]]
	_check(_got.back() == ["mosse", want] and _offers.page() == ZonesOfferScreen.Page.CLOSED, "clic sulla terza e Invio: entra con %s e %s" % [want[0].display_name, want[1].display_name], [str(_got)])
	_got.clear()
	var moth: MonsterData = load("res://data/monsters/falena.tres") as MonsterData
	_offers.on_offered(three, passives, _squad(0, 1), 4, false, true)
	_offers.on_moves_asked(moth, moth.passives[0], _squad(0, 1), 4)
	await _settle()
	await _photo("offerte_due_elementi")
	var own: int = _offers._choices.find_custom(func(move: TechniqueData) -> bool: return move.owner_element)
	await _key(KEY_J)
	var turned: bool = _offers.slabs()[own].tones == Enamel.element(moth.secondary_type)
	await _key(KEY_J)
	_check(turned and _offers.slabs()[own].tones == Enamel.element(moth.primary_type), "chi ha due elementi: J cambia quello di Assalto e Stuzzica, e torna")
	_offers._shut()
	_got.clear()


# Ogni habitat: chi ci vive sta sempre sul terreno, dentro il posto e nello schermo, a sinistra delle scritte, per
# tutta la giornata; e la giornata finisce dove comincia.
func _check_places() -> void:
	var wrong: PackedStringArray = PackedStringArray()
	var elements: Dictionary[TypeData, bool] = {}
	for data: HabitatData in HabitatStage.CONFIG.places:
		elements[data.element] = true
		var last: Vector3 = data.planted(data.day[-1].to)
		if last.distance_to(data.planted(data.day[0].to)) > 0.05:
			wrong.append("%s: la giornata finisce altrove" % data.element.display_name)
		if data.day.filter(func(step: HabitatStep) -> bool: return step.does == HabitatStep.Does.EAT).is_empty():
			wrong.append("%s: non mangia mai" % data.element.display_name)
		if data.sound == null or not ResourceLoader.exists(data.model):
			wrong.append("%s: manca il suono o il modello" % data.element.display_name)
	for file: String in LINES:
		var line: MonsterData = load("res://data/monsters/%s.tres" % file) as MonsterData
		if not elements.has(line.primary_type):
			wrong.append("%s non ha un habitat" % line.name_at(0))
	_check(wrong.is_empty() and elements.size() == HabitatStage.CONFIG.places.size(), "un habitat per ogni elemento, con la sua giornata che gira in tondo", wrong)
	for from: int in LINES.size():
		var line: MonsterData = _squad(from, 1)[0]
		_offers._shut()
		await _frames(2)
		_offers.on_offered([line, _squad(from + 1, 1)[0], _squad(from + 2, 1)[0]], [line.passives[0], line.passives[0], line.passives[0]], [], 4, true, true)
		var stage: HabitatStage = _offers.stage()
		await _frames(150)
		var out: PackedStringArray = PackedStringArray()
		var guest: HabitatGuest = stage.shown_guest()
		var data: HabitatData = stage.shown_place().data
		var seen: Dictionary[int, bool] = {}
		var left: int = int(data.day.reduce(func(sum: float, step: HabitatStep) -> float: return sum + step.seconds, 0.0) * 60.0) + 60
		# Una giornata intera, a passi: guardo un fotogramma ogni quattro.
		for k: int in left:
			await get_tree().process_frame
			if k % 4 != 0:
				continue
			seen[guest.step()] = true
			var at: Vector2 = stage.guest_on_screen()
			var spot: Vector3 = guest.spot()
			if at.x < 0.04 or at.x > 0.47 or at.y < 0.18 or at.y > 0.78:
				out.append("passo %d: a %.2f, %.2f dello schermo" % [guest.step(), at.x, at.y])
			if data.day[guest.step()].does != HabitatStep.Does.SWIM and not data.has_water and spot.y < data.ground_at(spot.x, spot.z) - 0.12:
				out.append("passo %d: sotto terra di %.2f" % [guest.step(), data.ground_at(spot.x, spot.z) - spot.y])
		if seen.size() != data.day.size():
			out.append("visti %d passi su %d" % [seen.size(), data.day.size()])
		_check(out.is_empty(), "%s vive nel suo posto (%s): una giornata di %d passi, sempre sotto gli occhi" % [line.name_at(0), data.element.display_name, data.day.size()], [str(out.size())] + Array(out.slice(0, 5)))
	await _check_arrivals()
	_got.clear()


# Arrivando con una frustata da una creatura che si sta muovendo, a qualunque punto della sua giornata: non finisce
# mai dietro le scritte.
func _check_arrivals() -> void:
	var out: PackedStringArray = PackedStringArray()
	for from: int in LINES.size():
		var line: MonsterData = _squad(from, 1)[0]
		var other: MonsterData = _squad(from + 1, 1)[0]
		_offers.on_offered([other, line, _squad(from + 2, 1)[0]], [line.passives[0], line.passives[0], line.passives[0]], [], 4, true, true)
		var stage: HabitatStage = _offers.stage()
		for turn: int in 6:
			_offers.look_at_choice(0)
			await _frames(97)
			_offers.look_at_choice(1)
			await _frames(16)
			for k: int in 70:
				await get_tree().process_frame
				var at: float = stage.guest_on_screen().x
				if not stage.is_whipping() and (at < 0.02 or at > 0.48):
					out.append("%s, passo %d: a %.2f" % [line.name_at(0), stage.shown_guest().step(), at])
	_check(out.is_empty(), "arrivando da chi si muove la si vede subito, e non finisce dietro le scritte", [str(out.size())] + Array(out.slice(0, 8)))


# La visita: prima si guarda, poi le scritte; si va da una all'altra senza stacchi; presa una, corre davanti e prova
# le mosse che si guardano; chiusa la schermata non resta niente.
func _check_visit() -> void:
	_offers._shut()
	await _frames(60)
	_check(_offers.stage() == null and not get_viewport().disable_3d, "chiusa la schermata gli habitat si buttano, e il gioco dietro si disegna")
	var three: Array[MonsterData] = _squad(1, 3)
	var passives: Array[PassiveData] = [three[0].passives[0], three[1].passives[0], three[2].passives[0]]
	var first: Array[MonsterData] = _squad(0, 1)
	_offers.on_offered(three, passives, first, 4, true, true)
	var stage: HabitatStage = _offers.stage()
	_check(not _offers.board().is_out() and _offers.shown_keys().is_empty(), "prima si guarda: niente scritte")
	await _key(KEY_ENTER)
	_check(_got.is_empty() and _offers.board().is_out(), "il primo tasto fa solo comparire le scritte", [str(_got)])
	var watch: Array[float] = [0.0, 0.0]
	await _ride(stage, 120, watch)
	_check(stage.home_count() == 3 and three.all(func(one: MonsterData) -> bool: return stage.guest_of(one) != null and stage.guest_of(one).body != null), "le tre vivono, con le ossa, ognuna nel suo posto")
	_check(stage.shown_place().data.element == three[0].primary_type, "si comincia dalla prima")
	await _key(KEY_D)
	_check(stage.is_whipping(), "D: la telecamera parte")
	await _key(KEY_D)
	await _ride(stage, 40, watch)
	var seen_at: float = stage.guest_on_screen().x
	_check(seen_at > 0.04 and seen_at < 0.45, "arrivati, lei è già a sinistra delle scritte (%.2f)" % seen_at)
	_check(stage.shown_guest() == stage.guest_of(three[2]) and not stage.is_whipping(), "D due volte di fila: si è dalla terza")
	await _key(KEY_A)
	await _ride(stage, 20, watch)
	await _key(KEY_A)
	await _key(KEY_D)
	await _ride(stage, 90, watch)
	_check(stage.shown_guest() == stage.guest_of(three[1]) and [stage.guest_of(three[0]), stage.guest_of(three[2])].all(func(one: HabitatGuest) -> bool: return not one.is_visible_in_tree()), "avanti e indietro in fretta: si finisce da quella guardata, e si vede solo lei")
	_check(watch[0] < 0.6 and watch[1] < 9.0, "la telecamera non salta mai, nemmeno nella frustata (al più %.2f unità e %.1f gradi a fotogramma)" % watch)
	_offers.on_moves_asked(three[1], passives[1], first.duplicate(), 4)
	watch = [0.0, 0.0]
	await _ride(stage, 150, watch)
	var guest: HabitatGuest = stage.guest_of(three[1])
	_check(stage.home_count() == 1 and guest.mode() == HabitatGuest.Mode.TRIES and guest.spot().distance_to(stage.shown_place().data.planted(stage.shown_place().data.stand)) < 0.6, "presa: le altre due non ci sono più, lei è davanti")
	_check(watch[0] < 0.35 and watch[1] < 3.0, "andandole davanti la telecamera è dolce (al più %.2f unità e %.1f gradi)" % watch)
	_offers.on_offered(three, passives, first, 4, true, true)
	_offers.look_at_choice(1)
	await _frames(90)
	_check(stage.guest_of(three[1]) == guest and guest.mode() == HabitatGuest.Mode.LIVES and stage.effects_count() == 0, "tornati indietro: riprende la sua giornata")
	_got.clear()
	await _check_tries(stage)
	# Due dello stesso elemento non capitano oggi, ma una linea nuova può averlo: ognuna ha il suo posto.
	var twin: MonsterData = three[0].duplicate() as MonsterData
	_offers.on_offered([three[0], twin, three[2]], passives, first, 4, true, true)
	await _frames(60)
	_offers.look_at_choice(1)
	await _frames(60)
	_check(stage.home_count() == 3 and stage.shown_guest() == stage.guest_of(twin) and stage.guest_of(three[0]) != stage.guest_of(twin), "due dello stesso elemento: due posti, uno per una")
	_got.clear()


# Ogni mossa d'inizio di ogni mostro: guardandola la prova, col suo disegno.
func _check_tries(stage: HabitatStage) -> void:
	for from: int in LINES.size():
		var line: MonsterData = _squad(from, 1)[0]
		_offers.on_moves_asked(line, line.passives[0], [], 4)
		await _frames(110)
		var guest: HabitatGuest = stage.guest_of(line)
		var still: PackedStringArray = PackedStringArray()
		var choices: Array[TechniqueData] = line.start_move_choices()
		for k: int in choices.size():
			_offers.look_at_choice(k)
			if k == 0:
				_offers.look_at_choice(1)
				_offers.look_at_choice(0)
			var most: int = 0
			var has_moved: bool = false
			var rest: String = guest.move_name("stand")
			for frame: int in 70:
				await get_tree().process_frame
				most = maxi(most, stage.effects_count())
				var at: float = stage.guest_on_screen().x
				if frame > 40 and (at < 0.03 or at > 0.51):
					still.append("%s: a %.2f dello schermo" % [choices[k].display_name, at])
				has_moved = has_moved or guest.body != null and guest.body.clip != rest
			if most == 0 or not has_moved:
				still.append("%s: %d disegni, %s" % [choices[k].display_name, most, "si muove" if has_moved else "ferma"])
		_check(still.is_empty(), "%s prova davvero le sue %d mosse" % [line.name_at(0), choices.size()], still)


# Lascia andare la scena per tanti fotogrammi e segna quanto la telecamera si è mossa al più da uno all'altro (lo
# scambio del posto, al colmo della frustata, non conta: lì l'immagine è una striscia).
func _ride(stage: HabitatStage, frames: int, most: Array[float]) -> void:
	var camera: Camera3D = stage.camera()
	for k: int in frames:
		var old: Transform3D = camera.global_transform
		var place: HabitatPlace = stage.shown_place()
		await get_tree().process_frame
		if k > 1 and place == stage.shown_place():
			most[0] = maxf(most[0], old.origin.distance_to(camera.global_position))
			most[1] = maxf(most[1], rad_to_deg(old.basis.z.angle_to(camera.global_basis.z)))


# --- La tana ------------------------------------------------------------------------------------

func _check_lair() -> void:
	var config: ZonesConfig = _lair.config.duplicate() as ZonesConfig
	for file: String in BOSSES:
		var wrong: PackedStringArray = PackedStringArray()
		config.boss = load("res://data/bosses/%s.tres" % file) as BossData
		_lair.on_run_drawn(config)
		if config.boss.body.portrait.get_image().get_used_rect().position.y < 1:
			wrong.append("il ritratto ha la testa tagliata")
		for freed: int in 6:
			_reveal._most = freed
			_reveal._known = mini(freed, ZonesReveal.FOR_ATTACKS)
			_reveal._open = true
			_reveal.config = config
			_reveal._portrait = config.boss.body.portrait
			_lair.on_sight_changed(_reveal.sight())
			for veins: Array in VEINS:
				_lair._veins = PackedStringArray(veins)
				for alone: bool in [false, true]:
					_lair._alone = alone
					_lair.on_confirm_offered(0.6375, 0.85, 5 - freed, freed, 2)
					wrong.append_array(_wrong(_lair, _lair.board().texts))
					var told: Array = [_reveal.sight().display_name, "Entra adesso", "Non ancora", "Non si torna indietro", _reveal.sight().element_names(), "85%", str(roundi(config.boss.max_hp * 0.6375)), _reveal.sight().rule, _reveal.sight().weak_names(), ZonesLairScreen.ALONE_TEXT if alone else ""]
					told.append_array(veins)
					wrong.append_array(_missing(_lair.board(), told))
				_lair._alone = false
				wrong.append_array(_wrong(_lair, _lair.board().texts))
				_lair.look_at_choice(1)
				var later: Array = ["Entra adesso", "Non ancora", _lair.facts()[1].sentence, "Alle 20:00 arriva da solo", "La tana resta aperta", str(roundi(config.boss.max_hp * config.boss_life.y)), str(roundi(config.boss.max_hp * 0.6375)), "100%", "85%", "2 altari coi loro cimeli"]
				if freed < 5:
					later.append("1 roccaforte da liberare" if freed == 4 else "%d roccaforti da liberare" % (5 - freed))
				if freed > 0:
					later.append("1 premio acceso" if freed == 1 else "%d premi accesi" % freed)
				wrong.append_array(_missing(_lair.board(), later))
		_check(wrong.is_empty(), "%s: quello che se ne sa si legge, da zero a cinque roccaforti" % file, wrong)
	config.boss = load("res://data/bosses/rampasso.tres") as BossData
	_reveal._most = 1
	_reveal._known = mini(1, ZonesReveal.FOR_ATTACKS)
	_reveal._open = false
	_reveal._portrait = config.boss.body.portrait
	_lair._veins = PackedStringArray()
	_lair.on_run_drawn(config)
	_lair.on_sight_changed(_reveal.sight())
	_lair.on_confirm_offered(0.7, 0.8, 4, 1, 0)
	var hidden: PackedStringArray = _wrong(_lair, _lair.board().texts)
	_check(hidden.is_empty() and _missing(_lair.board(), ["???"]).is_empty(), "chi è ancora un mistero resta \"???\"", hidden)
	await _photo("tana_mistero")
	_reveal._most = 4
	_reveal._known = mini(4, ZonesReveal.FOR_ATTACKS)
	_reveal._open = true
	_lair._veins = PackedStringArray(["occhi", "cuore"])
	_lair.on_sight_changed(_reveal.sight())
	_lair.on_confirm_offered(0.6375, 0.85, 1, 2, 1)
	await _photo("tana_entra")
	await _settle()
	await _key(KEY_D)
	await _photo("tana_non_ancora")
	await _key(KEY_ENTER)
	_check(_got == [["non ancora"]] and not _lair.is_open(), "D e Invio: non ancora", [str(_got)])
	_got.clear()
	_lair.on_confirm_offered(0.6375, 0.85, 1, 2, 1)
	await _settle()
	await _key(KEY_1)
	_check(_got == [["entra"]], "1: si entra", [str(_got)])
	_got.clear()
	# Col Seme testardo.
	var wrong: PackedStringArray = PackedStringArray()
	for from: int in LINES.size():
		for count: int in [2, 3, 4]:
			var seeds: Array[TypeData] = []
			for line: MonsterData in _squad(from, count):
				seeds.append(line.primary_type)
			_lair.on_seed_elements_changed(seeds)
			_lair.on_confirm_offered(0.6375, 0.85, 1, 2, 1)
			_lair._offer_marks()
			wrong.append_array(_wrong(_lair, _lair.board().texts))
			for k: int in count:
				_lair.look_at_choice(k)
				wrong.append_array(_missing(_lair.board(), [_lair.facts()[k].sentence, "col segno %s" % seeds[k].display_name]))
	_check(wrong.is_empty(), "Seme testardo: due, tre e quattro segni", wrong)
	await _photo("tana_segno")
	await _settle()
	await _key(KEY_ESCAPE)
	_check(_lair.is_open() and not _lair.is_marking(), "Esc torna alla conferma")
	await _settle()
	await _click(_lair.board().rect_of(0, true).get_center())
	await _settle()
	await _click(_lair.board().rect_of(1, true).get_center())
	_check(_got.size() == 2 and _got[0][0] == "segno" and _got[1] == ["entra"], "clic su Entra, poi sul secondo segno: si scende col segno", [str(_got)])
	_got.clear()


# --- Da filmare ---------------------------------------------------------------------------------

# "Chi ti segue?" con --write-movie, in due pezzi: dall'arrivo al secondo compagno, e l'ultimo posto.
func _tour(part: int) -> void:
	var team: Array[MonsterData] = _squad(0, 1) if part == 1 else _squad(2, 2)
	var three: Array[MonsterData] = []
	for line: int in ([1, 7, 5] if part == 1 else [4, 6, 0]):
		three.append_array(_squad(line, 1))
	_offer(three, team)
	await _seconds(6.2)
	for k: int in 2:
		_offers.look_at_choice(k + 1)
		await _seconds(3.7)
	var taken: int = 2 if part == 1 else 1
	if part == 2:
		_offers.look_at_choice(1)
		await _seconds(1.5)
	_offers.on_moves_asked(three[taken], three[taken].passives[0], team.duplicate(), 4)
	await _seconds(4.6)
	for k: int in 3:
		_offers.look_at_choice(k + 1)
		await _seconds(2.7)


func _offer(three: Array[MonsterData], team: Array[MonsterData]) -> void:
	var passives: Array[PassiveData] = []
	for line: MonsterData in three:
		passives.append(line.passives[0])
	_offers.on_offered(three, passives, team, 4, true, team.size() == 1)


func _seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


# --- Attrezzi -----------------------------------------------------------------------------------

func _squad(from: int, count: int) -> Array[MonsterData]:
	var out: Array[MonsterData] = []
	for k: int in count:
		out.append(load("res://data/monsters/%s.tres" % LINES[(from + k) % LINES.size()]) as MonsterData)
	return out


func _all_moves() -> Array[TechniqueData]:
	var out: Array[TechniqueData] = []
	for file: String in LINES:
		var line: MonsterData = load("res://data/monsters/%s.tres" % file) as MonsterData
		for move: TechniqueData in line.start_move_choices():
			if not out.has(move):
				out.append(move)
		for entry: MoveEntry in line.level_moves + line.goal_moves + line.stage_moves:
			if not out.has(entry.move):
				out.append(entry.move)
	return out


# Cosa non va, guardando ogni scelta della pagina aperta.
func _wrong(screen: CanvasLayer, texts: Callable) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for k: int in screen.choice_count():
		screen.look_at_choice(k)
		# La lama finisce di allargarsi.
		if screen == _prizes:
			_prizes.board().settle()
		out.append_array(_page_wrong(screen, texts.call()))
	screen.look_at_choice(0)
	return out


func _page_wrong(screen: CanvasLayer, texts: Array[Array]) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var low_left: float = VIEW.y - 14.0 if screen in [_offers, _lair, _prizes] else SQUAD_TOP
	for k: int in texts.size():
		var rect: Rect2 = EnamelBoard.text_rect(texts[k])
		if texts[k][1] < Enamel.CONFIG.smallest:
			out.append("\"%s\" piccola (%d)" % [texts[k][0], texts[k][1]])
		if not Rect2(20.0, 14.0, VIEW.x - 40.0, (low_left if rect.position.x < SQUAD_END else VIEW.y - 14.0) - 14.0).encloses(rect):
			out.append("\"%s\" fuori (%s)" % [texts[k][0], rect])
		for n: int in k:
			if EnamelBoard.text_rect(texts[n]).grow(-3.0).intersects(rect.grow(-3.0)):
				out.append("\"%s\" sopra \"%s\"" % [texts[k][0], texts[n][0]])
		for key: ChoiceKey in screen.shown_keys():
			if key.get_global_rect().intersects(rect):
				out.append("\"%s\" sotto \"%s\"" % [texts[k][0], key.shown()])
	if screen.has_method(&"slabs"):
		var slabs: Array[ChoiceSlab] = screen.slabs()
		for k: int in slabs.size():
			out.append_array(SlabChecks.wrong(slabs[k]))
			var area: Rect2 = Rect2(screen.slab_place(k), slabs[k].size)
			if area.end.x > VIEW.x - 20.0 or area.end.y > SQUAD_TOP:
				out.append("la lastra %d esce (%s)" % [k + 1, area])
			for text: Array in texts:
				if EnamelBoard.text_rect(text).intersects(area.grow(6.0)):
					out.append("\"%s\" sotto la lastra %d" % [text[0], k + 1])
	for key: ChoiceKey in screen.shown_keys():
		var area: Rect2 = key.get_global_rect()
		if area.end.x > VIEW.x or area.end.y > VIEW.y - 8.0 or area.position.x < SQUAD_END:
			out.append("il comando \"%s\" esce (%s)" % [key.shown(), area])
	if screen == _prizes:
		var board: PactBoard = _prizes.board()
		for k: int in _prizes.choice_count():
			var rect: Rect2 = board.rect_of(k, true)
			if rect.position.x < 14.0 or rect.end.x > VIEW.x - 14.0:
				out.append("la lama %d esce (%s)" % [k + 1, rect])
	return out


# Quello che si deve leggere e non si legge.
func _missing(board: EnamelBoard, wanted: Array) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var said: String = " ".join(board.texts().map(func(text: Array) -> String: return text[0])).to_lower()
	for text: Variant in wanted:
		for piece: String in str(text).split("\n", false):
			if not said.contains(piece.to_lower().strip_edges()):
				out.append("manca \"%s\"" % piece)
	return out


func _photo(called: String, frames: int = 40) -> void:
	if _shots.is_empty():
		return
	await _frames(frames)
	RenderingServer.render_loop_enabled = true
	await _frames(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, called])
	RenderingServer.render_loop_enabled = false


func _settle() -> void:
	await get_tree().create_timer(0.5).timeout


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _click(at: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_viewport().push_input(motion, true)
	await _frames(1)
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
		get_viewport().push_input(click, true)
		await _frames(2)


func _check(ok: bool, what: String, more: Array = []) -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("  %s %s%s" % ["ok" if ok else "NO", what, "" if ok or more.is_empty() else ": (%d) %s" % [more.size(), "; ".join(PackedStringArray(more.slice(0, 5)))]])
