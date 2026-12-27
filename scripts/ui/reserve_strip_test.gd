extends Node
## Scena di prova della riserva sullo schermo, passo R6 (docs/PIANO_RISERVA.md):
## scenes/tests/test_reserve_strip.tscn. Nella scena di gioco vera controlla
## cosa dice lo spicchio in basso a sinistra (posti vuoti, di chi è ogni
## medaglia, livello, vita, a terra, ricarica del cambio), che stia nello
## schermo senza coprire le caselle dei mostri, e che in Focus sparisca.
## Con -- --quit-at-end si chiude da sola. Per guardare: -- --pose=0 (inizio
## partita, riserva vuota) o -- --pose=1 (riserva piena; con
## --class=stratega per quattro mostri in campo) e --shot=<file>.

const FIRE: TypeData = preload("res://data/types/fire.tres")

@onready var _reserve: ReserveSystem = $Main/Reserve
@onready var _levels: MonsterLevels = $Main/MonsterLevels
@onready var _health: MonsterHealth = $Main/MonsterHealth
@onready var _time: TimeSystem = $Main/TimeSystem
@onready var _strip: ReserveStrip = $Main/ReserveStrip

var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await _frames(3)
	_health.set_process(false)
	await _key(KEY_X if _option("--class=") == "stratega" else KEY_Z)
	for code: Key in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_ENTER, KEY_ENTER, KEY_ENTER]:
		await _key(code)
	await _frames(5)
	var places: int = (load("res://data/classes/%s.tres" % ("stratega" if _option("--class=") == "stratega" else "specialista")) as ClassData).reserve_monsters
	_check("a riserva vuota ci sono i posti vuoti", _strip.shown()["head"] == "RISERVA VUOTA" and _strip.shown()["rows"].is_empty() and _strip.shown()["places"] == places and is_zero_approx(_strip.shown()["swap_share"]), "%s, %d posti" % [_strip.shown()["head"], _strip.shown()["places"]])
	if _option("--pose=") == "0":
		# La foto di inizio partita: riserva vuota, coi posti vuoti.
		await get_tree().create_timer(1.5).timeout
		get_viewport().get_texture().get_image().save_png(_option("--shot="))
		get_tree().quit()
		return
	# Il primo mostro va a terra; F8 due volte riempie la riserva, la terza lo cambia.
	_health.on_monster_struck(0, 9999.0, FIRE, true)
	for k: int in 3:
		await _key(KEY_F8)
	var rows: PackedStringArray = _strip.shown()["rows"]
	_check("due mostri in riserva, due medaglie e nessun posto vuoto", rows.size() == 2 and _strip.shown()["places"] == 2, str(rows))
	_check("chi è a terra lo dice", rows[0].contains("Scintillo") and rows[0].contains("A TERRA"), str(rows))
	_check("l'altro ha livello e vita", rows[1].contains("Liv. 1") and rows[1].contains("55/55"), str(rows))
	_check("l'anello della vita: vuoto per chi è a terra, pieno per l'altro", is_zero_approx(_strip.shown()["shares"][0]) and is_equal_approx(_strip.shown()["shares"][1], 1.0), str(_strip.shown()["shares"]))
	_check("il cambio è pronto, e l'arco è pieno", _strip.shown()["head"].contains("PRONTO") and is_equal_approx(_strip.shown()["swap_share"], 1.0), _strip.shown()["head"])
	_levels.add_levels(_reserve.reserve()[1], 2)
	await _frames(2)
	_check("il livello segue", _strip.shown()["rows"][1].contains("Liv. 3"), str(_strip.shown()["rows"]))
	var hud: CanvasLayer = $Main/Hud
	var first: Rect2 = _strip.shown()["rects"][0]
	var last: Rect2 = _strip.shown()["rects"][1]
	var cards: HudStrip = hud.get("_strip")
	var slots: Rect2 = cards.get_global_rect()
	var screen: Rect2 = get_viewport().get_visible_rect()
	var corner: Vector2 = Vector2(0.0, screen.size.y)
	_check("le medaglie stanno nello schermo e non si toccano", screen.encloses(first) and screen.encloses(last) and first.get_center().distance_to(last.get_center()) >= (first.size.x + last.size.x) * 0.5, "%s %s" % [first, last])
	_check("e dentro lo spicchio", first.get_center().distance_to(corner) + first.size.x * 0.5 < HudCorner.RADIUS and last.get_center().distance_to(corner) + last.size.x * 0.5 < HudCorner.RADIUS, "%s %s" % [first, last])
	# Anche con quattro caselle (Stratega, centrate) la striscia non arriva
	# allo spicchio, che all'altezza del fondo delle caselle è largo "reach".
	var first_card: float = slots.get_center().x - 2.0 * HudStrip.CARD_SIZE.x - 1.5 * HudStrip.CARD_GAP - HudStrip.CARD_SKEW
	var reach: float = HudCorner.reach(HudCorner.RADIUS, screen.size.y - slots.end.y)
	_check("lo spicchio non copre le caselle dei mostri, anche con 4", reach < first_card, "%.0f %.0f" % [reach, first_card])
	var dial: Rect2 = (hud.call("tamer_dial") as TamerDial).shown()["rect"]
	_check("e sta di fronte a quello del domatore", is_equal_approx(dial.end.x, screen.size.x) and is_equal_approx(dial.position.y, (_strip.shown()["rect"] as Rect2).position.y), "%s" % dial)
	_time.on_focus_granted(1000.0)
	var entering: int = _reserve.reserve()[1]
	_reserve.on_swap_requested(_reserve.field()[1], entering)
	await _frames(2)
	_check("dopo un cambio dice quanto manca, e l'arco riparte", (_strip.shown()["head"].contains("20 s") or _strip.shown()["head"].contains("19 s")) and _strip.shown()["swap_share"] < 0.1, "%s %.2f" % [_strip.shown()["head"], _strip.shown()["swap_share"]])
	_check("la striscia in basso ha solo chi è in campo, col tasto del suo posto", cards.card_count() == _reserve.field().size() and cards.shown(1)["title"] == "2  PIUMETEA" and cards.shown(0)["title"] == "1  GERMOLO", "%d %s %s" % [cards.card_count(), cards.shown(0), cards.shown(1)])
	_check("e chi è uscito è lì", _strip.shown()["rows"][1].contains("Gocciolo"), str(_strip.shown()["rows"]))
	if _option("--pose=") != "":
		var shot: String = _option("--shot=")
		if shot != "":
			await get_tree().create_timer(1.5).timeout
			get_viewport().get_texture().get_image().save_png(shot)
			get_tree().quit()
		return
	await _key(KEY_SPACE)
	await get_tree().create_timer(0.6).timeout
	_check("in Focus sparisce", is_zero_approx(_strip.shown()["alpha"]))
	await _key(KEY_SPACE)
	await get_tree().create_timer(2.0).timeout
	_check("e poi torna", is_equal_approx(_strip.shown()["alpha"], 1.0))
	print("Riserva sullo schermo: %s (%d controlli)." % ["tutto come previsto" if _failures == 0 else "%d ERRORI" % _failures, _checks])
	if OS.get_cmdline_user_args().has("--quit-at-end"):
		get_tree().quit(0 if _failures == 0 else 1)


# --- Aiuti ------------------------------------------------------------------------

func _option(prefix: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.trim_prefix(prefix)
	return ""


func _check(what: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if ok or detail == "" else " — " + detail])


func _frames(count: int) -> void:
	for k: int in count:
		await get_tree().process_frame


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(3)
