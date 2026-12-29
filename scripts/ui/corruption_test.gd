extends Node3D
## Scena di prova dello shader della corruzione (shaders/corruption.gdshaderinc).
## Sopra: la vetrina, le 8 linee del roster agli stadi 1 e 2 passate nello
## shader, ognuna con accanto, piccolo, lo sprite carino originale. Sotto: una
## folla mista che cammina verso i 3 mostri della squadra, vista con la camera
## del gioco, per vedere come si legge in mezzo all'orda.
## La variante del gioco è E (sagoma viola, velo che si muove, occhi rossi);
## le prove A, B, C, D1 e D2 sono state tolte quando Davide ha scelto E.
## Se in data/config/corruption.tres se ne aggiungono altre: tasti 1, 2, ...
## e -- --variant=<sigla>.
## Con -- --zoom (e --stage=1, 2, 3 o più stadi: --stage=1,2,3) mostra invece
## l'ingrandimento: per ogni stadio una riga di originali e sotto le varianti,
## a grandezza fissa; --rows=E sceglie quali varianti (senza: tutte).
## All'avvio controlla che ogni sprite abbia almeno un occhio segnato.
## I nemici sono disegnati come nell'orda: un solo MultiMesh con lo shader dei
## nemici (enemy_disc.gdshader), dati per istanza, niente nodo per nemico.
## Numeri della corruzione: data/config/corruption.tres.

@export var corruption: CorruptionConfig
@export var roster: RosterData
@export var type_chart: TypeChart
@export var camera_config: CameraConfig
@export var anim_config: SpriteAnimConfig
@export var shade_config: SpriteShadeConfig
@export var enemy_shader: Shader
@export var shadow_shader: Shader
@export var monster_scene: PackedScene
## I 3 mostri della squadra (posizione nel roster) e il loro stadio (0 = primo).
@export var squad_lines: PackedInt32Array = PackedInt32Array([3, 5, 7])
@export var squad_stage: int = 1
## Dove stanno, attorno al centro della folla.
@export var squad_spots: PackedVector2Array = PackedVector2Array([Vector2(-1.6, 0.5), Vector2(1.6, 0.5), Vector2(0.0, -1.0)])
## Folla: quanti, quanto grandi rispetto ai mostri, quanto veloci, dove nascono
## (mezza larghezza e mezza profondità del rettangolo) e dove si fermano.
@export var crowd_size: int = 150
@export var crowd_scale: float = 0.85
@export var crowd_speed: float = 1.1
@export var crowd_half_extent: Vector2 = Vector2(12.5, 6.0)
@export var crowd_stop_radius: float = 2.3
## Vetrina: dove sta (lontano dalla folla), passo fra le colonne e fra le
## righe, grandezza dell'originale rispetto al corrotto e quanto è spostato.
@export var gallery_center: Vector3 = Vector3(0.0, 0.0, -60.0)
@export var gallery_column_step: float = 2.75
@export var gallery_row_step: float = 2.6
@export var original_scale: float = 0.5
@export var original_offset: float = 1.05
@export var gallery_camera_distance: float = 19.0
## Quanto più in alto dei piedi guarda la camera della vetrina.
@export var gallery_look_height: float = 0.7
@export var gallery_camera_fov: float = 20.0
## Quota dello schermo occupata dalla vetrina (il resto è la folla).
@export var gallery_screen_share: float = 0.5
## Ingrandimento: dove sta, grandezza fissa di ogni creatura, passo fra le
## colonne e fra le righe (sul terreno), altezza inquadrata (camera ortogonale).
@export var zoom_center: Vector3 = Vector3(0.0, 0.0, 60.0)
@export var zoom_sprite_size: float = 1.6
@export var zoom_column_step: float = 1.9
@export var zoom_row_step: float = 2.75
## (altezza inquadrata con 4 righe o meno: con più righe cresce).
@export var zoom_view_height: float = 9.0

# L'orda usa gli stadi 1 e 2; la pila ha anche lo stadio 3 (élite e boss).
const STAGES: int = 2
const STACK_STAGES: int = 3
const SPRITE_TINT: float = 0.5
const LAYER_STEP: float = 1.0 / 128.0
const MOVE_BLEND_MAX: float = 0.99

