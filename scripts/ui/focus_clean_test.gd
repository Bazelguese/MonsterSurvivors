class_name FocusCleanTest
extends Node
## Lo schermo pulito nel Focus e nella raffica (chiesto da Davide il 2026-12-26): nella
## partita vera, accanto a una roccaforte e con un evento in corso, apre il Focus, mette in
## coda tre mosse e lascia partire la raffica.
## Scena: scenes/tests/test_focus_clean.tscn. Dopo "--":
##   --quit-at-end      fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --shots=<cartella> fotografa ogni momento (serve uno schermo, anche finto)
## Va lanciata con --fixed-fps 60.

## I pezzi dell'interfaccia che nella raffica possono restare: la scena della raffica, i
## veli e i filtri, le schermate di scelta (vuote finché non si aprono), i numeri sulla
## zampa del gigante. Un CanvasLayer nuovo della partita va qui o nei gruppi di HudCurtain.
const STAYS_IN_BURST: PackedStringArray = ["Hud", "TechniqueWheel", "FocusConstellation", "LinkView", "Layer", "FocusCinema", "FocusCutIn", "AllOutCut", "VeilLayer", "Hd2dFilter", "Sparkles", "DebugOverlay",
	"ReserveStrip", "ZonesGiantHud", "SquadSelect", "LevelUpScreen", "EvolutionScreen", "PactScreen", "LearnMoveScreen", "DuelAnnounce",
	"ZonesPrizeScreen", "ZonesLairScreen", "ZonesRelicScreen", "ZonesOfferScreen", "PlaytestLog", "EndScreen"]
const EXPECTED: int = 16
const FADE_FRAMES: int = 14
const START_KEYS: Array[Key] = [KEY_Z, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_ENTER, KEY_ENTER]

@onready var _game: Node = $Main
@onready var _tamer: Tamer = $Main/Tamer
@onready var _squad: Squad = $Main/Squad
@onready var _time: TimeSystem = $Main/TimeSystem
@onready var _rig: CameraRig = $Main/CameraRig
@onready var _wheel: TechniqueWheel = $Main/TechniqueWheel
@onready var _aim: AimPreview = $Main/AimPreview
@onready var _war: ZonesWar = $Main/ZonesWar
@onready var _hud: Hud = $Main/Hud
@onready var _zones_hud: ZonesHud = $Main/ZonesHud
@onready var _giant_hud: ZonesGiantHud = $Main/ZonesGiantHud
@onready var _reserve: ReserveStrip = $Main/ReserveStrip

var _shots: String = ""
var _checks: int = 0
var _failed: int = 0
var _errors: ScriptErrors = ScriptErrors.new()


func _enter_tree() -> void:
	($Main/SquadSelect as ZonesSquadSelect).offers = false


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
	if not OS.get_cmdline_user_args().has("--quit-at-end"):
		return
	if not _shots.is_empty():
		RenderingServer.render_loop_enabled = false  # si disegna solo quando si fotografa
	_run.call_deferred()


