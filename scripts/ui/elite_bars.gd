class_name EliteBars
extends Node3D
## Le barre sopra gli élite: la vita e, sotto, lo Squilibrio a tacche (un rombo
## per colpo che serve). Stanno nel mondo, sopra la testa dell'élite, su un
## quad rivolto alla camera che segue la sua inclinazione (tilt_changed), come
## gli sprite. Si disegnano nella veste Elettrico (ElectricUi, 2026-12-19):
## riquadro inclinato viola con la luce attorno, barra inclinata, rombi bianchi. Tutto arriva dall'orda col segnale
## elites_changed; nessuna domanda all'orda.
## Un élite sconfitto, sdraiato a terra in attesa di sparire (o del patto),
## al posto della barra ha un segno: la barra vuota e grigia, con sotto
## "SCONFITTO" e i secondi che restano (segnale defeated_elites_changed).
## Le barre sono poche e create all'avvio, poi riusate.
## Sopra il segno dell'élite a cui il domatore può proporre il patto c'è un
## cartellino in più, "E · Patto" (il tasto è quello dell'azione "pact" nella
## mappa dei tasti), dal segnale prompt_changed del sistema Patto.

## Quante barre al massimo insieme (gli élite arrivano uno ogni due minuti).
const MAX_BARS: int = 4
## Grandezza del disegno di una barra, in pixel, e nel mondo, in unità.
const CANVAS_SIZE: Vector2i = Vector2i(320, 96)
const WORLD_WIDTH: float = 2.4
## Quanto sopra la testa dell'élite, in unità.
const GAP_ABOVE: float = 0.35
## Colori della vita: piena e quasi finita.
const HP_FULL: Color = Color(0.86, 0.22, 0.28)
const HP_LOW: Color = Color(1.0, 0.55, 0.2)
const HP_BACK: Color = Color(0.0, 0.0, 0.0, 0.55)
## Accento del pannello: il viola dell'orda.
const ACCENT: Color = Color(0.55, 0.3, 0.75)
## A terra i rombi lampeggiano, tante volte al secondo (tempo reale).
const DOWNED_PULSE_HZ: float = 3.0
## Il segno dell'élite sconfitto: accento grigio, barra vuota, e un filo
## d'argento che si accorcia col tempo che resta.
const DEFEATED_ACCENT: Color = Color(0.5, 0.5, 0.56)
const DEFEATED_BAR: Color = Color(0.3, 0.3, 0.34, 0.85)
const DEFEATED_TIMER: Color = Color(0.84, 0.84, 0.9)
const DEFEATED_WORD: String = "SCONFITTO"
## È tornato piccolo e aspetta (segnale elite_returned): accento caldo.
const FREED_WORD: String = "TI ASPETTA"
const FREED_ACCENT: Color = Color(0.86, 0.6, 0.26)
## Oltre questi secondi non è un conto alla rovescia: non si scrivono.
const LONGEST_COUNT: float = 600.0
const DEFEATED_TEXT_SIZE: int = 24
## Il cartellino del patto: grandezza del disegno (pixel) e nel mondo (unità),
## spazio sopra il segno, testo, e quante volte al secondo pulsa (tempo reale).
const PROMPT_CANVAS_SIZE: Vector2i = Vector2i(240, 64)
const PROMPT_WORLD_WIDTH: float = 1.8
const PROMPT_GAP: float = 0.06
const PROMPT_WORD: String = "Patto"
const PROMPT_TEXT_SIZE: int = 30
const PROMPT_PULSE_HZ: float = 1.5

@export var camera_config: CameraConfig
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData

var _bars: Array[BarCanvas] = []
var _viewports: Array[SubViewport] = []
var _quads: Array[MeshInstance3D] = []
# Gli élite tornati piccoli.
var _freed: Dictionary[int, bool] = {}
var _bar_ids: PackedInt32Array = PackedInt32Array()  # l'élite di ogni barra (-1 = libera)
var _basis: Basis = Basis.IDENTITY
# Dove sta ogni riquadro: [piedi dell'élite, quanto sopra di loro].
var _stands: Dictionary = {}
# Inclinazione e rotazione della camera (la rotazione solo nel Focus e nella
# raffica): gli sprite le seguono.
var _view_tilt: float = 0.0
var _view_turn: float = 0.0

