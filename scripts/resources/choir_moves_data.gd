class_name ChoirMovesData
extends Resource
## Tutti i movimenti del Coro (data/config/choir_moves.tres, scritti da tools/choir_moves.py).

@export var moves: Array[ChoirMove] = []


func find(id: StringName) -> ChoirMove:
	for move: ChoirMove in moves:
		if move.id == id:
			return move
	return null
