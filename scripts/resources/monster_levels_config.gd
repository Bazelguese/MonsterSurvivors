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
