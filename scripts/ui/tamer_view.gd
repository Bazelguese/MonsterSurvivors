class_name TamerView
extends SubViewport
## Il domatore con addosso quello che si è scelto, in un piccolo mondo suo fuori dalla partita, di cui si usa
## l'immagine: grande, dalle cosce in su, per il guardaroba (show_big), o il busto fermo per il suo ritratto nel duello
## (portrait), o fermo in piedi accanto agli altri nella prima schermata (stand). Disegna solo mentre serve: chi apre chiama stop quando chiude. Gira a tempo reale.

const MODEL: PackedScene = preload("res://scenes/tamer_model.tscn")
const PIXELS: int = 900
## La figura intera: quanto mondo si vede, a che altezza sta il centro, da quanto in alto si guarda.
const FULL_TALL: float = 2.5
const FULL_MIDDLE: float = 1.13
const FULL_TILT: float = 9.0
## Dove finiscono i piedi in quell'immagine, in parti dell'altezza.
const FEET: float = 0.955
## Grande, dalle cosce in su, visto un po' dal basso (il guardaroba): quanto è l'immagine, da che altezza
## comincia, quanto è alta al minimo e al massimo (con un cappello alto si allarga), quanto posto resta sopra.
const BIG_PIXELS: Vector2i = Vector2i(1200, 860)
const BIG_LOW: float = 0.68
const BIG_TOP: Vector2 = Vector2(2.02, 2.7)
const BIG_ROOM: float = 0.13
const BIG_FOV: float = 34.0
const BIG_TILT: float = -3.0
## Sta di tre quarti; ogni tanto fa un giro intero, piano, così si vede anche dietro.
const BIG_TURN: float = 25.0
const BIG_REST: float = 5.0
const TURN_SPEED: float = 60.0
## La luce sui raggi: più viva che in partita, perché lo scuro non si perda sul colore.
const BIG_LIGHT: Dictionary[StringName, Variant] = {
	&"tone_dark": Color(0.6, 0.6, 0.72), &"tone_middle": Color(1.2, 1.16, 1.1), &"tone_light": Color(1.75, 1.65, 1.45),
	&"rim_color": Color.WHITE, &"rim_strength": 0.9, &"rim_from": 0.6, &"rim_direction": Vector3(0.5, 0.8, -0.2),
	&"light_from": Vector3(-0.45, 0.6, 0.65)}
const AIM_FOLLOW: float = 7.0
## Il ritratto, come quelli del forno (tools/tamer_wardrobe.py, bust): lato, angolo, filo chiaro attorno, da dove
## a dove arriva; se la testa è alta si allarga.
const FACE: int = 256
const FACE_TURN: float = 38.0
const FACE_TILT: float = 4.0
const FACE_EDGE: int = 3
const FACE_EDGE_COLOR: Color = Color(0.89, 0.84, 0.74)
const FACE_LOW: float = 1.195
const FACE_TOP: float = 1.895
const FACE_ROOM: float = 0.03
## Dove sono gli occhi, sul corpo.
const EYES: Vector2 = Vector2(0.042, 1.6)

## Quanto è largo il ritratto e dove ha gli occhi (0-1), dopo portrait.
var eyes: Vector2 = Vector2(0.56, 0.4)
## Quanto è grande l'immagine della figura intera (da dire prima di metterla nella scena).
var pixels: int = PIXELS

var _model: TamerModel
var _camera: Camera3D
var _turn: float = BIG_TURN
# Quanto manca al prossimo giro.
var _rest: float = BIG_REST
var _shown: TamerLook
# Dove si volta quando sta fermo in piedi, e chi è vestito adesso.
var _aim: float = 0.0
var _is_standing: bool = false
var _class: ClassData


func _init() -> void:
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED


func _ready() -> void:
	_model = MODEL.instantiate() as TamerModel
	add_child(_model)
	_model.set_feet_light(Color.TRANSPARENT, 0.0, 0.0)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.current = true
	add_child(_camera)
	_frame(pixels, FULL_TALL, FULL_MIDDLE, FULL_TILT)
	stop()


func _process(delta: float) -> void:
	if _is_standing:
		_face(rad_to_deg(lerp_angle(deg_to_rad(_turn), deg_to_rad(_aim), 1.0 - exp(-AIM_FOLLOW * delta))))
		return
	_rest -= delta
	if _rest > 0.0:
		return
	var left: float = fposmod(BIG_TURN - _turn, 360.0)
	var step: float = TURN_SPEED * delta
	if _rest < -1.0 and left <= step:
		_face(BIG_TURN)
		_rest = BIG_REST
	else:
		_face(_turn + step)


