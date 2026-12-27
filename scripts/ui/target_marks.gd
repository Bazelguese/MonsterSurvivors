class_name TargetMarks
extends Node3D
## Vita dei mostri (passo V4): il segno sopra la testa del mostro che un élite
## ha preso di mira, finché il colpo non parte o si perde. È un rombo inclinato
## rosso-viola (il colore delle aree segnate dagli élite) con un "!", nella
## veste Elettrico, su un quad rivolto alla camera che ne segue inclinazione
## (tilt_changed) e rotazione (turn_changed), come gli sprite (regola 4).
## Tutto arriva dai segnali: monster_targeted di EliteAttacks e
## monster_positions_changed della Squadra. I segni sono pochi, creati
## all'avvio e riusati.

## Quanti mostri al massimo (la squadra ne ha 3).
const MAX_MARKS: int = 6
## Grandezza del disegno (pixel) e nel mondo (unità).
const CANVAS_SIZE: Vector2i = Vector2i(128, 128)
const WORLD_SIZE: float = 0.9
## A che altezza sopra i piedi del mostro sta il centro del segno (i mostri
## sono alti 1-1,5 unità), e quanto sale e scende (unità, tempo reale).
const HEIGHT: float = 2.0
const BOB: float = 0.08
const PULSE_HZ: float = 2.5

@export var camera_config: CameraConfig
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData
## Il colore del segno: quello delle aree segnate dagli élite.
@export var elite_config: EliteAttacksConfig

var _canvases: Array[MarkCanvas] = []
var _quads: Array[MeshInstance3D] = []
## Per ogni mostro: quanti attacchi lo stanno mirando adesso.
var _targeted: PackedInt32Array = PackedInt32Array()
var _positions: PackedVector2Array = PackedVector2Array()
var _basis: Basis = Basis.IDENTITY
var _view_tilt: float = 0.0
var _view_turn: float = 0.0
var _pulse: float = 0.0


## Il disegno di un segno, dentro il suo SubViewport.
class MarkCanvas extends Control:
	var color: Color = Color(0.86, 0.12, 0.42)
	var pulse: float = 0.0

	func _draw() -> void:
		var glow: float = 0.5 + 0.5 * sin(pulse * TAU * TargetMarks.PULSE_HZ)
		var center: Vector2 = size * 0.5
		var r: float = size.x * 0.36
		var rhomb: PackedVector2Array = PackedVector2Array([center + Vector2(0.0, -r), center + Vector2(r * 0.8, 0.0), center + Vector2(0.0, r), center + Vector2(-r * 0.8, 0.0)])
		draw_colored_polygon(rhomb, color.lerp(Color.WHITE, 0.25 * glow))
		var edge: PackedVector2Array = rhomb.duplicate()
		edge.append(rhomb[0])
		draw_polyline(edge, ElectricUi.style().white, 4.0, true)
		ElectricUi.say(self, center + Vector2(0.0, r * 0.42), "!", int(size.y * 0.5), ElectricUi.style().white, color, 0.5, 1.0)


func _ready() -> void:
	if camera_config != null:
		_set_tilt(camera_config.tilt_degrees)
	for k: int in MAX_MARKS:
		var viewport: SubViewport = SubViewport.new()
		viewport.size = CANVAS_SIZE
		viewport.transparent_bg = true
		viewport.disable_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
		add_child(viewport)
		var canvas: MarkCanvas = MarkCanvas.new()
		canvas.size = Vector2(CANVAS_SIZE)
		canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if elite_config != null:
			canvas.color = elite_config.telegraph_color
		viewport.add_child(canvas)
		var quad: MeshInstance3D = MeshInstance3D.new()
		var mesh: QuadMesh = QuadMesh.new()
		mesh.size = Vector2(WORLD_SIZE, WORLD_SIZE)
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
		_canvases.append(canvas)
		_quads.append(quad)
	_targeted.resize(MAX_MARKS)
	_targeted.fill(0)


func _process(delta: float) -> void:
	_pulse += delta
	for k: int in MAX_MARKS:
		if _quads[k].visible:
			_canvases[k].pulse = _pulse
			_canvases[k].queue_redraw()
			_place(k)


## Da collegare al segnale monster_targeted di EliteAttacks.
func on_monster_targeted(monster: int, _attack: int, active: bool) -> void:
	if monster < 0 or monster >= MAX_MARKS or _quads.is_empty():
		return
	_targeted[monster] = maxi(0, _targeted[monster] + (1 if active else -1))
	_refresh(monster)


## La riserva (R3): chi è in campo (vuoto = tutti). Il segno su un mostro che
## esce si spegne: l'attacco si abbatte comunque dov'era.
var _field: PackedInt32Array = PackedInt32Array()


## Da collegare al segnale staged_changed dell'ingresso nella tana: nella scena non si vedono.
func on_staged_changed(active: bool) -> void:
	visible = not active


## Da collegare al segnale field_changed della riserva.
func on_field_changed(field: PackedInt32Array, _reserve: PackedInt32Array) -> void:
	_field = field
	for k: int in _quads.size():
		_refresh(k)


func _refresh(monster: int) -> void:
	_quads[monster].visible = _targeted[monster] > 0 and not ReserveSystem.is_out(_field, monster)
	if _quads[monster].visible:
		_place(monster)


## Da collegare al segnale monster_positions_changed della Squadra.
func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	_positions = positions


## Da collegare al segnale tilt_changed della camera.
func on_camera_tilt_changed(tilt_degrees: float) -> void:
	_set_tilt(tilt_degrees)
	_place_all()


## Da collegare al segnale turn_changed della camera (Focus e raffica).
func on_camera_turn_changed(turn_degrees: float) -> void:
	_view_turn = turn_degrees
	_set_tilt(_view_tilt)
	_place_all()


## Per le prove: i segni accesi, con dove stanno e verso dove guardano.
func shown_marks() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for k: int in MAX_MARKS:
		if _quads[k].visible:
			list.append({"monster": k, "position": _quads[k].global_position, "up": _quads[k].global_basis.y.normalized(), "normal": _quads[k].global_basis.z.normalized()})
	return list


func _place_all() -> void:
	# La camera può dire la sua inclinazione prima che i segni siano creati.
	for k: int in _quads.size():
		if _quads[k].visible:
			_place(k)


# Il segno k sopra la testa del mostro k (piedi a terra, nel verso della camera).
func _place(k: int) -> void:
	if k >= _positions.size():
		return
	var feet: Vector3 = TerrainData.ground(terrain, _positions[k])
	var lift: float = HEIGHT + BOB * sin(_pulse * TAU * PULSE_HZ * 0.5)
	_quads[k].transform = Transform3D(_basis, feet + _basis.y * lift)


func _set_tilt(tilt_degrees: float) -> void:
	_view_tilt = tilt_degrees
	_basis = CameraConfig.sprite_basis(tilt_degrees, _view_turn)
