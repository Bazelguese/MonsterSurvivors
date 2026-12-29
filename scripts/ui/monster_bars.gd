class_name MonsterBars
extends Node3D
## Vita dei mostri (passo V8): sotto ogni mostro ferito una barretta della
## vita, nella veste Elettrico, su un quad rivolto alla camera che ne segue
## inclinazione (tilt_changed) e rotazione (turn_changed), come gli sprite
## (regola 4). Si vede solo quando il mostro è ferito o a terra. A terra la
## barretta dice "A TERRA" e per terra, attorno al mostro, c'è il cerchio del
## rialzo: un filo grigio che si chiude coi secondi del KO e uno verde, più
## spesso, che si chiude mentre il domatore gli sta accanto. Il cerchio sta
## steso a terra, fermo nel mondo (come le ombre). Tutto arriva dai segnali
## di MonsterHealth e della Squadra; i pezzi sono creati all'avvio e riusati.

const MAX_MONSTERS: int = 6
## Sulle colline il cerchio del rialzo si piega: in quante parti, e quanto in
## più sta sopra il terreno.
const RING_CUTS: int = 7
const RING_HILL_LIFT: float = 0.04
## La barretta: grandezza del disegno (pixel) e nel mondo (unità), e quanto
## sotto i piedi sta il suo centro (verso la camera, lungo il suo "su").
const BAR_CANVAS: Vector2i = Vector2i(256, 48)
const BAR_WORLD_WIDTH: float = 1.7
const BAR_BELOW_FEET: float = 0.22
## Il cerchio del rialzo: grandezza del disegno e raggio nel mondo.
const RING_CANVAS: Vector2i = Vector2i(256, 256)
const RING_WORLD_RADIUS: float = 1.0
## Colori: vita piena e bassa (sotto LOW_SHARE), a terra, i due fili.
const LIFE_COLOR: Color = Color(0.45, 0.95, 0.5)
const LOW_COLOR: Color = Color(1.0, 0.55, 0.3)
const LOW_SHARE: float = 0.35
const DOWN_COLOR: Color = Color(0.6, 0.6, 0.68)
## Lo scudo (Riparo): una striscia chiara sopra la vita.
const SHIELD_COLOR: Color = Color(1.0, 0.95, 0.8)
## I segni sotto i piedi: la fiamma da portare (Pass the Torch) e la lama (Whetstone).
const MARKS_CANVAS: Vector2i = Vector2i(256, 64)
const MARKS_WORLD_WIDTH: float = 1.9
const FLAME_COLOR: Color = Color(1.0, 0.55, 0.2)
const BLADE_COLOR: Color = Color(0.85, 0.92, 1.0)
const NECTAR_COLOR: Color = Color(0.72, 0.93, 0.4)
const SELF_RING_COLOR: Color = Color(0.85, 0.85, 0.92, 0.75)
const TAMER_RING_COLOR: Color = Color(0.5, 1.0, 0.55, 0.95)

@export var camera_config: CameraConfig
## Le colline (vuoto = tutto piatto).
@export var terrain: TerrainData

var _bars: Array[BarCanvas] = []
var _bar_quads: Array[MeshInstance3D] = []
var _rings: Array[RingCanvas] = []
var _ring_quads: Array[MeshInstance3D] = []
var _marks: Array[MarksCanvas] = []
var _mark_quads: Array[MeshInstance3D] = []
## Chi ha passato la fiamma (-1 = nessuno) e chi è affilato.
var _flame_giver: int = -1
var _nectar_giver: int = -1
var _fangs: Dictionary[int, Color] = {}
var _sharp: PackedInt32Array = PackedInt32Array()
## Chi ha addosso un ciuffo dell'axolotl, e il suo colore.
var _grafted: PackedInt32Array = PackedInt32Array()
var _graft_color: Color = Color.WHITE
var _life: PackedFloat32Array = PackedFloat32Array()
var _max: PackedFloat32Array = PackedFloat32Array()
var _down: PackedByteArray = PackedByteArray()
var _shield: PackedFloat32Array = PackedFloat32Array()

## La riserva (R3): chi è in campo, dal segnale field_changed della riserva
## (vuoto = tutti). Chi è fuori si salta.
var _field: PackedInt32Array = PackedInt32Array()


