extends Node
## Vetrina del Cercatore (passi R1 e R2, docs/superpowers/specs/2026-12-29-boss-cercatore-design.md): il corpo vero e tutti i
## suoi movimenti, prima e dopo metà vita, nella radura del duello con la squadra davanti. Il gioco non lo usa ancora.
## 1 Tastoni, 2 Acqua nera, 3 Rovista, 4 Dentro, 5 Sei tu? (con Maiusc: l'agguato, prima del colpo); 6 colpito; 7 cade e si
## rialza; 8 cammina; 9 metà vita; 0 la fine; V (dopo metà vita) torna a cercare e riesce; G chi guarda; R da capo.
## C prima o dopo metà vita; Q/E gli giri attorno; W/S più vicino o più lontano; Z/X più in alto o più in basso;
## F da vicino (la pancia, o la testa); T tempo lento; H le scritte.
## Prove: -- --check --quit-at-end (con xvfb-run, per lo shader); -- --shots=<cartella> (--only=prima,dopo); -- --strip=<cartella>
## --only=split,die (--view=distanza,inclinazione,giro,altezza --span=da,a --count=N) un movimento a fotogrammi;
## -- --tour il giro automatico (--tour=1/9 un pezzo), da registrare con --write-movie.

const DUEL: PackedScene = preload("res://scenes/boss_duel.tscn")
const BODY: PackedScene = preload("res://scenes/seeker_model.tscn")
const SQUAD: DuelSetup = preload("res://data/duel/prova_classi.tres")
const CLASS: ClassData = preload("res://data/classes/specialista.tres")
const MOST: int = 8000
const NEAR: float = 2.5
const FAR: float = 32.0
const FOV: float = 38.0
## I pini e le pietre più alti di così spariscono da qui a tanto da lui.
const TALL: float = 1.2
const CLEAR: float = 26.0
const TURN_SPEED: float = 80.0
const SLOW: float = 0.1
## Le viste di partenza, prima e dopo: distanza, inclinazione, giro (0 = davanti al corpo), a che altezza guarda.
const WIDE: Array[Vector4] = [Vector4(20.0, 1.0, -14.0, 4.6), Vector4(23.0, 1.0, -14.0, 5.8)]
const CLOSE: Array[Vector4] = [Vector4(9.0, 0.0, -18.0, 5.3), Vector4(7.5, 0.0, -14.0, 9.2)]
## Sopra quale osso si guarda da vicino.
const CLOSE_ON: Array[String] = ["gut", "jaw"]
const NAMES: Array[String] = ["prima di metà vita", "dopo metà vita"]
## Foto: nome, prima o dopo, vista, secondo del respiro e, se non è il centro del corpo, l'osso sopra cui guarda.
const SHOTS: Array[Array] = [
	["prima_davanti", 0, Vector4(20.0, 1.0, -14.0, 4.6), 0.4], ["prima_lato", 0, Vector4(20.0, 1.0, -84.0, 4.6), 0.4], ["prima_altro", 0, Vector4(20.0, 1.0, 50.0, 4.6), 0.4], ["prima_dietro", 0, Vector4(20.0, 6.0, 160.0, 4.6), 0.4],
	["prima_pancia", 0, Vector4(7.0, 0.0, -18.0, 5.2), 0.4, "gut"], ["prima_collo", 0, Vector4(8.0, -4.0, 6.0, 7.8), 0.4, "neck3"], ["prima_mani", 0, Vector4(7.0, 2.0, 40.0, 5.4), 0.4, "handL"], ["prima_alto", 0, Vector4(22.0, 45.0, -20.0, 3.4), 0.4],
	["dopo_davanti", 1, Vector4(23.0, 1.0, -14.0, 5.8), 0.4], ["dopo_lato", 1, Vector4(23.0, 1.0, -84.0, 5.8), 0.4], ["dopo_altro", 1, Vector4(23.0, 1.0, 50.0, 5.8), 0.4], ["dopo_dietro", 1, Vector4(23.0, 6.0, 160.0, 5.8), 0.4],
	["dopo_testa", 1, Vector4(6.0, 0.0, -12.0, 9.0), 0.4, "jaw"], ["dopo_profilo", 1, Vector4(8.0, 0.0, -80.0, 9.4), 0.4, "jaw"], ["dopo_pancia", 1, Vector4(7.5, 0.0, -10.0, 4.8), 0.4, "gut"], ["dopo_mano", 1, Vector4(6.5, 8.0, 20.0, 1.0), 0.4, "handL"],
]

## I colpi, nell'ordine dei tasti, e come si chiamano.
const BLOWS: Array[StringName] = [&"grope", &"spew", &"rummage", &"swallow", &"clasp"]
const BLOW_NAMES: Array[String] = ["Tastoni", "Acqua nera", "Rovista", "Dentro", "Sei tu?"]
## Dove sta chi prende il colpo, in unità del modello (TARGET e UNDER di tools/seeker_moves.py), e chi è: un mostro o il domatore.
const TARGETS: Array[Vector3] = [Vector3(0.45, 0.0, 2.9), Vector3(0.0, 0.0, 3.6), Vector3(0.3, 0.0, 2.9), Vector3(0.45, 0.0, 2.9), Vector3(0.0, 0.0, 2.4)]
const WHO: Array[int] = [0, 1, 1, 0, -1]
const STRIP: int = 12
## Le ossa che si seguono cercando uno scatto.
const PLACES: Array[String] = ["handL", "handR", "footL", "footR", "head", "neck7", "chest", "shinL", "shinR", "foreL", "foreR", "hem3"]
## Da dove si guardano i colpi: di tre quarti, con chi li prende nello schermo.
const SIDE: Vector4 = Vector4(25.0, 8.0, -44.0, 4.0)
const SIDE_FOUND: Vector4 = Vector4(29.0, 7.0, -42.0, 5.8)

