class_name BossModelConfig
extends Resource
## Come si vede il boss in 3D (BossModel): grandezza, toni e luce. Un file:
## data/config/boss_model.tres.

## Quante volte più grande del modello (alto 2,24): così è alto quanto i boss di prima.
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
## Quanto brillano gli occhi, i suoi e quelli nella gabbia.
@export var eye_boost: Vector3 = Vector3.ONE