var _pulse: float = 0.0
var _prompt_id: int = -1  # l'élite col cartellino del patto (-1 = nessuno)
var _prompt_canvas: PromptCanvas
var _prompt_quad: MeshInstance3D


## Il disegno di una barra, dentro il suo SubViewport.
class BarCanvas extends Control:
	var hp_fraction: float = 1.0
	var stagger: int = 0
	var stagger_max: int = 3
	var downed: bool = false
	var pulse: float = 0.0
	# Élite sconfitto: il segno invece della barra, con il tempo che resta.
	var defeated: bool = false
	var freed: bool = false
	var seconds_left: float = 0.0
	var seconds_total: float = 1.0

	## Il testo del segno di un élite sconfitto (anche per le prove).
	func defeated_text() -> String:
		if seconds_left > EliteBars.LONGEST_COUNT:
			return word()  # aspetta finché si vuole
		return "%s  ·  %d s" % [word(), ceili(maxf(seconds_left, 0.0))]

	func _draw() -> void:
		var rect: Rect2 = Rect2(Vector2(8.0, 8.0), size - Vector2(16.0, 16.0))
		if defeated:
			_draw_defeated(rect)
			return
		ElectricUi.panel(self, rect.grow_individual(-26.0, 0.0, -26.0, 0.0), EliteBars.ACCENT, true)
		# La vita, in una barra inclinata.
		var bar: Rect2 = Rect2(rect.position + Vector2(34.0, 14.0), Vector2(rect.size.x - 68.0, 22.0))
		draw_colored_polygon(ElectricUi.shape(bar, 6.0), EliteBars.HP_BACK)
		var fill: Rect2 = Rect2(bar.position, Vector2(bar.size.x * clampf(hp_fraction, 0.0, 1.0), bar.size.y))
		if fill.size.x > 2.0:
			draw_colored_polygon(ElectricUi.shape(fill, 6.0), EliteBars.HP_LOW.lerp(EliteBars.HP_FULL, clampf(hp_fraction * 2.0, 0.0, 1.0)))
		ElectricUi.outline(self, ElectricUi.shape(bar, 6.0), ElectricUi.style().white, 1.5)
		# Lo Squilibrio: un rombo per colpo, pieno se il colpo è arrivato.
		var row_y: float = bar.end.y + 22.0
		var count: int = maxi(stagger_max, 1)
		var spacing: float = 34.0
		var first_x: float = rect.get_center().x - spacing * (count - 1) * 0.5
		var shine: float = 0.55 + 0.45 * sin(pulse * TAU * EliteBars.DOWNED_PULSE_HZ)
		for k: int in count:
			var at: Vector2 = Vector2(first_x + spacing * k, row_y)
			var rhomb: PackedVector2Array = PackedVector2Array([at + Vector2(0.0, -11.0), at + Vector2(11.0, 0.0), at + Vector2(0.0, 11.0), at + Vector2(-11.0, 0.0)])
			if downed:
				draw_colored_polygon(rhomb, Color(1.0, 0.95, 0.75, shine))
			elif k < stagger:
				draw_colored_polygon(rhomb, ElectricUi.style().white)
			else:
				rhomb.append(rhomb[0])
				draw_polyline(rhomb, Color(ElectricUi.style().white, 0.55), 2.0, true)

	# Sconfitto: barra vuota e grigia, un filo che si accorcia col tempo, e
	# sotto la parola con i secondi che restano.
	func word() -> String:
		return EliteBars.FREED_WORD if freed else EliteBars.DEFEATED_WORD

	func _draw_defeated(rect: Rect2) -> void:
		var accent: Color = EliteBars.FREED_ACCENT if freed else EliteBars.DEFEATED_ACCENT
		ElectricUi.panel(self, rect.grow_individual(-26.0, 0.0, -26.0, 0.0), accent)
		var bar: Rect2 = Rect2(rect.position + Vector2(34.0, 14.0), Vector2(rect.size.x - 68.0, 22.0))
		draw_colored_polygon(ElectricUi.shape(bar, 6.0), EliteBars.DEFEATED_BAR)
		var share: float = clampf(seconds_left / maxf(seconds_total, 0.001), 0.0, 1.0)
		draw_rect(Rect2(bar.position + Vector2(0.0, bar.size.y * 0.5 - 2.0), Vector2(bar.size.x * share, 4.0)), EliteBars.DEFEATED_TIMER)
		ElectricUi.outline(self, ElectricUi.shape(bar, 6.0), Color(ElectricUi.style().white, 0.6), 1.5)
		var value: String = defeated_text()
		var text_size: int = ElectricUi.fit(ElectricUi.title_font(), value, EliteBars.DEFEATED_TEXT_SIZE + 6, rect.size.x - 80.0, 1.0, 12)
		ElectricUi.say(self, Vector2(rect.get_center().x, bar.end.y + 30.0), value, text_size, ElectricUi.style().white, accent, 0.5, 1.0)