## Da collegare al segnale staged_changed dell'ingresso nella tana: nella scena non si vedono.
func on_staged_changed(active: bool) -> void:
	visible = not active


## Da collegare al segnale field_changed della riserva: niente barrette per chi
## è fuori.
func on_field_changed(field: PackedInt32Array, _reserve: PackedInt32Array) -> void:
	_field = field
	for k: int in _bar_quads.size():
		_refresh(k)
var _positions: PackedVector2Array = PackedVector2Array()
var _basis: Basis = Basis.IDENTITY
var _view_tilt: float = 0.0
var _view_turn: float = 0.0


## Il disegno di una barretta.
class BarCanvas extends Control:
	var share: float = 1.0
	var down: bool = false
	## Quanto assorbe ancora lo scudo, in parti della vita massima.
	var shield: float = 0.0

	func _draw() -> void:
		if down:
			Enamel.write(self, Vector2(size.x * 0.5, size.y * 0.5 + 15.0), "a terra", 44, Enamel.CONFIG.danger, 0.5)
			return
		# Una lama piccola: orlo bianco, fondo nero e la vita, a tinte piatte.
		var rect: Rect2 = Rect2(Vector2(10.0, 8.0), size - Vector2(20.0, 16.0))
		_lama(rect, 1.0, Enamel.CONFIG.paper)
		_lama(rect.grow(-4.0), 1.0, Enamel.CONFIG.ink)
		_lama(rect.grow(-4.0), clampf(share, 0.0, 1.0), MonsterBars.LOW_COLOR.lerp(MonsterBars.LIFE_COLOR, clampf((share - MonsterBars.LOW_SHARE * 0.5) / MonsterBars.LOW_SHARE, 0.0, 1.0)))
		if shield > 0.0:
			# Lo scudo: una striscia chiara sulla parte alta della vita.
			var guard: Rect2 = rect.grow(-4.0)
			guard.size.y *= 0.45
			_lama(guard, clampf(shield, 0.1, 1.0), MonsterBars.SHIELD_COLOR)

	func _lama(rect: Rect2, part: float, color: Color) -> void:
		var long: float = rect.size.x * part
		if long > 2.0:
			draw_colored_polygon(PackedVector2Array([rect.position, rect.position + Vector2(maxf(long - rect.size.y * 0.6, 0.5), 0.0), rect.position + Vector2(long, rect.size.y), rect.position + Vector2(0.0, rect.size.y)]), color)


## Il disegno del cerchio del rialzo.
class RingCanvas extends Control:
	var self_share: float = 0.0
	var tamer_share: float = 0.0

	func _draw() -> void:
		var center: Vector2 = size * 0.5
		var radius: float = size.x * 0.44
		draw_arc(center, radius, 0.0, TAU, 64, Color(MonsterBars.DOWN_COLOR, 0.35), 4.0, true)
		if self_share > 0.0:
			draw_arc(center, radius, -PI * 0.5, -PI * 0.5 + TAU * clampf(self_share, 0.0, 1.0), 64, MonsterBars.SELF_RING_COLOR, 6.0, true)
		if tamer_share > 0.0:
			draw_arc(center, radius - 12.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(tamer_share, 0.0, 1.0), 64, MonsterBars.TAMER_RING_COLOR, 14.0, true)


