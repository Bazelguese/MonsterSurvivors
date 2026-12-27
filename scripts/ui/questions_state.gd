class_name QuestionsState
extends RefCounted
## Quello che le domande dell'inizio mostrano in questo momento: lo riempie QuestionsScreen, lo disegna
## QuestionsView.

## Cosa c'è da scegliere: risposte scritte, sciarpe appese, niente (il domatore e basta), i tre mostri.
enum Kind { ANSWERS, SCARVES, TAMER, MONSTERS }
## La frase arriva, si può rispondere, la risposta resta da sola, si spegne, buio.
enum Beat { SAYING, ASKING, ANSWERED, FADING, DARK }

var kind: Kind = Kind.ANSWERS
var beat: Beat = Beat.DARK
## Da quanto dura questo momento, in secondi veri.
var time: float = 0.0
## Quanto dura in tutto, quando si sa (0 = finché non risponde).
var lasts: float = 0.0
var text: String = ""
var answers: PackedStringArray = PackedStringArray()
var scarves: Array[ScarfColorData] = []
var monsters: Array[MonsterData] = []
var looked: int = 0
## Quale domanda è fra quelle dopo la sciarpa (-1 = non è una di quelle).
var question: int = -1
## Ha risposto che non ama nessuno.
var is_alone: bool = false
var scarf: ScarfColorData
## I tasti si leggono solo alla prima domanda.
var has_hint: bool = false


func count() -> int:
	match kind:
		Kind.ANSWERS:
			return answers.size()
		Kind.SCARVES:
			return scarves.size()
		Kind.MONSTERS:
			return monsters.size()
	return 0


## Quanto si vede tutto quello che c'è (0-1).
func shown(fade_seconds: float) -> float:
	match beat:
		Beat.FADING:
			return 1.0 - smoothstep(0.0, fade_seconds, time)
		Beat.DARK:
			return 0.0
	return 1.0
