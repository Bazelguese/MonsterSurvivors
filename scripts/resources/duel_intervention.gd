class_name DuelIntervention
extends Resource
## L'intervento di una mossa nel turno del boss (docs/PIANO_INTERVENTI.md): il
## suo secondo uso nel duello. Sta nel campo "intervention" di DuelMoveData; una
## mossa che non ce l'ha usa quello di riserva di data/config/duel.tres.

## Mette sé stesso o un muro in mezzo; colpisce il boss mentre attacca; fa
## andare il colpo di lato; tiene in piedi, cura o ricarica.
enum Style { DEFENDS, ASSISTS, DEFLECTS, RESCUES }

## Dove si vede il disegno della mossa: dove dice l'etichetta (il muro davanti al
## bersaglio, gli altri addosso al boss), o attorno al bersaglio.
enum Scene { BY_STYLE, ON_TARGET }

const STYLE_NAMES: PackedStringArray = ["Difende", "Assiste", "Devia", "Soccorre"]

@export var style: Style = Style.ASSISTS
## La frase "Quando attacca il boss: ...", in partita e sulla carta del duello.
@export_multiline var text: String = ""
@export var parts: Array[DuelInterventionPart] = []
@export var scene: Scene = Scene.BY_STYLE


func has(kind: DuelInterventionPart.Kind) -> bool:
	return parts.any(func(part: DuelInterventionPart) -> bool: return part.kind == kind)


## Vero se chi interviene prende lui i colpi.
func takes() -> bool:
	return has(DuelInterventionPart.Kind.TAKE)


## Vero se a fine attacco colpisce il boss.
func strikes() -> bool:
	return parts.any(func(part: DuelInterventionPart) -> bool:
		return part.kind == DuelInterventionPart.Kind.BOSS_LIFE or part.kind == DuelInterventionPart.Kind.REFLECT or (part.kind == DuelInterventionPart.Kind.DAMAGE and part.span != DuelInterventionPart.Span.EACH_HIT))


func style_name() -> String:
	return STYLE_NAMES[style]
