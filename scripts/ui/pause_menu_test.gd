class_name PauseMenuTest
extends Node
## La pausa e le opzioni (passo I2 dell'interfaccia), nella brughiera vera, coi tasti veri.
## Scena: scenes/tests/test_pause_menu.tscn. Dopo "--":
##   --quit-at-end      fa i controlli e si chiude (codice 1 se qualcosa non va)
##   --shots=<cartella> fotografa ogni pagina (serve uno schermo, anche finto)
##   --class=0|1|2      Specialista, Stratega, Cacciatore
##   --tour             il giro dei menu, da registrare con --write-movie <file>.avi --fixed-fps 30
## Va lanciata con --fixed-fps 60.

const EXPECTED: int = 70
const CLASS_KEYS: Array[Key] = [KEY_Z, KEY_X, KEY_C]
const SAVED: String = "user://opzioni_prova.cfg"

@onready var _tamer: Tamer = $Main/Tamer
@onready var _time: TimeSystem = $Main/TimeSystem
@onready var _run_system: RunSystem = $Main/RunSystem
@onready var _look: CameraLook = $Main/CameraLook
@onready var _rig: CameraRig = $Main/CameraRig
@onready var _pause: PauseMenu = $Main/PauseMenu
@onready var _settings: SettingsSystem = $Main/Settings
@onready var _hud: Hud = $Main/Hud
@onready var _map: ZonesMap = $Main/ZonesMap
@onready var _select: SquadSelect = $Main/SquadSelect

var _shots: String = ""
var _class: int = 2
var _checks: int = 0
var _failed: int = 0
var _errors: ScriptErrors = ScriptErrors.new()
var _restarts: int = 0
var _changes: int = 0


func _enter_tree() -> void:
	($Main/SquadSelect as ZonesSquadSelect).offers = false
	# Le opzioni vere del giocatore non si toccano.
	var system: SettingsSystem = $Main/Settings
	system.config = system.config.duplicate() as SettingsConfig
	system.config.path = SAVED
	DirAccess.remove_absolute(SAVED)


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--class="):
			_class = int(arg.trim_prefix("--class="))
	if OS.get_cmdline_user_args().has("--tour"):
		_tour.call_deferred()
		return
	if not OS.get_cmdline_user_args().has("--quit-at-end"):
		return
	if not _shots.is_empty():
		RenderingServer.render_loop_enabled = false  # si disegna solo quando si fotografa
	# Ricominciare davvero butterebbe via la prova: qui si conta e basta.
	_pause.restart_confirmed.disconnect(_run_system.restart)
	_pause.change_confirmed.disconnect(_select.change_squad)
	_pause.restart_confirmed.connect(func() -> void: _restarts += 1)
	_pause.change_confirmed.connect(func() -> void: _changes += 1)
	_run.call_deferred()


