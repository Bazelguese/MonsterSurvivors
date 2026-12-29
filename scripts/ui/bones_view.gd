class_name BonesView
extends SubViewport
## Un mostro con le ossa in un piccolo mondo suo, di cui si usa l'immagine: per le schermate disegnate in
## piano, come la prima (SunsetStage). Sta fermo respirando, e se glielo si chiede fa un gesto. Disegna solo
## mentre serve (hold). Il disegno intero occupa il mezzo dell'immagine: attorno c'è posto perché code e
## ali non finiscano tagliate.

const SKIN: Shader = preload("res://shaders/rig_field.gdshader")
## Quante volte il disegno è grande l'immagine, e quanto posto c'è sotto i piedi (in parti del disegno).
const ROOM: float = 1.44
const UNDER: float = 0.1
## Si disegna al doppio e poi si rimpicciolisce, così i bordi sono puliti.
const FINE: float = 2.0
const GESTURE_IN: float = 0.1
const GESTURE_OUT: float = 0.2

var body: RigBody
var _gesture: StringName = &""
var _gesture_time: float = 0.0


func _init() -> void:
	own_world_3d = true
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED


## Il mostro, girato come nel suo disegno. start = a che punto del respiro comincia (secondi).
func setup(rig: RigData, start: float) -> void:
	var skin: ShaderMaterial = ShaderMaterial.new()
	skin.shader = SKIN
	skin.set_shader_parameter(&"sprite", rig.atlas)
	body = RigBody.new()
	add_child(body)
	body.build(rig, skin, null)
	# Le ossa sono scritte col muso a sinistra: chi è disegnato verso destra si rigira.
	body.scale.x = -1.0 if rig.flipped else 1.0
	var stand: StringName = StringName(rig.roles["stand"] as String)
	body.play(stand, 0.0, fposmod(start, body.clip_seconds(stand)))
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = ROOM
	camera.position = Vector3(0.0, ROOM * 0.5 - UNDER, 4.0)
	camera.current = true
	add_child(camera)


## Corre verso destra, dov'era fermo (la schermata di caricamento).
func run_right() -> void:
	body.scale.x = -1.0
	body.play(StringName(body.data.roles["gallop"] as String))


## Quanto sarà grande il disegno sullo schermo, in pixel.
func fit(pixels: float) -> void:
	var wanted: Vector2i = Vector2i.ONE * roundi(pixels * ROOM * FINE)
	if size != wanted:
		size = wanted


## Se disegna o no.
func hold(on: bool) -> void:
	var mode: UpdateMode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if render_target_update_mode != mode:
		render_target_update_mode = mode


func is_running() -> bool:
	return render_target_update_mode != SubViewport.UPDATE_DISABLED


## Fa un gesto (uno dei movimenti degli umori, RigData.roles) sopra al respiro.
func gesture(role: String) -> void:
	if body.data.roles.has(role):
		_gesture = StringName(body.data.roles[role] as String)
		_gesture_time = 0.0


func is_gesturing() -> bool:
	return _gesture != &""


func advance(delta: float) -> void:
	var moods: Array[Array] = []
	if is_gesturing():
		_gesture_time += delta
		var left: float = body.clip_seconds(_gesture) - _gesture_time
		if left > 0.0:
			moods.append([_gesture, smoothstep(0.0, GESTURE_IN, _gesture_time) * smoothstep(0.0, GESTURE_OUT, left), _gesture_time])
		else:
			_gesture = &""
	body.moods = moods
	body.move_on(delta)
