class_name FieldBonesConfig
extends Resource
## I mostri con lo scheletro nella partita (docs/PIANO_SCHELETRI.md, passo SK5): passi, tempi e
## soglie. Chi ce l'ha lo dice bones_on_field di MonsterData. I valori veri sono in
## data/config/field_bones.tres; senza questo file la Squadra muove i disegni interi, come prima.
## I tempi sono secondi di gioco: nel Focus rallentano con il resto.

@export_group("Passo")
## Sopra questa velocità (unità al secondo) si muove invece di stare fermo.
@export_range(0.0, 5.0, 0.05) var move_min_speed: float = 0.4
## Quanto può correre o rallentare un passo rispetto a com'è scritto. Oltre, si passa al passo più
## veloce; dopo l'ultimo i piedi restano indietro (negli scatti non si vede).
@export_range(0.1, 1.0, 0.05) var pace_min: float = 0.6
@export_range(1.0, 4.0, 0.05) var pace_max: float = 1.6
## Quanto la velocità deve scendere sotto la soglia prima di tornare al passo più lento (quota).
@export_range(0.0, 0.5, 0.01) var gait_room: float = 0.15
## In quanto si sente un cambio di velocità, e in quanto si passa da un movimento all'altro.
@export_range(0.0, 0.5, 0.01) var speed_seconds: float = 0.06
@export_range(0.0, 0.5, 0.01) var blend_seconds: float = 0.09

@export_group("Attacchi")
## Quanto dura ogni pezzo di un attacco: arriva addosso, resta lì, torna. La carica non c'è: in
## partita il colpo parte subito.
@export var strike_seconds: Vector3 = Vector3(0.07, 0.14, 0.16)
## Lo stesso per il lancio di una mossa, che si guarda più da vicino.
@export var cast_seconds: Vector3 = Vector3(0.08, 0.26, 0.24)
## Dopo il colpo, se intanto si sposta, torna a correre senza finire il gesto.
@export var breaks_off: bool = true
## Il movimento di ogni gesto di mossa, nell'ordine di TechniqueData.Gesture (nomi di RigData.roles).
@export var gesture_roles: PackedStringArray
## Quello delle mosse firma, che non hanno un gesto: per effetto (TechniqueData.Effect).
@export var effect_roles: Dictionary[TechniqueData.Effect, String]

@export_group("Umori")
## Sotto questa quota di vita è stanco (nel duello è lo stesso numero, in duel_stage.tres).
@export_range(0.0, 1.0, 0.01) var tired_life: float = 0.33
## In quanto si sentono e si spengono stanchezza e attesa del lancio.
@export_range(0.01, 2.0, 0.01) var mood_seconds: float = 0.25
## Fra un sussulto per un colpo preso e l'altro passa almeno questo tempo.
@export_range(0.0, 3.0, 0.05) var hurt_rest_seconds: float = 0.5

@export_group("Sella")
## Quanto il domatore si piega con la schiena di chi galoppa (1 = tutto: lo si vede dondolare).
@export_range(0.0, 1.0, 0.05) var saddle_lean: float = 0.35
@export_group("")


## Il movimento con cui si lancia una mossa.
func role_of(move: TechniqueData) -> String:
	if effect_roles.has(move.effect):
		return effect_roles[move.effect]
	return gesture_roles[move.gesture] if move.gesture < gesture_roles.size() else "hit"
