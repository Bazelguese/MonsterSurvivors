class_name DuskBackdrop
extends Control
## Il tramonto della prima schermata senza i mostri: il sole basso e le sagome a terra. Fa da sfondo al
## titolo e al caricamento, che così passano l'uno nell'altro senza stacco. Le sagome possono scorrere.

const SKY: Shader = preload("res://shaders/dusk_sky.gdshader")
const FIGURE: Shader = preload("res://shaders/dusk_figure.gdshader")
## Il filo di luce, in parti dell'immagine: più lontano dal sole, più di lato.
const RIM: Vector2 = Vector2(0.016, 0.022)
## Una sagoma uscita a sinistra rientra a destra, dopo tanto posto.
const AROUND: float = 2300.0
const OUT: float = 340.0

@export var config: FirstScreenConfig
## Dov'è il sole.
@export var sun: Vector2 = Vector2(1231.0, 500.0)

## Di quanto sono scorse le sagome, in pixel.
var scrolled: float = 0.0

var _props: Array[TextureRect] = []


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var back: ColorRect = ColorRect.new()
	back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	back.mouse_filter = MOUSE_FILTER_IGNORE
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SKY
	paint.set_shader_parameter(&"ground", config.ground)
	paint.set_shader_parameter(&"sun", sun)
	back.material = paint
	add_child(back)
	for k: int in config.prop_kinds.size():
		var prop: TextureRect = figure(config.props[config.prop_kinds[k]])
		prop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(prop)
		_props.append(prop)
	place_props()


## Una figura in ombra davanti al tramonto, da mettere al suo posto con put.
static func figure(texture: Texture2D) -> TextureRect:
	var one: TextureRect = TextureRect.new()
	one.texture = texture
	one.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	one.mouse_filter = MOUSE_FILTER_IGNORE
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = FIGURE
	one.material = paint
	return one


## Mette una figura coi piedi lì. place = centro, piedi, altezza; room = quanto la sua immagine è più
## grande di lei, under = quanto vuoto ha sotto i piedi (in parti dell'altezza dell'immagine).
func put(one: TextureRect, place: Vector3, room: float = 1.0, under: float = 0.0) -> void:
	var share: Vector2 = one.texture.get_size()
	var tall: float = place.z * room
	one.size = Vector2(tall * share.x / share.y, tall)
	one.position = Vector2(place.x - one.size.x * 0.5, place.y - tall * (1.0 - under))
	# La luce arriva da dov'è il sole.
	var side: float = clampf((sun.x - place.x) / 420.0, -1.0, 1.0)
	var thin: float = clampf(240.0 / maxf(place.z, 1.0), 0.3, 1.0)
	(one.material as ShaderMaterial).set_shader_parameter(&"rim", Vector2(side * RIM.x, -RIM.y * (1.0 - 0.35 * absf(side))) * thin / room)


## Rimette le sagome dove sono scorse: quelle più in basso sono più vicine, e corrono di più.
func place_props() -> void:
	for k: int in _props.size():
		var place: Vector3 = config.prop_places[k]
		var near: float = 0.55 + clampf((place.y - config.ground + 14.0) / 30.0, 0.0, 1.0) * 0.45
		if scrolled > 0.0:
			place.x = fposmod(place.x - scrolled * near + OUT, AROUND) - OUT
		put(_props[k], place)
