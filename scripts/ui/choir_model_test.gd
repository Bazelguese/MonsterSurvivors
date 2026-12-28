extends Node
## Vetrina del Coro (passi C1 e C2, docs/superpowers/specs/2026-12-27-boss-coro-design.md): il corpo fatto di
## maschere e il suo volto grande, nella radura del duello, con la squadra davanti per la misura.
## Si guarda e basta: il gioco non lo usa ancora.
## Q/E gli giri attorno; W/S più vicino o più lontano; Z/X più in alto o più in basso; F da vicino;
## 1-5 i colpi (la prima volta l'agguato, la seconda il colpo); 0 l'allarme; 6 colpito; 7 a terra e si rialza;
## 8 metà vita; 9 la fine; R da capo; Tab chi guardano; C corpo o volto grande; V le espressioni; M le bocche;
## G l'enigma; H le scritte.
## Prove: -- --check --quit-at-end (con xvfb-run, per gli shader; --part=1/2 un pezzo);
## -- --shots=<cartella> (--only=corpo,volto); -- --tour il giro automatico (--tour=1/6 un pezzo), da registrare con --write-movie;
## -- --check --part=moves --moves=embrace,canon_face i movimenti, uno per uno (ChoirMovesChecks; vuoto = tutti;
## --from=giro,inclinazione da un altro lato), con --headless --fixed-fps 60;
## -- --strip=<cartella> --only=embrace,split un movimento a fotogrammi.

const DUEL: PackedScene = preload("res://scenes/boss_duel.tscn")
const BODY: PackedScene = preload("res://scenes/choir_model.tscn")
const SQUAD: DuelSetup = preload("res://data/duel/prova_classi.tres")
const CLASS: ClassData = preload("res://data/classes/specialista.tres")
const MOST_MASK: int = 230
const MOST_BODY: int = 36000
const MOST_FACE: int = 40000
const MOST_MILLISECONDS: float = 4.0
## Quanta parte di una faccia del volto grande può stare dietro a un'altra, vista dal duello.
const MOST_COVERED: float = 0.03
## Due maschere possono sfiorarsi per così tanti secondi mentre si scambiano di posto, e in così poche volte su 12 viste.
const PASSING: float = 0.8
const MOST_BRUSHED: int = 1
const NEAR: float = 3.0
const FAR: float = 32.0
const FOV: float = 40.0
## I pini e le pietre più alti di così spariscono da qui a tanto da lui.
const TALL: float = 1.2
const CLEAR: float = 26.0
const TURN_SPEED: float = 80.0
## Le viste di partenza: distanza, inclinazione, giro, a che altezza guarda.
const WIDE: Vector4 = Vector4(19.0, 4.0, -44.0, 4.2)
const CLOSE: Vector4 = Vector4(6.5, 0.0, -48.0, 6.6)
## Di lato, con la squadra dentro; e quasi da dove sta lei.
const ASIDE: Vector4 = Vector4(24.0, 6.0, 14.0, 3.0)
const FRONT: Vector4 = Vector4(14.0, -2.0, -60.0, 5.6)
const FACE: Vector4 = Vector4(20.0, 0.0, -48.0, 5.2)
const LOOKS: Array[String] = ["fisso", "aperto", "sganciato", "senza_occhi"]
## Gli elementi dell'enigma da far vedere.
const RIDDLES: Array[Color] = [Color(0.35, 0.85, 1.0), Color(0.45, 1.0, 0.35), Color(1.0, 0.85, 0.2)]
## Foto: nome, volto grande, vista, espressione, chi guardano (-1 = la telecamera), bocche, enigma.
const SHOTS: Array[Array] = [
	["corpo_lontano", false, Vector4(19.0, 4.0, -44.0, 4.2), 0, -1, 0.0, -1],
	["corpo_intero", false, Vector4(15.0, 2.0, -44.0, 4.4), 0, -1, 0.0, -1],
	["corpo_mani", false, Vector4(4.5, 2.0, -36.0, 7.0), 0, -1, 0.0, -1],
	["corpo_fianco", false, Vector4(15.0, 4.0, 20.0, 4.4), 0, 0, 0.0, -1],
	["corpo_vicino", false, Vector4(6.5, 0.0, -48.0, 7.0), 0, -1, 0.0, -1],
	["corpo_spire", false, Vector4(9.0, 12.0, -48.0, 2.0), 0, -1, 0.0, -1],
	["corpo_lato", false, Vector4(19.0, 4.0, 46.0, 4.2), 0, -1, 0.0, -1],
	["corpo_dietro", false, Vector4(19.0, 6.0, 136.0, 4.2), 0, -1, 0.0, -1],
	["corpo_alto", false, Vector4(26.0, 45.0, -44.0, 3.0), 0, -1, 0.0, -1],
	["corpo_mostro", false, Vector4(19.0, 5.0, -44.0, 4.2), 0, 0, 0.0, -1],
	["corpo_canta", false, Vector4(12.0, 0.0, -48.0, 5.6), 0, -1, 1.0, -1],
	["corpo_enigma", false, Vector4(12.0, 0.0, -48.0, 5.6), 0, -1, 0.0, 0],
	["volto_fisso", true, Vector4(20.0, 0.0, -48.0, 5.2), 0, -1, 0.0, -1],
	["volto_aperto", true, Vector4(20.0, 0.0, -48.0, 5.2), 1, -1, 1.0, -1],
	["volto_sganciato", true, Vector4(20.0, 0.0, -48.0, 5.2), 2, -1, 1.0, -1],
	["volto_senza_occhi", true, Vector4(20.0, 0.0, -48.0, 5.2), 3, -1, 0.0, -1],
	["volto_squadra", true, Vector4(25.0, 6.0, -20.0, 5.0), 0, 0, 0.0, -1],
	["volto_vicino", true, Vector4(8.0, 0.0, -48.0, 6.6), 0, -1, 0.0, -1],
	["volto_alto", true, Vector4(28.0, 45.0, -44.0, 4.0), 0, -1, 0.0, -1],
	["volto_fianco", true, Vector4(20.0, 4.0, 40.0, 5.2), 0, 0, 0.0, -1],
	["volto_dietro", true, Vector4(20.0, 6.0, 136.0, 5.2), 0, 0, 0.0, -1],
]

