class_name MarkLook
extends Resource
## Come si disegna il segno a terra di un colpo in arrivo (GroundMark, shader danger_mark).
## Tre aspetti scelti da Davide il 2026-12-28: data/marks/boss.tres, elite.tres, place.tres.

## CRACKS: buio a puntini, una fila di brace e dietro le crepe. SHADE: senza crepe.
## VEIL: un velo leggero che si tinge piano, senza brace. SHADOW: un'ombra nera che si allarga dal centro.
enum Fill { CRACKS, SHADE, VEIL, SHADOW }
## GLOW: una luce che dal limite sfuma in dentro. CRACK: una linea sottile e spezzata.
enum Rim { GLOW, CRACK }

@export var fill: Fill = Fill.SHADE
@export var rim: Rim = Rim.GLOW

@export_group("Colori")
## Colpisce anche il domatore: la luce e il buio.
@export var danger_hot: Color = Color.WHITE
@export var danger_deep: Color = Color.BLACK
## Colpisce solo i nemici, o è la mano piantata da colpire.
@export var safe_hot: Color = Color.WHITE
@export var safe_deep: Color = Color.BLACK

@export_group("Bordo")
## Quanto è acceso all'inizio della carica e quando il colpo sta per arrivare.
@export var rim_force: Vector2 = Vector2.ONE
## Quanto pulsa (0 = fermo).
@export_range(0.0, 1.0) var rim_pulse: float = 0.0
## Fin dove sfuma in dentro la luce di GLOW, in unità; nelle aree piccole di meno.
@export var glow_width: float = 1.0
## La linea di CRACK: quanto è larga, in unità.
@export var crack_width: float = 0.05


## Dà i suoi numeri al materiale di un segno.
func teach(paint: ShaderMaterial) -> void:
	paint.set_shader_parameter(&"fill", fill)
	paint.set_shader_parameter(&"rim", rim)
	paint.set_shader_parameter(&"rim_force", rim_force)
	paint.set_shader_parameter(&"rim_pulse", rim_pulse)
	paint.set_shader_parameter(&"glow_width", glow_width)
	paint.set_shader_parameter(&"crack_width", crack_width)
