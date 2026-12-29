class_name ShaderWarmup
extends Node
## Prepara gli shader mentre si sceglie la squadra: ne disegna uno alla volta in un puntino
## davanti alla camera, così la scheda video li compila lì e non a metà partita, alla prima
## mossa o al primo evento che li usa. Lo stesso shader disegnato una volta sola o a mucchi
## (MultiMesh) sono due cose diverse per la scheda video: si preparano tutti e due.
## Finito l'elenco si toglie da solo.

signal warmed(count: int)
## A che punto è (0-1), per la schermata di caricamento.
signal progressed(share: float)

@export var config: ShaderWarmupConfig
## Quelli che servono solo in questo posto: terra, alberi e acqua di una mappa.
@export var place_shaders: Array[Shader] = []

var _next: int = 0
var _each: int = 0
# I puntini accesi e i fotogrammi che restano a ognuno.
var _dots: Array[Node] = []
var _left: PackedInt32Array = PackedInt32Array()
var _layer: CanvasLayer


func _ready() -> void:
	# Senza schermo non si disegna niente: non c'è niente da preparare.
	if config == null or DisplayServer.get_name() == "headless":
		set_process(false)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_each = config.per_frame
	_layer = CanvasLayer.new()
	# Sotto le schermate: il puntino non si vede.
	_layer.layer = -1
	add_child(_layer)


## Coperti dalla schermata di caricamento se ne possono fare di più insieme.
func hurry(each: int) -> void:
	_each = maxi(each, 1)


func _process(_delta: float) -> void:
	for k: int in range(_dots.size() - 1, -1, -1):
		_left[k] -= 1
		if _left[k] <= 0:
			_dots[k].queue_free()
			_dots.remove_at(k)
			_left.remove_at(k)
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var total: int = count()
	for k: int in _each:
		if _next < total:
			_warm(_material(_next), camera)
			_next += 1
	progressed.emit(float(_next) / maxi(total, 1))
	if _next == total:
		_show_letters_and_figures(camera)
		_next += 1
	if _next > total and _dots.is_empty():
		warmed.emit(total)
		queue_free()


## Quante cose si preparano in tutto.
func count() -> int:
	return config.shaders.size() + config.materials.size() + place_shaders.size()


func _material(index: int) -> Material:
	var from: int = index - config.shaders.size()
	if from >= 0 and from < config.materials.size():
		return config.materials[from]
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = config.shaders[index] if from < 0 else place_shaders[from - config.materials.size()]
	return material


func _warm(material: Material, camera: Camera3D) -> void:
	if material is ShaderMaterial and (material as ShaderMaterial).shader.get_mode() == Shader.MODE_CANVAS_ITEM:
		var pixel: ColorRect = ColorRect.new()
		pixel.size = Vector2.ONE
		pixel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pixel.material = material
		_show(pixel, _layer)
		return
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * config.dot_size
	var one: MeshInstance3D = MeshInstance3D.new()
	one.mesh = quad
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = 1
	many.set_instance_transform(0, Transform3D.IDENTITY)
	var crowd: MultiMeshInstance3D = MultiMeshInstance3D.new()
	crowd.multimesh = many
	for dot: GeometryInstance3D in [one, crowd]:
		dot.material_override = material
		dot.position = Vector3(0.0, 0.0, -config.dot_distance)
		# Certi shader spostano i punti: senza, la camera potrebbe scartarlo.
		dot.custom_aabb = AABB(Vector3.ONE * -50.0, Vector3.ONE * 100.0)
		_show(dot, camera)


# Le scritte nel mondo ("Livello 2!") e le figure dei mostri hanno materiali che fa Godot da
# solo: si preparano mostrandone una per tipo.
func _show_letters_and_figures(camera: Camera3D) -> void:
	var picture: PlaceholderTexture2D = PlaceholderTexture2D.new()
	picture.size = Vector2.ONE * 4.0
	for on_top: bool in [false, true]:
		var letter: Label3D = Label3D.new()
		letter.text = "1"
		letter.font = Enamel.CONFIG.font
		letter.no_depth_test = on_top
		_place(letter, camera)
	for cut: SpriteBase3D.AlphaCutMode in [SpriteBase3D.ALPHA_CUT_DISABLED, SpriteBase3D.ALPHA_CUT_DISCARD]:
		var figure: Sprite3D = Sprite3D.new()
		figure.texture = picture
		figure.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		figure.alpha_cut = cut
		_place(figure, camera)


func _place(dot: GeometryInstance3D, camera: Camera3D) -> void:
	dot.set(&"pixel_size", config.dot_size / 32.0)
	dot.position = Vector3(0.0, 0.0, -config.dot_distance)
	_show(dot, camera)


func _show(dot: Node, parent: Node) -> void:
	parent.add_child(dot)
	_dots.append(dot)
	_left.append(config.frames_shown)
