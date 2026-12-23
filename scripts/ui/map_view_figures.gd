class_name MapViewFigures
extends Node3D
## Le figure di prova della vetrina della mappa (map_view_test.gd): tre mostri, il
## domatore e una dozzina di sagome viola per dare la misura dell'orda, attorno al
## punto guardato e coi piedi sul terreno. Riquadri girati come la camera, mai
## billboard. Non sono il gioco: niente sistemi, e niente ombra della partita (quella
## presume il terreno piatto, arriva col passo M2): al suo posto una macchia scura
## sotto i piedi. Nessuna finisce nell'acqua, nella roccia o oltre il bordo: chi ci
## cadrebbe va nel posto libero più vicino.
## Chi è coperto da terreno, rocce o oggetti della mappa si vede lì come sagoma piatta:
## chiara domatore e mostri, viola l'orda (docs/PIANO_CANYON.md, sezione 4a). Una figura
## davanti a un'altra non la fa comparire. Senza l'aspetto della mappa (map.look), niente
## sagome.

@export var map: MapData
## I mostri: quale linea, quale stadio (0 = il primo) e dove, rispetto al domatore (x, z).
@export var monster_lines: Array[MonsterData] = []
@export var monster_stages: PackedInt32Array = PackedInt32Array()
@export var monster_spots: PackedVector2Array = PackedVector2Array()
## Il domatore: la capsula segnaposto della partita (scenes/tamer.tscn).
@export var tamer_height: float = 1.6
@export var tamer_radius: float = 0.4
@export var tamer_color: Color = Color.WHITE
## L'orda: quali nemici (a turno) e dove, rispetto al domatore. La tinta viene dai
## toni della corruzione: quale, dal più scuro.
@export var horde_kinds: Array[EnemyData] = []
@export var horde_spots: PackedVector2Array = PackedVector2Array()
@export var corruption: CorruptionConfig
@export var horde_tone: int = 0
@export var flat_shader: Shader
## Le sagome di chi è coperto (shaders/map_silhouette.gdshader): colori e copertura
## vengono dalla mappa (MapLook).
@export var silhouette_shader: Shader
## La macchia sotto i piedi: il colore è quello delle ombre degli sprite; quanto è
## larga rispetto alla figura, quanto è schiacciata, e di quanto sta dietro i piedi (in
## quota della sua profondità: le zampe di dietro sono disegnate più in alto).
@export var sprite_shade: SpriteShadeConfig
@export var blot_width: float = 0.62
@export var blot_depth: float = 0.45
@export var blot_back: float = 0.3
## Quanto ogni figura sta lontana da roccia e bordo, dall'acqua, e dalle altre (unità).
@export var rock_room: float = 1.2
@export var water_room: float = 0.3
@export var figure_room: float = 1.8
## Quanto in fretta torna al suo posto chi si è dovuto spostare (come transition_speed
## della camera).
@export var catch_up_speed: float = 6.0

## La ricerca del posto libero: anelli sempre più larghi attorno a quello voluto.
const RING_STEP: float = 0.5
const RING_SPOTS: int = 16
const RING_MOST: int = 80
## La macchia è un disco sottile: si vede solo la faccia di sopra.
const BLOT_THICK: float = 0.01
const MASK_COLOR: Color = Color(1.0, 0.0, 1.0)
## Le sagome si disegnano dopo acqua e macchie; prima quelle di domatore e mostri, che
## dove ce n'è più di una restano sopra quelle dell'orda.
const ALLY_SILHOUETTE_PRIORITY: int = 1
const ENEMY_SILHOUETTE_PRIORITY: int = 2

