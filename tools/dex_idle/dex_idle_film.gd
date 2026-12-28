extends Node3D
## Registra i movimenti dei mostri con lo scheletro, su sfondo trasparente, per il Registro del
## domatore (tools/dex_mostri.py): quello da fermo (un giro intero, così si ripete senza salti) e
## l'attacco (il colpo, poi il ritorno alla posa da fermo). Un fotogramma ogni 1/FPS di secondo.
## Tutti con la stessa camera e lo stesso riquadro, così nel Registro hanno la stessa misura.
## Guardano a sinistra come i disegni del Registro, coi colori veri (senza luna né bordo del duello).
## Non sta nel progetto: Godot salta questa cartella (.gdignore). La copia in tools/, la lancia e la
## toglie tools/dex_mostri.py --idle-project <checkout con gli scheletri> (anche "." per questo).
## A mano: copiare i due file in <checkout>/tools/ e lanciare
## xvfb-run tools/godot.sh --path . res://tools/dex_idle_film.tscn -- --out=<cartella> [--who=N] [--roles=stand,hit]
## Scrive <cartella>/<movimento>/<disegno>/NNN.png e <cartella>/<movimento>/<disegno>.txt
## (secondi, fotogrammi, riquadro), con movimento = stand o hit.

const STAGE: DuelStageConfig = preload("res://data/config/duel_stage.tres")
const CAST: Array[Dictionary] = preload("res://scripts/ui/rig_test.gd").CAST
const SIDE: float = 2.2
## Quanto si vede attorno al riquadro del disegno: code, tentacoli e colpi escono.
const ROOM: float = 1.8
const FPS: float = 15.0
## Dopo l'attacco, quanto si registra ancora mentre torna alla posa da fermo.
const SETTLE: float = 0.3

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
	var roles: PackedStringArray = _option("--roles=", "stand,hit").split(",")
	var turn: float = STAGE.choice_shot.turn
	var view: Basis = CameraConfig.sprite_basis(0.0, turn)
	for who: int in CAST.size():
		if only >= 0 and who != only:
			continue
		for role: String in roles:
			await _film_one(out, who, role, view, turn)
	get_tree().quit()


func _film_one(out: String, who: int, role: String, view: Basis, turn: float) -> void:
	# L'elenco della vetrina dà i nomi: scheletro in data/rig/, disegno in art/sprites/.
	var rig: RigData = load("res://data/rig/%s.tres" % CAST[who]["rig"])
	var picture: Texture2D = load("res://art/sprites/%s.png" % CAST[who]["picture"])
	# La cartella prende il nome del disegno (come nel Registro), non quello dello scheletro.
	var name: String = CAST[who]["picture"]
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
	var clip: StringName = figure.move_name(role)
	figure.body.play(clip, 0.0)
	var seconds: float = figure.body.clip_seconds(clip)
	# L'attacco finisce tornando fermo: lo fa la figura stessa quando il movimento è finito.
	if role != "stand":
		seconds += SETTLE
	var count: int = maxi(1, roundi(seconds * FPS))
	DirAccess.make_dir_recursive_absolute("%s/%s/%s" % [out, role, name])
	_camera.global_transform = Transform3D(view, feet + view.y * (SIDE * 0.5) + view.z * 10.0)
	for i: int in count:
		figure.pose()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		_view.get_texture().get_image().save_png("%s/%s/%s/%03d.png" % [out, role, name, i])
		figure.body.move_on(seconds / count)
	var f: FileAccess = FileAccess.open("%s/%s/%s.txt" % [out, role, name], FileAccess.WRITE)
	f.store_string("%f %d %f %s\n" % [seconds, count, ROOM, clip])
	f.close()
	print("dex_idle_film: %s %s (%s), %d fotogrammi in %.2f s" % [name, role, clip, count, seconds])
	figure.queue_free()
	await get_tree().process_frame