## Il disegno dei segni, uno accanto all'altro: una fiammella (Pass the Torch), una lama
## (Whetstone), una goccia (Nectar Theft), una zanna (Chomp).
class MarksCanvas extends Control:
	var flame: bool = false
	var blade: bool = false
	var nectar: bool = false
	## Di che colore è lo stato che ha in bocca (trasparente = niente).
	var fang: Color = Color.TRANSPARENT
	## Un ciuffo di branchie (Trapianto; trasparente = niente).
	var tuft: Color = Color.TRANSPARENT

	func _draw() -> void:
		var left: float = size.x * 0.5 - 32.0 * (int(flame) + int(blade) + int(nectar) + int(fang.a > 0.0) + int(tuft.a > 0.0) - 1)
		if flame:
			_badge(Vector2(left, 32.0), MonsterBars.FLAME_COLOR, PackedVector2Array([Vector2(0, -20), Vector2(8, -7), Vector2(12, 4), Vector2(8, 14), Vector2(0, 18), Vector2(-8, 14), Vector2(-12, 4), Vector2(-6, -4), Vector2(-4, 2)]))
			left += 64.0
		if blade:
			_badge(Vector2(left, 32.0), MonsterBars.BLADE_COLOR, PackedVector2Array([Vector2(15, -18), Vector2(13, -6), Vector2(-3, 10), Vector2(1, 14), Vector2(-3, 17), Vector2(-15, 5), Vector2(-12, 1), Vector2(-8, 5), Vector2(6, -11)]))
			left += 64.0
		if nectar:
			_badge(Vector2(left, 32.0), MonsterBars.NECTAR_COLOR, PackedVector2Array([Vector2(0, -19), Vector2(6, -8), Vector2(12, 3), Vector2(12, 9), Vector2(7, 16), Vector2(0, 18), Vector2(-7, 16), Vector2(-12, 9), Vector2(-12, 3), Vector2(-6, -8)]))
			left += 64.0
		if fang.a > 0.0:
			_badge(Vector2(left, 32.0), fang, PackedVector2Array([Vector2(-14, -13), Vector2(14, -13), Vector2(11, 0), Vector2(7, 17), Vector2(3, 0), Vector2(-3, 0), Vector2(-7, 17), Vector2(-11, 0)]))
			left += 64.0
		if tuft.a > 0.0:
			_badge(Vector2(left, 32.0), tuft, PackedVector2Array([Vector2(0, -20), Vector2(4, -11), Vector2(12, -13), Vector2(7, -3), Vector2(15, -1), Vector2(6, 6), Vector2(11, 12), Vector2(2, 10), Vector2(2, 19), Vector2(-2, 19), Vector2(-2, 10), Vector2(-11, 12), Vector2(-6, 6), Vector2(-15, -1), Vector2(-7, -3), Vector2(-12, -13), Vector2(-4, -11)]))

	func _badge(at: Vector2, color: Color, points: PackedVector2Array) -> void:
		draw_circle(at, 28.0, Color(0.0, 0.0, 0.0, 0.7))
		draw_arc(at, 27.0, 0.0, TAU, 32, color, 2.5, true)
		for k: int in points.size():
			points[k] += at
		draw_colored_polygon(points, color)


func _ready() -> void:
	if camera_config != null:
		_set_tilt(camera_config.tilt_degrees)
	for k: int in MAX_MONSTERS:
		var bar: BarCanvas = BarCanvas.new()
		_bars.append(bar)
		_bar_quads.append(_quad(bar, BAR_CANVAS, Vector2(BAR_WORLD_WIDTH, BAR_WORLD_WIDTH * BAR_CANVAS.y / BAR_CANVAS.x), true))
		var ring: RingCanvas = RingCanvas.new()
		_rings.append(ring)
		var marks: MarksCanvas = MarksCanvas.new()
		_marks.append(marks)
		_mark_quads.append(_quad(marks, MARKS_CANVAS, Vector2(MARKS_WORLD_WIDTH, MARKS_WORLD_WIDTH * MARKS_CANVAS.y / MARKS_CANVAS.x), true))
		_ring_quads.append(_quad(ring, RING_CANVAS, Vector2.ONE * RING_WORLD_RADIUS * 2.0, false))
	_life.resize(MAX_MONSTERS)
	_max.resize(MAX_MONSTERS)
	_down.resize(MAX_MONSTERS)
	_shield.resize(MAX_MONSTERS)


# Un quad che mostra il disegno "canvas": in piedi (no_depth, sopra a tutto)
# per la barretta, steso a terra per il cerchio.
func _quad(canvas: Control, canvas_size: Vector2i, world_size: Vector2, on_top: bool) -> MeshInstance3D:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = canvas_size
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	add_child(viewport)
	canvas.size = Vector2(canvas_size)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport.add_child(canvas)
	var quad: MeshInstance3D = MeshInstance3D.new()
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = world_size
	quad.mesh = mesh
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = on_top
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.render_priority = 9 if on_top else 1
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	material.albedo_texture = viewport.get_texture()
	quad.material_override = material
	if terrain != null and not on_top:
		mesh.subdivide_width = RING_CUTS
		mesh.subdivide_depth = RING_CUTS
		var decal: ShaderMaterial = ShaderMaterial.new()
		decal.shader = load("res://shaders/ground_decal.gdshader") as Shader
		decal.set_shader_parameter(&"picture", viewport.get_texture())
		decal.render_priority = material.render_priority
		TerrainData.teach(terrain, decal)
		quad.material_override = decal
	quad.visible = false
	add_child(quad)
	return quad


