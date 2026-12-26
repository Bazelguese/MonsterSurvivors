class_name MonsterLevelsConfig
extends Resource
## Esperienza e livelli di ogni mostro. I valori veri sono in
## data/config/monster_levels.tres. Segnaposto (vedi DESIGN.md, "I mostri",
## "Livello del mostro"). Quanto crescono le statistiche a ogni livello è in
## MonsterStatsConfig.

## Esperienza che un nemico sconfitto dà al mostro che gli ha dato il colpo
## finale (per l'All-Out si divide fra i mostri della squadra).
@export var xp_per_enemy: float = 0.0
## Esperienza che serve per passare dal livello 1 al 2, e quanta in più per
## ogni livello dopo (come il livello del giocatore).
@export var first_level_xp: float = 0.0
@export var xp_growth_per_level: float = 0.0
## Riserva (docs/PIANO_RISERVA.md): quanta della quota media di chi è in campo
## (esperienza presa diviso mostri in campo) va a ogni mostro in riserva.
@export_range(0.0, 1.0, 0.05) var reserve_xp_share: float = 0.0

@export_group("Crescita lunga (docs/PIANO_CRESCITA.md): a zero, tutto come sempre")
## Quanta esperienza di ogni nemico è di tutta la squadra, divisa in parti uguali fra
## i mostri in campo; il resto va a chi dà il colpo finale. Con questa accesa
## l'esperienza si conta per una squadra di team_size mostri: con 2, 3 o 4 si cresce
## alla stessa velocità.
@export_range(0.0, 1.0, 0.05) var team_share: float = 0.0
@export var team_size: int = 3
## Chi è indietro di tanti livelli dal più alto prende l'esperienza moltiplicata.
@export var catch_up_gap: int = 0
@export var catch_up_multiplier: float = 1.0
## Un'impresa (o gli oggetti raccolti) fa evolvere al massimo tanti livelli prima del
## livello di riserva (0 = quando capita).
@export var feat_lead: int = 0