var _style: int = 0
var _zoom: bool = false
# Gli stadi dell'ingrandimento (0 = primo): per ognuno una riga di originali
# e una per variante.
var _zoom_stages: PackedInt32Array = PackedInt32Array([1])
# Le varianti dell'ingrandimento (posizione in corruption.styles).
var _zoom_rows: PackedInt32Array = PackedInt32Array()
var _material: ShaderMaterial
var _multimesh: MultiMesh
# Tutti i materiali che seguono il tempo (nemici e ombre).
var _timed: Array[ShaderMaterial] = []
var _stack: Texture2DArray
var _eye_stack: Texture2DArray
var _floats: PackedFloat32Array = PackedFloat32Array()
var _element_colors: PackedColorArray = PackedColorArray()
var _elements: Array[TypeData] = []
var _basis: Basis
var _anim_time: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
# Per ogni sprite della pila: grandezza, codice degli elementi, se guarda a destra.
var _layer_size: PackedFloat32Array = PackedFloat32Array()
var _layer_element: PackedFloat32Array = PackedFloat32Array()
var _layer_faces_right: PackedByteArray = PackedByteArray()
# La folla: posizione, sprite (posto nella pila) e passo.
var _crowd_pos: PackedVector2Array = PackedVector2Array()
var _crowd_layer: PackedInt32Array = PackedInt32Array()
var _crowd_speed: PackedFloat32Array = PackedFloat32Array()
var _title: Label
# Verso dove cammina la folla (la vetrina del domatore in 3D, che estende questa, lo sposta).
var _crowd_center: Vector2 = Vector2.ZERO
var _squad_views: Array[Node3D] = []


func _ready() -> void:
	_rng.seed = 7
	_basis = Basis(Vector3.RIGHT, deg_to_rad(-camera_config.tilt_degrees))
	_read_args()
	_soften_filter()
	_build_stack()
	if _zoom:
		_build_zoom()
		return
	_build_views()
	_build_enemies()
	_build_squad()
	_build_gallery_originals()
	_build_labels()
	_apply_style()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if _zoom or key == null or not key.pressed or key.echo:
		return
	var index: int = key.keycode - KEY_1
	if index >= 0 and index < corruption.styles.size():
		_style = index
		_apply_style()


func _process(delta: float) -> void:
	_anim_time += delta
	for material: ShaderMaterial in _timed:
		material.set_shader_parameter(&"anim_time", _anim_time)
	if not _zoom:
		_update_crowd(delta)


# Il filtro HD-2D sfoca in alto e in basso dello schermo: qui lo schermo è
# diviso in due, quindi la sfocatura cadrebbe sulla vetrina. Si toglie solo la
# sfocatura (bagliore, colori e angoli scuri restano), su una copia dei numeri.
func _soften_filter() -> void:
	var filter: Hd2dFilter = get_node_or_null(^"Hd2dFilter") as Hd2dFilter
	if filter == null:
		return
	var softer: Hd2dConfig = filter.config.duplicate() as Hd2dConfig
	softer.blur_pixels = 0.0
	softer.focus_blur_pixels = 0.0
	filter.config = softer


func _read_args() -> void:
	_style = corruption.chosen_style
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--variant="):
			var index: int = _style_index(arg.get_slice("=", 1))
			if index >= 0:
				_style = index
		elif arg.begins_with("--rows="):
			for key: String in arg.get_slice("=", 1).split(","):
				var index: int = _style_index(key)
				if index >= 0:
					_zoom_rows.append(index)
		elif arg == "--zoom":
			_zoom = true
		elif arg.begins_with("--stage="):
			_zoom_stages = PackedInt32Array()
			for part: String in arg.get_slice("=", 1).split(","):
				_zoom_stages.append(clampi(part.to_int() - 1, 0, STACK_STAGES - 1))


# La posizione della variante con questa sigla (-1 se non c'è).
func _style_index(key: String) -> int:
	var wanted: String = key.strip_edges().to_upper()
	for k: int in corruption.styles.size():
		if corruption.styles[k].key.to_upper() == wanted:
			return k
	return -1


func _apply_style() -> void:
	corruption.apply(_material, _style)
	var style: CorruptionStyle = corruption.styles[_style]
	_title.text = "Variante %s   (tasti da 1 a %d)\n%s" % [style.display_name, corruption.styles.size(), style.description]