func _run() -> void:
	_tamer.hp_changed.connect(func(hp: int, max_hp: int) -> void:
		if hp < max_hp * 0.6:
			_tamer.on_heal_requested.call_deferred(1.0))
	($Main/ZonesDraw as ZonesDraw).code = "PROVA2"
	await _frames(5)
	for code: Key in START_KEYS:
		await _key(code)
	await _frames(5)
	var place: StrongholdData = _war.config.strongholds[0]
	_tamer.global_position = Vector3(place.center.x, 0.0, place.center.y + place.radius + 4.0)
	_tamer._stand_on_ground()
	_tamer.position_changed.emit(_tamer.global_position)
	await _key(KEY_F10)
	await _frames(240)
	OS.add_logger(_errors)
	await _photo("0_prima")
	_check(_away().is_empty() and _hud.play_shown() and _hud.strip_shown(), "giocando si vede tutta l'interfaccia", _away())
	# Il Focus: restano la lista, lo spicchio col Focus e quello che serve per mirare.
	_time.focus = _time.config.focus_max
	await _press(&"focus")
	await _frames(60)
	await _photo("1_lista")
	_check(_time.focus_active and not _hud.play_shown() and not _hud.strip_shown(), "nel Focus via orologio, All-Out, esperienza e caselle")
	_check(_away().has("Minimap") and _away().has("CameraHint"), "nel Focus via il radar e l'aiuto della telecamera", _away())
	_check(_hud.tamer_medal().modulate.a == 1.0, "nel Focus il medaglione resta: dice quanto Focus c'è")
	_check(_hud.tamer_medal().shown()["note"] == "", "nel Focus niente nome della classe se non dice altro", _hud.tamer_medal().shown()["note"])
	_hud.on_all_out_charge_changed(0.0, 100.0, 2.0)
	_check(_hud.tamer_medal().shown()["note"] == "prossima tecnica x2", "ma il raddoppio dopo l'All-Out si legge", _hud.tamer_medal().shown()["note"])
	_hud.on_all_out_charge_changed(0.0, 100.0, 1.0)
	_zones_hud.on_told("ANNUNCIO", "di prova", Color.WHITE)
	var told_left: float = _zones_hud._news_left
	for n: int in 3:
		await _queue(n)
		if n == 1:
			await _photo("2_mira")
	await _frames(20)
	await _photo("3_coda")
	_check(_squad._queue_slots.size() == 3, "tre mosse in coda", _squad._queue_slots.size())
	# La raffica: solo la scena, dalla presentazione all'ultimo colpo.
	_time._set_focus_active(false)
	var dirty: Dictionary[String, bool] = {}
	var parts: Dictionary[String, bool] = {}
	var launched: int = 0
	var was: int = _squad._queue_slots.size()
	var frames: int = 0
	while _rig.mode() != CameraRig.Mode.CLASSIC and frames < 1500:
		for called: String in _shown():
			if not STAYS_IN_BURST.has(called):
				dirty[called] = true
		if _hud.play_shown():
			parts["scritte della partita"] = true
		if _hud.strip_shown():
			parts["caselle"] = true
		if frames > FADE_FRAMES and _hud.tamer_medal().modulate.a > 0.0:  # nel Focus c'era: svanisce
			parts["domatore"] = true
		if _reserve.shown().alpha > 0.0:
			parts["riserva"] = true
		if _giant_hud._sheet.modulate.a > 0.0:
			parts["barra del gigante"] = true
		if _squad._queue_slots.size() < was:
			launched += was - _squad._queue_slots.size()
			was = _squad._queue_slots.size()
		if frames % 40 == 0:
			await _photo("4_raffica_%03d" % frames)
		await _frames(1)
		frames += 1
	_check(launched == 3 and frames < 1500, "la raffica parte tutta e finisce", [launched, frames])
	_check(dirty.is_empty(), "nella raffica nessun pezzo dell'interfaccia", dirty.keys())
	_check(parts.is_empty(), "nella raffica via anche domatore, riserva, squadra, barra del gigante e scritte", parts.keys())
	_check(is_equal_approx(_zones_hud._news_left, told_left), "un annuncio arrivato intanto aspetta la fine", [_zones_hud._news_left, told_left])
	await _frames(6)
	await _photo("5_ritorno")
	await _frames(24)
	await _photo("6_dopo")
	_check(_away().is_empty() and _hud.play_shown() and _hud.strip_shown() and _hud.tamer_medal().modulate.a == 1.0, "alla fine torna tutto", _away())
	_check(_hud._play.modulate.a == 1.0 and _reserve.shown().alpha == 1.0 and _giant_hud._sheet.modulate.a == 1.0, "e torna pieno, non a metà")
	_check(_zones_hud._news_left < told_left and _zones_hud.news() != "", "e l'annuncio si legge", _zones_hud.news())
	# Un Focus aperto e chiuso senza mosse: niente resta via.
	_time.focus = _time.config.focus_max
	await _press(&"focus")
	await _frames(5)
	await _press(&"focus")
	await _frames(90)
	_check(not _time.focus_active and _away().is_empty() and _hud._play.modulate.a == 1.0, "un Focus chiuso subito non lascia via niente", _away())
	OS.remove_logger(_errors)
	_check(_errors.count == 0, "nessun errore di script", _errors.told())
	if _checks != EXPECTED:
		_failed += 1
		print("[NO] controlli fatti: %d, attesi: %d" % [_checks, EXPECTED])
	print("Schermo pulito: %s (%d controlli, %d sbagliati)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


# I pezzi dell'interfaccia accesi adesso.
func _shown() -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for node: Node in _game.find_children("*", "CanvasLayer", true, false):
		if (node as CanvasLayer).visible and not node.name.begins_with("@"):
			names.append(node.name)
	return names


# I pezzi affidati a HudCurtain che adesso non si vedono del tutto.
func _away() -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for node: Node in get_tree().get_nodes_in_group(HudCurtain.IN_BURST):
		var tints: Array[Node] = node.find_children("*", "CanvasModulate", false, false)
		if not (node as CanvasLayer).visible or (not tints.is_empty() and (tints[0] as CanvasModulate).color.a < 1.0):
			names.append(node.name)
	return names


func _check(ok: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if ok else "  (%s)" % str(detail)])


# Mette in coda la prima mossa del mostro in quel posto, sui nemici davanti.
func _queue(monster: int) -> void:
	_wheel._current = monster
	_wheel._choose_row(0)
	await _frames(2)
	var at: Vector2 = Vector2(_tamer.global_position.x, _tamer.global_position.z - 5.0)
	_aim._mouse_position = get_viewport().get_camera_3d().unproject_position(TerrainData.ground(_aim.terrain, at))
	await _frames(4)
	var event: InputEventAction = InputEventAction.new()
	event.action = &"focus_confirm"
	event.pressed = true
	_aim._unhandled_input(event)
	await _frames(4)


func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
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
	if _shots.is_empty():
		return
	RenderingServer.render_loop_enabled = true
	await _frames(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_shots, called], 0.85)
	RenderingServer.render_loop_enabled = false
