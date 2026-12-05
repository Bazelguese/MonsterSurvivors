class_name MoveAlterationsConfig
extends Resource
## Le alterazioni dei 17 gesti (MOSSE.md, sezione 5, "Le alterazioni per
## gesto"; passo M10 del piano delle mosse), 2 per gesto, scritte una volta
## sola per tutte le mosse che hanno quel gesto, e i nomi e i colori delle sei
## famiglie. I valori veri sono in data/config/move_alterations.tres; la
## legge MoveUpgradesConfig (alterations), che tiene la regola dei 3 tipi.

## Le alterazioni dei gesti: 2 per gesto (MoveAlterationData.gesture), nello
## stesso ordine della tabella di MOSSE.md (la prima e la seconda).
@export var gesture_alterations: Array[MoveAlterationData] = []
## I nomi delle famiglie (MoveAlterationData.Family, nello stesso ordine).
@export var family_names: PackedStringArray = PackedStringArray()
## Il colore dei pallini di ogni famiglia (nello stesso ordine).
@export var family_colors: PackedColorArray = PackedColorArray()


## Le 2 alterazioni del gesto gesture (prima e seconda; vuoto se nessuna).
func of_gesture(gesture: TechniqueData.Gesture) -> Array[MoveAlterationData]:
	var list: Array[MoveAlterationData] = []
	if gesture == TechniqueData.Gesture.NONE:
		return list
	for alteration: MoveAlterationData in gesture_alterations:
		if alteration != null and alteration.gesture == gesture:
			list.append(alteration)
	return list


## Tutte le alterazioni della mossa move (anche quelle non ancora nel gioco):
## le 2 del suo gesto, meno quelle che la mossa sostituisce
## (TechniqueData.replaced_gesture_alterations), e le sue. Nessuna per le
## firme e le tecniche fuori dal metodo delle mosse (risposta 4 di Davide).
func alterations_for(move: TechniqueData) -> Array[MoveAlterationData]:
	var list: Array[MoveAlterationData] = []
	if move == null or move.move_kind == TechniqueData.MoveKind.SIGNATURE or move.move_kind == TechniqueData.MoveKind.NONE:
		return list
	var of_gesture: Array[MoveAlterationData] = of_gesture(move.gesture)
	for k: int in of_gesture.size():
		if not move.replaced_gesture_alterations.has(k + 1):
			list.append(of_gesture[k])
	for alteration: MoveAlterationData in move.alterations:
		if alteration != null:
			list.append(alteration)
	return list


## Il nome della famiglia.
func family_name(family: MoveAlterationData.Family) -> String:
	return family_names[family] if family < family_names.size() else ""


## Il colore dei pallini della famiglia.
func family_color(family: MoveAlterationData.Family) -> Color:
	return family_colors[family] if family < family_colors.size() else Color.WHITE
