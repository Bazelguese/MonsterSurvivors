class_name TamerSetData
extends Resource
## Un set del domatore: i tre pezzi pensati insieme. Lo scrive tools/tamer_wardrobe.py in data/tamer/sets/.
## I pezzi si caricano la prima volta che servono: l'elenco dei set da solo pesa poco.

@export var title: String = ""
## Come lo presenta il guardaroba: una frase, il suo colore, il ritratto.
@export_multiline var phrase: String = ""
## Il tema, comune a tre set: nel guardaroba è una riga. Vuoto per gli abiti di classe.
@export var theme: String = ""
@export var color: Color = Color.GRAY
@export var face: Texture2D
## Quello che una classe porta già di suo (campo tamer_set di ClassData): nel guardaroba non è una casella.
@export var of_class: bool = false
@export_file("*.tres") var head_file: String = ""
@export_file("*.tres") var hands_file: String = ""
@export_file("*.tres") var dress_file: String = ""

var head: TamerPieceData:
	get:
		return piece(TamerPieceData.Slot.HEAD)
var hands: TamerPieceData:
	get:
		return piece(TamerPieceData.Slot.HANDS)
var dress: TamerPieceData:
	get:
		return piece(TamerPieceData.Slot.DRESS)

var _loaded: Array[TamerPieceData] = [null, null, null]


func piece(slot: TamerPieceData.Slot) -> TamerPieceData:
	if _loaded[slot] == null:
		_loaded[slot] = load(([head_file, hands_file, dress_file] as Array[String])[slot]) as TamerPieceData
	return _loaded[slot]


func pieces() -> Array[TamerPieceData]:
	return [head, hands, dress]