var _stage: DuelStage
var _choir: ChoirModel
var _view: Vector4 = WIDE
## Quanto si guarda verso la squadra invece che lui (0-1).
var _across: float = 0.0
var _close: bool = false
var _automatic: bool = false
var _on: int = -1
var _singing: bool = false
var _open: float = 0.0
var _riddle: int = -1
var _help: Label
var _checks: int = 0
var _wrong: int = 0
var _faces: Dictionary[Mesh, PackedVector3Array] = {}
var _rims: Dictionary[Mesh, PackedVector3Array] = {}
## La faccia come albero di triangoli del motore: dice in fretta se un pezzo di retta la attraversa.
var _trees: Dictionary[Mesh, TriangleMesh] = {}
var _hands: Dictionary[Mesh, PackedVector3Array] = {}
var _errors: ScriptErrors = ScriptErrors.new()


func _ready() -> void:
	OS.add_logger(_errors)
	DuelStage.DEFAULT_CONFIG.set(&"entrance", false)
	var scene: Node3D = DUEL.instantiate() as Node3D
	add_child(scene)
	_stage = scene.get_node(^"DuelStage") as DuelStage
	(scene.get_node(^"DuelSystem") as DuelSystem).start(SQUAD.for_class(CLASS))
	# Del duello serve solo il luogo: niente schermata, tasti e boss di prima.
	var screen: CanvasLayer = scene.get_node(^"Ui") as CanvasLayer
	screen.visible = false
	screen.process_mode = Node.PROCESS_MODE_DISABLED
	_stage.boss_figure().visible = false
	_choir = BODY.instantiate() as ChoirModel
	add_child(_choir)
	_choir.position = _stage.config.boss_at
	# Il davanti del corpo guarda la squadra.
	var way: Vector3 = -_stage.config.line()
	_choir.rotation.y = atan2(way.x, way.z)
	_choir.paint(&"moon_direction", _stage.config.moon_direction)
	_choir.shade(&"shadow_reach", _stage.config.shadow_reach)
	_choir.shade(&"shadow_color", _stage.config.shadow_color)
	_clear_ring()
	# Sopra il filtro dell'atmosfera, se no le scritte escono sfocate.
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_help = Label.new()
	_help.position = Vector2(28.0, 20.0)
	_help.add_theme_font_size_override(&"font_size", 24)
	_help.add_theme_constant_override(&"outline_size", 8)
	_help.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(_help)
	_look()
	_choir.reset()
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--strip="):
			_take_strips.call_deferred(option.get_slice("=", 1))
		elif option == "--check":
			_check_all.call_deferred()
		elif option.begins_with("--shots="):
			_take_shots.call_deferred(option.get_slice("=", 1))
		elif option == "--tour" or option.begins_with("--tour="):
			_tour.call_deferred(option.get_slice("=", 1) if "=" in option else "")


# Il duello si guarda sempre da davanti; qui gli si gira attorno, e i pini vicini coprirebbero tutto.
func _clear_ring() -> void:
	for node: Node in _stage._scenery.get_children():
		var many: MultiMeshInstance3D = node as MultiMeshInstance3D
		if many == null:
			continue
		for i: int in many.multimesh.instance_count:
			var place: Transform3D = many.multimesh.get_instance_transform(i)
			if place.basis.y.length() > TALL and place.origin.distance_to(_stage.config.boss_at) < CLEAR:
				many.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), place.origin + Vector3.DOWN * 5.0))


func _process(delta: float) -> void:
	if not _automatic:
		_view.z += (_held(KEY_E) - _held(KEY_Q)) * TURN_SPEED * delta
		_view.x = clampf(_view.x * (1.0 + (_held(KEY_S) - _held(KEY_W)) * delta), NEAR, FAR)
		_view.y = clampf(_view.y + (_held(KEY_Z) - _held(KEY_X)) * 40.0 * delta, -8.0, 70.0)
		_open = move_toward(_open, float(_singing), delta * 3.0)
		_choir.open_mouths(_open)
		_tell()
	_look()


func _held(key: Key) -> float:
	return float(Input.is_physical_key_pressed(key))


func _look() -> void:
	var shot: DuelShot = DuelShot.new()
	shot.look_at = _stage.config.boss_at.lerp(_stage.figure_of(1).home, _across) + Vector3.UP * _view.w
	shot.distance = _view.x
	shot.tilt = _view.y
	shot.turn = _view.z
	shot.fov = FOV
	_stage._camera.go(shot, 0.0)
	_choir.see_from(shot.eye())
	if _on < 0:
		_choir.watch_viewer()
	else:
		_choir.watch(_stage.figure_of(_on).home + Vector3.UP * 1.0)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or _automatic:
		return
	match key.physical_keycode:
		KEY_C:
			_choir.set_form(ChoirModel.Form.BODY if _is_face() else ChoirModel.Form.FACE)
			_reframe()
		KEY_F:
			_close = not _close
			_reframe()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			# La prima volta mostra il colpo che farà, la seconda lo fa.
			var id: String = ChoirMovesChecks.STRIKES[key.physical_keycode - KEY_1]
			var ready: String = ChoirModel.READY + id
			_start_move(id if String(_choir.current_movement()).trim_suffix(ChoirModel.OF_FACE) == ready else ready)
		KEY_6:
			_start_move("hit")
		KEY_7:
			if _choir.is_down():
				_choir.rise()
			else:
				_choir.fall()
		KEY_8:
			if not _is_face():
				_choir.split()
		KEY_9:
			_choir.die()
		KEY_0:
			_start_move("loom")
		KEY_R:
			_choir.reset()
		KEY_V:
			_choir.set_expression((_choir.expression + 1 if _choir.expression < LOOKS.size() - 1 else ChoirModel.Look.OWN) as ChoirModel.Look)
		KEY_TAB:
			_on = _on + 1 if _on < _monsters() else -1
		KEY_M:
			_singing = not _singing
		KEY_G:
			_riddle = _riddle + 1 if _riddle < RIDDLES.size() - 1 else -1
			_show_riddle()
		KEY_H:
			_help.visible = not _help.visible


