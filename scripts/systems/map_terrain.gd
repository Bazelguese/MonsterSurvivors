class_name MapTerrain
extends Node3D
## Il terreno della mappa (docs/PIANO_MAPPE.md): lo costruisce dalle altezze di
## MapData, a pezzi (così quello che è fuori schermo non si disegna), fitto dove
## si gioca e più rado lontano dal campo, cucendo i pezzi di passo diverso
## perché non restino fessure. Nessuna luce di Godot: lo shader
## (shaders/map_terrain.gdshader) colora da solo coi tre toni dell'atmosfera, dalla
## luce cotta dal forno, dalla direzione del sole e dal rilievo, che riceve
## come immagine. Con lo stesso shader disegna le rocce, ferme al loro posto: un
## MultiMesh per forma. L'acqua è un nastro steso nel letto del torrente, con uno
## shader suo (shaders/map_water.gdshader) che va col tempo del gioco: a MapTerrain lo
## dice on_sim_speed_changed, da collegare al sistema Tempo. Solo disegno.

## Cambia quando cambia l'atmosfera (indice in map.look.moods).
signal mood_changed(index: int)
## Ogni volta che la mappa prende i colori di un'atmosfera, anche una fuori da
## map.look.moods: chi disegna altro sulla mappa (gli oggetti di MapProps) li prende da qui.
signal mood_shown(mood: MapMood)
## A ogni passo dell'orologio dell'acqua: i secondi di gioco, dentro [0, period).
## È il tempo del gioco per tutto ciò che si muove sulla mappa.
signal water_time_changed(seconds: float, period: float)

@export var map: MapData
## Da dove viene il sole: la stessa direzione delle ombre degli sprite.
@export var sprite_shade: SpriteShadeConfig

## Quanti guadi conosce lo shader dell'acqua.
const MAX_FORDS: int = 4
## Il passo più largo di un pezzo: i lati dei pezzi devono esserne multipli.
const COARSEST_STEP: int = 4

@onready var _environment: WorldEnvironment = $WorldEnvironment

# Il materiale della mappa, in una copia sua: i colori dell'atmosfera e le
# immagini che ci mette non toccano il file dei dati.
var _material: ShaderMaterial
# Lo stesso, per le rocce: qui lo shader guarda la forma e non il rilievo.
var _rock_material: ShaderMaterial
var _water_material: ShaderMaterial
var _water: MeshInstance3D
var _rocks: Array[MultiMeshInstance3D] = []
# I secondi di gioco che l'acqua ha visto, dentro [0, periodo del disegno).
var _water_time: float = 0.0
var _sim_speed: float = 1.0
var _chunks: Array[MeshInstance3D] = []
var _vertex_counts: PackedInt32Array = PackedInt32Array()
var _triangles: int = 0
# Usati solo mentre si costruisce.
var _heights: PackedFloat32Array = PackedFloat32Array()
var _grid: Vector2i = Vector2i.ZERO
var _steps: PackedInt32Array = PackedInt32Array()
var _chunk_grid: Vector2i = Vector2i.ZERO
# Il contorno del campo: il bordo della mappa, se c'è.
var _border: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	if (map == null or map.shape == null or map.look == null or map.look.terrain_material == null
			or sprite_shade == null):
		push_error("MapTerrain: mancano la mappa, il suo materiale o la direzione del sole.")
		return
	_material = map.look.terrain_material.duplicate()
	_apply_map()
	_build()
	# Dopo il terreno: la copia si porta dietro tutto quello che lo shader sa già.
	_rock_material = _material.duplicate()
	_rock_material.set_shader_parameter(&"mesh_normals", true)
	_add_rocks()
	_add_water()
	if not map.look.moods.is_empty():
		apply_mood(clampi(map.look.default_mood, 0, map.look.moods.size() - 1))


func _process(delta: float) -> void:
	if _sim_speed > 0.0:
		set_water_time(_water_time + delta * _sim_speed)


