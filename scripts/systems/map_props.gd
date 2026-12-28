class_name MapProps
extends Node3D
## Gli oggetti disegnati della mappa: ciuffi secchi, steli, sterpi, rami, ossa
## (docs/PIANO_MAPPE.md, sezione 5). Solo decorazione: stanno bassi ai piedi delle
## creature e non fermano nessuno. I disegni li fa il forno delle mappe
## (tools/map_props.py) su un foglio a caselle; dove sta ognuno è scritto in
## MapLook. Qui si mettono in piedi: riquadri girati come la camera (mai
## billboard: on_tilt_changed e on_turn_changed vanno collegati ai suoi segnali),
## tutti in un solo MultiMesh, coi piedi sul terreno. Lo stesso MultiMesh,
## disegnato una seconda volta, fa le loro ombre a terra. L'atmosfera e l'orologio
## del gioco (per il vento) arrivano dai segnali di MapTerrain. Solo disegno.

@export var map: MapData
## Solo per l'inclinazione con cui si parte: poi arrivano i segnali della camera.
@export var camera_config: CameraConfig
## Da che parte cadono le ombre: come quelle degli sprite.
@export var sprite_shade: SpriteShadeConfig

## In quante strisce è diviso ogni riquadro, di lato e in altezza: così la base
## segue il terreno e l'ombra ci si stende sopra.
const QUAD_COLUMNS: int = 4
const QUAD_ROWS: int = 2

var _multimesh: MultiMesh
var _material: ShaderMaterial
var _shadow_material: ShaderMaterial
var _tilt: float = 0.0
var _turn: float = 0.0
# Dove sta ogni riquadro (i piedi e come è girato) e quanto è grande: quello che
# è stato dato al MultiMesh.
var _places: Array[Transform3D] = []
var _quads: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	if (map == null or map.shape == null or map.look == null or camera_config == null
			or sprite_shade == null or map.look.prop_sheet == null
			or map.look.prop_material == null or map.look.prop_shadow_material == null):
		push_error("MapProps: mancano la mappa, il foglio degli oggetti, i loro materiali, la camera o le ombre.")
		return
	_tilt = camera_config.tilt_degrees
	# Copie dei materiali: i colori dell'atmosfera non toccano i file dei dati.
	_material = map.look.prop_material.duplicate()
	_shadow_material = map.look.prop_shadow_material.duplicate()
	_apply_map()
	_build()


## Da collegare al segnale tilt_changed della camera.
func on_tilt_changed(tilt_degrees: float) -> void:
	_tilt = tilt_degrees
	_stand_up()


## Da collegare al segnale turn_changed della camera.
func on_turn_changed(turn_degrees: float) -> void:
	_turn = turn_degrees
	_stand_up()


## Da collegare al segnale mood_shown di MapTerrain: la luce che tinge gli oggetti.
func on_mood_shown(mood: MapMood) -> void:
	if _material == null or mood == null:
		return
	_material.set_shader_parameter(&"light_color", mood.light_color)
	_material.set_shader_parameter(&"mid_color", mood.mid_color)
	_material.set_shader_parameter(&"shade_color", mood.shade_color)
	_material.set_shader_parameter(&"fog_color", mood.fog_color)
	for material: ShaderMaterial in [_material, _shadow_material]:
		material.set_shader_parameter(&"fog_density", mood.fog_density)


## Da collegare al segnale grass_parted della scena dell'evoluzione: gli oggetti si aprono davanti a chi evolve.
func on_grass_parted(at: Vector2, way: Vector2, radius: float, amount: float) -> void:
	for material: ShaderMaterial in [_material, _shadow_material]:
		if material != null:
			material.set_shader_parameter(&"parted", Vector4(at.x, at.y, radius, amount))
			material.set_shader_parameter(&"parted_way", way)


## Da collegare al segnale water_time_changed di MapTerrain: il vento va col tempo
## del gioco, come l'acqua (in Focus rallenta, a gioco fermo si ferma).
func on_water_time_changed(seconds: float, period: float) -> void:
	if _material == null or period <= 0.0:
		return
	for material: ShaderMaterial in [_material, _shadow_material]:
		material.set_shader_parameter(&"sway_turn", seconds / period)


func tilt_degrees() -> float:
	return _tilt


func turn_degrees() -> float:
	return _turn


## Per le prove: quanti riquadri sono in piedi.
func prop_count() -> int:
	return _multimesh.instance_count if _multimesh != null else 0


## Dove sta e come è girato il riquadro numero `index`, nel mondo. L'origine sono i piedi.
func prop_transform(index: int) -> Transform3D:
	return _places[index]


## Quanto è grande il riquadro numero `index` (largo, alto, in unità).
func prop_quad(index: int) -> Vector2:
	return _quads[index]


## Per le prove: lo stesso di prop_transform, riletto dal MultiMesh che si disegna.
## Senza schermo (--headless) il MultiMesh non tiene niente: lì non dice nulla.
func drawn_transform(index: int) -> Transform3D:
	return global_transform * _multimesh.get_instance_transform(index)


## Per le prove: il materiale con cui si disegnano gli oggetti (o, con `shadow`, le
## loro ombre), con tutto quello che lo shader riceve: il foglio, l'immagine delle
## quote del terreno, i colori dell'atmosfera.
func drawn_material(shadow: bool = false) -> ShaderMaterial:
	return _shadow_material if shadow else _material