func _is_face() -> bool:
	return _choir.form == ChoirModel.Form.FACE


# Cambia distanza e altezza, ma resta dalla parte da cui si guardava.
func _reframe() -> void:
	var goal: Vector4 = CLOSE if _close else (FACE if _is_face() else WIDE)
	_view = Vector4(goal.x, goal.y, _view.z, goal.w)


func _show_riddle() -> void:
	if _riddle < 0:
		_choir.unmark()
	else:
		_choir.mark(RIDDLES[_riddle])


func _tell() -> void:
	_help.text = "IL CORO   %d fps   %d maschere, %d triangoli\nQ / E gli giri attorno    W / S più vicino o lontano    Z / X più in alto o in basso    F da vicino\n1 abbraccio  2 canone  3 voltata  4 sguardo  5 la tua voce (una volta: il colpo che farà; due: lo fa)    0 allarme    6 colpito\n7 a terra, si rialza    8 metà vita    9 fine    R da capo    TAB guardano: %s\nC corpo o volto    V espressione    M cantano    G l'enigma    H scritte" % [
			Engine.get_frames_per_second(), _choir.masks_shown(), _choir.triangles(), "te" if _on < 0 else ("il domatore" if _on == _monsters() else "un mostro")]


func _monsters() -> int:
	return CLASS.field_monsters


# --- Foto e giro --------------------------------------------------------------------------------
func _set_shot(shot: Array) -> void:
	_view = shot[2]
	_on = shot[4]
	_choir.set_expression(shot[3] as ChoirModel.Look)
	_choir.open_mouths(shot[5])
	_riddle = shot[6]
	_show_riddle()
	_look()
	if (shot[0] as String) in ["volto_fianco", "volto_dietro"]:
		_choir.see_from(_stage.figure_of(0).home + Vector3.UP * 4.0)
	_choir.set_form(ChoirModel.Form.FACE if shot[1] else ChoirModel.Form.BODY)


func _take_shots(folder: String) -> void:
	_automatic = true
	_help.visible = false
	DirAccess.make_dir_recursive_absolute(folder)
	var only: PackedStringArray = _option("--only=").split(",", false)
	await get_tree().create_timer(0.5).timeout  # poi si disegna solo quando serve una foto: vuole --fixed-fps
	RenderingServer.render_loop_enabled = false
	for shot: Array in SHOTS:
		if not only.is_empty() and not Array(only).any(func(part: String) -> bool: return (shot[0] as String).begins_with(part)):
			continue
		_set_shot(shot)
		await get_tree().process_frame
		_look()
		await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		get_viewport().get_texture().get_image().save_png(folder.path_join(shot[0] + ".png"))
	get_tree().quit()


# I movimenti a fotogrammi: un foglio per ognuno. --only=embrace,split; --frames=N; --on=N contro chi;
# --view=distanza,inclinazione,giro,altezza da dove.
func _take_strips(folder: String) -> void:
	_automatic = true
	_help.visible = false
	DirAccess.make_dir_recursive_absolute(folder)
	_choir.set_process(false)
	await get_tree().create_timer(0.5).timeout
	RenderingServer.render_loop_enabled = false
	var frames: int = int(_option("--frames=")) if _option("--frames=") != "" else 12
	var view: PackedFloat64Array = _option("--view=").split_floats(",", false)
	for id: String in _option("--only=").split(",", false):
		_view = Vector4(view[0], view[1], view[2], view[3]) if view.size() >= 4 else WIDE
		_across = view[4] if view.size() == 5 else 0.0
		_on = int(_option("--on=")) if _option("--on=") != "" else 1
		_look()
		_choir.set_form(ChoirModel.Form.FACE if id.ends_with(ChoirModel.OF_FACE) else ChoirModel.Form.BODY)
		_steps(0.5)
		_start_move(id.trim_suffix(ChoirModel.OF_FACE))
		var long: float = _choir._mover.move.seconds + (0.6 if id == "fall" else 0.0)
		var sheet: Image = null
		for k: int in frames:
			_steps(long / frames if k > 0 else 1.0 / 60.0)
			await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			RenderingServer.render_loop_enabled = false
			var image: Image = get_viewport().get_texture().get_image()
			image.resize(640, 360, Image.INTERPOLATE_BILINEAR)
			image.convert(Image.FORMAT_RGB8)
			if sheet == null:
				sheet = Image.create_empty(640 * 4, 360 * ceili(frames / 4.0), false, Image.FORMAT_RGB8)
			sheet.blit_rect(image, Rect2i(0, 0, 640, 360), Vector2i(k % 4 * 640, k / 4 * 360))
		sheet.save_jpg(folder.path_join(id + ".jpg"), 0.88)
	get_tree().quit()