## Il disegno del cartellino del patto: il tasto e la parola, in un pannello
## dorato che pulsa piano.
class PromptCanvas extends Control:
	var key_name: String = "E"
	var pulse: float = 0.0

	## Il testo del cartellino (anche per le prove).
	func prompt_text() -> String:
		return "%s  ·  %s" % [key_name, EliteBars.PROMPT_WORD]

	func _draw() -> void:
		var rect: Rect2 = Rect2(Vector2(6.0, 6.0), size - Vector2(12.0, 12.0))
		var glow: float = 0.5 + 0.5 * sin(pulse * TAU * EliteBars.PROMPT_PULSE_HZ)
		var gold: Color = Color(1.0, 0.8, 0.3)
		ElectricUi.panel(self, rect.grow_individual(-20.0, 0.0, -20.0, 0.0), gold.lerp(Color.WHITE, 0.3 * glow), true)
		var value: String = prompt_text()
		var text_size: int = ElectricUi.fit(ElectricUi.title_font(), value, EliteBars.PROMPT_TEXT_SIZE + 6, rect.size.x - 70.0, 1.0, 12)
		var baseline: float = rect.get_center().y + text_size * 0.3
		ElectricUi.say(self, Vector2(rect.get_center().x, baseline), value, text_size, ElectricUi.style().black, gold, 0.5, 1.0)


func _ready() -> void:
	if camera_config != null:
		_set_tilt(camera_config.tilt_degrees)
	_build_prompt()
	var height: float = WORLD_WIDTH * CANVAS_SIZE.y / CANVAS_SIZE.x
	for k: int in MAX_BARS:
		var viewport: SubViewport = SubViewport.new()
		viewport.size = CANVAS_SIZE
		viewport.transparent_bg = true
		viewport.disable_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
		add_child(viewport)
		var canvas: BarCanvas = BarCanvas.new()
		canvas.size = Vector2(CANVAS_SIZE)
		canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		viewport.add_child(canvas)
		var quad: MeshInstance3D = _build_quad(viewport, Vector2(WORLD_WIDTH, height))
		add_child(quad)
		_viewports.append(viewport)
		_bars.append(canvas)
		_quads.append(quad)
		_bar_ids.append(-1)


func _process(delta: float) -> void:
	_pulse += delta
	if _prompt_quad != null and _prompt_quad.visible:
		_prompt_canvas.pulse = _pulse
		_prompt_canvas.queue_redraw()
	for k: int in MAX_BARS:
		if _bar_ids[k] >= 0 and _bars[k].downed:
			_bars[k].pulse = _pulse
			_bars[k].queue_redraw()


