## Gli obiettivi che oggi nessun mostro ha più (passo N7: Thunderhead al lemure e
## Coup de Grâce alla tartaruga sono usciti dalle liste). Il conto c'è ancora, per i
## mostri che verranno: le prove lo tengono d'occhio rimettendo qui la riga di prima.
class_name GoalSamples
extends RefCounted


static func give_thunderhead(lemur: MonsterData) -> MoveEntry:
	return _give(lemur, "Thunderhead", load("res://data/moves/lightning/thunderhead.tres"), MoveEntry.Goal.ENEMIES_CHARGED, "nemici carichi")


static func give_coup_de_grace(turtle: MonsterData) -> MoveEntry:
	var entry: MoveEntry = _give(turtle, "Coup de Grâce", load("res://data/moves/metal/coup_de_grace.tres"), MoveEntry.Goal.HOOKED_CLAMP_BITES, "nemici all'amo morsi da Clamp Down")
	entry.goal_techniques = [load("res://data/moves/signatures/clamp_down.tres") as TechniqueData]
	return entry


static func _give(monster: MonsterData, name: String, move: TechniqueData, goal: MoveEntry.Goal, text: String) -> MoveEntry:
	var entry: MoveEntry = MoveEntry.new()
	entry.move = move
	entry.planned_name = name
	entry.goal = goal
	entry.goal_count = 50
	entry.goal_text = text
	# Una copia dell'elenco: vale solo in questa prova.
	var goals: Array[MoveEntry] = monster.goal_moves.duplicate()
	if goal == MoveEntry.Goal.ENEMIES_CHARGED:
		goals.push_front(entry)
	else:
		goals.append(entry)
	monster.goal_moves = goals
	return entry