# Prima i mostri, poi il domatore, poi l'orda. L'origine di ognuna sono i piedi.
var _figures: Array[Node3D] = []
var _blots: Array[MeshInstance3D] = []
var _spots: PackedVector2Array = PackedVector2Array()  # dove vorrebbero stare
var _shown: PackedVector2Array = PackedVector2Array()  # quanto distano ora dal punto guardato
var _faces_right: Dictionary[Node3D, bool] = {}  # com'è disegnato lo sprite, prima di specchiarlo
# Per ogni figura: com'è disegnata di solito, la maschera delle prove, e la sagoma di
# quando è coperta (null se la mappa non ne ha).
var _looks: Array[ShaderMaterial] = []
var _masks: Array[ShaderMaterial] = []
var _silhouettes: Array[ShaderMaterial] = []
var _silhouettes_on: bool = true
var _spot: Vector2 = Vector2.ZERO  # il punto guardato
var _tilt: float = 0.0
var _turn: float = 0.0
# Dove si può stare: dentro questa linea, fuori da queste forme.
var _inside: PackedVector2Array = PackedVector2Array()
var _rocks: Array[PackedVector2Array] = []
var _waters: Array[PackedVector2Array] = []


func _ready() -> void:
	if (map == null or map.shape == null or corruption == null or flat_shader == null
			or sprite_shade == null):
		push_error("MapViewFigures: mancano la mappa, i toni dell'orda, lo shader o le ombre.")
		return
	_read_room()
	for i: int in monster_lines.size():
		var stage: StageData = monster_lines[i].stages[monster_stages[i]]
		_add_sprite(stage.sprite, stage.sprite_size, stage.sprite_faces_right, monster_spots[i],
				_flat_material(stage.sprite, Color.WHITE, 0.0), true)
	_add_tamer()
	for i: int in horde_spots.size():
		var enemy: EnemyData = horde_kinds[i % horde_kinds.size()]
		var texture: Texture2D = enemy.draw_sprite()
		_add_sprite(texture, enemy.sprite_size, enemy.draws_facing_right(), horde_spots[i],
				_flat_material(texture, corruption.horde_tones[horde_tone]), false)


func monsters() -> Array[Node3D]:
	return _figures.slice(0, monster_lines.size())


func tamers() -> Array[Node3D]:
	return _figures.slice(monster_lines.size(), monster_lines.size() + 1)


func horde() -> Array[Node3D]:
	return _figures.slice(monster_lines.size() + 1)


## Per le prove: se la figura (mostro, o sagoma dell'orda) guarda verso la destra dello schermo.
func looks_right(figure: Node3D) -> bool:
	var sprite: Sprite3D = figure.get_child(0)
	return _faces_right[figure] != sprite.flip_h


## Mette tutte le figure attorno a un punto (x, z), subito.
func place_at(spot: Vector2) -> void:
	_shown = _offsets_for(spot)
	_stand(spot)


## Come place_at, ma chi deve spostarsi per un ostacolo ci arriva piano (secondi veri).
func follow(spot: Vector2, delta: float) -> void:
	var wanted: PackedVector2Array = _offsets_for(spot)
	var share: float = 1.0 - exp(-catch_up_speed * delta)
	for i: int in mini(wanted.size(), _shown.size()):
		_shown[i] = _shown[i].lerp(wanted[i], share)
	_stand(spot)


## Da collegare al segnale tilt_changed della camera.
func on_tilt_changed(tilt_degrees: float) -> void:
	_tilt = tilt_degrees
	_turn_all()


## Da collegare al segnale turn_changed della camera.
func on_turn_changed(turn_degrees: float) -> void:
	_turn = turn_degrees
	_turn_all()


## Per le prove: solo i mostri, senza le macchie sotto i piedi.
func show_monsters_only(on: bool) -> void:
	if on:
		show_only(monsters())
	else:
		show_all()


## Per le prove: solo queste figure, senza le macchie sotto i piedi.
func show_only(shown: Array[Node3D]) -> void:
	for i: int in _figures.size():
		_figures[i].visible = _figures[i] in shown
		_blots[i].visible = false


## Di nuovo tutte, con le loro macchie.
func show_all() -> void:
	for i: int in _figures.size():
		_figures[i].visible = true
		_blots[i].visible = true


## Per le prove: le figure di un colore solo, per trovare i loro pixel.
func show_as_mask(on: bool) -> void:
	for i: int in _figures.size():
		_body(i).material_override = _masks[i] if on else _looks[i]


## Per le prove: mette i piedi di una figura in un punto (x, z). Ci resta finché non si
## sposta il punto guardato.
func stand_at(figure: Node3D, spot: Vector2) -> void:
	_shown[_figures.find(figure)] = spot - _spot
	_stand(_spot)


