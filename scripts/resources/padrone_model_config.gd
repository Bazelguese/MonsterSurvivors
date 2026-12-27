class_name PadroneModelConfig
extends Resource
## Il Padrone, il boss con la faccia del suo padrone addosso (PadroneModel): grandezza e luce. Un file:
## data/config/padrone_model.tres.

## Quante volte più grande del modello (in piedi alto circa 4,8): così supera di poco gli altri boss.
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

@export_group("Movimenti")
## In quanto passa da un movimento all'altro, e i passaggi che vogliono un tempo loro.
@export var blend_seconds: float = 0.2
@export var blends: Dictionary[StringName, float] = {}
## Per quanto, dopo un colpo, non sobbalza di nuovo.
@export var hit_rest_seconds: float = 0.35
## Quanta strada fa un giro del passo, in unità del modello: camminata in piedi e a quattro zampe, corsa. Sono i numeri del
## forno (tools/padrone_moves.py, WALK_WAY e RUN_WAY): con altri i piedi pattinerebbero.
@export var walk_way: Vector2 = Vector2.ONE
@export var run_way: float = 1.0
## Quando tocca terra cadendo, in piedi e a quattro zampe (FALL_AT del forno).
@export var fall_at: Vector2 = Vector2.ONE

@export_group("Metà vita")
## Quanti secondi prima del cambio partono i brandelli, così quando il corpo cambia lo coprono già.
@export var shreds_lead: float = 0.1
## Quando cambia corpo i brandelli del cappotto coprono il cambio: quanti, di che colore, uno su cinque della sciarpa.
@export var shreds: int = 40
@export var shred_color: Color = Color.WHITE
@export var scarf_color: Color = Color.WHITE

@export_group("La sua fine")
## Quando gli occhi cominciano a spegnersi e in quanti secondi, dall'inizio del movimento.
@export var eyes_from: float = 8.6
@export var eyes_fade: float = 1.0