func _run() -> void:
	OS.add_logger(_errors)
	_tamer.hp_changed.connect(func(hp: int, max_hp: int) -> void:
		if hp < max_hp * 0.6:
			_tamer.on_heal_requested.call_deferred(1.0))
	($Main/ZonesDraw as ZonesDraw).code = "PROVA2"
	await _frames(5)
	# Da lì Esc porta al titolo (lo guarda test_start_scene): qui la scena non deve cambiare.
	_select.title_scene = ""
	await _key(KEY_ESCAPE)
	_check(_pause.page() == PauseMenu.Page.NONE and _select._open, "mentre si sceglie la squadra Esc non apre la pausa")
	await _start_playing()
	($Main/ProgressionSystem as ProgressionSystem).on_xp_scaled(0.0)  # niente carte in mezzo alla prova
	await _frames(300)
	await _open_and_close()
	await _walk_pages()
	await _set_options()
	await _with_mouse()
	await _ask()
	await _not_now()
	await _bad_file()
	OS.remove_logger(_errors)
	_check(_errors.count == 0, "nessun errore di script", _errors.told())
	DirAccess.remove_absolute(SAVED)
	if _checks != EXPECTED:
		_failed += 1
		print("[NO] controlli fatti: %d, attesi: %d" % [_checks, EXPECTED])
	print("Pausa e opzioni: %s (%d controlli, %d sbagliati)" % ["tutto come previsto" if _failed == 0 else "QUALCOSA NON VA", _checks, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


# Con la classe chiesta, davanti alla prima roccaforte.
func _start_playing() -> void:
	for code: Key in [CLASS_KEYS[_class], KEY_1, KEY_2, KEY_3, KEY_4, KEY_ENTER, KEY_ENTER, KEY_ENTER]:
		await _key(code)
	await _frames(5)
	var place: StrongholdData = ($Main/ZonesWar as ZonesWar).config.strongholds[0]
	_tamer.global_position = Vector3(place.center.x, 0.0, place.center.y + place.radius + 4.0)
	_tamer._stand_on_ground()
	_tamer.position_changed.emit(_tamer.global_position)


# Il giro dei menu, al passo di chi li usa davvero (30 fotogrammi al secondo).
func _tour() -> void:
	($Main/ZonesDraw as ZonesDraw).code = "PROVA2"
	await _frames(5)
	await _start_playing()
	await _frames(60)
	for step: Array in [[KEY_ESCAPE, 45], [KEY_S, 18], [KEY_S, 18], [KEY_S, 18], [KEY_S, 18], [KEY_ENTER, 45], [KEY_A, 8], [KEY_A, 8], [KEY_A, 14], [KEY_S, 12], [KEY_S, 12], [KEY_A, 8], [KEY_A, 8], [KEY_A, 14],
			[KEY_S, 12], [KEY_S, 14], [KEY_D, 8], [KEY_D, 14], [KEY_R, 30], [KEY_ESCAPE, 40], [KEY_S, 20], [KEY_ENTER, 40], [KEY_ENTER, 45], [KEY_ESCAPE, 30], [KEY_ESCAPE, 20], [KEY_ESCAPE, 40]]:
		await _key(step[0])
		await _frames(step[1])
	get_tree().quit()


# --- La pausa -------------------------------------------------------------------------------

func _open_and_close() -> void:
	_check(_time.sim_speed == 1.0 and not _pause.stage().is_running(), "si gioca, e la scena della pausa non disegna")
	var before: float = _run_system._elapsed
	await _key(KEY_ESCAPE)
	before = _run_system._elapsed
	_check(_pause.page() == PauseMenu.Page.ROOT and _pause.visible and _time.sim_speed == 0.0, "Esc: pausa, e il gioco è fermo")
	await _frames(60)
	_check(_run_system._elapsed == before, "anche l'orologio", [_run_system._elapsed, before])
	_check(not _look.is_looking(), "il cursore c'è")
	_check(_lit().is_empty(), "l'interfaccia della partita si toglie", _lit())
	_check(_words() == PackedStringArray(["Riprendi", "Mappa", "Squadra", "Cimeli", "Opzioni", "Esci"]), "le voci", _words())
	_check(_pause.chosen_row().id == PauseMenu.RESUME, "si parte da Riprendi")
	await _photo("1_pausa")
	var covered: PackedStringArray = PackedStringArray()
	for chosen: int in _pause.rows().size():
		for wait: int in 5:
			await _frames(24)
			for k: int in _pause.rows().size():
				if _pause.stage().name_covered(k) > 0.12:
					covered.append("%s con %s: %.2f" % [_pause.rows()[k].text, _pause.chosen_row().text, _pause.stage().name_covered(k)])
		await _photo("1_pausa_%d" % chosen)
		await _key(KEY_S)
	_check(covered.is_empty(), "nessuna striscia copre il nome di un'altra, qualunque si guardi", covered)
	await _key(KEY_ESCAPE)
	_check(_pause.page() == PauseMenu.Page.NONE and _time.sim_speed == 1.0 and _look.is_looking(), "Esc ancora: si gioca, col mouse che gira la camera")
	await _frames(40)
	_check(not _pause.visible and not _pause.stage().is_running() and not _hud_away(), "svanita del tutto, e l'interfaccia è tornata")
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	await _frames(40)
	_check(_time.sim_speed == 1.0 and not _hud_away(), "Esc due volte di fretta: niente resta a metà")
	await _key(KEY_ESCAPE)
	await _key(KEY_ENTER)
	_check(_pause.page() == PauseMenu.Page.NONE and _time.sim_speed == 1.0, "Invio su Riprendi: si gioca")


func _walk_pages() -> void:
	await _key(KEY_ESCAPE)
	await _key(KEY_W)
	_check(_pause.chosen_row().id == PauseMenu.QUIT, "W dalla prima va all'ultima")
	await _key(KEY_S)
	await _key(KEY_S)
	_check(_pause.chosen_row().id == PauseMenu.MAP, "S scende")
	await _frames(40)
	await _photo("2_pausa_mappa")
	await _key(KEY_ENTER)
	await _frames(40)
	_check(_map.is_open() and _time.sim_speed == 0.0 and _hud_away() and not _pause.stage().is_running(), "Mappa: la mappa, col gioco fermo")
	await _photo("3_mappa")
	await _key(KEY_ESCAPE)
	_check(not _map.is_open() and _pause.page() == PauseMenu.Page.ROOT and _pause.chosen_row().id == PauseMenu.MAP, "Esc torna alla pausa, sulla voce di prima")
	await _frames(40)
	_check(_pause.visible and _pause._fade == 1.0 and _pause.stage().is_running() and _pause.stage()._shown == 1.0 and _lit().is_empty(), "e la pausa si rivede tutta")
	await _key(KEY_M)
	_check(_map.is_open(), "M dalla pausa apre la mappa")
	await _key(KEY_M)
	_check(_pause.page() == PauseMenu.Page.ROOT, "e la richiude")
	await _key(KEY_W)
	await _key(KEY_W)
	await _key(KEY_ENTER)
	_check(_words() == PackedStringArray(["Ricomincia", "Cambia squadra", "Torna al titolo", "Chiudi il gioco", "Indietro"]), "Esci: le quattro cose, e Indietro", _words())
	await _frames(40)
	await _photo("4_esci")
	_check(_spilled().is_empty(), "le scritte stanno tutte sulla stoffa", _spilled())
	await _key(KEY_ENTER)
	_check(_pause.page() == PauseMenu.Page.CONFIRM and _pause.question() == "Ricominci da capo?" and _pause.chosen_row().id == PauseMenu.BACK, "chiede conferma, e parte dal no")
	await _frames(40)
	await _photo("5_conferma")
	await _key(KEY_ENTER)
	_check(_restarts == 0 and _pause.page() == PauseMenu.Page.QUIT, "col no si torna indietro")
	await _key(KEY_ENTER)
	await _key(KEY_S)
	await _key(KEY_ENTER)
	_check(_restarts == 1, "col sì si ricomincia", _restarts)
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	_check(_pause.page() == PauseMenu.Page.NONE, "Esc da ogni pagina porta fuori")


# --- Le opzioni -------------------------------------------------------------------------------

func _set_options() -> void:
	var music: int = AudioServer.get_bus_index(&"Music")
	var world: int = AudioServer.get_bus_index(&"World")
	var sounds: SoundsConfig = ($Main/Sounds as SoundSystem).config
	_check(is_equal_approx(AudioServer.get_bus_volume_db(music), sounds.music_volume_db) and is_equal_approx(AudioServer.get_bus_volume_db(world), sounds.world_volume_db), "con le opzioni di partenza i volumi sono quelli di sempre")
	_check(_rig._shake_share == 1.0 and _look._pace == 1.0 and not _look._hold, "e anche tremolio e sguardo")
	await _key(KEY_ESCAPE)
	for k: int in 4:
		await _key(KEY_S)
	await _key(KEY_ENTER)
	_check(_words() == PackedStringArray(["Musica", "Effetti", "Tremolio", "Schermo intero", "Velocità dello sguardo", "Lo sguardo gira", "Avvisi", "Scene degli eventi"]), "le otto opzioni", _words())
	await _frames(40)
	await _photo("6_opzioni")
	for n: int in 3:
		await _key(KEY_D)
	_check(_pause.chosen_row().value == "10" and AudioServer.get_bus_volume_db(music) > sounds.music_volume_db + 5.0, "D alza la musica", AudioServer.get_bus_volume_db(music))
	await _key(KEY_D)
	_check(_settings.value(SettingsSystem.MUSIC) == 10, "e al massimo si ferma")
	for n: int in 12:
		await _key(KEY_A)
	_check(_pause.chosen_row().value == "0" and AudioServer.get_bus_volume_db(music) < -60.0, "A la abbassa fino al silenzio", AudioServer.get_bus_volume_db(music))
	await _key(KEY_S)
	await _key(KEY_A)
	_check(AudioServer.get_bus_volume_db(world) < sounds.world_volume_db and AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"UI")) < sounds.ui_volume_db, "gli effetti sono mondo e interfaccia insieme")
	await _key(KEY_S)
	for n: int in 6:
		await _key(KEY_A)
	_check(is_equal_approx(_rig._shake_share, 0.4), "tremolio a 4", _rig._shake_share)
	await _key(KEY_S)
	await _key(KEY_D)
	_check(_settings.value(SettingsSystem.FULLSCREEN) == (1 if SettingsSystem.has_own_window() else 0), "lo schermo intero cambia solo se c'è una finestra")
	await _key(KEY_S)
	for n: int in 5:
		await _key(KEY_D)
	_check(is_equal_approx(_look._pace, 2.0), "lo sguardo va al doppio", _look._pace)
	await _frames(40)
	await _photo("7_opzioni_cambiate")
	var tight: PackedStringArray = PackedStringArray()
	var low: float = 0.0
	for k: int in _settings.config.settings.size():
		await _key(KEY_S)
		await _frames(30)
		for each: ScarfStrip in _pause.stage().strips():
			if each.name_span().y > each.value_span().x:
				tight.append(_pause.rows()[k].text)
		low = maxf(low, _pause.stage().bottom_of(_pause.rows().size() - 1))
	_check(tight.is_empty(), "nessun nome arriva sul suo valore, qualunque striscia sia scelta", tight)
	_check(low < PauseMenu.NOTE_TOP, "e l'ultima striscia sta sopra le istruzioni", low)
	await _key(KEY_S)
	await _key(KEY_ENTER)
	_check(_look._hold and _pause.chosen_row().value == "col destro", "Invio cambia una scelta fra parole", _pause.chosen_row().value)
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	_check(not _look.is_looking(), "ora serve il tasto destro anche giocando")
	await _key(KEY_T)
	_check(_look.is_looking() and _settings.value(SettingsSystem.LOOK_HOLD) == 0, "T torna com'era, e l'opzione lo segue")
	# Un'altra partita: rilegge il file.
	var again: SettingsSystem = SettingsSystem.new()
	again.config = _settings.config
	add_child(again)
	_check(again.value(SettingsSystem.MUSIC) == 0 and again.value(SettingsSystem.SHAKE) == 4 and again.value(SettingsSystem.LOOK_SPEED) == 10, "un'altra partita le ritrova", again._values)
	again.queue_free()
	await _key(KEY_ESCAPE)
	for k: int in 4:
		await _key(KEY_S)
	await _key(KEY_ENTER)
	await _key(KEY_R)
	_check(_settings.value(SettingsSystem.MUSIC) == 7 and _rig._shake_share == 1.0 and _look._pace == 1.0 and _restarts == 1, "R rimette tutto com'era, e non ricomincia la partita", _settings._values)