## Da collegare al segnale elites_changed dell'orda.
func on_elites_changed(ids: PackedInt32Array, positions: PackedVector2Array, hps: PackedFloat32Array, max_hps: PackedFloat32Array, staggers: PackedInt32Array, stagger_maxes: PackedInt32Array, downed: PackedByteArray, heights: PackedFloat32Array, _held: PackedByteArray) -> void:
	if _bars.is_empty():
		return
	# Le barre degli élite che non ci sono più si liberano (i segni degli
	# sconfitti li tiene on_defeated_elites_changed).
	for k: int in MAX_BARS:
		if _bar_ids[k] >= 0 and not _bars[k].defeated and not ids.has(_bar_ids[k]):
			_bar_ids[k] = -1
			_quads[k].visible = false
	for n: int in ids.size():
		var k: int = _bar_for(ids[n], false)
		if k == -1:
			continue  # più élite che barre
		var canvas: BarCanvas = _bars[k]
		var fraction: float = hps[n] / maxf(max_hps[n], 0.001)
		var is_down: bool = downed[n] == 1
		if not is_equal_approx(canvas.hp_fraction, fraction) or canvas.stagger != staggers[n] or canvas.stagger_max != stagger_maxes[n] or canvas.downed != is_down:
			canvas.hp_fraction = fraction
			canvas.stagger = staggers[n]
			canvas.stagger_max = stagger_maxes[n]
			canvas.downed = is_down
			canvas.queue_redraw()
		_place(k, positions[n], heights[n])


# La barra k per l'élite id: quella che ha già, o una libera (-1 se non ce
# n'è). Un élite appena sconfitto passa dalla barra al segno.
func _bar_for(id: int, defeated: bool) -> int:
	var k: int = _bar_ids.find(id)
	if k == -1:
		k = _bar_ids.find(-1)
		if k == -1:
			return -1
		_bar_ids[k] = id
		_bars[k].defeated = defeated
	return k


# Mette la barra k sopra la testa: piedi in at (x = X, y = Z), alto height.
func _place(k: int, at: Vector2, height: float) -> void:
	var quad: MeshInstance3D = _quads[k]
	quad.visible = true
	var quad_height: float = (quad.mesh as QuadMesh).size.y
	_stand(quad, at, height + GAP_ABOVE + quad_height * 0.5)


# Un riquadro in piedi, rivolto alla camera, "above" sopra i piedi in at.
func _stand(quad: MeshInstance3D, at: Vector2, above: float) -> void:
	var feet: Vector3 = TerrainData.ground(terrain, at)
	_stands[quad] = [feet, above]
	quad.transform = Transform3D(_basis, feet + _basis.y * above)


## Da collegare ai segnali elite_returned ed elite_removed dell'orda.
func on_elite_returned(id: int, _position: Vector2, _height: float) -> void:
	_freed[id] = true
	# In questo fotogramma il segno può essere già su, con la parola di prima.
	for k: int in mini(MAX_BARS, _bars.size()):
		if _bar_ids[k] == id:
			_bars[k].freed = true
			_bars[k].queue_redraw()


func on_elite_removed(id: int, _position: Vector2) -> void:
	_freed.erase(id)


## Da collegare al segnale defeated_elites_changed dell'orda: sopra ogni élite
## sconfitto, sdraiato in attesa di sparire, il segno con i secondi che restano.
func on_defeated_elites_changed(ids: PackedInt32Array, positions: PackedVector2Array, heights: PackedFloat32Array, seconds_left: PackedFloat32Array, seconds_total: PackedFloat32Array) -> void:
	if _bars.is_empty():
		return
	for k: int in MAX_BARS:
		if _bar_ids[k] >= 0 and _bars[k].defeated and not ids.has(_bar_ids[k]):
			_bar_ids[k] = -1
			_bars[k].defeated = false
			_quads[k].visible = false
	for n: int in ids.size():
		var k: int = _bar_for(ids[n], true)
		if k == -1:
			continue
		var canvas: BarCanvas = _bars[k]
		canvas.defeated = true
		canvas.freed = _freed.has(ids[n])
		canvas.seconds_left = seconds_left[n]
		canvas.seconds_total = seconds_total[n]
		# Il filo del tempo si accorcia di continuo: si ridisegna a ogni frame.
		canvas.queue_redraw()
		_place(k, positions[n], heights[n])
		if ids[n] == _prompt_id:
			_place_prompt(positions[n], heights[n])
	if _prompt_quad != null and not ids.has(_prompt_id):
		_prompt_quad.visible = false


## Da collegare al segnale prompt_changed del sistema Patto: sopra il segno
## dell'élite a cui si può proporre il patto, il cartellino "E · Patto".
func on_pact_prompt_changed(elite_id: int) -> void:
	_prompt_id = elite_id
	if _prompt_quad != null and elite_id < 0:
		_prompt_quad.visible = false