## Da collegare al segnale sim_speed_changed del sistema Tempo: in Focus l'acqua
## rallenta, a gioco fermo si ferma.
func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## I secondi di gioco che l'acqua ha visto, dentro [0, water_period()).
func water_time() -> float:
	return _water_time


## Dopo quanti secondi di gioco il disegno dell'acqua si ripete uguale (0: niente acqua).
func water_period() -> float:
	return _water_material.get_shader_parameter(&"period") if _water_material != null else 0.0


## Porta l'acqua a un certo momento. Oltre il periodo si riparte da zero.
func set_water_time(seconds: float) -> void:
	if water_period() <= 0.0:
		return
	_water_time = fposmod(seconds, water_period())
	_water_material.set_shader_parameter(&"water_clock", _water_time)
	water_time_changed.emit(_water_time, water_period())


## Per le prove: i vertici del nastro dell'acqua, in coordinate del mondo.
func water_vertices() -> PackedVector3Array:
	if _water == null:
		return PackedVector3Array()
	return _water.global_transform * (_water.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			as PackedVector3Array)


## Passa all'atmosfera numero `index` di map.look.moods.
func apply_mood(index: int) -> void:
	if map == null or map.look == null or index < 0 or index >= map.look.moods.size():
		push_error("MapTerrain: l'atmosfera %d non c'è." % index)
		return
	show_mood(map.look.moods[index])
	mood_changed.emit(index)


## Colora terreno e rocce con un'atmosfera qualsiasi, anche fuori da map.look.moods (le
## prove ne usano una col fondo di un colore impossibile). Non manda mood_changed.
func show_mood(mood: MapMood) -> void:
	if _rock_material == null or mood == null:
		return
	mood_shown.emit(mood)
	for material: ShaderMaterial in [_material, _rock_material]:
		material.set_shader_parameter(&"light_color", mood.light_color)
		material.set_shader_parameter(&"mid_color", mood.mid_color)
		material.set_shader_parameter(&"shade_color", mood.shade_color)
		material.set_shader_parameter(&"rim_color", mood.rim_color)
		material.set_shader_parameter(&"fog_color", mood.fog_color)
		material.set_shader_parameter(&"fog_density", mood.fog_density)
	if _water_material != null:
		_water_material.set_shader_parameter(&"water_color", mood.water_color)
		_water_material.set_shader_parameter(&"deep_color", mood.water_deep_color)
		_water_material.set_shader_parameter(&"foam_color", mood.water_foam_color)
		_water_material.set_shader_parameter(&"fog_color", mood.fog_color)
		_water_material.set_shader_parameter(&"fog_density", mood.fog_density)
	_environment.environment.background_color = mood.sky_color


## Per le prove: disegna tutte le rocce con un altro materiale (null = di nuovo il loro).
func show_rocks_as(material: Material) -> void:
	for rocks: MultiMeshInstance3D in _rocks:
		rocks.material_override = material if material != null else _rock_material


## Quanti triangoli ha tutto il terreno.
func triangle_count() -> int:
	return _triangles


## Per le prove: `count` vertici del terreno, presi a intervalli regolari fra
## tutti i pezzi, in coordinate del mondo. Letti dalle forme già costruite.
func sample_vertices(count: int) -> PackedVector3Array:
	var total: int = 0
	for vertices: int in _vertex_counts:
		total += vertices
	var samples := PackedVector3Array()
	if total == 0 or count <= 0:
		return samples
	var chunk: int = 0
	var first: int = 0  # il posto, nel conto generale, del primo vertice del pezzo
	var vertices: PackedVector3Array = _chunk_vertices(0)
	for i: int in count:
		var wanted: int = int(float(i) * total / count)
		while wanted >= first + _vertex_counts[chunk]:
			first += _vertex_counts[chunk]
			chunk += 1
			vertices = _chunk_vertices(chunk)
		if wanted - first < vertices.size():
			samples.append(_chunks[chunk].global_transform * vertices[wanted - first])
	return samples


func _chunk_vertices(chunk: int) -> PackedVector3Array:
	return _chunks[chunk].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


