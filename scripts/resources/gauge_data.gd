class_name GaugeData
extends Resource
## La riserva di un mostro delle linee entrate dopo le prime otto: il calore dello scarabeo,
## gli anelli del barracuda, i sigilli della sfinge. Come si riempie lo dice fill; la
## spendono le mosse (TechniqueData, gruppo "Riserva del mostro"). La tiene SquadGauges.
## Sta nel campo gauge di MonsterData; vuoto = non ne ha una.

## NEAR_BURNING: sale vicino ai nemici che bruciano, chiunque li abbia accesi; lontano scende.
## STANDING: ne arriva uno ogni tanto, finché il mostro sta fermo.
## RIDDLES: la riempie solo chi risponde agli enigmi.
enum Fill { NEAR_BURNING, STANDING, RIDDLES }

## Come si chiama ("Calore"), e di che cosa si parla quando ne manca ("anello").
@export var display_name: String = ""
@export var unit: String = ""
@export var fill: Fill = Fill.NEAR_BURNING
## RIDDLES: cosa può chiedere, e ogni quanto.
@export var riddles: RiddleConfig
## Quanta ne sta, stadio per stadio.
@export var maximums: PackedInt32Array = PackedInt32Array([10])
## Secondi di gioco per salire di uno.
@export var seconds_each: float = 1.0
## NEAR_BURNING: quanto vicino deve bruciare qualcuno.
@export var radius: float = 0.0
## Quanto scende al secondo quando non sale (0 = non scende mai).
@export var fade_per_second: float = 0.0
## Quanto è più larga l'area dell'attacco base a riserva piena (1 = il doppio), in proporzione.
@export var base_area_bonus: float = 0.0


func maximum_at(stage: int) -> int:
	return maximums[clampi(stage, 0, maximums.size() - 1)] if not maximums.is_empty() else 0


## Quanto ce n'è, da leggere: "7/10".
static func text(value: float, maximum: float) -> String:
	return "%d/%d" % [floori(value + 0.001), roundi(maximum)]
