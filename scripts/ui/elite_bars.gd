class_name EliteBars
extends Node3D
## Le barre sopra gli élite: la vita e, sotto, lo Squilibrio a tacche (un rombo
## per colpo che serve). Stanno nel mondo, sopra la testa dell'élite, su un
## quad rivolto alla camera che segue la sua inclinazione (tilt_changed), come
## gli sprite. Si disegnano con gli ornamenti del Focus (OrnateUi): pannello
## blu notte, fili dorati, rombi. Tutto arriva dall'orda col segnale
## elites_changed; nessuna domanda all'orda.
## Le barre sono poche e create all'avvio, poi riusate.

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

@export var camera_config: CameraConfig

var _bars: Array[BarCanvas] = []
var _viewports: Array[SubViewport] = []
var _quads: Array[MeshInstance3D] = []
var _bar_ids: PackedInt32Array = PackedInt32Array()  # l'élite di ogni barra (-1 = libera)
var _basis: Basis = Basis.IDENTITY
var _pulse: float = 0.0


## Il disegno di una barra, dentro il suo SubViewport.
class BarCanvas extends Control:
	var hp_fraction: float = 1.0
	var stagger: int = 0
	var stagger_max: int = 3
	var downed: bool = false
	var pulse: float = 0.0

	func _draw() -> void:
		var rect: Rect2 = Rect2(Vector2(8.0, 8.0), size - Vector2(16.0, 16.0))
		OrnateUi.panel(self, rect, EliteBars.ACCENT)
		# La vita.
		var bar: Rect2 = Rect2(rect.position + Vector2(18.0, 14.0), Vector2(rect.size.x - 36.0, 22.0))
		draw_rect(bar, EliteBars.HP_BACK)
		var fill: Rect2 = Rect2(bar.position, Vector2(bar.size.x * clampf(hp_fraction, 0.0, 1.0), bar.size.y))
		draw_rect(fill, EliteBars.HP_LOW.lerp(EliteBars.HP_FULL, clampf(hp_fraction * 2.0, 0.0, 1.0)))
		draw_rect(Rect2(fill.position, Vector2(fill.size.x, 5.0)), Color(1.0, 1.0, 1.0, 0.25))
		draw_rect(bar, OrnateUi.GOLD, false, 1.5)
		# Lo Squilibrio: un rombo per colpo, pieno se il colpo è arrivato.
		var row_y: float = bar.end.y + 22.0
		var count: int = maxi(stagger_max, 1)
		var spacing: float = 34.0
		var first_x: float = rect.get_center().x - spacing * (count - 1) * 0.5
		var shine: float = 0.55 + 0.45 * sin(pulse * TAU * EliteBars.DOWNED_PULSE_HZ)
		for k: int in count:
			var at: Vector2 = Vector2(first_x + spacing * k, row_y)
			if downed:
				OrnateUi.diamond(self, at, 11.0, Color(1.0, 0.95, 0.75, shine))
			elif k < stagger:
				OrnateUi.diamond(self, at, 11.0, OrnateUi.GOLD)
			else:
				var hollow: PackedVector2Array = PackedVector2Array([at + Vector2(0.0, -10.0), at + Vector2(10.0, 0.0), at + Vector2(0.0, 10.0), at + Vector2(-10.0, 0.0), at + Vector2(0.0, -10.0)])
				draw_polyline(hollow, OrnateUi.GOLD_DIM, 2.0, true)


func _ready() -> void:
	if camera_config != null:
		_set_tilt(camera_config.tilt_degrees)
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
		var quad: MeshInstance3D = MeshInstance3D.new()
		var mesh: QuadMesh = QuadMesh.new()
		mesh.size = Vector2(WORLD_WIDTH, height)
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
		add_child(quad)
		_viewports.append(viewport)
		_bars.append(canvas)
		_quads.append(quad)
		_bar_ids.append(-1)


func _process(delta: float) -> void:
	_pulse += delta
	for k: int in MAX_BARS:
		if _bar_ids[k] >= 0 and _bars[k].downed:
			_bars[k].pulse = _pulse
			_bars[k].queue_redraw()


## Da collegare al segnale elites_changed dell'orda.
func on_elites_changed(ids: PackedInt32Array, positions: PackedVector2Array, hps: PackedFloat32Array, max_hps: PackedFloat32Array, staggers: PackedInt32Array, stagger_maxes: PackedInt32Array, downed: PackedByteArray, heights: PackedFloat32Array, _held: PackedByteArray) -> void:
	if _bars.is_empty():
		return
	# Le barre degli élite che non ci sono più si liberano.
	for k: int in MAX_BARS:
		if _bar_ids[k] >= 0 and not ids.has(_bar_ids[k]):
			_bar_ids[k] = -1
			_quads[k].visible = false
	for n: int in ids.size():
		var k: int = _bar_ids.find(ids[n])
		if k == -1:
			k = _bar_ids.find(-1)
			if k == -1:
				continue  # più élite che barre
			_bar_ids[k] = ids[n]
		var canvas: BarCanvas = _bars[k]
		var fraction: float = hps[n] / maxf(max_hps[n], 0.001)
		var is_down: bool = downed[n] == 1
		if not is_equal_approx(canvas.hp_fraction, fraction) or canvas.stagger != staggers[n] or canvas.stagger_max != stagger_maxes[n] or canvas.downed != is_down:
			canvas.hp_fraction = fraction
			canvas.stagger = staggers[n]
			canvas.stagger_max = stagger_maxes[n]
			canvas.downed = is_down
			canvas.queue_redraw()
		var quad: MeshInstance3D = _quads[k]
		quad.visible = true
		var height: float = (quad.mesh as QuadMesh).size.y
		var feet: Vector3 = Vector3(positions[n].x, 0.0, positions[n].y)
		quad.transform = Transform3D(_basis, feet + _basis.y * (heights[n] + GAP_ABOVE + height * 0.5))


## Da collegare al segnale tilt_changed della camera: le barre restano
## rivolte alla camera anche quando in Focus si abbassa.
func on_camera_tilt_changed(tilt_degrees: float) -> void:
	_set_tilt(tilt_degrees)
	for k: int in _quads.size():
		var quad: MeshInstance3D = _quads[k]
		var old: Transform3D = quad.transform
		# Si ruota attorno ai piedi dell'élite: quanto è alto resta uguale.
		var up_old: Vector3 = old.basis.y
		var lift: float = old.origin.y / up_old.y if absf(up_old.y) > 0.001 else 0.0
		var feet: Vector3 = old.origin - up_old * lift
		quad.transform = Transform3D(_basis, feet + _basis.y * lift)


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
				"position": _quads[k].global_position,
				"up": _quads[k].global_basis.y.normalized(),
			})
	return list


func _set_tilt(tilt_degrees: float) -> void:
	_basis = Basis(Vector3.RIGHT, deg_to_rad(-tilt_degrees))