# Quello che lo shader deve sapere della mappa, e che non cambia con l'atmosfera.
func _apply_map() -> void:
	_material.set_shader_parameter(&"light_map", _smooth_texture(map.look.light_image))
	_material.set_shader_parameter(&"mask_map", _smooth_texture(map.look.mask_image))
	_material.set_shader_parameter(&"map_rect", Vector4(map.shape.rect.position.x, map.shape.rect.position.y,
			map.shape.rect.size.x, map.shape.rect.size.y))
	# L'ombra cade verso shadow_reach: il sole sta dalla parte opposta, e tanto
	# più alto quanto più l'ombra è corta.
	var reach: Vector2 = sprite_shade.shadow_reach
	_material.set_shader_parameter(&"sun_direction", Vector3(-reach.x, 1.0, -reach.y).normalized())


# Un'immagine della mappa in virgola mobile. I suoi confini lo shader li
# taglia a metà: se la scheda video la sfumasse fra un punto e l'altro coi 256
# gradini di un'immagine normale, il taglio verrebbe a dentini.
func _smooth_texture(texture: Texture2D) -> Texture2D:
	var image: Image = texture.get_image() if texture != null else null
	if image == null:
		return texture
	image.convert(Image.FORMAT_RGBAH)
	return ImageTexture.create_from_image(image)


func _build() -> void:
	_grid = map.shape.grid_size()
	_heights = map.shape.heights()
	var cells: Vector2i = _grid - Vector2i.ONE
	var side: int = map.look.terrain_chunk_cells
	if (_heights.size() != _grid.x * _grid.y or side <= 0 or side % COARSEST_STEP != 0
			or cells.x % COARSEST_STEP != 0 or cells.y % COARSEST_STEP != 0):
		push_error("MapTerrain: altezze mancanti, o lati della mappa e dei pezzi non multipli di %d celle." % COARSEST_STEP)
		return
	_make_relief_map()
	for obstacle: MapObstacle in map.shape.obstacles:
		if obstacle.kind == MapObstacle.Kind.BORDER and obstacle.closed:
			_border = obstacle.points
	_chunk_grid = Vector2i(ceili(float(cells.x) / side), ceili(float(cells.y) / side))
	_steps.resize(_chunk_grid.x * _chunk_grid.y)
	for row: int in _chunk_grid.y:
		for column: int in _chunk_grid.x:
			_steps[row * _chunk_grid.x + column] = _chunk_step(_chunk_cells(column, row))
	for row: int in _chunk_grid.y:
		for column: int in _chunk_grid.x:
			_add_chunk(column, row)
	_heights = PackedFloat32Array()
	_steps = PackedInt32Array()
	_border = PackedVector2Array()


# Il rilievo come immagine per lo shader: pendenze (dalle altezze vicine) e quota
# in ogni punto della griglia. Così lo shader le conosce in ogni pixel e non solo
# ai vertici: i confini fra i toni e le righe degli strati seguono il rilievo
# lisci, senza fare scalette sui triangoli. I vertici non hanno normali.
func _make_relief_map() -> void:
	# Salita verso est, salita verso sud, quota, niente.
	var relief := PackedFloat32Array()
	relief.resize(_grid.x * _grid.y * 4)
	for z: int in _grid.y:
		var above: int = maxi(z - 1, 0)
		var below: int = mini(z + 1, _grid.y - 1)
		var north: int = above * _grid.x
		var south: int = below * _grid.x
		var rise_z: float = 1.0 / ((below - above) * map.shape.cell)
		var row: int = z * _grid.x
		for x: int in _grid.x:
			var west: int = maxi(x - 1, 0)
			var east: int = mini(x + 1, _grid.x - 1)
			var at: int = row + x
			var slope_x: float = (_heights[row + east] - _heights[row + west]) / ((east - west) * map.shape.cell)
			var slope_z: float = (_heights[south + x] - _heights[north + x]) * rise_z
			relief[at * 4] = slope_x
			relief[at * 4 + 1] = slope_z
			relief[at * 4 + 2] = _heights[at]
	var image: Image = Image.create_from_data(_grid.x, _grid.y, false, Image.FORMAT_RGBAF,
			relief.to_byte_array())
	# A 16 bit per canale: così la scheda video la sa leggere sfumata dappertutto.
	image.convert(Image.FORMAT_RGBAH)
	_material.set_shader_parameter(&"relief_map", ImageTexture.create_from_image(image))