# Due finestre sullo stesso mondo: sopra la vetrina, sotto la folla con la
# camera del gioco (stessa inclinazione e stessa grandezza a schermo).
func _build_views() -> void:
	var split: float = gallery_screen_share
	var gallery_camera: Camera3D = _add_view(0.0, split, "Vetrina")
	gallery_camera.fov = gallery_camera_fov
	_place_camera(gallery_camera, gallery_center + Vector3.UP * gallery_look_height, gallery_camera_distance, camera_config.tilt_degrees)
	var crowd_camera: Camera3D = _add_view(split, 1.0, "Folla")
	# Come un ritaglio dello schermo intero: i nemici hanno la grandezza del gioco.
	var share: float = 1.0 - split
	crowd_camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(camera_config.fov_degrees * 0.5)) * share))
	_place_camera(crowd_camera, Vector3.ZERO, camera_config.distance, camera_config.tilt_degrees)


func _add_view(top: float, bottom: float, view_name: String) -> Camera3D:
	var container: SubViewportContainer = SubViewportContainer.new()
	container.name = view_name
	container.stretch = true
	container.anchor_left = 0.0
	container.anchor_right = 1.0
	container.anchor_top = top
	container.anchor_bottom = bottom
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container)
	var viewport: SubViewport = SubViewport.new()
	viewport.msaa_3d = get_viewport().msaa_3d
	container.add_child(viewport)
	var camera: Camera3D = Camera3D.new()
	camera.current = true
	viewport.add_child(camera)
	return camera


func _place_camera(camera: Camera3D, target: Vector3, distance: float, tilt_degrees: float) -> void:
	var tilt: float = deg_to_rad(tilt_degrees)
	camera.position = target + Vector3(0.0, sin(tilt), cos(tilt)) * distance
	camera.rotation = Vector3(-tilt, 0.0, 0.0)


# La pila degli sprite (8 linee x stadi 1, 2 e 3) e le maschere degli occhi. Controlla che ogni sprite abbia gli occhi segnati.
func _build_stack() -> void:
	_elements = type_chart.elements()
	_element_colors = PackedColorArray([Color.BLACK])
	for element: TypeData in _elements:
		_element_colors.append(element.color)
	var images: Array[Image] = []
	var eye_masks: Array[Image] = []
	var without_eyes: PackedStringArray = PackedStringArray()
	_floats.resize(128)
	for monster: MonsterData in roster.monsters:
		var element_index: int = _elements.find(monster.primary_type) + 1
		for stage_index: int in STACK_STAGES:
			var stage: StageData = monster.stages[stage_index]
			_floats[images.size()] = 1.0 if stage.floats else 0.0
			images.append(_sprite_image(stage.sprite))
			eye_masks.append(corruption.eye_mask(stage.sprite))
			if corruption.eyes == null or corruption.eyes.eyes_for(stage.sprite).is_empty():
				without_eyes.append(stage.sprite.resource_path.get_file())
			_layer_size.append(stage.sprite_size)
			_layer_element.append(element_index / 256.0)
			_layer_faces_right.append(1 if stage.sprite_faces_right else 0)
	_stack = Texture2DArray.new()
	_stack.create_from_images(images)
	_eye_stack = Texture2DArray.new()
	_eye_stack.create_from_images(eye_masks)
	# Controllo: gli occhi dei nemici sono sempre rossi, quindi ogni sprite
	# deve averli segnati in data/config/eyes.tres.
	if without_eyes.is_empty():
		print("Occhi: tutti i %d sprite hanno almeno un occhio segnato." % images.size())
	else:
		push_error("Occhi: sprite senza occhi segnati in data/config/eyes.tres: %s" % ", ".join(without_eyes))


# Un materiale dei nemici come quello dell'orda, con la pila e le maschere.
func _make_enemy_material() -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = enemy_shader
	material.set_shader_parameter(&"sprites", _stack)
	material.set_shader_parameter(&"eye_masks", _eye_stack)
	material.set_shader_parameter(&"element_colors", _element_colors)
	# Come nel gioco: l'elemento si legge dall'icona sopra il nemico.
	material.set_shader_parameter(&"show_element_pips", true)
	material.set_shader_parameter(&"layer_floats", _floats)
	material.set_shader_parameter(&"tamer_position", Vector2.ZERO)
	_set_pose_parameters(material)
	_timed.append(material)
	return material


