class_name PadroneFighterConfig
extends Resource
## Come combatte il Padrone (PadroneFighter): quello che ha solo lui, oltre ai numeri di BossModelConfig.
## Un file: data/config/padrone_fighter_own.tres. Dove ci sono due numeri: in piedi, a quattro zampe.

## In quanto si butta sul bersaglio (finisce quando arriva il colpo), e fin dove (a grandezza 1).
@export var leap_seconds: float = 0.3
@export var leap_most: float = 3.0
## Quanto si alza saltando (parti della strada che fa), e fra un colpo e l'altro di una raffica quanto resta vicino (0-1).
@export var leap_arc: float = 0.1
@export_range(0.0, 1.0, 0.05) var leap_keep: float = 0.6
## In quanto torna al suo posto, quanto si alza saltando indietro, e di quanti gradi si gira al massimo verso chi ha nel mirino.
@export var home_seconds: float = 0.6
@export var home_arc: float = 0.1
@export var turn_degrees: float = 50.0
## A quante unità al secondo va il suo passo com'è scritto (a grandezza 1).
@export var run_speeds: Vector2 = Vector2(3.0, 4.5)
@export var walk_speeds: Vector2 = Vector2(0.55, 0.8125)
## Quante volte su una, aspettando, si liscia la faccia invece di dare un ordine.
@export_range(0.0, 1.0, 0.05) var smooth_share: float = 0.6
## Quanto gli brucia in gola quello che sta per sputare, in agguato (0-1).
@export_range(0.0, 1.0, 0.05) var ready_glow: float = 0.7