# Comincia un movimento contro chi guardano (o il mostro in mezzo).
func _start_move(id: String) -> void:
	var target: Vector3 = _stage.figure_of(_on if _on >= 0 else 1).home
	match id:
		"fall":
			_choir.fall()
		"rise":
			_choir.fall()
			_steps(3.0)
			_choir.rise()
		"split":
			_choir.split()
		"die":
			_choir.die()
		"hit":
			_choir.hit(target + Vector3.UP * 4.0)
		"twitch":
			_choir.play(&"twitch")
		_:
			if id.begins_with(ChoirModel.READY):
				_choir.poise(StringName(id.trim_prefix(ChoirModel.READY)), target)
			elif id == "loom":
				_choir._mover.aim_at(_choir._flat(target))
				_choir.play(&"loom")
			else:
				_choir.strike(StringName(id), target)


func _option(start: String) -> String:
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with(start):
			return option.trim_prefix(start)
	return ""


# Il giro da filmare: ogni momento e ogni colpo, col corpo e poi col volto grande. In sei pezzi.
func _tour(part: String) -> void:
	_automatic = true
	_help.add_theme_font_size_override(&"font_size", 38)
	_help.text = ""
	_view = WIDE
	_look()
	_choir.reset()
	if part in ["", "1/6"]:
		_help.text = "Aspetta: ti fissano, e una ogni tanto ci ripensa"
		_cut(Vector4(17.0, 3.0, -52.0, 4.6), -1)
		_choir.play(&"twitch")
		await _fly(Vector4(13.0, 1.0, -40.0, 5.6), 3.2)
		_help.text = "Sceglie il bersaglio: si voltano insieme, una dopo"
		_cut(Vector4(9.0, 1.0, -34.0, 6.6), -1)
		await _fly(_view, 0.7)
		_on = 2
		await _fly(Vector4(8.5, 1.0, -30.0, 6.6), 2.2)
		_help.text = "Allarme: il collo si allunga fino a un passo"
		_cut(ASIDE, 1, 0.45)
		await _fly(_view, 0.4)
		_start_move("loom")
		await _fly(ASIDE + Vector4(-3.0, 0.0, 6.0, 0.0), 2.6)
	if part in ["", "2/6"]:
		await _show("Abbraccio: striscia, gli passa dietro e stringe", "embrace", ASIDE, 0.5)
		await _show("Lo stesso, da dove sta la squadra", "embrace", Vector4(13.0, 12.0, -118.0, 1.8), 0.9)
		await _show("Canone: tre gruppi, uno dopo l'altro (onde e suono arrivano con C4)", "canon", FRONT + Vector4(1.0, 0.0, 0.0, 0.4), 0.0)
	if part in ["", "3/6"]:
		await _show("Voltata: si girano di schiena, poi tutte insieme", "turn", Vector4(15.0, 2.0, -58.0, 4.8), 0.0)
		await _show("Sguardo: gli occhi si accendono uno alla volta", "stare", Vector4(17.0, -4.0, -62.0, 6.0), 0.0)
		await _show("La tua voce: tutte mute, poi parla solo quella in ritardo", "voice", Vector4(18.0, -3.0, -56.0, 6.2), 0.0)
	if part in ["", "4/6"]:
		_help.text = "Colpito: sbattono da quella parte"
		_cut(Vector4(12.0, 1.0, -40.0, 6.0), 1)
		await _fly(_view, 0.6)
		_start_move("hit")
		await _fly(_view, 1.6)
		_help.text = "A terra: cadono le facce, le mani le cercano, poi cadono anche le braccia"
		_cut(Vector4(16.0, 7.0, -40.0, 3.6), 1)
		await _fly(_view, 0.5)
		_start_move("fall")
		await _fly(Vector4(14.0, 10.0, -30.0, 2.6), 4.8)
		_help.text = "Si rialza, prima di schiena"
		_choir.rise()
		await _fly(Vector4(16.0, 4.0, -44.0, 4.2), 4.2)
		_help.text = "Metà vita: è cieco, poi ti trova, poi si apre"
		_cut(Vector4(21.0, 2.0, -52.0, 4.6), -1)
		await _fly(_view, 0.6)
		_choir.split()
		await _fly(Vector4(19.0, -2.0, -58.0, 5.0), 8.0)
	if part in ["", "5/6"]:
		_choir.set_form(ChoirModel.Form.FACE)
		_help.text = "I suoi quattro volti"
		_cut(Vector4(19.0, -2.0, -50.0, 5.2), -1)
		for look: ChoirModel.Look in [ChoirModel.Look.STARE, ChoirModel.Look.OPEN, ChoirModel.Look.LOOSE, ChoirModel.Look.BLIND]:
			_choir.set_expression(look)
			await _fly(_view + Vector4(-0.5, 0.0, 0.0, 0.0), 1.9)
		_choir.set_expression(ChoirModel.Look.OWN)
		await _show("L'Abbraccio diventa un morso", "embrace", Vector4(26.0, 6.0, 12.0, 4.2), 0.4)
		await _show("Lo stesso, da chi lo prende", "embrace", Vector4(15.0, -2.0, -60.0, 5.0), 0.0)
		await _show("Canone, con la bocca grande", "canon", Vector4(19.0, -2.0, -60.0, 5.0), 0.0)
		await _show("Voltata", "turn", Vector4(19.0, 0.0, -56.0, 5.0), 0.0)
	if part in ["", "6/6"]:
		_choir.set_form(ChoirModel.Form.FACE)
		await _show("Sguardo", "stare", Vector4(18.0, -4.0, -62.0, 5.0), 0.0)
		_help.text = "A terra, e si rialza"
		_cut(Vector4(21.0, 5.0, -46.0, 4.0), 1)
		await _fly(_view, 0.4)
		_start_move("fall")
		await _fly(_view, 3.6)
		_choir.rise()
		await _fly(_view, 4.4)
		_help.text = "Vinto: smettono di guardarti una alla volta. Una resta"
		_cut(Vector4(19.0, 0.0, -56.0, 5.0), -1)
		await _fly(_view, 0.4)
		_choir.die()
		await _fly(Vector4(21.0, 3.0, -50.0, 4.4), 10.0)
	get_tree().quit()


