class_name EliteBars
extends Node3D
## Le barre sopra gli élite: la vita e, sotto, lo Squilibrio a tacche (un rombo
## per colpo che serve). Stanno nel mondo, sopra la testa dell'élite, su un
## quad rivolto alla camera che segue la sua inclinazione (tilt_changed), come
## gli sprite. Sono di smalto (passo S2): una lama rossa e sotto una gemma per colpo. Tutto arriva
## dall'orda col segnale elites_changed; nessuna domanda all'orda.
## Un élite sconfitto, sdraiato a terra in attesa di sparire (o del patto),
## al posto della barra ha un segno: "sconfitto" coi secondi che restano, e sotto una lama
## grigia che si accorcia col tempo (segnale defeated_elites_changed).
## Le barre sono poche e create all'avvio, poi riusate.
## Sopra il segno dell'élite a cui il domatore può proporre il patto c'è un
## cartellino in più, "E · patto" (il tasto è quello dell'azione "pact" nella
## mappa dei tasti), dal segnale prompt_changed del sistema Patto.

## Quante barre al massimo insieme (gli élite arrivano uno ogni due minuti).
const MAX_BARS: int = 4
## Grandezza del disegno di una barra, in pixel, e nel mondo, in unità.
const CANVAS_SIZE: Vector2i = Vector2i(360, 132)
const WORLD_WIDTH: float = 3.2
## Quanto sopra la testa dell'élite, in unità.
const GAP_ABOVE: float = 0.35
const TURN: float = -0.025
const BLADE_AT: Vector2 = Vector2(18.0, 30.0)
const BLADE: Vector2 = Vector2(330.0, 42.0)
const GEM: float = 15.0
const GEM_STEP: float = 48.0
const GEM_Y: float = 100.0
## A terra le gemme lampeggiano, tante volte al secondo (tempo reale).
const DOWNED_PULSE_HZ: float = 3.0
const DEFEATED_WORD: String = "sconfitto"
const DEFEATED_SIZE: int = 54
const DEFEATED_AT: Vector2 = Vector2(18.0, 78.0)
const DEFEATED_BLADE: Vector2 = Vector2(330.0, 26.0)
## Oltre questi secondi non è un conto alla rovescia: non si scrivono.
const LONGEST_COUNT: float = 600.0
## Il cartellino del patto: grandezza del disegno (pixel) e nel mondo (unità),
## spazio sopra il segno, testo, e quante volte al secondo batte (tempo reale).
const PROMPT_CANVAS_SIZE: Vector2i = Vector2i(270, 110)
const PROMPT_WORLD_WIDTH: float = 2.4
const PROMPT_GAP: float = 0.02
const PROMPT_WORD: String = "Patto"
const PROMPT_TEXT_SIZE: int = 66
const PROMPT_KEY_SIZE: int = 50
const PROMPT_GEM: float = 34.0
const PROMPT_PULSE_HZ: float = 1.5

@export var camera_config: CameraConfig
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData

var _bars: Array[BarCanvas] = []
var _viewports: Array[SubViewport] = []
var _quads: Array[MeshInstance3D] = []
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


## Un disegno di smalto dentro il suo SubViewport: si rifà solo quando cambia quello che si vede.
class Plaque extends Control:
	var pulse: float = 0.0
	var _sheet: EnamelSheet = EnamelSheet.new()
	var _ink: Control = Control.new()
	var _look: String = "?"

	func _init() -> void:
		add_child(_sheet)
		_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_ink.draw.connect(_write)
		add_child(_ink)

	func refresh() -> void:
		var look: String = _signature()
		if look == _look:
			return
		_look = look
		_sheet.begin()
		_carve()
		_sheet.commit()
		_ink.queue_redraw()

	func _signature() -> String:
		return ""

	func _carve() -> void:
		pass

	func _write() -> void:
		pass


