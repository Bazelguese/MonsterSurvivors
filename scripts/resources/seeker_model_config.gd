class_name SeekerModelConfig
extends Resource
## Il Cercatore, il boss con la testa nella pancia (SeekerModel): grandezza, luce e buio. Un file:
## data/config/seeker_model.tres.

## Quante volte più grande del modello (curvo è alto 3,3, con la testa fuori 4,4).
@export var size: float = 1.0
## Da dove arriva il chiarore, visto da chi guarda.
@export var light_from: Vector3 = Vector3(-0.6, 0.75, 0.45)
## Per quanto si moltiplica il tessuto in ombra, a mezza luce e in luce.
@export var tone_dark: Vector3 = Vector3.ONE
@export var tone_middle: Vector3 = Vector3.ONE
@export var tone_light: Vector3 = Vector3.ONE
## Dove si passa da un tono all'altro: scuro-medio (x, y), medio-chiaro (z, w).
@export var steps: Vector4 = Vector4(0.25, 0.6, 0.55, 0.92)
## Il filo di luce della luna sui bordi.
@export var rim_color: Vector3 = Vector3.ONE
@export var rim_strength: float = 0.0
@export_range(0.0, 1.0) var rim_from: float = 0.35
@export var eye_boost: Vector3 = Vector3.ONE

@export_group("La pancia")
## Mezza larghezza e mezza altezza, e quanto è inclinata: sono i numeri del forno (tools/seeker_body.py, GUT_SIZE e GUT_TURN).
@export var gut_size: Vector2 = Vector2.ONE
@export var gut_tilt: float = 0.0
## Collo e testa: a che profondità cominciano a scurirsi, e dove non si vedono più.
@export var gut_dark: Vector2 = Vector2(0.1, -0.2)

@export_group("Movimenti")
## In quanto passa da un movimento all'altro.
@export var blend_seconds: float = 0.2
