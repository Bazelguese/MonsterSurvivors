class_name HudZonesTest
extends Node
## Le zone dello schermo di gioco (interfaccia, passo I1): una cosa sola al centro, due avvisi
## al massimo, i pericoli a sinistra, un tasto alla volta, le condizioni sotto l'orologio.
## Gira nella brughiera vera. Scena: scenes/tests/test_hud_zones.tscn. Dopo "--":
##   --quit-at-end      fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --only=<gruppo>    pieces, game o texts
##   --shots=<cartella> fotografa i momenti (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60. Un testo nuovo dei dati entra da solo nel gruppo "texts".

const EXPECTED: Dictionary[String, int] = {"pieces": 50, "game": 31, "texts": 9}
const START_KEYS: Array[Key] = [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER]
const EVENTS_DIR: String = "res://data/zones_spike/"

@onready var _hud: Hud = $Main/Hud
@onready var _tamer: Tamer = $Main/Tamer
@onready var _time: TimeSystem = $Main/TimeSystem
@onready var _war: ZonesWar = $Main/ZonesWar
@onready var _zones_hud: ZonesHud = $Main/ZonesHud
@onready var _map: ZonesMap = $Main/ZonesMap
@onready var _event_hud: ZonesEventHud = $Main/ZonesEventHud
@onready var _errand_hud: ZonesErrandHud = $Main/ZonesErrandHud
@onready var _giant: ZonesGiant = $Main/ZonesGiant
@onready var _giant_hud: ZonesGiantHud = $Main/ZonesGiantHud

var _center: HudCenter
var _notices: HudNotices
var _prompt: HudPrompt
var _conditions: HudConditions
var _shots: String = ""
var _only: String = ""
var _checks: int = 0
var _failed: int = 0
var _errors: ScriptErrors = ScriptErrors.new()


func _enter_tree() -> void:
	($Main/SquadSelect as ZonesSquadSelect).offers = false
	($Main/ZonesDraw as ZonesDraw).with_events = false
	($Main/ZonesDraw as ZonesDraw).with_storm = false
	($Main/ZonesDraw as ZonesDraw).with_quarter = false


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		if not _shots.is_empty():
			RenderingServer.render_loop_enabled = false
		_run.call_deferred()


