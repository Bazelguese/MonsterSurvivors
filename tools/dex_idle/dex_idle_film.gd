extends Node3D
## Registra il movimento "fermo" di ogni mostro con lo scheletro, su sfondo trasparente, per il
## Registro del domatore (tools/dex_mostri.py). Un fotogramma ogni 1/FPS di secondo, per un giro
## intero del movimento, così l'animazione si ripete senza salti.
## Guardano a sinistra come i disegni del Registro, coi colori veri (senza luna né bordo del duello).
## Non sta nel progetto: Godot salta questa cartella (.gdignore), perché usa gli scheletri
## (RigFigure, RigData, data/rig/), che arrivano con la PR 153. La copia e la lancia
## tools/dex_mostri.py --idle-project <checkout con gli scheletri>.
## A mano: copiare i due file in <checkout>/tools/ e lanciare
## xvfb-run tools/godot.sh --path . res://tools/dex_idle_film.tscn -- --out=<cartella> [--who=N]
## Scrive <cartella>/<scheletro>/NNN.png e <cartella>/<scheletro>.txt (secondi del giro, fotogrammi).

const STAGE: DuelStageConfig = preload("res://data/config/duel_stage.tres")
const CAST: Array[Dictionary] = preload("res://scripts/ui/rig_test.gd").CAST
const SIDE: float = 2.2
## Quanto si vede attorno al riquadro del disegno: code e tentacoli escono.
const ROOM: float = 1.3
const FPS: float = 15.0

const PIXELS: int = 512

var _camera: Camera3D
var _view: SubViewport


func _ready() -> void:
	# Un riquadro quadrato a parte, trasparente, che guarda lo stesso mondo.
	_view = SubViewport.new()
	_view.size = Vector2i(PIXELS, PIXELS)
	_view.transparent_bg = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = SIDE * ROOM
	_view.add_child(_camera)
	_camera.current = true
	_film.call_deferred()


func _option(name: String, fallback: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(name):
			return arg.get_slice("=", 1)
	return fallback


func _film() -> void:
	var out: String = _option("--out=", "user://dex_idle")
	var only: int = int(_option("--who=", "-1"))
	var turn: float = STAGE.choice_shot.turn
	var view: Basis = CameraConfig.sprite_basis(0.0, turn)
	for who: int in CAST.size():
		if only >= 0 and who != only:
			continue
		var rig: RigData = CAST[who]["rig"]
		var picture: Texture2D = CAST[who]["picture"]
		var name: String = rig.resource_path.get_file().get_basename()
		var figure: RigFigure = RigFigure.new()
		add_child(figure)
		var feet: Vector3 = Vector3.ZERO
		figure.setup(picture, SIDE, feet, rig.flipped, STAGE)
		figure.wear(rig, picture, rig.flipped)
		figure.set_process(false)
		figure.body.shadow_view.visible = false
		figure._shadow.visible = false
		figure.face(0.0, turn)
		# Colori veri, come nei disegni del Registro: niente luna né bordo del duello.
		figure._skin.set_shader_parameter(&"night", Color.WHITE)
		figure._skin.set_shader_parameter(&"rim_color", Color.BLACK)
		var clip: StringName = figure.move_name("stand")
		figure.body.play(clip, 0.0)
		var seconds: float = figure.body.clip_seconds(clip)
		var count: int = maxi(1, roundi(seconds * FPS))
		DirAccess.make_dir_recursive_absolute("%s/%s" % [out, name])
		_camera.global_transform = Transform3D(view, feet + view.y * (SIDE * 0.5) + view.z * 10.0)
		for i: int in count:
			figure.pose()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			_view.get_texture().get_image().save_png("%s/%s/%03d.png" % [out, name, i])
			figure.body.move_on(seconds / count)
		var f: FileAccess = FileAccess.open("%s/%s.txt" % [out, name], FileAccess.WRITE)
		f.store_string("%f %d %f\n" % [seconds, count, ROOM])
		f.close()
		print("dex_idle_film: %s, %d fotogrammi in %.2f s" % [name, count, seconds])
		figure.queue_free()
		await get_tree().process_frame
	get_tree().quit()
