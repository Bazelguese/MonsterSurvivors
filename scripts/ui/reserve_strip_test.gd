extends Node
## Scena di prova della riserva sullo schermo, passo R6 (docs/PIANO_RISERVA.md):
## scenes/tests/test_reserve_strip.tscn. Nella scena di gioco vera controlla
## cosa dicono le gemme sotto il medaglione del domatore (posti vuoti, di chi è
## ogni muso, ricarica del cambio; con Tab nome, livello, vita, a terra), che
## non coprano niente, e che in Focus spariscano.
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
	_check("a riserva vuota ci sono i posti vuoti", _strip.shown()["head"] == "riserva vuota" and _strip.shown()["rows"].is_empty() and _strip.shown()["places"] == places and is_zero_approx(_strip.shown()["swap_share"]), "%s, %d posti" % [_strip.shown()["head"], _strip.shown()["places"]])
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
	_check("due mostri in riserva, due gemme e nessun posto vuoto", rows.size() == 2 and _strip.shown()["places"] == 2, str(rows))
	_check("chi è a terra lo dice", rows[0].contains("Scintillo") and rows[0].contains("a terra"), str(rows))
	_check("l'altro ha livello e vita", rows[1].contains("livello 1") and rows[1].contains("vita ") and rows[1].get_slice("vita ", 1).get_slice("/", 0) == rows[1].get_slice("/", 1), str(rows))
	_check("ogni gemma ha il suo muso", _strip.shown()["faces"].all(func(face: Texture2D) -> bool: return face != null) and _strip.shown()["faces"].size() == 2)
	_check("il cambio è pronto, e le gemme sono piene", _strip.shown()["head"].contains("pronto") and is_equal_approx(_strip.shown()["swap_share"], 1.0), _strip.shown()["head"])
	_levels.add_levels(_reserve.reserve()[1], 2)
	await _frames(2)
	_check("il livello segue", _strip.shown()["rows"][1].contains("livello 3"), str(_strip.shown()["rows"]))
	var hud: CanvasLayer = $Main/Hud
	var first: Rect2 = _strip.shown()["rects"][0]
	var last: Rect2 = _strip.shown()["rects"][1]
	var cards: HudStrip = hud.get("_strip")
	var screen: Rect2 = get_viewport().get_visible_rect()
	_check("le gemme stanno nello schermo e non si toccano", screen.encloses(first) and screen.encloses(last) and first.end.x <= last.position.x, "%s %s" % [first, last])
	_check("stanno sotto il Focus del domatore, lontano dalla squadra", first.position.y >= TamerMedal.FOCUS_AT.y + TamerMedal.FOCUS_AREA.y and not (_strip.shown()["rect"] as Rect2).intersects(cards.frame()), "%s" % first)
	_check("giocando niente scritte", _strip.shown()["lines"].is_empty())
	Input.action_press(Hud.DETAILS_ACTION)
	await _frames(2)
	_check("con Tab si legge chi c'è e a che punto è il cambio", _strip.shown()["lines"].size() == 3 and _strip.shown()["lines"][1] == _strip.shown()["rows"][1] and _strip.shown()["lines"][2].contains("cambio pronto"), str(_strip.shown()["lines"]))
	if _option("--pose=") == "2":
		await get_tree().create_timer(1.0).timeout
		get_viewport().get_texture().get_image().save_png(_option("--shot="))
		get_tree().quit()
		return
	Input.action_release(Hud.DETAILS_ACTION)
	await _frames(2)
	_time.on_focus_granted(1000.0)
	var entering: int = _reserve.reserve()[1]
	_reserve.on_swap_requested(_reserve.field()[1], entering)
	await _frames(2)
	_check("dopo un cambio dice quanto manca, e le gemme ripartono da vuote", (_strip.shown()["head"].contains("20 s") or _strip.shown()["head"].contains("19 s")) and _strip.shown()["swap_share"] < 0.1, "%s %.2f" % [_strip.shown()["head"], _strip.shown()["swap_share"]])
	_check("la squadra in basso ha solo chi è in campo, col tasto del suo posto", cards.card_count() == _reserve.field().size() and cards.shown(1)["face"] == _strip.get("_sprites")[_reserve.field()[1]] and cards.shown(1)["key"] == 2 and cards.shown(0)["key"] == 1, "%d %s %s" % [cards.card_count(), cards.shown(0), cards.shown(1)])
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