# Un'inquadratura nuova, di colpo: tutti al loro posto, che guardano chi si dice.
func _cut(view: Vector4, on: int, across: float = 0.0) -> void:
	_view = view
	_across = across
	_on = on
	_look()
	_choir.reset()


# Un colpo contro il mostro in mezzo: l'agguato, il colpo, e un attimo dopo.
func _show(text: String, id: String, view: Vector4, across: float) -> void:
	_help.text = text
	_cut(view, 1, across)
	await _fly(_view, 0.4)
	_start_move(ChoirModel.READY + id)
	await _fly(_view, 1.5)
	_start_move(id)
	await _fly(_view, _choir.length_of(StringName(id)) + 0.3)


func _fly(goal: Vector4, seconds: float) -> void:
	var from: Vector4 = _view
	var gone: float = 0.0
	while gone < seconds:
		await get_tree().process_frame
		gone += get_process_delta_time()
		_view = from.lerp(goal, smoothstep(0.0, 1.0, gone / seconds))


# --- Controlli ----------------------------------------------------------------------------------
func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_wrong += 1
	print("[%s] %s" % ["ok" if ok else "NO", what])


func _check_all() -> void:
	_automatic = true
	_choir.set_process(false)
	var part: String = _option("--part=")
	if part == "moves":
		ChoirMovesChecks.new(self, _choir, _stage).run(_option("--moves=").split(",", false))
	if part in ["", "1/2"]:
		_check_weight()
		_check_gaze()
		_check_late()
		_check_time()
		_check_face()
	if part in ["", "2/2"]:
		_check_touching()
	if DisplayServer.get_name() != "headless":
		for shot: int in [0, 9]:
			_set_shot(SHOTS[shot])
			await RenderingServer.frame_post_draw
	OS.remove_logger(_errors)
	_expect(_errors.count + _errors.engine == 0, "nessun errore in tutta la prova, di script o del motore %s %s" % [_errors.first, _errors.first_engine])
	print("Il Coro, il corpo: %d sbagliati su %d" % [_wrong, _checks])
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _wrong > 0 else 0)


func _steps(seconds: float) -> void:
	for k: int in roundi(seconds * 60.0):
		_choir.advance(1.0 / 60.0)


func _check_weight() -> void:
	for face: bool in [false, true]:
		_choir.set_form(ChoirModel.Form.FACE if face else ChoirModel.Form.BODY)
		var most: int = MOST_FACE if face else MOST_BODY
		_expect(_choir.triangles() <= most, "%s: %d maschere, %d triangoli (al massimo %d)" % ["il volto" if face else "il corpo", _choir.masks_shown(), _choir.triangles(), most])
		var began: int = Time.get_ticks_usec()
		_steps(1.0)
		var spent: float = (Time.get_ticks_usec() - began) / 60000.0
		_expect(spent < MOST_MILLISECONDS, "%s: i suoi conti costano %.2f millesimi di secondo a fotogramma (al massimo %.0f)" % ["il volto" if face else "il corpo", spent, MOST_MILLISECONDS])
	_choir.set_form(ChoirModel.Form.BODY)
	_start_move("embrace")
	var from: int = Time.get_ticks_usec()
	_steps(1.5)
	var moving: float = (Time.get_ticks_usec() - from) / 90000.0
	_expect(moving < MOST_MILLISECONDS, "mentre colpisce i conti costano %.2f millesimi a fotogramma" % moving)
	_choir.reset()
	_expect(_choir._count(_choir.mask_mesh(0)) <= MOST_MASK, "una maschera ha %d triangoli" % _choir._count(_choir.mask_mesh(0)))


# Di quanti gradi la faccia i guarda lontano da questo punto (nel suo spazio).
func _off(i: int, point: Vector3) -> float:
	var place: Transform3D = _choir.mask_place(i)
	return rad_to_deg(place.basis.z.angle_to(point - place.origin))


func _worst(point: Vector3) -> float:
	var out: float = 0.0
	for i: int in _choir.masks_shown():
		if i != _choir.config.late:
			out = maxf(out, _off(i, point))
	return out


func _check_gaze() -> void:
	_on = -1
	_choir.set_form(ChoirModel.Form.BODY)
	for view: Vector2 in [Vector2(-44.0, 4.0), Vector2(46.0, 0.0), Vector2(136.0, 20.0), Vector2(-134.0, 45.0), Vector2(0.0, 65.0)]:
		_view = Vector4(17.0, view.y, view.x, 4.2)
		_look()
		_steps(4.0)
		_expect(_worst(_choir._eye) < 3.0, "ti guardano tutte da %.0f gradi, %.0f in alto (la peggiore %.1f gradi)" % [view.x, view.y, _worst(_choir._eye)])
		# E stanno dalla tua parte: sul collo nessuna resta nascosta dietro.
		var hidden: int = 0
		for i: int in _choir.config.neck_count:
			var place: Vector3 = _choir.mask_place(i).origin
			var spot: Vector3 = _choir.spine_at(_choir._seats[i].x)
			var to: Vector3 = _choir._eye - spot
			# Dietro = coperta dalla stoffa: più indietro del suo mezzo spessore.
			if (place - spot).dot(to.normalized()) < -0.5 * _choir.girth_at(_choir._seats[i].x):
				hidden += 1
		_expect(hidden == 0, "e sul collo nessuna resta dietro (%d)" % hidden)


func _check_late() -> void:
	var late: int = _choir.config.late
	_view = WIDE
	_on = -1
	_look()
	_choir.reset()
	_on = 0
	_look()
	var target: Vector3 = _choir._watched
	_steps(0.3)
	_expect(_worst(target) < 8.0 and _off(late, target) > 15.0, "cambiano bersaglio insieme, una no (le altre %.1f gradi, lei %.1f)" % [_worst(target), _off(late, target)])
	_steps(1.2)
	_expect(_off(late, target) < 4.0, "poi arriva anche lei (%.1f)" % _off(late, target))
	_on = -1


