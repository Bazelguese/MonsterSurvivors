class_name RelicView
extends SubViewport
## Il cimelio in evidenza che gira, da mettere su una schermata: un piccolo mondo suo, fuori
## dalla partita, di cui si usa l'immagine (get_texture). Disegna solo mentre serve: a schermata
## chiusa non costa niente. Gira a tempo reale. Numeri: data/config/relic_model.tres.

var _model: RelicModel
var _shown: RelicData


func _init() -> void:
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED


func _ready() -> void:
	var config: RelicModelConfig = RelicModel.DEFAULT_CONFIG
	size = Vector2i.ONE * config.view_pixels
	_model = RelicModel.new()
	add_child(_model)
	var camera: Camera3D = Camera3D.new()
	camera.fov = config.view_fov_degrees
	camera.basis = Basis(Vector3.RIGHT, -deg_to_rad(config.view_tilt_degrees))
	camera.position = camera.basis.z * config.view_size * 0.5 / tan(deg_to_rad(config.view_fov_degrees * 0.5))
	camera.current = true
	add_child(camera)
	_model.set_process(false)


## Mostra questo cimelio; se è già lui continua a girare. Falso se non ha un modello.
func show_relic(relic: RelicData) -> bool:
	if relic == _shown and is_running():
		return true
	if not _model.wear(relic):
		stop()
		return false
	_shown = relic
	_model.set_process(true)
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	return true


func stop() -> void:
	_shown = null
	_model.wear(null)
	_model.set_process(false)
	render_target_update_mode = SubViewport.UPDATE_DISABLED


func is_running() -> bool:
	return render_target_update_mode != SubViewport.UPDATE_DISABLED


## Per le foto e le prove.
func model() -> RelicModel:
	return _model