# Le celle di un pezzo: la prima (x, z) e quante sono per lato.
func _chunk_cells(column: int, row: int) -> Rect2i:
	var side: int = map.look.terrain_chunk_cells
	var from := Vector2i(column, row) * side
	var to: Vector2i = (from + Vector2i(side, side)).min(_grid - Vector2i.ONE)
	return Rect2i(from, to - from)


# Ogni quante altezze un pezzo prende un vertice: più è lontano dal campo, più è rado.
func _chunk_step(cells: Rect2i) -> int:
	var area := Rect2(map.shape.rect.position + Vector2(cells.position) * map.shape.cell,
			Vector2(cells.size) * map.shape.cell)
	var distance: float = _field_distance(area)
	if distance <= map.look.terrain_full_detail_margin:
		return 1
	return 2 if distance <= map.look.terrain_half_detail_margin else COARSEST_STEP


# Quanto dista un pezzo dal campo (0 se lo tocca). Il campo è quello chiuso dal
# bordo; per una mappa senza bordo, il riquadro map.shape.field.
func _field_distance(area: Rect2) -> float:
	if _border.size() < 3:
		var gap: Vector2 = (area.position - map.shape.field.end).max(map.shape.field.position - area.end)
		return gap.max(Vector2.ZERO).length()
	var center: Vector2 = area.get_center()
	if Geometry2D.is_point_in_polygon(center, _border):
		return 0.0
	var nearest: float = INF
	for i: int in _border.size():
		var on_border: Vector2 = Geometry2D.get_closest_point_to_segment(center, _border[i],
				_border[(i + 1) % _border.size()])
		nearest = minf(nearest, center.distance_to(on_border))
	# Dal centro al bordo, meno la mezza diagonale: quanto ne dista l'angolo più vicino, almeno.
	return maxf(nearest - area.size.length() * 0.5, 0.0)


# Il passo del pezzo vicino, o -1 se da quella parte la mappa finisce.
func _step_at(column: int, row: int) -> int:
	if column < 0 or row < 0 or column >= _chunk_grid.x or row >= _chunk_grid.y:
		return -1
	return _steps[row * _chunk_grid.x + column]


func _add_chunk(column: int, row: int) -> void:
	var cells: Rect2i = _chunk_cells(column, row)
	var step: int = _steps[row * _chunk_grid.x + column]
	var across: int = cells.size.x / step + 1
	var down: int = cells.size.y / step + 1
	var vertices := PackedVector3Array()
	vertices.resize(across * down)
	for j: int in down:
		for i: int in across:
			var x: int = cells.position.x + i * step
			var z: int = cells.position.y + j * step
			vertices[j * across + i] = _vertex(x, z)
	# I lati che toccano un pezzo più fitto: lì i quadrati si cuciono a ventaglio
	# sui vertici del vicino, così non restano fessure. [nord, est, sud, ovest]
	var finer: PackedInt32Array = [_finer(step, column, row - 1), _finer(step, column + 1, row),
			_finer(step, column, row + 1), _finer(step, column - 1, row)]
	var indices := PackedInt32Array()
	# I vertici aggiunti per cucire: posto nella griglia delle altezze -> indice.
	var extra: Dictionary[int, int] = {}
	for j: int in down - 1:
		for i: int in across - 1:
			var edges: PackedInt32Array = [
				finer[0] if j == 0 else step, finer[1] if i == across - 2 else step,
				finer[2] if j == down - 2 else step, finer[3] if i == 0 else step]
			var corner: int = j * across + i
			if edges[0] == step and edges[1] == step and edges[2] == step and edges[3] == step:
				# Si taglia lungo la diagonale che ha meno dislivello: creste e
				# canali restano dritti invece di fare i denti di sega.
				var east: int = corner + 1
				var south: int = corner + across
				if absf(vertices[corner].y - vertices[south + 1].y) \
						<= absf(vertices[east].y - vertices[south].y):
					indices.append_array([corner, east, south + 1, corner, south + 1, south])
				else:
					indices.append_array([corner, east, south, east, south + 1, south])
			else:
				_stitch(Vector2i(cells.position.x + i * step, cells.position.y + j * step), step,
						edges, corner, across, vertices, indices, extra)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _material)
	var chunk := MeshInstance3D.new()
	chunk.name = "Chunk_%d_%d" % [column, row]
	chunk.mesh = mesh
	chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(chunk)
	_chunks.append(chunk)
	_vertex_counts.append(vertices.size())
	_triangles += indices.size() / 3


