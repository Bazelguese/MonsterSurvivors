class_name VfxSheet
extends Resource
## Un effetto già disegnato, come foglio di fotogrammi in pixel art.
## Questi file li scrive il forno (tools/vfx_bake.py) in data/vfx/: non vanno
## ritoccati a mano, si rinforna.
## Il foglio non contiene colori: ogni pixel dice che gradino della scala di
## colori usare e quanta luce sommare. Il colore lo mette lo shader, con la
## scala dell'elemento del colpo.

## Il foglio: fotogrammi in griglia, da sinistra a destra e dall'alto in basso.
@export var texture: Texture2D
## Larghezza e altezza di un fotogramma, in pixel.
@export var frame_size: Vector2i = Vector2i.ZERO
## Fotogrammi per riga, e quanti in tutto.
@export var columns: int = 1
@export var frame_count: int = 1
## Fotogrammi al secondo con cui è stato disegnato.
@export var fps: float = 30.0
## Il pixel che va messo sul punto colpito (per gli effetti in piedi è dove
## toccano terra; per quelli stesi è da dove partono).
@export var origin: Vector2 = Vector2.ZERO
## Quanti pixel fa un'unità del gioco.
@export var pixels_per_unit: float = 16.0
## Effetti che restano: i primi intro_frames si vedono una volta, i
## loop_frames seguenti si ripetono finché dura, gli ultimi chiudono.
## Con loop_frames = 0 l'effetto si vede una volta sola, dall'inizio alla fine.
@export var intro_frames: int = 0
@export var loop_frames: int = 0
## La misura per cui è disegnato, in unità: raggio per i cerchi, lunghezza
## per coni e getti. Il gioco lo ingrandisce o rimpicciolisce da qui.
@export var radius: float = 1.0
## Steso a terra e girato nella direzione del colpo (coni, getti) invece che
## in piedi davanti alla camera.
@export var flat: bool = false
## Per i coni: l'apertura per cui è disegnato. Per i getti: la larghezza.
@export var angle_degrees: float = 0.0
@export var width: float = 0.0


## Quanto dura, in secondi, se si vede una volta sola.
func seconds() -> float:
	return frame_count / fps


## Vero se è disegnato attorno al suo punto (i cerchi), falso se parte da lì e
## va avanti (coni e getti).
func is_centered() -> bool:
	return absf(origin.x - frame_size.x * 0.5) < frame_size.x * 0.2


## Il materiale che riproduce questo foglio con le scale di colori date.
## Gli effetti vengono coperti dai mostri che gli stanno davanti; con
## on_top = true si vedono sempre, sopra a tutto (i numeri del danno).
func material(ramps: VfxRamps, brightness: float, on_top: bool = false) -> ShaderMaterial:
	var made: ShaderMaterial = ShaderMaterial.new()
	var path: String = "res://shaders/vfx_flat.gdshader" if flat else "res://shaders/vfx_upright.gdshader"
	if on_top:
		path = "res://shaders/vfx_overlay.gdshader"
	made.shader = load(path) as Shader
	made.render_priority = 2 if on_top else 0 if flat else 1
	made.set_shader_parameter(&"sheet", texture)
	made.set_shader_parameter(&"grid", Vector2(columns, ceili(float(frame_count) / columns)))
	made.set_shader_parameter(&"frame_px", Vector2(frame_size))
	made.set_shader_parameter(&"ramps", ramps.shader_ramps())
	made.set_shader_parameter(&"grey", ramps.shader_grey())
	made.set_shader_parameter(&"warm", ramps.shader_warm())
	made.set_shader_parameter(&"brightness", brightness)
	return made
