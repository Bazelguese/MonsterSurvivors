class_name EliteBonesConfig
extends Resource
## Gli élite con le ossa (EliteBones; docs/superpowers/specs/2026-12-29-elite-con-le-ossa-design.md): chi ce
## l'ha, passi, tempi. I valori veri sono in data/config/elite_bones.tres. I secondi sono di gioco. Sono solo
## da vedere: quando un colpo arriva, quanto dura a terra e dove sta un élite lo decidono orda ed EliteAttacks.

## Le linee i cui élite hanno le ossa. Vuoto = tutte quelle che hanno lo scheletro.
@export var lines: Array[MonsterData] = []
## Che movimento fa ogni mossa (role_of), lo stesso della squadra.
@export var moves: FieldBonesConfig
## Prima di guardare lì: il movimento di chi colpisce con una parte del corpo, se il suo scheletro ce l'ha.
@export var part_roles: Dictionary[TechniqueData.BodyPart, String] = {}
## Poi: il movimento di certi gesti, se per un élite è diverso da quello della squadra (la scossa attorno a sé si pianta a terra).
@export var gesture_roles: Dictionary[TechniqueData.Gesture, String] = {}
## Una firma non ha un gesto: vale come la si gioca nel duello.
@export var act_roles: Dictionary[DuelMoveData.Act, String] = {}

@export_group("Passo")
## I passi che può fare; si prende il più lento che ci sta dietro.
@export var gaits: PackedStringArray = ["go", "prowl", "run", "gallop"]
@export_range(0.0, 5.0, 0.05) var move_min_speed: float = 0.35
@export_range(0.1, 1.0, 0.05) var pace_min: float = 0.3
## Sotto questa quota un passo si vede al rallentatore: appena uno più lento basta, si passa a quello.
@export_range(0.1, 1.0, 0.05) var pace_lazy: float = 0.65
@export_range(1.0, 4.0, 0.05) var pace_max: float = 1.5
## Fin qui, se il passo dopo andrebbe al rallentatore.
@export_range(1.0, 4.0, 0.05) var pace_hurried: float = 1.75
## Quanto è alto un élite come gli altri: chi è più piccolo (la prima creatura) può fare passettini più svelti di pace_max.
@export_range(0.5, 8.0, 0.1) var common_side: float = 2.8
## Quanto la velocità deve scendere sotto la soglia prima di tornare al passo più lento (quota).
@export_range(0.0, 0.5, 0.01) var gait_room: float = 0.15
@export_range(0.0, 0.5, 0.01) var speed_seconds: float = 0.12
@export_range(0.0, 0.5, 0.01) var blend_seconds: float = 0.14

@export_group("Colpi")
## Gli ultimi secondi del segno a terra: è lì che il colpo parte. Prima si carica.
@export_range(0.02, 0.5, 0.01) var strike_seconds: float = 0.14
## Dopo: quanto resta sul colpo e quanto ci mette a tornare.
@export var after_seconds: Vector2 = Vector2(0.16, 0.35)
## Il colpo dato col corpo a chi gli sta addosso: arriva, resta, torna.
@export var touch_seconds: Vector3 = Vector3(0.07, 0.12, 0.2)

## I movimenti che si tengono per tutto il segno (il richiamo al cielo), invece di caricare piano e scattare; e in quanto ci si mette in posa.
@export var held_roles: PackedStringArray = ["call"]
@export_range(0.05, 1.5, 0.01) var held_rise: float = 0.38

## Quando perde una tacca di Squilibrio trasale, e in tanto tempo al più riprende a camminare.
@export_range(0.1, 2.0, 0.01) var flinch_seconds: float = 0.65

@export_group("A terra")
## Da quanti secondi prima di essere di nuovo in piedi comincia a rialzarsi.
@export_range(0.0, 2.0, 0.05) var rise_early: float = 0.55
## Quanto ci mette l'orda a rimetterlo in piedi (sprite_anim.tres, rise_seconds): il gesto finisce lì.
@export_range(0.0, 2.0, 0.05) var rise_late: float = 0.3
## Battuto, cade più in fretta: subito dopo comincia a strizzarsi.
@export_range(0.5, 4.0, 0.05) var defeat_pace: float = 1.35
## E la botta lo porta dove si farà il patto, in tanti secondi.
@export_range(0.05, 1.0, 0.01) var defeat_slide_seconds: float = 0.3

## In quanto l'ombra passa da zampa per zampa (in piedi) a un'ombra sola (steso).
@export_range(0.01, 1.0, 0.01) var plant_seconds: float = 0.3

@export_group("Umori")
## Stordito si affloscia: in quanto si sente.
@export_range(0.01, 2.0, 0.01) var mood_seconds: float = 0.25
@export_group("")


## Se gli élite di quella linea hanno il corpo.
func has_body(monster: MonsterData) -> bool:
	return monster != null and (lines.is_empty() or lines.has(monster))


## Il movimento con cui carica e lancia una mossa, fra quelli che il suo scheletro ha.
func role_of(move: TechniqueData, roles: Dictionary) -> String:
	if move == null:
		return "hit"
	var of_part: String = part_roles.get(move.body_part, "")
	if roles.has(of_part):
		return of_part
	var role: String = moves.role_of(move) if moves != null else "hit"
	if gesture_roles.has(move.gesture):
		role = gesture_roles[move.gesture]
	elif move.gesture == TechniqueData.Gesture.NONE and move.duel != null and moves != null and not moves.effect_roles.has(move.effect):
		role = act_roles.get(move.duel.act, role)
	return role if roles.has(role) else "hit"