# Un MultiMesh di nemici con quel materiale e, se serve, le loro ombre (lo
# stesso MultiMesh disegnato di nuovo con lo shader delle ombre dell'orda).
func _add_multimesh(material: ShaderMaterial, count: int, with_shadows: bool) -> MultiMesh:
	var quad: QuadMesh = QuadMesh.new()
	quad.material = material
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = count
	var enemies: MultiMeshInstance3D = MultiMeshInstance3D.new()
	enemies.multimesh = multimesh
	enemies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(enemies)
	if with_shadows:
		var shadow_material: ShaderMaterial = ShaderMaterial.new()
		shadow_material.shader = shadow_shader
		shadow_material.render_priority = -1
		shadow_material.set_shader_parameter(&"sprites", _stack)
		shadow_material.set_shader_parameter(&"layer_floats", _floats)
		shadow_material.set_shader_parameter(&"tamer_position", Vector2.ZERO)
		_set_pose_parameters(shadow_material)
		shade_config.apply_shadow(shadow_material, camera_config.tilt_degrees)
		_timed.append(shadow_material)
		var shadows: MultiMeshInstance3D = MultiMeshInstance3D.new()
		shadows.multimesh = multimesh
		shadows.material_override = shadow_material
		shadows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shadows)
	return multimesh


# Vetrina e folla: un solo MultiMesh, come l'orda.
func _build_enemies() -> void:
	_material = _make_enemy_material()
	var columns: int = roster.monsters.size()
	var gallery_count: int = columns * STAGES
	_multimesh = _add_multimesh(_material, gallery_count + crowd_size, true)
	# Vetrina: riga dello stadio 1 dietro, dello stadio 2 davanti.
	for k: int in gallery_count:
		var column: int = k / STAGES
		var stage_index: int = k % STAGES
		var layer: int = column * STACK_STAGES + stage_index
		_write_enemy(_multimesh, k, _gallery_spot(column, stage_index), layer, false, 0.0, _layer_size[layer])
	# Folla mista, stadi 1 e 2.
	for k: int in crowd_size:
		_crowd_pos.append(_random_crowd_spot(false))
		_crowd_layer.append(_rng.randi_range(0, columns - 1) * STACK_STAGES + _rng.randi_range(0, STAGES - 1))
		_crowd_speed.append(crowd_speed * _rng.randf_range(0.7, 1.3))
	_update_crowd(0.0)


# L'ingrandimento: camera ortogonale inclinata come quella del gioco; in alto
# gli originali, sotto una riga per variante, tutte con lo stesso stadio.
func _build_zoom() -> void:
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	if _zoom_rows.is_empty():
		for k: int in corruption.styles.size():
			_zoom_rows.append(k)
	# Per ogni stadio: la riga degli originali e una per variante.
	var per_stage: int = _zoom_rows.size() + 1
	var rows: int = per_stage * _zoom_stages.size()
	camera.size = zoom_view_height * maxf(rows / 4.0, 1.0)
	camera.current = true
	add_child(camera)
	# Il centro dell'inquadratura: a metà delle righe, alto mezza creatura.
	var middle: Vector3 = zoom_center + Vector3(0.0, zoom_sprite_size * 0.5, 0.0)
	_place_camera(camera, middle, 30.0, camera_config.tilt_degrees)
	var columns: int = roster.monsters.size()
	var layer_ui: CanvasLayer = CanvasLayer.new()
	layer_ui.layer = 3
	add_child(layer_ui)
	var title: Label = _label(layer_ui, Vector2(24.0, 8.0), 22)
	var stage_names: PackedStringArray = PackedStringArray()
	for stage_index: int in _zoom_stages:
		stage_names.append(str(stage_index + 1))
	title.text = "Ingrandimento, stadio %s: per ogni stadio gli originali e sotto le varianti" % ", ".join(stage_names)
	var materials: Array[ShaderMaterial] = []
	for style_index: int in _zoom_rows:
		var material: ShaderMaterial = _make_enemy_material()
		corruption.apply(material, style_index)
		materials.append(material)
	for row: int in rows:
		var stage_index: int = _zoom_stages[row / per_stage]
		var kind: int = row % per_stage
		var z: float = zoom_center.z + (row - (rows - 1) * 0.5) * zoom_row_step
		var label: Label = _label(layer_ui, Vector2.ZERO, 20)
		label.text = ("Originale" if kind == 0 else corruption.styles[_zoom_rows[kind - 1]].display_name) \
				+ "  (stadio %d)" % (stage_index + 1)
		var multimesh: MultiMesh = null
		if kind > 0:
			multimesh = _add_multimesh(materials[kind - 1], columns, false)
		for column: int in columns:
			var x: float = zoom_center.x + (column - (columns - 1) * 0.5) * zoom_column_step
			var layer: int = column * STACK_STAGES + stage_index
			if kind == 0:
				var stage: StageData = roster.monsters[column].stages[stage_index]
				var sprite: Sprite3D = _make_sprite(stage.sprite, zoom_sprite_size, stage.sprite_faces_right)
				sprite.position = Vector3(x, 0.0, z)
				add_child(sprite)
			else:
				_write_enemy(multimesh, column, Vector2(x, z), layer, false, 0.0, zoom_sprite_size)
		# Il nome della riga, sopra la riga, a sinistra.
		var top: Vector3 = Vector3(zoom_center.x - columns * 0.5 * zoom_column_step, 0.0, z) \
				+ _basis.y * zoom_sprite_size
		label.position = camera.unproject_position(top) + Vector2(4.0, -6.0)