var _stage: DuelStage
var _boss: SeekerModel
var _view: Vector4 = WIDE[0]
var _close: bool = false
## Dove si guarda, dal centro del corpo.
var _aside: Vector3 = Vector3.ZERO
## Il giro della telecamera per cui lo si vede in faccia.
var _front: float = 0.0
## Chi guarda: -1 nessuno, poi i mostri e il domatore.
var _looking: int = -1
## Chi sta davanti a lui per prendersi un colpo.
var _victim: DuelFigure
var _blow: int = -1
var _automatic: bool = false
var _slow: bool = false
var _help: Label
var _checks: int = 0
var _wrong: int = 0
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
	_boss = BODY.instantiate() as SeekerModel
	add_child(_boss)
	_boss.position = _stage.config.boss_at
	# Il davanti del corpo guarda la squadra.
	var way: Vector3 = -_stage.config.line()
	_boss.rotation.y = atan2(way.x, way.z)
	_front = rad_to_deg(_boss.rotation.y)
	_boss.paint(&"moon_direction", _stage.config.moon_direction)
	_boss.shade(&"shadow_reach", _stage.config.shadow_reach)
	_boss.shade(&"shadow_color", _stage.config.shadow_color)
	_boss.landed.connect(_on_landed)
	_boss.started.connect(_on_started)
	_boss.turned_out.connect(func(_outside: bool) -> void: _reframe() if not _automatic else null)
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
	for option: String in OS.get_cmdline_user_args():
		if option == "--check":
			_check_all.call_deferred()
		elif option.begins_with("--shots="):
			_take_shots.call_deferred(option.get_slice("=", 1))
		elif option.begins_with("--strip="):
			_take_strips.call_deferred(option.get_slice("=", 1))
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
		_tell()
	_carry()
	_look()


func _held(key: Key) -> float:
	return float(Input.is_physical_key_pressed(key))