## Accende e spegne le sagome di chi è coperto.
func show_silhouettes(on: bool) -> void:
	_silhouettes_on = on
	for i: int in _figures.size():
		_body(i).material_overlay = _silhouettes[i] if on else null


func silhouettes_shown() -> bool:
	return _silhouettes_on


func _add_sprite(texture: Texture2D, size: float, faces_right: bool, spot: Vector2,
		look: ShaderMaterial, ally: bool) -> void:
	var sprite := Sprite3D.new()
	sprite.texture = texture
	sprite.pixel_size = size / texture.get_height()
	sprite.offset = Vector2(0.0, texture.get_height() * 0.5)
	# Come in scenes/monster.tscn.
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_figure(sprite, size * blot_width, spot, look, texture, ally)
	_faces_right[_figures[-1]] = faces_right


func _add_tamer() -> void:
	var shape := CapsuleMesh.new()
	shape.height = tamer_height
	shape.radius = tamer_radius
	var body := MeshInstance3D.new()
	body.mesh = shape
	body.position = Vector3(0.0, tamer_height * 0.5, 0.0)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_figure(body, tamer_radius * 2.0, Vector2.ZERO, _flat_material(null, tamer_color), null, true)


# `look` è il materiale con cui si disegna, `texture` il suo disegno (null = senza: la
# capsula); `ally` dice di che colore è la sagoma di quando è coperta.
func _add_figure(body: GeometryInstance3D, blot_size: float, spot: Vector2, look: ShaderMaterial,
		texture: Texture2D, ally: bool) -> void:
	var figure := Node3D.new()
	body.material_override = look
	figure.add_child(body)
	add_child(figure)
	_figures.append(figure)
	_spots.append(spot)
	_looks.append(look)
	_masks.append(_flat_material(texture, MASK_COLOR))
	_silhouettes.append(_silhouette_material(texture, ally))
	body.material_overlay = _silhouettes[-1] if _silhouettes_on else null
	var disc := CylinderMesh.new()
	disc.top_radius = blot_size * 0.5
	disc.bottom_radius = disc.top_radius
	disc.height = BLOT_THICK
	disc.rings = 0
	disc.cap_bottom = false
	var blot := MeshInstance3D.new()
	blot.mesh = disc
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = sprite_shade.shadow_color
	blot.material_override = material
	blot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(blot)
	_blots.append(blot)


