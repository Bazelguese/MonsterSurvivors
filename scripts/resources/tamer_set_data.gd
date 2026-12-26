class_name TamerSetData
extends Resource
## Un set del domatore: i tre pezzi pensati insieme. Lo scrive tools/tamer_wardrobe.py in data/tamer/sets/.

@export var title: String = ""
@export var head: TamerPieceData
@export var hands: TamerPieceData
@export var dress: TamerPieceData


func pieces() -> Array[TamerPieceData]:
	return [head, hands, dress]
