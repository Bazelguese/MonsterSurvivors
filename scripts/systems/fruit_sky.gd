class_name FruitSky
extends RefCounted
## I colpi che cadono dal cielo (Melontano): dove cade ognuno, l'ombra che si stringe a terra, il
## tonfo; e col raggio la colonna di luce che resta sul gruppo. È un pezzo di FruitShots: la strada
## che un colpo fa dopo essere caduto resta quella di sempre.

## Un angolo dopo l'altro così diversi che le copie cadono tutte in posti diversi.
const GOLDEN: float = 2.39996
## Fin dove un colpo che cade cerca a chi andare addosso.
const REACH: float = 2.5
## Numeri per ombra nel buffer: 12 di posizione e forma, 4 di colore.
const STRIDE: int = 16
const SHADES: int = 160
## Quanto è fitta l'ombra all'inizio e in fondo, e quanto è più larga del colpo quando parte.
const DENSITY: Vector2 = Vector2(0.35, 0.85)
const SHADE_FROM: float = 1.5
## Una colonna più larga non è molto più grossa: quanto è larga lo dice l'ombra.
const COLUMN_MOST: float = 1.35
## Pixel per unità.
const PIXELS: float = 16.0

var _shots: FruitShots
var _shades: MultiMesh
var _buffer: PackedFloat32Array = PackedFloat32Array()
var _shaded: int = 0


func _init(shots: FruitShots) -> void:
	_shots = shots


## Prepara le ombre a terra.
func open() -> void:
	_buffer.resize(SHADES * STRIDE)
	var quad: QuadMesh = QuadMesh.new()
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load("res://shaders/vfx_shadow.gdshader")
	TerrainData.bend_sheet(_shots.terrain, quad, material)
	quad.material = material
	_shades = MultiMesh.new()
	_shades.transform_format = MultiMesh.TRANSFORM_3D
	_shades.use_colors = true
	_shades.mesh = quad
	_shades.instance_count = SHADES
	_shades.visible_instance_count = 0
	_shades.custom_aabb = AABB(Vector3(-1000.0, -10.0, -1000.0), Vector3(2000.0, 20.0, 2000.0))
	var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
	view.multimesh = _shades
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shots.add_child(view)


# --- Dove cade --------------------------------------------------------------------

## Dove cade la copia k: la prima sul gruppo, le altre attorno.
func spot_of(volley: FruitShots.Volley, k: int) -> Vector2:
	if k == 0:
		return volley.drop_at
	return volley.drop_at + Vector2.from_angle(volley.heading + k * GOLDEN) * _shots.config.drop_spread * sqrt(k)


## Quanto è largo dove arriva.
func width_of(volley: FruitShots.Volley, radius: float) -> float:
	return maxf(radius, _shots.config.drop_least) * minf(volley.recipe.size, _shots.config.size_most) * volley.area


## Un passo di caduta, da before a one.asked. Falso = è a terra e non fa altro.
func fall(one: FruitShots.Shot, before: float) -> bool:
	var piece: ShotRoad.Piece = one.road.piece()
	# Va addosso a chi è lì sotto, anche se cammina.
	var foe: Vector2 = _shots.horde.nearest_enemy_position(piece.start, REACH) if _shots.horde != null else Vector2.INF
	if foe.is_finite():
		piece.start = piece.start.move_toward(foe, _shots.config.drop_follow * (one.asked - before) / one.speed)
	one.at = piece.start
	one.home = piece.start
	if one.road.left(one.asked) > 0.0:
		return true
	return _land(one, piece)


func _land(one: FruitShots.Shot, piece: ShotRoad.Piece) -> bool:
	var volley: FruitShots.Volley = one.volley
	var trace: AttackInfo.Trace = one.attack.trace
	var outward: bool = trace.outward
	_tie(one)
	_shots.feel_ground(one)
	trace.single = false
	trace.outward = true
	var wide: float = width_of(volley, volley.shot.radius) * one.radius / maxf(one.first_radius, 0.001) * (volley.wider if one.number == 0 and not one.is_copy else 1.0)
	_shots.touch().flash(_shots.config.thud_sheet, one.at, one.row, wide / _shots.config.thud_sheet.radius)
	_shots.shot_moved.emit(one.at, wide, 0.0, one.attack)
	trace.outward = outward
	if one.tail > 0.0:
		one.steps.append(Vector3(one.at.x, one.floor_y, one.at.y))
	if volley.shot.jumps > 0:
		# Da qui salta sugli altri.
		var far: float = volley.shot.jump_range * volley.reach
		var next: Vector2 = _shots.fresh_foe(one.at, piece.angle, far, one.number, one.stops)
		if not next.is_finite():
			next = _shots.fresh_foe(one.at, piece.angle + PI, far, one.number, one.stops)
		if not next.is_finite() and one.plan.is_empty():
			return false
		_shots.set_out(one, (next - one.at).angle() if next.is_finite() else piece.angle, piece.angle)
		return true
	if one.road.next_piece() == null:
		return false
	one.road.next_from(one.at, one.road.next_piece().angle)
	one.direction = Vector2.from_angle(piece.angle)
	one.asked_home = one.home
	one.asked_swell = 0.0
	return true