## Per le prove: lo stesso di prop_quad, riletto dal MultiMesh che si disegna.
func drawn_quad(index: int) -> Vector2:
	var shape: Color = _multimesh.get_instance_custom_data(index)
	return Vector2(shape.b, shape.a)


# Quello che gli shader devono sapere della mappa, e che non cambia con l'atmosfera.
func _apply_map() -> void:
	var area: Rect2 = map.shape.rect
	var rect := Vector4(area.position.x, area.position.y, area.size.x, area.size.y)
	var ground: Texture2D = _ground_texture()
	for material: ShaderMaterial in [_material, _shadow_material]:
		material.set_shader_parameter(&"sheet", map.look.prop_sheet)
		material.set_shader_parameter(&"sheet_cells", Vector2(map.look.prop_cells))
		material.set_shader_parameter(&"ground_map", ground)
		material.set_shader_parameter(&"light_map", map.look.light_image)
		material.set_shader_parameter(&"map_rect", rect)
	# Il vento muove anche l'ombra: gli stessi numeri dell'oggetto.
	for wind: StringName in [&"sway_reach", &"sway_tall", &"sway_beats", &"sway_wind"]:
		_shadow_material.set_shader_parameter(wind, _material.get_shader_parameter(wind))
	_shadow_material.set_shader_parameter(&"shadow_reach", sprite_shade.shadow_reach)
	_shadow_material.set_shader_parameter(&"shadow_color", sprite_shade.shadow_color)
	_shadow_material.set_shader_parameter(&"ground_height", sprite_shade.ground_height)


# Le quote del terreno come immagine, un punto per altezza: lo shader ci legge
# dove appoggiare la base di ogni riquadro e dove stendere la sua ombra.
func _ground_texture() -> Texture2D:
	var size: Vector2i = map.shape.grid_size()
	var image: Image = Image.create_from_data(size.x, size.y, false, Image.FORMAT_RF,
			map.shape.heights().to_byte_array())
	# A 16 bit: così la scheda video la sa leggere sfumata dappertutto.
	image.convert(Image.FORMAT_RH)
	return ImageTexture.create_from_image(image)


func _build() -> void:
	_multimesh = MultiMesh.new()
	_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_multimesh.use_custom_data = true
	_multimesh.use_colors = true
	_multimesh.mesh = _quad_mesh()
	_multimesh.instance_count = map.look.prop_count()
	_places.resize(map.look.prop_count())
	for i: int in map.look.prop_count():
		var cell: int = map.look.prop_cell(i)
		var quad: Vector2 = map.look.prop_quad(i)
		_quads.append(quad)
		# La casella del foglio (colonna, riga) e il riquadro (largo, alto).
		_multimesh.set_instance_custom_data(i, Color(cell % map.look.prop_cells.x, cell / map.look.prop_cells.x,
				quad.x, quad.y))
		# Specchiato, e quanto lo muove il vento.
		_multimesh.set_instance_color(i, Color(1.0 if map.look.prop_mirrored(i) else 0.0,
				map.look.prop_cell_sway[cell] if cell < map.look.prop_cell_sway.size() else 0.0, 0.0))
	_stand_up()
	# Gli shader spostano i vertici: il riquadro per decidere se disegnarli è tutta la mappa.
	var shape: MapShape = map.shape
	var bounds := AABB(Vector3(shape.rect.position.x, shape.height_min, shape.rect.position.y),
			Vector3(shape.rect.size.x, shape.height_max - shape.height_min + 1.0, shape.rect.size.y))
	_add_instance("Props", _material, bounds)
	_add_instance("PropShadows", _shadow_material, bounds)


func _add_instance(node_name: String, material: ShaderMaterial, bounds: AABB) -> void:
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = _multimesh
	instance.material_override = material
	instance.custom_aabb = bounds
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


# Mette ogni riquadro coi piedi sul terreno, girato come la camera.
func _stand_up() -> void:
	if _multimesh == null:
		return
	var basis: Basis = CameraConfig.sprite_basis(_tilt, _turn)
	var to_local: Transform3D = global_transform.affine_inverse()
	for i: int in map.look.prop_count():
		var spot: Vector2 = map.look.prop_spot(i)
		_places[i] = Transform3D(basis, Vector3(spot.x, map.shape.height_at(spot), spot.y))
		_multimesh.set_instance_transform(i, to_local * _places[i])


# Un riquadro largo 1 e alto 1 coi piedi nell'origine, diviso in strisce: lo shader
# gli dà la sua grandezza vera.
func _quad_mesh() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for row: int in QUAD_ROWS + 1:
		for column: int in QUAD_COLUMNS + 1:
			var across: float = float(column) / QUAD_COLUMNS
			var up: float = float(row) / QUAD_ROWS
			vertices.append(Vector3(across - 0.5, up, 0.0))
			uvs.append(Vector2(across, 1.0 - up))
	for row: int in QUAD_ROWS:
		for column: int in QUAD_COLUMNS:
			var corner: int = row * (QUAD_COLUMNS + 1) + column
			var above: int = corner + QUAD_COLUMNS + 1
			indices.append_array([corner, above, above + 1, corner, above + 1, corner + 1])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