# Il cartellino del patto: uno solo (si propone il patto a un élite alla volta).
func _build_prompt() -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = PROMPT_CANVAS_SIZE
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	add_child(viewport)
	_prompt_canvas = PromptCanvas.new()
	_prompt_canvas.size = Vector2(PROMPT_CANVAS_SIZE)
	_prompt_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_canvas.key_name = _pact_key_name()
	viewport.add_child(_prompt_canvas)
	_prompt_quad = _build_quad(viewport, Vector2(PROMPT_WORLD_WIDTH, PROMPT_WORLD_WIDTH * PROMPT_CANVAS_SIZE.y / PROMPT_CANVAS_SIZE.x))
	add_child(_prompt_quad)


# Un quad rivolto alla camera che mostra quello che si disegna nel viewport.
func _build_quad(viewport: SubViewport, quad_size: Vector2) -> MeshInstance3D:
	var quad: MeshInstance3D = MeshInstance3D.new()
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = quad_size
	quad.mesh = mesh
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.render_priority = 10
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	material.albedo_texture = viewport.get_texture()
	quad.material_override = material
	quad.visible = false
	return quad


# Il tasto del patto come lo legge il giocatore (quello della mappa dei tasti).
func _pact_key_name() -> String:
	if InputMap.has_action(&"pact"):
		for event: InputEvent in InputMap.action_get_events(&"pact"):
			if event is InputEventKey:
				var key: InputEventKey = event as InputEventKey
				return key.as_text_physical_keycode() if key.physical_keycode != KEY_NONE else key.as_text_keycode()
	return "?"


# Il cartellino sopra il segno dell'élite sdraiato: piedi in at, corpo alto height.
func _place_prompt(at: Vector2, height: float) -> void:
	_prompt_quad.visible = true
	var sign_height: float = (_quads[0].mesh as QuadMesh).size.y
	var prompt_height: float = (_prompt_quad.mesh as QuadMesh).size.y
	_stand(_prompt_quad, at, height + GAP_ABOVE + sign_height + PROMPT_GAP + prompt_height * 0.5)


## Da collegare al segnale tilt_changed della camera: le barre restano
## rivolte alla camera anche quando in Focus si abbassa.
func on_camera_tilt_changed(tilt_degrees: float) -> void:
	_set_tilt(tilt_degrees)
	_turn_quads()


## Da collegare al segnale turn_changed della camera: nel Focus e nella raffica
## la camera gira, e le barre con lei.
func on_camera_turn_changed(turn_degrees: float) -> void:
	_view_turn = turn_degrees
	_set_tilt(_view_tilt)
	_turn_quads()


# Gira tutte le barre (e il cartellino del patto) come la camera, attorno ai
# piedi dell'élite.
func _turn_quads() -> void:
	for quad: MeshInstance3D in _stands:
		var stand: Array = _stands[quad]
		quad.transform = Transform3D(_basis, (stand[0] as Vector3) + _basis.y * float(stand[1]))


## Per le prove: le barre accese, una per élite, con quello che mostrano.
func shown_bars() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for k: int in MAX_BARS:
		if _bar_ids[k] >= 0 and _quads[k].visible:
			var canvas: BarCanvas = _bars[k]
			list.append({
				"id": _bar_ids[k],
				"hp_fraction": canvas.hp_fraction,
				"stagger": canvas.stagger,
				"stagger_max": canvas.stagger_max,
				"downed": canvas.downed,
				"defeated": canvas.defeated,
				"text": canvas.defeated_text() if canvas.defeated else "",
				"seconds_left": canvas.seconds_left,
				"position": _quads[k].global_position,
				"up": _quads[k].global_basis.y.normalized(),
			})
	return list


## Per le prove: il cartellino del patto, se si vede (vuoto se no).
func shown_prompt() -> Dictionary:
	if _prompt_quad == null or not _prompt_quad.visible:
		return {}
	return {
		"id": _prompt_id,
		"text": _prompt_canvas.prompt_text(),
		"position": _prompt_quad.global_position,
		"up": _prompt_quad.global_basis.y.normalized(),
	}


func _set_tilt(tilt_degrees: float) -> void:
	_view_tilt = tilt_degrees
	_basis = CameraConfig.sprite_basis(tilt_degrees, _view_turn)
