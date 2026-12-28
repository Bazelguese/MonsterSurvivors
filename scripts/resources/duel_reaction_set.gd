class_name DuelReactionSet
extends Resource
## Le 28 reazioni del duello. Vuoto in duel.tres (campo reactions) vuol dire spente: allora
## valgono i tre effetti di prima (reaction_rules).

@export var list: Array[DuelReactionData] = []


func of(reaction: ReactionData) -> DuelReactionData:
	for data: DuelReactionData in list:
		if data.reaction == reaction:
			return data
	return null