func _check_time() -> void:
	_look()
	_choir.reset()
	_choir.on_sim_speed_changed(0.0)
	var before: Transform3D = _choir.mask_place(3)
	_view.z += 90.0
	_look()
	_choir._process(0.5)
	_expect(_choir.mask_place(3) == before, "col gioco fermo sta fermo anche lui")
	_choir.on_sim_speed_changed(1.0)
	_choir._process(0.5)
	_expect(_choir.mask_place(3) != before, "e poi riprende")


func _check_face() -> void:
	_view = FACE
	_look()
	_choir.set_expression(ChoirModel.Look.STARE)
	_choir.set_form(ChoirModel.Form.FACE)
	var before: PackedVector2Array = PackedVector2Array()
	for look: int in LOOKS.size():
		var took: int = 0
		_choir.set_expression(look as ChoirModel.Look)
		while took < 120 and _choir._worn.count(look) < _choir.masks_shown():
			_steps(1.0 / 60.0)
			took += 1
		_steps(0.4)
		var hidden: int = 0
		var away: int = 0
		for i: int in _choir.masks_shown():
			hidden += int(_choir.faces_shown(i) < 0.5)
			away += int(not before.is_empty() and before[i].distance_to(_choir._spots[i]) > _choir.face.size * 0.3)
		_expect(took < 45, "%s: ci arriva in %.2f secondi" % [LOOKS[look], took / 60.0])
		_expect(hidden < 70 and (look == 0 or away > 40), "%s: è un'altra faccia (%d si spostano, %d restano al buio)" % [LOOKS[look], away, hidden])
		before = _choir._spots.duplicate()
	# A riposo non tiene sempre la stessa.
	_choir.set_expression(ChoirModel.Look.OWN)
	_choir.reset()
	var seen: Dictionary[int, bool] = {}
	for k: int in 30:
		_steps(1.0)
		seen[_choir._look] = true
	_expect(seen.size() >= 2, "a riposo cambia volto da solo (%d in 30 secondi)" % seen.size())
	_expect(_choir.eyes().size() == 2 and _choir.eyes()[0].y > 6.0, "gli occhi del boss sono due, in alto")


# Da ogni parte e in movimento: nessuna maschera ne buca un'altra, entra nella stoffa o va sotto terra.
func _check_touching() -> void:
	# Il corpo che guarda te, un mostro e il domatore; i quattro volti grandi.
	for round_of: int in 3 + LOOKS.size():
		if _option("--round=") != "" and int(_option("--round=")) != round_of:
			continue
		var face: bool = round_of >= 3
		_on = [-1, 0, _monsters()][round_of] if not face else -1
		_choir.set_expression(maxi(round_of - 3, 0) as ChoirModel.Look)
		var pierced: Dictionary[Vector2i, int] = {}
		var brushed: int = 0
		var inside: Dictionary[int, float] = {}
		var crossed: Dictionary[Vector2i, int] = {}
		var lowest: float = INF
		# Da dove si comincia a girargli attorno: --from=giro,inclinazione per provarne altri.
		var from: PackedFloat64Array = _option("--from=").split_floats(",", false)
		_view = (FACE if face else WIDE) + (Vector4(0.0, from[1], from[0], 0.0) if from.size() == 2 else Vector4.ZERO)
		_look()
		_choir.set_form(ChoirModel.Form.FACE if face else ChoirModel.Form.BODY)
		_choir.reset()
		for step: int in 12:
			# Gli si gira attorno, con uno scatto a metà.
			_view.z += 160.0 if step == 6 else 24.0
			_look()
			_steps(2.5)
			var now: Dictionary[Vector2i, int] = {}
			_touching(now)
			var arms: Dictionary[Vector2i, int] = {}
			if not face:
				_arms_through(arms)
				_hands_through(arms)
			if not now.is_empty() or not arms.is_empty():
				# Due che si scambiano di posto si sfiorano: conta chi, un attimo dopo, è ancora dentro.
				_steps(PASSING)
				var after: Dictionary[Vector2i, int] = {}
				_touching(after)
				# Lo stesso per un braccio che sta girando attorno a una faccia.
				var still: Dictionary[Vector2i, int] = {}
				if not face:
					_arms_through(still)
					_hands_through(still)
				for pair: Vector2i in arms:
					if still.has(pair):
						crossed[pair] = crossed.get(pair, 0) + 1
				for pair: Vector2i in now:
					if after.has(pair):
						pierced[pair] = pierced.get(pair, 0) + 1
					else:
						brushed += 1
			for i: int in _choir.masks_shown():
				var place: Transform3D = _choir.mask_place(i)
				for point: Vector3 in _rim_of(i):
					var at: Vector3 = place * point
					lowest = minf(lowest, at.y)
					if not face:
						for k: int in 41:
							var deep: float = _choir.girth_at(k / 40.0) * 0.9 - at.distance_to(_choir.spine_at(k / 40.0))
							if deep > 0.0:
								inside[i] = maxf(inside.get(i, 0.0), deep)
		var name: String = ["corpo", "corpo che guarda un mostro", "corpo che guarda il domatore", "volto"][mini(round_of, 3)] + (", " + LOOKS[round_of - 3] if face else "")
		# Per capire chi tocca chi.
		if "--pairs" in OS.get_cmdline_user_args():
			for pair: Vector2i in pierced:
				print(pair, " ", pierced[pair], " ", Vector2(_choir._cells[pair.x], _choir._cells[pair.y]) if face else (_choir._seats[pair.y] - _choir._seats[pair.x]), " profondita ", _choir.mask_place(pair.x).basis.z.normalized().dot(_choir.mask_place(pair.y).origin - _choir.mask_place(pair.x).origin), " mostra ", _choir.faces_shown(pair.x), " ", _choir.faces_shown(pair.y), " y ", _choir.mask_place(pair.x).origin.y)
			for i: int in inside:
				print("stoffa ", i, " ", inside[i], " ", _choir._offs[i])
		_expect(pierced.is_empty(), "%s: nessuna maschera resta dentro un'altra (%d coppie: %s; %d si sfiorano passando)" % [name, pierced.size(), str(pierced).left(300), brushed])
		_expect(brushed <= MOST_BRUSHED, "%s: di passaggio si sfiorano al massimo in %d" % [name, MOST_BRUSHED])
		if not face:
			_expect(crossed.is_empty(), "%s: nessun braccio e nessuna mano entrano in un'altra faccia (%d: %s)" % [name, crossed.size(), str(crossed).left(300)])
		if face:
			_check_clear(name)
		_expect(inside.is_empty(), "%s: nessuna entra nella stoffa (%s)" % [name, str(inside).left(300)])
		_expect(lowest > 0.0, "%s: nessuna va sotto terra (la più bassa a %.2f)" % [name, lowest])


