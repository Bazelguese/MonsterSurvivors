class_name RiddleAsk
extends RefCounted
## Un enigma fatto adesso: cosa chiede, di che elemento, a che punto si è e quanti sigilli dà.

var data: RiddleData
var element: TypeData
var seals: int = 1
var done: float = 0.0


func _init(what: RiddleData, worth: int, of: TypeData = null) -> void:
	data = what
	seals = worth
	element = of


## "Usate una mossa di tipo Acqua".
func text() -> String:
	return _filled(data.text)


func short_text() -> String:
	return _filled(data.short_text)


func _filled(words: String) -> String:
	return words.format({"n": data.count, "element": element.display_name if element != null else ""})


## "un sigillo", "due sigilli".
func prize() -> String:
	return "un sigillo" if seals == 1 else "due sigilli" if seals == 2 else "%d sigilli" % seals


## A che punto si è, dove si conta ("3/5"; "" = non si conta).
func progress() -> String:
	return "%d/%d" % [floori(done), data.count] if data.kind in [RiddleData.Kind.FALLS, RiddleData.Kind.UNTOUCHED] else ""


## Se basta lanciare questa mossa per rispondere.
func is_answered_by(move: TechniqueData) -> bool:
	return data.kind == RiddleData.Kind.HARMLESS and move.is_harmless() or data.kind == RiddleData.Kind.ELEMENT and move.type == element
