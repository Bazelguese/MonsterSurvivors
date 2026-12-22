class_name MapViewArena
extends SubViewport
## Il pavimento su cui si gioca oggi (scenes/arena.tscn), con le stesse figure, la
## stessa camera e lo stesso filtro della vetrina della mappa: il metro del controllo
## "risalto" (MapChecksView). Un mondo a parte, disegnato alla misura della finestra.

const ARENA: PackedScene = preload("res://scenes/arena.tscn")
const FILTER: PackedScene = preload("res://scenes/hd2d_filter.tscn")
## Il pavimento è piatto e senza ostacoli: basta una mappa larga così da ogni parte (unità).
const HALF_SIZE: float = 60.0

var figures: MapViewFigures
var filter: CanvasLayer


## `like` sono le figure della vetrina: qui se ne fa una copia uguale.
func _init(screen: Vector2i, like: MapViewFigures, camera_config: CameraConfig) -> void:
	size = screen
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(ARENA.instantiate())
	filter = FILTER.instantiate()
	add_child(filter)
	figures = like.duplicate()
	# Le figure già fatte no: la copia si fa le sue, sul pavimento piatto.
	for child: Node in figures.get_children():
		figures.remove_child(child)
		child.free()
	figures.map = _flat_map()
	figures.visible = true
	add_child(figures)
	var camera := Camera3D.new()
	camera.fov = camera_config.fov_degrees
	camera.transform = Transform3D(CameraConfig.sprite_basis(camera_config.tilt_degrees, 0.0),
			camera_config.eye_offset())
	add_child(camera)
	camera.current = true


## Mette le figure al loro posto; da chiamare quando è nella scena.
func stand(tilt_degrees: float) -> void:
	figures.on_tilt_changed(tilt_degrees)
	figures.on_turn_changed(0.0)
	figures.place_at(Vector2.ZERO)


func grab() -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image: Image = get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	return image


static func _flat_map() -> MapData:
	var flat := MapData.new()
	flat.rect = Rect2(-HALF_SIZE, -HALF_SIZE, HALF_SIZE * 2.0, HALF_SIZE * 2.0)
	flat.cell = HALF_SIZE
	flat.height_image = ImageTexture.create_from_image(Image.create_empty(3, 3, false, Image.FORMAT_RGB8))
	var border := MapObstacle.new()
	border.kind = MapObstacle.Kind.BORDER
	border.closed = true
	border.points = PackedVector2Array([flat.rect.position, Vector2(HALF_SIZE, -HALF_SIZE),
			flat.rect.end, Vector2(-HALF_SIZE, HALF_SIZE)])
	flat.obstacles = [border]
	return flat