func _gallery_spot(column: int, stage_index: int) -> Vector2:
	var x: float = gallery_center.x + (column - 3.5) * gallery_column_step - original_offset * 0.35
	var z: float = gallery_center.z + (stage_index - 0.5) * gallery_row_step
	return Vector2(x, z)


func _random_crowd_spot(on_edge: bool) -> Vector2:
	for attempt: int in 100:
		var p: Vector2 = Vector2(_rng.randf_range(-crowd_half_extent.x, crowd_half_extent.x),
				_rng.randf_range(-crowd_half_extent.y, crowd_half_extent.y))
		if on_edge:
			if _rng.randf() < 0.5:
				p.x = signf(p.x) * crowd_half_extent.x
			else:
				p.y = signf(p.y) * crowd_half_extent.y
		if p.length() > crowd_stop_radius + 1.0:
			return p
	return Vector2.ZERO


func _update_crowd(delta: float) -> void:
	var first: int = roster.monsters.size() * STAGES
	for k: int in crowd_size:
		var p: Vector2 = _crowd_pos[k]
		var to_center: Vector2 = _crowd_center - p
		var walking: bool = to_center.length() > crowd_stop_radius
		if walking:
			p += to_center.normalized() * _crowd_speed[k] * delta
		elif _rng.randf() < delta * 0.3:
			p = _crowd_center + _random_crowd_spot(true)
		_crowd_pos[k] = p
		var layer: int = _crowd_layer[k]
		_write_enemy(_multimesh, first + k, p, layer, to_center.x > 0.0, 1.0 if walking else 0.0, _layer_size[layer] * crowd_scale)


# Scrive un nemico nel MultiMesh come fa l'orda: riquadro inclinato come la
# camera coi piedi a terra; colore = tinta grigia e posto nella pila;
# dato extra = specchiato, elementi, cammino, stati.
func _write_enemy(multimesh: MultiMesh, i: int, ground: Vector2, layer: int, goes_right: bool, walk: float, size: float) -> void:
	var half: float = size * 0.5
	var b: Basis = _basis * Basis.from_scale(Vector3.ONE * size)
	var origin: Vector3 = Vector3(ground.x, 0.0, ground.y) + _basis.y * half
	multimesh.set_instance_transform(i, Transform3D(b, origin))
	multimesh.set_instance_color(i, Color(SPRITE_TINT, SPRITE_TINT, SPRITE_TINT, (layer + 1) * LAYER_STEP))
	var flip: float = 1.0 if goes_right != (_layer_faces_right[layer] == 1) else 0.0
	multimesh.set_instance_custom_data(i, Color(flip, _layer_element[layer], walk * MOVE_BLEND_MAX, 0.0))


