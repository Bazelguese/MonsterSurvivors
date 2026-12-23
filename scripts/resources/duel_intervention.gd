class_name DuelIntervention
extends Resource
## L'intervento di una mossa nel turno del boss (docs/PIANO_INTERVENTI.md): il
## suo secondo uso nel duello. Sta nel campo "intervention" di DuelMoveData; una
## mossa che non ce l'ha usa quello di riserva di data/config/duel.tres.

## Mette sé stesso o un muro in mezzo; colpisce il boss mentre attacca; fa
## andare il colpo di lato; tiene in piedi, cura o ricarica.
enum Style { DEFENDS, ASSISTS, DEFLECTS, RESCUES }

const STYLE_NAMES: PackedStringArray = ["Difende", "Assiste", "Devia", "Soccorre"]

@export var style: Style = Style.ASSISTS
## La frase "Quando attacca il boss: ...", in partita e sulla carta del duello.
@export_multiline var text: String = ""
@export var parts: Array[DuelInterventionPart] = []


func style_name() -> String:
	return STYLE_NAMES[style]