# Due colpi legati che non fanno altro strada: il picciolo resta teso un attimo fra dove sono caduti.
func _tie(one: FruitShots.Shot) -> void:
	if one.road.next_piece() != null:
		return
	for stem: FruitShots.Stem in _shots.stems():
		if stem.holds() and (stem.one == one or stem.other == one):
			_shots.pin_stem(stem, stem.one.road.piece().start, stem.other.road.piece().start)


# --- Cosa si vede -------------------------------------------------------------------

func _share(one: FruitShots.Shot) -> float:
	return clampf(1.0 - one.road.left(one.travelled) / one.road.piece().length, 0.0, 1.0)


## Quanto è alto adesso.
func height_of(one: FruitShots.Shot) -> float:
	return _shots.config.drop_height * (1.0 - pow(_share(one), 1.6))


## Quanto è larga la sua ombra.
func shade_of(one: FruitShots.Shot) -> float:
	var wide: float = width_of(one.volley, one.volley.shot.radius)
	return wide * lerpf(SHADE_FROM, 0.55, _share(one))


func begin() -> void:
	_shaded = 0


func draw_fall(one: FruitShots.Shot, frame: float) -> void:
	var share: float = _share(one)
	var at: Vector2 = one.at
	_shade(at, shade_of(one), lerpf(DENSITY.x, DENSITY.y, share))
	var sheet: VfxSheet = one.volley.shot.sheet
	var grow: float = clampf(one.radius / one.volley.shot.drawn_radius, 0.6, _shots.config.size_most)
	if sheet.flat:
		# Un anello: il suo fotogramma largo quanto dove cadrà.
		var wide: float = width_of(one.volley, one.volley.shot.radius)
		frame = clampi(roundi(wide / sheet.radius) - 1, 0, sheet.frame_count - 1)
		grow = wide / (sheet.radius * (frame + 1.0))
	var high: float = GroundShapes.HEIGHT + height_of(one)
	_shots.draw_falling(_shots.config.drop_sheet, sheet, TerrainData.ground(_shots.terrain, at, high), high, clampf(grow, 0.8, 1.8), grow, frame, one.row, one.tail > 0.0)


## La colonna di un raggio dal cielo, accesa da age secondi.
func draw_column(at: Vector2, wide: float, age: float, row: int) -> void:
	_shade(at, wide, 0.3)
	_shots.draw_standing(_shots.config.column_sheet, at, age, row, minf(wide / _shots.config.column_sheet.radius, COLUMN_MOST))


func finish() -> void:
	_shades.visible_instance_count = _shaded
	if _shaded > 0:
		_shades.buffer = _buffer


func _shade(at: Vector2, wide: float, density: float) -> void:
	if _shaded >= SHADES:
		return
	var b: int = _shaded * STRIDE
	_shaded += 1
	# Il quadrato sta in piedi: qui si stende (x a destra, y verso nord, z in su).
	_buffer[b] = wide * 2.0
	_buffer[b + 1] = 0.0
	_buffer[b + 2] = 0.0
	_buffer[b + 3] = at.x
	_buffer[b + 4] = 0.0
	_buffer[b + 5] = 0.0
	_buffer[b + 6] = 1.0
	_buffer[b + 7] = GroundShapes.HEIGHT + (GroundShapes.HILL_LIFT if _shots.terrain != null else 0.0)
	_buffer[b + 8] = 0.0
	_buffer[b + 9] = -wide * 2.0
	_buffer[b + 10] = 0.0
	_buffer[b + 11] = at.y
	_buffer[b + 12] = wide * 2.0 * PIXELS
	_buffer[b + 13] = wide * 2.0 * PIXELS
	_buffer[b + 14] = density
	_buffer[b + 15] = 1.0
