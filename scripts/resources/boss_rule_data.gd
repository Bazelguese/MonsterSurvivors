class_name BossRuleData
extends Resource
## La regola di un boss nel duello, una sola a testa (docs/PIANO_BOSS_SORTEGGIO.md, sezione
## 2). Un file .tres per regola in data/bosses/rules/; i conti li fa DuelBossRule.

enum Kind {
	## Prende una carica a ogni giro; a count, il suo attacco colpisce tutti i mostri: chi non
	## è il bersaglio ne prende amount parti. A terra si scarica.
	CHARGE,
	## Dopo l'attacco speciale resta piantato: il giro dopo fa count attacchi in meno.
	STUCK,
	## A inizio giro chiede un elemento della squadra: se la prima mossa è di quello, count
	## colpi di Squilibrio.
	RIDDLE,
	## Il primo attacco normale di ogni turno copia l'ultima mossa che lo ha colpito: elemento e
	## forma. Sotto metà vita non copia più: va contro l'ultimo mostro che ha agito.
	MIMIC,
}
## Che forma ha una mossa, per chi la copia: da vicino o da lontano; un colpo, più colpi, una zona.
enum Shape { NEAR_ONE, NEAR_MANY, NEAR_ALL, FAR_ONE, FAR_MANY, FAR_ALL }

@export var kind: Kind = Kind.CHARGE
@export var display_name: String = ""
## Cosa fa, in una frase: si legge sulla mappa della brughiera.
@export_multiline var text: String = ""
@export var count: int = 0
@export var amount: float = 0.0

@export_group("Ti imita")
## Per ogni Shape l'attacco con cui la copia: elemento, disegno e se è fisico li mette la mossa. Il
## nome è come si legge ("tre morsi"); il danno si moltiplica per amount.
@export var echoes: Array[BossAttackData] = []
## I gesti (TechniqueData.Gesture) che prendono una zona, e quelli in cui il mostro va dal boss.
@export var area_gestures: PackedInt32Array = PackedInt32Array()
@export var near_gestures: PackedInt32Array = PackedInt32Array()


## Che forma ha una mossa. drawn = la sua versione da duello (null = l'attacco base).
func shape_of(move: TechniqueData, drawn: DuelMoveData) -> Shape:
	if move == null or drawn == null:
		return Shape.NEAR_ONE
	var near: bool = move.gesture in near_gestures
	var area: bool = move.gesture in area_gestures
	if drawn.act == DuelMoveData.Act.BY_ZONE:
		near = move.effect == TechniqueData.Effect.LEAP_AND_BURN
	elif drawn.act != DuelMoveData.Act.BY_GESTURE:
		near = drawn.act in [DuelMoveData.Act.ASSAULT, DuelMoveData.Act.LEAP]
		if move.gesture == TechniqueData.Gesture.NONE:
			# Le firme non hanno un gesto: lo dice la loro forma.
			area = not near and move.shape != TechniqueData.Shape.LINE
	elif drawn.delayed:
		# Al lancio la posa a terra e basta.
		near = false
	var out: int = 0
	if drawn.hits > 1 or drawn.chain:
		out = 1
	elif area:
		out = 2
	elif drawn.hit_beats.size() > 1:
		out = 1
	return (out + (0 if near else 3)) as Shape