## Lo mostra grande, vestito così; se ha cambiato qualcosa torna di fronte, perché si veda.
func show_big(look: TamerLook, tamer_class: ClassData) -> void:
	if _shown == null or not _shown.is_same(look) or _class != tamer_class:
		_shown = look.copy()
		_class = tamer_class
		_dress(look, tamer_class)
		for what: StringName in BIG_LIGHT:
			_model.paint(what, BIG_LIGHT[what])
		_frame_big(clampf(_top_of(look, tamer_class) + BIG_ROOM, BIG_TOP.x, BIG_TOP.y))
		_rest = BIG_REST
		_face(BIG_TURN)
	if not is_running():
		_run(true)


## In piedi, vestito così, voltato di tanti gradi (aim): non gira, ma respira e si guarda attorno.
## Quando disegna lo dice hold.
func stand(look: TamerLook, tamer_class: ClassData) -> void:
	_is_standing = true
	if _shown != null and _shown.is_same(look) and _class == tamer_class:
		return
	_shown = look.copy()
	_class = tamer_class
	_dress(look, tamer_class)


func aim(degrees: float) -> void:
	_aim = degrees
	if not is_running():
		_face(degrees)


func hold(on: bool) -> void:
	if on != is_running():
		_run(on)


func stop() -> void:
	_turn = BIG_TURN
	_rest = BIG_REST
	_run(false)


func is_running() -> bool:
	return render_target_update_mode != SubViewport.UPDATE_DISABLED


func model() -> TamerModel:
	return _model


## Il suo ritratto vestito così (da aspettare: serve un fotogramma disegnato). Senza schermo è null.
func portrait(look: TamerLook, tamer_class: ClassData) -> Texture2D:
	if DisplayServer.get_name() == "headless":
		return null
	_dress(look, tamer_class)
	var top: float = maxf(FACE_TOP, _top_of(look, tamer_class, [TamerPieceData.Slot.HEAD]) + FACE_ROOM)
	var tall: float = top - FACE_LOW
	eyes = Vector2(0.5 + EYES.x / tall, (top - EYES.y) / tall)
	# Disegnato grande e poi rimpicciolito, così i bordi sono puliti.
	_frame(FACE * 2, tall, (top + FACE_LOW) * 0.5, FACE_TILT)
	_run(true)
	set_process(false)
	_face(FACE_TURN)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image: Image = get_texture().get_image()
	stop()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(FACE, FACE, Image.INTERPOLATE_BILINEAR)
	return ImageTexture.create_from_image(edged(image))


## Un filo chiaro attorno alla figura, perché lo scuro non si perda nelle caselle.
static func edged(image: Image) -> Image:
	var mask: BitMap = BitMap.new()
	mask.create_from_image_alpha(image, 0.5)
	mask.grow_mask(FACE_EDGE, Rect2i(Vector2i.ZERO, image.get_size()))
	var out: Image = Image.create_empty(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
	for y: int in image.get_height():
		for x: int in image.get_width():
			if mask.get_bit(x, y):
				out.set_pixel(x, y, FACE_EDGE_COLOR)
	out.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i.ZERO)
	return out


func _dress(look: TamerLook, tamer_class: ClassData) -> void:
	_model.wear_look(look, tamer_class)
	_model.shade(&"shadow_color", Color.TRANSPARENT)


# Quanto sono alti la testa (e il vestito, se ha qualcosa sulla schiena): il modello è in piedi, come l'ha
# fatto il forno.
func _top_of(look: TamerLook, tamer_class: ClassData, slots: Array[int] = [TamerPieceData.Slot.HEAD, TamerPieceData.Slot.DRESS]) -> float:
	var top: float = 0.0
	for slot: int in slots:
		var part: Node = look.pieces(tamer_class, _model.wardrobe)[slot].model.instantiate()
		var mesh: MeshInstance3D = part.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		top = maxf(top, mesh.mesh.get_aabb().end.y)
		part.free()
	return top


func _run(on: bool) -> void:
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	set_process(on)
	_model.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


func _frame(pixels: int, tall: float, middle: float, tilt: float) -> void:
	size = Vector2i.ONE * pixels
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = tall
	_camera.basis = Basis(Vector3.RIGHT, -deg_to_rad(tilt))
	_camera.position = Vector3.UP * middle + _camera.basis.z * 6.0


func _frame_big(top: float) -> void:
	size = BIG_PIXELS
	var tall: float = top - BIG_LOW
	_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	_camera.fov = BIG_FOV
	_camera.basis = Basis(Vector3.RIGHT, -deg_to_rad(BIG_TILT))
	_camera.position = Vector3.UP * (top + BIG_LOW) * 0.5 + _camera.basis.z * (tall * 0.5 / tan(deg_to_rad(BIG_FOV * 0.5)))


func _face(degrees: float) -> void:
	_turn = fposmod(degrees, 360.0)
	_model.face_now(Vector2.from_angle(PI * 0.5 - deg_to_rad(_turn)))