# Il passo del vicino se è più fitto di `step`, altrimenti `step`.
func _finer(step: int, column: int, row: int) -> int:
	var near: int = _step_at(column, row)
	return near if near > 0 and near < step else step


# Un quadrato con almeno un lato su un pezzo più fitto: un ventaglio di
# triangoli attorno al suo centro, che lungo quel lato usa tutti i vertici del
# vicino. `edges` è il passo lungo i lati nord, est, sud, ovest.
func _stitch(origin: Vector2i, step: int, edges: PackedInt32Array, corner: int, across: int,
		vertices: PackedVector3Array, indices: PackedInt32Array, extra: Dictionary[int, int]) -> void:
	# I quattro angoli in senso orario visti dall'alto, e la direzione di ogni lato.
	var corners: Array[Vector2i] = [origin, origin + Vector2i(step, 0), origin + Vector2i(step, step),
			origin + Vector2i(0, step)]
	var corner_index: PackedInt32Array = [corner, corner + 1, corner + across + 1, corner + across]
	var directions: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
	var ring := PackedInt32Array()
	for side: int in 4:
		ring.append(corner_index[side])
		for along: int in range(edges[side], step, edges[side]):
			ring.append(_extra_vertex(corners[side] + directions[side] * along, vertices, extra))
	var center: int = _extra_vertex(origin + Vector2i(step / 2, step / 2), vertices, extra)
	for at: int in ring.size():
		indices.append_array([center, ring[at], ring[(at + 1) % ring.size()]])


func _extra_vertex(spot: Vector2i, vertices: PackedVector3Array,
		extra: Dictionary[int, int]) -> int:
	var key: int = spot.y * _grid.x + spot.x
	if not extra.has(key):
		extra[key] = vertices.size()
		vertices.append(_vertex(spot.x, spot.y))
	return extra[key]


func _vertex(x: int, z: int) -> Vector3:
	return Vector3(map.shape.rect.position.x + x * map.shape.cell, _heights[z * _grid.x + x],
			map.shape.rect.position.y + z * map.shape.cell)


# Le rocce della mappa, un MultiMesh per forma. Stanno ferme: si mettono a posto
# una volta sola.
func _add_rocks() -> void:
	var places: Array[Array] = []
	places.resize(map.look.rock_meshes.size())
	for i: int in map.look.rock_count():
		places[map.look.rock_shape(i)].append(map.look.rock_transform(i, map.shape))
	for shape: int in places.size():
		if places[shape].is_empty():
			continue
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = map.look.rock_meshes[shape]
		multimesh.instance_count = places[shape].size()
		for i: int in places[shape].size():
			multimesh.set_instance_transform(i, places[shape][i])
		var rocks := MultiMeshInstance3D.new()
		rocks.name = "Rocks_%d" % shape
		rocks.multimesh = multimesh
		rocks.material_override = _rock_material
		rocks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rocks)
		_rocks.append(rocks)


# Il disegno dell'acqua si ripete ogni tanti secondi: senza, l'orologio non sa girare.
func _has_period(material: ShaderMaterial) -> bool:
	var period: Variant = material.get_shader_parameter(&"period")
	return period != null and float(period) > 0.0


