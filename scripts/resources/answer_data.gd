class_name AnswerData
extends Resource
## Una risposta alle domande dell'inizio (QuestionsScreen): cosa dice, e a quali linee dà un punto.
## Chi gioca non vede mai quali.

@export var text: String = ""
@export var lines: Array[MonsterData] = []
