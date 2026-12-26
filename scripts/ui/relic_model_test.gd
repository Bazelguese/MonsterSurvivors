extends "res://scripts/ui/tamer_model_test.gd"
## Vetrina dei 15 cimeli in 3D (passi R1 e R2): tre alla volta sospesi attorno al domatore, con la
## folla, il terreno e la telecamera del gioco, e la vera schermata della scelta. Estende la vetrina del
## domatore: stessi tasti (WASD, Q/E, Z/X, F, O, H, T).
## N passa ai tre dopo; Invio apre la schermata della scelta con quei tre; 1-3 o clic scelgono e
## si torna qui.
## Prove: -- --check --quit-at-end (con xvfb-run); -- --shots=<cartella>.

@export var relics: Array[RelicData] = []

# Dove stanno, visti dalla telecamera (destra, verso chi guarda), e a che altezza.
const SPOTS: Array[Vector2] = [Vector2(-1.3, 0.35), Vector2(1.15, 0.35), Vector2(2.35, 0.35)]
const HEIGHTS: Array[float] = [1.1, 1.1, 1.1]
const MOST_TRIANGLES: int = 800

@onready var _screen: ZonesRelicScreen = $ZonesRelicScreen

var _models: Array[RelicModel] = []
var _page: int = 0


func _ready() -> void:
	for k: int in SPOTS.size():
		var model: RelicModel = RelicModel.new()
		model.raised = HEIGHTS[k]
		add_child(model)
		model.wear(relics[k])
		_models.append(model)
	super()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_screen.on_relics_offered(_three(), "La vetrina")
		return
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_N:
		_turn_page(_page + 1)
	super(event)
	for model: RelicModel in _models:
		model.on_sim_speed_changed(SLOW if _slow else 1.0)


# I tre di questa pagina.
func _three() -> Array[RelicData]:
	return relics.slice(_page * SPOTS.size(), (_page + 1) * SPOTS.size())


func _turn_page(page: int) -> void:
	_page = page % (relics.size() / SPOTS.size())
	for k: int in _models.size():
		_models[k].wear(_three()[k])


func _follow() -> void:
	super()
	for k: int in _models.size():
		var spot: Vector2 = CameraConfig.turn_ground(SPOTS[k], _turn)
		_models[k].position = Vector3(_tamer.position.x + spot.x, HEIGHTS[k], _tamer.position.z + spot.y)


func _tell() -> void:
	_help.text = "I cimeli in 3D: %s\nN i tre dopo    INVIO apre la scelta vera, 1-3 o clic scelgono\nWASD cammina    Q / E gira la telecamera    Z / X la inclina    F distanza: %s\nO folla    H filtro    T tempo %s" % [
			", ".join(_three().map(func(one: RelicData) -> String: return one.display_name)), VIEW_NAMES[_view], "lento" if _slow else "normale"]


# --- Foto ---------------------------------------------------------------------------------------
func _take_shots(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	_help.visible = false
	for page: int in relics.size() / SPOTS.size():
		_turn_page(page)
		for model: RelicModel in _models:
			model.hold(20.0)
		for shot: Array in [["vicino", 0.0, 14.0, 2, false], ["gioco", 0.0, 45.0, 0, true]]:
			await _pose(["", &"idle", 0.0, Vector2(0.35, 1.0), shot[1], shot[2], shot[3], shot[4]])
			get_viewport().get_texture().get_image().save_png(folder.path_join("%s_%d.png" % [shot[0], page + 1]))
		_screen.on_relics_offered(_three(), "La vetrina")
		for k: int in SPOTS.size():
			for ribbon: ChoiceRibbon in _screen.ribbons():
				ribbon.mouse_exited.emit()
			_screen.ribbons()[k].mouse_entered.emit()
			await _wait(1.5)
			await _drawn()
			get_viewport().get_texture().get_image().save_png(folder.path_join("scelta_%d_%d.png" % [page + 1, k + 1]))
		_screen._pick(0)
	get_tree().quit()


# --- Controlli ----------------------------------------------------------------------------------
func _check() -> void:
	var errors: ScriptErrors = ScriptErrors.new()
	OS.add_logger(errors)
	_photo = true
	for page: int in relics.size() / SPOTS.size():
		_turn_page(page)
		for k: int in _models.size():
			var one: RelicData = _three()[k]
			_expect(one.model != null and one.cloth != null and _models[k].triangles() <= MOST_TRIANGLES, "%s: modello e tessuto, %d triangoli (al massimo %d)" % [one.display_name, _models[k].triangles(), MOST_TRIANGLES])
	# Nel mondo va col tempo del gioco.
	var before: float = _models[0].turned()
	await _wait(0.3)
	_expect(absf(_models[0].turned() - before) > 5.0, "nel mondo gira")
	_models[0].on_sim_speed_changed(0.0)
	before = _models[0].turned()
	await _wait(0.3)
	_expect(_models[0].turned() == before, "col gioco fermo sta fermo")
	await _check_screen()
	if DisplayServer.get_name() != "headless":
		await _check_frame()
	OS.remove_logger(errors)
	_expect(errors.count + errors.engine == 0, "nessun errore in tutta la prova %s" % errors.told_all())
	print("Cimeli in 3D: %d sbagliati su %d" % [_wrong, _done])
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _wrong > 0 else 0)