# Da dove il duello guarda il volto (giro, inclinazione, distanza in altezze del volto: misurati nelle sue prove):
# nessuna faccia deve coprirne un'altra, né finire tagliata dal bordo del cappuccio.
func _check_clear(name: String) -> void:
	var worst: float = 0.0
	var over: int = 0
	var cut: int = 0
	var where: String = ""
	var cloth: TriangleMesh = _choir._shroud.mesh.generate_triangle_mesh()
	for turn: float in [-12.0, 0.0, 12.0, 24.0]:
		for tilt: float in [-18.0, -9.0, 0.0]:
			for far: float in [1.5, 2.4]:
				var middle: Vector3 = _choir.config.face_center
				var way: Vector3 = Basis(Vector3.UP, deg_to_rad(turn)) * Basis(Vector3.RIGHT, deg_to_rad(-tilt)) * Vector3.BACK
				# Si volta verso chi guarda: il giro è contato da dove guarda lui.
				var eye: Vector3 = middle + Basis(Vector3.UP, _choir._face_turn()) * way * far * _choir.config.face_height
				_choir.see_from(_choir.to_global(eye))
				_choir._pose(0.0)
				var found: Vector3 = _covered(eye, cloth)
				over += int(found.x)
				cut += int(found.z)
				if found.y > worst:
					worst = found.y
					where = "giro %.0f, inclinazione %.0f, distanza %.1f" % [turn, tilt, far]
	_look()
	_expect(worst < MOST_COVERED, "%s: da dove lo guarda il duello nessuna faccia ne copre un'altra (al più %.1f%% di una, %s; %d coppie in 24 viste)" % [name, worst * 100.0, where, over])
	_expect(cut == 0, "%s: e il cappuccio non ne taglia nessuna (%d in 24 viste)" % [name, cut])


# Viste da qui (nello spazio del Coro): quante coppie si coprono, quanta parte al massimo, e quante sono tagliate dalla stoffa.
func _covered(eye: Vector3, cloth: TriangleMesh) -> Vector3:
	var look: Transform3D = Transform3D(Basis.looking_at(_choir.mask_place(0).origin - eye), eye).affine_inverse()
	var hood: Transform3D = _choir._shroud.transform.affine_inverse()
	var flats: Array[PackedVector2Array] = []
	var out: Vector3 = Vector3.ZERO
	for i: int in _choir.masks_shown():
		var flat: PackedVector2Array = PackedVector2Array()
		if _choir.faces_shown(i) > 0.5:
			var hidden: int = 0
			var rim: PackedVector3Array = _rim_of(i)
			for point: Vector3 in rim:
				var at: Vector3 = _choir.mask_place(i) * point
				var seen: Vector3 = look * at
				flat.append(Vector2(seen.x, seen.y) / -seen.z)
				hidden += int(not cloth.intersect_segment(hood * eye, hood * at).is_empty())
			if hidden > 0 and hidden < rim.size():
				out.z += 1
				if "--pairs" in OS.get_cmdline_user_args():
					print("TAGLIA ", i, " ", _choir._spots[i], " ", _choir._deep[i], " ", hidden, "/", rim.size(), " da ", eye)
		flats.append(flat)
	for i: int in flats.size():
		for j: int in range(i + 1, flats.size()):
			if flats[i].is_empty() or flats[j].is_empty() or flats[i][0].distance_to(flats[j][0]) > 0.1:
				continue
			var common: float = 0.0
			for piece: PackedVector2Array in Geometry2D.intersect_polygons(flats[i], flats[j]):
				common += _area(piece)
			if common > 0.0:
				var part: float = common / minf(_area(flats[i]), _area(flats[j]))
				out.x += int(part > MOST_COVERED)
				if part > MOST_COVERED and "--pairs" in OS.get_cmdline_user_args():
					print("COPRE ", i, " ", j, " ", snappedf(part, 0.01), " ", _choir._cells[i], " ", _choir._cells[j], " ", _choir._spots[i], " ", _choir._spots[j], " ", _choir._deep[i], " ", _choir._deep[j])
				out.y = maxf(out.y, part)
	return out


func _area(shape: PackedVector2Array) -> float:
	var sum: float = 0.0
	for k: int in shape.size():
		sum += shape[k].cross(shape[(k + 1) % shape.size()])
	return absf(sum) * 0.5