func _with_mouse() -> void:
	# Siamo nelle opzioni.
	await _frames(60)
	await _point(_pause.stage().point_of(2, 0.5))
	_check(_pause.chosen_row().id == SettingsSystem.SHAKE, "il mouse sceglie la striscia che ha sotto", _pause.chosen_row().id)
	await _frames(40)
	await _press_mouse(_pause.stage().point_of(2, 0.3), true)
	_check(_settings.value(SettingsSystem.SHAKE) == 3, "un clic la tinge fin lì", _settings.value(SettingsSystem.SHAKE))
	await _point(_pause.stage().point_of(2, 0.8))
	_check(_settings.value(SettingsSystem.SHAKE) == 8, "e tenendo premuto si trascina", _settings.value(SettingsSystem.SHAKE))
	await _press_mouse(_pause.stage().point_of(2, 0.8), false)
	await _point(_pause.stage().point_of(2, 0.2))
	_check(_settings.value(SettingsSystem.SHAKE) == 8, "lasciato, non segue più")
	await _press_mouse(_pause.stage().point_of(5, 0.4), true)
	await _press_mouse(_pause.stage().point_of(5, 0.4), false)
	_check(_look._hold, "un clic su una scelta la cambia")
	await _key(KEY_R)
	await _press_mouse(Vector2(1800.0, 60.0), true, MOUSE_BUTTON_RIGHT)
	await _press_mouse(Vector2(1800.0, 60.0), false, MOUSE_BUTTON_RIGHT)
	_check(_pause.page() == PauseMenu.Page.ROOT, "il tasto destro torna indietro")
	await _frames(60)
	await _press_mouse(Vector2(860.0, 1000.0), true)
	await _press_mouse(Vector2(860.0, 1000.0), false)
	_check(_pause.page() == PauseMenu.Page.ROOT, "un clic fuori dalle strisce non fa niente")
	await _press_mouse(_pause.stage().point_of(0, 0.7), true)
	await _press_mouse(_pause.stage().point_of(0, 0.7), false)
	_check(_pause.page() == PauseMenu.Page.NONE and _time.sim_speed == 1.0 and not _time.focus_active, "un clic su Riprendi: si gioca")