## Da collegare al segnale life_changed di MonsterHealth.
func on_monster_life_changed(monster: int, life: float, max_life: float) -> void:
	if monster < 0 or monster >= _bars.size():
		return
	_life[monster] = life
	_max[monster] = max_life
	_bars[monster].share = life / maxf(max_life, 0.001)
	_bars[monster].queue_redraw()
	_refresh(monster)


## Da collegare al segnale monster_shield_changed di MonsterHealth: quanto danno
## assorbe ancora lo scudo (0 = non c'è più).
func on_monster_shield_changed(monster: int, amount: float) -> void:
	if monster < 0 or monster >= _bars.size():
		return
	_shield[monster] = amount
	# Uno scudo senza limite (Bubble Guard) riempie la barretta.
	_bars[monster].shield = minf(amount / maxf(_max[monster], 0.001), 1.0)
	_bars[monster].queue_redraw()
	_refresh(monster)


## Da collegare ai segnali monster_knocked_out e monster_revived di MonsterHealth.
func on_monster_knocked_out(monster: int) -> void:
	if monster < 0 or monster >= _bars.size():
		return
	_down[monster] = 1
	_bars[monster].down = true
	_bars[monster].queue_redraw()
	on_revive_progress_changed(monster, 0.0, 0.0)
	_refresh(monster)


func on_monster_revived(monster: int, _by_tamer: bool) -> void:
	if monster < 0 or monster >= _bars.size():
		return
	_down[monster] = 0
	_bars[monster].down = false
	_bars[monster].queue_redraw()
	_refresh(monster)


## Da collegare al segnale flame_changed della Squadra: chi non l'ha passata può portarla.
func on_flame_changed(giver: int, _uses: int) -> void:
	_flame_giver = giver
	_refresh_all()


## Da collegare al segnale nectar_changed della Squadra: chi non l'ha bevuto può usarlo.
func on_nectar_changed(giver: int, bonus: float) -> void:
	_nectar_giver = giver if bonus > 0.0 else -1
	_refresh_all()


## Da collegare al segnale chewing_changed dell'orda (Chomp).
func on_chewing_changed(source: int, element: TypeData) -> void:
	if source < 0 or source >= _bars.size():
		return
	_fangs[source] = element.color if element != null else Color.TRANSPARENT
	_refresh(source)


## Da collegare al segnale grafts_changed della Squadra (Trapianto).
func on_grafts_changed(monsters: PackedInt32Array, element: TypeData) -> void:
	_grafted = monsters
	_graft_color = element.color if element != null else Color.WHITE
	_refresh_all()


## Da collegare al segnale sharpened_changed della Squadra.
func on_sharpened_changed(monsters: PackedInt32Array) -> void:
	_sharp = monsters
	_refresh_all()


func _refresh_all() -> void:
	for k: int in _bar_quads.size():
		_refresh(k)


## Da collegare al segnale revive_progress_changed di MonsterHealth.
func on_revive_progress_changed(monster: int, self_share: float, tamer_share: float) -> void:
	if monster < 0 or monster >= _rings.size():
		return
	_rings[monster].self_share = self_share
	_rings[monster].tamer_share = tamer_share
	_rings[monster].queue_redraw()


## Da collegare al segnale monster_positions_changed della Squadra.
func on_monster_positions_changed(positions: PackedVector2Array) -> void:
	var more: bool = positions.size() != _positions.size()
	_positions = positions
	if more:
		_refresh_all()
	for k: int in mini(positions.size(), _bars.size()):
		if _bar_quads[k].visible or _ring_quads[k].visible or _mark_quads[k].visible:
			_place(k)