# Il materiale di una figura: `flat` dice quanto è del colore solo (1) o del suo disegno (0).
func _flat_material(texture: Texture2D, color: Color, flat: float = 1.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = flat_shader
	material.set_shader_parameter(&"sprite", texture)
	material.set_shader_parameter(&"flat_color", color)
	material.set_shader_parameter(&"flat_share", flat)
	return material


# La sagoma di una figura coperta, o null se la mappa non ne ha.
func _silhouette_material(texture: Texture2D, ally: bool) -> ShaderMaterial:
	if map.look == null or silhouette_shader == null:
		return null
	var material := ShaderMaterial.new()
	material.shader = silhouette_shader
	material.render_priority = ALLY_SILHOUETTE_PRIORITY if ally else ENEMY_SILHOUETTE_PRIORITY
	material.set_shader_parameter(&"sprite", texture)
	material.set_shader_parameter(&"flat_color", Color(
			map.look.silhouette_ally if ally else map.look.silhouette_enemy, map.look.silhouette_alpha))
	material.set_shader_parameter(&"margin", map.look.silhouette_margin)
	return material


func _body(index: int) -> GeometryInstance3D:
	return _figures[index].get_child(0)


# Mette ogni figura dove deve stare adesso, coi piedi sul terreno, e la sua macchia
# stesa sulla pendenza che c'è lì.
func _stand(spot: Vector2) -> void:
	_spot = spot
	# La macchia è larga da destra a sinistra dello schermo, e schiacciata in profondità.
	var right: Vector2 = CameraConfig.turn_ground(Vector2.RIGHT, _turn)
	var near: Vector2 = CameraConfig.turn_ground(Vector2.DOWN, _turn)
	for i: int in _figures.size():
		var feet: Vector2 = spot + _shown[i]
		_figures[i].global_position = Vector3(feet.x, map.shape.height_at(feet), feet.y)
		var depth: float = (_blots[i].mesh as CylinderMesh).top_radius * blot_depth
		var middle: Vector2 = feet - near * depth * blot_back
		_blots[i].global_transform = Transform3D(_along_ground(middle, right), Vector3.UP,
				_along_ground(middle, near) * blot_depth,
				Vector3(middle.x, map.shape.height_at(middle) + sprite_shade.ground_height, middle.y))
	_mirror(right)


# Come nella partita ci si specchia rispetto alla destra dello schermo, non alla x del
# mondo: i mostri guardano verso fuori, dove sta l'orda, e l'orda verso il domatore.
func _mirror(right: Vector2) -> void:
	var tamer: int = monster_lines.size()
	for i: int in _figures.size():
		if i == tamer:
			continue
		var side: float = (_shown[i] - _shown[tamer]).dot(right)
		var look_right: bool = side > 0.0 if i < tamer else side < 0.0
		(_figures[i].get_child(0) as Sprite3D).flip_h = _faces_right[_figures[i]] != look_right


# Un passo lungo 1 sulla pianta in una direzione, con quanto sale lì il terreno.
func _along_ground(spot: Vector2, direction: Vector2) -> Vector3:
	var reach: float = map.shape.cell
	var rise: float = (map.shape.height_at(spot + direction * reach)
			- map.shape.height_at(spot - direction * reach)) / (reach * 2.0)
	return Vector3(direction.x, rise, direction.y)


func _turn_all() -> void:
	var basis: Basis = CameraConfig.sprite_basis(_tilt, _turn)
	for figure: Node3D in _figures:
		figure.global_basis = basis
	if not _shown.is_empty():
		_stand(_spot)


# Quanto ogni figura deve stare lontana dal punto guardato: il domatore nel posto libero
# più vicino, gli altri attorno a lui, ognuno nel posto libero più vicino al suo.
func _offsets_for(spot: Vector2) -> PackedVector2Array:
	var offsets: PackedVector2Array = PackedVector2Array()
	offsets.resize(_figures.size())
	var taken := PackedVector2Array()
	var tamer: int = monster_lines.size()
	var center: Vector2 = _free_spot(spot, taken)
	taken.append(center)
	offsets[tamer] = center - spot
	for i: int in _figures.size():
		if i != tamer:
			var free: Vector2 = _free_spot(center + _spots[i], taken)
			taken.append(free)
			offsets[i] = free - spot
	return offsets


func _free_spot(wanted: Vector2, taken: PackedVector2Array) -> Vector2:
	for ring: int in RING_MOST:
		for step: int in (RING_SPOTS if ring > 0 else 1):
			var spot: Vector2 = wanted + Vector2.from_angle(TAU * step / RING_SPOTS) * ring * RING_STEP
			if _is_free(spot, taken):
				return spot
	return wanted


func _is_free(spot: Vector2, taken: PackedVector2Array) -> bool:
	for other: Vector2 in taken:
		if spot.distance_squared_to(other) < figure_room * figure_room:
			return false
	if not Geometry2D.is_point_in_polygon(spot, _inside):
		return false
	for rock: PackedVector2Array in _rocks:
		if Geometry2D.is_point_in_polygon(spot, rock):
			return false
	for ford: Vector2 in map.shape.fords:
		if spot.distance_to(ford) <= map.shape.ford_width * 0.5 - water_room:
			return true
	for water: PackedVector2Array in _waters:
		if Geometry2D.is_point_in_polygon(spot, water):
			return false
	return true


# Le forme degli ostacoli, già allargate dello spazio che ogni figura si tiene.
func _read_room() -> void:
	for obstacle: MapObstacle in map.shape.obstacles:
		if obstacle.kind == MapObstacle.Kind.BORDER:
			_inside = Geometry2D.offset_polygon(obstacle.points, -obstacle.radius - rock_room)[0]
		elif obstacle.kind == MapObstacle.Kind.ROCK:
			_rocks.append_array(Geometry2D.offset_polyline(obstacle.points, obstacle.radius + rock_room,
					Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND))
		else:
			_waters.append_array(Geometry2D.offset_polyline(obstacle.points, obstacle.radius + water_room,
					Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND))