# Il torrente: un nastro steso lungo l'ostacolo d'acqua. L'orlo sta sotto la riva
# da tutte e due le parti: dove finisce l'acqua lo decide lo shader.
func _add_water() -> void:
	var water: MapObstacle = null
	for obstacle: MapObstacle in map.shape.obstacles:
		if obstacle.kind == MapObstacle.Kind.WATER:
			water = obstacle
	if water == null or water.points.size() < 2:
		return
	if (map.look.water_material == null or map.look.water_step <= 0.0 or map.shape.fords.size() > MAX_FORDS
			or not _has_period(map.look.water_material)):
		push_error("MapTerrain: mancano i numeri dell'acqua, o i guadi sono più di %d." % MAX_FORDS)
		return
	_water_material = map.look.water_material.duplicate()
	# È trasparente: si disegna prima di ogni altra cosa trasparente (sprite, effetti).
	_water_material.render_priority = -1
	for shared: StringName in [&"relief_map", &"map_rect"]:
		_water_material.set_shader_parameter(shared, _material.get_shader_parameter(shared))
	var fords: PackedVector2Array = map.shape.fords.duplicate()
	fords.resize(MAX_FORDS)
	_water_material.set_shader_parameter(&"fords", fords)
	_water_material.set_shader_parameter(&"ford_count", map.shape.fords.size())
	_water_material.set_shader_parameter(&"ford_radius", map.shape.ford_width * 0.5)
	_water_material.set_shader_parameter(&"ford_ramp", map.shape.ford_ramp)
	_water_material.set_shader_parameter(&"water_depth", map.look.water_bed.x - map.look.water_drop.x)
	_water_material.set_shader_parameter(&"ford_water_depth", map.look.water_bed.y - map.look.water_drop.y)
	set_water_time(0.0)
	_water = MeshInstance3D.new()
	_water.name = "Water"
	_water.mesh = _water_ribbon(water)
	_water.material_override = _water_material
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water)


func _water_ribbon(water: MapObstacle) -> ArrayMesh:
	var path: PackedVector2Array = _water_path(water)
	var levels := PackedFloat32Array()  # la quota sul filo di mezzo
	for i: int in path.size():
		# Il pezzo che entra nella roccia resta alla quota della sorgente.
		levels.append(_water_level(path[maxi(i, 1)], true))
	var edge: int = _water_edge(path, levels)
	var loosen: float = map.look.water_material.get_shader_parameter(&"fall_loosen")
	levels = _smoothed_after(levels, edge)
	# Le colonne del nastro, di traverso: gli orli, dentro le rive, e il mezzo.
	var columns: PackedFloat32Array = [-map.look.water_half_width, 0.0, map.look.water_half_width]
	var across: int = columns.size()
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()  # qui la "normale" dice da che parte va la corrente
	var uvs := PackedVector2Array()  # lungo la corrente e di traverso, in unità
	var edges := PackedVector2Array()  # x: quanto si è oltre il ciglio
	var colors := PackedColorArray()  # rosso: quanto cade; verde: la schiuma al piede
	var run: float = 0.0
	var froth: float = 0.0
	for i: int in path.size():
		var before: int = maxi(i - 1, 0)
		var after: int = mini(i + 1, path.size() - 1)
		var ahead: Vector2 = (path[after] - path[before]).normalized()
		var slope: float = (levels[before] - levels[after]) / path[after].distance_to(path[before])
		var steep: float = smoothstep(map.look.water_fall_slope.x, map.look.water_fall_slope.y, slope)
		froth = 1.0 if steep > 0.5 else maxf(froth - map.look.water_step / map.look.water_froth, 0.0)
		if i > 0:
			run += Vector2(path[i].distance_to(path[i - 1]), levels[i] - levels[i - 1]).length()
		for column: float in columns:
			var spot: Vector2 = path[i] - ahead.orthogonal() * column
			# Fra le rive l'orlo segue la sua riva; poi se ne stacca, e dal ciglio in
			# poi il getto è dritto.
			var level: float = levels[i]
			if column != 0.0 and i > 0 and i < edge:
				level = lerpf(_water_level(spot, false), level,
						smoothstep(-loosen, 0.0, (i - edge) * map.look.water_step))
			vertices.append(Vector3(spot.x, level, spot.y))
			normals.append(Vector3(ahead.x, 0.0, ahead.y))
			uvs.append(Vector2(run, column))
			edges.append(Vector2((i - edge) * map.look.water_step, 0.0))
			colors.append(Color(steep, froth if steep <= 0.5 else 0.0, 0.0))
	var indices := PackedInt32Array()
	for i: int in path.size() - 1:
		for column: int in across - 1:
			var corner: int = i * across + column
			indices.append_array([corner, corner + 1, corner + across + 1,
					corner, corner + across + 1, corner + across])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = edges
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# Dove il torrente lascia il campo: la prima fila fuori dal bordo da cui l'acqua
# cade (se non cade mai, l'ultima). Uno scalino dentro il campo non è la cascata.
func _water_edge(path: PackedVector2Array, levels: PackedFloat32Array) -> int:
	var border := PackedVector2Array()  # vuoto = non c'è campo, vale ogni fila
	for obstacle: MapObstacle in map.shape.obstacles:
		if obstacle.kind == MapObstacle.Kind.BORDER and obstacle.closed:
			border = obstacle.points
	for i: int in path.size() - 1:
		if ((levels[i] - levels[i + 1]) / path[i].distance_to(path[i + 1]) > map.look.water_fall_slope.x
				and not Geometry2D.is_point_in_polygon(path[i], border)):
			return i
	return path.size() - 1


