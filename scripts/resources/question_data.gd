class_name QuestionData
extends Resource
## Una domanda dell'inizio (QuestionsScreen).

@export var text: String = ""
## Come si fa a chi non ama nessuno ("" = uguale).
@export var text_if_alone: String = ""
@export var answers: Array[AnswerData] = []


func asked(is_alone: bool) -> String:
	return text_if_alone if is_alone and text_if_alone != "" else text