# La faccia di una maschera, senza mano e braccio: i suoi triangoli (tre punti l'uno) e il contorno, in ordine.
func _face_of(i: int) -> PackedVector3Array:
	var mesh: Mesh = _choir.mask_mesh(i)
	if not _faces.has(mesh):
		var arrays: Array = mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var moves: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		var face: PackedVector3Array = PackedVector3Array()
		var rim: Array[Vector3] = []
		for at: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
			if moves[at].x > ChoirModel.LIMB_FROM:
				continue
			face.append(points[at])
			if absf(points[at].z) < 0.002 and not rim.any(func(q: Vector3) -> bool: return q.distance_to(points[at]) < 0.001):
				rim.append(points[at])
		rim.sort_custom(func(a: Vector3, b: Vector3) -> bool: return atan2(a.y, a.x) < atan2(b.y, b.x))
		_faces[mesh] = face
		_trees[mesh] = TriangleMesh.new()
		_trees[mesh].create_from_faces(face)
		_rims[mesh] = PackedVector3Array(rim)
	return _faces[mesh]


func _tree_of(i: int) -> TriangleMesh:
	_face_of(i)
	return _trees[_choir.mask_mesh(i)]


# I lati dei triangoli della mano di una maschera (due punti l'uno), ognuno una volta sola.
func _hand_edges(points: PackedVector3Array, moves: PackedVector2Array, order: PackedInt32Array) -> PackedVector3Array:
	var edges: PackedVector3Array = PackedVector3Array()
	var seen: Dictionary[Vector3, bool] = {}
	for at: int in range(0, order.size(), 3):
		if absf(moves[order[at]].x - 100.0) > 0.5:
			continue
		for side: int in 3:
			var a: Vector3 = points[order[at + side]]
			var b: Vector3 = points[order[at + (side + 1) % 3]]
			var middle: Vector3 = ((a + b) * 0.5).snapped(Vector3.ONE * 0.0005)
			if not seen.has(middle):
				seen[middle] = true
				edges.append(a)
				edges.append(b)
	return edges


# Le mani che entrano nella faccia di un'altra maschera.
func _hands_through(crossed: Dictionary[Vector2i, int]) -> void:
	for i: int in _choir.masks_shown():
		if _choir.is_limp(i):
			continue
		_face_of(i)
		if not _hands.has(_choir.hand_mesh(i)):
			var arrays: Array = _choir.hand_mesh(i).surface_get_arrays(0)
			_hands[_choir.hand_mesh(i)] = _hand_edges(arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_TEX_UV2], arrays[Mesh.ARRAY_INDEX])
		var hand: PackedVector3Array = _hands[_choir.hand_mesh(i)]
		for j: int in _choir.masks_shown():
			var mine: Transform3D = _choir.mask_place(i)
			var other: Transform3D = _choir.mask_place(j)
			if i == j or mine.origin.distance_to(other.origin) > 1.2 * mine.basis.x.length():
				continue
			var into: Transform3D = other.affine_inverse() * mine
			var face: TriangleMesh = _tree_of(j)
			var hit: bool = false
			for k: int in range(0, hand.size(), 2):
				var a: Vector3 = into * hand[k]
				var b: Vector3 = into * hand[k + 1]
				if maxf(a.z, b.z) < 0.0 or minf(a.z, b.z) > 0.42 or minf(absf(a.x), absf(b.x)) > 0.4 or minf(absf(a.y), absf(b.y)) > 0.52:
					continue
				if not face.intersect_segment(a, b).is_empty():
					hit = true
					break
			if hit:
				crossed[Vector2i(i, j)] = crossed.get(Vector2i(i, j), 0) + 1


func _rim_of(i: int) -> PackedVector3Array:
	_face_of(i)
	return _rims[_choir.mask_mesh(i)]


# Le braccia che passano dentro la faccia di un'altra maschera.
func _arms_through(crossed: Dictionary[Vector2i, int]) -> void:
	for i: int in _choir.masks_shown():
		if _choir.is_limp(i):
			continue
		var arm: PackedVector3Array = _choir.arm_of(i)
		for j: int in _choir.masks_shown():
			if i == j:
				continue
			var into: Transform3D = _choir.mask_place(j).affine_inverse()
			var face: TriangleMesh = _tree_of(j)
			for bone: int in 2:
				var a: Vector3 = into * arm[bone]
				var b: Vector3 = into * arm[bone + 1]
				if Geometry3D.get_closest_point_to_segment(Vector3(0.0, 0.0, 0.15), a, b).distance_to(Vector3(0.0, 0.0, 0.15)) > 0.7:
					continue
				if not face.intersect_segment(a, b).is_empty():
					crossed[Vector2i(i, j)] = crossed.get(Vector2i(i, j), 0) + 1


func _touching(pierced: Dictionary[Vector2i, int]) -> void:
	var count: int = _choir.masks_shown()
	for i: int in count:
		# Nel volto grande chi è voltata non si vede: non conta.
		if _is_face() and _choir.faces_shown(i) < 0.5:
			continue
		var mine: Transform3D = _choir.mask_place(i)
		var rim: PackedVector3Array = _rim_of(i)
		for j: int in count:
			var other: Transform3D = _choir.mask_place(j)
			if i == j or (_is_face() and _choir.faces_shown(j) < 0.5) or mine.origin.distance_to(other.origin) > mine.basis.x.length():
				continue
			var into: Transform3D = other.affine_inverse() * mine
			var face: TriangleMesh = _tree_of(j)
			for k: int in rim.size():
				var a: Vector3 = into * rim[k]
				var b: Vector3 = into * rim[(k + 1) % rim.size()]
				# Tutto dietro o tutto davanti alla faccia: non la tocca.
				if maxf(a.z, b.z) < 0.0 or minf(a.z, b.z) > 0.42:
					continue
				if not face.intersect_segment(a, b).is_empty():
					pierced[Vector2i(mini(i, j), maxi(i, j))] = pierced.get(Vector2i(mini(i, j), maxi(i, j)), 0) + 1
					break