# --- R e C, e quando non si può ------------------------------------------------------------------

func _ask() -> void:
	await _frames(30)
	await _key(KEY_R)
	_check(_restarts == 1 and _pause.page() == PauseMenu.Page.CONFIRM and _time.sim_speed == 0.0, "R mentre si gioca chiede conferma")
	# Il cursore può ricomparire sopra il sì: una mano che trema non lo sceglie.
	await _frames(40)
	var over: Vector2 = _pause.stage().point_of(1, 0.6)
	for wait: int in [2, 40]:
		await _frames(wait)
		for off: Vector2 in [Vector2.ZERO, Vector2(2.0, 1.0), Vector2(15.0, 10.0)]:
			await _nudge(over + off)
	_check(_pause.stage().strip_at(over + Vector2(15.0, 10.0)) == 1 and _pause.chosen_row().id == PauseMenu.BACK, "un piccolo movimento del mouse resta sul no", _pause.chosen_row().id)
	await _key(KEY_ENTER)
	_check(_restarts == 1 and _pause.page() == PauseMenu.Page.NONE and _time.sim_speed == 1.0, "col no si torna a giocare")
	await _key(KEY_C)
	_check(_pause.question() == "Cambi squadra?", "C anche", _pause.question())
	await _frames(40)
	await _photo("8_cambia_squadra")
	_check(_spilled().is_empty(), "anche la più lunga", _spilled())
	await _key(KEY_S)
	await _key(KEY_ENTER)
	_check(_changes == 1, "col sì si cambia")
	await _key(KEY_ESCAPE)
	await _key(KEY_R)
	await _frames(40)
	var yes: Vector2 = _pause.stage().point_of(1, 0.6)
	await _click(yes)
	_check(_restarts == 1 and _pause.chosen_row().id == PauseMenu.RESTART, "un clic a mouse fermo porta sul sì, senza confermare")
	await _click(yes)
	_check(_restarts == 2, "il secondo conferma")
	_restarts = 1
	await _key(KEY_ESCAPE)
	await _double_clicks()


