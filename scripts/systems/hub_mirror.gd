class_name HubMirror
extends SubViewport
## Quello che si riflette nell'acqua dei posti dell'hub: una seconda telecamera capovolta sotto il pelo dell'acqua
## (quota zero). La usano la visita (HubVisit) e la sartoria del guardaroba (WardrobeStage).

## Lo strato di chi non si vede nel riflesso (l'acqua stessa).
const NOT_MIRRORED: int = 2

var _under: Camera3D = Camera3D.new()


func _init() -> void:
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_under)
	_under.current = true
	_under.cull_mask = 1


func setup(world: World3D, far: float) -> void:
	world_3d = world
	_under.far = far


## Da chiamare a ogni fotogramma, mossa la telecamera: picture = quanto è grande l'immagine da cui si guarda.
func follow(camera: Camera3D, picture: Vector2, share: float) -> void:
	var wanted: Vector2i = Vector2i(picture * share)
	if size != wanted:
		size = wanted
	var o: Transform3D = camera.global_transform
	var flip: Vector3 = Vector3(1.0, -1.0, 1.0)
	_under.fov = camera.fov
	_under.transform = Transform3D(Basis(o.basis.x * flip, -(o.basis.y * flip), o.basis.z * flip), o.origin * flip)