func _run() -> void:
	_tamer.hp_changed.connect(func(hp: int, max_hp: int) -> void:
		if hp < max_hp * 0.6:
			_tamer.on_heal_requested.call_deferred(1.0))
	($Main/ZonesDraw as ZonesDraw).code = "PROVA2"
	OS.add_logger(_errors)
	await _frames(5)
	for code: Key in START_KEYS:
		await _key(code)
	await _frames(5)
	# Niente livelli: una carta aperta fermerebbe il gioco in mezzo ai controlli.
	($Main/ProgressionSystem as ProgressionSystem).on_xp_scaled(0.0)
	($Main/MonsterLevels as MonsterLevels).on_xp_scaled(0.0)
	_center = _hud.piece(HudMessage.Zone.CENTER)
	_notices = _hud.piece(HudMessage.Zone.NOTICE)
	_prompt = _hud.piece(HudMessage.Zone.PROMPT)
	_conditions = _hud.piece(HudMessage.Zone.CONDITION)
	var expected: int = 1
	for group: String in EXPECTED:
		if _only.is_empty() or _only == group:
			expected += EXPECTED[group]
			await call("_group_" + group)
	# Per ultime: lasciano in campo un élite vero.
	if not _shots.is_empty():
		await _photograph()
	OS.remove_logger(_errors)
	_check(_errors.count == 0 and _errors.engine == 0, "nessun errore, di script o del motore", "%s %s" % [_errors.first, _errors.first_engine])
	if _checks != expected:
		_failed += 1
		print("[NO] controlli fatti: %d, attesi: %d" % [_checks, expected])
	print("Zone dello schermo: %s (%d controlli, %d sbagliati)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


# --- I pezzi, con messaggi finti ------------------------------------------------------------

func _group_pieces() -> void:
	_away_from_all()
	await _frames(4)
	_tell(HudMessage.Zone.NOTICE, &"", null)
	# Dieci annunci insieme.
	for n: int in 10:
		_tell(HudMessage.Zone.NOTICE, &"", HudMessage.say("Annuncio %d" % n, "di prova"))
	var seen: Dictionary[String, int] = {}
	var most: int = 0
	var frames: int = 0
	while not _notices.shown().is_empty() and frames < 60 * 40:
		most = maxi(most, _notices.shown().size())
		for message: HudMessage in _notices.shown():
			seen[message.title] = seen.get(message.title, 0) + 1
		await _frames(1)
		frames += 1
	_check(most <= HudNotices.MOST and seen.size() == 10, "dieci annunci insieme: mai più di due, e si leggono tutti", [most, seen.size()])
	_check(seen.values().min() >= 118, "ognuno per almeno due secondi", seen)
	_check(absf(seen.get("Annuncio 9", 0) - 240.0) < 4.0, "l'ultimo, senza nessuno dietro, quattro secondi", seen.get("Annuncio 9", 0))
	# Due conti alla rovescia aperti.
	_tell(HudMessage.Zone.NOTICE, &"one", _counted("Primo", 30.0))
	_tell(HudMessage.Zone.NOTICE, &"two", _counted("Secondo", 20.0))
	_check(_titles() == PackedStringArray(["Secondo", "Primo"]), "due conti alla rovescia: l'ultimo arrivato sopra", _titles())
	_tell(HudMessage.Zone.NOTICE, &"", HudMessage.say("Notizia"))
	_check(_titles() == PackedStringArray(["Notizia", "Secondo"]), "e arriva un annuncio: ha il suo posto lo stesso", _titles())
	var danger: HudMessage = HudMessage.say("Zampata", "Esci dal cerchio!", Color.ORANGE)
	danger.danger = true
	_tell(HudMessage.Zone.NOTICE, &"danger", danger)
	_check(_hud.alert().shown() == danger and _titles() == PackedStringArray(["Notizia", "Secondo"]), "un pericolo ha la sua lastra a sinistra, e gli avvisi restano", _titles())
	await _frames(20)
	_check(_hud.alert().frame().end.x < get_viewport().get_visible_rect().size.x * 0.35, "e non copre il centro, da cui si scappa", _hud.alert().frame())
	_tell(HudMessage.Zone.NOTICE, &"danger", null)
	_check(_hud.alert().shown() == null, "passato, se ne va")
	await _frames(250)
	_check(_titles().is_empty() or _titles() == PackedStringArray(["Secondo", "Primo"]), "finito l'annuncio restano i conti alla rovescia", _titles())
	await _frames(120)
	_check(_titles().is_empty() and _notices.tabs() == PackedStringArray(["Secondo", "Primo"]), "poi si richiudono in due linguette", _notices.tabs())
	_tell(HudMessage.Zone.NOTICE, &"one", null)
	_tell(HudMessage.Zone.NOTICE, &"two", null)
	# Risposta a un tasto.
	_tell(HudMessage.Zone.NOTICE, &"", HudMessage.say("Lunga"))
	_tell(HudMessage.Zone.NOTICE, &"", HudMessage.say("In coda"))
	var answer: HudMessage = HudMessage.say("Non puoi salire")
	answer.urgent = true
	_tell(HudMessage.Zone.NOTICE, &"", answer)
	await _frames(55)
	_check(_titles() == PackedStringArray(["Non puoi salire"]), "la risposta a un tasto non fa la fila", _titles())
	_tell(HudMessage.Zone.NOTICE, &"", answer)
	_check(_notices.waiting() == 1, "ripetuta, non si mette in fila di nuovo", _notices.waiting())
	var other: HudMessage = HudMessage.say("È a terra")
	other.urgent = true
	_tell(HudMessage.Zone.NOTICE, &"", other)
	_check(_titles() == PackedStringArray(["È a terra"]) and _notices.waiting() == 1, "un'altra risposta prende subito il suo posto", _titles())
	_tell(HudMessage.Zone.NOTICE, &"", HudMessage.say("Ultima"))
	var soon: HudMessage = HudMessage.say("Serve adesso")
	soon.first = true
	_tell(HudMessage.Zone.NOTICE, &"", soon)
	_check(_notices.waiting_titles()[0] == "Serve adesso" and _titles() == PackedStringArray(["È a terra"]), "una notizia che serve subito passa davanti alla fila", _notices.waiting_titles())
	_tell(HudMessage.Zone.NOTICE, &"", null)
	_check(_notices.shown().is_empty(), "quando cambia tutto la fila si svuota")
	# Le scritte sul mondo non finiscono dietro i cartelli.
	var card: HudMessage = HudMessage.say("Un avviso", "con la sua riga")
	_tell(HudMessage.Zone.NOTICE, &"card", card)
	await _frames(20)
	var board: Rect2 = _notices.frame()
	_check(_zones_hud._boards.has(board) and _errand_hud._boards.has(board), "chi scrive sul mondo sa dove sono i cartelli", _zones_hud._boards)
	var under: Vector2 = HudPiece.below([board, Rect2(board.position.x, board.end.y + 10.0, board.size.x, 30.0)], board.get_center(), 200.0, 26.0, 8.0)
	_check(under.x == board.get_center().x and under.y - 26.0 > board.end.y + 40.0, "un nome dietro due cartelli scende sotto tutti e due", under)
	var clear: Vector2 = Vector2(board.position.x - 140.0, board.get_center().y)
	_check(HudPiece.below([board], clear, 200.0, 26.0, 8.0) == clear, "un nome di fianco resta dov'è")
	_tell(HudMessage.Zone.NOTICE, &"card", null)
	await _drawer()
	await _breathe()
	# I fuggiaschi arrivano quasi insieme: dopo il primo, un avviso solo.
	for k: int in 4:
		_zones_hud.on_alarm_raised(k, 150)
	var places: PackedStringArray = PackedStringArray()
	for k: int in range(1, 4):
		places.append(_zones_hud.config.strongholds[k].display_name)
	_check(_notices.waiting_titles() == PackedStringArray(["3 eserciti in allarme"]) and _notices._queue[0].line == "+150 nemici ognuno: %s" % ", ".join(places), "quattro allarmi insieme: il primo, e uno per gli altri tre", _notices.waiting_titles())
	_zones_hud.on_alarm_raised(1, 90)
	_check(_notices.waiting() == 2, "un allarme con altri numeri resta da solo", _notices.waiting_titles())
	_tell(HudMessage.Zone.NOTICE, &"", null)
	# Il centro.
	_tell(HudMessage.Zone.CENTER, &"t_place", _ranked("Luogo", HudMessage.Rank.PLACE))
	_tell(HudMessage.Zone.CENTER, &"t_errand", _ranked("Attività", HudMessage.Rank.ERRAND))
	_check(_center.shown().title == "Luogo", "al centro la roccaforte vince sull'attività", _center.shown().title)
	_tell(HudMessage.Zone.CENTER, &"t_event", _ranked("Evento", HudMessage.Rank.EVENT))
	_check(_center.shown().title == "Evento", "e l'evento sulla roccaforte", _center.shown().title)
	_tell(HudMessage.Zone.CENTER, &"t_event", null)
	_check(_center.shown().title == "Luogo", "finito l'evento torna quella sotto", _center.shown().title)
	_tell(HudMessage.Zone.CENTER, &"t_place", null)
	_tell(HudMessage.Zone.CENTER, &"t_errand", null)
	_check(_center.shown() == null and not _center.frame().has_area(), "finito tutto, niente cartello fantasma")
	# Il tasto.
	_zones_hud._hint_left = 0.0
	await _frames(2)
	var ride: HudMessage = HudMessage.say("Sali")
	ride.key = "1-3"
	var use: HudMessage = HudMessage.say("Usa")
	use.key = "E"
	_tell(HudMessage.Zone.PROMPT, &"t_use", use)
	_tell(HudMessage.Zone.PROMPT, &"t_ride", ride)
	_check(_prompt.shown().title == "Usa", "due tasti insieme: se ne legge uno, quello da premere", _prompt.shown().title)
	_tell(HudMessage.Zone.PROMPT, &"t_use", null)
	_check(_prompt.shown().title == "Sali", "poi l'altro")
	_tell(HudMessage.Zone.PROMPT, &"t_ride", null)
	# L'All-Out.
	_hud.on_all_out_charge_changed(64.0, 100.0, 1.0)
	_check(not _hud.all_out_bar().is_ready() and _hud.all_out_bar().said() == "" and is_equal_approx(_hud.all_out_bar().share(), 0.64), "l'All-Out è pieno quanto la sua carica", _hud.all_out_bar().said())
	_hud.on_all_out_charge_changed(100.0, 100.0, 1.0)
	_check(_hud.all_out_bar().is_ready() and _hud.all_out_bar().share() == 1.0 and _hud._strip.is_charged(), "pieno si accende, e i musi si caricano di luce", _hud.all_out_bar().said())
	_hud.on_all_out_charge_changed(0.0, 100.0, 2.0)
	_check(_hud.all_out_bar().said() == "prossima mossa x2", "dopo dice quanto vale la prossima mossa", _hud.all_out_bar().said())
	_hud.on_all_out_charge_changed(0.0, 100.0, 1.0)
	_check(_hud.tamer_medal().shown()["note"] == "", "giocando niente nome della classe")


# Le notifiche: N apre e chiude il cassetto, tenuto premuto toglie quella in cima.
func _drawer() -> void:
	_tell(HudMessage.Zone.NOTICE, &"", null)
	for n: int in 6:
		_tell(HudMessage.Zone.NOTICE, &"", HudMessage.say("Passato %d" % n, "di prova"))
	for n: int in 6:
		_notices.run(60.0)
	await _frames(2)
	_check(_titles().is_empty() and _notices.tabs().is_empty() and not _notices.frame().has_area(), "letti tutti, sul bordo non resta niente", _notices.tabs())
	for n: int in 3:
		_tell(HudMessage.Zone.NOTICE, StringName("d%d" % n), _counted("Conto %d" % n, 90.0))
	_check(_titles().size() == HudNotices.MOST and _notices.tabs() == PackedStringArray(["Conto 0"]), "tre nuovi insieme: due aperti, il terzo è già una linguetta", [_titles(), _notices.tabs()])
	await _frames(int((HudPiece.CONFIG.open_seconds + HudPiece.CONFIG.swell_seconds) * 60.0) + 5)
	var narrow: Rect2 = _notices.frame()
	_check(_notices.tabs().size() == 3 and narrow.size.x < 160.0, "chiusi, sono tre linguette strette", narrow)
	await _key(KEY_N)
	await _frames(20)
	_check(_notices.is_drawer_open() and _titles() == PackedStringArray(["Conto 2", "Conto 1", "Conto 0", "Passato 5", "Passato 4", "Passato 3", "Passato 2"]), "N apre il cassetto: tutti, e gli ultimi quattro annunci passati", _titles())
	_check(_notices.hint().contains("togli") and get_viewport().get_visible_rect().encloses(_notices.frame()), "col tasto spiegato, e dentro lo schermo", _notices.frame())
	await _hold(KEY_N, true)
	await _frames(int(HudPiece.CONFIG.remove_seconds * 60.0) + 4)
	await _hold(KEY_N, false)
	_tell(HudMessage.Zone.NOTICE, &"d2", _counted("Conto 2", 80.0))
	await _frames(3)
	_check(_notices.is_drawer_open() and _titles()[0] == "Conto 1" and not _has("Conto 2"), "tenuto premuto toglie quello in cima, che non torna", _titles())
	await _key(KEY_N)
	await _frames(20)
	_check(not _notices.is_drawer_open() and _titles().is_empty() and _notices.tabs() == PackedStringArray(["Conto 1", "Conto 0"]), "N lo richiude", _notices.tabs())
	_tell(HudMessage.Zone.NOTICE, &"d2", _counted("Un'altra cosa", 80.0))
	_check(_titles() == PackedStringArray(["Un'altra cosa"]), "se ha altro da dire, si riapre", _titles())
	_tell(HudMessage.Zone.NOTICE, &"", HudMessage.say("Un'altra cosa", "annunciata"))
	_tell(HudMessage.Zone.NOTICE, &"", HudMessage.say("Conto 9", "annunciato"))
	_tell(HudMessage.Zone.NOTICE, &"d2", _counted("Conto 9", 80.0))
	_check(_titles() == PackedStringArray(["Conto 9"]), "un annuncio e il suo conto alla rovescia non si leggono due volte", _titles())
	_hud.on_notices_open_changed(false)
	_tell(HudMessage.Zone.NOTICE, &"d3", _counted("Arriva chiuso", 80.0))
	var moment: HudMessage = HudMessage.say("Un momento")
	moment.share = 0.5
	_tell(HudMessage.Zone.NOTICE, &"d4", moment)
	_check(_titles() == PackedStringArray(["Un momento"]) and _notices.tabs().size() == 4, "con l'opzione \"linguette\" arrivano chiusi, tranne chi misura un momento", [_titles(), _notices.tabs()])
	_hud.on_notices_open_changed(true)
	for n: int in 5:
		_tell(HudMessage.Zone.NOTICE, StringName("d%d" % n), null)
	_tell(HudMessage.Zone.NOTICE, &"", null)
	await _key(KEY_N)
	await _frames(5)
	_check(_notices.is_drawer_open() and _notices.hint() == HudNotices.EMPTY, "vuoto, lo dice")
	await _frames(int(HudNotices.EMPTY_SECONDS * 60.0) + 5)
	_check(not _notices.is_drawer_open(), "e si richiude da solo")


# Lo schermo respira: una cosa nuova si legge tutta, poi si ritira; Tab la riapre.
func _breathe() -> void:
	_tell(HudMessage.Zone.NOTICE, &"", null)
	var place: HudMessage = _ranked("Prova", HudMessage.Rank.PLACE)
	place.line = "Cosa fare qui"
	place.label = "nemici"
	place.value = "300"
	_tell(HudMessage.Zone.CENTER, &"b", place)
	var note: HudMessage = _counted("Un conto", 60.0)
	_tell(HudMessage.Zone.NOTICE, &"b", note)
	_tell(HudMessage.Zone.CONDITION, &"b", HudMessage.say("Temporale di prova"))
	await _frames(30)
	var opened: Array[Rect2] = [_center.frame(), _notices.frame(), _conditions.frame()]
	_check(_center.open_rows() == PackedStringArray(["Cosa fare qui"]) and _notices.is_open("Un conto") and _conditions.open_titles() == PackedStringArray(["Temporale di prova"]), "una cosa nuova si legge tutta", _center.open_rows())
	await _frames(int((HudPiece.CONFIG.open_seconds + HudPiece.CONFIG.swell_seconds) * 60.0) + 5)
	_check(_center.open_rows().is_empty() and not _notices.is_open("Un conto") and _conditions.open_titles().is_empty(), "poi si ritira", _center.open_rows())
	_check(_center.shown() == place and _notices.tabs() == PackedStringArray(["Un conto"]) and _conditions.shown().size() == 1, "ma nome, numero, secondi e gemma restano", _titles())
	# Una notizia vera arrivata adesso non conta.
	_tell(HudMessage.Zone.NOTICE, &"", null)
	var closed: Array[Rect2] = [_center.frame(), _notices.frame(), _conditions.frame()]
	_check(range(3).all(func(k: int) -> bool: return closed[k].get_area() < opened[k].get_area() * 0.75), "e occupa meno schermo", [opened, closed])
	# I suoi numeri cambiano: resta aperta finché cambiano.
	place.line = "Cosa fare qui: 9"
	await _frames(30)
	place.line = "Cosa fare qui: 8"
	await _frames(int(HudPiece.CONFIG.live_seconds * 60.0) - 20)
	_check(_center.open_rows().size() == 1, "una riga coi numeri che cambiano resta")
	place.line = "Cosa fare qui"
	await _frames(int((HudPiece.CONFIG.open_seconds + HudPiece.CONFIG.swell_seconds) * 60.0) + 5)
	# Quello che resta da sapere di chi sta dietro si annuncia una volta, anche se i suoi numeri scendono.
	place.brief = "Prova: 300 nemici"
	var foe: HudMessage = _ranked("Un nemico forte", HudMessage.Rank.FOE)
	_tell(HudMessage.Zone.CENTER, &"b2", foe)
	await _frames(30)
	_check(_center.open_rows() == PackedStringArray(["Prova: 300 nemici"]), "chi sta dietro si annuncia", _center.open_rows())
	for n: int in int((HudPiece.CONFIG.open_seconds + HudPiece.CONFIG.swell_seconds) * 60.0) + 5:
		place.brief = "Prova: %d nemici" % (300 - n / 5)
		await _frames(1)
	_check(_center.open_rows().is_empty() and _center.rows(foe).size() == 1, "e poi si ritira anche lui", _center.open_rows())
	_tell(HudMessage.Zone.CENTER, &"b2", null)
	await _hold(KEY_TAB, true)
	await _frames(20)
	_check(_center.open_rows().size() == 1 and _notices.is_open("Un conto") and _conditions.open_titles().size() == 1, "con Tab si rilegge tutto", _center.open_rows())
	await _hold(KEY_TAB, false)
	for zone: HudMessage.Zone in [HudMessage.Zone.CENTER, HudMessage.Zone.NOTICE, HudMessage.Zone.CONDITION]:
		_tell(zone, &"b", null)
	_tell(HudMessage.Zone.NOTICE, &"", null)  # quello che il gioco ha annunciato intanto


# --- Nella partita vera -----------------------------------------------------------------------

func _group_game() -> void:
	_zones_hud._hint_left = HudPiece.CONFIG.start_seconds
	_away_from_all()
	await _frames(3)
	_check(_prompt.shown() != null and _prompt.shown().key == "1-3", "all'inizio si legge come si sale")
	await _frames(int(HudPiece.CONFIG.start_seconds * 30.0) + 5)
	_check(_prompt.shown() != null and _prompt.shown().key == "M", "poi la mappa")
	await _frames(int(HudPiece.CONFIG.start_seconds * 30.0) + 5)
	_check(_prompt.shown() == null, "poi più niente")
	var place: StrongholdData = _war.config.strongholds[0]
	_zones_hud._hints_seen[0] = 0
	_tell(HudMessage.Zone.NOTICE, &"", null)
	_stand(_beside(place, 5.0))
	await _frames(4)
	var said: HudMessage = _center.shown()
	_check(said != null and said.title == place.display_name and said.value == _zones_hud.army_text(0) and said.label == "nemici", "vicino a una roccaforte il centro è lei, coi suoi nemici", said.title if said != null else "")
	_check(said != null and said.mark > 0.0 and said.symbol.is_valid(), "con la tacca del guardiano e il segno del premio")
	# Il suggerimento: le prime due volte.
	var hints: PackedStringArray = PackedStringArray()
	for n: int in 3:
		_stand(_beside(place, 30.0))
		await _frames(10)
		_zones_hud._place_hint_left = 0.0
		_stand(_beside(place, -5.0))
		await _frames(10)
		hints.append(_zones_hud._place_message().line)
	_check(hints[0] == place.trick.hint and hints[1] == place.trick.hint and hints[2] == "Premio: %s" % place.prize.display_name, "il suggerimento del luogo si legge le prime due volte", hints)
	_check(not _titles().has(place.display_name), "e il nome non si ripete fra gli avvisi", _titles())
	_tell(HudMessage.Zone.NOTICE, &"", null)
	_zones_hud.on_column_departed(1, 120)
	_check(_has("Una colonna di 120 è in marcia"), "le notizie della brughiera arrivano fra gli avvisi", _titles())
	_zones_hud.on_mounted_changed(1)
	_zones_hud.on_gait_changed(_war.config.gaits[0])
	await _frames(3)
	_check(_notices.shown()[1].face != null and _notices.shown()[0].face == null, "come corre lo dice il muso di chi porta il domatore; una notizia, nessuno")
	_check(_titles() == PackedStringArray(["Una colonna di 120 è in marcia", _war.config.gaits[0].display_name]), "salire in sella non toglie quello che si sta leggendo", _titles())
	_zones_hud.on_gait_changed(null)
	_zones_hud.on_mounted_changed(-1)
	# Un evento: lontano è un avviso, dentro è il centro.
	var show: ZonesEvents.Show = _show_of(ZonesEventData.Kind.RALLY)
	_stand(_beside(place, 5.0))
	show.phase = ZonesEvents.Phase.CALLING
	show.at = _at() + Vector2(120.0, 0.0)
	_event_hud.on_event_shown(show)
	await _frames(3)
	_check(_has(show.event.display_name) and _center.shown().title == place.display_name, "un evento lontano sta fra gli avvisi, il centro resta", _titles())
	var note: HudMessage = _notice_of(show.event.display_name)
	_check(note.seconds == show.left and note.rows().size() == 3 and note.rows()[2].begins_with("Se lo lasci"), "coi suoi secondi, e appena arriva anche premio e costo", note.rows())
	await _frames(int((HudPiece.CONFIG.open_seconds + HudPiece.CONFIG.open_more_seconds * 2.0) * 60.0) + 5)
	_check(not _has(show.event.display_name) and _notices.tabs().has(show.event.display_name), "dopo dieci secondi ne resta la linguetta", _notices.tabs())
	show.at = _at() + Vector2(0.0, 120.0)
	show.side = "a sud-ovest"
	await _frames(3)
	_check(_notices.tabs().has(show.event.display_name), "e non si riapre se cambia solo da che parte è", _titles())
	show.phase = ZonesEvents.Phase.RUNNING
	show.at = _at()
	await _frames(3)
	said = _center.shown()
	_check(said.title == show.event.display_name and said.value == str(show.count) and not _has(show.event.display_name), "dentro, passa al centro col suo numero", [said.title, said.value])
	_event_hud.on_event_shown(null)
	await _frames(3)
	_check(_center.shown().title == place.display_name and not _has(show.event.display_name), "finito, torna la roccaforte", _center.shown().title)
	# La mappa: il gioco è fermo e gli avvisi aspettano.
	_event_hud.on_event_shown(show)
	_map.on_event_shown(show)
	_tell(HudMessage.Zone.NOTICE, &"", HudMessage.say("Aspetta"))
	await _frames(2)
	await _key(KEY_M)
	var elapsed: float = _notices._elapsed
	await _frames(60)
	_check(_map.is_open() and not _hud.visible and is_equal_approx(_notices._elapsed, elapsed), "con la mappa aperta gli avvisi aspettano", [_notices._elapsed, elapsed])
	var told: String = _map.looked().told()
	for thing: ZonesMapThing in _map.things():
		told = thing.told() if thing.look == ZonesMapThing.Look.EVENT else told
	_check(told.contains("Se lo lasci"), "e dell'evento lì si rilegge tutto", told)
	await _key(KEY_M)
	await _frames(20)
	_check(_has("Aspetta") and _hud.all_out_bar().is_visible_in_tree() and _notices._elapsed > elapsed, "chiusa, riprendono")
	_event_hud.on_event_shown(null)
	_map.on_event_shown(null)
	# Il Focus: la fila si ferma.
	_time.focus = _time.config.focus_max
	await _press(&"focus")
	await _frames(20)
	_tell(HudMessage.Zone.NOTICE, &"", null)
	_tell(HudMessage.Zone.NOTICE, &"", HudMessage.say("Durante il Focus"))
	await _frames(300)
	_check(_time.focus_active and _notices._elapsed == 0.0 and not _hud.play_shown(), "un avviso arrivato nel Focus aspetta", _notices._elapsed)
	await _press(&"focus")
	await _frames(60)
	_check(_has("Durante il Focus") and _notices._elapsed > 0.0, "e si legge dopo", _titles())
	# La scheda di Tab arriva dove sta il tasto: finché si tiene premuto se ne va.
	_tell(HudMessage.Zone.PROMPT, &"t_key", HudMessage.say("Una cosa da fare"))
	await _hold(KEY_TAB, true)
	await _frames(30)
	var hint: CameraHint = $Main/CameraHint
	hint.on_style_changed(false)
	await _frames(3)
	_check(_hud.details_shown() and _prompt.modulate.a == 0.0 and not hint._label.visible, "con la scheda di Tab non ci sono scritte sopra", [_prompt.modulate.a, hint._label.visible])
	await _hold(KEY_TAB, false)
	await _frames(30)
	_check(_prompt.modulate.a == 1.0 and hint._label.visible, "e lasciato il tasto tornano", [_prompt.modulate.a, hint._label.visible])
	hint.on_choosing_changed(true)
	_tell(HudMessage.Zone.PROMPT, &"t_key", null)
	# Mentre si sceglie, niente sotto le scritte della scelta.
	_hud.on_choosing_changed(true)
	await _frames(20)
	var gone: Array[float] = [_hud.all_out_bar().modulate.a, _hud._clock.modulate.a, _hud._clock_total.modulate.a]
	_hud.on_choosing_changed(false)
	await _frames(20)
	_check(gone.max() == 0.0 and _hud.all_out_bar().modulate.a == 1.0 and _hud._clock.modulate.a == 1.0, "mentre si sceglie se ne vanno anche All-Out e orologio", gone)
	# Un élite vicino.
	var foe: FoeHeadline = $Main/FoeHeadline
	var kind: EnemyData = place.guardian
	foe.on_elite_spawned(90001, kind, _at())
	foe.on_elites_changed([90001], [_at() + Vector2(5.0, 0.0)], [50.0], [200.0], [0], [10], [0], [2.0], [0])
	_check(_center.shown().rank == HudMessage.Rank.FOE and _center.shown().value == "25%", "un élite vicino prende il centro, con la sua vita", _center.shown().value)
	_stand(_beside(place, -5.0))
	await _frames(3)
	_check(_center.shown().rank == HudMessage.Rank.FOE and _center.rows(_center.shown())[-1].begins_with("%s: %s" % [place.display_name, _zones_hud.army_text(0)]), "e dentro la roccaforte si legge ancora quanti ne restano", _center.rows(_center.shown()))
	foe.on_elites_changed([90001], [_at() + Vector2(60.0, 0.0)], [50.0], [200.0], [0], [10], [0], [2.0], [0])
	_check(_center.shown().title == place.display_name, "lontano no", _center.shown().title)
	# Il gigante.
	_giant_hud.on_stagger_changed(4, 10)
	_giant_hud.on_phase_changed(ZonesGiant.Phase.WARNING)
	_giant_hud.on_blow_chosen(ZonesGiant.Blow.STOMP, Vector2.ZERO, Vector2.ONE, false)
	_zones_hud.on_descended()
	await _frames(3)
	said = _center.shown()
	_check(said.title == _giant_hud.config.boss.title() and said.lit == 4 and said.notches == 10, "sceso nella tana il centro è il gigante, con le tacche", said.title)
	_check(_hud.alert().shown() != null and _hud.alert().shown().line == "Esci dal cerchio!" and _hud.alert().shown().title.ends_with("!"), "il colpo che arriva è un pericolo, e dice cosa fare", _notices.shown().size())
	_giant_hud.on_phase_changed(ZonesGiant.Phase.STUCK)
	_giant_hud.on_posed(ZonesGiant.Phase.STUCK, 0.25, Vector2.ZERO, Vector2.ZERO)
	await _frames(2)
	_check(_hud.alert().shown() == null and is_equal_approx(_notices.shown()[0].share, 0.75), "a zampa piantata si vede quanto resta", _notices.shown()[0].share)
	_giant_hud.on_phase_changed(ZonesGiant.Phase.HIDDEN)
	await _frames(2)
	_check(_center.shown() == null and _notices.shown().is_empty(), "nella tana le roccaforti non tornano", _titles())
	_zones_hud._descended = false


# --- I testi e i posti -------------------------------------------------------------------------

func _group_texts() -> void:
	# Tutti gli eventi, in tutti e due i modi.
	var small: PackedStringArray = PackedStringArray()
	var frames: Array[Rect2] = []
	var places: Array[StrongholdData] = _war.config.places.duplicate()
	places.sort_custom(func(one: StrongholdData, other: StrongholdData) -> bool: return one.after("di").length() > other.after("di").length())
	# Il boss che si fa vivo, com'è di ogni corpo.
	var shows: Array = ZonesEventData.Kind.values().filter(func(kind: int) -> bool: return kind != ZonesEventData.Kind.VISIT).map(_show_of)
	for file: String in DirAccess.get_files_at("res://data/bosses/visits/"):
		var visit: ZonesEvents.Show = _show_of(ZonesEventData.Kind.VISIT)
		visit.event = visit.event.dressed(load("res://data/bosses/visits/" + file))
		shows.append(visit)
	for show: ZonesEvents.Show in shows:
		show.home = places[0]
		show.side = "a sud-ovest"
		show.rivals = Vector2i(0, 1)
		show.fielded = Vector2i(450, 380)
		_event_hud._show = show
		for phase: ZonesEvents.Phase in [ZonesEvents.Phase.CALLING, ZonesEvents.Phase.RUNNING]:
			show.phase = phase
			_measure(HudNotices.sizes(_event_hud._notice_message()), show.event.display_name, small)
			_measure(_center.sizes(_event_hud._center_message()), show.event.display_name + " (centro)", small)
	_event_hud._show = null
	_check(small.is_empty(), "gli eventi si leggono, lontani e vicini", small)
	small.clear()
	for k: int in _errand_hud.config.errands.size():
		_measure(_center.sizes(_errand_hud._errand_message(k)), _errand_hud.config.errands[k].title(), small)
	_check(small.is_empty(), "le attività si leggono", small)
	small.clear()
	for place: StrongholdData in _war.config.places:
		var message: HudMessage = HudMessage.say(place.display_name, place.trick.hint)
		message.value = "1000"
		message.label = "nemici"
		message.symbol = _war.config.strongholds[0].prize.draw_symbol
		_measure(_center.sizes(message), place.display_name, small)
		_measure(HudNotices.sizes(HudMessage.say("%s è ricaduta!" % place.display_name, "1000 nemici, e il Colosso dentro. Il suo premio resta tuo")), place.display_name, small)
		_measure(HudNotices.sizes(HudMessage.say("%s ha un altro guardiano" % place.display_name, "Il tempo è scaduto")), place.display_name, small)
	var four: Array = places.slice(0, 4).map(func(place: StrongholdData) -> String: return place.display_name)
	_measure(HudNotices.sizes(HudMessage.say("4 eserciti in allarme", "+150 nemici ognuno: %s" % ", ".join(four))), "quattro allarmi", small)
	_check(small.is_empty(), "gli otto luoghi si leggono", small)
	small.clear()
	for file: String in DirAccess.get_files_at(EVENTS_DIR):
		var data: Resource = load(EVENTS_DIR + file.trim_suffix(".remap")) if file.contains(".tres") else null
		if data is ZonesGaitData:
			_measure(HudNotices.sizes(HudMessage.say(data.display_name, data.hint)), file, small)
		elif data is RelicData:
			_measure(HudNotices.sizes(HudMessage.say(data.display_name, data.sentence)), file, small)
		elif data is ZonesPrizeData:
			_measure(HudNotices.sizes(HudMessage.say("Il premio è acceso: %s" % data.display_name, "Prendilo con E quando vuoi: resta lì")), file, small)
		elif data is ZonesQuarterData:
			_measure(HudNotices.sizes(HudMessage.say(data.display_name, "%s. %s" % [data.hint, data.cost])), file, small)
			_measure(HudConditions.sizes(HudMessage.say(data.display_name)), file, small)
			_measure(HudAlert.sizes(HudMessage.say("%s!" % data.display_name, "Il fuoco arriva!")), file, small)
	_check(small.is_empty(), "andature, cimeli, premi e quarti si leggono", small)
	small.clear()
	for boss: BossData in _war.config.bosses:
		var config: ZonesConfig = _giant_hud.config
		_giant_hud.config = _giant_hud.config.duplicate()
		_giant_hud.config.boss = boss
		for blow: int in ZonesGiant.Blow.values():
			_giant_hud._blow = blow
			for phase: int in range(ZonesGiant.Phase.RISING, ZonesGiant.Phase.FALLING + 1):
				_giant_hud._phase = phase
				if _giant_hud.line().is_empty():
					continue
				var task: HudMessage = _giant_hud._task_message()
				_measure(HudAlert.sizes(task) if task.danger else HudNotices.sizes(task), "%s: %s" % [boss.display_name, task.title], small)
		_giant_hud.config = config
	_giant_hud._phase = ZonesGiant.Phase.HIDDEN
	_check(small.is_empty(), "quello che dice il gigante si legge, con ogni boss", small)
	# Tutto acceso insieme, appena arrivato (tutto aperto): nessuna zona ne tocca un'altra, né radar, orologio, domatore e squadra.
	for cards: int in [3, 4]:
		_fill(cards)
		await _frames(20)
		frames = [_center.plate_frame(), _center.rows_frame(), _hud.alert().frame(), _notices.frame(), _prompt.frame(), _conditions.frame(), _hud.all_out_bar().frame(), _hud.tamer_medal().shown()["rect"], _radar(), _hud._strip.frame(), _hud.clock_frame(), ($Main/ReserveStrip as ReserveStrip).shown()["rect"]]
		var names: PackedStringArray = ["centro", "righe", "pericolo", "avvisi", "tasto", "condizioni", "All-Out", "domatore", "radar", "squadra", "orologio", "riserva"]
		var clash: PackedStringArray = PackedStringArray()
		for a: int in frames.size():
			if not get_viewport().get_visible_rect().encloses(frames[a]):
				clash.append("%s fuori dallo schermo %s" % [names[a], frames[a]])
			for b: int in range(a + 1, frames.size()):
				# Riserva e All-Out stanno sotto il Focus, nel riquadro del domatore: è un pezzo solo.
				if frames[a].intersects(frames[b]) and not (names[a] == "domatore" and names[b] == "riserva") and not (names[a] == "All-Out" and names[b] == "domatore") and not (names[a] == "centro" and names[b] == "righe"):
					clash.append("%s su %s: %s %s" % [names[a], names[b], frames[a], frames[b]])
		_check(clash.is_empty(), "tutto acceso con %d mostri: niente si tocca" % cards, clash)
	_empty()
	await _frames(3)
	_check(_notices.shown().is_empty() and _notices.tabs().is_empty() and _conditions.shown().is_empty(), "e si spegne tutto", _titles())
	# Senza niente al centro le cose che durano salgono: mai sull'orologio, né sul primo avviso.
	for k: int in 4:
		_tell(HudMessage.Zone.CONDITION, StringName("t_%d" % k), HudMessage.say("Temporale: esperienza x2"))
	await _frames(40)
	_check(not _conditions.frame().intersects(_hud.clock_frame()) and not _conditions.frame().intersects(_radar()) and _conditions.frame().end.y < HudNotices.TOP, "e quello che dura, da solo, sta fra l'orologio e gli avvisi", [_conditions.frame(), _hud.clock_frame()])
	for k: int in 4:
		_tell(HudMessage.Zone.CONDITION, StringName("t_%d" % k), null)


# --- Le foto -----------------------------------------------------------------------------------

func _photograph() -> void:
	var place: StrongholdData = _war.config.strongholds[0]
	_zones_hud._hint_left = 0.0
	_stand(_beside(place, -4.0))
	_zones_hud.on_stronghold_entered(0)
	_hud.on_all_out_charge_changed(64.0, 100.0, 1.0)
	_tell(HudMessage.Zone.NOTICE, &"", null)
	_zones_hud.on_column_departed(1, 120)
	var show: ZonesEvents.Show = _show_of(ZonesEventData.Kind.CHARGE)
	show.phase = ZonesEvents.Phase.CALLING
	show.at = _at() + Vector2(120.0, 0.0)
	show.side = "a est"
	_event_hud.on_event_shown(show)
	await _frames(80)
	await _photo("1_roccaforte_aperto")
	_notices.toggle()
	_notices.toggle()
	await _frames(30)
	await _photo("2_roccaforte")
	_notices.toggle()
	await _frames(30)
	await _photo("9_cassetto")
	_notices.toggle()
	_hud.on_all_out_charge_changed(100.0, 100.0, 1.0)
	show.phase = ZonesEvents.Phase.RUNNING
	show.count = 187
	await _frames(30)
	await _photo("3_carica")
	_event_hud.on_event_shown(null)
	for k: int in _errand_hud.config.errands.size():
		if _errand_hud.config.errands[k].kind == ZonesErrandData.Kind.VEIN:
			_stand(_errand_hud._spots[k] + Vector2(0.0, 7.0))
			_errand_hud.on_vein_struck(k, 2, 6)
			break
	await _frames(60)
	await _photo("4_vena")
	_fill(3)
	await _frames(30)
	await _photo("5_tutto")
	_empty()
	_away_from_all()
	_giant_hud.on_stagger_changed(4, 10)
	_giant_hud.on_phase_changed(ZonesGiant.Phase.WARNING)
	_zones_hud._descended = true
	await _frames(30)
	await _photo("6_gigante")
	_giant_hud.on_phase_changed(ZonesGiant.Phase.HIDDEN)
	_zones_hud._descended = false
	# Chi porta il domatore dice come corre; sotto l'orologio quello che dura; un élite vicino.
	_hud._strip.set_cards([] as Array[HudStrip.Card])
	_hud._refresh_strip()
	_zones_hud.on_mounted_changed(0)
	_zones_hud.on_gait_changed(_war.config.gaits[0])
	_zones_hud.on_under_changed(true)
	_tell(HudMessage.Zone.CONDITION, &"t_pack", HudMessage.say("Branco: 12 con te", "", Color.ORANGE))
	($Main/Horde as Horde).on_elite_requested(place.guardian)
	await _frames(150)
	await _photo("8_sella")
	_zones_hud.on_mounted_changed(-1)
	_zones_hud.on_gait_changed(null)
	_zones_hud.on_under_changed(false)
	_tell(HudMessage.Zone.CONDITION, &"t_pack", null)
	_event_hud.on_event_shown(show)
	await _key(KEY_M)
	await _frames(20)
	await _photo("7_mappa")
	await _key(KEY_M)
	_event_hud.on_event_shown(null)
	await _frames(5)


# --- Attrezzi -----------------------------------------------------------------------------------

func _fill(cards: int) -> void:
	_tell(HudMessage.Zone.NOTICE, &"", null)
	var strip: Array[HudStrip.Card] = []
	for n: int in cards:
		strip.append(HudStrip.Card.new())
	_hud._strip.set_cards(strip)
	var event: HudMessage = _ranked("La guerra fra corrotti", HudMessage.Rank.EVENT)
	event.value = "200"
	event.label = "su 300"
	event.share = 0.6
	event.line = "Colpisci chi resta: i due eserciti sono allo stremo, 45 secondi"
	event.more.append("Premio: gli eserciti rimasti si dimezzano, e i guardiani restano feriti")
	_tell(HudMessage.Zone.CENTER, &"t_all", event)
	for n: int in 2:
		var note: HudMessage = _counted("Quercia folgorata %d" % n, 41.0)
		note.line = "Raggiungi il campo a sud-ovest"
		note.more = ["Premio: gli eserciti rimasti si dimezzano, tutti quanti", "Se lo lasci: il prossimo guardiano avrà un compagno"]
		_tell(HudMessage.Zone.NOTICE, StringName("t_%d" % n), note)
	var use: HudMessage = HudMessage.say("Vai tu, Scintillo! (15 secondi fuori dal campo)", "Cunicolo stretto: due livelli a chi ci va")
	use.key = "E"
	_tell(HudMessage.Zone.PROMPT, &"t_use", use)
	var danger: HudMessage = HudMessage.say("Attenzione", "Morso della terra · Carica", Color.ORANGE)
	danger.danger = true
	_tell(HudMessage.Zone.NOTICE, &"t_danger", danger)
	for text: String in ["Temporale: esperienza x2", "Ginestra in fiore", "Branco: 12 con te", "Ciottolo torna fra 12 s"]:
		_tell(HudMessage.Zone.CONDITION, StringName(text), HudMessage.say(text, "", Color.ORANGE))


func _empty() -> void:
	_tell(HudMessage.Zone.CENTER, &"t_all", null)
	_tell(HudMessage.Zone.NOTICE, &"t_0", null)
	_tell(HudMessage.Zone.NOTICE, &"t_1", null)
	_tell(HudMessage.Zone.NOTICE, &"t_danger", null)
	_tell(HudMessage.Zone.NOTICE, &"", null)
	_tell(HudMessage.Zone.PROMPT, &"t_use", null)
	for source: StringName in _conditions._said.keys():
		_tell(HudMessage.Zone.CONDITION, source, null)


func _show_of(kind: int) -> ZonesEvents.Show:
	var show: ZonesEvents.Show = ZonesEvents.Show.new()
	for event: ZonesEventData in ($Main/ZonesEvents as ZonesEvents).config.events:
		if event.kind == kind:
			show.event = event
	if show.event == null:
		for file: String in DirAccess.get_files_at(EVENTS_DIR):
			var data: ZonesEventData = load(EVENTS_DIR + file) as ZonesEventData if file.begins_with("event_") else null
			if data != null and data.kind == kind:
				show.event = data
	show.left = 41.0
	show.total = 60.0
	show.count = 7
	show.goal = 300
	show.size = 300
	show.reward = show.event.reward
	show.home = _war.config.strongholds[0]
	return show


func _measure(sizes: PackedInt32Array, what: String, small: PackedStringArray) -> void:
	for one: int in sizes:
		if one < HudPiece.SMALLEST:
			small.append("%s: %d" % [what, one])


# Il cerchio del radar e sotto, con Tab, il conto dei nemici.
func _radar() -> Rect2:
	var numbers: MinimapConfig = ($Main/Minimap as Minimap).config
	return Rect2(Vector2(get_viewport().get_visible_rect().size.x - numbers.margin.x - numbers.diameter, numbers.margin.y), Vector2(numbers.diameter, numbers.diameter + 32.0))


func _tell(zone: HudMessage.Zone, source: StringName, message: HudMessage) -> void:
	_hud.on_message_told(zone, source, message)


static func _counted(title: String, seconds: float) -> HudMessage:
	var message: HudMessage = HudMessage.say(title, "conto alla rovescia")
	message.seconds = seconds
	return message


static func _ranked(title: String, rank: HudMessage.Rank) -> HudMessage:
	var message: HudMessage = HudMessage.say(title)
	message.rank = rank
	return message


func _titles() -> PackedStringArray:
	var all: PackedStringArray = PackedStringArray()
	for message: HudMessage in _notices.shown():
		all.append(message.title)
	return all


func _has(title: String) -> bool:
	return _titles().has(title)


func _notice_of(title: String) -> HudMessage:
	for message: HudMessage in _notices.shown():
		if message.title == title:
			return message
	return HudMessage.new()


func _at() -> Vector2:
	return Vector2(_tamer.global_position.x, _tamer.global_position.z)


func _beside(place: StrongholdData, out: float) -> Vector2:
	return place.center + Vector2(0.0, place.radius + out)


func _stand(at: Vector2) -> void:
	_tamer.global_position = Vector3(at.x, 0.0, at.y)
	_tamer._stand_on_ground()
	_tamer.position_changed.emit(_tamer.global_position)


# Il punto più lontano da roccaforti, tana e attività.
func _away_from_all() -> void:
	var best: Vector2 = Vector2.ZERO
	var most: float = -1.0
	for x: int in range(-200, 201, 20):
		for y: int in range(-200, 201, 20):
			var at: Vector2 = Vector2(x, y)
			var near: float = at.distance_to(_war.config.lair)
			for place: StrongholdData in _war.config.strongholds:
				near = minf(near, place.depth(at))
			for spot: Vector2 in _errand_hud._spots:
				near = minf(near, at.distance_to(spot))
			if near > most:
				most = near
				best = at
	_stand(best)


func _check(ok: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if ok else "  (%s)" % str(detail)])


func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _hold(code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	await _frames(2)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _photo(called: String) -> void:
	RenderingServer.render_loop_enabled = true
	await _frames(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_shots, called], 0.88)
	RenderingServer.render_loop_enabled = false