# Il secondo clic di un doppio clic cade sulla pagina appena aperta: non deve fare niente.
func _double_clicks() -> void:
	var hit: PackedStringArray = PackedStringArray()
	for gap: int in [6, 12, 18]:
		for along: float in [0.3, 0.45, 0.55, 0.7]:
			for way: PackedInt32Array in [PackedInt32Array([5, 2]), PackedInt32Array([4])]:
				var before: Dictionary[StringName, int] = _settings._values.duplicate()
				await _key(KEY_ESCAPE)
				await _frames(40)
				if way.size() == 2:
					await _click(_pause.stage().point_of(way[0], 0.6))
					await _frames(40)
				var at: Vector2 = _pause.stage().point_of(way[-1], along)
				await _click(at)
				await _frames(gap)
				var opened: PauseMenu.Page = _pause.page()
				await _click(at)
				var wanted: PauseMenu.Page = PauseMenu.Page.CONFIRM if way.size() == 2 else PauseMenu.Page.OPTIONS
				if opened != wanted or _pause.page() != wanted or _pause._at != 0 or _settings._values != before:
					hit.append("%s, %d fotogrammi, a %.2f" % ["Chiudi" if way.size() == 2 else "Opzioni", gap, along])
				while _pause.page() != PauseMenu.Page.NONE:
					await _key(KEY_ESCAPE)
	_check(hit.is_empty(), "un doppio clic su Chiudi il gioco o Opzioni apre la pagina e basta", hit)