## La barra di un élite.
class BarCanvas extends Plaque:
	var hp_fraction: float = 1.0
	var stagger: int = 0
	var stagger_max: int = 3
	var downed: bool = false
	# Élite sconfitto: il segno invece della barra, con il tempo che resta.
	var defeated: bool = false
	var seconds_left: float = 0.0
	var seconds_total: float = 1.0

	## Il testo del segno di un élite sconfitto (anche per le prove).
	func defeated_text() -> String:
		if seconds_left > EliteBars.LONGEST_COUNT:
			return EliteBars.DEFEATED_WORD  # aspetta finché si vuole
		return "%s  %d s" % [EliteBars.DEFEATED_WORD, ceili(maxf(seconds_left, 0.0))]

	func _shines() -> bool:
		return fposmod(pulse * EliteBars.DOWNED_PULSE_HZ, 1.0) < 0.6

	func _signature() -> String:
		if defeated:
			return "%s|%s" % [defeated_text(), snappedf(seconds_left / maxf(seconds_total, 0.001), 0.01)]
		return "%s|%d|%d|%s" % [snappedf(hp_fraction, 0.005), stagger, stagger_max, _shines() if downed else "no"]

	func _carve() -> void:
		var colors: EnamelConfig = Enamel.CONFIG
		if defeated:
			_sheet.flat(PackedVector2Array([Vector2(8, 34), Vector2(352, 26), Vector2(344, 92), Vector2(330, 126), Vector2(16, 130), Vector2(2, 90)]), colors.ink)
			_blade(EliteBars.DEFEATED_AT + Vector2(0.0, 14.0), EliteBars.DEFEATED_BLADE, 9.0, Enamel.tinted(Color(0.8, 0.8, 0.84)), seconds_left / maxf(seconds_total, 0.001))
			return
		_blade(EliteBars.BLADE_AT, EliteBars.BLADE, 12.0, colors.life, hp_fraction)
		var count: int = maxi(stagger_max, 1)
		for k: int in count:
			var at: Vector2 = Vector2(EliteBars.CANVAS_SIZE.x * 0.5 + (k - (count - 1) * 0.5) * EliteBars.GEM_STEP, EliteBars.GEM_Y)
			var full: bool = _shines() if downed else k < stagger
			_sheet.gem(at, EliteBars.GEM, colors.charge if downed else colors.move, 1.0 if full else 0.0, 7.0, true, colors.gold if downed else null)

	func _blade(at: Vector2, area: Vector2, rim: float, tones: EnamelTones, share: float) -> void:
		_sheet.plate(Enamel.blade(at, area, EliteBars.TURN, 30.0, 8.0), tones, rim, at + Vector2(12.0, 0.0), at + Vector2(area.x - 26.0, EliteBars.TURN * area.x), area.y - 6.0,
				EnamelSheet.FULL if share >= 1.0 else share)

	func _write() -> void:
		if defeated:
			Enamel.write(_ink, EliteBars.DEFEATED_AT, defeated_text(), Enamel.fit(defeated_text(), EliteBars.DEFEATED_SIZE, 316.0), Enamel.CONFIG.paper, 0.0, EliteBars.TURN)


## Il cartellino del patto: la gemma d'oro col tasto e la parola. Batte piano.
class PromptCanvas extends Plaque:
	var key_name: String = "E"

	## Il testo del cartellino (anche per le prove).
	func prompt_text() -> String:
		return "%s  ·  %s" % [key_name, EliteBars.PROMPT_WORD]

	func _signature() -> String:
		pivot_offset = size * 0.5
		scale = Vector2.ONE * (0.93 + 0.07 * sin(pulse * TAU * EliteBars.PROMPT_PULSE_HZ))
		return key_name

	func _carve() -> void:
		_sheet.flat(PackedVector2Array([Vector2(36, 26), Vector2(262, 16), Vector2(248, 88), Vector2(30, 94)]), Enamel.CONFIG.ink)
		_sheet.gem(Vector2(50, 56), EliteBars.PROMPT_GEM, Enamel.CONFIG.charge, 1.0, 9.0, true, Enamel.CONFIG.gold)

	func _write() -> void:
		Enamel.write(_ink, Vector2(48, 72), key_name, EliteBars.PROMPT_KEY_SIZE, Enamel.CONFIG.dark_ink, 0.5, 0.0, false)
		Enamel.write(_ink, Vector2(98, 76), EliteBars.PROMPT_WORD, EliteBars.PROMPT_TEXT_SIZE, Enamel.CONFIG.paper, 0.0, -0.04)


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
		_prompt_canvas.refresh()
	for k: int in MAX_BARS:
		if _bar_ids[k] >= 0 and _bars[k].downed:
			_bars[k].pulse = _pulse
			_bars[k].refresh()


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
		canvas.hp_fraction = fraction
		canvas.stagger = staggers[n]
		canvas.stagger_max = stagger_maxes[n]
		canvas.downed = is_down
		canvas.refresh()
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
		canvas.seconds_left = seconds_left[n]
		canvas.seconds_total = seconds_total[n]
		canvas.refresh()
		_place(k, positions[n], heights[n])
		if ids[n] == _prompt_id:
			_place_prompt(positions[n], heights[n])
	if _prompt_quad != null and not ids.has(_prompt_id):
		_prompt_quad.visible = false


## Da collegare al segnale prompt_changed del sistema Patto: sopra il segno
## dell'élite a cui si può proporre il patto, il cartellino "E · patto".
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


## Da collegare al segnale pact_filmed_changed di CardScene: mentre si gira il patto niente barre né conti.
func on_filmed_changed(active: bool) -> void:
	visible = not active
