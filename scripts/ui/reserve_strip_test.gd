extends Node
## Scena di prova della riserva sullo schermo, passo R6 (docs/PIANO_RISERVA.md):
## scenes/tests/test_reserve_strip.tscn. Nella scena di gioco vera controlla
## cosa dice la fascetta in basso a sinistra (nome, livello, vita, a terra,
## ricarica del cambio), che stia nello schermo senza coprire la barra del domatore
## né le caselle dei mostri, e che in Focus sparisca.
## Con -- --quit-at-end si chiude da sola. Per guardare: -- --pose=1 (con
## --class=specialista per quattro mostri in campo) e --shot=<file>.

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
	await _key(KEY_Z if _option("--class=") == "specialista" else KEY_X)
	for code: Key in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_ENTER]:
		await _key(code)
	await _frames(5)
	_check("a riserva vuota non c'è niente", _strip.shown()["head"] == "" and _strip.shown()["rows"].is_empty())
	# Il primo mostro va a terra; F8 due volte riempie la riserva, la terza lo cambia.
	_health.on_monster_struck(0, 9999.0, FIRE, true)
	for k: int in 3:
		await _key(KEY_F8)
	var rows: PackedStringArray = _strip.shown()["rows"]
	_check("due mostri in riserva, due riquadri", rows.size() == 2, str(rows))
	_check("chi è a terra lo dice", rows[0].contains("Scintillo") and rows[0].contains("A TERRA"), str(rows))
	_check("l'altro ha livello e vita", rows[1].contains("Liv. 1") and rows[1].contains("55/55"), str(rows))
	_check("il cambio è pronto", _strip.shown()["head"].contains("pronto"), _strip.shown()["head"])
	_levels.add_levels(_reserve.reserve()[1], 2)
	await _frames(2)
	_check("il livello segue", _strip.shown()["rows"][1].contains("Liv. 3"), str(_strip.shown()["rows"]))
	var hud: CanvasLayer = $Main/Hud
	var first: Rect2 = _strip.shown()["rects"][0]
	var last: Rect2 = _strip.shown()["rects"][1]
	var bar: Rect2 = (hud.get("_tamer_bar") as Control).get_global_rect()
	var cards: HudStrip = hud.get("_strip")
	var slots: Rect2 = cards.get_global_rect()
	var screen: Rect2 = get_viewport().get_visible_rect()
	_check("sta nello schermo", screen.encloses(first) and screen.encloses(last), "%s %s" % [first, last])
	_check("non copre la barra del domatore", last.end.x + 12.0 < bar.position.x, "%s %s" % [last, bar])
	_check("né le caselle dei mostri", first.position.y >= slots.end.y, "%s %s" % [first, slots])
	# La scritta del cambio sta all'altezza delle caselle: deve finire prima
	# della prima (lo Specialista ne ha 4, centrate).
	var first_card: float = slots.get_center().x - 2.0 * HudStrip.CARD_SIZE.x - 1.5 * HudStrip.CARD_GAP - HudStrip.CARD_SKEW
	_check("né la scritta del cambio, anche con 4 caselle", _strip.shown()["head_right"] < first_card, "%.0f %.0f" % [_strip.shown()["head_right"], first_card])
	_time.on_focus_granted(1000.0)
	var entering: int = _reserve.reserve()[1]
	_reserve.on_swap_requested(_reserve.field()[1], entering)
	await _frames(2)
	_check("dopo un cambio dice quanto manca", _strip.shown()["head"].contains("20 s") or _strip.shown()["head"].contains("19 s"), _strip.shown()["head"])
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
