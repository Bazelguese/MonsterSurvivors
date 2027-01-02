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
## Passaggi che vogliono un tempo loro.
@export var blends: Dictionary[StringName, float] = {}
## Per quanto, dopo un colpo, non sobbalza di nuovo.
@export var hit_rest_seconds: float = 0.35
## Quanta strada fa un giro del passo, in unità del modello (WALK_WAY di tools/seeker_moves.py).
@export var walk_way: float = 1.0
## Quando tocca terra cadendo, prima e dopo metà vita (FALL_AT e OUT_FALL_AT del forno).
@export var fall_at: Vector2 = Vector2.ONE
## Quando arriva ogni colpo (BLOWS del forno), e quando la pancia rigetta.
@export var strike_at: Dictionary[StringName, PackedFloat32Array] = {}
## E quando chi viene preso non è più al suo posto: la mano, la pancia o la bocca gli si chiude addosso.
@export var grip_at: Dictionary[StringName, float] = {}
@export var water_at: Dictionary[StringName, PackedFloat32Array] = {}

@export_group("Chi guarda")
## Durante quali movimenti si volta verso chi guarda (gli agguati sempre).
@export var watches: Array[StringName] = []
## In quanto si volta, e al più di quanti gradi: gli occhi dentro, e la testa.
@export var watch_seconds: float = 0.5
@export var watch_beasts: float = 30.0
@export var watch_head: float = 40.0

@export_group("Luci")
## La parte che sta per colpire si accende: da quando a quando, in ogni colpo; quanto, e quanto è larga.
@export var menace: Dictionary[StringName, Vector2] = {}
## Sopra quale osso si accende, per chi non colpisce con la mano sinistra.
@export var menace_on: Dictionary[StringName, String] = {}
@export var menace_most: float = 1.0
@export var menace_reach: float = 2.0
## A metà vita: quando ti vede, e quanto divampano gli occhi.
@export var sees_at: float = 5.75
@export var sees_glow: float = 1.5
## Quanti occhi ha in tutto, e nella fine quando si spengono: da, a quelli dentro; poi i suoi.
@export var eyes: int = 22
@export var eyes_off: Vector3 = Vector3(7.2, 9.0, 9.6)

@export_group("L'acqua nera")
@export var water_color: Color = Color(0.05, 0.06, 0.10)
@export var ring_colors: Array[Color] = []
## Quante gocce e quanti collari per getto, quanto volano, fin dove (se non guarda nessuno), e in quanto si asciuga la chiazza.
@export var water_drops: int = 68
@export var water_rings: int = 4
@export var water_seconds: float = 0.5
@export var water_far: float = 3.2
@export var water_dries: float = 2.6