func _set_pose_parameters(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"breath_amount", anim_config.breath_amount)
	material.set_shader_parameter(&"breath_seconds", anim_config.breath_seconds)
	material.set_shader_parameter(&"hop_length", anim_config.hop_length)
	material.set_shader_parameter(&"hop_height", anim_config.hop_height)
	material.set_shader_parameter(&"hop_stretch", anim_config.hop_stretch)
	material.set_shader_parameter(&"run_lean", anim_config.run_lean)
	material.set_shader_parameter(&"landing_squash", anim_config.landing_squash)
	material.set_shader_parameter(&"float_height", anim_config.float_height)
	material.set_shader_parameter(&"float_bob", anim_config.float_bob)
	material.set_shader_parameter(&"float_bob_seconds", anim_config.float_bob_seconds)


# Come l'orda: tutte le immagini della pila nello stesso formato, con le mipmap.
func _sprite_image(texture: Texture2D) -> Image:
	var image: Image = texture.get_image()
	if image.is_compressed():
		image.decompress()
	image.clear_mipmaps()
	image.convert(Image.FORMAT_RGBA8)
	image.generate_mipmaps()
	return image


# Lo sprite carino originale, piccolo, accanto a ogni nemico della vetrina.
func _build_gallery_originals() -> void:
	for column: int in roster.monsters.size():
		var monster: MonsterData = roster.monsters[column]
		for stage_index: int in STAGES:
			var stage: StageData = monster.stages[stage_index]
			var spot: Vector2 = _gallery_spot(column, stage_index)
			var size: float = stage.sprite_size * original_scale
			var sprite: Sprite3D = _make_sprite(stage.sprite, size, stage.sprite_faces_right)
			sprite.position = Vector3(spot.x + original_offset, 0.0, spot.y)
			add_child(sprite)


# I 3 mostri della squadra, come li disegna la squadra: sprite carino rivolto
# alla camera e alone bianco a terra.
func _build_squad() -> void:
	for k: int in squad_lines.size():
		var monster: MonsterData = roster.monsters[squad_lines[k]]
		var stage: StageData = monster.stages[squad_stage]
		var view: Node3D = monster_scene.instantiate()
		view.scale = Vector3.ONE * monster.radius
		(view.get_node("Body") as Node3D).visible = false
		(view.get_node("Ring") as Node3D).visible = false
		var sprite: Sprite3D = view.get_node("Sprite") as Sprite3D
		var texture: Texture2D = stage.sprite
		sprite.texture = texture
		sprite.offset = Vector2(0.0, texture.get_height() * 0.5)
		sprite.pixel_size = stage.sprite_size / texture.get_height() / monster.radius
		sprite.rotation_degrees = Vector3(-camera_config.tilt_degrees, 0.0, 0.0)
		sprite.flip_h = stage.sprite_faces_right == (squad_spots[k].x < 0.0)
		sprite.visible = true
		view.position = Vector3(squad_spots[k].x, 0.0, squad_spots[k].y)
		add_child(view)
		_squad_views.append(view)


func _make_sprite(texture: Texture2D, size: float, faces_right: bool) -> Sprite3D:
	var sprite: Sprite3D = Sprite3D.new()
	sprite.texture = texture
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.offset = Vector2(0.0, texture.get_height() * 0.5)
	sprite.pixel_size = size / texture.get_height()
	sprite.rotation_degrees = Vector3(-camera_config.tilt_degrees, 0.0, 0.0)
	sprite.flip_h = faces_right
	return sprite


func _build_labels() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	var split_y: float = get_viewport().get_visible_rect().size.y * gallery_screen_share
	_title = _label(layer, Vector2(24.0, 12.0), 24)
	var rows: Label = _label(layer, Vector2(24.0, split_y - 34.0), 18)
	rows.text = "Dietro: stadio 1    Davanti: stadio 2    Accanto a ognuno, piccolo, l'originale"
	var crowd: Label = _label(layer, Vector2(24.0, split_y + 8.0), 18)
	crowd.text = "In mezzo all'orda: %d nemici; la squadra (alone bianco) al centro" % crowd_size


func _label(parent: Node, at: Vector2, font_size: int) -> Label:
	var label: Label = Label.new()
	label.position = at
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", Color(0.95, 0.93, 1.0))
	label.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.08))
	label.add_theme_constant_override(&"outline_size", 8)
	parent.add_child(label)
	return label