## Da collegare al segnale tilt_changed della camera.
func on_camera_tilt_changed(tilt_degrees: float) -> void:
	_set_tilt(tilt_degrees)
	_place_all()


## Da collegare al segnale turn_changed della camera (Focus e raffica).
func on_camera_turn_changed(turn_degrees: float) -> void:
	_view_turn = turn_degrees
	_set_tilt(_view_tilt)
	_place_all()


## Per le prove: cosa si vede per ogni mostro.
func shown() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for k: int in _bars.size():
		if _bar_quads[k].visible or _ring_quads[k].visible or _mark_quads[k].visible:
			list.append({
				"monster": k,
				"bar": _bar_quads[k].visible,
				"share": _bars[k].share,
				"shield": _bars[k].shield,
				"down": _bars[k].down,
				"ring": _ring_quads[k].visible,
				"tamer_share": _rings[k].tamer_share,
				"self_share": _rings[k].self_share,
				"flame": _marks[k].flame,
				"blade": _marks[k].blade,
				"nectar": _marks[k].nectar,
				"fang": _marks[k].fang.a > 0.0,
				"tuft": _marks[k].tuft.a > 0.0,
				"position": _bar_quads[k].global_position,
				"up": _bar_quads[k].global_basis.y.normalized(),
				"ring_up": _ring_quads[k].global_basis.z.normalized(),
			})
	return list


# La barretta si vede se il mostro è ferito, protetto da uno scudo o a terra; il cerchio se è a terra.
func _refresh(k: int) -> void:
	var down: bool = _down[k] == 1
	var out: bool = ReserveSystem.is_out(_field, k)
	_bar_quads[k].visible = not out and (down or _life[k] < _max[k] - 0.01 or _shield[k] > 0.0)
	_ring_quads[k].visible = down and not out
	var here: bool = not out and not down and k < _positions.size()
	var flame: bool = here and _flame_giver >= 0 and k != _flame_giver
	var blade: bool = here and _sharp.has(k)
	var nectar: bool = here and _nectar_giver >= 0 and k != _nectar_giver
	var fang: Color = _fangs.get(k, Color.TRANSPARENT) if here else Color.TRANSPARENT
	var tuft: Color = _graft_color if here and _grafted.has(k) else Color.TRANSPARENT
	if tuft != _marks[k].tuft or flame != _marks[k].flame or blade != _marks[k].blade or nectar != _marks[k].nectar or fang != _marks[k].fang:
		_marks[k].flame = flame
		_marks[k].blade = blade
		_marks[k].nectar = nectar
		_marks[k].fang = fang
		_marks[k].tuft = tuft
		_marks[k].queue_redraw()
	_mark_quads[k].visible = flame or blade or nectar or fang.a > 0.0 or tuft.a > 0.0
	_place(k)


func _place_all() -> void:
	# La camera può dire la sua inclinazione prima che i pezzi siano creati.
	for k: int in _bar_quads.size():
		_place(k)


func _place(k: int) -> void:
	if k >= _positions.size():
		return
	var feet: Vector3 = TerrainData.ground(terrain, _positions[k])
	var bar_height: float = (_bar_quads[k].mesh as QuadMesh).size.y
	# Subito sotto i piedi sullo schermo (si disegna sopra a tutto).
	_bar_quads[k].transform = Transform3D(_basis, feet - _basis.y * (BAR_BELOW_FEET + bar_height * 0.5))
	# I segni sotto la barretta, o al suo posto se non c'è.
	var marks_height: float = (_mark_quads[k].mesh as QuadMesh).size.y
	var below: float = BAR_BELOW_FEET + marks_height * 0.5 + (bar_height if _bar_quads[k].visible else 0.0)
	_mark_quads[k].transform = Transform3D(_basis, feet - _basis.y * below)
	# Il cerchio steso a terra (il quad guarda in su), fermo nel mondo.
	_ring_quads[k].transform = Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP).orthonormalized(), feet + Vector3(0.0, 0.03 if terrain == null else 0.03 + RING_HILL_LIFT, 0.0))


func _set_tilt(tilt_degrees: float) -> void:
	_view_tilt = tilt_degrees
	_basis = CameraConfig.sprite_basis(tilt_degrees, _view_turn)