func _not_now() -> void:
	await _frames(40)
	_time.focus = _time.config.focus_max
	await _key(KEY_SPACE)
	await _key(KEY_ESCAPE)
	_check(_time.focus_active and _pause.page() == PauseMenu.Page.NONE, "nel Focus Esc non apre la pausa", _time_state())
	await _key(KEY_SPACE)
	await _frames(1)
	await _key(KEY_ESCAPE)
	_check(_pause.page() == PauseMenu.Page.NONE, "e nemmeno subito dopo, quando può aprirsi una carta")
	await _frames(120)
	# La grande carica tiene ferme le schermate per un minuto: la pausa resta.
	_time.on_scene_held(true)
	await _key(KEY_ESCAPE)
	_check(_pause.page() == PauseMenu.Page.ROOT, "durante la grande carica sì")
	await _key(KEY_ESCAPE)
	_time.on_scene_held(false)
	await _frames(120)
	_time.on_level_up_changed(true)
	await _key(KEY_ESCAPE)
	await _key(KEY_R)
	_check(_pause.page() == PauseMenu.Page.NONE and _restarts == 1, "con le carte aperte né pausa né R")
	_time.on_level_up_changed(false)
	await _key(KEY_M)
	_check(_map.is_open() and _time.sim_speed == 0.0, "M giocando apre la mappa, e il gioco si ferma")
	await _key(KEY_ESCAPE)
	_check(not _map.is_open() and _pause.page() == PauseMenu.Page.NONE and _time.sim_speed == 1.0, "aperta giocando con M, Esc la chiude e si gioca")
	_run_system._end(false)
	await _frames(3)
	await _key(KEY_R)
	await _key(KEY_C)
	_check(_restarts == 2 and _changes == 2, "a partita finita R e C non chiedono niente", [_restarts, _changes])


func _bad_file() -> void:
	for text: String in ["questo non è un file di opzioni [[[", "[opzioni]\nmusic=99\nshake=\"forte\"\nlook_speed=0\neffects=3\n"]:
		var file: FileAccess = FileAccess.open(SAVED, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		OS.remove_logger(_errors)  # il motore scrive il suo errore di lettura: qui è voluto
		var again: SettingsSystem = SettingsSystem.new()
		again.config = _settings.config
		add_child(again)
		OS.add_logger(_errors)
		var effects: int = 3 if text.contains("effects") else 7
		_check(again.value(SettingsSystem.MUSIC) == 7 and again.value(SettingsSystem.SHAKE) == 10 and again.value(SettingsSystem.LOOK_SPEED) == 5 and again.value(SettingsSystem.EFFECTS) == effects, "un file rovinato: si riparte dai valori giusti", again._values)
		again.queue_free()


# --- Attrezzi --------------------------------------------------------------------------------------

func _words() -> PackedStringArray:
	var words: PackedStringArray = PackedStringArray()
	for row: MenuRow in _pause.rows():
		words.append(row.text)
	return words


# Le scritte che arrivano alla punta sfilacciata.
func _spilled() -> PackedStringArray:
	var words: PackedStringArray = PackedStringArray()
	for k: int in _pause.rows().size():
		var strip: ScarfStrip = _pause.stage().strips()[k]
		if strip.name_span().y > strip.length - 0.2:
			words.append(_pause.rows()[k].text)
	return words


# Chi tiene fermo il Tempo, quando un controllo non torna.
func _time_state() -> PackedStringArray:
	var held: PackedStringArray = PackedStringArray()
	for flag: String in ["focus_active", "_menu", "_duel", "_waiting", "_run_over", "_paused", "_evolving", "_pact", "_learning", "_prize"]:
		if _time.get(flag):
			held.append(flag)
	return held


# I pezzi dell'interfaccia della partita che si vedono ancora.
func _lit() -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for group: StringName in [HudCurtain.IN_BURST, HudCurtain.IN_FOCUS, HudCurtain.IN_MENU]:
		for node: Node in get_tree().get_nodes_in_group(group):
			if (node as CanvasLayer).visible:
				names.append(node.name)
	return names


func _hud_away() -> bool:
	return not _hud.visible or not _hud.play_shown()


func _check(ok: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("[%s] %s%s" % ["ok" if ok else "NO", what, "" if ok else "  (%s)" % str(detail)])


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


# Il mouse arriva da lontano, come quando lo si muove davvero.
func _point(at: Vector2) -> void:
	if not _pause._dragging:
		await _nudge(at + Vector2(0.0, 400.0 if at.y < 540.0 else -400.0))
	await _nudge(at)


func _click(at: Vector2) -> void:
	await _press_mouse(at, true)
	await _press_mouse(at, false)


func _nudge(at: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	get_viewport().push_input(event, true)
	await _frames(2)


func _press_mouse(at: Vector2, pressed: bool, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = button
	event.pressed = pressed
	get_viewport().push_input(event, true)
	await _frames(2)


func _frames(count: int) -> void:
	for n: int in count:
		await get_tree().process_frame


func _photo(called: String) -> void:
	if _shots.is_empty():
		return
	RenderingServer.render_loop_enabled = true
	await _frames(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_shots, called], 0.9)
	RenderingServer.render_loop_enabled = false