# Le quote mediate coi vicini dalla fila `from` in poi: l'acqua che cade fa una
# curva, non gli spigoli del fondo.
func _smoothed_after(levels: PackedFloat32Array, from: int) -> PackedFloat32Array:
	var reach: int = roundi(map.look.water_fall_smooth * 0.5 / map.look.water_step)
	var smoothed: PackedFloat32Array = levels.duplicate()
	for i: int in range(from + 1, levels.size()):
		# Vicino al ciglio e alla fine la finestra si stringe, uguale dalle due parti.
		var near: int = mini(reach, mini(i - from, levels.size() - 1 - i))
		var total: float = 0.0
		for at: int in range(i - near, i + near + 1):
			total += levels[at]
		smoothed[i] = total / (2 * near + 1)
	return smoothed


# I punti del filo di mezzo, uno ogni map.look.water_step, su una curva che passa per
# quelli dell'ostacolo; il primo è più a monte, dentro la roccia.
func _water_path(water: MapObstacle) -> PackedVector2Array:
	var points: PackedVector2Array = water.points
	var path := PackedVector2Array([points[0]
			+ (points[0] - points[1]).normalized() * map.look.water_source])
	for i: int in points.size() - 1:
		var before: Vector2 = points[maxi(i - 1, 0)]
		var after: Vector2 = points[mini(i + 2, points.size() - 1)]
		var pieces: int = maxi(1, roundi(points[i].distance_to(points[i + 1]) / map.look.water_step))
		for piece: int in pieces:
			path.append(points[i].cubic_interpolate(points[i + 1], before, after, float(piece) / pieces))
	path.append(points[points.size() - 1])
	return path


# La quota dell'acqua: quella che il terreno avrebbe senza il letto scavato, meno
# un poco. In mezzo al letto (`in_bed`) ci si torna aggiungendo lo scavo; sull'orlo
# il terreno è già quello della riva.
func _water_level(spot: Vector2, in_bed: bool) -> float:
	var from_ford: float = INF
	for ford: Vector2 in map.shape.fords:
		from_ford = minf(from_ford, spot.distance_to(ford) - map.shape.ford_width * 0.5)
	var deep: float = smoothstep(0.0, map.shape.ford_ramp, from_ford)
	return (map.shape.height_at(spot) - lerpf(map.look.water_drop.y, map.look.water_drop.x, deep)
			+ (lerpf(map.look.water_bed.y, map.look.water_bed.x, deep) if in_bed else 0.0))