func _look() -> void:
	var shot: DuelShot = DuelShot.new()
	shot.look_at = _stage.config.boss_at + _aside + Vector3.UP * _view.w
	shot.distance = _view.x
	shot.tilt = _view.y
	shot.turn = _view.z + _front
	shot.fov = FOV
	_stage._camera.go(shot, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or _automatic:
		return
	var number: int = key.physical_keycode - KEY_1
	if number >= 0 and number < BLOWS.size():
		_attack(number, key.shift_pressed)
		return
	match key.physical_keycode:
		KEY_6:
			_boss.hit()
		KEY_7:
			if _boss.is_down():
				_boss.rise()
			else:
				_boss.fall()
		KEY_8:
			_boss.walk(0.0 if _boss.current_movement().ends_with("walk") else _boss.walk_speed())
		KEY_9:
			if _boss.form == SeekerModel.Form.FOUND:
				_boss.reset()
			_boss.split()
			_reframe()
		KEY_0:
			_boss.die()
			_reframe()
		KEY_V:
			if _boss.is_inside():
				_boss.emerge()
			else:
				_boss.seek()
		KEY_G:
			_looking = wrapi(_looking + 1, -1, _stage.fighter_count() + 1)
			_watch(_looking)
		KEY_R:
			_boss.reset()
			_reframe()
		KEY_C:
			_boss.set_form(SeekerModel.Form.SEARCHING if _boss.form == SeekerModel.Form.FOUND else SeekerModel.Form.FOUND)
			_reframe()
		KEY_F:
			_close = not _close
			_reframe()
		KEY_T:
			_slow = not _slow
			_boss.on_sim_speed_changed(SLOW if _slow else 1.0)
		KEY_H:
			_help.visible = not _help.visible


# Cambia distanza e altezza, ma resta dalla parte da cui si guardava.
func _reframe() -> void:
	var goal: Vector4 = (CLOSE if _close else WIDE)[_boss.form]
	_view = Vector4(goal.x, goal.y, _view.z, goal.w)
	_aside = _over(CLOSE_ON[_boss.form]) if _close else Vector3.ZERO


# Quanto sta di lato un osso.
func _over(bone: String) -> Vector3:
	return Vector3.ZERO if bone == "" else (_boss.bone_place(bone) - _boss.global_position) * Vector3(1.0, 0.0, 1.0)


func _tell() -> void:
	_help.text = "IL CERCATORE, %s   %s   %d fps   %d triangoli\n1 Tastoni   2 Acqua nera   3 Rovista   4 Dentro   5 Sei tu?   (con Maiusc: l'agguato)\n6 colpito   7 cade / si rialza   8 cammina   9 metà vita   0 la fine   V torna a cercare / riesce   G chi guarda%s   R da capo\nC prima / dopo metà vita    F da vicino    Q / E gli giri attorno    W / S più vicino o lontano    Z / X più in alto o in basso    T tempo lento    H scritte" % [NAMES[_boss.form], _boss.current_movement(), Engine.get_frames_per_second(), _triangles(), "" if _looking < 0 else ": " + str(_looking + 1)]


# --- Chi prende i colpi -------------------------------------------------------------------------
# Comincia un colpo: chi lo prende va a mettersi lì davanti.
func _attack(which: int, waits: bool = false) -> void:
	_free_victim()
	_blow = which
	_victim = _stage.figure_of(WHO[which])
	_victim.rush = _boss.to_global(TARGETS[which]) - _victim.home
	_boss.watch(_victim.home + _victim.rush + Vector3.UP * 1.2, _stage.figure_of(2).home)
	if waits:
		_boss.poise(BLOWS[which])
	else:
		_boss.strike(BLOWS[which])


func _free_victim() -> void:
	if _victim == null:
		return
	_victim.rush = Vector3.ZERO
	_victim.held_share = 0.0
	_victim.squeezed = Vector2.ONE
	_victim.shown = 1.0
	_victim = null
	_blow = -1


func _on_started(movement: StringName) -> void:
	if _victim != null and not movement.contains(BLOWS[_blow]):
		_free_victim()
		_watch(_looking)


func _on_landed(_movement: StringName, _which: int) -> void:
	if _victim != null and not _takes():
		_victim.recoil((_victim.home + _victim.rush - _boss.global_position).normalized() * 0.5)


func _watch(who: int) -> void:
	if who < 0:
		_boss.watch(Vector3.INF)
		return
	var figure: DuelFigure = _stage.figure_of(who if who < _stage.fighter_count() else -1)
	_boss.watch(figure.middle(), _stage.figure_of((who + 1) % _stage.fighter_count()).middle())


# In Dentro, e in Sei tu? dopo metà vita, chi ha preso va dove dice lui: nella pancia sparisce nel buio, nel collo
# non si vede, e dalla bocca passa strizzato.
func _carry() -> void:
	if _victim == null or not _takes():
		return
	var at: Transform3D = _boss.prey()
	var size: float = clampf(at.basis.get_scale().x / _boss.global_basis.get_scale().x, 0.0, 1.0)
	var high: float = (at.origin.y - _boss.global_position.y) / _boss.config.size
	var gone: float = _boss.swallowed(at.origin)
	_victim.held_share = clampf(high / 0.25, 0.0, 1.0)
	_victim.held = Transform3D(Basis(Vector3.BACK, sin(high * 2.0) * 0.5), at.origin + Vector3.UP * 0.9 * (1.0 - clampf(high / 0.5, 0.0, 1.0)))
	_victim.squeezed = Vector2.ONE.lerp(Vector2(0.72, 0.72), clampf(high, 0.0, 1.0)) * (1.0 - 0.35 * gone) * Vector2(lerpf(0.4, 1.0, size), lerpf(0.7, 1.0, size))
	# il domatore inghiottito si deve intravedere, fra gli occhi che lo guardano
	_victim.shown = (1.0 - gone * (0.25 if BLOWS[_blow] == &"clasp" else 1.0)) * smoothstep(0.1, 0.5, size)


# Se il colpo di adesso prende qualcuno.
func _takes() -> bool:
	return BLOWS[_blow] == &"swallow" or BLOWS[_blow] == &"clasp" and not _boss.is_inside()


func _triangles() -> int:
	return _boss.body_mesh().surface_get_array_index_len(0) / 3


# --- Foto e giro --------------------------------------------------------------------------------
func _take_shots(folder: String) -> void:
	_automatic = true
	_boss.set_process(false)
	_help.visible = false
	DirAccess.make_dir_recursive_absolute(folder)
	var only: PackedStringArray = _option("--only=").split(",", false)
	await get_tree().create_timer(0.5).timeout  # poi si disegna solo quando serve una foto: vuole --fixed-fps
	RenderingServer.render_loop_enabled = false
	for shot: Array in SHOTS:
		if not only.is_empty() and not Array(only).any(func(part: String) -> bool: return (shot[0] as String).begins_with(part)):
			continue
		_boss.set_form(shot[1] as SeekerModel.Form)
		_boss.play(_boss.current_movement(), shot[3])
		_view = shot[2]
		_aside = _over(shot[4] if shot.size() > 4 else "")
		await get_tree().process_frame
		_look()
		await get_tree().process_frame
		await _draw_once()
		get_viewport().get_texture().get_image().save_png(folder.path_join(shot[0] + ".png"))
	get_tree().quit()


# Un movimento a fotogrammi: una fila da davanti e una di fianco.
func _take_strips(folder: String) -> void:
	_automatic = true
	_boss.set_process(false)
	_help.visible = false
	DirAccess.make_dir_recursive_absolute(folder)
	var view: PackedFloat64Array = _option("--view=").split_floats(",", false)
	var span: PackedFloat64Array = _option("--span=").split_floats(",", false)
	var count: int = int(_option("--count=")) if _option("--count=") != "" else STRIP
	await get_tree().create_timer(0.5).timeout
	RenderingServer.render_loop_enabled = false
	for movement: String in _option("--only=").split(",", false):
		var after: bool = movement.contains("out") or movement in ["die", "back"]
		_boss.set_form(SeekerModel.Form.FOUND if after else SeekerModel.Form.SEARCHING)
		_free_victim()
		for k: int in BLOWS.size():
			if movement.ends_with(BLOWS[k]):
				_attack(k)
		var base: Vector4 = Vector4(view[0], view[1], view[2], view[3]) if view.size() == 4 else WIDE[int(after)]
		var rows: int = 1 if view.size() == 4 else 2
		var sheet: Image = Image.create_empty(ceili(count / (2.0 / rows)) * 480, 540, false, Image.FORMAT_RGB8)
		var from: float = span[0] if span.size() == 2 else 0.0
		var to: float = span[1] if span.size() == 2 else _boss.length_of(movement)
		for k: int in count:
			_boss.play(movement, lerpf(from, to, k / maxf(count - 1.0, 1.0)))
			if movement.ends_with("spew"):
				_boss._water.clear()
				_boss.play(movement, 0.0)
				for step: int in roundi(lerpf(from, to, k / maxf(count - 1.0, 1.0)) * 60.0):
					_boss.advance(1.0 / 60.0)
			_carry()
			for row: int in rows:
				_view = base + Vector4(1.0 if view.is_empty() else 0.0, 0.0, 74.0 * row, 0.0)
				_look()
				await get_tree().process_frame
				_look()
				await _draw_once()
				var shot: Image = get_viewport().get_texture().get_image()
				shot.resize(480, 270, Image.INTERPOLATE_LANCZOS)
				shot.convert(Image.FORMAT_RGB8)
				var cell: Vector2i = Vector2i(k, row) if rows == 2 else Vector2i(k % ceili(count / 2.0), k / ceili(count / 2.0))
				sheet.blit_rect(shot, Rect2i(0, 0, 480, 270), Vector2i(cell.x * 480, cell.y * 270))
		sheet.save_jpg(folder.path_join(movement + ".jpg"), 0.9)
	get_tree().quit()


func _draw_once() -> void:
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false


func _option(start: String) -> String:
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with(start):
			return option.trim_prefix(start)
	return ""


# Il giro da filmare, a pezzi: ogni momento con la sua scritta.
func _tour(part: String) -> void:
	_automatic = true
	_help.add_theme_font_size_override(&"font_size", 36)
	_help.add_theme_constant_override(&"line_spacing", -2)
	var acts: Array[Callable] = [_tour_waits, _tour_gropes, _tour_digs, _tour_clasps, _tour_split, _tour_found, _tour_found_blows, _tour_falls, _tour_ends]
	for k: int in acts.size():
		if part == "" or int(part.get_slice("/", 0)) == k + 1:
			await acts[k].call()
	get_tree().quit()


func _tour_waits() -> void:
	_begin(SeekerModel.Form.SEARCHING, Vector4(24.0, 2.0, -46.0, 4.6))
	_say("ASPETTA", "Cerca qualcosa nella sua pancia. Ogni tanto si ferma e ascolta.")
	await _fly(Vector4(20.0, 1.0, -14.0, 4.6), 3.2)
	await _fly(Vector4(9.0, 0.0, -16.0, 5.3), 3.0, "gut")
	await _fly(Vector4(7.6, 0.0, 6.0, 5.4), 3.4, "gut")
	_say("GUARDA", "Gli occhi dentro si voltano verso di te. Il corpo no.")
	_watch(0)
	await _fly(Vector4(6.4, 0.0, 2.0, 5.3), 1.6, "gut")
	_watch(2)
	await _fly(Vector4(6.4, 0.0, -2.0, 5.3), 1.6, "gut")
	_watch(-1)
	_say("CAMMINA", "")
	_boss.walk(_boss.walk_speed())
	await _fly(Vector4(20.0, 3.0, -50.0, 4.4), 1.6)
	await _fly(Vector4(20.0, 3.0, -40.0, 4.4), 3.8)


func _tour_gropes() -> void:
	_begin(SeekerModel.Form.SEARCHING, SIDE)
	await _blow_shown(0, "Non ti vede: tasta per terra, ti trova, schiaccia.", SIDE)
	await _blow_shown(1, "Si apre la pancia con le mani, e quello che ha dentro esce.", Vector4(21.0, 6.0, -34.0, 3.8))


func _tour_digs() -> void:
	_begin(SeekerModel.Form.SEARCHING, SIDE)
	await _blow_shown(2, "Il braccio passa su tutta la squadra, rasoterra.", Vector4(25.0, 9.0, -14.0, 3.6))
	await _blow_shown(3, "Ti afferra e ti mette nella pancia. Poi ti sputa: non sei lei.", SIDE)


func _tour_clasps() -> void:
	_begin(SeekerModel.Form.SEARCHING, SIDE)
	await _blow_shown(4, "L'attacco speciale: le costole si aprono e si chiudono su di te.", Vector4(24.0, 7.0, -62.0, 3.8))
	_say("COLPITO", "Le mani corrono a chiudere la pancia.")
	_boss.hit()
	await _until_still(Vector4(20.0, 3.0, -20.0, 4.4))


func _tour_split() -> void:
	_begin(SeekerModel.Form.SEARCHING, Vector4(20.0, 1.0, -14.0, 4.6))
	_say("METÀ VITA", "L'ha trovato.")
	await _fly(Vector4(17.0, 0.0, -16.0, 4.8), 1.0)
	_boss.split()
	await _fly(Vector4(13.0, -2.0, -22.0, 5.4), 2.6)
	await _fly(Vector4(20.0, -2.0, -30.0, 7.0), 1.7)
	await _fly(Vector4(20.0, 0.0, -16.0, 7.4), 1.0)
	await _fly(Vector4(9.0, 0.0, -12.0, 9.2), 1.4, "jaw")
	await _fly(Vector4(6.6, 0.0, -6.0, 9.2), 1.8, "jaw")


func _tour_found() -> void:
	_begin(SeekerModel.Form.FOUND, Vector4(8.0, 0.0, -20.0, 9.2))
	_aside = _over("jaw")
	_say("DOPO METÀ VITA", "Adesso ci vede. Tra i denti tiene il collare di lei.")
	_watch(0)
	await _fly(Vector4(7.0, 0.0, -2.0, 9.2), 3.0, "jaw")
	_watch(2)
	await _fly(Vector4(24.0, 1.0, -14.0, 6.2), 3.0)
	_watch(-1)
	_say("CAMMINA", "")
	_boss.walk(_boss.walk_speed())
	await _fly(Vector4(23.0, 3.0, -48.0, 5.6), 3.8)
	_say("TESTATA", "Il collo si ritrae. Resta fermo un istante. Poi cala.")
	_attack(0)
	await _fly(Vector4(25.0, 4.0, -44.0, 6.6), 0.9)
	await _until_still(Vector4(22.0, 5.0, -40.0, 4.2))
	_say("ACQUA NERA", "Sale dalla pancia, un collare dopo l'altro.")
	_attack(1)
	await _fly(Vector4(23.0, 2.0, -50.0, 9.0), 1.2)
	await _until_still(Vector4(29.0, 4.0, -44.0, 6.6))


func _tour_found_blows() -> void:
	_begin(SeekerModel.Form.FOUND, Vector4(25.0, 4.0, -12.0, 5.0))
	_say("ROVISTA", "Prende tutti: gira il collo intero, e la testa vi passa in faccia.")
	_attack(2)
	await _fly(Vector4(18.0, 1.0, -2.0, 3.6), 1.1)
	await _until_still(Vector4(17.6, 1.0, 3.0, 3.5))
	_begin(SeekerModel.Form.FOUND, SIDE_FOUND)
	_say("DENTRO", "Ti guarda da vicino. Ti mette nella pancia.")
	_attack(3)
	await _fly(Vector4(24.0, 4.0, -46.0, 4.6), 2.2)
	await _fly(Vector4(17.0, 1.0, -44.0, 6.0), 1.2)
	_say("DENTRO", "Non sei lei. E risali su per il collo.")
	await _fly(Vector4(20.0, -2.0, -52.0, 11.0), 1.0)
	await _until_still(Vector4(29.0, 4.0, -48.0, 7.0))
	_begin(SeekerModel.Form.FOUND, Vector4(26.0, 6.0, -58.0, 4.8))
	_say("SEI TU?", "L'attacco speciale: ti inghiotte intero.")
	_attack(4)
	await _fly(Vector4(20.0, 3.0, -56.0, 4.6), 1.9)
	await _fly(Vector4(21.0, -2.0, -54.0, 11.0), 0.9)
	_say("SEI TU?", "Giù per il collo, fino alla pancia. Dentro, ti guardano tutti.")
	await _fly(Vector4(11.0, 0.0, -14.0, 5.6), 0.9)
	await _fly(Vector4(10.0, 0.0, -8.0, 5.4), 0.6)
	await _until_still(Vector4(24.0, 4.0, -26.0, 5.0))


func _tour_falls() -> void:
	_begin(SeekerModel.Form.SEARCHING, Vector4(20.0, 4.0, -40.0, 3.8))
	_say("A TERRA", "")
	_boss.fall()
	await _fly(Vector4(18.0, 4.0, -24.0, 3.4), 2.8)
	_boss.rise()
	await _until_still(Vector4(20.0, 3.0, -20.0, 4.2))
	_begin(SeekerModel.Form.FOUND, Vector4(23.0, 5.0, -36.0, 4.6))
	_say("A TERRA, dopo metà vita", "Il collare gli cade. Una mano lo cerca.")
	_boss.fall()
	await _fly(Vector4(19.0, 10.0, -18.0, 2.6), 2.0)
	await _fly(Vector4(13.0, 15.0, -6.0, 1.2), 4.0, "hers")
	_say("SI RIALZA", "Solo dopo averlo ritrovato.")
	_boss.rise()
	await _until_still(Vector4(23.0, 2.0, -14.0, 5.6))
	_say("TORNA A CERCARE", "Ogni tanto rimette la testa nella pancia, e per un giro non ci vede.")
	_boss.seek()
	await _until_still(Vector4(21.0, 2.0, -24.0, 5.2))
	await _fly(Vector4(20.0, 2.0, -20.0, 5.0), 1.0)
	_boss.emerge()
	await _until_still(Vector4(23.0, 2.0, -14.0, 5.8))


func _tour_ends() -> void:
	_begin(SeekerModel.Form.FOUND, Vector4(24.0, 2.0, -22.0, 5.6))
	_say("LA FINE", "")
	await _fly(Vector4(23.0, 2.0, -20.0, 5.4), 0.6)
	_boss.die()
	await _fly(Vector4(15.0, 1.0, -16.0, 6.4), 3.2)
	await _fly(Vector4(11.5, 0.0, -14.0, 8.2), 1.6, "head")
	await _fly(Vector4(12.0, 0.0, -18.0, 8.0), 1.0, "head")
	await _fly(Vector4(15.5, 0.0, -12.0, 6.6), 2.0)
	await _fly(Vector4(22.0, 3.0, -16.0, 5.4), 5.6)


# Dice un colpo, lo fa e aspetta che sia tornato fermo.
func _blow_shown(which: int, what: String, view: Vector4) -> void:
	_say(BLOW_NAMES[which].to_upper(), what)
	_attack(which)
	await _until_still(view)


# Porta la telecamera lì e aspetta che il movimento sia finito.
func _until_still(view: Vector4) -> void:
	await _fly(view, 0.9)
	while not SeekerModel.loops(_boss.current_movement()):
		await get_tree().process_frame
	await _fly(view, 0.5)


func _say(title: String, what: String) -> void:
	_help.text = title + "\n" + what


func _begin(form: SeekerModel.Form, view: Vector4) -> void:
	_boss.set_form(form)
	_aside = Vector3.ZERO
	_view = view
	_look()


func _fly(goal: Vector4, seconds: float, over: String = "") -> void:
	var from: Vector4 = _view
	var side: Vector3 = _aside
	var gone: float = 0.0
	while gone < seconds:
		await get_tree().process_frame
		gone += get_process_delta_time()
		var share: float = smoothstep(0.0, 1.0, gone / seconds)
		_view = from.lerp(goal, share)
		_aside = side.lerp(_over(over), share)


# --- Controlli ----------------------------------------------------------------------------------
func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_wrong += 1
	print("[%s] %s" % ["ok" if ok else "NO", what])


func _check_all() -> void:
	_automatic = true
	_boss.set_process(false)
	_expect(_triangles() <= MOST, "%d triangoli (al massimo %d)" % [_triangles(), MOST])
	for form: SeekerModel.Form in [SeekerModel.Form.SEARCHING, SeekerModel.Form.FOUND]:
		_boss.set_form(form)
		_check_idle(NAMES[form])
	_check_dark()
	_check_movements()
	_check_halves()
	_check_falls()
	_check_watch()
	_check_end()
	_check_slim()
	if DisplayServer.get_name() != "headless":
		await _check_eyes()
	OS.remove_logger(_errors)
	_expect(_errors.count + _errors.engine == 0, "nessun errore in tutta la prova, di script o del motore %s %s" % [_errors.first, _errors.first_engine])
	print("Il Cercatore: %d sbagliati su %d" % [_wrong, _checks])
	if "--quit-at-end" in OS.get_cmdline_user_args():
		get_tree().quit(1 if _wrong > 0 else 0)


# Fermo respira: i piedi restano dove sono, il collo si muove, e il giro si chiude senza scatti.
func _check_idle(who: String) -> void:
	var steady: PackedStringArray = ["footL", "footR", "toeTipsL", "toeTipsR"]
	if _boss.form == SeekerModel.Form.FOUND:
		steady.append("handL")
	var began: Dictionary[String, Vector3] = {}
	for bone: String in steady:
		began[bone] = _boss.bone_place(bone)
	var start: Vector3 = _boss.bone_place("neck9")
	var last: Vector3 = start
	var slides: float = 0.0
	var moves: float = 0.0
	var jump: float = 0.0
	for k: int in roundi(_boss.length_of(_boss.current_movement()) * 60.0) + 5:
		_boss.advance(1.0 / 60.0)
		for bone: String in steady:
			slides = maxf(slides, _boss.bone_place(bone).distance_to(began[bone]))
		var now: Vector3 = _boss.bone_place("neck9")
		moves = maxf(moves, now.distance_to(start))
		jump = maxf(jump, now.distance_to(last))
		last = now
	_expect(slides < 0.02, "%s: chi poggia a terra non scivola (%.3f)" % [who, slides])
	_expect(moves > 0.05, "%s: il collo si muove (%.2f)" % [who, moves])
	_expect(jump < 0.1, "%s: nessuno scatto, nemmeno quando ricomincia (%.3f a fotogramma)" % [who, jump])
	_boss.on_sim_speed_changed(0.0)
	_boss._process(0.5)
	_expect(_boss.bone_place("neck9").is_equal_approx(last), "%s: col tempo fermo sta fermo" % who)
	_boss.on_sim_speed_changed(1.0)


# La testa c'è sempre, ma prima di metà vita sta tutta oltre il punto in cui non si vede più niente.
func _check_dark() -> void:
	var to_gut: Transform3D
	for form: SeekerModel.Form in [SeekerModel.Form.SEARCHING, SeekerModel.Form.FOUND]:
		_boss.set_form(form)
		to_gut = Transform3D(_boss._paint.get_shader_parameter(&"gut") as Projection)
		var deepest: float = -INF
		var nearest: float = INF
		for bone: String in ["head", "jaw", "eyeL", "eyeR", "hers"]:
			var depth: float = (to_gut * (_boss.bones().get_bone_global_pose(_boss.bones().find_bone(bone)).origin)).z
			deepest = maxf(deepest, depth)
			nearest = minf(nearest, depth)
		if form == SeekerModel.Form.SEARCHING:
			_expect(deepest < _boss.config.gut_dark.y, "prima di metà vita la testa è tutta nel buio (%.2f)" % deepest)
		else:
			_expect(nearest > _boss.config.gut_dark.x, "dopo, la testa è tutta fuori (%.2f)" % nearest)


# Ogni colpo, prima e dopo: arriva quando deve e dove deve, non fa scatti, torna fermo.
func _check_movements() -> void:
	for form: SeekerModel.Form in [SeekerModel.Form.SEARCHING, SeekerModel.Form.FOUND]:
		for k: int in BLOWS.size():
			_boss.set_form(form)
			var who: String = "%s, %s" % [BLOW_NAMES[k], NAMES[form]]
			var seen: Array[float] = []
			var clock: Array[float] = [0.0]
			var near: Array[float] = [INF]
			var target: Vector3 = _boss.to_global(TARGETS[k])
			var note: Callable = func(_movement: StringName, _which: int) -> void:
				seen.append(clock[0])
				for bone: String in ["handL", "middleL", "gut", "prey", "head"]:
					near[0] = minf(near[0], (_boss.bone_place(bone) * Vector3(1.0, 0.0, 1.0)).distance_to(target * Vector3(1.0, 0.0, 1.0)) / _boss.config.size)
			_boss.landed.connect(note)
			_attack(k)
			var movement: StringName = _boss.current_movement()
			var jump: float = 0.0
			var when: String = ""
			var lit: float = 0.0
			var water: int = 0
			var inside: float = 0.0
			var fat: float = 0.0
			var least: float = 1.0
			var last: Array[Vector3] = _places()
			while _boss.current_movement() == movement:
				clock[0] += 1.0 / 60.0
				_boss.advance(1.0 / 60.0)
				_carry()
				var now: Array[Vector3] = _places()
				for b: int in now.size():
					if now[b].distance_to(last[b]) / _boss.config.size > jump:
						jump = now[b].distance_to(last[b]) / _boss.config.size
						when = "%s, secondo %.2f di %s" % [PLACES[b], clock[0], _boss.current_movement()]
				last = now
				lit = maxf(lit, (_boss._paint.get_shader_parameter(&"menace_a") as Vector4).w)
				water = maxi(water, _boss._water.flying())
				inside = maxf(inside, _boss.swallowed(_boss.prey().origin))
				least = minf(least, _boss.prey().basis.get_scale().x / _boss.config.size)
				for b: int in range(4, 14):
					fat = maxf(fat, _boss.bones().get_bone_pose_scale(_boss.bones().find_bone("fat%d" % b)).x)
			_boss.landed.disconnect(note)
			var due: PackedFloat32Array = _boss.config.strike_at[movement]
			var on_time: bool = seen.size() == due.size()
			for n: int in mini(seen.size(), due.size()):
				on_time = on_time and absf(seen[n] - due[n]) < 0.03
			_expect(on_time, "%s: il colpo arriva quando deve (%s, doveva %s)" % [who, seen, due])
			# L'acqua ci arriva volando, e la spazzata passa oltre.
			_expect(BLOWS[k] in [&"spew", &"rummage"] or near[0] < 0.75 or BLOWS[k] == &"swallow" and inside > 0.9, "%s: arriva su chi deve (%.2f)" % [who, near[0]])
			_expect(jump < 0.9, "%s: niente scatti, nemmeno tornando fermo (%.2f a fotogramma: %s)" % [who, jump, when])
			_expect(lit > 0.3, "%s: prima del colpo la minaccia si accende" % who)
			_expect(_boss.current_movement() == _boss.idle(), "%s: finito, torna fermo" % who)
			if BLOWS[k] == &"spew":
				_expect(water > 40, "%s: esce l'acqua (%d gocce)" % [who, water])
			if form == SeekerModel.Form.FOUND and BLOWS[k] in [&"swallow", &"clasp", &"spew"]:
				_expect(fat > 2.0, "%s: passando gonfia il collo (x%.2f)" % [who, fat])
			if form == SeekerModel.Form.FOUND and BLOWS[k] in [&"swallow", &"clasp"]:
				_expect(least < 0.05, "%s: nel collo non si vede (%.2f)" % [who, least])
			if form == SeekerModel.Form.FOUND and BLOWS[k] == &"clasp":
				_expect(inside > 0.6, "%s: arriva nella pancia (%.2f)" % [who, inside])
			if BLOWS[k] == &"swallow":
				_expect(inside > 0.9, "%s: chi ha preso sparisce nella pancia (%.2f)" % [who, inside])
			_boss.poise(BLOWS[k])
			_expect(SeekerModel.loops(_boss.current_movement()) and _boss.movements().has(_boss.current_movement()), "%s: ha il suo agguato" % who)
			_boss.advance(6.0)
			_expect(_boss.current_movement().begins_with("ready_"), "%s: nell'agguato ci resta" % who)
			_free_victim()
		_boss.set_form(form)
		_boss.walk(_boss.walk_speed())
		_check_steps(NAMES[form])
		_boss.walk(0.0)
		_expect(_boss.current_movement() == _boss.idle(), "%s: si ferma" % NAMES[form])


func _places() -> Array[Vector3]:
	var all: Array[Vector3] = []
	for bone: String in PLACES:
		all.append(_boss.bone_place(bone))
	return all


# Camminando, il piede a terra resta fermo sul terreno mentre il corpo va avanti.
func _check_steps(who: String) -> void:
	_boss.advance(0.5)
	var slides: float = 0.0
	var steps: int = 0
	for foot: String in ["footL", "footR"]:
		var low: float = INF
		for k: int in 108:
			_boss.advance(1.0 / 60.0)
			low = minf(low, _boss.bone_place(foot).y)
		var was: Vector3 = Vector3.INF
		for k: int in 216:
			_boss.advance(1.0 / 60.0)
			var at: Vector3 = _boss.bone_place(foot) + _boss.global_basis.z.normalized() * _boss.walk_speed() * k / 60.0
			if _boss.bone_place(foot).y > low + 0.02:
				steps += int(was != Vector3.INF)
				was = Vector3.INF
				continue
			if was != Vector3.INF:
				slides = maxf(slides, was.distance_to(at))
			was = at
	_expect(slides < 0.05, "%s: camminando i piedi non pattinano (%.3f a fotogramma)" % [who, slides])
	_expect(steps >= 3, "%s: cammina davvero (%d passi)" % [who, steps])


# Metà vita, e il giro in cui rimette la testa nella pancia.
func _check_halves() -> void:
	var told: Array[bool] = []
	var note: Callable = func(outside: bool) -> void: told.append(outside)
	_boss.turned_out.connect(note)
	_boss.reset()
	_boss.split()
	_expect(_boss.is_inside() and told.is_empty(), "metà vita comincia con la testa ancora dentro")
	_boss.advance(_boss.length_of(&"split") + 0.1)
	_expect(not _boss.is_inside() and told == [true] and _boss.current_movement() == SeekerModel.OUT, "metà vita: la testa esce, e lo dice")
	_boss.split()
	_expect(_boss.current_movement() == SeekerModel.OUT, "metà vita viene una volta sola")
	_boss.seek()
	_boss.advance(_boss.length_of(&"back") + 0.1)
	_expect(_boss.is_inside() and told == [true, false] and _boss.current_movement() == SeekerModel.CALM, "torna a cercare: la testa è di nuovo dentro")
	_boss.strike(&"grope")
	_expect(_boss.current_movement() == &"grope", "con la testa dentro colpisce alla cieca")
	_boss.advance(_boss.length_of(&"grope") + 0.1)
	_boss.emerge()
	_boss.advance(_boss.length_of(&"emerge") + 0.1)
	_expect(not _boss.is_inside() and told == [true, false, true], "e poi riesce")
	_boss.turned_out.disconnect(note)


# Interrompere un colpo col collo gonfio non lo lascia gonfio, e chi era dentro torna della sua misura.
func _check_slim() -> void:
	_boss.set_form(SeekerModel.Form.FOUND)
	_boss.strike(&"swallow")
	_boss.advance(4.3)
	_boss.hit()
	for k: int in 30:
		_boss.advance(1.0 / 60.0)
	var fat: float = 0.0
	for b: int in range(1, 15):
		fat = maxf(fat, _boss.bones().get_bone_pose_scale(_boss.bones().find_bone("fat%d" % b)).x)
	_expect(fat < 1.01 and _boss.prey().basis.get_scale().x / _boss.config.size > 0.99, "colpito a metà boccone, il collo torna della sua misura (x%.2f)" % fat)
	_boss.set_form(SeekerModel.Form.FOUND)


func _check_falls() -> void:
	var down: Array[int] = [0]
	var note: Callable = func() -> void: down[0] += 1
	_boss.touched_down.connect(note)
	for form: SeekerModel.Form in [SeekerModel.Form.SEARCHING, SeekerModel.Form.FOUND]:
		_boss.set_form(form)
		_boss.hit()
		_expect(_boss.current_movement().ends_with("hit"), "%s: colpito, reagisce" % NAMES[form])
		_boss.advance(0.1)
		_boss.hit()
		_expect(_boss.moment() > 0.05, "%s: due colpi vicini fanno un sobbalzo solo" % NAMES[form])
		down[0] = 0
		_boss.fall()
		_boss.advance(0.3)
		_boss.hit()
		_boss.advance(8.0)
		_expect(down[0] == 1 and _boss.is_down() and _boss.current_movement().ends_with("downed"), "%s: cade, tocca terra una volta e ci resta" % NAMES[form])
		_expect(_boss.bone_place("shinL").y < 1.2 * _boss.config.size * 0.5, "%s: a terra è in ginocchio (%.2f)" % [NAMES[form], _boss.bone_place("shinL").y / _boss.config.size])
		_boss.rise()
		_boss.advance(_boss.length_of(_boss.current_movement()) + 0.1)
		_expect(_boss.current_movement() == _boss.idle(), "%s: si rialza" % NAMES[form])
	_boss.touched_down.disconnect(note)


# Chi guarda: prima si voltano solo gli occhi dentro, dopo anche la testa.
func _check_watch() -> void:
	for form: SeekerModel.Form in [SeekerModel.Form.SEARCHING, SeekerModel.Form.FOUND]:
		var turned: Array[float] = []
		var eyes: Array[float] = []
		for side: float in [-1.0, 1.0]:
			_boss.set_form(form)
			_boss.watch(_boss.to_global(Vector3(side * 3.0, 2.0, 4.0)))
			_boss.advance(1.0)
			var head: Transform3D = _boss.bones().get_bone_global_pose(_boss.bones().find_bone("head"))
			turned.append((head.basis * SeekerModel.FACE).x)
			eyes.append((_boss.bones().get_bone_global_pose(_boss.bones().find_bone("beast3")).basis * Vector3.BACK).x)
		_boss.watch(Vector3.INF)
		_expect(eyes[1] - eyes[0] > 0.3, "%s: gli occhi nella pancia seguono chi guarda (%.2f)" % [NAMES[form], eyes[1] - eyes[0]])
		if form == SeekerModel.Form.FOUND:
			_expect(turned[1] - turned[0] > 0.3, "dopo metà vita si volta anche la testa (%.2f)" % (turned[1] - turned[0]))
		else:
			_expect(absf(turned[1] - turned[0]) < 0.01, "prima di metà vita la testa non si volta")


# La fine: gli occhi si spengono uno a uno, i suoi per ultimi, e resta lì.
func _check_end() -> void:
	_boss.set_form(SeekerModel.Form.FOUND)
	_boss.die()
	var last: float = 0.0
	var steps: int = 0
	var worst: float = 0.0
	for k: int in roundi(_boss.length_of(&"die") * 60.0) + 120:
		_boss.advance(1.0 / 60.0)
		var out: float = _boss._paint.get_shader_parameter(&"eyes_out")
		steps += int(out > last)
		worst = maxf(worst, out - last)
		last = out
	_expect(last == _boss.config.eyes, "nella fine si spengono tutti gli occhi (%d)" % last)
	_expect(steps >= _boss.config.eyes / 2 and worst <= 2.0, "si spengono uno alla volta (%d volte)" % steps)
	_expect(_boss.current_movement() == SeekerModel.DIE, "e resta lì")
	_boss.reset()
	_expect((_boss._paint.get_shader_parameter(&"eyes_out") as float) == 0.0, "da capo, gli occhi sono di nuovo accesi")


# Nel motore: gli occhi nella pancia si vedono davvero, prima e dopo, e dopo si accendono anche i suoi.
func _check_eyes() -> void:
	await get_tree().create_timer(0.5).timeout
	RenderingServer.render_loop_enabled = false
	for shot: Array in SHOTS:
		if shot[0] not in ["prima_davanti", "dopo_davanti", "dopo_testa"]:
			continue
		_boss.set_form(shot[1] as SeekerModel.Form)
		_view = shot[2]
		_aside = _over(shot[4] if shot.size() > 4 else "")
		_look()
		await get_tree().process_frame
		_look()
		await get_tree().process_frame
		await _draw_once()
		var image: Image = get_viewport().get_texture().get_image()
		var red: int = 0
		for y: int in range(0, image.get_height(), 2):
			for x: int in range(0, image.get_width(), 2):
				var c: Color = image.get_pixel(x, y)
				red += int(c.r > 0.75 and c.g < 0.35 and c.b < 0.4)
		_expect(red > 60, "%s: gli occhi rossi si vedono (%d punti)" % [shot[0], red])
	RenderingServer.render_loop_enabled = true
