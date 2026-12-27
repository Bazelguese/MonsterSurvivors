class_name QuestionsConfig
extends Resource
## Le domande dell'inizio: testi, risposte, sciarpe, tempi e misure (data/config/questions.tres).
## Un mostro nuovo entra nelle domande aggiungendolo ai punti di qualche risposta.

## Quanti mostri escono dal buio alla fine.
const SUGGESTED: int = 3

@export_group("Testi")
@export var love: QuestionData
## A chi ama qualcuno, prima delle sciarpe; a chi no.
@export var color_text: String = ""
@export var alone_text: String = ""
@export var questions: Array[QuestionData] = []
## Quando escono i tre mostri.
@export var monster_text: String = ""

@export_group("Sciarpe")
@export var scarves: Array[ScarfColorData] = []
@export var alone_scarf: ScarfColorData

@export_group("Tempi")
## Il buio prima della prima domanda.
@export var first_dark: float = 1.8
## In quanto il lago esce dal buio, all'inizio.
@export var open_seconds: float = 2.6
## Ogni parola arriva dopo quella prima, e ci mette un po' ad accendersi.
@export var word_gap: float = 0.13
@export var word_seconds: float = 0.55
## Dalla fine della frase alle risposte, e fra una risposta e l'altra.
@export var answers_after: float = 0.55
@export var answer_gap: float = 0.14
## La risposta data resta da sola, poi si spegne e la camera riparte. Il buio viene solo uscendo dal lago.
@export var answered_seconds: float = 0.85
@export var fade_seconds: float = 0.5
@export var dark_seconds: float = 0.35
## A chi non ama nessuno: quanto dura il vento che cade, e quanto si aspetta dopo la frase (non si salta).
@export var no_seconds: float = 2.2
@export var alone_seconds: float = 3.6
## Lui da vicino mentre la sciarpa gli gira attorno, finché non ha finito di mettersela (con
## flight_seconds di LakeConfig prima, dura quanto il suo gesto).
@export var tamer_seconds: float = 6.4
## Fra un mostro e l'altro.
@export var monster_gap: float = 0.75

@export_group("Misure")
@export var text_size: int = 74
@export var answer_size: int = 50
@export var color_size: int = 46
## Fra una risposta e l'altra, nella stessa riga: al più e almeno.
@export var answer_apart: Vector2 = Vector2(110.0, 50.0)
## Le bande nere sopra e sotto, come al cinema.
@export var bars: float = 128.0
## I tre mostri.
@export var monsters_x: PackedFloat32Array = PackedFloat32Array([420.0, 960.0, 1500.0])
@export var monsters_y: float = 690.0
@export var monster_size: float = 330.0
@export var monster_near_size: float = 430.0


## Le tre linee con più punti; a pari punti quella della risposta più recente, poi l'ordine del roster.
func suggest(given: Array[AnswerData], roster: Array[MonsterData]) -> Array[MonsterData]:
	var points: Dictionary[MonsterData, int] = {}
	for k: int in given.size():
		for line: MonsterData in given[k].lines:
			# Un punto vale più di qualunque pareggio; l'ultima risposta vale più di quelle prima.
			points[line] = points.get(line, 0) - points.get(line, 0) % 100 + 100 + k + 1
	var order: Array[MonsterData] = roster.duplicate()
	order.sort_custom(func(a: MonsterData, b: MonsterData) -> bool:
		var first: int = points.get(a, 0)
		var second: int = points.get(b, 0)
		return first > second if first != second else roster.find(a) < roster.find(b))
	return order.slice(0, SUGGESTED)