func _check_screen() -> void:
	var view: RelicView = _screen.view()
	_expect(not view.is_running(), "a schermata chiusa non si disegna niente")
	# Uno senza modello: oggi ce l'hanno tutti, ma un cimelio nuovo può nascere senza.
	var plain: RelicData = relics[1].duplicate()
	plain.model = null
	var offers: Array[RelicData] = [relics[0], plain, relics[2]]
	_screen.on_relics_offered(offers, "La prova")
	_expect(_screen.poster().shown_picture() == view.get_texture() and view.is_running(), "sul poster c'è il cimelio che gira")
	var before: float = view.model().turned()
	await _wait(0.5)
	_expect(absf(view.model().turned() - before) > 5.0, "e gira anche col gioco fermo")
	_screen.ribbons()[1].mouse_entered.emit()
	_expect(_screen.poster().shown_picture() == plain.picture and not view.is_running(), "chi non ha il modello mostra la sua foto")
	_screen.ribbons()[2].mouse_entered.emit()
	_expect(_screen.poster().shown_picture() == view.get_texture() and view.is_running() and _screen.poster().shown_name() == relics[2].display_name, "e tornando su uno col modello si rivede lui")
	await _wait(1.0)
	before = view.model().turned()
	_screen.ribbons()[2].mouse_entered.emit()
	_expect(absf(view.model().turned() - before) < 5.0, "ripassando sullo stesso non riparte da capo")
	await _press(KEY_1)
	_expect(not _screen.is_open() and not view.is_running(), "scelto uno, si smette di disegnare")
	# Il viandante: più di tre, e ci si ripensa.
	var owned: Array[RelicData] = relics.slice(0, 5)
	_screen.on_trade_offered(owned)
	_expect(_screen.ribbons().size() == 5 and view.is_running(), "dal viandante, con cinque cimeli, gira lo stesso")
	await _wait(0.5)
	await _press(KEY_ESCAPE)
	_expect(not _screen.is_open() and not view.is_running(), "con Esc si chiude e non si disegna più")


# Quanto riempie il riquadro, girando: mai fino al bordo, mai troppo piccolo.
func _check_frame() -> void:
	var view: RelicView = _screen.view()
	# Il bordo da adesivo del poster, e quanto va su e giù.
	var config: RelicModelConfig = RelicModel.DEFAULT_CONFIG
	var needed: int = 4 + ceili(config.bob / config.view_size * config.view_pixels)
	for relic: RelicData in relics:
		view.show_relic(relic)
		var room: int = view.size.x
		var widest: int = 0
		var least: int = room * room
		for step: int in 12:
			view.model().hold(step * 30.0)
			await _drawn()
			var used: Rect2i = view.get_texture().get_image().get_used_rect()
			room = mini(room, mini(mini(used.position.x, used.position.y), mini(view.size.x - used.end.x, view.size.y - used.end.y)))
			widest = maxi(widest, maxi(used.size.x, used.size.y))
			least = mini(least, used.size.y)
		_expect(room >= needed and widest > view.size.x / 2 and least > 0, "%s: girando resta a %d pixel dal bordo (almeno %d), occupa fino a %d su %d" % [relic.display_name, room, needed, widest, view.size.x])
	view.stop()


func _press(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame
	await get_tree().process_frame
